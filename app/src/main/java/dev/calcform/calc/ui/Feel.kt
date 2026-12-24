package dev.calcform.calc.ui

import dev.calcform.calc.audio.Climb
import dev.calcform.calc.audio.CueLevels
import dev.calcform.calc.audio.Feedback
import dev.calcform.calc.core.Cue
import dev.calcform.calc.core.Desk
import dev.calcform.calc.core.SceneState
import dev.calcform.calc.math.Answer
import dev.calcform.calc.math.Did
import dev.calcform.calc.math.Key
import kotlin.math.abs
import kotlin.math.ln
import kotlin.math.min

/**
 * What a key sounds and feels like. Figures and operators answer the finger at once; for = , AC, x² and ⌫ it depends on what
 * comes of them, so they are heard when the answer is there: for anything but a long sum that is the same moment.
 */
class Feel(private val scene: SceneState) {
    private var width = 1f
    private fun pan(x: Float): Float { val w = scene.layout?.w ?: return 0f; width = w.toFloat(); return ((x / width) * 2f - 1f).coerceIn(-1f, 1f) * 0.5f }
    private fun panOf(k: Key): Float = scene.layout?.let { pan(it.cells[k.ordinal].cx) } ?: 0f

    /** On the main thread, the moment a key is pressed. */
    fun pressed(k: Key, x: Float, taken: Boolean) {
        val p = pan(x)
        when {
            !taken -> Feedback.cue(Cue.NO, 0, 0.8f, p)
            k.isDigit -> Feedback.cue(Cue.DIGIT, k.ordinal, 1f, p)
            k == Key.DOT || k == Key.SIGN -> Feedback.cue(Cue.FUNCTION, 0, 0.8f, p)
            k.isOperator -> Feedback.cue(Cue.OPERATOR, k.ordinal - Key.ADD.ordinal, 1f, p)
            k == Key.PERCENT -> Feedback.cue(Cue.FUNCTION, 1, 1f, p)
            // A long sum is running: a sign that the press has been taken.
            Desk.worker.since != 0L && System.nanoTime() - Desk.worker.since > 60_000_000L -> Feedback.cue(Cue.FUNCTION, 2, 0.6f, p)
        }
    }

    /** The calculating thread's. */
    private val climb = Climb()

    /** On the calculating thread, the moment a key has been worked out. */
    fun answered(a: Answer) {
        val k = a.sheet.key ?: return
        when (a.sheet.did) {
            Did.SOLVED -> {
                // Rises with every = , without end, and goes further when the number has made a leap.
                val leap = min(2.0, ln(1.0 + abs(a.grew)) / ln(8.0)).toInt()
                val n = climb.next(a.sheet.combo, leap)
                Feedback.cue(Cue.EQUALS, CueLevels.climb(n), 0.82f + 0.18f * min(1f, n / (CueLevels.LEVELS - 1f)), 0f)
                if (a.reached > 0) Feedback.cue(Cue.CELEBRATE, a.reached % 3)
            }
            Did.CLEARED -> Feedback.cue(Cue.CLEAR, if (abs(a.grew) > 5) 1 else 0, 1f, panOf(k) * 0.5f)
            Did.FAILED -> Feedback.cue(Cue.NO, 0)
            Did.ERASED -> Feedback.cue(Cue.BACK, -1, 1f, panOf(k))
            Did.CHANGED -> if (k == Key.SQUARE || k == Key.EQUALS) Feedback.cue(Cue.FUNCTION, 2, 1f, panOf(k))
            Did.NOTHING -> if (k == Key.CLEAR || k == Key.BACK || k == Key.EQUALS) Feedback.cue(Cue.NO, 0, 0.7f, panOf(k))
            else -> {}
        }
    }
}
