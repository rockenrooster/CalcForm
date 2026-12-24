package dev.calcform.calc.core

import dev.calcform.calc.math.Key
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class LayoutTest {
    private class Screen(val name: String, val w: Int, val h: Int, val px: Float, val top: Float = 0f, val left: Float = 0f, val type: Float = 1f)
    private val screens = listOf(
        Screen("Moto", 1080, 2400, 2.5f, top = 106f), Screen("Moto, as a small phone with large type", 1080, 2400, 2.5f * 1.23f, top = 106f, type = 1.3f), Screen("Pixel 7 Pro", 1440, 3120, 3.5f, top = 140f),
        Screen("small phone", 720, 1280, 2f), Screen("smallest", 480, 800, 1.5f, type = 1.3f), Screen("Moto on its side", 2400, 1080, 2.5f, left = 106f), Screen("small phone on its side", 1280, 720, 2f, type = 1.3f),
        Screen("tablet", 1600, 2560, 2f), Screen("tablet on its side", 2560, 1600, 2f), Screen("half a tablet", 1280, 1600, 2f), Screen("half a phone", 1080, 1180, 2.5f), Screen("square", 1800, 1800, 2.5f))

    @Test fun everythingHasItsPlace() {
        for (s in screens) {
            val l = Layout.of(s.w, s.h, s.px, s.left, s.top, type = s.type); val dp = { x: Float -> x / s.px }
            fun name(k: Int) = "${s.name}: ${Key.entries[k]}"
            for ((i, c) in l.cells.withIndex()) {
                assertTrue(name(i), c.left >= s.left && c.top >= s.top && c.right <= s.w && c.bottom <= s.h)
                assertTrue("${name(i)} is ${dp(c.w)} x ${dp(c.h)} dp", dp(c.w) >= 48 && dp(c.h) >= 42)
                for (j in 0 until i) { val o = l.cells[j]; assertTrue("${name(i)} on ${Key.entries[j]}", c.left >= o.right - 0.01f || o.left >= c.right - 0.01f || c.top >= o.bottom - 0.01f || o.top >= c.bottom - 0.01f) }
                assertEquals(Key.entries[i], l.keyAt(c.cx, c.cy))
            }
            val equals = l.cells[Key.EQUALS.ordinal]
            assertTrue("${s.name}: = is the biggest", l.cells.all { it === equals || it.w * it.h < equals.w * equals.h })
            // Bar, step, number and note one below the other, and none of them on the keys.
            val stack = listOf(l.bar, l.line, l.number, l.note)
            for (b in stack) assertTrue("${s.name}: $b", b.w > 0 && b.h > 0 && b.left >= s.left && b.right <= s.w && b.top >= s.top && b.bottom <= s.h)
            for (i in 1..3) assertTrue(s.name, stack[i].top >= stack[i - 1].bottom)
            for (b in stack) for (c in l.cells) assertTrue("${s.name}: $b on $c", b.right <= c.left + 0.01f || b.bottom <= c.top + 0.01f || b.top >= c.bottom - 0.01f)
            assertTrue("${s.name}: the number has ${dp(l.number.w)} x ${dp(l.number.h)} dp", dp(l.number.w) >= 230 && dp(l.number.h) >= 60)
            assertNull(l.keyAt(l.number.cx, l.number.cy))
        }
    }

    @Test fun rowsAsInThePlan() {
        fun rows(l: Layout) = Key.entries.groupBy { l.cells[it.ordinal].top }.toSortedMap().values.map { r -> r.sortedBy { l.cells[it.ordinal].left } }
        val tall = rows(Layout.of(1080, 2400, 2.5f)); val wide = rows(Layout.of(2400, 1080, 2.5f))
        assertEquals(listOf(Key.CLEAR, Key.BACK, Key.PERCENT, Key.DIV), tall[0]); assertEquals(listOf(Key.SIGN, Key.D0, Key.DOT, Key.SQUARE), tall[4]); assertEquals(listOf(Key.EQUALS), tall[5])
        assertEquals(listOf(Key.D7, Key.D8, Key.D9, Key.DIV, Key.CLEAR, Key.BACK), wide[0]); assertEquals(listOf(Key.D1, Key.D2, Key.D3, Key.SUB, Key.EQUALS), wide[2]); assertEquals(listOf(Key.SIGN, Key.D0, Key.DOT, Key.ADD), wide[3])
    }
}
