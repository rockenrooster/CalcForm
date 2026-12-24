package dev.calcform.calc.math

/** English names of numbers, however long (the system of Conway and Wechsler; the common names below a vigintillion). */
object Names {
    private val SMALL = arrayOf("zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen")
    private val TENS = arrayOf("", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety")
    private val FIRST = arrayOf("nilli", "milli", "billi", "trilli", "quadrilli", "quintilli", "sextilli", "septilli", "octilli", "nonilli")
    private val U = arrayOf("", "un", "duo", "tre", "quattuor", "quin", "se", "septe", "octo", "nove")
    private val T = arrayOf("", "deci", "viginti", "triginta", "quadraginta", "quinquaginta", "sexaginta", "septuaginta", "octoginta", "nonaginta")
    private val TM = arrayOf("", "n", "ms", "ns", "ns", "ns", "n", "n", "mx", "")
    private val H = arrayOf("", "centi", "ducenti", "trecenti", "quadringenti", "quingenti", "sescenti", "septingenti", "octingenti", "nongenti")
    private val HM = arrayOf("", "nx", "n", "ns", "ns", "ns", "n", "n", "mx", "")

    /** 0..999 999 in words. */
    fun words(n: Int): String {
        if (n < 20) return SMALL[n]
        if (n < 100) return TENS[n / 10] + if (n % 10 == 0) "" else "-" + SMALL[n % 10]
        if (n < 1000) return SMALL[n / 100] + " hundred" + if (n % 100 == 0) "" else " " + words(n % 100)
        return words(n / 1000) + " thousand" + if (n % 1000 == 0) "" else " " + words(n % 1000)
    }

    private fun group(n: Int): String {
        if (n < 10) return FIRST[n]
        val u = n % 10; val t = n / 10 % 10; val h = n / 100
        val marks = if (t > 0) TM[t] else HM[h]
        val unit = U[u] + when (u) {
            3 -> if ('s' in marks || 'x' in marks) "s" else ""
            6 -> if ('x' in marks) "x" else if ('s' in marks) "s" else ""
            7, 9 -> if ('m' in marks) "m" else if ('n' in marks) "n" else ""
            else -> ""
        }
        val s = unit + T[t] + H[h]
        return s.dropLast(1) + "illi"
    }

    /** The name of 10^(3n + 3): 1 = million, 2 = billion, 100 = centillion ... */
    fun illion(n: Long): String {
        if (n == 0L) return "thousand"
        if (n == 16L) return "sexdecillion"
        if (n == 19L) return "novemdecillion"
        val groups = ArrayList<Int>(); var x = n
        while (x > 0) { groups.add((x % 1000).toInt()); x /= 1000 }
        return groups.asReversed().joinToString("") { group(it) } + "on"
    }

    /** What to call a number: all of it in words when it is small, else its first digits and the name of its size. */
    fun of(s: Shown): String {
        val minus = if (s.negative && !s.value.isZero) "minus " else ""
        val top = s.whole - 1
        if (top < 6) {
            var n = 0; for (p in top downTo 0) n = n * 10 + s.digit(p)
            if (s.part == 0L) return minus + words(n)
            if (s.part > 4 || top > 3) return ""
            return minus + words(n) + " point " + (1..s.part).joinToString(" ") { SMALL[s.digit(-it)] }
        }
        val g = top / 3
        var lead = 0; for (p in top downTo g * 3) lead = lead * 10 + s.digit(p)
        // Two more digits when there is anything after them.
        val a = s.digit(g * 3 - 1); val b = s.digit(g * 3 - 2)
        val more = if (a == 0 && b == 0) "" else "." + a + if (b == 0) "" else b.toString()
        return "$minus$lead$more ${illion(g - 1)}"
    }

    /** Digits worth a celebration once the names have become too long for a banner. */
    private val MANY = longArrayOf(1_000, 10_000, 100_000, 1_000_000, 10_000_000, 100_000_000, 1_000_000_000)
    /** The last name that fits: 10^63. */
    private const val LAST = 20L

    /** How far a number has come: 0 below a million, 1 million, 2 billion ... 20 vigintillion, then by its count of digits. */
    fun size(s: Shown): Int {
        val n = (s.whole - 1) / 3 - 1
        if (n < 1) return 0
        val more = MANY.count { s.whole >= it }
        return minOf(n, LAST).toInt() + more
    }

    /** What to shout when a number has reached [size]. */
    fun banner(size: Int): String {
        val more = size - LAST.toInt()
        if (more <= 0) return if (size < 1) "" else illion(size.toLong())
        val n = MANY[minOf(more, MANY.size) - 1]
        return (if (n < 1_000_000) "%,d".format(java.util.Locale.US, n) else if (n < 1_000_000_000) "${n / 1_000_000} million" else "1 billion") + " digits"
    }
}
