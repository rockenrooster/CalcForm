package dev.calcform.calc.math

import java.io.BufferedInputStream
import java.io.BufferedOutputStream
import java.io.DataInputStream
import java.io.DataOutputStream
import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.nio.file.Files
import java.nio.file.StandardCopyOption

/** A finished key press and what there is to say about its number. Made on the calculating thread. Immutable. */
class Answer(
    val sheet: Sheet,
    /** The number in words, "" when words do not fit it. */
    val name: String,
    val fact: String?,
    /** Digits before the point that this key added (negative: took away). */
    val grew: Long,
    /** A name of size nobody has seen since AC, for a celebration: [Names.banner]. 0 = nothing new. */
    val reached: Int,
    /** Counts up with every answer. */
    val serial: Int,
)

/**
 * The calculator on a thread of its own, so that neither the finger nor the picture ever waits for a long sum. [hand] gets
 * every answer in order, on that thread. The number is kept in [file] whenever nobody has pressed anything for a moment.
 */
class Worker(private val file: File?, digits: () -> Int = { 16 }, private val hand: (Answer) -> Unit) {
    private enum class Job { KEY, PUT, REFRESH, SAVE, QUIT }

    private val calculator = Calculator(digits)
    @Suppress("PLATFORM_CLASS_MAPPED_TO_KOTLIN") private val lock = Object()
    // ---- all guarded by lock ----
    private val waiting = ArrayDeque<Key>()
    private var key = Key.CLEAR
    private var given: Num? = null
    private var refresh = false
    private var unsaved = false
    /** The number is so long that a sum with it can be felt. */
    private var heavy = false
    private var hurry = false
    private var quit = false

    /** When the sum that is running began (System.nanoTime), 0 = none is. */
    @Volatile var since = 0L; private set
    /** How long the last key took to work out, ms. */
    @Volatile var took = 0f; private set

    // ---- calculating thread only ----
    private var best = 0
    private var before = Shown.ZERO
    private var serial = 0

    private val thread = Thread(null, ::loop, "cf-math", 1L shl 20).apply { isDaemon = true; priority = Thread.NORM_PRIORITY - 1 }

    fun start() = apply { thread.start() }

    /**
     * False: the sums take their time and enough presses are waiting already, this one is not taken (or the number would go on
     * growing long after the finger has left). AC always is, and ends the running sum. Keys that wait only because the phone is busy
     * with something else are all taken: a lost digit would be a wrong answer.
     */
    fun press(k: Key): Boolean = synchronized(lock) {
        if (k == Key.CLEAR) { waiting.clear(); heavy = false; if (since != 0L) Work.stop = true }
        else if (waiting.size >= MOST && (heavy || since != 0L && System.nanoTime() - since > LONG)) return false
        waiting.addLast(k)
        lock.notifyAll()
        true
    }

    /** Presses that have not been worked out yet, the running one included. */
    val pending: Int get() = synchronized(lock) { waiting.size + if (since != 0L) 1 else 0 }

    /** The number should be shown afresh (another number of digits). */
    fun refresh() = synchronized(lock) { refresh = true; lock.notifyAll() }

    /** Development: starts afresh with this number. */
    fun put(x: Num) = synchronized(lock) { given = x; lock.notifyAll() }

    /** The app is leaving the screen: keep the number now. */
    fun flush() = synchronized(lock) { hurry = true; lock.notifyAll() }

    fun close() { synchronized(lock) { quit = true; if (since != 0L) Work.stop = true; lock.notifyAll() } }

    private fun next(): Job = synchronized(lock) {
        since = 0L
        val due = System.nanoTime() + IDLE
        while (true) {
            if (quit) return Job.QUIT
            if (waiting.isNotEmpty()) { key = waiting.removeFirst(); Work.stop = false; since = System.nanoTime(); return Job.KEY }
            if (given != null) return Job.PUT
            if (refresh) { refresh = false; return Job.REFRESH }
            if (!unsaved) { hurry = false; lock.wait(); continue }
            val left = due - System.nanoTime()
            if (left <= 0 || hurry) { hurry = false; return Job.SAVE }
            lock.wait(left / 1_000_000 + 1)
        }
        @Suppress("UNREACHABLE_CODE") Job.QUIT
    }

    private fun loop() {
        answer(load())
        while (true) {
            when (next()) {
                Job.QUIT -> return
                Job.KEY -> { val t0 = System.nanoTime(); val s = try { calculator.press(key) } catch (_: Stopped) { continue }; took = (System.nanoTime() - t0) / 1e6f; synchronized(lock) { unsaved = true }; answer(s) }
                Job.PUT -> answer(calculator.put(synchronized(lock) { given!!.also { given = null; unsaved = true } }))
                Job.REFRESH -> answer(calculator.refresh())
                Job.SAVE -> save()
            }
        }
    }

    private fun answer(s: Sheet) {
        val now = s.shown
        synchronized(lock) { heavy = now.count > HEAVY && Key.CLEAR !in waiting }
        if (s.key == Key.CLEAR) best = 0
        val size = Names.size(now)
        // Only results are celebrated: typing a one and six noughts is no feat, but it counts as seen.
        val reached = if (s.did == Did.SOLVED && size > best) size else 0
        best = maxOf(best, size)
        val grew = now.whole - before.whole
        before = now
        hand(Answer(s, Names.of(now), Facts.of(now), grew, reached, ++serial))
    }

    private fun load(): Sheet {
        val f = file?.takeIf { it.isFile } ?: return calculator.restore(null)
        return try { DataInputStream(BufferedInputStream(f.inputStream(), 1 shl 16)).use { calculator.restore(it) } } catch (_: IOException) { calculator.restore(null) }
    }

    private fun save() {
        val f = file
        // Any key goes first: a long number takes a while to write, and is written when they have stopped again.
        val done = f == null || try {
            val part = File(f.path + ".part")
            val whole = FileOutputStream(part).use { raw ->
                val out = DataOutputStream(BufferedOutputStream(raw, 1 shl 16))
                calculator.save(out) { synchronized(lock) { waiting.isEmpty() } }.also { out.flush(); if (it) raw.fd.sync() }
            }
            if (whole) Files.move(part.toPath(), f.toPath(), StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE) else part.delete()
            whole
        } catch (_: IOException) { true /* a full disk: nothing to be done until the number changes */ }
        if (done) synchronized(lock) { unsaved = false }
    }

    companion object {
        /** Presses that may wait behind a long sum. */
        const val MOST = 3
        /** Digits: with less, no sum takes a hundredth of a second. */
        const val HEAVY = 20_000L
        /** What has been running for so long is a long sum, whatever the number on the screen (the other one may be the long one). */
        const val LONG = 1_000_000_000L
        /** So long after the last key the number is saved. */
        private const val IDLE = 600_000_000L
    }
}
