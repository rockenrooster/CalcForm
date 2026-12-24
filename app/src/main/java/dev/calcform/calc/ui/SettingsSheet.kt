package dev.calcform.calc.ui

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import dev.calcform.calc.BuildConfig
import dev.calcform.calc.R
import dev.calcform.calc.audio.Feedback
import dev.calcform.calc.core.Cue
import dev.calcform.calc.core.Quality
import dev.calcform.calc.core.Settings
import dev.calcform.calc.core.SettingsStore

private fun change(f: (Settings) -> Settings) = SettingsStore.update(f)
internal fun Context.go(i: Intent) { runCatching { startActivity(i) } }
internal fun Context.page(url: String) = go(Intent(Intent.ACTION_VIEW, Uri.parse(url)))

@Composable
internal fun ColumnScope.SettingsSheet(stage: Stage) {
    val s by SettingsStore.state.collectAsState(); val context = LocalContext.current
    Title(stringResource(R.string.settings), stage)
    Column(Modifier.weight(1f).verticalScroll(rememberScrollState()).padding(horizontal = 24.dp).padding(bottom = 36.dp)) {
        // On top while there is something to get; found meanwhile, it stays where the finger is.
        val waiting = updateWaiting(); val news = remember { waiting }
        if (news) UpdateSection()
        Heading(stringResource(R.string.set_sound), Icon.SOUND)
        Slide(s.volume, { v -> change { it.copy(volume = v) } }, stringResource(R.string.set_sound), onDone = { Feedback.cue(Cue.OPERATOR) })
        Heading(stringResource(R.string.set_haptics), Icon.VIBRATE)
        Slide(s.haptics, { v -> change { it.copy(haptics = v) } }, stringResource(R.string.set_haptics), onDone = { Feedback.cue(Cue.OPERATOR) })
        Heading(stringResource(R.string.set_digits), Icon.DIGITS)
        Item(stringResource(R.string.set_digits_hint))
        Pick(SettingsStore.DIGITS.map { "%,d".format(it) }, SettingsStore.DIGITS.indexOf(s.digits), { i -> change { it.copy(digits = SettingsStore.DIGITS[i]) } })
        Heading(stringResource(R.string.set_picture), Icon.PICTURE)
        Item(stringResource(R.string.set_calm), stringResource(R.string.set_calm_hint)) { Toggle(s.calm, { v -> change { it.copy(calm = v) } }, stringResource(R.string.set_calm)) }
        Item(stringResource(R.string.set_awake)) { Toggle(s.keepScreenOn, { v -> change { it.copy(keepScreenOn = v) } }, stringResource(R.string.set_awake)) }
        Item(stringResource(R.string.set_quality), stringResource(R.string.set_quality_hint))
        Pick(listOf(R.string.quality_low, R.string.quality_medium, R.string.quality_high, R.string.quality_ultra).map { stringResource(it) }, s.quality.ordinal, { i -> change { it.copy(quality = Quality.entries[i]) } })
        if (!news) UpdateSection()
        Heading(stringResource(R.string.about), Icon.HEART)
        Item("CalcForm ${BuildConfig.VERSION_NAME}", stringResource(R.string.about_line))
        Item(stringResource(R.string.about_source), "github.com/${BuildConfig.REPO}", { context.page("https://github.com/${BuildConfig.REPO}") }) { Glyph(Icon.RIGHT) }
    }
}
