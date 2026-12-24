// Gold. A treasure vault: black marble with veins of gold, heaps of coins, keys that are bars. = makes it rain money.
//@style name="Gold" tagline="Every answer is worth a fortune" base=#0C0805 accent=#FFC94A ink=#FFF3D2 dim=#E2CA95 halo=#F20A0602 panel=#1C130A edge=#60E8B84A onaccent=#201300 font=serif weight=700 tracking=0.03
//@type set=didone pen=0.215 thin=0.095 track=0.10 change=roll seconds=0.30 leave=own leaving=1.35 pieces=7x10 jag=1 slam=1.1 tiny=#FFE7A6 rim=#080401
//@pad shape=cut radius=0.34 gap=8 margin=3 sink=3 wide=-0.01 flat=-0.02 spring=36 damping=0.6 label=0.40 pen=0.165 hop=1 lit=0.4 shadow=0.60 blur=9 drop=6
//@post exposure=1.0 bloom=0.34 threshold=1.05 knee=0.4 radius=0.6 vignette=0.22 grain=0.008 shake=7 bend=0.026 wave=#FFD98A light=0.55 width=0.12
//@sound key=C4 scale=penta room=church hall=church wet=0.16 wetbig=0.30 digits="coin pitch=1 v=.7 | bell v=.35 d=.3" operator="latch weight=1.2 v=.8 | bell o=-1 v=.5 d=.4" function="coin pitch=1.3 v=.55 | tine o=1 v=.3" back="coin pitch=.8 v=.6 | snap v=.3" equals="gong n=0 v=.8 d=2 | coin x=16 at=.06 every=.055 j=.03 v=.7 w=.95 | bell n=0,2,4,7 at=.05 every=.08 v=.5 w=.6 | coin x=14 at=.7 every=.06 j=.04 v=.35 fade=.3 w=.95 from=1 | thump f=70 v=.6" clear="whoosh f=700 to=3000 d=1 peak=.45 v=.7 follow=0 | sparkle d=1.1 count=60 v=.7 | bell n=7,5,4,2 every=.07 v=.4 w=.8" party="gong n=0 v=.8 d=2.4 | bell n=0,2,4,5,7,9 every=.09 v=.6 w=.7 | coin x=44 at=.15 every=.045 j=.03 v=.5 w=.95" no="latch weight=1.5 v=.8 | coin pitch=.6 at=.08 v=.5"
//@touch digits="tick .6" operator="click .7" equals="click 1, tick .7 @60, tick .6 @45, tick .5 @45, tick .4 @45, tick .3 @45" clear="rise .5, tick .4, tick .3 @40"
//@common
const vec3 GOLD = #FFB936;
//@bake ball size=256x256 format=hdr mips=1
// Gold by the way it faces: a warm room with one window.
void main() {
    vec2 q = bakeUv() * 2.0 - 1.0; float l = min(length(q), 0.995); q *= l / max(length(q), 1e-4); vec3 n = vec3(q, sqrt(1.0 - l * l)), r = reflect(vec3(0.0, 0.0, -1.0), n); float a = atan(r.x, r.z), up = r.y;
    float c = 0.42 + 0.50 * smoothstep(-0.7, 0.9, up); c *= 1.0 - 0.78 * smoothstep(0.20, 0.03, abs(up + 0.10 - 0.20 * sin(a * 1.3))) * smoothstep(0.15, 0.6, abs(a)); c *= 1.0 - 0.62 * smoothstep(0.32, 0.10, abs(a - 1.6)); c = mix(0.20, c, smoothstep(-0.95, -0.30, up));
    c += 2.3 * smoothstep(0.55, 0.42, abs(a + 0.50)) * smoothstep(0.20, 0.11, abs(up - 0.62)) + 1.1 * smoothstep(0.12, 0.05, abs(a - 0.72)) * smoothstep(0.55, 0.42, abs(up - 0.15));
    o = vec4(mix(GOLD * c * vec3(1.0, 0.92 + 0.12 * c, 0.75 + 0.45 * c), vec3(1.0, 0.94, 0.74) * c, smoothstep(1.2, 2.6, c)), 1.0);
}
//@bake vault format=srgb tile=128
// Black marble veined with gold, a ring of deco rays, and the heaps in both corners.
vec3 coin(vec2 q, float r, float tilt, float a, out float d) {
    // q from its middle; tilt 1 flat to the eye .. 0.2 seen from the side.
    vec2 u = rot(a) * q; u.y /= tilt; float l = length(u) / r; d = (l - 1.0) * r * tilt; float side = length(vec2(u.x, u.y + 0.16 * r / tilt * (1.0 - tilt))) / r; d = min(d, (side - 1.0) * r * tilt);
    float rim = smoothstep(0.80, 0.86, l), face = 0.62 + 0.30 * dot(u / r, vec2(-0.45, 0.80)), star = smoothstep(0.03, -0.03, sdStar(u / r, 0.55, 5, 2.7)); return l < 1.0 ? GOLD * (face + 0.40 * rim * (0.5 + 0.5 * dot(normalize(u + 1e-4), vec2(-0.5, 0.86))) - 0.16 * smoothstep(0.74, 0.80, l) * (1.0 - rim) + 0.22 * star) : GOLD * 0.30;
}
void main() {
    vec2 g = ground(), P = ((bakeUv() - 0.5) / 0.94 + 0.5) * uOut.xy, p = (P - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U; vec2 w = vec2(fbm(p * 1.6 + 3.0, 5), fbm(p * 1.6 + 17.0, 5));
    float v = abs(gnoise(p * 1.5 + w * 1.7)), v2 = abs(gnoise(p * 3.7 + w * 2.6 + 9.0)), n = fbm(p * 5.0, 4); vec3 c = #0B0807 * (1.0 + 0.9 * n) + #2A1A10 * smoothstep(0.25, 0.0, v) * 0.55;
    c += GOLD * (0.55 * smoothstep(0.022, 0.0, v) * smoothstep(-0.25, 0.25, w.x) + 0.22 * smoothstep(0.016, 0.0, v2) * smoothstep(0.0, 0.3, w.y)) * (0.6 + 0.8 * n);
    // Rays of inlaid gold behind the number, brightest at the top.
    vec2 q = p - vec2(0.0, H * 0.52); float a = atan(q.x, q.y), l = length(q), k = abs(fract(a / TAU * 28.0) - 0.5); if (p.y > 0.0) { c += GOLD * 0.34 * smoothstep(0.022, 0.012, k * l * 0.4) * smoothstep(0.62, 0.95, l) * step(0.40, abs(fract(a / TAU * 14.0 + 0.25) - 0.5) + smoothstep(0.8, 1.3, l)); c += GOLD * 0.40 * (smoothstep(0.010, 0.004, abs(l - 0.66)) + smoothstep(0.006, 0.002, abs(l - 0.62))); }
    // A lamp above.
    c *= 0.80 + 0.70 * exp(-dot(p - vec2(0.0, H * 0.85), p - vec2(0.0, H * 0.85)) * 0.7);
    for (int i = 0; i < 150; i++) {
        vec4 h = hash4(float(i) * 1.7 + 4.0); float z = float(i) / 150.0, s = i % 2 == 0 ? -1.0 : 1.0, out_ = pow(h.x, 0.75), top = 0.34 * (1.0 - out_ * 0.95) + 0.02; vec2 at = vec2(s * (1.05 - 0.62 * out_), mix(top, -0.02, z) + 0.02 * h.y); float d; vec3 k = coin(p - at, 0.052 + 0.012 * h.z, 0.35 + 0.55 * h.w, (h.y - 0.5) * 1.6, d);
        c = mix(c, c * 0.45, smoothstep(0.02, 0.0, d) * 0.8); c = mix(c, k * (0.42 + 0.62 * z) * (0.75 + 0.4 * h.z), fill(d * U));
    }
    if (p.y < 0.0) c = mix(c, c * 0.72, 0.6); o = vec4(sat(c), 1.0);
}
//@main
vec3 world(vec2 P) { return texture(b_vault, (P / uOut.xy - 0.5) * 0.94 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.007).rgb * (1.0 + 0.35 * uAccent.w) * (1.0 - 0.82 * behind(P, 0.28)); }
//@sprites glints count=22 layer=scene blend=add
VARY vec2 vP; flat VARY float vA;
//@vert
void main() {
    float i = float(gl_InstanceID), k = uT.z * 0.45 + i * 0.37, n = floor(k), t = fract(k); vec4 h = hash4(i * 3.0 + n * 17.0); vec2 P = ground() + vec2((h.x < 0.5 ? -1.0 : 1.0) * (1.0 - 0.5 * h.y * h.y), 0.02 + 0.26 * h.z * h.y) * unitPx(); if (gl_InstanceID > 15) P = h.xy * uOut.xy;
    vP = corner(); vA = pow(sin(t * PI), 6.0) * (0.5 + 0.8 * h.w) * (1.0 - 0.9 * behind(P, 0.1)); gl_Position = place(P + rot(0.3) * vP * (9.0 + 11.0 * h.w) * uOut.z);
}
//@frag
vec4 sprite() { vec2 a = abs(vP); float x = exp(-min(a.x, a.y) * 24.0) * sq(max(1.0 - max(a.x, a.y), 0.0)); return vec4(vec3(1.0, 0.90, 0.62) * vA * (exp(-dot(vP, vP) * 50.0) * 1.6 + x), 0.0); }
//@keys
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    float dp = uOut.z, in_ = -k.d / dp; vec2 e = sdRoundG(k.p, k.b, k.r).yz; bool bar = k.kind == 0; float w = bar ? 5.0 : 3.4;
    // A bevelled edge of gold; inside it a brushed bar, or enamel.
    float s = 1.0 - smoothstep(w - 1.2, w, in_); vec3 edge = texture(b_ball, (e * 0.62 + uTilt.xy * 0.10) * 0.5 + 0.5).rgb; vec2 q = k.p / k.b; float brush = texture(uNoise, vec2(k.P.x / 900.0, k.P.y / 2.0 + k.seed) / uOut.z).r; vec3 c;
    if (bar) { c = texture(b_ball, vec2(0.10 + q.x * 0.08, 0.06 + 0.13 * q.y) + uTilt.xy * 0.12 + 0.5).rgb * (0.90 + 0.16 * brush) + GOLD * 0.10; c = mix(c, GOLD * 0.92 + 0.04, smoothstep(0.0, 0.5, near(k.ink, k.cap)) * 0.6); }
    else { c = k.kind == 3 ? #8C0A1C : k.kind == 4 ? #5A0C40 : #0D0A0C; c *= 0.75 + 0.55 * smoothstep(-1.0, 1.0, q.y) + 0.35 * exp(-dot(q, q) * 2.0); float g = q.y - 0.42 - 0.10 * q.x; c += vec3(1.0, 0.9, 0.8) * (0.10 * smoothstep(0.02, -0.02, abs(g - 0.22) - 0.20)) * smoothstep(w, w + 3.0, in_); }
    c = mix(c, edge, s); c *= mix(0.45, 1.0, smoothstep(0.0, 1.6, in_)) * mix(1.0, 0.62, smoothstep(1.4, 0.0, abs(in_ - w - 0.6)) * (bar ? 0.55 : 0.2)); c *= 1.0 + (bar ? 0.30 : 0.9) * k.hot; if (k.kind == 3) c += #C81030 * uBoomB.w * (0.4 + 0.3 * sin(uT.x * 20.0));
    // The sign: cut into the bar, or laid into the enamel.
    if (bar) { float lip = labelD(k.id, (k.p + vec2(0.0, 1.3 * dp)) / k.cap) * k.cap; c = mix(c, #FFF0C0, 0.8 * fill(lip)); return vec4(mix(c, #190D02, fill(k.ink)), 1.0) * fill(k.d); }
    vec3 m = mix(#FFD878, #FFF6DC, 0.35 + 0.30 * k.p.y / k.cap) * 1.10; return vec4(mix(c, m, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.07 halo=0.30
vec4 halo(Digit k) { float a = near(k.d, 1.1 * k.cap) * 0.90; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 3.0); return vec4(#070401 * a, a); }
vec4 digit(Digit k) {
    float a = fill(k.d); if (a <= 0.0) return vec4(0.0); if (k.gone >= 0.0) a *= 1.0 - smoothstep(0.35, 0.95, k.gone);
    vec2 g = vec2(dFdx(k.d), dFdy(k.d)), q = k.p / k.cap; g /= max(length(g), 0.4); float s = 1.0 - sat(-k.d / (0.045 * k.cap));
    vec3 c = texture(b_ball, (g * s * 0.62 + vec2(0.06 * q.x, 0.18 + 0.10 * q.y) * (1.0 - s) + uTilt.xy * 0.12) * 0.5 + 0.5).rgb; c = max(c, GOLD * 0.70) * 1.10 + vec3(0.10, 0.08, 0.02);
    // A gleam runs over it when it is new.
    c += vec3(1.0, 0.95, 0.80) * 0.9 * exp(-sq((q.x + 0.35 * q.y - 1.6 + 3.4 * k.fresh) / 0.16)) * step(0.01, k.fresh); return vec4(c, 1.0) * a;
}
//@leave
// It goes to dust, and the dust blows away.
void leave(inout Leave l) {
    float U = unitPx(), t = max(l.t - 0.05 - 0.28 * l.at.x / uOut.x - 0.12 * l.chip, 0.0); vec2 h = hash2(l.chip * 91.7 + l.seed);
    l.at += vec2(0.5 * t + 3.6 * t * t * (0.6 + 0.8 * h.x), (h.y - 0.30) * 1.5 * t + 0.10 * sin(t * 9.0 + h.x * 20.0) * min(t * 4.0, 1.0)) * U; l.turn = (h.x - 0.5) * 9.0 * t; l.grow *= 1.0 - 0.85 * smoothstep(0.0, 0.70, t); l.fade *= 1.0 - smoothstep(0.55, 0.85, t);
}
//@sprites dust count=190 when=clear life=1.5 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 7.0), g = hash4(float(gl_InstanceID) + 77.7); float U = unitPx(); vec2 P = uWas.xy + (h.xy * 2.0 - 1.0) * uWas.zw; float t = uClear.x - 0.06 - 0.28 * P.x / uOut.x - 0.10 * g.x; if (t < 0.0 || t > 1.0 || h.w > 0.3 + 0.7 * uClear.y) { gl_Position = GONE; return; }
    P += vec2(0.5 * t + 3.4 * t * t * (0.5 + 0.9 * h.z), (g.y - 0.30) * 1.6 * t + 0.10 * sin(t * 9.0 + g.z * 20.0)) * U; vP = corner(); vC = mix(GOLD, #FFF3CC, g.w) * (1.0 - smoothstep(0.5, 1.0, t)) * (0.6 + 0.8 * sin(t * 24.0 + g.x * 30.0)); gl_Position = place(P + vP * (2.0 + 3.6 * g.w * g.w) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(max(vC, 0.0) * exp(-dot(vP, vP) * 5.0) * 1.3, 0.0); }
//@sprites coins count=168 when=boom life=1.7
VARY vec2 vP; flat VARY vec4 vK;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(0.85, vec2(2.4, 6.4), 0.9, 5.6, 1.7, P, V, t, h, w)) { gl_Position = GONE; return; }
    float turn = t * (7.0 + 10.0 * h.z) + h.w * 6.28, s = mix(10.0, 17.0, h.w) * uOut.z * min(t * 16.0, 1.0) * (1.0 - smoothstep(1.45, 1.7, t)); vK = vec4(cos(turn), sin(turn), s, h.z); vP = corner() * 1.1; gl_Position = place(P + rot(h.z * 6.28 + (h.w - 0.5) * 3.0 * t) * vP * s);
}
//@frag
vec4 sprite() {
    // It turns over: a disc of a certain thickness.
    float f = max(abs(vK.x), 0.10), th = 0.13 * abs(vK.y); vec2 u = vec2(vP.x, vP.y); float y = u.y - clamp(u.y, -th, th), side = length(vec2(u.x, y / f)); vec2 q = vec2(u.x, (u.y - th * sign(vK.y)) / f); float l = length(q), a = fill((side - 0.95) * vK.z * f); if (a <= 0.0) discard;
    vec3 c; if (l < 0.95) { float rim = smoothstep(0.76, 0.82, l); vec2 n = q * rim * 0.45 + vec2(0.10, 0.55 * vK.y); c = texture(b_ball, clamp(n, -0.9, 0.9) * 0.5 + 0.5).rgb * (0.92 + 0.25 * rim); c = mix(c, c * 1.35 + 0.05, smoothstep(0.05, -0.05, sdStar(q, 0.52, 5, 2.7))); c *= 1.0 - 0.35 * smoothstep(0.05, 0.0, abs(l - 0.76)); } else c = GOLD * (0.34 + 0.22 * sin(u.x * 60.0));
    return vec4(c, 1.0) * a;
}
//@sprites rain count=150 when=party life=2.7
VARY vec2 vP; flat VARY vec4 vK;
//@vert
void main() {
    vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; }
    float turn = t * (6.0 + 9.0 * h.z) + h.w * 6.28, s = mix(9.0, 15.0, h.w) * uOut.z * (1.0 - smoothstep(2.4, 2.7, uParty.x)); vK = vec4(cos(turn), sin(turn), s, h.z); vP = corner() * 1.1; gl_Position = place(P + rot(h.x * 6.28 + (h.w - 0.5) * 3.0 * t) * vP * s);
}
//@frag
vec4 sprite() {
    float f = max(abs(vK.x), 0.10), th = 0.13 * abs(vK.y), y = vP.y - clamp(vP.y, -th, th), side = length(vec2(vP.x, y / f)); vec2 q = vec2(vP.x, (vP.y - th * sign(vK.y)) / f); float l = length(q), a = fill((side - 0.95) * vK.z * f); if (a <= 0.0) discard;
    vec3 c = l < 0.95 ? texture(b_ball, clamp(q * smoothstep(0.76, 0.82, l) * 0.45 + vec2(0.10, 0.55 * vK.y), -0.9, 0.9) * 0.5 + 0.5).rgb * (1.0 + 0.3 * smoothstep(0.05, -0.05, sdStar(q, 0.52, 5, 2.7))) : GOLD * 0.36; return vec4(c, 1.0) * a;
}
