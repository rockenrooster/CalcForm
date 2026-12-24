// Slime. A leak in the laboratory at night. The keys are domes of goo, and = goes SPLAT behind the number and slides down the wall.
//@style name="Slime" tagline="Squish! The lab has a leak" base=#0B1A1C accent=#A6FF2E ink=#F4FFE6 dim=#C4DFB4 halo=#F0041009 panel=#10292A edge=#50A6FF4A onaccent=#0B2406 font=casual weight=700 tracking=0.02
//@type set=geo pen=0.235 track=0.085 change=melt seconds=0.30 leave=stay leaving=0.95 slam=1.2 tiny=#D9FF8A rim=#06140A
//@pad shape=blob radius=0.95 gap=8 margin=3 sink=2 wide=0.075 flat=-0.15 spring=20 damping=0.17 label=0.40 pen=0.20 hop=1.2 lit=0.2 shadow=0.50 blur=9 drop=6
//@post exposure=1.0 bloom=0.26 threshold=1.2 knee=0.4 radius=0.6 vignette=0.22 grain=0.008 shake=5 bend=0.024 wave=#B6FF5A light=0.22 width=0.16
//@sound key=A2 scale=dorian room=tile hall=cave wet=0.12 wetbig=0.20 digits="squelch f=520 v=.8 | liquid v=.35 d=.2" operator="squelch f=330 v=.9 | bubble at=.05 v=.5" function="squelch f=760 v=.6 | bubble o=1 v=.4" back="pop f=300 v=.7 | squelch f=900 at=.02 v=.4" equals="whoosh f=300 to=1500 d=.16 peak=.9 v=.5 follow=0 | squelch f=150 at=.11 v=1.1 | punch f=95 at=.11 v=.9 | squelch f=420 x=5 at=.2 every=.09 j=.03 v=.5 fade=.4 w=.8 | bubble x=7 at=.28 every=.09 j=.03 o=-1 v=.4 w=.8 from=2 | boing n=0 o=-1 at=.12 v=.3 from=4" clear="squelch f=130 v=1 | bubble x=9 at=.12 every=.07 o=-1 j=.03 v=.6 w=.8 | squelch f=260 at=.42 v=.8 | drop x=5 at=.6 every=.11 j=.04 v=.5 w=.7" party="squelch f=220 x=6 every=.12 v=.8 w=.8 | boing n=0,2,4,7 every=.12 o=-1 v=.5 | bubble x=20 every=.06 at=.3 j=.03 v=.4 w=.9" no="squelch f=110 v=.8 | boing n=0 o=-2 at=.05 v=.4"
//@touch digits="tick .5, tick .25 @30" operator="click .5, tick .3 @35" equals="swell .4, thud .9 @0, tick .4 @70, tick .3 @70" clear="swell .6, tick .5 @20, tick .4 @90, tick .3 @90"
//@common
const vec3 GOO = #7BE21E;
const vec3 DARK = #06140A;
/** Wet and round: colour c, slope n (0 flat .. 1 steep, which way it falls), thickness h 0..1. */
vec3 wet(vec3 c, vec2 n, float h) {
    vec3 N = normalize(vec3(n * 1.5, 1.0)); float up = dot(N, normalize(vec3(-0.35, 0.80, 0.50))), s = pow(sat(dot(N, normalize(vec3(-0.30 + uTilt.x * 0.4, 0.62 + uTilt.y * 0.3, 0.80)))), 38.0);
    return c * mix(0.34, 1.12, smoothstep(-0.55, 0.75, up)) * mix(0.72, 1.0, h) + c * c * 0.35 * smoothstep(0.2, -0.8, n.y) + vec3(0.95, 1.0, 0.85) * s * 0.95;
}
/** The upper edge of the slime that swallows the number, px. */
float tide(float x) {
    float U = unitPx(), t = uClear.x, up = smoothstep(0.02, 0.36, t), down = smoothstep(0.50, 1.05, t), q = x / U, n = 0.5 * sin(q * 4.3 + t * 3.0) + 0.3 * sin(q * 9.1 - t * 2.0 + 1.0), m = 0.5 + 0.5 * sin(q * 14.0 + 2.0) * sin(q * 5.3);
    return uWas.y - uWas.w - 0.12 * U + (2.0 * uWas.w + 0.30 * U) * (up - down * (0.75 + 0.6 * m)) + n * 0.11 * U * up;
}
//@bake lab format=srgb tile=192
// Tiles in the dark, a shelf of glass on the wall, something glowing in it. Under the keys a steel bench.
float flask(vec2 q, int kind) { return kind == 0 ? min(length(q - vec2(0.0, 0.085)) - 0.085, sdRound(q - vec2(0.0, 0.20), vec2(0.024, 0.075), 0.006)) : kind == 1 ? max(sdRound(q - vec2(0.0, 0.11), vec2(0.105, 0.105), 0.012), abs(q.x) - 0.105 + 0.36 * max(q.y - 0.03, 0.0) - step(0.17, q.y) * 0.02) : sdRound(q - vec2(0.0, 0.12), vec2(0.036, 0.118), 0.034); }
void main() {
    vec2 P = ((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy, g = ground(), p = (P - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U, n = fbm(p * 2.0, 5);
    // Tiles, a few cracked, all of them grimy towards the corners.
    float s = 0.205; vec2 q = p / s, i = floor(q), f = (fract(q) - 0.5) * s; float e = sdRound(f, vec2(s * 0.472), 0.010), h = hash1(i); vec2 k = sdRoundG(f, vec2(s * 0.472), 0.010).yz * smoothstep(-0.020, 0.0, e);
    vec3 c = #1B4A4E * (0.74 + 0.30 * h) * (1.0 + 0.55 * dot(k, vec2(-0.45, 0.85))); c = mix(c, #071517, fill(-e * U)); c *= 0.80 + 0.55 * n; if (h > 0.93) c *= 1.0 - 0.6 * smoothstep(0.004, 0.0, abs(gnoise(f * 16.0 + h * 40.0)) * 0.05);
    // Lamp light from above, dark to the sides.
    c *= 0.42 + 0.85 * exp(-dot(vec2(p.x * 0.75, p.y - H * 0.95), vec2(p.x * 0.75, p.y - H * 0.95)) * 0.9);
    // The shelf and what stands on it.
    float y0 = H * 0.80; for (int j = 0; j < 7; j++) {
        vec4 r = hash4(float(j) + 3.0); vec2 b = p - vec2(-0.90 + 0.30 * float(j) + 0.05 * (r.x - 0.5), y0); float z = 0.80 + 0.35 * r.y; int t = j % 3; float d = flask(b / z, t) * z, a = fill(d * U); vec3 L = j % 4 == 0 ? #A6FF2E : j % 4 == 1 ? #FF4FC0 : j % 4 == 2 ? #37D6FF : #FFB02E;
        float level = (0.10 + 0.07 * r.z) * z; c += L * 0.10 * exp(-max(length(b - vec2(0.0, 0.08)) - 0.05, 0.0) * 9.0); if (a > 0.0) { vec3 v = b.y < level ? L * (0.34 + 0.35 * b.y / level) : c * 1.25 + 0.02; v += vec3(0.7) * smoothstep(0.012, 0.0, abs(d + 0.012)) * 0.35 + vec3(0.8) * smoothstep(0.014, 0.0, abs(b.x + 0.045 * z)) * step(d, -0.022) * 0.4; c = mix(c, v, a); }
    }
    float w = sdBox(p - vec2(0.0, y0 - 0.022), vec2(4.0, 0.022)); c = mix(c, #5A3A22 * (0.7 + 0.5 * fbm(p * vec2(3.0, 40.0), 3) + 0.4 * step(y0 - 0.008, p.y)), fill(w * U)); if (p.y < y0 - 0.044) c *= 0.55 + 0.45 * smoothstep(0.0, 0.16, y0 - 0.044 - p.y);
    // The bench: brushed steel, its edge striped black and yellow.
    if (p.y < 0.0) { c = mix(#26363A, #0F181B, sat(-p.y * 0.42)) * (0.85 + 0.25 * fbm(p * vec2(3.0, 90.0), 3) + 0.25 * n); if (p.y > -0.045) c = mix(#0A0A08, #C79A12, step(0.5, fract((p.x + p.y) * 7.0))) * (0.75 + 0.5 * n); }
    if (inPad(P) > 0.5 && beside()) c = #162225 * (0.85 + 0.25 * n);
    o = vec4(sat(c), 1.0);
}
//@bake splats size=512x512 format=rgba8 mips=1
// Four splats, two by two: arms with round ends around a middle. r distance, gb which way it falls.
float splat(vec2 p, float seed) {
    float a = atan(p.y, p.x), n = 13.0, k = a / TAU * n, i = floor(k + 0.5), d = length(p) - 0.94;
    for (float j = -2.0; j <= 2.0; j++) { vec4 h = hash4(mod(i + j + n, n) + seed * 17.0); float b = (i + j + (h.x - 0.5) * 0.6) / n * TAU, m = 0.90 + 0.46 * h.y * h.y, r = 0.060 + 0.060 * h.z; vec2 u = vec2(cos(b), sin(b)), e = u * m; e.y -= 0.12 * h.w * step(u.y, 0.35); d = smin(d, min(sdSeg(p, u * 0.6, e) - r * 0.60, length(p - e) - r), 0.16); }
    return d;
}
void main() {
    vec2 u = bakeUv() * 2.0, i = floor(u), p = (fract(u) * 2.0 - 1.0) * 1.62; float s = i.x + 2.0 * i.y + 1.0, e = 0.01, d = splat(p, s);
    o = vec4(sat(0.5 + d), clamp(vec2(splat(p + vec2(e, 0.0), s) - d, splat(p + vec2(0.0, e), s) - d) / e, -1.0, 1.0) * 0.5 + 0.5, 1.0);
}
//@main
vec3 world(vec2 P) { return texture(b_lab, (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.006).rgb * (1.0 - 0.80 * behind(P, 0.32)); }
//@sprites curtain count=1 fixed=1 layer=scene
// It comes through the ceiling: a sheet of slime with long drops that never quite fall.
VARY vec2 vP;
//@vert
void main() { vec2 c = corner(); float U = unitPx(), top = uPanel.y + uPanel.w; vP = vec2(c.x * uPanel.z / U, c.y > 0.0 ? 0.0 : -0.62); gl_Position = place(vec2(uPanel.x, top) + vP * U); }
//@frag
float sheet(vec2 p) {
    float t = uT.z, d = -(p.y + 0.085 + 0.050 * sin(p.x * 3.1 + 0.6) + 0.025 * sin(p.x * 7.3 + t * 0.15));
    float w = p.x / 0.235, i = floor(w + 0.5);
    for (float j = -1.0; j <= 1.0; j++) { vec4 h = hash4(i + j + 40.0); float x = p.x - (i + j + (h.x - 0.5) * 0.5) * 0.235, len = (0.07 + 0.30 * h.y * h.y) * (1.0 + 0.22 * sin(t * (0.25 + 0.3 * h.z) + h.w * 9.0) + 0.5 * uBoom.z * wobble(uBoom.x, 9.0, 3.0) * h.z), r = 0.017 + 0.016 * h.z; vec2 b = vec2(x, p.y + 0.09 + len); d = smin(d, min(max(abs(x) - r * 0.62, -b.y), length(b) - r * 1.25), 0.055); }
    return d;
}
vec4 sprite() {
    float U = unitPx(), d = sheet(vP), a = fill(d * U); if (a <= 0.0) return vec4(0.0);
    float e = 0.004; vec2 n = vec2(sheet(vP + vec2(e, 0.0)) - d, sheet(vP + vec2(0.0, e)) - d) / e; float s = smoothstep(-0.045, 0.0, d); return vec4(wet(GOO * 0.92, n * s, sat(-d / 0.05)), 1.0) * a;
}
//@move
void keyMove(int i, inout vec2 at, inout vec2 grow) { float w = 0.0; for (int k = 0; k < 4; k++) { vec4 r = uWave[k]; float t = r.z - length(uKeyBox[i].xy - r.xy) / (2.6 * unitPx()); if (r.z < 1.0 && t > 0.0) w += sin(t * 15.0) * exp(-t * 3.0) * r.w; } grow += vec2(w, -w) * 0.10 * uT.w; }
//@keys
const vec3 BODY[5] = vec3[5](#7BE21E, #FFB81F, #2FCFC0, #FF62C6, #FF6A3A);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    float dp = uOut.z, R = k.b.y * 0.62, s = 1.0 - sat(-k.d / R); vec2 e = sdRoundG(k.p, k.b, k.r).yz; vec3 C = BODY[k.kind];
    // A dome of goo with bubbles in it.
    vec3 c = wet(C, e * s * s, 1.0 - s); vec2 g = k.P / (19.0 * dp), i = floor(g); vec4 h = hash4(dot(i, vec2(1.0, 57.0)) + 3.0); float r = 0.10 + 0.20 * h.z, l = length(fract(g) - 0.3 - 0.4 * h.xy) / r; c += (C * 0.30 * smoothstep(1.0, 0.8, l) * smoothstep(0.4, 1.0, l) - C * 0.10 * smoothstep(1.0, 0.6, l)) * step(h.w, 0.26);
    c *= mix(0.40, 1.0, smoothstep(0.0, 4.0 * dp, -k.d)) * (1.0 + 0.35 * k.hot);
    // The window it mirrors.
    vec2 w = (k.p - vec2(-k.b.x * 0.30 + uTilt.x * 4.0 * dp, k.b.y * 0.62)) / vec2(k.b.x * 0.42, k.b.y * 0.13); c += vec3(0.9, 1.0, 0.85) * 0.75 * smoothstep(1.0, 0.45, length(w));
    c = mix(c, C * 1.12 + 0.10, smoothstep(0.02, 0.5, near(k.ink, k.cap)) * 0.75); return vec4(mix(c, DARK, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.12 halo=0.28
vec4 halo(Digit k) { float a = near(k.d, 1.05 * k.cap) * 0.86; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 3.0); return vec4(#020A06 * a, a); }
vec4 digit(Digit k) {
    float w = max(0.085 * k.cap, 1.5), a = fill(k.d - w); if (a <= 0.0) return vec4(0.0);
    if (k.gone >= 0.0) a *= smoothstep(-6.0, 6.0, (k.P.y - tide(k.P.x)) / uOut.z) * step(k.gone, 0.5);
    vec2 g = vec2(dFdx(k.d), dFdy(k.d)); g /= max(length(g), 0.4); float s = 1.0 - sat(-k.d / (0.115 * k.cap)); vec3 c = wet(#C6FF4E * 1.08, g * s * 0.85, 1.0); c = max(c, #A8E83A * 0.85); c = mix(c, #F4FFD8 * 1.2, 0.55 * k.fresh * k.fresh);
    return vec4(mix(DARK, c, fill(k.d)), 1.0) * a;
}
//@sprites splat count=8 fixed=1 when=boom life=1.35 layer=scene
// SPLAT: thrown against the wall behind the number; then its own weight pulls it down.
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec4 vS;
//@vert
void main() {
    int slot = gl_InstanceID; vec4 r = uRing[slot]; float n = boomOf(slot), t = r.z - 0.05, U = unitPx(), next = n < uBoomB.z - 0.5 ? uRing[(slot + 1) & 7].z : 0.0; vec4 h = hash4(n * 5.3 + 2.0);
    if (t < 0.0 || t > 1.3 || next > 0.14) { gl_Position = GONE; return; }
    vec2 b = max(uFig.zw + vec2(0.17, 0.20) * U, vec2(0.50, 0.42) * U); float s = backOut(t / 0.13, 2.4) * (1.0 - smoothstep(0.02, 0.14, next)), slide = max(t - 0.35, 0.0); vP = corner() * 1.55; vP.y -= vP.y < 0.0 ? 0.6 * slide : 0.0;
    vC = vec4(n * 1.37, smoothstep(0.75, 1.3, t), slide, s); vS = vec4(b, h.xy); gl_Position = s < 0.02 ? GONE : place(uFig.xy + vP * b * s - vec2(0.0, 0.40 * slide * slide * U));
}
//@frag
vec4 sprite() {
    // Below the middle it stretches as it runs down.
    vec2 p = vec2(vP.x, vP.y / (vP.y < 0.0 ? 1.0 + 0.55 * vC.z : 1.0)); if (max(abs(p.x), abs(p.y)) > 1.6) discard;
    float v = floor(mod(vC.x * 3.0, 4.0)); vec4 t = texture(b_splats, (p / 3.24 + 0.5 + vec2(mod(v, 2.0), floor(v * 0.5))) * 0.5); float d = t.r - 0.5, a = fill(d * min(vS.x, vS.y) * vC.w); if (a <= 0.0) discard;
    vec3 c = wet(#B026D8 * 0.62, (t.gb * 2.0 - 1.0) * smoothstep(-0.20, 0.0, d), sat(-d / 0.2)); return vec4(c, 1.0) * a * (1.0 - vC.y);
}
//@sprites drops count=160 when=boom life=1.2
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.15, vec2(1.6, 5.2), 1.2, 5.4, 1.2, P, V, t, h, w)) { gl_Position = GONE; return; }
    float s = mix(3.0, 10.0, h.w * h.w) * uOut.z * min(t * 14.0, 1.0) * (1.0 - smoothstep(0.95, 1.2, t)), l = 1.0 + length(V) / unitPx() * 0.16; vP = corner() * 1.15; vC = vec4(h.w * 7.0 - floor(h.w * 7.0) < 0.5 ? #B026D8 : GOO, s); gl_Position = streak(P, V, vP, s, s * l);
}
//@frag
vec4 sprite() { float l = length(vP), d = (l - 0.95) * vC.w; return vec4(wet(vC.rgb, vP * l * l, 1.0 - l), 1.0) * fill(d); }
//@sprites swallow count=1 fixed=1 when=clear life=1.15
VARY vec2 vP;
//@vert
void main() { float U = unitPx(); vec2 c = corner(); vP = uWas.xy + c * (uWas.zw + vec2(0.45, 0.75) * U); if (uClear.y < 0.01) { gl_Position = GONE; return; } gl_Position = place(vP); }
//@frag
vec4 sprite() {
    float U = unitPx(), y = tide(vP.x) - vP.y, side = uWas.z + (0.17 + 0.05 * sin(vP.y / U * 9.0 + uClear.x * 5.0)) * U - abs(vP.x - uWas.x), foot = vP.y - (uWas.y - uWas.w - (0.14 + 0.45 * smoothstep(0.45, 1.1, uClear.x) + 0.10 * sin(vP.x / U * 11.0) * sin(vP.x / U * 4.0 + 1.0)) * U), d = -smin(smin(y, side, 0.12 * U), foot, 0.12 * U), a = fill(d); if (a <= 0.0) return vec4(0.0);
    vec2 g = vec2(dFdx(d), dFdy(d)); g /= max(length(g), 0.3); float s = smoothstep(-0.17 * U, 0.0, d); vec3 c = wet(GOO, g * s, sat(-d / (0.17 * U)));
    // Bubbles, large and small, rise in it.
    vec2 b = vec2(vP.x, vP.y - uClear.x * 0.35 * U) / (0.115 * U), i = floor(b); vec4 h = hash4(dot(i, vec2(1.0, 41.0)) + 5.0); float r = 0.14 + 0.26 * h.z, l = length(fract(b) - 0.32 - 0.36 * h.xy) / r; c += (GOO * 0.55 * smoothstep(0.55, 0.95, l) * smoothstep(1.08, 0.95, l) - GOO * 0.16 * smoothstep(1.0, 0.7, l)) * step(h.w, 0.42) * sat(-d / (0.06 * U));
    return vec4(c, 1.0) * a * (1.0 - smoothstep(0.90, 1.12, uClear.x));
}
