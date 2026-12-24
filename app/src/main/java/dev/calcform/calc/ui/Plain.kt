package dev.calcform.calc.ui

import android.graphics.Paint
import android.graphics.Typeface
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateMapOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.drawIntoCanvas
import androidx.compose.ui.graphics.nativeCanvas
import dev.calcform.calc.core.Desk
import dev.calcform.calc.core.Layout
import dev.calcform.calc.core.SceneEvent
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.core.Words
import dev.calcform.calc.math.Key
import dev.calcform.calc.styles.Styles
import kotlin.math.min

/** The calculator without a graphics engine: the colours of the style, everything it can work out, none of its tricks. */
@Composable
fun PlainCalculator(stage: Stage, l: Layout) {
    val settings by SettingsStore.state.collectAsState()
    val answer by Desk.answer.collectAsState()
    val s = Styles.of(Styles.sure(settings.style))
    val down = remember { mutableStateMapOf<Key, Boolean>() }
    val paint = remember { Paint(Paint.ANTI_ALIAS_FLAG) }
    // The engine is not there to empty the queue: which keys are down is all that matters here.
    LaunchedEffect(stage) { while (true) withFrameNanos { while (true) when (val e = stage.scene.events.poll() ?: break) { is SceneEvent.Down -> down[e.key] = true; is SceneEvent.Up -> down.remove(e.key); else -> {} } } }
    Canvas(Modifier.fillMaxSize()) {
        drawRect(Color(s.base))
        val gap = 4f * l.px
        for (k in Key.entries) {
            val c = l.cells[k.ordinal]; if (c.w <= 0f) continue
            val fill = when { k == Key.EQUALS -> Color(s.accent); k.isDigit || k == Key.DOT || k == Key.SIGN -> Color(s.ink).copy(alpha = 0.12f); else -> Color(s.ink).copy(alpha = 0.22f) }
            drawRoundRect(if (down[k] == true) Color(s.ink).copy(alpha = 0.45f) else fill, Offset(c.left + gap, c.top + gap), Size(c.w - 2 * gap, c.h - 2 * gap), CornerRadius(c.h * 0.22f))
        }
        drawIntoCanvas { canvas ->
            val n = canvas.nativeCanvas
            paint.typeface = Typeface.create(Typeface.create("sans-serif-medium", Typeface.NORMAL), 600, false)
            paint.textAlign = Paint.Align.CENTER
            for (k in Key.entries) {
                val c = l.cells[k.ordinal]; if (c.w <= 0f) continue; paint.textSize = c.h * 0.44f; paint.color = (if (k == Key.EQUALS) s.onAccent else s.ink).toInt()
                val t = when (k) { Key.DOT -> "."; Key.SIGN -> "±"; Key.PERCENT -> "%"; Key.SQUARE -> "x²"; Key.EQUALS -> "="; Key.CLEAR -> "AC"; Key.BACK -> "⌫"; else -> if (k.isDigit) k.ordinal.toString() else Words.sign(k) }
                n.drawText(t, c.cx, c.cy - (paint.ascent() + paint.descent()) / 2, paint)
            }
            val a = answer ?: return@drawIntoCanvas
            paint.textAlign = Paint.Align.RIGHT; paint.color = s.ink.toInt()
            // One line; what is too long for it keeps its beginning and end. The digits are all there, only not all shown.
            val text = Words.brief(a.sheet.shown, 24)
            paint.textSize = min(96f * l.px, l.number.h * 0.7f); paint.textSize = min(paint.textSize, paint.textSize * l.number.w / paint.measureText(text))
            n.drawText(text, l.number.right, l.number.cy - (paint.ascent() + paint.descent()) / 2, paint)
            paint.color = s.dim.toInt(); paint.textSize = min(18f * l.px, l.line.h * 0.7f)
            n.drawText(Words.step(a.sheet), l.line.right, l.line.cy - (paint.ascent() + paint.descent()) / 2, paint)
            n.drawText(a.name, l.note.right, l.note.cy, paint)
        }
    }
}
