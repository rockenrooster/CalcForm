# CalcForm — architecture

One activity, one calculator. The engine (OpenGL ES 3.0) draws all of it, number, keys, world and effects; Compose *foundation* lies
over it for the bar, the gallery, the settings and TalkBack. Kotlin, no Material, minSdk 30. How to write a style: `docs/STYLES.md`.

```
math/      exact numbers (Big, Mag, Ntt, Num), the calculator, its thread (Worker), names and facts
core/      Layout (where everything is), SceneState (what the engine shows), Desk (the one calculator of the process), SettingsStore, Words
engine/    the renderer; one SceneThread per surface
styles/    reads the top of each style file
audio/     synthesis and mixing          haptics/  vibration
ui/        Fingers (touch, keyboard, TalkBack to keys), Stage and its sheets, Plain (the calculator without OpenGL ES 3)
update/    the in-app updater            dev/      remote control for debug and staging builds
```

## How the calculator behaves

`CalculatorTest` is the specification; these are the cases that matter most.

| Keys | Shows |
|---|---|
| `2 × 2 = = =` | 4, 8, 16: `=` repeats the last step on the result, as often as anyone likes |
| `2 + 3 × 4 = =` | 14, then 56 (it repeats `× 4`) |
| `5 × = =` | 25, 125 (nothing typed after `×`: the number itself) |
| `2 × 3 = 5 =` | 6, then 15 (a new number goes through the same step) |
| `5 x² = =` | 25, 625, 390,625 |
| `200 + 10 % =` | 220 |
| `1 ÷ 3 × 3 =` | 1: fractions are exact, so nothing ever drifts |
| `5 ÷ 0 =` | a friendly message; the number and the sum stay as they were |
| `⌫` | takes back a digit; after an operator, the operator; on a result, its last digit |
| `AC` | clears everything, including what `=` repeats |

A decimal that never ends shows 16 digits and a mark that it goes on (setting: 16, 64, 256 or 1,000). `=` held repeats after half a
second, up to eight times a second. There is no limit on digits: the phone's memory ends it, with a message and the last number kept.

The number is right-aligned in groups of three: one line up to about 15 digits, then smaller figures in rows, from 96 dp down to 10.5 dp
high, then it scrolls. Above it stands the step being worked out, below it its name and something about it. `=` is always the biggest key.

## From finger to pixel

`MainActivity.dispatchTouchEvent` hands every touch to `Fingers` before anything else in the window sees it. A key acts when the
finger lands: `SceneEvent.Down` to the render thread, the key to `Desk.worker`. The worker calculates on its own thread, and its `Answer`
goes straight back to the render thread. Nothing waits for anything else. With a number of more than 20,000
digits, or behind a sum that has been running for a second, three presses may wait and more are refused with a shake of the head; AC
ends it. Otherwise every key is taken, however many wait: the phone may just be busy, and a lost digit is a wrong answer.

`Worker` keeps the number in `files/number` (binary, `Calculator.save`) when nobody has pressed a key for 0.6 s and when the app
goes to the background; any key interrupts the writing. `Work.room` refuses a sum before it takes the memory other threads need.

## The interface

Compose *foundation* over the engine's surface, drawn only when something in it moves (`dumpsys gfxinfo` at rest: no frames).

- `Stage` holds what is open; `StageView` measures and hands `Layout` to both sides. The layout and the surface change size at different
  moments when the phone is turned: a layout counts from the first frame that has its size (`Frame.place`).
- `Ui` = the colours and lettering of the style on screen, read while drawing, so a change of style recolours everything without composing
  it again. They come from the `//@style` line; `StyleTest` keeps them readable (words 7:1, small words and buttons 4.5:1).
- `Kit` = the controls (plates with a lip that a press takes away), `Sheets` = the sheet that rises from below or comes in from the right,
  `Gallery` (pictures: `scripts/thumbs.py`, taken from the app), `SettingsSheet`, `UpdateUi`.
- `Layout.big`: only the number and `=`. The other keys keep their place in the arrays, without a size.
- The number is swiped sideways for the next style and up and down when it is too long for its box.
- Never set a window flag while the app runs: Android 11 then forgets how the hidden bars are to behave, shows them at the next touch and
  swallows it. The screen is kept on with `View.keepScreenOn`.

## Numbers

- `Big`: sign × limbs in base 10⁹ × 10^(9 exp). `Num`: a fraction whose divisor has no factor 2 or 5; exact up to 3,600 digits of
  divisor. Products above about 40 limbs go through a number-theoretic transform modulo three primes (`Ntt`), two of them on helpers.
- A number on the screen is a `Shown`, read digit by digit. `Fit` works out how it stands in its box (one line, rows of groups of
  three, or scrolled), `Board` turns the visible digits into instanced quads and matches each with the one that stood for it
  before. Places are kept relative to the first visible row: a hundred million digits are more pixels than a float can count.

## A frame

1. **back** (optional): the style's soft pass, a quarter of the size.
2. **world**: `//@main` and sprites behind the keys, key shadows. HDR, at a scale that adapts to the phone (`SceneScale`: down when
   frames are late, up only when frames were in time *while keys were pressed*; remembered per style).
3. **frost** (only if a style reads `uFrost`): the world blurred, an eighth of the size.
4. **clearing**, while there are particles: every figure and sign with a margin, a quarter of the size. Particles are not drawn there, so
   that signs and figures can be read in the middle of any effect. **halos**: those of the figures, a quarter of the size too.
5. **glow**: everything once more, a quarter of the size and still HDR (`uRaw`); from it the bloom chain and the flash limit. Every
   other frame while nothing can flash.
6. **cache**: keys at rest are painted once into a texture (`KeyCache`) and taken from there; painted anew when the tilt changes.
7. **screen**: world + glow, keys, particles, halos, figures, words, straight into the window's buffer. `lib/final.glsl` finishes every
   pixel on the way (exposure, tone, dither); the buffer itself encodes sRGB.

A full-size HDR stage before the screen and a final pass over it would be the usual way. On the Moto those two alone cost 7 of 17.6 ms.

**Flash limit** (`engine/limit.glsl`): the picture is measured in 4 × 8 fields. A rise by a tenth costs a field one of two tokens, and a
new one takes a second; without one the light there is held back. The whole picture may only rise so far above its slow average, and
saturated red has books of its own (a number for both would hide a rise of the one behind a fall of the other). So: at most three flashes
in any second anywhere, never a white or red screen, whatever a style does. The limit only holds if it knows what is seen, so it is told
exactly: the small copy has a second output with the light the screen would add up (`oLight`), four gains are worked out because bright
particles pile up beyond white (`engine/meter.glsl`), what was shown one frame ago is measured with the gain it got, and nowhere more is left
than every neighbouring field allows. `stats on flashes` counts flashes independently on the finished picture; `scripts/flashes.py` writes
down both sides frame by frame and says how far apart they are (0.01 on average).

**Quick =**: results less than 0.3 s apart exchange their figures at once instead of slamming them in, and the particles of all rings together
stay as many as two rings have.

**Loader**: its own thread and context. First the *plain* look (the style's colours, sizes and figures, simple paint; 0.3 s on a
first start), then the style. Program binaries are cached in `cacheDir/gl2`. **A lost GPU**: `Pulse` paints a texel now and then and
reads it back; when it does not arrive, `SceneThread` starts again with a new context (from ClockForm; never make the dead one current).

## What measuring on the Moto taught

- GPU milliseconds mean nothing by themselves: the phone lowers its clocks until a frame just fits, and again when it gets warm. `bench 5`
  draws every frame five times, waits, times a piece of work that is always the same next to it, and tells the frame in times of the
  fastest clock seen: repeatable to 0.05 ms. `scripts/speed.py` does it for every style.
- A timer query around each pass cuts tiled passes in two and doubles their cost. Leave parts out instead (`skip <letters>`).
- Reading anything back from the GPU stalls this driver for 12 ms, even through a pixel buffer that has long been filled.
- 60 % of the render thread is the driver. Each render target costs 0.1 ms before it has painted anything; uniforms and bindings that
  have not changed are not sent (`Uniform`, `Gl.bind`).
- Every operation on every pixel counts: a full-screen pass with three texture reads and a proper sRGB curve took 4.2 ms. What
  changes slowly over the screen belongs on the knots of a net (`engine/ground.glsl`), what never changes into a bake.
- A question put to every pixel costs as much as the answer: "is saturation 1?" and its two neighbours took 0.8 ms a frame. What a style
  never changes is compiled in (`PostSpec.defines`). Dividing whole numbers per pixel (the combo figures) took 0.5 ms on one key.
- Figures that shrink sample their atlas outside their cell: look it up always and decide afterwards, or the GPU takes the wrong mip.
- Text takes 6 to 9 ms a line: `Labels` draws it on a thread of its own.
- A driver compiles for real when a program is first *used*: `Renderer` draws everything once in a style's first frames.

## Every style in numbers

GPU milliseconds a frame on the Moto at full clock and scale 0.5 (`scripts/speed.py`), and the lowest contrast of any figure and any sign at
rest, while typing, 0.1, 0.3 and 0.6 seconds into `=` and with a number of 300 digits (`scripts/contrast.py`, emulator; wanted: 7 and 4.5).

| Style | at rest | forty quick `=` | figures | signs |
|---|---|---|---|---|
| Candy | 8.3 | 12.5 | 10.8 | 5.1 |
| Supernova | 9.4 | 11.9 | 8.0 | 5.3 |
| Frost | 11.1 | 13.8 | 8.1 | 5.5 |
| Comic | 8.5 | 14.7 | 7.9 | 10.6 |
| Magma | 8.7 | 14.7 | 7.9 | 7.8 |
| Neon | 8.6 | 11.6 | 7.5 | 7.4 |
| Bricks | 7.5 | 11.0 | 11.9 | 5.2 |
| Deep Sea | 8.0 | 11.8 | 7.6 | 8.9 |
| Slime | 8.4 | 12.8 | 14.0 | 6.3 |
| Chrome | 7.7 | 11.1 | 7.1 | 7.2 |
| Gold | 7.5 | 11.7 | 7.7 | 4.6 |
| Arcade | 7.3 | 10.9 | 8.8 | 4.8 |
| Party | 8.2 | 12.2 | 7.5 | 9.7 |
| Storm | 8.2 | 13.2 | 8.7 | 6.8 |
| Paper | 9.2 | 12.6 | 8.2 | 4.9 |
| Holo | 8.2 | 11.8 | 7.8 | 10.0 |
| Cockpit | 9.1 | 11.9 | 7.1 | 7.4 |
| Chalk | 7.7 | 12.3 | 8.7 | 6.6 |
| Steam | 7.7 | 12.6 | 8.5 | 6.0 |
| Fireworks | 7.7 | 11.3 | 10.5 | 10.8 |
| Stained Glass | 8.3 | 12.0 | 11.9 | 10.7 |
| Disco | 9.6 | 13.1 | 8.7 | 6.0 |
| Plasma | 7.8 | 13.4 | 9.1 | 7.3 |
| Beach | 8.6 | 12.7 | 8.0 | 7.4 |

`scripts/soak.py`, a minute a style on the Moto with real touches: typing and `=` as fast as the phone takes them at 57 to 59.9 fps with at
most 2 late frames in ten seconds; AC in the middle of a sum with millions of digits, turning, leaving and coming back work in all of them.
Ten minutes of Magma without a rest: 59.4 to 59.9 fps from the first minute to the last, the battery went from 30.0 to 31.3 °C. Flashes: at
most 2 a second in light and in red in every style (`scripts/flashes.py`; the limit is 3). A style opens in 0.7 to 1.7 s the first time; from
then on most take a quarter of a second, none more than 0.9.

Measured on the Moto (staging, Candy, scale 0.75): 59.4 to 59.9 fps typing eight keys a second, repeating and scrolling 200, 10,000
and 1,000,000 digits; about 10 ms of GPU a frame at full speed; a key is drawn pressed 13 to 30 ms after the finger lands and seen after
41 to 48 ms (median); an `x²` that gives a million digits takes 0.09 s.

## Updates on a phone

Tried on the Moto on 2026-12-24: build 16 found build 17, downloaded and checked it and installed it itself.

- Android 11 ends the app at the moment "Install unknown apps" is granted. The install cannot carry on by itself there: *Update* has to be
  touched once more. That happens once.
- Google Play Protect may put a dialog of its own in front, because it does not know the developer. If the app is opened over it, the
  install ends with `INSTALL_FAILED_VERIFICATION_FAILURE`, and *Try again* does it.
- The new build starts when the app is opened the next time: Android closes the old one and shows the home screen.

## Test devices

| | Moto (the test phone) | `CalcForm_API35` | `CalcForm_API30` |
|---|---|---|---|
| Model | motorola one 5G ace | Pixel 7 Pro profile | Pixel 5 profile |
| Android | 11 (API 30, the minimum) | 15 (API 35) | 11 (API 30), plain image |
| Screen | 1080 x 2400, 400 dpi (432 x 960 dp), 60 Hz only | 1440 x 3120, 560 dpi | 1080 x 2340, 440 dpi |
| GPU | Adreno 619, OpenGL ES 3.2 | the PC's, OpenGL ES 3.x | the PC's, OpenGL ES 3.1 with `-feature GLESDynamicVersion`, 2.0 without (`-Es2`: the plain calculator) |
| Memory per app | 192 MB, 384 MB with `largeHeap` | 512 MB | 384 MB |

The Moto has 5.6 GB of RAM. Its serial number stays in the untracked `scripts\devices.local.ps1`; over Wi-Fi the adb name contains
it too, so neither ever goes into a file that is committed.
