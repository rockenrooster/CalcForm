// The limit on flashes, where no style can get round it: a rise in brightness of a tenth, anywhere, costs that field one of two
// tokens, and a new one takes a second. Without one the light there is held back until the next. Three rises in any second at
// most, whatever = does. And the picture as a whole never leaps to white or red: it may only rise so far above what it has been.
//   rows 0..7, the fields (columns 0..3 luminance, 4..7 red): r last turning point (> 0: bright, < 0: dark), g tokens, b what the field leaves of its own light
//   row 8: r the picture's slow average
//   rows 9..16, columns 0..3: a what is left of the light on the screen (limitAt in lib/final.glsl, which is put before this; uLimit is this
//               texture one frame ago)
//@frag
uniform sampler2D uSrc;     // engine/meter: how bright the field would be with all, a half, a quarter, an eighth of the light
uniform sampler2D uStage;   // the same: how bright it really was one frame ago
uniform vec4 uA;            // x seconds since the last frame, y 1 = start afresh, z tokens a field can save up
layout(location = 0) out vec4 o;
const float STEP = 0.06;     // a flash is a tenth: room for what the eye sees and this does not
/** How much of the light must be left for a brightness of L. */
float gainFor(vec4 f, float L) {
    if (L >= f.x) return 1.0;
    vec4 a = L >= f.y ? vec4(f.y, f.x, 0.5, 1.0) : L >= f.z ? vec4(f.z, f.y, 0.25, 0.5) : L >= f.w ? vec4(f.w, f.z, 0.125, 0.25) : vec4(0.0, f.w, 0.0, 0.125);
    return mix(a.z, a.w, sat((L - a.x) / max(a.y - a.x, 1e-4)));
}
vec4 field(ivec2 c, float whole) {
    vec4 f = texelFetch(uSrc, c, 0); float L = f.x * whole, shown = texelFetch(uStage, c, 0).r;
    if (uA.y > 0.5) return vec4(-max(L, 1e-3), uA.z, gainFor(f, L), 1.0);
    vec4 was = texelFetch(uLimit, c, 0); float turn = abs(was.r), tokens = min(was.g + uA.x, uA.z); bool bright = was.r > 0.0, rises = false;
    if (bright) { turn = max(turn, shown); if (shown < turn - STEP) { bright = false; turn = shown; } }
    else turn = min(turn, shown);
    if (!bright && L > turn + STEP) { if (tokens >= 1.0) { tokens -= 1.0; bright = true; rises = true; } else L = turn + STEP * 0.8; }
    // Light that was held back returns slowly: what stands still beside a quick row of flashes must not flicker against them.
    float gain = min(gainFor(f, L), was.b + uA.x * 1.2);
    if (rises) turn = min(shown, lightAt(f, gain));     // one rise, however long it takes
    return vec4(max(turn, 1e-3) * (bright ? 1.0 : -1.0), tokens, gain, 1.0);
}
void main() {
    ivec2 c = ivec2(gl_FragCoord.xy); float all = 0.0;
    for (int y = 0; y < 8; y++) for (int x = 0; x < 4; x++) all += texelFetch(uSrc, ivec2(x, y), 0).r + 0.5 * texelFetch(uSrc, ivec2(x + 4, y), 0).r;
    all /= 32.0;
    float slow = uA.y > 0.5 ? all : texelFetch(uLimit, ivec2(0, 8), 0).r, most = slow + 0.24 * (1.0 - slow) + 0.04;
    if (c.y == 8) { o = vec4(slow + (min(all, most) - slow) * (1.0 - exp(-uA.x / 2.5)), 0.0, 0.0, 1.0); return; }
    float whole = min(1.0, most / max(all, 1e-3));
    if (c.y < 8) { o = field(c, whole); return; }
    // On the screen the light of one field runs into the next. So nowhere more is left than every field around allows.
    float left = 1.0; c.y -= 9;
    for (int y = max(c.y - 1, 0); y <= min(c.y + 1, 7); y++) for (int x = max(c.x - 1, 0); x <= min(c.x + 1, 3); x++) left = min(left, min(field(ivec2(x, y), whole).b, field(ivec2(x + 4, y), whole).b));
    o = vec4(0.0, 0.0, 0.0, left);
}
