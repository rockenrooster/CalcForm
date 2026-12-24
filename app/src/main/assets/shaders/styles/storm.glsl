// Storm. The worst night of the year at the lighthouse. Lightning always finds the = key, and AC is a gust that takes it all.
//@style name="Storm" tagline="Hold on to your numbers!" base=#0A111A accent=#8FC9FF ink=#F2F8FF dim=#BFCFDD halo=#F0040A12 panel=#111E2C edge=#50A9D0FF onaccent=#04121F font=sans-serif weight=500 tracking=0.03
//@type set=geo pen=0.165 condense=0.98 ends=flat track=0.12 change=roll seconds=0.28 leave=blow leaving=1.25 slam=1.2 tiny=#F6FBFF rim=#02070D
//@pad shape=own radius=0.20 gap=9 margin=3 sink=3 wide=-0.01 flat=-0.02 spring=40 damping=0.75 label=0.40 pen=0.150 hop=1.0 lit=0.45 shadow=0.60 blur=9 drop=6
//@post exposure=1.0 bloom=0.46 threshold=0.95 knee=0.5 radius=0.72 vignette=0.26 grain=0.016 shake=15 bend=0.026 wave=#A9D6FF light=0.55 width=0.10
//@sound key=D3 scale=minor room=cave hall=space wet=0.16 wetbig=0.36 digits="block f=430 v=.8 | drop size=.4 v=.7" operator="block f=280 v=.9 | thump f=88 v=.5 | drop size=.6 at=.03 v=.6" function="block f=640 v=.6 | drop size=.3 v=.6" back="brush d=.3 v=.5 | block f=360 v=.5" equals="zap rough=1 v=.7 d=.2 | punch f=140 at=.02 v=1 | noise hp=500 lp=7000 d=.35 at=.02 v=.7 | rumble f=210 at=.08 d=2 peak=.12 v=1.1 | boom f=50 at=.08 v=.7 d=1.8 | crackle count=30 at=.02 d=.5 v=.8 | rumble f=120 at=.6 d=1.6 v=.6 from=2" clear="whoosh f=300 to=1700 d=1.2 peak=.45 v=1.1 follow=0 | whoosh f=900 to=2600 d=.8 at=.2 peak=.5 v=.5 follow=0 | rustle at=.1 d=1 v=.6" party="rumble f=180 d=2.2 v=.9 | noise hp=500 lp=7000 d=.3 v=.6 | noise hp=600 lp=6000 d=.3 at=.55 v=.5 | horn n=0 o=-1 at=.3 v=.6 d=2 | horn n=4 o=-1 at=.75 v=.5 d=1.8" no="block f=170 v=.9 | drop size=1 at=.08 v=.6"
//@touch digits="tick .5" operator="click .6" equals="click 1, thud 1 @20, spin .7 @60, low .4 @200" clear="swell .8, swell .5 @100, tick .3"
//@common
/** Split stone: straight, with small chips. */
float shapeOwn(vec2 p, vec2 b, float r, float seed) { vec2 q = p / (11.0 * uOut.z) + seed * 23.0; return sdRound(p, b - uOut.z, r) + smoothstep(0.62, 0.95, vnoise(q)) * 3.0 * uOut.z; }
/** Where the bolt leaves the cloud, for the ring of a slot. */
vec2 cloudAt(float n) { return vec2(uPanel.x + (hash1(n * 3.3 + 1.0) - 0.5) * 1.1 * uPanel.z, uPanel.y + 0.62 * uPanel.w); }
/** The lamp of the lighthouse, units of the shorter half from the middle of the horizon. */
const vec2 LAMP = vec2(-0.735, 0.905);
//@bake night format=srgb tile=160
// Towers of cloud (alpha: how much of them a flash inside would light up), the sea, the rock with its lighthouse.
float puff(vec2 p) { float a = 0.5, s = 0.0; for (int i = 0; i < 6; i++) { s += a * abs(gnoise(p)) * 1.9; p = rot(0.6) * p * 2.05 + 7.7; a *= 0.5; } return s; }
void main() {
    vec2 g = ground(), P = ((bakeUv() - 0.5) / 0.94 + 0.5) * uOut.xy, p = (P - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U, y = p.y / H, sea = 0.20;
    vec2 w = vec2(fbm(p * 1.1, 4), fbm(p * 1.1 + 9.0, 4)); float n = puff(p * vec2(0.85, 1.25) + w * 0.9), m = puff(p * vec2(0.85, 1.25) + w * 0.9 + vec2(-0.05, 0.10)), base = smoothstep(0.24, 0.62, y + 0.10 * w.x);
    vec3 c = mix(#23384B, #0E1824, smoothstep(0.1, 0.55, y)); float lit = sat(0.5 + (m - n) * 1.7); vec3 k = mix(#0C141E, #3D5266, lit) * (0.75 + 0.5 * n); c = mix(c, k, base); float a = base * (0.35 + 0.65 * lit); c += #4F6B80 * 0.28 * exp(-sq((p.y - sea) / 0.10));
    // Curtains of rain far away.
    c = mix(c, #1A2B3A, 0.55 * smoothstep(0.35, 0.65, fbm(vec2(p.x * 3.0 + p.y * 0.8, p.y * 0.4), 4) + 0.5) * (1.0 - base) * step(sea, p.y));
    if (p.y < sea) {
        // The sea: rows of waves, larger towards us, with torn crests.
        float d = sea - p.y, z = 1.0 / (d + 0.10), s = 0.0; for (int i = 0; i < 4; i++) { float f = float(i); vec2 q = vec2(p.x * z * (0.7 + 0.5 * f) + f * 3.0, z * (2.4 + 1.7 * f)); s += (1.0 - abs(gnoise(q))) * 0.25; } float crest = smoothstep(0.80, 0.97, s + 0.12 * fbm(p * vec2(8.0, 20.0), 4)); c = mix(#0C1A26, #1F3B4E, smoothstep(0.55, 0.95, s)) * mix(1.0, 0.72, sat(d)); c += #A9C4D4 * crest * 0.34 * exp(-d * 1.1); a = 0.16 + 0.35 * crest;
    }
    // Rock and lighthouse.
    float r = 0.42 * smoothstep(-0.36, -0.95, p.x) + 0.05 * fbm(p * 6.0, 4) + 0.10; if (p.x < -0.30 && p.y < r) { float l = sat(0.5 + 1.5 * (fbm(p * vec2(9.0, 5.0), 4) - fbm(p * vec2(9.0, 5.0) + vec2(-0.05, 0.1), 4))); float e = fill((p.y - r) * U) * smoothstep(-0.30, -0.36, p.x); c = mix(c, mix(#060B10, #22313C, l), e); a = mix(a, 0.22 * l, e); }
    vec2 q = p - vec2(LAMP.x, 0.45); float half_ = mix(0.062, 0.043, sat(q.y / 0.38)), t = max(abs(q.x) - half_, max(-q.y - 0.1, q.y - 0.385)); vec3 T = mix(#8E9AA6, #A33A34, step(0.5, fract(q.y * 5.2 + 0.1))) * (0.34 + 0.55 * sat(0.5 - q.x / half_ * 0.6)); c = mix(c, T, fill(t * U)); a *= 1.0 - 0.6 * fill(t * U);
    float gal = sdBox(q - vec2(0.0, 0.395), vec2(0.060, 0.010)), lamp = sdBox(q - vec2(0.0, 0.445), vec2(0.034, 0.042)), roof = max(abs(q.x) - 0.050 * (1.0 - (q.y - 0.49) / 0.07), max(0.488 - q.y, q.y - 0.56)); c = mix(c, #0A0E12, fill(min(gal, roof) * U)); c = mix(c, #FFE9B0, fill(lamp * U)); c = mix(c, #0A0E12, fill((abs(q.x) - 0.004) * U) * fill(lamp * U));
    if (p.x < -0.99 || beside() && inPad(P) > 0.5) a *= 0.9; o = vec4(sat(c), sat(a));
}
//@back scale=0.25
// r the beam that goes round, g the light inside the clouds.
vec4 back(vec2 P) {
    vec2 g = ground(), p = (P - g) / unitPx(), q = p - LAMP; float U = unitPx(), a = uT.z * 0.55, x = cos(a), dir = x > 0.0 ? 1.0 : -1.0, len = q.x * dir, w = 0.018 + 0.17 * max(len, 0.0) * (0.45 + 0.55 * abs(x)), l = length(q);
    float beam = exp(-sq((q.y - 0.05 * sin(a * 2.0) * len) / w)) * step(0.0, len) * exp(-len * 0.75) * abs(x), front = smoothstep(0.75, 1.0, sin(a)); float c = 0.30 * beam + (0.0016 + 0.012 * front) / (l * l + 0.004) + 0.16 * front * exp(-l * 2.4);
    // Sheet lightning now and then, far off and slow; the bolt of = lights the cloud it comes from.
    float k = floor(uT.z / 7.0), f = fract(uT.z / 7.0) * 7.0; vec4 h = hash4(k + 2.0); float far = smoothstep(0.0, 0.25, f) * exp(-f * 2.2) * step(h.x, 0.75); vec2 s = vec2((h.y - 0.5) * 1.6, 1.15 + 0.6 * h.z); float glow = 0.16 * far * exp(-dot(p - s, p - s) * 2.4);
    vec2 b = (P - cloudAt(uBoomB.z)) / U; glow += 1.9 * uFlash.x * (0.16 + exp(-dot(b, b) * 1.3)); return vec4(c, glow, 0.0, 1.0);
}
//@main
vec3 world(vec2 P) {
    vec4 s = texture(b_night, (P / uOut.xy - 0.5) * 0.94 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.007), z = texture(uBack, P / uOut.xy);
    float b = behind(P, 0.42); return s.rgb * 1.1 * (1.0 - 0.93 * b) + (#FFE3A8 * z.r * (0.35 + 0.9 * s.a) + #B9DAFF * s.a * z.g) * (1.0 - 0.96 * b);
}
//@sprites rain count=190 layer=scene blend=add
VARY vec2 vP; flat VARY float vA;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 21.0); float z = 0.4 + 0.9 * h.z, y = fract(h.y - uT.z * (1.1 + 0.8 * h.w)), gust = 0.16 + 0.8 * exp(-uClear.x * 2.0) * step(0.02, uClear.y); vec2 d = normalize(vec2(-gust, -1.0)); vec2 P = vec2(fract(h.x + gust * 0.5 * y) * 1.1 - 0.05, y * 1.1 - 0.05) * uOut.xy; if (gust > 0.3) d.x = -d.x;
    vP = corner(); vA = (0.07 + 0.15 * z * h.w) * (1.0 + 2.5 * uFlash.x); gl_Position = place(P + (vec2(-d.y, d.x) * vP.x * 0.8 + d * vP.y * 19.0 * z) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(#A9C9E8 * vA * (1.0 - vP.x * vP.x) * (0.6 + 0.4 * vP.y), 0.0); }
//@keys
const vec3 SIGN[5] = vec3[5](#EFF6FC, #A9D8FF, #C9D6E2, #FFFFFF, #FFA38F);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    float dp = uOut.z, in_ = -k.d / dp; vec2 e = sdRoundG(k.p, k.b, k.r).yz, u = k.P / (150.0 * dp) + k.seed * 3.0;
    // Slate: thin layers split off here and there, wet all over.
    float n = texture(uFbm, u * vec2(0.8, 1.7)).r, n2 = texture(uFbm, u * vec2(0.8, 1.7) + vec2(-0.012, 0.028)).r, m = texture(uFbm, u * 2.7 + 0.4).b, step_ = floor(n * 9.0) / 9.0, l = sat(0.45 + (n2 - n) * 5.0 + 0.25 * k.p.y / k.b.y);
    vec3 c = mix(#141D27, #3C4B5B, l * 0.75 + 0.25 * step_) * (0.80 + 0.35 * m); c *= 1.0 + 0.5 * smoothstep(0.012, 0.0, abs(fract(n * 9.0) - 0.5) * 0.11 - 0.004);
    c += #9FC4E0 * (0.42 * exp(-sq((in_ - 1.6) / 1.1)) * sat(e.y) + 0.10 * smoothstep(0.30, 0.75, texture(uFbm, vec2(k.P.x / (420.0 * dp), k.P.y / (90.0 * dp))).g) * smoothstep(-0.2, 0.9, k.p.y / k.b.y)); c *= mix(0.45, 1.0, smoothstep(0.0, 2.2, in_));
    // Drops on it.
    vec2 g = k.P / (15.0 * dp), i = floor(g); vec4 h = hash4(dot(i, vec2(1.0, 57.0)) + 3.0); vec2 r = fract(g) - 0.3 - 0.4 * h.xy; float R = 0.08 + 0.13 * h.z, L = length(r) / R; if (h.w < 0.30 && L < 1.0) c = c * (0.75 + 0.5 * L) + vec3(0.55, 0.70, 0.85) * (0.55 * exp(-dot(r / R - vec2(-0.35, 0.4), r / R - vec2(-0.35, 0.4)) * 9.0) + 0.14 * smoothstep(0.3, 1.0, L) * sat(-r.y / R));
    if (k.kind == 3) c += #5FB2FF * (0.16 * exp(-in_ / 5.0) + 0.9 * k.hot * exp(-in_ / 9.0) + 0.55 * uBoomB.w * (0.5 + 0.5 * sin(uT.x * 37.0))); c += #6FB6FF * 0.22 * k.hot;
    c = mix(c, #070C12, smoothstep(0.02, 0.5, near(k.ink, k.cap)) * 0.72); return vec4(mix(c, SIGN[k.kind] * (1.05 + 0.4 * k.hot), fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.05 halo=0.30
vec4 halo(Digit k) { float d = max(k.d, 0.0) / k.cap, a = near(k.d, 1.2 * k.cap) * 0.92; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 2.5); return vec4(#3F7FB8 * 0.12 * a * exp(-d * 10.0), a); }
vec4 digit(Digit k) {
    float a = fill(k.d); if (a <= 0.0) return vec4(0.0); if (k.gone >= 0.0) a *= 1.0 - smoothstep(0.75, 1.1, k.gone); vec2 g = vec2(dFdx(k.d), dFdy(k.d)); g /= max(length(g), 0.4); float s = 1.0 - sat(-k.d / (0.030 * k.cap));
    vec3 c = mix(#F4FAFF * 1.12, mix(#9FC8EC, #FFFFFF * 1.2, smoothstep(-0.6, 0.6, dot(g, vec2(-0.5, 0.86)))), s) + #9FD2FF * 0.9 * k.fresh * k.fresh; return vec4(c, 1.0) * a;
}
//@sprites bolt count=384 fixed=1 when=boom life=0.6 blend=add
// From the cloud to the key: a chain of short pieces, three branches that lead nowhere, and a second stroke a moment later.
VARY vec2 vP; flat VARY vec3 vC;
//@vert
vec2 along(int i, vec2 A, vec2 B, float n) { float v = float(i) / 27.0; vec2 d = B - A, q = vec2(-d.y, d.x) / length(d); return A + d * v + q * ((hash1(float(i) + n * 31.7) - 0.5) * 0.10 + (vnoise(vec2(v * 5.0, n * 3.1)) - 0.5) * 0.42) * min(6.0 * v, min(6.0 - 6.0 * v, 1.0)) * unitPx(); }
void main() {
    int slot = gl_InstanceID & 7, k = gl_InstanceID >> 3; vec4 r = uRing[slot]; float n = boomOf(slot), t = r.z, U = unitPx(), next = n < uBoomB.z - 0.5 ? uRing[(slot + 1) & 7].z : 0.0; if (t > 0.55 || next > 0.10) { gl_Position = GONE; return; }
    vec2 A = cloudAt(n), B = r.xy + vec2((hash1(n * 5.1) - 0.5) * uKeyBox[18].z, 0.6 * uKeyBox[18].w), p, q, s0 = vec2(0.0), s1 = vec2(0.0); float w = 1.0;
    // Neighbours share their corners: no gaps where it bends.
    if (k < 27) { p = along(k, A, B, n); q = along(k + 1, A, B, n); s0 = q - along(max(k - 1, 0), A, B, n); s1 = along(min(k + 2, 27), A, B, n) - p; }
    else {
        int j = (k - 27) / 7, m = (k - 27) % 7; vec4 h = hash4(n * 7.3 + float(j) * 3.7); int from = 2 + int(h.x * 17.0); vec2 d = normalize(B - A), s = vec2(-d.y, d.x) * (h.y < 0.5 ? -1.0 : 1.0); q = along(from, A, B, n);
        for (int i = 0; i <= m; i++) { vec2 e = hash2(n * 11.0 + float(j * 7 + i) * 2.3) - 0.5; p = q; q += (d * (0.55 + e.x) + s * (0.45 + 0.4 * h.z + e.y)) * (0.045 + 0.035 * h.w) * U; } w = 0.62 * (1.0 - float(m) / 7.5); if (h.x > 0.45 + 0.55 * r.w) w = 0.0;
    }
    float e = (exp(-t * 11.0) + 0.75 * exp(-sq((t - 0.17) / 0.035)) + 0.10 * exp(-t * 4.0)) * (0.65 + 0.6 * r.w); vec2 c = corner(), d = k < 27 ? (c.y < 0.0 ? s0 : s1) : q - p; d /= max(length(d), 1e-3); vP = vec2(c.x * 26.0, c.y); vC = vec3(e * w, w, 0.0);
    gl_Position = w < 0.02 ? GONE : place(mix(p, q, c.y * 0.5 + 0.5) + vec2(-d.y, d.x) * vP.x * uOut.z);
}
//@frag
vec4 sprite() { float d = abs(vP.x), g = 1.0 - d / 26.0; return vec4((vec3(2.2) * exp(-d * d * 0.35 / vC.y) + #6FB4FF * (0.85 * exp(-d / 4.5) + 0.20 * g * g * g)) * vC.x, 0.0); }
//@sprites spray count=200 when=boom life=1.0 blend=add
// Sparks, and the water that was on the key.
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.35, vec2(1.0, 6.2), 2.2, 4.4, 1.0, P, V, t, h, w)) { gl_Position = GONE; return; }
    vP = corner(); vC = mix(#5F9FE0 * 0.5, #E4F3FF * 1.4, step(0.45, h.w)) * (1.0 - smoothstep(0.35, 1.0, t)); gl_Position = streak(P, V, vP, 1.7 * uOut.z, (2.5 + 0.013 * length(V) / uOut.z) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.5), 0.0); }
//@sprites leaves count=64 when=clear life=1.6
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 5.0), g = hash4(float(gl_InstanceID) + 55.5); float U = unitPx(), t = uClear.x - 0.30 * h.x; if (t < 0.0 || t > 1.25 || h.w > 0.35 + 0.65 * uClear.y) { gl_Position = GONE; return; }
    vec2 P = vec2(uPanel.x - uPanel.z - 0.15 * U + (1.2 * t + 2.6 * t * t * (0.6 + 0.8 * g.x)) * U, uPanel.y + (h.y * 2.0 - 1.0) * 0.8 * uPanel.w + sin(t * 7.0 + g.y * 6.28) * 0.12 * U); float turn = cos(t * (9.0 + 8.0 * g.z) + g.w * 6.28), s = (6.0 + 6.0 * g.x) * uOut.z;
    vP = corner(); vC = vec4(mix(#7A5A2A, #B8792E, g.y) * (turn > 0.0 ? 0.75 : 0.45), s); gl_Position = place(P + rot(g.z * 6.28 + t * 9.0) * (vP * s * vec2(1.6, max(abs(turn), 0.15))));
}
//@frag
vec4 sprite() { float w = 0.75 * (1.0 - vP.x * vP.x) * (0.75 + 0.25 * vP.x), d = abs(vP.y) - w; vec3 c = vC.rgb * (0.8 + 0.4 * step(abs(vP.y), 0.06)); return vec4(c, 1.0) * fill(d * vC.w); }
//@sprites hail count=170 when=party life=2.7 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } vP = corner(); vC = mix(#8FC9FF, #FFFFFF, h.w) * (0.55 + 0.45 * sin(t * 17.0 + h.x * 30.0)) * (1.0 - smoothstep(1.9, 2.6, uParty.x)) * 1.5; gl_Position = streak(P, V, vP, 2.4 * uOut.z, (3.5 + 0.010 * length(V) / uOut.z) * uOut.z); }
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.5), 0.0); }
