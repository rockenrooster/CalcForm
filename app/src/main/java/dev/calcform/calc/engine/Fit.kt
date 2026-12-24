package dev.calcform.calc.engine

import dev.calcform.calc.math.Shown
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

/** Widths of a style's figures in caps, as far as setting a number depends on them. */
internal class Metrics(widths: FloatArray, track: Float, val gap: Float, val lead: Float) {
    /** All figures take the same room, so that nothing jumps when one changes. */
    val figure = (0..9).maxOf { widths[it] } + track
    val comma = widths[GlyphAtlas.COMMA] + track * 1.2f
    val point = widths[GlyphAtlas.POINT] + track * 1.3f
    val minus = widths[GlyphAtlas.MINUS] + track * 1.6f
    val dots = widths[GlyphAtlas.DOTS] + track * 1.6f
}

/**
 * How a number stands in its box: in one line while it is short, else in rows of whole groups of three, as large as fits,
 * and when even the smallest figures do not fit, to be scrolled. Plain arithmetic, however many digits there are.
 */
internal class Fit private constructor(
    /** Height of the figures, px. */
    val cap: Float,
    /** Groups of three in a row; 0 = everything in one line. */
    val perRow: Int,
    /** Rows in all, and how far they can be scrolled, px (a hundred million digits are more pixels than a float can count). */
    val rows: Long, val scroll: Double,
    /** Size of the block, px. */
    val width: Float, val height: Float,
) {
    val oneLine: Boolean get() = perRow == 0

    companion object {
        const val MOST_DP = 96f
        const val LEAST_DP = 10.5f
        /** One line as long as the figures stay this high, or while there are no more digits than [SHORT]. */
        private const val LINE_DP = 27f
        const val SHORT = 15

        /** Groups a number takes, with the room for its sign and for the dots of one that never ends. */
        fun groups(s: Shown): Long = before(s) + (s.part + 2) / 3 + (if (s.endless && s.part % 3 == 0L) 1 else 0)
        /** Groups up to the point. */
        fun before(s: Shown): Long = (s.whole + 2) / 3 + (if (s.negative && s.whole % 3 == 0L) 1 else 0)

        /** [w] x [h] px of room; [px] per dp. */
        fun of(s: Shown, m: Metrics, w: Float, h: Float, px: Float): Fit {
            val most = min(MOST_DP * px, h * 0.74f)
            val line = lineWidth(s, m)
            val one = min(most, w / line)
            if (one >= LINE_DP * px || s.count <= SHORT) return Fit(one, 0, 1, 0.0, line * one, one)
            val n = groups(s)
            val group = 3 * m.figure + m.gap
            val least = min(LEAST_DP * px, most)
            var best = 0f; var bestPer = 1
            for (per in 1..max(1, floor((w / least + m.gap) / group).toInt())) {
                val rows = (n + per - 1) / per
                val cap = min(min(most, w / (per * group - m.gap)), (h / (rows * m.lead.toDouble() - (m.lead - 1.0))).toFloat())
                if (cap > best) { best = cap; bestPer = per }
            }
            if (best < least) { best = least; bestPer = max(1, floor((w / least + m.gap) / group).toInt()) }
            val rows = (n + bestPer - 1) / bestPer
            val height = ((rows - 1) * m.lead.toDouble() + 1.0) * best
            return Fit(best, bestPer, rows, max(0.0, height - h), (min(n, bestPer.toLong()) * group - m.gap) * best, min(height, h.toDouble()).toFloat())
        }

        private fun lineWidth(s: Shown, m: Metrics): Float =
            s.count * m.figure + (s.whole - 1) / 3 * m.comma + (if (s.point) m.point else 0f) + (if (s.negative) m.minus else 0f) + (if (s.endless) m.dots else 0f)
    }
}
