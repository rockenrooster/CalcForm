// Fireworks. A harbour on the last night of the year. Every = is a rocket that climbs from the key and opens behind the number.
//@style name="Fireworks" tagline="Light the fuse!" base=#060817 accent=#FFC76A ink=#FFF6E4 dim=#D5CDE0 halo=#F0050614 panel=#10122B edge=#50FFC76A onaccent=#1C1002 font=sans-serif weight=500 tracking=0.03
//@type set=geo pen=0.140 track=0.12 stroke=1 change=melt seconds=0.24 leave=stay leaving=1.35 slam=1 tiny=#FFF4D8 rim=#050614
//@pad shape=round radius=0.70 gap=9 margin=4 sink=3 wide=-0.01 flat=-0.03 spring=34 damping=0.5 label=0.38 pen=0.135 hop=1.0 lit=0.45 shadow=0
//@post exposure=1.0 bloom=0.60 threshold=0.90 knee=0.5 radius=0.72 vignette=0.20 grain=0.014 shake=8 bend=0.022 wave=#FFD9A0 light=0.45 width=0.12
//@sound key=D4 scale=penta room=water hall=space wet=0.12 wetbig=0.34 digits="snap v=.7 | tine v=.5 d=.35" operator="snap v=.8 | thump f=100 v=.6 | tine o=-1 v=.4" function="snap v=.6 | tine o=1 v=.35 d=.25" back="snap v=.6 | hiss d=.16 v=.4" equals="whistle n=7 by=1.6 d=.28 v=.55 | whoosh f=500 to=2600 d=.28 peak=.9 v=.35 follow=0 | boom f=58 at=.27 v=1 d=1.7 | noise hp=250 lp=3500 at=.27 d=.22 v=.8 | crackle count=80 at=.40 d=1.3 v=.9 fade=.4 | sparkle at=.35 d=1.4 count=40 v=.4 from=1 | boom f=48 at=.55 v=.6 d=1.6 from=4" clear="ignite v=.7 | hiss d=1.1 v=.7 | crackle count=70 d=1.1 v=.7 | tine n=9,7,5,2,0 every=.13 at=.1 v=.3 w=.8" party="whistle n=5 by=1.5 d=.3 v=.5 | whistle n=7 by=1.5 d=.3 at=.18 v=.5 | boom f=56 at=.3 v=.9 d=1.8 | boom f=50 at=.62 v=.8 d=1.8 | noise hp=250 lp=3500 at=.3 d=.2 v=.6 | noise hp=250 lp=3500 at=.62 d=.2 v=.6 | crackle count=140 at=.45 d=2 v=.9 | bell n=0,2,4,7 at=.7 every=.12 v=.4" no="snap v=.7 | hiss d=.25 at=.03 v=.6"
//@touch digits="tick .5" operator="click .6" equals="rise .7, thud 1 @20, tick .5 @130, tick .4 @50, tick .3 @50, tick .2 @50" clear="spin .4, tick .5 @200, tick .4 @90, tick .3 @90"
//@common
/** The water line, px. */
float quay() { return ground().y + 0.255 * unitPx(); }
vec3 flame(float x) { x = fract(x) * 6.0; return x < 1.0 ? #FFB43A : x < 2.0 ? #FF4A5E : x < 3.0 ? #57D8FF : x < 4.0 ? #7BFF6A : x < 5.0 ? #D07BFF : #FFF0C8; }
/** Where the rocket of a ring opens: behind the number or next to it. */
vec2 opensAt(float n) { vec2 h = hash2(n * 3.7 + 1.3); return vec2(uPanel.x + (h.x - 0.5) * 1.25 * uPanel.z, uPanel.y + (0.18 + 0.50 * h.y) * uPanel.w); }
const float RISE = 0.27;
//@bake harbour format=srgb tile=160
// Hills, a town with its lights, a bridge, ships at their moorings, and all of it once more in the water.
float town(vec2 p, float z, out vec3 light) {
    float w = 0.060 + 0.030 * z, x = p.x / w + z * 5.3, i = floor(x), u = fract(x); vec4 h = hash4(i + z * 77.0); float top = 0.035 + (0.05 + 0.20 * h.x * h.x) * (1.0 - 0.45 * smoothstep(0.2, 1.1, abs(p.x + 0.25))) * (1.15 - 0.3 * z); if (h.y > 0.78) top += 0.030 * (1.0 - abs(u - 0.5) * 2.0);
    vec2 g = vec2(u * 4.0, p.y / 0.021), j = floor(g), f = fract(g); light = mix(#FFC46A, #FFE9C0, h.w) * step(0.60, hash1(j + i * 3.0 + z * 9.0)) * step(0.2, f.x) * step(f.x, 0.75) * step(0.25, f.y) * step(f.y, 0.75) * step(p.y, top - 0.012); return top;
}
vec3 shore(vec2 p) {
    vec3 c = mix(#1C1F4A, #080A20, smoothstep(0.0, 1.3, p.y)); c += #6A3A5A * 0.35 * exp(-p.y * 4.5); vec2 q = p * unitPx() / uOut.z / 21.0, i = floor(q); vec4 h = vec4(hash2(i), hash2(i + 9.0)); vec2 f = fract(q) - 0.2 - 0.6 * h.yz; c += vec3(0.8, 0.85, 1.0) * step(h.x, 0.20) * pow(h.w, 4.0) * exp(-dot(f, f) * 260.0) * smoothstep(0.1, 0.5, p.y);
    float m = 0.085 + 0.060 * sin(p.x * 2.1 + 1.0) + 0.030 * sin(p.x * 5.3); c = mix(c, #0E1030, fill((p.y - m) * unitPx()));
    // A bridge hung on two towers.
    float d = 9.0; for (int k = 0; k < 2; k++) { float x0 = 0.42 + 0.46 * float(k); d = min(d, max(abs(p.x - x0) - 0.010, p.y - 0.30)); } float s = abs(fract((p.x - 0.42) / 0.46) - 0.5) * 2.0, cable = 0.105 + 0.185 * s * s; if (p.x > 0.18) { d = min(d, abs(p.y - cable) - 0.0035); d = min(d, abs(p.y - 0.082) - 0.007); if (p.y < cable && p.y > 0.08) d = min(d, abs(fract(p.x / 0.0385) - 0.5) * 0.0385 - 0.0012); } c = mix(c, #1A1C40, fill(d * unitPx())); if (p.x > 0.18) { vec2 b = vec2((fract(p.x / 0.0385) - 0.5) * 0.0385, p.y - cable - 0.004); c += #FFD9A0 * 0.9 * exp(-dot(b, b) * 90000.0); }
    for (int k = 1; k >= 0; k--) { vec3 l; float top = town(p, float(k), l); c = mix(c, (k == 1 ? #12143A : #090A20) + l * (k == 1 ? 0.45 : 0.85), fill((p.y - top) * unitPx())); } return c;
}
void main() {
    vec2 P = ((bakeUv() - 0.5) / 0.95 + 0.5) * uOut.xy, p = vec2(P.x - uPanel.x, P.y - quay()) / unitPx(); vec3 c; float a = 0.0; if (p.y > 0.0) c = shore(p);
    else { float d = -p.y; c = vec3(0.0); for (int i = 0; i < 10; i++) { float j = (float(i) + 0.5) / 10.0; c += shore(vec2(p.x + 0.012 * sin(d * 60.0 + j * 9.0) * d, d * (0.55 + 0.9 * j) + 0.10 * j * d)); } c = c / 10.0 * 0.72 * exp(-d * 0.35); c = mix(c, #04061A, smoothstep(0.4, 2.0, d) * 0.6); a = 1.0; float w = fbm(vec2(p.x * 5.0 / (0.3 + d), 6.0 / (0.12 + d)), 4); c *= 0.85 + 0.5 * w; if (d < 0.012) c *= 0.45; }
    // Two boats asleep.
    for (int k = 0; k < 2; k++) { vec2 q = (p - vec2(k == 0 ? -0.62 : -0.10, -0.055 - 0.05 * float(k))) / (k == 0 ? 1.0 : 1.35); float hull = max(max(abs(q.x) - 0.105 + 0.5 * max(-q.y, 0.0), -q.y - 0.020), q.y - 0.012 - 0.6 * q.x * q.x), cab = sdBox(q - vec2(-0.02, 0.030), vec2(0.035, 0.020)), mast = max(abs(q.x - 0.03) - 0.0022, abs(q.y - 0.075) - 0.065); c = mix(c, #0B0C1E, fill(min(min(hull, cab), mast) * unitPx())); c += #FFC46A * exp(-dot(q - vec2(-0.02, 0.032), q - vec2(-0.02, 0.032)) * 14000.0) + #FF5A4A * 0.9 * exp(-dot(q - vec2(0.03, 0.142), q - vec2(0.03, 0.142)) * 30000.0); }
    o = vec4(sat(c), a);
}
//@back scale=0.25
// The light of the fireworks on smoke and water.
vec4 back(vec2 P) {
    float U = unitPx(), y0 = quay(); vec3 c = vec3(0.0); vec2 Q = P.y < y0 ? vec2(P.x + (texture(uFbm, vec2(P.x / U * 0.8, P.y / U * 1.6 + uT.z * 0.03)).r - 0.5) * 0.20 * U, 2.0 * y0 - P.y) : P; float smoke = 0.55 + 0.9 * texture(uFbm, Q / U * 0.30 + vec2(uT.z * 0.004, 0.0)).r;
    for (int i = 0; i < 4; i++) { vec4 w = uWave[i]; float t = w.z - RISE; if (w.z > 0.94 || t < 0.0) continue; float n = uBoomB.z - float(i); vec2 d = (Q - opensAt(n)) / U; if (P.y < y0) d.y *= 0.45; float l = dot(d, d); c += flame(hash1(n * 5.1)) * (0.44 * exp(-l * 3.0) + 0.06) * exp(-t * 3.6) * w.w * smoke; }
    vec4 h = hash4(floor(uT.z / 5.0) + 3.0); float t = fract(uT.z / 5.0) * 5.0; vec2 d = (Q - vec2(uPanel.x + (h.x - 0.5) * 1.8 * uPanel.z, y0 + (0.30 + 0.25 * h.y) * U)) / U; c += flame(h.z) * 0.20 * exp(-dot(d, d) * 26.0) * smoothstep(0.0, 0.12, t) * exp(-t * 1.6) * step(h.w, 0.8); return vec4(c, 1.0);
}
//@main
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.95 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.006; float under = sat((quay() - P.y) / unitPx()); uv.x += (texture(uFbm, vec2(P.x * 1.4, P.y * 5.0) / unitPx() * 0.6 + vec2(0.0, uT.z * 0.04)).r - 0.5) * 0.016 * min(under * 3.0, 1.0);
    return (texture(b_harbour, uv).rgb * 1.15 + texture(uBack, P / uOut.xy).rgb) * (1.0 - 0.88 * behind(P, 0.30));
}
//@keys
const vec3 RIM[5] = vec3[5](#FF9A3C, #FFD27A, #B9A4FF, #FF5A3C, #FF6F8A);
vec4 key(Key k) {
    float dp = uOut.z; if (k.d > 4.0 * dp) return vec4(0.0);
    // Black lacquer; its edge glows like the end of a fuse.
    float in_ = -k.d / dp; vec3 R = RIM[k.kind]; vec2 q = k.p / k.b; float glow = texture(uFbm, k.P / (46.0 * dp) + k.seed).r; vec3 c = #0A0A14 + #2A2A44 * 0.35 * smoothstep(-0.6, 1.0, q.y) + vec3(0.9, 0.95, 1.0) * 0.065 * smoothstep(0.02, -0.02, abs(q.y - 0.44 + 0.10 * q.x) - 0.22) * smoothstep(2.0, 6.0, in_);
    if (k.kind == 3) c = mix(c, #7A1410 * (0.75 + 0.35 * q.y), 0.85) + #FF5A2A * uBoomB.w * (0.3 + 0.2 * sin(uT.x * 25.0)); float e = abs(in_ - 1.6), hot = 0.45 + 0.75 * glow + 1.3 * k.hot + 0.8 * max(k.down, 0.0);
    c += R * (1.25 * exp(-e * e * 0.9) * hot + 0.16 * exp(-in_ / 6.0) * hot); c = mix(c, c * 0.35, smoothstep(0.02, 0.5, near(k.ink, k.cap)) * 0.8); float a = fill(k.d); vec4 o = vec4(mix(c, mix(R, #FFF8E8, k.kind == 0 ? 0.88 : 0.72) * (1.08 + 0.4 * k.hot), fill(k.ink)), 1.0) * a; o.rgb += R * 0.16 * hot * exp(min(in_, 0.0) / 1.8) * (1.0 - a); return o;
}
//@digits reach=0.10 halo=0.30
/** How far the fuse has burnt along a figure, 0..1.15; 0 while it stays. */
float burnt(Digit k) { return k.gone < 0.0 ? 0.0 : sat((k.gone - 0.03 - 0.28 * k.turn / max(k.many - 1.0, 1.0)) / 0.72) * 1.15; }
vec4 halo(Digit k) { float d = max(k.d, 0.0) / k.cap, a = near(k.d, 1.15 * k.cap) * 0.92; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 1.4); return vec4(#B8641C * 0.16 * a * exp(-d * 11.0), a); }
vec4 digit(Digit k) {
    vec2 q = k.p / k.cap; float x = sat(-k.d / (0.060 * k.cap)), n = texture(uNoise, k.P / (256.0 * uOut.z) * 1.6 + vec2(uT.x * 0.9, uT.x * 0.7)).r; vec3 c = mix(#FFC663, #FFFAEE * 1.35, smoothstep(0.0, 0.65, x)) + vec3(1.0, 0.85, 0.5) * step(0.90, n) * 0.5 + vec3(0.6, 0.5, 0.3) * k.fresh * k.fresh;
    if (k.gone < 0.0) return vec4(c, 1.0) * fill(k.d);
    // The fuse: bright where it burns, ash behind, and sparks around the burning end.
    float b = burnt(k), u = k.u, f = u - b; vec3 ash = #3A2A2E * (0.6 + n); vec4 r = vec4(mix(ash, c, step(0.0, f)), 1.0) * fill(k.d) * (f < 0.0 ? smoothstep(-0.55, -0.05, f) : 1.0); if (b > 0.0 && b < 1.14) { float s = exp(-abs(f) * 16.0); r.rgb += (vec3(1.0, 0.80, 0.45) * 1.6 * fill(k.d) + #FFB04A * 1.3 * step(0.72, n) * exp(-max(k.d, 0.0) / k.cap * 14.0)) * s; } return r;
}
//@sprites rockets count=8 fixed=1 when=boom life=0.32 blend=add
VARY vec2 vP; flat VARY float vA;
//@vert
void main() { int slot = gl_InstanceID; vec4 r = uRing[slot]; float n = boomOf(slot), t = r.z / RISE; if (t > 1.0) { gl_Position = GONE; return; } vec2 A = r.xy, B = opensAt(n); float e = 1.0 - (1.0 - t) * (1.0 - t); vec2 P = mix(A, B, e), V = B - A; vP = corner(); vA = 1.0 - 0.5 * t; gl_Position = streak(P - normalize(V) * 0.10 * unitPx(), V, vP, 5.0 * uOut.z, 0.13 * unitPx()); }
//@frag
vec4 sprite() { float y = vP.y * 0.5 + 0.5; return vec4((vec3(1.0, 0.75, 0.40) * exp(-vP.x * vP.x * (4.0 + 22.0 * y)) * y * y * 1.6 + vec3(1.6) * exp(-dot(vec2(vP.x, (y - 0.95) * 14.0), vec2(vP.x, (y - 0.95) * 14.0)) * 5.0)) * vA, 0.0); }
//@sprites shells count=1120 when=boom life=1.9 blend=add
// The shell opens: a ball of stars, some with a tail, some that crackle at the end; the last part of them is their image in the water.
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float n = boomOf(slot), id = float(gl_InstanceID >> 3), U = unitPx(), t = r.z - RISE; vec4 h = hash4(id * 1.37 + n * 11.0), k = hash4(n * 5.9 + 3.0); if (t < 0.0 || t > 1.55 || h.x > 0.62 + 0.38 * r.w) { gl_Position = GONE; return; }
    // Kinds of shell: a full ball, a ring, two colours one in the other.
    float a = h.y * TAU, z = k.x < 0.25 ? 0.96 + 0.04 * h.z : k.x < 0.55 ? (h.w < 0.35 ? 0.45 : 0.97) : sqrt(1.0 - sq(h.z * 2.0 - 1.0)) * (0.85 + 0.15 * h.w); vec2 d = vec2(cos(a), sin(a)); if (k.x < 0.25) d.y *= 0.45 + 0.5 * k.y; float v = (2.1 + 1.6 * r.w) * z * U, e = (1.0 - exp(-2.7 * t)) / 2.7; vec2 P = opensAt(n) + d * v * e - vec2(0.0, 0.42 * t * t * U), V = d * v * exp(-2.7 * t) - vec2(0.0, 0.84 * t * U);
    vec3 c = flame(k.x < 0.55 && h.w < 0.35 ? k.z + 0.37 : hash1(n * 5.1)); float life = 1.0 - smoothstep(0.55 + 0.45 * h.z, 1.10 + 0.45 * h.z, t); if (k.w > 0.5 && t > 0.7) life *= step(0.45, fract(uT.x * 13.0 + h.w * 7.0)) * 1.5; c = mix(vec3(1.0, 0.95, 0.85) * 1.6, c * 1.5, smoothstep(0.02, 0.22, t)) * life; float w = 1.9, y0 = quay();
    if (id > 111.0) { P.y = y0 - (P.y - y0) * 0.55; V = vec2(V.x * 0.3, U); c *= 0.22; w = 2.6; if (P.y > y0) c *= 0.0; P.x += sin(P.y / U * 60.0 + uT.x * 5.0) * 0.010 * U; }
    vP = corner(); vC = c * (1.0 - 0.75 * behind(P, 0.02)); gl_Position = streak(P, V, vP, w * uOut.z, (2.8 + 0.030 * length(V) / uOut.z) * uOut.z);
}
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.2), 0.0); }
//@sprites fuse count=120 when=clear life=1.4 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() { vec4 h = hash4(float(gl_InstanceID) + 5.0); float U = unitPx(), t = uClear.x - 0.05 - 0.95 * h.x; if (t < 0.0 || t > 0.45 || h.y > 0.25 + 0.75 * uClear.y) { gl_Position = GONE; return; } vec2 at = uWas.xy + (vec2(sat(h.x * 0.35 + 0.65 * h.z), h.w) * 2.0 - 1.0) * uWas.zw, v = vec2((h.y - 0.5) * 2.4, (h.w - 0.35) * 1.8) * U; vP = corner(); vC = mix(#FFA63C, #FFF4D8, h.w) * (1.0 - t / 0.45) * 1.5; gl_Position = streak(at + v * t - vec2(0.0, 1.2 * t * t * U), v - vec2(0.0, 2.4 * t * U), vP, 1.4 * uOut.z, 5.0 * uOut.z); }
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.2), 0.0); }
//@sprites gold count=260 when=party life=2.7 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } vP = corner(); vC = mix(#FFB43A, #FFF6E0, h.w) * (0.5 + 0.6 * step(0.4, fract(t * 11.0 + h.x * 9.0))) * (1.0 - smoothstep(1.8, 2.6, uParty.x)) * 1.4; gl_Position = streak(P, V, vP, 1.8 * uOut.z, (3.0 + 0.016 * length(V) / uOut.z) * uOut.z); }
//@frag
vec4 sprite() { return vec4(vC * exp(-dot(vP, vP) * 4.2), 0.0); }
