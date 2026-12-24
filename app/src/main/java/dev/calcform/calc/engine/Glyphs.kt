package dev.calcform.calc.engine

import android.opengl.GLES30
import dev.calcform.calc.math.Key
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.sin

/** One part of a sign in pen strokes: a polyline of the centre line, or a dot. Units: 1/1000 cap, y up, baseline 0. */
internal class Stroke(val xy: FloatArray, val dotRadius: Float)
internal class Skeleton(val width: Float, /** Its pen against the set's. */ val pen: Float, val strokes: List<Stroke>)

/** How a style draws its figures or the signs on its keys (`//@type`, `//@pad`). */
internal data class GlyphSpec(
    /** A skeleton in assets/glyphs. */
    val set: String = "geo",
    /** Stroke width across the pen, in caps. */
    val pen: Float = 0.1f,
    /** Stroke width along the pen; equal to [pen] for a round pen. */
    val thin: Float = 0.1f,
    /** Pen angle in degrees: 0 = vertical strokes thick, horizontal strokes thin. */
    val nib: Float = 0f,
    val condense: Float = 1f,
    /** 0..1: strokes start and end thinner (a brush). */
    val taper: Float = 0f,
    /** 0 round, 1 flat, 2 square ends. */
    val ends: Int = 0,
    /** Keep the position along and across the stroke (four channels instead of two). */
    val stroke: Boolean = false,
)

/** Signs as distance fields in one texture. */
internal class GlyphAtlas(
    val tex: Int, cols: Int, rows: Int,
    /** Cell size in caps, margin included. */
    val cellW: Float, val cellH: Float,
    /** Outer width of each sign in caps. */
    val widths: FloatArray,
) {
    val grid = floatArrayOf(cols.toFloat(), rows.toFloat(), cellW, cellH)
    fun release() = Gl.deleteTexture(tex)

    companion object {
        /** What a number is made of; the index is what shaders get as `glyph`. */
        const val CHARS = "0123456789,.−…"
        const val COMMA = 10; const val POINT = 11; const val MINUS = 12; const val DOTS = 13
        const val COLS = 5; const val ROWS = 3
        /** Margin around a figure in caps: how far outside the edge distances are known. */
        const val PAD = 0.30f
        /** The same for the signs on keys (engine/keys.glsl knows it too). */
        const val LABEL_PAD = 0.26f
        const val LABEL_COLS = 6; const val LABEL_ROWS = 4
    }
}

/** Reads skeletons and bakes atlases. Loader thread (needs a current context). */
internal class GlyphBaker(private val sources: Sources) {
    /** One sign of a composition: where its left foot stands, how large it is, both in caps. */
    private class Part(val c: Char, val x: Float, val y: Float, val size: Float)

    private val sets = HashMap<String, Map<Char, Skeleton>>()
    fun forget() = sets.clear()

    private fun skeleton(c: Char, spec: GlyphSpec): Skeleton = sets.getOrPut(spec.set) { parse(sources.text("glyphs/${spec.set}.txt")) }[c] ?: error("no '$c' in glyphs/${spec.set}.txt")
    /** Outer width of a sign in caps. */
    private fun width(c: Char, spec: GlyphSpec): Float { val s = skeleton(c, spec); return if (s.width > 0f) s.width / 1000f * spec.condense else spec.pen * s.pen * DOT_W }

    /** The figures of the number. [capPx]: their height in texture pixels. */
    fun figures(spec: GlyphSpec, capPx: Int, programs: Programs): GlyphAtlas {
        val c = GlyphAtlas.CHARS
        return bake(List(c.length) { path(c[it], spec) }, FloatArray(c.length) { width(c[it], spec) }, spec.stroke, capPx, GlyphAtlas.PAD, GlyphAtlas.COLS, GlyphAtlas.ROWS, programs)
    }

    /** The sign of every key, in the order of [Key]. */
    fun labels(spec: GlyphSpec, capPx: Int, programs: Programs): GlyphAtlas {
        val segs = ArrayList<FloatArray>(); val widths = FloatArray(Key.entries.size)
        for (k in Key.entries) {
            val parts = compose(k, spec)
            widths[k.ordinal] = parts.maxOf { it.x + width(it.c, spec) * it.size }
            val all = FloatList()
            for (p in parts) {
                val s = path(p.c, spec)
                for (i in 0 until s.size step FLOATS) {
                    all.add(s[i] * p.size + p.x, s[i + 1] * p.size + p.y, s[i + 2] * p.size + p.x, s[i + 3] * p.size + p.y)
                    all.add(s[i + 4] * p.size, s[i + 5] * p.size, s[i + 6], s[i + 7])
                    all.add(s[i + 8] * p.size + p.x, s[i + 9] * p.size + p.y, s[i + 10], s[i + 11])
                    all.add(s[i + 12] * p.size + p.x, s[i + 13] * p.size + p.y, s[i + 14], s[i + 15])
                    all.add(s[i + 16], s[i + 17], s[i + 18], s[i + 19])
                }
            }
            segs.add(all.toArray())
        }
        return bake(segs, widths, false, capPx, GlyphAtlas.LABEL_PAD, GlyphAtlas.LABEL_COLS, GlyphAtlas.LABEL_ROWS, programs)
    }

    private fun compose(k: Key, spec: GlyphSpec): List<Part> {
        fun one(c: Char, size: Float = 1f) = listOf(Part(c, 0f, (1f - size) / 2, size))
        return when (k) {
            Key.DOT -> listOf(Part('.', 0f, 0f, 1.25f))
            Key.SIGN -> one('±', 0.94f)
            Key.PERCENT -> one('%', 0.92f)
            Key.SQUARE -> { val w = width('x', spec); listOf(Part('x', 0f, 0f, 1f), Part('2', w + 0.07f, 0.52f, 0.52f)) }
            Key.ADD -> one('+'); Key.SUB -> one('−'); Key.MUL -> one('×'); Key.DIV -> one('÷'); Key.EQUALS -> one('=')
            Key.CLEAR -> { val s = 0.86f; listOf(Part('A', 0f, 0.07f, s), Part('C', (width('A', spec) + 0.10f) * s, 0.07f, s)) }
            Key.BACK -> one('⌫', 0.88f)
            else -> one('0' + k.ordinal)
        }
    }

    private fun bake(segs: List<FloatArray>, widths: FloatArray, stroke: Boolean, capPx: Int, pad: Float, cols: Int, rows: Int, programs: Programs): GlyphAtlas {
        val cw = widths.max() + 2 * pad
        val ch = 1f + 2 * pad
        val cellPxW = ceil(cw * capPx).toInt()
        val cellPxH = ceil(ch * capPx).toInt()
        val target = Target("glyphs")
        target.ensure(cellPxW * cols, cellPxH * rows, if (stroke) Gl.RGBA16F else GLES30.GL_RG16F, depthBuffer = true, mips = true)
        target.clear(1f, 0f, 0f, 0f)
        val prog = programs.engine("glyph")
        val vao = Gl.vertexArray()
        val vbo = Gl.buffer()
        GLES30.glBindVertexArray(vao)
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, vbo)
        for (a in 0 until ATTRS) {
            GLES30.glEnableVertexAttribArray(a)
            GLES30.glVertexAttribPointer(a, 4, GLES30.GL_FLOAT, false, FLOATS * 4, a * 16)
            GLES30.glVertexAttribDivisor(a, 1)
        }
        GLES30.glUseProgram(prog.id)
        prog["uPad"].set(pad)
        prog["uCell"].set(cw, ch)
        GLES30.glDisable(GLES30.GL_BLEND)
        GLES30.glEnable(GLES30.GL_DEPTH_TEST)
        GLES30.glDepthMask(true)
        GLES30.glDepthFunc(GLES30.GL_LESS)
        GLES30.glEnable(GLES30.GL_SCISSOR_TEST)
        for ((i, s) in segs.withIndex()) {
            val buf = Gl.direct(s.size * 4)
            buf.asFloatBuffer().put(s)
            GLES30.glBufferData(GLES30.GL_ARRAY_BUFFER, s.size * 4, buf, GLES30.GL_STATIC_DRAW)
            val x = (i % cols) * cellPxW
            val y = (i / cols) * cellPxH
            GLES30.glViewport(x, y, cellPxW, cellPxH)
            GLES30.glScissor(x, y, cellPxW, cellPxH)
            GLES30.glDrawArraysInstanced(GLES30.GL_TRIANGLE_STRIP, 0, 4, s.size / FLOATS)
            if (i % 4 == 3) GLES30.glFlush()
        }
        GLES30.glDisable(GLES30.GL_SCISSOR_TEST)
        GLES30.glDisable(GLES30.GL_DEPTH_TEST)
        target.dropDepth()
        GLES30.glBindVertexArray(0)
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, 0)
        Gl.deleteVertexArray(vao)
        Gl.deleteBuffer(vbo)
        target.mipmap()
        // The nearest of the smaller copies will do; blending two of them costs twice as much.
        Gl.bind(Units.SRC, target.tex)
        val fine = GLES30.glGetError() == GLES30.GL_NO_ERROR
        GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, if (fine) GLES30.GL_LINEAR_MIPMAP_NEAREST else GLES30.GL_LINEAR)
        return GlyphAtlas(target.takeTextures()[0], cols, rows, cw, ch, widths)
    }

    /**
     * The pen's path of one sign as segments, [FLOATS] numbers each:
     * a.xy b.xy | ra rb ua ub | start.xy dir.xy | end.xy dir.xy | part, start flag, end flag, unused.
     */
    private fun path(c: Char, spec: GlyphSpec): FloatArray {
        val sk = skeleton(c, spec)
        val pen = spec.pen * sk.pen; val thin = spec.thin * sk.pen
        val hw = pen * 0.5f
        val nibbed = thin < pen
        val hh = (if (nibbed && abs(spec.nib) < 1f) thin else pen) * 0.5f
        val w = sk.width / 1000f * spec.condense
        val sx = if (w > 0f) max(w - 2 * hw, 0f) / (sk.width / 1000f) else 1f
        val na = spec.nib * PI.toFloat() / 180f
        fun mx(x: Float) = if (w > 0f) hw + x / 1000f * sx else pen * DOT_W * 0.5f + x / 1000f
        fun my(y: Float) = hh + y / 1000f * (1f - 2 * hh)
        var total = 0f
        for (s in sk.strokes) for (i in 2 until s.xy.size step 2) total += hypot2(mx(s.xy[i]) - mx(s.xy[i - 2]), my(s.xy[i + 1]) - my(s.xy[i - 1]))
        if (total <= 0f) total = 1f
        val out = FloatList()
        var run = 0f
        for ((part, s) in sk.strokes.withIndex()) {
            if (s.dotRadius > 0f) {
                val x = mx(s.xy[0]); val y = my(s.xy[1]); val r = s.dotRadius * hw
                out.add(x, y, x + 1e-4f, y); out.add(r, r, run / total, run / total)
                out.add(0f, 0f, 1f, 0f); out.add(0f, 0f, 1f, 0f); out.add(part.toFloat(), 0f, 0f, 0f)
                continue
            }
            val n = s.xy.size / 2
            val px = FloatArray(n) { mx(s.xy[it * 2]) }
            val py = FloatArray(n) { my(s.xy[it * 2 + 1]) }
            val at = FloatArray(n)
            for (i in 1 until n) at[i] = at[i - 1] + hypot2(px[i] - px[i - 1], py[i] - py[i - 1])
            val len = max(at[n - 1], 1e-5f)
            fun radius(i: Int): Float {
                val a = max(0, i - 1); val b = minOf(n - 1, i + 1)
                val ang = atan2(py[b] - py[a], px[b] - px[a])
                var r = if (nibbed) (thin + (pen - thin) * abs(sin(ang - na))) * 0.5f else hw
                if (spec.taper > 0f) {
                    val u = at[i] / len
                    val inn = 0.55f + 0.45f * (u / 0.12f).coerceIn(0f, 1f)
                    val outt = 0.32f + 0.68f * smoothstep(0f, 1f, (1f - u) / 0.26f)
                    r *= mix(1f, inn * outt, spec.taper)
                }
                return r
            }
            fun unit(ax: Float, ay: Float, bx: Float, by: Float): FloatArray { val l = hypot2(bx - ax, by - ay); return if (l < 1e-6f) floatArrayOf(1f, 0f) else floatArrayOf((bx - ax) / l, (by - ay) / l) }
            val ds = unit(px[0], py[0], px[1], py[1])
            val de = unit(px[n - 2], py[n - 2], px[n - 1], py[n - 1])
            // A stroke that is hardly longer than nothing is one square of a pixel figure.
            val closed = len > hw && hypot2(px[n - 1] - px[0], py[n - 1] - py[0]) < 1e-3f
            for (i in 0 until n - 1) {
                val ra = radius(i); val rb = radius(i + 1)
                val reach = 2.2f * hw
                val fs = if (spec.ends != 0 && !closed && (i == 0 || at[i + 1] < reach)) spec.ends.toFloat() else 0f
                val fe = if (spec.ends != 0 && !closed && (i == n - 2 || len - at[i] < reach)) spec.ends.toFloat() else 0f
                // Square ends: the outermost pieces reach half a pen further, a plane cuts them there.
                val ea = if (fs == 2f && i == 0) ra else 0f; val eb = if (fe == 2f && i == n - 2) rb else 0f
                out.add(px[i] - ds[0] * ea, py[i] - ds[1] * ea, px[i + 1] + de[0] * eb, py[i + 1] + de[1] * eb)
                out.add(ra, rb, (run + at[i]) / total, (run + at[i + 1]) / total)
                out.add(px[0], py[0], ds[0], ds[1])
                out.add(px[n - 1], py[n - 1], de[0], de[1])
                out.add(part.toFloat(), fs, fe, 0f)
            }
            run += len
        }
        return out.toArray()
    }

    private fun parse(text: String): Map<Char, Skeleton> {
        val out = HashMap<Char, Skeleton>()
        var width = 600f
        for (raw in text.lineSequence()) {
            val line = raw.trim()
            if (line.isEmpty() || line[0] == '#') continue
            val t = line.split(' ').filter { it.isNotEmpty() }
            if (t[0] == "w") { width = t[1].toFloat(); continue }
            var w = width; var pen = 1f
            var i = 1
            while (t[i] == "w" || t[i] == "p") { if (t[i] == "w") w = t[i + 1].toFloat() else pen = t[i + 1].toFloat(); i += 2 }
            val strokes = ArrayList<Stroke>()
            var cur: FloatList? = null
            fun close() { cur?.let { strokes.add(Stroke(it.toArray(), 0f)) }; cur = null }
            fun f(k: Int) = t[i + k].toFloat()
            while (i < t.size) {
                when (t[i++]) {
                    "M" -> { close(); cur = FloatList().also { it.add(f(0), f(1)) }; i += 2 }
                    "L" -> { cur!!.add(f(0), f(1)); i += 2 }
                    "C" -> {
                        val c = cur!!
                        val x0 = c[c.size - 2]; val y0 = c[c.size - 1]
                        for (k in 1..CURVE) {
                            val s = k / CURVE.toFloat(); val m = 1f - s
                            c.add(m * m * m * x0 + 3 * m * m * s * f(0) + 3 * m * s * s * f(2) + s * s * s * f(4),
                                m * m * m * y0 + 3 * m * m * s * f(1) + 3 * m * s * s * f(3) + s * s * s * f(5))
                        }
                        i += 6
                    }
                    "O" -> { close(); strokes.add(Stroke(floatArrayOf(f(0), f(1)), f(2))); i += 3 }
                    else -> error("glyph data: ${t[i - 1]} in $line")
                }
            }
            close()
            out[line[0]] = Skeleton(w, pen, strokes)
        }
        return out
    }

    private companion object {
        const val FLOATS = 20
        const val ATTRS = 5
        /** Width of a dot in pen widths. */
        const val DOT_W = 1.3f
        /** Pieces per curve: few enough to bake fast, enough that polished metal shows no facets. */
        const val CURVE = 28
    }
}

/** A growing float array. */
internal class FloatList {
    private var a = FloatArray(256)
    var size = 0; private set
    operator fun get(i: Int) = a[i]
    private fun room(n: Int) { if (size + n > a.size) a = a.copyOf(max(a.size * 2, size + n)) }
    fun add(x: Float, y: Float) { room(2); a[size++] = x; a[size++] = y }
    fun add(x: Float, y: Float, z: Float, w: Float) { room(4); a[size++] = x; a[size++] = y; a[size++] = z; a[size++] = w }
    fun toArray(): FloatArray = a.copyOf(size)
}
