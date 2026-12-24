package dev.calcform.calc.haptics

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.VibrationEffect.Composition
import android.os.Vibrator
import android.os.VibratorManager
import dev.calcform.calc.core.Cue
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.dev.Tools
import dev.calcform.calc.engine.Section
import java.util.concurrent.atomic.AtomicBoolean

/** One primitive: [delayMs] is the gap after the one before it has ended. */
internal class Hit(val prim: Int, val scale: Float, val delayMs: Int = 0)

/**
 * What the keys feel like: ticks are light, operators firmer, = much the strongest. A style may write its own in `//@touch`:
 * `equals="rise .5, click 1 @15, tick .5 @45"` (which, how strong, after how many ms).
 */
internal class HapticPatterns(s: Section?) {
    private val table: Array<Array<Hit>> = Array(Cue.entries.size) { i ->
        val c = Cue.entries[i]
        parse(s?.args?.get(KEYS[c] ?: "") ?: DEFAULT.getValue(c))
    }
    fun of(c: Cue): Array<Hit> = table[c.ordinal]

    companion object {
        private val KEYS = mapOf(Cue.DIGIT to "digits", Cue.OPERATOR to "operator", Cue.FUNCTION to "function", Cue.BACK to "back", Cue.EQUALS to "equals", Cue.CLEAR to "clear", Cue.CELEBRATE to "party", Cue.NO to "no")
        private val DEFAULT = mapOf(
            Cue.DIGIT to "tick .5", Cue.OPERATOR to "click .55", Cue.FUNCTION to "tick .65", Cue.BACK to "tick .45", Cue.EQUALS to "rise .45, click 1 @5, tick .6 @45", Cue.CLEAR to "fall .9, click .6 @50, tick .4 @60",
            Cue.CELEBRATE to "click 1, tick .6 @70, tick .7 @70, tick .8 @70, rise .6 @60, click 1", Cue.NO to "tick .4, tick .4 @60", Cue.OPEN to "tick .35", Cue.CLOSE to "tick .3", Cue.TOGGLE to "click .4", Cue.STYLE to "rise .4, click .7")

        /** "rise .5, click 1 @15". */
        internal fun parse(s: String): Array<Hit> = s.split(',').mapNotNull { p ->
            val w = p.trim().split(' ').filter { it.isNotEmpty() }
            if (w.isEmpty() || w[0] == "none") return@mapNotNull null
            val prim = when (w[0]) {
                "click" -> Composition.PRIMITIVE_CLICK; "tick" -> Composition.PRIMITIVE_TICK; "rise" -> Composition.PRIMITIVE_QUICK_RISE; "swell" -> Composition.PRIMITIVE_SLOW_RISE; "fall" -> Composition.PRIMITIVE_QUICK_FALL
                "thud" -> Composition.PRIMITIVE_THUD; "low" -> Composition.PRIMITIVE_LOW_TICK; "spin" -> Composition.PRIMITIVE_SPIN
                else -> error("no vibration '${w[0]}'")
            }
            Hit(prim, w.getOrNull(1)?.takeIf { !it.startsWith("@") }?.toFloat() ?: 1f, w.lastOrNull { it.startsWith("@") }?.drop(1)?.toInt() ?: 0)
        }.toTypedArray()
    }
}

/**
 * Plays them on a thread of its own: composed of the actuator's primitives when it has them, else as an amplitude waveform. A
 * motor that can only be on or off (the Moto's) is made to feel light or strong by how long it runs. Never throws. Strength:
 * Settings.haptics.
 */
object Haptics {
    private val initialized = AtomicBoolean(false)
    @Volatile private var patterns = HapticPatterns(null)
    @Volatile private var vibrator: Vibrator? = null
    @Volatile private var handler: Handler? = null
    @Volatile private var supported = BooleanArray(9)
    @Volatile private var amplitudeControl = false
    /** The maker has tuned the system's own tick, click and heavy click for this motor. */
    @Volatile private var tuned = false
    /** What this phone can do, for the log of development builds. */
    @Volatile var abilities = ""; private set

    fun init(context: Context) {
        if (!initialized.compareAndSet(false, true)) return
        try {
            val t = HandlerThread("calcform-haptics").apply { start() }
            handler = Handler(t.looper).also { h -> h.post { setup(context.applicationContext) } }
        } catch (_: Throwable) { }
    }

    internal fun set(touch: Section?) { patterns = try { HapticPatterns(touch) } catch (_: IllegalStateException) { HapticPatterns(null) } }

    private fun setup(context: Context) {
        try {
            val v = if (Build.VERSION.SDK_INT >= 31) context.getSystemService(VibratorManager::class.java)?.defaultVibrator else @Suppress("DEPRECATION") context.getSystemService(Vibrator::class.java)
            if (v == null || !v.hasVibrator()) { abilities = "none"; return }
            // THUD, SPIN and LOW_TICK are Android 12 primitives: Android 11 rejects them, so never ask for them there (they stay
            // unsupported and resolve() finds the closest Android 11 primitive).
            @Suppress("WrongConstant", "InlinedApi")
            val ids = if (Build.VERSION.SDK_INT >= 31) intArrayOf(Composition.PRIMITIVE_CLICK, Composition.PRIMITIVE_THUD, Composition.PRIMITIVE_SPIN, Composition.PRIMITIVE_QUICK_RISE, Composition.PRIMITIVE_SLOW_RISE, Composition.PRIMITIVE_QUICK_FALL, Composition.PRIMITIVE_TICK, Composition.PRIMITIVE_LOW_TICK)
                else intArrayOf(Composition.PRIMITIVE_CLICK, Composition.PRIMITIVE_QUICK_RISE, Composition.PRIMITIVE_SLOW_RISE, Composition.PRIMITIVE_QUICK_FALL, Composition.PRIMITIVE_TICK)
            val ok = try { v.arePrimitivesSupported(*ids) } catch (_: Throwable) { BooleanArray(ids.size) }
            val sup = BooleanArray(9)
            for ((i, id) in ids.withIndex()) if (id in 0..8 && i < ok.size) sup[id] = ok[i]
            supported = sup
            amplitudeControl = try { v.hasAmplitudeControl() } catch (_: Throwable) { false }
            tuned = try { v.areAllEffectsSupported(VibrationEffect.EFFECT_TICK, VibrationEffect.EFFECT_CLICK, VibrationEffect.EFFECT_HEAVY_CLICK) == Vibrator.VIBRATION_EFFECT_SUPPORT_YES } catch (_: Throwable) { false }
            abilities = "tuned effects $tuned, primitives ${sup.indices.filter { sup[it] }}, amplitude control $amplitudeControl"
            vibrator = v
        } catch (_: Throwable) { }
    }

    internal fun play(cue: Cue, intensity: Float, delayMs: Int) {
        try {
            val strength = SettingsStore.value.haptics.coerceIn(0f, 1f) * intensity.coerceIn(0f, 1.2f)
            if (strength <= 0.01f || Tools.mute) return
            val hits = patterns.of(cue); if (hits.isEmpty()) return
            val h = handler ?: return
            val r = Runnable { perform(hits, strength) }
            if (delayMs > 0) h.postDelayed(r, delayMs.toLong()) else h.post(r)
        } catch (_: Throwable) { }
    }

    private fun sup(id: Int): Boolean = id in 0..8 && supported[id]

    /** The closest primitive this phone has, or -1. */
    private fun resolve(id: Int): Int {
        if (sup(id)) return id
        val chain = when (id) {
            Composition.PRIMITIVE_LOW_TICK, Composition.PRIMITIVE_QUICK_FALL -> intArrayOf(Composition.PRIMITIVE_TICK, Composition.PRIMITIVE_CLICK)
            Composition.PRIMITIVE_SPIN, Composition.PRIMITIVE_SLOW_RISE -> intArrayOf(Composition.PRIMITIVE_QUICK_RISE, Composition.PRIMITIVE_CLICK)
            else -> intArrayOf(Composition.PRIMITIVE_CLICK)
        }
        return chain.firstOrNull { sup(it) } ?: -1
    }

    private fun perform(hits: Array<Hit>, strength: Float) {
        try {
            val v = vibrator ?: return
            val effect = (if (sup(Composition.PRIMITIVE_CLICK)) compose(hits, strength) else if (amplitudeControl) waveform(hits, strength) else if (tuned && hits.size == 1) predefined(hits[0], strength) else pulses(hits, strength)) ?: return
            if (Build.VERSION.SDK_INT >= 33) v.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH))
            else @Suppress("DEPRECATION") v.vibrate(effect, AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION).build())
        } catch (_: Throwable) { }
    }

    private fun compose(hits: Array<Hit>, strength: Float): VibrationEffect? {
        val c = VibrationEffect.startComposition(); var any = false; var carry = 0
        for (h in hits) {
            val id = resolve(h.prim); val scale = (h.scale * strength).coerceIn(0f, 1f)
            if (id < 0 || scale < 0.02f) { carry += h.delayMs; continue }
            c.addPrimitive(id, scale, h.delayMs + carry); carry = 0; any = true
        }
        return if (any) c.compose() else null
    }

    private fun waveform(hits: Array<Hit>, strength: Float): VibrationEffect? {
        val times = ArrayList<Long>(24); val amps = ArrayList<Int>(24)
        for (h in hits) {
            if (h.delayMs > 0) { times.add(h.delayMs.toLong()); amps.add(0) }
            val shape = shapeOf(h.prim)
            for (i in shape.indices step 2) { times.add(shape[i].toLong()); amps.add((shape[i + 1] / 100f * h.scale * strength * 255f).toInt().coerceIn(0, 255)) }
        }
        return if (amps.none { it > 0 }) null else VibrationEffect.createWaveform(times.toLongArray(), amps.toIntArray(), -1)
    }

    /** A single hit as the system's own: ticks stay ticks, clicks are clicks. */
    private fun predefined(h: Hit, strength: Float): VibrationEffect? {
        val s = h.scale * strength
        val light = h.prim == Composition.PRIMITIVE_TICK || h.prim == Composition.PRIMITIVE_LOW_TICK || h.prim == Composition.PRIMITIVE_QUICK_FALL
        return if (s < 0.08f) null else VibrationEffect.createPredefined(if (light) VibrationEffect.EFFECT_TICK else if (s < 0.62f) VibrationEffect.EFFECT_CLICK else VibrationEffect.EFFECT_HEAVY_CLICK)
    }

    /** On and off only: the longer it runs the stronger it feels, up to about 35 ms. Below 6 ms the motor does not even start. */
    private fun pulses(hits: Array<Hit>, strength: Float): VibrationEffect? {
        val times = ArrayList<Long>(24); times.add(0L)          // off, on, off, on ...
        var gap = 0f
        for (h in hits) {
            val s = (h.scale * strength).coerceIn(0f, 1f); gap += h.delayMs
            if (s < 0.05f) continue
            val on = when (h.prim) {
                Composition.PRIMITIVE_TICK, Composition.PRIMITIVE_LOW_TICK -> 6f + 8f * s; Composition.PRIMITIVE_CLICK -> 9f + 18f * s; Composition.PRIMITIVE_THUD -> 14f + 22f * s
                Composition.PRIMITIVE_QUICK_FALL -> 9f + 16f * s; Composition.PRIMITIVE_SLOW_RISE -> 20f + 45f * s; else -> 8f + 18f * s
            }
            // Two that follow each other at once are one longer one.
            if (gap < 9f && times.size > 1) times[times.size - 1] = times.last() + (gap + on).toLong() else { if (times.size > 1) times.add(gap.toLong()) else times[0] = gap.toLong(); times.add(on.toLong()) }
            gap = 0f
        }
        return if (times.size < 2) null else VibrationEffect.createWaveform(times.toLongArray(), -1)
    }

    /** Each primitive as (ms, amplitude %) pairs. */
    private fun shapeOf(prim: Int): IntArray = when (prim) {
        Composition.PRIMITIVE_CLICK -> intArrayOf(10, 100); Composition.PRIMITIVE_TICK -> intArrayOf(6, 70); Composition.PRIMITIVE_LOW_TICK -> intArrayOf(12, 45); Composition.PRIMITIVE_THUD -> intArrayOf(14, 100, 14, 60, 14, 30)
        Composition.PRIMITIVE_SPIN -> intArrayOf(20, 30, 20, 50, 20, 70, 20, 50, 20, 30); Composition.PRIMITIVE_QUICK_RISE -> intArrayOf(20, 20, 20, 45, 20, 70, 15, 100); Composition.PRIMITIVE_SLOW_RISE -> intArrayOf(60, 15, 60, 30, 60, 50, 50, 70)
        Composition.PRIMITIVE_QUICK_FALL -> intArrayOf(15, 100, 20, 60, 20, 30, 20, 12); else -> intArrayOf(10, 80)
    }
}
