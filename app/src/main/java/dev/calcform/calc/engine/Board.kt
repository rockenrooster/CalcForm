package dev.calcform.calc.engine

import android.opengl.GLES30
import dev.calcform.calc.core.Box
import dev.calcform.calc.math.Answer
import dev.calcform.calc.math.Did
import dev.calcform.calc.math.Shown
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

/**
 * The number as instanced quads: only the figures that can be seen, read one at a time. The buffer is rewritten when
 * something changes; how a figure moves, comes and goes is up to the vertex shader (engine/digits.glsl). When the number
 * changes, every figure is matched with the one that stood for it before, so that it moves there or turns into the new one.
 */
internal class Board {
    // ---- figures that are there: FLOATS numbers each, as the shader reads them, and what each stands for ----
    private var now = FloatArray(MOST * FLOATS); private var nowId = LongArray(MOST); private var live = 0
    private var old = FloatArray(MOST * FLOATS); private var oldId = LongArray(MOST); private var olds = 0
    // ---- figures on their way out ----
    private val gone = FloatArray(LEAVING * FLOATS); private var leaving = 0
    private val index = Index()
    private val bytes = Gl.direct((MOST + LEAVING) * FLOATS * 4); private val floats = bytes.asFloatBuffer()
    private var vbo = 0
    /** One way of reading the buffer for the leaving figures, which come first in it, and one for those that stay, at a fixed place behind. */
    private var vaoGone = 0; private var vaoLive = 0
    private var dirty = false

    private var shown = Shown.ZERO
    /** Has been told a number. */
    var known = false; private set
    private var fit: Fit? = null
    private var metrics: Metrics? = null
    private var box: Box? = null
    private var screenH = 0f
    private var px = 1f
    private var firstRow = 0L; private var lastRow = 0L
    private var random = 1
    private var leaveSeconds = 1f

    /** How far a long number is scrolled, px, smoothed. */
    private var scroll = 0.0
    /** What the places in the buffer count from: px from the beginning of the number. Keeps them small, and so exact. */
    private var origin = 0.0
    /** For the shader: what to add to every place. */
    val offset: Float get() = (scroll - origin).toFloat()
    /** The block of figures, smoothed: centre and half size, px, origin bottom left. */
    val block = FloatArray(4)
    val cap: Float get() = fit?.cap ?: 1f
    val rows: Long get() = fit?.rows ?: 1
    val scrollMost: Double get() = fit?.scroll ?: 0.0
    val scrolled: Boolean get() = scroll > 0.5
    val digits: Long get() = shown.count
    val moving: Boolean get() = leaving > 0
    /** When the [i]-th figure from the left came (tests). */
    fun came(i: Int): Float = now[i * FLOATS + 11]

    /** Another style, another screen, another place: everything stands where it belongs at once. */
    fun set(m: Metrics, b: Box, h: Int, density: Float, leaveFor: Float) {
        leaveSeconds = leaveFor
        if (m === metrics && b === box && h.toFloat() == screenH && density == px) return
        metrics = m; box = b; screenH = h.toFloat(); px = density
        if (known) { build(Did.NOTHING, LONG_AGO, still = true); follow(0f) }
    }

    private var solvedAt = LONG_AGO
    /** This result follows the last one so quickly that its figures are exchanged at once: a counter that runs can be read, one that slams in ten times a second cannot. */
    private var quick = false

    /** A key has been worked out. [t]: seconds, the shaders' clock. Returns how many figures AC took away. */
    fun show(a: Answer, t: Float): Int {
        val before = shown
        shown = a.sheet.shown
        val first = !known
        known = true
        if (metrics == null) return 0
        if (a.sheet.did == Did.FAILED && !first) return 0
        if (first) { build(Did.NOTHING, t, still = true); follow(0f); return 0 }
        val solved = a.sheet.did == Did.SOLVED
        quick = solved && t - solvedAt < QUICK
        if (solved) solvedAt = t
        val zero = before.value.isZero && before.count == 1L
        if (a.sheet.did == Did.CLEARED && !zero) {
            val n = live
            for (i in 0 until live) leave(now, i, t, i, live)
            live = 0
            build(Did.CLEARED, t, still = false)
            return n
        }
        build(a.sheet.did, t, still = false, before)
        return 0
    }

    /** Once per frame: the scrolling, and those that have left. */
    fun update(t: Float, dt: Float, want: Double, wrapped: Boolean) {
        if (wrapped) shift(Frame.WRAP.toFloat())
        val f = fit ?: return
        val goal = want.coerceIn(0.0, f.scroll)
        scroll = if (dt <= 0f || kotlin.math.abs(scroll - goal) < 0.25) goal else goal + (scroll - goal) * kotlin.math.exp(-24.0 * dt)
        if (!f.oneLine && f.scroll > 0.0) { val r = row(scroll - EDGE * f.cap); if (r != firstRow || row(scroll + box!!.h + EDGE * f.cap) != lastRow) build(Did.NOTHING, LONG_AGO, still = true) }
        if (leaving > 0) {
            var k = 0
            for (i in 0 until leaving) {
                val o = i * FLOATS
                val quiet = gone[o + 14] < 0.5f
                if (t - gone[o + 12] < (if (gone[o + 14] < 0f) 0.24f else if (quiet) 0.16f else leaveSeconds)) { if (k != i) System.arraycopy(gone, o, gone, k * FLOATS, FLOATS); k++ }
            }
            if (k != leaving) { leaving = k; dirty = true }
        }
        follow(dt)
    }

    private fun follow(dt: Float) {
        val f = fit ?: return; val b = box ?: return
        val h = f.height * 0.5f
        val goal = floatArrayOfGoal; goal[0] = b.right - f.width * 0.5f; goal[1] = screenH - b.cy; goal[2] = f.width * 0.5f; goal[3] = h
        for (i in 0..3) block[i] = if (dt <= 0f || block[2] == 0f) goal[i] else approach(block[i], goal[i], 14f, dt)
    }
    private val floatArrayOfGoal = FloatArray(4)

    private fun row(at: Double): Long { val f = fit!!; return floor(at / (metrics!!.lead * f.cap)).toLong().coerceIn(0L, f.rows - 1) }

    // ---- setting the number ---------------------------------------------------------------------------------------

    private var t0 = 0f; private var how = Did.NOTHING; private var stay = false; private var shiftBy = 0L; private var match = false; private var order = 0; private var spread = 0f

    private fun build(did: Did, t: Float, still: Boolean, before: Shown? = null) {
        val m = metrics ?: return; val b = box ?: return
        val s = shown
        val f = Fit.of(s, m, b.w, b.h, px)
        fit = f
        scroll = scroll.coerceIn(0.0, f.scroll)
        val from = if (f.scroll > 0.0) row(scroll - EDGE * f.cap) * (m.lead * f.cap).toDouble() else 0.0
        if (from != origin) {
            // Everything that is there stays where it is seen.
            val dy = (from - origin).toFloat(); origin = from
            for ((a, n) in arrayOf(now to live, gone to leaving)) for (i in 0 until n) { a[i * FLOATS + 1] += dy; a[i * FLOATS + 5] += dy }
        }
        // The figures that were there, by what they stood for.
        val keep = now; now = old; old = keep; val keepId = nowId; nowId = oldId; oldId = keepId; olds = live; live = 0
        index.clear(); for (i in 0 until olds) index.put(oldId[i], i)
        t0 = t; how = did; stay = still; order = 0
        match = true; shiftBy = 0
        if (before != null && (did == Did.TYPED || did == Did.ERASED)) {
            // Typing moves every figure one place on; a new entry has nothing to do with what was there.
            shiftBy = if (s.point || before.point) 0 else s.whole - before.whole
            // After + or = a new number begins, and has to be seen coming even if it looks like what stands there: 2 + 2. What has been
            // typed on is a figure longer, or has got its point.
            val goesOn = did == Did.ERASED || s.count == before.count + 1 || (s.point && !before.point)
            match = goesOn && same(before, s, shiftBy)
            if (!match) shiftBy = 0
        }
        val n = min(s.count, MOST.toLong()).toInt()
        spread = min(0.13f, n * 0.022f) / max(1, n)
        if (f.oneLine) line(s, m, f, b) else grid(s, m, f, b)
        // Whatever has not been found again leaves quietly; where a new number begins, the one before goes up to the sum it belongs to.
        val up = did == Did.TYPED && !match && before != null && !(before.value.isZero && before.count == 1L)
        if (!still) for (i in 0 until olds) if (oldId[i] != TAKEN) leave(old, i, t, 0, if (up) UP else 0)
        dirty = true
    }

    /** Whether [b] goes on from [a], a digit more or less: the figures they share are the same. */
    private fun same(a: Shown, b: Shown, by: Long): Boolean {
        if (a.value.isZero && a.count == 1L && !b.point) return false
        // Digit p of the one is digit p + by of the other; both begin with the same.
        val low = max(-a.part, -b.part - by)
        var p = a.whole - 1
        if (p + by != b.whole - 1 || p < low) return false
        var k = 0
        while (p >= low && k++ < 24) { if (a.digit(p) != b.digit(p + by)) return false; p-- }
        return true
    }

    private fun line(s: Shown, m: Metrics, f: Fit, b: Box) {
        val c = f.cap; val y = screenH - b.cy
        firstRow = 0; lastRow = 0
        // From the left, so that the first figure is the first to come.
        var x = b.right - f.width
        if (s.negative) { put(MINUS, 0, GlyphAtlas.MINUS, x + m.minus * c * 0.5f, y, c); x += m.minus * c }
        for (p in s.whole - 1 downTo 0) {
            put(DIGIT, p, s.digit(p), x + m.figure * c * 0.5f, y, c); x += m.figure * c
            if (p > 0 && p % 3 == 0L) { put(COMMA, p, GlyphAtlas.COMMA, x + m.comma * c * 0.5f, y, c); x += m.comma * c }
        }
        if (s.point) { put(POINT, 0, GlyphAtlas.POINT, x + m.point * c * 0.5f, y, c); x += m.point * c }
        for (i in 1..s.part) { put(DIGIT, -i, s.digit(-i), x + m.figure * c * 0.5f, y, c); x += m.figure * c }
        if (s.endless) put(DOTS, 0, GlyphAtlas.DOTS, x + m.dots * c * 0.5f, y, c)
    }

    private fun grid(s: Shown, m: Metrics, f: Fit, b: Box) {
        val c = f.cap; val group = (3 * m.figure + m.gap) * c; val lead = m.lead * c
        val top = screenH - (if (f.scroll > 0.0) b.top else b.cy - f.height * 0.5f) - c * 0.5f
        if (f.scroll > 0.0) { firstRow = row(scroll - EDGE * c); lastRow = row(scroll + b.h + EDGE * c) } else { firstRow = 0; lastRow = f.rows - 1 }
        val groups = Fit.groups(s); val before = Fit.before(s); val per = f.perRow
        val signs = f.rows <= 3                     // commas help while there are few rows; in a wall of figures the gaps do
        for (r in firstRow..lastRow) {
            val y = top - (r - firstRow) * lead
            for (col in per - 1 downTo 0) {
                val j = (f.rows - 1 - r) * per + col       // counted from the last group
                if (j >= groups) continue
                val g = groups - 1 - j                     // counted from the first
                val right = b.right - col * group
                fun x(k: Int) = right - (3 - k - 0.5f) * m.figure * c
                if (g < before) {
                    val low = (before - 1 - g) * 3
                    for (k in 0..2) { val p = low + 2 - k; if (p < s.whole) put(DIGIT, p, s.digit(p), x(k), y, c) else if (s.negative && p == s.whole) put(MINUS, 0, GlyphAtlas.MINUS, x(k), y, c) }
                    if (low > 0) { if (signs) put(COMMA, low, GlyphAtlas.COMMA, right + m.gap * c * 0.30f, y, c) }
                    else if (s.point) put(POINT, 0, GlyphAtlas.POINT, right + m.gap * c * 0.36f, y, c)
                } else {
                    val from = (g - before) * 3
                    for (k in 0..2) { val i = from + k + 1; if (i <= s.part) put(DIGIT, -i, s.digit(-i), x(k), y, c) else if (s.endless && i == s.part + 1) put(DOTS, 0, GlyphAtlas.DOTS, x(k), y, c) }
                }
            }
        }
    }

    /** One figure at its place: found again, turned into another, or new. */
    private fun put(kind: Int, place: Long, glyph: Int, x: Float, y: Float, c: Float) {
        if (live >= MOST) return
        val o = live * FLOATS; val id = (place shl 3) or kind.toLong()
        nowId[live++] = id
        val turn = order++ * spread
        val solved = how == Did.SOLVED && !stay
        val i = if (match) index.get(((place - (if (kind == DIGIT) shiftBy else 0L)) shl 3) or kind.toLong()) else -1
        val a = now
        a[o] = x; a[o + 1] = y; a[o + 2] = c
        if (i >= 0) {
            val q = i * FLOATS; val b = old; oldId[i] = TAKEN
            // Where it is at this moment is where it sets out.
            val e = travel(t0 - b[q + 7])
            val fx = mix(b[q + 4], b[q], e); val fy = mix(b[q + 5], b[q + 1], e); val fc = mix(b[q + 6], b[q + 2], e.coerceIn(0f, 1f))
            val moved = !stay && (kotlin.math.abs(fx - x) > 0.4f || kotlin.math.abs(fy - y) > 0.4f || kotlin.math.abs(fc - c) > 0.2f)
            if (moved) { a[o + 4] = fx; a[o + 5] = fy; a[o + 6] = fc; a[o + 7] = t0 } else { a[o + 4] = x; a[o + 5] = y; a[o + 6] = c; a[o + 7] = LONG_AGO }
            a[o + 3] = if (quick) LONG_AGO else if (solved) t0 + turn else b[q + 3]
            val was = b[q + 8].toInt()
            a[o + 8] = glyph.toFloat()
            if (was != glyph && !stay && !quick) { a[o + 9] = was.toFloat(); a[o + 10] = t0 + (if (solved) turn else 0f) } else if (was != glyph) { a[o + 9] = -1f; a[o + 10] = LONG_AGO } else { a[o + 9] = b[q + 9]; a[o + 10] = b[q + 10] }
            a[o + 11] = b[q + 11]
            a[o + 15] = b[q + 15]
        } else {
            a[o + 4] = x; a[o + 5] = y; a[o + 6] = c; a[o + 7] = LONG_AGO
            val born = if (stay) LONG_AGO else if (quick) t0 else if (solved) t0 + turn else if (how == Did.CLEARED) t0 + min(0.30f, leaveSeconds * 0.35f) else t0
            a[o + 3] = if (solved && !quick) born else LONG_AGO
            a[o + 8] = glyph.toFloat(); a[o + 9] = -1f; a[o + 10] = LONG_AGO; a[o + 11] = born
            a[o + 15] = rnd()
        }
        a[o + 12] = 0f; a[o + 13] = 0f; a[o + 14] = 0f
    }

    /** [many] 0: quietly, by itself; [UP]: quietly, upwards. */
    private fun leave(from: FloatArray, i: Int, t: Float, turn: Int, many: Int) {
        val q = i * FLOATS
        // One that has not appeared yet need not leave.
        if (from[q + 11] > t || leaving >= LEAVING) return
        val o = leaving++ * FLOATS
        System.arraycopy(from, q, gone, o, FLOATS)
        gone[o + 12] = t; gone[o + 13] = turn.toFloat(); gone[o + 14] = many.toFloat()
        dirty = true
    }

    /** The same easing as in engine/digits.glsl. */
    private fun travel(t: Float): Float { val x = (t / 0.22f).coerceIn(0f, 1f) - 1f; return 1f + x * x * (2.1f * x + 1.1f) }
    private fun rnd(): Float { random = random * 1_103_515_245 + 12_345; return ((random ushr 12) and 0xFFFF) / 65536f }

    private fun shift(by: Float) {
        solvedAt = max(solvedAt - by, LONG_AGO)
        for ((a, n) in arrayOf(now to live, gone to leaving)) for (i in 0 until n) for (k in TIMES) { val o = i * FLOATS + k; if (k == 12 && a[o] == 0f) continue; a[o] = max(a[o] - by, LONG_AGO) }
        dirty = true
    }

    // ---- drawing --------------------------------------------------------------------------------------------------

    /** [back]: the vertex array to leave bound. */
    fun upload(back: Int) {
        if (vbo == 0) {
            vbo = Gl.buffer(); vaoGone = Gl.vertexArray(); vaoLive = Gl.vertexArray(); dirty = true
            GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, vbo)
            for ((v, from) in arrayOf(vaoGone to 0, vaoLive to LIVE_AT)) {
                GLES30.glBindVertexArray(v)
                for (a in 0..3) { GLES30.glEnableVertexAttribArray(a); GLES30.glVertexAttribPointer(a, 4, GLES30.GL_FLOAT, false, FLOATS * 4, from + a * 16); GLES30.glVertexAttribDivisor(a, 1) }
            }
            GLES30.glBindVertexArray(back)
        }
        if (!dirty) return
        dirty = false
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, vbo)
        // A new piece of memory each time: the GPU may still be reading the last one.
        GLES30.glBufferData(GLES30.GL_ARRAY_BUFFER, LIVE_AT + max(64, live) * FLOATS * 4, null, GLES30.GL_DYNAMIC_DRAW)
        if (leaving > 0) { floats.position(0); floats.put(gone, 0, leaving * FLOATS); bytes.position(0); GLES30.glBufferSubData(GLES30.GL_ARRAY_BUFFER, 0, leaving * FLOATS * 4, bytes) }
        if (live > 0) { floats.position(0); floats.put(now, 0, live * FLOATS); bytes.position(0); GLES30.glBufferSubData(GLES30.GL_ARRAY_BUFFER, LIVE_AT, live * FLOATS * 4, bytes) }
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, 0)
    }

    /** Draws with the program in use: the leaving figures ([pieces] quads each) or those that stay. Leaves [back] bound. */
    fun draw(out: Boolean, pieces: Int, back: Int) {
        val n = if (out) leaving else live
        if (n == 0) return
        GLES30.glBindVertexArray(if (out) vaoGone else vaoLive)
        if (pieces > 0) GLES30.glDrawArraysInstanced(GLES30.GL_TRIANGLES, 0, 6 * pieces, n) else GLES30.glDrawArraysInstanced(GLES30.GL_TRIANGLE_STRIP, 0, 4, n)
        GLES30.glBindVertexArray(back)
    }

    fun release() { Gl.deleteBuffer(vbo); Gl.deleteVertexArray(vaoGone); Gl.deleteVertexArray(vaoLive); vbo = 0 }

    /** From an id to its place among the old figures. */
    private class Index {
        private val keys = LongArray(SIZE); private val at = IntArray(SIZE) { -1 }
        fun clear() = at.fill(-1)
        private fun slot(k: Long): Int { val x = k * -0x61c8864680b583ebL; return (x ushr 51).toInt() and (SIZE - 1) }
        fun put(k: Long, i: Int) { var s = slot(k); while (at[s] >= 0) s = (s + 1) and (SIZE - 1); keys[s] = k; at[s] = i }
        fun get(k: Long): Int { var s = slot(k); while (at[s] >= 0) { if (keys[s] == k) return at[s]; s = (s + 1) and (SIZE - 1) }; return -1 }
        private companion object { const val SIZE = 8192 }
    }

    companion object {
        /** Figures drawn at most, there and leaving. */
        const val MOST = 4096
        const val LEAVING = 2048
        /** For [leave]: the figures make room for a new number. The shader knows it by this. */
        const val UP = -1
        const val FLOATS = 16
        private const val LIVE_AT = LEAVING * FLOATS * 4
        private const val DIGIT = 0; private const val COMMA = 1; private const val POINT = 2; private const val MINUS = 3; private const val DOTS = 4
        private const val TAKEN = Long.MIN_VALUE
        private const val LONG_AGO = -1e4f
        /** Seconds between two results from which on they no longer slam in. */
        private const val QUICK = 0.30f
        /** Rows beyond the box that are there already, in caps. */
        private const val EDGE = 0.6f
        /** Which of a figure's numbers are times. */
        private val TIMES = intArrayOf(3, 7, 10, 11, 12)
    }
}
