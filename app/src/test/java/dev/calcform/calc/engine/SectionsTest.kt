package dev.calcform.calc.engine

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class SectionsTest {
    private val text = "// A style.\n//@style name=\"Deep Sea\" tagline=\"Glass bubbles, far down\" base=#02101C light=0\n//@pad shape=round gap=9\n//@common\nconst vec3 A = #FF8000;\n#define X 1\n//@sprites fish count=12 layer=scene\n//@vert\nvoid main() {}\n"

    @Test fun splitsAndReadsWords() {
        val s = Sections.split(text)
        assertEquals(listOf("", "style", "pad", "common", "sprites", "vert"), s.map { it.kind })
        assertEquals("Deep Sea", s[1].args["name"]); assertEquals("Glass bubbles, far down", s[1].args["tagline"]); assertEquals("#02101C", s[1].args["base"]); assertEquals(9f, s[2].float("gap", 0f), 0f)
        assertEquals("fish", s[4].name); assertEquals(12, s[4].int("count", 0)); assertEquals(5, s[3].line)
    }

    @Test fun coloursBecomeLinearConstants() {
        val c = Sections.split(text).first { it.kind == "common" }.code
        assertTrue(c, "vec3(1.00000, 0.21586, 0.00000)" in c); assertTrue(c, "#define X 1" in c)
    }

    @Test fun findsTheFirstLineAlone() {
        assertEquals("Deep Sea", Sections.first(text, "style")?.args?.get("name")); assertNull(Sections.first(text, "digits")); assertEquals("a", Sections.first("//@style name=a", "style")?.args?.get("name"))
    }
}
