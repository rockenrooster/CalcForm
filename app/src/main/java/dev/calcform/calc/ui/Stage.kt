package dev.calcform.calc.ui

import android.content.Context
import android.graphics.Insets
import android.view.ViewGroup.LayoutParams.MATCH_PARENT
import android.view.WindowInsets
import android.widget.FrameLayout
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.ComposeView
import dev.calcform.calc.audio.Feedback
import dev.calcform.calc.core.Cue
import dev.calcform.calc.core.Layout
import dev.calcform.calc.core.SceneState
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.dev.Tools
import dev.calcform.calc.engine.SceneView
import dev.calcform.calc.styles.Styles

/** What can lie over the calculator. */
enum class Panel { NONE, GALLERY, SETTINGS }

/** The state of the one screen: the calculator, and what lies over it. */
@Stable
class Stage(val scene: SceneState, val fingers: Fingers) {
    /** Null until the window has been measured. */
    var layout by mutableStateOf<Layout?>(null); private set
    var panel by mutableStateOf(Panel.NONE); private set

    /** What cutouts take away at the edges, px. */
    var cut by mutableStateOf(Insets.NONE); internal set
    /** Only the number and = , for numbers that need all the room there is. */
    var big by mutableStateOf(false); private set
    /** Calm effects, by the setting or because Android's animations are switched off: for the engine and the interface alike. */
    var calm by mutableStateOf(false); private set
    fun calm(on: Boolean) { calm = on; scene.calm = on }
    /** Works out the layout again (set by the view). */
    internal var again: () -> Unit = {}

    fun place(l: Layout, type: Float) { layout = l; scene.type = type; scene.layout = l }

    /** [quiet]: something else is heard at the same moment. */
    fun open(p: Panel, quiet: Boolean = false) {
        if (p == panel) return
        if (!quiet) Feedback.cue(if (p == Panel.NONE) Cue.CLOSE else Cue.OPEN)
        panel = p
        fingers.blocked = p != Panel.NONE
        scene.veil = if (p == Panel.NONE) 0f else 1f
        scene.hidden = p != Panel.NONE
    }
    fun close(quiet: Boolean = false) = open(Panel.NONE, quiet)

    fun grow(on: Boolean) { if (on == big) return; Feedback.cue(if (on) Cue.OPEN else Cue.CLOSE); big = on; again() }

    /** The style after this one, or before it. */
    fun turn(by: Int) { val all = Styles.all; val i = all.indexOf(Styles.sure(SettingsStore.value.style)); SettingsStore.update { it.copy(style = all[Math.floorMod(i + by, all.size)]) } }
}

/** The window's content: the calculator at the bottom, drawn by the engine, and the interface over it. */
class StageView(context: Context, private val stage: Stage) : FrameLayout(context) {
    /** Null without OpenGL ES 3: then the interface draws a plain calculator itself. */
    val world: SceneView? = if (SceneView.possible(context) && !Tools.plain) SceneView(context, stage.scene) else null

    init {
        stage.again = ::place
        world?.let { addView(it, LayoutParams(MATCH_PARENT, MATCH_PARENT)) }
        addView(ComposeView(context).apply { setContent { StageScreen(stage, plain = world == null) } }, LayoutParams(MATCH_PARENT, MATCH_PARENT))
    }

    override fun onApplyWindowInsets(insets: WindowInsets): WindowInsets {
        stage.cut = insets.getInsets(WindowInsets.Type.displayCutout())
        place()
        return super.onApplyWindowInsets(insets)
    }

    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) { super.onSizeChanged(w, h, oldw, oldh); place() }

    override fun onConfigurationChanged(c: android.content.res.Configuration) { super.onConfigurationChanged(c); place() }

    /** Works out where everything goes; again whenever something it depends on has changed. */
    fun place() {
        if (width <= 0 || height <= 0) return
        val type = resources.configuration.fontScale * Tools.font; val cut = stage.cut
        stage.place(Layout.of(width, height, resources.displayMetrics.density * Tools.zoom, cut.left.toFloat(), cut.top.toFloat(), cut.right.toFloat(), cut.bottom.toFloat(), type, stage.big), type)
    }
}
