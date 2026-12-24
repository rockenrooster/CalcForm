package dev.calcform.calc.engine

import android.opengl.GLES30
import dev.calcform.calc.core.Layout
import dev.calcform.calc.math.Key
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max

/**
 * The finished picture of every key at rest, each in a cell of one texture. Painting all keys costs more than everything else
 * on the screen together; taking them from here costs next to nothing. A key is painted anew when the light on it has
 * changed (the phone was tilted), a few of them a frame.
 */
internal class KeyCache {
    val target = Target("keys")
    private val cellW = FloatArray(Frame.KEYS); private val cellH = FloatArray(Frame.KEYS)
    private val stale = BooleanArray(Frame.KEYS) { true }
    private val tiltX = FloatArray(Frame.KEYS); private val tiltY = FloatArray(Frame.KEYS)
    private var look: Look? = null; private var layout: Layout? = null
    private var turn = 0

    /** Gives every key its cell. True: nothing in it is of any use yet. */
    fun set(look: Look, layout: Layout, f: Frame): Boolean {
        if (look === this.look && layout === this.layout) return false
        this.look = look; this.layout = layout
        val m = look.pad.margin * layout.px; val d = f.data
        val wide = max(1024, ceil(layout.cells[Key.EQUALS.ordinal].w + 2 * m).toInt() + 4)
        // Shelves: as many as fit beside each other, = last because it is the largest. Every cell keeps the fraction of a pixel its key stands at.
        var x = 1; var y = 1; var shelf = 0
        for (i in order) {
            val o = (Frame.KEY_BOX + i) * 4
            val w = 2 * (d[o + 2] + m); val h = 2 * (d[o + 3] + m)
            val fx = (d[o] - d[o + 2] - m).let { it - floor(it) }; val fy = (d[o + 1] - d[o + 3] - m).let { it - floor(it) }
            val cw = ceil(w + fx).toInt() + 2; val ch = ceil(h + fy).toInt() + 2
            if (x + cw > wide) { x = 1; y += shelf; shelf = 0 }
            f.put(Frame.CELL + i, x + fx, y + fy, 0f, 0f); cellW[i] = w; cellH[i] = h
            x += cw; shelf = max(shelf, ch)
        }
        target.ensure(wide, y + shelf + 1, Gl.SRGB8)
        for (i in 0 until Frame.KEYS) { val o = (Frame.CELL + i) * 4; f.data[o + 2] = 1f / target.w; f.data[o + 3] = 1f / target.h }
        target.clear(0f, 0f, 0f, 0f)
        stale.fill(true)
        return true
    }

    /** Paints what has to be painted: [all] of it, or a few keys; [always] a few, because what lies behind the glass moves slowly. [draw] draws the key it is given with everything set up. */
    fun refresh(f: Frame, all: Boolean, always: Boolean, draw: (Int, Float, Float) -> Unit) {
        val tx = f.data[Frame.TILT * 4]; val ty = f.data[Frame.TILT * 4 + 1]
        var left = if (all) Frame.KEYS else PER_FRAME
        var bound = false
        val from = turn
        for (n in 0 until Frame.KEYS) {
            val i = (from + n) % Frame.KEYS
            if (f.data[(Frame.KEY_BOX + i) * 4 + 2] < 1f) continue                // not there (Layout.big)
            if (!stale[i] && !always && abs(tx - tiltX[i]) < 0.03f && abs(ty - tiltY[i]) < 0.03f) continue
            if (!bound) { target.bind(discard = false); GLES30.glEnable(GLES30.GL_SCISSOR_TEST); bound = true }
            val c = (Frame.CELL + i) * 4; val b = (Frame.KEY_BOX + i) * 4
            GLES30.glScissor(f.data[c].toInt() - 1, f.data[c + 1].toInt() - 1, ceil(cellW[i]).toInt() + 3, ceil(cellH[i]).toInt() + 3)
            GLES30.glClearColor(0f, 0f, 0f, 0f); GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
            // Where on the screen the cell's texture begins: what the key shows of the world is what lies behind it.
            draw(i, f.data[b] - cellW[i] * 0.5f - f.data[c], f.data[b + 1] - cellH[i] * 0.5f - f.data[c + 1])
            stale[i] = false; tiltX[i] = tx; tiltY[i] = ty; turn = i + 1
            if (--left <= 0) break
        }
        if (bound) GLES30.glDisable(GLES30.GL_SCISSOR_TEST)
    }

    /** Everything has to be painted anew, a little at a time (the world behind the keys has changed). */
    fun age() = stale.fill(true)

    fun release() { target.release(); look = null; layout = null }

    private companion object {
        const val PER_FRAME = 2
        val order = (0 until Frame.KEYS).sortedBy { it == Key.EQUALS.ordinal }
    }
}
