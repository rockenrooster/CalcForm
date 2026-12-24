package dev.calcform.calc.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.awaitHorizontalTouchSlopOrCancellation
import androidx.compose.foundation.gestures.horizontalDrag
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.interaction.collectIsHoveredAsState
import androidx.compose.foundation.interaction.collectIsPressedAsState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.State
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.setProgress
import androidx.compose.ui.semantics.toggleableState
import androidx.compose.ui.state.ToggleableState
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.calcform.calc.audio.Feedback
import dev.calcform.calc.core.Cue
import kotlin.math.min
import kotlin.math.roundToInt

// The controls of the gallery and the settings: chunky plates in the style's colours, with a lip below that a press takes away.

/**
 * Something to touch. The number its content gets is 1 under a finger and a little less than half under a pointer or with
 * the keyboard's focus, which also draws a frame around it.
 */
@Composable
fun Press(onClick: () -> Unit, modifier: Modifier = Modifier, label: String? = null, role: Role = Role.Button, cue: Cue? = Cue.TOGGLE, frame: Dp? = 14.dp, content: @Composable BoxScope.(State<Float>) -> Unit) {
    val ui = LocalUi.current; val src = remember { MutableInteractionSource() }
    val down by src.collectIsPressedAsState(); val over by src.collectIsHoveredAsState(); val focus by src.collectIsFocusedAsState()
    val goal = if (down) 1f else if (over || focus) 0.4f else 0f
    // A light touch still has to be seen: quick down, soft up.
    val press = animateFloatAsState(goal, if (ui.still) tween(60) else if (goal >= 1f) spring(0.9f, 2600f) else spring(0.45f, 520f), label = "press")
    Box(
        modifier.clickable(src, null, true, label, role) { if (cue != null) Feedback.cue(cue); onClick() }
            .then(if (label != null) Modifier.semantics { contentDescription = label } else Modifier)
            .drawBehind { if (frame != null && (focus || over)) { val w = 2.5.dp.toPx(); drawRoundRect(ui.ink, Offset(-w, -w), Size(size.width + 2 * w, size.height + 2 * w), CornerRadius(min(frame.toPx() + w, size.height)), style = Stroke(w)) } },
        contentAlignment = Alignment.Center,
    ) { content(press) }
}

/** The body of a control: [on] 0..1 in the accent colour. */
fun DrawScope.plate(ui: Ui, on: Float, press: Float, radius: Float = size.height * 0.36f) {
    val p = press.coerceIn(0f, 1f); val lip = 3.dp.toPx(); val r = CornerRadius(radius * (0.25f + 0.75f * ui.round))
    val face = lerp(lerp(ui.panel, ui.ink, 0.13f), ui.accent, on)
    drawRoundRect(lerp(face, Color.Black, 0.42f), Offset(0f, lip), Size(size.width, size.height - lip), r)
    drawRoundRect(lerp(face, ui.ink, 0.22f * p * (1f - on) + 0.12f * p), Offset(0f, lip * p), Size(size.width, size.height - lip), r)
}
/** What is written on such a body. */
fun Ui.onPlate(on: Float): Color = lerp(ink, onAccent, on)

/** Runs from 0 to 1 when [on]. */
@Composable
fun flow(on: Boolean): State<Float> { val still = LocalUi.current.still; return animateFloatAsState(if (on) 1f else 0f, if (still) tween(90) else spring(0.7f, 420f), label = "flow") }

@Composable
fun Button(text: String, onClick: () -> Unit, modifier: Modifier = Modifier, icon: Icon? = null, on: Boolean = false, cue: Cue? = Cue.TOGGLE) {
    val ui = LocalUi.current; val lit = flow(on)
    Press(onClick, modifier.height(48.dp), text, cue = cue, frame = 17.dp) { press ->
        Box(Modifier.matchParentSize().drawBehind { plate(ui, lit.value.coerceIn(0f, 1f), press.value) })
        Row(Modifier.padding(horizontal = 18.dp).graphicsLayer { translationY = 3.dp.toPx() * press.value.coerceIn(0f, 1f) - 1.dp.toPx() }, verticalAlignment = Alignment.CenterVertically) {
            if (icon != null) { Glyph(icon, size = 20.dp) { it.onPlate(lit.value.coerceIn(0f, 1f)) }; Spacer(Modifier.width(10.dp)) }
            Words(text, Modifier.clearAndSetSemantics { }, 15.sp, TextAlign.Center, fit = true) { it.onPlate(lit.value.coerceIn(0f, 1f)) }
        }
    }
}

/** An icon with a round light behind it while it is touched; 48 dp to touch. */
@Composable
fun IconButton(icon: Icon, label: String, onClick: () -> Unit, modifier: Modifier = Modifier, cue: Cue? = Cue.TOGGLE, size: Dp = 24.dp) {
    val ui = LocalUi.current
    Press(onClick, modifier.size(48.dp), label, cue = cue, frame = 24.dp) { press -> Box(Modifier.matchParentSize().drawBehind { val p = press.value.coerceIn(0f, 1f); if (p > 0.01f) drawCircle(ui.accent.copy(alpha = 0.65f * p)) }); Glyph(icon, size = size) }
}

@Composable
fun Toggle(on: Boolean, onChange: (Boolean) -> Unit, label: String, modifier: Modifier = Modifier) {
    val ui = LocalUi.current; val x = flow(on)
    Press({ onChange(!on) }, modifier.size(64.dp, 48.dp).semantics { toggleableState = if (on) ToggleableState.On else ToggleableState.Off }, label, Role.Switch) { press ->
        Box(Modifier.size(58.dp, 32.dp).drawBehind {
            val v = x.value.coerceIn(0f, 1f); val r = size.height / 2f
            drawRoundRect(lerp(lerp(ui.panel, ui.ink, 0.10f), ui.accent, v), cornerRadius = CornerRadius(r)); drawRoundRect(ui.ink.copy(alpha = 0.55f), cornerRadius = CornerRadius(r), style = Stroke(1.5.dp.toPx()))
            // The knob is large when it is on: not only the colour tells.
            val k = r * (0.52f + 0.26f * v + 0.10f * press.value.coerceIn(0f, 1f)); drawCircle(ui.onPlate(v), k, Offset(r + (size.width - 2 * r) * x.value, r))
        })
    }
}

/** A value from 0 to 1, with clicks on the way. */
@Composable
fun Slide(value: Float, onChange: (Float) -> Unit, label: String, modifier: Modifier = Modifier, notches: Int = 10, onDone: () -> Unit = {}) {
    val ui = LocalUi.current; val change by rememberUpdatedState(onChange); val done by rememberUpdatedState(onDone)
    val shown = remember { Animatable(value) }; var held by remember { mutableStateOf(false) }; val press = flow(held); var notch by remember { mutableIntStateOf((value * notches).roundToInt()) }
    LaunchedEffect(value) { if (held || ui.still) shown.snapTo(value) else shown.animateTo(value, spring(0.8f, 500f)) }
    Box(modifier.height(48.dp).fillMaxWidth()
        .semantics { contentDescription = label; progressBarRangeInfo = ProgressBarRangeInfo(value, 0f..1f, notches - 1); setProgress { change(it.coerceIn(0f, 1f)); done(); true } }
        .pointerInput(Unit) {
            val r = 15.dp.toPx(); fun at(x: Float) = ((x - r) / (size.width - 2 * r)).coerceIn(0f, 1f)
            awaitEachGesture {
                val d = awaitFirstDown(); fun go(x: Float) { val k = (at(x) * notches).roundToInt(); if (k != notch) { notch = k; change(k / notches.toFloat()); Feedback.cue(Cue.TOGGLE, intensity = 0.5f) } }
                val s = awaitHorizontalTouchSlopOrCancellation(d.id) { c, _ -> c.consume() }
                if (s != null) { held = true; go(s.position.x); horizontalDrag(s.id) { it.consume(); go(it.position.x) }; held = false; done() }
                else if (currentEvent.changes.all { !it.pressed && !it.isConsumed && (it.position - d.position).getDistance() < viewConfiguration.touchSlop }) { go(d.position.x); done() }
            }
        }
        .drawBehind {
            val r = 15.dp.toPx(); val h = 12.dp.toPx(); val v = shown.value.coerceIn(0f, 1f); val x = r + (size.width - 2 * r) * v; val y = size.height / 2f; val c = CornerRadius(h / 2f)
            drawRoundRect(lerp(ui.panel, ui.ink, 0.20f), Offset(r - h / 2f, y - h / 2f), Size(size.width - 2 * r + h, h), c); drawRoundRect(ui.accent, Offset(r - h / 2f, y - h / 2f), Size(x - r + h, h), c)
            drawCircle(lerp(ui.accent, Color.Black, 0.42f), r, Offset(x, y + 2.dp.toPx())); drawCircle(ui.accent, r * (1f + 0.12f * press.value), Offset(x, y)); drawCircle(ui.onAccent, r * 0.42f, Offset(x, y))
        })
}

/** One of a few: a plate slides under the chosen one. */
@Composable
fun Pick(options: List<String>, chosen: Int, onPick: (Int) -> Unit, modifier: Modifier = Modifier) {
    val ui = LocalUi.current; val x = animateFloatAsState(chosen.toFloat(), if (ui.still) tween(90) else spring(0.72f, 460f), label = "pick")
    Box(modifier.height(48.dp).fillMaxWidth().drawBehind {
        val r = 17.dp.toPx() * (0.25f + 0.75f * ui.round); drawRoundRect(lerp(ui.panel, ui.base, 0.55f), cornerRadius = CornerRadius(r)); drawRoundRect(ui.edge, cornerRadius = CornerRadius(r), style = Stroke(1.dp.toPx()))
        val w = size.width / options.size; val g = 3.dp.toPx(); drawRoundRect(ui.accent, Offset(w * x.value + g, g), Size(w - 2 * g, size.height - 2 * g), CornerRadius(r - g))
    }) {
        Row(Modifier.matchParentSize()) { options.forEachIndexed { i, o ->
            Press({ if (i != chosen) onPick(i) }, Modifier.weight(1f).height(48.dp).semantics { selected = i == chosen }, o, Role.RadioButton) { press ->
                Box(Modifier.matchParentSize().padding(3.dp).drawBehind { val p = press.value.coerceIn(0f, 1f); if (p > 0.01f) drawRoundRect(ui.ink.copy(alpha = 0.22f * p), cornerRadius = CornerRadius(14.dp.toPx())) })
                Words(o, Modifier.padding(horizontal = 4.dp).clearAndSetSemantics { }, 14.sp, TextAlign.Center, fit = true) { it.onPlate((1f - kotlin.math.abs(x.value - i)).coerceIn(0f, 1f)) }
            }
        } }
    }
}

@Composable
fun Heading(text: String, icon: Icon) = Row(Modifier.fillMaxWidth().padding(top = 24.dp, bottom = 6.dp).semantics { heading() }, verticalAlignment = Alignment.CenterVertically) { Glyph(icon, size = 22.dp); Spacer(Modifier.width(12.dp)); Words(text, size = 18.sp, fit = true) }

/** What a setting is, what it does, and the control for it. */
@Composable
fun Item(title: String, hint: String? = null, onClick: (() -> Unit)? = null, control: @Composable (() -> Unit)? = null) {
    val ui = LocalUi.current
    val body: @Composable () -> Unit = {
        Row(Modifier.fillMaxWidth().defaultMinSize(minHeight = 52.dp).padding(vertical = 5.dp), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) { Words(title, size = 16.sp, lines = 3, plain = true); if (hint != null) Words(hint, Modifier.padding(top = 1.dp), 14.sp, lines = 4, plain = true) { it.dim } }
            if (control != null) { Spacer(Modifier.width(12.dp)); control() }
        }
    }
    if (onClick == null) body() else Press(onClick, Modifier.fillMaxWidth(), title) { p -> Box(Modifier.matchParentSize().drawBehind { val v = p.value.coerceIn(0f, 1f); if (v > 0.01f) drawRoundRect(ui.accent.copy(alpha = 0.40f * v), Offset(-8.dp.toPx(), 0f), Size(size.width + 16.dp.toPx(), size.height), CornerRadius(12.dp.toPx())) }); body() }
}
