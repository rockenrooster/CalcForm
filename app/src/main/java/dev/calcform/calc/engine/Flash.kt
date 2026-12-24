package dev.calcform.calc.engine

import android.opengl.GLES30
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.max

/**
 * The limit on flashes (engine/meter, engine/limit): how bright the finished picture would be is measured in 4 x 8 fields,
 * and what would be a flash too many is held back before it reaches the screen. All of it on the GPU, in the same frame.
 */
internal class Limiter(private val programs: Programs) {
    private var half = Target("meter a"); private var before = Target("meter b"); private val meter = Target("meter")
    private var now = Target("limit a"); private var last = Target("limit b")
    private var fresh = true
    /** For Units.LIMIT. */
    val tex: Int get() = now.tex

    /** Another style, or the first frame: what was bright before says nothing any more. */
    fun reset() { fresh = true }

    /** Expects what the screen would add up at STAGE; leaves STAGE, SCENE, BLOOM and LIMIT to be bound again. */
    fun draw(dt: Float, tokens: Float) {
        val h = half; half = before; before = h
        half.ensure(32, 64, Gl.RGBA16F, Gl.RGBA16F); before.ensure(32, 64, Gl.RGBA16F, Gl.RGBA16F); meter.ensure(8, 8, Gl.RGBA16F, Gl.RGBA16F); now.ensure(8, 17, Gl.RGBA16F); if (!last.ensure(8, 17, Gl.RGBA16F)) return
        val t = now; now = last; last = t
        val m = programs.engine("meter")
        m.use(); half.bind()
        m.a.set(1f, 0f, 0f, 0f)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        // What was really shown one frame ago: its light, and what the limit left of it place by place.
        meter.bind(); m.a.set(0f, 0f, 0f, 0f)
        Gl.bind(Units.SRC, half.tex); Gl.bind(Units.BLOOM, half.tex2); Gl.bind(Units.STAGE, before.tex); Gl.bind(Units.SCENE, before.tex2); Gl.bind(Units.LIMIT, last.tex)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        val l = programs.engine("limit")
        l.use(); now.bind()
        Gl.bind(Units.SRC, meter.tex); Gl.bind(Units.STAGE, meter.tex2); Gl.bind(Units.LIMIT, last.tex)
        l.a.set(dt, if (fresh) 1f else 0f, tokens, 0f)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        fresh = false
    }

    /** Development: turning point, tokens, own gain of all fields (luminance, then red), what their light would be, and what was shown of it one frame ago. */
    fun trace(put: (Float) -> Unit, read: (Int) -> java.nio.FloatBuffer) {
        val a = read(now.fbo); for (k in 0..2) for (i in 0 until 64) put(a.get(i * 4 + k))
        val c = read(meter.fbo); for (i in 0 until 64) put(c.get(i * 4))
        val d = read(-meter.fbo); for (i in 0 until 64) put(d.get(i * 4))
    }

    fun release() { half.release(); before.release(); meter.release(); now.release(); last.release(); fresh = true }
}

/**
 * Development: counts what the limit lets through, on the finished picture itself. That is drawn once more, a quarter of the
 * size (copying the screen's buffer would halve the frame rate), shrunk to 4 x 8 and judged there (engine/count.glsl). The
 * result is asked for once per report and looked at when the next one is due: nobody ever waits for it.
 */
internal class FlashMeter(private val programs: Programs) {
    /** The finished picture goes in here first. */
    val copy = Target("flash copy")
    private val half = Target("flash half"); private val small = Target("flash small")
    private var now = Target("flash count a"); private var last = Target("flash count b")
    private var pbo = 0
    private var asked = false; private var begin = 2f
    /** From the last report but one to the last: the most flashes in any second, and how bright the whole picture was at most. */
    var worst = 0; private set
    /** Where that was: column, row from below. */
    var where = ""; private set
    var brightest = 0f; private set

    /** When [copy] has been drawn. [seconds]: real time; [encoded]: the shaders did what the screen's buffer usually does. */
    fun frame(seconds: Double, encoded: Boolean) {
        half.ensure(32, 64, Gl.RGBA16F); small.ensure(4, 8, Gl.RGBA16F)
        now.ensure(4, 8, GLES30.GL_RGBA32F, GLES30.GL_RGBA32F); if (!last.ensure(4, 8, GLES30.GL_RGBA32F, GLES30.GL_RGBA32F)) return
        GLES30.glDisable(GLES30.GL_BLEND)
        val p = programs.engine("shrink"); p.use()
        half.bind(); Gl.bind(Units.SRC, copy.tex); p.a.set(32f, 64f, 1f, if (encoded) 1f else 0f); GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        small.bind(); Gl.bind(Units.SRC, half.tex); p.a.set(4f, 8f, 0f, 0f); GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        val t = now; now = last; last = t
        val c = programs.engine("count"); c.use()
        now.bind(); Gl.bind(Units.SRC, small.tex); Gl.bind(Units.STAGE, last.tex); Gl.bind(Units.SCENE, last.tex2)
        c.a.set((seconds % 4096.0).toFloat(), begin, 0f, 0f)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        begin = 0f
    }

    private val pixels: ByteBuffer by lazy { ByteBuffer.allocateDirect(8 * 8 * 16).order(ByteOrder.nativeOrder()) }
    private var csv: java.io.PrintWriter? = null
    fun closeTrace() { csv?.close(); csv = null }
    /** Development: what the screen showed in every field, and what [limiter] thought, written down (waits for the GPU): scripts/flashes.py. */
    fun trace(limiter: Limiter, dir: java.io.File, seconds: Double, digits: Long) {
        if (!Dev.trace) return
        fun read(fbo: Int, w: Int): java.nio.FloatBuffer {
            GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, kotlin.math.abs(fbo)); GLES30.glReadBuffer(if (fbo < 0) GLES30.GL_COLOR_ATTACHMENT1 else GLES30.GL_COLOR_ATTACHMENT0)
            pixels.position(0); GLES30.glReadPixels(0, 0, w, 8, GLES30.GL_RGBA, GLES30.GL_FLOAT, pixels); pixels.position(0); return pixels.asFloatBuffer()
        }
        val o = csv ?: java.io.PrintWriter(java.io.File(dir, "dev/flashes.csv").also { it.parentFile?.mkdirs() }).also { csv = it }
        o.print("%.4f,%d".format(java.util.Locale.US, seconds, digits))
        fun put(v: Float) { o.print(','); o.print("%.4f".format(java.util.Locale.US, v)) }
        val a = read(small.fbo, 4); for (k in 0..1) for (i in 0 until 32) put(a.get(i * 4 + k))
        limiter.trace(::put) { read(it, 8) }
        o.println()
        GLES30.glReadBuffer(GLES30.GL_COLOR_ATTACHMENT0); GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0); GLES30.glReadBuffer(GLES30.GL_BACK)
    }

    /** Takes the numbers asked for last time and asks for new ones. */
    fun report() {
        if (now.fbo == 0) return
        if (pbo == 0) { pbo = Gl.buffer(); GLES30.glBindBuffer(GLES30.GL_PIXEL_PACK_BUFFER, pbo); GLES30.glBufferData(GLES30.GL_PIXEL_PACK_BUFFER, 4 * 8 * 16, null, GLES30.GL_STREAM_READ) }
        GLES30.glBindBuffer(GLES30.GL_PIXEL_PACK_BUFFER, pbo)
        if (asked) (GLES30.glMapBufferRange(GLES30.GL_PIXEL_PACK_BUFFER, 0, 4 * 8 * 16, GLES30.GL_MAP_READ_BIT) as? ByteBuffer)?.let { b ->
            val f = b.order(ByteOrder.nativeOrder()).asFloatBuffer()
            worst = 0; brightest = 0f
            for (i in 0 until 32) { val n = f.get(i * 4 + 1).toInt(); if (n > worst) { worst = n; where = "${i % 4},${i / 4}" }; brightest = max(brightest, f.get(i * 4 + 2)) }
            GLES30.glUnmapBuffer(GLES30.GL_PIXEL_PACK_BUFFER)
        }
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, now.fbo)
        GLES30.glReadPixels(0, 0, 4, 8, GLES30.GL_RGBA, GLES30.GL_FLOAT, 0)
        GLES30.glBindBuffer(GLES30.GL_PIXEL_PACK_BUFFER, 0)
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
        asked = true; begin = 1f
    }

    fun release() { for (t in arrayOf(copy, half, small, now, last)) t.release(); Gl.deleteBuffer(pbo); pbo = 0; asked = false; begin = 2f }
}
