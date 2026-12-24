package dev.calcform.calc

import android.os.Bundle
import android.provider.Settings
import android.view.KeyEvent
import android.view.MotionEvent
import android.view.WindowInsets
import android.view.WindowInsetsController
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.compose.runtime.snapshotFlow
import androidx.lifecycle.lifecycleScope
import dev.calcform.calc.audio.Sound
import dev.calcform.calc.core.Desk
import dev.calcform.calc.core.SceneState
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.core.StyleId
import dev.calcform.calc.dev.DevReceiver
import dev.calcform.calc.dev.Tools
import dev.calcform.calc.engine.Refresh
import dev.calcform.calc.math.Answer
import dev.calcform.calc.styles.Styles
import dev.calcform.calc.ui.Feel
import dev.calcform.calc.ui.Fingers
import dev.calcform.calc.ui.Panel
import dev.calcform.calc.ui.Stage
import dev.calcform.calc.ui.StageView
import dev.calcform.calc.update.Updates
import java.lang.ref.WeakReference
import kotlinx.coroutines.launch

/** The one screen of the app: the calculator, and the interface over it. */
class MainActivity : ComponentActivity() {
    private lateinit var stage: Stage
    private lateinit var view: StageView
    private lateinit var ear: (Answer) -> Unit

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.setDecorFitsSystemWindows(false)
        hideBars()
        if (BuildConfig.DEV) {
            if (intent.hasExtra("mute")) Tools.mute(this, intent.getBooleanExtra("mute", false))
            StyleId.of(intent.getStringExtra("style"))?.let { s -> SettingsStore.update { it.copy(style = s) } }
        }
        val scene = SceneState(Styles.sure(SettingsStore.value.style))
        stage = Stage(scene, Fingers(scene))
        val feel = Feel(scene)
        stage.fingers.feel = { k, x, taken, _ -> feel.pressed(k, x, taken) }
        ear = feel::answered
        Sound.init(this, scene.style)
        view = StageView(this, stage)
        setContentView(view)
        val back = object : OnBackPressedCallback(false) { override fun handleOnBackPressed() { if (stage.panel != Panel.NONE) stage.close() else stage.grow(false) } }
        onBackPressedDispatcher.addCallback(this, back)
        lifecycleScope.launch { snapshotFlow { stage.panel != Panel.NONE || stage.big }.collect { back.isEnabled = it } }
        Refresh.apply(this, 0)
        lifecycleScope.launch {
            SettingsStore.state.collect { s ->
                val style = Styles.sure(s.style); if (style != scene.style) Sound.setStyle(style, arrive = true)
                scene.style = style; scene.quality = s.quality; stage.calm(s.calm || still())
                // Not with a flag of the window: whenever one is set, Android 11 forgets how hidden bars behave, shows them at the next touch and swallows it.
                view.keepScreenOn = s.keepScreenOn
            }
        }
        var digits = SettingsStore.value.digits
        lifecycleScope.launch { SettingsStore.state.collect { if (it.digits != digits) { digits = it.digits; Desk.worker.refresh() } } }
    }

    /** Android's "Remove animations" asks for calm effects too. */
    private fun still() = Settings.Global.getFloat(contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f

    // The calculator is drawn as long as it can be seen: also behind a system dialog and beside another app.
    override fun onStart() { super.onStart(); Desk.scene = stage.scene; Desk.ear = ear; Sound.setForeground(true); stage.calm(SettingsStore.value.calm || still()); view.world?.resume() }
    override fun onStop() { stage.fingers.letGo(); view.world?.pause(); Desk.worker.flush(); if (Desk.ear === ear) { Desk.ear = null; Sound.setForeground(false) }; super.onStop() }

    override fun onResume() {
        super.onResume()
        hideBars()
        Updates.onResume(this); lifecycleScope.launch { Updates.onReturn(this@MainActivity) }
        if (BuildConfig.DEV) { DevReceiver.stage = WeakReference(stage); DevReceiver.view = WeakReference(view); DevReceiver.activity = WeakReference(this) }
    }

    override fun onDestroy() { if (Desk.scene === stage.scene) Desk.scene = null; view.world?.scene?.destroy(); super.onDestroy() }
    override fun onWindowFocusChanged(hasFocus: Boolean) { super.onWindowFocusChanged(hasFocus); if (hasFocus) hideBars() else stage.fingers.letGo() }

    // Keys act the moment a finger lands: before anything else in the window looks at the touch.
    override fun dispatchTouchEvent(e: MotionEvent): Boolean = stage.fingers.touch(e) || super.dispatchTouchEvent(e)
    override fun dispatchKeyEvent(e: KeyEvent): Boolean = stage.fingers.key(e) || super.dispatchKeyEvent(e)

    private fun hideBars() {
        window.decorView.windowInsetsController?.let { it.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE; it.hide(WindowInsets.Type.systemBars()) }
    }
}
