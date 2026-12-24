package dev.calcform.calc.core

import dev.calcform.calc.math.Answer
import dev.calcform.calc.math.Key
import java.util.concurrent.ConcurrentLinkedQueue

sealed interface SceneEvent {
    /** A finger landed on a key; px, origin top left. [again]: = is held and repeats. */
    class Down(val key: Key, val x: Float, val y: Float, val again: Boolean = false, /** When the finger landed (System.nanoTime), 0 = no finger. */ val at: Long = 0L) : SceneEvent
    class Up(val key: Key) : SceneEvent
    /** A key press has been worked out. */
    class Result(val answer: Answer) : SceneEvent
    /** Not possible just now. */
    object No : SceneEvent
}

/**
 * What the calculator shows. The interface and the calculating thread write, the render thread reads every frame and does
 * all smoothing itself: nothing here needs to be animated by the writer.
 */
class SceneState(style: StyleId) {
    @Volatile var style: StyleId = style
    @Volatile var quality: Quality = Quality.HIGH
    /** 0 = adaptive (the display's rate while something happens, calmer at rest), else a cap. */
    @Volatile var fpsCap: Int = 0
    /** Calm effects: no shake, no flashes, slower and smaller movements. */
    @Volatile var calm = false
    /** Null until the interface has been measured: nothing is drawn before that. */
    @Volatile var layout: Layout? = null
    /** How much larger than usual the user wants text. */
    @Volatile var type = 1f
    /** The latest answer, for a renderer that starts later than the calculator. */
    @Volatile var answer: Answer? = null
    /** How far a very long number has been scrolled, px from its beginning. */
    @Volatile var scroll = 0.0
    /** Since when a sum has been running (System.nanoTime), 0 = none is. */
    @Volatile var since: () -> Long = { 0L }
    /** 0..1: a sheet is open, the calculator recedes. */
    @Volatile var veil = 0f
    /** Hardly anything can be seen of it (a sheet covers it): it may take its time and leave the GPU to the interface. */
    @Volatile var hidden = false
    /** The style likely to be shown next: built in the background while this one is on screen. */
    @Volatile var next: StyleId? = null

    /** Written by the engine: the style now on screen (after loading), null before the first. */
    @Volatile var shown: StyleId? = null
    /** Written by the engine: how far the number can be scrolled, px. */
    @Volatile var scrollMost = 0.0

    internal val events = ConcurrentLinkedQueue<SceneEvent>()
    fun tell(e: SceneEvent) { events.add(e) }
}
