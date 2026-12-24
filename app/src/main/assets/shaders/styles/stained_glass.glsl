// Stained Glass. A great window in a dark cathedral. Keys are leaded panes; = lets the sun in, and its colours run over the floor.
//@style name="Stained Glass" tagline="Colours from a thousand panes" base=#0A0912 accent=#FFC24A ink=#FFF6E0 dim=#D9CFC6 halo=#F0080710 panel=#15121F edge=#50FFC24A onaccent=#1E1000 font=serif weight=600 tracking=0.03
//@type set=didone pen=0.225 thin=0.140 track=0.115 change=melt seconds=0.26 leave=stay leaving=1.15 slam=0.9 tiny=#FFE9B8 rim=#050409
//@pad shape=own radius=0.18 gap=9 margin=3 sink=2 wide=0 flat=0 spring=40 damping=0.7 label=0.39 set=didone pen=0.195 thin=0.120 hop=0.8 lit=0.35 shadow=0.50 blur=9 drop=6
//@post exposure=1.0 bloom=0.46 threshold=0.95 knee=0.5 radius=0.70 vignette=0.26 grain=0.014 shake=4 bend=0.018 wave=#FFE2A8 light=0.40 width=0.16
//@sound key=D3 scale=dorian room=church hall=church wet=0.24 wetbig=0.42 digits="organ v=.7 d=.5 | glass o=1 v=.25 d=.3" operator="organ n=0,2 every=.02 v=.7 d=.6 | block f=180 v=.4" function="glass v=.6 d=.4 | organ o=1 v=.25 d=.3" back="glass n=2,0 every=.06 v=.5 d=.3" equals="organ n=0,2,4 o=-1 v=.9 d=1.6 w=.5 | organ n=0,4,7 v=.7 d=1.5 w=.6 | choir n=4,7 at=.1 v=.6 d=1.5 | bell n=0 v=.5 d=1.6 | sparkle at=.2 d=1.3 count=36 v=.35 from=1 | bell n=7,9,11 at=.35 every=.11 v=.35 from=3" clear="organ n=4,2,0 every=.16 v=.6 d=.7 | glass n=7,6,5,4,3,2,1,0 every=.07 v=.35 w=.8 d=.3" party="choir n=0,2,4,7 every=.10 v=.8 d=2.2 | organ n=0,4,7,9 every=.10 v=.7 d=2 | bell n=0,4,7,4,9,7 at=.2 every=.22 v=.5 d=1.6" no="organ n=0 o=-1 v=.7 d=.35 | organ n=1 o=-1 v=.5 d=.35"
//@touch digits="tick .5" operator="click .5" equals="swell .6, click .8 @10, tick .5 @120, tick .3 @120" clear="tick .5, tick .5 @90, tick .4 @90, tick .4 @90, tick .3 @90"
//@common
const vec3 LEAD = #07060B;
vec3 glass(float x) { x = fract(x) * 7.0; return x < 1.0 ? #0F3FC0 : x < 2.0 ? #C01230 : x < 3.0 ? #0B8C6A : x < 4.0 ? #E09A12 : x < 5.0 ? #6A1FB0 : x < 6.0 ? #1493C4 : #C44A12; }
/** Middle and radius of the rose, units of half the shorter side from the foot of the panel. */
vec3 rose() { return vec3(0.0, (uOut.y - ground().y) / unitPx() * 0.5 + 0.02, 0.90); }
/** The keys are small windows: round shoulders, straight foot. */
float shapeOwn(vec2 p, vec2 b, float r, float seed) { float k = b.x > 2.0 * b.y ? 0.55 : 0.80, R = p.y > 0.0 ? k * b.y : r; return sdRound(p, b, R); }
//@bake window format=rgba8 tile=128
// rgb the glass, a how much light comes through it (0 lead and stone).
void main() {
    vec2 g = ground(), P = ((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy, p = (P - g) / unitPx(); float U = unitPx(); vec3 R = rose(), c; vec2 q = p - R.xy; float l = length(q) / R.z, a = atan(q.x, q.y) / TAU, lead = 9.0, id = 0.0, through = 1.0, n = fbm(p * 6.0, 5), m = fbm(p * vec2(2.0, 26.0), 4);
    if (inPad(P) > 0.5) { // the floor: worn slabs
        vec2 s = vec2(0.42, 0.27), u = p / s; u.x += 0.5 * mod(floor(u.y), 2.0); vec2 i = floor(u), f = (fract(u) - 0.5) * s; float e = -sdRound(f, 0.5 * s - 0.006, 0.02), h = hash1(i + 3.0); c = mix(#2A2734, #3E3946, h) * (0.70 + 0.55 * n); c *= smoothstep(0.0, 0.012, e) * 0.75 + 0.25; o = vec4(c * 0.62, 0.0); return; }
    if (l < 1.0) {
        // The rose: a hub, petals, a ring of roundels, each split into panes.
        float ring_ = l < 0.20 ? 0.0 : l < 0.40 ? 1.0 : l < 0.66 ? 2.0 : l < 0.90 ? 3.0 : 4.0, k = ring_ == 0.0 ? 6.0 : ring_ == 1.0 ? 12.0 : ring_ == 2.0 ? 12.0 : ring_ == 3.0 ? 24.0 : 48.0, x = a * k + (ring_ == 2.0 ? 0.5 : 0.0), s = floor(x), f = fract(x) - 0.5; id = s + ring_ * 37.0;
        float side = (0.5 - abs(f)) / k * TAU * l, r0 = ring_ == 0.0 ? 0.0 : ring_ == 1.0 ? 0.20 : ring_ == 2.0 ? 0.40 : ring_ == 3.0 ? 0.66 : 0.90, r1 = ring_ == 0.0 ? 0.20 : ring_ == 1.0 ? 0.40 : ring_ == 2.0 ? 0.66 : ring_ == 3.0 ? 0.90 : 1.0; lead = min(side, min(l - r0 + (r0 == 0.0 ? 1.0 : 0.0), r1 - l));
        vec2 cc = vec2(f / k * TAU * l, l - 0.5 * (r0 + r1)); float w = 0.5 * (r1 - r0); if (ring_ > 0.5 && ring_ < 3.5) { float d = length(cc / vec2(ring_ == 3.0 ? 0.075 : 0.085, w * 0.74)) - 1.0; lead = min(lead, abs(d) * 0.075); if (d < 0.0) id += 500.0; } float t = hash1(id * 1.7 + ring_); c = ring_ == 4.0 ? glass(mod(s, 2.0) * 0.15 + 0.02) : glass(fract((mod(s, 3.0) * 2.0 + ring_ * 3.0 + (id > 499.0 ? 1.0 : 0.0)) / 7.0 + 0.01) + 0.03 * t); c *= 0.75 + 0.5 * t;
    } else {
        // Between rose and stone, small panes in the corners.
        vec2 v = cells(p * 5.2); lead = v.x / 5.2; c = glass(v.y * 3.0) * 0.50; float e = max(abs(p.x) - 0.955, p.y - R.y * 2.0 + 0.12); if (e > 0.0 || p.y < 0.075) through = 0.0; lead = min(lead, min(-e, p.y - 0.075)); lead = min(lead, l - 1.0);
    }
    c *= (0.62 + 0.55 * m + 0.30 * n) * mix(1.0, 0.55, smoothstep(0.35, 0.0, lead * 12.0)); float w = l < 1.0 ? 0.0065 : 0.006, L = smoothstep(w - 0.0022, w + 0.0022, lead) * through; vec3 stone = mix(#1B1822, #37313C, sat(0.5 + n)) * (0.55 + 0.35 * fbm(p * 22.0, 3)); if (abs(l - 1.0) < 0.030) { through = 0.0; L = 0.0; stone *= 1.0 + 0.9 * (1.0 - abs(l - 1.0) / 0.030) * dot(q / max(length(q), 1e-3), vec2(-0.4, 0.8)); }
    o = vec4(through < 0.5 ? stone : mix(LEAD, c, L), L);
}
//@bake panes size=512x512 format=rg8 wrap=repeat
// How the glass of the figures is cut: r distance to the lead, g a number for every pane.
void main() {
    vec2 p = bakeUv() * 8.0, i = floor(p), f = fract(p), mr = vec2(0.0), mg = vec2(0.0); float md = 9.0;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(x, y), r = g + 0.1 + 0.8 * hash2(mod(i + g, 8.0)) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; mg = g; } } md = 9.0;
    for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) { vec2 g = mg + vec2(x, y), r = g + 0.1 + 0.8 * hash2(mod(i + g, 8.0)) - f; if (dot(mr - r, mr - r) > 1e-5) md = min(md, dot(0.5 * (mr + r), normalize(r - mr))); }
    o = vec4(md * 4.0, hash1(mod(i + mg, 8.0) + 3.7), 0.0, 1.0);
}
//@back scale=0.25
// r the sun behind the window (it comes and goes with the clouds), g shafts, b the light that wanders over the floor.
vec4 back(vec2 P) {
    vec2 g = ground(), p = (P - g) / unitPx(); vec3 R = rose(); vec2 s = vec2(0.45 * sin(uT.z * 0.05), 0.35 + 0.1 * sin(uT.z * 0.03)), q = p - R.xy - s; float pour = uBoom.z * exp(-uBoom.x * 1.5) * smoothstep(0.0, 0.10, uBoom.x) * step(uBoom.x, 4.0), sun = 0.62 + 0.55 * exp(-dot(q, q) * 1.6) + 0.16 * sin(uT.z * 0.21) + 1.5 * pour * (0.35 + exp(-dot(q, q) * 1.0)) + 0.9 * uFlash.x * exp(-dot(q, q) * 0.8);
    vec2 d = p - vec2(R.x - 0.4, R.y + 1.7); float a = atan(d.x, -d.y), r = texture(uFbm, vec2(a * 1.1, uT.z * 0.004)).r * 0.6 + texture(uFbm, vec2(a * 2.9, 0.4 - uT.z * 0.003)).g * 0.4; return vec4(sun, pow(sat((r - 0.38) * 2.6), 1.5) * (0.10 + 0.75 * pour), smoothstep(-0.35, 0.25, texture(uFbm, p * 0.35 + 0.2).r - 0.35) * (0.45 + 1.4 * pour), 1.0);
}
//@frame
float lean = 0.30 * sin(uT.z * 0.05) + 0.9 * uBoom.z * smoothstep(0.0, 1.2, uBoom.x) * exp(-uBoom.x * 0.9) * step(uBoom.x, 6.0);
//@main
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.004; vec3 z = texture(uBack, P / uOut.xy).rgb; float U = unitPx();
    if (inPad(P) > 0.5) {
        // The window lies on the floor, long and slanting, and moves with the sun.
        vec2 g = ground(), p = (P - g) / U; vec3 stone = texture(b_window, uv).rgb; vec2 q = vec2(p.x * 0.92 + lean * (0.2 - p.y) * 0.55, 0.10 - p.y * 0.62); vec4 w = texture(b_window, (g + q * U) / uOut.xy, 2.5); float in_ = smoothstep(0.0, 0.08, q.y) * smoothstep(1.02, 0.9, abs(q.x)); return stone * (0.55 + 0.35 * z.b) + w.rgb * w.a * in_ * z.b * (0.55 + 3.0 * stone.g);
    }
    vec4 s = texture(b_window, uv); float b = behind(P, 0.24); return s.rgb * mix(1.0, z.r * 2.0, s.a) * (1.0 - 0.90 * b) + #FFE6B0 * z.g * 0.30 * (1.0 - 0.8 * b);
}
//@keys
const vec3 PANE[5] = vec3[5](#12389E, #0B6A52, #5A1C9A, #A5101F, #7A2A08);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    // A frame of lead, a border of small panes, the large one in the middle.
    float dp = uOut.z, in_ = -k.d / dp; vec2 q = k.p / k.b; float n = texture(uFbm, k.P / (130.0 * dp) + k.seed).r, m = texture(uFbm, vec2(k.P.x / (300.0 * dp), k.P.y / (40.0 * dp)) + k.seed).g, sun = 0.70 + 0.35 * q.y + 0.28 * exp(-dot(q - vec2(-0.3, 0.5), q - vec2(-0.3, 0.5)) * 1.5); vec3 c = PANE[k.kind];
    float a = atan(k.p.y / k.b.y, k.p.x / k.b.x) / TAU * (k.kind == 3 ? 30.0 : 14.0), s = floor(a), f = abs(fract(a) - 0.5), lead = min(abs(in_ - 10.5), 9.0); if (in_ < 10.5) { c = glass(hash1(s + k.seed * 31.0) * 0.99) * 1.05; lead = min(lead, (0.5 - f) * (k.kind == 3 ? 30.0 : 24.0)); } lead = min(lead, in_ - 2.6);
    c *= (0.55 + 0.75 * m + 0.35 * n) * sun * (1.0 + 1.1 * k.hot + (k.kind == 3 ? 0.8 * uBoomB.w : 0.0)); c = mix(LEAD + vec3(0.10, 0.10, 0.12) * smoothstep(1.4, 0.4, abs(lead)) * sat(q.y), c, smoothstep(1.0, 1.7, lead));
    float w = max(0.085 * k.cap, 2.0 * dp); c = mix(c, LEAD, fill(k.ink - w)); vec3 S = mix(#FFF3D0, #FFFFFF, 0.5 + 0.5 * k.p.y / k.cap) * (1.02 + 0.3 * k.hot); return vec4(mix(c, S, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.11 halo=0.28
vec4 halo(Digit k) { float a = near(k.d, 1.05 * k.cap) * 0.85; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone - 0.4); return vec4(LEAD * 0.6 * a, a); }
vec4 digit(Digit k) {
    vec2 q = k.p / k.cap; float w = max(0.075 * k.cap, 1.5), a = fill(k.d - w); if (a <= 0.0) return vec4(0.0);
    // Panes of gold and pale glass, no two alike, thin lead between them.
    vec2 v = texture(b_panes, q * vec2(1.7, 2.1) / 8.0 + k.seed * 17.0).rg * vec2(0.25, 1.0); float fine = smoothstep(18.0, 34.0, k.cap / uOut.z); float n = texture(uFbm, q * vec2(0.5, 2.0) + k.seed).g, on = 1.0; vec3 c = mix(#FFC94E, #FFF3D2, fract(v.y * 5.0)) * (0.92 + 0.35 * n) * 1.10; c = mix(c, #FFFFFF * 1.5, 0.45 * k.fresh * k.fresh);
    if (k.gone >= 0.0) { on = 1.0 - smoothstep(0.0, 0.10, k.gone - 0.04 - 0.62 * fract(v.y * 9.0 + 0.1 * k.turn)); a *= 1.0 - smoothstep(0.85, 1.12, k.gone); } c = mix(#1A1626, c, on); c = mix(LEAD, c, mix(1.0, smoothstep(0.004, 0.017, v.x / 1.9), fine)); return vec4(mix(LEAD, c, fill(k.d)), 1.0) * a;
}
//@sprites motes count=220 when=boom life=1.8 blend=add
// Dust in the light, taking its colours.
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float n = boomOf(slot), U = unitPx(), t = r.z; vec4 h = hash4(float(gl_InstanceID) + n * 7.7), g = hash4(float(gl_InstanceID) + n * 3.1 + 0.5); t -= 0.35 * g.x; if (t < 0.0 || t > 1.4 || h.w > 0.35 + 0.65 * r.w) { gl_Position = GONE; return; }
    vec2 P = h.xy * uOut.xy + vec2(-0.10 * t + 0.03 * sin(t * 5.0 + g.y * 20.0), 0.10 * t) * U; float a = sin(min(t / 1.4, 1.0) * PI) * (0.4 + 0.6 * step(0.5, g.w)); vP = corner(); vC = (glass(g.z) * 2.2 + 0.25) * a * (1.0 - 0.8 * behind(P, 0.05)); gl_Position = place(P + vP * (3.0 + 7.0 * g.w * g.w) * uOut.z);
}
//@frag
vec4 sprite() { float r = dot(vP, vP); return vec4(vC * (exp(-r * 6.0) + 1.2 * exp(-r * 60.0)), 0.0); }
//@sprites shards count=170 when=party life=2.7
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } float turn = cos(t * (4.0 + 7.0 * h.z) + h.w * 6.28); vP = corner(); vC = vec4(glass(h.w * 3.0) * (1.4 + 1.6 * pow(abs(turn), 8.0)), h.x); gl_Position = place(P + rot(h.y * 6.28 + t * (h.x - 0.5) * 6.0) * (vP * vec2(max(abs(turn), 0.15), 1.0) * (6.0 + 6.0 * h.z) * uOut.z * (1.0 - smoothstep(2.3, 2.7, uParty.x)))); }
//@frag
vec4 sprite() { float d = max(abs(vP.x) + 0.45 * abs(vP.y + 0.3 * vC.w), abs(vP.y)) - 0.95, a = sat(0.5 - d * 9.0); return vec4(mix(LEAD, vC.rgb, sat(-d * 7.0 - 0.4)), 1.0) * a; }
