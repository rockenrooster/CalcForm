package dev.calcform.calc.engine

import dev.calcform.calc.math.Big
import dev.calcform.calc.math.Shown
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class FitTest {
    private val m = Metrics(FloatArray(14) { when (it) { GlyphAtlas.COMMA, GlyphAtlas.POINT -> 0.18f; GlyphAtlas.DOTS -> 0.64f; else -> 0.6f } }, 0.09f, 0.34f, 1.46f)
    private fun n(whole: Long, part: Long = 0, negative: Boolean = false, endless: Boolean = false) = Shown(Big.ONE.shift(whole - 1), negative, part, part > 0, endless)
    /** The number's box on the Moto, on a small screen and on a tablet, in dp. */
    private val rooms = listOf(400f to 260f, 330f to 150f, 280f to 70f, 780f to 640f)
    private val px = 2.5f

    @Test fun oneLineThenRowsThenScrolling() {
        val (w, h) = 400f * px to 260f * px
        assertEquals(96f * px, Fit.of(n(1), m, w, h, px).cap, 0.5f); assertTrue(Fit.of(n(15), m, w, h, px).oneLine)
        assertTrue(Fit.of(n(1, 16, endless = true), m, w, h, px).oneLine)
        for (d in listOf(30L, 100L, 300L, 700L)) { val f = Fit.of(n(d), m, w, h, px); assertTrue("$d", !f.oneLine && f.scroll == 0.0 && f.cap >= 10.5f * px) }
        for (d in listOf(5_000L, 1_000_000L, 100_000_000L, 1_900_000_000L)) { val f = Fit.of(n(d), m, w, h, px); assertTrue("$d", f.scroll > 0.0); assertEquals(10.5f * px, f.cap, 0.01f); assertEquals((f.rows - 1) * (1.46 * f.cap) + f.cap - h, f.scroll, f.scroll * 1e-5 + 1) }
    }

    @Test fun alwaysFits() {
        for ((rw, rh) in rooms) for (d in 1L..1200L) for (s in listOf(n(d), n(d, negative = true), n(d, 16, endless = true), n(1, d), n(1, d, true, true))) {
            val f = Fit.of(s, m, rw * px, rh * px, px); val what = "${s.whole}.${s.part} in $rw x $rh"
            assertTrue("$what: ${f.width / px} wide", f.width <= rw * px + 0.5f); assertTrue("$what: ${f.height / px} high", f.height <= rh * px + 0.5f)
            assertTrue("$what: ${f.cap / px} high figures", f.cap >= 10.4f * px || f.oneLine)
            if (!f.oneLine) { val groups = Fit.groups(s); assertTrue(what, f.rows * f.perRow >= groups && (f.rows - 1) * f.perRow < groups) }
        }
    }

    /** More digits never make larger figures, as long as they stand in rows. */
    @Test fun shrinksEvenly() {
        var last = Float.MAX_VALUE
        for (d in 25L..3000L) { val f = Fit.of(n(d), m, 1000f, 650f, px); assertTrue("$d", f.cap <= last + 0.01f); last = f.cap }
    }
}
