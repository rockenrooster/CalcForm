// The keys: one quad each, moved by the vertex shader, painted by the style's key(). Assembled by engine/Loader.kt, which puts
// the style's code between the two parts and defines SHAPE and the numbers of //@pad. Painting them all is the most expensive
// thing on the screen, and most of them just lie there: those come out of a cache (CACHED), only the ones that do something
// are painted afresh.
//@vert
VARY vec2 vP; VARY mediump float vGain; flat VARY vec4 vA; flat VARY vec4 vB; flat VARY vec4 vC;
uniform vec4 uPad;    // x margin around a key that its material may paint in, px; y sinks so far when pressed, px; z corner radius 0..1 of the half height; w hop of the = shock
uniform vec4 uPadB;   // squash: wider, flatter when pressed; z height of a sign as a share of the key's height
uniform float uWhich; // -1: all keys in motion (or all there are, uAll 1), else: this one alone, at rest, into its cell of the cache
uniform float uAll;
uniform vec2 uCells;  // into how many cells a key is cut while a shock ring runs over it (0 = one quad)
uniform vec4 uWaveLight; // the light of the ring, as much of it as keys catch
VARY vec2 vUv; VARY mediump vec3 vWave; flat VARY vec4 vCombo; flat VARY vec2 vMany;
void main() {
#ifdef ONCE
    onceAll();
#endif
    int i = uWhich < -0.5 ? gl_InstanceID : int(uWhich); vec4 box = uKeyBox[i], k = uKey[i]; bool live = k.w > 9.5; k.w = mod(k.w, 10.0);
    if (uWhich > -0.5) k.xyz = vec3(0.0, 1e4, 0.0);
    vec2 b = box.zw, m = b + uPad.x, c = corner();
    if (uCells.x > 0.5) {
        // = is as wide as four others: those need fewer cells.
        vec2 n = i == 18 ? uCells : vec2(4.0, 3.0); int cell = gl_VertexID / 6, v = gl_VertexID % 6, cols = int(n.x); if (cell >= cols * int(n.y)) { gl_Position = GONE; return; }
        c = (vec2(cell % cols, cell / cols) + vec2(v == 1 || v == 3 || v == 4 ? 1.0 : 0.0, v == 2 || v == 3 || v == 5 ? 1.0 : 0.0)) / n * 2.0 - 1.0;
    }
    vP = c * m;
    vA = vec4(b, min(b.x, b.y) * uPad.z, k.x);
    vB = vec4(k.z, k.y, k.w, hash1(float(i) * 7.31 + 3.0));
    // The combo beside the = sign: its figures from the left, and how many. (To divide whole numbers takes a GPU long.)
    vCombo = vec4(0.0); vMany = vec2(0.0);
    if (i == 18 && uBoom.y > 1.5) { int n = min(int(uBoom.y + 0.5), 9999); vMany.x = n > 999 ? 4.0 : n > 99 ? 3.0 : n > 9 ? 2.0 : 1.0; for (int d = int(vMany.x) - 1; d >= 0; d--) { vCombo[d] = float(n % 10); n /= 10; } }
    vC = vec4(uPadB.z * 2.0 * min(b.y, b.x * 0.86) * (i == 18 ? 1.12 : 1.0), float(i), 0.0, 0.0);
    vec2 grow = 1.0 + uPadB.xy * k.x, at = box.xy + vec2(0.0, -uPad.y * k.x) + shove(box.xy) * uPad.w;
    keyMove(i, at, grow);
    vec2 cell = uKeyCell[i].xy + (c * 0.5 + 0.5) * 2.0 * m; vUv = cell * uKeyCell[i].zw;
    if (uWhich > -0.5) { vGain = 1.0; vWave = vec3(0.0); gl_Position = vec4(vUv * 2.0 - 1.0, 0.0, 1.0); return; }
    vec2 P = at + vP * grow; vGain = limitAt(P); vWave = uCells.x > 0.5 ? ringColour(P, uWaveLight) : vec3(0.0); gl_Position = b.x < 1.0 ? GONE : place(P);
#ifdef CACHED
    if (live) gl_Position = GONE;
#else
    if (!live && uAll < 0.5) gl_Position = GONE;
#endif
}
//@frag
#ifdef CACHED
VARY vec2 vP; VARY mediump float vGain; flat VARY vec4 vA; flat VARY vec4 vB; flat VARY vec4 vC; VARY vec2 vUv; VARY mediump vec3 vWave;
uniform mediump sampler2D uKeyCache;
uniform vec2 uCells;
layout(location = 0) out mediump vec4 o;
void main() {
    mediump vec4 c = texture(uKeyCache, vUv);
    if (uCells.x > 0.5) c.rgb = graded(c.rgb + vWave * (0.35 * c.a + 0.9 * c.rgb));
    if (uRaw > 0.5) { o = vec4(c.rgb / uPostA.x, c.a); oLight = c; return; }   // before the limit: that is made from this
    c.rgb = c.rgb * vGain * (1.0 - 0.45 * uVeil.x);
#ifdef ENCODE
    c.rgb = encode(c.rgb / max(c.a, 0.004)) * c.a;
#endif
    o = c;
}
#else
VARY vec2 vUv; VARY mediump vec3 vWave; flat VARY vec4 vCombo; flat VARY vec2 vMany;
VARY vec2 vP; VARY mediump float vGain; flat VARY vec4 vA; flat VARY vec4 vB; flat VARY vec4 vC;
uniform highp sampler2D uLabels;
uniform vec4 uLabelGrid;       // columns, rows, cell size in caps
uniform float uLabelW[24];     // outer width of every sign in caps
layout(location = 0) out vec4 o;
float labelD(int g, vec2 p) {  // caps, p from the sign's centre
    vec2 q = (p + vec2(uLabelW[g], 1.0) * 0.5 + 0.26) / uLabelGrid.zw;
    vec2 in_ = clamp(q, 0.01, 0.99); float t = texture(uLabels, (vec2(g % 6, g / 6) + in_) / uLabelGrid.xy).x;     // always looked up, so that the GPU knows how large
    return in_ == q ? t : 0.26;
}
/** The combo beside the = sign: x and up to four figures. */
float comboD(vec2 p, out float cap) {
    float size = vC.x * 0.62 * (1.0 + 0.55 * exp(-uBoom.x * 9.0)), w = 0.86 * size, digits = vMany.x; cap = size;
    if (digits < 0.5) return 1.0;
    bool tall = vA.x < vA.y * 1.6;                                            // landscape: the = key is nearly square, the combo stands below the sign
    vec2 q = p - (tall ? vec2(-0.5 * digits * w, -vA.y * 0.56) : vec2(vA.x * 0.93 - (digits + 0.35) * w, 0.0));
    float at = floor(q.x / w + 0.5); if (at < 0.0 || at > digits || abs(q.y) > size) return 1.0;
    return labelD(at < 0.5 ? 16 : int((at < 1.5 ? vCombo.x : at < 2.5 ? vCombo.y : at < 3.5 ? vCombo.z : vCombo.w) + 0.5), vec2(q.x - at * w, q.y) / size);
}
void main() {
    Key k; k.p = vP; k.b = vA.xy; k.r = vA.z; k.down = clamp(vA.w, -0.4, 1.3); k.hot = vB.x; k.age = vB.y; k.kind = int(vB.z + 0.5); k.seed = vB.w; k.id = int(vC.y + 0.5); k.cap = vC.x; k.P = here();
    k.d = keyShape(k.p, k.b, k.r, k.seed);
    float cap = k.cap, d = labelD(k.id, labelAt(k) / cap) * cap;
    if (k.id == 18) { float size, e = comboD(labelAt(k), size) * size; if (e < d) { d = e; cap = size; } }
    k.ink = d; k.cap = cap;
    if (uMask > 1.5) { o = vec4(clearing(d, cap)); return; }
#ifdef DEV
    if (uMask > 0.5) { o = vec4(vec3(1.0), 1.0) * fill(k.ink); return; }
#endif
    // The light of the rings leaves the sign as it is, and what lies right around it.
    vec4 c = key(k); c.rgb += vWave * (0.35 * c.a + 0.9 * min(c.rgb, 1.0)) * (0.08 + 0.92 * smoothstep(0.10, 0.26, d / cap));
    o = shown(c, vGain);
}
#endif
