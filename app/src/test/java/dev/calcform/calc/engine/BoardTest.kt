package dev.calcform.calc.engine

import dev.calcform.calc.core.Layout
import dev.calcform.calc.math.Answer
import dev.calcform.calc.math.Calculator
import dev.calcform.calc.math.Key
import org.junit.Assert.assertEquals
import org.junit.Test

class BoardTest {
    private val calculator = Calculator()
    private val layout = Layout.of(1080, 2400, 2.5f)
    private val board = Board().apply { set(Metrics(FloatArray(15) { 0.6f }, 0.1f, 0.3f, 1.3f), layout.number, layout.h, layout.px, 1f) }
    private var t = 10f
    /** One key a second. */
    private fun type(s: String) { for (ch in s) { t += 1f; val k = when (ch) { in '0'..'9' -> Key.entries[ch - '0']; '+' -> Key.ADD; '*' -> Key.MUL; '=' -> Key.EQUALS; '.' -> Key.DOT; '<' -> Key.BACK; 'C' -> Key.CLEAR; else -> error("$ch") }
        board.show(Answer(calculator.press(k), "", null, 0, 0, 0), t); board.update(t, 0.016f, 0.0, false) } }
    private fun assertNew(what: String) { assertEquals("$what: figures", 1L, board.digits); assertEquals("$what: when it came", t, board.came(0), 0f) }

    /** 2 + 2: the second 2 has to be seen coming, though it looks like the one that stands there. */
    @Test fun theSameFigureAgainIsANewOne() {
        type("C2"); val first = board.came(0); type("+"); assertEquals("the operator leaves the number alone", first, board.came(0), 0f)
        type("2"); assertNew("2+2"); type("C22+2"); assertNew("22+2"); type("C21*2=4"); assertNew("42, then 4"); type("C3.5+3"); assertNew("3.5+3"); type("C5+0"); assertNew("5+0")
    }

    /** What is typed on stays where it is: only the new figure comes. */
    @Test fun typingOnLeavesTheOthersAlone() {
        type("C1"); val one = board.came(0); type("1"); assertEquals(one, board.came(0), 0f); assertEquals(t, board.came(1), 0f)
        type("C7"); val seven = board.came(0); type("."); assertEquals(seven, board.came(0), 0f); type("7"); assertEquals(seven, board.came(0), 0f); assertEquals(t, board.came(2), 0f)
        type("C88"); val eight = board.came(0); type("<"); assertEquals(eight, board.came(0), 0f)
    }
}
