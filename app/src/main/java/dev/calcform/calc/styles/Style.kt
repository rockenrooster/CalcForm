package dev.calcform.calc.styles

import android.content.Context
import dev.calcform.calc.core.StyleId
import dev.calcform.calc.engine.Section
import dev.calcform.calc.engine.Sections

/** The system font for a style's words. */
class LabelFont(val family: String, val weight: Int, val tracking: Float, val caps: Boolean, val italic: Boolean)

/**
 * What the interface needs to know about a style: the `//@style` line at the top of its shader file. Colours are ARGB.
 * Everything else in that file is for the engine.
 */
class Style internal constructor(val id: StyleId, s: Section?) {
    private val a: Map<String, String> = s?.args ?: emptyMap()
    private fun color(key: String, or: Long): Long {
        val h = a[key]?.removePrefix("#") ?: return or
        val v = h.toLongOrNull(16) ?: return or
        return if (h.length <= 6) v or 0xFF000000L else v
    }
    private fun mix(x: Long, y: Long, t: Float): Long { var r = 0L; for (sh in intArrayOf(0, 8, 16, 24)) { val p = (x shr sh) and 255; val q = (y shr sh) and 255; r = r or ((p + ((q - p) * t).toLong()) and 255 shl sh) }; return r }

    val name: String = a["name"]?.ifEmpty { null } ?: id.name.lowercase().split('_').joinToString(" ") { it.replaceFirstChar(Char::uppercase) }
    val tagline: String = a["tagline"] ?: ""
    /** The ground: darkest for dark styles, lightest for light ones. */
    val base: Long = color("base", 0xFF101018)
    val accent: Long = color("accent", 0xFF8090FF)
    /** Words over the scene and in the sheets. */
    val ink: Long = color("ink", 0xFFFFFFFF)
    val light: Boolean = a["light"] == "1"
    /** Panels of the gallery and settings. */
    val panel: Long = color("panel", mix(base, ink, 0.06f))
    val edge: Long = color("edge", (ink and 0xFFFFFFL) or 0x33000000L)
    /** Secondary words. */
    val dim: Long = color("dim", mix(base, ink, 0.72f))
    /** Words on the accent colour. */
    val onAccent: Long = color("onaccent", if (light) 0xFFFFFFFF else 0xFF101010)
    /** What lifts words off the scene; strength in the alpha byte. */
    val halo: Long = color("halo", (base and 0xFFFFFFL) or 0xCC000000L)
    val font = LabelFont(a["font"] ?: "sans-serif-medium", a["weight"]?.toIntOrNull() ?: 500, a["tracking"]?.toFloatOrNull() ?: 0.02f, a["caps"] == "1", a["italic"] == "1")
    /** 1 round, 0 square: corners of buttons and cards in the sheets. */
    val round: Float = a["round"]?.toFloatOrNull() ?: 1f
}

/** The styles that are in this app, in gallery order. */
object Styles {
    private lateinit var app: Context
    private val known = arrayOfNulls<Style>(StyleId.entries.size)

    /** Those with a shader file. */
    val all: List<StyleId> get() = there ?: find().also { there = it }
    @Volatile private var there: List<StyleId>? = null
    private fun find(): List<StyleId> { val names = (app.assets.list("shaders/styles") ?: emptyArray()).toSet() + dev.calcform.calc.engine.Sources(app).pushed("shaders/styles"); return StyleId.entries.filter { it.file.substringAfterLast('/') in names } }

    fun init(context: Context) { app = context.applicationContext }

    @Synchronized fun of(id: StyleId): Style = known[id.ordinal] ?: read(id).also { known[id.ordinal] = it }

    /** Development: the file has changed. */
    @Synchronized fun forget() { known.fill(null); there = null }

    private fun read(id: StyleId): Style {
        val text = try { dev.calcform.calc.engine.Sources(app).text(id.file) } catch (_: java.io.IOException) { "" }
        return Style(id, Sections.first(text, "style"))
    }

    /** A style that can be shown for certain. */
    fun sure(id: StyleId): StyleId = if (id in all) id else all.firstOrNull() ?: id
}
