# What a style sounds and feels like

Two lines at the top of its file. All sounds are rendered ahead (`KitVoice`), kept in `cacheDir/cues` and mixed on a low-latency thread.
A changed recipe makes its samples anew by itself; raise `CueBank.VERSION` when an *instrument* changes.

```
//@sound key=C4 scale=penta room=small hall=studio wet=.14 wetbig=.24 digits="…" operator="…" function="…" back="…" equals="…" clear="…" party="…" no="…"
//@touch digits="tick .45" operator="click .5" equals="rise .4, click 1 @5, tick .7 @50" …
```

- `scale`: five notes, so that any order sounds good: `penta minor yo hira dorian lydian blues sus fifths`.
- `room` (small sounds) and `hall` (= , AC, party): `none box tile small studio hall cave ice church space water street`; `wet`, `wetbig` how much.
- The whole kit: `lowpass= highpass= drive= crush=<bits> hold=<samples>`.

A recipe is layers between bars: `boing o=-1 v=.5 | marimba n=0,2,4,5 every=.055 w=.6 | pop x=8 every=.045 rise=1 from=3`.

| | |
|---|---|
| `at` | seconds until it begins |
| `n=0,2,4` `every` | steps of the scale, one after the other |
| `x` `rise` | so many times, each so many steps higher |
| `o` | octaves up or down |
| `v` `fade` `d` `b` | loudness (`fade`: of the last against the first), length, brightness |
| `p` `w` `j` | place left to right, spread, looseness in time and level |
| `f` `to` | a frequency instead of a note (follows the key a little, `track=.35`); where a slide ends |
| `from` | only from this level of the combo on (0 to 7) |
| `follow=0` | does not follow the key or the combo |

Digits play step 0 to 9 of the scale, operators 0 to 3. `=` rises a step with every press of the combo, without end: after eight levels, in which
the `from=` layers join in, five more go round and round, each with two voices an octave apart, the upper one fading out while the lower one
comes in (`CueLevels.voices`; Shepard's scale). No press sounds like the one before, however unevenly the number grows (`Climb`).

Instruments. Pitched: `marimba kalimba celesta tine bell gong glass handpan string epiano fm(ratio index) pluck(q) organ choir flute bowed furin ping
whale waterphone swell pad sine triangle square liquid bubble block bamboo anvil boing pop horn squeak servo glide(by) zap(rough)`.
Struck and rubbed: `thump(drop) kick snare hat clap taiko punch latch(weight) relay flap ratchet tapeclick snip typebar snap coin(pitch) chalk drop(size)`.
Noise: `boom rumble crackle(count) noise(hp lp shape) hiss rustle(density) whoosh(q peak) brush flutter(count) sparkle(count) ignite ice shatter(count)
squelch surf(peak) gull(count) whistle`. All in `audio/Instruments*.kt`; `KitVoice.sound` says what each understands.

Vibration: `tick click rise swell fall` (Android 11), `thud low spin` (12; replaced by the closest before that), how strong, `@ms` after the last one.
A motor that can only be on or off gets longer or shorter pulses instead (`Haptics.pulses`).

Loudness: every cue is levelled by its loudest 50 ms above 400 Hz, which is what a phone's speaker makes of it (`CueLevels.loud`), so styles
are equally loud. Deep notes that would clip on the way there are pressed down softly (`Bus.toSample`), by 12 dB at most. `CF_AUDIO_DIR=<dir>` with the unit tests writes WAV files and a table; `scripts/listen.py` draws them.

Measured on the Moto: a sound leaves 37 ms after it was asked for, the picture is seen after 41 to 48 ms, the vibration waits 27 ms for both.
Twenty presses 50 ms apart and twenty `=` in a row: no buffer came too late. A kit is rendered in 0.6 s.
