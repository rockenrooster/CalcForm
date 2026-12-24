// Disco. A mirror ball over a floor of light. The floor dances by itself; = sends rings of colour through it.
//@style name="Disco" tagline="The dance floor counts along" base=#0B0618 accent=#FF4FD8 ink=#FFFFFF dim=#D9CDEB halo=#F0090414 panel=#1A0E30 edge=#50FF4FD8 onaccent=#22031C font=sans-serif-black weight=900 tracking=0.02
//@type set=geo pen=0.220 condense=0.96 track=0.10 change=flip seconds=0.26 leave=stay leaving=1.05 slam=1.3 tiny=#FFFFFF rim=#08030F
//@pad shape=round radius=0.12 gap=5 margin=3 sink=2 wide=0 flat=0 spring=50 damping=0.8 label=0.41 pen=0.190 hop=0.5 lit=1 shadow=0
//@post exposure=1.0 bloom=0.52 threshold=0.95 knee=0.5 radius=0.70 vignette=0.24 grain=0.010 shake=6 bend=0.020 wave=#FFFFFF light=1.0 width=0.42 hue=1
//@sound key=E3 scale=minor room=studio hall=hall wet=0.10 wetbig=0.18 digits="kick v=.35 | pluck q=3 v=.7 d=.35 b=1.2" operator="kick v=.9 | hat v=.5" function="hat v=.7 | pluck o=1 q=3 v=.5 d=.25" back="hat v=.6 | glide by=.6 d=.12 v=.5" equals="kick v=1.1 | clap at=.01 v=.6 | square n=0,2,4 v=.5 d=.14 b=.8 | hat at=.12 v=.6 | kick at=.24 v=.9 | square n=0,3,5 at=.24 v=.5 d=.18 b=.8 | clap at=.36 v=.7 from=1 | pluck n=7,9,11,9 at=.24 every=.06 o=1 q=3 v=.5 from=2 | hat x=6 at=.12 every=.06 v=.4 from=3" clear="glide n=7 by=.2 d=.5 v=.6 | snap v=.8 | kick at=.5 v=.9 | hat at=.5 v=.5" party="kick x=8 every=.24 v=1 | clap x=4 at=.24 every=.48 v=.7 | hat x=16 every=.12 at=.06 v=.4 | square n=0,2,4,7,4,7,9,11 every=.12 v=.45 d=.12 b=.8 | horn n=4,7 at=.9 v=.5" no="square n=0 o=-1 v=.5 d=.12 | square n=0 o=-1 at=.13 v=.5 d=.12"
//@touch digits="tick .6" operator="click .7" equals="thud 1, tick .6 @110, thud .9 @110, tick .6 @110" clear="fall .6, click .9 @150"
//@common
vec3 neon(float x) { return 0.5 + 0.5 * cos(TAU * (x + vec3(0.0, 0.67, 0.33))); }
/** The ball, units of half the shorter side from the foot of the panel; its radius in z. */
vec3 ball() { float H = (uOut.y - ground().y) / unitPx(); return vec3(-0.44, H - 0.36, 0.215); }
//@bake club format=srgb tile=192
// Walls of glittering panels, two towers of loudspeakers, the bar of lamps above, a floor that mirrors all of it.
void main() {
    vec2 g = ground(), p = (((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U; vec3 c = mix(#2A0F4E, #0C0620, smoothstep(0.0, H, p.y)); c += #C02BA8 * 0.16 * exp(-dot(vec2(p.x - 0.4, p.y - 0.3), vec2(p.x - 0.4, p.y - 0.3)) * 1.6) + #2A5BFF * 0.14 * exp(-dot(vec2(p.x + 0.6, p.y - 0.5), vec2(p.x + 0.6, p.y - 0.5)) * 1.8);
    vec2 q = p / 0.062, i = floor(q), f = abs(fract(q) - 0.5); c *= 0.80 + 0.42 * hash1(i) * smoothstep(0.48, 0.42, max(f.x, f.y));
    for (int k = 0; k < 2; k++) { vec2 s = vec2(abs(p.x) - 0.855, p.y - 0.13 - 0.27 * float(k)); float d = sdRound(s, vec2(0.125, 0.130), 0.012); vec3 b = #15101F * (0.9 + 0.3 * p.y); float w = length(s); b = mix(b, #2C2440, smoothstep(0.004, 0.0, abs(w - 0.098) - 0.004)); b = mix(b, #0A0710, fill((w - 0.090) * U)); b += #5A4A80 * 0.22 * smoothstep(0.088, 0.02, w) * (0.5 + 0.5 * s.y / 0.09) * step(w, 0.090); b = mix(b, #3A3052, fill((w - 0.028) * U)); c = mix(c, b, fill(d * U)); c += #7A5AC0 * 0.22 * smoothstep(0.006, 0.0, abs(d + 0.004)); }
    if (p.y > H - 0.075) { c = #0A0714; float k = abs(fract(p.x * 4.5) - 0.5); vec2 e = vec2(k / 4.5, p.y - H + 0.040); c = mix(c, neon(floor(p.x * 4.5) * 0.17) * 0.85, fill((length(e) - 0.026) * U)); }
    if (p.y < 0.0) c = #07040F; o = vec4(sat(c), 1.0);
}
//@back scale=0.25
// Spots of light from the ball that wander over the walls, and the beams of the lamps.
vec4 back(vec2 P) {
    vec2 g = ground(), p = (P - g) / unitPx(); vec3 B = ball(), c = vec3(0.0); vec2 d = p - B.xy; float l = length(d), t = uT.z; vec2 a = vec2(d.x / (0.30 + 0.55 * l), d.y / (0.30 + 0.55 * l)) * 3.3 + vec2(t * 0.16, 0.0), i = floor(a); vec2 f = fract(a) - 0.5; float h = hash1(i); c += neon(h) * smoothstep(0.30, 0.10, length(f * vec2(1.0, 1.25) - (hash2(i) - 0.5) * 0.3)) * step(0.28, h) * 0.50 * smoothstep(B.z, B.z + 0.25, l) * exp(-l * 0.45);
    float H = (uOut.y - g.y) / unitPx(); for (int k = 0; k < 4; k++) { float x0 = -0.75 + 0.5 * float(k), an = 0.42 * sin(t * (0.55 + 0.13 * float(k)) + float(k) * 1.9); vec2 q = rot(an) * (p - vec2(x0, H - 0.04)); float y = -q.y, w = 0.020 + 0.16 * y; if (y > 0.0) c += neon(float(k) * 0.23 + t * 0.03) * exp(-sq(q.x / w)) * exp(-y * 0.9) * (0.16 + 0.35 * uAccent.w); }
    if (p.y < 0.0) c = c * 0.35; return vec4(c, 1.0);
}
//@frame
float iris = uClear.y < 0.01 || uClear.x > 1.4 ? 1.0 : 1.0 - smoothstep(0.03, 0.60, uClear.x) + smoothstep(0.72, 1.3, uClear.x);
//@main lively=1
vec3 world(vec2 P) {
    float b = behind(P, 0.28), U = unitPx(); vec3 c = texture(b_club, (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.006).rgb + texture(uBack, P / uOut.xy).rgb; c *= 1.0 - 0.86 * b;
    // AC: the follow spot closes on the figures and goes out.
    if (iris < 0.999 && uClear.x < 0.75) { float r = length((P - uWas.xy) / (uWas.zw + 0.25 * U)) * 0.75, R = iris * 1.35, in_ = smoothstep(R + 0.10, R - 0.06, r); c = c * mix(0.25, 0.8, iris) + #FFE9C8 * in_ * (0.20 * exp(-sq(r / max(R, 0.1)) * 2.2) + 0.035); } return c * mix(0.35, 1.0, iris);
}
//@sprites mirror count=1 fixed=1 layer=scene
VARY vec2 vP;
//@vert
void main() { vec3 B = ball(); vec2 at = ground() + B.xy * unitPx(); if (behind(at, 0.10) > 0.6) { gl_Position = GONE; return; } vec2 c = corner(); vP = vec2(c.x * 1.08, c.y > 0.0 ? 2.2 : -1.08); gl_Position = place(at + vP * B.z * unitPx() + uTilt.xy * 7.0 * uOut.z); }
//@frag
vec4 sprite() {
    vec3 B = ball(); float R = B.z * unitPx(), l = length(vP), w = fill((abs(vP.x) - 0.014) * R) * step(0.9, vP.y); if (l > 1.02) return vec4(#3A3052 * w, w);
    // Rows of small mirrors on a turning ball.
    float la = asin(clamp(vP.y, -0.999, 0.999)), lo = asin(clamp(vP.x / max(cos(la), 0.05), -1.0, 1.0)), rows = 13.0, j = floor(la / PI * rows * 2.0 + 0.5), cl = cos(j / rows * PI * 0.5), n = max(floor(34.0 * cl), 3.0), x = (lo + uT.z * 0.24) / TAU * n, i = floor(x); vec2 f = vec2(fract(x) - 0.5, fract(la / PI * rows * 2.0 + 0.5) - 0.5); vec4 h = hash4(mod(i, n) + j * 53.0); float g = smoothstep(0.50, 0.42, max(abs(f.x), abs(f.y)));
    vec3 N = vec3(vP, sqrt(max(1.0 - l * l, 0.0))); float s = pow(sat(dot(normalize(N + (h.xyz - 0.5) * 0.35), normalize(vec3(0.45 * sin(uT.z * 0.5), 0.55, 0.75)))), 14.0); vec3 c = mix(#241A38, #8A80A8, 0.25 + 0.5 * h.w * N.z) * (0.45 + 0.6 * N.y * 0.5 + 0.3) + neon(h.x + uT.z * 0.05) * 0.32 * h.y + vec3(1.7, 1.6, 1.8) * s * (0.7 + 0.6 * uAccent.w); return vec4(c * g * (1.0 - 0.75 * behind(gl_FragCoord.xy * uPx, 0.10)), 1.0) * fill((l - 1.0) * R);
}
//@keys refresh=1
vec4 key(Key k) {
    // Milky glass with lamps under it. It dances by itself, every tile to its own beat.
    float dp = uOut.z, in_ = -k.d / dp; if (in_ < -1.0) return vec4(0.0); vec2 q = k.p / k.b; float beat = 0.5 + 0.5 * sin(uT.z * 1.1 + k.seed * 6.28), hue = k.kind == 3 ? 0.92 : k.kind == 4 ? 0.02 : k.kind == 1 ? 0.12 : k.kind == 2 ? 0.75 : 0.50 + 0.18 * k.seed;
    vec3 L = neon(hue + 0.03 * sin(uT.z * 0.4)), c = L * (0.085 + 0.055 * beat) * (1.25 - 0.28 * dot(q, q)) + L * (0.75 * k.hot + 0.5 * max(k.down, 0.0) + (k.kind == 3 ? 0.4 * uBoomB.w : 0.0)); c *= 1.0 - 0.14 * step(0.5, fract((k.P.x + k.P.y) / (6.0 * dp))) * smoothstep(3.0, 5.0, in_);
    c += L * (0.55 + 0.4 * beat) * exp(-abs(in_ - 2.4) / 0.9); c *= smoothstep(0.0, 1.2, in_) * 0.8 + 0.2; c = mix(c, c * 0.22, smoothstep(0.02, 0.45, near(k.ink, k.cap)) * 0.85); return vec4(mix(c, vec3(1.12), fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.07 halo=0.30
vec4 halo(Digit k) { float d = max(k.d, 0.0) / k.cap, a = near(k.d, 1.15 * k.cap) * 0.92; if (k.gone >= 0.0) a *= 1.0 - sat((k.gone - 0.4) * 4.0); return vec4(#FF4FD8 * 0.10 * a * exp(-d * 12.0), a); }
vec4 digit(Digit k) {
    float a = fill(k.d); if (a <= 0.0) return vec4(0.0); vec2 q = k.p / k.cap; float x = sat(-k.d / (0.030 * k.cap)); vec3 c = mix(#F2C9F4, vec3(1.16), smoothstep(0.0, 0.8, x));
    // White, with a line of small lamps along the middle that run.
    c += neon(q.y * 0.6 + q.x * 0.4 - uT.x * 0.3) * 0.16 * smoothstep(0.7, 1.0, sat(-k.d / (0.10 * k.cap))) + neon(k.seed + uT.x) * 0.25 * k.fresh * k.fresh;
    if (k.gone >= 0.0) { float i = 1.0 - smoothstep(0.03, 0.60, uClear.x), r = length((k.P - uWas.xy) / (uWas.zw + 0.25 * unitPx())) * 0.75, in_ = smoothstep(i * 1.35 + 0.02, i * 1.35, r); a *= in_ * step(k.gone, 0.62); } return vec4(c, 1.0) * a;
}
//@sprites glitter count=230 when=boom life=1.5 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.35, vec2(1.0, 5.6), 1.7, 1.9, 1.5, P, V, t, h, w)) { gl_Position = GONE; return; }
    float turn = pow(abs(cos(t * (6.0 + 9.0 * h.z) + h.w * 6.28)), 3.0); vP = corner(); vC = mix(neon(h.w * 3.0), vec3(1.0), 0.35) * (0.15 + 1.7 * turn) * (1.0 - smoothstep(0.9, 1.5, t)); gl_Position = place(P + rot(h.y * 6.28 + t * 3.0) * vP * (3.0 + 5.0 * h.w) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * smoothstep(1.0, 0.8, max(abs(vP.x), abs(vP.y))), 0.0); }
