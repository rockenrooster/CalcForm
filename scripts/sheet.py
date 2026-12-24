#!/usr/bin/env python3
"""A style at the moments that matter, in one picture (captures/sheet-<style>.jpg): at rest, while typing, a tenth, three and six
tenths of a second into = , a fifth and half a second into AC, a long number. With --push the shaders on this PC are checked and
sent to the running development build first, so nothing has to be built.
  python scripts/sheet.py <style ...> [--push] [--phone SERIAL] [--width 400] [--only rest,equals3] [--land]"""
import argparse, io, os, subprocess, sys, time
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ap = argparse.ArgumentParser(); ap.add_argument('styles', nargs='+'); ap.add_argument('--phone', default=os.environ.get('T', 'emulator-5592')); ap.add_argument('--push', action='store_true')
ap.add_argument('--width', type=int, default=400); ap.add_argument('--only', default=''); ap.add_argument('--cols', type=int, default=8); ap.add_argument('--land', action='store_true'); a = ap.parse_args()
ADB = os.path.join(os.environ['LOCALAPPDATA'], 'Android', 'Sdk', 'platform-tools', 'adb.exe'); APP = 'dev.calcform.calc.debug'
def adb(*c): return subprocess.run([ADB, '-s', a.phone, *c], capture_output=True).stdout
def do(cmds): adb('shell', "am broadcast -n %s/dev.calcform.calc.dev.DevReceiver --es do '%s'" % (APP, cmds))
MOMENTS = [('rest', 'keys C; wait 1500; keys 1234567890', 3.6), ('typing', 'keys C98.6; wait 60; keys 5', 1.05), ('equals1', 'keys C12*7==; wait 1300; fx equals 0.1', 2.8), ('equals3', 'keys C12*7==; wait 1300; fx equals 0.3', 3.0),
           ('equals6', 'keys C12*7==; wait 1300; fx equals 0.6', 3.3), ('clear2', 'keys C2748163; wait 900; fx clear 0.2', 2.4), ('clear5', 'keys C2748163; wait 900; fx clear 0.5', 2.7), ('long', 'number 300', 1.5)]
if APP not in adb('shell', "dumpsys activity activities | grep -E 'ResumedActivity'").decode(errors='replace'): sys.exit('stopped: CalcForm is not in front on this device')
if a.push:
    r = subprocess.run([sys.executable, os.path.join(ROOT, 'scripts', 'check-shaders.py'), *[s.lower() for s in a.styles], '--quality', '2'], capture_output=True, text=True)
    if r.returncode: sys.exit(r.stdout)
    dev = '/sdcard/Android/data/%s/files/dev' % APP
    adb('shell', 'rm -rf %s/shaders; mkdir -p %s' % (dev, dev)); adb('push', os.path.join(ROOT, 'app', 'src', 'main', 'assets', 'shaders'), dev + '/'); do('reload')
since = adb('shell', "date '+%m-%d %H:%M:%S.000'").decode().strip()
only = a.only.split(',') if a.only else [m[0] for m in MOMENTS]
for s in a.styles:
    do('fx off; labels off; stats off; tilt 0.0 0.0; speed 45; style %s' % s); time.sleep((3.2 if a.push else 2.6) + (3.0 if s == a.styles[0] else 0.0)); pics = []
    for name, cmds, wait in MOMENTS:
        if name not in only: continue
        do('fx off; ' + cmds); time.sleep(wait)
        im = Image.open(io.BytesIO(adb('exec-out', 'screencap', '-p'))).convert('RGB'); pics.append(im.resize((a.width, round(im.height * a.width / im.width)), Image.LANCZOS))
    do('fx off'); cols = min(a.cols, len(pics)); rows = (len(pics) + cols - 1) // cols; h = pics[0].height
    out = Image.new('RGB', (cols * (a.width + 6) - 6, rows * (h + 6) - 6), (40, 40, 40))
    for i, p in enumerate(pics): out.paste(p, ((i % cols) * (a.width + 6), (i // cols) * (h + 6)))
    os.makedirs(os.path.join(ROOT, 'captures'), exist_ok=True); out.save(os.path.join(ROOT, 'captures', 'sheet-%s.jpg' % s), quality=90); print('sheet-%s.jpg' % s, out.size, flush=True)
log = adb('logcat', '-d', '-T', since, '-v', 'brief', 'CalcForm/GL:W', 'CalcForm.Sound:W', 'AndroidRuntime:E', '*:S').decode(errors='replace').strip().splitlines()
print('\n'.join(list(dict.fromkeys(l[:260].split('): ', 1)[-1] for l in log if not l.startswith('---------') and '\tat ' not in l))[:14]))
