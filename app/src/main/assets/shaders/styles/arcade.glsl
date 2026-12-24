// Arcade. An old screen with few, large pixels. Hills scroll by for ever, keys are chunky buttons, and combos earn cheers.
//@style name="Arcade" tagline="Insert numbers to continue" base=#07081C accent=#FF3F7F ink=#FFFFFF dim=#BFD0FF halo=#FF07081C panel=#10143A edge=#605A7BFF onaccent=#FFFFFF font=monospace weight=700 tracking=0.0 caps=1
//@type set=pixel pen=0.143 ends=square track=0.15 gap=0.36 change=cut seconds=0.05 leave=crumble leaving=1.05 pieces=9x11 jag=0 slam=0.6 tiny=#FFFFFF rim=#05061A
//@pad shape=pixel radius=0.10 gap=8 margin=2 sink=5 wide=0 flat=0 spring=60 damping=0.9 label=0.36 set=pixel pen=0.143 ends=square hop=0.8 lit=0.10 shadow=0
//@post exposure=1.0 flat=1 bloom=0.16 threshold=0.9 knee=0.3 radius=0.4 vignette=0.20 grain=0 shake=10 bend=0.018 wave=#FFFFFF light=0.14 width=0.06
//@sound key=C4 scale=penta room=box hall=tile wet=0.05 wetbig=0.10 crush=6 digits="square v=.55 d=.09" operator="square n=0,4 every=.045 v=.55 d=.08" function="square n=5,2 every=.04 v=.5 d=.07" back="square n=3,0 every=.05 v=.5 d=.07" equals="noise hp=300 lp=5200 d=.34 v=.55 | square n=0,2,4,7,9 every=.055 v=.7 d=.09 | triangle n=0,4 o=-1 every=.14 v=.8 d=.16 | square n=11,12,14 at=.29 every=.055 v=.55 d=.09 from=2 | square n=14,12,14,16 at=.46 every=.05 v=.5 d=.08 from=5" clear="square n=9,8,7,6,5,4,3,2,1,0 every=.055 v=.55 d=.07 | noise hp=200 lp=3000 d=.6 at=.1 v=.4" party="square n=0,2,4,5,4,5,7,9 every=.10 v=.65 d=.11 | triangle n=0,0,2,2,4,4 o=-1 every=.135 v=.8 d=.15 | noise hp=2000 lp=8000 x=8 every=.10 d=.04 v=.35 | square n=9,12,14,17 at=.85 every=.08 v=.6 d=.12" no="square n=0 o=-1 d=.12 v=.6 | square n=0 o=-1 d=.20 at=.15 v=.6"
//@touch digits="tick .6" operator="tick .8" equals="click 1, tick .6 @55, tick .6 @55, tick .7 @55" clear="tick .7, tick .6 @55, tick .5 @55, tick .4 @55, tick .3 @55"
//@common
/** One of the screen's large pixels, px. */
float dot_() { return max(floor(unitPx() / 90.0 + 0.5), 2.0); }
vec3 ink4(float x) { return x < 0.25 ? #FFE14A : x < 0.5 ? #FF3F7F : x < 0.75 ? #3FE0FF : #7CFF5A; }
/** Ordered dots, 0..1 in sixteen steps. */
float bayer(ivec2 c) { int x = c.x & 3, y = c.y & 3, a = x ^ y; return (float(((a & 1) << 3) | ((y & 1) << 2) | (a & 2) | ((y & 2) >> 1)) + 0.5) / 16.0; }
//@bake art size=512x512 format=srgb
// All pictures of the game: rows 0..127 near hills, 128..255 far mountains (black = nothing there), 256.. the sky. Hills repeat after 512.
float wave(float x, float a, float b, float c) { return a * sin(x / 512.0 * TAU * 2.0 + 1.0) + b * sin(x / 512.0 * TAU * 5.0 + 2.0) + c * sin(x / 512.0 * TAU * 11.0); }
void main() {
    ivec2 i = ivec2(gl_FragCoord.xy); vec2 p = vec2(i); vec3 c = vec3(0.0); float b = bayer(i);
    if (i.y < 128) {
        float h = floor(17.0 + wave(p.x, 7.0, 4.0, 1.5)), y = p.y; if (y < h) c = y > h - 3.0 ? #38D45C : y > h - 6.0 && b < 0.5 ? #1FA84A : #14703A;
        // Trees like lollies, a few houses with lit windows.
        for (int k = 0; k < 14; k++) { vec4 r = hash4(float(k) + 2.0); float x0 = floor(18.0 + float(k) * 36.0 + r.x * 14.0), g = floor(17.0 + wave(x0, 7.0, 4.0, 1.5)); vec2 q = p - vec2(x0, g);
            if (r.y < 0.68) { if (abs(q.x) < 1.5 && q.y >= -1.0 && q.y < 8.0) c = #7A4A22; float s = 5.0 + floor(3.0 * r.z); if (length(q - vec2(0.0, 7.0 + s)) < s) c = dot(q - vec2(0.0, 7.0 + s), vec2(-0.6, 0.8)) > s * 0.25 ? #46E070 : #1E9A4C; }
            else { if (abs(q.x) < 7.5 && q.y >= -2.0 && q.y < 11.0) { c = #C24B6A; if (abs(abs(q.x) - 3.5) < 1.6 && q.y > 3.0 && q.y < 7.0) c = #FFE14A; } if (q.y >= 11.0 && q.y < 18.0 && abs(q.x) < 9.5 - (q.y - 11.0) * 1.4) c = #5A2A6E; } }
    } else if (i.y < 256) {
        float y = p.y - 128.0, x = p.x, h = 0.0; for (int k = -1; k < 9; k++) { vec4 r = hash4(mod(float(k) + 8.0, 8.0) + 30.0); float m = (float(k) + 0.2 + 0.6 * r.x) * 64.0; h = max(h, 30.0 + 26.0 * r.y - abs(x - m) * (0.75 + 0.4 * r.z)); } h = floor(max(h, 20.0 + wave(x, 2.0, 2.0, 1.0)));
        if (y < h) { c = y > h - 6.0 && h > 34.0 && b < 0.9 ? #E8ECFF : mix(#2A2C78, #4A3FA8, step(b, y / 60.0)); if (y < 12.0 && b < 0.5) c = #3A2F88; }
    } else {
        float y = p.y - 256.0; c = y > 150.0 ? #060720 : y > 96.0 ? (b < (150.0 - y) / 54.0 ? #0D1040 : #060720) : y > 48.0 ? (b < (96.0 - y) / 48.0 ? #1C1660 : #0D1040) : (b < (48.0 - y) / 48.0 ? #5A2080 : #1C1660);
        vec4 r = hash4(dot(floor(p / 9.0), vec2(1.0, 57.0))); if (r.x < 0.20 && all(equal(mod(p, 9.0), floor(r.yz * 9.0))) && y > 30.0) c = r.w > 0.7 ? #FFFFFF : r.w > 0.4 ? #8FA8FF : #5A62B8;
        // A planet with a ring.
        vec2 q = p - vec2(38.0, 256.0 + 150.0); float l = length(q); if (l < 15.0) c = dot(q, vec2(-0.6, 0.8)) + (b - 0.5) * 7.0 > 3.0 ? #FFB05A : dot(q, vec2(-0.6, 0.8)) + (b - 0.5) * 7.0 > -7.0 ? #F0603F : #8A2A5A; float e = length(vec2(q.x * 0.94 + q.y * 0.34, (q.y * 0.94 - q.x * 0.34) * 3.6)); if (e > 20.0 && e < 26.0 && (l > 15.0 || q.y * 0.94 - q.x * 0.34 < 0.0)) c = #FFE9B0;
    }
    o = vec4(c, 1.0);
}
//@main
vec3 world(vec2 P) {
    float s = dot_(); ivec2 c = ivec2(floor(P / s)), r = c - ivec2(floor(ground() / s)); vec3 k;
    if (inPad((vec2(c) + 0.5) * s) > 0.5) { ivec2 q = c >> 2; k = ((q.x + q.y) & 1) == 0 ? #10143E : #0B0E30; }
    else {
        k = texelFetch(b_art, ivec2((c.x) & 511, 256 + clamp(r.y, 0, 255)), 0).rgb; if (r.y < 0) k = #14703A;
        if (r.y >= 0 && r.y < 128) { vec3 m = texelFetch(b_art, ivec2((c.x + int(uT.z * 2.5)) & 511, 128 + r.y), 0).rgb, h = texelFetch(b_art, ivec2((c.x + int(uT.z * 8.0)) & 511, r.y), 0).rgb; if (m.r + m.g + m.b > 0.001) k = m; if (h.r + h.g + h.b > 0.001) k = h; }
        // Black behind the number, dissolving into dots at its edge.
        if (behind((vec2(c) + 0.5) * s, 0.20) * 1.15 > bayer(c)) k = #05061A;
    }
    return k * (fract(P.y / s) < 0.34 ? 0.80 : 1.0);
}
//@sprites ship count=1 fixed=1 layer=scene
// Somebody flies by, now and then, and wags its tail of fire.
VARY vec2 vP;
//@vert
void main() { float s = dot_(), t = fract(uT.z * 0.018 + 0.55); vec2 at = floor(vec2(mix(-0.15, 1.15, t) * uOut.x, uPanel.y + uPanel.w * (0.62 + 0.10 * sin(t * 9.0))) / s) * s; vP = corner() * vec2(12.0, 7.0); gl_Position = behind(at, 0.12) > 0.02 ? GONE : place(at + vP * s); }
//@frag
vec4 sprite() {
    vec2 q = floor(vP); vec3 c = vec3(0.0); float a = 0.0; if (abs(q.y) < 3.0 - max(q.x - 3.0, 0.0) * 0.5 && q.x > -6.0 && q.x < 9.0) { c = q.y > 0.0 ? #F4F6FF : #9AA6D8; a = 1.0; } if (q.x > 1.0 && q.x < 5.0 && q.y > -1.0 && q.y < 2.0) { c = #3FE0FF; a = 1.0; }
    if (q.x < -2.0 && q.x > -7.0 && abs(q.y) > 1.0 && abs(q.y) < 6.0 + q.x * 0.0 - (q.x + 6.0) * 0.8) { c = #FF3F7F; a = 1.0; } if (q.x <= -6.0 && abs(q.y) < 2.0 && q.x > -8.0 - 3.0 * hash1(floor(uT.x * 14.0))) { c = q.x > -9.0 ? #FFE14A : #FF8A2A; a = 1.0; } return vec4(c, 1.0) * a;
}
//@keys
const vec3 FACE[5] = vec3[5](#3148C8, #FF9A26, #0A7F79, #C81C36, #9628AE);
const vec3 INKS[5] = vec3[5](#FFFFFF, #1C0A00, #FFFFFF, #FFFFFF, #FFFFFF);
vec4 key(Key k) {
    float s = dot_(); if (k.d > 1.0) return vec4(0.0);
    // Light above and left, shade below and right, two pixels wide; pressed it is the other way round.
    vec3 C = FACE[k.kind], c = C; bool in_ = k.down > 0.35; vec2 e = k.b - abs(k.p); float w = 2.0 * s; bool light = k.p.y - k.p.x * k.b.y / k.b.x * 0.0 > 0.0 ? e.y < w || (k.p.x < 0.0 && e.x < w) : k.p.x < 0.0 && e.x < w && e.y > w, shade = e.y < w && k.p.y < 0.0 || k.p.x > 0.0 && e.x < w;
    if (light && !shade) c = in_ ? C * 0.42 : min(C * 1.55 + 0.16, 1.0); else if (shade) c = in_ ? min(C * 1.55 + 0.16, 1.0) : C * 0.42;
    c = mix(c, min(C * 1.6 + 0.12, 1.0), step(0.55, k.hot) * (k.kind == 1 ? 0.6 : 0.22)); if (k.kind == 3 && uBoomB.w > 0.01) c = mix(c, ink4(fract(floor(uT.x * 12.0) * 0.25)), 0.5 * uBoomB.w);
    c *= fract(k.P.y / s) < 0.34 ? 0.90 : 1.0; c = mix(c, INKS[k.kind], fill(k.ink)); return vec4(c, 1.0) * fill(k.d);
}
//@digits reach=0.17 halo=0.20 crisp=1
vec4 halo(Digit k) { float s = k.cap / 7.0, d = glyphAt(k.glyph, k.p / k.cap + vec2(-0.5, 0.5) / 7.0).x * k.cap; return vec4(ink4(fract(k.seed + floor(uT.z * 0.5) * 0.25)) * 0.30, 1.0) * fill(d) * (k.gone >= 0.0 ? 0.0 : 1.0); }
vec4 digit(Digit k) {
    vec3 c = k.fresh > 0.55 ? ink4(fract(floor(k.fresh * 20.0) * 0.25)) * 0.18 + 0.82 : vec3(1.0); if (k.gone >= 0.0) c = ink4(fract(k.seed * 3.0 + floor(k.gone * 14.0) * 0.25)) * 0.5 + 0.5;
    float w = max(k.cap / 28.0, 1.0); c *= fract(k.P.y / dot_()) < 0.34 ? 0.91 : 1.0; return vec4(mix(#05061A, c, fill(k.d)), 1.0) * fill(k.d - w);
}
//@bake cheer text="NICE!,GOOD!,GREAT!,COMBO!,SUPER!,HYPER!,ULTRA!,MAX!!" font=monospace
//@sprites cheers count=8 fixed=1 when=boom life=0.95
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID; vec4 r = uRing[slot]; float n = boomOf(slot), t = r.z, U = unitPx(), since = uBoomB.z - n, next = since > 0.5 ? uRing[(slot + 1) & 7].z : 0.0, combo = uBoom.y - since, s = dot_();
    if (t > 0.9 || next > 0.05 || combo < 1.5) { gl_Position = GONE; return; }
    // It hops up from the number in steps, as things did when a screen had few places to put them.
    vec2 at = vec2(uPanel.x - 0.40 * uPanel.z, uFig.y + uFig.w + 0.20 * U + floor(abs(sin(min(t, 0.55) * 11.4)) * 0.10 * U * exp(-t * 2.0) / s) * s); at = floor(at / s) * s; vP = corner(); vC = vec4(min(combo - 2.0, 7.0), t, 0.40 * U, n); gl_Position = place(at + vP * vec2(0.62, 0.17) * U);
}
//@frag
vec4 sprite() {
    // Large pixels here too.
    float s = dot_(), U = unitPx(); vec2 p = (floor(vP * vec2(0.62, 0.17) * U / s) + 0.5) * s; float d = wordD(b_cheer, int(vC.x + 0.5), p / vC.z) * vC.z; vec3 c = ink4(fract(vC.w * 0.25 + floor(vC.y * 9.0) * 0.25)); float a = step(d, 0.0), b = step(d, 1.6 * s); if (b < 0.5) discard; return vec4(mix(#05061A, c, a), 1.0) * step(vC.y, 0.75 + 0.15 * step(0.5, fract(vC.y * 16.0)));
}
//@sprites blast count=300 when=boom life=0.95
// Squares that fly apart in steps.
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() {
    vec2 P, V; float t, w; vec4 h; if (!burst(1.5, vec2(1.0, 7.0), 2.4, 1.2, 0.95, P, V, t, h, w)) { gl_Position = GONE; return; }
    float s = dot_(), q = floor(t * 30.0) / 30.0, n = max(3.0 - floor(t * 3.6) + step(0.8, h.w), 0.0); if (n < 1.0) { gl_Position = GONE; return; } P = floor(P / s) * s; vP = corner(); vC = q < 0.07 ? #FFFFFF : q < 0.30 ? #FFE14A : q < 0.55 ? #FF7A2A : #D0203A; if (h.w > 0.6) vC = ink4(h.z); gl_Position = place(P + vP * 0.5 * n * s);
}
//@frag
vec4 sprite() { return vec4(vC, 1.0); }
//@sprites bits count=200 when=party life=2.7
VARY vec2 vP; flat VARY vec3 vC;
//@vert
void main() { vec2 P, V; float t; vec4 h; if (!tossed(P, V, t, h)) { gl_Position = GONE; return; } float s = dot_(), n = 1.0 + floor(h.z * 3.0); if (uParty.x > 2.2 && fract(uParty.x * 10.0 + h.x) < 0.5) n = 0.0; P = floor(P / s) * s; vP = corner(); vC = ink4(fract(h.w * 5.0 + floor(t * 8.0) * 0.25)); gl_Position = n < 1.0 ? GONE : place(P + vP * 0.5 * n * s); }
//@frag
vec4 sprite() { return vec4(vC, 1.0); }
