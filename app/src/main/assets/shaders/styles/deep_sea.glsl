// Deep Sea. Far below, where creatures make their own light. Keys are bubbles of glass; = sends out a pulse and a shoal darts apart.
//@style name="Deep Sea" tagline="Something down there is glowing" base=#021022 accent=#4FF2E0 ink=#EFFFFF dim=#B4DCE4 halo=#F0010A16 panel=#062038 edge=#406FEFFF onaccent=#02222A font=sans-serif weight=500 tracking=0.04
//@type set=geo pen=0.175 condense=1.06 track=0.12 change=melt seconds=0.30 leave=float leaving=1.5 slam=0.9 tiny=#F2FFFF rim=#010E1A
//@pad shape=pill radius=1 gap=9 margin=3 sink=2 wide=0.030 flat=-0.060 spring=22 damping=0.28 label=0.38 pen=0.145 hop=1.5 lit=0.55 shadow=0
//@post exposure=1.0 bloom=0.55 threshold=0.90 knee=0.5 radius=0.72 vignette=0.24 grain=0.014 shake=4 bend=0.050 wave=#59FFE4 light=0.75 width=0.12
//@sound key=D4 scale=yo room=water hall=water wet=0.24 wetbig=0.38 digits="liquid v=.7 d=.3 | sine v=.5 d=.25 | bubble o=1 at=.03 v=.4" operator="sine o=-1 v=.8 d=.3 | bubble v=.6 | bubble o=1 at=.06 v=.4" function="ping o=1 v=.4 d=.4 | bubble v=.5" back="bubble n=2,1,0 every=.045 v=.6" equals="ping n=0 v=.9 d=1.8 | sine n=0 o=-1 v=.9 d=.7 | glide n=0 o=-1 by=1.5 d=.5 v=.35 | waterphone n=4 at=.1 v=.4 d=1.4 | flutter count=18 at=.1 d=.7 v=.35 | bubble x=9 at=.2 every=.06 rise=1 o=1 j=.02 v=.35 w=.9 from=1 | whale n=0 o=-1 at=.2 v=.4 d=1.6 from=4" clear="bubble x=16 every=.05 rise=1 j=.025 o=0 v=.6 w=.9 | liquid n=0,2,4,6 every=.12 v=.5 | sine n=4 o=-1 d=.6 v=.3" party="ping n=0,2,4,7 every=.14 v=.7 d=1.4 w=.7 | whale n=0 at=.2 v=.7 d=1.8 | bubble x=26 every=.05 at=.3 j=.03 o=1 v=.35 w=.9" no="liquid n=0 o=-1 v=.7 d=.25 | bubble n=0 o=-1 at=.1 v=.6"
//@touch digits="tick .35" operator="tick .6" equals="swell .4, click .8 @10, tick .3 @120, tick .2 @120" clear="tick .5, tick .4 @50, tick .3 @50, tick .3 @50, tick .2 @50"
//@bake sea format=srgb tile=160
// Water, towers of rock to both sides, corals at their feet, and the bed of sand that runs on under the keys.
vec3 coral(vec2 q, float r, vec3 c, float seed, out float d) { d = length(q * vec2(1.0, 1.12)) - r * (1.0 + 0.06 * sin(atan(q.y, q.x) * 7.0 + seed)); vec2 k = cells(q * 26.0 / (0.6 + r * 3.0) + seed); float h = sqrt(sat(1.0 - sq(length(q) / r))); return c * (0.18 + 0.75 * h * (0.55 + 0.45 * q.y / r)) * (0.50 + 0.65 * smoothstep(0.04, 0.26, k.x)); }
void main() {
    vec2 g = ground(), p = (((bakeUv() - 0.5) / 0.94 + 0.5) * uOut.xy - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U, y = p.y / H, n = fbm(p * 3.0, 5);
    vec3 c = mix(#021326, #07446A, smoothstep(0.0, 0.62, y)); c = mix(c, #15879F, smoothstep(0.55, 1.15, y + 0.10 * exp(-sq((p.x + 0.35) / 0.5)))); c *= 0.92 + 0.22 * n;
    for (int k = 0; k < 3; k++) {
        float z = float(k), x = p.x + (k == 1 ? 0.12 : -0.06), side = smoothstep(0.42 + 0.10 * z, 1.0 + 0.08 * z, abs(x)), h = 0.10 - 0.03 * z + side * (1.05 - 0.27 * z) * (0.55 + 0.75 * fbm(vec2(x * 3.0 + z * 9.0, z), 4) + 0.35) + 0.07 * fbm(vec2(x * 7.0, z + 4.0), 4), d = (p.y - h) * U * 0.7;
        float s = fbm(p * vec2(7.0, 4.0) + z * 5.0, 5), l = sat(0.45 + 1.1 * (s - fbm(p * vec2(7.0, 4.0) + z * 5.0 + vec2(0.05, -0.09), 5)) * 2.0); vec3 r = mix(#0A4E70, #04202F, z * 0.5) * (0.35 + 0.95 * l) * mix(0.55, 1.0, sat(p.y * 1.5 + 0.3)); c = mix(c, r, fill(d));
    }
    // The bed: ripples of sand, darker the deeper.
    float bed = 0.055 + 0.030 * sin(p.x * 3.0 + 1.0); if (p.y < bed) { float q = bed - p.y, w = sin((q * 42.0 / (1.0 + q * 2.0) + fbm(p * 2.4, 3) * 5.0)); c = mix(#0C4460, #052238, sat(q * 1.2)) * (0.78 + 0.20 * w + 0.35 * n); }
    vec3 K; float d; const vec3 C[6] = vec3[6](#FF4F8A, #FF9440, #B45CFF, #FFD04A, #35D6B0, #FF5A5A);
    for (int i = 0; i < 9; i++) { vec4 h = hash4(float(i) + 8.0); float s = i % 2 == 0 ? -1.0 : 1.0, r = 0.055 + 0.075 * h.x; vec2 at = vec2(s * (0.50 + 0.52 * h.y), 0.03 + 0.05 * h.z + r * 0.4); K = coral(p - at, r, C[i % 6], h.w * 9.0, d); c = mix(c, K * 0.75, fill(d * U)); }
    o = vec4(sat(c), 1.0);
}
//@back scale=0.25 every=2
// Shafts of light from far above, and their play on the bed.
vec4 back(vec2 P) {
    vec2 g = ground(), p = (P - g) / unitPx(), q; float H = (uOut.y - g.y) / unitPx(), t = uT.z; q = p - vec2(-0.45 + uTilt.x * 0.2, H + 0.8); float a = atan(q.x, -q.y);
    float r = texture(uFbm, vec2(a * 0.62 + t * 0.0040, 0.17 + t * 0.0010)).r * 0.62 + texture(uFbm, vec2(a * 1.55 - t * 0.0030, 0.6)).g * 0.42, shaft = pow(sat((r - 0.42) * 2.6), 1.6) * smoothstep(-0.2, 1.1, p.y / H);
    float k = texture(uFbm, p * vec2(0.5, 0.85) + t * 0.010).b * texture(uFbm, p * vec2(0.66, 1.1) - t * 0.008).b, bed = smoothstep(0.10, -0.05, p.y);
    return vec4(#2FD0D8 * shaft * 0.55 + #35E0D0 * smoothstep(0.16, 0.55, k) * bed * (0.30 + 0.8 * uAccent.w), 1.0);
}
//@main
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.94 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.008; uv.x += (texture(uFbm, vec2(uv.y * 0.5, uT.z * 0.010)).r - 0.5) * 0.010;
    return (texture(b_sea, uv).rgb + texture(uBack, P / uOut.xy).rgb) * (1.0 - 0.90 * behind(P, 0.34));
}
//@sprites kelp count=12 fixed=1 layer=scene
VARY vec2 vP; flat VARY vec4 vK;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 31.0); float s = (gl_InstanceID & 1) == 0 ? -1.0 : 1.0, U = unitPx(), len = 0.55 + 0.95 * h.y; vec2 c = corner(), foot = ground() + vec2(s * (0.70 + 0.34 * h.x), 0.0) * U;
    vP = vec2(c.x * 0.16, c.y * 0.5 + 0.5); vK = vec4(len, h.z * 6.28, 0.4 + 0.6 * h.w, h.x); gl_Position = place(foot + vec2(vP.x, vP.y * len) * U + uTilt.xy * vec2(10.0, 0.0) * uOut.z * h.w);
}
//@frag
vec4 sprite() {
    float y = vP.y, U = unitPx(), x = vP.x - (0.060 * sin(y * 5.0 - uT.z * 0.8 + vK.y) + 0.035 * sin(y * 11.0 - uT.z * 1.1 + vK.y * 2.0)) * y - 0.10 * uBoom.z * exp(-uBoom.x * 2.5) * y * sin(uBoom.x * 9.0);
    // A stem with leaves to both sides, one after the other.
    float k = y * vK.x * 15.0, side = fract(k * 0.5) < 0.5 ? 1.0 : -1.0, f = fract(k) - 0.5, leaf = length(vec2((x * side - 0.030) / 0.030, (f + 0.10 - x * side * 8.0) / 0.42)) - 1.0, d = min(abs(x) - 0.0045 * (1.2 - y), leaf * 0.022);
    return vec4(mix(#02202A, #0B6A5C, y * vK.z) * (0.75 + 0.35 * step(0.0, f)), 1.0) * fill(d * U) * smoothstep(1.0, 0.94, y);
}
//@sprites jelly count=3 fixed=1 layer=scene
// Jellyfish: a beating bell, a frilled heart, long threads, all of it glowing.
VARY vec2 vQ; flat VARY vec4 vJ; flat VARY vec3 vK;
//@vert
void main() {
    float i = float(gl_InstanceID), U = unitPx(); vec4 h = hash4(i * 4.1 + 2.0); float z = i < 0.5 ? 1.0 : i < 1.5 ? 0.62 : 0.42, size = 0.20 * z * U, t = uT.z * mix(0.012, 0.020, h.x) + h.y, f = fract(t); vec4 r = hash4(floor(t) * 7.0 + i);
    float beat = uT.z * mix(1.4, 2.1, h.z) + h.w * 9.0; vec2 g = ground(), P = vec2(uPanel.x + (i < 0.5 ? -0.62 : i < 1.5 ? 0.66 : -0.20) * uPanel.z + (0.12 * sin(f * 9.0 + r.y * 9.0)) * U, mix(g.y + 0.1 * U, uOut.y + 0.25 * U, f)); P.y += size * 0.16 * sin(beat);
    vec2 c = corner(); vQ = vec2(c.x * 1.35, c.y > 0.0 ? 1.15 : -3.0); vJ = vec4(beat, z, h.x, 1.0 - 0.93 * behind(P, 0.25)); vK = i < 0.5 ? #FF5FC8 : i < 1.5 ? #4FF0FF : #B58CFF; gl_Position = place(P + (vQ * size) + uTilt.xy * 14.0 * z * uOut.z);
}
//@frag
vec4 sprite() {
    float b = sin(vJ.x), open_ = 0.86 + 0.13 * b, y = -vQ.y, glow = 0.85 + 1.2 * uFlash.x + 0.4 * uAccent.w; vec2 q = vQ; vec4 r = vec4(0.0);
    if (y > 0.0) { float u = clamp(floor(q.x / (0.62 * open_ * (1.0 - 0.14 * y)) * 3.0 + 0.5), -3.0, 3.0), len = 1.7 + 1.0 * hash1(u + vJ.z * 50.0), x = u / 3.0 * 0.62 * open_ * (1.0 - 0.14 * y) + 0.06 * sin(y * 3.4 - vJ.x * 1.1 + u * 1.7) * y; float a = exp(-sq((q.x - x) / (0.020 + 0.012 * y))) * smoothstep(len, len * 0.3, y); r = vec4(vK * a * 0.75, a * 0.3); }
    if (y > -0.1 && y < 1.4) { float x = q.x / (0.24 * (1.0 + 0.3 * y)) + 0.7 * sin(y * 5.0 - vJ.x * 1.3), a = smoothstep(1.0, 0.2, abs(x)) * smoothstep(1.35, 0.3, y) * (0.6 + 0.4 * sin(y * 30.0 + x * 6.0)); r = max(r, vec4(mix(vK, vec3(1.0), 0.35) * a * 0.75, a * 0.5)); }
    vec2 e = vec2(q.x / (0.92 * open_), (q.y + 0.02) / (0.80 - 0.10 * b)); float l = length(e), rim = -0.02 + 0.045 * cos(q.x * 21.0 / open_), in_ = smoothstep(1.0, 0.96, l) * smoothstep(rim - 0.03, rim + 0.01, q.y);
    if (in_ > 0.0) { float edge = smoothstep(0.55, 1.0, l), ribs = 0.5 + 0.5 * cos(atan(e.x, e.y + 0.25) * 17.0); vec3 c = vK * (0.20 + 0.95 * edge * edge + 0.28 * ribs * smoothstep(0.2, 0.9, l)) + vec3(1.0) * 0.40 * smoothstep(0.10, 0.0, abs(l - 0.94)) + vec3(0.9) * exp(-dot(e - vec2(-0.3, 0.5), e - vec2(-0.3, 0.5)) * 22.0) * 0.6; r = mix(r, vec4(c, 0.62), in_); }
    return vec4(r.rgb * glow, r.a) * vJ.w;
}
//@sprites motes count=54 layer=scene blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 60.0); vec2 P = vec2(fract(h.x + 0.03 * sin(uT.z * 0.3 + h.y * 20.0)), fract(h.y - uT.z * (0.006 + 0.012 * h.w))) * uOut.xy; float m = pow(h.z, 3.0);
    vP = corner(); vC = mix(#3FE8E0, #C8FFF0, h.w) * (0.15 + 0.75 * m) * (0.5 + 0.5 * sin(uT.x * (0.5 + h.w) + h.x * 30.0)) * (1.0 - 0.8 * behind(P, 0.1)); gl_Position = place(P + vP * (2.0 + 5.0 * m) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 5.0), 0.0); }
//@move
// Bubbles bob in the swell, each a little by itself.
void keyMove(int i, inout vec2 at, inout vec2 grow) { float w = 0.0; for (int k = 0; k < 4; k++) { vec4 r = uWave[k]; float t = r.z - length(uKeyBox[i].xy - r.xy) / (3.2 * unitPx()); if (r.z < 1.0 && t > 0.0) w += sin(t * 16.0) * exp(-t * 4.0) * r.w; } grow += vec2(w, -w) * 0.07 * uT.w; }
//@keys glow=1
const vec3 TINT[5] = vec3[5](#2FB7E8, #FFC04A, #9A7BFF, #46F5DA, #FF5F78);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    float dp = uOut.z, in_ = -k.d / dp; vec3 T = TINT[k.kind], e = sdRoundG(k.p, k.b, min(k.b.x, k.b.y)); float s = 1.0 - sat(in_ / (k.b.y / dp * 0.85)); vec2 n = e.yz * s * s;
    // Glass blown round: the sea behind it, turned over at the edge.
    vec3 c = texture(uScene, (k.P - n * 46.0 * dp) / uOut.xy).rgb * 0.75 + #03243A * 0.55 + T * 0.055;
    c += T * (exp(-in_ / 2.4) * (0.35 + 0.65 * sat(0.5 - 0.8 * e.z)) * 0.95 + 0.20 * exp(-sq((in_ - 7.0) / 3.5)) * sat(-e.z));
    // Light from above on the wet glass, and what it gathers at the bottom.
    vec2 w = (k.p - vec2(uTilt.x * 6.0 * dp, k.b.y * 0.60)) / vec2(k.b.x - k.b.y * 0.62, k.b.y * 0.16); c += vec3(0.75, 1.0, 1.0) * 0.85 * smoothstep(1.0, 0.3, length(vec2(max(abs(w.x) - 0.0, 0.0), w.y)));
    vec2 b = k.p - vec2(k.b.x - k.b.y * 0.62, -k.b.y * 0.42); c += vec3(0.8, 1.0, 1.0) * 0.5 * exp(-dot(b, b) / sq(0.10 * k.b.y));
    c += T * (0.70 * k.hot + 0.5 * max(k.down, 0.0)) * (0.35 + 0.65 * s);
    if (k.kind == 3) { float m = texture(uFbm, k.p / (240.0 * dp) + vec2(uT.z * 0.012, 0.0)).b; c = mix(c, T * (0.62 + 0.55 * m + 0.4 * uBoomB.w + 0.25 * k.hot), 0.86 * smoothstep(0.0, 7.0, in_)); c = mix(c, T * 0.95 + 0.05, smoothstep(0.02, 0.4, near(k.ink, k.cap)) * 0.8); return vec4(mix(c, #01202A, fill(k.ink)), 1.0) * fill(k.d); }
    c = mix(c, #011827, smoothstep(0.02, 0.5, near(k.ink, k.cap)) * 0.80); return vec4(mix(c, mix(T, vec3(1.0), k.kind == 0 ? 0.88 : 0.62) * 1.25, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.06 halo=0.30
vec4 halo(Digit k) { float d = max(k.d, 0.0) / k.cap, a = near(k.d, 1.2 * k.cap) * 0.92; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 2.5); return vec4(#0B5F78 * 0.22 * a * exp(-d * 9.0), a); }
vec4 digit(Digit k) {
    vec2 q = k.p / k.cap; float d = k.d / k.cap;
    if (k.gone >= 0.0) {
        // Each closes into a bubble and rises.
        float t = max(k.gone - 0.30 * k.turn / max(k.many - 1.0, 1.0), 0.0), m = smoothstep(0.05, 0.40, t), l = length(q); d = mix(d, l - 0.42, m); float a = fill(d * k.cap), rim = exp(d / 0.045), pop_ = 1.0 - smoothstep(0.95, 1.05, t);
        vec2 h = q - vec2(-0.16, 0.18); vec3 c = mix(#D8FFFA * 1.3, #5FF0E8 * rim * 1.1 + vec3(1.0) * exp(-dot(h, h) * 160.0) + #0A4658 * 0.25, m); return vec4(c, mix(1.0, 0.25 + 0.6 * rim, m)) * a * pop_;
    }
    float x = sat(-d / 0.088), n = texture(uFbm, q * 0.33 + vec2(uT.z * 0.010, k.seed)).b * texture(uFbm, q * 0.42 - vec2(k.seed, uT.z * 0.008)).b;
    vec3 c = mix(#7FEFE6, #F2FFFF * 1.18, smoothstep(0.0, 0.55, x + 0.10 * q.y)); c += #9CFFF0 * smoothstep(0.18, 0.55, n) * 0.35 + vec3(1.0) * 0.5 * k.fresh * k.fresh; return vec4(c, 1.0) * fill(k.d);
}
//@sprites shoal count=176 when=boom life=1.6
// A shoal that slept around the = key darts apart.
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.5, vec2(1.5, 5.4), 1.25, 0.001, 1.6, P, V, t, h, w)) { gl_Position = GONE; return; }
    vec2 d = normalize(V), n = vec2(-d.y, d.x); float s = mix(13.0, 27.0, h.w * h.w) * uOut.z * min(t * 10.0, 1.0) * (1.0 - smoothstep(1.1, 1.6, t)), wag = sin(t * (26.0 - 9.0 * t) + h.w * 20.0); P += n * wag * 0.012 * unitPx() + n * (h.w - 0.5) * 0.5 * t * t * unitPx();
    vP = corner() * vec2(0.62, 1.15); vC = vec4(h.w < 0.34 ? #46F5DA : h.w < 0.62 ? #FFD25A : h.w < 0.84 ? #FF7FB8 : #8FB8FF, wag); gl_Position = place(P + n * (vP.x + 0.16 * wag * max(-vP.y, 0.0)) * s + d * vP.y * s);
}
//@frag
vec4 sprite() {
    // Seen from the side: body, tail, a fin, an eye, and the stripe it glows with.
    vec2 q = vec2(vP.y, vP.x); float body = length(vec2((q.x - 0.18) / 0.80, q.y / (0.36 - 0.10 * q.x))) - 1.0, tail = max(abs(q.y) - 0.42 * (-q.x - 0.48), max(q.x + 0.45, -q.x - 1.05)), d = min(body * 0.34, tail);
    vec3 c = vC.rgb * (0.38 + 0.55 * smoothstep(0.35, -0.2, abs(q.y) * 1.5)) + vC.rgb * 1.1 * exp(-sq(q.y / 0.07)) * step(-0.5, q.x); c = mix(c, #02131C, smoothstep(0.09, 0.05, length(q - vec2(0.66, 0.07)))); return vec4(c, 1.0) * sat(0.5 - d * 14.0);
}
//@sprites bubbles count=70 when=clear life=1.6
VARY vec2 vP; flat VARY float vS;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 9.0); float U = unitPx(), t = uClear.x - 0.10 - 0.5 * h.x; if (t < 0.0 || uClear.x > 1.6 || h.w > 0.3 + 0.7 * uClear.y) { gl_Position = GONE; return; }
    vec2 P = uWas.xy + (h.yz * 2.0 - 1.0) * uWas.zw + vec2(sin(t * 7.0 + h.x * 20.0) * 0.04, 0.35 * t + 1.7 * t * t) * U; vS = mix(3.0, 11.0, h.z * h.z) * uOut.z; vP = corner(); gl_Position = place(P + vP * vS);
}
//@frag
vec4 sprite() { float l = length(vP); vec2 h = vP - vec2(-0.35, 0.4); vec3 c = #5FF0E8 * smoothstep(0.45, 1.0, l) + vec3(1.0) * exp(-dot(h, h) * 22.0); return vec4(c, 0.20 + 0.5 * smoothstep(0.6, 1.0, l)) * fill((l - 0.95) * vS); }
//@sprites lights count=150 when=party life=2.7 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; }
    P.y += 0.45 * t * t * unitPx(); vP = corner(); vC = (h.w < 0.4 ? #46F5DA : h.w < 0.7 ? #FF7FD0 : #FFE07A) * (0.6 + 0.4 * sin(t * 9.0 + h.x * 30.0)) * (1.0 - smoothstep(1.8, 2.6, uParty.x)); gl_Position = place(P + vP * (5.0 + 9.0 * h.z) * uOut.z);
}
//@frag
vec4 sprite() { float r = dot(vP, vP); return vec4(vC * (exp(-r * 5.0) * 0.8 + 1.4 * exp(-r * 40.0)), 0.0); }
