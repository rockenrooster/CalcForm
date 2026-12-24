package dev.calcform.calc.audio

import dev.calcform.calc.core.Cue
import dev.calcform.calc.engine.Section
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

/**
 * One instrument in a recipe and how it is played: `marimba n=0,2,4 every=.06 v=.8 w=.5`. Notes are steps of the style's
 * five-note scale, so nothing a kit plays can clash.
 */
internal class Layer(val name: String, private val a: Map<String, String>) {
    fun f(k: String, or: Float) = a[k]?.toFloatOrNull() ?: or
    /** Seconds until it sounds. */
    val at = f("at", 0f)
    /** One note after the other, [every] seconds apart. */
    val notes: IntArray = a["n"]?.split(',')?.mapNotNull { it.toIntOrNull() }?.toIntArray()?.takeIf { it.isNotEmpty() } ?: intArrayOf(0)
    val every = f("every", 0.06f)
    /** So many times, each [rise] steps above the last. */
    val times = f("x", 1f).toInt().coerceIn(1, 80)
    val rise = f("rise", 0f).toInt()
    val octave = f("o", 0f).toInt()
    val vel = f("v", 0.8f)
    /** Loudness of the last against the first. */
    val fade = f("fade", 1f)
    val pan = f("p", 0f); val width = f("w", 0f); val jitter = f("j", 0f)
    /** Only from this level of the combo on. */
    val from = f("from", 0f).toInt()
    /** Follows the note of the key, the level of the combo (n=1 follows, 0 stays). */
    val follow = f("follow", 1f) > 0.5f
    override fun toString() = name
}

internal class Recipe(val layers: List<Layer>) {
    companion object {
        /** Layers stand between bars: `boing o=-1 v=.5 | pop x=8 every=.05 rise=1`. */
        fun of(s: String): Recipe = Recipe(s.split('|').map { it.trim() }.filter { it.isNotEmpty() }.map { l ->
            val w = l.split(' ').filter { it.isNotEmpty() }
            Layer(w[0], w.drop(1).associate { it.substringBefore('=') to it.substringAfter('=') })
        })
    }
}

/** What a style sounds like, from `//@sound` in its file. docs/SOUND.md explains the words. */
internal class KitSpec(s: Section?) {
    private val a = s?.args ?: emptyMap()
    private fun f(k: String, or: Float) = a[k]?.toFloatOrNull() ?: or
    /** Lowest note of the scale, MIDI. */
    val key: Int = note(a["key"] ?: "C4")
    val scale: IntArray = when (a["scale"]) {
        "minor" -> intArrayOf(0, 3, 5, 7, 10); "yo" -> intArrayOf(0, 2, 5, 7, 9); "hira" -> intArrayOf(0, 2, 3, 7, 8); "dorian" -> intArrayOf(0, 2, 3, 7, 9)
        "lydian" -> intArrayOf(0, 4, 6, 7, 11); "blues" -> intArrayOf(0, 3, 5, 6, 10); "sus" -> intArrayOf(0, 2, 5, 7, 10); "fifths" -> intArrayOf(0, 5, 7, 10, 12)
        else -> intArrayOf(0, 2, 4, 7, 9)
    }
    /** The room small sounds are in, and the one for big moments; how much of it. */
    val room = a["room"] ?: "small"; val hall = a["hall"] ?: "hall"
    val wet = f("wet", 0.16f); val wetBig = f("wetbig", 0.28f)
    val low = f("lowpass", 0f); val high = f("highpass", 0f); val drive = f("drive", 0f); val crush = f("crush", 0f); val hold = f("hold", 1f).toInt()

    private fun r(k: String, or: String) = Recipe.of(a[k] ?: or)
    private val digits = a["digits"] ?: "marimba v=.8"
    private val recipes: Array<Recipe> = Array(Cue.entries.size) { i ->
        when (Cue.entries[i]) {
            Cue.DIGIT -> r("digits", "marimba v=.8")
            Cue.OPERATOR -> r("operator", "$digits | block f=520 v=.6")
            Cue.FUNCTION -> r("function", digits)
            Cue.BACK -> r("back", "pop f=520 v=.7")
            Cue.EQUALS -> r("equals", "marimba n=0,2,4 every=.06 | boom f=60 v=.5 from=3")
            Cue.CLEAR -> r("clear", "whoosh f=900 to=200 d=.4 v=.8")
            Cue.CELEBRATE -> r("party", "${digits.substringBefore('|')} n=0,2,4,5,7,9 every=.07 w=.7 | sparkle x=40 d=1.2 v=.3")
            Cue.NO -> r("no", "${digits.substringBefore('|')} n=1,0 o=-1 every=.09")
            // The interface speaks with the voice of the figures.
            Cue.OPEN -> Recipe.of("${first()} n=2,4 every=.07 v=.6"); Cue.CLOSE -> Recipe.of("${first()} n=4,2 every=.07 v=.6")
            Cue.TOGGLE -> Recipe.of("${first()} n=3 v=.6"); Cue.STYLE -> Recipe.of("${first()} n=0,2,4,5,7 every=.065 v=.7 w=.6")
        }
    }
    private fun first() = digits.substringBefore('|').trim().split(' ').filterNot { it.startsWith("n=") || it.startsWith("v=") }.joinToString(" ")
    fun of(c: Cue): Recipe = recipes[c.ordinal]

    /** The [k]-th step of the scale, MIDI. */
    fun step(k: Int): Int = key + scale[Math.floorMod(k, 5)] + 12 * Math.floorDiv(k, 5)

    companion object {
        /** "C4" = 60, "F#3", "Bb2". */
        fun note(s: String): Int {
            val base = "C.D.EF.G.A.B".indexOf(s[0]); var i = 1; var n = base
            if (i < s.length && s[i] == '#') { n++; i++ } else if (i < s.length && s[i] == 'b') { n--; i++ }
            return n + 12 * ((s.substring(i).toIntOrNull() ?: 4) + 1)
        }
    }
}

/** Plays a kit's recipes into samples. Rendering is offline, on the cue bank's thread; each instance is single-threaded. */
internal class KitVoice(private val kit: KitSpec, private val sr: Float) {
    private val rv = Reverb(sr, 2.6f)

    fun render(cue: Cue, variant: Int, rng: Rng): CueSample {
        val big = cue == Cue.EQUALS || cue == Cue.CLEAR || cue == Cue.CELEBRATE || cue == Cue.STYLE
        val seconds = when (cue) { Cue.DIGIT, Cue.TOGGLE, Cue.BACK, Cue.NO, Cue.FUNCTION -> 0.9f; Cue.OPERATOR, Cue.OPEN, Cue.CLOSE -> 1.1f; Cue.EQUALS -> 2.1f + 0.08f * min(variant, CueLevels.LEVELS - 1); Cue.CLEAR -> 2.0f; Cue.STYLE -> 1.8f; Cue.CELEBRATE -> 3.2f }
        // Which note of the scale the whole follows, and how far the combo has come.
        val up = when (cue) { Cue.DIGIT -> variant; Cue.OPERATOR -> variant; Cue.FUNCTION -> 4 + variant; Cue.EQUALS -> variant; Cue.CELEBRATE -> variant * 2; else -> 0 }
        val level = if (cue == Cue.EQUALS) variant else if (cue == Cue.CLEAR) variant * 3 else 9
        val bus = Bus(sr, seconds)
        val voices = if (cue == Cue.EQUALS) CueLevels.voices(variant) else listOf(up to 1f)
        for (l in kit.of(cue).layers) if (level >= l.from) { if (l.follow) for ((step, loud) in voices) bus.play(l, step, loud, rng) else bus.play(l, 0, 1f, rng) }
        if (kit.high > 0f) bus.highpass(kit.high)
        if (kit.low > 0f) bus.lowpass(kit.low)
        if (kit.drive > 0f) bus.saturate(1f + kit.drive)
        if (kit.crush > 0f) bus.crush(kit.crush, max(1, kit.hold))
        room(if (big) kit.hall else kit.room)
        bus.reverb(rv, if (big) kit.wetBig else kit.wet)
        bus.fadeOut(seconds * 0.7f, seconds)
        return bus.toSample(CueLevels.peak(cue), CueLevels.loud(cue) * (if (cue == Cue.EQUALS) 0.82f + 0.026f * min(variant, CueLevels.LEVELS - 1) else 1f))
    }

    private fun room(name: String) = when (name) {
        "none" -> rv.set(0.3f, 0.12f, 6000f, 0.001f, 0.6f); "box" -> rv.set(0.45f, 0.4f, 6500f, 0.003f, 0.7f); "tile" -> rv.set(0.6f, 0.7f, 9000f, 0.006f, 0.72f); "small" -> rv.set(0.8f, 0.8f, 5200f, 0.008f, 0.7f)
        "studio" -> rv.set(1.0f, 1.1f, 6500f, 0.012f, 0.72f); "cave" -> rv.set(2.2f, 3.2f, 3600f, 0.04f, 0.76f); "ice" -> rv.set(2.0f, 3.0f, 9000f, 0.03f, 0.76f); "church" -> rv.set(2.5f, 5.0f, 4200f, 0.045f, 0.76f)
        "space" -> rv.set(2.6f, 4.4f, 5200f, 0.05f, 0.77f); "water" -> rv.set(1.8f, 2.6f, 2200f, 0.02f, 0.76f); "street" -> rv.set(1.5f, 1.8f, 5000f, 0.03f, 0.7f); else -> rv.set(1.7f, 2.2f, 5200f, 0.022f, 0.74f)
    }

    /** [up]: so many steps above the recipe's notes. */
    private fun Bus.play(l: Layer, up: Int, loud: Float, rng: Rng) {
        val total = l.notes.size * l.times
        var k = 0
        for (r in 0 until l.times) for (n in l.notes) {
            val u = if (total > 1) k / (total - 1f) else 0f
            val t = max(0f, l.at + l.every * k + (if (l.jitter > 0f) l.jitter * rng.bi() else 0f))
            val m = kit.step(n + r * l.rise + up) + 12 * l.octave
            val v = loud * l.vel * (1f + (l.fade - 1f) * u) * (if (l.jitter > 0f) rng.range(0.7f, 1f) else 1f)
            val pan = (l.pan + if (total > 1) l.width * (if (l.jitter > 0f) rng.bi() else u * 2f - 1f) else 0f).coerceIn(-1f, 1f)
            sound(l, t, midiHz(m.toFloat()), v, pan, rng, up)
            k++
        }
    }

    /** [note]: the frequency the recipe's note has; f= takes its place, and then follows it by [up] steps of the scale. */
    private fun Bus.sound(l: Layer, t: Float, note: Float, v: Float, p: Float, rng: Rng, up: Int) {
        val shift = if (l.follow && up != 0) 2f.pow((kit.step(up) - kit.step(0)) / 12f) else 1f
        fun fixed(or: Float) = l.f("f", 0f).let { if (it > 0f) it * shift.pow(l.f("track", 0.35f)) else or }
        val d = l.f("d", 1f); val b = l.f("b", 1f)
        when (l.name) {
            "marimba" -> marimba(t, fixed(note), v, p, rng, d); "kalimba" -> kalimba(t, fixed(note), v, p, rng, d); "celesta" -> celesta(t, fixed(note), v, p, rng, 0.5f * d, b); "tine" -> tine(t, fixed(note), v, p, rng, 0.5f * d, b)
            "bell" -> bell(t, fixed(note), v, p, rng, 0.5f * d, b); "gong" -> gong(t, fixed(note), v, p, rng, 0.6f * d, b); "glass" -> glass(t, fixed(note), v, p, 1.4f * d, 0.002f, b); "handpan" -> handpan(t, fixed(note), v, p, rng, 0.7f * d)
            "string" -> string(t, fixed(note), 0.7f * v, p, rng, 1.6f * d, (0.6f * b).coerceIn(0f, 1f)); "epiano" -> epiano(t, fixed(note), v, p, 1.4f * d); "fm" -> fm(t, fixed(note), l.f("ratio", 2f), l.f("index", 2f), 0.9f * d, 0.5f * v, p)
            "pluck" -> pluck(t, fixed(note), 0.8f * v, p, 0.22f * d, 700f * b, 3600f * b, l.f("q", 1.4f)); "organ" -> organ(t, floatArrayOf(fixed(note)), 0.4f * d, 1.6f * v, rng, full = b); "choir" -> choir(t, floatArrayOf(fixed(note)), 1.2f * d, 1.8f * v, rng, 0.2f)
            "flute" -> flute(t, fixed(note), 0.45f * d, 0.5f * v, p, rng); "bowed" -> bowed(t, fixed(note), 1.1f * d, 1.4f * v, p, 0.2f, b); "furin" -> furin(t, fixed(note), v, p, rng, 0.8f * d); "ping" -> ping(t, fixed(note), 0.6f * v, p, 0.9f * d)
            "whale" -> whale(t, fixed(note), l.f("to", 0f).let { if (it > 0f) it else fixed(note) * 0.7f }, 1.1f * d, 0.6f * v, p); "waterphone" -> waterphone(t, fixed(note), 1.4f * d, 1.3f * v, p, rng); "swell" -> swell(t, fixed(note), 1.0f * d, 0.5f * v, 0.3f, 0.4f, p)
            "pad" -> pad(t, floatArrayOf(fixed(note), fixed(note) * 1.5f), 0.7f * d, 0.12f, 0.8f, 0.7f * v, 1800f * b, rng); "sine" -> tone(t, fixed(note), 0.10f * d, 0.6f * v, p, Shape.CIRCLE, 0.4f * d); "triangle" -> tone(t, fixed(note), 0.10f * d, 0.6f * v, p, Shape.TRIANGLE, 0.5f * d)
            "square" -> tone(t, fixed(note), 0.07f * d, 0.45f * v, p, Shape.SQUARE, 0.5f * d, 0.001f, 0.006f)
            "pop" -> pop(t, fixed(note), v, p); "boing" -> boing(t, fixed(note), 0.7f * v, p, 0.6f * d); "thump" -> thump(t, fixed(90f), v, p, 0.2f * d, l.f("drop", 2f)); "kick" -> kick(t, v); "snare" -> snare(t, v, p, rng); "hat" -> hat(t, v, p, rng, 0.045f * d); "clap" -> { for (q in 0..3) noiseBurst(t + 0.011f * q, if (q == 3) 0.14f else 0.012f, rng, 900f, 6500f, 0.5f * v, p, shape = 3f) }
            "taiko" -> taiko(t, fixed(75f), v, p, rng); "anvil" -> anvil(t, fixed(note), v, p, rng, 0.5f * d, b); "latch" -> latch(t, v, p, rng, l.f("weight", 0.4f)); "relay" -> relay(t, v, p, rng, shift.pow(0.3f)); "flap" -> flap(t, v, p, rng, shift.pow(0.3f)); "ratchet" -> ratchet(t, rng, v, l.f("weight", 0.3f), p, shift.pow(0.3f))
            "tapeclick" -> tapeClick(t, v, p, rng); "snip" -> snip(t, v, p, rng); "liquid" -> liquid(t, fixed(note), v, p, rng, 0.6f * b); "bubble" -> bubble(t, fixed(note), 0.8f * v, p, l.f("rise2", 0.2f)); "drop" -> drop(t, rng, v, p, l.f("size", 0.5f)); "ice" -> icePew(t, 0.6f * v, p, rng, l.f("f", 6500f), l.f("to", 260f), 0.4f * d)
            "block" -> block(t, fixed(note), v, p, rng, d); "bamboo" -> bamboo(t, v, p, rng, fixed(note)); "typebar" -> typebar(t, v, p, rng, shift.pow(0.25f)); "snap" -> snap(t, v, p, rng, shift.pow(0.3f)); "coin" -> coin(t, v, p, rng, l.f("pitch", 1f) * shift.pow(0.5f)); "punch" -> punch(t, v, p, rng, fixed(95f)); "chalk" -> chalk(t, v, p, rng, l.f("d", 0f))
            "crackle" -> crackle(t, 0.8f * d, rng, l.f("count", 20f).toInt(), 0.6f * v); "noise" -> noiseBurst(t, 0.12f * d, rng, l.f("hp", 600f), l.f("lp", 6000f), 0.6f * v, p, shape = l.f("shape", 2.5f)); "hiss" -> hiss(t, 0.7f * d, 0.6f * v, p, rng, l.f("f", 6000f), l.f("to", 2500f)); "rustle" -> rustle(t, 0.5f * d, v, rng, l.f("density", 260f))
            "whoosh" -> whoosh(t, 0.4f * d, l.f("f", 400f), l.f("to", 2400f), l.f("q", 1.4f), 1.6f * v, -0.5f, 0.5f, rng, l.f("peak", 0.5f)); "brush" -> brush(t, 0.5f * d, v, -0.4f, 0.4f, rng); "glide" -> glide(t, fixed(note), l.f("to", 0f).let { if (it > 0f) it else fixed(note) * l.f("by", 2f) }, 0.35f * d, 0.5f * v, p, p, 0.25f * b, l.f("peak", 0.5f)); "flutter" -> flutter(t, 0.6f * d, l.f("count", 14f).toInt(), v, rng)
            "sparkle" -> { val s = FloatArray(5) { midiHz((kit.step(it) + 36).toFloat()) }; sparkles(t, 1.0f * d, rng, s, l.f("count", 36f).toInt(), 0.25f * v) }
            "ignite" -> ignite(t, 0.5f * d, 0.8f * v, p, rng, l.f("f", 100f)); "boom" -> boom(t, fixed(58f), v, p, rng, 1.2f * d, b); "rumble" -> rumble(t, 1.4f * d, v, rng, l.f("f", 160f), l.f("peak", 0.25f)); "shatter" -> shatter(t, v, rng, l.f("count", 28f).toInt(), 0.55f * d, l.f("f", 1700f), l.f("to", 8500f))
            "squelch" -> squelch(t, fixed(240f), v, p, rng, 0.24f * d); "zap" -> zap(t, fixed(note), l.f("to", 0f).let { if (it > 0f) it else fixed(note) * 0.2f }, 0.25f * d, 0.6f * v, p, rng, l.f("rough", 0.6f)); "servo" -> servo(t, fixed(note), l.f("to", 0f).let { if (it > 0f) it * shift else fixed(note) * 1.5f }, 0.2f * d, 0.6f * v, p, rng)
            "horn" -> horn(t, fixed(note), 0.4f * d, 0.7f * v, p, rng); "squeak" -> squeak(t, fixed(note), 0.12f * d, 0.6f * v, p, rng); "surf" -> surf(t, 1.6f * d, v, rng, l.f("peak", 0.35f)); "gull" -> gull(t, v, p, rng, l.f("count", 3f).toInt()); "whistle" -> whistle(t, l.f("f", 700f), l.f("to", 2600f), 0.6f * d, v, p, rng)
            else -> error("no instrument '${l.name}'")
        }
    }
}

/** How far up = has climbed: every press goes at least one step higher than the last, however unevenly the number grows. */
internal class Climb {
    private var at = 0
    /** [combo]: which = in a row this is, from 1. [leap]: steps on top because the number has made a leap. */
    fun next(combo: Int, leap: Int): Int { at = if (combo <= 1) leap else max(at + 1, combo - 1 + leap); return at }
}

/** Per-cue loudness, how many versions there are, and how they repeat. */
internal object CueLevels {
    /** Levels of = with more in each: the recipe's layers join in one by one (from=0..7). */
    const val LEVELS = 8
    /** After those it climbs for ever: this many more, over and over, one for each note of the scale. */
    const val ROUND = 5

    /** The version of = for the [n]-th step of the climb, 0 = the first. */
    fun climb(n: Int): Int = if (n < LEVELS) max(0, n) else LEVELS + (n - LEVELS) % ROUND

    /**
     * On which steps of the scale a version of = sounds, and how loud on each. In the endless part there are two voices an octave
     * apart: while the upper one fades away the lower one comes in, so that the next round can begin where this one ends
     * and nobody hears a seam (R. Shepard's scale). Every press is a step up, and yet it never gets too high.
     */
    fun voices(variant: Int): List<Pair<Int, Float>> {
        if (variant < LEVELS) return listOf(variant to 1f)
        val x = (variant - LEVELS + 0.5f) / ROUND * (PI.toFloat() / 2f)
        return listOf(variant to cos(x), variant - ROUND to sin(x))
    }

    /** Highest peak. */
    fun peak(c: Cue): Float = when (c) { Cue.DIGIT, Cue.FUNCTION, Cue.BACK, Cue.TOGGLE, Cue.OPEN, Cue.CLOSE -> 0.50f; Cue.OPERATOR -> 0.58f; Cue.NO -> 0.42f; Cue.STYLE -> 0.62f; Cue.CLEAR -> 0.78f; Cue.EQUALS -> 0.88f; Cue.CELEBRATE -> 0.88f }
    /** How loud the loudest 50 ms are as a phone's small speaker plays them (rms above 400 Hz): what makes kits equally loud. */
    fun loud(c: Cue): Float = when (c) { Cue.DIGIT -> 0.070f; Cue.FUNCTION, Cue.BACK, Cue.TOGGLE -> 0.060f; Cue.OPEN, Cue.CLOSE -> 0.055f; Cue.NO -> 0.048f; Cue.OPERATOR -> 0.085f; Cue.STYLE -> 0.10f; Cue.CLEAR -> 0.15f; Cue.EQUALS -> 0.175f; Cue.CELEBRATE -> 0.19f }
    fun variants(c: Cue): Int = when (c) { Cue.DIGIT -> 10; Cue.OPERATOR -> 4; Cue.FUNCTION, Cue.CELEBRATE -> 3; Cue.BACK, Cue.CLEAR -> 2; Cue.EQUALS -> LEVELS + ROUND; else -> 1 }
    /** Random change of speed and level, so that no two presses are the same. */
    fun rateJitter(c: Cue): Float = when (c) { Cue.BACK -> 0.03f; Cue.OPERATOR, Cue.FUNCTION -> 0.004f; else -> 0f }
    fun levelJitter(c: Cue): Float = when (c) { Cue.DIGIT, Cue.OPERATOR, Cue.FUNCTION, Cue.BACK -> 0.10f; else -> 0f }
    /** Voices of the same cue at once, before the oldest is faded out. */
    fun maxSame(c: Cue): Int = when (c) { Cue.DIGIT -> 6; Cue.EQUALS -> 4; Cue.OPERATOR, Cue.FUNCTION, Cue.BACK -> 3; else -> 2 }

    /** What is needed first is rendered first. */
    val order: List<Pair<Cue, Int>> = buildList {
        for (v in 1..9) add(Cue.DIGIT to v); add(Cue.DIGIT to 0); for (v in 0..3) add(Cue.OPERATOR to v); add(Cue.EQUALS to 0); add(Cue.CLEAR to 0); add(Cue.EQUALS to 1); add(Cue.STYLE to 0)
        for (v in 0..1) add(Cue.BACK to v); for (v in 0..2) add(Cue.FUNCTION to v); add(Cue.NO to 0); add(Cue.CLEAR to 1); for (v in 2 until LEVELS + ROUND) add(Cue.EQUALS to v)
        for (c in listOf(Cue.OPEN, Cue.CLOSE, Cue.TOGGLE)) add(c to 0); for (v in 0..2) add(Cue.CELEBRATE to v)
    }
}
