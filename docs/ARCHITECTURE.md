# CalcForm — architecture

(Grows with each step of `PLAN.md`.)

## Test devices

| | Moto (the test phone) | `CalcForm_API35` | `CalcForm_API30` |
|---|---|---|---|
| Model | motorola one 5G ace | Pixel 7 Pro profile | Pixel 5 profile |
| Android | 11 (API 30, the minimum) | 15 (API 35) | 11 (API 30), plain image |
| Screen | 1080 x 2400, 400 dpi (432 x 960 dp), 60 Hz only | 1440 x 3120, 560 dpi | 1080 x 2340, 440 dpi |
| GPU | Adreno 619, OpenGL ES 3.2 | the PC's, OpenGL ES 3.x | the PC's, OpenGL ES 3.1 with `-feature GLESDynamicVersion` |
| Memory per app | 192 MB, 384 MB with `largeHeap` | 512 MB | 384 MB |

The Moto has 5.6 GB of RAM. Its serial number stays in the untracked `scripts\devices.local.ps1`; over Wi-Fi the adb name contains
it too, so neither ever goes into a file that is committed.
