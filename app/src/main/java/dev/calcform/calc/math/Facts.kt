package dev.calcform.calc.math

/** Something nice about a number, if there is anything. */
object Facts {
    /** Short, in lower case; null for ordinary numbers. */
    fun of(s: Shown): String? {
        if (s.negative || s.part > 0) return if (s.endless) endless(s) else null
        val v = s.value
        if (v.isZero) return null
        // 1 and nothing but zeros.
        if (v.top == v.low && v.digit(v.top) == 1 && v.top >= 2) return when (v.top) { 100L -> "a googol!"; else -> "10 to the power ${v.top}" }
        val x = v.long()
        if (x == null) return if (s.count <= 2000 && same(s)) "all ${s.digit(0)}s!" else if (s.count <= 400 && palindrome(s)) "the same backwards" else if (s.count <= 340) twos(v) else null
        if (x in 100..Long.MAX_VALUE && same(s)) return "all ${s.digit(0)}s!"
        if (x > 9 && straight(s)) return "counting up!"
        if (x >= 4 && x and (x - 1) == 0L) return "2 to the power ${java.lang.Long.numberOfTrailingZeros(x)}"
        for (b in intArrayOf(3, 5, 7)) { var p = b.toLong(); var e = 1; while (p < x && p <= Long.MAX_VALUE / b) { p *= b; e++ }; if (p == x && e >= 3) return "$b to the power $e" }
        var f = 6L; for (k in 4..18) { f *= k; if (f == x) return "1 × 2 × 3 … × $k" }
        if (x >= 4) { val r = Math.sqrt(x.toDouble()).toLong(); for (q in r - 1..r + 1) if (q > 1 && q * q == x) return "$q × $q" }
        if (x >= 8) { val r = Math.cbrt(x.toDouble()).toLong(); for (q in r - 1..r + 1) if (q > 1 && q * q * q == x) return "$q × $q × $q" }
        if (prime(x)) return "a prime number"
        if (x > 100 && palindrome(s)) return "the same backwards"
        if (x == 6L || x == 28L || x == 496L || x == 8128L || x == 33_550_336L) return "a perfect number"
        return null
    }

    private fun same(s: Shown): Boolean { val d = s.digit(0); for (p in 1 until s.whole) if (s.digit(p) != d) return false; return s.whole >= 3 && d != 0 }
    private fun palindrome(s: Shown): Boolean { for (p in 0 until s.whole / 2) if (s.digit(p) != s.digit(s.whole - 1 - p)) return false; return s.whole >= 3 }
    private fun straight(s: Shown): Boolean { for (p in 1 until s.whole) if (s.digit(p) != s.digit(p - 1) - 1) return false; return s.whole >= 3 }

    /** 2^n beyond what a long holds. */
    private fun twos(v: Big): String? {
        if (v.digit(0) % 2 != 0) return null
        val n = Math.round((v.top + Math.log10(v.digit(v.top) + v.digit(v.top - 1) / 10.0 + v.digit(v.top - 2) / 100.0 + v.digit(v.top - 3) / 1000.0)) / Math.log10(2.0))
        var r = Big.ONE; var b = Big.of(2); var e = n
        while (e > 0) { if (e and 1L == 1L) r *= b; e = e shr 1; if (e > 0) b *= b }
        return if (r == v) "2 to the power $n" else null
    }

    /** The digits that come round again and again. */
    private fun endless(s: Shown): String? {
        val n = s.part.toInt(); if (n < 8) return null
        for (len in 1..6) for (from in 0..2) {
            // The last two digits may be rounded.
            val to = n - 2
            if (from + 2 * len > to) continue
            if ((from + len until to).all { s.digit(-(it + 1L)) == s.digit(-(it + 1L - len)) }) return (0 until len).joinToString("") { s.digit(-(from + it + 1L)).toString() } + " for ever and ever"
        }
        return "it never ends"
    }

    fun prime(n: Long): Boolean {
        if (n < 2) return false
        for (p in intArrayOf(2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)) { if (n == p.toLong()) return true; if (n % p == 0L) return false }
        return java.math.BigInteger.valueOf(n).isProbablePrime(40)
    }
}
