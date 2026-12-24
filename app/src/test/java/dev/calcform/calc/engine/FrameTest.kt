package dev.calcform.calc.engine

import android.content.ContextWrapper
import dev.calcform.calc.core.Layout
import dev.calcform.calc.core.SceneState
import dev.calcform.calc.core.StyleId
import dev.calcform.calc.math.Key
import org.junit.Assert.assertEquals
import org.junit.Test

class FrameTest {
    private val state = SceneState(StyleId.entries.first()); private val frame = Frame(state); private val tilt = Tilt(ContextWrapper(null)); private val pad = PadSpec(null)
    private val tall = Layout.of(1080, 2400, 2.5f); private val wide = Layout.of(2400, 1080, 2.5f)
    private fun draw(w: Int, h: Int) = frame.update(0.016f, w, h, 2.5f, 1f, tilt, pad)
    /** The shaders look for every key where a finger finds it; their y goes up. */
    private fun check(what: String, l: Layout) { for ((i, c) in l.cells.withIndex()) { val o = (Frame.KEY_BOX + i) * 4; assertEquals("$what: ${Key.entries[i]} x", c.cx, frame.data[o], 0.01f); assertEquals("$what: ${Key.entries[i]} y", l.h - c.cy, frame.data[o + 1], 0.01f) } }

    /** Turning the phone changes the layout and the surface, but not in the same moment, and either may be first. */
    @Test fun keysAreInTheirPlacesAfterATurn() {
        state.layout = wide; draw(2400, 1080); check("on its side", wide)
        state.layout = tall; draw(2400, 1080); draw(1080, 2400); check("layout first", tall)
        draw(2400, 1080); state.layout = wide; draw(2400, 1080); check("surface first", wide)
    }

    /** Only the number and = : the same size, other places. */
    @Test fun keysFollowANewLayoutOfTheSameSize() {
        state.layout = tall; draw(1080, 2400); val big = Layout.of(1080, 2400, 2.5f, big = true)
        state.layout = big; draw(1080, 2400); check("big", big); assertEquals(0f, frame.data[(Frame.KEY_BOX + Key.D5.ordinal) * 4 + 2], 0f); state.layout = tall; draw(1080, 2400); check("back", tall)
    }
}
