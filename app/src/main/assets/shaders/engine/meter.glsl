// How bright the picture would be without the limit on flashes: first in 32 x 64 fields, every pixel of the small copy counted (four
// at a time), then in 4 x 8. Luminance and saturated red are measured apart: eyes are more easily hurt by flashes of red, and a
// number for both would hide a rise of the one behind a fall of the other. Bright particles lie on top of each other and the screen
// can show no more than white, so half the light is not half the brightness there: it is worked out for four gains of the limit,
// r all of the light, g a half, b a quarter, a an eighth. (lib/final.glsl is put before this.)
//@frag
uniform sampler2D uStage;   // first step: what the screen would add up; second: the luminance of the first step one frame ago
uniform sampler2D uSrc;     // second step: luminance,
uniform sampler2D uBloom;   // red,
uniform sampler2D uScene;   // and red one frame ago
uniform vec4 uA;            // x 1 = first step, 0 = second
layout(location = 0) out vec4 o;
float red(vec3 c) { return max(c.r - c.g - c.b, 0.0); }
void main() {
    vec2 cell = floor(gl_FragCoord.xy); vec4 l = vec4(0.0), r = vec4(0.0);
    if (uA.x > 0.5) {
        for (int i = 0; i < 16; i++) {
            vec3 c = texture(uStage, (cell + (vec2(i & 3, i >> 2) + 0.5) / 4.0) / vec2(32.0, 64.0)).rgb, c1 = min(c, 1.0), c2 = min(c * 0.5, 1.0), c3 = min(c * 0.25, 1.0), c4 = min(c * 0.125, 1.0);
            l += vec4(luma(c1), luma(c2), luma(c3), luma(c4)); r += vec4(red(c1), red(c2), red(c3), red(c4));
        }
        o = l / 16.0; oLight = r / 16.0; return;
    }
    // Columns 0..3: luminance, 4..7: red. The second output says how much of it was really shown one frame ago, after the limit.
    bool second = cell.x > 3.5; if (second) cell.x -= 4.0;
    for (int i = 0; i < 64; i++) {
        vec2 uv = (cell + (vec2(i & 7, i >> 3) + 0.5) / 8.0) / vec2(4.0, 8.0);
        l += second ? texture(uBloom, uv) : texture(uSrc, uv); r.x += lightAt(second ? texture(uScene, uv) : texture(uStage, uv), limitAt(uv * uOut.xy));
    }
    o = l / 64.0; oLight = vec4(r.x / 64.0);
}
