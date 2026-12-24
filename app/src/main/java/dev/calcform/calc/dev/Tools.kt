package dev.calcform.calc.dev

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.setValue
import dev.calcform.calc.BuildConfig

/** Development builds remember to be silent, and can pretend to be a smaller phone with larger type. */
object Tools {
    /** No sound and no vibration (tests on a phone that lies beside somebody). */
    @Volatile var mute = false; private set
    /** Everything runs as if it were heard, but what comes out is silence (tests of the mixer on a silent phone). */
    @Volatile var hush = false
    private fun prefs(c: Context) = c.applicationContext.getSharedPreferences("dev", Context.MODE_PRIVATE)
    /** As on a device without OpenGL ES 3, from the next start on. */
    var plain = false; private set
    fun init(c: Context) { if (BuildConfig.DEV) { mute = prefs(c).getBoolean("mute", false); plain = prefs(c).getBoolean("plain", false) } }
    fun plain(c: Context, on: Boolean) { if (BuildConfig.DEV) prefs(c).edit().putBoolean("plain", on).commit() }
    fun mute(c: Context, on: Boolean) { if (BuildConfig.DEV) { prefs(c).edit().putBoolean("mute", on).commit(); mute = on } }

    /** As on a phone so many times smaller, with type so many times larger. */
    var zoom by mutableFloatStateOf(1f)
    var font by mutableFloatStateOf(1f)
}
