// Beach. A number drawn in wet sand, pebbles for keys. = sends a wave up the beach; with AC one comes that takes the number along.
//@style name="Beach" tagline="Written in the sand" light=1 base=#E6CE9E accent=#1E9FB8 ink=#2B1A0C dim=#5E4527 halo=#E8FBEFD0 panel=#FAF0DA edge=#402B1A0C onaccent=#FFFFFF font=casual weight=700 tracking=0.02
//@type set=pen pen=0.205 track=0.105 change=melt seconds=0.28 leave=stay leaving=1.0 slam=0.8 tiny=#2B1A0C rim=#F6E6C2
//@pad shape=own radius=0.9 gap=9 margin=3 sink=3 wide=0.01 flat=-0.02 spring=34 damping=0.5 label=0.41 set=geo pen=0.180 hop=0.9 lit=0 shadow=0.52 blur=8 drop=7
//@post exposure=1.0 bloom=0.08 threshold=1.5 knee=0.4 radius=0.5 vignette=0.10 grain=0.006 shake=3 bend=0.012
//@sound key=C4 scale=penta room=none hall=water wet=0.06 wetbig=0.12 digits="block f=640 v=.9 | thump f=150 v=.35 | kalimba v=.35 d=.3" operator="block f=460 v=1 | kalimba n=0,2 every=.05 v=.4 d=.3" function="block f=820 v=.7 | drop size=.4 v=.5" back="brush d=.18 v=.8 | block f=700 v=.4" equals="surf d=1.5 peak=.30 v=1.2 | drop x=12 at=.32 every=.055 j=.03 size=.4 v=.5 w=.95 | kalimba n=0,2,4,5,7 at=.06 every=.07 v=.7 w=.6 | gull count=2 at=.55 v=.35 from=1" clear="surf d=1.7 peak=.28 v=1.3 | bubble x=12 at=.5 every=.07 j=.03 o=1 v=.35 w=.9 | glide n=4 by=.4 d=.6 v=.2" party="surf d=2.2 peak=.3 v=1 | gull count=5 v=.6 | kalimba n=0,2,4,5,7,9,10,12 every=.08 v=.8 w=.8 | horn n=0,4 at=.7 every=.2 v=.35 d=.7" no="block f=240 v=.9 | drop size=1 at=.09 v=.6"
//@touch digits="tick .6" operator="click .6" equals="swell .6, swell .5 @60, tick .4 @60, tick .3 @70" clear="swell .8, swell .6 @40, tick .3 @80"
//@common
const vec3 SAND = #EDD5A2;
/** Swell and ebb of a wave t seconds old: 0..1. */
float surge(float t, float slow) { return smoothstep(0.0, 0.42, t) * (1.0 - smoothstep(0.50, slow, t)); }
/** How far up the beach the water reaches, px: it breathes; = sends a wave to the foot of the panel, AC one over the number. */
float tide() {
    float U = unitPx(), h = uOut.y * 0.075 + 0.030 * U * sin(uT.z * 0.5), top = uPanel.y - uPanel.w, s = 0.0; for (int i = 0; i < 8; i++) s = max(s, surge(uRing[i].z, 2.4) * (0.70 + 0.34 * uRing[i].w));
    if (beside()) top = uOut.y * 0.42; h = mix(h, top + 0.06 * U, s); if (uClear.y > 0.01) h = mix(h, uWas.y + uWas.w + 0.34 * U, surge(uClear.x, 2.3)); return h;
}
/** The edge of the water is never straight. */
float ragged(float x) { float q = x / unitPx(), t = uT.z; return (0.050 * sin(q * 2.9 + t * 0.45) + 0.030 * sin(q * 6.7 - t * 0.6 + 1.0) + 0.012 * sin(q * 15.0 + t)) * unitPx(); }
/** A pebble, no two alike. */
float shapeOwn(vec2 p, vec2 b, float r, float seed) { vec2 q = abs(p) / b; float w = min(b.x, b.y), k = 2.5 + 0.9 * seed, l = pow(pow(q.x, k) + pow(q.y, k), 1.0 / k), a = atan(p.y * b.x / b.y, p.x) + seed * 6.28, z = min(1.8 * b.y / b.x, 1.0); return b.x > 2.0 * b.y ? sdRound(p, b * (0.985 + 0.012 * sin(a * 3.0)), w * 0.95) : (l - 1.0 + z * 0.030 * sin(a * 2.0) + z * 0.018 * sin(a * 3.0 + 1.0)) * w * mix(1.0, length(p) / max(l * w, 1.0), 0.35); }
//@bake sand format=rgba8 tile=160
// rgb the beach with its ripples, shells and a starfish; a how the sand is raised (for the water that runs over it).
vec3 shell(vec2 q, float r, vec3 c, out float d) { float a = atan(q.x, q.y + r * 0.75), l = length(vec2(q.x, q.y + r * 0.75)); d = max(l - r * 1.65, abs(a) - 0.95) * 0.7; d = max(l - r * (1.62 + 0.05 * cos(a * 17.0)), (abs(a) - 0.92) * l); return c * (0.72 + 0.30 * cos(a * 17.0) * smoothstep(0.2 * r, r, l)) * (0.75 + 0.35 * l / (r * 1.6)); }
void main() {
    vec2 g = ground(), P = ((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy, p = (P - g) / unitPx(); float U = unitPx(), w = fbm(p * 1.4, 5), e = 0.006;
    // Ripples the wind has drawn, grains, a few footprints of birds.
    #define RIP(q) (sin((q.y * 9.0 + 1.6 * fbm(q * vec2(1.1, 0.8), 4) * 3.0) * 3.0) * 0.5 + 0.5)
    float h = RIP(p), hx = RIP((p + vec2(e, 0.0))), hy = RIP((p + vec2(0.0, e))), l = dot(vec2(h - hx, h - hy) / e, vec2(-0.5, 0.86)) * 0.020, n = gnoise(P / uOut.z * 0.9) * 0.5 + gnoise(P / uOut.z * 0.35) * 0.5; vec3 c = SAND * (0.93 + 0.13 * w + 0.45 * clamp(l, -0.35, 0.35) + 0.070 * n); c = mix(c, c * vec3(0.90, 0.84, 0.76), smoothstep(0.72, 0.9, hash1(floor(P / uOut.z * 0.8))) * 0.6);
    for (int i = 0; i < 7; i++) { vec2 q = rot(0.5) * (p - vec2(-0.95 + 0.16 * float(i), 1.55 + 0.05 * float(i & 1))); float d = min(min(sdSeg(q, vec2(0.0), vec2(0.0, 0.050)), sdSeg(q, vec2(0.0), vec2(0.030, 0.036))), min(sdSeg(q, vec2(0.0), vec2(-0.030, 0.036)), sdSeg(q, vec2(0.0), vec2(0.0, -0.020)))) - 0.004; c *= 1.0 - 0.30 * fill(d * U); }
    float d, a = 0.5 + 0.35 * h; vec3 k; vec2 S = vec2(0.012, -0.018);
    vec2 q = rot(0.4) * (p - vec2(-0.74, 0.20)); float s = sdStar(q, 0.135, 5, 2.9) - 0.022, s2 = sdStar(rot(0.4) * (p - S - vec2(-0.74, 0.20)), 0.135, 5, 2.9) - 0.022; c *= 1.0 - 0.45 * smoothstep(0.02, -0.02, s2); vec2 v = cells(q * 42.0); k = mix(#D8562A, #F59A4A, smoothstep(0.0, -0.05, s)) * (0.80 + 0.35 * smoothstep(0.05, 0.3, v.x)); c = mix(c, k, fill(s * U));
    for (int i = 0; i < 5; i++) { vec4 r = hash4(float(i) + 12.0); vec2 at = i == 0 ? vec2(-0.40, 0.10) : i == 1 ? vec2(0.02, 1.88) : i == 2 ? vec2(-0.90, 1.80) : i == 3 ? vec2(0.20, 0.07) : vec2(-0.96, 0.62); vec2 u = rot(r.x * 5.0) * (p - at); float R = 0.036 + 0.020 * r.y; shell(rot(r.x * 5.0) * (p - at - S * 0.8), R, vec3(1.0), d); c *= 1.0 - 0.38 * smoothstep(0.012, -0.012, d); k = shell(u, R, r.z < 0.35 ? #FFF1E0 : r.z < 0.7 ? #F7B9A0 : #CDE0EA, d); c = mix(c, k, fill(d * U)); }
    o = vec4(sat(c), a);
}
//@frame
float high = tide();
//@main
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.004; float U = unitPx(), d = (P.y - high - ragged(P.x)) / U; vec2 p = P / U; float t = uT.z; vec3 c;
    vec4 n = texture(uFbm, p * vec2(0.42, 0.60) + vec2(t * 0.006, -t * 0.012)); float lace = n.a, b = behind(P, 0.20);
    if (d > 0.0) { c = texture(b_sand, uv).rgb; float wet = smoothstep(0.42, 0.0, d); c *= mix(vec3(1.0), vec3(0.66, 0.60, 0.54), wet); c += vec3(0.20, 0.24, 0.26) * wet * smoothstep(0.45, 0.70, n.r) * 0.7; c = mix(c, SAND * 1.06, 0.62 * b * (1.0 - wet)); }
    else {
        // Clear water: the sand is seen through it, crossed by the net of light, bluer the deeper.
        vec4 m = texture(uFbm, p * vec2(0.75, 1.0) - vec2(t * 0.010, t * 0.008)); vec2 off = (n.rg - 0.5) * 0.030; c = texture(b_sand, uv + off).rgb; float z = min(-d, 1.3), net = smoothstep(0.42, 0.80, n.b * 0.55 + m.b * 0.55); c = mix(c * vec3(0.72, 0.95, 0.93), mix(#7FDCD2, #1592AC, smoothstep(0.05, 1.0, z)), 0.30 + 0.60 * smoothstep(0.0, 0.7, z)); c += vec3(0.75, 0.95, 0.85) * net * 0.38 * exp(-z * 1.1); lace = max(lace, m.a * 0.95);
    }
    // Foam: a torn hem at the edge, thinning lace behind it.
    float hem = exp(-abs(d + 0.010) / 0.016), back_ = d < 0.0 ? exp(d / 0.16) : 0.0, f = smoothstep(0.52, 0.66, lace * 0.62 + hem * 0.95 + back_ * 0.36); c = mix(c * (1.0 - 0.22 * smoothstep(0.045, 0.0, d) * step(0.0, d)), vec3(0.985, 0.995, 1.0), f * 0.95); return c;
}
//@sprites crab count=1 fixed=1 layer=scene
// He crosses the beach sideways, stops, thinks, goes on.
VARY vec2 vQ; flat VARY float vW;
//@vert
void main() { float U = unitPx(), t = uT.z * 0.045, k = fract(t), x = abs(k * 2.0 - 1.0), go = smoothstep(0.0, 0.42, x) * 0.5 + smoothstep(0.58, 1.0, x) * 0.5, move = step(0.02, abs(x - 0.5) - 0.0) * step(abs(x - 0.5), 0.49); vec2 at = vec2(uPanel.x + (go * 2.0 - 1.0) * 0.80 * uPanel.z, ground().y + 0.33 * U + 0.03 * U * sin(go * 9.0)); if (behind(at, 0.12) > 0.04 || at.y < tide() + 0.05 * U) { gl_Position = GONE; return; } vQ = corner() * vec2(1.5, 1.15); vW = move; gl_Position = place(at + vQ * 0.068 * U); }
//@frag
vec4 sprite() {
    vec2 q = vec2(abs(vQ.x), vQ.y), s = vQ - vec2(0.12, -0.20); float px = 0.068 * unitPx(), w = sin(uT.x * 17.0) * vW, legs = 9.0; for (int i = 0; i < 3; i++) { float f = float(i), k = w * (i == 1 ? -1.0 : 1.0) * 0.07; legs = min(legs, min(sdSeg(q, vec2(0.45, -0.05 - 0.16 * f), vec2(0.85 + k, 0.02 - 0.24 * f)), sdSeg(q, vec2(0.85 + k, 0.02 - 0.24 * f), vec2(0.98 + k, -0.22 - 0.24 * f))) - 0.045); }
    float body = length(q * vec2(1.0, 1.35)) - 0.62, claw = max(length(q - vec2(0.88, 0.58)) - 0.24, -(length(q - vec2(0.92, 0.80)) - 0.13)), arm = sdSeg(q, vec2(0.52, 0.18), vec2(0.82, 0.42)) - 0.065, eye = length(q - vec2(0.20, 0.62)) - 0.095, stalk = sdSeg(q, vec2(0.17, 0.40), vec2(0.20, 0.60)) - 0.035, d = min(min(body, legs), min(min(claw, arm), min(eye, stalk))); float a = fill(d * px), sh = 0.34 * smoothstep(0.12, -0.12, length(s * vec2(0.8, 1.25)) - 0.72);
    vec3 c = #E2502E * (0.85 + 0.30 * smoothstep(-0.5, 0.5, vQ.y)); c = mix(c, #FFFFFF, fill(eye * px)); c = mix(c, #1A0E08, fill((length(q - vec2(0.21, 0.63)) - 0.045) * px)); c = mix(c, #8A2412, fill((abs(length(vec2(q.x, vQ.y + 0.02)) - 0.24) - 0.03) * px) * step(vQ.y, -0.10)); return vec4(c, 1.0) * a + vec4(vec3(0.20, 0.12, 0.05) * sh, sh) * (1.0 - a);
}
//@keys
const vec3 STONE[5] = vec3[5](#EFE8DA, #F0A878, #A9DCC8, #45B9D6, #F29280);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    // Polished by the sea: speckled, some with a vein, all of them a little wet on top.
    float dp = uOut.z, R = k.b.y * 0.75, s = 1.0 - sat(-k.d / R); vec2 q = k.p / k.b, e = q / max(length(q), 1e-3); vec3 C = STONE[k.kind]; float n = texture(uFbm, k.P / (120.0 * dp) + k.seed).r, sp = texture(uNoise, k.P / (256.0 * dp) * 0.55).r, up = dot(normalize(vec3(e * s * s * 1.5, 1.0)), normalize(vec3(-0.40, 0.78, 0.55)));
    if (k.kind == 0) C *= mix(vec3(1.0), k.seed < 0.35 ? vec3(0.84, 0.87, 0.92) : k.seed < 0.65 ? vec3(1.0, 0.92, 0.84) : vec3(1.02), 0.8); vec3 c = C * (0.86 + 0.24 * n) * mix(0.50, 1.10, smoothstep(-0.30, 0.80, up)); c *= 1.0 - 0.22 * step(0.86, sp) * (k.kind == 0 ? 1.0 : 0.35);
    float v = abs(q.y - 0.45 * q.x * (k.seed - 0.5) * 3.0 - 0.55 + 0.8 * k.seed + 0.10 * (n - 0.5)); if (k.kind == 0 && k.seed > 0.45) c = mix(c, vec3(0.99, 0.97, 0.93), 0.65 * smoothstep(0.045, 0.02, v)); if (k.kind > 1) c += C * 0.22 * smoothstep(0.3, 1.0, s) * smoothstep(0.4, -0.6, q.y);
    vec2 w = (q - vec2(-0.30, 0.52)) * rot(0.18) / vec2(0.40, 0.17); c += vec3(0.34) * smoothstep(1.0, 0.2, length(w)); c = mix(c, C * 1.04, 0.70 * smoothstep(0.0, 0.5, near(k.ink, k.cap))); c *= 1.0 + 0.16 * k.hot; return vec4(mix(c, #20120A, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.05 halo=0.24
/** What the wave has reached is gone. */
float dry(Digit k) { return k.gone < 0.0 ? 1.0 : smoothstep(-0.02, 0.05, (k.P.y - tide() - ragged(k.P.x)) / unitPx()) * step(k.gone, 0.55); }
vec4 halo(Digit k) {
    // The sand that was pushed out of the groove, lit from the upper left.
    float d = k.d / k.cap, a = smoothstep(0.115, 0.02, d) * dry(k); if (a <= 0.0) return vec4(0.0); float e = glyphAt(k.glyph, k.p / k.cap + vec2(0.022, -0.032)).x, l = clamp((e - d) * 14.0, -1.0, 1.0); vec3 c = SAND * (1.02 + 0.20 * l); return vec4(c * a, a) * 0.92;
}
vec4 digit(Digit k) {
    float a = fill(k.d) * dry(k); if (a <= 0.0) return vec4(0.0); vec2 g = vec2(dFdx(k.d), dFdy(k.d)); g /= max(length(g), 0.4); float s = 1.0 - sat(-k.d / (0.060 * k.cap)), l = dot(g, vec2(0.5, -0.86)), n = texture(uNoise, k.P / (256.0 * uOut.z) * 0.8).g;
    vec3 c = #331C0B * (0.75 + 0.5 * n); c = mix(c, l > 0.0 ? #7A5228 : #1A0C03, abs(l) * s * 0.75); c = mix(c, #1E6E80, 0.13 * k.fresh * k.fresh); return vec4(c, 1.0) * a;
}
//@sprites splash count=200 when=boom life=1.3
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.1, vec2(1.2, 5.0), 1.2, 5.0, 1.3, P, V, t, h, w)) { gl_Position = GONE; return; }
    float s = mix(1.8, 6.5, h.w * h.w) * uOut.z * min(t * 14.0, 1.0) * (1.0 - smoothstep(0.95, 1.3, t)); vP = corner() * 1.1; vC = vec3(s, h.z, 0.0); gl_Position = streak(P, V, vP, s, s * (1.0 + 0.20 * length(V) / unitPx()));
}
//@frag
vec4 sprite() { float l = length(vP); vec2 h = vP - vec2(-0.3, 0.4); vec3 c = mix(#CFF6F0, #4FC3CF, smoothstep(-0.2, 1.0, l - vP.y * 0.5)) + vec3(0.6) * exp(-dot(h, h) * 14.0); return vec4(c, 1.0) * (vC.y > 0.4 ? 0.88 : 1.0) * fill((l - 1.0) * vC.x); }
//@sprites toys count=120 when=party life=2.7
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } vP = corner() * 1.1; vC = vec4(h.w * 6.28 + t * (h.x - 0.5) * 9.0, floor(h.z * 2.6), h.y, (9.0 + 7.0 * h.w) * uOut.z * (1.0 - smoothstep(2.3, 2.7, uParty.x))); gl_Position = place(P + vP * vC.w); }
//@frag
vec4 sprite() {
    vec2 q = rot(-vC.x) * vP; float d; vec3 c; if (vC.y < 0.5) { d = length(q) - 0.95; float a = floor(fract(atan(q.y, q.x) / TAU + 0.5) * 6.0); c = mod(a, 2.0) < 0.5 ? #FFFFFF : a < 1.5 ? #E8412E : a < 3.5 ? #FFC928 : #2A8FE0; c = mix(c, #FFFFFF, step(length(q), 0.18)); c *= 0.80 + 0.28 * vP.y + 0.10; } else if (vC.y < 1.5) { d = sdStar(q, 0.95, 5, 2.9); c = mix(#D8562A, #F7A04E, smoothstep(0.0, -0.4, d)); } else { float a = atan(q.x, q.y + 0.6), l = length(vec2(q.x, q.y + 0.6)); d = max(l - 1.42, (abs(a) - 0.75) * l); c = mix(#F7B9A0, #FFF1E0, vC.z) * (0.80 + 0.22 * cos(a * 17.0)); }
    return vec4(c, 1.0) * fill(d * vC.w);
}
