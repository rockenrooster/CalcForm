package dev.calcform.calc.audio

import android.content.Context
import android.media.AudioManager
import android.util.Log
import dev.calcform.calc.core.Cue
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.core.StyleId
import dev.calcform.calc.dev.Tools
import dev.calcform.calc.engine.Sections
import dev.calcform.calc.engine.Sources
import dev.calcform.calc.haptics.Haptics
import java.io.File
import java.util.concurrent.ThreadLocalRandom
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.pow
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.launch

/**
 * The style's sounds (rendered ahead, mixed on a low-latency thread). Every call returns at once and never throws; the work
 * happens on background threads.
 */
object Sound {
    private const val TAG = "CalcForm.Sound"
    private val started = AtomicBoolean(false)
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Default)
    private val style = MutableStateFlow<StyleId?>(null)
    @Volatile private var app: Context? = null
    @Volatile private var mixer: Mixer? = null
    @Volatile private var bank: CueBank? = null
    @Volatile private var foreground = false
    @Volatile private var arriving: StyleId? = null

    fun init(context: Context, first: StyleId) {
        style.value = first
        if (!started.compareAndSet(false, true)) return
        app = context.applicationContext ?: context
        scope.launch { try { setup() } catch (t: Throwable) { Log.e(TAG, "no sound", t) } }
    }

    /** The style whose sounds are heard from now on; [arrive] = it introduces itself as soon as it can. */
    fun setStyle(s: StyleId, arrive: Boolean = false) { if (arrive && s != style.value) arriving = s; style.value = s }

    fun setForeground(visible: Boolean) { foreground = visible; mixer?.setForeground(visible) }

    /**
     * Plays a cue. [variant]: which figure, operator or level (-1 = another one than last time); [intensity] 0..1 scales
     * loudness and brightness; [pan] -1..1. True when it will actually be heard.
     */
    internal fun play(cue: Cue, variant: Int, intensity: Float, pan: Float): Boolean {
        try {
            if (Tools.mute && !Tools.hush) return false
            val vol = SettingsStore.value.volume.coerceIn(0f, 1f)
            if (vol <= 0.002f) return false
            val m = mixer ?: return false
            val sample = bank?.pick(cue, variant) ?: return false
            val it = intensity.coerceIn(0f, 1.25f)
            if (it <= 0.001f) return false
            val rnd = ThreadLocalRandom.current()
            val lj = CueLevels.levelJitter(cue); val rj = CueLevels.rateJitter(cue)
            // Square law: the slider feels even in loudness.
            var gain = vol * vol * 1.5f * it.pow(0.8f)
            if (lj > 0f) gain *= 1f + lj * (rnd.nextFloat() * 2f - 1f)
            val rate = if (rj > 0f) 1f + rj * (rnd.nextFloat() * 2f - 1f) else 1f
            m.play(sample, gain, pan.coerceIn(-1f, 1f), rate, if (it >= 1f) 1f else 0.5f + 0.5f * it, cue.ordinal)
            return true
        } catch (_: Throwable) { return false }
    }

    /** Development: how the mixer has been doing since the last time somebody asked. */
    internal fun report(): String = mixer?.report() ?: "no mixer"

    /** Estimated delay between a cue being queued and it leaving the speaker. */
    internal fun latencyMs(): Float = mixer?.latencyMs ?: 0f

    private suspend fun setup() {
        val ctx = app ?: return
        val am = ctx.getSystemService(AudioManager::class.java)
        fun prop(name: String, fallback: Int) = try { am?.getProperty(name)?.toIntOrNull() } catch (_: Throwable) { null } ?: fallback
        val sr = prop(AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE, 48000).coerceIn(22050, 96000)
        val burst = prop(AudioManager.PROPERTY_OUTPUT_FRAMES_PER_BUFFER, 192).coerceIn(32, 2048)
        val b = CueBank(sr.toFloat(), File(ctx.cacheDir, "cues"))
        val m = Mixer(sr, burst)
        bank = b; mixer = m
        m.setForeground(foreground)
        m.start()
        style.collectLatest { s ->
            if (s == null) return@collectLatest
            // Someone leafing through the styles: nothing is rendered for those that only pass by.
            delay(180)
            val text = try { Sources(ctx).text(s.file) } catch (_: java.io.IOException) { return@collectLatest }
            val sound = Sections.first(text, "sound"); val touch = Sections.first(text, "touch")
            b.load(s, sound?.args?.toString() ?: "", KitSpec(sound)) { Haptics.set(touch); if (arriving == s) { arriving = null; if (foreground) Feedback.cue(Cue.STYLE) } }
        }
    }
}

/**
 * Sound and vibration together: the vibration waits for the measured delay of the sound (less the time the motor takes to
 * start), so that a key is heard, felt and seen in the same moment.
 */
object Feedback {
    private const val MOTOR_LAG_MS = 10f

    fun cue(cue: Cue, variant: Int = -1, intensity: Float = 1f, pan: Float = 0f) {
        val audible = Sound.play(cue, variant, intensity, pan)
        val delay = if (audible) (Sound.latencyMs() - MOTOR_LAG_MS).toInt().coerceIn(0, 120) else 0
        Haptics.play(cue, intensity, delay)
    }
}
