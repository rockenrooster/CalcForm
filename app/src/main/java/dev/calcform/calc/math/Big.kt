package dev.calcform.calc.math

import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.IOException
import java.nio.ByteBuffer
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/**
 * An exact decimal number of any length: sign * mag * 10^(9 exp). Neither end of [mag] is a zero limb, so 10^1000000
 * takes a single one.
 */
class Big private constructor(val sign: Int, internal val mag: IntArray, internal val exp: Int) : Comparable<Big> {
    val isZero: Boolean get() = sign == 0

    /** The place of the first digit: 0 for 7, 3 for 1234, -2 for 0.05. */
    val top: Long get() = if (sign == 0) 0L else (mag.size - 1L + exp) * 9 + Mag.digits(mag[mag.size - 1]) - 1
    /** The place of the last digit that is not zero. */
    val low: Long get() { if (sign == 0) return 0L; var n = 0; var x = mag[0]; while (x % 10 == 0) { x /= 10; n++ }; return exp * 9L + n }
    /** Digits before the point (at least one). */
    val whole: Long get() = max(0L, top) + 1
    /** Digits after the point. */
    val part: Long get() = max(0L, -low)
    val isWhole: Boolean get() = sign == 0 || exp >= 0 || low >= 0

    /** The digit that stands for 10^[place]. */
    fun digit(place: Long): Int {
        val i = Math.floorDiv(place, 9L) - exp
        if (i < 0 || i >= mag.size) return 0
        return mag[i.toInt()] / Mag.pow10(Math.floorMod(place, 9L).toInt()) % 10
    }

    operator fun unaryMinus() = Big(-sign, mag, exp)
    val abs: Big get() = if (sign < 0) -this else this

    operator fun plus(o: Big): Big {
        if (sign == 0) return o
        if (o.sign == 0) return this
        val e = min(exp, o.exp); val a = room(exp, e); val b = room(o.exp, e)
        if (sign == o.sign) return make(sign, Mag.add(mag, a, o.mag, b), e)
        val c = abs.compareTo(o.abs)
        return if (c == 0) ZERO else if (c > 0) make(sign, Mag.sub(mag, a, o.mag, b), e) else make(o.sign, Mag.sub(o.mag, b, mag, a), e)
    }
    operator fun minus(o: Big) = this + -o

    operator fun times(o: Big): Big {
        if (sign == 0 || o.sign == 0) return ZERO
        val e = exp.toLong() + o.exp
        if (abs(e) > LIMIT) throw TooBig()
        return make(sign * o.sign, Mag.mul(mag, o.mag), e.toInt())
    }

    /** Times 10^[n]. */
    fun shift(n: Long): Big {
        if (sign == 0 || n == 0L) return this
        val e = Math.floorDiv(n, 9L); val r = Math.floorMod(n, 9L).toInt()
        if (abs(exp + e) > LIMIT) throw TooBig()
        return make(sign, Mag.mulSmall(mag, Mag.pow10(r)), (exp + e).toInt())
    }

    /** Cut after the digit at [place] (towards zero). */
    fun cut(place: Long): Big {
        if (sign == 0 || place <= exp * 9L) return this
        val i = Math.floorDiv(place, 9L) - exp
        if (i >= mag.size) return ZERO
        val r = mag.copyOfRange(i.toInt(), mag.size)
        val p = Mag.pow10(Math.floorMod(place, 9L).toInt()); r[0] = r[0] / p * p
        return make(sign, Mag.trim(r), exp + i.toInt())
    }

    /** Rounded to the digit at [place], halves away from zero. */
    fun round(place: Long): Big { if (low >= place) return this; val c = cut(place); return if (digit(place - 1) >= 5) c + make(sign, Mag.ONE, 0).shift(place) else c }

    override fun compareTo(other: Big): Int {
        if (sign != other.sign) return sign.compareTo(other.sign)
        if (sign == 0) return 0
        val a = mag.size + exp.toLong(); val b = other.mag.size + other.exp.toLong()
        if (a != b) return if (a > b) sign else -sign
        var i = mag.size - 1; var j = other.mag.size - 1
        while (i >= 0 || j >= 0) {
            val x = if (i >= 0) mag[i] else 0; val y = if (j >= 0) other.mag[j] else 0
            if (x != y) return if (x > y) sign else -sign
            i--; j--
        }
        return 0
    }
    override fun equals(other: Any?) = other is Big && sign == other.sign && exp == other.exp && mag.contentEquals(other.mag)
    override fun hashCode() = 31 * (31 * sign + exp) + mag.contentHashCode()

    /** The limbs of the whole number |this|; only for whole numbers. */
    internal fun limbs(): IntArray {
        if (sign == 0) return Mag.NONE
        if (exp == 0) return mag
        require(exp > 0)
        val n = mag.size.toLong() + exp
        if (n > MOST) throw TooBig()
        Work.room(n)
        return IntArray(n.toInt()).also { System.arraycopy(mag, 0, it, exp, mag.size) }
    }

    /** As a long when it is a whole number that fits, else null. */
    fun long(): Long? {
        if (sign == 0) return 0L
        if (!isWhole || top > 17) return null
        var r = 0L; for (p in top downTo 0) r = r * 10 + digit(p)
        return sign * r
    }

    /** For [read]. [go] is asked now and then; when it says no, this gives up and returns false. */
    internal fun write(out: DataOutputStream, go: () -> Boolean): Boolean {
        out.writeByte(sign); out.writeInt(exp); out.writeInt(mag.size)
        val part = ByteBuffer.allocate(min(mag.size, PIECE) * 4)
        var i = 0
        while (i < mag.size) {
            if (!go()) return false
            val n = min(PIECE, mag.size - i)
            part.clear(); part.asIntBuffer().put(mag, i, n)
            out.write(part.array(), 0, n * 4)
            i += n
        }
        return true
    }

    /** Every digit; for tests and copying. */
    override fun toString(): String {
        if (sign == 0) return "0"
        val w = whole; val p = part
        if (w + p > 60_000_000L) throw TooBig()
        val sb = StringBuilder((w + p + 2).toInt())
        if (sign < 0) sb.append('-')
        for (i in w - 1 downTo 0) sb.append('0' + digit(i))
        if (p > 0) { sb.append('.'); for (i in 1..p) sb.append('0' + digit(-i)) }
        return sb.toString()
    }

    companion object {
        /** Exponents stay within this many limbs: numbers end at about two billion digits. */
        private const val LIMIT = 222_000_000L
        /** Limbs in one array at most. */
        private const val MOST = 120_000_000L
        /** Limbs written or read at once. */
        private const val PIECE = 1 shl 14

        /** What [write] wrote. Throws an [IOException] for anything that is not a number. */
        internal fun read(from: DataInputStream): Big {
            val sign = from.readByte().toInt(); val exp = from.readInt(); val size = from.readInt()
            if (sign !in -1..1 || size < 0 || size > MOST || (sign == 0) != (size == 0) || abs(exp.toLong()) > LIMIT) throw IOException("not a number")
            if (size == 0) return ZERO
            Work.room(size.toLong())
            val mag = IntArray(size)
            val part = ByteBuffer.allocate(min(size, PIECE) * 4)
            var i = 0
            while (i < size) {
                val n = min(PIECE, size - i)
                from.readFully(part.array(), 0, n * 4)
                part.clear(); part.asIntBuffer().get(mag, i, n)
                i += n
            }
            for (x in mag) if (x !in 0 until Mag.B) throw IOException("not a number")
            if (mag[0] == 0 || mag[size - 1] == 0) throw IOException("not a number")
            return Big(sign, mag, exp)
        }

        val ZERO = Big(0, Mag.NONE, 0)
        val ONE = Big(1, Mag.ONE, 0)

        private fun room(exp: Int, e: Int): Int { val d = exp.toLong() - e; if (d > MOST) throw TooBig(); return d.toInt() }

        internal fun make(sign: Int, mag: IntArray, exp: Int): Big {
            if (sign == 0 || mag.isEmpty()) return ZERO
            var z = 0
            while (mag[z] == 0) z++
            return Big(sign, if (z == 0) mag else mag.copyOfRange(z, mag.size), exp + z)
        }

        fun of(x: Long): Big = if (x == 0L) ZERO else make(if (x < 0) -1 else 1, Mag.of(abs(x)), 0)

        /** Digits with an optional sign and point: "-12.50", "7.", ".5". */
        fun parse(s: CharSequence): Big {
            var from = 0; var sign = 1
            if (s.isNotEmpty() && s[0] == '-') { sign = -1; from = 1 }
            var dot = -1
            for (i in from until s.length) if (s[i] == '.') { dot = i; break }
            val digits = s.length - from - if (dot >= 0) 1 else 0
            val part = if (dot >= 0) s.length - dot - 1 else 0
            val lead = Math.floorMod(-part, 9)          // zeros that fill up the last limb
            val mag = IntArray((digits + lead + 8) / 9)
            var k = lead
            for (i in s.length - 1 downTo from) {
                if (i == dot) continue
                val d = s[i] - '0'
                require(d in 0..9) { "not a number" }
                mag[k / 9] += d * Mag.pow10(k % 9); k++
            }
            return make(sign, Mag.trim(mag), -((part + lead) / 9))
        }
    }
}
