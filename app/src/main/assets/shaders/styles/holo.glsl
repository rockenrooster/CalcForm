// Holo. Rainbow foil that shifts when the phone is tilted, keys of pearl, and a number of dark stickers with a white edge.
//@style name="Holo" tagline="Tilt me, I shimmer" light=1 base=#D9D2F0 accent=#7A4DFF ink=#1D1440 dim=#463A72 halo=#F2FBF8FF panel=#F6F1FF edge=#401D1440 onaccent=#FFFFFF font=sans-serif-medium weight=700 tracking=0.03
//@type set=geo pen=0.215 track=0.155 change=pop seconds=0.26 leave=stay leaving=1.05 slam=1.1 tiny=#1D1440 rim=#FFFFFF
//@pad shape=pill radius=1 gap=8 margin=3 sink=2 wide=0.020 flat=-0.050 spring=24 damping=0.30 label=0.39 pen=0.165 hop=1.2 lit=0.30 shadow=0.34 blur=9 drop=6
//@post exposure=1.0 bloom=0.16 threshold=1.25 knee=0.4 radius=0.6 vignette=0.08 grain=0.003 shake=3 bend=0.022 wave=#FFFFFF light=0.22 width=0.10
//@sound key=F4 scale=penta room=studio hall=hall wet=0.18 wetbig=0.32 digits="celesta v=.7 b=1.1 | sparkle d=.25 count=6 v=.35" operator="celesta n=0,2 every=.045 v=.7 | glass v=.3 d=.3" function="tine o=1 v=.55 | sparkle d=.2 count=5 v=.3" back="celesta n=2,0 every=.05 v=.5" equals="sparkle d=1.3 count=70 v=.9 | celesta n=0,1,2,3,4,5,6,7,8,9 every=.038 v=.6 w=.95 | glass n=0,2,4 at=.05 v=.5 d=1.1 | pad n=0,2,4 d=1.2 v=.35 | tine n=9,11,12 at=.42 every=.07 v=.45 w=.8 from=2" clear="tapeclick v=.7 | rustle d=.5 v=.8 | snip x=6 at=.05 every=.08 v=.5 w=.8 | celesta n=6,4,2,0 at=.1 every=.10 v=.35" party="sparkle d=2.2 count=130 v=.9 | celesta n=0,2,4,5,7,9,10,12 every=.07 v=.7 w=.9 | pad n=0,2,4 d=2 v=.4" no="celesta n=0 o=-1 v=.5 | celesta n=1 o=-1 at=.09 v=.5"
//@touch digits="tick .45" operator="tick .7" equals="swell .4, tick .8 @20, tick .6 @60, tick .4 @60, tick .3 @60" clear="tick .6, tick .5 @80, tick .5 @80, tick .4 @80"
//@common
const vec3 DEEP = #1D1440;
/** The foil's colours: pastel, once round for x 0..1. */
vec3 hue_(float x) { return 0.70 + 0.30 * cos(TAU * (x + vec3(0.0, 0.33, 0.67))); }
//@bake foil size=1024x1024 format=rgba8 mips=1 wrap=repeat
// Pressed foil: rg which way every spot faces, b small stars, hearts and rings pressed into it, a fine grain.
void main() {
    vec2 u = bakeUv(); float best = 9.0, id = 0.0; vec2 g = u * 7.0, i0 = floor(g), f = fract(g); vec2 near_ = vec2(0.0);
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o_ = vec2(x, y), c = mod(i0 + o_, 7.0), r = o_ + hash2(c + 3.0) - f; float d = dot(r, r); if (d < best) { best = d; id = hash1(c + 11.0); near_ = r; } }
    vec2 n = (hash2(id * 97.0) - 0.5) * 1.3 + near_ * 0.55; vec2 q = u * 22.0, i = floor(q), e = fract(q) - 0.5; q.x += mod(i.y, 2.0) * 0.5; i = floor(q); e = fract(q) - 0.5; vec4 h = hash4(dot(mod(i, 22.0), vec2(1.0, 57.0)) + 5.0); e = rot((h.x - 0.5) * 1.2) * e / (0.62 + 0.3 * h.y); float d = h.z < 0.40 ? sdStar(e, 0.40, 5, 2.8) : h.z < 0.62 ? sdHeart(e * 1.35) / 1.35 : h.z < 0.82 ? abs(length(e) - 0.26) - 0.055 : max(abs(e.x) + abs(e.y) - 0.34, -1.0);
    o = vec4(n * 0.5 + 0.5, smoothstep(0.03, -0.03, d) * step(h.w, 0.72), hash1(floor(u * 1024.0)));
}
//@frame
float swept = -0.9 + 4.4 * uBoom.x;
float sweep_ = uBoom.z * exp(-uBoom.x * 1.3) * step(uBoom.x, 1.6);
//@main
vec3 world(vec2 P) {
    float U = unitPx(); vec4 t = texture(b_foil, P / (1.75 * U)); vec2 n = t.rg * 2.0 - 1.0, p = (P - uKeyBox[18].xy) / U;
    // The colour follows from where the light, the foil and the eye are; stars and hearts face a little differently.
    float x = 0.30 * p.y + 0.16 * p.x + dot(n, vec2(0.34, 0.26)) + dot(uTilt.xy, vec2(0.9, 0.7)) + dot(n, uTilt.xy) * 0.6 + uT.z * 0.006 + 0.34 * t.b; vec3 c = hue_(x) * (0.86 + 0.14 * n.y);
    float glint = pow(sat(1.0 - abs(fract(x * 1.5 + 0.2) - 0.5) * 2.0), 9.0); c += vec3(0.34) * glint * (0.45 + 0.9 * t.b) + vec3(0.7) * step(0.992, t.a) * glint; c = mix(c, vec3(0.97), 0.10);
    // = : a sheet of light runs up through it.
    float s = p.y + 0.28 * p.x - swept, w = exp(-sq(s / 0.34)) * sweep_; c = mix(c, 0.52 + 0.62 * cos(TAU * (s * 1.1 + vec3(0.0, 0.33, 0.67))), sat(w * 1.1)); c += vec3(0.8) * exp(-sq((s - 0.30) / 0.035)) * sweep_ + vec3(0.6) * t.b * w;
    return mix(c, vec3(0.955, 0.945, 0.985), 0.74 * behind(P, 0.30));
}
//@keys
const vec3 SHEEN[5] = vec3[5](#FFFFFF, #D6EBFF, #FFE9D2, #CDBBFF, #FFD0DC);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    // Mother-of-pearl: thin layers of colour that follow the curve.
    float R = min(k.b.x, k.b.y), s = 1.0 - sat(-k.d / R); vec2 e = sdRoundG(k.p, k.b, R).yz, q = k.p / k.b; float n = texture(uFbm, k.P / (260.0 * uOut.z) + k.seed).r, x = 0.55 * s + 0.35 * n + 0.18 * q.x + dot(uTilt.xy, vec2(0.5, 0.4)) + k.seed;
    vec3 c = SHEEN[k.kind] * mix(vec3(0.93, 0.92, 0.96), hue_(x) * 1.12, 0.20 + 0.42 * s * s); vec3 N = normalize(vec3(e * s * s * 1.3, 1.0)); float up = dot(N, normalize(vec3(-0.35, 0.75, 0.55))); c *= mix(0.66, 1.06, smoothstep(-0.35, 0.75, up));
    c += vec3(0.75) * pow(sat(dot(N, normalize(vec3(-0.30 + uTilt.x * 0.3, 0.52, 0.80)))), 42.0) + hue_(x + 0.4) * 0.30 * exp(-sq((s - 0.80) / 0.09)); c = mix(c, vec3(0.97, 0.965, 0.99) * mix(SHEEN[k.kind], vec3(1.0), 0.3), 0.75 * smoothstep(0.0, 0.5, near(k.ink, k.cap)));
    c *= mix(0.72, 1.0, smoothstep(0.0, 2.2 * uOut.z, -k.d)); c = mix(c, hue_(x + uT.x * 1.5) * 1.15, 0.45 * k.hot); return vec4(mix(c, DEEP, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.13 halo=0.27
vec4 halo(Digit k) { float d = glyphAt(k.glyph, k.p / k.cap + vec2(-0.030, 0.050)).x - 0.105, a = (1.0 - smoothstep(-0.03, 0.11, d)) * 0.42; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 5.0); return vec4(DEEP * 0.5 * a, a); }
vec4 digit(Digit k) {
    float w = max(0.105 * k.cap, 1.6); vec2 q = k.p / k.cap; vec3 ink = DEEP + hue_(0.6 * q.y + 0.4 * q.x + dot(uTilt.xy, vec2(1.2, 1.0)) + k.seed) * 0.035 + #7A4DFF * 0.18 * k.fresh * k.fresh;
    if (k.gone < 0.0) return vec4(mix(vec3(1.0) * 1.02, ink, fill(k.d)), 1.0) * fill(k.d - w);
    // Peeled off from its lower right corner: what is past the fold is gone, its white back lies over the rest.
    float t = sat((k.gone - 0.04 - 0.34 * k.turn / max(k.many - 1.0, 1.0)) / 0.52), c = 0.95 - 2.0 * t * t * (2.2 - 1.2 * t); vec2 n = normalize(vec2(0.80, -0.60)); float s = dot(q, n) - c; vec4 r = s < 0.0 ? vec4(mix(vec3(1.0), ink, fill(k.d)), 1.0) * fill(k.d - w) : vec4(0.0);
    if (s < 0.0) { vec2 m = q - 2.0 * s * n; float d = glyphAt(k.glyph, m).x * k.cap, a = fill(d - w), l = sat(-s / 0.30); r = mix(r, vec4(vec3(0.0), r.a), 0.30 * smoothstep(0.16, 0.0, abs(s + 0.02)) * r.a); r = mix(r, vec4(hue_(0.8 * l + k.seed) * mix(0.62, 1.05, smoothstep(0.0, 0.6, l)), 1.0), a); }
    return r;
}
//@sprites stars count=220 when=boom life=1.4 blend=add
// Sparkles where the light passes.
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float n = boomOf(slot), U = unitPx(); vec4 h = hash4(float(gl_InstanceID) + n * 9.1), g = hash4(float(gl_InstanceID) + n * 3.3 + 0.5); vec2 P = h.xy * uOut.xy; float y = (P.y - r.y) / U + 0.28 * (P.x - r.x) / U, t = r.z - (y + 0.9 + 0.25 * (g.x - 0.5)) / 4.4;
    if (t < 0.0 || t > 0.55 || r.z > 1.5 || h.z > 0.35 + 0.65 * r.w) { gl_Position = GONE; return; } float a = sin(t / 0.55 * PI); vP = corner(); vC = (hue_(g.y) * 0.6 + 0.6) * a; gl_Position = place(P + rot(g.z * 1.5 + t) * vP * (7.0 + 17.0 * g.w * g.w) * uOut.z * (0.4 + 0.6 * a));
}
//@frag
vec4 sprite() { vec2 a = abs(vP); float x = exp(-min(a.x, a.y) * 20.0) * sq(max(1.0 - max(a.x, a.y), 0.0)); return vec4(vC * (x * 1.5 + 1.2 * exp(-dot(vP, vP) * 40.0)), 0.0); }
//@sprites confetti count=190 when=party life=2.7
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vK;
//@vert
void main() {
    vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; }
    float turn = cos(t * (6.0 + 9.0 * h.z) + h.w * 6.28), s = mix(4.5, 10.0, h.z) * uOut.z * (1.0 - smoothstep(2.3, 2.7, uParty.x)); vP = corner(); vC = vec4(hue_(h.w * 3.0 + turn * 0.35) * (0.75 + 0.45 * abs(turn)), 1.0); vK = vec2(floor(h.x * 3.0), s); gl_Position = place(P + rot(h.y * 6.28 + t * (h.x - 0.5) * 8.0) * (vP * s * vec2(max(abs(turn), 0.14), 1.0)));
}
//@frag
vec4 sprite() { float d = vK.x < 0.5 ? sdStar(vP * 1.05, 0.95, 5, 2.7) : vK.x < 1.5 ? sdHeart(vP * vec2(0.62, 0.58) + vec2(0.0, 0.02)) * 1.5 : length(vP) - 0.92; return vC * fill(d * vK.y); }
