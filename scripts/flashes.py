#!/usr/bin/env python3
"""Checks the limit on flashes frame by frame on the emulator: holds = in every style given while the app writes down how bright each
of the 4 x 8 fields of the screen was and what the limit believed (`stats on flashes trace`), then counts as engine/count.glsl does.
  python scripts/flashes.py [style ...] [--seconds 20] [--tap] [--show]     --show prints the worst second"""
import argparse, glob, os, subprocess, sys, time
import numpy as np
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ap = argparse.ArgumentParser(); ap.add_argument('styles', nargs='*'); ap.add_argument('--phone', default='emulator-5592'); ap.add_argument('--seconds', type=float, default=20); ap.add_argument('--tap', action='store_true'); ap.add_argument('--show', action='store_true')
a = ap.parse_args(); ADB = os.path.join(os.environ['LOCALAPPDATA'], 'Android', 'Sdk', 'platform-tools', 'adb.exe'); APP = 'dev.calcform.calc.debug'; FILE = '/sdcard/Android/data/%s/files/dev/flashes.csv' % APP
def adb(*c): return subprocess.run([ADB, '-s', a.phone, *c], capture_output=True).stdout.decode(errors='replace')
def do(c): adb('shell', "am broadcast -n %s/dev.calcform.calc.dev.DevReceiver --es do '%s'" % (APP, c))

def count(t, L, step=0.1):
    """Rises by more than step after a fall by as much: their times."""
    bright, turn, out = False, L[0], []
    for x, l in zip(t, L):
        if bright:
            turn = max(turn, l)
            if l < turn - step: bright, turn = False, l
        else:
            turn = min(turn, l)
            if l > turn + step: bright, turn = True, l; out.append(x)
    return out
def worst(times): return max(((sum(1 for y in times if x - 1.0 <= y <= x), x) for x in times), default=(0, 0))

w, h = (int(v) for v in adb('shell', 'wm size').split()[-1].split('x')); at = (w // 2, int(h * 0.942)); bad = 0
for s in [x.lower() for x in a.styles] or [os.path.splitext(os.path.basename(p))[0] for p in sorted(glob.glob(os.path.join(ROOT, 'app/src/main/assets/shaders/styles/*.glsl')))]:
    do('stats off; fx off; labels off; style %s; keys C2*3=' % s); time.sleep(4.5); do('stats on flashes trace'); time.sleep(0.5)
    if a.tap: adb('shell', 'for i in $(seq 1 %d); do input tap %d %d; done' % (a.seconds * 9, *at))
    else: adb('shell', 'input swipe %d %d %d %d %d' % (*at, *at, a.seconds * 1000))
    time.sleep(1.0); do('stats off'); time.sleep(0.6)
    rows = [r.split(',') for r in adb('exec-out', 'cat', FILE).splitlines()]; rows = np.array([[float(v) for v in r] for r in rows if len(r) == 386])
    t, digits, all_ = rows[:, 0], rows[:, 1], rows[:, 2:]; say = []; show = []
    # What the screen showed (32 fields of luminance, 32 of red); then, for 4 columns of the one and 4 of the other: turning point, tokens, gain, light without the limit, light shown one frame ago.
    order = [r * 8 + c for r in range(8) for c in range(4)] + [r * 8 + c + 4 for r in range(8) for c in range(4)]
    turn, tokens, gain, raw, shown = (all_[:, 64 + 64 * k:128 + 64 * k][:, order] for k in range(5)); shown = np.vstack([shown[1:], shown[-1:]])
    for what, o in (('light', 0), ('red', 32)):
        seen, believed = all_[:, o:o + 32], shown[:, o:o + 32]
        n = [worst(count(t, seen[:, i])) for i in range(32)]; f = max(range(32), key=lambda i: n[i][0]); err = np.abs(seen - believed)[2:-2]; e = err.argmax(); bad += n[f][0] > 3
        say.append('%s: at most %d in a second (field %d,%d at %.1f s), off by %.3f at most (%d,%d at %.1f s), %.4f on average' % (what, n[f][0], f % 4, f // 4, n[f][1] - t[0], err.max(), e % 32 % 4, e % 32 // 4, t[2 + e // 32] - t[0], err.mean()))
        if a.show and n[f][0] > 1:
            rises = set(count(t, seen[:, f])); show.append('  %s, the worst second, field %d,%d:' % (what, f % 4, f // 4)); i = o + f
            for r in np.flatnonzero((t > n[f][1] - 1.25) & (t < n[f][1] + 0.1)): show.append('  %7.3f  seen %.3f  believed %.3f  raw %.3f  gain %.2f  tokens %.2f  turn %+.3f %s digits %d' % (t[r] - t[0], seen[r, f], believed[r, f], raw[r, i], gain[r, i], tokens[r, i], turn[r, i], '<- flash' if t[r] in rises else '', digits[r]))
    print('%-14s %4.0f fps  %s' % (s, len(t) / (t[-1] - t[0]), '\n                         '.join(say)), flush=True)
    if show: print('\n'.join(show))
sys.exit(1 if bad else 0)
