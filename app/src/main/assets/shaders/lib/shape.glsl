// CalcForm: outlines of keys. //@pad shape=<name> picks one, shape=own takes the style's shapeOwn(). p from the centre, b half size,
// r corner radius (px), seed per key; distance in px, negative inside.
float shapeRound(vec2 p, vec2 b, float r, float seed) { return sdRound(p, b, r); }
float shapePill(vec2 p, vec2 b, float r, float seed) { return sdRound(p, b, min(b.x, b.y)); }
/** Corners cut off at 45 degrees, r wide. */
float shapeCut(vec2 p, vec2 b, float r, float seed) { p = abs(p) - b; return max(max(p.x, p.y), (p.x + p.y + r) * 0.70711); }
/** A hexagon stretched to the key, points left and right. */
float shapeHex(vec2 p, vec2 b, float r, float seed) { p = abs(p); float c = b.y * 0.52; return max(p.y - b.y, dot(p - vec2(b.x, 0.0), normalize(vec2(b.y, c)))); }
/** Corners in two steps, like a button of few pixels. r = one step. */
float shapePixel(vec2 p, vec2 b, float r, float seed) { p = abs(p); return min(max(p.x - b.x, p.y - b.y + 2.0 * r), min(max(p.x - b.x + r, p.y - b.y + r), max(p.x - b.x + 2.0 * r, p.y - b.y))); }
/** Uneven and round, no two alike. */
float shapeBlob(vec2 p, vec2 b, float r, float seed) {
    float a = atan(p.y * b.x / b.y, p.x) + seed * 6.28, w = min(1.9 * b.y / b.x, 1.0); return sdRound(p, b * (0.955 + w * w * (0.030 * sin(a * 3.0) + 0.018 * sin(a * 5.0 + seed * 9.0))), r);
}
/** Between a box and an ellipse: pebbles, sweets. */
float shapeSuper(vec2 p, vec2 b, float r, float seed) { vec2 q = abs(p) / b; float k = 3.2 + 0.8 * seed, l = pow(pow(q.x, k) + pow(q.y, k), 1.0 / k); return (l - 1.0) * min(b.x, b.y) * mix(1.0, length(p) / max(l * min(b.x, b.y), 1.0), 0.35); }
/** Distance to the sign of key g in caps, p from its middle, for a second look at it: an engraved edge, a shadow (engine/keys.glsl). */
float labelD(int g, vec2 p);
