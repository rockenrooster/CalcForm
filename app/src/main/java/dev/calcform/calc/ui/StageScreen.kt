package dev.calcform.calc.ui

import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.Orientation
import androidx.compose.foundation.gestures.rememberScrollableState
import androidx.compose.foundation.gestures.scrollable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.text.BasicText
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.sp
import dev.calcform.calc.core.Box as Area
import dev.calcform.calc.core.Desk
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.core.Words
import dev.calcform.calc.math.Key
import dev.calcform.calc.styles.Styles
import kotlin.math.roundToInt

/** Puts something where the layout says, px. */
@Composable
internal fun Modifier.at(b: Area): Modifier = with(LocalDensity.current) { this@at.offset { IntOffset(b.left.roundToInt(), b.top.roundToInt()) }.size(b.w.toDp(), b.h.toDp()) }

/** Everything over the calculator: the bar, what TalkBack reads, the scrolling of long numbers, the sheets. */
@Composable
fun StageScreen(stage: Stage, plain: Boolean) {
    val l = stage.layout ?: return
    val settings by SettingsStore.state.collectAsState()
    Box(Modifier.fillMaxSize()) {
        if (plain) PlainCalculator(stage, l)
        val scroll = rememberScrollableState { d ->
            val was = stage.scene.scroll; val now = (was - d).coerceIn(0.0, stage.scene.scrollMost); stage.scene.scroll = now; (was - now).toFloat()
        }
        val answer by Desk.answer.collectAsState()
        Box(Modifier.at(l.number).scrollable(scroll, Orientation.Vertical).semantics {
            contentDescription = answer?.let { Words.spoken(it.sheet.shown, it.name) } ?: ""
            liveRegion = LiveRegionMode.Polite
        })
        for (k in Key.entries) Box(Modifier.at(l.cells[k.ordinal]).semantics { contentDescription = k.say; role = Role.Button; onClick { stage.fingers.tap(k); true } })
        val style = Styles.of(Styles.sure(settings.style))
        Box(Modifier.at(l.bar), Alignment.CenterStart) {
            BasicText(style.name, Modifier.clickable(remember { MutableInteractionSource() }, null) {
                val all = Styles.all; val next = all[(all.indexOf(style.id) + 1) % all.size]; SettingsStore.update { it.copy(style = next) }
            }, style = TextStyle(color = Color(style.ink), fontSize = 15.sp))
        }
    }
}
