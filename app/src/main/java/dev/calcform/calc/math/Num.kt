package dev.calcform.calc.math

import kotlin.math.max

/**
 * An exact value: [n] / [d]. Everything whose digits end has d = 1; else d is whole, has no factor 2 or 5 and nothing in
 * common with n, so that 1 ÷ 3 × 3 is 1 again. Only a very long d is given up for a rounded decimal.
 */
class Num private constructor(val n: Big, val d: Big) {
    val isZero: Boolean get() = n.isZero
    /** The digits go on for ever. */
    val endless: Boolean get() = d != Big.ONE

    operator fun unaryMinus() = Num(-n, d)
    operator fun plus(o: Num): Num = if (d == o.d) make(n + o.n, d) else make(n * o.d + o.n * d, d * o.d)
    operator fun minus(o: Num) = this + -o
    operator fun times(o: Num) = make(n * o.n, d * o.d)
    fun square() = make(n * n, if (endless) d * d else d)
    /** Times 10^[k]. */
    fun shift(k: Long) = Num(n.shift(k), d)

    operator fun div(o: Num): Num {
        if (o.isZero) throw ArithmeticException("divide by zero")
        if (isZero) return ZERO
        // n / (d b), where b = on / od: its zeros, twos and fives become digits.
        var top = if (o.n.sign < 0) -(n * o.d) else n * o.d
        var x = o.n.mag
        top = top.shift(-9L * o.n.exp)
        if (d != Big.ONE) x = Mag.mul(x, d.mag)
        if (x.size <= STRIP) {
            var twos = 0; var fives = 0
            val rem = IntArray(1)
            for (unit in intArrayOf(512, 2)) while (x[0] % unit == 0) { x = Mag.divSmall(x, unit, rem); twos += if (unit == 512) 9 else 1; Work.check() }
            for (unit in intArrayOf(1_953_125, 5)) while (x[0] % unit == 0) { x = Mag.divSmall(x, unit, rem); fives += if (unit == 5) 1 else 9; Work.check() }
            val both = minOf(twos, fives); twos -= both; fives -= both
            var m = Mag.ONE
            val f = if (twos > 0) 5 else 2; var k = max(twos, fives); val step = if (f == 5) 12 else 29
            var power = 1; repeat(step) { power *= f }
            // Many factors: by squaring, few: one after another.
            if (k > step) { m = pow(f, k / step * step, step, power); k %= step }
            var rest = 1; repeat(k) { rest *= f }
            m = Mag.mulSmall(m, rest)
            top = (top * Big.make(1, m, 0)).shift(-(both + max(twos, fives)).toLong())
        }
        return make(top, Big.make(1, x, 0))
    }

    private fun pow(f: Int, k: Int, step: Int, power: Int): IntArray {
        var e = k / step; var b = intArrayOf(power); var r = Mag.ONE
        while (e > 0) { if (e and 1 == 1) r = Mag.mul(r, b); e = e shr 1; if (e > 0) b = Mag.mul(b, b) }
        return r
    }

    /** As a decimal that ends: exact if it does, else rounded to [digits] digits, but to no fewer than [least] places. */
    fun decimal(digits: Int, least: Int = 4): Big {
        if (!endless) return n
        val lead = n.top - d.top                        // the first digit stands there or one lower
        val places = max(least.toLong(), digits - 1L - lead)
        // Two digits to spare: one for a first digit that stands lower, one to round by.
        val a = n.abs.shift(places + 2)
        val q = Mag.divRem(if (a.exp >= 0) a.limbs() else whole(a), d.limbs()).q
        val r = Big.make(n.sign, q, 0).shift(-places - 2)
        return r.round(-max(least.toLong(), digits - 1L - r.top))
    }

    private fun whole(a: Big): IntArray = a.cut(0).limbs()

    override fun equals(other: Any?) = other is Num && n == other.n && d == other.d
    override fun hashCode() = n.hashCode() * 31 + d.hashCode()
    override fun toString() = if (endless) "$n/$d" else n.toString()

    companion object {
        /** Divisors longer than this many limbs are not searched for twos and fives. */
        private const val STRIP = 2500
        /** Fractions with a longer divisor (3,600 digits) become decimals. */
        private const val KEEP = 400
        /** Digits of such a decimal. */
        const val ROUGH = 1000

        val ZERO = Num(Big.ZERO, Big.ONE)
        fun of(b: Big) = Num(b, Big.ONE)
        /** What [n] and [d] of a value were, read back from a file; null when they cannot have been. */
        internal fun again(n: Big, d: Big): Num? = if (d.sign == 1 && d.isWhole) (if (n.isZero) ZERO else Num(n, d)) else null
        fun of(x: Long) = Num(Big.of(x), Big.ONE)
        fun parse(s: String): Num { val i = s.indexOf('/'); return if (i < 0) of(Big.parse(s)) else make(Big.parse(s.substring(0, i)), Big.parse(s.substring(i + 1))) }

        /** [d] > 0, without factors 2 and 5 unless it was too long to look. */
        private fun make(n: Big, d: Big): Num {
            if (n.isZero) return ZERO
            if (d == Big.ONE) return Num(n, d)
            var a = n.mag; var b = d.limbs()
            if (b.size <= KEEP) {
                val g = Mag.gcd(b, Mag.divRem(a, b).r)
                if (Mag.cmp(g, Mag.ONE) != 0) { a = Mag.divRem(a, g).q; b = Mag.divRem(b, g).q }
                return Num(Big.make(n.sign, a, n.exp), Big.make(1, b, 0))
            }
            val p = Mag.divRem(a, b)
            if (p.r.isEmpty()) return of(Big.make(n.sign, p.q, n.exp))
            return of(Num(n, d).decimal(ROUGH, 40))
        }
    }
}
