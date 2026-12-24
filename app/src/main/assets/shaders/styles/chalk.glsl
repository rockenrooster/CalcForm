// Chalk. The blackboard after school: everything drawn by hand, and the doodles wake up when = is pressed. AC takes the sponge.
//@style name="Chalk" tagline="The blackboard after school" base=#16241F accent=#FFE07A ink=#F7F6EE dim=#C9D3C6 halo=#D9101A16 panel=#1C2E28 edge=#50F7F6EE onaccent=#16241F font=casual weight=400 tracking=0.02
//@type set=pen pen=0.150 stroke=1 track=0.11 change=write seconds=0.26 leave=stay leaving=0.75 slam=0.35 tiny=#F7F6EE rim=#101A16
//@pad shape=own radius=0.42 gap=10 margin=4 sink=1 wide=0 flat=0 spring=40 damping=0.9 label=0.44 set=pen pen=0.125 hop=0.5 lit=0 shadow=0
//@post exposure=1.0 bloom=0.04 threshold=1.6 knee=0.4 radius=0.4 vignette=0.20 grain=0.008 shake=3 bend=0.010
//@sound key=C4 scale=penta room=small hall=studio wet=0.07 wetbig=0.13 digits="chalk v=1 d=.8 | block f=1150 v=.35" operator="chalk v=1 d=1.2 | chalk at=.09 v=.7 d=.6" function="chalk v=.8 d=.6 | block f=1500 v=.3" back="brush d=.16 v=.8" equals="chalk v=1 d=2.6 | chalk at=.17 v=1 d=2.4 | kalimba n=0,2,4,7 at=.10 every=.07 v=.7 w=.6 | block f=900 at=.34 v=.8 | whistle n=9 at=.3 v=.25 from=3" clear="brush d=.32 v=1.1 | brush at=.26 d=.34 v=1 | squeak n=7 o=1 at=.30 v=.12 | block f=300 at=.62 v=.5" party="kalimba n=0,2,4,5,7,9,10,12 every=.075 v=.8 w=.8 | chalk x=14 every=.08 j=.02 v=.8 w=.9 | bell n=7 o=1 at=.7 v=.4 d=1" no="chalk v=.9 d=1 | chalk at=.13 v=.9 d=1"
//@touch digits="tick .5, tick .2 @20" operator="tick .6, tick .3 @40" equals="spin .3, tick .5 @110, spin .3 @40, click .8 @120" clear="swell .5, swell .5 @180, tick .4 @100"
//@common
const vec3 WHITE = #F7F6EE;
/** How well chalk holds at a place: the grain of the board shows through. */
float grain(vec2 P) { float a = texture(uNoise, P / (256.0 * uOut.z) * 1.45).r, b = texture(uFbm, P / (120.0 * uOut.z)).g; return smoothstep(0.10, 0.62, a * 0.75 + b * 0.55); }
/** A line of chalk w px wide, d px from its middle. */
float chalk(float d, float w, vec2 P) { return sat(1.0 - smoothstep(0.30 * w, 0.62 * w, abs(d))) * mix(0.35, 1.0, grain(P)); }
vec2 shaky(vec2 p, float s) { return p + (vec2(texture(uFbm, p / (210.0 * uOut.z) + s).r, texture(uFbm, p / (210.0 * uOut.z) + s + 0.5).g) - 0.5) * 7.0 * uOut.z; }
float shapeOwn(vec2 p, vec2 b, float r, float seed) { return sdRound(shaky(p, seed * 7.0), b - 2.0 * uOut.z, r); }
//@bake doodles format=rgba8 tile=160
// r white chalk, g yellow, b pink and blue (above and below a half), a the smears of older lessons.
float ln(vec2 p, vec2 a, vec2 b) { return sdSeg(p, a, b); }
float ring_(vec2 p, vec2 c, float r) { return abs(length(p - c) - r); }
float arc(vec2 p, vec2 c, float r, float a0, float a1) { vec2 q = p - c; float a = atan(q.y, q.x); float m = 0.5 * (a0 + a1), h = 0.5 * (a1 - a0), d = abs(mod(a - m + PI, TAU) - PI); return d < h ? abs(length(q) - r) : min(length(q - r * vec2(cos(a0), sin(a0))), length(q - r * vec2(cos(a1), sin(a1)))); }
void main() {
    vec2 P = ((bakeUv() - 0.5) / 0.97 + 0.5) * uOut.xy, g = ground(), p = (P - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U; p += (vec2(gnoise(p * 9.0), gnoise(p * 9.0 + 5.0))) * 0.0035; vec4 d = vec4(9.0); float y0 = H * 0.86, y1 = 0.17;
    // A rocket, upper left.
    vec2 q = rot(0.45) * (p - vec2(-0.76, y0 - 0.10)); vec2 m = vec2(abs(q.x), q.y); d.r = min(d.r, min(arc(m, vec2(-0.115, 0.0), 0.165, -0.05, 0.80), min(ln(q, vec2(-0.05, -0.035), vec2(0.05, -0.035)), ring_(q, vec2(0.0, 0.040), 0.020)))); d.r = min(d.r, min(ln(m, vec2(0.050, 0.0), vec2(0.090, -0.050)), ln(m, vec2(0.090, -0.050), vec2(0.045, -0.035)))); d.g = min(d.g, min(ln(m, vec2(0.0, -0.055), vec2(0.0, -0.115)), ln(m, vec2(0.024, -0.055), vec2(0.030, -0.090))));
    // Planet and stars.
    q = p - vec2(-0.32, y0 + 0.02); d.b = min(d.b, ring_(q, vec2(0.0), 0.055)); { vec2 e = rot(-0.35) * q; e.y *= 3.4; d.b = min(d.b, max(abs(length(e) - 0.098) * 0.45, -(length(q) - 0.055) * step(0.0, e.y))); }
    for (int i = 0; i < 6; i++) { vec4 h = hash4(float(i) + 4.0); vec2 c = vec2(-0.95 + 1.0 * h.x, y0 - 0.24 + 0.40 * h.y); float s = abs(sdStar(p - c, 0.018 + 0.016 * h.z, 5, 2.6)); if (i > 3) c = vec2(0.55 + 0.4 * h.x, 0.1); d.g = min(d.g, i > 3 ? 9.0 : s); }
    // A cat, a flower, a cloud with rain, along the foot of the board.
    q = p - vec2(-0.76, y1); d.r = min(d.r, min(ring_(q, vec2(0.0), 0.070), min(ln(vec2(abs(q.x), q.y), vec2(0.062, 0.035), vec2(0.060, 0.098)), ln(vec2(abs(q.x), q.y), vec2(0.060, 0.098), vec2(0.022, 0.068))))); d.r = min(d.r, min(length(vec2(abs(q.x) - 0.026, q.y - 0.012)) - 0.003, arc(vec2(abs(q.x), q.y), vec2(0.014, -0.018), 0.014, -PI, 0.0))); d.r = min(d.r, min(ln(vec2(abs(q.x), q.y), vec2(0.045, -0.010), vec2(0.105, 0.0)), ln(vec2(abs(q.x), q.y), vec2(0.045, -0.020), vec2(0.103, -0.032))));
    q = p - vec2(-0.46, y1 - 0.01); { float a = atan(q.y, q.x), l = length(q); d.b = min(d.b, abs(l - 0.048 - 0.016 * cos(a * 6.0))); d.g = min(d.g, ring_(q, vec2(0.0), 0.017)); d.r = min(d.r, min(ln(q, vec2(0.0, -0.066), vec2(0.004, -0.150)), arc(q, vec2(0.034, -0.120), 0.030, 1.6, 3.6))); }
    // Sums that came out right.
    q = p - vec2(-0.80, H * 0.60); d.r = min(d.r, min(ln(q, vec2(-0.06, 0.05), vec2(-0.06, -0.04)), min(min(ln(q, vec2(-0.025, 0.0), vec2(0.025, 0.0)), ln(q, vec2(0.0, 0.025), vec2(0.0, -0.025))), min(ln(q, vec2(0.06, 0.05), vec2(0.06, -0.04)), min(ln(q, vec2(0.105, 0.012), vec2(0.155, 0.012)), ln(q, vec2(0.105, -0.012), vec2(0.155, -0.012))))))); d.r = min(d.r, min(arc(q, vec2(0.215, 0.022), 0.027, -0.6, 3.0), min(ln(q, vec2(0.238, 0.008), vec2(0.188, -0.040)), ln(q, vec2(0.188, -0.040), vec2(0.245, -0.040)))));
    vec4 k = vec4(chalk(d.r * U, 3.4 * uOut.z, P), chalk(d.g * U, 3.4 * uOut.z, P), chalk(d.b * U, 3.4 * uOut.z, P), 0.0); float a = fbm(p * vec2(1.2, 3.2) + 3.0, 5), b = fbm(rot(0.5) * p * vec2(1.0, 5.0) + 9.0, 5); k.a = sat(0.32 + 0.75 * a + 0.45 * b); if (inPad(P) > 0.5) k.rgb = vec3(0.0); o = k;
}
//@main
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.97 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.003; float t = uBoom.x, e = exp(-t * 1.9) * step(t, 2.4) * uBoom.z * uT.w;
    // The doodles hop and sway, each patch of the board by itself.
    float x = P.x / unitPx(); vec2 w = vec2(sin(t * 13.0 + floor(x * 3.4) * 2.0) * 0.010, abs(sin(t * 9.0 + floor(x * 3.4) * 1.3)) * 0.011) * e; vec4 s = texture(b_doodles, uv - w);
    float far = 1.0 - 0.96 * behind(P, 0.10); vec3 b = mix(#14231E, #2A3F37, s.a) * (0.93 + 0.12 * texture(uNoise, P / (256.0 * uOut.z)).g);
    b = mix(b, WHITE * 0.86, s.r * 0.80 * far); b = mix(b, #FFE07A, s.g * 0.85 * far); b = mix(b, x < -0.40 ? #FF9FB4 : #9FD6FF, s.b * 0.85 * far); return b;
}
//@keys
const vec3 STICK[5] = vec3[5](#F7F6EE, #FFE07A, #A6DAFF, #FF9FB4, #FFB27A);
vec4 key(Key k) {
    float dp = uOut.z; if (k.d > 4.0 * dp) return vec4(0.0);
    vec3 C = STICK[k.kind]; float g = grain(k.P + k.seed * 300.0), line_ = max(chalk(k.d + 1.2 * dp, 3.2 * dp, k.P), 0.55 * chalk(sdRound(shaky(k.p + vec2(1.0, -1.6) * dp, k.seed * 7.0 + 0.3), k.b - 2.0 * dp, k.r) + 1.4 * dp, 2.0 * dp, k.P + 50.0));
    // Pressed, somebody shades it in.
    float hatch = smoothstep(0.62, 0.30, abs(fract((k.P.x + k.P.y * 0.9) / (7.0 * dp)) - 0.5) * 2.0) * mix(0.25, 1.0, g) * fill(k.d + 3.0 * dp), on = (k.kind == 3 ? 0.10 : 0.03) + 0.55 * k.hot + 0.25 * max(k.down, 0.0), clr = 1.0 - smoothstep(0.0, 0.4, near(k.ink, k.cap)); if (k.kind == 3) on += 0.4 * uBoomB.w;
    float a = max(line_ * 0.92, hatch * on * mix(0.25, 1.0, clr)), body = 0.50 * fill(k.d); vec4 o = vec4(#101C18 * body, body) * (1.0 - a) + vec4(C, 1.0) * a; float i = fill(k.ink) * mix(0.82, 1.0, g); return o * (1.0 - i) + vec4(mix(C, vec3(1.0), 0.30), 1.0) * i;
}
//@digits reach=0.06 halo=0.24
/** The sponge, px: it starts left of the number and has passed it after half a second. */
float sponge() { return uWas.x - uWas.z + (smoothstep(0.02, 0.60, uClear.x) * (2.0 * uWas.z + 0.55 * unitPx()) - 0.30 * unitPx()); }
vec4 halo(Digit k) { float a = near(k.d, 0.90 * k.cap) * 0.55; if (k.gone >= 0.0) a = 0.0; return vec4(#0E1814 * a, a); }
vec4 digit(Digit k) {
    float g = grain(k.P), a = sat(0.5 - (k.d + (1.0 - g) * 0.030 * k.cap) / uPx) * mix(0.80, 1.0, g); if (k.gone >= 0.0) a *= smoothstep(-4.0, 10.0, (k.P.x - sponge()) / uOut.z);
    // The end of the stick turns while it writes: one edge is denser than the other.
    vec3 c = WHITE * (1.02 - 0.10 * smoothstep(0.2, 1.0, abs(k.v)) * (1.0 - g)); c = mix(c, #FFF0B0, 0.5 * k.fresh * k.fresh); return vec4(c, 1.0) * a;
}
//@sprites lines count=16 fixed=1 when=boom life=2.4
// Underlined, twice.
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7, two = gl_InstanceID >> 3; vec4 r = uRing[slot]; float n = boomOf(slot), t = r.z, U = unitPx(), y = uFig.y - uFig.w - (0.045 + 0.050 * float(two)) * U; if (t > 2.3 || n < uBoomB.z - 0.5) { gl_Position = GONE; return; }
    vP = vec2(corner()); vC = vec4(sat((t - 0.05 - 0.17 * float(two)) / 0.15), 1.0 - smoothstep(1.5, 2.3, t), uFig.z + 0.05 * U, n + float(two) * 0.5); gl_Position = place(vec2(uFig.x, y) + vP * vec2(vC.z, 0.024 * U));
}
//@frag
vec4 sprite() { float U = unitPx(), x = vP.x * 0.5 + 0.5, y = vP.y * 0.024 * U - (sin(vP.x * 2.6 + vC.w * 9.0) * 0.004 + sin(vP.x * 9.0 + vC.w * 5.0) * 0.0018) * U, a = chalk(y, 4.6 * uOut.z, gl_FragCoord.xy * uPx) * step(x, vC.x); return vec4(#FFE07A, 1.0) * a * vC.y; }
//@sprites dust count=200 when=boom life=1.5
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.4, vec2(0.5, 3.0), 3.0, 1.0, 1.5, P, V, t, h, w)) { gl_Position = GONE; return; }
    if (h.w < 0.45) { t -= 0.05 + 0.32 * h.z; if (t < 0.0 || t > 1.0) { gl_Position = GONE; return; } P = uFig.xy + vec2((h.z * 2.0 - 1.0) * uFig.z, -uFig.w - 0.06 * unitPx()) + vec2((h.y - 0.5) * 0.30 * (1.0 - exp(-3.0 * t)), -0.25 * t * t - 0.05 * t) * unitPx(); }
    bool cloud_ = h.y > 0.72; vP = corner(); vC = vec4(h.w > 0.8 ? #FFE07A : WHITE, (cloud_ ? 0.16 : 0.95) * (1.0 - smoothstep(0.4, 1.1, t))); gl_Position = place(P + vP * (cloud_ ? 0.05 * unitPx() * (0.5 + 1.6 * t) : (1.2 + 1.8 * h.x) * uOut.z));
}
//@frag
vec4 sprite() { float r = dot(vP, vP); return vec4(vC.rgb, 1.0) * vC.a * (vC.a > 0.17 ? step(r, 0.9) : exp(-r * 3.5) - 0.03); }
//@sprites sponge_ count=1 fixed=1 when=clear life=0.85
VARY vec2 vP; flat VARY vec2 vS;
//@vert
void main() { float U = unitPx(); vS = vec2(0.115 * U, max(uWas.w, 0.10 * U) + 0.03 * U); vP = corner(); if (uClear.y < 0.01) { gl_Position = GONE; return; } gl_Position = place(vec2(uWas.x - uWas.z + (smoothstep(0.02, 0.60, uClear.x) * (2.0 * uWas.z + 0.55 * U) - 0.30 * U) - 0.05 * U, uWas.y + sin(uClear.x * 22.0) * 0.02 * U) + rot(-0.10 + 0.06 * sin(uClear.x * 17.0)) * vP * vS * 1.1); }
//@frag
vec4 sprite() { vec2 p = vP * vS * 1.1; float d = sdRound(p, vS, 0.03 * unitPx()), n = texture(uFbm, p / (60.0 * uOut.z)).a, w = texture(uFbm, p / (26.0 * uOut.z)).a; vec3 c = mix(#E8C766, #B98F35, smoothstep(0.35, 0.75, n * 0.6 + w * 0.5)) * (0.85 + 0.25 * smoothstep(vS.x, -vS.x, p.x - p.y * 0.2)); c = mix(c, WHITE, 0.35 * smoothstep(0.02, 0.0, abs(p.x - vS.x) / unitPx())); return vec4(c, 1.0) * fill(d) * (1.0 - smoothstep(0.62, 0.82, uClear.x)); }
//@sprites smear count=1 fixed=1 when=clear life=1.5 layer=scene
// What a sponge leaves behind: a paler stripe that dries.
VARY vec2 vP;
//@vert
void main() { float U = unitPx(); vP = corner(); if (uClear.y < 0.01) { gl_Position = GONE; return; } gl_Position = place(uWas.xy + vP * (uWas.zw + vec2(0.16, 0.06) * U)); }
//@frag
vec4 sprite() { float U = unitPx(), x = uWas.x + vP.x * (uWas.z + 0.16 * U), at = uWas.x - uWas.z + (smoothstep(0.02, 0.60, uClear.x) * (2.0 * uWas.z + 0.55 * U) - 0.30 * U), n = texture(uFbm, vec2(vP.x * 0.25, vP.y * 1.3)).r, a = 0.20 * smoothstep(0.35, 0.65, n) * step(x, at) * (1.0 - smoothstep(0.7, 1.5, uClear.x)) * smoothstep(1.0, 0.8, abs(vP.y)); return vec4(#B9C7BC, 1.0) * a; }
//@sprites drawn count=130 when=party life=2.7
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } vP = corner() * 1.2; vC = vec4(h.w < 0.25 ? WHITE : h.w < 0.5 ? #FFE07A : h.w < 0.75 ? #FF9FB4 : #9FD6FF, floor(h.z * 3.0)); gl_Position = place(P + rot(h.y * 6.28 + sin(t * 5.0) * 0.6) * vP * (9.0 + 9.0 * h.x) * uOut.z * (1.0 - smoothstep(2.2, 2.7, uParty.x))); }
//@frag
vec4 sprite() { float d = vC.w < 0.5 ? sdStar(vP, 0.95, 5, 2.6) : vC.w < 1.5 ? sdHeart(vP * vec2(0.62, 0.58) + vec2(0.0, 0.02)) * 1.5 : length(vP) - 0.8; return vec4(vC.rgb, 1.0) * sat(1.3 - abs(d) * 9.0) * mix(0.45, 1.0, grain(gl_FragCoord.xy * uPx)); }
