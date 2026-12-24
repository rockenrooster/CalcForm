package dev.calcform.calc.ui

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.draggable
import androidx.compose.foundation.gestures.rememberDraggableState
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.nestedscroll.NestedScrollConnection
import androidx.compose.ui.input.nestedscroll.NestedScrollSource
import androidx.compose.ui.input.nestedscroll.nestedScroll
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.onSizeChanged
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.dismiss
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.Velocity
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.calcform.calc.R
import kotlinx.coroutines.launch

/** Rises from below, or comes in from the right in a wide window, and can be pulled away again. [share]: of a tall window's height, of a wide one's width. */
@Composable
internal fun BoxScope.Sheet(stage: Stage, which: Panel, share: Float, content: @Composable ColumnScope.() -> Unit) {
    val ui = LocalUi.current; val l = stage.layout ?: return; val wide = l.w > l.h; val open = stage.panel == which; val density = LocalDensity.current
    /** 0 = in place, 1 = gone. */
    val y = remember { Animatable(1f) }; val there by remember { derivedStateOf { y.value < 0.999f } }
    LaunchedEffect(open) { if (ui.still) y.animateTo(if (open) 0f else 1f, tween(140)) else y.animateTo(if (open) 0f else 1f, if (open) spring(0.82f, 340f) else spring(1f, 520f)) }
    if (!open && !there) return
    val scope = rememberCoroutineScope(); var px by remember { mutableFloatStateOf(1f) }
    fun by(d: Float) { scope.launch { y.snapTo((y.value + d / px).coerceIn(-0.02f, 1f)) } }
    fun settle(v: Float) { if (y.value > 0.25f && v > -200f || v > 1500f) stage.close() else scope.launch { y.animateTo(0f, spring(0.8f, 400f), v / px) } }
    // A list that has reached its top hands the rest of the pull to the sheet.
    val nested = remember(wide) {
        object : NestedScrollConnection {
            override fun onPreScroll(available: Offset, source: NestedScrollSource): Offset { if (!wide && y.value > 0.001f && available.y < 0f) { by(available.y); return Offset(0f, available.y) }; return Offset.Zero }
            override fun onPostScroll(consumed: Offset, available: Offset, source: NestedScrollSource): Offset { if (!wide && available.y > 0f && source == NestedScrollSource.UserInput) { by(available.y); return Offset(0f, available.y) }; return Offset.Zero }
            override suspend fun onPreFling(available: Velocity): Velocity { if (!wide && y.value > 0.001f) { settle(available.y); return available }; return Velocity.Zero }
        }
    }
    // Beside the sheet is the way out.
    if (open) Box(Modifier.fillMaxSize().pointerInput(Unit) { detectTapGestures { stage.close() } })
    val w = with(density) { l.w.toDp() }; val h = with(density) { l.h.toDp() }
    Column(
        Modifier.align(if (wide) Alignment.CenterEnd else Alignment.BottomCenter).then(if (wide) Modifier.width(w * share).fillMaxHeight() else Modifier.fillMaxWidth().height(h * share))
            .onSizeChanged { px = (if (wide) it.width else it.height).toFloat().coerceAtLeast(1f) }
            .graphicsLayer { if (wide) translationX = y.value * size.width * 1.05f else translationY = y.value * size.height * 1.05f }
            .drawBehind {
                // Its far corners are out of sight.
                val r = CornerRadius(26.dp.toPx() * (0.2f + 0.8f * ui.round)); val e = 40.dp.toPx(); val s = if (wide) Size(size.width + e, size.height + 2 * e) else Size(size.width, size.height + e); val at = if (wide) Offset(0f, -e) else Offset.Zero
                drawRoundRect(ui.panel.copy(alpha = 1f), at, s, r); drawRoundRect(ui.edge, at, s, r, style = Stroke(1.5.dp.toPx()))
            }
            .pointerInput(Unit) { detectTapGestures { } }.nestedScroll(nested).semantics { dismiss { stage.close(); true } }
            .padding(top = with(density) { if (wide) stage.cut.top.toDp() else 0.dp }, end = with(density) { if (wide) stage.cut.right.toDp() else 0.dp }),
    ) {
        if (!wide) Box(Modifier.fillMaxWidth().height(24.dp).draggable(rememberDraggableState { by(it) }, Orientation.Vertical, onDragStopped = { settle(it) }), Alignment.Center) { Box(Modifier.size(48.dp, 5.dp).drawBehind { drawRoundRect(ui.dim.copy(alpha = 0.7f), cornerRadius = CornerRadius(size.height)) }) }
        content()
    }
}

/** The line at the top of a sheet: what it is, and the way out. */
@Composable
internal fun Title(text: String, stage: Stage) = Row(Modifier.fillMaxWidth().height(54.dp).padding(start = 22.dp, end = 10.dp), verticalAlignment = Alignment.CenterVertically) {
    Words(text, Modifier.weight(1f).semantics { heading() }, 23.sp, fit = true); IconButton(Icon.CLOSE, stringResource(R.string.close), { stage.close() }, cue = null)
}
