#!/usr/bin/env python3
"""Compiles every shader the engine can build, assembled exactly as engine/Loader.kt and Programs.kt do, with glslangValidator,
at every quality; links each pair of stages too.   python scripts/check-shaders.py [style ...] [--quality 2]"""
import concurrent.futures as cf, glob, os, re, shutil, subprocess, sys, tempfile

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'app', 'src', 'main', 'assets', 'shaders')
KT = os.path.join(ROOT, '..', '..', 'java', 'dev', 'calcform', 'calc', 'engine', 'Loader.kt')

def read(p):
    with open(os.path.join(ROOT, p), encoding='utf-8') as f: return f.read()

SRC = open(KT, encoding='utf-8').read()
def const(name):
    """A string constant of Loader.kt, so that both sides always use the same text."""
    m = re.search(r'const val %s = "((?:[^"\\]|\\.)*)"' % name, SRC)
    return m.group(1).encode().decode('unicode_escape')
BAKE, LOOKUPS, BACK_MAIN, WORLD_MAIN, SPRITE_MAIN, SPRITE_SHOWN, SPRITE_OVER, NO_MOVE, LABEL_AT = map(const, ('BAKE', 'LOOKUPS', 'BACK_MAIN', 'WORLD_MAIN', 'SPRITE_MAIN', 'SPRITE_SHOWN', 'SPRITE_OVER', 'NO_MOVE', 'LABEL_AT'))

def colours(code):
    def f(m):
        c = int(m.group(1), 16)
        return 'vec3(%s)' % ', '.join('%.5f' % (x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4) for x in ((c >> s & 255) / 255 for s in (16, 8, 0)))
    return re.sub(r'#([0-9a-fA-F]{6})\b', f, code)

def sections(text):
    out, cur = [], dict(kind='', name='', args={}, line=1, code=[])
    for n, l in enumerate(text.split('\n'), 1):
        if l.startswith('//@'):
            out.append(cur)
            t = [w.replace('"', '') for w in re.findall(r'(?:[^\s"]|"[^"]*")+', l[3:])]
            cur = dict(kind=t[0], name=t[1] if len(t) > 1 and '=' not in t[1] else '', args=dict(x.split('=', 1) for x in t[1:] if '=' in x), line=n + 1, code=[])
        else: cur['code'].append(l)
    out.append(cur)
    for s in out: s['raw'] = colours('\n'.join(s['code']) + '\n'); s['src'] = '#line %d\n%s' % (s['line'], s['raw'])
    return [s for s in out if s['kind'] or s['raw'].strip()]

FRAME, CORE, SHAPE, LEAVE, CHANGE, LIB_FINAL = (read('lib/%s.glsl' % n) + '\n' for n in ('frame', 'core', 'shape', 'leave', 'change', 'final'))
DEV = '#define DEV 1\n'
def defines(post):
    """PostSpec.defines in engine/Look.kt."""
    f = lambda k, d: float(post.get(k, d))
    return ('#define FLAT 1\n' if f('flat', 0) > 0.5 else '') + ('#define SATURATION 1\n' if f('saturation', 1) != 1 else '') + ('#define CONTRAST 1\n' if f('contrast', 0) != 0 else '') + ('#define HUE 1\n' if f('hue', 0) > 0.5 else '')
def head(kind, q): return '#version 300 es\n#define %s 1\n' % kind + ('#define ENCODE 1\n' if kind == 'FRAGMENT' and q == 1 else '') + '#define QUALITY %d\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\n%s%s' % (q, FRAME, CORE)
def cap(s): return s[:1].upper() + s[1:]
def fullscreen(top='#version 300 es\n', first=''): return top + 'void main() { ' + first + ' vec2 p = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2); gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0); }\n'

def jobs_for(path, own, name, qualities, plain=False):
    parts = sections(read(path))
    if not plain and not any(s['kind'] == 'sprites' and s['args'].get('when') == 'party' for s in parts): parts += [s for s in sections(read('engine/party.glsl')) if s['kind']]
    first = lambda kind, of=None: next((s for s in (of or parts) if s['kind'] == kind), None)
    args = lambda kind: (next((s for s in own if s['kind'] == kind), None) or dict(args={}))['args']
    type_, pad = args('type'), args('pad')
    FINAL = defines((first('post') or dict(args={}))['args']) + LIB_FINAL
    common = '\n'.join(s['src'] for s in parts if s['kind'] == 'common') + '\n'
    bakes = [s for s in parts if s['kind'] == 'bake']; names = []
    for b in bakes: names += [b['name']] + ([b['name'] + '2'] if int(b['args'].get('out', 1)) > 1 else [])
    samplers = lambda n: ''.join('uniform highp sampler2D b_%s;\n' % x for x in names[:n])
    assert len(names) <= 4, '%s: at most four bakes' % name       # 16 texture units in all
    once = []
    for s in parts:
        if s['kind'] != 'frame': continue
        for l in s['raw'].split('\n'):
            l = l.split('//')[0].strip()
            if not l: continue
            m = re.fullmatch(r'(float|vec2|vec3|vec4) (\w+) = (.+);', l)
            assert m, '%s: //@frame takes "type name = value;", one a line: %s' % (name, l)
            once.append(m.groups())
    flat = lambda way: ''.join('flat %s %s %s;\n' % (way, t, n) for t, n, _ in once)
    sets = ' '.join('%s = %s;' % (n, e) for _, n, e in once)
    none = ('#define NO_FRAME 1\n' if once else '') + common
    allof = samplers(len(names)) + LOOKUPS
    for q in qualities:
        fh, vh = head('FRAGMENT', q), head('VERTEX', q)
        screen = fullscreen(vh + flat('out') + common, sets) if once else fullscreen()
        made = 0
        for b in bakes:
            two = int(b['args'].get('out', 1)) > 1
            if 'text' in b['args']: made += 1; continue
            yield name, 'bake ' + b['name'], q, fullscreen(), fh + samplers(made) + BAKE + ('layout(location = 1) out vec4 o2;\n' if two else '') + common + b['src']
            made += 2 if two else 1
        if first('back'): yield name, 'back', q, screen, fh + allof + flat('in') + common + first('back')['src'] + BACK_MAIN
        yield name, 'main', q, screen, fh + allof + flat('in') + common + first('main')['src'] + WORLD_MAIN
        shape = pad.get('shape', 'round'); shape = 'round' if plain and shape == 'own' else shape
        outline = SHAPE + 'float keyShape(vec2 p, vec2 b, float r, float seed) { return shape%s(p, b, r, seed); }\n' % cap(shape)
        K = sections(read('engine/keys.glsl')); key = first('keys')
        kv = lambda define: vh + define + FINAL + ('#define ONCE 1\n' + flat('out') if once else '') + common + ('void onceAll() { %s }\n' % sets if once else '') + (first('move')['src'] if first('move') else NO_MOVE) + first('vert', K)['raw']
        if key['args'].get('cache') != '0': yield name, 'key cache', q, kv('#define CACHED 1\n'), fh + '#define CACHED 1\n' + FINAL + first('frag', K)['raw']
        for dev in ('', DEV):
            yield name, 'keys', q, kv(''), \
                fh + FINAL + dev + allof + flat('in') + common + outline + ('' if key['args'].get('label') == 'own' else LABEL_AT) + key['src'] + first('frag', K)['raw']
        if float(pad.get('shadow', 0.45)) > 0 and not plain:
            S = sections(read('engine/shadow.glsl')); yield name, 'shadow', q, vh + first('vert', S)['raw'], fh + allof + none + outline + first('frag', S)['raw']
        D = sections(read('engine/digits.glsl')); digit = first('digits')
        way = type_.get('leave', 'pop'); seconds = float(type_.get('leaving', 1.1))
        if way == 'own' and first('leave'): leave = first('leave')['src']
        else:
            way = 'pop' if way == 'own' else way
            leave = 'void leave(inout Leave l) { %s }\n' % ('leaveSpiral(l, uBox.xy);' if way == 'spiral' else 'leaveStay(l, %.3f);' % seconds if way == 'stay' else 'leave%s(l);' % cap(way))
        dv = vh + FINAL + LEAVE + none + leave + first('vert', D)['raw']
        change = 'vec4 change(int g, int old, vec2 p, float t, inout float a) { return change%s(g, old, p, t, a); }\n' % cap(type_.get('change', 'roll'))
        for kind in ['digits', 'small digits'] + (['halo'] if 'vec4 halo(' in digit['raw'] else []):
            for dev in ('', DEV):
                yield name, kind, q, (vh + '#define HALO 1\n' + dv[len(vh):]) if kind == 'halo' else dv, fh + FINAL + dev + allof + 'uniform vec4 uType;\n' + CHANGE + change + ('' if kind == 'small digits' else none + digit['src']) + dict(halo='#define HALO 1\n', digits='').get(kind, '#define SMALL 1\n') + first('frag', D)['raw']
        for i, s in enumerate(parts):
            if s['kind'] != 'sprites': continue
            v, f = parts[i + 1], parts[i + 2]
            assert v['kind'] == 'vert' and f['kind'] == 'frag', '%s/%s needs //@vert and //@frag' % (name, s['name'])
            decl = allof + 'uniform float uCount;\n' + none + s['src'] + '\n'
            front = s['args'].get('layer') not in ('back', 'scene')
            yield name, s['name'], q, vh + decl + v['src'], fh + (FINAL if front else '') + decl + f['src'] + (SPRITE_MAIN if not front else SPRITE_OVER if s['args'].get('over') == '1' else SPRITE_SHOWN)

def engine_jobs():
    toned = set(re.search(r'TONED = setOf\(([^)]*)\)', open(os.path.join(os.path.dirname(KT), 'Programs.kt'), encoding='utf-8').read()).group(1).replace('"', '').replace(' ', '').split(','))
    for p in sorted(glob.glob(os.path.join(ROOT, 'engine', '*.glsl'))):
        name = os.path.splitext(os.path.basename(p))[0]
        if name in ('keys', 'digits', 'shadow', 'plain', 'party'): continue       # parts of every style
        parts = sections(read('engine/' + os.path.basename(p)))
        get = lambda k: next((s['raw'] for s in parts if s['kind'] == k), None); top = get('') or ''
        for more in ('', '#define FLAT 1\n#define SATURATION 1\n#define CONTRAST 1\n', '#define SATURATION 1\n#define HUE 1\n') if name == 'ground' else ('',):
            fin = more + LIB_FINAL if name in toned else ''
            yield 'engine', name, 3, (head('VERTEX', 3) + fin + top + get('vert')) if get('vert') else fullscreen(), head('FRAGMENT', 3) + fin + top + get('frag')

def main():
    args = sys.argv[1:]
    qualities = range(4)
    if '--quality' in args: i = args.index('--quality'); qualities = [int(args[i + 1])]; del args[i:i + 2]
    tool = shutil.which('glslangValidator') or next(iter(sorted(glob.glob(r'C:\VulkanSDK\*\Bin\glslangValidator.exe'), reverse=True)), None)
    if not tool: sys.exit('glslangValidator not found')
    files = [p for p in sorted(glob.glob(os.path.join(ROOT, 'styles', '*.glsl'))) if not args or os.path.splitext(os.path.basename(p))[0] in args]
    jobs = [] if args else list(engine_jobs())
    for p in files:
        name = os.path.splitext(os.path.basename(p))[0]; own = sections(read('styles/' + os.path.basename(p)))
        jobs += list(jobs_for('styles/' + os.path.basename(p), own, name, qualities)) + list(jobs_for('engine/plain.glsl', own, name + ' (plain)', [2], plain=True))
    tmp = tempfile.mkdtemp(prefix='cf-shaders-')
    def run(k):
        style, name, q, vs, fs = jobs[k]
        v, f = os.path.join(tmp, '%d.vert' % k), os.path.join(tmp, '%d.frag' % k)
        for path, src in ((v, vs), (f, fs)):
            with open(path, 'w', encoding='utf-8', newline='\n') as h: h.write(src)
        r = subprocess.run([tool, '-l', v, f], capture_output=True, text=True)
        return None if r.returncode == 0 else '[FAIL] %s / %s quality %d\n%s' % (style, name, q, '\n'.join(l.replace(tmp + os.sep, '') for l in (r.stdout + r.stderr).splitlines() if 'ERROR' in l or 'rror' in l or 'WARNING' in l or 'Linked' in l or l.startswith('    '))[:1500])
    with cf.ThreadPoolExecutor(4) as pool: bad = [b for b in pool.map(run, range(len(jobs))) if b]
    shutil.rmtree(tmp, ignore_errors=True)
    print('\n'.join(bad[:12]) + ('\n... %d failures' % len(bad)) if bad else 'ok: %d programs, %d styles' % (len(jobs), len(files)))
    sys.exit(1 if bad else 0)

main()
