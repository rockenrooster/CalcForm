# CalcForm — notes for Claude sessions

A calculator for a kid who loves numbers, and the sister app of ClockForm (`..\ClockForm`): over-the-top styles (OpenGL ES 3, one
GLSL file each), exact arithmetic with no limit on digits, `=` that repeats for ever, sound synthesised at runtime, haptics timed
to it. Compose (foundation only, no Material) for the gallery and settings; the calculator itself is drawn by the engine.
The build plan is `PLAN.md` (until the first release); how things work: `docs/ARCHITECTURE.md`.

## Commands
- Build: `scripts\build.ps1 [-Config debug|staging|release] [-Task testDebugUnitTest]` (4 workers; output in
  `%TEMP%\calcform-build.log`/`.err`; never pipe Gradle through Git Bash, its daemon keeps the pipe open).
  Judge smoothness on `staging`, never debug.
- Shaders: `python scripts\check-shaders.py [style ...] [--quality 2]` compiles every shader as the engine assembles it.
- Emulator: `scripts\emulator.ps1` (headless AVD `CalcForm_API35`, 1440 x 3120, port 5592, silent), `-Stop` when done.
  `-Avd CalcForm_API30` is Android 11, the minimum (minSdk 30: guard every API 31+ call).
- Phone: `scripts\device.ps1 -Do lock|install|start|home|unlock` (the Moto, shared with other sessions: its header has the
  rules). Whenever you are done with it, even for a while, leave it at its home screen: `-Do home`, then `-Do unlock` (the
  owner's rule). Leave every other phone alone.
- Remote control (debug, staging): `scripts\shot.ps1 -Name x -Do 'style CANDY; keys 12*3=='`; commands in `dev/DevReceiver.kt`
  (`mute on` first on a phone; `fx equals 0.3` freezes an effect; `stats on` logs fps, scale, GPU time and flashes;
  `room 1.23 1.3` lays out as on a small phone with large type; `reload` after pushing shaders to `files/dev`).
- Pictures: `T=<serial> python scripts\snap.py <name> 'style CANDY; keys 12*3= @1' 'tap 540 1200 @1'` makes a contact sheet.
- Styles: `docs/STYLES.md` is the reference. `python scripts\sheet.py <style ...> --push` photographs one in eight moments without a build.
- Contrast: `python scripts\contrast.py` measures digits (7:1) and key labels (4.5:1) in every style; aim for 8 and 5 on the emulator, a
  phone shows a little less. Flashes: `python scripts\flashes.py` (emulator). Speed: `python scripts\speed.py --phone <serial>`.
- Layouts: `python scripts\room.py land|tablet|tabletland|small|big|pixel` photographs every style on another screen (emulator).
  `plain on` and a restart show the calculator without OpenGL ES 3; `update available|downloading|ready|failed` the updater's face.
- Last look on the phone: `python scripts\soak.py --phone <serial>` (a minute a style, with checks), `soak.py <style> --heat 10`.
- Gallery and README pictures: `python scripts\thumbs.py [style ...]`, `thumbs.py --readme`. New scripts use `scripts\app.py`.
- Sounds: `CF_AUDIO_DIR=<dir>` with the unit tests writes WAV files, `scripts/listen.py` draws them.

## Rules
- The arithmetic is exact and never drifts; `CalculatorTest` is the specification. Change the test when you change the behaviour.
- A million-digit number is never turned into text on the way to the screen: only visible digits, read with `Shown.digit(place)`.
- Keys act when the finger lands. Long sums never block the screen or the touch; AC always stops them.
- Flashes are limited in the engine, for every style: at most three a second anywhere, never a white or red full screen.
  Fast tapping on `=` must never strobe. No style works around it.
- Contrast is designed in: digits at least 7:1, key labels 4.5:1, at rest and during effects (`scripts\contrast.py`).
- 60 fps on the Moto while typing, GPU at most 11 ms a frame.
- Names stored on phones never change: `StyleId`, `Key`, preference keys, the format of `Calculator.save`.
- No downloaded assets, no brand names, logos or look-alike characters: stroke glyphs, synthesised audio, shader imagery.
- Zero per-frame allocations in the GL loop and the audio threads.
- Raise `CueBank.VERSION` when any cue sounds different.
- Never set a window flag or attribute while the app runs: Android 11 (the Moto) then swallows the next touch (`docs/ARCHITECTURE.md`).
- No endless animations in the Compose interface (they keep all of it drawing); check with `dumpsys gfxinfo`.
- Shut the emulator down when not testing.

## Releases and the in-app updater
- Public repository `rockenrooster/CalcForm`. `.github/workflows/release.yml`: every push to `main` checks all shaders, runs the
  unit tests and publishes release `build-<commit count>` with `calcform.apk` (+ `.sha256`, `mapping.txt`); `versionCode` = that
  build number (`CF_BUILD_NUMBER`; local builds are 0 and never ask GitHub).
- In-app updater: `update/` and `ui/UpdateUi.kt`, ported from ClockForm. It is the only network use in the app.
- Signing: secrets `CF_KEYSTORE_BASE64`/`CF_KEYSTORE_PASSWORD`/`CF_KEY_ALIAS`/`CF_KEY_PASSWORD`, made once by
  `scripts\release-key.ps1` (keystore in `keys\`). Never change the package id `dev.calcform.calc` or the signing key, never let a
  build make a new key.
- **Push only when the owner asks.** A push to `main` publishes a release that installed copies offer as an update.
- Never read, print, copy or commit anything under `keys\`. The repository is public: no device serials (the Wi-Fi adb name
  contains one), tokens or owner details anywhere in it.
- Test updates with release builds: a debug or differently signed copy is refused.
