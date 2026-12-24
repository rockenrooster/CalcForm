#!/usr/bin/env python3
"""Every style once on another screen, as a contact sheet: on its side, as a tablet, as a small phone with large type, at 1440 x 3120.
  python scripts/room.py land|tablet|tabletland|small|big|pixel [style ...]      -> captures/room-<which>.jpg   (emulator only: it changes the display's size and puts it back)"""
import os, sys, time
from PIL import Image
from app import App, ROOT, styles
which = sys.argv[1]; app = App(); size, density, cmds = {'land': ('', '', 'turn land'), 'tablet': ('1600x2560', '320', 'turn port'), 'tabletland': ('2560x1600', '320', ''), 'small': ('', '', 'room 1.23 1.3'), 'big': ('', '', 'big on'), 'pixel': ('1440x3120', '560', 'turn port')}[which]
was = [l.split()[-1] for l in (app.sh('wm size').strip().split('\n')[-1], app.sh('wm density').strip().split('\n')[-1])]; pics = []
try:
    if size: app.sh('wm size %s; wm density %s' % (size, density)); time.sleep(2)
    app.do('fx off; labels off; stats off; open NONE; ' + (cmds or 'wait 1')); time.sleep(4); app.do('speed 60; keys C123456*7=')
    for s in styles(sys.argv[2:]): app.style(s, 1.0); im = app.shot(); k = 470 if im.width > im.height else 250; pics.append(im.resize((k, round(im.height * k / im.width)), Image.LANCZOS)); print(s, im.size, flush=True)
finally:
    app.do('turn free; room 1 1; big off')
    if size: app.sh('wm size %s; wm density %s' % tuple(was))
w, h = pics[0].size; n = 4 if w > h else 8; out = Image.new('RGB', (n * (w + 6), -(-len(pics) // n) * (h + 6)), (40, 40, 40))
for i, p in enumerate(pics): out.paste(p, (i % n * (w + 6), i // n * (h + 6)))
out.save(os.path.join(ROOT, 'captures', 'room-%s.jpg' % which), quality=88); print(out.size)
