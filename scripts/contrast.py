#!/usr/bin/env python3
"""Measures how well the number and the key signs can be read, in the running development build: the same frozen moment is taken
twice, as it is and with only figures and signs (white on black). For every figure and every sign, the light of its ink is
compared with the light of the pixels right around it (WCAG contrast). Wanted: figures 7:1, signs 4.5:1.
  python scripts/contrast.py [style ...] [--phone SERIAL] [--keep] [--at rest,0.1,0.3,0.6] [--number 1234.5]
Without a phone: the emulator. What is too weak is shown in captures/weak.jpg; --keep leaves all pictures in captures/contrast. Styles default to every file in styles/."""
import argparse, glob, io, os, re, subprocess, sys, time
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ap = argparse.ArgumentParser(); ap.add_argument('styles', nargs='*'); ap.add_argument('--phone', default=os.environ.get('T', 'emulator-5592')); ap.add_argument('--keep', action='store_true')
ap.add_argument('--at', default='rest,typing,0.1,0.3,0.6,long'); ap.add_argument('--figures', type=float, default=7.0); ap.add_argument('--signs', type=float, default=4.5)
a = ap.parse_args()
ADB = os.path.join(os.environ['LOCALAPPDATA'], 'Android', 'Sdk', 'platform-tools', 'adb.exe')
APP = 'dev.calcform.calc.debug'
def adb(*c): return subprocess.run([ADB, '-s', a.phone, *c], capture_output=True).stdout
def do(cmds): adb('shell', "am broadcast -n %s/dev.calcform.calc.dev.DevReceiver --es do '%s'" % (APP, cmds))
def front(): return APP in adb('shell', "dumpsys activity activities | grep -E 'ResumedActivity'").decode(errors='replace')
def shot(): return Image.open(io.BytesIO(adb('exec-out', 'screencap', '-p'))).convert('RGB')

def boxes():
    """Where keys and number are, as the app itself says (dev/DevReceiver, 'where')."""
    since = adb('shell', "date '+%m-%d %H:%M:%S.000'").decode().strip(); do('where'); time.sleep(0.5)
    log = adb('logcat', '-d', '-T', since, '-s', 'CalcForm:I').decode(errors='replace')
    m = re.findall(r'where (.*)', log)
    if not m: sys.exit('the app does not answer: is a development build running on %s?' % a.phone)
    return {k: tuple(float(x) for x in v.split(',')) for k, v in (p.split('=') for p in m[-1].split())}

def light(im):
    c = np.asarray(im, np.float32) / 255; c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return c @ np.array([0.2126, 0.7152, 0.0722], np.float32)

def grow(m, r):
    """The mask, r pixels wider all round."""
    im = Image.fromarray((m * 255).astype(np.uint8))
    while r > 0: k = min(r, 4); im = im.filter(ImageFilter.MaxFilter(2 * k + 1)); r -= k
    return np.asarray(im) > 127

def pieces(m):
    """Columns of ink that belong together, row by row: the figures of a number."""
    out = []; rows = np.flatnonzero(m.any(1))
    if not len(rows): return out
    for r in np.split(rows, np.flatnonzero(np.diff(rows) > 1) + 1):
        cols = np.flatnonzero(m[r[0]:r[-1] + 1].any(0))
        for c in np.split(cols, np.flatnonzero(np.diff(cols) > 1) + 1): own = np.flatnonzero(m[r[0]:r[-1] + 1, c[0]:c[-1] + 1].any(1)); out.append((c[0], r[0] + own[0], c[-1] + 1, r[0] + own[-1] + 1))
    return out

def ratio(L, ink, box, reach):
    """Contrast of the ink inside box with what is up to reach px around it."""
    x0, y0, x1, y1 = (int(v) for v in box); p = reach + 6; x0 = max(x0 - p, 0); y0 = max(y0 - p, 0); x1 += p; y1 += p
    m, l = ink[y0:y1, x0:x1], L[y0:y1, x0:x1]
    core = ~grow(~m, 1)
    if core.sum() < 12: core = m
    ring = grow(m, reach) & ~grow(m, max(1, reach - 3) if reach < 5 else 2)
    if core.sum() < 6 or ring.sum() < 12: return None
    i, o = float(l[core].mean()), float(l[ring].mean())
    return (max(i, o) + 0.05) / (min(i, o) + 0.05)

def measure(where, still=False):
    pic = shot()
    for _ in range(8 if still else 0):         # the clock stands still when two pictures are the same
        time.sleep(0.2); again = shot(); same = np.array_equal(np.asarray(pic)[::7, ::7], np.asarray(again)[::7, ::7]); pic = again
        if same: break
    do('labels on'); time.sleep(0.45); mask = shot(); do('labels off')
    L, ink = light(pic), np.asarray(mask.convert('L')) > 140
    x0, y0, x1, y1 = (int(v) for v in where['number']); fig = np.zeros_like(ink); fig[max(0, y0 - 40):y1 + 40, x0 - 30:x1 + 30] = ink[max(0, y0 - 40):y1 + 40, x0 - 30:x1 + 30]
    figures = []
    for b in pieces(fig):
        h = b[3] - b[1]
        if b[3] > y1 - 45 and h < 100: continue         # a number that can be scrolled fades out at the edge
        r = ratio(L, fig, b, max(3, round(0.055 * h)))        # the edge is what the eye reads: an outline counts, what lies behind it does not
        if r and h > 6: figures.append((r, b))
    signs = []
    for k, b in where.items():
        if k == 'number': continue
        m = np.zeros_like(ink); m[int(b[1]):int(b[3]), int(b[0]):int(b[2])] = ink[int(b[1]):int(b[3]), int(b[0]):int(b[2])]
        ys = np.flatnonzero(m.any(1)); xs = np.flatnonzero(m.any(0))
        if len(ys) > 4: r = ratio(L, m, (xs[0], ys[0], xs[-1] + 1, ys[-1] + 1), 6); signs.append((r or 0, k, b))
        else: signs.append((0, k, b))
    return pic, figures, signs

if not front(): sys.exit('stopped: CalcForm is not in front on this device')
styles = [s.lower() for s in a.styles] or [os.path.splitext(os.path.basename(p))[0] for p in sorted(glob.glob(os.path.join(ROOT, 'app/src/main/assets/shaders/styles/*.glsl')))]
bad = 0; weak = []
for s in styles:
    do('fx off; labels off; stats off; tilt 0 0; style %s' % s); time.sleep(4.0)
    where = boxes(); line = []
    for at in a.at.split(','):
        if at == 'long': do('fx off; number 300'); time.sleep(1.6)
        elif at == 'rest': do('fx off; speed 60; keys C1234567890'); time.sleep(3.0)
        elif at == 'typing': do('fx off; speed 60; keys C98765.4321; wait 250'); time.sleep(1.6)
        else: do('fx off; speed 60; keys C6789*43==; wait 1200; fx equals %s' % at); time.sleep(3.2 + float(at))
        pic, figures, signs = measure(where, at[0].isdigit())
        f, fb = min(figures) if figures else (0, None); g = min(signs)[0]; ok = f >= a.figures and g >= a.signs; bad += not ok
        line.append('%s %.1f/%.1f%s' % (at, f, g, '' if ok else ' (%s)' % ', '.join(([('figure at %d,%d' % fb[:2]) if fb else 'no figures'] if f < a.figures else []) + (['%s' % ' '.join(k for r, k, _ in signs if r < a.signs)] if g < a.signs else []))))
        for r, b, n in sorted([(r, b, 'figure') for r, b in figures if r < a.figures])[:3] + [(r, b, k) for r, k, b in sorted(signs) if r < a.signs][:3]: weak.append(('%s %s %s %.1f' % (s, at, n, r), pic.crop((int(b[0]) - 50, int(b[1]) - 40, int(b[2]) + 50, int(b[3]) + 40))))
        if a.keep: d = os.path.join(ROOT, 'captures', 'contrast'); os.makedirs(d, exist_ok=True); pic.save(os.path.join(d, '%s-%s.png' % (s, at)))
    print('%-14s %s' % (s, '   '.join(line)), flush=True)
do('fx off; labels off; tilt off')
if weak:
    W, H, N = 230, 200, 8; sheet = Image.new('RGB', (W * N, H * ((min(len(weak), 64) + N - 1) // N)), (30, 30, 30)); pen = ImageDraw.Draw(sheet)
    for i, (t, im) in enumerate(weak[:64]): f = min((W - 6) / im.width, (H - 18) / im.height); sheet.paste(im.resize((int(im.width * f), int(im.height * f)), Image.LANCZOS), (i % N * W, i // N * H + 14)); pen.text((i % N * W, i // N * H), t, fill=(255, 255, 255))
    sheet.save(os.path.join(ROOT, 'captures', 'weak.jpg'), quality=92)
print('figures/signs, wanted %.1f/%.1f: %s' % (a.figures, a.signs, 'all good' if not bad else '%d moments too weak' % bad))
sys.exit(1 if bad else 0)
