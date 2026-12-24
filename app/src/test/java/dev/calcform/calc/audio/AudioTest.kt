package dev.calcform.calc.audio

import dev.calcform.calc.core.Cue
import dev.calcform.calc.core.StyleId
import dev.calcform.calc.engine.Sections
import dev.calcform.calc.haptics.HapticPatterns
import java.io.DataOutputStream
import java.io.File
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.math.log10
import kotlin.math.max
import kotlin.math.sqrt
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Renders every sound of every style. With CF_AUDIO_DIR set, also writes them there as WAV files with a table of levels and
 * rendering times (scripts/listen.py draws their spectrograms).
 */
class AudioTest {
    private val sr = 48000f
    private val dir = System.getenv("CF_AUDIO_DIR")?.let { File(it).apply { mkdirs() } }
    private val styles = File("src/main/assets/shaders/styles").listFiles()!!.filter { it.extension == "glsl" }.sorted()

    private fun wav(name: String, d: List<Short>) {
        val f = File(dir ?: return, "$name.wav"); val b = ByteBuffer.allocate(44 + d.size * 2).order(ByteOrder.LITTLE_ENDIAN)
        b.put("RIFF".toByteArray()).putInt(36 + d.size * 2).put("WAVEfmt ".toByteArray()).putInt(16).putShort(1).putShort(2).putInt(sr.toInt()).putInt(sr.toInt() * 4).putShort(4).putShort(16).put("data".toByteArray()).putInt(d.size * 2)
        for (s in d) b.putShort(s)
        DataOutputStream(f.outputStream()).use { it.write(b.array()) }
    }

    /** The loudest 50 ms, as a small speaker plays them. */
    private fun loud(d: ShortArray): Float {
        val a = Biquad().highpass(400f, 0.707f, sr); val b = Biquad().highpass(400f, 0.707f, sr); var most = 0f; var sum = 0f; var k = 0
        for (i in d.indices step 2) { val x = a.process(d[i] / 32767f); val y = b.process(d[i + 1] / 32767f); sum += x * x + y * y; if (++k == 2400) { most = max(most, sum / 4800); sum = 0f; k = 0 } }
        return sqrt(max(most, sum / 4800))
    }

    @Test fun everyCueOfEveryStyleSounds() {
        assertTrue(styles.isNotEmpty())
        val pool = Executors.newFixedThreadPool(4); val table = StringBuffer(); val wrong = java.util.Collections.synchronizedList(ArrayList<String>())
        val jobs = styles.mapIndexed { i, f -> pool.submit {
            val name = f.nameWithoutExtension; assertTrue(name, StyleId.of(name) != null)
            val text = f.readText(); val section = Sections.first(text, "sound"); assertTrue("$name has no //@sound", section != null)
            Seeds.fix(7919L * (i + 1)); HapticPatterns(Sections.first(text, "touch"))
            val voice = KitVoice(KitSpec(section), sr); val rng = Rng(42L + i); val all = ArrayList<Short>(); var ms = 0.0
            for (cue in Cue.entries) for (v in 0 until CueLevels.variants(cue)) {
                val t0 = System.nanoTime(); val s = voice.render(cue, v, rng); ms += (System.nanoTime() - t0) / 1e6
                var peak = 0; for (x in s.data) peak = max(peak, abs(x.toInt())); val l = loud(s.data)
                if (peak / 32767f >= CueLevels.peak(cue) * 1.02f) wrong.add("$name $cue $v clips")
                // Equally loud from style to style, unless the peak would have to be too high for that.
                if (l <= CueLevels.loud(cue) * 0.33f) wrong.add("$name $cue $v is silent: %.0f %% of what it should be".format(100 * l / CueLevels.loud(cue)))
                if (v == 0) table.append("%-14s %-10s %5.2f s  peak %.2f  loud %5.1f dB%n".format(name, cue, s.frames / sr, peak / 32767f, 20 * log10(l)))
                if (dir != null && (v == 0 || cue == Cue.DIGIT || cue == Cue.EQUALS)) { for (x in s.data) all.add(x); repeat(4800) { all.add(0) } }
            }
            table.append("%-14s rendered in %.0f ms%n".format(name, ms))
            if (dir != null) wav(name, all)
        } }
        try { jobs.forEach { it.get() } } finally { pool.shutdown() }
        dir?.let { File(it, "table.txt").writeText(table.toString()) }
        assertEquals("", wrong.sorted().joinToString("; "))
    }

    @Test fun recipesAreRead() {
        val r = Recipe.of("boing o=-1 v=.5 | pop x=8 every=.05 rise=1 | marimba n=0,2,4 w=.6")
        assertEquals(listOf("boing", "pop", "marimba"), r.layers.map { it.name }); assertEquals(-1, r.layers[0].octave); assertEquals(8, r.layers[1].times); assertArrayEquals(intArrayOf(0, 2, 4), r.layers[2].notes)
        assertEquals(60, KitSpec.note("C4")); assertEquals(54, KitSpec.note("F#3")); assertEquals(46, KitSpec.note("Bb2")); assertEquals(69, KitSpec.note("A4"))
        val k = KitSpec(null); assertEquals(listOf(60, 62, 64, 67, 69, 72, 74), (0..6).map { k.step(it) }); assertEquals(57, k.step(-1))
    }
}
