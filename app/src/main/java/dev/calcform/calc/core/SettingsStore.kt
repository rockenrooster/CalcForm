package dev.calcform.calc.core

import android.content.Context
import android.content.SharedPreferences
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow

/** What can be chosen. Volumes and strengths 0..1. */
data class Settings(
    val style: StyleId = StyleId.CANDY,
    val favourites: Set<StyleId> = emptySet(),
    val volume: Float = 0.8f,
    /** 0 = no vibration. */
    val haptics: Float = 0.8f,
    /** Calm effects; also on while Android's "Remove animations" is ([SceneState.calm]). */
    val calm: Boolean = false,
    /** Digits shown of a decimal that never ends. */
    val digits: Int = 16,
    val quality: Quality = Quality.HIGH,
    val keepScreenOn: Boolean = true,
)

/** Settings on this phone. Main thread writes. The names of the keys never change. */
object SettingsStore {
    /** Choices for [Settings.digits]. */
    val DIGITS = listOf(16, 64, 256, 1000)
    private lateinit var prefs: SharedPreferences
    private val _state = MutableStateFlow(Settings())
    val state: StateFlow<Settings> = _state.asStateFlow()
    val value: Settings get() = _state.value

    fun init(context: Context) {
        if (::prefs.isInitialized) return
        prefs = context.applicationContext.getSharedPreferences("settings", Context.MODE_PRIVATE)
        _state.value = read()
    }

    fun update(change: (Settings) -> Settings) {
        val next = change(_state.value)
        if (next == _state.value) return
        _state.value = next
        write(next)
    }

    private fun read(): Settings {
        val d = Settings()
        return Settings(
            style = StyleId.of(prefs.getString("style", null)) ?: d.style,
            favourites = (prefs.getString("favourites", "") ?: "").split(',').mapNotNull { StyleId.of(it) }.toSet(),
            volume = prefs.getFloat("volume", d.volume),
            haptics = prefs.getFloat("haptics", d.haptics),
            calm = prefs.getBoolean("calm", d.calm),
            digits = prefs.getInt("digits", d.digits).takeIf { it in DIGITS } ?: d.digits,
            quality = Quality.entries.firstOrNull { it.name == prefs.getString("quality", null) } ?: d.quality,
            keepScreenOn = prefs.getBoolean("keepScreenOn", d.keepScreenOn),
        )
    }

    private fun write(s: Settings) {
        prefs.edit()
            .putString("style", s.style.name)
            .putString("favourites", s.favourites.joinToString(",") { it.name })
            .putFloat("volume", s.volume)
            .putFloat("haptics", s.haptics)
            .putBoolean("calm", s.calm)
            .putInt("digits", s.digits)
            .putString("quality", s.quality.name)
            .putBoolean("keepScreenOn", s.keepScreenOn)
            .apply()
    }
}
