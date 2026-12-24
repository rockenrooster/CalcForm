package dev.calcform.calc.math

import kotlin.math.max
import kotlin.math.min

/** A result would need more room than this phone has. */
class TooBig : ArithmeticException("too big")

/** A long calculation was called off (AC). */
class Stopped : RuntimeException("stopped", null, false, false)

/** Lets another thread call off the calculation that is running. */
object Work {
    @Volatile var stop = false
    fun check() { if (stop) throw Stopped() }

    /** Bytes that stay free for the rest of the app (pictures, sound, interface). */
    private const val SPARE = 48L shl 20

    /**
     * Before a large allocation of [ints] numbers: throws [TooBig] when it would not leave enough for everything else. A real
     * lack of memory would be caught too, but it can hit any thread that asks for a little at the same moment.
     */
    fun room(ints: Long) {
        if (ints < 1 shl 18) return
        val r = Runtime.getRuntime()
        fun short() = r.maxMemory() - r.totalMemory() + r.freeMemory() < ints * 4 + SPARE
        if (short()) { r.gc(); if (short()) throw TooBig() }
    }
}

/**
 * Whole numbers of any length as limbs in base 10^9, least significant first, without leading zero limbs (zero = empty).
 * Nothing here changes its arguments.
 */
internal object Mag {
    const val BASE = 1_000_000_000L
    const val B = 1_000_000_000
    val NONE = IntArray(0)
    val ONE = intArrayOf(1)
    private val TEN = intArrayOf(1, 10, 100, 1000, 10_000, 100_000, 1_000_000, 10_000_000, 100_000_000, 1_000_000_000)

    fun pow10(n: Int): Int = TEN[n]
    fun digits(x: Int): Int { var n = 1; while (n < 9 && x >= TEN[n]) n++; return n }

    fun trim(a: IntArray): IntArray {
        var n = a.size
        while (n > 0 && a[n - 1] == 0) n--
        return if (n == a.size) a else a.copyOf(n)
    }

    fun of(x: Long): IntArray = when {
        x == 0L -> NONE
        x < BASE -> intArrayOf(x.toInt())
        x < BASE * BASE -> intArrayOf((x % BASE).toInt(), (x / BASE).toInt())
        else -> intArrayOf((x % BASE).toInt(), (x / BASE % BASE).toInt(), (x / BASE / BASE).toInt())
    }

    fun cmp(a: IntArray, b: IntArray): Int {
        if (a.size != b.size) return a.size.compareTo(b.size)
        for (i in a.size - 1 downTo 0) if (a[i] != b[i]) return a[i].compareTo(b[i])
        return 0
    }

    /** a * B^sa + b * B^sb. */
    fun add(a: IntArray, sa: Int, b: IntArray, sb: Int): IntArray {
        val n = max(a.size + sa, b.size + sb) + 1
        Work.room(n.toLong())
        val r = IntArray(n)
        System.arraycopy(a, 0, r, sa, a.size)
        var c = 0
        var i = sb
        for (j in b.indices) { val t = r[i] + b[j] + c; if (t >= B) { r[i] = t - B; c = 1 } else { r[i] = t; c = 0 }; i++ }
        while (c != 0) { val t = r[i] + 1; if (t >= B) r[i] = t - B else { r[i] = t; c = 0 }; i++ }
        return trim(r)
    }

    /** a * B^sa - b * B^sb, which must not be negative. */
    fun sub(a: IntArray, sa: Int, b: IntArray, sb: Int): IntArray {
        Work.room(max(a.size + sa, b.size + sb).toLong())
        val r = IntArray(max(a.size + sa, b.size + sb))
        System.arraycopy(a, 0, r, sa, a.size)
        var c = 0
        var i = sb
        for (j in b.indices) { val t = r[i] - b[j] - c; if (t < 0) { r[i] = t + B; c = 1 } else { r[i] = t; c = 0 }; i++ }
        while (c != 0) { val t = r[i] - 1; if (t < 0) r[i] = t + B else { r[i] = t; c = 0 }; i++ }
        return trim(r)
    }

    fun mulSmall(a: IntArray, m: Int): IntArray {
        if (m == 0 || a.isEmpty()) return NONE
        if (m == 1) return a
        val r = IntArray(a.size + 1)
        var c = 0L
        for (i in a.indices) { val t = a[i].toLong() * m + c; c = t / BASE; r[i] = (t - c * BASE).toInt() }
        r[a.size] = c.toInt()
        return trim(r)
    }

    fun mul(a: IntArray, b: IntArray): IntArray {
        val n = a.size; val m = b.size
        if (n == 0 || m == 0) return NONE
        if (m == 1) return mulSmall(a, b[0])
        if (n == 1) return mulSmall(b, a[0])
        val len = n.toLong() + m
        if (min(n, m) > 40) {
            var size = 1L; var log = 0; while (size < len) { size = size shl 1; log++ }
            val schools = n.toDouble() * m
            val transform = (if (a === b) 6.0 else 9.0) * size / 2 * log * 1.5 + 14.0 * len
            if (transform < schools) return Ntt.mul(a, b)
        }
        Work.room(len)
        val r = IntArray(n + m)
        for (i in 0 until n) {
            val x = a[i].toLong()
            if (x == 0L) continue
            if (i and 255 == 0) Work.check()
            var c = 0L
            var k = i
            for (j in 0 until m) { val t = x * b[j] + r[k] + c; c = t / BASE; r[k] = (t - c * BASE).toInt(); k++ }
            r[k] = c.toInt()
        }
        return trim(r)
    }

    /** The quotient; the remainder goes to [rem].[0]. */
    fun divSmall(a: IntArray, d: Int, rem: IntArray): IntArray {
        val q = IntArray(a.size)
        var r = 0L
        for (i in a.size - 1 downTo 0) { val t = r * BASE + a[i]; val x = t / d; q[i] = x.toInt(); r = t - x * d }
        rem[0] = r.toInt()
        return trim(q)
    }

    fun modSmall(a: IntArray, d: Int): Int { var r = 0L; for (i in a.size - 1 downTo 0) r = (r * BASE + a[i]) % d; return r.toInt() }

    class Parts(val q: IntArray, val r: IntArray)

    fun divRem(a: IntArray, b: IntArray): Parts {
        val n = a.size; val m = b.size
        if (m == 0) throw ArithmeticException("divide by zero")
        if (cmp(a, b) < 0) return Parts(NONE, a)
        if (m == 1) { val r = IntArray(1); val q = divSmall(a, b[0], r); return Parts(q, if (r[0] == 0) NONE else r) }
        if (m > 350 && n - m > 350 && (n - m).toLong() * m > 4_000_000L) return newton(a, b)
        return knuth(a, b)
    }

    private fun knuth(a: IntArray, b: IntArray): Parts {
        val n = a.size; val m = b.size
        val f = (BASE / (b[m - 1] + 1L)).toInt()
        val u = IntArray(n + 1)
        val v = IntArray(m)
        var c = 0L
        for (i in 0 until n) { val t = a[i].toLong() * f + c; c = t / BASE; u[i] = (t - c * BASE).toInt() }
        u[n] = c.toInt(); c = 0L
        for (i in 0 until m) { val t = b[i].toLong() * f + c; c = t / BASE; v[i] = (t - c * BASE).toInt() }
        val q = IntArray(n - m + 1)
        val v1 = v[m - 1].toLong(); val v2 = v[m - 2].toLong()
        for (j in n - m downTo 0) {
            if (j and 255 == 0) Work.check()
            val num = u[j + m] * BASE + u[j + m - 1]
            var qh = num / v1
            var rh = num - qh * v1
            while (qh >= BASE || qh * v2 > rh * BASE + u[j + m - 2]) { qh--; rh += v1; if (rh >= BASE) break }
            if (qh == 0L) continue
            var borrow = 0L
            var k = j
            for (i in 0 until m) {
                val p = qh * v[i] + borrow
                borrow = p / BASE
                var t = u[k] - (p - borrow * BASE).toInt()
                if (t < 0) { t += B; borrow++ }
                u[k++] = t
            }
            val t = u[k] - borrow
            if (t < 0) {
                qh--
                var carry = 0
                k = j
                for (i in 0 until m) { val s = u[k] + v[i] + carry; if (s >= B) { u[k] = s - B; carry = 1 } else { u[k] = s; carry = 0 }; k++ }
                u[k] = 0
            } else u[k] = t.toInt()
            q[j] = qh.toInt()
        }
        val r = trim(u.copyOf(m))
        return Parts(trim(q), if (f == 1 || r.isEmpty()) r else divSmall(r, f, IntArray(1)))
    }

    /** The top [k] limbs of [a], with zeros below when it is shorter. */
    private fun top(a: IntArray, k: Int): IntArray { val r = IntArray(k); val n = min(k, a.size); System.arraycopy(a, a.size - n, r, k - n, n); return r }
    private fun shr(a: IntArray, k: Int): IntArray = if (k >= a.size) NONE else a.copyOfRange(k, a.size)

    /** About B^(2k) / d for a d of k limbs whose first is large. */
    private fun reciprocal(d: IntArray): IntArray {
        val k = d.size
        if (k <= 64) { val one = IntArray(2 * k + 1); one[2 * k] = 1; return knuth(one, d).q }
        val h = k / 2 + 2
        val rh = reciprocal(top(d, h))
        val t = mul(rh, d)
        val one = IntArray(k + h + 1); one[k + h] = 1
        return if (cmp(one, t) >= 0) add(rh, k - h, shr(mul(rh, sub(one, 0, t, 0)), 2 * h), 0)
        else sub(rh, k - h, shr(mul(rh, sub(t, 0, one, 0)), 2 * h), 0)
    }

    private fun newton(a0: IntArray, b0: IntArray): Parts {
        val f = (BASE / (b0[b0.size - 1] + 1L)).toInt()
        val a = mulSmall(a0, f); val b = mulSmall(b0, f)
        val n = a.size; val m = b.size
        val k = n - m + 3
        val inv = reciprocal(top(b, k))
        val kept = min(n, k + 1)
        var q = shr(mul(top(a, kept), inv), k + m - (n - kept))
        // The estimate is at most a few units off, either way.
        var p = mul(q, b)
        while (cmp(p, a) > 0) { q = sub(q, 0, ONE, 0); p = sub(p, 0, b, 0) }
        var r = sub(a, 0, p, 0)
        while (cmp(r, b) >= 0) { q = add(q, 0, ONE, 0); r = sub(r, 0, b, 0) }
        return Parts(q, if (f == 1 || r.isEmpty()) r else divSmall(r, f, IntArray(1)))
    }

    fun gcd(a: IntArray, b: IntArray): IntArray {
        var x = a; var y = b
        while (y.isNotEmpty()) {
            if (x.size <= 2 && y.size <= 2) {
                var p = small(x); var q = small(y)
                while (q != 0L) { val t = p % q; p = q; q = t }
                return of(p)
            }
            val t = divRem(x, y).r; x = y; y = t
        }
        return x
    }

    private fun small(a: IntArray): Long = when (a.size) { 0 -> 0L; 1 -> a[0].toLong(); else -> a[1] * BASE + a[0] }
}
