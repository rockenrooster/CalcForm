package dev.calcform.calc.engine

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Typeface
import android.opengl.GLES30
import kotlin.math.min
import kotlin.math.sqrt

/**
 * Words as distance fields, for styles that shout: `//@bake NAME text="BAM!,POW!"`. Two columns and four rows of cells, twice as
 * wide as high, each with one word as large as fits. The red channel is 0.5 on the edge and falls by 1/[REACH] a texel outwards.
 */
internal object Words {
    private const val W = 256; private const val H = 128
    private const val COLS = 2; private const val ROWS = 4
    private const val REACH = 48f

    fun bake(words: List<String>, family: String, italic: Boolean): Int {
        val out = Gl.direct(W * COLS * H * ROWS)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { typeface = Typeface.create(Typeface.create(family, Typeface.NORMAL), 900, italic); textAlign = Paint.Align.LEFT }
        val bmp = Bitmap.createBitmap(W, H, Bitmap.Config.ALPHA_8); val canvas = Canvas(bmp); val r = Rect(); val row = Gl.direct(bmp.rowBytes * H)
        for (i in 0 until COLS * ROWS) {
            val word = words.getOrNull(i % words.size)?.trim() ?: ""
            bmp.eraseColor(0)
            paint.textSize = 100f; paint.getTextBounds(word, 0, word.length, r)
            val size = min((W - 2f * MARGIN) / r.width(), (H - 2f * MARGIN) / r.height()) * 100f
            paint.textSize = size; paint.getTextBounds(word, 0, word.length, r)
            canvas.drawText(word, (W - r.width()) / 2f - r.left, (H - r.height()) / 2f - r.top, paint)
            row.position(0); bmp.copyPixelsToBuffer(row)
            val inside = BooleanArray(W * H) { (row.get((it / W) * bmp.rowBytes + it % W).toInt() and 255) > 127 }
            val a = distance(inside, true); val b = distance(inside, false)
            val cx = i % COLS; val cy = i / COLS
            // Row 0 of the bitmap is the top of the word, and the top of the cell.
            for (y in 0 until H) for (x in 0 until W) {
                val d = (sqrt(a[y * W + x]) - sqrt(b[y * W + x])) / REACH
                out.put((cy * H + (H - 1 - y)) * W * COLS + cx * W + x, ((0.5f - 0.5f * d).coerceIn(0f, 1f) * 255f).toInt().toByte())
            }
        }
        bmp.recycle(); out.position(0)
        return Gl.dataTexture(W * COLS, H * ROWS, GLES30.GL_R8, GLES30.GL_RED, GLES30.GL_UNSIGNED_BYTE, out)
    }

    private const val MARGIN = 26

    /** Squared distance of every texel to the nearest one that is [to] (Felzenszwalb and Huttenlocher, first down, then across). */
    private fun distance(inside: BooleanArray, to: Boolean): FloatArray {
        val far = 1e9f; val f = FloatArray(W * H) { if (inside[it] == to) 0f else far }
        val n = maxOf(W, H); val line = FloatArray(n); val v = IntArray(n); val z = FloatArray(n + 1); val d = FloatArray(n)
        fun pass(len: Int, at: (Int) -> Int) {
            for (q in 0 until len) line[q] = f[at(q)]
            var k = 0; v[0] = 0; z[0] = -far; z[1] = far
            for (q in 1 until len) {
                var s: Float
                do { val p = v[k]; s = ((line[q] + q * q) - (line[p] + p * p)) / (2f * (q - p)) } while (s <= z[k] && --k >= 0)
                k++; v[k] = q; z[k] = if (k == 0) -far else s; z[k + 1] = far
            }
            k = 0
            for (q in 0 until len) { while (z[k + 1] < q) k++; val p = v[k]; d[q] = (q - p) * (q - p) + line[p] }
            for (q in 0 until len) f[at(q)] = d[q]
        }
        for (x in 0 until W) pass(H) { it * W + x }
        for (y in 0 until H) pass(W) { y * W + it }
        return f
    }
}
