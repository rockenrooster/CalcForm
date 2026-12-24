package dev.calcform.calc.dev

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.os.Handler
import android.os.Looper
import android.util.Log
import dev.calcform.calc.core.Desk
import dev.calcform.calc.core.Quality
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.core.StyleId
import dev.calcform.calc.core.Words
import dev.calcform.calc.engine.Dev
import dev.calcform.calc.math.Big
import dev.calcform.calc.math.Key
import dev.calcform.calc.math.Num
import dev.calcform.calc.ui.Panel
import dev.calcform.calc.ui.Stage
import dev.calcform.calc.ui.StageView
import dev.calcform.calc.update.Release
import dev.calcform.calc.update.UpdateState
import dev.calcform.calc.update.Updates
import java.lang.ref.WeakReference
import java.util.Random

/**
 * Remote control for development (debug and staging builds; only the shell may send it):
 *   adb shell am broadcast -n dev.calcform.calc.debug/dev.calcform.calc.dev.DevReceiver --es do "style CANDY; keys 12*3=="
 * Commands, one after the other: style <name>, keys <0-9 . + - * / = C(lear) <(back) n(egative) % s(quare)>, speed <ms between keys>,
 * number <how many digits>, fx equals|clear|party|typed <s> (presses = , AC or 2 and stops the clock so long after), fx off, labels on|off (only
 * figures and signs, white on black), stats on [flashes] [trace] [time|passes]|off (flashes: counts them; trace: and writes them down frame by frame, scripts/flashes.py; passes: GPU time of each, but that slows
 * everything down), scale <0..1, 0 = adaptive>, quality <name>, calm on|off, awake on|off (keep the screen on), reload, mute on|off (kept), hush on|off
 * (while mute: the mixer runs all the same, and puts out silence), sound (logs how it is doing),
 * open GALLERY|SETTINGS|NONE, big on|off, update available|downloading|ready|failed|off (only the look of it), room <zoom> [font] (as on a phone that much smaller, with that much larger type), turn land|port|free,
 * bench <n> (draws every frame n times over and logs what one costs with the GPU at full speed), skip <letters> (leaves out: w world, s shadows,
 * b ground, k keys, f figures, x particles, g glow, l flash limit, r the small copy, n the net that bends, p everything on the screen, t words), tilt <x> <y>|off, scroll <0..1>,
 * plain on|off (without the engine, from the next start on), shown (logs which style is on screen: it takes a moment to load), say (logs the number, how many digits it has, and whether a sum is running), where (logs the places of number and keys, for scripts/contrast.py), wait <ms> (before what follows).
 */
class DevReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (!Dev.on) return
        for (c in (intent.getStringExtra("do") ?: "").split(';')) { val a = c.trim().split(' ').filter { it.isNotEmpty() }; if (a.isNotEmpty()) run(context.applicationContext, a) }
    }

    private fun run(context: Context, a: List<String>) {
        fun f(i: Int) = a.getOrNull(i)?.toFloatOrNull() ?: 0f
        val on = a.getOrNull(1) != "off"
        when (a[0]) {
            "speed" -> speed = f(1).toLong().coerceIn(1, 2000)
            "keys" -> for (ch in a.drop(1).joinToString("")) { val k = key(ch); if (k == null) Log.w("CalcForm", "no key $ch") else later(speed) { stage?.get()?.fingers?.tap(k) } }
            "wait" -> later(f(1).toLong()) { }
            else -> later(0) { now(context, a, on) { i -> f(i) } }
        }
    }

    private fun now(context: Context, a: List<String>, on: Boolean, f: (Int) -> Float) {
        val s = stage?.get()
        when (a[0]) {
            "style" -> StyleId.of(a.getOrNull(1))?.let { id -> SettingsStore.update { it.copy(style = id) } }
            "number" -> { val n = (a.getOrNull(1)?.toLongOrNull() ?: 1000L).coerceIn(1L, 200_000_000L); Desk.worker.put(Num.of(long(n))) }
            "fx" -> {
                Dev.frozen = false; Dev.stopAfter = Float.NaN
                val what = when (a.getOrNull(1)) { "equals" -> Dev.STOP_EQUALS; "clear" -> Dev.STOP_CLEAR; "party" -> Dev.STOP_PARTY; "typed" -> Dev.STOP_TYPED; else -> return }
                Dev.stopOn = what; Dev.stopAfter = f(2)
                s?.fingers?.tap(if (what == Dev.STOP_CLEAR) Key.CLEAR else if (what == Dev.STOP_TYPED) Key.D2 else Key.EQUALS)
            }
            "bench" -> Dev.bench = f(1).toInt()
            "skip" -> Dev.skip = a.getOrNull(1) ?: ""
            "labels" -> Dev.labels = on
            "where" -> s?.layout?.let { l -> fun b(b: dev.calcform.calc.core.Box) = "%.0f,%.0f,%.0f,%.0f".format(java.util.Locale.US, b.left, b.top, b.right, b.bottom)
                Log.i("CalcForm", "where number=${b(l.number)} " + Key.entries.joinToString(" ") { "$it=${b(l.cells[it.ordinal])}" }) }
            "shown" -> Log.i("CalcForm", "shown ${s?.scene?.shown}")
            "say" -> Log.i("CalcForm", "says ${Desk.answer.value?.sheet?.shown?.let { "${Words.brief(it)} (${it.count})" }}, ${if (Desk.worker.since != 0L) "busy" else "idle"}")
            "stats" -> { Dev.stats = on; Dev.passes = "passes" in a; Dev.time = "time" in a || Dev.passes; Dev.flashes = "flashes" in a; Dev.trace = "trace" in a }
            "scale" -> Dev.scale = f(1)
            "quality" -> Quality.entries.firstOrNull { it.name.equals(a.getOrNull(1), true) }?.let { q -> SettingsStore.update { it.copy(quality = q) } }
            "calm" -> SettingsStore.update { it.copy(calm = on) }
            "awake" -> SettingsStore.update { it.copy(keepScreenOn = on) }
            "reload" -> { dev.calcform.calc.styles.Styles.forget(); Dev.reload++ }
            "mute" -> { Tools.mute(context, on); Tools.hush = false }
            "hush" -> Tools.hush = on
            "plain" -> Tools.plain(context, on)
            "sound" -> Log.i("CalcForm", "sound: ${dev.calcform.calc.audio.Sound.report()}; vibration: ${dev.calcform.calc.haptics.Haptics.abilities}")
            "big" -> s?.grow(on)
            "update" -> Release(999, "Build 999", "- **New style**: a volcano on the moon\n- `=` can now be held down to repeat, and it gets faster and faster\n- Long numbers open twice as fast", "", "", 2_900_000L, null).let { r ->
                Updates.act(context, when (a.getOrNull(1)) { "available" -> UpdateState.Available(r); "downloading" -> UpdateState.Downloading(r, 0.42f); "ready" -> UpdateState.Ready(r, java.io.File("none")); "failed" -> UpdateState.Failed(r, "the checksum does not match"); else -> null }) }
            "open" -> Panel.entries.firstOrNull { it.name.equals(a.getOrNull(1), true) }?.let { s?.open(it) }
            "room" -> { Tools.zoom = f(1).coerceIn(0.5f, 2f); Tools.font = if (a.size > 2) f(2) else 1f; view?.get()?.place() }
            "turn" -> activity?.get()?.requestedOrientation = when (a.getOrNull(1)) { "land" -> ActivityInfo.SCREEN_ORIENTATION_LANDSCAPE; "port" -> ActivityInfo.SCREEN_ORIENTATION_PORTRAIT; else -> ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED }
            "tilt" -> { Dev.tiltX = if (a.size > 2) f(1) else Float.NaN; Dev.tiltY = f(2) }
            "scroll" -> s?.scene?.let { it.scroll = it.scrollMost * f(1) }
            else -> Log.w("CalcForm", "no command ${a[0]}")
        }
    }

    private fun key(c: Char): Key? = when (c) {
        in '0'..'9' -> Key.entries[c - '0']; '.' -> Key.DOT; '+' -> Key.ADD; '-' -> Key.SUB; '*' -> Key.MUL; '/' -> Key.DIV; '=' -> Key.EQUALS
        'C' -> Key.CLEAR; '<' -> Key.BACK; 'n' -> Key.SIGN; '%' -> Key.PERCENT; 's' -> Key.SQUARE; else -> null
    }

    /** A number of so many digits, the same every time. */
    private fun long(n: Long): Big {
        val r = Random(n); val limbs = IntArray(((n + 8) / 9).toInt()) { r.nextInt(999_999_999) + 1 }
        val top = ((n - 1) % 9).toInt(); var p = 1; repeat(top) { p *= 10 }
        limbs[limbs.size - 1] = p * (1 + r.nextInt(8)) + (if (p > 1) r.nextInt(p) else 0)
        return Big.make(1, limbs, 0)
    }

    companion object {
        var stage: WeakReference<Stage>? = null
        var view: WeakReference<StageView>? = null
        var activity: WeakReference<Activity>? = null
        private val handler = Handler(Looper.getMainLooper())
        /** Commands wait for each other, also from one broadcast to the next. */
        private var due = 0L
        private var speed = 90L
        private fun later(gap: Long, what: () -> Unit) { val now = android.os.SystemClock.uptimeMillis(); due = maxOf(due, now) + gap; handler.postAtTime(what, due) }
    }
}
