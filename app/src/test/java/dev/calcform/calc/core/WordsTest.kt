package dev.calcform.calc.core

import dev.calcform.calc.math.Calculator
import dev.calcform.calc.math.Key
import dev.calcform.calc.math.Names
import org.junit.Assert.assertEquals
import org.junit.Test

class WordsTest {
    private val c = Calculator()
    private fun keys(s: String) { c.press(Key.CLEAR); for (ch in s) c.press(when (ch) { in '0'..'9' -> Key.entries[ch - '0']; '.' -> Key.DOT; '+' -> Key.ADD; '-' -> Key.SUB; '*' -> Key.MUL; '/' -> Key.DIV; '=' -> Key.EQUALS; 's' -> Key.SQUARE; 'n' -> Key.SIGN; else -> error("$ch") }) }
    private fun brief(s: String, most: Int = 15): String { keys(s); return Words.brief(c.sheet.shown, most) }
    private fun step(s: String): String { keys(s); return Words.step(c.sheet) }

    @Test fun shortNumbersStayWhole() {
        assertEquals("0", brief("")); assertEquals("1,234", brief("1234")); assertEquals("999", brief("999")); assertEquals("−1,000,000", brief("1000000n")); assertEquals("0.50", brief(".50")); assertEquals("12.", brief("12."))
        assertEquals("123,456,789,012,345", brief("123456789012345"))
    }

    @Test fun longOnesKeepBeginningAndEnd() {
        assertEquals("123,456…890", brief("12345678901234567890")); assertEquals("−987,654…321", brief("9876543210987654321n"))
        assertEquals("0.33333333333333…", brief("1/3=")); assertEquals("3.142857…", brief("22/7=", 7))
    }

    @Test fun stepsReadLikeOnPaper() {
        assertEquals("", step("")); assertEquals("", step("12")); assertEquals("12 ×", step("12*")); assertEquals("12 × 3", step("12*3")); assertEquals("12 × 3 =", step("12*3=")); assertEquals("36 × 3 =", step("12*3=="))
        assertEquals("2 + 3 × 4", step("2+3*4")); assertEquals("5² =", step("5s")); assertEquals("5 × 5 =", step("5*=")); assertEquals("1 ÷ 7 =", step("1/7="))
    }

    @Test fun readAloud() {
        fun spoken(s: String): String { keys(s); return Words.spoken(c.sheet.shown, Names.of(c.sheet.shown)) }
        assertEquals("1234.5", spoken("1234.5")); assertEquals("minus 7", spoken("7n")); assertEquals("0.3333333333333333 and so on", spoken("1/3=")); assertEquals("1.23 sextillion, 22 digits", spoken("1230000000000000000000"))
    }
}
