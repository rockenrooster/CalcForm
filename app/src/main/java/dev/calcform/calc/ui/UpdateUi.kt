package dev.calcform.calc.ui

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.calcform.calc.BuildConfig
import dev.calcform.calc.R
import dev.calcform.calc.audio.Feedback
import dev.calcform.calc.core.Cue
import dev.calcform.calc.update.Installer
import dev.calcform.calc.update.Release
import dev.calcform.calc.update.UpdateState
import dev.calcform.calc.update.Updater
import dev.calcform.calc.update.Updates
import dev.calcform.calc.update.release
import kotlin.math.roundToInt
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.launch

// The face of the in-app updater (the flow is update/Updates.kt).

private tailrec fun Context.activity(): Activity? = when (this) { is Activity -> this; is ContextWrapper -> baseContext.activity(); else -> null }

/** Opens the installer once a wanted download has been checked. */
@Composable
internal fun UpdateDriver() {
    if (!Updates.enabled) return
    val context = LocalContext.current
    LaunchedEffect(Unit) {
        combine(Updates.updater(context).state, Updates.installRequested) { s, wanted -> s is UpdateState.Ready && wanted }.distinctUntilChanged().collect { go -> if (go) { Feedback.cue(Cue.OPEN); context.activity()?.let { Updates.install(it) } } }
    }
}

@Composable
private fun updateState(): UpdateState { val context = LocalContext.current; val s by remember { Updates.updater(context) }.state.collectAsState(); return s }

/** A newer build is out. */
@Composable
internal fun updateWaiting(): Boolean = Updates.enabled && updateState().release != null

/** In the bar at the top while a newer build is out, filling up as the download comes in; and for a moment after one has arrived. */
@Composable
internal fun UpdatePill(onOpen: () -> Unit) {
    if (!Updates.enabled) return
    val context = LocalContext.current; val state = updateState(); var arrived by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { if (Updates.justUpdated(context)) { delay(1500); arrived = true; Feedback.cue(Cue.CELEBRATE, 0, 0.7f); delay(10_000); arrived = false } }
    val r = state.release; if (r == null && !arrived) return
    val got by animateFloatAsState(when (state) { is UpdateState.Downloading -> state.fraction; is UpdateState.Ready -> 1f; else -> 0f }, tween(260), label = "got")
    val text = if (r == null) stringResource(R.string.update_arrived, BuildConfig.BUILD_NUMBER) else when (state) {
        is UpdateState.Downloading -> stringResource(R.string.update_pill_downloading, (state.fraction * 100).roundToInt())
        is UpdateState.Ready -> stringResource(R.string.update_pill_ready)
        is UpdateState.Failed -> stringResource(R.string.update_pill_failed)
        else -> stringResource(R.string.update_pill_short)
    }
    Chip(text, if (state is UpdateState.Available) stringResource(R.string.update_pill, state.release.build) else text, Icon.GET, on = true, fill = { got }) { if (r == null) context.page(Updates.page) else onOpen() }
}

/** In the settings: which build this is, whether there is a newer one, and getting it. */
@Composable
internal fun UpdateSection() {
    val context = LocalContext.current; val scope = rememberCoroutineScope()
    Heading(stringResource(R.string.update_section), Icon.GET)
    if (!Updates.enabled) { Item(stringResource(R.string.update_local_build), stringResource(R.string.update_local_hint)); return }
    val state = updateState(); val auto by Updates.checkOnLaunch.collectAsState(); val waiting by Updates.awaitingPermission.collectAsState(); var said by remember { mutableStateOf<Int?>(null) }
    val build = if (BuildConfig.COMMIT.isEmpty()) stringResource(R.string.update_build, BuildConfig.BUILD_NUMBER) else stringResource(R.string.update_build_commit, BuildConfig.BUILD_NUMBER, BuildConfig.COMMIT.take(7))
    state.release?.let { News(it, state, waiting) }
    Item(build, said?.let { stringResource(it) }) {
        Button(stringResource(R.string.update_check_now), { said = R.string.update_checking; scope.launch { val ok = Updates.checkNow(context); said = if (!ok) R.string.update_offline else if (Updates.current?.state?.value?.release == null) R.string.update_up_to_date else null } })
    }
    Item(stringResource(R.string.update_whats_new), onClick = { context.page(Updates.page) }) { Glyph(Icon.RIGHT) }
    Item(stringResource(R.string.update_check_on_launch), stringResource(R.string.update_check_on_launch_hint)) { Toggle(auto, { Updates.setCheckOnLaunch(context, it) }, stringResource(R.string.update_check_on_launch)) }
}

@Composable
private fun News(r: Release, state: UpdateState, waiting: Boolean) {
    val context = LocalContext.current; val ui = LocalUi.current; val scope = rememberCoroutineScope(); var open by remember { mutableStateOf(false) }; val notes = remember(r) { Updater.notesText(r.notes) }
    Column(Modifier.fillMaxWidth().padding(vertical = 6.dp).drawBehind {
        val c = CornerRadius(18.dp.toPx() * (0.25f + 0.75f * ui.round)); drawRoundRect(lerp(ui.panel, ui.ink, 0.08f), cornerRadius = c); drawRoundRect(ui.accent, cornerRadius = c, style = Stroke(2.dp.toPx()))
    }.padding(18.dp)) {
        Row(Modifier.padding(bottom = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Words(stringResource(R.string.update_pill, r.build), Modifier.weight(1f), 18.sp, fit = true); Words(stringResource(R.string.update_size, r.apkSize / 1_048_576f), size = 14.sp, plain = true) { it.dim }
        }
        // What is new is the reason to get it: most of it at once, a long list on a touch.
        val long = notes.length > 420
        if (notes.isNotBlank()) {
            Words(notes, Modifier.padding(bottom = 10.dp), 14.sp, lines = if (open || !long) 60 else 9, plain = true)
            if (long) Button(stringResource(if (open) R.string.less else R.string.more), { open = !open }, Modifier.padding(bottom = 12.dp))
        }
        when (state) {
            is UpdateState.Downloading -> {
                val f by animateFloatAsState(state.fraction, tween(260), label = "got")
                Words(stringResource(R.string.update_downloading) + "  " + stringResource(R.string.update_percent, (state.fraction * 100).roundToInt()), size = 14.sp, plain = true)
                Box(Modifier.fillMaxWidth().padding(top = 10.dp).height(12.dp).drawBehind { val c = CornerRadius(size.height / 2); drawRoundRect(lerp(ui.panel, ui.ink, 0.25f), cornerRadius = c); drawRoundRect(ui.accent, size = Size(size.width * f.coerceIn(0f, 1f), size.height), cornerRadius = c) })
            }
            is UpdateState.Ready -> { Words(stringResource(if (waiting) R.string.update_allow_hint else R.string.update_verified), Modifier.padding(bottom = 10.dp), 14.sp, lines = 4, plain = true); Button(stringResource(R.string.update_install), { context.activity()?.let { a -> scope.launch { Updates.install(a) } } }, Modifier.fillMaxWidth(), Icon.GET, true) }
            is UpdateState.Failed -> { Words(stringResource(R.string.update_failed) + ": " + state.reason, Modifier.padding(bottom = 10.dp), 14.sp, lines = 4, plain = true); Button(stringResource(R.string.update_try_again), { Updates.downloadAndInstall(context, r) }, Modifier.fillMaxWidth(), Icon.GET, true) }
            else -> {
                Button(stringResource(R.string.update_download_install), { Updates.downloadAndInstall(context, r) }, Modifier.fillMaxWidth(), Icon.GET, true)
                if (!remember { Installer.allowed(context) }) Words(stringResource(R.string.update_first_time), Modifier.padding(top = 10.dp).clearAndSetSemantics { }, 14.sp, lines = 2, plain = true) { it.dim }
            }
        }
    }
}
