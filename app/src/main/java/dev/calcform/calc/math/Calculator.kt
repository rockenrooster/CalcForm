package dev.calcform.calc.math

import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.IOException

/** The keys. Names are stored on phones: never rename them. */
enum class Key(val say: String) {
    D0("zero"), D1("one"), D2("two"), D3("three"), D4("four"), D5("five"), D6("six"), D7("seven"), D8("eight"), D9("nine"),
    DOT("point"), SIGN("plus minus"), PERCENT("percent"), SQUARE("squared"), ADD("plus"), SUB("minus"), MUL("times"), DIV("divided by"),
    EQUALS("equals"), CLEAR("all clear"), BACK("delete");

    val isDigit: Boolean get() = ordinal <= 9
    val isOperator: Boolean get() = this == ADD || this == SUB || this == MUL || this == DIV
    val binds: Boolean get() = this == MUL || this == DIV
}

/** What a key did. */
enum class Did { TYPED, ERASED, OPERATED, CHANGED, SOLVED, CLEARED, NOTHING, FAILED }

enum class Trouble { NONE, ZERO_DIVIDE, TOO_BIG }

/** The number on the display: read digit by digit, because some have millions. Immutable. */
class Shown(val value: Big, val negative: Boolean, val part: Long, val point: Boolean, val endless: Boolean = false) {
    /** Digits before the point. */
    val whole: Long get() = value.whole
    /** All digits. */
    val count: Long get() = whole + part
    fun digit(place: Long): Int = value.digit(place)
    /** Without separators; null when it is longer than [most]. */
    fun text(most: Long = Long.MAX_VALUE): String? {
        if (count > most) return null
        val sb = StringBuilder((count + 2).toInt())
        if (negative) sb.append('-')
        for (p in whole - 1 downTo 0) sb.append('0' + digit(p))
        if (point) sb.append('.')
        for (p in 1..part) sb.append('0' + digit(-p))
        return sb.toString()
    }
    companion object { val ZERO = Shown(Big.ZERO, false, 0, false) }
}

/** One piece of the line above the number: a number, an operator, or both. */
class Bit(val op: Key?, val num: Shown?)

/** Everything there is to show after a key. Immutable. */
class Sheet(val shown: Shown, val line: List<Bit>, val did: Did, val key: Key?, val solved: Boolean, val combo: Int, val trouble: Trouble)

/**
 * The calculator: one key after another. × and ÷ go before + and −; = again repeats the last step on the result, for as
 * long as anybody likes. Not thread-safe: belongs to the thread that calculates.
 */
class Calculator(private val digits: () -> Int = { 16 }) {
    private enum class Phase { TYPING, WAITING, HELD, DONE }
    private class Waiting(val sum: Num?, val sumOp: Key?, val prod: Num?, val prodOp: Key?, val x: Num, val phase: Phase, val typed: String)

    private var phase = Phase.DONE
    private val typed = StringBuilder()
    private var minus = false
    /** What is shown when nothing is being typed. */
    private var value = Num.ZERO
    private var sum: Num? = null
    private var sumOp: Key? = null
    private var prod: Num? = null
    private var prodOp: Key? = null
    /** The state before the operator that was pressed last, in case another one replaces it. */
    private var before: Waiting? = null
    /** What = repeats: x -> x [op] [arg], or x -> x². */
    private var again: Key? = null
    private var arg: Num = Num.ZERO
    /** The step that led to the value shown, for the line above it. */
    private var line: List<Bit> = emptyList()
    private var combo = 0

    var sheet = Sheet(Shown.ZERO, emptyList(), Did.NOTHING, null, false, 0, Trouble.NONE); private set

    private fun entry(): Num { val x = Num.parse(typed.toString().ifEmpty { "0" }); return if (minus) -x else x }
    private fun operand(): Num = if (phase == Phase.TYPING) entry() else value

    private fun apply(op: Key, a: Num, b: Num): Num = when (op) { Key.ADD -> a + b; Key.SUB -> a - b; Key.MUL -> a * b; Key.DIV -> a / b; else -> error("no operator") }

    /** Never throws for want of memory or a zero: then nothing has changed but [Sheet.trouble]. */
    fun press(k: Key): Sheet {
        val held = Saved(this)
        val was = combo
        combo = 0
        var trouble = Trouble.NONE
        val did = try {
            when {
                k.isDigit || k == Key.DOT -> type(k)
                k.isOperator -> operator(k)
                else -> when (k) {
                    Key.EQUALS -> equals(was)
                    Key.CLEAR -> { val any = phase != Phase.DONE || !value.isZero || sumOp != null || prodOp != null; reset(); if (any) Did.CLEARED else Did.NOTHING }
                    Key.BACK -> back()
                    Key.SIGN -> { if (phase == Phase.TYPING) minus = !minus else { value = -value; hold() }; Did.CHANGED }
                    Key.PERCENT -> { val x = operand().shift(-2); val s = sum; value = if (prodOp == null && s != null) s * x else x; hold(); Did.CHANGED }
                    else -> square()
                }
            }
        } catch (e: Throwable) {
            held.restore(this); combo = 0
            when (e) {
                is Stopped -> throw e
                is TooBig, is OutOfMemoryError, is NegativeArraySizeException -> trouble = Trouble.TOO_BIG
                is ArithmeticException -> trouble = Trouble.ZERO_DIVIDE
                else -> throw e
            }
            Did.FAILED
        }
        sheet = Sheet(if (did == Did.FAILED) sheet.shown else shown(), if (did == Did.SOLVED || phase == Phase.DONE) line else pending(), did, k, phase == Phase.DONE && did != Did.CLEARED, combo, trouble)
        return sheet
    }

    private fun type(k: Key): Did {
        if (phase != Phase.TYPING) { typed.setLength(0); minus = false; phase = Phase.TYPING; if (sumOp == null && prodOp == null) line = emptyList() }
        if (k == Key.DOT) { if ('.' in typed) return Did.NOTHING; if (typed.isEmpty()) typed.append('0'); typed.append('.'); return Did.TYPED }
        if (typed.length >= MOST_TYPED) return Did.NOTHING
        if (typed.length == 1 && typed[0] == '0') typed.setLength(0)
        typed.append('0' + k.ordinal)
        return Did.TYPED
    }

    private fun operator(k: Key): Did {
        val b = before
        val x: Num
        if (phase == Phase.WAITING && b != null) { sum = b.sum; sumOp = b.sumOp; prod = b.prod; prodOp = b.prodOp; x = b.x }
        else { x = operand(); before = Waiting(sum, sumOp, prod, prodOp, x, phase, typed.toString()) }
        val p = prodOp?.let { apply(it, prod!!, x) } ?: x
        if (k.binds) { prod = p; prodOp = k; value = p }
        else { val s = sumOp?.let { apply(it, sum!!, p) } ?: p; sum = s; sumOp = k; prod = null; prodOp = null; value = s }
        phase = Phase.WAITING
        return Did.OPERATED
    }

    private fun equals(was: Int): Did {
        val x = operand()
        val po = prodOp; val so = sumOp
        if (po == null && so == null) {
            val op = again
            if (op == null) { val same = phase == Phase.DONE; value = x; phase = Phase.DONE; line = emptyList(); return if (same) Did.NOTHING else Did.CHANGED }
            val from = show(x)
            value = if (op == Key.SQUARE) x.square() else apply(op, x, arg)
            line = if (op == Key.SQUARE) listOf(Bit(null, from), Bit(Key.SQUARE, null)) else listOf(Bit(null, from), Bit(op, show(arg)))
        } else {
            val l = pending() + (if (phase == Phase.WAITING) listOf(Bit(null, show(x))) else emptyList())
            val p = if (po != null) apply(po, prod!!, x) else x
            val r = if (so != null) apply(so, sum!!, p) else p
            again = po ?: so; arg = x; value = r; line = l
        }
        sum = null; sumOp = null; prod = null; prodOp = null; before = null; phase = Phase.DONE
        combo = was + 1
        return Did.SOLVED
    }

    private fun square(): Did {
        val x = operand(); val from = show(x)
        value = x.square()
        if (sumOp == null && prodOp == null) { again = Key.SQUARE; line = listOf(Bit(null, from), Bit(Key.SQUARE, null)); phase = Phase.DONE; combo = 1; return Did.SOLVED }
        phase = Phase.HELD
        return Did.CHANGED
    }

    /** The value shown was changed in place: it is the next operand. */
    private fun hold() { phase = if (sumOp == null && prodOp == null) Phase.DONE else Phase.HELD; if (phase == Phase.DONE) line = emptyList() }

    private fun back(): Did {
        when (phase) {
            Phase.TYPING -> {
                if (typed.isEmpty()) { if (!minus) return Did.NOTHING; minus = false; return Did.ERASED }
                typed.setLength(typed.length - 1)
                if (typed.toString() == "0" || typed.isEmpty()) { typed.setLength(0); if (minus) minus = false }
            }
            Phase.WAITING -> {
                val b = before ?: return Did.NOTHING
                sum = b.sum; sumOp = b.sumOp; prod = b.prod; prodOp = b.prodOp; value = b.x; before = null
                if (b.phase == Phase.TYPING) { typed.setLength(0); typed.append(b.typed); phase = Phase.TYPING } else hold()
            }
            else -> {
                val s = shown()
                if (value.isZero) return Did.NOTHING
                val v = if (s.part > 0) s.value.cut(1 - s.part) else s.value.shift(-1).cut(0)
                value = Num.of(if (s.negative) -v.abs else v)
                hold()
            }
        }
        return Did.ERASED
    }

    private fun reset() {
        phase = Phase.DONE; typed.setLength(0); minus = false; value = Num.ZERO
        sum = null; sumOp = null; prod = null; prodOp = null; before = null; again = null; arg = Num.ZERO; line = emptyList()
    }

    private fun show(x: Num): Shown { val b = x.decimal(digits()); return Shown(b, b.sign < 0, b.part, b.part > 0, x.endless) }

    private fun shown(): Shown {
        if (phase != Phase.TYPING) return show(value)
        val dot = typed.indexOf('.')
        return Shown(Big.parse(typed.toString().ifEmpty { "0" }), minus, if (dot < 0) 0L else typed.length - dot - 1L, dot >= 0)
    }

    /** The sum so far, as far as it has not been worked out. */
    private fun pending(): List<Bit> {
        val out = ArrayList<Bit>(5)
        val so = sumOp; val po = prodOp
        if (so != null) { out.add(Bit(null, show(sum!!))); out.add(Bit(so, null)) }
        if (po != null) { out.add(Bit(null, show(prod!!))); out.add(Bit(po, null)) }
        if (out.isNotEmpty() && phase != Phase.WAITING) out.add(Bit(null, shown()))
        return out
    }

    /**
     * The number shown and what = repeats, for [restore]. The format is stored on phones: change it only together with [SAVED].
     * [go] is asked now and then; when it says no (a key was pressed), this gives up and returns false.
     */
    fun save(out: DataOutputStream, go: () -> Boolean = { true }): Boolean {
        val x = operand()
        out.writeInt(SAVED); out.writeUTF(again?.name ?: "")
        return x.n.write(out, go) && x.d.write(out, go) && arg.n.write(out, go) && arg.d.write(out, go)
    }

    /** Starts afresh with what [save] wrote; with zero when that is missing or damaged. */
    fun restore(from: DataInputStream?): Sheet {
        reset()
        if (from != null) try {
            if (from.readInt() == SAVED) {
                val k = from.readUTF()
                val v = Num.again(Big.read(from), Big.read(from)); val a = Num.again(Big.read(from), Big.read(from))
                if (v != null && a != null) { value = v; arg = a; again = Key.entries.firstOrNull { it.name == k && (it.isOperator || it == Key.SQUARE) } }
            }
        } catch (_: IOException) { reset() } catch (_: TooBig) { reset() } catch (_: OutOfMemoryError) { reset() }
        return refresh()
    }

    /** Starts afresh with [x] (development: numbers nobody wants to type). */
    fun put(x: Num): Sheet { reset(); value = x; return refresh() }

    /** The same state once more, when it should be shown differently (more digits of an endless decimal). */
    fun refresh(): Sheet {
        val done = phase == Phase.DONE
        sheet = Sheet(shown(), if (done) line else pending(), Did.NOTHING, null, done && !value.isZero, 0, Trouble.NONE)
        return sheet
    }

    /** What a failed step has to leave as it was. */
    private class Saved(c: Calculator) {
        private val phase = c.phase; private val typed = c.typed.toString(); private val minus = c.minus; private val value = c.value
        private val sum = c.sum; private val sumOp = c.sumOp; private val prod = c.prod; private val prodOp = c.prodOp; private val before = c.before
        private val again = c.again; private val arg = c.arg; private val line = c.line
        fun restore(c: Calculator) {
            c.phase = phase; c.typed.setLength(0); c.typed.append(typed); c.minus = minus; c.value = value
            c.sum = sum; c.sumOp = sumOp; c.prod = prod; c.prodOp = prodOp; c.before = before; c.again = again; c.arg = arg; c.line = line
        }
    }

    private companion object {
        const val MOST_TYPED = 20_000
        /** "CF" and the version of the format. */
        const val SAVED = 0x43460001
    }
}
