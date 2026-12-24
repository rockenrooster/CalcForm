#!/usr/bin/env python3
"""How fast every style is on a phone: GPU time of a frame at rest, in the middle of forty quick = and in the middle of AC (told at the
fastest clock seen, see Renderer.bench), and the frames lost while somebody types and while = is held, as SurfaceFlinger saw them.
  python scripts/speed.py [style ...] --phone SERIAL [--parts rlbkfx]      (lock the phone first: scripts/device.ps1)
--parts: what single passes take while = is held (letters: dev/DevReceiver.kt, skip)."""
import argparse, glob, os, re, statistics, subprocess, sys, threading, time
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ap = argparse.ArgumentParser(); ap.add_argument('styles', nargs='*'); ap.add_argument('--phone', default=os.environ.get('T')); ap.add_argument('--parts', default=''); ap.add_argument('--scale', default='0.5'); a = ap.parse_args()
if not a.phone: sys.exit('which phone? --phone SERIAL')
ADB = os.path.join(os.environ['LOCALAPPDATA'], 'Android', 'Sdk', 'platform-tools', 'adb.exe'); APP = 'dev.calcform.calc.debug'
def sh(c): return subprocess.run([ADB, '-s', a.phone, 'shell', c], capture_output=True).stdout.decode(errors='replace').replace('\r', '')
def do(c): sh("am broadcast -n %s/dev.calcform.calc.dev.DevReceiver --es do '%s'" % (APP, c))
def bench(skip='', seconds=3.2):
    since = sh("date '+%m-%d %H:%M:%S.000'").strip(); do('skip ' + skip); time.sleep(seconds)
    v = [float(x) for x in re.findall(r'bench \w+ ([\d.]+) ms.*?without \[%s\]' % skip, sh("logcat -d -T '%s' -s CalcForm/GL:I" % since))]
    return statistics.median(v[1:] or v or [float('nan')])
def frames(what, seconds):
    layer = [l for l in sh('dumpsys SurfaceFlinger --list').split('\n') if l.startswith('SurfaceView') and 'calcform' in l][-1]
    t = threading.Thread(target=sh, args=(what,)); t.start(); time.sleep(seconds)
    v = [int(l.split()[1]) for l in sh("dumpsys SurfaceFlinger --latency '%s'" % layer).split('\n')[1:] if len(l.split()) == 3 and l.split()[1] not in ('0', '9223372036854775807')]; t.join()
    d = [(y - x) / 1e6 for x, y in zip(v, v[1:])]; return '%.1f fps %d late' % (1000 * len(d) / sum(d), sum(x > 20 for x in d)) if d else 'nothing drawn'
if APP not in sh("dumpsys activity activities | grep ResumedActivity"): sys.exit('stopped: CalcForm is not in front on this phone')
w, h = (int(x) for x in sh('wm size').split()[-1].split('x')); eq = '%d %d' % (w // 2, int(h * 0.942))
for s in [x.lower() for x in a.styles] or [os.path.splitext(os.path.basename(p))[0] for p in sorted(glob.glob(os.path.join(ROOT, 'app/src/main/assets/shaders/styles/*.glsl')))]:
    do('stats off; bench 0; skip ; labels off; fx off; scale 0; speed 60; style %s; keys C12*7=' % s); time.sleep(6)
    typing = frames('for i in $(seq 1 26); do input tap $((%d + %d * (i %% 3))) $((%d + %d * (i %% 3))); done' % (w * 0.14, w * 0.24, h * 0.59, h * 0.085), 2.6)
    do('keys C12*7='); time.sleep(1.5); held = frames('input swipe %s %s 5200' % (eq, eq), 5)
    do('scale %s; keys C123456789' % a.scale); time.sleep(4.5); do('bench 5'); time.sleep(2.0); rest = bench(); do('bench 0')
    do('fx off; keys C12*7='); time.sleep(3); do('speed 110; keys %s; fx equals 0.08' % ('=' * 40)); time.sleep(7); do('bench 5'); time.sleep(2.0); busy = bench()
    parts = ' '.join('%s %.1f' % (p, busy - bench(p)) for p in a.parts)
    do('bench 0; fx off; speed 60; keys C123456789*3='); time.sleep(3); do('fx clear 0.35'); time.sleep(1.5); do('bench 5'); time.sleep(2.0); gone = bench()
    print('%-13s rest %5.1f ms, = %5.1f ms, AC %5.1f ms | typing %s | = held %s%s' % (s, rest, busy, gone, typing, held, ' | ' + parts if parts else ''), flush=True)
    do('bench 0; skip ; fx off; scale 0; speed 60')
