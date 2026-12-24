package dev.calcform.calc.ui

import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.gestures.rememberScrollableState
import androidx.compose.foundation.gestures.scrollable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.calcform.calc.R
import dev.calcform.calc.core.Box as Area
import dev.calcform.calc.core.Desk
import dev.calcform.calc.core.Layout
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.core.Words as Spell
import dev.calcform.calc.math.Key
import dev.calcform.calc.styles.Styles
import kotlin.math.abs
import kotlin.math.roundToInt

/** Puts something where the layout says, px. */
@Composable
internal fun Modifier.at(b: Area): Modifier = with(LocalDensity.current) { this@at.offset { IntOffset(b.left.roundToInt(), b.top.roundToInt()) }.size(b.w.toDp(), b.h.toDp()) }

/** Everything over the calculator: the bar, what TalkBack reads, the scrolling of long numbers, the sheets. */
@Composable
fun StageScreen(stage: Stage, plain: Boolean) {
    val l = stage.layout ?: return
    val settings by SettingsStore.state.collectAsState(); val all = Styles.all; val style = Styles.of(Styles.sure(settings.style)); val ui = remember { Ui(style) }
    LaunchedEffect(stage.calm) { ui.still = stage.calm }
    LaunchedEffect(style) { stage.scene.next = all[(all.indexOf(style.id) + 1) % all.size]; ui.become(style) }
    CompositionLocalProvider(LocalUi provides ui) {
        Box(Modifier.fillMaxSize()) {
            if (plain) PlainCalculator(stage, l)
            // What lies under a sheet is not to be reached.
            if (stage.panel == Panel.NONE) Calculator(stage, l)
            Bar(stage, l, style.name)
            Sheet(stage, Panel.GALLERY, if (l.w > l.h) 0.62f else 0.84f) { Gallery(stage) }
            Sheet(stage, Panel.SETTINGS, if (l.w > l.h) 0.55f else 0.84f) { SettingsSheet(stage) }
            UpdateDriver()
        }
    }
}

@Composable
private fun Calculator(stage: Stage, l: Layout) {
    val scroll = rememberScrollableState { d -> val was = stage.scene.scroll; val now = (was - d).coerceIn(0.0, stage.scene.scrollMost); stage.scene.scroll = now; (was - now).toFloat() }
    val answer by Desk.answer.collectAsState(); val moved = remember { floatArrayOf(0f) }; val far = with(LocalDensity.current) { 56.dp.toPx() }
    // Up and down scrolls a long number, to the side goes on to the next style.
    Box(Modifier.at(l.number).scrollable(scroll, Orientation.Vertical)
        .draggable(rememberDraggableState { moved[0] += it }, Orientation.Horizontal, onDragStarted = { moved[0] = 0f }, onDragStopped = { v -> if (abs(moved[0]) > far || abs(v) > 1400f) stage.turn(if (if (abs(moved[0]) > far) moved[0] < 0f else v < 0f) 1 else -1) })
        .semantics { contentDescription = answer?.let { Spell.spoken(it.sheet.shown, it.name) } ?: ""; liveRegion = LiveRegionMode.Polite })
    for (k in Key.entries) { val c = l.cells[k.ordinal]; if (c.w > 0f) Box(Modifier.at(c).semantics { contentDescription = k.say; role = Role.Button; onClick { stage.fingers.tap(k); true } }) }
}

@Composable
private fun Bar(stage: Stage, l: Layout, name: String) = Row(Modifier.at(l.bar), verticalAlignment = Alignment.CenterVertically) {
    Box(Modifier.weight(1f).fillMaxHeight()) { Chip(name, stringResource(R.string.styles_open, name), Icon.STYLES) { stage.open(Panel.GALLERY) } }
    UpdatePill { stage.open(Panel.SETTINGS) }
    Spacer(Modifier.width(6.dp)); Chip(null, stringResource(if (stage.big) R.string.small else R.string.big), if (stage.big) Icon.SHRINK else Icon.GROW) { stage.grow(!stage.big) }
    Spacer(Modifier.width(6.dp)); Chip(null, stringResource(R.string.settings), Icon.GEAR) { stage.open(Panel.SETTINGS) }
}

/** A small plate in the bar: readable on every scene because it brings its own ground. [fill] 0..1: a download. */
@Composable
internal fun Chip(text: String?, label: String, icon: Icon, modifier: Modifier = Modifier, on: Boolean = false, fill: () -> Float = { 0f }, onClick: () -> Unit) {
    val ui = LocalUi.current
    Press(onClick, modifier.fillMaxHeight(), label, cue = null, frame = null) { press ->
        Box(Modifier.matchParentSize().padding(vertical = 3.dp).drawBehind {
            val p = press.value.coerceIn(0f, 1f); val r = CornerRadius(size.height / 2f * (0.3f + 0.7f * ui.round)); val body = if (on) ui.accent else ui.panel.copy(alpha = 0.86f)
            drawRoundRect(lerp(body, if (on) ui.ink else ui.accent, if (on) 0.25f * p else p), cornerRadius = r); val f = fill(); if (f > 0f) drawRoundRect(ui.onAccent.copy(alpha = 0.30f), size = Size(size.width * f, size.height), cornerRadius = r)
            val w = (if (p > 0.2f) 2.5f else 1.2f) * density; drawRoundRect(if (p > 0.2f) ui.ink else ui.edge, Offset(w / 2, w / 2), Size(size.width - w, size.height - w), r, style = Stroke(w))
        })
        Row(Modifier.padding(horizontal = if (text == null) 10.dp else 13.dp), verticalAlignment = Alignment.CenterVertically) {
            Glyph(icon, size = 20.dp) { if (on) it.onAccent else lerp(it.ink, it.onAccent, press.value.coerceIn(0f, 1f)) }
            if (text != null) { Spacer(Modifier.width(8.dp)); Words(text, Modifier.widthIn(max = 190.dp).clearAndSetSemantics { }, 15.sp, fit = true) { if (on) it.onAccent else lerp(it.ink, it.onAccent, press.value.coerceIn(0f, 1f)) } }
        }
    }
}
