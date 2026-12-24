// Magma. Plates of basalt on a lake of lava. A key that is pressed sinks, and the lava wells up around it.
//@style name="Magma" tagline="Keys of basalt on a lake of fire" base=#120704 accent=#FF8A2B ink=#FFEBD0 dim=#E8BF9F halo=#F0120602 panel=#1E0E08 edge=#50FF9A4A onaccent=#1A0702 font=sans-serif-condensed weight=700 tracking=0.02
//@type set=block pen=0.215 track=0.10 change=drop seconds=0.26 leave=melt leaving=1.35 slam=1.3 tiny=#FFE3B0 rim=#0A0301
//@pad shape=own radius=0.36 gap=11 margin=8 sink=6 wide=-0.01 flat=-0.02 spring=30 damping=0.62 label=0.40 pen=0.18 hop=1.4 lit=0.25 shadow=0
//@post exposure=1.0 bloom=0.50 threshold=0.90 knee=0.5 radius=0.62 vignette=0.22 grain=0.014 shake=13 bend=0.030 wave=#FF6A1E light=0.8 width=0.15
//@sound key=A2 scale=minor room=cave hall=cave wet=0.16 wetbig=0.28 digits="block f=520 v=.9 | thump f=110 v=.45" operator="block f=330 v=1 | thump f=82 v=.8" function="block f=760 v=.7 | block f=510 at=.045 v=.5" back="crackle count=7 d=.2 v=.5 | block f=420 v=.6" equals="boom f=46 v=.55 d=1.4 | rumble f=170 d=1.2 v=.8 | crackle at=.02 count=60 d=1.1 v=1.4 | whoosh f=420 to=2600 d=.45 v=1.1 follow=0 | block f=560 v=1.2 | block f=430 x=7 at=.22 every=.07 j=.03 v=.9 w=.9 | gong n=0 at=.03 v=.6 from=2" clear="hiss d=1.1 v=.5 | squelch f=160 at=.05 v=.8 | drop x=8 at=.28 every=.08 j=.03 v=.5 w=.7 | rumble f=70 d=.9 v=.5" party="taiko n=0,0,0,2 every=.15 v=.9 | gong n=0 at=.48 v=.6 d=2 | crackle count=70 d=1.8 v=.5 | boom f=40 v=.8" no="block f=190 v=.8 | block f=160 at=.10 v=.8"
//@touch digits="tick .7" operator="click .7" equals="click 1, spin .8 @10, tick .8 @90, tick .6 @60" clear="fall .7, tick .4 @60, tick .3 @60"
//@common
/** Lava by its heat: 0.1 crust, 0.4 red, 0.8 orange, 1.2 nearly white. */
vec3 lava(float h) { return mix(mix(#190502, #E2300A, smoothstep(0.10, 0.42, h)), mix(#FF8A1C, #FFE6A0 * 1.6, smoothstep(0.75, 1.25, h)), smoothstep(0.38, 0.82, h)); }
/** Broken stone: no straight edge, no two alike. */
float shapeOwn(vec2 p, vec2 b, float r, float seed) { vec2 q = p / (30.0 * uOut.z) + seed * 17.0; return sdRound(p, b - 1.5 * uOut.z, r) + ((vnoise(q) - 0.5) * 5.0 + (vnoise(q * 3.3) - 0.5) * 2.2) * uOut.z; }
//@bake crust format=rgba8 tile=128
// Cooled crust: r its rock in the light of the sky, g in the light from below, b wide cracks, a fine ones.
float height(vec2 p, out vec2 c, out vec2 f) {
    vec2 w = vec2(fbm(p * 2.4, 4), fbm(p * 2.4 + 9.0, 4)); c = cells(p * 2.1 + w * 0.55); f = cells(p * 6.3 + w * 1.6 + 4.0);
    return 0.10 * smoothstep(0.0, 0.16, c.x) + 0.030 * smoothstep(0.0, 0.14, f.x) + 0.055 * c.y + 0.085 * fbm(p * 5.0 + c.y * 9.0, 5) + 0.030 * (1.0 - abs(gnoise(p * 23.0)) * 2.0);
}
void main() {
    vec2 p = ((bakeUv() - 0.5) / 0.94 + 0.5) * uOut.xy / unitPx(), c, f, x; float e = 0.004, h = height(p, c, f), hx = height(p + vec2(e, 0.0), x, x), hy = height(p + vec2(0.0, e), x, x);
    vec3 n = normalize(vec3((h - hx) / e, (h - hy) / e, 1.5)); float s = 0.55 + 0.45 * c.y;
    o = vec4(sat(dot(n, normalize(vec3(-0.45, 0.72, 0.50)))) * s, sat(dot(n, normalize(vec3(0.25, -0.85, 0.30)))), exp(-c.x / 0.040), exp(-f.x / 0.055) * step(0.45, fract(c.y * 7.0 + f.y * 0.4)));
}
//@back scale=0.25
// How hot the lava is, and the front of the eruption that runs through all cracks.
vec4 back(vec2 P) {
    vec2 p = P / unitPx(); float t = uT.z; return vec4(texture(uFbm, p * 0.40 + vec2(t * 0.011, -t * 0.017)).r * 0.62 + texture(uFbm, p * 1.05 - vec2(t * 0.021, t * 0.006) + 0.3).b * 0.55, ringLight(P, 0.32), 0.0, 1.0);
}
//@main
vec3 world(vec2 P) {
    vec4 s = texture(b_crust, (P / uOut.xy - 0.5) * 0.94 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.007); vec2 z = texture(uBack, P / uOut.xy).rg;
    float b = behind(P, 0.34), boil = 0.25 + 1.05 * z.x + 0.30 * uAccent.w + 0.5 * uBoomB.w;
    // Cracks around the number; where it stands the rock is cold. Between the keys the lake itself, with floes of crust.
    float hot = (s.b + 0.35 * s.a) * boil * (1.0 - 0.95 * b) + z.y * (1.5 * s.b + 1.1 * s.a) * (1.0 - 0.7 * b), lake = 0.10 + 1.05 * z.x + 0.35 * s.b - 0.35 * s.r + 0.25 * uAccent.w + 0.5 * z.y;
    hot = mix(hot, lake, inPad(P)); vec3 rock = (mix(#0A0706, #5C4A42, s.r) + #FF5A1A * s.g * 0.09 * boil) * (1.0 - 0.72 * b);
    return rock * (1.0 - smoothstep(0.15, 0.50, hot)) + lava(hot) * smoothstep(0.08, 0.20, hot);
}
//@sprites embers count=40 layer=scene blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 11.0); float y = fract(h.y + uT.z * (0.030 + 0.05 * h.z)); vec2 P = vec2(h.x * uOut.x + (sin(uT.z * (0.7 + h.w) + h.x * 40.0) * 0.06 + 0.10 * y) * unitPx(), y * uOut.y * 1.02);
    vP = corner(); vC = lava(1.25 - 0.7 * y) * (1.0 - y) * (0.4 + 0.6 * h.w) * (1.0 - 0.8 * behind(P, 0.1)); gl_Position = place(P + vP * (1.5 + 2.5 * h.z * h.z) * uOut.z * 2.0);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 5.0), 0.0); }
//@keys
const vec3 SIGN[5] = vec3[5](#FFEFD2, #FFC064, #FFD9A0, #FFFFFF, #FF9478);
vec4 key(Key k) {
    float dp = uOut.z, in_ = -k.d / dp, sunk = max(k.down, 0.0); if (in_ < -8.0) return vec4(0.0);
    vec4 s = texture(b_crust, k.P / uOut.xy * 0.78 + 0.20 * k.seed); vec3 e = sdRoundG(k.p, k.b, k.r);
    // Rock, its broken edge lit by the sky above and by the lava below.
    float slope = 1.0 - smoothstep(0.0, 6.0, in_); vec3 c = mix(#0F0B0A, #6B574D, sat(s.r * 0.95 + slope * 0.45 * e.z)) * (0.90 + 0.18 * k.p.y / k.b.y);
    c += #FF5210 * exp(-max(in_, 0.0) / 2.6) * (0.30 + 0.75 * sat(0.35 - e.z)) * (0.8 + sunk);
    // Its cracks glow while it is hot, those of = always.
    float hot = 1.0 * k.hot + 0.45 * sunk + (k.kind == 3 ? 0.66 + 0.35 * uHeat.y + 0.5 * uBoomB.w : 0.0), q = (s.b + 0.75 * s.a) * hot * 1.15; c = mix(c, lava(q), smoothstep(0.10, 0.45, q));
    c = mix(c, lava(0.95), smoothstep(5.0, 0.0, in_) * sunk);
    // The sign: metal poured into a groove.
    float g = near(k.ink, k.cap); c = mix(c, #080302, smoothstep(0.01, 0.34, g) * 0.95); c = mix(c, SIGN[k.kind] * (1.12 + 0.3 * k.hot), fill(k.ink));
    float a = fill(k.d); vec4 o = vec4(c, 1.0) * a; o.rgb += lava(0.45 + 0.55 * sunk) * exp(min(in_, 0.0) / (1.5 + 2.5 * sunk)) * (0.25 + sunk) * (1.0 - a); return o;
}
//@digits reach=0.10 halo=0.30
vec4 halo(Digit k) { float a = near(k.d, 1.15 * k.cap) * 0.95; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 2.0); return vec4(#0B0301 * a, a); }
vec4 digit(Digit k) {
    vec2 q = k.p / k.cap; float d = k.d / k.cap, t = max(k.gone, 0.0);
    // It softens and runs down in strings.
    if (k.gone >= 0.0) { float n = texture(uFbm, vec2(q.x * 0.55 + k.seed * 3.0, k.seed)).r; d = glyphAt(k.glyph, vec2(q.x, q.y + max(n - 0.40, 0.0) * 3.0 * t * smoothstep(0.6, -0.5, q.y))).x - 0.02 * t; }
    float a = fill(d * k.cap - max(0.040 * k.cap, 1.2)); if (a <= 0.0) return vec4(0.0);
    float x = sat(-d / 0.10), n = texture(uFbm, q * 0.30 + vec2(k.seed, uT.z * 0.012)).r, m = texture(uFbm, q * 0.85 - vec2(k.seed, uT.z * 0.02)).g;
    float hot = 0.70 + 0.44 * x + 0.80 * (n - 0.5) + 0.50 * (m - 0.5) + 0.45 * k.fresh; hot = k.gone >= 0.0 ? hot - 0.75 * t : max(hot, 0.74);
    return vec4(mix(#160402, lava(hot), fill(d * k.cap)), 1.0) * a;
}
//@sprites drips count=64 when=clear life=1.5
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 3.0); float U = unitPx(), t = uClear.x - 0.22 - 0.45 * h.z; if (t < 0.0 || t > 0.8 || h.x > 0.3 + 0.7 * uClear.y) { gl_Position = GONE; return; }
    vec2 P = uWas.xy + vec2((h.w * 2.0 - 1.0) * uWas.z, -uWas.w * (0.3 + 0.8 * h.y)) - vec2(0.0, 0.10 * t + 3.2 * t * t) * U; vP = corner(); vC = lava(1.1 - 0.7 * t); float s = (2.5 + 4.0 * h.y) * uOut.z; gl_Position = place(P + vP * s * vec2(1.0, 1.3 + 3.0 * t));
}
//@frag
vec4 sprite() { float d = length(vec2(vP.x * (1.0 + 0.8 * max(vP.y, 0.0)), vP.y)) - 0.9; return vec4(vC, 1.0) * sat(-d * 6.0); }
//@sprites bombs count=160 when=boom life=1.7
// Lumps of lava with a skin of rock, thrown out of the crater.
VARY vec2 vP; flat VARY vec3 vK;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(0.95, vec2(1.8, 6.0), 1.0, 5.4, 1.7, P, V, t, h, w)) { gl_Position = GONE; return; }
    float s = mix(5.0, 20.0, h.w * h.w) * uOut.z * min(t * 16.0, 1.0) * (1.0 - smoothstep(1.3, 1.7, t)); vP = corner() * 1.2; vK = vec3(h.z * 6.28, s, 1.30 - 0.45 * t); gl_Position = place(P + rot(h.y * 6.0 + (h.z - 0.5) * 14.0 * t) * vP * s);
}
//@frag
vec4 sprite() {
    float a = atan(vP.y, vP.x), l = length(vP), R = 0.80 + 0.10 * sin(a * 3.0 + vK.x) + 0.07 * sin(a * 7.0 + vK.x * 3.0), n = texture(uFbm, vP * 0.16 + vK.x).b;
    return vec4(mix(lava(vK.z), #3A1208, smoothstep(0.45, 0.72, n + 0.22 * l)), 1.0) * fill((l - R) * vK.y);
}
//@sprites sparks count=280 when=boom life=1.4 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.15, vec2(1.2, 7.5), 2.0, 2.6, 1.4, P, V, t, h, w)) { gl_Position = GONE; return; }
    P.x += sin(t * 11.0 + h.w * 30.0) * 0.02 * unitPx(); vP = corner(); vC = lava(1.35 - 0.8 * t) * (1.0 - smoothstep(0.7, 1.4, t)) * 1.4; gl_Position = streak(P, V, vP, 2.2 * uOut.z, (3.0 + 0.012 * length(V) / uOut.z) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.5), 0.0); }
//@sprites fountain count=240 when=party life=2.7 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; }
    vP = corner(); vC = lava(1.4 - 0.40 * t - 0.2 * h.z) * (1.0 - smoothstep(1.6, 2.6, uParty.x)) * (0.7 + 0.6 * sin(t * 20.0 + h.x * 30.0)) * 1.3; gl_Position = streak(P, V, vP, (1.8 + 2.0 * h.z) * uOut.z, (4.0 + 0.014 * length(V) / uOut.z) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.5), 0.0); }
