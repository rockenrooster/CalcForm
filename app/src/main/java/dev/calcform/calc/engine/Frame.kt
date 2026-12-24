package dev.calcform.calc.engine

import dev.calcform.calc.core.Layout
import dev.calcform.calc.core.SceneEvent
import dev.calcform.calc.core.SceneState
import dev.calcform.calc.math.Answer
import dev.calcform.calc.math.Did
import dev.calcform.calc.math.Key
import java.nio.FloatBuffer
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin

/**
 * Everything the shaders know about this moment, once per frame: the `Frame` uniform block of lib/frame.glsl. Reads
 * [SceneState], does all smoothing. Allocation-free per frame.
 */
internal class Frame(val state: SceneState) {
    /** std140 image of the uniform block. */
    val data = FloatArray(VEC4S * 4)
    private val bytes = Gl.direct(VEC4S * 16)
    private val floats: FloatBuffer = bytes.asFloatBuffer()

    /** Seconds; starts again at [WRAP], and [wrapped] says so in that frame. */
    var time = 1.0; private set
    var dt = 0f; private set
    var wrapped = false; private set
    private var drift = 0.0
    private var motion = 1f
    var veil = 0f; private set
    private val veilSpring = Spring(); private val calmSpring = Spring(); private val energySpring = Spring()
    private var energy = 0f
    /** Until when every frame counts (touch, result, change of style). */
    var busyUntil = 0.0
    /** The last time anybody did anything. */
    var touchedAt = 0.0; private set

    // ---- keys ----
    private val springs = Array(KEYS) { Spring() }
    private val held = BooleanArray(KEYS)
    private val pressedAt = DoubleArray(KEYS) { NEVER }
    private var lastKey = 0
    /** Development: when the press was made that this frame is the first to show (System.nanoTime), 0 = none. */
    var pressAt = 0L
    val live = BooleanArray(KEYS)
    /** Set by the renderer: the style keeps finished pictures of its keys. */
    var cached = false
    /** Its = key moves at rest too. */
    var equalsLives = false
    private var layout: Layout? = null
    private var gap = -1f

    // ---- effects ----
    private var boomAt = NEVER; private var combo = 0; private var power = 0f; private var boomSeed = 0f; private var booms = 0
    private var clearAt = NEVER; private var cleared = 0f
    private var partyAt = NEVER; private var party = 0; private var partySeed = 0f
    private var noAt = NEVER; private var tapAt = NEVER
    private var heat = 0f; private val heatSpring = Spring(); private val comboSpring = Spring(); private val charge = Spring()
    private val rings = FloatArray(RINGS * 4); private val ringAt = DoubleArray(RINGS) { NEVER }; private var ring = 0
    private val taps = FloatArray(TAPS * 4); private val tapsAt = DoubleArray(TAPS) { NEVER }; private var tap = 0
    private var flashAt = NEVER; private var flashBefore = NEVER; private var flash = 0f
    private var shake = 0f
    var shakeX = 0f; private set
    var shakeY = 0f; private set

    /** What has been worked out since the last frame: the board and the words take it from here. */
    val fresh = ArrayList<Answer>(8)
    /** Seconds since the last = (large: long ago), for what is only drawn while it lasts. */
    val sinceBoom: Float get() = age(boomAt)
    val sinceClear: Float get() = age(clearAt)
    val sinceParty: Float get() = age(partyAt)
    val sinceTap: Float get() = age(tapAt)
    val sinceNo: Float get() = age(noAt)
    val partySize: Int get() = party
    val charging: Float get() = charge.x
    /** Some shock ring is still under way. */
    val ringing: Boolean get() = underWay > 0
    /** How many of them. */
    val underWay: Int get() { var n = 0; for (a in ringAt) if (time - a < 0.95) n++; return n }

    private var w = 1f; private var h = 1f; private var px = 1f

    /** [pad]: the style's keys. [frozen]: the clock stands still (development). */
    fun update(frameDt: Float, width: Int, height: Int, density: Float, scale: Float, tilt: Tilt, pad: PadSpec) {
        dt = if (Dev.frozen) 0f else frameDt
        w = width.toFloat(); h = height.toFloat(); px = density
        time += dt
        if (Dev.on) stop()
        wrapped = false
        if (time > WRAP) { time -= WRAP; shift(-WRAP); wrapped = true }
        veil = veilSpring.update(state.veil.coerceIn(0f, 1f), 9f, dt).coerceIn(0f, 1f)
        val calm = calmSpring.update(if (state.calm) 1f else 0f, 5f, dt).coerceIn(0f, 1f)
        motion = mix(1f, 0.35f, calm)
        drift += dt * (1f - 0.75f * veil) * mix(1f, 0.4f, calm)
        place(pad)
        events(pad, calm)

        put(OUT, w, h, density, scale)
        put(T, time.toFloat(), dt, drift.toFloat(), motion)
        put(TILT, tilt.x * motion, tilt.y * motion, tilt.gx, tilt.gy)
        if (!Dev.tiltX.isNaN()) put(TILT, Dev.tiltX, Dev.tiltY, Dev.tiltX, -1f)
        energy *= exp(-dt / 1.5f)
        data[ACCENT * 4 + 3] = energySpring.update(min(1f, energy), 14f, dt).coerceIn(0f, 1f)
        val since = state.since()
        val running = if (since == 0L) 0f else (System.nanoTime() - since) / 1e9f
        // Only a sum one has to wait for is worth a sight.
        charge.update(if (running > 0.12f) min(1f, 0.25f + running / 3f) else 0f, if (running > 0.12f) 5f else 14f, dt)
        put(BOOM, age(boomAt), if (time - boomAt < COMBO_LASTS) combo.toFloat() else 0f, power, boomSeed)
        val eq = KEY_BOX * 4 + Key.EQUALS.ordinal * 4
        put(BOOM_B, data[eq], data[eq + 1], booms.toFloat(), charge.x.coerceIn(0f, 1f))
        put(FLASH, if (flashAt == NEVER) 0f else flash * exp(-(time - flashAt).toFloat() * 7f), age(flashAt), 0f, 0f)
        val ac = KEY_BOX * 4 + Key.CLEAR.ordinal * 4
        put(CLEAR, age(clearAt), cleared, data[ac], data[ac + 1])
        put(PARTY, age(partyAt), party.toFloat(), partySeed, 0f)
        heat *= exp(-dt / 1.1f)
        put(HEAT, heatSpring.update(min(1f, heat), 10f, dt).coerceIn(0f, 1f), comboSpring.update(if (time - boomAt < COMBO_LASTS) min(1f, max(0, combo - 1) / 14f) else 0f, 6f, dt).coerceIn(0f, 1f), age(tapAt), age(noAt))
        // Shaking: two sines nobody can predict, dying away fast; a "no" shakes its head.
        shake *= exp(-dt * 7.5f)
        val t = time.toFloat(); val no = age(noAt).let { if (it < 0.5f) exp(-it * 7f) * sin(it * 46f) * 4f * px * motion else 0f }
        val s = shake * px * (1f - calm)
        shakeX = s * (sin(t * 71f) + 0.6f * sin(t * 113f + 1f)) * 0.6f + no; shakeY = s * (sin(t * 83f + 2f) + 0.6f * sin(t * 97f)) * 0.6f
        if (abs(shakeX) < 0.3f && abs(shakeY) < 0.3f) { shakeX = 0f; shakeY = 0f }
        put(VEIL, veil, calm, s, lastKey.toFloat())
        for (i in 0 until RINGS) put(RING + i, rings[i * 4], h - rings[i * 4 + 1], age(ringAt[i]), rings[i * 4 + 3])
        for (i in 0..3) { val k = (ring - 1 - i + RINGS) % RINGS; val a = age(ringAt[k]); put(WAVE + i, rings[k * 4], h - rings[k * 4 + 1], if (a < 0.95f) a else 1e4f, rings[k * 4 + 3]) }
        for (i in 0 until TAPS) put(TAP + i, taps[i * 4], h - taps[i * 4 + 1], age(tapsAt[i]), taps[i * 4 + 3])
        for (i in 0 until KEYS) {
            // A quick tap still goes all the way down: a key stays there for a moment at least.
            val down = held[i] || time - pressedAt[i] < 0.075
            val x = springs[i].update(if (down) 1f else 0f, if (down) 52f else pad.spring, dt, if (down) 0.9f else pad.damping)
            val a = age(pressedAt[i])
            // Painted afresh only while something happens to it.
            live[i] = held[i] || a < 1.3f || (i == Key.EQUALS.ordinal && (equalsLives || charge.x > 0.004f || time - boomAt < COMBO_LASTS + 0.1))
            put(KEY + i, x, a, exp(-a * 3.2f), kind(i) + if (live[i] || !cached) 10f else 0f)
        }
    }

    private var armedAt = Double.NaN
    /** The clock stops at a set moment after an effect has begun (scripts/contrast.py, screenshots). */
    private fun stop() {
        val after = Dev.stopAfter
        if (after.isNaN()) { armedAt = Double.NaN; return }
        // Only what begins after the order was given counts.
        if (armedAt.isNaN()) armedAt = time - dt
        val at = when (Dev.stopOn) { Dev.STOP_EQUALS -> boomAt; Dev.STOP_CLEAR -> clearAt; Dev.STOP_TYPED -> tapAt; else -> partyAt }
        if (at < armedAt || time < at + after) return
        time = at + after; dt = 0f
        Dev.frozen = true; Dev.stopAfter = Float.NaN
    }

    private fun age(at: Double): Float = if (at < -1e8) 1e4f else min(1e4, time - at).toFloat()
    fun put(i: Int, x: Float, y: Float, z: Float, ww: Float) { val o = i * 4; data[o] = x; data[o + 1] = y; data[o + 2] = z; data[o + 3] = ww }

    /** The block as a buffer, ready for glBufferSubData. */
    fun buffer(): java.nio.ByteBuffer { floats.position(0); floats.put(data, 0, data.size); bytes.position(0); return bytes }

    private fun kind(i: Int): Float = when (i) {
        Key.EQUALS.ordinal -> 3f; Key.CLEAR.ordinal -> 4f
        Key.ADD.ordinal, Key.SUB.ordinal, Key.MUL.ordinal, Key.DIV.ordinal -> 1f
        Key.PERCENT.ordinal, Key.SQUARE.ordinal, Key.BACK.ordinal -> 2f
        else -> 0f
    }

    /** Where the keys are with the spacing of [pad]: also right after another style has taken over, before its keys are painted. */
    fun place(pad: PadSpec) {
        // The interface and the surface do not get a new size in the same moment: a layout counts from the first frame of its size.
        val l = state.layout?.takeIf { it.w == w.toInt() && it.h == h.toInt() } ?: return
        if (l === layout && gap == pad.gap) return
        layout = l; gap = pad.gap
        val g = pad.gap * l.px * 0.5f
        for ((i, c) in l.cells.withIndex()) put(KEY_BOX + i, c.cx, h - c.cy, max(0f, c.w * 0.5f - g), max(0f, c.h * 0.5f - g))
        put(BOX, l.number.cx, h - l.number.cy, l.number.w * 0.5f, l.number.h * 0.5f)
        put(PANEL, l.panel.cx, h - l.panel.cy, l.panel.w * 0.5f, l.panel.h * 0.5f)
    }

    private fun events(pad: PadSpec, calm: Float) {
        fresh.clear()
        var guard = 0
        while (guard++ < 256) {
            when (val e = state.events.poll() ?: break) {
                is SceneEvent.Down -> {
                    val i = e.key.ordinal
                    if (Dev.stats && e.at != 0L) pressAt = e.at
                    if (!e.again) held[i] = true
                    pressedAt[i] = time; lastKey = i; tapAt = time
                    // Seen in the very frame that follows the finger.
                    val s = springs[i]; s.x = max(s.x, 0.62f); s.v = max(s.v, 12f)
                    val o = tap * 4; taps[o] = e.x; taps[o + 1] = e.y; taps[o + 3] = if (e.key == Key.EQUALS) 1f else 0.6f; tapsAt[tap] = time; tap = (tap + 1) % TAPS
                    heat = min(1.3f, heat + 0.20f); energy = min(1f, energy + 0.10f)
                    busy(2.0)
                }
                is SceneEvent.Up -> held[e.key.ordinal] = false
                is SceneEvent.No -> no()
                is SceneEvent.Result -> { fresh.add(e.answer); result(e.answer, pad, calm) }
            }
        }
    }

    private fun result(a: Answer, pad: PadSpec, calm: Float) {
        busy(3.0)
        when (a.sheet.did) {
            Did.SOLVED -> {
                combo = a.sheet.combo; boomAt = time; booms = (booms + 1) % 4096
                val grown = min(1.0, ln(1.0 + abs(a.grew)) / ln(60.0)).toFloat()
                power = min(1f, 0.30f + 0.35f * min(1f, (combo - 1) / 11f) + 0.45f * grown)
                boomSeed = seed(booms)
                val c = layout?.cells?.get(Key.EQUALS.ordinal)
                val o = ring * 4; rings[o] = c?.cx ?: (w * 0.5f); rings[o + 1] = c?.cy ?: (h * 0.9f); rings[o + 3] = power * mix(1f, 0.4f, calm); ringAt[ring] = time; ring = (ring + 1) % RINGS
                shake = max(shake, power * (1f - calm))
                // The engine hands out flashes, two a second at most, and none that follow each other at once; the limit on the
                // finished picture (engine/limit.glsl) is for everything that does not ask.
                if (calm < 0.5f && time - flashBefore > 1.0 && time - flashAt > 0.40) { flashBefore = flashAt; flashAt = time; flash = 0.4f + 0.6f * power }
                energy = min(1f, energy + 0.25f + 0.35f * power)
                if (a.reached > 0) { partyAt = time; party = a.reached; partySeed = seed(booms + 77); energy = 1f }
            }
            Did.CLEARED -> { clearAt = time; combo = 0; boomAt = NEVER; heat = 0f }
            Did.FAILED -> no()
            else -> combo = 0
        }
    }

    /** How many figures AC took away, told by the board. */
    fun clearing(figures: Int, block: FloatArray) { put(WAS, block[0], block[1], block[2], block[3]); cleared = min(1.0, ln(1.0 + figures) / ln(40.0)).toFloat(); data[CLEAR * 4 + 1] = cleared }
    private fun no() { noAt = time; busy(1.0) }
    private fun busy(seconds: Double) { touchedAt = time; busyUntil = max(busyUntil, time + seconds) }
    private fun seed(n: Int): Float { var x = n * -0x61c88647; x = x xor (x ushr 15); return (x and 0xFFFF) / 65536f }

    private fun shift(by: Double) {
        busyUntil += by; touchedAt += by
        if (boomAt != NEVER) boomAt += by; if (clearAt != NEVER) clearAt += by; if (partyAt != NEVER) partyAt += by; if (noAt != NEVER) noAt += by; if (tapAt != NEVER) tapAt += by
        if (flashAt != NEVER) flashAt += by; if (flashBefore != NEVER) flashBefore += by
        for (a in arrayOf(pressedAt, ringAt, tapsAt)) for (i in a.indices) if (a[i] != NEVER) a[i] += by
    }

    /** The surface or the app was away: nothing goes on where it stopped. */
    fun settle() { held.fill(false); shake = 0f }

    companion object {
        /** Seconds after which shader time starts again: float precision stays below half a millisecond. */
        const val WRAP = 7200.0
        private const val NEVER = -1e9
        /** The combo stays in sight so long after the last = . */
        private const val COMBO_LASTS = 2.5
        const val KEYS = 21
        const val RINGS = 8
        const val TAPS = 8
        // Places in the block, in vec4 (lib/frame.glsl).
        const val OUT = 0; const val T = 1; const val TILT = 2; const val BASE = 3; const val ACCENT = 4; const val INK = 5
        const val BOX = 6; const val PANEL = 7; const val FIG = 8; const val FIG_B = 9; const val BOOM = 10; const val BOOM_B = 11; const val FLASH = 12; const val CLEAR = 13; const val PARTY = 14; const val HEAT = 15; const val VEIL = 16
        const val WAS = 17; const val RING = 18; const val WAVE = RING + RINGS; const val TAP = WAVE + 4; const val KEY_BOX = TAP + TAPS; const val KEY = KEY_BOX + 24
        const val CELL = KEY + 24
        const val VEC4S = CELL + 24
    }
}
