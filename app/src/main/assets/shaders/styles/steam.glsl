// Steam. A brass machine that calculates by steam: typewriter keys, figures of glowing wire in glass tubes, gears, gauges, pistons.
//@style name="Steam" tagline="Full steam ahead, professor!" base=#160E09 accent=#FF9A3D ink=#FFEBD2 dim=#E0C3A0 halo=#F0100804 panel=#26180F edge=#60D99A4E onaccent=#1E0E02 font=serif weight=600 tracking=0.03
//@type set=geo pen=0.105 condense=0.90 track=0.30 gap=0.42 change=cut seconds=0.05 leave=stay leaving=1.25 slam=0.5 tiny=#FFD9A6 rim=#0C0603
//@pad shape=own radius=1 gap=6 margin=4 sink=5 wide=0 flat=0 spring=46 damping=0.55 label=0.36 pen=0.145 hop=0.8 lit=0.20 shadow=0.62 blur=8 drop=6
//@post exposure=1.0 bloom=0.50 threshold=0.95 knee=0.5 radius=0.60 vignette=0.26 grain=0.014 shake=9 bend=0.020 wave=#FFE6C0 light=0.30 width=0.14
//@sound key=C4 scale=penta room=small hall=studio wet=0.08 wetbig=0.18 digits="typebar v=1 | latch weight=.6 v=.5" operator="typebar v=1 | latch weight=1.1 v=.9" function="typebar v=.8 | ratchet v=.5 d=.6" back="ratchet v=.9 | typebar at=.05 v=.5" equals="latch weight=1.6 v=1 | thump f=74 v=.9 | hiss at=.05 d=.8 v=1.1 | thump f=90 x=4 at=.20 every=.13 v=.6 fade=.5 | ratchet at=.1 d=1.4 v=.6 | bell n=4 o=1 at=.42 v=.8 d=1 | whistle n=7 at=.1 d=.5 v=.3 from=3" clear="relay x=7 every=.085 v=.7 w=.9 | glide n=3 o=-1 by=.4 d=.8 v=.3 | hiss at=.35 d=.5 v=.5 | latch weight=1.3 at=.8 v=.8" party="whistle n=4 d=.7 v=.6 | whistle n=7 at=.25 d=1 v=.6 | hiss d=1.8 v=.7 | bell n=0,2,4,7 o=1 at=.2 every=.16 v=.6 | thump f=80 x=8 every=.16 v=.6" no="latch weight=1.6 v=.9 | latch weight=1.4 at=.14 v=.8"
//@touch digits="click .5" operator="click .7" equals="click 1, spin .7 @30, click .5 @130, click .4 @130, tick .8 @90" clear="tick .7, tick .7 @85, tick .6 @85, tick .6 @85, tick .5 @85, click .6 @170"
//@common
const vec3 BRASS = #C98F3C;
/** Wire by how hot it is: 0 cold .. 1 glowing orange, white in the core. */
vec3 wire(float h, float core) { return mix(#3A2A20, mix(mix(#8C1E04, #FF8A2A, smoothstep(0.25, 0.80, h)), #FFE7BE * 1.5, core * smoothstep(0.55, 1.0, h)), smoothstep(0.0, 0.30, h)); }
/** Round, as on a typewriter; only = is long. */
float shapeOwn(vec2 p, vec2 b, float r, float seed) { float w = min(b.x, b.y); return b.x > 2.0 * b.y ? sdRound(p, b - vec2(3.0, 2.0) * uOut.z, w) : length(p) - min(w, b.x); }
//@bake ball size=256x256 format=hdr mips=1
// Polished brass by the way it faces: a workshop with one window and a fire.
void main() {
    vec2 q = bakeUv() * 2.0 - 1.0; q *= min(1.0, 0.995 / max(length(q), 1e-4)); float h = q.y + 0.05 * sin(q.x * 5.0), c = 0.38 + 0.50 * smoothstep(-0.5, 0.6, h); c *= 1.0 - 0.75 * smoothstep(0.16, 0.02, abs(h + 0.20 - 0.10 * q.x)); c *= 1.0 - 0.45 * smoothstep(0.72, 0.98, length(q));
    c += 1.9 * smoothstep(0.42, 0.34, abs(q.x + 0.28)) * smoothstep(0.13, 0.08, abs(h - 0.52)); vec3 k = BRASS * c * vec3(1.0, 0.90 + 0.12 * c, 0.70 + 0.5 * c); k = mix(k, vec3(1.0, 0.94, 0.78) * c, smoothstep(1.0, 2.0, c)); k += #FF5A1A * 0.40 * smoothstep(-0.35, -0.95, h); o = vec4(k, 1.0);
}
//@bake wall format=srgb tile=160
// Riveted plates of iron and copper, pipes with their joints, and walnut under the keys.
float pipe(vec2 p, vec2 a, vec2 b, float r, out float x) { vec2 d = normalize(b - a), n = vec2(-d.y, d.x), q = p - a; float t = clamp(dot(q, d), 0.0, length(b - a)); vec2 e = q - d * t; x = clamp(dot(e, n) / r, -1.0, 1.0) * (n.y > 0.0 || (n.y == 0.0 && n.x > 0.0) ? 1.0 : -1.0); return length(e) - r; }
vec3 tube_(float x, vec3 c) { float u = sqrt(max(1.0 - x * x, 0.0)); return c * (0.18 + 0.75 * smoothstep(-0.9, 0.7, x) * u + 0.10 * u) + vec3(1.0, 0.90, 0.70) * (0.55 * exp(-sq((x - 0.45) / 0.10)) + 0.10 * exp(-sq((x + 0.62) / 0.12))); }
void main() {
    vec2 g = ground(), P = ((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy, p = (P - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U; vec3 c;
    if (inPad(P) > 0.5) { vec2 q = p * vec2(1.3, 9.0); float n = fbm(q + fbm(p * vec2(0.8, 2.0), 4) * 2.2, 6), r = 0.5 + 0.5 * sin((p.y * 5.0 + fbm(p * vec2(0.7, 1.6) + 4.0, 4) * 3.0) * 9.0); c = mix(#1E100A, #5A3118, sat(0.42 + 0.55 * n + 0.22 * r)) * (0.75 + 0.35 * fbm(p * vec2(6.0, 120.0), 3)); if (p.y < 0.0 && p.y > -0.034) { float x = (p.y + 0.017) / 0.017; c = tube_(x, BRASS); } }
    else {
        vec2 s = vec2(0.72, 0.52), q = (p + vec2(0.36, 0.1)) / s, i = floor(q), f = (fract(q) - 0.5) * s, e = 0.5 * s - abs(f); float n = fbm(p * 5.0, 5), h = hash1(i * 1.3 + 2.0), edge = min(e.x, e.y); c = mix(#33302E, #5E3A26, step(0.55, h)) * (0.62 + 0.55 * n + 0.12 * h); c = mix(c, c * 0.5 + #2A5A4A * 0.25, 0.7 * smoothstep(0.15, 0.55, fbm(p * 2.3 + 8.0, 5)) * step(0.55, h)); c *= 1.0 - 0.6 * smoothstep(0.012, 0.0, edge); c += vec3(0.10, 0.08, 0.06) * smoothstep(0.004, 0.0, abs(edge - 0.014));
        vec2 rv = e.x < e.y ? vec2(e.x - 0.038, (fract(p.y / 0.104) - 0.5) * 0.104) : vec2((fract(p.x / 0.103) - 0.5) * 0.103, e.y - 0.038); float l = length(rv) / 0.0135; c *= 1.0 - 0.35 * smoothstep(1.7, 0.8, length(rv - vec2(0.003, -0.004)) / 0.0135); if (l < 1.0) c = tube_(0.75 * dot(rv / 0.0135, vec2(-0.45, 0.85)), #7A6248);
        float x, d; vec3 COP = #C2683A; vec2 S = vec2(0.012, -0.016);
        for (int k = 0; k < 4; k++) { vec2 a = k == 0 ? vec2(-1.3, H * 0.93) : k == 1 ? vec2(-0.90, H * 0.93) : k == 2 ? vec2(0.92, H * 1.1) : vec2(0.92, 0.16), b = k == 0 ? vec2(1.3, H * 0.93) : k == 1 ? vec2(-0.90, -0.1) : k == 2 ? vec2(0.92, 0.16) : vec2(1.4, 0.16); float r = k == 0 ? 0.044 : 0.036; d = pipe(p - S, a, b, r, x); c *= 1.0 - 0.55 * smoothstep(0.03, -0.01, d); d = pipe(p, a, b, r, x); c = mix(c, tube_(x, k == 1 ? BRASS : COP) * (0.80 + 0.3 * n), fill(d * U)); vec2 m = k == 0 ? vec2(-0.90, H * 0.93) : k == 1 ? vec2(-0.90, 0.30) : k == 2 ? vec2(0.92, H * 0.70) : vec2(0.92, 0.16); vec2 j = abs(p - m) - (k == 0 || k == 3 ? vec2(0.055) : vec2(0.050, 0.030)); d = max(j.x, j.y) - 0.004; c = mix(c, tube_((k == 0 || k == 3 ? p.y - m.y : p.x - m.x) / 0.055 * (k == 1 || k == 2 ? -1.0 : 1.0), BRASS * 1.15), fill(d * U)); }
        c *= 0.62 + 0.60 * exp(-dot(p - vec2(-0.3, H * 0.75), p - vec2(-0.3, H * 0.75)) * 0.6); c += #FF6A20 * 0.05 * exp(-p.y * 3.0);
    }
    o = vec4(sat(c), 1.0);
}
//@main
vec3 world(vec2 P) { return texture(b_wall, (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.006).rgb * (1.0 - 0.86 * behind(P, 0.26)); }
//@sprites gears count=5 fixed=1 layer=scene
// They turn slowly, and race when the machine works.
VARY vec2 vQ; flat VARY vec4 vG;
//@vert
void main() {
    int i = gl_InstanceID; float U = unitPx(), H = uOut.y - ground().y; vec3 g = i == 0 ? vec3(-0.70, 0.150, 0.170) : i == 1 ? vec3(-0.425, 0.095, 0.112) : i == 2 ? vec3(-0.19, 0.120, 0.128) : i == 3 ? vec3(0.62, -0.13, 0.125) : vec3(0.40, -0.07, 0.092); vec2 at = ground() + vec2(g.x * uPanel.z, i < 3 ? g.y * U : H + (g.y - 0.12) * U);
    float n = floor(g.z / 0.0105), spin = uT.z * 0.35 + 2.6 * uBoom.z * (1.0 - exp(-uBoom.x * 2.2)) * step(uBoom.x, 60.0) + uBoomB.z * 0.7, dir = i == 1 || i == 3 ? -1.0 : 1.0; vQ = corner() * 1.12; vG = vec4(n, dir * spin * 12.0 / n + (i == 1 ? PI / n : 0.0), g.z * U, 1.0 - 0.85 * behind(at, 0.20)); gl_Position = place(at + uTilt.xy * 5.0 * uOut.z + vQ * vG.z);
}
//@frag
vec4 sprite() {
    vec2 q = rot(-vG.y) * vQ; float l = length(q), a = atan(q.y, q.x), t = abs(fract(a / TAU * vG.x) - 0.5) * 2.0, d = l - 0.90 - 0.10 * smoothstep(0.62, 0.38, t), s = abs(fract(a / TAU * 5.0) - 0.5) * TAU / 5.0 * l; d = max(d, -max(max(l - 0.72, 0.30 - l), 0.11 - s)); float f = fill(d * vG.z); if (f <= 0.0) discard;
    vec2 n = vQ / max(length(vQ), 1e-3); float rim = smoothstep(0.03, 0.0, abs(l - 0.73)) + smoothstep(0.03, 0.0, abs(l - 0.29)) + smoothstep(0.05, 0.0, -d); vec3 c = texture(b_ball, (n * (0.10 + 0.55 * min(rim, 1.0)) + vec2(0.0, 0.1)) * 0.5 + 0.5).rgb * (0.55 + 0.25 * texture(uFbm, q * 0.3).r); c = mix(c, #1A100A, smoothstep(0.10, 0.09, l)); return vec4(c * vG.w * 0.85, 1.0) * f;
}
//@sprites gauge count=2 fixed=1 layer=scene
VARY vec2 vQ; flat VARY vec3 vG;
//@vert
void main() { int i = gl_InstanceID; float U = unitPx(), r = (i == 0 ? 0.125 : 0.092) * U; vec2 at = i == 0 ? vec2(uPanel.x + 0.62 * uPanel.z, ground().y + 0.20 * U) : vec2(uPanel.x - 0.52 * uPanel.z, uOut.y - 0.33 * U); float v = 0.22 + 0.10 * sin(uT.z * 0.9 + float(i) * 2.0) + 0.55 * uHeat.x + 0.45 * uAccent.w + 0.35 * uHeat.y; vQ = corner() * 1.08; vG = vec3(min(v, 1.05) + 0.02 * sin(uT.x * 23.0) * uAccent.w, r, 1.0 - 0.9 * behind(at, 0.22)); gl_Position = place(at + uTilt.xy * 6.0 * uOut.z + vQ * r); }
//@frag
vec4 sprite() {
    float l = length(vQ), f = fill((l - 1.0) * vG.y); if (f <= 0.0) discard; vec2 n = vQ / max(l, 1e-3); vec3 c; if (l > 0.80) c = texture(b_ball, (n * (l < 0.90 ? -0.55 : 0.60)) * 0.5 + 0.5).rgb * 0.85;
    else { c = #EFE2C4 * (0.80 - 0.35 * l * l); float a = atan(vQ.x, vQ.y), u = (a + 2.2) / 4.4; if (u > -0.01 && u < 1.01) { float k = abs(fract(u * 10.0 + 0.5) - 0.5) / 10.0 * 4.4 * l; c = mix(c, #1A100A, fill((max(k - 0.012, abs(l - 0.66) - 0.07)) * vG.y)); c = mix(c, #C22A1A, fill((abs(l - 0.70) - 0.030) * vG.y) * step(0.78, u)); } float b = vG.x * 4.4 - 2.2; vec2 d = vec2(sin(b), cos(b)); c = mix(c, c * 0.6, fill((sdSeg(vQ - vec2(0.03, -0.04), -d * 0.14, d * 0.56) - 0.03) * vG.y)); c = mix(c, #7A1208, fill((sdSeg(vQ, -d * 0.14, d * 0.56) - 0.026) * vG.y)); c = mix(c, #2A1A10, fill((l - 0.085) * vG.y)); c += vec3(0.16) * smoothstep(0.02, -0.02, abs(dot(vQ, vec2(0.6, 0.8)) - 0.42) - 0.09); }
    return vec4(c * vG.z, 1.0) * f;
}
//@move
// Pistons: one column up, the next one down.
void keyMove(int i, inout vec2 at, inout vec2 grow) { float t = uBoom.x - 0.06; if (i != 18 && t > 0.0 && t < 0.9) { float col = floor(uKeyBox[i].x / uOut.x * 4.0); at.y += sin(t * 24.0) * exp(-t * 4.2) * (mod(col, 2.0) < 0.5 ? 1.0 : -1.0) * 7.0 * uOut.z * uBoom.z * uT.w; } }
//@keys
const vec3 FACE[5] = vec3[5](#15100E, #F1E4C8, #3A1C12, #8E1B12, #5A0F0C);
const vec3 LETTER[5] = vec3[5](#FBEBCB, #1C120B, #FBE3BC, #FFF0D2, #FFE3C4);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    // A ring of brass, enamel under glass in it.
    float dp = uOut.z, in_ = -k.d / dp, w = 4.4; vec2 n = k.b.x > 2.0 * k.b.y ? sdRoundG(k.p, k.b, min(k.b.x, k.b.y)).yz : k.p / max(length(k.p), 1.0), q = k.p / k.b.y; float s = in_ < w * 0.5 ? 0.75 : -0.50; vec3 c = texture(b_ball, (n * s * (1.0 - abs(in_ - (in_ < w * 0.5 ? 0.0 : w)) / w * 1.4) + uTilt.xy * 0.08) * 0.5 + 0.5).rgb;
    vec3 f = FACE[k.kind] * (0.86 + 0.24 * q.y) + FACE[k.kind] * 0.5 * k.hot; f *= 1.0 - 0.45 * smoothstep(w + 4.0, w, in_); f += vec3(1.0, 0.95, 0.88) * 0.10 * smoothstep(0.03, -0.03, length(vec2(q.x * (k.b.x > 2.0 * k.b.y ? 0.12 : 0.62), q.y - 0.62)) - 0.42); if (k.kind == 3) f += #FF5A1A * 0.5 * uBoomB.w * (0.6 + 0.4 * sin(uT.x * 18.0));
    c = mix(c, f, smoothstep(w - 0.5, w + 0.5, in_)); c *= mix(0.35, 1.0, smoothstep(0.0, 1.4, in_)); return vec4(mix(c, LETTER[k.kind], fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.05 halo=0.30 crisp=1
/** How much current a figure still gets after AC: they go out one after the other. */
float current(Digit k) { if (k.gone < 0.0) return 1.0; float t = k.gone - 0.05 - 0.55 * k.turn / max(k.many - 1.0, 1.0); return t < 0.0 ? 1.0 : exp(-t * 7.0) * (t < 0.10 ? 0.75 + 0.5 * step(0.5, fract(t * 40.0)) : 1.0); }
vec4 halo(Digit k) {
    // Its tube: dark glass with a rounded head, lit by the wire; signs between figures have none.
    float out_ = k.gone >= 0.0 ? 1.0 - smoothstep(0.85, 1.15, k.gone) : 1.0; vec2 q = k.p / k.cap; float glow = exp(-max(k.d, 0.0) / k.cap * 11.0) * current(k); if (k.glyph > 9) { float a = near(k.d, 0.9 * k.cap) * 0.9; return vec4(#5A1E04 * 0.25 * glow * a, a) * out_; }
    float d = sdRound(q, vec2(0.390, 0.700), 0.36), a = fill((d - 0.012) * k.cap); if (a <= 0.0) return vec4(0.0); vec3 c = #0D0705 + #FF6A1C * 0.13 * glow; float e = smoothstep(-0.10, 0.0, d); c += #8A6A4A * 0.30 * e * e + vec3(1.0, 0.92, 0.80) * (0.20 * smoothstep(0.020, 0.0, abs(q.x + 0.300)) * smoothstep(0.52, 0.40, abs(q.y)) + 0.09 * smoothstep(0.012, 0.0, abs(q.x - 0.315)) * smoothstep(0.45, 0.30, abs(q.y)));
    c = mix(c, BRASS * 0.45, fill(abs(d) * k.cap - 0.010 * k.cap) * 0.9); return vec4(c, 1.0) * a * 0.96 * out_;
}
vec4 digit(Digit k) { float a = fill(k.d); if (a <= 0.0) return vec4(0.0); if (k.gone >= 0.0) a *= 1.0 - smoothstep(0.85, 1.15, k.gone); float h = current(k) * (1.0 + 0.35 * k.fresh); return vec4(mix(wire(h, smoothstep(0.0, 0.034 * k.cap, -k.d)), #FFF4DC * 1.6, 0.35 * k.fresh * k.fresh), 1.0) * a; }
//@sprites jets count=208 when=boom life=1.5
// Steam under pressure: from both ends of the = key, and from the pipes.
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7, j = gl_InstanceID >> 3; vec4 r = uRing[slot]; float id = float(gl_InstanceID) + boomOf(slot) * 13.7, U = unitPx(); vec4 h = hash4(id); float t = r.z - 0.04 - 0.22 * h.x; if (t < 0.0 || t > 1.1 || h.w > 0.35 + 0.65 * r.w) { gl_Position = GONE; return; }
    float side = (j & 1) == 0 ? -1.0 : 1.0; bool pipe_ = (j & 3) == 3; vec4 kb = uKeyBox[18]; vec2 from = pipe_ ? vec2(uPanel.x + side * 0.90 * uPanel.z, uPanel.y - uPanel.w + 0.30 * U) : kb.xy + vec2(side * kb.z * 0.98, 0.4 * kb.w), dir = normalize(pipe_ ? vec2(-side, 0.55 + 0.4 * (h.y - 0.5)) : vec2(-side * (0.10 + 0.35 * h.y), 1.0));
    float e = (1.0 - exp(-3.4 * t)) / 3.4; vec2 P = from + dir * (3.0 + 3.6 * h.z) * e * U * (0.6 + 0.5 * r.w) + vec2(sin(t * 5.0 + h.y * 20.0) * 0.05 * t, 0.22 * t * t) * U; vP = corner(); vC = vec4(h.y, 0.30 * (1.0 - smoothstep(0.25, 1.1, t)) * min(t * 12.0, 1.0), h.z * 6.28 + t, 0.0); gl_Position = place(P + rot(vC.z) * vP * (0.030 + 0.20 * sqrt(t)) * U);
}
//@frag
vec4 sprite() { float r = dot(vP, vP), n = texture(uFbm, vP * 0.16 + vC.x * 7.0).r; float a = vC.y * smoothstep(1.0, 0.2, r + (0.5 - n) * 1.3); return vec4(#FFF3E2 * 0.92 * (0.80 + 0.35 * n), 1.0) * a; }
//@sprites sparks count=130 when=party life=2.7 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } vP = corner(); vC = mix(#FF7A1E, #FFE9C0, h.w) * (1.0 - smoothstep(1.7, 2.6, uParty.x)) * (0.7 + 0.5 * sin(t * 21.0 + h.x * 30.0)) * 1.5; gl_Position = streak(P, V, vP, (1.8 + 1.6 * h.z) * uOut.z, (4.0 + 0.012 * length(V) / uOut.z) * uOut.z); }
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.5), 0.0); }
