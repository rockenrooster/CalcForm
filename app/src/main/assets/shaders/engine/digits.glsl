// The figures of the number: one quad each (or many pieces while they leave), painted by the style's digit() and halo().
// Assembled by engine/Loader.kt. The buffer is written only when something changes: moving is done here.
//@vert
layout(location = 0) in vec4 aTo;     // centre px (as if not scrolled), height px, when it was last struck by a result
layout(location = 1) in vec4 aFrom;   // the same before it set out, and when it did
layout(location = 2) in vec4 aGlyph;  // figure, the one before, when it changed, when it came
layout(location = 3) in vec4 aGone;   // when it left (0 = it stays), its turn, how many leave (0 = quietly, one by one; -1 = quietly, upwards), random
uniform vec4 uGrid;                   // atlas columns, rows, cell size in caps
uniform float uWidths[15];            // outer width of every figure in caps
uniform vec4 uType;                   // x slant, y margin around a figure in the atlas in caps, z seconds a change takes, w how hard results slam in
uniform vec2 uPieces;                 // columns, rows of pieces while leaving; 0 = whole
uniform float uJag;                   // how crooked the cuts between them are
uniform float uReach;                 // how far around a figure there is anything to paint, caps
VARY vec2 vQ; VARY vec2 vS; VARY vec2 vUv; flat VARY vec4 vG; flat VARY vec4 vL; flat VARY vec4 vN;
void main() {
    float now = uT.x, t = now - aFrom.w, e = backOut(t / 0.22, 1.1), cap = mix(aFrom.z, aTo.z, clamp(e, 0.0, 1.0));
    vec2 at = mix(aFrom.xy, aTo.xy, e); at.y += uFigB.z;
    float born = now - aGlyph.w, hit = now - aTo.w, gone = aGone.x > 0.0 ? now - aGone.x : -1.0;
    vec2 grow = vec2(1.0); float fade = step(0.0, born), turn = 0.0;
    // Typed: pops up. A result: slams down from close to the eye, and everything shakes a little after it.
    if (abs(aGlyph.w - aTo.w) < 0.0005) { float x = sat(born / 0.13); grow *= mix(1.0 + 1.5 * uType.w, 1.0, x * x); fade *= sat(born / 0.05); }
    else { float x = sat(born / 0.17); grow *= mix(0.25, 1.0, backOut(x, 2.4)); at.y -= (1.0 - x) * (1.0 - x) * 0.30 * cap; }
    if (hit > 0.10 && hit < 0.9) { float w = wobble(hit - 0.10, 30.0, 8.5) * 0.10 * uType.w * uT.w; grow *= vec2(1.0 + w, 1.0 - w); }
    float g = aGlyph.x; vec2 q = corner(), piece = vec2(0.0); float chip = 0.0;
    // The quad is no larger than what there is to see: the figure, or the wider of two while one turns into the other.
    float wide = uWidths[int(g)]; if (now - aGlyph.z < uType.z && aGlyph.y >= 0.0) wide = max(wide, uWidths[int(aGlyph.y)]);
    vec2 m = vec2(wide, 1.0) * 0.5 + (gone >= 0.0 || now - aGlyph.z < uType.z ? uType.y : uReach);
    if (uPieces.x > 0.5) {
        // Cut along a net whose knots are moved at random: neighbours share them, so the pieces fit until they part.
        int v = gl_VertexID % 6, c = gl_VertexID / 6, cols = int(uPieces.x); vec2 id = vec2(c % cols, c / cols); chip = hash1(id + aGone.w * 57.0 + 1.0);
        vec2 k = id + vec2(v == 1 || v == 3 || v == 4 ? 1.0 : 0.0, v == 2 || v == 3 || v == 5 ? 1.0 : 0.0);
        vec2 inner = step(0.5, k) * step(k, uPieces - 0.5); q = (k + (hash2(k + aGone.w * 31.0) - 0.5) * 0.75 * inner * uJag) / uPieces * 2.0 - 1.0; piece = ((id + 0.5) / uPieces * 2.0 - 1.0) * m;
    }
    vec2 p = q * m;                                       // caps, from the centre
    if (gone >= 0.0) {
        // A new number begins: the one before goes up to where the sum is written.
        if (aGone.z < -0.5) { float x = sat(gone / 0.22); grow *= 1.0 - 0.50 * x; fade *= 1.0 - x * x; at.y += 1.05 * cap * x * (2.0 - x); }
        else if (aGone.z < 0.5) { float x = sat(gone / 0.14); grow *= 1.0 - 0.8 * x * x; fade *= 1.0 - x; at.y -= 0.25 * cap * x; }
        else {
            Leave l; l.at = at + piece * cap * grow; l.turn = 0.0; l.grow = grow; l.fade = fade; l.t = gone; l.i = aGone.y; l.n = aGone.z; l.seed = aGone.w; l.cap = cap; l.piece = piece * cap; l.chip = chip;
            leave(l); at = l.at - piece * cap * l.grow; grow = l.grow; fade = l.fade; turn = l.turn;
        }
    }
    vec2 c = (p - piece) * grow * cap; c = rot(turn) * c + piece * cap * grow; c.x += c.y * uType.x;
    vec2 P = at + c + shove(at) * 0.75;
    vQ = p; vS = P; vUv = (vec2(int(g) % 5, int(g) / 5) + (p + vec2(uWidths[int(g)], 1.0) * 0.5 + uType.y) / uGrid.zw) / uGrid.xy;
    vG = vec4(g, aGlyph.y, sat((now - aGlyph.z) / uType.z), cap * grow.y);
    vL = vec4(born, gone, 1.0 - sat((now - max(aGlyph.z, aGlyph.w)) / 0.6), aGone.w);
    vN = vec4(aGone.y, aGone.z, fade, limitAt(at));
    // Figures far smaller than usual are not worth their quads; those above or below the box fade out in the fragment shader.
    gl_Position = fade < 0.004 || cap < 1.0 ? GONE : place(P);
}
//@frag
VARY vec2 vQ; VARY vec2 vS; VARY vec2 vUv; flat VARY vec4 vG; flat VARY vec4 vL; flat VARY vec4 vN;
uniform highp sampler2D uAtlas;
uniform vec4 uGrid;
uniform float uWidths[15];
uniform float uReach;
uniform vec4 uEdge;            // y where a scrolled number fades: from, to at the bottom; from, to at the top, px
layout(location = 0) out vec4 o;
#ifdef SMALL
uniform vec4 uTiny;            // colour of small figures
uniform vec4 uRim;             // their edge, w its strength
#endif
vec4 glyphAt(int g, vec2 p) {  // caps, p from the figure's centre
    vec2 q = (p + vec2(uWidths[g], 1.0) * 0.5 + uType.y) / uGrid.zw;
    // Outside its cell a figure is as far away as the cell and the way there. (Always looked up, so that the GPU knows how large.)
    vec2 far = max(max(0.02 - q, q - 0.98), 0.0) * uGrid.zw; vec4 t = texture(uAtlas, (vec2(g % 5, g / 5) + clamp(q, 0.02, 0.98)) / uGrid.xy);
    return far.x + far.y > 0.0 ? vec4(uType.y + length(far), 0.0, 0.0, 0.0) : t;
}
#ifdef SMALL
// Hundreds of figures a few millimetres high: nobody sees more of their material than its colours, and it would cost too much.
void main() {
    vec2 p = vQ; float a = vN.z, cap = vG.w; mediump float d = texture(uAtlas, vUv).x;
    if (vG.z < 1.0) d = change(int(vG.x + 0.5), int(vG.y + 0.5), p, vG.z, a).x;
    if (uMask > 1.5) { o = vec4(clearing(d, 1.0) * a); return; }
    if (d > 0.16) discard;
    if (vL.y >= 0.0) a *= 1.0 - smoothstep(0.15, 0.9, vL.y);
    if (uEdge.w > 0.0) a *= smoothstep(uEdge.x, uEdge.y, vS.y) * smoothstep(uEdge.w, uEdge.z, vS.y);
    mediump float e = d * cap, body = fill(e), rim = fill(e - max(0.11 * cap, 1.5)) * uRim.a;
#ifdef DEV
    if (uMask > 0.5) { o = vec4(vec3(1.0), 1.0) * body * a; return; }
#endif
    o = shown(vec4(uRim.rgb * rim * (1.0 - body) + uTiny.rgb * (1.0 + 0.35 * vL.z) * body, max(rim, body)) * a, vN.w);
}
#else
void main() {
    Digit k; k.P = vS; k.cap = vG.w; k.born = vL.x; k.gone = vL.y; k.fresh = vL.z; k.seed = vL.w; k.glyph = int(vG.x + 0.5); k.turn = vN.x; k.many = vN.y;
    vec2 p = vQ; float a = vN.z; vec4 g = texture(uAtlas, vUv);
    if (vG.z < 1.0) g = change(int(vG.x + 0.5), int(vG.y + 0.5), p, vG.z, a);
    else if (vL.y < 0.0 && g.x > uReach) discard;      // most of a quad is empty
    k.p = p * k.cap; k.d = g.x * k.cap; k.u = fract(g.y); k.v = g.z;
    if (uEdge.w > 0.0) a *= smoothstep(uEdge.x, uEdge.y, vS.y) * smoothstep(uEdge.w, uEdge.z, vS.y);
    if (a < 0.004) discard;
    if (uMask > 1.5) { o = vec4(clearing(k.d, k.cap) * a); return; }
#ifdef DEV
    if (uMask > 0.5) { o = vec4(vec3(1.0), 1.0) * fill(k.d) * a; return; }
#endif
#ifdef HALO
    o = shown(halo(k) * a, vN.w);
#else
    o = shown(digit(k) * a, vN.w);
#endif
}
#endif
