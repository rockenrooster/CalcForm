package dev.calcform.calc.audio

import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.sin

// The instruments CalcForm's styles need beyond ClockForm's. Same conventions as Instruments.kt: each adds one gesture into a Bus.

/** Something blows up: a punch below, a roar whose top falls away, bits that crackle after it. */
internal fun Bus.boom(t: Float, f: Float, vel: Float, pan: Float, rng: Rng, dur: Float = 1.3f, bright: Float = 1f) {
    thump(t, f, 0.9f * vel, pan, decay = 0.45f * dur.coerceAtMost(1.6f), drop = 3.4f)
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt())
    val lo = Svf(); val ro = Svf(); val nl = Noise(rng.nextLong()); val nr = Noise(rng.nextLong())
    val gl = panL(pan) * vel; val gr = panR(pan) * vel
    for (j in 0 until len) {
        val u = j / (dur * sr)
        if ((j and 31) == 0) { val c = 130f + 4200f * bright * exp(-u * 7f); lo.set(c, 0.6f, sr); ro.set(c * 1.07f, 0.6f, sr) }
        val e = min(1f, j / (0.002f * sr)) * exp(-u * 4.6f) * (1f - u)
        l[start + j] += lo.process(nl.pink() + 0.5f * nl.brown()) * e * gl * 1.5f; r[start + j] += ro.process(nr.pink() + 0.5f * nr.brown()) * e * gr * 1.5f
    }
    crackle(t + 0.05f, dur * 0.7f, rng, (18 * bright).toInt(), 0.12f * vel)
}

/** Low rolling noise that comes and goes: thunder far off, lava, a big machine. */
internal fun Bus.rumble(t: Float, dur: Float, vel: Float, rng: Rng, f: Float = 160f, peak: Float = 0.25f) {
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val a = Svf().apply { set(f, 0.8f, sr) }; val b = Svf().apply { set(f * 1.1f, 0.8f, sr) }
    val x = Noise(rng.nextLong()); val y = Noise(rng.nextLong()); val slow = OnePole().apply { set(5f, sr) }
    for (j in 0 until len) {
        val u = j.toFloat() / len; val e = (if (u < peak) hann(u / peak * 0.5f) else hann(0.5f + (u - peak) / (1f - peak) * 0.5f)) * (0.65f + (slow.lp(rng.bi()) * 22f).coerceIn(-0.6f, 0.9f)) * vel * 3f
        l[start + j] += a.process(x.brown() + 0.3f * x.pink()) * e; r[start + j] += b.process(y.brown() + 0.3f * y.pink()) * e
    }
}

/** A pane or a crystal goes to pieces: the crack, then every splinter with a note of its own. */
internal fun Bus.shatter(t: Float, vel: Float, rng: Rng, count: Int = 30, dur: Float = 0.6f, low: Float = 1700f, high: Float = 8500f, width: Float = 0.8f) {
    noiseBurst(t, 0.012f, rng, 1800f, 15000f, 0.7f * vel, 0f, shape = 3f)
    repeat(count) { k ->
        val u = (k / count.toFloat()).pow(1.5f); val f = low * (high / low).pow(rng.next()); val p = rng.bi() * width; val at = t + u * dur + 0.004f * rng.next(); val g = vel * (0.42f - 0.30f * u) * rng.range(0.4f, 1f)
        modes(at, f, fa(1f, 1.53f, 2.41f), fa(1f, 0.55f, 0.25f), fa(0.16f, 0.09f, 0.05f), 0.34f * g, p)
        noiseBurst(at, 0.0009f, rng, 3500f, 15000f, 0.5f * g, p)
    }
}

/** Wet and gooey: noise squeezed through a mouth that keeps changing its shape, and bubbles in it. */
internal fun Bus.squelch(t: Float, f: Float, vel: Float, pan: Float, rng: Rng, dur: Float = 0.26f) {
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val a = Svf(); val b = Svf(); val nz = Noise(rng.nextLong()); val gl = panL(pan) * vel; val gr = panR(pan) * vel
    var c = f * 3f; var goal = c; val gate = OnePole().apply { set(55f, sr) }; var open = 1f
    for (j in 0 until len) {
        val u = j.toFloat() / len
        if (j % (sr * 0.018f).toInt() == 0) { goal = f * rng.range(1.6f, 7f); open = if (rng.chance(0.3f)) 0.15f else 1f }
        c += (goal - c) * 0.0022f
        if ((j and 15) == 0) { a.set(c, 5.5f, sr); b.set(c * 2.3f, 4f, sr) }
        val x = nz.pink(); a.process(x); b.process(x)
        val y = (a.bp * 1.5f + b.bp * 0.6f) * gate.lp(open) * hann(0.08f + 0.92f * u) * 2.2f
        l[start + j] += y * gl; r[start + j] += y * gr
    }
    repeat(3) { bubble(t + dur * rng.range(0f, 0.7f), f * rng.range(1.4f, 3.2f), 0.34f * vel, pan + 0.2f * rng.bi(), rise = rng.range(0.15f, 0.5f)) }
}

/** A coin that lands on others. */
internal fun Bus.coin(t: Float, vel: Float, pan: Float, rng: Rng, pitch: Float = 1f) {
    val f = 2350f * pitch * rng.range(0.92f, 1.12f)
    modes(t, f, fa(1f, 1.006f, 1.47f, 2.09f, 2.56f, 3.39f), fa(1f, 0.6f, 0.75f, 0.55f, 0.35f, 0.2f), fa(0.34f, 0.31f, 0.24f, 0.17f, 0.12f, 0.07f), 0.24f * vel, pan, spread = 0.15f)
    noiseBurst(t, 0.0008f, rng, 3000f, 15000f, 0.4f * vel, pan)
    val b = t + rng.range(0.03f, 0.07f)
    modes(b, f * 1.02f, fa(1f, 1.47f, 2.09f), fa(1f, 0.6f, 0.4f), fa(0.12f, 0.08f, 0.05f), 0.09f * vel, pan)
}

/** An electric discharge: a buzz that falls, torn by noise. */
internal fun Bus.zap(t: Float, f0: Float, f1: Float, dur: Float, vel: Float, pan: Float, rng: Rng, rough: Float = 0.6f) {
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val o = BlepOsc(); val gl = panL(pan) * vel; val gr = panR(pan) * vel; val hp = OnePole().apply { set(350f, sr) }; var g = 1f; var gz = 1f
    for (j in 0 until len) {
        val u = j.toFloat() / len
        if (j % 96 == 0) { g = 1f - rough * rng.next(); o.setHz(f0 * (f1 / f0).pow(u) * (1f + 0.25f * rough * rng.bi()), sr) }
        gz += 0.05f * (g - gz)
        val y = hp.hp(o.saw() * 0.55f + rng.bi() * 0.45f * rough) * gz * (1f - u).pow(1.4f) * min(1f, j / (0.0006f * sr))
        l[start + j] += y * gl; r[start + j] += y * gr
    }
}

/** A small motor turning something from one place to another. */
internal fun Bus.servo(t: Float, f0: Float, f1: Float, dur: Float, vel: Float, pan: Float, rng: Rng) {
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val o = BlepOsc(); val p = BlepOsc(); val f = Svf(); val gl = panL(pan) * vel; val gr = panR(pan) * vel
    for (j in 0 until len) {
        val u = j.toFloat() / len; val s = smoothstep(0f, 0.25f, u) * (1f - smoothstep(0.8f, 1f, u)); val hz = f0 + (f1 - f0) * smoothstep(0f, 1f, u)
        if ((j and 31) == 0) { o.setHz(hz * (0.55f + 0.45f * s), sr); p.setHz(hz * 3.02f * (0.55f + 0.45f * s), sr); f.set(900f + hz * 2.2f, 1.6f, sr) }
        f.process(o.square() * 0.5f + p.saw() * 0.35f + 0.05f * rng.bi())
        val y = f.bp * (0.15f + 0.85f * s) * hann(min(1f, 0.04f + u * 0.96f)).coerceAtLeast(0f).pow(0.35f)
        l[start + j] += y * gl; r[start + j] += y * gr
    }
    noiseBurst(t + dur, 0.0012f, rng, 1200f, 9000f, 0.35f * vel, pan)
}

/** A paper horn that unrolls: a reed that starts too low and ends too high. */
internal fun Bus.horn(t: Float, f: Float, dur: Float, vel: Float, pan: Float, rng: Rng) {
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val o = BlepOsc(); val a = Svf(); val b = Svf(); val gl = panL(pan) * vel; val gr = panR(pan) * vel; var vib = 0f
    for (j in 0 until len) {
        val u = j.toFloat() / len; vib += 27f / sr; if (vib >= 1f) vib -= 1f
        if ((j and 15) == 0) { o.setHz(f * (0.82f + 0.18f * smoothstep(0f, 0.2f, u) + 0.05f * smoothstep(0.7f, 1f, u)) * (1f + 0.012f * Sine.at01(vib)), sr); a.set(950f, 3f, sr); b.set(2300f, 3f, sr) }
        val x = o.saw() * 0.8f + 0.08f * rng.bi(); a.process(x); b.process(x)
        val y = (a.bp + b.bp * 0.7f + x * 0.12f) * smoothstep(0f, 0.05f, u) * (1f - smoothstep(0.86f, 1f, u))
        l[start + j] += y * gl; r[start + j] += y * gr
    }
}

/** A finger on a balloon. */
internal fun Bus.squeak(t: Float, f: Float, dur: Float, vel: Float, pan: Float, rng: Rng) {
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val o = BlepOsc(); val bp = Svf(); val gl = panL(pan) * vel; val gr = panR(pan) * vel; val wob = OnePole().apply { set(34f, sr) }
    for (j in 0 until len) {
        val u = j.toFloat() / len; val w = wob.lp(rng.bi()) * 9f
        if ((j and 15) == 0) { val h = f * (1f + 0.35f * sin(u * PI_F) + 0.10f * w); o.setHz(h, sr); bp.set(h * 1.9f, 2.6f, sr) }
        bp.process(o.saw()); val y = (bp.bp + 0.25f * bp.hp) * hann(0.06f + 0.94f * u) * (0.75f + 0.25f * w.coerceIn(-1f, 1f))
        l[start + j] += y * gl; r[start + j] += y * gr
    }
}

/** A wave runs up the beach and back: hiss that swells, breaks and drains into the sand. */
internal fun Bus.surf(t: Float, dur: Float, vel: Float, rng: Rng, peak: Float = 0.35f) {
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val a = Svf(); val b = Svf(); val x = Noise(rng.nextLong()); val y = Noise(rng.nextLong())
    for (j in 0 until len) {
        val u = j.toFloat() / len; val e = if (u < peak) hann(u / peak * 0.5f) else (1f - (u - peak) / (1f - peak)).pow(1.7f)
        if ((j and 31) == 0) { val c = 500f + 3600f * e; a.set(c, 0.55f, sr); b.set(c * 1.12f, 0.55f, sr) }
        a.process(x.pink()); b.process(y.pink()); val foam = max(0f, u - peak * 0.8f) * 0.5f * e
        l[start + j] += (a.lp * 1.3f + a.hp * foam) * e * vel * 1.4f; r[start + j] += (b.lp * 1.3f + b.hp * foam) * e * vel * 1.4f
    }
}

/** A gull far down the beach. */
internal fun Bus.gull(t: Float, vel: Float, pan: Float, rng: Rng, cries: Int = 3) {
    var at = t
    repeat(cries) { k -> val f = 1150f * (1f - 0.05f * k) * (1f + 0.02f * rng.bi()); glide(at, f * 0.8f, f * 1.25f, 0.09f, 0.35f * vel, pan, pan, harm = 0.6f, peak = 0.7f); glide(at + 0.08f, f * 1.25f, f * 0.72f, 0.26f, 0.5f * vel, pan, pan, harm = 0.7f, peak = 0.15f); at += rng.range(0.32f, 0.42f) }
}

/** A blow as comics hear it: flesh, air and a bit of wood. */
internal fun Bus.punch(t: Float, vel: Float, pan: Float, rng: Rng, f: Float = 95f) {
    thump(t, f, 0.9f * vel, pan, decay = 0.16f, drop = 2.8f)
    noiseBurst(t, 0.045f, rng, 260f, 3400f, 0.75f * vel, pan, shape = 3.5f)
    noiseBurst(t, 0.004f, rng, 1500f, 9000f, 0.45f * vel, pan)
    modes(t, f * 4.2f, fa(1f, 1.7f), fa(1f, 0.5f), fa(0.05f, 0.03f), 0.25f * vel, pan)
}

/** Chalk set down on slate; [dur] > 0: and drawn along it. */
internal fun Bus.chalk(t: Float, vel: Float, pan: Float, rng: Rng, dur: Float = 0f) {
    noiseBurst(t, 0.0035f, rng, 1300f, 7000f, 0.6f * vel, pan, shape = 3f)
    modes(t, 980f * rng.range(0.94f, 1.07f), fa(1f, 2.3f, 3.9f), fa(1f, 0.5f, 0.3f), fa(0.028f, 0.014f, 0.008f), 0.38f * vel, pan)
    if (dur <= 0f) return
    val start = i(t + 0.012f); if (start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val a = Svf(); val b = Svf(); val g = OnePole().apply { set(120f, sr) }; val gl = panL(pan) * vel; val gr = panR(pan) * vel
    for (j in 0 until len) {
        val u = j.toFloat() / len; if ((j and 31) == 0) { a.set(2600f + 900f * u, 1.2f, sr); b.set(5200f, 0.8f, sr) }
        val x = rng.bi(); a.process(x); b.process(x); val grain = (g.lp(rng.bi()) * 14f).coerceIn(-1f, 1f)
        val y = (a.bp * 0.5f + b.bp * 0.35f) * (0.45f + 0.55f * grain * grain) * hann(0.12f + 0.88f * u) * 0.9f
        l[start + j] += y * gl; r[start + j] += y * gr
    }
}

/** A rocket on its way up. */
internal fun Bus.whistle(t: Float, f0: Float, f1: Float, dur: Float, vel: Float, pan: Float, rng: Rng) {
    glide(t, f0, f1, dur, 0.5f * vel, pan, pan * 0.4f, harm = 0.15f, peak = 0.75f)
    val start = i(t); if (start < 0 || start >= n) return
    val len = min(n - start, (dur * sr).toInt()); val f = Svf(); val nz = Noise(rng.nextLong())
    for (j in 0 until len) { val u = j.toFloat() / len; if ((j and 31) == 0) f.set(f0 * (f1 / f0).pow(u) * 1.02f, 3.5f, sr); f.process(nz.white()); val y = f.bp * hann(min(1f, u * 0.62f + 0.02f)) * 0.5f * vel; l[start + j] += y; r[start + j] += y }
}

/** A type bar hits the platen. */
internal fun Bus.typebar(t: Float, vel: Float, pan: Float, rng: Rng, pitch: Float = 1f) {
    noiseBurst(t, 0.0011f, rng, 1400f, 12000f, 0.6f * vel, pan); thump(t, 165f * pitch, 0.55f * vel, pan, decay = 0.045f, drop = 1.6f)
    modes(t, 1480f * pitch * rng.range(0.97f, 1.03f), fa(1f, 1.62f, 2.7f, 4.1f), fa(1f, 0.6f, 0.45f, 0.2f), fa(0.05f, 0.032f, 0.02f, 0.012f), 0.3f * vel, pan)
    val b = t + rng.range(0.016f, 0.024f); noiseBurst(b, 0.0009f, rng, 2200f, 9000f, 0.22f * vel, pan); modes(b, 2900f * pitch, fa(1f, 1.4f), fa(1f, 0.4f), fa(0.02f, 0.012f), 0.09f * vel, pan)
}

/** Two plastic bricks snap together. */
internal fun Bus.snap(t: Float, vel: Float, pan: Float, rng: Rng, pitch: Float = 1f) {
    noiseBurst(t, 0.0007f, rng, 1800f, 11000f, 0.35f * vel, pan); val c = t + 0.011f
    noiseBurst(c, 0.0014f, rng, 1100f, 9000f, 0.65f * vel, pan)
    modes(c, 1250f * pitch * rng.range(0.96f, 1.05f), fa(1f, 1.93f, 3.05f), fa(1f, 0.55f, 0.3f), fa(0.034f, 0.02f, 0.012f), 0.5f * vel, pan); thump(c, 260f * pitch, 0.3f * vel, pan, decay = 0.03f, drop = 1.3f)
}

/** Fewer steps and fewer moments: how old machines sound. [bits] of depth, one sample in [hold]. */
internal fun Bus.crush(bits: Float, hold: Int) {
    val q = 2f.pow(bits - 1f); var a = 0f; var b = 0f; var pk = 1e-6f
    for (s in 0 until n) pk = max(pk, max(abs(l[s]), abs(r[s])))
    for (s in 0 until n) { if (s % hold == 0) { a = Math.round(l[s] / pk * q) / q * pk; b = Math.round(r[s] / pk * q) / q * pk }; l[s] = a; r[s] = b }
}
