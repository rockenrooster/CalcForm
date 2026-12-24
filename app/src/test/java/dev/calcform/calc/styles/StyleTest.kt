package dev.calcform.calc.styles

import dev.calcform.calc.core.StyleId
import dev.calcform.calc.engine.Sections
import java.io.File
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/** The first line of every style file: what the interface around the calculator is painted with. */
class StyleTest {
    private val assets = File("src/main/assets").let { if (it.exists()) it else File("app/src/main/assets") }
    private val styles = StyleId.entries.map { Style(it, Sections.first(File(assets, it.file).readText(), "style")) }

    private fun light(c: Long): Double { fun l(s: Int): Double { val v = ((c shr s) and 255) / 255.0; return if (v <= 0.04045) v / 12.92 else ((v + 0.055) / 1.055).pow(2.4) }; return 0.2126 * l(16) + 0.7152 * l(8) + 0.0722 * l(0) }
    private fun contrast(a: Long, b: Long): Double { val x = light(a); val y = light(b); return (max(x, y) + 0.05) / (min(x, y) + 0.05) }

    @Test fun wordsAreReadableInEveryStyle() {
        val weak = styles.flatMap { s ->
            listOf(
                Triple("ink on panel", contrast(s.ink, s.panel), 7.0), Triple("dim on panel", contrast(s.dim, s.panel), 4.5), Triple("on accent", contrast(s.onAccent, s.accent), 4.5), Triple("accent on panel", contrast(s.accent, s.panel), 3.0),
                Triple("ink on its halo", contrast(s.ink, s.halo), 7.0), Triple("dim on its halo", contrast(s.dim, s.halo), 4.5),
            ).filter { it.second < it.third }.map { "${s.name}: ${it.first} ${"%.1f".format(it.second)}, wanted ${it.third}" }
        }
        assertTrue(weak.joinToString("\n", "\n"), weak.isEmpty())
    }

    @Test fun everyStyleHasItsNameAndPicture() {
        assertTrue("${styles.size} styles", styles.size >= 20); assertEquals("names", styles.size, styles.map { it.name }.toSet().size)
        for (s in styles) { assertTrue("${s.id} has no line about it", s.tagline.isNotEmpty()); assertTrue("${s.id} has no picture (scripts/thumbs.py)", File(assets, "thumbs/${s.id.name.lowercase()}.webp").length() > 2000) }
    }
}
