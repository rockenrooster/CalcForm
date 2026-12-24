// Party. Balloons for keys, foil balloons for figures, bunting on the wall, and two cannons full of confetti.
//@style name="Party" tagline="It is always somebody's birthday" base=#2B1A78 accent=#FFD23A ink=#FFFFFF dim=#EAE2FF halo=#F01A0C4C panel=#2E1D7A edge=#60FFFFFF onaccent=#2A1400 font=casual weight=700 tracking=0.02
//@type set=geo pen=0.240 track=0.080 change=pop seconds=0.26 leave=own leaving=1.45 slam=1.35 tiny=#FFF3C2 rim=#1A0C48
//@pad shape=own radius=0.9 gap=7 margin=7 sink=1 wide=0.070 flat=-0.120 spring=19 damping=0.16 label=0.38 pen=0.195 hop=1.9 lit=0.15 shadow=0.34 blur=10 drop=9
//@post exposure=1.0 bloom=0.14 threshold=1.4 knee=0.4 radius=0.5 vignette=0.16 grain=0.004 shake=6 bend=0.026 wave=#FFFFFF light=0.16 width=0.16
//@sound key=C4 scale=penta room=small hall=studio wet=0.10 wetbig=0.18 digits="squeak v=.6 d=.7 | pop o=1 v=.3" operator="squeak o=-1 v=.7 d=1 | pop v=.4" function="squeak o=1 v=.5 d=.6" back="squeak n=3 v=.4 d=.5 | pop f=900 at=.03 v=.5" equals="punch f=130 v=.9 | punch f=110 at=.05 v=.7 | horn n=0,2 o=0 at=.06 every=.10 v=.6 d=.5 | flutter count=26 at=.1 d=1 v=.5 | sparkle at=.15 d=1.2 count=36 v=.4 | clap x=5 at=.35 every=.09 j=.02 v=.45 w=.9 from=2 | horn n=4,7 at=.28 every=.12 v=.5 d=.6 from=4" clear="squeak n=0,3,1,4,2 every=.07 v=.4 d=.5 | pop x=6 at=.16 every=.10 f=420 j=.03 v=1 w=.9 | glide n=6 by=.35 d=.9 at=.1 v=.4 | squeak n=6 o=1 at=.5 v=.35 d=1.4" party="horn n=0,2,4,7 every=.11 v=.7 d=.7 w=.6 | clap x=16 at=.3 every=.09 j=.03 v=.5 w=.95 | flutter count=50 d=1.8 at=.1 v=.5 | pop x=12 at=.4 every=.13 j=.05 v=.5 w=.9" no="horn n=0 o=-1 v=.6 d=.8"
//@touch digits="tick .5" operator="click .5" equals="thud 1, thud .7 @45, tick .5 @90, tick .4 @60" clear="tick .8, tick .8 @90, tick .7 @90, tick .5 @90"
//@common
const vec3 NIGHT = #1A0C48;
vec3 gay(float x) { x = fract(x) * 7.0; return x < 1.0 ? #F5304C : x < 2.0 ? #FF8A1E : x < 3.0 ? #FFCB1E : x < 4.0 ? #3CC44A : x < 5.0 ? #2A90F5 : x < 6.0 ? #9B4DF2 : #FF62B4; }
/** A balloon: nearly an ellipse, with its knot below. */
float shapeOwn(vec2 p, vec2 b, float r, float seed) { vec2 q = abs(p) / b; float w = min(b.x, b.y), k = b.x > 2.0 * b.y ? 0.0 : 1.0, l = pow(pow(q.x, 2.7) + pow(q.y, 2.7), 1.0 / 2.7), d = k > 0.5 ? (l - 1.0) * w * mix(1.0, length(p) / max(l * w, 1.0), 0.35) : sdRound(p, b, w); vec2 n = p + vec2(0.0, b.y + 0.040 * w); return min(d, max(abs(n.x) - 0.075 * w + 0.7 * n.y, abs(n.y) - 0.055 * w)); }
/** Rubber or foil lit by a window: colour c, slope n. */
vec3 skin(vec3 c, vec2 n) { vec3 N = normalize(vec3(n * 1.7, 1.0)); float up = dot(N, normalize(vec3(-0.40, 0.75, 0.55))); return c * mix(0.40, 1.10, smoothstep(-0.65, 0.80, up)) + c * 0.28 * smoothstep(0.15, -0.9, n.y) + vec3(1.0) * pow(sat(dot(N, normalize(vec3(-0.36 + uTilt.x * 0.3, 0.60 + uTilt.y * 0.3, 0.80)))), 30.0) * 0.80; }
//@bake hall format=srgb tile=192
// A wall with a soft pattern, two garlands of flags, streamers from the ceiling, and a floor that has seen a party.
void main() {
    vec2 g = ground(), P = ((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy, p = (P - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U, y = p.y / H;
    vec3 c = mix(#4A2BB8, #2A6FD8, smoothstep(0.0, 1.0, y)); c = mix(c, #7A35C8, 0.6 * exp(-dot(vec2(p.x - 0.7, p.y - 0.3), vec2(p.x - 0.7, p.y - 0.3)) * 1.2)); vec2 q = p * 3.4, i = floor(q), f = fract(q) - 0.5; c *= 1.0 + 0.10 * smoothstep(0.24, 0.21, length(f - (hash2(i) - 0.5) * 0.3)); c *= 0.86 + 0.26 * exp(-dot(p - vec2(-0.3, H * 0.8), p - vec2(-0.3, H * 0.8)) * 0.6);
    for (int k = 0; k < 9; k++) { vec4 h = hash4(float(k) + 3.0); float x = -1.05 + 0.26 * float(k) + 0.12 * h.x, len = (0.35 + 0.75 * h.y) * H * (abs(x) < 0.55 ? 0.45 : 0.85), t = H * 1.02 - p.y; if (t > 0.0 && t < len) { float s = sin(t * 19.0 + h.z * 6.0), d = abs(p.x - x - 0.030 * s) - 0.016 * (0.45 + 0.55 * abs(cos(t * 19.0 + h.z * 6.0))); c = mix(c, gay(h.w + float(k) * 0.3) * (0.62 + 0.38 * s), fill(d * U)); } }
    for (int k = 0; k < 2; k++) {
        float z = float(k), sag = 0.16 - 0.05 * z, y0 = H * (0.985 - 0.16 * z), x = p.x + 0.13 * z, line_ = y0 - sag * (1.0 - x * x); float s = 0.185, n = floor(x / s), u = (fract(x / s) - 0.5) * s, yl = y0 - sag * (1.0 - sq((n + 0.5) * s)); vec2 v = vec2(u, yl - p.y); float d = max(abs(v.x) - 0.078 * (1.0 - v.y / 0.17), -v.y);
        c = mix(c, c * 0.62, 0.8 * smoothstep(0.03, 0.0, max(abs(v.x - 0.012) - 0.078 * (1.0 - (v.y - 0.02) / 0.17), 0.02 - v.y))); vec3 F = gay(n * 0.286 + z * 0.4); float dots = smoothstep(0.012, 0.008, length(vec2(abs(v.x) - 0.022, v.y - 0.045))); if (mod(n, 2.0) < 0.5) F = mix(F, vec3(1.0), dots); else F = mix(F, vec3(1.0), 0.8 * step(0.5, fract(v.y * 17.0)) * 0.6); c = mix(c, F * (0.92 - 1.2 * v.y), fill(d * U)); c = mix(c, #FFF2D8, fill((abs(p.y - line_) - 0.005) * U));
    }
    if (p.y < 0.0) { c = mix(#5B2E9E, #371C74, sat(-p.y * 0.5)) * (0.95 + 0.10 * fbm(p * 4.0, 3)); vec2 w = p / 0.095, j = floor(w); vec4 h = vec4(hash2(j), hash2(j + 31.0)); vec2 e = rot(h.x * 6.28) * (fract(w) - 0.3 - 0.4 * h.yz); float d = h.w < 0.5 ? length(e) - 0.14 : max(abs(e.x) - 0.17, abs(e.y) - 0.09); if (h.x < 0.62) c = mix(c, gay(h.w * 5.0) * 0.80, fill(d * 0.095 * U)); c = mix(c, #F7D9FF * 0.5, smoothstep(0.012, 0.008, abs(p.y + 0.012))); }
    o = vec4(sat(c), 1.0);
}
//@main
vec3 world(vec2 P) { return texture(b_hall, (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.006).rgb * (1.0 - 0.70 * behind(P, 0.34)); }
//@sprites balloons count=9 fixed=1 layer=scene
// Balloons on strings, crowding at the sides.
VARY vec2 vQ; flat VARY vec4 vC;
//@vert
void main() {
    float i = float(gl_InstanceID); vec4 h = hash4(i * 3.0 + 9.0); float U = unitPx(), s = (0.105 + 0.045 * h.z) * U, side = mod(i, 2.0) < 0.5 ? -1.0 : 1.0; vec2 g = ground(), at = vec2(uPanel.x + side * (0.98 - 0.30 * h.x) * uPanel.z, g.y + (0.18 + 0.23 * i * 0.5 + 0.1 * h.y) * U);
    at += vec2(sin(uT.z * (0.4 + 0.3 * h.w) + h.x * 9.0) * 0.030, sin(uT.z * (0.5 + 0.2 * h.x) + h.y * 9.0) * 0.024) * U + uTilt.xy * (6.0 + 14.0 * h.z) * uOut.z + vec2(0.0, 0.05 * U * uBoom.z * wobble(uBoom.x, 9.0, 2.5) * h.w); float hide = behind(at, 0.15);
    vec2 c = corner(); vQ = vec2(c.x * 1.1, c.y > 0.0 ? 1.15 : -3.6); vC = vec4(gay(i * 0.286 + 0.1), 1.0 - 0.80 * hide); gl_Position = place(at + vQ * s);
}
//@frag
vec4 sprite() {
    vec2 q = vQ; float px = 0.12 * unitPx(), l = length(q * vec2(1.10, 0.96) * (1.0 + 0.10 * max(-q.y, 0.0))), d = l - 1.0, a = fill(d * px), y = -q.y - 1.0; vec4 r = vec4(0.0); if (y > 0.0) r = vec4(vec3(0.85), 1.0) * 0.45 * fill((abs(q.x - 0.10 * sin(y * 3.0 + uT.z)) - 0.012) * px) * smoothstep(2.6, 1.6, y);
    float kn = max(abs(q.x) - 0.10 + 0.6 * (q.y + 1.06), abs(q.y + 1.08) - 0.07); r = mix(r, vec4(vC.rgb * 0.6, 1.0), fill(kn * px)); return mix(r, vec4(skin(vC.rgb, q * l), 1.0), a) * vC.a;
}
//@move
// They bump into each other.
void keyMove(int i, inout vec2 at, inout vec2 grow) {
    float w = 0.0; for (int k = 0; k < 4; k++) { vec4 r = uWave[k]; float t = r.z - length(uKeyBox[i].xy - r.xy) / (3.0 * unitPx()); if (r.z < 1.0 && t > 0.0) w += sin(t * 14.0) * exp(-t * 3.0) * r.w; }
    float s = hash1(float(i) * 3.7); at += vec2(sin(s * 40.0 + w * 3.0), cos(s * 70.0)) * w * 6.0 * uOut.z * uT.w; grow += vec2(w, -w) * 0.07 * uT.w;
}
//@keys
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    vec3 C = k.kind == 3 ? #F5304C : k.kind == 1 ? #FF8A1E : k.kind == 2 ? #9B4DF2 : k.kind == 4 ? #FF62B4 : gay(k.id % 3 == 1 ? 0.64 : k.id % 3 == 2 ? 0.50 : 0.36);      // one colour a column
    vec2 q = k.p / k.b; if (k.b.x > 2.0 * k.b.y) q.x = sign(q.x) * max(abs(k.p.x) - k.b.x + k.b.y, 0.0) / k.b.y; float l = min(length(q), 1.0); vec3 c = skin(C, q * l) * (1.0 + 0.30 * k.hot);
    c *= mix(0.60, 1.0, smoothstep(0.0, 3.0 * uOut.z, -k.d)); vec2 w = (k.p - vec2(-k.b.x + k.b.y * 0.80, k.b.y * 0.46)) * rot(-0.5) / vec2(k.b.y * 0.26, k.b.y * 0.11); c += vec3(0.65) * smoothstep(1.0, 0.5, length(w));
    float e = max(0.105 * k.cap, 2.4 * uOut.z); c = mix(c, NIGHT, fill(k.ink - e)); return vec4(mix(c, vec3(1.0), fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.12 halo=0.28
vec4 halo(Digit k) { float d = glyphAt(k.glyph, k.p / k.cap + vec2(-0.035, 0.065)).x, a = (1.0 - smoothstep(0.02, 0.26, d)) * 0.62; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 4.0); return vec4(#0E0530 * a, a); }
vec4 digit(Digit k) {
    float edge = max(0.080 * k.cap, 1.4); vec3 F = k.seed < 0.30 ? #FFD34A : k.seed < 0.55 ? #FF9FC8 : k.seed < 0.78 ? #8FE9FF : #E4E9F6;
    if (k.gone >= 0.0 && k.seed < 0.5) {
        // This one bursts.
        float T = popAt(k.turn, k.many), t = k.gone - T; if (t > 0.0) { float r = length(k.p) / k.cap, a = atan(k.p.y, k.p.x), n = hash1(floor(a * 2.4 + k.seed * 9.0) + k.seed * 71.0), d = max(abs(r - (0.30 + 2.2 * t) * (0.7 + 0.5 * n)) - 0.075 * (1.0 - t / 0.22), (abs(fract(a * 2.4 + k.seed * 9.0) - 0.5) - 0.30) * r * 0.4); return vec4(F, 1.0) * fill(d * k.cap); }
    }
    float a = fill(k.d - edge); if (a <= 0.0) return vec4(0.0);
    vec2 g = vec2(dFdx(k.d), dFdy(k.d)); g /= max(length(g), 0.4); float s = 1.0 - sat(-k.d / (0.118 * k.cap)), x = k.p.x / k.cap, y = k.p.y / k.cap;
    // Foil: blown up tight, creased along the seam.
    float crease = sin((x * g.y - y * g.x) * 70.0 + k.seed * 20.0) * smoothstep(0.45, 1.0, s); vec3 c = skin(F, g * s * 0.95 + vec2(g.y, -g.x) * crease * 0.22); c = max(c, F * 0.62) + vec3(0.35) * k.fresh * k.fresh;
    return vec4(mix(NIGHT, c, fill(k.d)), 1.0) * a;
}
//@leave
// Half of them burst, the others have lost their knot and race about until the air is out.
void leave(inout Leave l) {
    float U = unitPx();
    if (l.seed < 0.5) { float T = popAt(l.i, l.n), x = sat(l.t / T); l.grow *= 1.0 + 0.45 * x * x + 0.05 * sin(l.t * 40.0) * x; l.fade *= step(l.t, T + 0.22); return; }
    float t = max(l.t - 0.10 - 0.18 * turnOf(l), 0.0), a = l.seed * 40.0 + t * (9.0 + 5.0 * l.seed); l.at += vec2(sin(a) - sin(l.seed * 40.0), 0.6 * (cos(l.seed * 40.0) - cos(a))) * 0.34 * U * smoothstep(0.0, 0.3, t) + vec2((l.seed - 0.75) * 2.4 * t * t, 1.0 * t + 0.9 * t * t) * U;
    l.turn = t * 11.0 * (l.seed > 0.75 ? 1.0 : -1.0); l.grow *= 1.0 - 0.62 * smoothstep(0.0, 1.0, t); l.fade *= 1.0 - smoothstep(1.05, 1.25, t);
}
//@sprites cannons count=336 when=boom life=1.9
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vK;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float id = float(gl_InstanceID) + boomOf(slot) * 13.7, U = unitPx(), side = ((gl_InstanceID >> 3) & 1) == 0 ? -1.0 : 1.0; vec4 h = hash4(id), g = hash4(id + 0.41); float t = r.z - 0.04 * g.x;
    if (t < 0.0 || t > 1.85 || h.x > 0.30 + 0.70 * r.w) { gl_Position = GONE; return; }
    // From both edges, where the keys begin, inwards and up.
    float a = 0.30 + 0.62 * h.y, v = (2.6 + 5.4 * h.z) * (0.76 + 0.40 * r.w) * U; vec2 from = vec2(uPanel.x + side * (uPanel.z + 0.03 * U), uPanel.y - uPanel.w - 0.12 * U), P = from + thrown(vec2(-side * sin(a), cos(a)) * v, 2.5, 1.7 * U, t) + vec2(sin(t * (4.0 + 5.0 * h.w) + g.y * 6.28) * 0.05 * U * min(t * 2.0, 1.0), 0.0);
    float turn = cos(t * (7.0 + 10.0 * g.x) + g.y * 6.28), s = mix(5.0, 10.5, g.z) * uOut.z * min(t * 20.0, 1.0) * (1.0 - smoothstep(1.5, 1.85, t)); vP = corner(); vC = vec4(gay(g.w * 5.0) * (turn > 0.0 ? 1.0 : 0.62), 1.0); vK = vec2(floor(h.w * 3.0), s);
    gl_Position = place(P + rot(g.y * 6.28 + t * (g.x - 0.5) * 8.0) * (vP * s * vec2(max(abs(turn), 0.14), vK.x > 1.5 ? 1.7 : 1.0)));
}
//@frag
vec4 sprite() { float d = vK.x < 0.5 ? length(vP) - 0.95 : vK.x < 1.5 ? sdStar(vP * 1.05, 0.95, 5, 2.7) : max(abs(vP.x), abs(vP.y)) - 0.95; return vC * fill(d * vK.y); }
//@sprites ribbons count=48 when=boom life=1.6
// Paper streamers, still curled from the roll.
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float id = float(gl_InstanceID) + boomOf(slot) * 5.3, U = unitPx(), side = ((gl_InstanceID >> 3) & 1) == 0 ? -1.0 : 1.0; vec4 h = hash4(id); float t = r.z; if (t > 1.55 || h.x > 0.1 + 0.9 * r.w) { gl_Position = GONE; return; }
    float a = 0.35 + 0.6 * h.y; vec2 v = vec2(-side * sin(a), cos(a)) * (3.4 + 3.0 * h.z) * U, from = vec2(uPanel.x + side * uPanel.z, uPanel.y - uPanel.w - 0.12 * U), P = from + thrown(v, 2.1, 1.9 * U, t), V = v * exp(-2.1 * t) - vec2(0.0, 0.9 * U * (1.0 - exp(-2.1 * t)));
    vP = corner(); vC = vec4(gay(h.w * 5.0), h.w * 6.28 - t * 12.0); gl_Position = streak(P, V, vP, 0.060 * U, 0.22 * U * min(t * 8.0, 1.0));
}
//@frag
vec4 sprite() { float s = sin(vP.y * 9.0 + vC.w), w = 0.16 * (0.35 + 0.65 * abs(cos(vP.y * 9.0 + vC.w))), d = abs(vP.x - 0.62 * s) - w; return vec4(vC.rgb * (0.70 + 0.35 * s), 1.0) * fill(d * 0.060 * unitPx()) * smoothstep(1.0, 0.92, abs(vP.y)); }
