package dev.calcform.calc.math

import java.math.BigDecimal
import java.math.BigInteger
import java.util.Random
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class BigTest {
    private val rnd = Random(42)
    private fun digits(n: Int): String = buildString { append('1' + rnd.nextInt(9)); repeat(n - 1) { append(if (rnd.nextInt(12) == 0) "0".repeat(1) else ('0' + rnd.nextInt(10)).toString()) } }
    private fun decimal(n: Int): String {
        val s = digits(n); val k = rnd.nextInt(n + 1)
        return (if (rnd.nextBoolean()) "-" else "") + when (rnd.nextInt(4)) { 0 -> s; 1 -> s + "0".repeat(rnd.nextInt(30)); 2 -> "0." + "0".repeat(rnd.nextInt(20)) + s; else -> if (k == 0 || k == n) s else s.substring(0, k) + "." + s.substring(k) }
    }
    private fun plain(d: BigDecimal): String = if (d.signum() == 0) "0" else d.stripTrailingZeros().toPlainString()

    @Test fun parsesAndPrints() {
        for (s in listOf("0", "7", "-7", "1000000000", "999999999", "123456789012345678901234567890", "0.1", "-0.000000000000000001", "1234.5678", "100000000000000000000000000000.00000000001")) assertEquals(s, Big.parse(s).toString())
        assertEquals("7", Big.parse("7.").toString()); assertEquals("0.5", Big.parse(".5").toString()); assertEquals("12.5", Big.parse("0012.500").toString()); assertEquals("0", Big.parse("-0.00").toString())
        repeat(500) { val s = decimal(1 + rnd.nextInt(60)); assertEquals(plain(BigDecimal(s)), Big.parse(s).toString()) }
    }

    @Test fun places() {
        val x = Big.parse("1204.057")
        assertEquals(3L, x.top); assertEquals(-3L, x.low); assertEquals(4L, x.whole); assertEquals(3L, x.part)
        assertEquals("1204057", (3 downTo -3).joinToString("") { x.digit(it.toLong()).toString() }); assertEquals(0, x.digit(9)); assertEquals(0, x.digit(-12))
        assertEquals(1L, Big.parse("0.04").whole); assertEquals(-2L, Big.parse("0.04").top)
    }

    @Test fun addsAndMultiplies() = repeat(2000) {
        val a = decimal(1 + rnd.nextInt(80)); val b = decimal(1 + rnd.nextInt(80)); val x = BigDecimal(a); val y = BigDecimal(b)
        assertEquals("$a + $b", plain(x + y), (Big.parse(a) + Big.parse(b)).toString())
        assertEquals("$a - $b", plain(x - y), (Big.parse(a) - Big.parse(b)).toString())
        assertEquals("$a * $b", plain(x * y), (Big.parse(a) * Big.parse(b)).toString())
        assertEquals("$a ? $b", x.compareTo(y), Big.parse(a).compareTo(Big.parse(b)))
        val k = rnd.nextInt(40) - 20
        assertEquals(plain(x.movePointRight(k)), Big.parse(a).shift(k.toLong()).toString())
        assertEquals(plain(x.setScale(-k, java.math.RoundingMode.HALF_UP)), Big.parse(a).round(k.toLong()).toString())
        assertEquals(plain(x.setScale(-k, java.math.RoundingMode.DOWN)), Big.parse(a).cut(k.toLong()).toString())
    }

    /** Long products go through the transform; every size class once. */
    @Test fun multipliesLongNumbers() {
        for (n in listOf(300, 900, 2000, 5000, 9000, 40_000, 150_000, 400_000)) {
            val a = digits(n); val b = digits(n * 2 / 3 + 1)
            val x = Big.parse(a); val y = Big.parse(b)
            assertTrue("$n", (x * y) == Big.parse((BigInteger(a) * BigInteger(b)).toString()))
            assertTrue("$n squared", (x * x) == Big.parse(BigInteger(a).pow(2).toString()))
        }
        val nines = "9".repeat(100_000)
        assertTrue(Big.parse(nines) * Big.parse(nines) == Big.parse(BigInteger(nines).pow(2).toString()))
    }

    @Test fun dividesWholeNumbers() {
        fun check(a: String, b: String) {
            val x = BigInteger(a); val y = BigInteger(b); val p = Mag.divRem(Big.parse(a).limbs(), Big.parse(b).limbs())
            assertTrue("${a.length} / ${b.length}", Big.make(1, p.q, 0) == Big.parse(x.divide(y).toString()) && Big.make(1, p.r, 0) == Big.parse(x.mod(y).toString()))
        }
        repeat(1500) { check(digits(1 + rnd.nextInt(120)), digits(1 + rnd.nextInt(70))) }
        repeat(200) { val k = rnd.nextInt(60); check("9".repeat(20 + k) + "0".repeat(rnd.nextInt(40)), "9".repeat(10 + rnd.nextInt(30))) }
        check(digits(40_000), digits(9_000)); check(digits(40_000), digits(20_000)); check(digits(33_000), digits(30_000)); check(digits(60_000), digits(4_000)); check("1" + "0".repeat(50_000), digits(20_000))
        check(digits(90_000), "1" + "0".repeat(27_000) + "7"); check("9".repeat(70_000), "9".repeat(31_111))
    }

    @Test fun fractionsStayExact() {
        fun n(s: String) = Num.parse(s)
        assertEquals(n("1"), n("1") / n("3") * n("3"))
        assertEquals(n("0.5"), n("1") / n("2")); assertEquals("0.125", (n("1") / n("8")).toString()); assertEquals("0.0001", (n("1") / n("10000")).toString())
        assertEquals("1/3", (n("1") / n("3")).toString()); assertEquals("-2.5/3", (n("-5") / n("6")).toString())
        assertEquals("1", (n("1") / n("3") + n("2") / n("3")).toString()); assertEquals("10", (n("10") / n("7") * n("7")).toString())
        assertEquals("0.3333333333333333", (n("1") / n("3")).decimal(16).toString()); assertEquals("0.6666666666666667", (n("2") / n("3")).decimal(16).toString())
        assertEquals("3.142857142857143", (n("22") / n("7")).decimal(16).toString()); assertEquals("1763668414462081127.1429", (n("12345678901234567890") / n("7")).decimal(16).toString())
        assertEquals("0.00003333333333333333", (n("1") / n("30000")).decimal(16).toString()); assertEquals("33.333333333333333", (n("100") / n("3")).decimal(17).toString())
        var x = n("7"); repeat(60) { x = x / n("2") }; assertEquals(plain(BigDecimal(7).divide(BigDecimal(2).pow(60))), x.toString())
        x = n("1"); repeat(300) { x = x / n("7") }; repeat(300) { x = x * n("7") }; assertEquals("1", x.toString())
        val big = Num.of(Big.parse(digits(3000))); assertEquals("1", (big / big).toString()); assertEquals(big, Num.of(1) / (Num.of(1) / big))
        assertEquals("0.2", (n("1") / (n("1") / n("0.2"))).toString())
    }

    /** The longest divisors that are kept exact, and nothing about them that cancels: the most work one press can be. */
    @Test fun longFractionsStayExact() {
        val a = Num.of(Big.parse(digits(3500))); val b = Num.of(Big.parse(digits(3400) + "7")); val c = Num.of(Big.parse(digits(40)))
        repeat(20) { a / b }
        val t0 = System.nanoTime(); val q = a / b; val t1 = System.nanoTime(); val r = q * c; val t2 = System.nanoTime()
        assertTrue(q.endless); assertEquals(a, q * b); assertEquals(q, r / c); assertEquals(a * a, (q * b) * (b * q))
        println("3,500 digits: divide %.1f ms, multiply %.1f ms".format((t1 - t0) / 1e6, (t2 - t1) / 1e6))
        // A step repeated far longer than anybody holds a key, and all the way back.
        val seven = Num.of(7); var x = Num.of(1); repeat(4000) { x /= seven }; repeat(4000) { x *= seven }; assertEquals(Num.of(1), x)
    }

    @Test fun randomFractions() = repeat(800) {
        val a = decimal(1 + rnd.nextInt(25)); val b = decimal(1 + rnd.nextInt(12)); val c = decimal(1 + rnd.nextInt(12))
        if (BigDecimal(b).signum() == 0 || BigDecimal(c).signum() == 0) return@repeat
        val q = Num.parse(a) / Num.parse(b)
        assertEquals(Num.parse(a), q * Num.parse(b))
        assertEquals(q, q / Num.parse(c) * Num.parse(c)); assertEquals(q, q + Num.parse(c) / Num.parse(b) - Num.parse(c) / Num.parse(b))
        val e = BigDecimal(a).divide(BigDecimal(b), 120, java.math.RoundingMode.HALF_UP)
        val got = BigDecimal(q.decimal(20).toString())
        assertTrue("$a / $b = $got, not $e", (got - e).abs() <= BigDecimal.ONE.movePointLeft(20 - e.precision() + e.scale()).max(BigDecimal.ONE.movePointLeft(4)))
    }
}
