// Chrome. A white studio, and mercury in it: every key is a drop, the number is black steel. = splashes, and the drops run back together.
//@style name="Chrome" tagline="Liquid mirrors in a white room" light=1 base=#D5D9E2 accent=#2457F0 ink=#0C0E14 dim=#343A48 halo=#F2F2F5FA panel=#EEF1F6 edge=#38101420 onaccent=#FFFFFF font=sans-serif-medium weight=600 tracking=0.02
//@type set=geo pen=0.190 track=0.10 change=melt seconds=0.30 leave=own leaving=1.35 slam=1 tiny=#0A0C12 rim=#EDF0F6
//@pad shape=super radius=0.9 gap=8 margin=3 sink=2 wide=0.050 flat=-0.090 spring=20 damping=0.22 label=0.39 pen=0.155 hop=1.5 lit=0.25 shadow=0.46 blur=11 drop=8
//@post exposure=1.0 bloom=0.10 threshold=1.5 knee=0.4 radius=0.45 vignette=0.10 grain=0.004 shake=4 bend=0.050 wave=#FFFFFF light=0.20 width=0.12
//@sound key=E4 scale=lydian room=tile hall=hall wet=0.14 wetbig=0.26 digits="drop size=.35 v=.9 | fm ratio=3.5 index=1.2 v=.45 d=.25" operator="drop size=.7 v=1 | gong v=.30 d=.25 o=1" function="drop size=.25 v=.7 | ping o=1 v=.3 d=.3" back="glide by=.6 d=.18 v=.5 | drop size=.4 v=.6" equals="drop size=1 v=1 | gong n=0 v=.55 d=1.4 | liquid x=8 at=.06 every=.05 rise=1 j=.02 v=.45 w=.9 | drop x=9 at=.3 every=.06 j=.03 size=.3 v=.5 w=.9 | bowed n=4 o=1 at=.1 v=.25 d=1 from=3 | glide n=0 by=2 at=.55 d=.4 v=.3 from=1" clear="glide n=4 by=.25 d=.8 v=.45 | liquid x=9 every=.06 rise=-1 o=1 v=.5 w=.7 | drop size=1.2 at=.42 v=1 | gong n=0 o=-1 at=.42 v=.35 d=1" party="gong n=0,2,4,7 every=.13 v=.6 d=1.6 w=.7 | drop x=24 at=.2 every=.05 j=.03 size=.3 v=.45 w=.95 | ping n=7,9,11 at=.6 every=.12 v=.4" no="drop size=1.4 v=.8 | gong n=0 o=-2 v=.35 d=.3"
//@touch digits="tick .5, tick .2 @28" operator="click .5, tick .3 @35" equals="thud .8, tick .5 @60, tick .4 @50, tick .3 @50" clear="swell .5, thud .7 @40, tick .3 @70"
//@bake ball size=256x256 format=hdr mips=1
// What a mirror shows, by the way it faces (its slope in the plane of the screen): a sky that is white at the horizon and dark above,
// a hard dark edge below the middle, a floor that gets lighter towards us; and the soft boxes of the studio.
void main() {
    vec2 q = bakeUv() * 2.0 - 1.0; q *= min(1.0, 0.995 / max(length(q), 1e-4)); float h = q.y + 0.07 * sin(q.x * 4.0 + 0.6), x = q.x;
    vec3 sky = mix(vec3(0.97, 0.98, 1.0), vec3(0.74, 0.78, 0.86), smoothstep(-0.36, 0.10, h)); sky = mix(sky, vec3(0.30, 0.35, 0.46), smoothstep(0.18, 0.62, h)); sky = mix(sky, vec3(0.07, 0.08, 0.12), smoothstep(0.62, 0.95, h));
    vec3 land = mix(vec3(0.018, 0.020, 0.030), vec3(0.32, 0.34, 0.40), smoothstep(-0.42, -0.72, h)); land = mix(land, vec3(0.88, 0.90, 0.95), smoothstep(-0.70, -0.96, h)); vec3 c = mix(land, sky, smoothstep(-0.405, -0.375, h));
    c = mix(c, vec3(0.05, 0.055, 0.08), 0.85 * smoothstep(0.10, 0.03, abs(abs(x + 0.04) - 0.80)) * smoothstep(-0.35, 0.0, h) * smoothstep(0.75, 0.4, h));
    c += vec3(2.3) * smoothstep(0.66, 0.60, abs(x + 0.16)) * smoothstep(0.075, 0.045, abs(h - 0.60 + 0.10 * x * x)) + vec3(1.2) * smoothstep(0.07, 0.04, abs(x - 0.70)) * smoothstep(0.28, 0.20, abs(h - 0.30)) + #6F96FF * 0.8 * smoothstep(0.55, 0.35, abs(x - 0.1)) * smoothstep(0.05, 0.02, abs(h + 0.80)); o = vec4(c, 1.0);
}
//@bake room format=srgb
// Seamless paper: floor and wall flow into each other; soft light from the upper left, and shadows of a window.
void main() {
    vec2 g = ground(), P = ((bakeUv() - 0.5) / 0.94 + 0.5) * uOut.xy, p = (P - g) / unitPx(); float H = (uOut.y - g.y) / unitPx(), y = p.y / H;
    vec3 c = mix(#A9AFBC, #C9CEDA, smoothstep(-1.0, 0.10, y)); c = mix(c, #E9ECF3, smoothstep(0.02, 0.55, y)); c = mix(c, #DDE1EA, smoothstep(0.6, 1.2, y)); vec2 q = (p - vec2(-0.35, H * 0.72)) * vec2(0.8, 0.9); c *= 0.90 + 0.17 * exp(-dot(q, q) * 1.1);
    vec2 w = rot(0.42) * (p - vec2(0.30, H * 0.60)) / vec2(0.52, 0.62), f = abs(fract(w * vec2(1.0, 1.5) + 0.5) - 0.5); float pane = smoothstep(0.48, 0.42, max(f.x, f.y)) * smoothstep(1.05, 0.95, max(abs(w.x), abs(w.y))); c += vec3(0.085, 0.080, 0.070) * pane * smoothstep(0.0, 0.3, y);
    o = vec4(sat(c), 1.0);
}
//@main
vec3 world(vec2 P) { vec3 c = texture(b_room, (P / uOut.xy - 0.5) * 0.94 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.006).rgb; return mix(c, vec3(0.93, 0.945, 0.975), 0.72 * behind(P, 0.34)); }
//@common
/** The metal at a slope n (0 flat .. 1 standing upright). */
vec3 metal(sampler2D ball, vec2 n) { return texture(ball, (n * 0.96 + vec2(uTilt.x, uTilt.y) * 0.10) * 0.5 + 0.5).rgb; }
//@sprites pearls count=16 fixed=1 layer=scene
// Drops that lie about and roll the way the phone is tilted.
VARY vec2 vP; flat VARY float vS;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 12.0); float U = unitPx(), s = mix(0.022, 0.120, h.z * h.z * h.z) * U; vec2 g = ground(), at = vec2(uPanel.x + (h.x * 2.0 - 1.0) * uPanel.z * 0.95, mix(g.y - 0.02 * U, uOut.y, h.y * h.y)); if (gl_InstanceID > 9) at = vec2(uPanel.x + (h.x < 0.5 ? -1.0 : 1.0) * (0.70 + 0.28 * h.y) * uPanel.z, g.y + (0.05 + 0.20 * h.w) * U);
    at += uTilt.xy * (0.20 - 1.2 * s / U) * U + vec2(sin(uT.z * (0.25 + 0.2 * h.w) + h.x * 9.0), cos(uT.z * (0.2 + 0.2 * h.x) + h.y * 9.0)) * 0.016 * U + shove(at); s *= 1.0 - 0.9 * behind(at, 0.16);
    vP = corner() * 1.7; vS = s; gl_Position = s < 1.0 ? GONE : place(at + vP * s);
}
//@frag
vec4 sprite() { float l = length(vP), a = fill((l - 1.0) * vS); vec2 q = vP - vec2(0.16, -0.24); float sh = 0.40 * exp(-dot(q, q) * 1.3) * (1.0 - a); return vec4(metal(b_ball, vP * min(1.0, 1.0 / max(l, 1.0)) * (0.55 + 0.45 * l)) * a, a) + vec4(vec3(0.10, 0.11, 0.14) * sh, sh); }
//@move
void keyMove(int i, inout vec2 at, inout vec2 grow) { float w = 0.0; for (int k = 0; k < 4; k++) { vec4 r = uWave[k]; float t = r.z - length(uKeyBox[i].xy - r.xy) / (3.0 * unitPx()); if (r.z < 1.0 && t > 0.0) w += sin(t * 19.0) * exp(-t * 4.0) * r.w; } grow += vec2(w, -w) * 0.09 * uT.w; }
//@keys
const vec3 TINT[5] = vec3[5](#FFFFFF, #9FC2FF, #FFE2B4, #6F9BFF, #FFA79C);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    // A drop: nearly flat on top, steep at its edge, and no crease anywhere.
    vec2 q = k.p / k.b, w = q; if (k.b.x > 2.0 * k.b.y) w.x = sign(q.x) * max(abs(k.p.x) - k.b.x + 1.2 * k.b.y, 0.0) / (1.2 * k.b.y); float f = pow(pow(abs(w.x), 3.0) + pow(abs(w.y), 3.0), 1.0 / 3.0); vec2 e = sign(w) * w * w / vec2(k.b.x > 2.0 * k.b.y ? 1.0 : k.b.x / k.b.y, 1.0), n = e / max(length(e), 1e-4) * min(f, 1.0) * (0.55 + 0.42 * f);
    vec3 T = TINT[k.kind], c = metal(b_ball, n) * T; c = mix(c, vec3(0.90, 0.92, 0.97) * mix(T, vec3(1.0), 0.10), smoothstep(0.0, 0.40, near(k.ink, k.cap)) * 0.90); c *= mix(0.35, 1.0, smoothstep(0.0, 2.6 * uOut.z, -k.d)) * (1.0 + 0.22 * k.hot);
    if (k.kind == 3) c += #3A6BFF * uBoomB.w * (0.25 + 0.2 * sin(uT.x * 22.0));
    return vec4(mix(c, #080A10, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.05 halo=0.30
vec4 halo(Digit k) { float d = glyphAt(k.glyph, k.p / k.cap + vec2(-0.045, 0.070)).x, a = (1.0 - smoothstep(-0.02, 0.22, d)) * 0.17; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 4.0); return vec4(#3B4254 * 0.5 * a, a); }
vec4 digit(Digit k) {
    vec2 q = k.p / k.cap; float d = k.d / k.cap, m = 0.0; vec2 g;
    if (k.gone >= 0.0) { m = smoothstep(0.08, 0.34, k.gone - 0.15 * k.turn / max(k.many - 1.0, 1.0)); float l = length(q); d = mix(d, l - 0.40, m); g = mix(vec2(dFdx(k.d), dFdy(k.d)), q / max(l, 1e-3), m); } else g = vec2(dFdx(k.d), dFdy(k.d));
    float a = fill(d * k.cap); if (a <= 0.0) return vec4(0.0);
    g /= max(length(g), 0.4); float s = 1.0 - sat(-d / mix(0.085, 0.38, m)); vec3 c = metal(b_ball, g * s * (0.35 + 0.65 * s));
    // Black steel: it mirrors the same room, but swallows nearly all of it.
    vec3 steel = #07080C + c * c * 0.030 + vec3(0.30, 0.36, 0.50) * smoothstep(1.6, 2.6, c.g) * 0.35 + #2457F0 * 0.07 * k.fresh * k.fresh; return vec4(mix(steel, c, m), 1.0) * a;
}
//@leave
// Molten: it drops to the floor, spreads, and runs the way the phone is tilted.
void leave(inout Leave l) {
    float U = unitPx(), t = max(l.t - 0.02 - 0.15 * turnOf(l), 0.0), f = min(t / 0.36, 1.0), s = max(t - 0.36, 0.0), base = uPanel.y - uPanel.w + (0.10 + 0.05 * l.seed) * U;
    l.at.y = mix(l.at.y, base, f * f); l.at.x += (uTilt.z * 1.6 * s + (l.seed - 0.5) * 0.30) * s * U * 1.6; l.grow *= vec2(1.0 - 0.10 * f + 2.3 * smoothstep(0.0, 0.18, s), 1.0 + 0.16 * f - 0.86 * smoothstep(0.0, 0.12, s)) * (1.0 - smoothstep(0.42, 0.80, s));
}
//@sprites splash count=184 when=boom life=1.5
VARY vec2 vP; flat VARY float vS;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.25, vec2(1.4, 5.4), 1.7, 3.4, 1.5, P, V, t, h, w)) { gl_Position = GONE; return; }
    // Out, and after a moment back to where they belong.
    float b = smoothstep(0.55, 1.20, t); P = mix(P, uKeyBox[18].xy + vec2((h.w - 0.5) * 1.6 * uKeyBox[18].z, 0.0), b * b); vS = mix(3.5, 15.0, h.w * h.w * h.w) * uOut.z * min(t * 14.0, 1.0) * (1.0 - smoothstep(1.02, 1.22, t));
    float l = 1.0 + 0.22 * length(V) / unitPx() * (1.0 - b) * exp(-t * 3.0); vP = corner() * 1.2; gl_Position = vS < 0.5 ? GONE : streak(P, V, vP, vS / sqrt(l), vS * l);
}
//@frag
vec4 sprite() { float l = length(vP); vec3 c = metal(b_ball, vP * min(1.0, 1.0 / max(l, 1.0)) * (0.60 + 0.40 * l)); return vec4(c, 1.0) * fill((l - 1.0) * vS); }
//@sprites shower count=170 when=party life=2.7
VARY vec2 vP; flat VARY vec4 vS;
//@vert
void main() {
    vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; }
    vS = vec4(mix(3.0, 13.0, h.w * h.w) * uOut.z * (1.0 - smoothstep(2.2, 2.7, uParty.x)), h.z < 0.5 ? #FFFFFF : h.z < 0.75 ? #9FC2FF : #FFD9A0); vP = corner() * 1.2; gl_Position = place(P + vP * vS.x);
}
//@frag
vec4 sprite() { float l = length(vP); return vec4(metal(b_ball, vP * min(1.0, 1.0 / max(l, 1.0)) * (0.60 + 0.40 * l)) * vS.yzw, 1.0) * fill((l - 1.0) * vS.x); }
