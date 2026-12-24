package dev.calcform.calc

import android.app.Application
import dev.calcform.calc.core.Desk
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.dev.Tools
import dev.calcform.calc.haptics.Haptics
import dev.calcform.calc.styles.Styles

class CalcFormApp : Application() {
    override fun onCreate() {
        super.onCreate()
        SettingsStore.init(this)
        Styles.init(this)
        Tools.init(this)
        Desk.init(this)
        Haptics.init(this)
    }
}
