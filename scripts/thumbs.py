#!/usr/bin/env python3
"""Takes pictures from the running development build on the emulator (1080 x 2400), every style with a number that suits it.
  python scripts/thumbs.py [style ...]      the gallery's: app/src/main/assets/thumbs/<style>.webp
  python scripts/thumbs.py --readme         the README's: docs/styles.jpg, docs/equals.jpg"""
import os, sys, time
from PIL import Image
from app import App, ROOT, styles
NUMBER = dict(candy='12.5', supernova='1054', frost='273.15n', comic='1001', magma='1200', neon='808', bricks='2048', deep_sea='10935', slime='99.9', chrome='80', gold='79', arcade='99999', party='365', storm='300', paper='841',
              holo='360', cockpit='3600', chalk='1729', steam='1765', fireworks='2027', stained_glass='1163', disco='1977', plasma='10000', beach='3.14')
W, H = 330, 423                                   # the gallery's; the same shape as a card in ui/Gallery.kt
app = App()
def still(s):
    app.do('fx off; labels off; stats off; tilt 0 0; open NONE; big off'); app.style(s); app.do('speed 120; keys C'); time.sleep(1.6); app.do('keys ' + NUMBER.get(s, '123')); time.sleep(3.2); return app.shot()
def sheet(pics, across, width, name):
    h = round(pics[0].height * width / pics[0].width); g = 8; o = Image.new('RGB', (across * (width + g) + g, -(-len(pics) // across) * (h + g) + g), (18, 18, 24))
    for i, p in enumerate(pics): o.paste(p.resize((width, h), Image.LANCZOS), (g + i % across * (width + g), g + i // across * (h + g)))
    p = os.path.join(ROOT, 'docs', name); o.save(p, quality=84, optimize=True, progressive=True); print(name, o.size, os.path.getsize(p) // 1024, 'KB')
if '--readme' in sys.argv:
    sheet([still(s) for s in styles([])], 8, 232, 'styles.jpg'); pics = []
    for s, sum_, t in (('supernova', '1728*12', 0.42), ('comic', '256*4', 0.40), ('slime', '111*9', 0.38), ('fireworks', '2027*5', 0.62), ('plasma', '4096*4', 0.34), ('party', '365*4', 0.50)):
        app.style(s); app.do('fx off; speed 120; keys C%s' % sum_); time.sleep(3.0); app.do('fx equals %s' % t); time.sleep(3.0); pics.append(app.shot()); app.do('fx off')
    sheet(pics, 6, 310, 'equals.jpg'); app.do('keys C'); sys.exit()
out = os.path.join(ROOT, 'app/src/main/assets/thumbs'); os.makedirs(out, exist_ok=True); total = 0
for s in styles(sys.argv[1:]):
    im = still(s); w = im.width; h = round(w * H / W); y = round(im.height * 0.108); p = os.path.join(out, s + '.webp')
    im.crop((0, y, w, y + h)).resize((W, H), Image.LANCZOS).save(p, 'WEBP', quality=82, method=6); total += os.path.getsize(p); print(s, os.path.getsize(p) // 1024, 'KB', flush=True)
print('all together %d KB' % (total // 1024))
