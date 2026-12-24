// Bricks. Everything is built from toy bricks: a mosaic of a rainbow, keys that click down, a number of white bricks.
//@style name="Bricks" tagline="Click, clack, built!" base=#12326B accent=#FFC61A ink=#FFFFFF dim=#E4ECF8 halo=#F20C131D panel=#152238 edge=#50FFFFFF onaccent=#1A1206 font=sans-serif-black weight=900 tracking=0.02
//@type set=pixel pen=0.143 ends=square track=0.15 gap=0.36 change=cut seconds=0.05 leave=own leaving=1.2 pieces=9x11 jag=0 slam=0.7 tiny=#FFFFFF rim=#0A1018
//@pad shape=round radius=0.15 gap=6 margin=2 sink=8 wide=0 flat=0 spring=44 damping=0.50 label=0.36 set=geo pen=0.21 hop=1.2 lit=0.15 shadow=0.50 blur=7 drop=5
//@post exposure=1.0 bloom=0.10 threshold=1.4 knee=0.4 radius=0.4 vignette=0.12 grain=0 shake=9 bend=0.022 wave=#FFFFFF light=0.16 width=0.12
//@sound key=C4 room=box hall=small wet=0.08 wetbig=0.15 drive=1.5 digits="tapeclick v=1 | block f=980 v=.45 | snap at=.028 v=.35" operator="latch weight=1.1 v=.9 | block f=620 v=.5" function="tapeclick v=.8 | tapeclick at=.05 v=.6 | block f=1300 v=.3" back="snap v=.8 | block f=700 at=.03 v=.4" equals="tapeclick x=9 every=.036 rise=1 j=.004 v=.9 w=.8 | block n=0,1,2,3,4,5,6,7 o=1 every=.036 v=1 w=.8 | latch weight=.7 at=.34 v=1.5 | block f=620 at=.34 v=1.1 | thump f=74 at=.34 v=.9 | marimba n=0,2,4,7 at=.34 every=.05 v=1 w=.6" clear="snap v=.8 | block f=820 x=30 every=.028 at=.16 j=.03 v=.6 fade=.35 w=.95 | tapeclick x=16 every=.045 at=.2 j=.04 v=.5 fade=.3 w=.9 | thump f=90 at=.3 v=.5" party="marimba n=0,2,4,5,7,9 every=.07 v=.8 w=.6 | block f=900 x=36 every=.045 at=.2 j=.03 v=.4 w=.9 | snare at=0 v=.4 | clap at=.42 v=.7" no="latch weight=.6 v=.7 | latch weight=.6 at=.12 v=.7"
//@touch digits="tick .8, tick .4 @24" operator="click .8" equals="tick .6, tick .6 @40, tick .7 @40, click 1 @110" clear="tick .8, tick .6 @90, tick .6 @40, tick .5 @35, tick .4 @40, tick .3 @40"
//@common
const vec3 TOY[8] = vec3[8](#D3202A, #FFC61A, #1C63D6, #17A04A, #FF7A1A, #F2F2EE, #8A46D0, #14B4C6);
/** From one stud to the next. */
float pitch() { return unitPx() / 9.0; }
//@bake tile size=128x128 format=rgba8 mips=1 wrap=repeat
// One square of a brick from above: r its shade (a half = as it is), g shine, b the stud itself.
void main() {
    vec2 p = bakeUv() - 0.5; float l = length(p), f = dot(p / max(l, 1e-3), normalize(vec2(-0.55, 0.83))), e = 0.5 - max(abs(p.x), abs(p.y));
    float s = 0.50 - 0.17 * smoothstep(0.40, 0.27, length(p - vec2(0.055, -0.085))) - 0.14 * smoothstep(0.035, 0.0, e), a = smoothstep(0.312, 0.296, l), rim = exp(-sq((l - 0.270) / 0.030));
    s = mix(s, 0.52 + 0.27 * rim * f, a); o = vec4(s, a * rim * pow(sat(f), 4.0), a, 1.0);
}
//@bake mosaic size=64x64 format=srgb
// The picture, one texel a brick: a rainbow over green hills.
void main() {
    vec2 i = floor(gl_FragCoord.xy) - 1.0, c = (i + 0.5) * pitch(), g = ground(), p = (c - g) / unitPx(); float H = (uOut.y - g.y) / unitPx(), y = p.y / H, n = hash1(i * 1.7 + 3.0); vec3 k = y > 0.80 ? #1746A0 : y > 0.55 ? #2168CC : y > 0.32 ? #3D92E6 : #7CC6F4;
    float r = length((p - vec2(0.30, -0.18)) * vec2(1.0, 1.0)), band = (r - 1.02) / 0.112; if (band > 0.0 && band < 6.0) { int b = int(band); k = b == 5 ? #D3202A : b == 4 ? #FF7A1A : b == 3 ? #FFC61A : b == 2 ? #17A04A : b == 1 ? #1C63D6 : #8A46D0; }
    vec2 s = p - vec2(-0.66, 0.86 * H); if (length(s) < 0.20) k = #FFC61A; else if (length(s) < 0.34 && mod(i.x + i.y, 2.0) < 0.5) k = #FFD95E;
    if (min(length((p - vec2(0.62, 0.80 * H)) * vec2(1.0, 1.9)) - 0.24, length((p - vec2(0.44, 0.76 * H)) * vec2(1.0, 1.8)) - 0.17) < 0.0) k = #F2F2EE;
    if (p.y < 0.30 + 0.13 * sin(p.x * 2.6 + 0.9)) k = #2FBF5B; if (p.y < 0.17 + 0.11 * sin(p.x * 3.1 + 3.6)) k = #17A04A; if (p.y < 0.17 + 0.11 * sin(p.x * 3.1 + 3.6) && n < 0.12) k = n < 0.05 ? #FFC61A : n < 0.09 ? #D3202A : #F2F2EE;
    if (inPad(c) > 0.5) k = #174A9C; o = vec4(k * (0.93 + 0.14 * hash1(i + 40.0)), 1.0);
}
//@main
vec3 world(vec2 P) {
    float s = pitch(); vec2 Q = P / s, i = floor(Q); float h = hash1(i); vec3 t = texture(b_tile, Q).rgb, k = texelFetch(b_mosaic, clamp(ivec2(i) + 1, 0, 63), 0).rgb;
    // Around the number the bricks are dark ones, exchanged one by one as it grows.
    float d = smoothstep(0.36, 0.60, behind((i + 0.5) * s, 0.26) + (h - 0.5) * 0.30); k = mix(k, #101722 * (0.85 + 0.3 * h), d);
    return k * t.r * 2.0 + vec3(0.42 * t.g * (1.0 - 0.75 * d));
}
//@move
// The keypad jumps, row after row.
void keyMove(int i, inout vec2 at, inout vec2 grow) { float t = uBoom.x - 0.05 - length(uKeyBox[i].xy - uKeyBox[18].xy) / (5.5 * unitPx()); if (i != 18 && t > 0.0 && t < 0.9) at.y += abs(sin(t * 13.0)) * exp(-t * 5.0) * 15.0 * uOut.z * uBoom.z * uT.w; }
//@keys label=own
const vec3 BRICK[5] = vec3[5](#BC141C, #FFC21A, #1650B8, #0C6A2E, #FF8A1E);
const vec3 PRINT[5] = vec3[5](#FFFFFF, #1A1206, #FFFFFF, #FFFFFF, #1E0C02);
vec2 labelAt(Key k) { return k.p - vec2(0.0, 4.0 * uOut.z); }
vec4 key(Key k) {
    // A brick from above and a little from the front. Pressed, it goes down and its front with it; the foot stays where it is.
    float dp = uOut.z, H = 8.0 * dp, d = max(k.d, clamp(k.down, 0.0, 1.0) * H - k.p.y - k.b.y); if (d > 1.0) return vec4(0.0);
    vec2 p = k.p - vec2(0.0, 0.5 * H), b = k.b - vec2(0.0, 0.5 * H); vec3 C = BRICK[k.kind], g = sdRoundG(p, b, k.r), c = C * 0.40 * (0.85 + 0.25 * smoothstep(-b.x, b.x, -p.x));
    float bevel = smoothstep(-2.4 * dp, -0.6 * dp, g.x); vec3 t = C * (1.0 + 0.50 * bevel * dot(g.yz, normalize(vec2(-0.5, 0.86))));
    // Studs to both sides of the sign; the combo has a smooth tile of its own.
    float s = b.y; vec2 q = vec2(k.kind == 3 || abs(p.x) > b.x - s ? (b.x - abs(p.x)) / s * sign(-p.x) : 9.5, p.y / s), f = fract(q) - 0.5; bool stud = k.kind == 3 ? abs(p.x) > 1.7 * s && (uBoom.y < 1.5 || p.x < b.x - 3.6 * s) : abs(p.x) > b.x - s;
    if (stud && length(f) < 0.44) { vec3 x = texture(b_tile, q).rgb; t = t * mix(x.r * 2.0, 1.0, smoothstep(0.36, 0.44, length(f))) + vec3(0.40 * x.g); }
    c = mix(c, t, fill(g.x)); c *= 1.0 + 0.30 * k.hot; c = mix(c, PRINT[k.kind], fill(k.ink)); return vec4(c, 1.0) * fill(d);
}
//@digits reach=0.08 halo=0.26
vec4 halo(Digit k) { float a = near(k.d, 0.95 * k.cap) * 0.80; if (k.gone >= 0.0) a *= 1.0 - sat(k.gone * 3.0); return vec4(#060A10 * a, a); }
vec4 digit(Digit k) {
    float cell = k.cap / 7.0, a = fill(k.d - max(0.16 * cell, 1.0)); if (a <= 0.0) return vec4(0.0);
    vec2 q = vec2(k.p.x / cell + (k.glyph == 10 || k.glyph == 11 ? 0.5 : 2.5), k.p.y / cell + 3.5), i = floor(q), f = fract(q) - 0.5; vec3 x = texture(b_tile, q).rgb;
    // Brick by brick, from below: small plates at first, then they snap into place.
    float age = (1.0 - k.fresh) * 0.6 - (i.y + 2.0 * hash1(i + k.seed * 9.0)) * 0.034, snapped = k.fresh > 0.0 ? sat(age / 0.05) : 1.0, size = snapped < 1.0 ? mix(0.80, 1.0, snapped) : 1.0 + 0.10 * exp(-age * 16.0) * k.fresh;
    float e = (max(abs(f.x), abs(f.y)) - 0.5 * size) * cell; vec3 c = #FDFDF8 * (0.30 + 0.72 * x.r * 2.0) + vec3(0.30 * x.g); c = mix(c * 0.86, c, snapped);
    return vec4(mix(#0A0F16, c, fill(k.d) * fill(e)), 1.0) * a;
}
//@leave
// They let go, fall, bounce at the edge of the keypad and stay there for a moment.
void leave(inout Leave l) {
    float U = unitPx(), t = max(l.t - 0.05 - 0.18 * turnOf(l) - 0.12 * l.chip, 0.0), base = uPanel.y - uPanel.w + (0.03 + 0.10 * fract(l.chip * 5.7)) * U, g = 9.0 * U, r = fract(l.chip * 7.31); vec2 v = vec2((l.chip - 0.5) * 2.0, 0.2 + 1.3 * r) * U;
    float h = max(l.at.y - base, 0.0), T = (v.y + sqrt(v.y * v.y + 2.0 * g * h)) / g, y = h + v.y * t - 0.5 * g * t * t, u = t - T, w = (g * T - v.y) * 0.40;
    if (u > 0.0) { float D = 2.0 * w / g; if (u < D) y = w * u - 0.5 * g * u * u; else { u -= D; w *= 0.4; D = 2.0 * w / g; y = u < D ? w * u - 0.5 * g * u * u : 0.0; } }
    if (l.t > 0.05) l.at = vec2(l.at.x + v.x * min(t, T * 1.5), base + y); l.turn = (r - 0.5) * 17.0 * min(t, T * 1.4); l.fade *= 1.0 - smoothstep(0.98, 1.18, l.t);
}
//@sprites pieces count=176 when=boom life=1.6
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vK;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.0, vec2(2.2, 6.4), 1.0, 5.2, 1.6, P, V, t, h, w)) { gl_Position = GONE; return; }
    float s = mix(8.0, 15.0, h.w) * uOut.z * min(t * 14.0, 1.0) * (1.0 - smoothstep(1.3, 1.6, t)), n = h.y > 0.5 ? 2.0 : 1.0, turn = cos(t * (5.0 + 7.0 * h.z) + h.w * 6.28);
    vP = corner(); vC = vec4(TOY[int(h.w * 7.99)] * (turn > 0.0 ? 1.0 : 0.55), turn); vK = vec2(n, s); gl_Position = place(P + rot(h.z * 6.28 + (h.w - 0.5) * 13.0 * t) * (vP * vec2(n, 1.0) * s * vec2(1.0, max(abs(turn), 0.22))));
}
//@frag
vec4 sprite() {
    float d = (max((abs(vP.x) - 1.0) * vK.x, abs(vP.y) - 1.0)) * vK.y; vec3 x = texture(b_tile, vec2((vP.x * 0.5 + 0.5) * vK.x, vP.y * 0.5 + 0.5)).rgb;
    return vec4(vC.rgb * (vC.a > 0.0 ? x.r * 2.0 : 1.0) + vec3(0.35 * x.g * step(0.0, vC.a)), 1.0) * fill(d + 0.8);
}
//@sprites rain count=170 when=party life=2.7
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vK;
//@vert
void main() {
    vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; }
    float s = mix(7.0, 12.0, h.w) * uOut.z * (1.0 - smoothstep(2.4, 2.7, uParty.x)), n = h.y > 0.5 ? 2.0 : 1.0, turn = cos(t * (5.0 + 7.0 * h.z) + h.w * 6.28);
    vP = corner(); vC = vec4(TOY[int(fract(h.w * 9.0) * 7.99)] * (turn > 0.0 ? 1.0 : 0.55), turn); vK = vec2(n, s); gl_Position = place(P + rot(h.z * 6.28 + (h.x - 0.5) * 9.0 * t) * (vP * vec2(n, 1.0) * s * vec2(1.0, max(abs(turn), 0.22))));
}
//@frag
vec4 sprite() {
    float d = (max((abs(vP.x) - 1.0) * vK.x, abs(vP.y) - 1.0)) * vK.y; vec3 x = texture(b_tile, vec2((vP.x * 0.5 + 0.5) * vK.x, vP.y * 0.5 + 0.5)).rgb;
    return vec4(vC.rgb * (vC.a > 0.0 ? x.r * 2.0 : 1.0) + vec3(0.35 * x.g * step(0.0, vC.a)), 1.0) * fill(d + 0.8);
}
