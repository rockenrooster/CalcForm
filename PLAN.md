# CalcForm: build plan

CalcForm is a calculator for a kid who loves numbers: the sister app of ClockForm, with over-the-top styles and a
number that can keep growing. This plan is for the PC that has the ClockForm folder and the Moto. Follow it by hand or
give it to Claude Code.

## Start

1. Clone `rockenrooster/CalcForm` next to the ClockForm folder. This plan calls that folder `..\clockform`.
2. Unzip `calcform-start.zip` into the clone. This file is in it too.
3. Make sure the Moto shows up in `adb devices`.
4. Open Claude Code in the CalcForm folder and say:

   > Carry out PLAN.md from step 1. Meet each step's check before you go on, and commit after each step. Stop and show
   > me after step 6 and before step 10.

**What the zip holds.** The Gradle project and a first version of the calculator, in
`app/src/main/java/dev/calcform/calc/math/`. It compiles. `BigTest` passes 6 of its 7 tests (step 2 has the fix).
`CalculatorTest` is written but has never been run. There is no interface, graphics or sound yet, and the manifest is a
placeholder.

**Who does what.** Everything can be done by a Claude Code session except three things that are the owner's: judging the
looks after step 6, making and backing up the signing key, and saying go for the first release (both step 10).

## Done when

- [ ] At least 20 styles, each with its own keys, numerals, `=` effect, AC effect and sounds.
- [ ] `=` pressed again repeats the last step on the result, as often as anyone likes.
- [ ] No fixed limit on digits. The phone's memory ends it, with a friendly message and the last number kept.
- [ ] In every style the number has a contrast of at least 7:1 and the key labels 4.5:1, measured.
- [ ] In every style the Moto holds 60 fps while keys are pressed. Faster phones get a sharper picture and their full
      refresh rate.
- [ ] A release installed from GitHub updates itself to the next one from inside the app.
- [ ] A signed release is on GitHub.

## Decided

| What | Choice | Why |
|---|---|---|
| App id | `dev.calcform.calc` | Matches ClockForm's. It can never change after the first release. |
| Android | 11 (API 30) and later | The Moto's version. Every call newer than API 30 needs a version check. |
| Built with | Kotlin, Compose foundation (no Material), OpenGL ES 3.0; versions in `gradle/libs.versions.toml` | Same as ClockForm, so its engine can be reused. |
| Arithmetic | Exact fractions | 1 ÷ 3 × 3 is 1, and repeating `=` never drifts. |
| Judging styles | In the real app, on the emulator and the Moto, with shader hot reload | A separate preview renderer would be a second copy to keep right. |
| Number of styles | 24 | 20 is the minimum. Four spare, so weak ones can go. |

**Extras that were not asked for.** Drop any that aren't wanted: an `x²` key (the fastest way to a huge number), holding
`=` to repeat, names for huge numbers ("4.2 sextillion"), a celebration at each new name (million, billion …), a line
with something fun about the number ("a prime number"), and a big view with only the number and `=`.

## How the calculator behaves

`CalculatorTest` covers these. Change the test when you change the behaviour.

| Keys | Shows |
|---|---|
| `2 × 2 = = =` | 4, 8, 16 |
| `2 + 3 × 4 = =` | 14, then 56 (it repeats `× 4`) |
| `5 × = =` | 25, 125 (nothing typed after `×`: the number itself) |
| `2 × 3 = 5 =` | 6, then 15 (a new number goes through the same step) |
| `5 x² = =` | 25, 625, 390,625 |
| `200 + 10 % =` | 220 |
| `1 ÷ 3 × 3 =` | 1 |
| `5 ÷ 0 =` | a friendly message; the number and the sum stay as they were |
| `⌫` | takes back a digit; after an operator, the operator; on a result, its last digit |
| `AC` | clears everything, including what `=` repeats |

A decimal that never ends shows 16 digits and a mark that it goes on (setting: 16, 64, 256 or 1,000).

## Screen

```
AC  ⌫  %  ÷          7  8  9  ÷  AC  ⌫
7   8  9  ×          4  5  6  ×  %   x²
4   5  6  −          1  2  3  −  [    ]
1   2  3  +          ±  0  .  +  [ =  ]
±   0  .  x²
[     =     ]        landscape and tablets
```

- **Keys** act when the finger lands, not when it lifts. Several fingers work at once. `=` is always the biggest and
  brightest key.
- **The number** is right-aligned in groups of three. One line up to about 15 digits; then the figures shrink and wrap,
  from 96 dp down to 10.5 dp high; after that the number scrolls. Only visible digits are drawn, read one at a time with
  `Shown.digit(place)`. A million-digit number is never turned into text.
- **Above it** stands the step being worked out (`36 × 3`), **below it** its name and the fun fact.
- **Long sums** run on their own thread. The animation goes on, `=` charges up, and AC stops the sum.

## Engine

One frame, in order:

1. `back`: soft shapes at quarter size.
2. `world`: the style's scene in HDR, at a scale that adapts to the phone.
3. `frost`: the world, blurred, at 1/8 size. Only for styles with glass keys.
4. `stage`, at full resolution: the world, key shadows, keys, digits, particles. Keys and digits are instanced quads;
   their buffers are rewritten only when something changes, and the vertex shader does the moving.
5. `bloom`.
6. `final`: tone mapping. Shake and distortion only while an effect runs.

One style is one file, `assets/shaders/styles/<id>.glsl`, divided by `//@` lines as in ClockForm (`//@post`,
`//@common`, `//@frame`, `//@bake`, `//@back`, `//@main`, `//@sprites`). These replace `//@hero` and `//@numerals`:

| Section | What it is |
|---|---|
| the top of the file | name, tagline, colours, numeral set, key shape and gap, sound kit, vibration |
| `//@keys` | `vec4 key(Key k)`: the material of one key |
| `//@digits` | `vec4 digit(Digit k)` and `vec4 halo(Digit k)`: one digit and its glow |
| `//@leave` | how digits go on AC, when none of the shared ways fits |

What every style can use (documented in `lib/frame.glsl`):

```glsl
struct Key {             // colours are premultiplied HDR
  vec2 p, b; float r, d; // pixels from the key's centre, half size, corner radius, distance to the edge
  float down, hot, age;  // how far pressed 0..1, glow after a press, seconds since the press
  int id, kind;          // kind: 0 digit, 1 operator, 2 function, 3 equals, 4 clear
  float ink, seed;       // distance to the label, a random number per key
};
struct Digit {
  vec2 p, P; float d, cap;   // pixels from its centre, place on the screen, distance to the figure, figure height
  float born, gone, fresh;   // seconds since it came, since it left, 1..0 after it changed
  int glyph; float seed;
};
// uKey[24]  every key: press depth, time since the press, glow, kind
// uBoom     =  : seconds since, combo, power (how much the number grew), seed; uBoomB: where
// uClear    AC : seconds since, how much there was to clear, where
// uTap[8]   the last touches: where, seconds since
// uHeat     how fast keys are pressed, how long the combo is, charge while a long sum runs
// uTilt, uBase, uAccent, uInk
// shove(P)  where a point has been pushed by the shock rings of =
```

**Shared effects** for styles to combine and colour: a shock ring from `=` that pushes keys and digits aside, camera shake,
particles (burst, fountain, shards, bubbles, confetti, sparks), and ways for digits to leave (fall, pop, spiral in, melt,
float, blow away, shatter, wipe, zap, crumble, burn).

## Take from ClockForm

Replace `dev.clockform.clock` with `dev.calcform.calc`, `ClockForm` with `CalcForm`, `clockform` with `calcform`.

| Files | What to do |
|---|---|
| `core/`: Quality, StyleId, Cue, SceneState | Write CalcForm's own first. Nearly everything below depends on them. |
| `engine/`: Gl, Programs, Bloom, Ease, Egl, SceneThread, SceneView, Tilt, Pulse, Loader | Port. Keep `SceneThread`'s and `Pulse`'s handling of a lost GPU. |
| `engine/Glyphs.kt`, `assets/glyphs/` | Port the stroke sets, leave out the font outlines. The sets only have `0–9 : - .`, so draw `+ − × ÷ = % ± , ⌫ ²` and the letters `A C x`. |
| `engine/`: Renderer, Look, Frame | Write new ones for keys and digits, with these as the model. |
| `assets/shaders/lib/{frame,core,final}`, `engine/{fbm,glyph,blit,bloom_pre,bloom_down,bloom_up,boot,fade,wipe}` | Port. `frame.glsl` gets the inputs above. |
| `audio/`: Mixer, Dsp, Bus, Reverb, Instruments, Instruments2, KitVoice, CueBank, Feedback | Port, with new cues. |
| `haptics/` | Port, with new patterns. |
| `update/`, `ui/UpdateUi.kt`, `res/values/update_strings.xml`, `UpdaterTest.kt` | Port as they are. |
| `ui/`: Kit, Ui, Sheets, Gallery, Icons, Settings; `core/SettingsStore.kt` | Port what the gallery and settings need. |
| `scripts/`, `.github/workflows/release.yml` | Port (steps 1 and 10). |

Before writing shaders, read "What keeps a world fast on a phone" in `..\clockform\docs\ARCHITECTURE.md`. Those lessons came
from real GPU stalls. The rules in `..\clockform\CLAUDE.md` hold here too, apart from those about alarms and times. The Moto is this
project's test phone: use it through `scripts\device.ps1`, which takes the shared lock. Leave every other phone alone.

## Steps

### 1. Project and tools

- **First**, add to `.gitignore`: `/scripts/*.local.ps1`, `*.local.*`, `.env`, `.env.*`, `/captures/`, `/_backups/`,
  `*.p12`, `*.pfx`, `*.log`. The repository is public, and the next line copies a file that holds the Moto's serial number.
- Copy `env`, `build`, `device`, `emulator`, `shot`, `release-key` (`.ps1`), `snap.py`, `check-shaders.py`, `listen.py` and
  the untracked `devices.local.ps1` from `..\clockform\scripts`. Use emulator port 5592 (ClockForm has 5590). Keep
  `device.ps1`'s lock folder, so that sessions of both apps stay out of each other's way.
- Make the emulators `CalcForm_API35` and `CalcForm_API30`. ClockForm's Android 11 image only offered OpenGL ES 2; start this
  one with `-feature GLESDynamicVersion`, which gave ES 3.0 with the plain `android-30;default;x86_64` image and software
  rendering on another machine. If it doesn't here, the Moto covers Android 11.
- Write `CLAUDE.md`: ClockForm's, without alarms, with this plan's rules.

**Check:** `scripts\build.ps1 -Task testDebugUnitTest` compiles and runs the tests (`BigTest.fractionsStayExact` still fails, and
`CalculatorTest` may; that is step 2). `git status` does not list `devices.local.ps1`. Note what the
Moto says (never its serial): Android version, screen size, refresh rate, GPU (`dumpsys SurfaceFlinger | grep GLES`), memory per
app (`getprop dalvik.vm.heapsize`). ClockForm's notes suggest an Adreno 619.

### 2. The calculator

- Fix `Num.decimal`: 1 ÷ 3 shows 15 digits where it should show 16, because it rounds by where it guesses the first digit
  to be. Work out two spare digits (`shift(places + 2)`, and `-places - 2` on the way back), then round by the real first
  digit: `r.round(-max(least.toLong(), digits - 1L - r.top))`. Found by reading the code; not tried yet.
- Run `CalculatorTest` and fix what it finds.
- Add the thread that calculates: at most three presses waiting, results handed over as finished `Sheet`s, AC cancels through
  `Work.stop`. Save the number so that it survives a restart. Set `android:largeHeap`.

**Check:** all tests pass.

### 3. One style on the Moto, from finger to pixel

- Port the engine; write the layout, the keys (touch, press springs), the number board and the renderer.
- Make **Candy** the first style. Extend `check-shaders.py` for the new sections.
- Give `DevReceiver` these commands: `style CANDY`, `keys 12*3==`, `number 100000` (a number that long),
  `fx equals 0.3` and `fx clear 0.5` (freeze an effect at that moment), `labels on` (only digits and labels, white on black),
  `stats on`, `scale 0.6`, `reload`, `mute on`, `open GALLERY`, `room 1.23 1.3`, `turn land`.
- Without OpenGL ES 3, show a plain calculator drawn with Compose.

**Check**, on the Moto with a staging build: 60 fps while typing with `stats on`, GPU time at most 11 ms a frame. A key moves
within two frames of the touch. Numbers with 200, 10,000 and 1,000,000 digits show and scroll smoothly, and an `x²` that gives a
million digits takes under a second. If this doesn't hold, fix it now: every later style builds on it.

### 4. `=` and AC

- Build the shared effects. Results slam in, digits that change roll, `×n` counts the combo next to `=`.
- The effect grows with the combo and with how much the number grew. Holding `=` repeats after half a second, up to eight
  times a second.
- **Limit flashes in the engine**, where no style can get round it: never more than three in any second, never a full-screen
  white or red one. Fast tapping on `=` would otherwise become a strobe, which can trigger seizures in some children. Particles
  and shock rings may follow every press. Add a "calm effects" setting that also follows Android's "Remove animations".
- With `stats on`, shrink the finished picture to 4 × 8 pixels, read it back, and count how often any of them swings by more
  than a tenth of full brightness within a second.

**Check:** hold `=` for 30 seconds on the Moto. It stays at 60 fps, and the flash count never passes 3.

### 5. Sound and vibration

- Each style describes a kit: digits (a five-note scale, so any order sounds good), operator, `=` (rises with the combo), AC,
  celebration, and a soft "no". All rendered ahead of time and cached.
- Key ticks are light, operators firmer, `=` much the strongest. Android 11 has only the vibration primitives CLICK, TICK,
  QUICK_RISE, SLOW_RISE and QUICK_FALL, and a phone may lack those; ClockForm's `Haptics.kt` falls back by itself.

**Check:** on the Moto, sound, vibration and movement feel like one event. Twenty fast presses don't crackle.

### 6. Four styles that prove the engine

- Add **Supernova** (glow), **Frost** (blurred glass) and **Comic** (flat) to Candy (gloss). They need different things
  from the engine; if these four work, the rest will.
- Write `scripts/contrast.py`. It takes the same frozen moment twice, once with `labels on`, and compares the digits and labels
  with the pixels right around them.

**Check:** all four keep the speed of step 3 and the contrast in "Done when", at rest and 0.1, 0.3 and 0.6 seconds into `=`.
**Then stop and show the owner.** Changing direction is cheap now and expensive twenty styles later.

### 7. The other 20 styles

In the waves below. For every wave: shader check, a contact sheet with `snap.py` (at rest, typing, `=` at three moments, AC at
two, a 300-digit number), `contrast.py`, then speed and flash count on the Moto. Look at the pictures and redo what isn't
striking.

**Check:** each wave passes before the next begins. The minimum of 20 is reached after wave 4.

### 8. The rest of the app

- A gallery to pick styles, with pictures taken from the app. Settings: sound, vibration, calm effects, digits of endless
  decimals, updates.
- The updater: `update/` and its pill in the top bar, the `UpdateReceiver` entry in the manifest, the permissions `INTERNET`,
  `REQUEST_INSTALL_PACKAGES` and `VIBRATE`. The asset is `calcform.apk`. This is the app's only use of the network.
- Landscape and tablets, a hardware keyboard, TalkBack for the keys and the result, an adaptive icon.

**Check:** `UpdaterTest` passes. Layouts hold on the API 35 emulator at 1440 × 3120, on a tablet size, and with
`room 1.23 1.3`. Killing the app and opening it again brings back the style and the number.

### 9. Last pass on the Moto

Every style for a minute on a staging build: type, repeat `=` fast, AC in the middle of a long sum, turn the phone, leave and
come back. Then ten minutes in the heaviest style to see whether heat slows it down.

**Check:** every box in "Done when" except the last two, with the measured numbers noted in `docs/ARCHITECTURE.md`.

### 10. Release

Until the workflow and its secrets exist, a push only backs up the code. **From here on every push to `main` publishes a
release** that installed copies offer as an update.

1. Port `release.yml` and write a README with pictures.
2. **Owner:** run `pwsh scripts\release-key.ps1 -NoBuild`. It makes the signing key in `keys\` and gives GitHub its four
   secrets. Then back up the keystore and its password (`-CopyPassword`) somewhere off this PC. If this key is ever lost,
   installed copies can never be updated again.
3. **Owner says go.** Push `main` and follow it with `gh run watch -R rockenrooster/CalcForm`.
4. Download the APK from the release and compare its SHA-256. `apksigner verify --print-certs` must show the certificate that
   step 2 printed.
5. Install that APK on the Moto. Make one more small change, push it, and update from inside the app.

**Check:** the Moto runs the second release, installed by the app itself. Then move what stays true from this plan to
`docs/ARCHITECTURE.md` and delete the plan.

## Styles

"From" names a ClockForm shader to start from. Take its noise, light and materials, not its picture.

| Style | World and keys | Numbers | `=` | AC | Sound | From |
|---|---|---|---|---|---|---|
| **Wave 1** | | | | | | |
| Candy | Glossy candy hills; jelly keys that squash and spring back | White icing, dark caramel outline | Sweets burst out, a wobble runs through every key | Digits swell like bubble gum and pop | Pops, boings, marimba | |
| Supernova | A star in a nebula; dark glass keys with starlit rims | White-hot, blue edge | The star collapses, then blows and shoves everything aside | A black hole opens, digits spiral in | Deep boom, glass bells | `nebula` |
| Frost | Ice cave under northern lights; frosted glass keys | Bright ice on a dark backing | Crystals shoot out of the key and frame the number | Digits crack and shatter | Ice cracks, chimes | `borealis` |
| Comic | Halftone dots, thick outlines; keys like stickers | Fat white letters, black outline | A jagged burst with a word in it: BAM! ZOOM! WOW! | Digits dash off and leave dust clouds | Punches, whooshes | |
| **Wave 2** | | | | | | |
| Magma | Basalt plates on lava; a pressed key sinks and lava wells up | Molten, on cooled black rock | Eruption: the cracks light up, lava bombs fly | Digits melt and drip | Stone knocks, rumble | `forge` |
| Neon | Wet street at night; neon tube keys mirrored in puddles | Neon tube with a white core | A power surge runs down the street | Tubes fizzle out one by one | Hum, synth stabs | `neon_rain` |
| Bricks | Toy bricks with studs; keys click down one brick | Built from white bricks on a dark plate | The result is built brick by brick, the keypad jumps | Digits fall into loose, tumbling bricks | Clicks, clatter | |
| Deep Sea | Dark water, glowing creatures; glass bubble keys | Glowing aqua-white | A pulse of light, a shoal of fish darts apart | Digits turn to bubbles and rise | Sonar, bubbles | `abyss` |
| Slime | Green slime in a dark lab; gooey dome keys | Bright slime, dark rim | SPLAT around the number, then it slides down | Slime swallows the digits | Squelches, plops | |
| **Wave 3** | | | | | | |
| Chrome | Mercury in a white studio; keys are drops | Black steel on white | A splash; the drops run back together | Digits melt into a puddle that follows the tilt | Metallic drops | `quicksilver` |
| Gold | Treasure vault; engraved gold keys on black lacquer | Gold inlay on black | A fountain of coins | Digits turn to gold dust and blow away | Coins, gong | `orrery` |
| Arcade | 8-bit screen, scan lines; chunky pixel keys | Big pixels, white on black | Pixel explosion, COMBO ×n | Digits crumble row by row | Chip-tune blips | |
| Party | Balloons and streamers; squeaky balloon keys | Foil balloon digits, dark outline | Confetti cannons from both sides | Balloons pop or fly off | Pops, party horn | |
| Storm | Thundercloud and rain; wet slate keys | Steady white glow on dark slate | One bolt from the cloud strikes `=`, then afterglow | A gust blows the digits away like leaves | Thunder, rain | `neon_rain` |
| **Wave 4** | | | | | | |
| Paper | A pop-up book; folded card keys | Cut paper, dark on light | The page pops up in layers | Digits crumple into a ball and get tossed | Rustles, snaps | `papercut` |
| Holo | Rainbow foil that shifts with the tilt; pearl keys | Dark stickers with a white border | A sweep of rainbow light | Digits peel off like stickers | Sparkles | `prism` |
| Cockpit | A giant robot's cockpit; hexagonal lit switches | Cyan display figures on black | Lock on, charge, fire | Systems shut down and boot again | Servos, beeps | |
| Chalk | Blackboard with doodles; chalk-drawn keys | Written stroke by stroke | Underlined twice, chalk dust, doodles come alive | A sponge wipes the board | Chalk taps | |
| Steam | Brass machine; round typewriter keys, gauges | Glowing wire in glass tubes | Pistons pump, the lever drops, steam jets out | The tubes go dark one after another | Typewriter, hiss, bell | `cathode` |
| Fireworks | Night harbour; black lacquer keys with ember rims | White-gold sparkler light | A rocket climbs from `=` and opens behind the number | Digits burn down like sparklers | Whistle, far booms | |
| **Wave 5, spare** | | | | | | |
| Stained Glass | Cathedral window; leaded glass keys | Bright panes in black lead | Light pours in, colours sweep the floor | Panes go dark, then light up | Organ, choir | `rosace` |
| Disco | Mirror ball over a floor of glowing tiles | White, in the spotlight | The floor ripples outwards in colour | The spotlight closes on the digits | Funk stab, kick drum | |
| Plasma | Plasma globe; arcs reach for the finger | Violet-white on black | All arcs meet at `=` and discharge | Arcs pull the digits apart | Electric crackle | |
| Beach | Wet sand; pebble and shell keys | Drawn into the sand, dark on light | A wave crashes up the beach | The next wave washes the digits away | Surf, gulls | |

### Rules for every style

- The new number can be read half a second after `=`. Effects play around and behind it, not over it.
- The number has a calm backing of its own, dark or light. Contrast is designed in, not left to luck.
- No two styles share both a key shape and an `=` effect.
- No brand names, logos or look-alike characters.

## If it gets too long

Cut in this order: wave 5, the fun facts, the big view, the tablet layout. Don't cut the speed on the Moto, the contrast, the
flash limit or the backup of the signing key.
