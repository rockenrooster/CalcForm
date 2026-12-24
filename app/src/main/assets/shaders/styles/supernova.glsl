// Supernova. A star burns behind the = key, in a cloud of its own light. The keys are dark glass, and their rims catch it.
//@style name="Supernova" tagline="A star waits behind the equals key" base=#03040D accent=#8FB8FF ink=#F2F6FF dim=#C3CDEC halo=#E6020309 panel=#0A0D1E edge=#40A9C2FF onaccent=#040814 font=sans-serif-light weight=400 tracking=0.06
//@type set=geo pen=0.125 track=0.115 change=melt seconds=0.26 leave=spiral leaving=1.25 slam=1 tiny=#FFFFFF rim=#04081E
//@pad shape=round radius=0.50 gap=9 margin=2 sink=2 wide=-0.02 flat=-0.04 spring=30 damping=0.40 label=0.36 pen=0.105 hop=1.9 lit=0.62 shadow=0
//@post exposure=1.0 bloom=0.80 threshold=0.95 knee=0.5 radius=0.75 vignette=0.10 grain=0.012 shake=10 bend=0.060 wave=#CFE0FF light=3.4 width=0.10
//@sound key=D4 scale=lydian room=studio hall=space wet=0.22 wetbig=0.36 digits="glass v=.8 d=.6 | ping o=1 v=.22 d=.5" operator="bell v=.6 d=.5 | thump f=95 v=.6" function="glass n=0,1 every=.05 v=.6 d=.4" back="glide n=2 by=.5 d=.35 v=.6 | noise hp=3000 lp=9000 d=.3 v=.15" equals="whoosh f=3200 to=180 d=.25 peak=.92 v=.55 follow=0 | boom at=.09 f=46 v=1 d=1.3 | glass n=0,2,4 o=1 at=.14 every=.07 v=.55 w=.7 d=.8 | bell n=0 at=.1 v=.4 from=2 | sparkle at=.2 d=1.2 count=40 v=.45 from=3 | boom at=.24 f=38 v=.55 d=1.5 from=5" clear="glide n=4 o=1 by=.08 d=2.6 v=.6 peak=.25 | rumble f=120 d=.8 v=.9 peak=.6 | whoosh f=2200 to=110 d=2.2 v=.6 peak=.7" party="bell n=0,2,4,5,7 o=0 every=.09 v=.7 w=.6 | glass n=4,7,9 o=1 at=.4 every=.12 v=.5 | boom f=44 v=.7 d=1.8 | sparkle d=2 count=70 v=.5" no="glass n=1,0 o=-1 every=.1 v=.6 d=.3"
//@touch digits="tick .4" operator="click .5" equals="swell .3, click 1 @0, thud 1 @20, tick .5 @70, tick .3 @70" clear="swell .7, swell .4, tick .6"
//@common
/** The star: behind the = key, wherever that is. */
vec2 star() { return uKeyBox[18].xy; }
//@bake sky format=srgb tile=192
// Clouds of glowing gas around the star, dust in front of them, stars in between. Dark where the number stands.
float cloud(vec2 p, int n) { float a = 0.5, s = 0.0; for (int i = 0; i < n; i++) { s += a * gnoise(p); p = rot(0.7) * p * 2.03 + 11.3; a *= 0.52; } return s; }
vec3 points(vec2 P, float cell, float dens, float size) {
    vec2 g = P / cell, i = floor(g); vec4 h = vec4(hash2(i), hash2(i + 71.3)); if (h.x > dens) return vec3(0.0);
    vec2 r = (fract(g) - 0.25 - 0.5 * h.yz) * cell; float m = pow(h.w, 5.0); return mix(#FFC79A, #A9C8FF, h.y) * (0.25 + 1.6 * m) * exp(-dot(r, r) / sq(size * (0.7 + 0.8 * m)));
}
void main() {
    vec2 P = ((bakeUv() - 0.5) / 0.94 + 0.5) * uOut.xy, p = (P - star()) / unitPx(); float r = length(p);
    vec2 w = vec2(cloud(p * 0.9 + 3.0, 4), cloud(p * 0.9 - 7.0, 4)); float n = cloud(p * 0.75 + w * 1.3, 6), m = cloud(p * 1.5 - w * 0.9 + 5.0, 6), k = cloud(p * 3.4 + w * 2.0, 5);
    float gas = smoothstep(-0.28, 0.55, n) * exp(-r * 0.42), veil = smoothstep(-0.16, 0.50, m) * (0.25 + 0.75 * exp(-r * 0.30));
    vec3 c = #02030A;
    c += mix(#FF8A3C, #D0246E, smoothstep(0.1, 1.0, r + n * 0.6)) * gas * gas * 1.15;
    c += mix(#A02BE8, #1273D8, smoothstep(0.8, 3.2, r - m * 1.2)) * veil * 0.95;
    c += #2FE0E8 * pow(sat(k * 1.5 + m * 0.9 + 0.05), 2.0) * 0.55; c += #FF4F9E * pow(sat(n * 1.3 - m * 0.5 + 0.1), 3.0) * 1.1;
    float dust = smoothstep(0.02, 0.50, cloud(p * 1.15 + w * 1.7 + 19.0, 6)); c *= 1.0 - 0.80 * dust;
    vec3 s = points(P, 34.0, 0.16, 0.9) * 0.5 + points(P + 500.0, 92.0, 0.30, 1.3); c += s * (1.0 - 0.7 * dust);
    vec2 q = (P - uBox.xy) / (uBox.zw * vec2(1.15, 0.80)); q *= q; c *= 1.0 - 0.62 * exp(-dot(q, q) * 1.0);
    o = vec4(sat(c), 1.0);
}
//@back scale=0.25
// The light of the star itself, its rays, and the shells it throws off.
vec4 back(vec2 P) {
    vec2 d = P - star(); float U = unitPx(), r = length(d) / U, own = step(abs(uFlash.y - uBoom.x), 0.03), t = uBoom.x;
    // It draws itself together for a moment and then blows; the engine says how often it may.
    float heart = 1.0 - 0.75 * own * smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.08, 0.11, t)) + 1.9 * uFlash.x * smoothstep(0.08, 0.12, uFlash.y) + 0.35 * uAccent.w + 0.8 * uBoomB.w;
    vec2 u = d / (r * U + 1.0); float ray = texture(uFbm, u * 0.21 + vec2(uT.z * 0.006, 0.0)).r * 0.6 + texture(uFbm, u * 0.55 - vec2(0.0, uT.z * 0.010)).g * 0.4; ray = smoothstep(0.38, 0.72, ray);
    vec3 c = mix(#FFF1DC, #FF8B4A, smoothstep(0.0, 0.9, r)) * (0.016 / (r * r + 0.020) + 0.30 * exp(-r * 2.6)) * heart;
    c += mix(#FFD2A0, #6FA0FF, smoothstep(0.1, 1.6, r)) * ray * exp(-r * 1.7) * 0.42 * heart;
    for (int i = 0; i < 4; i++) {
        vec4 w = uWave[i]; if (w.z > 0.94) break;
        float a = max(w.z - 0.08, 0.0), R = 2.5 * (1.0 - exp(-a * 2.3)), x = (r - R) / (0.05 + 0.16 * R), e = exp(-a * 3.6) * w.w * step(0.001, a);
        float torn = 0.45 + 1.1 * smoothstep(0.30, 0.75, texture(uFbm, u * 0.42 + R * 0.20 + float(i) * 0.31).b);
        c += mix(#FFF3E2, #FF6A2E, smoothstep(0.15, 1.3, R)) * exp(-x * x) * torn * e * 1.5 + #5E8BFF * exp(-sq((r - R * 1.10) / 0.035)) * e * 0.5;
    }
    return vec4(c, 1.0);
}
//@main lively=1
vec3 world(vec2 P) { vec2 uv = (P / uOut.xy - 0.5) * 0.94 + 0.5 + uTilt.xy * vec2(uOut.y / uOut.x, 1.0) * 0.008; float b = behind(P, 0.30); return texture(b_sky, uv).rgb * 1.25 * (1.0 - 0.76 * b) + texture(uBack, P / uOut.xy).rgb * (1.0 - 0.6 * b); }
//@keys equals=live glow=1
const vec3 GLOW[5] = vec3[5](#6FA8FF, #FFAE52, #B08CFF, #FFE2B0, #FF5B55);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    float dp = uOut.z, y = k.p.y / k.b.y; vec3 e = sdRoundG(k.p, k.b, k.r), G = GLOW[k.kind], c; vec2 S = star() - k.P; float far = length(S) / unitPx(); vec2 dir = S / max(length(S), 1.0);
    if (k.kind == 3) {
        // Through this one the star itself is seen: boiling, darker towards the rim of the lens.
        vec2 q = k.p / k.b.y, w = q * vec2(0.20, 0.26); float lens = sat(-k.d / (k.b.y * 0.9)), t = uT.z * 0.030; w *= 0.72 + 0.28 * lens;
        float n = texture(uFbm, w + vec2(t, t * 0.6)).b * 0.75 + texture(uFbm, w * 1.9 - vec2(t * 1.4, 0.3)).r * 0.55, own = step(abs(uFlash.y - uBoom.x), 0.03) * (1.0 - smoothstep(0.08, 0.12, uBoom.x));
        float hot = n * (0.62 + 0.55 * lens) + 0.25 * k.hot + 0.45 * uBoomB.w + 0.16 * uFlash.x; c = mix(#7A1408, #FF7A1E, smoothstep(0.18, 0.52, hot)); c = mix(c, #FFE9BE * 1.35, smoothstep(0.42, 0.92, hot));
        c *= 1.0 - 0.6 * own * smoothstep(0.0, 0.06, uBoom.x); c += #FFB060 * exp(k.d / (2.2 * dp)) * 1.1;
        // The sign stands on a calm dark band of its own.
        c = mix(c, #1A0503, smoothstep(0.01, 0.30, near(k.ink, k.cap)) * 0.95); return vec4(mix(c, #FFFFFF * 1.7, fill(k.ink)), 1.0) * fill(k.d);
    }
    // Dark glass: the sky shows through a little, bent at the edge.
    c = #04060F + texture(uScene, (k.P - e.yz * exp(k.d / (7.0 * dp)) * 16.0 * dp) / uOut.xy).rgb * 0.17 + #26345E * 0.32 * smoothstep(-0.2, 1.0, y) * smoothstep(0.0, 0.9, -k.d / (k.b.y * 0.5) + 0.35);
    float face = 0.5 + 0.5 * dot(e.yz, dir), lit = 1.25 / (0.30 + 0.62 * far); vec3 warm = mix(#FFCF9A, #8DB4FF, smoothstep(0.5, 2.1, far));
    c += warm * exp(k.d / (1.3 * dp)) * (0.10 + 1.5 * face * face * face * lit) + warm * exp(-sq((k.d + 5.5 * dp) / (1.6 * dp))) * (0.02 + 0.22 * face * face * lit);
    // Pressed, it fills with light.
    vec2 q = k.p / k.b; c += G * (0.50 * k.hot + 0.45 * max(k.down, 0.0)) * exp(-dot(q, q) * 1.1);
    float glow = near(k.ink, k.cap); c = mix(c, c * 0.35, glow * 0.8); c += G * glow * 0.10;
    return vec4(mix(c, mix(G, vec3(1.0), k.kind == 0 ? 0.80 : 0.42) * 1.6, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits reach=0.05 halo=0.30
vec4 halo(Digit k) {
    float d = max(k.d, 0.0) / k.cap, a = exp(-d * 11.0) * smoothstep(0.30, 0.12, d); if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 1.6);
    return vec4(#1238E8 * (0.38 * a * exp(-d * 9.0) + 0.10 * k.fresh * a), 0.96 * a);
}
vec4 digit(Digit k) {
    float x = -k.d / k.cap; vec3 c = mix(#7FB0FF * 1.25, vec3(2.1), smoothstep(0.0, 0.032, x)); c = mix(c, #FFE0B8 * 2.2, k.fresh * k.fresh * 0.6);
    // Falling into the hole its light grows red.
    if (k.gone >= 0.0) c = mix(c, #FF5A1E * 1.3, smoothstep(0.15, 0.95, k.gone));
    return vec4(c, 1.0) * fill(k.d);
}
//@sprites hole count=1 fixed=1 when=clear life=1.35
VARY vec2 vP; flat VARY float vO;
//@vert
void main() { float t = uClear.x, open_ = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.98, 1.24, t)) * (0.55 + 0.45 * uClear.y); vO = open_; vP = corner(); gl_Position = open_ < 0.01 ? GONE : place(uBox.xy + vP * 0.80 * unitPx() * open_); }
//@frag
vec4 sprite() {
    vec2 q = rot(0.32) * vP; float l = length(q); if (l > 1.0) discard;
    // Its disc, seen from a little above: once in front of the hole and once bent over it.
    vec2 d = q * vec2(1.0, 3.1), b = q * vec2(1.0, 1.12); float rd = length(d), a = atan(d.y, d.x), n = texture(uFbm, vec2(a / TAU * 2.0 + uT.x * 0.55, rd * 0.8)).r, rim = 1.0 - smoothstep(0.80, 1.0, l), H = 0.25;
    float disc = smoothstep(0.30, 0.42, rd) * (1.0 - smoothstep(0.55, 0.98, rd)) * (0.35 + 1.4 * smoothstep(0.35, 0.75, n)), arc = exp(-sq((length(b) - 0.335) / 0.035)) * (0.6 + 0.8 * n);
    float front = step(q.y, 0.0), hole = 1.0 - smoothstep(H, H + 0.03, l), beam = 1.0 - 0.45 * d.x / max(rd, 0.01);
    vec3 light = mix(#FF5A14, #FFF0CC, smoothstep(0.75, 0.36, rd)) * disc * beam * 2.0; vec3 c = light * mix(1.0 - hole, 1.0, front) + #FFD8A0 * arc * 1.5 * (1.0 - hole * front * 0.0);
    float dark = exp(-sq(l / 0.62)) * 0.92; return vec4(c * rim, max(max(hole, dark), sat(disc * 0.7) * front) * rim);
}
//@sprites comets count=44 when=party life=2.8 blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    float id = float(gl_InstanceID) + uParty.z * 311.0, U = unitPx(); vec4 h = hash4(id); float t = uParty.x - 1.3 * h.x, life = 0.75 + 0.6 * h.y; if (t < 0.0 || t > life || uParty.x > 2.7) { gl_Position = GONE; return; }
    // Shooting stars, all from the same corner of the sky.
    vec2 dir = normalize(vec2(-0.75 + 0.18 * (h.z - 0.5), -0.66)), from = vec2(uOut.x * (0.10 + 1.25 * h.w), uOut.y * (0.80 + 0.35 * h.z)), at = from + dir * (0.2 + 2.6 * t) * U; float f = smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(life * 0.6, life, t));
    vP = corner(); vC = mix(#9CC4FF, h.y > 0.6 ? #FFC98A : #FFFFFF, h.x) * f * 2.6; float len = (0.20 + 0.25 * h.y) * U; gl_Position = place(at + dir * (vP.y - 1.0) * len * 0.5 + vec2(-dir.y, dir.x) * vP.x * 4.5 * uOut.z);
}
//@frag
vec4 sprite() { float x = abs(vP.x), y = vP.y * 0.5 + 0.5; return vec4(vC * (exp(-x * x * 26.0 / (0.12 + y)) * y * y * y + exp(-dot(vec2(vP.x, (vP.y - 0.93) * 9.0), vec2(vP.x, (vP.y - 0.93) * 9.0)) * 7.0) * 2.0), 0.0); }
//@sprites ejecta count=600 when=boom life=1.5 blend=add
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float id = float(gl_InstanceID) + boomOf(slot) * 17.3, U = unitPx(), t = r.z - 0.08; vec4 h = hash4(id);
    if (t < 0.0 || t > 1.4 || h.x > 0.35 + 0.65 * r.w) { gl_Position = GONE; return; }
    float a = h.y * TAU, v = (1.2 + 6.2 * h.z * h.z) * (0.7 + 0.5 * r.w), k = 2.1; vec2 dir = vec2(cos(a), sin(a)); float go = v * (1.0 - exp(-k * t)) / k, now = v * exp(-k * t);
    float len = (0.010 + 0.055 * now) * U, wide = (1.3 + 2.2 * h.w) * uOut.z, f = exp(-t * 2.2) * (1.0 - smoothstep(1.1, 1.4, t)); vP = corner();
    vC = vec4(mix(#FF6A2A, h.w > 0.5 ? #9CC4FF : #FFF0D4, sat(now * 0.42)) * f * 2.4, 1.0);
    gl_Position = place(star() + dir * (go * U + vP.y * len) + vec2(-dir.y, dir.x) * vP.x * wide * 2.2);
}
//@frag
vec4 sprite() { float a = exp(-vP.x * vP.x * 6.0) * smoothstep(1.0, 0.0, abs(vP.y)); return vec4(vC.rgb * a, 0.0); }
//@sprites twinkle count=34 layer=scene blend=add
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 3.0); vec2 P = h.xy * uOut.xy; float m = pow(h.z, 3.0), tw = 0.55 + 0.45 * sin(uT.x * (1.0 + 3.0 * h.w) + h.x * 50.0);
    vP = corner(); vC = mix(#FFCFA0, #B9D2FF, h.w) * tw * (0.35 + 1.5 * m) * (1.0 - 0.9 * behind(P, 0.10)); gl_Position = place(P + uTilt.xy * 8.0 * uOut.z + vP * (4.0 + 11.0 * m) * uOut.z);
}
//@frag
vec4 sprite() { vec2 a = abs(vP); float l = length(vP), x = exp(-min(a.x, a.y) * 26.0) * sq(max(1.0 - max(a.x, a.y), 0.0)); return vec4(vC * (exp(-l * l * 60.0) * 2.0 + x * 0.45), 0.0); }
