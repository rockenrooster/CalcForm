package dev.calcform.calc.ui

import android.os.Handler
import android.os.Looper
import android.view.KeyEvent
import android.view.MotionEvent
import dev.calcform.calc.core.Desk
import dev.calcform.calc.core.SceneEvent
import dev.calcform.calc.core.SceneState
import dev.calcform.calc.math.Key

/**
 * From a finger, a hardware key or TalkBack to everything a key does. A key acts when the finger lands; as many fingers as
 * there are work at once; = repeats while it is held. Main thread.
 */
class Fingers(private val scene: SceneState) {
    /** Which key each finger holds, by pointer id; [OTHER] = a finger that has nothing to do with the keys. */
    private val held = HashMap<Int, Key>()
    private val handler = Handler(Looper.getMainLooper())
    private var mine = false
    /** A sheet covers the keys. */
    var blocked = false
        set(on) { field = on; if (on) letGo() }
    /** What to do besides calculating and drawing: sound and vibration. [taken] false = the press was refused. */
    var feel: ((k: Key, x: Float, taken: Boolean, again: Boolean) -> Unit)? = null

    /** Every touch of the window goes through here first. True: it was all about keys, nobody else needs to see it. */
    fun touch(e: MotionEvent): Boolean {
        val l = scene.layout
        when (e.actionMasked) {
            MotionEvent.ACTION_DOWN, MotionEvent.ACTION_POINTER_DOWN -> {
                val i = e.actionIndex; val x = e.getX(i); val y = e.getY(i)
                val k = if (blocked) null else l?.keyAt(x, y)
                if (e.actionMasked == MotionEvent.ACTION_DOWN) { letGo(); mine = k != null }
                if (k != null) { held[e.getPointerId(i)] = k; down(k, x, y, e.eventTime * 1_000_000L) }
            }
            MotionEvent.ACTION_UP, MotionEvent.ACTION_POINTER_UP -> held.remove(e.getPointerId(e.actionIndex))?.let { up(it) }
            MotionEvent.ACTION_CANCEL -> letGo()
        }
        return mine
    }

    fun letGo() { for (k in held.values) up(k); held.clear() }

    private fun down(k: Key, x: Float, y: Float, at: Long) {
        press(k, x, y, false, at)
        if (k == Key.EQUALS) { handler.removeCallbacks(repeat); handler.postDelayed(repeat, HOLD) }
    }

    private fun up(k: Key) { scene.tell(SceneEvent.Up(k)); if (k == Key.EQUALS) handler.removeCallbacks(repeat) }

    private fun press(k: Key, x: Float, y: Float, again: Boolean, at: Long = 0L) {
        // The picture first: it is what is seen soonest.
        scene.tell(SceneEvent.Down(k, x, y, again, at))
        val taken = Desk.press(k)
        if (!taken) scene.tell(SceneEvent.No)
        scene.scroll = 0.0
        feel?.invoke(k, x, taken, again)
    }

    private val repeat = object : Runnable {
        override fun run() {
            // A sum that takes longer than a repeat is waited for: nothing piles up behind it.
            if (Desk.worker.pending == 0) scene.layout?.cells?.get(Key.EQUALS.ordinal)?.let { press(Key.EQUALS, it.cx, it.cy, true) }
            handler.postDelayed(this, EVERY)
        }
    }

    /** A press without a finger: TalkBack, tests. */
    fun tap(k: Key) {
        val c = scene.layout?.cells?.get(k.ordinal) ?: return
        press(k, c.cx, c.cy, false)
        handler.postDelayed({ scene.tell(SceneEvent.Up(k)) }, 70)
    }

    /** A keyboard. */
    fun key(e: KeyEvent): Boolean {
        val k = of(e) ?: return false
        if (blocked) return false
        val c = scene.layout?.cells?.get(k.ordinal) ?: return true
        if (e.action == KeyEvent.ACTION_DOWN) {
            if (e.repeatCount == 0) press(k, c.cx, c.cy, false)
            else if ((k == Key.EQUALS || k == Key.BACK) && e.repeatCount > 8 && e.repeatCount % 4 == 0 && Desk.worker.pending == 0) press(k, c.cx, c.cy, true)
        } else if (e.action == KeyEvent.ACTION_UP) scene.tell(SceneEvent.Up(k))
        return true
    }

    private fun of(e: KeyEvent): Key? {
        when (e.unicodeChar.toChar()) {
            in '0'..'9' -> return Key.entries[e.unicodeChar - '0'.code]
            '.', ',' -> return Key.DOT; '+' -> return Key.ADD; '-', '−' -> return Key.SUB; '*', 'x', 'X', '×' -> return Key.MUL; '/', ':', '÷' -> return Key.DIV
            '=' -> return Key.EQUALS; '%' -> return Key.PERCENT; 'c', 'C' -> return Key.CLEAR; '^', '²', 's' -> return Key.SQUARE; 'n', '±' -> return Key.SIGN
        }
        return when (e.keyCode) {
            KeyEvent.KEYCODE_ENTER, KeyEvent.KEYCODE_NUMPAD_ENTER -> Key.EQUALS
            KeyEvent.KEYCODE_DEL -> Key.BACK
            KeyEvent.KEYCODE_FORWARD_DEL, KeyEvent.KEYCODE_CLEAR, KeyEvent.KEYCODE_ESCAPE -> Key.CLEAR
            else -> null
        }
    }

    private companion object {
        /** = held so long repeats, up to eight times a second. */
        const val HOLD = 500L
        const val EVERY = 125L
    }
}
