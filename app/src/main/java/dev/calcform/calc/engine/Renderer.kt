package dev.calcform.calc.engine

import android.content.Context
import android.opengl.GLES30
import android.os.PowerManager
import android.util.Log
import dev.calcform.calc.core.Quality
import dev.calcform.calc.core.SceneState
import dev.calcform.calc.core.StyleId
import dev.calcform.calc.styles.Style
import dev.calcform.calc.styles.Styles
import java.util.Random
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToInt

/**
 * One frame at a time, on the render thread: the style's soft pass and its world (HDR, at a scale that adapts to the phone); a
 * copy of everything a quarter of the size, for the glow and the limit on flashes; and then world, keys, figures and particles
 * straight into the screen's buffer, finished on the way. See docs/ARCHITECTURE.md.
 */
internal class Renderer(private val context: Context, private val state: SceneState, private val egl: Egl, val tilt: Tilt) {
    private val density = context.resources.displayMetrics.density
    private val sources = Sources(context)
    private val programs = Programs(context, sources, encode = !egl.srgb)
    private val loader = Loader(context, egl.context, encode = !egl.srgb)
    val frame = Frame(state)
    private val board = Board()
    private val labels = Labels(context)
    private val bloom = Bloom(programs)
    private val limiter = Limiter(programs)
    private val meter = FlashMeter(programs)
    private val timer = GpuTimer()
    private val fences = Fences()
    private val pulse = Pulse()
    private val cache = KeyCache()
    /** The GPU has stopped drawing: this renderer and its context are of no use any more. */
    var lost = false; private set
    /** It has happened more than once: do without what strains it most. */
    var gentle = false
    /** Starting again has not helped: leave it be. */
    var resigned = false
    private val prefs = context.getSharedPreferences("engine", Context.MODE_PRIVATE)
    private val scale = SceneScale({ prefs.getFloat(it, 0f) }, { k, v -> prefs.edit().putFloat(k, v).apply() })

    private val backA = Target("back a"); private val backB = Target("back b")
    private var backFlip = false
    private var backLook: Look? = null
    private val scene = Target("world"); private val small = Target("stage"); private val frozen = Target("frozen")
    private val calm = Target("clearing"); private val aura = Target("halos")
    private val frostA = Target("frost a"); private val frostB = Target("frost b")
    private val ubos = IntArray(3)
    private var vao = 0
    private val noise: Int
    private val fbm: Int
    private val white: Int
    private val hdr: Int

    private var cur: Look? = null
    private var style: Style? = null
    private var wanted: LookKey? = null
    private val kept = LinkedHashMap<LookKey, Look>()
    private var metrics: Metrics? = null
    private var change = 1f
    private var changeSeconds = 1.1f
    private var soft = false
    private var reloads = 0
    private var count = 0

    /** The budget for one frame, ns (set by the thread that paces us). */
    var budgetNs = 16_666_667L
    @Volatile var thermal = PowerManager.THERMAL_STATUS_NONE
    private var lastNs = 0L
    private var intervalMs = 0f
    private var logAt = 0L
    private var drawn = 0; private var slow = 0; private var cpuSum = 0f; private var cpuMost = 0f

    private val base = FloatArray(4); private val accent = FloatArray(4); private val ink = FloatArray(4)
    private val wave = FloatArray(4); private val tinyInk = FloatArray(4); private val tinyRim = FloatArray(4)
    private val wordInk = FloatArray(4); private val wordDim = FloatArray(4); private val wordHalo = FloatArray(4)

    init {
        val ext = GLES30.glGetString(GLES30.GL_EXTENSIONS) ?: ""
        val probe = Target("probe")
        hdr = when {
            ext.contains("GL_EXT_color_buffer_float") && probe.ensure(4, 4, Gl.R11G11B10F) -> Gl.R11G11B10F
            probe.ensure(4, 4, Gl.RGBA16F) -> Gl.RGBA16F
            else -> Gl.RGBA8
        }
        probe.release()
        val bytes = ByteArray(256 * 256 * 4)
        Random(0x5EED).nextBytes(bytes)
        val buf = Gl.direct(bytes.size); buf.put(bytes).position(0)
        noise = Gl.dataTexture(256, 256, Gl.RGBA8, GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, buf, repeat = true)
        white = Gl.dataTexture(1, 1, Gl.RGBA8, GLES30.GL_RGBA, GLES30.GL_UNSIGNED_BYTE, Gl.direct(4).also { it.putInt(-1).position(0) })
        for (i in ubos.indices) {
            ubos[i] = Gl.buffer()
            GLES30.glBindBuffer(GLES30.GL_UNIFORM_BUFFER, ubos[i])
            GLES30.glBufferData(GLES30.GL_UNIFORM_BUFFER, Frame.VEC4S * 16, null, GLES30.GL_DYNAMIC_DRAW)
        }
        GLES30.glBindBufferBase(GLES30.GL_UNIFORM_BUFFER, 0, ubos[0])
        vao = Gl.vertexArray()
        GLES30.glBindVertexArray(vao)
        GLES30.glDisable(GLES30.GL_DITHER)
        val cloud = Target("fbm")
        cloud.ensure(512, 512, Gl.RGBA8, mips = true, wrap = true)
        cloud.bind()
        programs.engine("fbm").use()
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        cloud.mipmap()
        fbm = cloud.takeTextures()[0]
    }

    /** Draws one frame into the current window. [nanos]: the vsync this frame is for. */
    fun draw(nanos: Long, w: Int, h: Int) {
        val began = if (Dev.stats) System.nanoTime() else 0L
        if (Dev.stats) { marks.setLength(0); markAt = began; cpuBegan = android.os.Debug.threadCpuTimeNanos() }
        val gap = if (lastNs == 0L) budgetNs else nanos - lastNs
        lastNs = nanos
        val dt = (gap / 1e9f).coerceIn(0.0005f, 0.1f)
        if (gap in 1_000_000L..250_000_000L) { val ms = gap / 1e6f; intervalMs = if (intervalMs == 0f) ms else intervalMs + (ms - intervalMs) * 0.06f; drawn++; if (gap > budgetNs * 3 / 2) slow++ }

        val layout = state.layout?.takeIf { it.w == w && it.h == h }
        frame.update(dt, w, h, layout?.px ?: density, scale.value, tilt, cur?.pad ?: PLAIN_PAD)
        if (!board.known && frame.fresh.isEmpty()) state.answer?.let { board.show(it, frame.time.toFloat()); labels.show(it) }
        for (a in frame.fresh) { val n = board.show(a, frame.time.toFloat()); if (n > 0) frame.clearing(n, board.block); labels.show(a) }
        if (layout == null) { nothing(w, h); return }
        choose(w, h)
        val look = cur ?: run { nothing(w, h); return }
        frame.place(look.pad)
        val s = style!!
        board.set(metrics!!, layout.number, h, layout.px, look.type.leaving)
        board.update(frame.time.toFloat(), frame.dt, state.scroll, frame.wrapped)
        if (state.scrollMost != board.scrollMost) state.scrollMost = board.scrollMost
        colors()
        val b = board.block
        frame.put(Frame.FIG, b[0], b[1], b[2], b[3]); frame.put(Frame.FIG_B, board.cap, min(board.digits, 1_000_000L).toFloat(), board.offset, min(board.rows, 1_000_000L).toFloat())
        mark("board")
        labels.update(dt, s.font, layout, state.type)
        mark("words")

        if (!resigned && !pulse.beat(frame.time < frame.busyUntil)) lost = true
        // The GPU is late when it has not finished the last frame but one by now.
        val late = fences.late()
        val busy = change < 1f
        if (scale.update(late, gap, budgetNs, dt, busy || look.key.plain || count < 20 || loader.building || Dev.bench > 0, frame.sinceTap < 0.8f)) frame.data[3] = scale.value

        if (Dev.time && !Dev.passes) timer.begin(ALL)
        frame.cached = look.cache && !Dev.labels; frame.equalsLives = look.equalsLives
        val anew = frame.cached && cache.set(look, layout, frame)
        upload()
        shared(look)
        mark("upload")
        if (Dev.bench > 0) bench(look, w, h)
        if (!Dev.labels) prepare(look, w, h, dt, anew)
        // The GPU can begin while the rest is still being said.
        GLES30.glFlush()
        mark("prepare")
        if (busy) change = min(1f, change + dt / changeSeconds)
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
        GLES30.glViewport(0, 0, w, h)
        GLES30.glInvalidateFramebuffer(GLES30.GL_FRAMEBUFFER, 1, BACKBUFFER, 0)
        timed("screen")
        if (count < 2) warm(look, h)
        if (Dev.labels) signs(look, h) else { picture(look, w, h, 1f, raw = false); words(h) }
        if (change < 1f && frozen.fbo != 0) wipe() else if (frozen.fbo != 0) frozen.release()
        if (!Dev.trace) meter.closeTrace()
        if (Dev.stats) {
            timer.end()
            if (Dev.flashes && !Dev.labels) { if (Dev.passes) timer.begin("meter"); meter.copy.ensure(w / 4, h / 4, if (egl.srgb) Gl.SRGB8 else Gl.RGBA8); meter.copy.bind(); picture(look, w, h, 4f, raw = false); meter.frame(nanos / 1e9, !egl.srgb); context.getExternalFilesDir(null)?.let { meter.trace(limiter, it, nanos / 1e9, board.digits) } }
        }
        timer.next()
        fences.add()
        count++
        if (state.shown != look.key.style && !look.key.plain) state.shown = look.key.style
        mark("screen")
        if (Dev.stats) { val ms = (System.nanoTime() - began) / 1e6f; if (ms > 12f) Log.i(Gl.TAG, "slow frame %.1f ms:%s".format(java.util.Locale.US, ms, marks)); cpuSum += (android.os.Debug.threadCpuTimeNanos() - cpuBegan) / 1e6f; cpuMost = max(cpuMost, ms); if (nanos > logAt) log(look, nanos) }
    }

    private val benches = FloatArray(9); private var benchAt = 0; private var benchBest = 1e9f
    private val yardstick = Target("yardstick")
    /** Development: what a frame costs the GPU. Its clock goes up and down with load and heat, so the time alone says little: a
     *  piece of work that is always the same is timed next to it, and the frame told in times of the fastest clock seen so far. */
    private fun bench(look: Look, w: Int, h: Int) {
        GLES30.glFinish()
        val t0 = System.nanoTime()
        repeat(Dev.bench) {
            prepare(look, w, h, 0f, false)
            GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0); GLES30.glViewport(0, 0, w, h)
            GLES30.glInvalidateFramebuffer(GLES30.GL_FRAMEBUFFER, 1, BACKBUFFER, 0)
            if ('p' !in Dev.skip) { picture(look, w, h, 1f, raw = false); words(h) }
            GLES30.glFlush()
        }
        GLES30.glFinish()
        val t1 = System.nanoTime()
        yardstick.ensure(512, 512, Gl.RGBA8); yardstick.bind(discard = false)
        programs.engine("fbm").use()
        repeat(8) { GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3); GLES30.glFlush() }
        GLES30.glFinish()
        val ref = (System.nanoTime() - t1) / 1e6f
        benchBest = min(benchBest, ref)
        benches[benchAt++ % benches.size] = (t1 - t0) / 1e6f / Dev.bench * benchBest / ref
        if (benchAt % benches.size == 0) { benches.sort(); Log.i(Gl.TAG, "bench ${look.key.style} %.2f ms a frame, scale %.2f, without [%s], clock %.2f of %.1f ms".format(java.util.Locale.US, benches[benches.size / 2], scale.value, Dev.skip, benchBest / ref, benchBest)) }
    }

    private val marks = StringBuilder(); private var markAt = 0L; private var cpuBegan = 0L
    /** Development: what a slow frame has spent its time on. */
    private fun mark(what: String) { if (!Dev.stats) return; val t = System.nanoTime(); marks.append(' ').append(what).append(' ').append((t - markAt) / 100_000 / 10f); markAt = t }

    private fun log(look: Look, nanos: Long) {
        logAt = nanos + 2_000_000_000L
        if (Dev.flashes) meter.report()
        val sum = timer.passes.entries.sumOf { if (it.key == "meter") 0.0 else it.value.toDouble() }
        Log.i(Gl.TAG, "stats ${look.key.style} %.1f fps, %d of %d late, scale %.2f, cpu %.1f ms (longest frame %.1f), gpu %.1f ms (%s), flashes %d at %s, brightest %.2f, digits %d".format(java.util.Locale.US,
            1000f / intervalMs, slow, drawn, scale.value, cpuSum / max(1, drawn), cpuMost, sum, if (Dev.passes) timer.passes.entries.joinToString(" ") { "%s %.1f".format(java.util.Locale.US, it.key, it.value) } else "whole", meter.worst, meter.where, meter.brightest, board.digits))
        drawn = 0; slow = 0; cpuSum = 0f; cpuMost = 0f
    }

    private fun nothing(w: Int, h: Int) {
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
        GLES30.glViewport(0, 0, w, h)
        val c = Styles.of(Styles.sure(state.style)).base
        GLES30.glClearColor(((c shr 16) and 255) / 255f, ((c shr 8) and 255) / 255f, (c and 255) / 255f, 1f)
        GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
    }

    /** Whether something is going on that deserves every frame the display can show. */
    fun lively(): Boolean = change < 1f || frame.time < frame.busyUntil || board.moving || frame.charging > 0.01f || cur?.key?.plain != false
    /** Nobody has touched it for a while: half the frames will do. */
    fun resting(): Boolean = frame.time - frame.touchedAt > 25.0 && !Dev.stats

    private fun timed(name: String) { if (Dev.passes) timer.begin(name) }

    // ---- which style ----------------------------------------------------------------------------------------------

    private fun keyFor(style: StyleId, w: Int, h: Int, plain: Boolean = false): LookKey {
        var q = state.quality.ordinal
        if (thermal >= PowerManager.THERMAL_STATUS_SEVERE || gentle) q = max(0, q - 1)
        if (thermal >= PowerManager.THERMAL_STATUS_CRITICAL) q = 0
        return LookKey(style, Quality.entries[if (plain) 2 else q], w, h, Dev.reload, plain, state.layout?.big == true)
    }

    private fun choose(w: Int, h: Int) {
        if (Dev.reload != reloads) { reloads = Dev.reload; Styles.forget(); programs.forgetSources(); loader.reload() }
        val id = Styles.sure(state.style)
        val key = keyFor(id, w, h)
        val c = cur
        if (c != null && c.key == key) { wanted = key; preload(w, h); return }
        val old = wanted
        if (old != null && old != key) loader.cancel(old)
        wanted = key
        val done = kept[key] ?: loader.ready[key]?.also { loader.taken(key) }
        if (done != null) { show(done, w, h); return }
        // Nothing to look at yet, or another size: its colours and figures while the rest is being built.
        if (c == null || c.key.w != w || c.key.h != h || (loader.failed.containsKey(key) && c.key.style != id)) {
            val plain = keyFor(id, w, h, plain = true)
            if (c?.key != plain) { loader.ready[plain]?.let { loader.taken(plain); show(it, w, h) } ?: loader.request(plain, frame.data.copyOf(), density, noise, fbm, urgent = true) }
        }
        // A style that does not build stays plain (logged by the loader).
        if (!loader.failed.containsKey(key)) { colorsOf(Styles.of(id)); loader.request(key, frame.data.copyOf(), density, noise, fbm, urgent = cur != null) }
    }

    private fun show(next: Look, w: Int, h: Int) {
        val prev = cur
        if (prev != null && prev.key.w == w && prev.key.h == h && scene.tex != 0) { frozen.ensure(w, h, if (egl.srgb) Gl.SRGB8 else Gl.RGBA8); frozen.bind(); upload(); shared(prev); picture(prev, w, h, 1f, raw = false); words(h) } else frozen.release()
        soft = prev == null || prev.key.style == next.key.style
        changeSeconds = if (soft) 0.45f else 1.05f
        change = if (prev == null || frozen.fbo == 0) 1f else 0f
        cur = next
        style = Styles.of(next.key.style)
        if (next.post.wave != null) linear(next.post.wave, wave) else wave.fill(0f)
        linear(next.type.tiny ?: style!!.ink, tinyInk); linear(next.type.rim ?: style!!.halo, tinyRim)
        metrics = Metrics(next.atlas.widths, next.type.track, next.type.gap, next.type.lead)
        if (next.key.plain) { if (prev?.key?.plain == true) prev.release() }
        else {
            if (prev?.key?.plain == true) prev.release()
            kept.remove(next.key); kept[next.key] = next
        }
        // Keep the last few styles of this size; drop the rest.
        val it = kept.entries.iterator()
        var extra = kept.size - KEEP
        while (it.hasNext()) {
            val e = it.next()
            if (e.value === next) continue
            if (extra > 0 || e.key.w != w || e.key.h != h || e.key.revision != next.key.revision) { e.value.release(); it.remove(); extra-- }
        }
        timer.reset(); limiter.reset()
        count = 0
        val q = next.key.quality.ordinal
        scale.begin(if (next.key.plain) "plain" else "${next.key.style}/${next.key.quality}/${min(w, h)}", if (next.key.plain) 0.5f else MOST[q].coerceAtMost(MAX_SHORT[q] / min(w, h)))
        frame.data[3] = scale.value
        frame.busyUntil = max(frame.busyUntil, frame.time + 2.0)
    }

    private fun preload(w: Int, h: Int) {
        if (count < 90 || change < 1f || count % 30 != 0) return
        val key = keyFor(Styles.sure(state.next ?: return), w, h)
        if (key == wanted || kept.containsKey(key) || loader.ready.containsKey(key) || loader.failed.containsKey(key) || loader.isWanted(key)) return
        // One style ahead is enough: those that were prepared and never visited would only pile up.
        for (k in loader.ready.keys) loader.cancel(k)
        loader.request(key, frame.data.copyOf(), density, noise, fbm, urgent = false)
    }

    private fun wipe() {
        val p = programs.engine(if (soft) "fade" else "wipe")
        p.use()
        GLES30.glEnable(GLES30.GL_BLEND)
        GLES30.glBlendFunc(GLES30.GL_ONE, GLES30.GL_ONE_MINUS_SRC_ALPHA)
        p.px.set(1f)
        p.a.set(change, 0f, 0f, 0f)
        val g = if (base[3] > 0.5f) 0.25f else 0.8f
        val e = if (egl.srgb) 1f else 0.45f
        p.b.set(accent[0].pow(e) * g, accent[1].pow(e) * g, accent[2].pow(e) * g, 1f)
        Gl.bind(Units.SRC, frozen.tex)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        GLES30.glDisable(GLES30.GL_BLEND)
    }

    // ---- passes ---------------------------------------------------------------------------------------------------

    private fun upload() {
        val u = ubos[count % 3]
        GLES30.glBindBuffer(GLES30.GL_UNIFORM_BUFFER, u)
        GLES30.glBufferData(GLES30.GL_UNIFORM_BUFFER, Frame.VEC4S * 16, frame.buffer(), GLES30.GL_DYNAMIC_DRAW)
        GLES30.glBindBufferBase(GLES30.GL_UNIFORM_BUFFER, 0, u)
    }

    /** What all of a style's programs look things up in. */
    private fun shared(look: Look) {
        GLES30.glBindVertexArray(vao)
        GLES30.glDisable(GLES30.GL_BLEND)
        GLES30.glDisable(GLES30.GL_DEPTH_TEST)
        Gl.bind(Units.NOISE, noise)
        Gl.bind(Units.FBM, fbm)
        for (i in look.bakes.indices) Gl.bind(Units.BAKE0 + i, look.bakes[i])
        Gl.bind(Units.ATLAS, look.atlas.tex)
        Gl.bind(Units.LABELS, look.labels.tex)
        Gl.bind(Units.SCENE, scene.tex); Gl.bind(Units.FROST, frostA.tex)
        Gl.bind(Units.BLOOM, bloom.tex)
        Gl.bind(Units.LIMIT, if (Dev.labels || limiter.tex == 0) white else limiter.tex)
    }

    /** Everything that comes before the screen's own buffer. */
    private fun prepare(look: Look, w: Int, h: Int, dt: Float, anew: Boolean) {
        thin(dt)
        world(look, w, h)
        clearing(look, w, h)
        halos(look, w, h)
        // Glow and the limit look at every frame while anything could flash; while somebody types, or nothing at all happens,
        // every other one will do: it is a third of all there is to say to the driver.
        val quiet = dt > 0f && frame.sinceBoom > 1.5f && frame.sinceClear > 1.5f && frame.sinceParty > 2.5f && frame.charging < 0.01f && change >= 1f && count > 10 && !look.lively
        if (!quiet || count % 2 == 0) { glow(look, w, h, if (quiet) dt * 2f else dt) }
        Gl.bind(Units.BLOOM, bloom.tex)
        Gl.bind(Units.LIMIT, if (limiter.tex == 0) white else limiter.tex)
        if (frame.cached && 'a' !in Dev.skip) {
            timed("cache")
            cache.refresh(frame, anew, look.refresh) { i, x, y ->
                val p = keyProgram(look.keys, look, raw = false, 0f)
                p["uWhich"].set(i.toFloat()); p["uAt"].set(x, y); p.px.set(1f); p["uLinear"].set(1f)
                over(); GLES30.glDrawArrays(GLES30.GL_TRIANGLE_STRIP, 0, 4); GLES30.glDisable(GLES30.GL_BLEND)
            }
        }
    }

    /** Around every figure and sign, a quarter of the screen's size: particles keep clear of what has to be read. */
    private fun clearing(look: Look, w: Int, h: Int) {
        if ('c' in Dev.skip || look.sprites.none { (it.layer == Layer.STAGE || it.layer == Layer.FRONT) && drawn(it) }) return
        timed("clearing")
        calm.ensure(max(2, w / 4), max(2, h / 4), GLES30.GL_R8)
        calm.clear(0f, 0f, 0f, 0f)
        GLES30.glBlendEquation(GLES30.GL_MAX)
        val px = w.toFloat() / calm.w
        keys(look, px, raw = false, CLEAR); figures(look, h, px, raw = false, CLEAR)
        GLES30.glDisable(GLES30.GL_BLEND); GLES30.glBlendEquation(GLES30.GL_FUNC_ADD)
    }

    /** The halos of the figures, unless their style wants them sharp. */
    private fun halos(look: Look, w: Int, h: Int) {
        if (look.halo == null || look.crisp || board.cap / frame.data[2] < Loader.HALO_DP || 'h' in Dev.skip) return
        timed("halos")
        aura.ensure(max(2, w / 4), max(2, h / 4), if (hdr == Gl.RGBA8) Gl.RGBA8 else Gl.RGBA16F)
        aura.clear(0f, 0f, 0f, 0f)
        board.upload(vao); over()
        figures(look.halo, look, h, w.toFloat() / aura.w, raw = true, 0f, look.haloReach)
        GLES30.glDisable(GLES30.GL_BLEND)
    }

    private fun aura(look: Look, px: Float, raw: Boolean) {
        val p = programs.engine("aura", look.post.defines)
        p.use(); p.px.set(px)
        finish(p, look, raw)
        // Where there are any: around the number, farther while figures slam in, everywhere above the keys while they leave.
        val d = frame.data; val dp = d[2]
        if (frame.sinceClear < look.type.leaving + 0.2f) { val o = Frame.PANEL * 4; p.a.set(d[o], d[o + 1], d[o + 2] + 40f * dp, d[o + 3] + 40f * dp) }
        else { val m = board.cap * (if (frame.sinceBoom < 0.45f) 1.5f else 0.45f) + 12f * dp; val b = board.block; p.a.set(b[0], b[1], b[2] + m, b[3] + m) }
        Gl.bind(Units.SRC, aura.tex)
        GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 8 * 6 * 6)
    }

    /** The small copy, the glow made from it, and the limit on flashes. */
    private fun glow(look: Look, w: Int, h: Int, dt: Float) {
        timed("glow")
        val levels = if (look.key.quality == Quality.LOW) 3 else Bloom.LEVELS
        bloom.begin(look.post, levels)
        small.ensure(max(2, w / 4), max(2, h / 4), hdr, hdr)
        small.bind()
        if ('r' !in Dev.skip) picture(look, w, h, w.toFloat() / small.w, raw = true)
        Gl.bind(Units.STAGE, small.tex)
        if ('g' !in Dev.skip) bloom.draw(look.post, small, hdr, levels)
        Gl.bind(Units.STAGE, small.tex2)
        if ('l' !in Dev.skip) limiter.draw(dt, if (state.calm) 1f else 2f)
        Gl.bind(Units.SCENE, scene.tex)
    }

    private fun world(look: Look, w: Int, h: Int) {
        if ('y' in Dev.skip) Unit
        else if (look.back != null && look.backEvery > 1 && backLook === look && (count % look.backEvery) != 0) Gl.bind(Units.BACK, backA.tex)
        else if (look.back != null) {
            timed("back")
            backLook = look
            val a = if (backFlip) backB else backA
            val b = if (backFlip) backA else backB
            if (look.history) backFlip = !backFlip
            a.ensure((w * look.backScale).roundToInt(), (h * look.backScale).roundToInt(), if (look.history && hdr == Gl.R11G11B10F) Gl.RGBA16F else hdr, mips = look.backMips)
            if (look.history) { b.ensure(a.w, a.h, if (hdr == Gl.R11G11B10F) Gl.RGBA16F else hdr); Gl.bind(Units.PREV, b.tex) }
            a.bind()
            look.back.use()
            look.back.px.set(w.toFloat() / a.w)
            GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
            sprites(look, Layer.BACK, w.toFloat() / a.w)
            a.mipmap()
            Gl.bind(Units.BACK, a.tex)
        }
        timed("world")
        val sw = max(2, (w * scale.value).roundToInt()); val sh = max(2, (h * scale.value).roundToInt())
        scene.ensure(sw, sh, hdr)
        scene.bind()
        look.main.use()
        look.main.px.set(w.toFloat() / sw)
        look.main["uGrain"].set(look.post.grain * 2.6f)
        if ('w' !in Dev.skip) GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
        sprites(look, Layer.SCENE, w.toFloat() / sw)
        if ('s' !in Dev.skip) look.shadow?.let { p ->
            GLES30.glEnable(GLES30.GL_BLEND); GLES30.glBlendFunc(GLES30.GL_ONE, GLES30.GL_ONE_MINUS_SRC_ALPHA)
            val px = frame.data[2]
            p.use()
            p.px.set(w.toFloat() / sw)
            p.a.set(look.pad.shadow, look.pad.blur * px, look.pad.drop * px, look.pad.sink * px)
            p.b.set(look.pad.radius, look.pad.hop, 0f, 0f)
            GLES30.glDrawArraysInstanced(GLES30.GL_TRIANGLE_STRIP, 0, 4, Frame.KEYS)
            GLES30.glDisable(GLES30.GL_BLEND)
        }
        Gl.bind(Units.SCENE, scene.tex)
        if (look.frost && 'z' !in Dev.skip) {
            timed("frost")
            val p = programs.engine("frost"); val fw = max(2, w / 8); val fh = max(2, h / 8)
            frostA.ensure(fw, fh, hdr); frostB.ensure(fw, fh, hdr)
            p.use()
            fun step(into: Target, from: Target, kind: Float, x: Float, y: Float) {
                into.bind(); Gl.bind(Units.SRC, from.tex)
                p.a.set(1f / from.w, 1f / from.h, 1f / into.w, 1f / into.h); p.b.set(kind, x, y, 0f)
                GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)
            }
            step(frostA, scene, 0f, 0f, 0f); step(frostB, frostA, 1f, 1f, 0f); step(frostA, frostB, 1f, 0f, 1f)
            Gl.bind(Units.FROST, frostA.tex)
        }
    }

    /**
     * World, keys, particles and figures into whatever is bound, [px] screen pixels to one of its own. [raw]: as they are, for the
     * glow and the limit; else finished for the eye.
     */
    private fun picture(look: Look, w: Int, h: Int, px: Float, raw: Boolean) {
        GLES30.glBindVertexArray(vao)
        GLES30.glDisable(GLES30.GL_BLEND)
        val s = look.post
        val bend = if (!raw && frame.ringing && !state.calm && 'n' !in Dev.skip) s.bend else 0f
        val g = programs.engine("ground", s.defines)
        g.use()
        g.px.set(px)
        finish(g, look, raw)
        g["uPostB"].set(s.vignette, smoothstep(0f, 1f, frame.veil) * 0.6f, bend, s.bloom * bloom.norm)
        g["uPostC"].set(bloom.norm, 0f, 0f, 0f)
        g["uWaveLight"].set(wave[0] * s.waveLight, wave[1] * s.waveLight, wave[2] * s.waveLight, s.waveWidth)
        // Shock rings need a finer net than light that changes slowly.
        val cols = if (frame.ringing) (w / (14f * frame.data[2])).toInt().coerceIn(16, 64) / (if (raw) 2 else 1) else if (raw) 1 else 6; val rows = if (frame.ringing) cols * h / w else cols * 2
        g["uNet"].set(cols.toFloat(), rows.toFloat())
        if ('b' !in Dev.skip) GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, cols * rows * 6)
        if ('k' !in Dev.skip) keys(look, px, raw, 0f)
        Gl.bind(Units.STAGE, if (calm.tex == 0) white else calm.tex)
        sprites(look, Layer.STAGE, px, raw)
        if ('f' !in Dev.skip) figures(look, h, px, raw, 0f)
        sprites(look, Layer.FRONT, px, raw)
        GLES30.glDisable(GLES30.GL_BLEND)
    }

    private fun over() { GLES30.glEnable(GLES30.GL_BLEND); GLES30.glBlendFunc(GLES30.GL_ONE, GLES30.GL_ONE_MINUS_SRC_ALPHA) }

    /** What lib/final needs in every program that paints for the eye. */
    private fun finish(p: Program, look: Look, raw: Boolean) {
        val s = look.post
        p["uPostA"].set(s.exposure, s.saturation, s.contrast, 0f)
        p["uRaw"].set(if (raw) 1f else 0f)
        p["uShake"].set(if (raw) 0f else frame.shakeX * s.shake, if (raw) 0f else frame.shakeY * s.shake)
    }

    /** Lets the driver meet the ways of drawing figures that this number does not need yet, on a single pixel. */
    private fun warm(look: Look, h: Int) {
        GLES30.glEnable(GLES30.GL_SCISSOR_TEST); GLES30.glScissor(0, 0, 1, 1)
        board.upload(vao); over()
        for (p in listOfNotNull(look.small, look.halo, look.digits)) figures(p, look, h, 1f, raw = false, 0f, look.reach)
        GLES30.glDisable(GLES30.GL_BLEND); GLES30.glDisable(GLES30.GL_SCISSOR_TEST)
    }

    private fun keyProgram(p: Program, look: Look, raw: Boolean, mask: Float): Program {
        val d = look.pad; val px = frame.data[2]
        p.use()
        finish(p, look, raw)
        p["uMask"].set(mask)
        p["uPad"].set(d.margin * px, d.sink * px, d.radius, d.hop)
        p["uPadB"].set(d.wide, d.flat, d.label, 0f)
        val lit = d.lit * look.post.waveLight
        p["uWaveLight"].set(wave[0] * lit, wave[1] * lit, wave[2] * lit, look.post.waveWidth)
        p["uCells"].set(0f, 0f)
        val g = look.labels
        p["uLabelGrid"].set(g.grid[0], g.grid[1], g.grid[2], g.grid[3])
        p["uLabelW"].set(g.widths)
        return p
    }

    private fun keys(look: Look, px: Float, raw: Boolean, mask: Float) {
        over()
        val p = keyProgram(look.keys, look, raw, mask)
        // For the glow every key is painted as it is, if it gives light; else their finished pictures will do there too.
        val all = mask > 0f || !frame.cached || (raw && look.glowing)
        p["uWhich"].set(-1f); p["uAt"].set(0f, 0f); p["uLinear"].set(0f); p.px.set(px); p["uAll"].set(if (all) 1f else 0f)
        if ('e' !in Dev.skip) drawKeys(p)
        if (all) return
        val c = keyProgram(look.cached ?: return, look, raw, mask)
        Gl.bind(Units.STAGE, cache.target.tex)
        c["uWhich"].set(-1f); c.px.set(px)
        if ('q' !in Dev.skip) drawKeys(c)
    }

    /** One quad a key, or a net of them while light runs over it: the light of a shock ring, or what the limit on flashes leaves (= is as wide as all its fields). */
    private fun drawKeys(p: Program) {
        if (!frame.ringing) { GLES30.glDrawArraysInstanced(GLES30.GL_TRIANGLE_STRIP, 0, 4, Frame.KEYS); return }
        p["uCells"].set(KEY_COLS.toFloat(), KEY_ROWS.toFloat())
        GLES30.glDrawArraysInstanced(GLES30.GL_TRIANGLES, 0, KEY_COLS * KEY_ROWS * 6, Frame.KEYS)
    }

    private fun figures(look: Look, h: Int, px: Float, raw: Boolean, mask: Float) {
        board.upload(vao)
        over()
        val dp = board.cap / frame.data[2]
        if (dp < Loader.SMALL_DP) {
            Gl.bind(Units.ATLAS, look.tiny.tex)
            figures(look.small, look, h, px, raw, mask, 0.16f)
            Gl.bind(Units.ATLAS, look.atlas.tex)
            return
        }
        if (look.halo != null && mask == 0f && dp >= Loader.HALO_DP && 'h' !in Dev.skip) { if (look.crisp) figures(look.halo, look, h, px, raw, mask, look.haloReach) else aura(look, px, raw) }
        figures(look.digits, look, h, px, raw, mask, look.reach)
    }

    private fun figures(p: Program, look: Look, h: Int, px: Float, raw: Boolean, mask: Float, reach: Float) {
        val t = look.type; val g = if (p === look.small) look.tiny else look.atlas
        p.use()
        p.px.set(px)
        finish(p, look, raw)
        if (p === look.small) { p["uTiny"].set(tinyInk[0], tinyInk[1], tinyInk[2], 1f); p["uRim"].set(tinyRim[0], tinyRim[1], tinyRim[2], tinyRim[3]) }
        p["uMask"].set(mask)
        p["uGrid"].set(g.grid[0], g.grid[1], g.grid[2], g.grid[3])
        p["uWidths"].set(g.widths)
        p["uType"].set(t.slant, GlyphAtlas.PAD, t.seconds, t.slam)
        p["uJag"].set(t.jag)
        p["uReach"].set(if (mask == CLEAR) GlyphAtlas.PAD else min(reach, GlyphAtlas.PAD))
        // Leaving figures go wherever they like; those that stay fade where a long number has been scrolled out of its box.
        val cut = t.pieces
        p["uEdge"].set(0f, 0f, 0f, 0f)
        p["uPieces"].set(cut?.get(0)?.toFloat() ?: 0f, cut?.get(1)?.toFloat() ?: 0f)
        if (mask != CLEAR) board.draw(true, if (cut == null) 0 else cut[0] * cut[1], vao)
        val b = state.layout?.number
        if (b != null && board.scrollMost > 0.0) {
            val e = board.cap * 1.3f
            p["uEdge"].set(h - b.bottom - board.cap * 0.2f, h - b.bottom + e, if (board.scrolled) h - b.top - e else h.toFloat(), if (board.scrolled) h - b.top + board.cap * 0.2f else h + 1f)
        }
        p["uPieces"].set(0f, 0f)
        board.draw(false, 0, vao)
    }

    /** Development: only what has to be read, white on black. */
    private fun signs(look: Look, h: Int) {
        GLES30.glClearColor(0f, 0f, 0f, 1f); GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
        keys(look, 1f, raw = false, 1f); figures(look, h, 1f, raw = false, 1f)
        GLES30.glDisable(GLES30.GL_BLEND)
    }

    private fun words(h: Int) {
        if ('t' in Dev.skip) return
        over()
        val l = programs.engine("label")
        l.use()
        l.px.set(1f)
        labels.draw(l, wordInk, wordDim, wordHalo, frame.sinceParty, frame.veil)
        GLES30.glDisable(GLES30.GL_BLEND)
    }

    /** How many of the particles of = are drawn: when it is pressed quickly there are as many as two rings have, not eight times
     *  as many. Fewer at once, and more again only when all is quiet: none appears in mid-air. */
    private var share = 1f
    private fun thin(dt: Float) {
        val rings = frame.underWay
        share = if (rings == 0) 1f else min(share, max(share - dt * 6f, (2.6f / rings).coerceIn(0.35f, 1f)))
    }

    /** Whether particles are to be seen just now. In a style's first frames all are drawn once, though there is nothing to see
     *  of them: the driver gets to know a program when it is first used, and that takes longer than a frame. */
    private fun drawn(s: Sprites): Boolean = count <= 2 || when (s.on) {
        On.ALWAYS -> true
        On.BOOM -> frame.sinceBoom < s.life || frame.ringing
        On.CLEAR -> frame.sinceClear < s.life
        On.PARTY -> frame.sinceParty < s.life
        On.TAP -> frame.sinceTap < s.life
        On.CHARGE -> frame.charging > 0.01f
    }

    private fun sprites(look: Look, layer: Layer, px: Float, raw: Boolean = true) {
        if ('x' in Dev.skip) return
        for (s in look.sprites) {
            if (s.layer != layer || !drawn(s)) continue
            val p = s.program
            p.use()
            p.px.set(px)
            p["uCount"].set(s.count.toFloat())
            if (layer == Layer.STAGE || layer == Layer.FRONT) finish(p, look, raw)
            if (s.blend == Blend.NONE) GLES30.glDisable(GLES30.GL_BLEND) else {
                GLES30.glEnable(GLES30.GL_BLEND)
                when (s.blend) {
                    Blend.ADD -> GLES30.glBlendFunc(GLES30.GL_ONE, GLES30.GL_ONE)
                    Blend.MULTIPLY -> GLES30.glBlendFunc(GLES30.GL_DST_COLOR, GLES30.GL_ZERO)
                    else -> GLES30.glBlendFunc(GLES30.GL_ONE, GLES30.GL_ONE_MINUS_SRC_ALPHA)
                }
            }
            val n = if (s.on == On.BOOM && !s.fixed) max(8, (s.count * share).toInt()).coerceAtMost(s.count) else s.count
            if (s.verts == 4) GLES30.glDrawArraysInstanced(GLES30.GL_TRIANGLE_STRIP, 0, 4, n) else GLES30.glDrawArraysInstanced(GLES30.GL_TRIANGLES, 0, s.verts, n)
            GLES30.glDisable(GLES30.GL_BLEND)
        }
    }

    // ---- colours --------------------------------------------------------------------------------------------------

    private var colorsFrom: Style? = null
    private fun colors() { val s = style ?: return; colorsOf(s) }
    private fun colorsOf(s: Style) {
        if (s !== colorsFrom) {
            colorsFrom = s
            linear(s.base, base); base[3] = if (s.light) 1f else 0f; linear(s.accent, accent); linear(s.ink, ink)
            // Words go straight to the screen, which wants linear light, or colours as they are written if it cannot encode them.
            for ((c, out) in arrayOf(s.ink to wordInk, s.dim to wordDim, s.halo to wordHalo)) if (egl.srgb) linear(c, out) else argb(c, out)
        }
        frame.put(Frame.BASE, base[0], base[1], base[2], base[3])
        frame.put(Frame.ACCENT, accent[0], accent[1], accent[2], frame.data[Frame.ACCENT * 4 + 3])
        frame.put(Frame.INK, ink[0], ink[1], ink[2], 1f)
    }
    private fun argb(c: Long, out: FloatArray) { out[3] = ((c shr 24) and 255) / 255f; out[0] = ((c shr 16) and 255) / 255f; out[1] = ((c shr 8) and 255) / 255f; out[2] = (c and 255) / 255f }
    private fun linear(c: Long, out: FloatArray) { argb(c, out); for (i in 0..2) out[i] = if (out[i] <= 0.04045f) out[i] / 12.92f else ((out[i] + 0.055f) / 1.055f).toDouble().pow(2.4).toFloat() }

    /** The surface goes; until the next one there is no context to call. */
    fun detached() = fences.forget()
    /** The scene was away: no long first step, nothing to catch up with. */
    fun resumed() { lastNs = 0L; intervalMs = 0f; fences.forget(); timer.reset(); frame.settle(); limiter.reset() }

    /** The context is dead: what it held goes with it. */
    fun abandon() { loader.stop(abandon = true); labels.abandon() }

    fun release() {
        loader.stop()
        for (l in kept.values) l.release()
        kept.clear()
        cur?.takeIf { it.key.plain }?.release()
        cur = null
        cache.release(); board.release(); labels.release(); bloom.release(); limiter.release(); meter.release(); pulse.release()
        for (t in arrayOf(backA, backB, scene, small, calm, aura, frozen, frostA, frostB, yardstick)) t.release()
    }

    private companion object {
        const val KEEP = 3
        /** For uMask (lib/final.glsl). */
        const val CLEAR = 2f
        const val ALL = "all"
        /** Cells of a key's net: = is four keys wide, and for it they are as fine as they have to be. */
        const val KEY_COLS = 12; const val KEY_ROWS = 5
        val BACKBUFFER = intArrayOf(GLES30.GL_COLOR)
        val PLAIN_PAD = PadSpec(null)
        /** Largest scale of the world and shorter side per quality. */
        val MOST = floatArrayOf(0.5f, 0.7f, 0.85f, 1f)
        val MAX_SHORT = floatArrayOf(540f, 760f, 1080f, 1440f)
    }
}
