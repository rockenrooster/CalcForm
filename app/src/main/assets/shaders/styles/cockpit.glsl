// Cockpit. Inside the head of a giant robot, high above a city. = locks on, charges and fires; AC shuts everything down and boots again.
//@style name="Cockpit" tagline="Pilot, your numbers please" base=#071019 accent=#38E8FF ink=#E9FDFF dim=#9CCAD6 halo=#F0020A10 panel=#0C1A26 edge=#5038E8FF onaccent=#00222A font=monospace weight=600 tracking=0.04 caps=1
//@type set=segment pen=0.150 ends=flat track=0.17 slant=0.08 change=cut seconds=0.06 leave=own leaving=0.85 slam=0.7 tiny=#B9F8FF rim=#021018 small=geo
//@pad shape=hex radius=0.3 gap=5 margin=4 sink=2 wide=-0.01 flat=-0.02 spring=60 damping=0.9 label=0.38 pen=0.135 set=geo ends=flat hop=0.6 lit=0.35 shadow=0.50 blur=6 drop=4
//@post exposure=1.0 bloom=0.50 threshold=0.90 knee=0.5 radius=0.62 vignette=0.24 grain=0.012 shake=12 bend=0.030 wave=#59F0FF light=0.55 width=0.08
//@sound key=A3 scale=dorian room=box hall=tile wet=0.08 wetbig=0.18 digits="servo v=.35 d=.35 | sine o=1 v=.4 d=.06 | relay v=.4" operator="sine n=0,2 every=.05 o=1 v=.5 d=.05 | latch weight=.8 v=.7" function="sine n=4 o=1 v=.4 d=.05 | relay v=.5" back="sine n=3,1 every=.05 o=1 v=.4 d=.05" equals="sine n=7,7,7 every=.045 o=1 v=.6 d=.03 | glide n=0 o=-1 by=6 d=.16 v=.6 peak=.9 | zap rough=.6 at=.15 v=.9 d=.35 | boom f=52 at=.17 v=.9 d=1.3 | noise hp=400 lp=5000 at=.15 d=.4 v=.5 | rumble f=150 at=.4 d=1 v=.5 from=2 | servo n=0 at=.6 v=.3 from=1" clear="glide n=7 by=.05 d=.6 v=.7 | relay x=4 every=.11 v=.6 w=.8 | sine n=0,4,7 at=.62 every=.07 o=1 v=.5 d=.06 | servo at=.45 v=.35 d=.8" party="sine n=0,2,4,7,4,7,9,11 every=.075 o=1 v=.6 d=.07 | boom f=50 v=.7 d=1.6 | zap at=.3 v=.6 d=.4 | servo v=.4 d=1.4" no="square n=0 o=-1 d=.10 v=.4 | square n=0 o=-1 at=.14 d=.10 v=.4"
//@touch digits="tick .6" operator="click .6" equals="tick .4, tick .4 @45, tick .4 @45, thud 1 @30, spin .7 @40" clear="click .7, tick .5 @110, tick .4 @110, tick .5 @300"
//@common
const vec3 CYAN = #38E8FF;
/** Power of the machine: goes out with AC and comes back in steps. */
float power() { float t = uClear.x; return t > 1.1 || uClear.y < 0.01 ? 1.0 : t < 0.10 ? 1.0 - 8.0 * t : t < 0.45 ? 0.20 : t < 0.52 ? 0.75 : t < 0.60 ? 0.35 : min(0.55 + (t - 0.60) * 1.2, 1.0); }
/** Where the shots meet. */
vec2 aim() { return ground() + vec2(0.0, 0.62) * unitPx(); }
//@bake view format=srgb tile=160
// Outside: dusk over a city, far below. Inside: struts of the window, the console with its wells, warning stripes.
float strut(vec2 p, vec2 a, vec2 b, float w) { return sdSeg(p, a, b) - w; }
void main() {
    vec2 g = ground(), P = ((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy, p = (P - g) / unitPx(); float U = unitPx(), H = (uOut.y - g.y) / U, hz = 0.62; vec3 c;
    vec3 sky = mix(#F28A4A, #3A3F7A, smoothstep(0.0, 0.55, p.y - hz)); sky = mix(sky, #0A1230, smoothstep(0.35, 1.5, p.y - hz)); vec2 s = p - vec2(0.42, hz + 0.10); sky += #FFD9A0 * (0.9 * smoothstep(0.105, 0.098, length(s)) + 0.30 * exp(-length(s) * 5.0)); sky = mix(sky, sky * 0.72 + #6A3A5A * 0.2, smoothstep(0.05, 0.4, fbm(vec2(p.x * 1.4, p.y * 7.0), 5) + 0.12)); c = sky * 0.62;
    // Rows of towers, the nearer the darker, with lit windows.
    for (int k = 0; k < 4; k++) { float z = float(k), sc = 0.050 + 0.026 * z, i = floor(p.x / sc + z * 3.7), u = fract(p.x / sc + z * 3.7); vec4 h = hash4(i + z * 91.0); float top = hz - 0.02 - 0.10 * z + (0.07 + 0.17 * h.x * h.x) * (0.7 + 0.35 * z) * (h.y > 0.16 ? 1.0 : 0.3); if (p.y < top && u > 0.05) { vec3 b = mix(#7A4A52, #101A2C, (z + 1.0) / 4.0) * (0.55 + 0.35 * u); vec2 w = vec2(u * 5.0, (top - p.y) / sc * 4.5), j = floor(w), f = fract(w); if (f.x > 0.25 && f.x < 0.8 && f.y > 0.3 && f.y < 0.75 && hash1(j + i * 7.0 + z) > 0.62) b += mix(#FFC46A, #6FE0FF, step(0.8, hash1(j * 3.0 + i))) * (0.25 + 0.16 * z); c = mix(b, c, exp(-z * 2.0) * 0.45); } }
    // The frame: two heavy struts to the sides, one above, bolts in them.
    float d = min(min(strut(p, vec2(-0.99, -0.1), vec2(-0.70, H * 0.93), 0.052), strut(p, vec2(0.99, -0.1), vec2(0.70, H * 0.93), 0.052)), strut(p, vec2(-1.2, H * 0.985), vec2(1.2, H * 0.985), 0.060)); d = min(d, strut(p, vec2(-1.1, 0.015), vec2(1.1, 0.015), 0.030));
    float e = 0.004; vec3 m = #2B3844 * (0.70 + 0.4 * fbm(p * vec2(3.0, 60.0), 3)); float l = smoothstep(-0.050, -0.010, d); m *= 1.0 + 0.7 * l * smoothstep(0.6, -0.6, p.y - H * 0.5) * 0.0 + 0.45 * smoothstep(-0.012, -0.002, d); c *= 1.0 - 0.45 * smoothstep(0.05, 0.0, d); c = mix(c, m, fill(d * U)); c += CYAN * 0.35 * smoothstep(0.006, 0.0, abs(d + 0.040)) * step(0.05, p.y);
    if (p.y < 0.0 || (beside() && inPad(P) > 0.5)) {
        // The console: dark plates, seams, screws, little lamps.
        vec2 q = p * 2.6, i = floor(q), f = fract(q) - 0.5; float n = fbm(p * 7.0, 4), seam = 0.5 - max(abs(f.x), abs(f.y)); c = #18222C * (0.80 + 0.45 * n + 0.10 * hash1(i)); c *= 1.0 - 0.55 * smoothstep(0.018, 0.0, seam); c += #4A6070 * 0.25 * smoothstep(0.012, 0.0, abs(seam - 0.030)); vec2 b = abs(f) - 0.41; float sc = length(b); c = mix(c, #55656F * (0.6 + 0.5 * smoothstep(0.02, -0.02, b.y)), fill((sc - 0.026) / 2.6 * U)); c = mix(c, #0A0F14, fill((abs(b.x + b.y) - 0.004) / 2.6 * U) * step(sc, 0.022));
        if (p.y > -0.040 && p.y < 0.0) c = mix(#0B0B08, #D9A514, step(0.5, fract((p.x + p.y) * 8.0))) * 0.80;
    }
    o = vec4(sat(c), 1.0);
}
//@frame
float live_ = power();
//@main lively=1
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.007; vec3 c = texture(b_view, uv).rgb * (0.55 + 0.45 * live_); float b = behind(P, 0.24), dp = uOut.z, U = unitPx();
    // The display: black glass with a fine grid, brackets that lock on to the number.
    vec2 q = P - uFig.xy, h = uFig.zw + vec2(0.105, 0.10) * U, a = abs(q); c *= 1.0 - 0.90 * b; float open_ = 1.0 + 0.55 * uBoom.z * (1.0 - smoothstep(0.0, 0.12, uBoom.x)); vec2 e = h * open_, r = e - a; float edge = min(r.x, r.y), box = step(0.0, uFigB.y - 0.5);
    float br = step(0.0, edge) * step(edge, 2.2 * dp) * step(min(max(e.x - a.x, 0.0), e.x), 26.0 * dp + 0.0) * step(max(e.y - a.y, 0.0), 26.0 * dp), hot = exp(-uBoom.x * 2.2) * step(uBoom.x, 2.0); c += mix(CYAN, #FF5A3A, hot) * br * box * (0.75 + 0.9 * hot) * live_;
    // Lines of the display that run over it, and a slow sweep.
    c += CYAN * 0.035 * b * live_ * (step(fract(P.y / (5.0 * dp)), 0.22) + 1.6 * exp(-sq((fract(uT.z * 0.10) * 1.3 - 0.15 - (P.y - uPanel.y + uPanel.w) / (2.0 * uPanel.w)) / 0.05))); return c;
}
//@keys equals=live glow=1
const vec3 LAMP[5] = vec3[5](#1FC8EE, #FFAA2E, #7C8CFF, #FF4B2E, #FF5A78);
vec4 key(Key k) {
    float dp = uOut.z; if (k.d > 1.0) return vec4(0.0);
    // A lamp behind milky plastic in a frame of dark metal.
    float in_ = -k.d / dp; vec3 L = LAMP[k.kind], c = mix(#0C1218, #3C4C58, 0.5 + 0.5 * k.p.y / k.b.y) * (in_ < 1.2 ? 1.5 : 1.0); float w = 4.6, face = smoothstep(w - 0.6, w + 0.6, in_), on = live_ * (0.30 + 0.95 * k.hot + 0.55 * max(k.down, 0.0)); vec2 q = k.p / k.b;
    if (k.kind == 3) { float t = uBoom.x, pulse = 0.5 + 0.5 * sin(uT.z * 1.3); on += live_ * (0.10 * pulse + 0.8 * uBoomB.w); if (in_ > w && abs(q.x) > 0.80) c = c; }
    vec3 g = #05090D + L * (0.10 + 0.20 * exp(-dot(q, q) * 1.4)) * (0.7 + 1.8 * on) + L * 0.10 * smoothstep(0.55, 0.75, fract((k.P.x + k.P.y * 0.577) / (7.0 * dp))) * on; g += vec3(0.75, 0.9, 1.0) * 0.07 * smoothstep(0.02, 0.0, abs(q.y - 0.52 + 0.06 * q.x) - 0.16); c = mix(c, g, face);
    c += L * (exp(-abs(in_ - w) / 0.9) * (0.55 + 1.2 * on) + 0.16 * exp(-abs(in_ - w) / 4.0)) * live_ * step(1.2, in_);
    c = mix(c, #03070A, smoothstep(0.02, 0.5, near(k.ink, k.cap)) * 0.78); return vec4(mix(c, mix(L, vec3(1.0), k.kind == 0 ? 0.80 : 0.68) * (0.75 + 0.45 * live_ + 0.4 * k.hot), fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.05 halo=0.28
vec4 halo(Digit k) { float d = max(k.d, 0.0) / k.cap, a = near(k.d, 1.1 * k.cap) * 0.94; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 3.0); return vec4(#0E6E86 * 0.26 * a * exp(-d * 11.0), a); }
vec4 digit(Digit k) {
    float a = fill(k.d); if (a <= 0.0) return vec4(0.0); float x = sat(-k.d / (0.050 * k.cap)); vec3 c = mix(#58E6FA, #D6FCFF * 1.25, smoothstep(0.0, 0.75, x)); c *= 0.93 + 0.07 * step(0.4, fract(k.P.y / (2.0 * uOut.z)));
    if (k.gone >= 0.0) c *= 1.0 + 1.5 * exp(-k.gone * 9.0); else c *= mix(1.0, power(), 0.25); c = mix(c, #FFF2E0 * 1.4, 0.45 * k.fresh * k.fresh); return vec4(c, 1.0) * a;
}
//@leave
// Switched off like an old tube: to a line, to a point.
void leave(inout Leave l) { float t = max(l.t - 0.16 * turnOf(l), 0.0), y = smoothstep(0.03, 0.17, t), x = smoothstep(0.17, 0.34, t); l.grow *= vec2(mix(1.0 + 0.45 * y, 0.02, x), mix(1.0, 0.035, y)); l.fade *= step(t, 0.36); }
//@sprites beams count=16 fixed=1 when=boom life=0.7 blend=add
// Two shots from the shoulders, over the console, into the distance.
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7; float side = gl_InstanceID < 8 ? -1.0 : 1.0; vec4 r = uRing[slot]; float n = boomOf(slot), t = r.z - 0.13, U = unitPx(), next = n < uBoomB.z - 0.5 ? uRing[(slot + 1) & 7].z : 0.0; if (t < 0.0 || t > 0.42 || next > 0.20) { gl_Position = GONE; return; }
    vec2 A = vec2(uPanel.x + side * 1.08 * uPanel.z, r.y - 0.2 * U), B = aim() + (hash2(n * 3.7) - 0.5) * 0.12 * U, d = B - A; float l = length(d); d /= l; float head = min(t / 0.07, 1.0), tail = smoothstep(0.12, 0.30, t); vec2 c = corner(); float y = mix(tail, head, c.y * 0.5 + 0.5), w = mix(0.135, 0.006, pow(y, 0.55)) * U * (0.6 + 0.6 * r.w);
    vP = vec2(c.x, y); vC = vec4(side < 0.0 ? #38E8FF : #7CF2FF, (1.0 - smoothstep(0.10, 0.40, t)) * (0.55 + 0.6 * r.w)); gl_Position = place(mix(A, B, y) + vec2(-d.y, d.x) * c.x * w);
}
//@frag
vec4 sprite() { float x = vP.x * vP.x; return vec4((vC.rgb * (exp(-x * 5.0) - 0.0067) * 0.9 + vec3(1.0) * exp(-x * 60.0) * 1.3) * vC.w * (0.85 + 0.15 * sin(vP.y * 90.0 - uT.x * 60.0)), 0.0); }
//@sprites hits count=176 when=boom life=1.2 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    // Sparks where the shots land, and from the trigger.
    vec2 P, V; float t, w; vec4 h; if (!burst(1.4, vec2(0.8, 5.0), 2.3, 2.4, 1.2, P, V, t, h, w)) { gl_Position = GONE; return; }
    bool far = (gl_InstanceID >> 3) % 2 == 0; t = far ? t - 0.20 : t; if (t < 0.0) { gl_Position = GONE; return; } if (far) { float a = h.y * TAU, v = (0.3 + 1.5 * h.z) * unitPx(), e = (1.0 - exp(-3.0 * t)) / 3.0; P = aim() + vec2(cos(a), sin(a)) * v * e - vec2(0.0, 0.5 * t * t * unitPx()); V = vec2(cos(a), sin(a)) * v; }
    vP = corner(); vC = (far ? mix(#FFB04A, #FFFFFF, h.w) : mix(CYAN, #FFFFFF, h.w)) * (1.0 - smoothstep(0.3, 1.0, t)) * 1.5; gl_Position = streak(P, V, vP, 1.7 * uOut.z, (3.0 + 0.008 * length(V) / uOut.z) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.5), 0.0); }
//@sprites lights count=170 when=party life=2.7 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } vP = corner(); vC = (h.w < 0.5 ? CYAN : h.w < 0.75 ? #FFAA2E : #FF5A78) * step(0.3, fract(t * 7.0 + h.x)) * (1.0 - smoothstep(1.9, 2.6, uParty.x)) * 1.4; gl_Position = place(P + rot(0.785) * vP * (4.0 + 5.0 * h.z) * uOut.z); }
//@frag
vec4 sprite() { float d = max(abs(vP.x), abs(vP.y)); return vec4(vC * (0.9 * smoothstep(0.55, 0.45, d) + 0.4 * exp(-d * 4.0) - 0.007), 0.0); }
