// The limit on flashes, where no style can get round it: a rise in brightness of a tenth, anywhere, costs that field one of two
// tokens, and a new one takes a second. Without one the light there is held back until the next. Three rises in any second at
// most, whatever = does. And the picture as a whole never leaps to white or red: it may only rise so far above what it has been.
//   fields (rows 0..7): r last turning point (> 0: bright, < 0: dark), g tokens, b what was shown, a what is left of the light
//   row 8: r the picture's slow average
//@frag
uniform sampler2D uSrc;     // engine/meter
uniform sampler2D uLimit;   // this, one frame ago
uniform vec4 uA;            // x seconds since the last frame, y 1 = start afresh, z tokens a field can save up
layout(location = 0) out vec4 o;
const float STEP = 0.06;     // a flash is a tenth: room for what the eye sees and this does not
void main() {
    ivec2 c = ivec2(gl_FragCoord.xy); float all = 0.0;
    for (int y = 0; y < 8; y++) for (int x = 0; x < 4; x++) all += texelFetch(uSrc, ivec2(x, y), 0).r;
    all /= 32.0;
    float slow = texelFetch(uLimit, ivec2(0, 8), 0).r;
    if (uA.y > 0.5) slow = all;
    if (c.y > 7) { float shown = min(all, slow + 0.24 * (1.0 - slow) + 0.04); o = vec4(slow + (shown - slow) * (1.0 - exp(-uA.x / 2.5)), 0.0, 0.0, 1.0); return; }
    float whole = min(1.0, (slow + 0.24 * (1.0 - slow) + 0.04) / max(all, 1e-3));
    float raw = texelFetch(uSrc, c, 0).r, L = raw * whole;
    if (uA.y > 0.5) { o = vec4(-max(L, 1e-3), uA.z, L, 1.0); return; }
    vec4 was = texelFetch(uLimit, c, 0);
    float turn = abs(was.r), tokens = min(was.g + uA.x, uA.z); bool bright = was.r > 0.0;
    if (bright) { turn = max(turn, was.b); if (was.b < turn - STEP) { bright = false; turn = was.b; } }
    else turn = min(turn, was.b);
    if (!bright && L > turn + STEP) { if (tokens >= 1.0) { tokens -= 1.0; bright = true; turn = L; } else L = turn + STEP * 0.8; }
    float gain = raw > 1e-3 ? L / raw : 1.0;
    gain = min(gain, was.a + uA.x * 2.5);         // light that was held back returns softly
    o = vec4(max(turn, 1e-3) * (bright ? 1.0 : -1.0), tokens, raw * gain, gain);
}
