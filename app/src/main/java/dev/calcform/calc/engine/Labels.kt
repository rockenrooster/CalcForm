package dev.calcform.calc.engine

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.opengl.GLES30
import android.os.Handler
import android.os.HandlerThread
import dev.calcform.calc.R
import dev.calcform.calc.core.Box
import dev.calcform.calc.core.Layout
import dev.calcform.calc.core.Words
import dev.calcform.calc.math.Answer
import dev.calcform.calc.math.Names
import dev.calcform.calc.math.Trouble
import dev.calcform.calc.styles.LabelFont
import java.nio.ByteBuffer
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.ceil
import kotlin.math.min

/**
 * The words around the number: the step above it, below it its name and something about it, and the banner of a new name of
 * size. Drawn by the system's text engine when they change, tinted by the style. That takes several milliseconds a line, so
 * a thread of its own does it, and the words follow the number a frame or two later. Everything else: render thread only.
 */
internal class Labels(private val context: Context) {
    /** A line that has been drawn and only needs to be brought to the GPU. */
    private class Picture(val buf: ByteBuffer?, val stride: Int, val w: Int, val h: Int, val pad: Float)
    private class Line(val fades: Boolean) {
        var text = ""; var stale = true
        val done = AtomicReference<Picture?>()
        /** Which of the orders given for this line counts: a later one makes the ones before it void. */
        @Volatile var order = 0
        var tex = 0; var w = 0; var h = 0
        var oldTex = 0; var oldW = 0; var oldH = 0
        var fade = 1f
        /** Empty border around the words, for their halo. */
        var pad = 0f
    }

    private val step = Line(false); private val name = Line(true); private val fact = Line(true); private val banner = Line(false)
    private val lines = arrayOf(step, name, fact, banner)
    private val thread = HandlerThread("cf-words").apply { start() }
    private val handler = Handler(thread.looper)
    /** The words' thread only. */
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG)
    private var font: LabelFont? = null
    private var layout: Layout? = null
    private var type = 1f
    /** The banner stands on whatever the style has there: it brings a dark (or light) edge of its own. */
    private val strong = FloatArray(4)

    fun show(a: Answer) {
        say(step, Words.step(a.sheet))
        when (a.sheet.trouble) {
            Trouble.ZERO_DIVIDE -> { say(name, context.getString(R.string.no_zero_divide)); say(fact, context.getString(R.string.no_zero_divide_why)) }
            Trouble.TOO_BIG -> { say(name, context.getString(R.string.too_big)); say(fact, context.getString(R.string.too_big_why)) }
            Trouble.NONE -> {
                val n = a.sheet.shown.count
                // Words for a number of ten digits or more say how long it is as well.
                say(name, if (a.sheet.shown.value.isZero && a.sheet.shown.count == 1L) "" else a.name)
                say(fact, a.fact ?: if (n >= 100) context.getString(R.string.digits, "%,d".format(java.util.Locale.US, n)) else "")
            }
        }
        if (a.reached > 0) say(banner, Names.banner(a.reached).uppercase() + "!")
    }

    private fun say(l: Line, s: String) { if (l.text != s) { l.text = s; l.stale = true } }

    fun update(dt: Float, f: LabelFont, l: Layout, typeScale: Float) {
        if (f !== font || l !== layout || typeScale != type) { font = f; layout = l; type = typeScale; for (x in lines) { x.stale = true; x.fade = 1f } }
        val dp = l.px * typeScale.coerceIn(0.9f, 1.35f)
        val roomy = l.note.h / l.px > 34f
        if (step.stale) set(step, f, min(19f * dp, l.line.h * 0.72f), l.line.w)
        if (name.stale) set(name, f, if (roomy) min(17f * dp, l.note.h * 0.42f) else l.note.h * 0.74f, l.note.w)
        if (fact.stale) { if (!roomy) fact.text = ""; set(fact, f, min(14f * dp, l.note.h * 0.34f), l.note.w) }
        if (banner.stale) set(banner, f, min(46f * dp, l.w * 0.125f), l.number.w * 0.96f)
        for (x in lines) x.done.getAndSet(null)?.let { take(x, it) }
        for (x in lines) if (x.fade < 1f) { x.fade = min(1f, x.fade + dt / 0.22f); if (x.fade >= 1f) { Gl.deleteTexture(x.oldTex); x.oldTex = 0 } }
    }

    /** Draws everything with the label program (blending is on, premultiplied). [party]: seconds since a new name of size. */
    fun draw(p: Program, ink: FloatArray, dim: FloatArray, halo: FloatArray, party: Float, veil: Float) {
        val l = layout ?: return
        halo.copyInto(strong); strong[3] = 2.2f
        val roomy = l.note.h / l.px > 34f
        val show = 1f - 0.7f * veil
        // While the banner is up, the words below it step aside.
        val up = if (party < PARTY) smoothstep(0f, 0.08f, party) * (1f - smoothstep(PARTY - 0.3f, PARTY, party)) else 0f
        line(p, step, l, l.line, 0.5f, dim, halo, show)
        line(p, name, l, l.note, if (!roomy) 0.5f else if (fact.text.isEmpty()) 0.5f else 0.24f, ink, halo, show * (1f - up))
        line(p, fact, l, l.note, 0.76f, dim, halo, show * (1f - up))
        if (up > 0.004f && banner.tex != 0) {
            val t = party / 0.35f; val x = t.coerceIn(0f, 1f) - 1f
            val s = (1f + x * x * (3.2f * x + 2.2f)) * (1f + 0.03f * kotlin.math.sin(party * 9f))
            val w = banner.w * s; val h = banner.h * s
            quad(p, banner.tex, l.note.cx - w * 0.5f, l.note.cy - h * 0.5f, w, h, l.h, ink, strong, up * show)
        }
    }

    /** [at]: how far down in its box, 0..1. Right-aligned like the number. */
    private fun line(p: Program, x: Line, l: Layout, b: Box, at: Float, ink: FloatArray, halo: FloatArray, alpha: Float) {
        if (alpha < 0.004f) return
        val cy = b.top + b.h * at
        if (x.oldTex != 0) quad(p, x.oldTex, b.right - x.oldW + x.pad, cy - x.oldH * 0.5f, x.oldW.toFloat(), x.oldH.toFloat(), l.h, ink, halo, alpha * (1f - x.fade))
        if (x.tex != 0) quad(p, x.tex, b.right - x.w + x.pad, cy - x.h * 0.5f, x.w.toFloat(), x.h.toFloat(), l.h, ink, halo, alpha * x.fade)
    }

    private fun quad(p: Program, tex: Int, x: Float, y: Float, w: Float, h: Float, screenH: Int, ink: FloatArray, halo: FloatArray, a: Float) {
        Gl.bind(Units.SRC, tex)
        p.a.set(x, screenH - y - h, w, h)
        p.b.set(ink[0], ink[1], ink[2], ink[3] * a)
        p.c.set(halo[0], halo[1], halo[2], halo[3])
        GLES30.glDrawArrays(GLES30.GL_TRIANGLE_STRIP, 0, 4)
    }

    private fun set(l: Line, font: LabelFont, sizePx: Float, maxW: Float) {
        l.stale = false
        val text = if (font.caps) l.text.uppercase() else l.text; val weight = if (l === banner) 900 else font.weight
        val order = ++l.order
        handler.post { if (l.order == order) { val p = draw(text, font, weight, sizePx, maxW); if (l.order == order) l.done.set(p) } }
    }

    /** On the words' thread. */
    private fun draw(text: String, font: LabelFont, weight: Int, sizePx: Float, maxW: Float): Picture {
        if (text.isEmpty()) return Picture(null, 0, 0, 0, 0f)
        paint.typeface = Typeface.create(Typeface.create(font.family, Typeface.NORMAL), weight, font.italic)
        paint.textSize = sizePx
        paint.letterSpacing = font.tracking
        val wide = paint.measureText(text)
        if (wide > maxW) paint.textSize = sizePx * maxW / wide
        val m = paint.fontMetrics
        val pad = ceil(sizePx * 0.8f)
        val w = ceil(paint.measureText(text) + 2 * pad).toInt().coerceAtLeast(1); val h = ceil(m.descent - m.ascent + 2 * pad * 0.6f).toInt().coerceAtLeast(1)
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ALPHA_8)
        Canvas(bmp).drawText(text, pad + font.tracking * paint.textSize * 0.5f, pad * 0.6f - m.ascent, paint)
        val buf = Gl.direct(bmp.rowBytes * h)
        bmp.copyPixelsToBuffer(buf)
        buf.position(0)
        val stride = bmp.rowBytes
        bmp.recycle()
        return Picture(buf, stride, w, h, pad)
    }

    private fun take(l: Line, p: Picture) {
        Gl.deleteTexture(l.oldTex); l.oldTex = 0
        if (l.fades && l.fade >= 1f) { l.oldTex = l.tex; l.oldW = l.w; l.oldH = l.h; l.fade = 0f } else Gl.deleteTexture(l.tex)
        l.tex = 0; l.w = p.w; l.h = p.h; l.pad = p.pad
        val buf = p.buf ?: return
        GLES30.glPixelStorei(GLES30.GL_UNPACK_ROW_LENGTH, p.stride)
        l.tex = Gl.dataTexture(p.w, p.h, GLES30.GL_R8, GLES30.GL_RED, GLES30.GL_UNSIGNED_BYTE, buf, mips = true)
        GLES30.glPixelStorei(GLES30.GL_UNPACK_ROW_LENGTH, 0)
    }

    fun release() {
        thread.quitSafely()
        for (l in lines) { l.order++; Gl.deleteTexture(l.tex); Gl.deleteTexture(l.oldTex); l.tex = 0; l.oldTex = 0; l.fade = 1f }
    }

    /** The context is dead, the textures with it. */
    fun abandon() { thread.quitSafely() }

    companion object {
        /** Seconds a banner stays. */
        const val PARTY = 1.9f
    }
}
