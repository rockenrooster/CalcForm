package dev.calcform.calc.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.size
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.StrokeJoin
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Fill
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

/** Drawn, not stored, on a grid of 24 x 24. */
enum class Icon { STYLES, GEAR, CLOSE, GET, RIGHT, SOUND, VIBRATE, CALM, DIGITS, PICTURE, AWAKE, HEART, CHECK, GROW, SHRINK }

@Composable
fun Glyph(i: Icon, modifier: Modifier = Modifier, size: Dp = 22.dp, color: (Ui) -> Color = { it.ink }) { val ui = LocalUi.current; Canvas(modifier.size(size)) { icon(i, color(ui)) } }

private fun DrawScope.icon(i: Icon, c: Color) {
    val u = size.minDimension / 24f; val pen = Stroke(2.3f * u, cap = StrokeCap.Round, join = StrokeJoin.Round)
    fun at(x: Float, y: Float) = Offset(x * u, y * u)
    fun line(vararg p: Float, closed: Boolean = false, fill: Boolean = false) {
        val q = Path(); for (k in p.indices step 2) { val a = at(p[k], p[k + 1]); if (k == 0) q.moveTo(a.x, a.y) else q.lineTo(a.x, a.y) }; if (closed) q.close()
        if (fill) drawPath(q, c, style = Fill); drawPath(q, c, style = pen)
    }
    fun arc(x: Float, y: Float, r: Float, from: Float, sweep: Float) = drawArc(c, from, sweep, false, at(x - r, y - r), Size(2 * r * u, 2 * r * u), style = pen)
    fun box(x: Float, y: Float, w: Float, h: Float, r: Float, fill: Boolean) = drawRoundRect(c, at(x, y), Size(w * u, h * u), CornerRadius(r * u), style = if (fill) Fill else pen)
    when (i) {
        // Four pictures, one of them chosen.
        Icon.STYLES -> { box(3f, 3f, 8f, 8f, 2.4f, true); box(14.2f, 4.2f, 5.6f, 5.6f, 1.6f, false); box(4.2f, 14.2f, 5.6f, 5.6f, 1.6f, false); box(14.2f, 14.2f, 5.6f, 5.6f, 1.6f, false) }
        Icon.GEAR -> { val q = Path(); val n = 8; for (k in 0 until n * 4) { val a = (k + 0.5f) / (n * 4) * 2 * PI.toFloat(); val r = if (k % 4 < 2) 9.6f else 7.2f; val p = at(12f + r * cos(a), 12f + r * sin(a)); if (k == 0) q.moveTo(p.x, p.y) else q.lineTo(p.x, p.y) }; q.close(); drawPath(q, c, style = pen); drawCircle(c, 3f * u, at(12f, 12f), style = pen) }
        Icon.CLOSE -> { line(6f, 6f, 18f, 18f); line(18f, 6f, 6f, 18f) }
        Icon.GET -> { line(12f, 4f, 12f, 14.5f); line(7f, 10f, 12f, 15f, 17f, 10f); line(5f, 20f, 19f, 20f) }
        Icon.RIGHT -> line(9f, 5f, 16f, 12f, 9f, 19f)
        Icon.SOUND -> { line(4f, 9.5f, 7.5f, 9.5f, 12f, 5.5f, 12f, 18.5f, 7.5f, 14.5f, 4f, 14.5f, closed = true, fill = true); arc(12.5f, 12f, 4f, -45f, 90f); arc(12.5f, 12f, 8f, -45f, 90f) }
        Icon.VIBRATE -> { box(8f, 4f, 8f, 16f, 2f, false); line(4.6f, 9f, 3.4f, 12f, 4.6f, 15f); line(19.4f, 9f, 20.6f, 12f, 19.4f, 15f) }
        // A leaf.
        Icon.CALM -> { val q = Path().apply { val s = at(5f, 19f); moveTo(s.x, s.y); val a = at(3f, 8f); val b = at(12f, 3.5f); val e = at(20f, 4f); cubicTo(a.x, a.y, b.x, b.y, e.x, e.y); val f = at(20.5f, 12f); val g = at(16f, 21f); cubicTo(f.x, f.y, g.x, g.y, s.x, s.y) }; drawPath(q, c, style = pen); line(5f, 19f, 14f, 10f) }
        Icon.DIGITS -> { box(3.2f, 7f, 17.6f, 10f, 2.4f, false); drawCircle(c, 1.5f * u, at(8f, 12f)); drawCircle(c, 1.5f * u, at(12f, 12f)); drawCircle(c, 1.5f * u, at(16f, 12f)) }
        Icon.PICTURE -> { box(3.2f, 5f, 17.6f, 14f, 2.4f, false); drawCircle(c, 1.7f * u, at(8.5f, 10f)); line(5f, 17f, 11f, 12.5f, 13.5f, 14.5f, 16.5f, 11.5f, 19.5f, 15f) }
        Icon.AWAKE -> { drawCircle(c, 4.2f * u, at(12f, 12f), style = pen); for (k in 0 until 8) { val a = k * PI.toFloat() / 4; line(12f + 7.6f * cos(a), 12f + 7.6f * sin(a), 12f + 9.6f * cos(a), 12f + 9.6f * sin(a)) } }
        Icon.HEART -> { val q = Path().apply { val s = at(12f, 19.6f); moveTo(s.x, s.y); fun k(x1: Float, y1: Float, x2: Float, y2: Float, x3: Float, y3: Float) { val a = at(x1, y1); val b = at(x2, y2); val e = at(x3, y3); cubicTo(a.x, a.y, b.x, b.y, e.x, e.y) }; k(2.4f, 13.2f, 2.8f, 5.4f, 7.7f, 4.9f); k(9.7f, 4.7f, 11.2f, 5.8f, 12f, 7.4f); k(12.8f, 5.8f, 14.3f, 4.7f, 16.3f, 4.9f); k(21.2f, 5.4f, 21.6f, 13.2f, 12f, 19.6f); close() }; drawPath(q, c, style = pen) }
        Icon.CHECK -> line(5f, 12.5f, 10f, 17.5f, 19f, 7f)
        Icon.GROW -> { line(14f, 4f, 20f, 4f, 20f, 10f); line(20f, 4f, 13.5f, 10.5f); line(10f, 20f, 4f, 20f, 4f, 14f); line(4f, 20f, 10.5f, 13.5f) }
        Icon.SHRINK -> { line(20f, 10f, 14f, 10f, 14f, 4f); line(14f, 10f, 20f, 4f); line(4f, 14f, 10f, 14f, 10f, 20f); line(10f, 14f, 4f, 20f) }
    }
}
