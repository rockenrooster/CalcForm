package dev.calcform.calc.math

import java.io.File
import java.util.concurrent.LinkedBlockingQueue
import java.util.concurrent.TimeUnit
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class WorkerTest {
    private val answers = LinkedBlockingQueue<Answer>()
    private val open = ArrayList<Worker>()
    private fun worker(file: File? = null) = Worker(file) { answers.add(it) }.start().also { open.add(it) }
    private fun next(seconds: Long = 20): Answer { val a = answers.poll(seconds, TimeUnit.SECONDS); assertNotNull("no answer in $seconds s", a); return a!! }
    /** Presses one key after the other, as somebody would who waits for each. */
    private fun Worker.type(s: String): Answer {
        var a: Answer? = null
        for (ch in s) { assertTrue(press(when (ch) { in '0'..'9' -> Key.entries[ch - '0']; '*' -> Key.MUL; '=' -> Key.EQUALS; 's' -> Key.SQUARE; 'C' -> Key.CLEAR; '/' -> Key.DIV; else -> error("$ch") })); a = next() }
        return a!!
    }

    @After fun close() { open.forEach { it.close() } }

    @Test fun answersInOrder() {
        val w = worker(); assertEquals("0", next().sheet.shown.text())
        val a = w.type("12*3=="); assertEquals("108", a.sheet.shown.text()); assertEquals("one hundred eight", a.name); assertEquals(2, a.sheet.combo); assertEquals(1L, a.grew)
        assertTrue(a.serial == 7)
        val z = w.type("C5/0="); assertEquals(Trouble.ZERO_DIVIDE, z.sheet.trouble); assertEquals("0", z.sheet.shown.text())
    }

    /** A phone that is busy with something else gets to the keys late. None of them may be lost: 123456*7= is not 123456*=. */
    @Test fun aBusyPhoneLosesNoKey() {
        val w = Worker(null) { Thread.sleep(25); answers.add(it) }.start().also { open.add(it) }; next()
        for (k in listOf(Key.D1, Key.D2, Key.D3, Key.D4, Key.D5, Key.D6, Key.MUL, Key.D7, Key.EQUALS)) assertTrue("$k was refused", w.press(k))
        var a = next(); repeat(8) { a = next() }
        assertEquals("864192", a.sheet.shown.text())
    }

    /** Whoever hammers on = with a long number is not to watch it grow for ever afterwards; and what is typed after AC counts, all of it. */
    @Test fun aLongNumberLetsNothingPileUp() {
        val w = Worker(null) { Thread.sleep(40); answers.add(it) }.start().also { open.add(it) }; next()
        w.type("7s"); repeat(15) { w.type("=") }; w.type("*7="); assertTrue(answers.isEmpty())
        val taken = (1..20).count { w.press(Key.EQUALS) }; assertTrue("$taken were taken", taken in 3..4)
        assertTrue(w.press(Key.CLEAR)); for (k in listOf(Key.D1, Key.D2, Key.D3, Key.D4, Key.D5, Key.D6)) assertTrue("$k was refused", w.press(k))
        var a = next(); while (a.sheet.shown.text() != "123456") a = next(2)
    }

    @Test fun celebratesEachSizeOnce() {
        val w = worker(); next()
        assertEquals(0, w.type("1000*999=").reached); assertEquals(1, w.type("C1000*1000=").reached); assertEquals(2, w.type("=").reached)
        // Typed, not worked out; and after AC it is new again.
        assertEquals(0, w.type("C1000000").reached); assertEquals(1, w.type("C1000*1000=").reached); assertEquals(0, w.type("/2=").reached); assertEquals(0, w.type("*2=").reached)
    }

    /** A sum of seconds: three presses wait, a fourth is refused, AC ends it at once and what comes after is right. */
    @Test fun clearStopsALongSum() {
        val w = worker(); next()
        // Squares until one is so long that the next takes seconds, however fast the machine is.
        w.type("7s"); var n = 0; while (w.took < 700f && n++ < 26) w.type("=")
        val t0 = System.nanoTime(); w.press(Key.EQUALS); while (w.since == 0L && System.nanoTime() - t0 < 5e9) Thread.sleep(1)
        assertTrue(w.press(Key.D1)); assertTrue(w.press(Key.D2)); assertTrue(w.press(Key.D3)); assertFalse(w.press(Key.D4)); assertEquals(4, w.pending)
        Thread.sleep(30)
        val t1 = System.nanoTime(); assertTrue(w.press(Key.CLEAR))
        val a = next(); assertEquals(Did.CLEARED, a.sheet.did); assertEquals("0", a.sheet.shown.text())
        val stop = (System.nanoTime() - t1) / 1e6
        assertTrue("AC took $stop ms", stop < 400)
        assertEquals("63", w.type("9*7=").sheet.shown.text())
        assertNull(answers.poll(200, TimeUnit.MILLISECONDS))
        println("stopped after ${(t1 - t0) / 1_000_000} ms, in ${"%.1f".format(stop)} ms")
    }

    @Test fun comesBackAfterARestart() {
        val f = File.createTempFile("calcform", ".number").apply { delete() }
        try {
            val w = worker(f); next(); w.type("7s"); repeat(17) { w.type("=") }; val a = w.type("*3="); assertTrue(a.sheet.shown.count > 200_000)
            w.flush(); var n = 0; while (!f.isFile && n++ < 200) Thread.sleep(20)
            w.close()
            val v = worker(f); assertEquals(a.sheet.shown.value, next().sheet.shown.value)
            // = still repeats the last step; and the file follows without being asked.
            val b = v.type("="); assertEquals(a.sheet.shown.value * Big.of(3), b.sheet.shown.value); Thread.sleep(1500); v.close()
            val u = worker(f); assertEquals(b.sheet.shown.value, next().sheet.shown.value); u.close()
            f.writeText("damaged"); val x = worker(f); assertEquals("0", next().sheet.shown.text()); assertEquals("4", x.type("2*2=").sheet.shown.text())
        } finally { f.delete(); File(f.path + ".part").delete() }
    }

    @Test fun givesUpBeforeMemoryRunsOut() {
        try { Work.room(Runtime.getRuntime().maxMemory() / 4); error("no") } catch (_: TooBig) { }
        Work.room(1000); Work.room(1 shl 20)
    }
}
