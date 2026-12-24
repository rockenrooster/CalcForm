// Comic. A page in four colours: rays, dots, thick black lines. Keys are stickers, and = has a word to say.
//@style name="Comic" tagline="BAM! Every answer is an adventure" light=1 base=#FFC928 accent=#E4202E ink=#111111 dim=#3A2A08 halo=#F2FFF4C8 panel=#FFF3C4 edge=#FF111111 onaccent=#FFFFFF font=sans-serif-condensed weight=900 italic=1 tracking=0.02 round=0.4
//@type set=geo pen=0.225 track=0.10 slant=0.16 change=pop seconds=0.24 leave=dash leaving=0.95 slam=1.35 tiny=#FFFFFF rim=#111111
//@pad shape=own radius=0.30 gap=8 margin=7 sink=5 wide=0.0 flat=0.0 spring=38 damping=0.42 label=0.42 pen=0.20 hop=1.3 lit=0 shadow=0
//@post exposure=1.0 flat=1 bloom=0 threshold=2 vignette=0 grain=0 shake=9 bend=0.040
//@sound key=G3 scale=blues room=box hall=small wet=0.10 wetbig=0.16 digits="pop v=.7 o=1 | snap v=.45" operator="punch v=.55 f=150 | pop v=.4" function="snip v=.6 | pop o=1 v=.4" back="whoosh f=2600 to=700 d=.25 v=.6 follow=0" equals="whoosh f=300 to=3400 d=.28 peak=.85 v=.8 follow=0 | punch at=.10 v=1.1 | snare at=.10 v=.55 | pluck n=0,2,4 at=.12 o=1 every=.0 v=.7 d=1.4 q=2 | kick at=.10 v=.7 from=2 | pluck n=5,7 at=.22 every=.09 o=1 v=.6 from=4" clear="whoosh f=400 to=2800 d=.5 peak=.7 v=1 follow=0 | whoosh f=600 to=3600 d=.45 at=.14 peak=.7 v=.8 follow=0 | boing o=0 v=.35 at=.02 | noise at=.45 hp=300 lp=2200 d=2 v=.4" party="pluck n=0,2,4,5,7,9 every=.075 v=.8 q=2 | snare at=0 v=.5 | snare at=.45 v=.6 | kick v=.9 | kick at=.225 v=.7 | punch at=.45 v=.8 | crackle count=30 d=1.6 v=.4" no="boing n=0 o=0 v=.6 d=.5"
//@touch digits="tick .5" operator="click .7" equals="fall .5, click 1 @40, click .7 @25" clear="rise .8, rise .5, tick .4"
//@common
const vec3 INK = #0E0D10;
/** Printer's dots: how much of a cell is covered. a 0..1 */
float dots(vec2 P, float cell, float a) { vec2 q = rot(0.6) * P / cell; vec2 f = fract(q) - 0.5; return fill((length(f) - 0.72 * sqrt(sat(a))) * cell); }
/** A rounded box, a little askew, each in its own way. */
float shapeOwn(vec2 p, vec2 b, float r, float seed) { p = rot((seed - 0.5) * 0.075 * min(b.y / b.x * 1.6, 1.0)) * p; p.x += 0.02 * p.y * (seed - 0.5); return sdRound(p, b * 0.985, r); }
//@frame
vec2 mid = vec2(uPanel.x - 0.12 * uPanel.z, uPanel.y - 0.10 * uPanel.w);
//@bake rays size=1024x1024 format=r8 mips=1
void main() { vec2 p = bakeUv() * 2.0 - 1.0; float a = atan(p.y, p.x), n = 15.0, x = abs(fract(a / TAU * n) - 0.5) * 2.0, w = 0.5 + 0.10 * sin(floor(a / TAU * n) * 5.0); o = vec4(smoothstep(-0.5, 0.5, (x - w) * length(p) * TAU / n * 512.0 * 0.5)); }
//@main
vec3 world(vec2 P) {
    // Rays turn slowly around the number; = makes them jump.
    vec2 d = P - mid; float a = uT.z * 0.035 + 0.10 * uBoom.z * wobble(uBoom.x, 20.0, 5.0) * uT.w, R = length(uOut.xy) * 1.05; float ray = texture(b_rays, rot(a) * d / R + 0.5).r, r = length(d) / uOut.y;
    vec3 c = mix(#FFC21A, #FFDE4D, ray); c = mix(c, #FF8A12, dots(P, 9.0 * uOut.z, 0.62 * smoothstep(0.18, 0.95, r) * (0.55 + 0.45 * ray)));
    // The number stands on a clean white cloud with a black line.
    vec2 q = (P - uFig.xy) / uOut.z, b = uFig.zw / uOut.z + vec2(18.0, 17.0), n = max(floor(b / vec2(38.0, 30.0)), 1.0), step_ = b / n; vec2 at = clamp(floor(q / step_ + 0.5), 1.0 - n, n - 1.0), s = sign(q);
    // Puffs along its edges: only the nearest one above or below and the nearest one beside count.
    float w = min(length(q - vec2(at.x * step_.x, s.y * (b.y - 14.0))) - 24.0 - 7.0 * hash1(at.x * 3.1 + s.y + 9.0), length(q - vec2(s.x * (b.x - 14.0), at.y * step_.y)) - 21.0 - 7.0 * hash1(at.y * 5.3 + s.x + 4.0));
    w = min(w, sdRound(q, b, 22.0)) * uOut.z; c = mix(c, INK, fill(w - 4.0 * uOut.z) * step(0.0, uFigB.y)); c = mix(c, mix(#FFFFFF, #BFE3FF, dots(P, 7.0 * uOut.z, 0.30 * smoothstep(0.35, -1.0, q.y / b.y))), fill(w));
    return c;
}
//@keys
const vec3 INKS[5] = vec3[5](#FFFFFF, #29B6F6, #B9F04A, #F0242F, #FF7A1A);
vec4 key(Key k) {
    float dp = uOut.z, line_ = 3.2 * dp, d = k.d + line_ * 0.5 - 1.5 * dp; vec3 C = INKS[k.kind];
    // A hard shadow under the sticker, which goes when it is pressed down.
    float sh = shapeOwn(k.p - vec2(3.5, -5.0) * dp * (1.0 - sat(k.down)), k.b, k.r, k.seed), body = fill(d); vec4 o = vec4(INK, 1.0) * fill(sh);
    if (body <= 0.0) return mix(o, vec4(INK, 1.0), fill(d - line_)) * 1.0;
    float y = k.p.y / k.b.y; vec3 c = C; c = mix(c, k.kind == 0 ? #A9D8FF : C * C * 0.62, dots(k.P, 6.5 * dp, 0.55 * smoothstep(0.25, -1.15, y + 0.25 * k.p.x / k.b.x)));
    c = mix(c, vec3(1.0), fill(sdRound(k.p - vec2(-k.b.x * 0.22, k.b.y * 0.64), vec2(k.b.x * 0.52, 2.2 * dp), 2.2 * dp)) * (k.kind == 0 ? 0.0 : 0.85)); c = mix(c, #FFF27A, 0.75 * sat(k.hot * 1.4 - 0.25) * (k.kind == 3 ? 0.35 : 1.0));
    float w = k.kind == 0 ? 0.0 : max(0.095 * k.cap, 2.0 * dp); vec3 face = k.kind == 0 ? INK : vec3(1.0); c = mix(c, INK, fill(k.ink - w)); c = mix(c, face, fill(k.ink));
    return mix(mix(o, vec4(INK, 1.0), fill(d - line_)), vec4(c, 1.0), body);
}
//@digits reach=0.21 halo=0.30 crisp=1
vec4 halo(Digit k) { float d = glyphAt(k.glyph, k.p / k.cap + vec2(-0.055, 0.060)).x * k.cap - 0.085 * k.cap; return vec4(#E4202E, 1.0) * fill(d) * (k.gone >= 0.0 ? 0.0 : smoothstep(0.62, 0.5, k.fresh)); }
vec4 digit(Digit k) {
    float w = max(0.085 * k.cap, 1.6), a = fill(k.d - w); vec3 c = mix(vec3(1.0), #FFE04A, 0.85 * smoothstep(0.35, 1.0, k.fresh)); c = mix(c, #9ED7FF, dots(k.P, max(0.050 * k.cap, 3.0), 0.42 * smoothstep(0.05, -0.62, k.p.y / k.cap)) * step(50.0, k.cap));
    return vec4(mix(INK, c, fill(k.d)), 1.0) * a;
}
//@bake shout text="BAM!,POW!,ZOOM!,WOW!,BOOM!,KAPOW!,ZAP!,YEAH!" font=sans-serif-black italic=1
//@sprites burst count=8 fixed=1 when=boom life=0.95
// A jagged star with a word in it, beside the number, never twice in the same place.
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec4 vH;
//@vert
void main() {
    int slot = gl_InstanceID; vec4 r = uRing[slot]; float n = boomOf(slot), U = unitPx(), t = r.z; vec4 h = hash4(n * 3.7 + 1.0); if (t > 0.95) { gl_Position = GONE; return; }
    // Above or below the figures, wherever there is room for it.
    float over = uPanel.y + uPanel.w - uFig.y - uFig.w - 0.10 * U, under = uFig.y - uFig.w - uPanel.y + uPanel.w - 0.10 * U; bool up = mod(n, 2.0) < 0.5 ? over > 0.7 * under : under < 0.7 * over;
    float room = max(up ? over : under, 0.30 * U), R = clamp(room * 0.62, 0.24 * U, 0.46 * U) * (0.86 + 0.14 * r.w), next = boomOf(slot) < uBoomB.z - 0.5 ? uRing[(slot + 1) & 7].z : 0.0, s = R * backOut(t / 0.16, 3.0) * (1.0 - smoothstep(0.66, 0.90, t)) * (1.0 - smoothstep(0.02, 0.14, next));      // one makes way for the next
    vec2 at = vec2(uPanel.x - uPanel.z + 1.10 * R + h.x * max(1.15 * uPanel.z - 1.6 * R, 0.0), up ? uFig.y + uFig.w + 0.62 * R + 0.05 * U : uFig.y - uFig.w - 0.62 * R - 0.05 * U);
    vP = corner() * 1.45; vC = vec4(n, s, floor(mod(n + 0.5, 8.0)), h.z); vH = h; gl_Position = s < 1.0 ? GONE : place(at + rot((h.w - 0.5) * 0.5 + 0.05 * sin(t * 30.0) * exp(-t * 6.0)) * vP * s);
}
//@frag
vec4 sprite() {
    vec2 p = vP * vec2(0.80, 1.0); float a = atan(p.y, p.x), l = length(p), n = 13.0, s = floor(a / TAU * n + 0.5), x = abs(a / TAU * n - s) * 2.0, R = mix(1.16 + 0.24 * hash1(s + vC.x * 7.0), 0.72, x), d = (l - R) * 0.55 * vC.y, w = 3.6 * uOut.z;
    vec3 C = vC.w < 0.34 ? #FFE02E : vC.w < 0.67 ? #3FC4FF : #FF5BA0; if (d > w + 1.0) discard; vec3 c = mix(C, #FFFFFF, fill((l - 0.80 * R) * vC.y * 0.6)); c = mix(c, C, dots(gl_FragCoord.xy * uPx, 6.0 * uOut.z, 0.5 * smoothstep(0.35, 1.0, l)));
    float word = wordD(b_shout, int(vC.z), vP * 0.92 / 1.0) * vC.y * 1.05; c = mix(c, INK, fill(word - 4.2 * uOut.z)); c = mix(c, #F0242F, fill(word)); return vec4(mix(INK, c, fill(d)), 1.0) * fill(d - w);
}
//@sprites pow count=128 when=boom life=1.0
// Small stars jump out of the key.
VARY vec2 vP; flat VARY vec4 vC;
//@vert
void main() {
    int slot = gl_InstanceID & 7; vec4 r = uRing[slot]; float id = float(gl_InstanceID) + boomOf(slot) * 17.3, U = unitPx(), t = r.z - 0.02; vec4 h = hash4(id); if (t < 0.0 || t > 0.85 || h.x > 0.35 + 0.65 * r.w) { gl_Position = GONE; return; }
    float a = (h.y - 0.5) * 2.6, v = (1.0 + 2.6 * h.z) * U; vec2 P = r.xy + vec2((h.w - 0.5) * 1.9 * uKeyBox[18].z, 0.3 * uKeyBox[18].w) + thrown(vec2(sin(a), cos(a)) * v, 2.2, 3.2 * U, t); float s = mix(9.0, 24.0, h.x) * uOut.z * backOut(t / 0.12, 2.5) * (1.0 - smoothstep(0.55, 0.85, t));
    vP = corner() * 1.35; vC = vec4(s, h.w, h.z, 0.0); gl_Position = place(P + rot(h.w * 6.3 + t * (h.y - 0.5) * 16.0) * vP * s);
}
//@frag
vec4 sprite() { float d = sdStar(vP, 1.0, vC.y > 0.5 ? 5 : 4, 2.6) * vC.x, w = 2.2 * uOut.z; vec3 c = vC.z < 0.34 ? #FFFFFF : vC.z < 0.67 ? #FFE02E : #3FC4FF; return vec4(mix(INK, c, fill(d + w)), 1.0) * fill(d); }
//@sprites dust count=54 when=clear life=1.15
// What digits leave behind when they run: a round cloud with five puffs around it, each cloud turned its own way.
VARY vec4 vP; flat VARY vec2 vC;
const vec2 PUFF[5] = vec2[5](vec2(0.52, 0.0), vec2(0.1607, 0.4946), vec2(-0.4207, 0.3056), vec2(-0.4207, -0.3056), vec2(0.1607, -0.4946));
//@vert
void main() {
    float id = float(gl_InstanceID); vec4 h = hash4(id + 9.0); float U = unitPx(), x = h.x, t = uClear.x - 0.17 - 0.22 * x; if (t < 0.0 || t > 0.8) { gl_Position = GONE; return; }
    vec2 P = uWas.xy + vec2((x * 2.0 - 1.0) * uWas.z - (0.10 + 0.35 * h.y) * U * (1.0 - exp(-t * 5.0)), -uWas.w * (0.9 - 0.9 * h.z) + 0.12 * U * t * h.w); float s = (0.05 + 0.075 * h.w) * U * backOut(t / 0.18, 2.0) * (1.0 - smoothstep(0.42, 0.8, t));
    vec2 q = corner() * 1.25; vP = vec4(q, rot(h.y * 6.0) * q); vC = vec2(s, h.z); gl_Position = place(P + q * s);
}
//@frag
vec4 sprite() {
    float near = 9.0; for (int i = 0; i < 5; i++) { vec2 q = vP.zw - PUFF[i]; near = min(near, dot(q, q)); }
    float d = min(length(vP.xy) - 0.62, sqrt(near) - 0.40) * vC.x, w = 2.6 * uOut.z; vec3 c = mix(#FFFFFF, #E3D3A8, smoothstep(0.1, -0.7, vP.y)); return vec4(mix(INK, c, fill(d + w)), 1.0) * fill(d);
}
