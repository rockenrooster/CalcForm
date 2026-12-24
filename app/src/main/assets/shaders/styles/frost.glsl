// Frost. The mouth of an ice cave, northern lights outside. Keys of frosted glass, a number cut from bright ice.
//@style name="Frost" tagline="Northern lights through frosted glass" base=#04111F accent=#7DF5D2 ink=#EAFBFF dim=#B9D8E6 halo=#F0041220 panel=#0A2033 edge=#40B6F2FF onaccent=#04202A font=sans-serif weight=400 tracking=0.05
//@type set=geo pen=0.150 ends=flat track=0.10 change=melt seconds=0.26 leave=shatter leaving=1.25 pieces=4x5 slam=1 tiny=#F2FDFF rim=#020E1A
//@pad shape=round radius=0.36 gap=9 margin=2 sink=2 wide=-0.015 flat=-0.03 spring=34 damping=0.55 label=0.37 pen=0.13 ends=flat hop=1 lit=0.4 shadow=0.5 blur=10 drop=5
//@post exposure=1.0 bloom=0.42 threshold=0.95 knee=0.45 radius=0.65 vignette=0.18 grain=0.010 shake=5 bend=0.035 wave=#BFFFF0 light=0.9 width=0.12
//@sound key=E4 scale=sus room=ice hall=ice wet=0.20 wetbig=0.34 digits="celesta v=.8 b=1.2 | drop v=.35 size=.3" operator="glass v=.7 d=.5 | drop v=.6 size=.2 | block f=1900 v=.25" function="furin v=.6 d=.5" back="ice f=5200 to=900 d=.35 v=.7" equals="ice d=.7 v=.9 | shatter at=.05 count=16 d=.6 f=2200 to=9000 v=.5 | furin n=0,2,4 at=.05 every=.06 v=.6 w=.7 | celesta n=5,7,9 at=.22 every=.07 v=.5 w=.5 from=3 | thump f=80 v=.7 | sparkle at=.2 d=1 count=30 v=.4 from=4" clear="ice d=.5 v=.9 | shatter at=.10 count=46 d=.75 v=1 | thump f=70 at=.1 v=.8 | furin n=4,2,0 at=.3 every=.1 v=.35" party="furin n=0,2,4,5,7,9 every=.08 v=.6 w=.7 | celesta n=4,7,9,11 at=.5 every=.1 v=.6 | sparkle d=2 count=70 v=.5 | ice d=1 v=.4" no="block f=700 v=.5 n=1,0 every=.09 track=1"
//@touch digits="tick .5" operator="tick .8" equals="click 1, tick .8 @25, tick .6 @30, tick .5 @35" clear="click .9, tick .8 @30, tick .7 @20, tick .6 @25, tick .4 @30"
//@bake cave format=srgb tile=192
// What does not move: night sky and mountains outside, walls and teeth of ice around them. Alpha 0 where the lights are to be seen.
float ridge(float x, float s) { float a = 0.5, h = 0.0; for (int i = 0; i < 5; i++) { h += a * (1.0 - abs(gnoise(vec2(x, s)) * 2.0)); x = x * 2.1 + 3.7; a *= 0.48; } return h; }
void main() {
    vec2 P = ((bakeUv() - 0.5) / 0.94 + 0.5) * uOut.xy, g = ground(), p = (P - g) / unitPx(); float top = (uOut.y - g.y) / unitPx(), side = uPanel.z / unitPx(), y = p.y / top;
    vec3 sky = mix(#0A2B4A, #030B1A, smoothstep(0.05, 0.9, y)); vec2 q = P / 46.0, i = floor(q); vec4 h = vec4(hash2(i), hash2(i + 9.1)); vec2 f = fract(q) - 0.2 - 0.6 * h.yz; float st = step(h.x, 0.22) * pow(h.w, 3.0);
    sky += vec3(0.8, 0.92, 1.0) * st * exp(-dot(f, f) * 46.0 * 46.0 / 1.6) * smoothstep(0.25, 0.6, y); float open_ = 1.0;
    // Mountains of ice under the lights.
    for (int k = 0; k < 2; k++) { float m = (k == 0 ? 0.40 : 0.24) + (k == 0 ? 0.16 : 0.12) * ridge(p.x * (k == 0 ? 0.9 : 1.4), float(k) * 7.0 + 2.0) - 0.06, d = (m - p.y); float s = gnoise(vec2(p.x * 7.0 + p.y * 9.0, p.y * 5.0 + float(k) * 3.0)); vec3 c = mix(k == 0 ? #123A5C : #0C2C49, k == 0 ? #5FA9C9 : #3C86AE, smoothstep(-0.25, 0.55, s) * exp(-max(d, 0.0) * 5.0)); float a = fill(-d * unitPx()); sky = mix(sky, c, a); open_ *= 1.0 - a; }
    // The cave: thick at the sides, icicles from above.
    float w = 0.10 + 0.10 * gnoise(vec2(p.y * 2.3, 4.0)) + 0.05 * gnoise(vec2(p.y * 7.0, 1.0)), wall = max(w + 0.10 * smoothstep(0.55, 1.0, y) + 0.12 * smoothstep(0.35, 0.0, y) - (side - abs(p.x)), 0.0);
    // Icicles in two rows, long ones at the sides.
    float tooth = 0.0, under = max(top - p.y, 0.0);
    for (int k = 0; k < 2; k++) { float fq = k == 0 ? 7.3 : 12.7, cx = p.x * fq + float(k) * 3.7 + 0.35 * gnoise(vec2(p.x * 3.0, float(k))), ci = floor(cx), cf = fract(cx) - 0.5; float len = 0.03 + (k == 0 ? 0.40 : 0.20) * pow(hash1(ci * 3.1 + 7.0 + float(k) * 40.0), 2.2) * (0.30 + 0.70 * smoothstep(0.1, 0.9, abs(p.x) / side)) + 0.05; tooth = max(tooth, 0.50 * pow(sat(1.0 - under / len), 0.75) - abs(cf + 0.06 * sin(under * 40.0))); }
    float roof = 0.060 + 0.035 * gnoise(vec2(p.x * 5.0, 2.0)) - under; float ice = max(max(smoothstep(0.0, 0.02, wall), smoothstep(0.0, 0.06, tooth)), smoothstep(0.0, 0.03, roof));
    float n = gnoise(p * vec2(9.0, 3.5) + gnoise(p * 5.0) * 1.5), e = gnoise(p * vec2(22.0, 9.0)); vec3 c = mix(#06263E, #2E86AE, smoothstep(-0.5, 0.7, n)); c += #BFF3FF * pow(sat(e * 0.9 + n * 0.4), 3.0) * 1.6 + #8FE6FF * (exp(-sq(wall / 0.018)) * step(0.0001, wall) * 0.45 + exp(-sq((tooth - 0.10) * 9.0)) * step(0.0, tooth) * 0.35);
    o = vec4(sat(mix(sky, c, ice)), open_ * (1.0 - ice));
    // Below the horizon and behind the keys: a frozen lake.
    if (p.y < 0.10) { float a = smoothstep(0.10, 0.02, p.y); vec2 z = p * vec2(3.0, 5.0); float cr = abs(gnoise(z + gnoise(z * 1.7) * 0.8)); vec3 l = mix(#0B3350, #06192C, sat(-p.y * 0.45)) + #9CE8FF * (smoothstep(0.035, 0.0, cr) * 0.35 + 0.05 * smoothstep(0.2, 0.7, gnoise(z * 0.7 + 5.0))); o = mix(o, vec4(l, 0.35), a); }
}
//@back scale=0.25 every=2
// The lights: curtains of oxygen, folded, their feet sharp and their tops torn into rays.
vec4 back(vec2 P) {
    vec2 g = ground(), p = (P - g) / unitPx(); float top = (uOut.y - g.y) / unitPx(), t = uT.z; vec3 c = vec3(0.0);
    float mirror = p.y < 0.06 ? 1.0 : 0.0; if (mirror > 0.5) p.y = 0.12 - p.y * 0.55;
    for (int i = 0; i < 3; i++) {
        float k = float(i), n = texture(uFbm, vec2(p.x * 0.11 + k * 0.37 + t * 0.0035, t * 0.0023 + k * 0.2)).r, m = texture(uFbm, vec2(p.x * 0.30 - t * 0.006, k * 0.31 + t * 0.004)).g;
        float foot = top * (0.34 + 0.17 * k) + (n - 0.5) * 1.5 + (m - 0.5) * 0.45, h = p.y - foot, ray = texture(uFbm, vec2(p.x * 0.85 + n * 1.3 + k * 0.4, t * 0.012 + k * 0.1)).b;
        float a = smoothstep(-0.05, 0.05, h) * exp(-max(h, 0.0) * (1.5 + 1.3 * k)) * (0.35 + 1.0 * smoothstep(0.25, 0.8, ray)) * smoothstep(0.34, 0.62, m + 0.12);
        c += mix(#27F5A0, k < 1.5 ? #7A5BFF : #FF5BB0, smoothstep(0.05, 0.75 - 0.15 * k, h)) * a * (0.62 - 0.12 * k);
    }
    return vec4(c * (1.0 + 0.7 * uAccent.w + 0.8 * uFlash.x) * mix(1.0, 0.34, mirror), 1.0);
}
//@main
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.94 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.009; vec4 s = texture(b_cave, uv); vec3 l = texture(uBack, P / uOut.xy + uTilt.xy * 0.004).rgb;
    // The ice of the cave takes a little of the lights' colour.
    vec3 c = s.rgb + l * (s.a + (1.0 - s.a) * (0.10 + 0.9 * luma(s.rgb)));
    // A slab of dark ice behind the number.
    return c * (1.0 - 0.86 * behind(P, 0.22));
}
//@keys refresh=1
const vec3 TINT[5] = vec3[5](#AEE4FF, #5FB4F8, #8AD6F2, #7CFFD8, #FF9DB8);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    float dp = uOut.z, y = k.p.y / k.b.y; vec3 e = sdRoundG(k.p, k.b, k.r), T = TINT[k.kind]; float in_ = -k.d / dp;
    // Frost flowers: thick at the rim, thin in the middle.
    float n = texture(uFbm, k.P / (150.0 * dp)).b, f = texture(uFbm, k.P / (52.0 * dp) + 0.3).b, rime = sat(exp(-in_ / 9.0) * 1.1 + 0.55 * n * n - 0.10) * smoothstep(0.20, 0.75, f + 0.25);
    vec3 glass = texture(uFrost, (k.P + e.yz * 26.0 * dp * exp(-in_ / 8.0) + (n - 0.5) * 30.0 * dp) / uOut.xy).rgb;
    vec3 c = T * (0.50 + 0.16 * y) + glass * 2.6 * T; c = mix(c, vec3(0.95, 1.05, 1.12), rime * 0.62);
    // Light in the polished edge: bright above, green below where the ice is thick.
    c += vec3(1.0) * exp(-sq((in_ - 1.2) / 1.0)) * (0.25 + 0.75 * sat(e.z)) * 0.9 + #35E0C0 * exp(-in_ / 5.0) * sat(-e.z) * 0.35;
    vec2 g = k.p + vec2(k.p.y * 0.55 - uTilt.x * 30.0 * dp, 0.0); c += vec3(0.10) * (smoothstep(0.02, 0.0, abs(g.x / k.b.x + 0.38) - 0.13) + 0.6 * smoothstep(0.02, 0.0, abs(g.x / k.b.x + 0.12) - 0.035));
    if (k.kind == 3) c = c * 1.10 + #6FFFD6 * (0.10 + 0.5 * uBoomB.w);
    c = mix(c, c * 0.78 + T * 0.55 + 0.18, 0.7 * k.hot + 0.2 * max(k.down, 0.0));
    // The sign is melted clear into the frost: dark, with a wet edge.
    c = mix(c, c * 1.22 + 0.10, smoothstep(0.03, 0.45, near(k.ink, k.cap))); c = mix(c, #021A2C, fill(k.ink)); c += vec3(0.55) * line(k.ink + 0.6 * dp, 0.9 * dp) * sat(-(k.p.y / k.cap)) * 0.5;
    return vec4(c, 1.0) * fill(k.d);
}
//@digits reach=0.13 halo=0.30
float facet(vec2 p) { vec2 q = rot(0.5) * p * 2.7, i = floor(q), f = fract(q); return hash1(i + step(f.y, f.x) * 17.0); }
vec4 halo(Digit k) { float a = near(k.d, 1.20 * k.cap) * 0.86; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 4.0); return vec4(#020C18 * a, a); }
vec4 digit(Digit k) {
    vec2 q = k.p / k.cap; float x = -k.d / k.cap, edge = fill(k.d - max(0.045 * k.cap, 1.2)); if (edge <= 0.0) return vec4(0.0);
    vec2 g = vec2(dFdx(k.d), dFdy(k.d)); g /= max(length(g), 0.5); float s = 1.0 - sat(x / 0.045);
    vec3 n = normalize(vec3(g * s * 1.5 + (facet(q + k.seed) - 0.5) * 0.7, 1.0)); float l = dot(n, normalize(vec3(-0.4, 0.75, 0.55)));
    vec3 c = mix(#7FD0EE, #F4FEFF * 1.5, smoothstep(-0.05, 0.75, l)); c += vec3(1.4) * pow(sat(dot(n, normalize(vec3(-0.25 + uTilt.x, 0.45, 0.85)))), 60.0) + #7DFFDA * k.fresh * 0.5;
    // It cracks before it goes to pieces.
    if (k.gone >= 0.0) { float w = texture(uFbm, q * 0.5 + k.seed).b; c = mix(c, vec3(1.9), smoothstep(0.03, 0.0, abs(w - 0.42)) * smoothstep(0.0, 0.05, k.gone)); }
    return vec4(mix(#05243A, c, fill(k.d)), 1.0) * edge;
}
//@sprites crystals count=46 fixed=1 when=boom life=2.4
// Crystals shoot out of the = key and stand around the number as long as the combo lasts.
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vS;
//@vert
void main() {
    float n = float(gl_InstanceID), U = unitPx(), t = uBoom.x; vec4 h = hash4(n + 2.0); bool more = uBoom.y > 1.5; float s = n / 46.0;
    // Their places: along the edge of the number's box, pointing away from it.
    vec2 b = uFig.zw + vec2(0.13, 0.17) * U, c = uFig.xy; float per = 2.0 * (b.x + b.y), at = fract(s + 0.010 * h.x) * 2.0 * per; vec2 p, dir;
    if (at < 2.0 * b.x) { p = vec2(at - b.x, b.y); dir = vec2(0.0, 1.0); } else if (at < 2.0 * b.x + 2.0 * b.y) { p = vec2(b.x, b.y - (at - 2.0 * b.x)); dir = vec2(1.0, 0.0); } else if (at < 4.0 * b.x + 2.0 * b.y) { p = vec2(b.x - (at - 2.0 * b.x - 2.0 * b.y), -b.y); dir = vec2(0.0, -1.0); } else { p = vec2(-b.x, (at - 4.0 * b.x - 2.0 * b.y) - b.y); dir = vec2(-1.0, 0.0); }
    dir = normalize(dir + (h.yz - 0.5) * 1.1 + normalize(p) * 0.4); float fly = more ? 1.0 : smoothstep(0.02 + 0.10 * h.w, 0.16 + 0.10 * h.w, t), grow = more ? 1.0 + 0.25 * wobble(t, 24.0, 7.0) * h.x : backOut((t - 0.14 - 0.10 * h.w) / 0.16, 2.5), away = 1.0 - smoothstep(1.5, 2.3, t);
    vec2 key_ = uKeyBox[18].xy + vec2((h.x - 0.5) * uKeyBox[18].z, 0.0), P = mix(key_, c + p, fly); vec2 heading = fly < 1.0 ? normalize(c + p - key_) : dir; float len = mix(0.10, 0.10 + 0.24 * h.x * h.x, sat(grow)) * U * max(grow, 0.25) * away, w = len * (0.20 + 0.10 * h.y);
    vP = corner(); vS = vec2(len, w); vC = vec4(mix(#7FE0FF, #A8FFE6, h.z), away); gl_Position = away < 0.01 || (t < 0.02 + 0.10 * h.w && !more) ? GONE : place(P + heading * (vP.y * 0.5 + 0.5) * len + vec2(heading.y, -heading.x) * vP.x * w);
}
//@frag
vec4 sprite() {
    // A six-sided needle: three faces to be seen, a point, light in one of them.
    float y = vP.y * 0.5 + 0.5, w = 1.0 - smoothstep(0.62, 1.0, y) * 0.999, d = (abs(vP.x) - w) * vS.y; float f = vP.x / max(w, 0.02), face = f < -0.35 ? 0.95 : f < 0.45 ? 0.55 : 0.28;
    vec3 c = vC.rgb * (0.20 + face) + vec3(1.0) * smoothstep(0.10, 0.0, abs(f + 0.35)) * 0.8; float a = fill(d) * vC.a * smoothstep(0.0, 0.25, y + 0.1); return vec4(c * (0.6 + 0.6 * y), 0.86) * a;
}
//@sprites splinters count=240 when=boom life=1.2
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float id = float(gl_InstanceID) + boomOf(slot) * 11.9, U = unitPx(), t = r.z; vec4 h = hash4(id); if (t > 1.1 || h.x > 0.3 + 0.7 * r.w) { gl_Position = GONE; return; }
    float a = (h.y - 0.5) * 2.7, v = (1.2 + 3.4 * h.z) * U; vec2 P = r.xy + vec2((h.w - 0.5) * 1.8 * uKeyBox[18].z, 0.0) + thrown(vec2(sin(a), cos(a)) * v, 1.6, 3.6 * U, t); float s = mix(3.0, 9.0, h.x * h.x) * uOut.z * (1.0 - smoothstep(0.8, 1.1, t));
    vP = corner(); vC = vec4(mix(#9FE8FF, #EFFFFF, h.z) * (0.7 + 0.7 * abs(sin(t * 14.0 + h.w * 20.0))), s); gl_Position = place(P + rot(h.w * 6.3 + t * (h.y - 0.5) * 18.0) * (vP * s * vec2(0.42, 1.25)));
}
//@frag
vec4 sprite() { float d = (abs(vP.x) + abs(vP.y) - 0.95) * vC.w * 0.5; return vec4(vC.rgb * (0.65 + 0.5 * step(0.0, vP.x)), 0.9) * fill(d); }
//@sprites snow count=60 layer=scene
VARY vec2 vP; flat VARY float vA;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 40.0); float z = 0.4 + h.z, y = fract(h.y - uT.z * (0.018 + 0.022 * h.z)); vec2 P = vec2(fract(h.x + 0.02 * sin(uT.z * 0.6 + h.w * 20.0) + uTilt.x * 0.02 * z) * uOut.x, y * uOut.y);
    vP = corner(); vA = 0.55 * z * smoothstep(0.0, 0.1, y); gl_Position = place(P + vP * (1.2 + 2.4 * h.z * h.z) * uOut.z);
}
//@frag
vec4 sprite() { float a = exp(-dot(vP, vP) * 3.0) * vA; return vec4(vec3(0.85, 0.95, 1.0) * a, a * 0.5); }
