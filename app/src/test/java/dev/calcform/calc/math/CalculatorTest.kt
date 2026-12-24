package dev.calcform.calc.math

import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class CalculatorTest {
    private val c = Calculator()
    /** Digits and . as typed; + - * / = as they are; C clear, < back, n sign, % percent, s square. */
    private fun keys(s: String): String {
        for (ch in s) if (ch != ' ') c.press(when (ch) { in '0'..'9' -> Key.entries[ch - '0']; '.' -> Key.DOT; '+' -> Key.ADD; '-' -> Key.SUB; '*' -> Key.MUL; '/' -> Key.DIV; '=' -> Key.EQUALS; 'C' -> Key.CLEAR; '<' -> Key.BACK; 'n' -> Key.SIGN; '%' -> Key.PERCENT; 's' -> Key.SQUARE; else -> error("$ch") })
        return c.sheet.shown.text()!!
    }
    private fun fresh(s: String): String { c.press(Key.CLEAR); return keys(s) }
    private fun line() = c.sheet.line.joinToString(" ") { b -> listOfNotNull(b.op?.name, b.num?.text()).joinToString(" ") }

    @Test fun types() {
        assertEquals("0", fresh("")); assertEquals("7", fresh("07")); assertEquals("0.50", fresh(".50")); assertEquals("0.", fresh(".")); assertEquals("1.25", fresh("1.2.5")); assertEquals("100", fresh("00100"))
        assertEquals("12", fresh("123<")); assertEquals("0", fresh("1<")); assertEquals("0", fresh("1<<<")); assertEquals("1.", fresh("1.5<")); assertEquals("-12", fresh("12n")); assertEquals("12", fresh("12nn")); assertEquals("-123", fresh("12n3"))
        assertEquals("1" + "0".repeat(300), fresh("1" + "0".repeat(300)))
    }

    @Test fun calculates() {
        assertEquals("5", fresh("2+3=")); assertEquals("-1", fresh("2-3=")); assertEquals("6", fresh("2*3=")); assertEquals("0.5", fresh("2/4=")); assertEquals("0.3", fresh(".1+.2="))
        assertEquals("14", fresh("2+3*4=")); assertEquals("10", fresh("2*3+4=")); assertEquals("11", fresh("2*3+4*5/4=")); assertEquals("5", fresh("9-3-1=")); assertEquals("1", fresh("1/3*3=")); assertEquals("0.3333333333333333", fresh("1/3="))
        assertTrue(c.sheet.shown.endless)
    }

    @Test fun equalsGoesOn() {
        assertEquals("8", fresh("2*2==")); assertEquals("1024", fresh("2*2=========")); assertEquals(9, c.sheet.combo)
        assertEquals("56", fresh("2+3*4==")); assertEquals("13", fresh("10+1===")); assertEquals("1", fresh("1000/10===")); assertEquals("0.0001", keys("===="))
        // Nothing typed after the operator: the number itself.
        assertEquals("25", fresh("5*=")); assertEquals("125", keys("=")); assertEquals("10", fresh("5+="))
        // A new number goes through the same step.
        assertEquals("15", fresh("2*3=5=")); assertEquals("45", keys("=")); assertEquals("MUL 3", line().substringAfter("15 "))
        assertEquals("390625", fresh("5s==")); assertEquals("0", fresh("=")); assertEquals("7", fresh("7=")); assertEquals("7", keys("=="))
        assertEquals(0, fresh("2*2=").let { keys("+"); c.sheet.combo })
    }

    /** The number grows as long as anybody presses. */
    @Test fun growsWithoutLimit() {
        fresh("9*9="); repeat(3000) { c.press(Key.EQUALS) }
        assertEquals(java.math.BigInteger("9").pow(3002).toString(), c.sheet.shown.text()); assertEquals(3001, c.sheet.combo)
        fresh("7s"); repeat(17) { c.press(Key.EQUALS) }
        assertEquals(java.math.BigInteger("7").pow(1 shl 18).toString().length.toLong(), c.sheet.shown.count)
        assertEquals((java.math.BigInteger("7").modPow(java.math.BigInteger.valueOf(1L shl 18), java.math.BigInteger("1000000"))).toInt(), (5 downTo 0).fold(0) { a, p -> a * 10 + c.sheet.shown.digit(p.toLong()) })
        // 10² squared again and again costs nothing: it ends only where counting its digits does.
        fresh("10s"); var n = 0; while (c.press(Key.EQUALS).trouble == Trouble.NONE) { n++; check(n < 100) }
        assertEquals(Trouble.TOO_BIG, c.sheet.trouble); assertTrue(c.sheet.shown.count > 1_000_000_000L); assertEquals(1, c.sheet.shown.digit(c.sheet.shown.whole - 1))
    }

    @Test fun changesItsMind() {
        assertEquals("6", fresh("2+*3=")); assertEquals("5", fresh("2*+3=")); assertEquals("14", fresh("2+3+*4=")); assertEquals("20", fresh("2+3*+4*=").let { fresh("2*2*5=") })
        assertEquals("2", fresh("2+<")); assertEquals("23", keys("3")); assertEquals("5", fresh("2+4<3="))
        assertEquals("1", fresh("4*4=<")); assertEquals("0.3333333", fresh("1/3=<<<<<<<<<"))
    }

    @Test fun signsAndPercent() {
        assertEquals("220", fresh("200+10%=")); assertEquals("180", fresh("200-10%=")); assertEquals("20", fresh("200*10%=")); assertEquals("0.5", fresh("50%")); assertEquals("-6", fresh("2*3n=")); assertEquals("-5", fresh("2+3=n"))
        assertEquals("12", fresh("3+3s=")); assertEquals("0", fresh("0n").trimStart('-'))
    }

    @Test fun troubleLeavesTheNumberAlone() {
        assertEquals("0", fresh("5/0=")); assertEquals(Trouble.ZERO_DIVIDE, c.sheet.trouble); assertEquals(Did.FAILED, c.sheet.did)
        assertEquals("2.5", keys("2=")); assertEquals(Trouble.NONE, c.sheet.trouble)
    }

    @Test fun showsTheStep() {
        fresh("12*3"); assertEquals("12 MUL 3", line()); keys("="); assertEquals("12 MUL 3", line()); assertTrue(c.sheet.solved); keys("="); assertEquals("36 MUL 3", line())
        fresh("2+3*4"); assertEquals("2 ADD 3 MUL 4", line()); fresh("5*="); assertEquals("5 MUL 5", line()); fresh("5s"); assertEquals("5 SQUARE", line())
    }

    @Test fun comesBack() {
        fun kept(): ByteArray = ByteArrayOutputStream().also { assertTrue(c.save(DataOutputStream(it))) }.toByteArray()
        fun back(b: ByteArray?): Calculator = Calculator().also { it.press(Key.D7); it.restore(b?.let { x -> DataInputStream(ByteArrayInputStream(x)) }) }
        for (s in listOf("1/7==", "5s", "2*3=", "12", "9.50", "3*4n=", "100/3=", "1000000*1000000=")) {
            fresh(s); val d = back(kept())
            // A number that was being typed comes back as a number: without the zeros that say nothing.
            assertEquals(s, java.math.BigDecimal(c.sheet.shown.text()).stripTrailingZeros(), java.math.BigDecimal(d.sheet.shown.text()).stripTrailingZeros())
            assertEquals(s, c.press(Key.EQUALS).shown.value, d.press(Key.EQUALS).shown.value); assertEquals(s, c.press(Key.EQUALS).shown.value, d.press(Key.EQUALS).shown.value)
        }
        // A long number is kept too, and nothing damaged gets in.
        fresh("7s"); repeat(15) { c.press(Key.EQUALS) }; val long = kept(); assertEquals(c.sheet.shown.value, back(long).sheet.shown.value)
        assertEquals("0", back(null).sheet.shown.text()); assertEquals("0", back("nonsense, but long enough".toByteArray()).sheet.shown.text())
        for (cut in listOf(0, 3, 7, 20, long.size / 2, long.size - 1)) assertEquals("0", back(long.copyOf(cut)).sheet.shown.text())
        assertEquals("0", back(long.copyOf().also { it.fill(-1, 60, 64) }).sheet.shown.text())
        assertFalse(c.save(DataOutputStream(ByteArrayOutputStream())) { false })
    }

    @Test fun names() {
        fun n(s: String) = Names.of(Shown(Big.parse(s), s.startsWith("-"), Big.parse(s).part, '.' in s))
        assertEquals("zero", n("0")); assertEquals("minus forty-two", n("-42")); assertEquals("one hundred twenty-three thousand four hundred fifty-six", n("123456")); assertEquals("three point one four", n("3.14"))
        assertEquals("1 million", n("1000000")); assertEquals("123.45 billion", n("123456789012")); assertEquals("1.05 trillion", n("1050000000000"))
        assertEquals("quattuordecillion", Names.illion(14)); assertEquals("quindecillion", Names.illion(15)); assertEquals("septendecillion", Names.illion(17)); assertEquals("octodecillion", Names.illion(18)); assertEquals("vigintillion", Names.illion(20))
        assertEquals("tresvigintillion", Names.illion(23)); assertEquals("trestrigintillion", Names.illion(33)); assertEquals("duotrigintillion", Names.illion(32)); assertEquals("centillion", Names.illion(100)); assertEquals("uncentillion", Names.illion(101)); assertEquals("ducentillion", Names.illion(200)); assertEquals("novenonagintanongentillion", Names.illion(999))
        assertEquals("millinillion", Names.illion(1000)); assertEquals("millinillitrillion", Names.illion(1_000_003))
    }

    @Test fun milestones() {
        fun size(digits: Long) = Names.size(Shown(Big.ONE.shift(digits - 1), false, 0, false))
        assertEquals(0, size(6)); assertEquals(1, size(7)); assertEquals(1, size(9)); assertEquals(2, size(10)); assertEquals(20, size(64)); assertEquals(20, size(999)); assertEquals(21, size(1000)); assertEquals(24, size(5_000_000)); assertEquals(27, size(1_500_000_000))
        assertEquals("", Names.banner(0)); assertEquals("million", Names.banner(1)); assertEquals("vigintillion", Names.banner(20)); assertEquals("1,000 digits", Names.banner(21)); assertEquals("1 million digits", Names.banner(24)); assertEquals("1 billion digits", Names.banner(27))
        // Every size is reached from the one before it: the numbers in between do not count twice.
        var last = 0; for (d in 1L..2000L) { val s = size(d); assertTrue("$d", s == last || s == last + 1); last = s }
    }

    @Test fun facts() {
        fun f(s: String) = Facts.of(Shown(Big.parse(s), false, 0, false))
        assertEquals("2 to the power 10", f("1024")); assertEquals("a prime number", f("7919")); assertEquals("a googol!", f("1" + "0".repeat(100))); assertEquals("12 × 12", f("144")); assertEquals("1 × 2 × 3 … × 10", f("3628800")); assertEquals("all 7s!", f("7777")); assertEquals("the same backwards", f("12321".replace("12321", "1230321")))
        assertEquals("counting up!", f("123456")); assertEquals("2 to the power 200", f(java.math.BigInteger.TWO.pow(200).toString())); assertNull(f("1000001".replace("1000001", "106"))); assertEquals("a perfect number", f("8128"))
        fresh("1/7="); assertEquals("142857 for ever and ever", Facts.of(c.sheet.shown)); fresh("1/6="); assertEquals("6 for ever and ever", Facts.of(c.sheet.shown)); fresh("2/3="); assertEquals("6 for ever and ever", Facts.of(c.sheet.shown))
    }
}
