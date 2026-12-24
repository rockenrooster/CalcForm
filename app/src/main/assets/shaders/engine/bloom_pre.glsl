// The small copy of everything that is seen, halved again, only what is bright enough to glow.
//@frag
uniform sampler2D uStage;   // a quarter of the screen's size
uniform vec4 uA;            // x threshold, y knee, zw 1 / its size
layout(location = 0) out vec3 o;
vec3 bright(vec2 uv) {
    vec3 s = clamp(texture(uStage, uv).rgb, 0.0, 24.0);
    float m = max(s.r, max(s.g, s.b)), k = clamp(m - uA.x + uA.y, 0.0, 2.0 * uA.y);
    k = k * k / (4.0 * uA.y + 1e-4);
    return s * max(k, m - uA.x) / max(m, 1e-4);
}
void main() {
    // Four looks half a texel off the middle: every texel counts, and one bright point does not flicker as it moves.
    vec2 uv = gl_FragCoord.xy * 2.0 * uA.zw, e = uA.zw * 0.75;
    o = 0.25 * (bright(uv + e) + bright(uv - e) + bright(uv + vec2(e.x, -e.y)) + bright(uv + vec2(-e.x, e.y)));
}
