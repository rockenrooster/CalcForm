package dev.calcform.calc.math

import java.util.concurrent.Callable
import java.util.concurrent.ExecutionException
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit
import java.util.concurrent.ThreadPoolExecutor

/**
 * Products of very long numbers: the convolution modulo three primes, put together again with the Chinese remainder
 * theorem. Good for 2^24 limbs, about 150 million digits.
 */
internal object Ntt {
    private val P = intArrayOf(167_772_161, 469_762_049, 754_974_721)
    private val G = intArrayOf(3, 3, 11)
    private const val MAX_LOG = 24
    private val fields = Array(3) { Field(P[it], G[it]) }

    private val pool = (Executors.newFixedThreadPool(2) { r -> Thread(r, "cf-math-help").apply { isDaemon = true; priority = Thread.NORM_PRIORITY - 1 } } as ThreadPoolExecutor)
        .apply { setKeepAliveTime(10, TimeUnit.SECONDS); allowCoreThreadTimeOut(true) }

    /** Arithmetic modulo one prime below 2^30, in Montgomery's form (R = 2^32). */
    class Field(val p: Int, g: Int) {
        val pl = p.toLong()
        /** -1/p mod 2^32. */
        private val neg: Int
        private val r2: Int
        private val gen: Int
        /** roots[h + j] = (2h-th root of unity)^j for h below [TABLE]. */
        private var roots = IntArray(0)
        private var inverse = IntArray(0)

        init {
            var x = 1
            repeat(5) { x *= 2 - p * x }
            neg = -x
            var r = 1L
            repeat(64) { r = (r shl 1) % pl }
            r2 = r.toInt()
            gen = g
        }

        /** a * b / R. */
        fun mul(a: Int, b: Int): Int {
            val t = a.toLong() * b
            val m = (t.toInt() * neg).toLong() and 0xFFFFFFFFL
            val u = ((t + m * pl) ushr 32).toInt() - p
            return u + ((u shr 31) and p)
        }
        fun into(a: Int) = mul(a, r2)
        fun pow(a: Int, e: Long): Int { var r = into(1); var b = a; var k = e; while (k > 0) { if (k and 1L == 1L) r = mul(r, b); b = mul(b, b); k = k shr 1 }; return r }
        fun inv(a: Int) = pow(a, pl - 2)
        /** The 2^log-th root of unity. */
        private fun root(log: Int, back: Boolean): Int { val w = pow(into(gen), (pl - 1) shr log); return if (back) inv(w) else w }

        @Synchronized private fun prepare() {
            if (roots.isNotEmpty()) return
            fun table(back: Boolean): IntArray {
                val t = IntArray(TABLE)
                var h = 1; var log = 1
                while (h < TABLE) {
                    val w = root(log, back); var x = into(1)
                    for (j in 0 until h) { t[h + j] = x; x = mul(x, w) }
                    h = h shl 1; log++
                }
                return t
            }
            inverse = table(true)
            roots = table(false)
        }

        private fun forward(a: IntArray, at: Int, log: Int, quit: End) {
            if (log > SPLIT) { down(a, at, log); quit.check(); forward(a, at, log - 1, quit); forward(a, at + (1 shl (log - 1)), log - 1, quit); return }
            for (l in log downTo 1) { val n = 1 shl l; var o = at; val end = at + (1 shl log); while (o < end) { down(a, o, l); o += n } }
        }

        private fun backward(a: IntArray, at: Int, log: Int, quit: End) {
            if (log > SPLIT) { backward(a, at, log - 1, quit); backward(a, at + (1 shl (log - 1)), log - 1, quit); quit.check(); up(a, at, log); return }
            for (l in 1..log) { val n = 1 shl l; var o = at; val end = at + (1 shl log); while (o < end) { up(a, o, l); o += n } }
        }

        private fun down(a: IntArray, o: Int, log: Int) {
            val h = 1 shl (log - 1); val p = p
            if (h < TABLE) {
                val t = roots
                for (j in 0 until h) {
                    val x = a[o + j]; val y = a[o + j + h]
                    var s = x + y - p; s += (s shr 31) and p
                    var d = x - y; d += (d shr 31) and p
                    a[o + j] = s; a[o + j + h] = mul(d, t[h + j])
                }
            } else {
                val w = root(log, false); var c = into(1)
                for (j in 0 until h) {
                    val x = a[o + j]; val y = a[o + j + h]
                    var s = x + y - p; s += (s shr 31) and p
                    var d = x - y; d += (d shr 31) and p
                    a[o + j] = s; a[o + j + h] = mul(d, c); c = mul(c, w)
                }
            }
        }

        private fun up(a: IntArray, o: Int, log: Int) {
            val h = 1 shl (log - 1); val p = p
            if (h < TABLE) {
                val t = inverse
                for (j in 0 until h) {
                    val x = a[o + j]; val y = mul(a[o + j + h], t[h + j])
                    var s = x + y - p; s += (s shr 31) and p
                    var d = x - y; d += (d shr 31) and p
                    a[o + j] = s; a[o + j + h] = d
                }
            } else {
                val w = root(log, true); var c = into(1)
                for (j in 0 until h) {
                    val x = a[o + j]; val y = mul(a[o + j + h], c); c = mul(c, w)
                    var s = x + y - p; s += (s shr 31) and p
                    var d = x - y; d += (d shr 31) and p
                    a[o + j] = s; a[o + j + h] = d
                }
            }
        }

        fun convolve(a: IntArray, b: IntArray, log: Int, quit: End): IntArray {
            prepare()
            val n = 1 shl log
            val x = IntArray(n)
            for (i in a.indices) x[i] = a[i] % p
            forward(x, 0, log, quit)
            // Pointwise, with the 1/n of the way back and Montgomery's factors made good at once.
            val c = mul(inv(into(n % p)), r2)
            if (a === b) for (i in 0 until n) x[i] = mul(mul(x[i], x[i]), c)
            else {
                val y = IntArray(n)
                for (i in b.indices) y[i] = b[i] % p
                forward(y, 0, log, quit)
                for (i in 0 until n) x[i] = mul(mul(x[i], y[i]), c)
            }
            backward(x, 0, log, quit)
            return x
        }

        private companion object {
            const val TABLE = 1 shl 15
            const val SPLIT = 14
        }
    }

    /** One product: whether the threads working on it should stop, because of AC or because one of them has failed. */
    class End { @Volatile var now = false; fun check() { Work.check(); if (now) throw Stopped() } }

    fun mul(a: IntArray, b: IntArray): IntArray {
        val len = a.size + b.size
        var log = 1; while ((1 shl log) < len) log++
        if (log > MAX_LOG) throw TooBig()
        val side = log in 12..21
        Work.room((if (a === b) 3L else if (side) 6L else 4L) * (1L shl log) + len)
        val end = End()
        val r: Array<IntArray> = if (side) {
            val jobs = List(2) { k -> pool.submit(Callable { fields[k].convolve(a, b, log, end) }) }
            try {
                val last = fields[2].convolve(a, b, log, end)
                arrayOf(jobs[0].get(), jobs[1].get(), last)
            } catch (e: Throwable) {
                // Nobody goes on calculating (and holding memory) for a product that is not wanted any more.
                end.now = true
                for (j in jobs) try { j.get() } catch (_: ExecutionException) { }
                throw (e as? ExecutionException)?.cause ?: e
            }
        } else Array(3) { fields[it].convolve(a, b, log, end) }
        return join(r[0], r[1], r[2], len)
    }

    private val p1 = P[0].toLong()
    private val f2 = fields[1]
    private val f3 = fields[2]
    // In Montgomery's form twice over, so that one product takes a plain number to a plain number.
    private val inv12 = f2.inv(f2.into((p1 % P[1]).toInt()))
    private val inv13 = f3.inv(f3.into((p1 % P[2]).toInt()))
    private val inv23 = f3.inv(f3.into((P[1].toLong() % P[2]).toInt()))
    private val hi = p1 * P[1] / Mag.BASE
    private val lo = p1 * P[1] % Mag.BASE

    private fun join(a: IntArray, b: IntArray, c: IntArray, len: Int): IntArray {
        val out = IntArray(len)
        val q2 = P[1]; val q3 = P[2]
        var carry = 0L
        for (i in 0 until len) {
            val x1 = a[i]
            var d = b[i] - x1; d += (d shr 31) and q2
            val x2 = f2.mul(d, inv12)
            var e = c[i] - x1; e += (e shr 31) and q3
            var g = f3.mul(e, inv13) - x2; g += (g shr 31) and q3
            val x3 = f3.mul(g, inv23).toLong()
            val t = carry + x1 + x2 * p1 + x3 * lo
            val up = t / Mag.BASE
            out[i] = (t - up * Mag.BASE).toInt()
            carry = up + x3 * hi
        }
        return Mag.trim(out)
    }
}
