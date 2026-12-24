package dev.calcform.calc.engine

import dev.calcform.calc.core.Quality
import dev.calcform.calc.core.StyleId

/** The numbers behind a `//@` line. */
internal open class Spec(s: Section?) {
    protected val a: Map<String, String> = s?.args ?: emptyMap()
    protected fun f(k: String, or: Float) = a[k]?.toFloatOrNull() ?: or
    /** #RRGGBB or #AARRGGBB. */
    protected fun colour(k: String): Long? = a[k]?.removePrefix("#")?.let { h -> h.toLongOrNull(16)?.let { if (h.length <= 6) it or 0xFF000000L else it } }
    protected fun glyphs(set: String, pen: Float, prefix: String = ""): GlyphSpec {
        val p = f("${prefix}pen", pen)
        return GlyphSpec(a["${prefix}set"] ?: set, p, f("${prefix}thin", p), f("${prefix}nib", 0f), f("${prefix}condense", 1f), f("${prefix}taper", 0f),
            when (a["${prefix}ends"]) { "flat" -> 1; "square" -> 2; else -> 0 }, a["${prefix}stroke"] == "1")
    }
}

/** How the number is set and how it moves, from `//@type`. */
internal class TypeSpec(s: Section?) : Spec(s) {
    val glyphs = glyphs("geo", 0.14f)
    /** Figures too small for their material: from another set if this one gets hard to read (small=geo), never with a hair-thin pen. */
    val little: GlyphSpec get() { val p = maxOf(glyphs.pen, 0.145f); return glyphs.copy(set = a["small"] ?: glyphs.set, stroke = false, pen = p, thin = maxOf(glyphs.thin, p * 0.72f), ends = if ("small" in a) 0 else glyphs.ends) }
    /** Space between figures, and in front of every group of three once there are several rows, in caps. */
    val track = f("track", 0.09f)
    val gap = f("gap", 0.34f)
    /** Height of a row in caps. */
    val lead = f("lead", 1.46f)
    /** Leaning, as x per y. */
    val slant = f("slant", 0f)
    /** One of lib/change.glsl, and the seconds it takes. */
    val change = a["change"] ?: "roll"
    val seconds = f("seconds", 0.30f)
    /** How hard a result slams in. */
    val slam = f("slam", 1f)
    /** One of lib/leave.glsl, or "own"; the seconds until the last figure has gone. */
    val leave = a["leave"] ?: "pop"
    val leaving = f("leaving", 1.1f)
    /** Columns and rows of pieces a leaving figure is cut into, and how crooked the cuts are. */
    val pieces: IntArray? = a["pieces"]?.split('x')?.map { it.toInt() }?.toIntArray()?.takeIf { it.size == 2 }
    val jag = f("jag", 1f)
    /** Colours of figures too small for their material (ARGB, null = the style's words and what lifts those off the scene). */
    val tiny: Long? = colour("tiny")
    val rim: Long? = colour("rim")
}

/** The keys, from `//@pad`. Lengths in dp. */
internal class PadSpec(s: Section?) : Spec(s) {
    val shape = a["shape"] ?: "round"
    /** Corner radius as a share of half the height. */
    val radius = f("radius", 0.4f)
    /** Between two keys, and how far around a key its material may paint. */
    val gap = f("gap", 8f)
    val margin = f("margin", 4f)
    /** Pressed, a key goes down so far and becomes so much wider and flatter; let go, it springs back. */
    val sink = f("sink", 3f)
    val wide = f("wide", 0f)
    val flat = f("flat", 0f)
    val spring = f("spring", 32f)
    val damping = f("damping", 0.45f)
    /** Height of the signs as a share of the key's. */
    val label = f("label", 0.40f)
    /** How much the shock of = pushes the keys. */
    val hop = f("hop", 1f)
    /** How much of the light that runs with it they catch. */
    val lit = f("lit", 0.5f)
    val shadow = f("shadow", 0.45f)
    val blur = f("blur", 9f)
    val drop = f("drop", 5f)
    val glyphs = glyphs(a["set"] ?: "geo", 0.15f)
    fun with(t: TypeSpec): GlyphSpec = if ("set" in a || "pen" in a) glyphs else t.glyphs.copy(stroke = false, taper = 0f)
}

/** The picture's finish, from `//@post`. */
internal class PostSpec(s: Section?) : Spec(s) {
    val exposure = f("exposure", 1f)
    val bloom = f("bloom", 0.5f)
    val threshold = f("threshold", 1f)
    val knee = f("knee", 0.5f)
    /** 0 tight .. 1 wide. */
    val radius = f("radius", 0.6f)
    val vignette = f("vignette", 0.25f)
    val grain = f("grain", 0.015f)
    val saturation = f("saturation", 1f)
    val contrast = f("contrast", 0f)
    /** Printed colours: what is 1.0 is white, bright things are not rolled off. */
    private val flat = f("flat", 0f)
    /** What lib/final.glsl is told of all this before it is compiled. */
    val defines = (if (flat > 0.5f) "#define FLAT 1\n" else "") + (if (saturation != 1f) "#define SATURATION 1\n" else "") + (if (contrast != 0f) "#define CONTRAST 1\n" else "") +
        /* The light of the shock rings changes its colour on the way. */ (if (f("hue", 0f) > 0.5f) "#define HUE 1\n" else "")
    /** How much a strong = shakes the picture (dp) and its shock rings bend it. */
    val shake = f("shake", 5f)
    val bend = f("bend", 0.02f)
    /** Light that runs with the shock rings: colour, strength, width as a share of the shorter side. */
    val wave: Long? = colour("wave")
    val waveLight = f("light", 0.3f)
    val waveWidth = f("width", 0.2f)
}

internal enum class Blend { OVER, ADD, MULTIPLY, NONE }
/** BACK: into the soft pass. SCENE: with the world, behind the keys. STAGE: over the keys, behind the number. FRONT: over everything. */
internal enum class Layer { BACK, SCENE, STAGE, FRONT }
/** When something is drawn: only so many seconds after what it belongs to. */
internal enum class On { ALWAYS, BOOM, CLEAR, PARTY, TAP, CHARGE }

/** Instanced quads of a style. */
internal class Sprites(val name: String, val program: Program, val count: Int, val verts: Int, val blend: Blend, val layer: Layer, val on: On, val life: Float,
    /** Always all of them, whatever the quality and however quickly = is pressed. */
    val fixed: Boolean)

/** Which build of a style: rebuilt when any of these changes. */
internal data class LookKey(val style: StyleId, val quality: Quality, val w: Int, val h: Int, val revision: Int, val plain: Boolean = false, val big: Boolean = false)

/** A style ready to draw: programs, bakes, figures. Made by the [Loader], used by the render thread. */
internal class Look(
    val key: LookKey,
    val type: TypeSpec, val pad: PadSpec, val post: PostSpec,
    val atlas: GlyphAtlas, /** The same figures for small numbers. */ val tiny: GlyphAtlas, val labels: GlyphAtlas,
    val main: Program, val back: Program?,
    /** Size of the soft pass relative to the screen; drawn every so many frames only. */
    val backScale: Float, val backEvery: Int, val backMips: Boolean, val history: Boolean,
    val keys: Program, /** The keys at rest, from their cache. */ val cached: Program?, val digits: Program, val small: Program, val halo: Program?, val shadow: Program?,
    /** Its keys show the world blurred. */
    val frost: Boolean,
    /** Keys at rest look the same from one moment to the next, so that their finished picture can be kept. */
    val cache: Boolean,
    /** The = key is painted live all the time; the others are painted anew one after the other, because they show something that moves. */
    val equalsLives: Boolean, val refresh: Boolean,
    /** Its keys give light of their own: what they glow by is painted for the glow, brighter than the screen can show it. */
    val glowing: Boolean,
    /** Its world flickers or lights up by itself (lightning, neon): glow and the flash limit look at every frame. */
    val lively: Boolean,
    /** How far around a figure its paint and its halo reach, in caps. */
    val reach: Float, val haloReach: Float,
    /** The halo has edges to be seen: painted at full size, figure by figure. Else once for all, a quarter of the size. */
    val crisp: Boolean,
    val sprites: List<Sprites>,
    val bakes: IntArray,
) {
    fun release() {
        main.release(); back?.release(); keys.release(); cached?.release(); digits.release(); small.release(); halo?.release(); shadow?.release()
        for (s in sprites) s.program.release()
        for (t in bakes) Gl.deleteTexture(t)
        atlas.release(); tiny.release(); labels.release()
    }
}
