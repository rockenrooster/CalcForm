// Paper. A pop-up book: hills, trees and houses of card, one sheet behind the other. = makes the whole page fold up anew.
//@style name="Paper" tagline="A pop-up book of numbers" light=1 base=#F3E7D3 accent=#BF3F2B ink=#2A2320 dim=#5A4A40 halo=#F2FBF4E6 panel=#FBF3E4 edge=#402A2320 onaccent=#FFFFFF font=serif weight=600 tracking=0.01
//@type set=didone pen=0.220 thin=0.125 track=0.10 change=flip seconds=0.30 leave=own leaving=1.30 slam=0.9 tiny=#2A2320 rim=#FBF4E6
//@pad shape=round radius=0.30 gap=9 margin=4 sink=4 wide=-0.01 flat=-0.02 spring=30 damping=0.42 label=0.42 pen=0.175 thin=0.10 set=didone hop=1.5 lit=0 shadow=0.50 blur=8 drop=7
//@post exposure=1.0 bloom=0.05 threshold=1.6 knee=0.4 radius=0.4 vignette=0.12 grain=0.004 shake=4 bend=0.014
//@sound key=C4 scale=penta room=small hall=studio wet=0.08 wetbig=0.15 digits="flap v=.9 | tapeclick v=.4" operator="flap v=1 | snap v=.5" function="rustle d=.16 v=.7 | tapeclick v=.4" back="rustle d=.22 v=.8 | flap at=.05 v=.4" equals="rustle d=.4 v=.9 | flap x=7 at=.02 every=.055 j=.012 v=.9 w=.9 | snap x=5 at=.1 every=.07 rise=1 v=.6 w=.8 | kalimba n=0,2,4,5 at=.08 every=.07 v=.8 w=.6 | thump f=95 at=.04 v=.7" clear="rustle d=.45 v=1.1 | rustle at=.16 d=.4 v=1 | whoosh f=500 to=1600 at=.42 d=.4 v=.6 follow=0 | thump f=150 at=.92 v=.5" party="flap x=20 every=.055 j=.02 v=.8 w=.95 | kalimba n=0,2,4,5,7,9 every=.08 v=.8 w=.7 | rustle d=1.5 at=.2 v=.6" no="flap v=.7 | flap at=.12 v=.7"
//@touch digits="tick .5, tick .25 @25" operator="click .5" equals="tick .6, tick .6 @55, click .8 @50, tick .5 @60, tick .4 @60" clear="tick .6, tick .7 @60, tick .7 @60, tick .4 @160"
//@common
const vec3 INKY = #2A2320;
/** Fibres and light on a sheet of card. */
float card(vec2 P) { return 0.955 + 0.09 * texture(uFbm, P / (150.0 * uOut.z)).r; }
/** The page folds up after = : how far sheet k has risen, 0 flat .. 1 stands, with a swing at the end. */
float risen(float k) { float t = uBoom.x - 0.05 - 0.055 * k; return t < 0.0 || uBoom.x > 1.4 ? 1.0 : 1.0 - 0.55 * exp(-t * 7.0) * cos(t * 17.0) * uBoom.z * uT.w; }
//@bake sheets size=screen scale=0.9 format=rgba8 tile=192
// Cut-outs, far to near, one a channel: r mountains, g hills with firs, b village, a grass and flowers in front.
float fir(vec2 q, float h) { float d = 9.0; for (int i = 0; i < 3; i++) { float y0 = h * (0.16 + 0.24 * float(i)), w = h * (0.30 - 0.065 * float(i)), t = (q.y - y0) / (h * 0.40); d = min(d, max(abs(q.x) - w * (1.0 - t), max(-t, t - 1.0) * h * 0.40)); } return min(d, max(abs(q.x) - h * 0.035, abs(q.y - h * 0.08) - h * 0.10)); }
float house(vec2 q, float w, float h) { float d = max(abs(q.x) - w, abs(q.y - h * 0.5) - h * 0.5); d = min(d, max(abs(q.x) * 0.75 + (q.y - h - w * 0.86) * 0.66, h - q.y)); d = min(d, max(abs(q.x - w * 0.5) - w * 0.13, abs(q.y - h - w * 0.55) - w * 0.45)); vec2 u = vec2(abs(q.x) - w * 0.48, q.y - h * 0.58); return max(d, -(max(abs(u.x), abs(u.y)) - w * 0.17)); }
void main() {
    vec2 p = (((bakeUv() - 0.5) / 0.94 + 0.5) * uOut.xy - ground()) / unitPx(); float U = unitPx(), x = p.x, y = p.y; vec4 d;
    d.r = y - (0.40 + 0.20 * abs(fract(x * 0.9 + 0.35) * 2.0 - 1.0) + 0.10 * abs(fract(x * 2.3 + 0.1) * 2.0 - 1.0) + 0.02 * sin(x * 30.0) * 0.0);
    d.g = y - (0.255 + 0.075 * sin(x * 2.7 + 0.8)); for (int i = 0; i < 11; i++) { vec4 h = hash4(float(i) + 3.0); float a = -1.05 + 0.21 * float(i) + 0.08 * h.x; d.g = min(d.g, fir(vec2(x - a, y - (0.240 + 0.075 * sin(a * 2.7 + 0.8))), 0.13 + 0.09 * h.y)); }
    d.b = y - (0.125 + 0.050 * sin(x * 3.3 + 3.9)); for (int i = 0; i < 6; i++) { vec4 h = hash4(float(i) + 40.0); float a = -0.92 + 0.36 * float(i) + 0.08 * h.x; vec2 q = vec2(x - a, y - (0.115 + 0.050 * sin(a * 3.3 + 3.9))); d.b = min(d.b, i % 3 == 1 ? length(q - vec2(0.0, 0.14)) - 0.075 : house(q, 0.060 + 0.02 * h.y, 0.075 + 0.03 * h.z)); if (i % 3 == 1) d.b = min(d.b, max(abs(q.x) - 0.010, abs(q.y - 0.05) - 0.06)); }
    d.a = y - (0.012 + 0.020 * sin(x * 4.1 + 1.0)); { float k = x / 0.034, i = floor(k); vec4 h = hash4(i + 90.0); vec2 q = vec2((fract(k) - 0.5) * 0.034, y - 0.01 - 0.020 * sin(x * 4.1 + 1.0)); d.a = min(d.a, abs(q.x + 0.25 * q.y * (h.y - 0.5)) - 0.008 * (1.0 - q.y / (0.030 + 0.045 * h.x))); if (h.z > 0.80) d.a = min(d.a, length(q - vec2(0.0, 0.085)) - 0.0145); }
    o = sat(0.5 - d * U / 9.0 / uOut.z * 2.5);
}
//@frame
vec4 up = vec4(risen(0.0), risen(1.0), risen(2.0), risen(3.0));
//@main
/** How much of sheet c (a channel of the cut-outs) is here, at the parallax z, standing up as far as k. */
float cut(vec2 P, vec4 c, float z, float k, vec2 off) { vec2 g = ground(), Q = P - off; Q.y = g.y + (Q.y - g.y) / max(k, 0.2); return dot(texture(b_sheets, (Q / uOut.xy - 0.5) * 0.94 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * z), c); }
float edge_(float t) { return sat(0.5 + (t - 0.5) * 9.0 * uOut.z / 2.5 / uPx); }
vec3 world(vec2 P) {
    vec2 g = ground(); float U = unitPx(), H = uOut.y - g.y, y = (P.y - g.y) / H, dp = uOut.z, light = card(P); vec3 c;
    if (inPad(P) > 0.5) { c = mix(#E9D6B6, #D9C29E, sat(-y * 1.1)) * card(P + 99.0); float fold = abs(P.x - uPanel.x) / dp; return c * (1.0 - 0.10 * exp(-fold / 9.0)) * (P.y < g.y ? 1.0 - 0.30 * exp((P.y - g.y) / (9.0 * dp)) : 1.0); }
    // The sky: three sheets with wavy edges, a sun, clouds hung on threads.
    c = mix(#8FD0DA, #BFE4DC, step(P.y, g.y + H * 0.80 + 0.018 * U * sin(P.x / U * 7.0))); c = mix(c, #E8F1DF, step(P.y, g.y + H * 0.56 + 0.022 * U * sin(P.x / U * 6.0 + 2.0)));
    vec2 s = (P - g) / U - vec2(-0.56, H / U * 0.83) - uTilt.xy * 0.010; float sun = length(s) - 0.155, rays = max(length(s) - 0.225 + 0.045 * step(0.5, fract(atan(s.y, s.x) / TAU * 14.0 + uT.z * 0.01)), 0.0); c = mix(c, #F7C948, fill(rays * U)); c *= 1.0 - 0.16 * smoothstep(0.035, 0.0, sun + 0.004) * step(0.0, sun); c = mix(c, #F5A83B, fill(sun * U));
    vec2 sh = vec2(3.0, -4.5) * dp; float a, w;
    a = cut(P, vec4(1.0, 0.0, 0.0, 0.0), 0.004, up.x, vec2(0.0)); w = cut(P, vec4(1.0, 0.0, 0.0, 0.0), 0.004, up.x, sh); c *= 1.0 - 0.20 * w; c = mix(c, #9CC3B8 * light, edge_(a));
    a = cut(P, vec4(0.0, 1.0, 0.0, 0.0), 0.008, up.y, vec2(0.0)); w = cut(P, vec4(0.0, 1.0, 0.0, 0.0), 0.008, up.y, sh); c *= 1.0 - 0.24 * w; c = mix(c, #5E9C86 * light, edge_(a));
    a = cut(P, vec4(0.0, 0.0, 1.0, 0.0), 0.012, up.z, vec2(0.0)); w = cut(P, vec4(0.0, 0.0, 1.0, 0.0), 0.012, up.z, sh); c *= 1.0 - 0.26 * w; c = mix(c, #E9825A * light, edge_(a));
    a = cut(P, vec4(0.0, 0.0, 0.0, 1.0), 0.016, up.w, vec2(0.0)); w = cut(P, vec4(0.0, 0.0, 0.0, 1.0), 0.016, up.w, sh); c *= 1.0 - 0.26 * w; c = mix(c, #3E7D55 * light, edge_(a));
    // The number stands on a sheet of its own.
    vec2 q = P - uFig.xy; vec2 b = uFig.zw + vec2(17.0, 15.0) * dp; float d = sdRound(q, b, 7.0 * dp) + (texture(uFbm, P / (90.0 * dp)).r - 0.5) * 1.6 * dp, m = step(0.5, uFigB.y); c *= 1.0 - 0.30 * m * smoothstep(9.0, -3.0, (sdRound(q - vec2(2.0, -5.0) * dp, b, 7.0 * dp)) / dp); return mix(c, #FDF6E8 * light, fill(d) * m);
}
//@sprites clouds count=4 fixed=1 layer=scene
VARY vec2 vQ; flat VARY float vS;
//@vert
void main() {
    float i = float(gl_InstanceID), U = unitPx(); vec4 h = hash4(i + 20.0); vec2 g = ground(), at = vec2(uPanel.x + (-0.80 + 0.52 * i + 0.10 * h.x) * uPanel.z, uOut.y - (0.24 + 0.20 * h.y) * U); at.x += (0.020 * sin(uT.z * 0.35 + i * 2.0) + 0.05 * uBoom.z * wobble(uBoom.x, 7.0, 2.0)) * U; at += uTilt.xy * 12.0 * h.z * uOut.z; if (behind(at, 0.12) > 0.05) { gl_Position = GONE; return; }
    vS = (0.10 + 0.06 * h.w) * U; vec2 c = corner(); vQ = vec2(c.x * 1.35, c.y > 0.0 ? 6.0 : -1.0); gl_Position = place(at + vQ * vS);
}
//@frag
float puff_(vec2 q) { return max(min(min(length(q - vec2(-0.50, 0.0)) - 0.42, length(q - vec2(0.05, 0.22)) - 0.58), length(q - vec2(0.62, 0.02)) - 0.40), -q.y - 0.36); }
vec4 sprite() { vec2 q = vQ; float d = puff_(q), a = fill(d * vS), s = smoothstep(0.10, -0.06, puff_(q - vec2(0.05, -0.09))) * 0.22, t = fill((abs(q.x - 0.05) - 0.010) * vS) * step(0.6, q.y); vec4 r = vec4(0.0, 0.0, 0.0, s) * (1.0 - a); r += vec4(#FFFDF6 * (0.95 + 0.05 * q.y), 1.0) * a; return mix(r, vec4(#7A6A5A * 0.55, 0.55), t * (1.0 - a)); }
//@move
void keyMove(int i, inout vec2 at, inout vec2 grow) { float t = uBoom.x - length(uKeyBox[i].xy - uKeyBox[18].xy) / (4.5 * unitPx()); if (t > 0.0 && t < 0.9) grow.y *= 1.0 - 0.30 * exp(-t * 7.0) * cos(t * 17.0) * uBoom.z * uT.w; }
//@keys
const vec3 CARD[5] = vec3[5](#FBF3E2, #F6C85B, #9FD3C6, #C23A24, #F29B8C);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    // Two sheets, the upper one a little smaller, folded along its lower edge.
    float dp = uOut.z; vec3 C = CARD[k.kind]; float g = card(k.P + k.seed * 400.0), wave_ = (texture(uFbm, k.P / (70.0 * dp)).r - 0.5) * 1.1 * dp, d2 = sdRound(k.p - vec2(0.0, 1.5 * dp), k.b - vec2(4.0, 4.0) * dp, k.r * 0.8) + wave_;
    vec3 c = C * 0.76 * g; c *= 1.0 - 0.28 * smoothstep(4.0 * dp, -1.0 * dp, sdRound(k.p - vec2(1.5, -2.0) * dp, k.b - vec2(4.0, 4.0) * dp, k.r * 0.8)); vec3 t = C * g * (1.0 + 0.030 * k.p.y / k.b.y); float f = k.p.y + k.b.y * 0.72; t *= 1.0 - 0.10 * exp(-abs(f) / (1.2 * dp)) + 0.05 * exp(-abs(f - 1.8 * dp) / dp); c = mix(c, t, fill(d2)); c *= 1.0 + 0.12 * k.hot;
    vec3 S = k.kind == 3 ? #FFFFFF : INKY; if (k.kind == 3) c *= 0.86; return vec4(mix(c, S, fill(k.ink)), 1.0) * fill(k.d + wave_ * 0.5);
}
//@bake ball size=512x512 format=rgba8 mips=1
// Four sheets of paper crumpled into balls, a figure high each: r how far to the edge, g light, b what is left of the ink in the folds.
void main() {
    vec2 u = bakeUv() * 2.0, id = floor(u), q = fract(u) - 0.5; float seed = 0.13 + 0.25 * (id.x + 2.0 * id.y), l = length(q), a = atan(q.y, q.x), R = 0.36 + 0.030 * sin(a * 5.0 + seed * 9.0) + 0.022 * sin(a * 9.0 + seed * 20.0);
    vec2 v = cells(q * 5.5 + seed * 9.0); float f = (0.55 + 0.45 * fract(v.y * 7.0) + 0.16 * (q.y - q.x) / 0.36) * smoothstep(0.0, 0.05, v.x + 0.03);
    o = vec4(sat(0.5 + (l - R) * 2.5), sat(f * 0.75), 0.55 * smoothstep(0.06, 0.02, abs(sin(q.x * 9.0 + v.y * 8.0)) * 0.3) * step(0.62, v.y), 1.0);
}
//@digits reach=0.04 halo=0.22
vec4 halo(Digit k) { float d = glyphAt(k.glyph, k.p / k.cap + vec2(-0.022, 0.038)).x, a = (1.0 - smoothstep(-0.02, 0.075, d)) * 0.34 * smoothstep(0.55, 0.40, k.fresh);      // not while the card still turns
    if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 4.0); return vec4(#5A4632 * 0.4 * a, a); }
vec4 digit(Digit k) {
    vec2 q = k.p / k.cap; float d = k.d; vec3 c = INKY * (0.80 + 0.35 * card(k.P) * (0.9 + 0.2 * q.y));
    if (k.gone >= 0.0) {
        // Crumpled into a ball of paper.
        float m = smoothstep(0.02, 0.30, k.gone - 0.10 * k.turn / max(k.many - 1.0, 1.0)), which = floor(k.seed * 3.99); vec4 b = texture(b_ball, (clamp(q, -0.49, 0.49) + 0.5 + vec2(mod(which, 2.0), floor(which * 0.5))) * 0.5);
        d = mix(k.d, (b.r - 0.5) * 0.4 * k.cap, m); c = mix(c, #FDF6E8 * (b.g / 0.75), smoothstep(0.35, 0.9, m)); c = mix(c, INKY, b.b * m);
    }
    c = mix(c, #E4573D, 0.16 * k.fresh * k.fresh); return vec4(c, 1.0) * fill(d);
}
//@leave
// Crumpled, and tossed over the shoulder.
void leave(inout Leave l) {
    float U = unitPx(), t = max(l.t - 0.10 * turnOf(l), 0.0), m = smoothstep(0.05, 0.34, t), g = max(t - 0.36, 0.0); vec2 mid = vec2(uWas.x, uWas.y);
    l.at += vec2((l.seed - 0.72) * 2.3 * g, 2.3 * g - 5.6 * g * g) * U; l.at.x += sin(t * 44.0) * 0.010 * U * m * step(g, 0.0); l.turn = (l.seed - 0.5) * 1.2 * m + (l.seed - 0.5) * 16.0 * g; l.fade *= step(-l.cap, l.at.y);
}
//@sprites scraps count=184 when=boom life=1.7
// Snippets of coloured paper from between the pages.
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vK;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.05, vec2(1.8, 5.4), 1.9, 2.4, 1.7, P, V, t, h, w)) { gl_Position = GONE; return; }
    float turn = cos(t * (6.0 + 8.0 * h.z) + h.w * 6.28), s = mix(5.0, 11.0, h.w) * uOut.z * min(t * 14.0, 1.0) * (1.0 - smoothstep(1.35, 1.7, t)); int k = int(h.w * 4.99); P.x += sin(t * 6.0 + h.y * 20.0) * 0.04 * unitPx() * min(t, 1.0);
    vP = corner(); vC = vec4((k == 0 ? #E4573D : k == 1 ? #F6C85B : k == 2 ? #5E9C86 : k == 3 ? #8FD0DA : #FFFDF6) * (turn > 0.0 ? 1.0 : 0.78), h.y); vK = vec2(floor(h.z * 3.0), s); gl_Position = place(P + rot(h.y * 6.28 + (h.z - 0.5) * 9.0 * t) * (vP * s * vec2(1.0, max(abs(turn), 0.16))));
}
//@frag
vec4 sprite() { float d = vK.x < 0.5 ? max(abs(vP.x) - 0.95 + 0.45 * (vP.y + 0.95), abs(vP.y) - 0.95) : vK.x < 1.5 ? sdHeart(vP * vec2(0.62, 0.58) + vec2(0.0, 0.02)) * 1.5 : length(vP) - 0.92; return vec4(vC.rgb, 1.0) * fill(d * vK.y); }
