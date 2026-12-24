// Development: counts flashes in each of 4 x 8 fields of the finished picture (engine/Flash.kt, FlashMeter). A flash is a rise by
// more than a tenth of full brightness (relative luminance) after a fall by as much; what counts is how many there have been
// within one second. All of it stays on the GPU: asking for the numbers every frame would halve the frame rate.
//@frag
uniform sampler2D uSrc;                  // engine/shrink: luminance
uniform highp sampler2D uStage;          // this, one frame ago: r last turning point (> 0 bright, < 0 dark), g the most in any second, b brightest picture as a whole
uniform highp sampler2D uScene;          // when the last four rises were, s
uniform vec4 uA;                         // x now, s; y 1 = begin a new report, 2 = begin at all
layout(location = 0) out vec4 o;
layout(location = 1) out vec4 o2;
void main() {
    ivec2 c = ivec2(gl_FragCoord.xy); float L = texelFetch(uSrc, c, 0).r, all = 0.0;
    for (int y = 0; y < 8; y++) for (int x = 0; x < 4; x++) all += texelFetch(uSrc, ivec2(x, y), 0).r;
    vec4 was = texelFetch(uStage, c, 0), at = texelFetch(uScene, c, 0);
    if (uA.y > 1.5) { was = vec4(-max(L, 1e-4), 0.0, 0.0, 0.0); at = vec4(-1e3); }
    float turn = abs(was.r), most = uA.y > 0.5 ? 0.0 : was.g, whole = uA.y > 0.5 ? 0.0 : was.b; bool bright = was.r > 0.0;
    if (bright) { turn = max(turn, L); if (L < turn - 0.1) { bright = false; turn = L; } }
    else { turn = min(turn, L); if (L > turn + 0.1) { bright = true; turn = L; at = vec4(uA.x, at.xyz); } }
    vec4 near = step(uA.x - at, vec4(1.0)) * step(vec4(0.0), uA.x - at);
    // Four in a second is as bad as more: the limit is three.
    most = max(most, dot(near, vec4(1.0)));
    o = vec4(max(turn, 1e-4) * (bright ? 1.0 : -1.0), most, max(whole, all / 32.0), L); o2 = at;
}
