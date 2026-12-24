package dev.calcform.calc.ui

import android.graphics.Typeface
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.tween
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.TextAutoSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Stable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Shadow
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontStyle
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.em
import androidx.compose.ui.unit.sp
import dev.calcform.calc.styles.Style

/**
 * The style on screen as the interface sees it. Colours are read while drawing, never while composing, so that all of it
 * changes from one style to the next without being composed again; only the lettering switches at once.
 */
@Stable
class Ui(first: Style) {
    var style by mutableStateOf(first); private set
    var base by mutableStateOf(Color(first.base)); private set
    var accent by mutableStateOf(Color(first.accent)); private set
    var ink by mutableStateOf(Color(first.ink)); private set
    var dim by mutableStateOf(Color(first.dim)); private set
    var panel by mutableStateOf(Color(first.panel)); private set
    var edge by mutableStateOf(Color(first.edge)); private set
    var onAccent by mutableStateOf(Color(first.onAccent)); private set
    var font by mutableStateOf(family(first)); private set
    /** 0 square .. 1 round. */
    var round by mutableFloatStateOf(first.round); private set
    /** Calm effects: nothing springs or bounces. */
    var still by mutableStateOf(false)
    private val t = Animatable(1f)

    suspend fun become(to: Style) {
        if (to === style) return
        val from = listOf(base, accent, ink, dim, panel, edge, onAccent); val r0 = round
        val goal = listOf(to.base, to.accent, to.ink, to.dim, to.panel, to.edge, to.onAccent).map { Color(it) }
        style = to; font = family(to)
        t.snapTo(0f)
        t.animateTo(1f, tween(if (still) 120 else 480)) {
            fun at(i: Int) = lerp(from[i], goal[i], value)
            base = at(0); accent = at(1); ink = at(2); dim = at(3); panel = at(4); edge = at(5); onAccent = at(6); round = r0 + (to.round - r0) * value
        }
    }

    companion object {
        private val families = HashMap<String, FontFamily>()
        fun family(s: Style): FontFamily = families.getOrPut("${s.font.family}/${s.font.weight}") { FontFamily(Typeface.create(Typeface.create(s.font.family, Typeface.NORMAL), s.font.weight, false)) }
    }
}

val LocalUi = staticCompositionLocalOf<Ui> { error("no Ui") }

/** Words in the style's lettering, or in plain letters where there is something to read. [color] is read while drawing. */
@Composable
fun Words(
    text: String, modifier: Modifier = Modifier, size: TextUnit = 15.sp, align: TextAlign = TextAlign.Start, lines: Int = 1, plain: Boolean = false, fit: Boolean = false, halo: Boolean = false,
    color: (Ui) -> Color = { it.ink },
) {
    val ui = LocalUi.current; val f = ui.style.font
    BasicText(
        if (f.caps && !plain) text.uppercase() else text, modifier,
        style = TextStyle(
            fontFamily = if (plain) FontFamily.SansSerif else ui.font, fontStyle = if (f.italic && !plain) FontStyle.Italic else FontStyle.Normal, fontSize = size, letterSpacing = if (plain) 0.em else f.tracking.em,
            textAlign = align, lineHeight = size * 1.3f, shadow = if (halo) Shadow(ui.base.copy(alpha = 0.9f), blurRadius = 10f) else null,
        ),
        color = { color(ui) }, maxLines = lines, overflow = TextOverflow.Ellipsis,
        autoSize = if (fit) TextAutoSize.StepBased(minFontSize = size * 0.6f, maxFontSize = size, stepSize = 0.5.sp) else null,
    )
}
