package dev.calcform.calc.engine

import android.content.Context
import android.opengl.GLES30
import android.util.Log
import java.io.File
import java.nio.ByteBuffer
import java.security.MessageDigest

/** Fixed texture units: every program's samplers are bound to these by name when it is linked. */
internal object Units {
    const val NOISE = 0      // uNoise: 256 px white noise, repeat
    const val FBM = 1        // uFbm: tileable cloud (r, g), ridged (b), billow (a) noise
    const val ATLAS = 2      // uAtlas: the figures of the number, as distances
    const val LABELS = 3     // uLabels: the signs on the keys, one cell per key, as distances
    const val BACK = 4       // uBack: the style's soft pass
    const val PREV = 5       // uPrev: the same, one frame ago
    const val SCENE = 6      // uScene: the world, without keys and figures
    const val FROST = 7      // uFrost: the world, blurred, for glass keys
    const val BLOOM = 8      // uBloom
    const val SRC = 9        // uSrc: whatever an engine pass reads
    const val STAGE = 10     // uStage: a small copy of all that is seen, for glow and the limit on flashes; uKeyCache: finished keys; uCalm: where particles keep clear
    const val LIMIT = 11     // uLimit: what the flash limit leaves of the light, 4 x 8
    const val BAKE0 = 12     // b_<name>: the style's bakes, in file order

    fun of(name: String): Int = when (name) {
        "uNoise" -> NOISE; "uFbm" -> FBM; "uAtlas" -> ATLAS; "uLabels" -> LABELS; "uBack" -> BACK; "uPrev" -> PREV
        "uScene" -> SCENE; "uFrost" -> FROST; "uBloom" -> BLOOM; "uSrc" -> SRC; "uStage", "uKeyCache", "uCalm" -> STAGE; "uLimit" -> LIMIT
        else -> -1
    }
}

/** A uniform of a program and what it holds: the driver is only told what has changed, which is most of the time nothing. */
internal class Uniform(private val at: Int) {
    private var x = Float.NaN; private var y = Float.NaN; private var z = Float.NaN; private var w = Float.NaN
    private var array: FloatArray? = null
    fun set(a: Float) { if (a != x) { x = a; if (at >= 0) GLES30.glUniform1f(at, a) } }
    fun set(a: Float, b: Float) { if (a != x || b != y) { x = a; y = b; if (at >= 0) GLES30.glUniform2f(at, a, b) } }
    fun set(a: Float, b: Float, c: Float, d: Float) { if (a != x || b != y || c != z || d != w) { x = a; y = b; z = c; w = d; if (at >= 0) GLES30.glUniform4f(at, a, b, c, d) } }
    /** [v] itself never changes: another array means other values. */
    fun set(v: FloatArray) { if (v !== array) { array = v; if (at >= 0) GLES30.glUniform1fv(at, v.size, v, 0) } }
}

/** A linked program and its uniforms. */
internal class Program(val id: Int, val label: String) {
    private val uniforms = HashMap<String, Uniform>()
    operator fun get(name: String): Uniform = uniforms.getOrPut(name) { Uniform(GLES30.glGetUniformLocation(id, name)) }
    /** Screen pixels per target pixel. */
    val px = this["uPx"]
    /** General parameters of engine passes. */
    val a = this["uA"]
    val b = this["uB"]
    val c = this["uC"]
    fun use() = GLES30.glUseProgram(id)
    fun release() = GLES30.glDeleteProgram(id)
}

/** Shader and data text: assets, or (development builds) a newer copy pushed to the app's external files. */
internal class Sources(private val context: Context) {
    private val override: File? = if (Dev.on) context.getExternalFilesDir("dev") else null

    /** Development: files pushed into a folder. */
    fun pushed(path: String): List<String> = override?.let { File(it, path).list()?.toList() } ?: emptyList()

    fun text(path: String): String {
        override?.let { File(it, path) }?.takeIf { it.isFile }?.let { return it.readText() }
        return context.assets.open(path).use { it.readBytes().decodeToString() }
    }
}

/** Assembles, compiles and links programs; keeps the driver's binaries on disk so that only the first start compiles. */
internal class Programs(private val context: Context, val sources: Sources, /** The shaders encode for the screen, because its buffer does not. */ private val encode: Boolean) {
    private val dir = File(context.cacheDir, "gl2")
    private val driver = "${GLES30.glGetString(GLES30.GL_RENDERER)}|${GLES30.glGetString(GLES30.GL_VERSION)}"
    private val binaries = Gl.int(GLES30.GL_NUM_PROGRAM_BINARY_FORMATS) > 0
    private val engine = HashMap<String, Program>()
    private val libs = HashMap<String, String>()
    /** Milliseconds spent compiling (not loading binaries) since the last reset. */
    var compileMs = 0L

    /** After a hot reload. */
    fun forgetSources() { libs.clear(); for (p in engine.values) p.release(); engine.clear() }

    private fun lib(name: String): String = libs.getOrPut(name) { sources.text("shaders/lib/$name.glsl") }

    /** An engine program: shaders/engine/<name>.glsl with a `//@vert` and a `//@frag` part (or only a fragment). [defines]: what lib/final.glsl is told of the style. */
    fun engine(name: String, defines: String = ""): Program = engine.getOrPut(if (defines.isEmpty()) name else name + defines) {
        val fin = if (name in TONED) defines + include("final") else ""
        val parts = Sections.split(sources.text("shaders/engine/$name.glsl"))
        val head = parts.firstOrNull { it.kind == "" }?.code ?: ""
        val vert = parts.firstOrNull { it.kind == "vert" }?.code
        val frag = parts.first { it.kind == "frag" }.code
        build("engine/$name", vert?.let { vertexHead(3) + fin + head + it } ?: fullscreen(), fragmentHead(3) + fin + head + frag)
            ?: error("engine shader $name does not compile")
    }

    fun vertexHead(quality: Int) = "#version 300 es\n#define VERTEX 1\n#define QUALITY $quality\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\n" + lib("frame") + "\n" + lib("core") + "\n"
    fun fragmentHead(quality: Int) = "#version 300 es\n#define FRAGMENT 1\n${if (encode) "#define ENCODE 1\n" else ""}#define QUALITY $quality\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\n" + lib("frame") + "\n" + lib("core") + "\n"
    /** Development builds can show nothing but the figures and signs (scripts/contrast.py). */
    val dev: String = if (Dev.on) "#define DEV 1\n" else ""
    fun include(name: String) = lib(name) + "\n"
    fun fullscreen(head: String = "#version 300 es\n", first: String = "") = head + "void main() { $first vec2 p = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2); gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0); }\n"

    /** Null (logged) when it does not compile or link. [bakes]: names of the world's bakes in unit order. */
    fun build(label: String, vs: String, fs: String, bakes: List<String> = emptyList()): Program? {
        val key = sha(vs + "\u0000" + fs)
        val file = File(dir, key)
        var id = load(file)
        if (id == 0) {
            val t0 = System.nanoTime()
            val v = compile(GLES30.GL_VERTEX_SHADER, vs, "$label.vert")
            val f = if (v != 0) compile(GLES30.GL_FRAGMENT_SHADER, fs, "$label.frag") else 0
            if (v == 0 || f == 0) { if (v != 0) GLES30.glDeleteShader(v); return null }
            id = GLES30.glCreateProgram()
            GLES30.glAttachShader(id, v)
            GLES30.glAttachShader(id, f)
            if (binaries) GLES30.glProgramParameteri(id, GLES30.GL_PROGRAM_BINARY_RETRIEVABLE_HINT, 1)
            GLES30.glLinkProgram(id)
            GLES30.glDeleteShader(v)
            GLES30.glDeleteShader(f)
            if (Gl.programInt(id, GLES30.GL_LINK_STATUS) == 0) {
                Log.e(Gl.TAG, "$label: link failed\n${GLES30.glGetProgramInfoLog(id)}")
                GLES30.glDeleteProgram(id)
                return null
            }
            compileMs += (System.nanoTime() - t0) / 1_000_000
            save(id, file)
        }
        val block = GLES30.glGetUniformBlockIndex(id, "Frame")
        if (block != GLES30.GL_INVALID_INDEX) GLES30.glUniformBlockBinding(id, block, 0)
        GLES30.glUseProgram(id)
        val n = Gl.programInt(id, GLES30.GL_ACTIVE_UNIFORMS)
        // Into a buffer of our own: the variant that returns a String trusts a maximum length some drivers get wrong.
        val size = IntArray(1); val type = IntArray(1); val length = IntArray(1); val chars = ByteArray(128)
        for (i in 0 until n) {
            GLES30.glGetActiveUniform(id, i, chars.size, length, 0, size, 0, type, 0, chars, 0)
            val name = String(chars, 0, length[0].coerceIn(0, chars.size), Charsets.US_ASCII)
            if (type[0] != GLES30.GL_SAMPLER_2D) continue
            val unit = if (name.startsWith("b_")) bakes.indexOf(name.substring(2)).let { if (it < 0) -1 else Units.BAKE0 + it } else Units.of(name)
            if (unit < 0) Log.w(Gl.TAG, "$label: no texture unit for $name") else GLES30.glUniform1i(GLES30.glGetUniformLocation(id, name), unit)
        }
        GLES30.glUseProgram(0)
        return Program(id, label)
    }

    private companion object {
        /** Engine passes that work with what the screen will show: lib/final comes before them. */
        val TONED = setOf("ground", "meter", "limit", "aura")
        /** Binaries kept on disk. All styles together have about 600 programs, and 600 more at the quality a warm phone falls back to. */
        const val MOST = 1500
        const val ENOUGH = 1250
    }

    private fun compile(type: Int, src: String, label: String): Int {
        val s = GLES30.glCreateShader(type)
        GLES30.glShaderSource(s, src)
        GLES30.glCompileShader(s)
        if (Gl.shaderOk(s)) return s
        Log.e(Gl.TAG, "$label: compile failed\n${GLES30.glGetShaderInfoLog(s)}")
        GLES30.glDeleteShader(s)
        return 0
    }

    private fun load(file: File): Int {
        if (!binaries || !file.isFile) return 0
        try {
            val bytes = file.readBytes()
            if (bytes.size > 8) {
                val buf = Gl.direct(bytes.size)
                buf.put(bytes).position(0)
                val format = buf.int
                val id = GLES30.glCreateProgram()
                GLES30.glProgramBinary(id, format, buf.slice(), bytes.size - 4)
                if (Gl.programInt(id, GLES30.GL_LINK_STATUS) != 0) { file.setLastModified(System.currentTimeMillis()); return id }
                GLES30.glDeleteProgram(id)
                while (GLES30.glGetError() != GLES30.GL_NO_ERROR) Unit
            }
        } catch (t: Throwable) {
            Log.w(Gl.TAG, "discarding an unreadable program binary", t)
        }
        file.delete()
        return 0
    }

    private fun save(id: Int, file: File) {
        if (!binaries) return
        try {
            val len = Gl.programInt(id, GLES30.GL_PROGRAM_BINARY_LENGTH)
            if (len <= 0) return
            val buf: ByteBuffer = Gl.direct(len)
            val size = IntArray(1); val format = IntArray(1)
            GLES30.glGetProgramBinary(id, len, size, 0, format, 0, buf)
            if (GLES30.glGetError() != GLES30.GL_NO_ERROR || size[0] <= 0) return
            val bytes = ByteArray(size[0] + 4)
            Gl.direct(4).apply { putInt(format[0]); position(0) }.get(bytes, 0, 4)
            buf.position(0)
            buf.get(bytes, 4, size[0])
            dir.mkdirs()
            val tmp = File(dir, file.name + ".tmp" + Thread.currentThread().id)
            tmp.writeBytes(bytes)
            if (!tmp.renameTo(file)) tmp.delete()
            trim()
        } catch (t: Throwable) {
            Log.w(Gl.TAG, "program binary not saved", t)
        }
    }

    /** Old binaries (other app versions, edited shaders) go, least recently used first. */
    private fun trim() {
        val all = dir.listFiles() ?: return
        if (all.size <= MOST) return
        all.sortBy { it.lastModified() }
        for (i in 0 until all.size - ENOUGH) all[i].delete()
    }

    private fun sha(src: String): String {
        val d = MessageDigest.getInstance("SHA-1").digest((driver + "\u0000" + src).toByteArray())
        val sb = StringBuilder(40)
        for (b in d) { sb.append(Character.forDigit((b.toInt() shr 4) and 15, 16)); sb.append(Character.forDigit(b.toInt() and 15, 16)) }
        return sb.toString()
    }
}

/** A part of a shader file: `//@kind name key=value key="several words" ...` up to the next such line. The part before the first has kind "". */
internal class Section(val kind: String, val name: String, val args: Map<String, String>, val code: String, val line: Int) {
    fun float(key: String, or: Float) = args[key]?.toFloatOrNull() ?: or
    fun int(key: String, or: Int) = args[key]?.toIntOrNull() ?: or
    /** The code with its line numbers as in the file, for readable compiler messages. */
    val numbered: String get() = "#line $line\n$code"
}

internal object Sections {
    /** What stands between spaces; quotes hold several words together. */
    private val WORD = Regex("(?:[^\\s\"]|\"[^\"]*\")+")

    private val COLOUR = Regex("#([0-9a-fA-F]{6})\\b")
    /** `#FF8800` in shader code means that colour, linear: a constant no compiler has to work out. */
    private fun colours(code: String): String = COLOUR.replace(code) { m ->
        val c = m.groupValues[1].toInt(16)
        fun f(sh: Int): String { val x = ((c shr sh) and 255) / 255.0; return "%.5f".format(java.util.Locale.US, if (x <= 0.04045) x / 12.92 else Math.pow((x + 0.055) / 1.055, 2.4)) }
        "vec3(${f(16)}, ${f(8)}, ${f(0)})"
    }

    /** Only the first section of this kind: for what the gallery wants to know about a style without reading all of it. */
    fun first(text: String, kind: String): Section? {
        val at = if (text.startsWith("//@$kind ")) 0 else text.indexOf("\n//@$kind ").let { if (it < 0) return null else it + 1 }
        return split(text.substring(at, text.indexOf('\n', at).let { if (it < 0) text.length else it })).firstOrNull()
    }

    fun split(text: String): List<Section> {
        val out = ArrayList<Section>()
        var kind = ""; var name = ""; var args: Map<String, String> = emptyMap()
        val code = StringBuilder()
        var start = 1
        var n = 0
        fun flush() { if (kind != "" || code.isNotBlank()) out.add(Section(kind, name, args, colours(code.toString()), start)); code.setLength(0) }
        for (l in text.lineSequence()) {
            n++
            if (l.startsWith("//@")) {
                flush()
                val t = WORD.findAll(l.substring(3)).map { it.value.replace("\"", "") }.toList()
                kind = t[0]
                name = t.getOrNull(1)?.takeIf { '=' !in it } ?: ""
                args = t.drop(1).filter { '=' in it }.associate { it.substringBefore('=') to it.substringAfter('=') }
                start = n + 1
            } else code.append(l).append('\n')
        }
        flush()
        return out
    }
}
