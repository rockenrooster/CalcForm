package dev.calcform.calc.core

import dev.calcform.calc.math.Key
import dev.calcform.calc.math.Sheet
import dev.calcform.calc.math.Shown

/** Numbers and steps as short text. */
object Words {
    /** At most [most] figures: a longer number keeps its beginning and its end. */
    fun brief(s: Shown, most: Int = 15): String {
        val b = StringBuilder()
        if (s.negative) b.append('−')
        val w = s.whole
        if (w > most) {
            for (p in w - 1 downTo w - 6) { b.append('0' + s.digit(p)); if (p > w - 6 && (w - p) % 3 == 0L) b.append(',') }
            b.append('…'); for (p in 2L downTo 0L) b.append('0' + s.digit(p))
            return b.toString()
        }
        for (p in w - 1 downTo 0) { b.append('0' + s.digit(p)); if (p > 0 && p % 3 == 0L) b.append(',') }
        if (!s.point) return b.toString()
        b.append('.')
        val n = minOf(s.part, maxOf(most - w, 3))
        for (i in 1..n) b.append('0' + s.digit(-i))
        if (s.endless || n < s.part) b.append('…')
        return b.toString()
    }

    fun sign(k: Key): String = when (k) { Key.ADD -> "+"; Key.SUB -> "−"; Key.MUL -> "×"; Key.DIV -> "÷"; else -> "" }

    /** The step above the number: "36 × 3 =", "5² =", or a sum that is still being typed. */
    fun step(s: Sheet): String {
        if (s.line.isEmpty()) return ""
        val b = StringBuilder()
        for (bit in s.line) {
            if (bit.op == Key.SQUARE) { b.append('²'); continue }
            bit.op?.let { if (b.isNotEmpty()) b.append(' '); b.append(sign(it)) }
            bit.num?.let { if (b.isNotEmpty()) b.append(' '); b.append(brief(it, if (s.line.size > 3) 9 else 13)) }
        }
        if (s.solved) b.append(" =")
        return b.toString()
    }

    /** What TalkBack reads for a number: its digits, or its name when it is long. */
    fun spoken(s: Shown, name: String): String {
        val t = s.text(18)
        return when { t != null && s.whole <= 15 -> t.replace("-", "minus ") + if (s.endless) " and so on" else ""; name.isNotEmpty() -> "$name, ${"%,d".format(java.util.Locale.US, s.count)} digits"; else -> "a number with ${"%,d".format(java.util.Locale.US, s.count)} digits" }
    }
}
