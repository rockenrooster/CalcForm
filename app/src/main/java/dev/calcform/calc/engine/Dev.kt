package dev.calcform.calc.engine

import dev.calcform.calc.BuildConfig

/** Development switches (debug and staging builds; set by dev/DevReceiver). In a release they are never touched. */
internal object Dev {
    val on: Boolean = BuildConfig.DEV
    /** Goes up to make every scene reload its shaders. */
    @Volatile var reload = 0
    /** Fixed scale of the world, 0 = adaptive. */
    @Volatile var scale = 0f
    /** Log frame rate, GPU time and flashes every few seconds. */
    @Volatile var stats = false
    /** GPU time of every pass: only to compare them. Each question cuts a pass in two on a tiling GPU, and the frame takes twice as long. */
    @Volatile var passes = false
    @Volatile var time = false
    @Volatile var flashes = false
    /** With [flashes]: writes down, frame by frame, how bright every field was and what the limit thought (files/dev/flashes.csv). Slow: for the emulator. */
    @Volatile var trace = false
    /** > 0: every frame is drawn so many times over and waited for: what it costs with the GPU at full speed. */
    @Volatile var bench = 0
    /** Parts of the frame to leave out, to see what each costs (letters, see Renderer). */
    @Volatile var skip = ""
    /** Tilt for screenshots; NaN = the sensor. */
    @Volatile var tiltX = Float.NaN
    @Volatile var tiltY = Float.NaN
    /** Only the figures and the key labels, white on black, for scripts/contrast.py. */
    @Volatile var labels = false
    /** The clock stops so many seconds after the next = ([STOP_EQUALS]), AC ([STOP_CLEAR]) or party; NaN = it runs. */
    @Volatile var stopAfter = Float.NaN
    @Volatile var stopOn = 0
    /** The clock stands still. */
    @Volatile var frozen = false

    const val STOP_EQUALS = 1
    const val STOP_CLEAR = 2
    const val STOP_PARTY = 3
    const val STOP_TYPED = 4
}
