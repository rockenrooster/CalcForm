# CalcForm

A calculator for Android for a kid who loves numbers. Press `=` again and the number grows, and again, and again: there is no
limit on its digits. Twenty-four styles make every press worth it, painted, played and felt in real time by the phone itself.
No photographs, no recordings, no ads.

![All twenty-four styles](docs/styles.jpg)

## Styles

| | | | |
|---|---|---|---|
| **Candy** | Jelly keys in a land of sweets | **Party** | It is always somebody's birthday |
| **Supernova** | A star waits behind the equals key | **Storm** | Hold on to your numbers! |
| **Frost** | Northern lights through frosted glass | **Paper** | A pop-up book of numbers |
| **Comic** | BAM! Every answer is an adventure | **Holo** | Tilt me, I shimmer |
| **Magma** | Keys of basalt on a lake of fire | **Cockpit** | Pilot, your numbers please |
| **Neon** | Midnight, rain and a thousand signs | **Chalk** | The blackboard after school |
| **Bricks** | Click, clack, built! | **Steam** | Full steam ahead, professor! |
| **Deep Sea** | Something down there is glowing | **Fireworks** | Light the fuse! |
| **Slime** | Squish! The lab has a leak | **Stained Glass** | Colours from a thousand panes |
| **Chrome** | Liquid mirrors in a white room | **Disco** | The dance floor counts along |
| **Gold** | Every answer is worth a fortune | **Plasma** | Touch the lightning |
| **Arcade** | Insert numbers to continue | **Beach** | Written in the sand |

Every style has its own keys, numerals, instruments and vibration, its own way to celebrate `=` and its own way to sweep the
number away with `AC`.

![Six of them a moment after = has been pressed](docs/equals.jpg)

## What it does

- **`=` repeats the last step**: `2 × 2 = = =` is 4, 8, 16. Hold it down and it keeps going.
- **Exact, always.** 1 ÷ 3 × 3 is 1, and nothing drifts however often `=` is pressed. Numbers that never end show 16 digits, or up
  to 1,000 if you like.
- **As long as you like.** A million digits are worked out in a tenth of a second on an ordinary phone; scroll through them. When the
  phone's memory really is full, it says so and keeps the last number.
- **Tells you about your number**: its name ("33.23 trillion"), that it is a prime, a square or the same backwards; and there is a party
  when it reaches a million, a billion, a trillion …
- **Easy to read.** Digits stand out at least 7:1 from what is behind them and key labels 4.5:1, measured in every style, in the middle
  of every effect.
- **Gentle on eyes.** Never more than three flashes a second, however fast `=` is tapped, in any style. *Calm effects* goes without
  flashes and shaking altogether.
- A **big view** with nothing but the number and `=`, landscape, tablets, hardware keyboards and TalkBack.

Swipe the number sideways for the next style, or touch its name at the top for all of them.

## Install

On a phone with Android 11 or later, download **`calcform.apk`** from the
[latest release](https://github.com/rockenrooster/CalcForm/releases/latest) and open it; Android asks once to allow installs from
the browser. Every release lists its signing certificate's SHA-256 and a `calcform.apk.sha256`.

Installed copies update themselves: when a newer build is out, a button appears at the top and **Settings → Updates** downloads it,
checks it (size, SHA-256, same app, same key, newer build) and hands it to Android's installer. The app asks GitHub when it opens
(*Check on launch* turns that off). This is its only use of the network, and nothing about you or your numbers is sent.

## Build

JDK 17, Android SDK (platform 37.2), Python 3 with Pillow and NumPy for the scripts that look at pictures; `glslangValidator`
(Vulkan SDK or glslang-tools) for the shader check.

```
./gradlew :app:assembleDebug          # or scripts\build.ps1 on Windows
./gradlew :app:testDebugUnitTest      # the arithmetic, the layout, the sounds, the updater
python scripts/check-shaders.py       # every shader, as the engine assembles it
```

How it works: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). How to write a style, in one file:
[docs/STYLES.md](docs/STYLES.md). How a sound is made: [docs/SOUND.md](docs/SOUND.md).
