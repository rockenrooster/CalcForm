package dev.calcform.calc.core

import dev.calcform.calc.math.Key
import kotlin.math.max
import kotlin.math.min

/** A rectangle in px, origin at the top left. */
class Box(val left: Float, val top: Float, val right: Float, val bottom: Float) {
    val w: Float get() = right - left
    val h: Float get() = bottom - top
    val cx: Float get() = (left + right) / 2
    val cy: Float get() = (top + bottom) / 2
    fun has(x: Float, y: Float) = x >= left && x < right && y >= top && y < bottom
    fun inset(d: Float) = Box(left + d, top + d, right - d, bottom - d)
    override fun toString() = "Box(%.0f, %.0f, %.0f, %.0f)".format(left, top, right, bottom)
}

/**
 * Where everything is on the screen. Plain arithmetic: the engine draws by it, touches and TalkBack go by it, and
 * LayoutTest looks at every size of screen.
 */
class Layout(
    val w: Int, val h: Int,
    /** px per dp. */
    val px: Float,
    /** Six keys in a row instead of four: landscape and tablets. */
    val wide: Boolean,
    /** What each key ([Key.ordinal]) takes touches in: the cells meet, so there is nothing between two keys. */
    val cells: Array<Box>,
    /** All of the screen that is not for keys: above them, or beside them. */
    val panel: Box,
    /** Name of the style, settings. */
    val bar: Box,
    /** The step that is being worked out, above the number. */
    val line: Box,
    val number: Box,
    /** The number in words and something about it. */
    val note: Box,
    /** Only the number and = . The other keys have no size and lie in the middle of = . */
    val big: Boolean = false,
) {
    fun keyAt(x: Float, y: Float): Key? { for (i in cells.indices) if (cells[i].has(x, y)) return Key.entries[i]; return null }
    val pad: Box get() = Box(cells.minOf { it.left }, cells.minOf { it.top }, cells.maxOf { it.right }, cells.maxOf { it.bottom })

    companion object {
        private val TALL = arrayOf(
            arrayOf(Key.CLEAR, Key.BACK, Key.PERCENT, Key.DIV), arrayOf(Key.D7, Key.D8, Key.D9, Key.MUL), arrayOf(Key.D4, Key.D5, Key.D6, Key.SUB),
            arrayOf(Key.D1, Key.D2, Key.D3, Key.ADD), arrayOf(Key.SIGN, Key.D0, Key.DOT, Key.SQUARE))
        private val WIDE = arrayOf(
            arrayOf(Key.D7, Key.D8, Key.D9, Key.DIV, Key.CLEAR, Key.BACK), arrayOf(Key.D4, Key.D5, Key.D6, Key.MUL, Key.PERCENT, Key.SQUARE),
            arrayOf(Key.D1, Key.D2, Key.D3, Key.SUB), arrayOf(Key.SIGN, Key.D0, Key.DOT, Key.ADD))
        /** The = key of the tall pad against its rows: always the biggest. */
        private const val EQUALS = 1.14f

        /** [l] [t] [r] [b]: what cutouts and system bars take away at the edges, px. [type]: how much larger the user wants text. */
        fun of(w: Int, h: Int, px: Float, l: Float = 0f, t: Float = 0f, r: Float = 0f, b: Float = 0f, type: Float = 1f, big: Boolean = false): Layout {
            fun dp(x: Float) = x * px
            val edge = dp(7f)
            val x0 = l + edge; val x1 = w - r - edge; val y0 = t; val y1 = h - b - edge
            val iw = x1 - x0; val ih = y1 - y0
            val wide = w > h || min(w, h) / px >= 600f
            val beside = iw > ih * 1.1f && !big
            val cells = arrayOfNulls<Box>(Key.entries.size)
            // Short windows have little room for anything but the keys and the number.
            val low = ih / px < 560f && !beside
            val words = type.coerceIn(1f, 1.35f)
            val barH = dp(if (low || (beside && ih / px < 420f)) 38f else 46f)
            val lineH = dp(if (low) 22f else 30f) * words; val noteH = dp(if (low) 21f else 46f) * words
            val textL: Float; val textR: Float; val textB: Float

            if (big) {
                val e = Box(x0, y1 - (ih * 0.17f).coerceIn(dp(64f), dp(132f)), x1, y1)
                for (k in Key.entries) cells[k.ordinal] = if (k == Key.EQUALS) e else Box(e.cx, e.cy, e.cx, e.cy)
                textL = x0; textR = x1; textB = e.top
            } else if (!wide) {
                val cw = iw / 4
                // The keys take what their width asks for, but leave the number at least four tenths of the height.
                val ch = min(cw * 0.80f, ih * 0.585f / (5 + EQUALS))
                val top = y1 - ch * (5 + EQUALS)
                for ((row, keys) in TALL.withIndex()) for ((col, k) in keys.withIndex()) cells[k.ordinal] = Box(x0 + col * cw, top + row * ch, x0 + (col + 1) * cw, top + (row + 1) * ch)
                cells[Key.EQUALS.ordinal] = Box(x0, top + 5 * ch, x1, y1)
                textL = x0; textR = x1; textB = top
            } else {
                val padW = if (beside) iw * 0.57f else iw
                val cw = padW / 6
                val ch = if (beside) min((ih - edge) / 4, cw * 1.06f) else min(cw * 0.92f, ih * 0.5f / 4)
                val left = x1 - padW
                val top = if (beside) y0 + max(edge, (ih - 4 * ch) / 2) else y1 - 4 * ch
                for ((row, keys) in WIDE.withIndex()) for ((col, k) in keys.withIndex()) cells[k.ordinal] = Box(left + col * cw, top + row * ch, left + (col + 1) * cw, top + (row + 1) * ch)
                cells[Key.EQUALS.ordinal] = Box(left + 4 * cw, top + 2 * ch, x1, top + 4 * ch)
                textL = x0; textR = if (beside) left - dp(10f) else x1; textB = if (beside) y1 else top
            }
            val panel = if (wide && beside) Box(0f, 0f, x1 - iw * 0.57f, h.toFloat()) else Box(0f, 0f, w.toFloat(), textB)
            val side = dp(9f)
            val bar = Box(textL + side * 0.4f, y0 + dp(3f), textR - side * 0.4f, y0 + dp(3f) + barH)
            val line = Box(textL + side, bar.bottom + dp(2f), textR - side, bar.bottom + dp(2f) + lineH)
            val note = Box(textL + side, textB - dp(7f) - noteH, textR - side, textB - dp(7f))
            return Layout(w, h, px, wide, Array(cells.size) { cells[it]!! }, panel, bar, line, Box(textL + side, line.bottom + dp(4f), textR - side, note.top - dp(4f)), note, big)
        }
    }
}
