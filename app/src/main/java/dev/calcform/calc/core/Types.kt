package dev.calcform.calc.core

/**
 * The styles, in the order of the gallery. Names are stored on phones and never change; new ones are appended.
 * Everything about a style is in its one file, assets/shaders/styles/<name in lower case>.glsl.
 */
enum class StyleId {
    CANDY, SUPERNOVA, FROST, COMIC,
    MAGMA, NEON, BRICKS, DEEP_SEA, SLIME,
    CHROME, GOLD, ARCADE, PARTY, STORM,
    PAPER, HOLO, COCKPIT, CHALK, STEAM, FIREWORKS,
    STAINED_GLASS, DISCO, PLASMA, BEACH;

    val file: String get() = "shaders/styles/${name.lowercase()}.glsl"

    companion object {
        fun of(name: String?): StyleId? = entries.firstOrNull { it.name.equals(name, ignoreCase = true) }
    }
}

/** Shader detail, how many particles, and the highest scale of the world. The adaptive scale works below it. */
enum class Quality { LOW, MEDIUM, HIGH, ULTRA }

/** What can be heard and felt; every style voices them with its own instruments. */
enum class Cue {
    /** Ten digits on a scale of five notes: any order sounds good. */
    DIGIT, OPERATOR, FUNCTION, BACK,
    /** Rises with the combo. */
    EQUALS, CLEAR,
    /** A new name of size: million, billion ... */
    CELEBRATE,
    /** Soft: nothing to do, or not possible. */
    NO,
    OPEN, CLOSE, TOGGLE, STYLE,
}
