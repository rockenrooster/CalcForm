package dev.calcform.calc.engine

import android.content.Context
import android.opengl.EGLContext
import android.opengl.GLES30
import android.os.Handler
import android.os.HandlerThread
import android.os.Process
import android.util.Log
import java.util.concurrent.ConcurrentHashMap
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Builds styles on its own thread and its own GL context (objects shared with the render thread), so the screen keeps
 * moving while shaders compile and textures bake.
 */
internal class Loader(private val context: Context, share: EGLContext, private val encode: Boolean) {
    private val thread = HandlerThread("cf-loader", Process.THREAD_PRIORITY_DEFAULT).apply { start() }
    private val handler = Handler(thread.looper)
    private lateinit var egl: Egl
    private lateinit var sources: Sources
    private lateinit var programs: Programs
    private lateinit var glyphs: GlyphBaker
    private var ubo = 0
    private var vao = 0
    /** Finished and waiting for the render thread. */
    val ready = ConcurrentHashMap<LookKey, Look>()
    val failed = ConcurrentHashMap<LookKey, Boolean>()
    private val wanted = ConcurrentHashMap<LookKey, Boolean>()
    @Volatile private var dead = false
    /** A style is being built right now. */
    @Volatile var building = false; private set

    init {
        handler.post {
            egl = Egl(share)
            egl.offscreen()
            sources = Sources(context)
            programs = Programs(context, sources, encode)
            glyphs = GlyphBaker(sources)
            ubo = Gl.buffer()
            GLES30.glBindBuffer(GLES30.GL_UNIFORM_BUFFER, ubo)
            GLES30.glBufferData(GLES30.GL_UNIFORM_BUFFER, Frame.VEC4S * 16, null, GLES30.GL_DYNAMIC_DRAW)
            GLES30.glBindBufferBase(GLES30.GL_UNIFORM_BUFFER, 0, ubo)
            vao = Gl.vertexArray()
        }
    }

    fun isWanted(key: LookKey) = wanted.containsKey(key)

    /** [frame]: a copy of the frame block (bakes may use the size and the colours). [urgent]: someone is waiting for it. */
    fun request(key: LookKey, frame: FloatArray, density: Float, noise: Int, fbm: Int, urgent: Boolean) {
        if (wanted.putIfAbsent(key, true) != null) return
        val job = Runnable {
            if (dead || !wanted.containsKey(key)) return@Runnable
            val t0 = System.nanoTime()
            building = true
            try {
                val look = build(key, frame, density, noise, fbm, urgent)
                if (look == null) failed[key] = true
                else if (dead || !wanted.containsKey(key)) look.release()
                else ready[key] = look
            } catch (t: Throwable) {
                Log.e(Gl.TAG, "${key.style}: loading failed", t)
                failed[key] = true
            }
            building = false
            if (Dev.on) Log.i(Gl.TAG, "loaded ${key.style}${if (key.plain) " (plain)" else ""} ${key.quality} in ${(System.nanoTime() - t0) / 1_000_000} ms (compiling ${programs.compileMs} ms)")
        }
        if (urgent) handler.postAtFrontOfQueue(job) else handler.post(job)
    }

    /** No longer needed (a job already running is thrown away when it ends). */
    fun cancel(key: LookKey) { wanted.remove(key); failed.remove(key); ready.remove(key)?.let { l -> handler.post { l.release() } } }

    /** The render thread took (or gave up) this look. */
    fun taken(key: LookKey) { wanted.remove(key); ready.remove(key) }

    fun reload() { handler.post { programs.forgetSources(); glyphs.forget() } }

    /** [abandon]: after a GPU fault, when no GL command may be given any more. */
    fun stop(abandon: Boolean = false) {
        dead = true
        handler.post {
            if (!abandon) for (l in ready.values) l.release()
            ready.clear()
            egl.release()
        }
        thread.quitSafely()
    }

    private fun build(key: LookKey, frame: FloatArray, density: Float, noise: Int, fbm: Int, urgent: Boolean): Look? {
        programs.compileMs = 0
        val name = if (key.plain) "plain" else key.style.name.lowercase()
        val own = Sections.split(sources.text(key.style.file))
        // While a style loads, its colours, sizes and figures are there already: only the paint is plain.
        val parts = if (key.plain) Sections.split(sources.text("shaders/engine/plain.glsl"))
            else if (own.any { it.kind == "sprites" && it.args["when"] == "party" }) own
            else own + Sections.split(sources.text("shaders/engine/party.glsl")).filter { it.kind != "" }
        fun first(kind: String, of: List<Section> = parts) = of.firstOrNull { it.kind == kind }
        val type = TypeSpec(first("type", own)); val pad = PadSpec(first("pad", own)); val post = PostSpec(first("post"))

        val buf = Gl.direct(Frame.VEC4S * 16)
        buf.asFloatBuffer().put(frame)
        GLES30.glBindBuffer(GLES30.GL_UNIFORM_BUFFER, ubo)
        GLES30.glBufferSubData(GLES30.GL_UNIFORM_BUFFER, 0, Frame.VEC4S * 16, buf)
        GLES30.glBindBufferBase(GLES30.GL_UNIFORM_BUFFER, 0, ubo)
        Gl.bind(Units.NOISE, noise)
        Gl.bind(Units.FBM, fbm)
        GLES30.glDisable(GLES30.GL_BLEND)

        val made = ArrayList<() -> Unit>()              // what to give back when the build fails half way
        fun undo(): Look? { for (g in made) g(); return null }
        val atlas = glyphs.figures(type.glyphs, (Fit.MOST_DP * density * 0.78f).roundToInt().coerceIn(120, 260), programs).also { a -> made.add { a.release() } }
        val tiny = glyphs.figures(type.glyphs.copy(stroke = false, thin = maxOf(type.glyphs.thin, type.glyphs.pen * 0.72f)), (SMALL_DP * 1.25f * density).roundToInt().coerceIn(32, 80), programs).also { a -> made.add { a.release() } }
        val labels = glyphs.labels(pad.with(type), (40f * density).roundToInt().coerceIn(72, 150), programs).also { a -> made.add { a.release() } }
        GLES30.glBindVertexArray(vao)

        val q = key.quality.ordinal
        val vh = programs.vertexHead(q)
        val fh = programs.fragmentHead(q)
        val common = parts.filter { it.kind == "common" }.joinToString("\n") { it.numbered } + "\n"
        val bakeParts = parts.filter { it.kind == "bake" }
        val names = ArrayList<String>()
        for (b in bakeParts) { names.add(b.name); if (b.int("out", 1) > 1) names.add(b.name + "2") }
        fun samplers(upTo: Int) = buildString { for (i in 0 until upTo) append("uniform highp sampler2D b_").append(names[i]).append(";\n") }
        val textures = IntArray(names.size)
        made.add { for (t in textures) Gl.deleteTexture(t) }
        var baked = 0

        // ---- bakes, each may read the ones before it ----
        for (b in bakeParts) {
            b.args["text"]?.let { textures[baked++] = Words.bake(it.split(','), b.args["font"] ?: "sans-serif-black", b.args["italic"] == "1") }
            if ("text" in b.args) continue
            val outs = b.int("out", 1)
            val fs = fh + samplers(baked) + BAKE + (if (outs > 1) "layout(location = 1) out vec4 o2;\n" else "") + common + b.numbered
            val p = programs.build("$name/bake ${b.name}", programs.fullscreen(), fs, names) ?: return undo()
            val scale = b.float("scale", 1f)
            val size = b.args["size"] ?: "screen"
            val bw: Int; val bh: Int
            if (size == "screen") { bw = (key.w * scale).roundToInt(); bh = (key.h * scale).roundToInt() }
            else { bw = size.substringBefore('x').toInt(); bh = size.substringAfter('x', size.substringBefore('x')).toInt() }
            val t = Target("$name/${b.name}")
            val fmt = format(b.args["format"])
            if (!t.ensure(bw, bh, fmt, if (outs > 1) fmt else 0, mips = b.args["mips"] == "1", wrap = b.args["wrap"] == "repeat")) { p.release(); return undo() }
            for (i in 0 until baked) Gl.bind(Units.BAKE0 + i, textures[i])
            p.use()
            p.px.set(key.w.toFloat() / bw)
            p["uBake"].set(bw.toFloat(), bh.toFloat(), 1f / bw, 1f / bh)
            t.bind()
            tiles(bw, bh, b.int("tile", 256), urgent)
            t.mipmap()
            p.release()
            val tx = t.takeTextures()
            textures[baked++] = tx[0]
            if (outs > 1) textures[baked++] = tx[1]
            GLES30.glFlush()
        }

        // ---- programs ----
        // What is the same for the whole picture (//@frame) is worked out once per frame, in the vertex shader.
        val once = parts.filter { it.kind == "frame" }.flatMap { it.code.lines() }.mapNotNull { ONCE.matchEntire(it.substringBefore("//").trim())?.groupValues }
        fun flat(way: String) = once.joinToString("") { "flat $way ${it[1]} ${it[2]};\n" }
        val sets = once.joinToString(" ") { "${it[2]} = ${it[3]};" }
        val flat = flat("in")
        val screen = if (once.isEmpty()) programs.fullscreen() else programs.fullscreen(vh + flat("out") + common, sets)
        val all = samplers(names.size) + LOOKUPS
        fun program(label: String, vs: String, fs: String): Program? = programs.build("$name/$label", vs, fs, names)?.also { p -> made.add { p.release() } }

        val backPart = first("back")
        val back = backPart?.let { program("back", screen, fh + all + flat + common + it.numbered + BACK_MAIN) ?: return undo() }
        val mainPart = first("main") ?: run { Log.e(Gl.TAG, "$name has no //@main"); return undo() }
        val main = program("main", screen, fh + all + flat + common + mainPart.numbered + WORLD_MAIN) ?: return undo()

        val shape = if (pad.shape == "own" && key.plain) "round" else pad.shape
        val outline = programs.include("shape") + "float keyShape(vec2 p, vec2 b, float r, float seed) { return shape${shape.replaceFirstChar(Char::uppercase)}(p, b, r, seed); }\n"
        val keyParts = Sections.split(sources.text("shaders/engine/keys.glsl"))
        val keyPart = first("keys") ?: run { Log.e(Gl.TAG, "$name has no //@keys"); return undo() }
        val fin = post.defines + programs.include("final")
        val keyVert = { define: String -> vh + define + fin + (if (once.isEmpty()) "" else "#define ONCE 1\n" + flat("out")) + common + (if (once.isEmpty()) "" else "void onceAll() { $sets }\n") + (first("move")?.numbered ?: NO_MOVE) + first("vert", keyParts)!!.code }
        val keys = program("keys", keyVert(""),
            fh + fin + programs.dev + all + flat + common + outline + (if (keyPart.args["label"] == "own") "" else LABEL_AT) + keyPart.numbered + first("frag", keyParts)!!.code) ?: return undo()
        val cache = keyPart.args["cache"] != "0"
        val cached = if (cache) program("key cache", keyVert("#define CACHED 1\n"), fh + "#define CACHED 1\n" + fin + first("frag", keyParts)!!.code) ?: return undo() else null
        val shadow = if (pad.shadow <= 0f || key.plain) null else {
            val sh = Sections.split(sources.text("shaders/engine/shadow.glsl"))
            program("shadow", vh + first("vert", sh)!!.code, fh + all + flatNone(once, common) + outline + first("frag", sh)!!.code) ?: return undo()
        }

        val digitPart = first("digits") ?: run { Log.e(Gl.TAG, "$name has no //@digits"); return undo() }
        val dg = Sections.split(sources.text("shaders/engine/digits.glsl"))
        val leave = first("leave")?.takeIf { type.leave == "own" }?.numbered ?: "void leave(inout Leave l) { ${way(if (type.leave == "own") "pop" else type.leave, type.leaving)} }\n"
        val dv = vh + fin + programs.include("leave") + flatNone(once, common) + leave + first("vert", dg)!!.code
        val change = "vec4 change(int g, int old, vec2 p, float t, inout float a) { return change${type.change.replaceFirstChar(Char::uppercase)}(g, old, p, t, a); }\n"
        fun figures(define: String, paint: String) = fh + fin + programs.dev + all + "uniform vec4 uType;\n" + programs.include("change") + change + paint + define + first("frag", dg)!!.code
        val paint = flatNone(once, common) + digitPart.numbered
        val digits = program("digits", dv, figures("", paint)) ?: return undo()
        val small = program("small digits", dv, figures("#define SMALL 1\n", "")) ?: return undo()
        val halo = if ("vec4 halo(" in digitPart.code) program("halo", vh + "#define HALO 1\n" + dv.substring(vh.length), figures("#define HALO 1\n", paint)) ?: return undo() else null

        val sprites = ArrayList<Sprites>()
        val share = floatArrayOf(0.4f, 0.65f, 1f, 1.5f)[q]
        var i = 0
        while (i < parts.size) {
            val s = parts[i++]
            if (s.kind != "sprites") continue
            val v = parts.getOrNull(i)?.takeIf { it.kind == "vert" }
            val f = parts.getOrNull(i + 1)?.takeIf { it.kind == "frag" }
            if (v == null || f == null) { Log.e(Gl.TAG, "$name/${s.name}: needs //@vert and //@frag"); continue }
            val decl = all + "uniform float uCount;\n" + flatNone(once, common) + s.numbered + "\n"
            // Behind the keys a sprite is part of the world, before them it goes to the screen.
            val front = s.args["layer"] != "back" && s.args["layer"] != "scene"
            val p = program(s.name, vh + decl + v.numbered, fh + (if (front) fin else "") + decl + f.numbered + (if (!front) SPRITE_MAIN else if (s.args["over"] == "1") SPRITE_OVER else SPRITE_SHOWN)) ?: return undo()
            val count = s.int("count", 0)
            sprites.add(Sprites(s.name, p, if (s.args["fixed"] == "1") count else max(1, (count * share).roundToInt()), s.int("verts", 4),
                when (s.args["blend"]) { "add" -> Blend.ADD; "multiply" -> Blend.MULTIPLY; "none" -> Blend.NONE; else -> Blend.OVER },
                when (s.args["layer"]) { "back" -> Layer.BACK; "scene" -> Layer.SCENE; "front" -> Layer.FRONT; else -> Layer.STAGE },
                On.entries.firstOrNull { it.name.equals(s.args["when"], true) } ?: On.ALWAYS, s.float("life", 1.5f), s.args["fixed"] == "1"))
        }
        if (Dev.on) Gl.check("$name load")
        GLES30.glFinish()   // everything is done when the render thread sees it
        return Look(key, type, pad, post, atlas, tiny, labels, main, back, backPart?.float("scale", 0.25f) ?: 0.25f, backPart?.int("every", 1) ?: 1, backPart?.args?.get("mips") == "1", backPart?.args?.get("history") == "1",
            keys, cached, digits, small, halo, shadow, "uFrost" in keyPart.code || "uFrost" in common, cache, keyPart.args["equals"] == "live", keyPart.args["refresh"] == "1", keyPart.args["glow"] == "1", mainPart.args["lively"] == "1", digitPart.float("reach", 0.12f), digitPart.float("halo", GlyphAtlas.PAD), digitPart.args["crisp"] == "1", sprites, textures)
    }

    /** Figures, shadows and sprites have vertex shaders of their own, without the values of //@frame: code that is shared with them must not count on those. */
    private fun flatNone(once: List<List<String>>, common: String) = if (once.isEmpty()) common else "#define NO_FRAME 1\n$common"

    private fun way(name: String, seconds: Float): String = when (name) {
        "spiral" -> "leaveSpiral(l, uBox.xy);"
        "stay" -> "leaveStay(l, ${"%.3f".format(java.util.Locale.US, seconds)});"
        else -> "leave${name.replaceFirstChar(Char::uppercase)}(l);"
    }

    /** Draws the bound program over the bound target in small pieces, so that the screen's own frames get in between. */
    private fun tiles(w: Int, h: Int, size: Int, urgent: Boolean) {
        GLES30.glEnable(GLES30.GL_SCISSOR_TEST)
        var y = 0
        while (y < h) {
            var x = 0
            while (x < w) {
                GLES30.glScissor(x, y, min(size, w), min(size, h))
                GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
                if (urgent) GLES30.glFlush() else GLES30.glFinish()
                x += size
            }
            y += size
        }
        GLES30.glDisable(GLES30.GL_SCISSOR_TEST)
    }

    companion object {
        fun format(name: String?): Int = when (name) {
            "rgba16f" -> Gl.RGBA16F
            "rg16f" -> GLES30.GL_RG16F
            "r16f" -> GLES30.GL_R16F
            "hdr" -> Gl.R11G11B10F
            "r8" -> GLES30.GL_R8
            "rg8" -> GLES30.GL_RG8
            "rgb10" -> GLES30.GL_RGB10_A2
            "srgb" -> Gl.SRGB8
            else -> Gl.RGBA8
        }

        /** A line of a style's //@frame section: type, name, value. */
        private val ONCE = Regex("(float|vec2|vec3|vec4) (\\w+) = (.+);")
        /** Figures lower than this are painted flat; only those higher than [HALO_DP] have a halo. */
        const val SMALL_DP = 17f
        const val HALO_DP = 28f
        // What the parts of a style are put between (scripts/check-shaders.py reads these too).
        const val BAKE = "uniform vec4 uBake;\nvec2 bakeUv() { return gl_FragCoord.xy * uBake.zw; }\nlayout(location = 0) out vec4 o;\n"
        const val LOOKUPS = "uniform sampler2D uBack;\nuniform sampler2D uPrev;\nuniform sampler2D uFrost;\nuniform sampler2D uScene;\n"
        const val BACK_MAIN = "\nlayout(location = 0) out vec4 o;\nvoid main() { vec4 c = back(here()); c.rgb = max(c.rgb, 0.0) * (1.0 + (ign(gl_FragCoord.xy) - 0.5) * vec3(0.016, 0.016, 0.032)); o = c; }\n"
        const val WORLD_MAIN = "\nuniform float uGrain;\nlayout(location = 0) out vec4 o;\nvoid main() { vec3 c = max(world(here()), 0.0) * (1.0 + (ign(gl_FragCoord.xy) - 0.5) * vec3(0.016, 0.016, 0.032)); if (uGrain > 0.0) c += (ign(gl_FragCoord.yx + fract(uT.x * 7.3) * 61.0) - 0.5) * uGrain * sqrt(c + 0.0006); o = vec4(max(c, 0.0), 1.0); }\n"
        const val SPRITE_OVER = "\nlayout(location = 0) out vec4 o;\nvoid main() { o = shown(sprite(), limitAt(gl_FragCoord.xy * uPx)); }\n"
        const val SPRITE_SHOWN = "\nuniform mediump sampler2D uCalm;\nlayout(location = 0) out vec4 o;\nvoid main() { vec2 P = gl_FragCoord.xy * uPx; mediump float left = 1.0 - texture(uCalm, P / uOut.xy).r; if (left < 0.01) discard; o = shown(sprite() * left, limitAt(P)); }\n"
        const val SPRITE_MAIN = "\nlayout(location = 0) out vec4 o;\nvoid main() { o = sprite(); }\n"
        const val NO_MOVE = "void keyMove(int i, inout vec2 at, inout vec2 grow) {}\n"
        const val LABEL_AT = "vec2 labelAt(Key k) { return k.p; }\n"
    }
}
