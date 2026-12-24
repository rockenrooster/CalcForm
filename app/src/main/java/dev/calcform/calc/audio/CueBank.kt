package dev.calcform.calc.audio

import android.os.Process
import android.util.Log
import dev.calcform.calc.core.Cue
import dev.calcform.calc.core.StyleId
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicReferenceArray

/**
 * Finished samples of the current style's kit. [load] renders them on two background threads, the ones that are needed first
 * first; until one is ready the last style's is heard. Finished sets are kept on disk ([dir]), so the styles used lately are
 * ready at once. [pick] may be called from any thread.
 */
internal class CueBank(private val sr: Float, private val dir: File?) {
    private class CueSet(val style: StyleId, val recipe: String) { val cues = AtomicReferenceArray<CueSample>(COUNT) }

    @Volatile private var current: CueSet? = null
    @Volatile private var previous: CueSet? = null
    private val generation = AtomicInteger()
    private val turn = AtomicInteger()
    private val exec: ExecutorService = Executors.newFixedThreadPool(2) { r -> Thread({ Process.setThreadPriority(Process.THREAD_PRIORITY_LESS_FAVORABLE * 4); r.run() }, "calcform-cues").apply { isDaemon = true } }

    /** [recipe]: the words of the kit, part of the name it is stored under. [ready] is called as soon as the figures can be heard. */
    fun load(style: StyleId, recipe: String, kit: KitSpec, ready: () -> Unit = {}) {
        if (current?.style == style && current?.recipe == recipe) return
        val gen = generation.incrementAndGet()
        exec.execute {
            if (generation.get() != gen) return@execute
            val set = CueSet(style, recipe)
            val t0 = System.nanoTime()
            if (read(set)) { current = set; previous = null; ready(); return@execute }
            // The old set stays reachable sample by sample while the new one grows.
            current?.let { if (it.cues.get(index(Cue.DIGIT, 1)) != null) previous = it }
            current = set
            val next = AtomicInteger(); val done = AtomicInteger()
            val work = Runnable {
                val voice = KitVoice(kit, sr); val rng = Rng()
                while (generation.get() == gen) {
                    val k = next.getAndIncrement(); if (k >= CueLevels.order.size) break
                    val (cue, v) = CueLevels.order[k]
                    // A broken recipe must never take the app down; the cue simply stays silent.
                    try { set.cues.set(index(cue, v), voice.render(cue, v, rng)) } catch (t: Throwable) { Log.e(TAG, "$style $cue", t) }
                    val n = done.incrementAndGet()
                    if (n == 14) ready()
                    if (n == CueLevels.order.size && generation.get() == gen) { previous = null; Log.i(TAG, "$style rendered in ${(System.nanoTime() - t0) / 1_000_000} ms"); write(set) }
                }
            }
            exec.execute(work); work.run()
        }
    }

    /** [variant] < 0: another one than last time. */
    fun pick(cue: Cue, variant: Int): CueSample? {
        val n = CueLevels.variants(cue)
        val i = index(cue, if (variant < 0) (turn.getAndIncrement() and 0xFFFF) % n else variant.coerceIn(0, n - 1))
        current?.cues?.get(i)?.let { return it }; previous?.cues?.get(i)?.let { return it }
        // Not rendered yet: the nearest below it rather than the first, or = would fall back to the bottom of its climb.
        for (k in i - 1 downTo index(cue, 0)) current?.cues?.get(k)?.let { return it }
        return null
    }

    private fun file(set: CueSet) = dir?.let { File(it, "${set.style.name.lowercase()}-${sr.toInt()}-$VERSION-${Integer.toHexString(set.recipe.hashCode())}.pcm") }

    private fun read(set: CueSet): Boolean = try {
        val f = file(set)
        if (f == null || !f.exists()) false else RandomAccessFile(f, "r").use { io ->
            val b = ByteBuffer.allocate(io.length().toInt()).order(ByteOrder.LITTLE_ENDIAN)
            io.readFully(b.array())
            if (b.int != MAGIC || b.int != COUNT) false else {
                for (i in 0 until COUNT) { val frames = b.int; if (frames == 0) continue; val d = ShortArray(frames * 2); b.asShortBuffer().get(d); b.position(b.position() + d.size * 2); set.cues.set(i, CueSample(d, frames)) }
                f.setLastModified(System.currentTimeMillis())
                true
            }
        }
    } catch (t: Throwable) { Log.w(TAG, "stored cues unusable", t); false }

    private fun write(set: CueSet) {
        val f = file(set) ?: return
        try {
            f.parentFile?.mkdirs()
            // Older versions and the styles not heard for longest go.
            f.parentFile?.listFiles()?.sortedByDescending { it.lastModified() }?.forEachIndexed { i, old -> if (i >= KEEP - 1 || "-$VERSION-" !in old.name) old.delete() }
            val tmp = File(f.path + ".new")
            RandomAccessFile(tmp, "rw").use { io ->
                io.setLength(0)
                io.write(ByteBuffer.allocate(8).order(ByteOrder.LITTLE_ENDIAN).putInt(MAGIC).putInt(COUNT).array())
                for (i in 0 until COUNT) {
                    val s = set.cues.get(i); if (s == null) { io.write(ByteArray(4)); continue }
                    val b = ByteBuffer.allocate(4 + s.data.size * 2).order(ByteOrder.LITTLE_ENDIAN).putInt(s.frames); b.asShortBuffer().put(s.data); io.write(b.array())
                }
            }
            tmp.renameTo(f)
        } catch (t: Throwable) { Log.w(TAG, "cues not stored", t) }
    }

    private companion object {
        const val TAG = "CalcForm.Sound"
        const val MAGIC = 0x43464B31
        /** Raise when any instrument sounds different, so stored sets are made anew (a changed recipe does that by itself). */
        const val VERSION = 3
        const val KEEP = 5
        val FIRST = IntArray(Cue.entries.size).also { var n = 0; for (c in Cue.entries) { it[c.ordinal] = n; n += CueLevels.variants(c) } }
        val COUNT = Cue.entries.sumOf { CueLevels.variants(it) }
        fun index(c: Cue, v: Int) = FIRST[c.ordinal] + v
    }
}
