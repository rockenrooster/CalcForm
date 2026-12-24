// Neon. A wet street at night. Every key is a sign, and the whole street mirrors them; = sends a surge down the road.
//@style name="Neon" tagline="Midnight, rain and a thousand signs" base=#080412 accent=#FF3D8E ink=#FFF0F8 dim=#D9B8DC halo=#F0070212 panel=#160A26 edge=#50FF5CA8 onaccent=#22040F font=sans-serif-condensed weight=600 tracking=0.06
//@type set=geo pen=0.115 track=0.13 change=melt seconds=0.22 leave=stay leaving=1.25 slam=0.9 tiny=#FFF2F8 rim=#0A0214
//@pad shape=round radius=0.92 gap=9 margin=4 sink=1 wide=-0.015 flat=-0.03 spring=36 damping=0.7 label=0.37 pen=0.115 hop=0.8 lit=0.35 shadow=0
//@post exposure=1.0 bloom=0.62 threshold=0.85 knee=0.5 radius=0.70 vignette=0.24 grain=0.016 shake=6 bend=0.030 wave=#FF6AB0 light=0.9 width=0.10
//@sound key=E3 scale=minor room=street hall=street wet=0.20 wetbig=0.32 digits="square v=.35 d=.12 b=.7 | tine o=1 v=.4 d=.3" operator="sine o=-1 v=.6 d=.2 | relay v=.5" function="tine n=0,2 every=.05 v=.5" back="glide n=2 by=.5 d=.25 v=.5 | relay v=.4" equals="zap v=.7 d=.35 | pad n=0,2,4 o=0 d=1.1 v=.8 w=.7 | thump f=58 v=1 | whoosh f=500 to=3600 d=.6 v=.35 follow=0 | tine n=7,9,11 at=.12 every=.07 v=.4 w=.7 from=2 | square n=0 o=-1 d=.5 v=.3 from=4" clear="zap x=5 every=.13 j=.03 v=.45 d=.12 | glide n=4 by=.12 d=1 v=.4 | relay at=.75 v=.8" party="pad n=0,2,4,6 d=2 v=.8 w=.8 | tine n=0,2,4,5,7,9,11,12 every=.08 v=.6 w=.8 | thump f=58 x=4 every=.24 v=.9" no="square n=0 o=-1 d=.12 v=.4 | square n=0 o=-1 d=.16 at=.14 v=.4"
//@touch digits="tick .4" operator="click .5" equals="click 1, spin .5 @20, tick .5 @110" clear="tick .7, tick .6 @120, tick .5 @120, click .6 @140"
//@common
const vec3 PINK = #FF2A80;
vec3 tube(float x) { return x < 0.27 ? #FF2A72 : x < 0.52 ? #14BEFF : x < 0.70 ? #FF8418 : x < 0.86 ? #8A48FF : #22F2A6; }
/** The end of the street, px. */
vec2 vanish() { return ground() + vec2(-0.12, 0.66) * unitPx(); }
//@bake street format=srgb tile=160
// Houses to both sides with windows, shop fronts and signs, once more upside down in the wet road. Alpha: how near it is.
vec3 wall(float z, float y, float s) {
    float id = floor(z / 1.7), u = fract(z / 1.7); vec4 r = hash4(id * 3.7 + s * 17.0 + 2.0); if (y > 2.0 + 3.2 * r.x) return vec3(0.0);
    vec2 g = vec2(u * 5.0, y * 2.7), i = floor(g), f = abs(fract(g) - 0.5); vec3 c = mix(#0C0A1E, #1A1030, r.y);
    c += mix(#FFB45E, #78C2FF, step(0.6, hash1(i * 3.1 + id))) * step(hash1(i + id * 13.0 + s * 5.0), 0.26) * 0.42 * step(f.x, 0.28) * step(f.y, 0.33) * step(0.9, y);
    c += tube(fract(r.x * 7.0)) * 0.75 * exp(-sq((y - 0.36) / 0.20)) * smoothstep(0.06, 0.12, u) * smoothstep(0.94, 0.88, u);
    // An upright sign: a frame, bars and dots inside, nothing that can be read.
    for (int n = 0; n < 2; n++) {
        vec4 q4 = hash4(id * 5.3 + s * 11.0 + float(n) * 71.0); vec2 q = vec2((u - 0.27 - 0.46 * float(n)) * 1.7, y - (1.15 + 1.5 * q4.x)), b = vec2(0.13 + 0.10 * q4.y, 0.32 + 0.38 * q4.z); float d = abs(sdRound(q, b, 0.07)); vec3 k = tube(q4.w), k2 = tube(fract(q4.w + 0.37));
        c += k * (exp(-d * 34.0) * 1.5 + exp(-d * 5.0) * 0.34); vec2 m = vec2(q.x / b.x, q.y * 5.5); float row = floor(m.y); if (abs(q.y) < b.y - 0.07) c += k2 * smoothstep(0.30, 0.18, abs(fract(m.y) - 0.5)) * step(abs(m.x), 0.35 + 0.35 * hash1(row + id)) * step(0.22, hash1(row * 1.7 + id)) * 0.9;
    }
    return c;
}
void main() {
    vec2 P = ((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy, p = (P - vanish()) / unitPx(); float side = p.x < 0.0 ? -1.0 : 1.0, z = 1.05 / max(abs(p.x), 0.012), y = 0.50 + p.y * z, zr = 0.50 / max(-p.y, 1e-3);
    vec3 haze = mix(#6A1C66, #1A1140, smoothstep(0.0, 1.1, length(p * vec2(0.8, 1.0)))), sky = haze * (0.30 + 0.9 * exp(-length(p) * 2.0)), c; float near_;
    if (y >= 0.0) { c = wall(z, y, side); if (dot(c, c) == 0.0) c = sky; else c = mix(sky, c, exp(-z * 0.075)); near_ = z; }
    else {
        // The road: what stands above it, drawn long by the water, and the coarse stone in between.
        vec3 r = vec3(0.0); for (int i = 0; i < 9; i++) { float j = (float(i) - 4.0) / 4.0; r += wall(z * (1.0 + 0.02 * j), max(-y * (1.0 + 0.38 * j) + 0.10 * j, 0.0), side) * (1.0 - 0.6 * abs(j)); } r = mix(sky, r / 5.8, exp(-z * 0.075));
        vec2 g = vec2(p.x * zr, zr); float n = fbm(g * vec2(9.0, 5.0), 5), puddle = smoothstep(-0.12, 0.22, fbm(g * vec2(1.3, 1.1) + 4.0, 4)); c = #0A0814 * (0.8 + n) + r * mix(0.34, 1.05, puddle);
        c += vec3(0.42, 0.36, 0.46) * smoothstep(0.045, 0.030, abs(g.x - 0.02)) * step(fract(zr * 0.9), 0.55) * 0.35 * (0.6 + n); near_ = zr;
    }
    o = vec4(sat(c * 0.72), 1.0 / (1.0 + 0.30 * near_));
}
//@frame
float surge = 0.2 + 15.0 * pow(uBoom.x, 1.25);
float surged = uBoom.z * exp(-uBoom.x * 2.4) * step(uBoom.x, 2.0);
//@main
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.007; float under = sat((vanish().y - P.y) / unitPx());
    // Rain keeps the mirror moving.
    uv += (texture(uFbm, vec2(P.x * 1.6, P.y * 0.7) / unitPx() + vec2(0.0, uT.z * 0.05)).rg - 0.5) * vec2(0.030, 0.010) * under;
    vec4 s = texture(b_street, uv); vec3 c = s.rgb * 1.55; float z = (1.0 / max(s.a, 0.02) - 1.0) / 0.30, g = exp(-sq((z - surge) / (0.18 + 0.30 * surge))) * surged;
    c += c * 7.0 * g + #FF5AA6 * 0.10 * g; return c * (1.0 - 0.90 * behind(P, 0.30));
}
//@sprites rain count=110 layer=scene blend=add
VARY vec2 vP; flat VARY float vA;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 21.0); float z = 0.4 + 0.9 * h.z, y = fract(h.y - uT.z * (0.9 + 0.7 * h.w)); vec2 P = vec2(h.x * 1.1 - 0.05 - 0.02 * y, y * 1.1 - 0.05) * uOut.xy;
    vP = corner(); vA = 0.10 + 0.16 * z * h.w; gl_Position = place(P + vec2(vP.x * 0.9 + vP.y * 1.2, vP.y * 16.0 * z) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(#BFA8FF * vA * (1.0 - vP.x * vP.x) * (0.5 - 0.5 * vP.y), 0.0); }
//@keys equals=live glow=1
const vec3 TUBE[5] = vec3[5](#1EBEFF, #FF9318, #A060FF, #FF2A80, #FF3428);
vec4 key(Key k) {
    float dp = uOut.z; if (k.d > 4.0 * dp) return vec4(0.0);
    vec3 T = TUBE[k.kind]; float d = abs(k.d + 4.5 * dp) - 1.5 * dp, e = max(d, 0.0) / dp, power = 0.80 + 1.0 * k.hot + 0.7 * max(k.down, 0.0), clr = smoothstep(0.0, 0.5, near(k.ink, k.cap));
    if (k.kind == 3) { float d2 = abs(k.d + 12.0 * dp) - 1.2 * dp; if (d2 < d) { d = d2; e = max(d, 0.0) / dp; T = #FFB020; } power += 0.6 * uHeat.y + 0.8 * uBoomB.w * (0.6 + 0.4 * sin(uT.x * 40.0)); }
    // Dark glass, in it a tube bent along its edge: white inside, its colour around it.
    vec4 o = vec4(#080512 * 0.86 + T * 0.030, 0.84) * fill(k.d); vec3 glow = T * (exp(-e / 1.7) * 1.0 + exp(-e / 7.0) * 0.26) * power; o.rgb += glow * (1.0 - 0.92 * clr) * (1.0 - 0.6 * step(0.0, k.d)); o.rgb *= 1.0 - 0.5 * clr * fill(k.d);
    vec4 t = vec4(mix(T, vec3(1.0), 0.72) * (0.8 + 0.8 * power), 1.0) * fill(d); o = o * (1.0 - t.a) + t;
    // The sign is a tube as well, held by two clips.
    vec3 S = mix(T, vec3(1.0), k.kind == 0 ? 0.92 : 0.80) * (1.20 + 0.5 * k.hot); float i = fill(k.ink); return mix(o, vec4(S, 1.0), i);
}
//@digits reach=0.06 halo=0.30
/** Whether a tube still burns while it goes out. */
float burning(Digit k) { float t = k.gone - 0.06 - 0.60 * k.turn / max(k.many - 1.0, 1.0); return k.gone < 0.0 || t < 0.0 ? 1.0 : t < 0.34 ? step(0.40 + 1.4 * t, hash1(floor(k.gone * 34.0) + k.seed * 91.0)) : 0.0; }
vec4 halo(Digit k) {
    float d = max(k.d, 0.0) / k.cap, a = exp(-d * 9.0) * smoothstep(0.30, 0.14, d), on = burning(k); if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 0.8);
    return vec4(PINK * (0.20 * exp(-d * 13.0) + 0.03) * a * on, 0.96 * a);
}
vec4 digit(Digit k) {
    float x = sat(-k.d / (0.045 * k.cap)), on = burning(k); vec3 lit = mix(PINK * 1.5, vec3(2.0, 1.72, 1.86), smoothstep(0.0, 0.65, x)); lit = mix(lit, vec3(2.4), 0.5 * k.fresh);
    // The clear glass that is left.
    vec3 glass = mix(#6A4C70, #2A1C34, x); float a = fill(k.d); if (k.gone >= 0.0) a *= 1.0 - smoothstep(0.90, 1.2, k.gone);
    return vec4(mix(glass, lit, on), 1.0) * a;
}
//@sprites fizz count=70 when=clear life=1.4 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 5.0); float U = unitPx(), at = floor(h.x * 8.0) / 8.0, t = uClear.x - 0.10 - 0.60 * at; if (t < 0.0 || t > 0.6 || h.y > 0.2 + 0.8 * uClear.y) { gl_Position = GONE; return; }
    vec2 v = vec2((h.z - 0.5) * 1.6, 0.8 * h.w) * U, V = v - vec2(0.0, 2.6 * U * t); vP = corner(); vC = mix(PINK, #FFE0C0, h.w) * 1.8 * (1.0 - t / 0.6); gl_Position = streak(uWas.xy + vec2((at * 2.0 - 0.9) * uWas.z, (h.w - 0.4) * uWas.w) + v * t - vec2(0.0, 1.3 * U * t * t), V, vP, 1.6 * uOut.z, 5.0 * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.0), 0.0); }
//@sprites arcs count=24 fixed=1 when=boom life=0.42 blend=add
// Lightning between the key and the tubes around it.
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vK;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float id = float(gl_InstanceID) + boomOf(slot) * 7.7, t = r.z, step_ = floor(t * 24.0); vec4 h = hash4(id + step_ * 3.1); if (t > 0.42 || h.x > 0.5 + 0.5 * r.w) { gl_Position = GONE; return; }
    vec2 a = r.xy + vec2((h.y - 0.5) * 1.8 * uKeyBox[18].z, 0.4 * uKeyBox[18].w), b = a + vec2((h.z - 0.5) * 1.1, 0.35 + 0.75 * h.w) * unitPx(), d = b - a; float l = length(d); d /= l;
    vP = corner(); vC = vec4(mix(PINK, #9FE0FF, step(0.5, h.w)) * (1.0 - t / 0.42) * 1.6, id + step_); vK = vec2(l, 0.10 * unitPx()); gl_Position = place(mix(a, b, vP.y * 0.5 + 0.5) + vec2(-d.y, d.x) * vP.x * vK.y);
}
//@frag
vec4 sprite() {
    float y = vP.y * 0.5 + 0.5, w = (texture(uFbm, vec2(y * 0.55 * vK.x / unitPx(), vC.w * 0.137)).r - 0.5) * 2.6 * sin(y * PI) + (texture(uNoise, vec2(y * 0.09, vC.w * 0.071)).r - 0.5) * 0.30 * sin(y * PI), d = abs(vP.x - w) * vK.y / uOut.z;
    return vec4(vC.rgb * exp(-d / 3.5) * 0.7 + vec3(1.0) * dot(vC.rgb, vec3(0.5)) * exp(-d * d * 0.8), 0.0);
}
//@sprites sticks count=150 when=party life=2.7 blend=add
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; }
    vP = corner(); vC = vec4(tube(fract(h.z * 7.0)) * (1.0 - smoothstep(2.0, 2.7, uParty.x)) * 1.4, h.w); gl_Position = place(P + rot(h.w * 6.28 + t * (h.x - 0.5) * 9.0) * (vP * vec2(5.0, 13.0) * uOut.z));
}
//@frag
vec4 sprite() { float d = length(vec2(vP.x, max(abs(vP.y) * 2.6 - 1.7, 0.0))); return vec4(vC.rgb * exp(-d * d * 7.0) + vec3(1.0) * luma(vC.rgb) * 1.2 * exp(-d * d * 40.0), 0.0); }
