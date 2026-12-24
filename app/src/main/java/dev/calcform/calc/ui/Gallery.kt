package dev.calcform.calc.ui

import android.content.Context
import android.graphics.BitmapFactory
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.grid.rememberLazyGridState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.RoundRect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.FilterQuality
import androidx.compose.ui.graphics.ImageBitmap
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipPath
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.IntSize
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import dev.calcform.calc.R
import dev.calcform.calc.core.SettingsStore
import dev.calcform.calc.core.StyleId
import dev.calcform.calc.styles.Styles
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** Pictures of the styles, taken from the app itself (scripts/thumbs.py). */
private object Pictures {
    private val kept = HashMap<StyleId, ImageBitmap>()
    fun cached(id: StyleId): ImageBitmap? = synchronized(kept) { kept[id] }
    suspend fun load(context: Context, id: StyleId): ImageBitmap? = cached(id) ?: withContext(Dispatchers.IO) {
        try { context.assets.open("thumbs/${id.name.lowercase()}.webp").use { BitmapFactory.decodeStream(it) }?.asImageBitmap()?.also { synchronized(kept) { kept[id] = it } } } catch (_: java.io.IOException) { null }
    }
}

/** All styles. A touch puts the calculator into the new one and gets out of the way. */
@Composable
internal fun ColumnScope.Gallery(stage: Stage) {
    val s by SettingsStore.state.collectAsState(); val now = Styles.sure(s.style); val all = Styles.all; val grid = rememberLazyGridState()
    Title(stringResource(R.string.styles), stage)
    LaunchedEffect(Unit) { val i = all.indexOf(now); val n = grid.layoutInfo.maxSpan.coerceAtLeast(1); if (i >= n) grid.scrollToItem((i / n - 1) * n) }
    LazyVerticalGrid(GridCells.Adaptive(102.dp), Modifier.weight(1f), grid, PaddingValues(start = 18.dp, end = 18.dp, top = 6.dp, bottom = 26.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalArrangement = Arrangement.spacedBy(14.dp)) {
        items(all, key = { it }) { Card(it, it == now) { if (it != now) SettingsStore.update { x -> x.copy(style = it) }; stage.close(quiet = it != now) } }
    }
}

@Composable
private fun Card(id: StyleId, chosen: Boolean, onClick: () -> Unit) {
    val ui = LocalUi.current; val context = LocalContext.current; val style = Styles.of(id); val lit = flow(chosen)
    val picture by produceState(Pictures.cached(id), id) { if (value == null) value = Pictures.load(context, id) }
    Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
        Press(onClick, Modifier.fillMaxWidth().aspectRatio(0.78f).semantics { selected = chosen }, "${style.name}. ${style.tagline}", Role.RadioButton, cue = null, frame = 16.dp) { press ->
            Box(Modifier.matchParentSize().drawBehind {
                val a = lit.value.coerceIn(0f, 1f); val p = press.value.coerceIn(0f, 1f); val r = CornerRadius(16.dp.toPx() * (0.3f + 0.7f * ui.round)); val b = picture
                clipPath(Path().apply { addRoundRect(RoundRect(0f, 0f, size.width, size.height, r)) }) {
                    if (b != null) {
                        // The picture leans in a little when it is touched.
                        val k = maxOf(size.width / b.width, size.height / b.height) * (1f + 0.05f * p); val w = (b.width * k).toInt(); val h = (b.height * k).toInt()
                        drawImage(b, dstOffset = IntOffset(((size.width - w) / 2f).toInt(), ((size.height - h) / 2f).toInt()), dstSize = IntSize(w, h), filterQuality = FilterQuality.Medium)
                    } else { drawRect(Color(style.base)); drawCircle(Color(style.accent), size.width * 0.22f) }
                    if (p > 0.01f) drawRect(Color.White.copy(alpha = 0.22f * p))
                }
                val w = (1.5f + 3f * maxOf(a, p)) * density; drawRoundRect(lerp(lerp(ui.edge, ui.ink, p), ui.accent, a), Offset(w / 2, w / 2), Size(size.width - w, size.height - w), r, style = Stroke(w))
            })
            // Not only the colour tells which one it is.
            if (chosen) Box(Modifier.align(Alignment.TopEnd).padding(8.dp).drawBehind { drawCircle(ui.accent); drawCircle(ui.onAccent, style = Stroke(1.5.dp.toPx())) }.padding(6.dp)) { Glyph(Icon.CHECK, size = 16.dp) { it.onAccent } }
        }
        Words(style.name, Modifier.fillMaxWidth().padding(top = 5.dp).clearAndSetSemantics { }, 14.sp, TextAlign.Center, plain = true, fit = true)
    }
}
