// CalcForm: helpers, from ClockForm.
#define PI 3.14159265359
#define TAU 6.28318530718
// Sprites declare what their two stages share once:  VARY vec2 vQ; flat VARY vec4 vB;
#ifdef VERTEX
#define VARY out
#else
#define VARY in
#endif
uniform sampler2D uNoise;   // 256 px white noise, 4 independent channels, repeat
uniform sampler2D uFbm;     // 512 px tileable: r, g cloud noise (mean 0.5), b ridged, a billowy cells; mips, repeat

float sat(float x) { return clamp(x, 0.0, 1.0); }
vec2 sat(vec2 x) { return clamp(x, 0.0, 1.0); }
vec3 sat(vec3 x) { return clamp(x, 0.0, 1.0); }
vec4 sat(vec4 x) { return clamp(x, 0.0, 1.0); }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, s, -s, c); }
float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3 hex(int c) { vec3 s = vec3((c >> 16) & 255, (c >> 8) & 255, c & 255) / 255.0; return mix(s / 12.92, pow((s + 0.055) / 1.055, vec3(2.4)), step(0.04045, s)); }
float remap(float x, float a, float b, float c, float d) { return c + (d - c) * sat((x - a) / (b - a)); }
float sq(float x) { return x * x; }

float hash1(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 hash2(float p) { vec3 q = fract(vec3(p) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
vec2 hash2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
vec3 hash3(float p) { vec3 q = fract(vec3(p) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
vec4 hash4(float p) { vec4 q = fract(vec4(p) * vec4(0.1031, 0.1030, 0.0973, 0.1099)); q += dot(q, q.wzxy + 33.33); return fract((q.xxyz + q.yzzw) * q.zywx); }

/** Value noise, 0..1. */
float vnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash1(i), hash1(i + vec2(1, 0)), f.x), mix(hash1(i + vec2(0, 1)), hash1(i + vec2(1, 1)), f.x), f.y);
}
/** Gradient noise, about -1..1. */
float gnoise(vec2 p) {
    vec2 i = floor(p), f = fract(p), u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    vec2 a = hash2(i) * 2.0 - 1.0, b = hash2(i + vec2(1, 0)) * 2.0 - 1.0, c = hash2(i + vec2(0, 1)) * 2.0 - 1.0, d = hash2(i + vec2(1, 1)) * 2.0 - 1.0;
    return mix(mix(dot(a, f), dot(b, f - vec2(1, 0)), u.x), mix(dot(c, f - vec2(0, 1)), dot(d, f - vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p, int n) {
    float a = 0.5, s = 0.0;
    for (int i = 0; i < n; i++) { s += a * gnoise(p); p = rot(0.6) * p * 2.02 + 19.7; a *= 0.5; }
    return s;
}
/** Even dither, for banding and ray steps. */
float ign(vec2 px) { return fract(52.9829189 * fract(dot(px, vec2(0.06711056, 0.00583715)))); }

float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }
float smax(float a, float b, float k) { return -smin(-a, -b, k); }
float sdBox(vec2 p, vec2 b) { vec2 d = abs(p) - b; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0); }
float sdRound(vec2 p, vec2 b, float r) { return sdBox(p, b - r) - r; }
float sdSeg(vec2 p, vec2 a, vec2 b) { vec2 pa = p - a, ba = b - a; return length(pa - ba * sat(dot(pa, ba) / dot(ba, ba))); }
/** Edge coverage from a signed distance in screen px, whatever size the pass renders at. */
float fill(float d) { return sat(0.5 - d / uPx); }
/** A line of width w px from a distance in px. */
float line(float d, float w) { return sat(0.5 + (0.5 * w - abs(d)) / uPx); }

/** Specular term D*V*F of a GGX surface; f0 per channel. */
vec3 ggx(vec3 n, vec3 v, vec3 l, float rough, vec3 f0) {
    vec3 h = normalize(v + l);
    float nl = sat(dot(n, l)), nv = max(dot(n, v), 1e-3), nh = sat(dot(n, h)), vh = sat(dot(v, h));
    float a = rough * rough, a2 = a * a, d = nh * nh * (a2 - 1.0) + 1.0;
    float k = (rough + 1.0) * (rough + 1.0) * 0.125;
    float vis = 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
    float f = pow(1.0 - vh, 5.0);
    return (f0 + (1.0 - f0) * f) * (a2 / (PI * d * d) * vis * nl);
}
/** Colour of a hot body; t 0 dark red .. 1 white .. 1.5 blue-white (linear, not normalised for brightness). */
vec3 heat(float t) {
    return vec3(smoothstep(0.0, 0.45, t), smoothstep(0.22, 0.95, t) * 0.92, smoothstep(0.55, 1.35, t)) * (0.2 + 1.3 * t * t);
}
/** Spectrum, x 0 red .. 1 violet; sums to about white. */
vec3 spectrum(float x) {
    vec3 c = (x - vec3(0.18, 0.5, 0.82)) * vec3(3.2, 3.4, 3.4); c = 1.0 - c * c;
    return max(c, 0.0);
}
/** A thing thrown from the origin with speed v, slowed by drag k, pulled by g (px/s^2), after t seconds. */
vec2 thrown(vec2 v, float k, float g, float t) { float e = (1.0 - exp(-k * t)) / k; return v * e - vec2(0.0, g * (t - e) / k); }
/** Comes a little too far and swings back: 0..1 for t 0..1, amount s of the overshoot. */
float backOut(float t, float s) { t = clamp(t, 0.0, 1.0) - 1.0; return 1.0 + t * t * ((s + 1.0) * t + s); }
/** A wobble that starts at 1 and dies away. */
float wobble(float t, float freq, float damp) { return cos(t * freq) * exp(-t * damp); }
/** Corner of a sprite's quad, -1..1. */
#ifdef VERTEX
uniform vec2 uShake;        // px everything is shaken by just now
vec4 place(vec2 P) { return vec4((P + uShake) / uOut.xy * 2.0 - 1.0, 0.0, 1.0); }
vec2 corner() { return vec2(gl_VertexID & 1, (gl_VertexID >> 1) & 1) * 2.0 - 1.0; }
const vec4 GONE = vec4(2.0, 2.0, 2.0, 1.0);
/** The flight of a particle of = (when=boom): out of the key within `spread` radians of straight up, with a speed between v.x and v.y
 *  (halves of the shorter side a second), slowed by `drag`, pulled down by `g`. False: it is not there (h.x is larger the stronger the
 *  = has to be for it). P where it is, V where it goes, px; t seconds since; h random, w power of its = . */
bool burst(float spread, vec2 v, float drag, float g, float life, out vec2 P, out vec2 V, out float t, out vec4 h, out float w) {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float U = unitPx(); h = hash4(float(gl_InstanceID) + boomOf(slot) * 13.7); t = r.z; w = r.w; P = r.xy; V = vec2(0.0, 1.0);
    if (t > life || h.x > 0.30 + 0.70 * w) return false;
    float a = (h.y - 0.5) * 2.0 * spread, e = exp(-drag * t); vec2 v0 = vec2(sin(a), cos(a)) * mix(v.x, v.y, h.z) * (0.74 + 0.42 * w) * U;
    P += vec2((h.w - 0.5) * 1.6 * uKeyBox[18].z, 0.0) + thrown(v0, drag, g * U, t); V = v0 * e - vec2(0.0, g * U / drag * (1.0 - e)); return true;
}
/** The flight of a particle of a celebration (when=party life=2.7): tossed in from both sides of the number. */
bool tossed(out vec2 P, out vec2 V, out float t, out vec4 h) {
    float n = float(gl_InstanceID), side = (gl_InstanceID & 1) == 0 ? -1.0 : 1.0, U = unitPx(); h = hash4(n + uParty.z * 913.0); t = uParty.x - 0.16 * h.w; P = vec2(0.0); V = vec2(0.0, 1.0);
    if (t < 0.0 || uParty.x > 2.7) return false;
    vec2 v0 = vec2(-side * (0.4 + 2.6 * h.x), 1.5 + 3.4 * h.y) * U; float e = exp(-1.9 * t);
    P = vec2(uPanel.x + side * (uPanel.z + 0.05 * U), uPanel.y - 0.55 * uPanel.w) + thrown(v0, 1.9, 2.5 * U, t); V = v0 * e - vec2(0.0, 2.5 * U / 1.9 * (1.0 - e)); return true;
}
/** A particle as a streak: its corner c (-1..1) at P, along V, w and l px half size. */
vec4 streak(vec2 P, vec2 V, vec2 c, float w, float l) { vec2 d = V / max(length(V), 1e-3); return place(P + vec2(-d.y, d.x) * c.x * w + d * c.y * l); }
#endif
/** Points around a five- or n-pointed star, a heart: distances in the units of p. */
float sdStar(vec2 p, float r, int n, float m) {
    float an = PI / float(n), en = PI / m; vec2 acs = vec2(cos(an), sin(an)), ecs = vec2(cos(en), sin(en));
    float bn = mod(atan(p.x, p.y), 2.0 * an) - an; p = length(p) * vec2(cos(bn), abs(sin(bn))) - r * acs;
    p += ecs * clamp(-dot(p, ecs), 0.0, r * acs.y / ecs.y); return length(p) * sign(p.x);
}
float sdHeart(vec2 p) {
    p.x = abs(p.x); p.y += 0.55;
    if (p.y + p.x > 1.0) return length(p - vec2(0.25, 0.75)) - 0.35355;
    return sqrt(min(dot(p - vec2(0.0, 1.0), p - vec2(0.0, 1.0)), dot(p - 0.5 * max(p.x + p.y, 0.0), p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}
float sdHex(vec2 p, float r) { const vec3 k = vec3(-0.866025404, 0.5, 0.577350269); p = abs(p); p -= 2.0 * min(dot(k.xy, p), 0.0) * k.xy; p -= vec2(clamp(p.x, -k.z * r, k.z * r), r); return length(p) * sign(p.y); }
/** When the i-th of n figures bursts (leave=pop), seconds after AC. */
float popAt(float i, float n) { return 0.20 + 0.42 * i / max(n - 1.0, 1.0); }
/** 1 below or beside the panel, where the keys are, 0 behind the number. */
float inPad(vec2 P) { return smoothstep(-0.02, 0.04, sdBox(P - uPanel.xy, uPanel.zw) / unitPx()); }
/** Cells with borders between them (Voronoi): x distance to the nearest border, y a random number of the cell. For bakes. */
vec2 cells(vec2 p) {
    vec2 i = floor(p), f = fract(p), mr = vec2(0.0), mg = vec2(0.0); float md = 9.0;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(x, y), r = g + 0.1 + 0.8 * hash2(i + g) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; mg = g; } }
    md = 9.0;
    for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) { vec2 g = mg + vec2(x, y), r = g + 0.1 + 0.8 * hash2(i + g) - f; if (dot(mr - r, mr - r) > 1e-5) md = min(md, dot(0.5 * (mr + r), normalize(r - mr))); }
    return vec2(md, hash1(i + mg + 3.7));
}
/** Distance to a rounded box (x) and which way it grows (yz). */
vec3 sdRoundG(vec2 p, vec2 b, float r) {
    vec2 w = abs(p) - b + r, s = vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0), q = max(w, 0.0); float l = length(q);
    return l > 0.0 ? vec3(l - r, s * q / l) : vec3(max(w.x, w.y) - r, s * (w.x > w.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0)));
}
/** Spreads an edge of w px: 1 inside, 0 outside. */
float soft(float dPx, float w) { return 1.0 - smoothstep(-w, w, dPx); }
/** Distance to word i of a //@bake NAME text=..., p in heights of its cell from the middle (a cell is 2 wide), in the same units, negative inside. */
float wordD(sampler2D words, int i, vec2 p) {
    vec2 q = vec2(p.x * 0.5, p.y) + 0.5, in_ = clamp(q, 0.02, 0.98); float t = texture(words, (vec2(i % 2, (i / 2) % 4) + in_) / vec2(2.0, 4.0)).r;
    return in_ == q ? (0.5 - t) * 2.0 * 48.0 / 128.0 : 0.35;
}
/** 1 on the edge of a sign and inside, 0 where its cell ends (a quarter of its height away): for glows and dark backings around it. */
float near(float d, float cap) { float x = sat(1.0 - max(d, 0.0) / (0.24 * cap)); return x * x; }
/** A backing for the number: 1 behind all of its figures, fading to 0 within m (of the screen's half shorter side) around them. */
float behind(vec2 P, float m) { float U = unitPx() * m; return 1.0 - smoothstep(-U, 0.0, sdRound(P - uFig.xy, uFig.zw + U, U)); }
