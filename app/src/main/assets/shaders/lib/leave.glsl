// CalcForm: how figures go on AC. A style names a way in //@type (leave=fall ...) or writes its own in //@leave. Vertex shader.
struct Leave {
    vec2 at;                    // centre on the screen, px: move it
    float turn;                 // radians
    vec2 grow;                  // scale
    float fade;                 // 1 there .. 0 gone
    float t;                    // seconds since AC
    float i, n;                 // its turn among those that leave (0 = the first digit), how many leave
    float seed, cap;            // a random number, height of the figure in px
    vec2 piece;                 // for ways with pieces: where this piece belongs, px from the figure's centre
    float chip;                 // a random number per piece
};
/** 0..1 from the first figure to the last, however many. */
float turnOf(Leave l) { return l.i / max(l.n - 1.0, 1.0); }
/** Seconds this figure has been on its way when all start within `spread` seconds. */
float after(Leave l, float spread) { return max(l.t - turnOf(l) * min(spread, l.n * 0.05), 0.0); }

/** Hops and drops out of the picture. */
void leaveFall(inout Leave l) {
    float t = after(l, 0.25), U = unitPx();
    l.at += vec2((l.seed - 0.5) * 0.9 * t, 0.85 * t - 3.6 * t * t) * U;
    l.turn = (l.seed - 0.5) * 7.0 * t;
    l.fade *= step(-l.cap * 2.0, l.at.y);
}
/** Swells like bubble gum; the fragment shader does the bursting (popAt in lib/core). */
void leavePop(inout Leave l) {
    float T = popAt(l.i, l.n), x = sat(l.t / T);
    l.grow *= 1.0 + 0.75 * x * x + 0.05 * sin(l.t * 40.0 + l.seed * 6.0) * x;
    l.at += vec2(sin(l.t * 13.0 + l.seed * 6.0), 1.4) * 0.05 * l.cap * x;
    l.fade *= step(l.t, T + 0.22);
}
/** Drawn into a hole at `hole`, round and round. */
void leaveSpiral(inout Leave l, vec2 hole) {
    float t = after(l, 0.30), e = sat(t / 0.85), k = 1.0 - e * e * e; vec2 d = l.at - hole;
    l.at = hole + rot(-e * e * 6.5) * d * k;
    l.turn = -e * e * 9.0; l.grow *= mix(vec2(1.0), vec2(0.10, 0.45), e * e);
    l.fade *= 1.0 - smoothstep(0.9, 1.0, e);
}
/** Sinks into itself and runs down; the fragment shader lets it drip. */
void leaveMelt(inout Leave l) {
    float e = after(l, 0.2) / 0.9; e = min(e, 1.2);
    l.grow *= vec2(1.0 + 0.35 * e * e, max(1.0 - 0.72 * e * e, 0.05)); l.at.y -= l.cap * (0.36 * e * e + 0.5 * e * e * e);
    l.fade *= 1.0 - smoothstep(0.85, 1.15, e);
}
/** Rises and sways like a bubble or a balloon. */
void leaveFloat(inout Leave l) {
    float t = after(l, 0.35), U = unitPx();
    l.at += vec2(sin(t * 5.0 + l.seed * 6.28) * 0.07 * min(t * 3.0, 1.0), 0.35 * t + 2.2 * t * t * (0.6 + 0.8 * l.seed)) * U;
    l.turn = sin(t * 4.0 + l.seed * 9.0) * 0.25 * min(t * 3.0, 1.0);
}
/** A gust from the left takes them like leaves. */
void leaveBlow(inout Leave l) {
    float U = unitPx(), t = max(l.t - (l.at.x / uOut.x) * 0.22 - l.seed * 0.10, 0.0);
    l.at += vec2(1.0 * t + 4.5 * t * t, sin(t * 9.0 + l.seed * 6.28) * 0.16 * min(t * 4.0, 1.0) + (l.seed - 0.35) * 1.6 * t) * U;
    l.turn = t * (6.0 + 9.0 * l.seed) * (l.seed > 0.5 ? 1.0 : -1.0); l.grow.x *= mix(1.0, cos(t * 13.0 + l.seed * 6.0), min(t * 3.0, 1.0) * 0.75);
}
/** Cracks into pieces that burst apart and fall. Wants pieces=. */
void leaveShatter(inout Leave l) {
    float t = max(after(l, 0.16) - 0.10, 0.0), U = unitPx(); vec2 dir = normalize(l.piece + (hash2(l.chip * 91.7) - 0.5) * l.cap * 0.6 + 1e-3);
    l.at += dir * (1.0 - exp(-t * 5.0)) * (0.10 + 0.20 * l.chip) * U + vec2(0.0, 0.25 * t - 2.8 * t * t) * U;
    l.turn = (l.chip - 0.5) * 11.0 * t; l.fade *= 1.0 - smoothstep(0.75, 1.0, t);
}
/** Dashes off to the right, leaning back first. */
void leaveDash(inout Leave l) {
    float t = max(after(l, 0.22), 0.0), U = unitPx(), wind = sat(t / 0.16), go = max(t - 0.16, 0.0);
    l.at.x += (-0.10 * sin(wind * PI * 0.5) * (1.0 - step(0.0001, go)) - 0.10 * step(0.0001, go) + 9.0 * go * go + 1.2 * go) * U;
    l.turn = go > 0.0 ? -0.22 : 0.16 * wind; l.grow *= go > 0.0 ? vec2(1.25, 0.85) : vec2(1.0 - 0.12 * wind, 1.0 + 0.10 * wind);
}
/** Rows of pixels come loose from below. Wants pieces=. */
void leaveCrumble(inout Leave l) {
    float U = unitPx(), row = l.piece.y / l.cap + 0.5, t = max(after(l, 0.20) - row * 0.32 - l.chip * 0.06, 0.0);
    l.at.y -= (0.4 * t + 4.2 * t * t) * U; l.at.x += (l.chip - 0.5) * 0.30 * t * U; l.fade *= step(-l.cap, l.at.y);
}
/** Stays where it is: the fragment shader makes it go (wipe, zap, burn, go dark). */
void leaveStay(inout Leave l, float seconds) { l.fade *= step(l.t, seconds); }
