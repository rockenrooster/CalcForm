package dev.calcform.calc.core

import android.content.Context
import dev.calcform.calc.BuildConfig
import dev.calcform.calc.math.Answer
import dev.calcform.calc.math.Key
import dev.calcform.calc.math.Worker
import java.io.File
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** The one calculator of this process. It lives on while screens come and go, and remembers its number between starts. */
object Desk {
    lateinit var worker: Worker; private set
    private val _answer = MutableStateFlow<Answer?>(null)
    /** The latest answer, for the interface; what is drawn goes to [scene] directly. */
    val answer: StateFlow<Answer?> = _answer.asStateFlow()
    @Volatile var scene: SceneState? = null
        set(s) { field = s; s?.answer = _answer.value; s?.since = { worker.since } }
    /** Told every answer first, on the calculating thread: sound and touch must not wait for anything. */
    @Volatile var ear: ((Answer) -> Unit)? = null

    fun init(context: Context) {
        if (::worker.isInitialized) return
        worker = Worker(File(context.filesDir, "number"), { SettingsStore.value.digits }) { a ->
            ear?.invoke(a)
            val s = scene
            s?.answer = a
            s?.tell(SceneEvent.Result(a))
            _answer.value = a
            if (BuildConfig.DEV && worker.took > 20f) android.util.Log.i("CalcForm", "${a.sheet.key} took %.0f ms, ${a.sheet.shown.count} digits, ${a.sheet.trouble}".format(java.util.Locale.US, worker.took))
        }
        worker.start()
    }

    fun press(k: Key): Boolean = worker.press(k)
}
