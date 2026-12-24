#!/usr/bin/env python3
"""The last look at every style on a phone, a minute each: real touches type, tap = as fast as they can, stop a long sum with AC, the phone is
turned, the app is left and opened again. Says what went wrong, and the frame rates while it was touched.
  python scripts/soak.py [style ...] --phone SERIAL              (lock the phone first: scripts/device.ps1)
  python scripts/soak.py magma --heat 10 --phone SERIAL          ten minutes without a rest in one style: does warmth slow it down?"""
import argparse, os, re, sys, threading, time
from app import APP, ROOT, App, styles
ap = argparse.ArgumentParser(); ap.add_argument('styles', nargs='*'); ap.add_argument('--phone', default=os.environ.get('T')); ap.add_argument('--heat', type=float, default=0); a = ap.parse_args()
if not a.phone: sys.exit('which phone? --phone SERIAL')
app = App(a.phone); app.do('update off; big off; open NONE; labels off; fx off; bench 0; skip ; scale 0; calm off; turn port'); time.sleep(2)
STATS = re.compile(r'stats (\w+) ([\d.]+) fps, (\d+) of (\d+) late, scale ([\d.]+), cpu ([\d.]+) ms \(longest frame ([\d.]+)\)')
def at(b): return '%d %d' % ((b[0] + b[2]) / 2, (b[1] + b[3]) / 2)
def during(shell, seconds):
    """Runs a loop of touches on the phone for so long; frames a second, late frames, all frames, the lowest scale."""
    app.do('stats off; stats on'); time.sleep(0.3); since = app.now()
    app.sh('end=$(($(date +%%s) + %d)); while [ $(date +%%s) -lt $end ]; do %s; done' % (seconds, shell)); v = STATS.findall(app.log(since, 'CalcForm/GL'))[1:]
    if not v: return float('nan'), 0, 0, 0.0
    late, drawn = sum(int(x[2]) for x in v), sum(int(x[3]) for x in v); return min(float(x[1]) for x in v), late, drawn, min(float(x[4]) for x in v)
def warm():
    b = app.sh('dumpsys battery'); t = app.sh('dumpsys thermalservice'); m = re.search(r'Thermal Status: (\d)', t); return '%.1f C, thermal status %s' % (int(re.search(r'temperature: (\d+)', b).group(1)) / 10, m.group(1) if m else '?')
keys = app.where(); tap = lambda *k: '; '.join('input tap ' + at(keys[x]) for x in k)
born = app.now(); wrong = []
if a.heat:
    s = styles(a.styles)[0]; app.style(s); app.do('keys C7*3='); print(s, warm()); t0 = time.time()
    while time.time() - t0 < a.heat * 60:
        app.do('keys C7*3='); f = during(tap('D1', 'EQUALS', 'EQUALS', 'EQUALS', 'D5', 'EQUALS', 'EQUALS', 'EQUALS'), 26); print('%5.1f min  %.1f fps, %d of %d late, scale %.2f, %s' % (((time.time() - t0) / 60,) + f + (warm(),)), flush=True)
else:
    for s in styles(a.styles):
        here = []
        def check(ok, what):
            if not ok: here.append(what)
        began = time.time(); app.style(s, 0.0); load = time.time() - began; time.sleep(1.5); app.do('keys C'); time.sleep(0.4)
        typed = during(tap('D1', 'D2', 'D3', 'D4', 'MUL', 'D5', 'D6', 'EQUALS', 'BACK', 'CLEAR'), 11)
        app.do('keys C7*3='); time.sleep(0.5); fast = during(tap('EQUALS', 'EQUALS', 'EQUALS', 'EQUALS'), 11); app.do('stats off')
        # AC in the middle of a sum of seconds.
        app.do('number 25000000'); time.sleep(1.8); app.do('keys s'); time.sleep(0.35); busy = app.say() or ''; app.sh(tap('CLEAR')); time.sleep(0.35); after = app.say() or ''; check('busy' in busy, 'the long sum was over already (%s)' % busy); check(after == '0 (1), idle', 'after AC: ' + after)
        # Turned, and turned back.
        app.do('keys 42*2='); time.sleep(0.4); app.do('turn land'); time.sleep(2.5); wide = app.where(); check(wide['EQUALS'][2] > keys['EQUALS'][2] * 1.2, 'did not turn')
        app.sh('input tap ' + at(wide['EQUALS'])); time.sleep(0.6); check((app.say() or '').startswith('168'), '= on its side: %s' % app.say()); side = app.shot(); app.do('turn port'); time.sleep(2.5); app.sh(tap('EQUALS')); time.sleep(0.6); check((app.say() or '').startswith('336'), '= upright again: %s' % app.say())
        # Left and opened again.
        app.sh('input keyevent KEYCODE_HOME'); time.sleep(1.5); app.sh('am start -n %s/dev.calcform.calc.MainActivity' % APP); time.sleep(2.0); app.sh(tap('EQUALS')); time.sleep(0.6); check((app.say() or '').startswith('672'), '= after coming back: %s' % app.say()); check(app.ask('shown', r'shown (\w+)') == s.upper(), 'another style after coming back')
        folder = os.path.join(ROOT, 'captures', 'soak'); os.makedirs(folder, exist_ok=True); app.shot().save(os.path.join(folder, s + '.png')); side.save(os.path.join(folder, s + '-side.png'))
        for n, f in (('typing', typed), ('=', fast)): check(f[0] > 57 and f[1] <= max(2, f[2] * 0.01), '%s: %.1f fps, %d of %d late' % ((n,) + f[:3]))
        print('%-13s there after %.1f s | typing %.1f fps, %d of %d late, scale %.2f | = %.1f fps, %d of %d late, scale %.2f | %s | %.0f s | %s' % ((s, load) + typed + fast + (warm(), time.time() - began, 'WRONG: ' + '; '.join(here) if here else 'all checks passed')), flush=True); wrong += ['%s: %s' % (s, x) for x in here]
app.do('stats off; turn free; keys C')
bad = [l for l in app.sh("logcat -d -T '%s' '*:E'" % born).split('\n') if re.search('calcform|AndroidRuntime|FATAL|CalcForm', l)]
print('errors in the log: %d' % len(bad)); print('\n'.join(x[:200] for x in bad[:8])); print('wrong:\n  ' + '\n  '.join(wrong) if wrong else 'nothing wrong')
