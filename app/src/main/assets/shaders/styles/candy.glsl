// Candy. Hills of sugar under a raspberry sky, keys of jelly, a number piped in white icing with a caramel edge.
//@style name="Candy" tagline="Jelly keys in a land of sweets" base=#35104E accent=#FF7DBE ink=#FFFFFF dim=#F3D3EE halo=#E62A0838 panel=#451663 edge=#40FFFFFF onaccent=#3A0A2C font=sans-serif-black weight=900 tracking=0.01
//@type set=geo pen=0.190 track=0.085 change=melt seconds=0.28 leave=pop leaving=0.95 slam=1 tiny=#FFFFFF rim=#2C0F06
//@pad shape=round radius=0.64 gap=9 margin=2 sink=3 wide=0.055 flat=-0.11 spring=27 damping=0.20 label=0.40 pen=0.175 hop=1 shadow=0.42 blur=11 drop=7
//@post exposure=1.0 bloom=0.20 threshold=1.7 knee=0.4 radius=0.55 vignette=0.16 grain=0.004 shake=5 bend=0.030 wave=#FFB3D9 light=0.32 width=0.20
//@sound key=C4 room=small hall=studio wet=0.14 wetbig=0.24 digits="marimba v=.85 | pop o=1 v=.28" operator="pop f=300 v=.75 | marimba n=0,2 every=.05 v=.6" function="kalimba n=0 v=.6 | pop f=620 v=.4" back="pop f=430 v=.8 | pop f=700 at=.05 v=.35" equals="boing o=-1 v=.55 | marimba n=0,2,4,5 every=.055 v=.85 w=.6 | pop x=8 every=.045 rise=1 o=1 j=.012 v=.32 w=.9 | kalimba n=7,9 at=.24 every=.08 v=.5 from=3 | thump f=70 v=.7 from=2" clear="glide n=0 o=-1 by=2.6 d=1.2 v=.5 peak=.8 | pop x=7 at=.2 every=.07 f=360 j=.015 v=.8 w=.9 | squelch at=.66 f=300 v=.35" party="marimba n=0,2,4,5,7,9,10 every=.075 w=.7 v=.85 | kalimba n=5,7,9 at=.6 every=.1 v=.6 | pop x=22 every=.05 at=.2 j=.02 o=1 v=.3 w=.9 | sparkle d=1.4 v=.35"
//@touch digits="tick .45" operator="click .5" equals="rise .4, click 1 @5, tick .7 @50, tick .4 @50" clear="swell .5, tick .8, tick .6 @35, tick .5 @35"
//@common
const vec3 CARAMEL = #2C0F06;
const vec3 ICING = #FFFCF6 * 1.55;
/** The colours of the sweets. */
vec3 sweet(float x) { x = fract(x) * 6.0; return x < 1.0 ? #FF3F8E : x < 2.0 ? #FFB01F : x < 3.0 ? #35D0E6 : x < 4.0 ? #8EE62E : x < 5.0 ? #F4304A : #B06BFF; }
/** A place in the land of sweets: units of the screen's shorter half, from the middle of the horizon. */
vec2 land(vec2 P) { return (P - ground()) / unitPx(); }
/** The crest of a hill. */
float hill(float x, float y0, float a, float f, float ph) { return y0 + a * sin(x * f + ph) + a * 0.35 * sin(x * f * 2.3 + ph * 1.7); }
float farHill(float x) { return hill(x, 0.26, 0.060, 2.6, 0.6); }
// The pictures are a little larger than the screen, so that they can move behind it when the phone is tilted.
vec2 wide(vec2 uv) { return ((uv - 0.5) / 0.92 + 0.5) * uOut.xy; }
//@bake sky format=srgb
// Raspberry over apricot, clouds of spun sugar to the sides.
void main() {
    vec2 p = land(wide(bakeUv())); float y = p.y * unitPx() / (uOut.y - ground().y);
    vec3 c = mix(#FF9E6B, #E2429C, smoothstep(-0.05, 0.42, y)); c = mix(c, #6A2196, smoothstep(0.25, 0.80, y)); c = mix(c, #32104F, smoothstep(0.70, 1.15, y));
    float n = texture(uFbm, p * vec2(0.20, 0.27) + vec2(0.0, 0.1)).r, m = texture(uFbm, p * vec2(0.46, 0.60) + vec2(0.0, 0.4)).g, e = texture(uFbm, p * vec2(0.40, 0.54) + vec2(0.02, 0.21)).r;
    float cloud = smoothstep(0.48, 0.72, n * 0.72 + m * 0.36 + 0.12 * abs(p.x) - 0.02) * smoothstep(0.02, 0.30, y);
    // Lit from below, where the sun has just gone down.
    c = mix(c, mix(#F277B4, #FFE0EC, sat(0.5 + (m - e) * 2.6)), cloud * 0.68);
    o = vec4(c, 1.0);
}
//@bake hills format=srgb
vec3 gloss(vec3 c, float d, float slope) {
    // Light from the upper left: a bright crest, a soft band of reflection below it, shade further down.
    c *= 1.10 - 0.55 * smoothstep(0.0, 0.85, d);
    return c + vec3(1.0, 0.93, 0.96) * (0.30 * exp(-d * 46.0) + 0.34 * exp(-sq((d - 0.075) * 34.0)) * smoothstep(0.35, -0.30, slope));
}
void main() {
    vec2 p = land(wide(bakeUv())); float U = unitPx(), x = p.x; vec4 c = vec4(0.0);
    float d = farHill(x) - p.y, a = fill(-d * U); vec3 k = mix(#C04BD8, #FFE9FB, smoothstep(-0.10, 0.10, sin((x * 0.8 + d * 1.2) * 26.0)) * 0.72); c = mix(c, vec4(gloss(k, d, cos(x * 2.6 + 0.6)), 1.0), a);
    d = hill(x, 0.10, 0.075, 2.1, 3.4) - p.y; a = fill(-d * U); vec2 g = vec2(x, d + 0.02 * sin(x * 9.0)) * 7.5, i = floor(g), f = fract(g) - 0.5;
    k = mix(#1FB9C9, #C9FFF4, smoothstep(0.27, 0.23, length(f - (hash2(i) - 0.5) * 0.35)) * 0.8); c = mix(c, vec4(gloss(k, d, cos(x * 2.1 + 3.4)), 1.0), a);
    d = hill(x, -0.10, 0.090, 1.7, 1.2) - p.y; a = fill(-d * U); k = mix(#FF5C9F, #FF86BB, 0.5 + 0.5 * sin(x * 5.0 - d * 3.0)); k = mix(k, #FFC7DD, smoothstep(0.90, 0.97, sin((x * 0.9 - d * 0.55) * 17.0)) * 0.75);
    c = mix(c, vec4(gloss(k, d, cos(x * 1.7 + 1.2)) * mix(1.0, 0.62, smoothstep(0.2, 2.4, d)), 1.0), a);
    o = vec4(sat(c.rgb), c.a);
}
//@main
vec3 world(vec2 P) {
    vec2 uv = (P / uOut.xy - 0.5) * 0.92 + 0.5, t = uTilt.xy * vec2(uOut.y / uOut.x, 1.0); vec4 h = texture(b_hills, uv + t * 0.016);
    vec3 c = texture(b_sky, uv + t * 0.005).rgb * (1.0 - h.a) + h.rgb;
    // Quiet behind the number.
    vec2 q = (P - uFig.xy) / (uFig.zw + 0.34 * unitPx()); c *= 1.0 - 0.52 * exp(-dot(q, q) * 1.5) * (1.0 - h.a);
    return c;
}
//@sprites lollipops count=3 fixed=1 layer=scene
VARY vec2 vQ; VARY vec2 vL; flat VARY vec4 vC; flat VARY float vT;
//@vert
void main() {
    int i = gl_InstanceID; float U = unitPx(), n = float(i); vec3 at = i == 0 ? vec3(-0.74, 0.62, 0.200) : i == 1 ? vec3(-0.36, 0.40, 0.125) : vec3(0.80, 0.50, 0.095);
    vC = vec4(i == 0 ? #FF3F8E : i == 1 ? #22BFE0 : #FFA51F, at.z); vT = (i == 1 ? -0.30 : 0.25) * uT.z + n * 2.0;
    // They stand with their foot in the hill and sway; = shakes them.
    float a = 0.020 * sin(uT.z * 0.8 + n * 2.0) + 0.10 * uBoom.z * wobble(uBoom.x, 15.0, 3.2) * uT.w * (i == 1 ? -1.0 : 1.0);
    vec2 c = corner(), q = vec2(c.x * at.z * 1.12, c.y > 0.0 ? at.z * 1.12 : -at.y), foot = vec2(at.x, 0.0); vQ = q;
    vec2 p = foot + rot(-a) * (q + vec2(0.0, at.y)); vL = p; gl_Position = place(ground() + (p + uTilt.xy * vec2(0.022, 0.012)) * U);
}
//@frag
vec4 sprite() {
    vec2 q = vQ; float U = unitPx(), r = vC.w, l = length(q); if (vL.y < farHill(vL.x + uTilt.x * 0.02) - 0.004) discard;
    float stick = max(abs(q.x) - 0.09 * r, q.y); vec4 c = vec4(vec3(0.92, 0.88, 0.92) * (0.75 - 1.8 * q.x / r), 1.0) * fill(stick * U);
    float a = fill((l - r) * U); if (a <= 0.0) return c;
    float w = sin(atan(q.y, q.x) * 4.0 + l / r * 7.5 + vT); vec3 k = mix(vC.rgb, vec3(1.0, 0.96, 0.97), smoothstep(-0.12, 0.12, w));
    k *= 0.55 + 0.55 * sqrt(max(1.0 - sq(l / r), 0.0)); vec2 h = (q / r - vec2(-0.36, 0.42)) * vec2(1.0, 1.7);
    k += 0.75 * exp(-dot(h, h) * 16.0) + 0.20 * exp(-sq((l / r - 0.86) * 14.0)) * smoothstep(0.2, 1.0, dot(q / max(l, 1e-3), vec2(0.5, -0.85)));
    return mix(c, vec4(k, 1.0), a);
}
//@sprites sugar count=26 layer=scene blend=add
// Grains of sugar that drift through the air and catch the light.
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    vec4 h = hash4(float(gl_InstanceID) + 5.0); float U = unitPx(), y = fract(h.y + uT.z * (0.010 + 0.014 * h.z)), H = uOut.y - ground().y;
    vec2 P = vec2(h.x * uOut.x + sin(uT.z * 0.3 + h.w * 20.0) * 0.06 * U, ground().y + H * (0.15 + y)); float s = (1.6 + 3.4 * h.z * h.z) * uOut.z, tw = pow(0.5 + 0.5 * sin(uT.x * (1.5 + 2.5 * h.w) + h.x * 40.0), 3.0);
    vP = corner(); vC = vec4(mix(#FFD9EC, #FFF6D8, h.w) * tw * sin(y * PI) * (1.0 + uAccent.w), 1.0); gl_Position = place(P + vP * s * 2.5);
}
//@frag
vec4 sprite() { float l = length(vP), x = max(0.0, 1.0 - min(abs(vP.x), abs(vP.y)) * 9.0) * max(0.0, 1.0 - l); return vec4(vC.rgb * (exp(-l * l * 14.0) * 1.3 + x * 0.6), 0.0); }
//@move
// The wobble of = runs through the jelly, key after key.
void keyMove(int i, inout vec2 at, inout vec2 grow) {
    float w = 0.0, U = unitPx();
    for (int k = 0; k < 8; k++) { vec4 r = uRing[k]; float t = r.z - length(uKeyBox[i].xy - r.xy) / (3.4 * U); if (t > 0.0 && t < 1.3) w += sin(t * 25.0) * exp(-t * 4.0) * r.w; }
    w = clamp(w, -1.2, 1.2) * 0.12 * uT.w; grow += vec2(w, -w);
}
//@keys
const vec3 JELLY[5] = vec3[5](#FF4A93, #FF9414, #25B9E8, #FFD21A, #F02A45);
vec4 key(Key k) {
    if (k.d > 1.0) return vec4(0.0);
    float dp = uOut.z, y = k.p.y / k.b.y; vec3 C = JELLY[k.kind], e = sdRoundG(k.p, k.b, k.r);
    float s = 1.0 - sat(-k.d / (k.b.y * 0.62)); vec3 n = normalize(vec3(e.yz * s * s * 1.5, 1.0));
    // Jelly gathers the light that enters at the top near its bottom.
    float dark = smoothstep(-1.0, 0.95, y); vec3 c = C * mix(1.20, 0.80, dark) * mix(vec3(1.0), C, 0.42 * dark) + C * C * 0.50 * smoothstep(0.1, -0.95, y);
    // What lies behind shows through, bent by the round edge.
    c = mix(c, (texture(uScene, (k.P - n.xy * 30.0 * dp) / uOut.xy).rgb * 1.3 + 0.12) * C * 1.35, 0.30);
    c *= mix(0.50, 1.0, smoothstep(0.0, 5.5 * dp, -k.d));
    c += (C + 0.35) * 0.55 * exp(-sq((k.d + 5.0 * dp) / (2.2 * dp))) * smoothstep(0.1, -0.9, n.y * 1.6 + 0.2);
    // The window it reflects, and a spark in the corner.
    vec2 g = k.p - vec2(uTilt.x * 5.0 * dp, k.b.y * 0.47 + uTilt.y * 3.0 * dp); float gd = sdRound(g, vec2(k.b.x - 0.34 * k.b.y, k.b.y * 0.30), k.b.y * 0.29);
    c += vec3(1.0, 0.97, 0.98) * soft(gd, 1.6 * dp) * mix(0.07, 0.62, smoothstep(-k.b.y * 0.30, k.b.y * 0.30, g.y));
    vec2 b = k.p - vec2(k.b.x - 0.50 * k.b.y, -k.b.y * 0.56); c += vec3(1.0) * 0.45 * exp(-dot(b, b) / sq(0.13 * k.b.y));
    c *= 1.0 + 0.42 * k.hot * step(k.age, 2.0);
    if (k.kind == 3) c += C * uBoomB.w * (0.5 + 0.35 * sin(uT.x * 24.0));
    // The sign: icing with a caramel edge.
    float w = max(0.085 * k.cap, 1.8 * dp);
    c = mix(c, CARAMEL, fill(k.ink - w)); c = mix(c, ICING * (0.90 + 0.10 * smoothstep(-0.5, 0.5, k.p.y / k.cap)), fill(k.ink));
    return vec4(c, 1.0) * fill(k.d);
}
//@digits reach=0.10 halo=0.28
vec4 halo(Digit k) {
    // Its shadow in the sugar.
    float d = glyphAt(k.glyph, k.p / k.cap + vec2(-0.025, 0.055)).x, a = (1.0 - smoothstep(0.0, 0.26, d)) * 0.62; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone / popAt(k.turn, k.many));
    return vec4(CARAMEL * 0.6 * a, a);
}
vec4 digit(Digit k) {
    float edge = max(0.085 * k.cap, 1.4), gum = 0.0; vec3 body = ICING;
    if (k.gone >= 0.0) {
        float T = popAt(k.turn, k.many), t = k.gone - T; gum = smoothstep(0.0, 0.5, k.gone / T); body = mix(ICING, #FF8CC6, gum);
        if (t > 0.0) {
            // Burst: a ring of shreds that flies apart.
            float r = length(k.p) / k.cap, a = atan(k.p.y, k.p.x), R = 0.30 + 1.9 * t, n = hash1(floor(a * 2.2 + k.seed * 9.0) + k.seed * 71.0);
            float d = abs(r - R * (0.75 + 0.45 * n)) - 0.060 * (1.0 - t / 0.22), g = abs(fract(a * 2.2 + k.seed * 9.0) - 0.5) - 0.30; d = max(d, g * r * 0.4);
            return vec4(#FF7DBE, 1.0) * fill(d * k.cap);
        }
    }
    float a = fill(k.d - edge); if (a <= 0.0) return vec4(0.0);
    vec2 g = vec2(dFdx(k.d), dFdy(k.d)); g /= max(length(g), 0.4);
    float s = 1.0 - sat(-k.d / (0.105 * k.cap)); vec3 n = normalize(vec3(g * s * 1.25, 1.0));
    float l = dot(n, normalize(vec3(-0.42, 0.80, 0.62)));
    vec3 c = body * mix(vec3(0.70, 0.55, 0.66), vec3(1.04), smoothstep(-0.15, 0.72, l));
    c += vec3(0.55) * pow(sat(dot(n, normalize(vec3(-0.30, 0.58, 0.90)))), 46.0) * (1.0 - 0.3 * gum);
    c += vec3(1.0, 0.80, 0.55) * k.fresh * k.fresh * 0.30;
    return vec4(mix(mix(CARAMEL, #8A2459, gum), c, fill(k.d)), 1.0) * a;
}
//@sprites sweets count=320 layer=stage when=boom life=1.7
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vK;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float id = float(gl_InstanceID) + boomOf(slot) * 13.7, U = unitPx(), t = r.z; vec4 h = hash4(id), g = hash4(id + 0.37);
    if (t > 1.7 || h.x > 0.30 + 0.70 * r.w) { gl_Position = GONE; return; }
    // Out of the key like from a shaken bag: most go up, some to the sides.
    float a = (h.y - 0.5) * 2.3, v = (2.2 + 4.2 * h.z) * (0.74 + 0.42 * r.w) * U; vec2 w = uKeyBox[18].zw;
    vec2 at = r.xy + vec2((h.w - 0.5) * 1.6 * w.x, 0.0) + thrown(vec2(sin(a) * 0.8, cos(a)) * v, 1.3, 5.0 * U, t);
    float size = mix(9.0, 21.0, g.x * g.x) * uOut.z * min(t * 14.0, 1.0) * (1.0 - smoothstep(1.35, 1.7, t));
    vP = corner() * 1.35; vC = vec4(sweet(g.y), g.z); vK = vec2(floor(g.w * 4.0), size);
    gl_Position = place(at + rot((g.z - 0.5) * 16.0 * t + g.z * 6.0) * vP * size);
}
//@frag
vec4 sprite() {
    vec2 p = vP; float d, l = length(p); vec3 c = vC.rgb;
    if (vK.x < 0.5) { d = min(l - 0.62, max(abs(p.y) - 0.10 - 0.62 * sat(abs(p.x) - 0.52), abs(p.x) - 1.12)); c = mix(c, vec3(1.0), 0.75 * smoothstep(0.1, -0.1, sin(p.x * 9.0 + p.y * 5.0)) * step(l, 0.62)); }      // wrapped
    else if (vK.x < 1.5) { d = l - 0.85; c = mix(c, vec3(1.0), 0.85 * smoothstep(-0.1, 0.1, sin(atan(p.y, p.x) * 5.0 + l * 5.0))); }   // peppermint
    else if (vK.x < 2.5) { vec2 q = p - vec2(0.0, 0.16 - 0.35 * p.x * p.x); d = length(vec2(max(abs(q.x) - 0.52, 0.0), q.y)) - 0.42; }       // jelly bean
    else d = sdStar(p, 0.95, 5, 2.9) - 0.10;                                                                                                // gummy star
    vec2 h = p - vec2(-0.25, 0.30); c *= 0.86 + 0.30 * p.y * 0.8; c += vec3(1.0) * 0.55 * exp(-dot(h, h) * 11.0);
    float e = d * vK.y; return vec4(mix(c, c * 0.35, fill(-e - 1.6 * uOut.z)), 1.0) * fill(e);
}
