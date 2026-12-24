// Plasma. The keypad lies inside a plasma globe. Its arcs reach for every finger, and with = all of them meet and discharge.
//@style name="Plasma" tagline="Touch the lightning" base=#090413 accent=#C08BFF ink=#F6F0FF dim=#CFC2E6 halo=#F007030F panel=#160B28 edge=#50C08BFF onaccent=#1A0632 font=sans-serif-light weight=500 tracking=0.05
//@type set=geo pen=0.150 track=0.13 condense=1.02 change=melt seconds=0.22 leave=own leaving=1.10 pieces=6x8 jag=1 slam=1 tiny=#F6F0FF rim=#07030F
//@pad shape=super radius=0.9 gap=9 margin=4 sink=2 wide=0.02 flat=-0.04 spring=34 damping=0.4 label=0.38 pen=0.135 hop=1.0 lit=0.55 shadow=0
//@post exposure=1.0 bloom=0.70 threshold=0.85 knee=0.5 radius=0.72 vignette=0.22 grain=0.012 shake=8 bend=0.034 wave=#C9A0FF light=0.75 width=0.09
//@sound key=F3 scale=sus room=studio hall=hall wet=0.14 wetbig=0.26 digits="zap rough=.4 v=.45 d=.10 | sine v=.5 d=.18 | crackle count=5 d=.12 v=.5" operator="zap rough=.7 v=.6 d=.16 | sine o=-1 v=.7 d=.25" function="sine o=1 v=.4 d=.12 | crackle count=6 d=.14 v=.6" back="glide by=.5 d=.16 v=.5 | crackle count=4 d=.1 v=.4" equals="glide n=0 o=-1 by=4 d=.16 v=.5 peak=.9 | zap rough=1 at=.12 v=1 d=.4 | noise hp=700 lp=9000 at=.12 d=.25 v=.7 | crackle count=70 at=.14 d=.9 v=.9 fade=.3 | boom f=55 at=.12 v=.7 d=1.1 | sine n=0,2,4 at=.14 v=.4 d=.8 from=1 | zap x=4 at=.32 every=.11 j=.04 v=.4 d=.12 from=3" clear="zap x=6 every=.09 j=.03 v=.5 d=.12 | crackle count=60 d=.8 v=.8 | glide n=4 by=.15 d=.8 v=.4" party="zap x=10 every=.13 j=.04 v=.5 d=.2 | crackle count=140 d=2 v=.8 | sine n=0,2,4,7,9,11 every=.12 v=.5 d=.5 | boom f=50 v=.7 d=1.6" no="zap rough=1 n=0 o=-1 v=.5 d=.14 | zap rough=1 n=0 o=-1 at=.15 v=.5 d=.14"
//@touch digits="tick .5, tick .2 @25" operator="click .5, tick .3 @30" equals="rise .4, click 1 @5, spin .7 @20, tick .4 @90" clear="spin .5, tick .5 @130, tick .4 @90, tick .3 @80"
//@common
const vec3 VIO = #8A3CFF;
/** The electrode: behind the = key. */
vec2 core() { return uKeyBox[18].xy; }
/** A place along an arc from A to B, v 0..1: it wanders, and never the same way twice. */
vec2 bent(vec2 A, vec2 B, float v, float s, float amp) { vec2 d = B - A, n = vec2(-d.y, d.x); float t = uT.x; return A + d * v + n * ((vnoise(vec2(v * 2.6 + s * 7.0, t * 1.3 + s)) - 0.5) * 0.62 + (vnoise(vec2(v * 8.0 - s * 3.0, t * 3.1 + s)) - 0.5) * 0.20 + (vnoise(vec2(v * 23.0, t * 9.0 + s * 5.0)) - 0.5) * 0.055) * sin(min(v * 1.02, 1.0) * PI * 0.94 + 0.03) * amp; }
//@back scale=0.25
// The gas around the electrode, and the glass of the globe.
vec4 back(vec2 P) {
    float U = unitPx(), t = uT.z; vec2 p = (P - core()) / U; float r = length(p), n = texture(uFbm, p * 0.22 + vec2(t * 0.006, -t * 0.009)).r * 0.6 + texture(uFbm, p * 0.55 - vec2(t * 0.010, 0.0)).g * 0.4;
    vec3 c = mix(#5A1FD0, #1A0A48, smoothstep(0.0, 1.9, r)) * (0.10 + 0.42 * smoothstep(0.30, 0.75, n)) * exp(-r * 0.42) + #FF5FD8 * 0.055 / (r * r + 0.12) * (0.75 + 0.6 * uAccent.w + 1.6 * uFlash.x + 0.8 * uBoomB.w);
    float R = 3.05, g = exp(-sq((r - R) / 0.030)) * 0.35 + exp(-max(R - r, 0.0) / 0.16) * step(r, R) * 0.14; vec2 d = p / max(r, 1e-3); c += mix(#7A5BFF, #FF7AE0, 0.5 + 0.5 * d.x) * g * (0.5 + 0.5 * d.y); if (r > R) c *= 0.45; return vec4(c, 1.0);
}
//@main lively=1
vec3 world(vec2 P) { return (#060210 + texture(uBack, P / uOut.xy).rgb) * (1.0 - 0.86 * behind(P, 0.30)); }
//@common
#ifdef VERTEX
/** One piece of an arc: k of n from A to B, w dp to each side; q how far across (dp) and along (0..1). Neighbours share their corners: no gaps where it bends. */
vec4 piece(vec2 A, vec2 B, int k, int n, float s, float amp, float w, out vec2 q) { float e = 1.0 / float(n), v = (float(k) + corner().y * 0.5 + 0.5) * e; vec2 d = bent(A, B, min(v + e, 1.0), s, amp) - bent(A, B, max(v - e, 0.0), s, amp), c = corner(); d /= max(length(d), 1e-3); q = vec2(c.x * w, v); return place(bent(A, B, v, s, amp) + vec2(-d.y, d.x) * c.x * w * uOut.z); }
#endif
vec3 glow_(float d, float w, vec3 c) { float g = max(1.0 - d / w, 0.0); return vec3(1.0, 0.92, 1.0) * 1.5 * exp(-d * d * 0.9) + c * (0.95 * exp(-d / 3.2) + 0.22 * g * g); }
//@sprites arcs count=160 fixed=1 layer=scene blend=add
// Ten arcs that always burn, from the electrode to the glass.
VARY vec2 vQ; flat VARY vec4 vC;
//@vert
void main() {
    int j = gl_InstanceID / 16, k = gl_InstanceID % 16; float s = float(j) * 1.37 + 0.5, t = uT.z, U = unitPx(), a = (float(j) + 0.5) / 10.0 * 2.5 - 1.25 + 0.30 * sin(t * 0.23 + s * 5.0) + 0.16 * sin(t * 0.61 + s * 9.0); vec2 A = core() + vec2((float(j) - 4.5) * 0.12, 0.05) * U, B = core() + vec2(sin(a), cos(a)) * 3.0 * U; if (beside()) B = core() + vec2(sin(a * 2.4), cos(a * 2.4)) * 2.4 * U;
    vec4 o_ = piece(A, B, k, 16, s, 0.50, 13.0, vQ); vec2 at_ = bent(A, B, vQ.y, s, 0.50); float beat = 0.55 + 0.45 * sin(t * (1.1 + 0.3 * float(j)) + s * 3.0); vC = vec4(mix(VIO, #FF5FD0, vQ.y * 0.8), (0.30 + 0.55 * beat + 0.5 * uAccent.w) * (1.0 - 0.92 * behind(at_, 0.16)) * (1.0 - 0.55 * smoothstep(0.55, 1.0, vQ.y)));
    gl_Position = o_;
}
//@frag
vec4 sprite() { return vec4(glow_(abs(vQ.x), 13.0, vC.rgb) * vC.a * 0.8, 0.0); }
//@sprites reach count=336 fixed=1 when=tap life=0.60 blend=add
// Where a finger lands, arcs come to meet it.
VARY vec2 vQ; flat VARY vec4 vC;
//@vert
void main() {
    int i = gl_InstanceID & 7, m = gl_InstanceID >> 3, j = m / 14, k = m % 14; vec4 r = uTap[i]; if (r.z > 0.55 || length(r.xy - core()) < 0.30 * unitPx()) { gl_Position = GONE; return; } float s = float(j) * 2.3 + float(i) * 5.1 + floor(uT.x - r.z) * 0.7, e = exp(-r.z * 5.0) * (1.0 - smoothstep(0.35, 0.55, r.z));
    vec4 o_ = piece(core() + vec2(float(j) - 1.0, 0.3) * 0.10 * unitPx(), r.xy, k, 14, s, 0.45 + 0.35 * float(j), 15.0, vQ); vC = vec4(j == 0 ? #D9B0FF : VIO, e * (j == 0 ? 1.5 : 0.8) * r.w * 1.6); gl_Position = o_;
}
//@frag
vec4 sprite() { return vec4(glow_(abs(vQ.x), 15.0, vC.rgb) * vC.a, 0.0); }
//@sprites meet count=960 fixed=1 when=boom life=0.7 blend=add
// = : from every side they run to one point.
VARY vec2 vQ; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7, m = gl_InstanceID >> 3, j = m / 12, k = m % 12; vec4 r = uRing[slot]; float n = boomOf(slot), t = r.z, next = n < uBoomB.z - 0.5 ? uRing[(slot + 1) & 7].z : 0.0; vec4 h = hash4(n * 7.1 + float(j) * 3.3); if (t > 0.60 || next > 0.09 || h.x > 0.45 + 0.55 * r.w) { gl_Position = GONE; return; }
    float a = (float(j) + 0.5) / 10.0 * 3.0 - 1.5 + (h.y - 0.5) * 0.4, U = unitPx(); vec2 B = r.xy + vec2((h.z - 0.5) * 0.5 * uKeyBox[18].z, 0.0), A = B + vec2(sin(a), cos(a)) * (1.3 + 1.7 * h.w) * U; if (beside()) A = B + vec2(sin(a * 2.0), cos(a * 2.0)) * (0.9 + 0.9 * h.w) * U;
    vec4 o_ = piece(A, B, k, 12, h.w * 20.0 + n + floor(t * 18.0) * 0.31, 0.75, 17.0, vQ); float run = t / 0.10, e = step(vQ.y, run * 1.2) * exp(-max(t - 0.10, 0.0) * 8.0); vC = vec4(mix(#FFB0F0, #A070FF, h.y), e * (0.7 + 0.7 * r.w)); gl_Position = o_;
}
//@frag
vec4 sprite() { return vec4(glow_(abs(vQ.x), 17.0, vC.rgb) * vC.a, 0.0); }
//@sprites discharge count=230 when=boom life=1.0 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.5, vec2(1.2, 7.0), 2.8, 0.8, 1.0, P, V, t, h, w) || t < 0.09) { gl_Position = GONE; return; }
    vP = corner(); vC = mix(VIO * 1.3, #FFE4FF * 1.3, h.w) * (1.0 - smoothstep(0.35, 1.0, t)); gl_Position = streak(P, V, vP, 1.8 * uOut.z, (2.5 + 0.014 * length(V) / uOut.z) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.5), 0.0); }
//@keys glow=1
const vec3 TINT[5] = vec3[5](#A878FF, #FF7AD8, #6FA0FF, #FFC0FF, #FF6A8A);
vec4 key(Key k) {
    if (k.d > 4.0 * uOut.z) return vec4(0.0);
    // Dark glass: the arcs behind it shine through.
    float dp = uOut.z, in_ = -k.d / dp; vec2 q = k.p / k.b, e = normalize(k.p / (k.b * k.b) + 1e-6); vec3 T = TINT[k.kind], c = #0A0518 + T * 0.035 * (1.0 + q.y); float lit = k.kind == 3 ? 0.35 + 0.5 * uHeat.y + 0.6 * uBoomB.w * (0.6 + 0.4 * sin(uT.x * 31.0)) : 0.0;
    c += T * (1.0 * exp(-sq((in_ - 1.6) / 1.1)) * (0.55 + 0.45 * e.y) * (1.0 + 1.6 * k.hot + lit) + 0.20 * exp(-in_ / 6.0) * (0.7 + k.hot * 1.5 + lit)); c += vec3(0.8, 0.8, 1.0) * 0.10 * smoothstep(0.05, -0.05, length(vec2(q.x * 0.75, q.y - 0.62)) - 0.30);
    c += T * (0.65 * k.hot + 0.6 * lit) * exp(-dot(q, q) * 1.6); float clr = smoothstep(0.02, 0.45, near(k.ink, k.cap)); c *= 1.0 - 0.80 * clr; float body = mix(k.kind == 3 ? 0.70 : 0.80, 0.97, clr), a = fill(k.d); vec4 o = vec4(c, body) * a; o.rgb += T * 0.20 * (0.5 + 1.5 * k.hot + lit) * exp(min(in_, 0.0) / 1.6) * (1.0 - a);
    float i = fill(k.ink); return o * (1.0 - i) + vec4(mix(T, vec3(1.0), k.kind == 0 ? 0.88 : 0.72) * (1.12 + 0.4 * k.hot), 1.0) * i;
}
//@digits reach=0.06 halo=0.30
vec4 halo(Digit k) { float d = max(k.d, 0.0) / k.cap, a = near(k.d, 1.2 * k.cap) * 0.94; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 3.0); return vec4(VIO * 0.24 * a * exp(-d * 11.0), a); }
vec4 digit(Digit k) {
    float a = fill(k.d); if (a <= 0.0) return vec4(0.0); vec2 q = k.p / k.cap; float x = sat(-k.d / (0.060 * k.cap)), n = texture(uFbm, q * 0.5 + vec2(uT.x * 0.10, k.seed)).b; vec3 c = mix(#C9A6FF, #FBF7FF * 1.28, smoothstep(0.0, 0.70, x)) + #FF9CF0 * 0.35 * smoothstep(0.62, 0.80, n) + vec3(0.7, 0.55, 0.8) * k.fresh * k.fresh;
    if (k.gone >= 0.0) { c = mix(c, #E0B0FF * 1.8, sat(k.gone * 3.0)); a *= 1.0 - smoothstep(0.30, 0.85, k.gone); } return vec4(c, 1.0) * a;
}
//@leave
// Torn apart: every splinter hangs on an arc that pulls it to one side or the other.
void leave(inout Leave l) {
    float U = unitPx(), t = max(l.t - 0.10 * turnOf(l) - 0.08 * l.chip, 0.0), side = l.piece.x + (l.chip - 0.5) * 0.5 * l.cap > 0.0 ? 1.0 : -1.0; vec2 h = hash2(l.chip * 71.0 + l.seed * 9.0); float jerk = floor(t * 30.0);
    l.at += vec2(side * (0.15 * t + 2.6 * t * t * (0.5 + h.x)), (h.y - 0.5) * 1.4 * t) * U + (hash2(jerk * 3.1 + l.chip * 90.0) - 0.5) * 0.030 * U * min(t * 8.0, 1.0); l.turn = (h.x - 0.5) * 8.0 * t; l.grow *= 1.0 - 0.7 * smoothstep(0.1, 0.8, t); l.fade *= 1.0 - smoothstep(0.65, 0.85, t);
}
//@sprites tear count=112 fixed=1 when=clear life=0.75 blend=add
VARY vec2 vQ; flat VARY vec4 vC;
//@vert
void main() {
    int j = gl_InstanceID / 14, k = gl_InstanceID % 14; float side = (j & 1) == 0 ? -1.0 : 1.0, t = uClear.x, U = unitPx(); vec4 h = hash4(float(j) * 3.7 + floor(t * 14.0)); if (t > 0.7 || uClear.y < 0.01 || h.x > 0.4 + 0.6 * uClear.y) { gl_Position = GONE; return; }
    vec2 A = vec2(uPanel.x + side * uPanel.z, uPanel.y + (h.y - 0.5) * 1.5 * uPanel.w), B = uWas.xy + vec2(side * (h.z * 0.9 + 0.1) * uWas.z * (0.3 + 0.7 * t / 0.7), (h.w - 0.5) * 1.6 * uWas.w); vec4 o_ = piece(A, B, k, 14, h.w * 9.0 + float(j), 0.8, 15.0, vQ); vC = vec4(mix(#FFB0F0, #A070FF, h.y), (1.0 - smoothstep(0.35, 0.7, t)) * 0.95); gl_Position = o_;
}
//@frag
vec4 sprite() { return vec4(glow_(abs(vQ.x), 15.0, vC.rgb) * vC.a, 0.0); }
//@sprites ions count=200 when=party life=2.7 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } P += (hash2(floor(t * 24.0) + h.x * 90.0) - 0.5) * 0.03 * unitPx(); vP = corner(); vC = mix(VIO, h.w < 0.5 ? #FF7AE0 : #FFFFFF, h.z) * (1.0 - smoothstep(1.8, 2.6, uParty.x)) * 1.5; gl_Position = streak(P, V, vP, 2.4 * uOut.z, (3.0 + 0.012 * length(V) / uOut.z) * uOut.z); }
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.5), 0.0); }
