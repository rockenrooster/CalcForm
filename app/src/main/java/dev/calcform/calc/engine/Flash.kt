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
    private val half = Target("meter, first step"); private val meter = Target("meter")
    private var now = Target("limit a"); private var last = Target("limit b")
    private var fresh = true
    /** For Units.LIMIT. */
    val tex: Int get() = now.tex

    /** Another style, or the first frame: what was bright before says nothing any more. */
    fun reset() { fresh = true }

    /** Expects the stage and its glow at their units. */
    fun draw(post: PostSpec, norm: Float, dt: Float, tokens: Float) {
        half.ensure(32, 64, Gl.RGBA16F); meter.ensure(4, 8, Gl.RGBA16F); now.ensure(4, 9, Gl.RGBA16F); if (!last.ensure(4, 9, Gl.RGBA16F)) return
        val m = programs.engine("meter")
        m.use(); half.bind()
        m.px.set(1f)
        m["uPostA"].set(post.exposure, 1f, 0f, 0f); m["uPostB"].set(0f, 0f, 0f, post.bloom * norm)
        m.a.set(32f, 64f, 1f, 0f)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        meter.bind(); Gl.bind(Units.SRC, half.tex); m.a.set(4f, 8f, 0f, 0f)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        val t = now; now = last; last = t
        val l = programs.engine("limit")
        l.use(); now.bind()
        Gl.bind(Units.SRC, meter.tex); Gl.bind(Units.LIMIT, last.tex)
        l.a.set(dt, if (fresh) 1f else 0f, tokens, 0f)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        fresh = false
    }

    fun release() { half.release(); meter.release(); now.release(); last.release(); fresh = true }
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

    /** Takes the numbers asked for last time and asks for new ones. */
    fun report() {
        if (now.fbo == 0) return
        if (pbo == 0) { pbo = Gl.buffer(); GLES30.glBindBuffer(GLES30.GL_PIXEL_PACK_BUFFER, pbo); GLES30.glBufferData(GLES30.GL_PIXEL_PACK_BUFFER, 4 * 8 * 16, null, GLES30.GL_STREAM_READ) }
        GLES30.glBindBuffer(GLES30.GL_PIXEL_PACK_BUFFER, pbo)
        if (asked) (GLES30.glMapBufferRange(GLES30.GL_PIXEL_PACK_BUFFER, 0, 4 * 8 * 16, GLES30.GL_MAP_READ_BIT) as? ByteBuffer)?.let { b ->
            val f = b.order(ByteOrder.nativeOrder()).asFloatBuffer()
            worst = 0; brightest = 0f
            for (i in 0 until 32) { worst = max(worst, f.get(i * 4 + 1).toInt()); brightest = max(brightest, f.get(i * 4 + 2)) }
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
