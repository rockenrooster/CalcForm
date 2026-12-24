// CalcForm: how one figure becomes another. //@type change=<name> picks one. t 0..1, p in caps from the centre; the result is a
// texel of the atlas: x distance in caps, y place along the pen's path, z across it.
vec4 glyphAt(int g, vec2 p);
vec4 older(int g, vec2 p) { return g < 0 ? vec4(uType.y, 0.0, 0.0, 0.0) : glyphAt(g, p); }
/** Like the wheels of a counter. */
vec4 changeRoll(int g, int old, vec2 p, float t, inout float a) {
    float e = backOut(t, 1.3); vec4 n = glyphAt(g, p + vec2(0.0, (1.0 - e) * 1.35)), o = older(old, p - vec2(0.0, e * 1.35));
    a *= smoothstep(0.5 + uType.y, 0.5 + uType.y * 0.35, abs(p.y)); return n.x < o.x ? n : o;
}
/** The old one thins out while the new one swells in, liquid between them. */
vec4 changeMelt(int g, int old, vec2 p, float t, inout float a) {
    vec4 n = glyphAt(g, p), o = older(old, p); n.x += 0.18 * (1.0 - smoothstep(0.1, 0.75, t)); o.x += 0.18 * smoothstep(0.15, 0.8, t) + 0.5 * step(0.995, t);
    vec4 r = n.x < o.x ? n : o; r.x = smin(n.x, o.x, 0.12); return r;
}
/** The old one shrinks away, the new one pops up. */
vec4 changePop(int g, int old, vec2 p, float t, inout float a) {
    float s = t < 0.35 ? 1.0 - t / 0.35 : backOut((t - 0.35) / 0.65, 2.2); s = max(s, 0.02); vec4 r = t < 0.35 ? older(old, p / s) : glyphAt(g, p / s); r.x *= s; return r;
}
/** Turned over like a card. */
vec4 changeFlip(int g, int old, vec2 p, float t, inout float a) { float s = max(abs(cos(t * PI)), 0.03); vec2 q = vec2(p.x, p.y / s); vec4 r = t < 0.5 ? older(old, q) : glyphAt(g, q); r.x *= mix(s, 1.0, 0.4); return r; }
/** Falls into place from above, the old one drops out below. */
vec4 changeDrop(int g, int old, vec2 p, float t, inout float a) {
    float e = sat(t / 0.55), b = t < 0.55 ? 1.0 - e * e : 0.10 * sin((t - 0.55) / 0.45 * PI); vec4 n = glyphAt(g, p - vec2(0.0, b * 1.4)), o = older(old, p + vec2(0.0, e * e * 1.4));
    a *= smoothstep(0.5 + uType.y, 0.5 + uType.y * 0.35, abs(p.y)); return n.x < o.x ? n : o;
}
/** The old figure is drawn back along its own path while the new one is written (wants stroke=1). */
vec4 changeWrite(int g, int old, vec2 p, float t, inout float a) {
    vec4 n = glyphAt(g, p), o = older(old, p); float w = smoothstep(0.15, 1.0, t) * 1.04, z = 1.04 - smoothstep(0.0, 0.5, t) * 1.08;
    n.x += step(w, fract(n.y)) * 0.6; o.x += step(z, fract(o.y)) * 0.6; return n.x < o.x ? n : o;
}
/** At once. */
vec4 changeCut(int g, int old, vec2 p, float t, inout float a) { return glyphAt(g, p); }
