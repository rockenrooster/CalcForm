// CalcForm: what every shader knows about this moment (engine/Frame.kt fills it once per frame).
// Positions are SCREEN pixels with the origin at the bottom left, whatever size the pass renders at. Colours are linear, HDR.
layout(std140) uniform Frame {
    vec4 uOut;        // xy screen size in px, z px per dp, w scale of the world (world px per screen px)
    vec4 uT;          // x seconds (starts again after 2 h), y seconds since the last frame, z drift: seconds for slow things (slower while calm), w movement: 1 full, 0.35 calm effects
    vec4 uTilt;       // xy tilt -1..1 (parallax, light), zw which way is down on the screen (for things that roll)
    vec4 uBase;       // the style's base colour, w 1 for light styles
    vec4 uAccent;     // its accent colour, w energy: how much has been going on lately 0..1
    vec4 uInk;        // its text colour
    vec4 uBox;        // the room for the number: xy centre, zw half size
    vec4 uPanel;      // all of the screen that is not for keys: xy centre, zw half size
    vec4 uFig;        // the number that is there now: xy centre, zw half size of the block of figures
    vec4 uFigB;       // x height of its figures in px, y digits, z how far it is scrolled in px, w rows
    vec4 uBoom;       // = : x seconds since, y combo, z power 0..1 (combo and how much the number grew), w random
    vec4 uBoomB;      // xy where (the middle of the = key), z how many = so far, w charge 0..1 while a long sum runs
    vec4 uFlash;      // x flash allowed just now, dying away 1..0 (the engine starts at most two a second), y seconds since it began
    vec4 uClear;      // AC: x seconds since, y how much there was to clear 0..1, zw where
    vec4 uParty;      // a new name of size: x seconds since, y which (1 million, 2 billion ...), z random
    vec4 uHeat;       // x how fast keys are pressed 0..1, y how long the combo is 0..1, z seconds since the last press, w seconds since the last "no"
    vec4 uVeil;       // x a sheet is open 0..1, y calm effects 0..1, z shake px, w which key was pressed last
    vec4 uWas;        // the block of figures that AC has taken away: xy centre, zw half size
    vec4 uRing[8];    // the last shock rings of = : xy where, z seconds since, w power; every one keeps its place, for particles to belong to
    vec4 uWave[4];    // the latest four of them that are still under way, latest first (z large: no more of them), for everything that they push or light
    vec4 uTap[8];     // the last touches: xy where, z seconds since, w strength
    vec4 uKeyBox[24]; // every key: xy centre, zw half size
    vec4 uKey[24];    // every key: x how far pressed (springs, so also a little below 0), y seconds since the press, z glow after a press 1..0, w kind (+ 10 while it is painted live)
    vec4 uKeyCell[24];// where the finished picture of every key lies in the cache: xy lower left corner, zw 1 / size of the cache, px
};
uniform float uPx;    // screen px per px of the target being drawn
uniform vec2 uAt;     // screen px of the target's lower left corner (0 unless it shows only a part)

struct Key {          // what //@keys paints: vec4 key(Key k), premultiplied
    vec2 p, b;        // px from the key's centre, half size
    float r, d;       // corner radius, distance to the edge (negative inside), px
    float down, hot, age;   // how far pressed 0..1, glow after a press 1..0, seconds since the press
    int id, kind;     // which key (math/Key), kind: 0 digit, 1 operator, 2 function, 3 equals, 4 clear
    float ink, cap;   // distance to the sign on it (negative inside), height of a capital, px
    float seed;       // a random number per key
    vec2 P;           // place on the screen
};
struct Digit {        // what //@digits paints: vec4 digit(Digit k) and, underneath, vec4 halo(Digit k), premultiplied
    vec2 p, P;        // px from its centre, place on the screen
    float d, cap;     // distance to the figure (negative inside), height of the figure, px
    float born, gone; // seconds since it came; since it left, -1 while it stays
    float fresh;      // 1..0 after it changed
    int glyph;        // 0-9, 10 comma, 11 point, 12 minus, 13 dots
    float seed;       // a random number per figure
    float u, v;       // place along the pen's path 0..1 and across it -1..1 (only with stroke=1 in //@type)
    float turn, many; // its place among those that leave, and how many they are
};

#ifdef FRAGMENT
/** This fragment in screen px. */
vec2 here() { return gl_FragCoord.xy * uPx + uAt; }
#endif
/** Screen px to a square space: the shorter side spans -1..1, centre 0. */
vec2 unit(vec2 P) { return (P - 0.5 * uOut.xy) / (0.5 * min(uOut.x, uOut.y)); }
/** Unit-space length to px. */
float unitPx() { return 0.5 * min(uOut.x, uOut.y); }
/** Where a point has been pushed by the shock rings of = , px. */
vec2 shove(vec2 P) {
    vec2 s = vec2(0.0); float U = unitPx();
    for (int i = 0; i < 4; i++) {
        vec4 r = uWave[i];
        if (r.z > 0.9) break;
        vec2 d = P - r.xy; float l = length(d) + 1.0, x = (l / U - r.z * 3.4) / 0.30;
        s += d / l * exp(-x * x) * exp(-r.z * 3.2) * r.w;
    }
    return s * 0.075 * U * uT.w;
}
/** Light of the shock rings at a place, 0..1 and more: a front that runs away from = , w wide (of the screen's shorter side). */
float ringLight(vec2 P, float w) {
    if (uBoom.x > 1.0) return 0.0;
    float s = 0.0, U = unitPx();
    for (int i = 0; i < 4; i++) { vec4 r = uWave[i]; if (r.z > 0.9) break; float x = (length(P - r.xy) / U - r.z * 3.4) / w; s += exp(-x * x) * exp(-r.z * 3.2) * r.w; }
    return s;
}
/** Which = a shock ring belongs to: a different number for each, to be random by. */
float boomOf(int slot) { int b = int(uBoomB.z + 0.5); return float(b - ((b - 1 - slot) & 7)); }
/** Whether the keys stand beside the number instead of below it. */
bool beside() { return uPanel.w > uOut.y * 0.49; }
/** Where a landscape begins: middle and lower edge of what lies behind the number, px. */
vec2 ground() { return beside() ? vec2(uPanel.x, uOut.y * 0.20) : vec2(uPanel.x, uPanel.y - uPanel.w); }
