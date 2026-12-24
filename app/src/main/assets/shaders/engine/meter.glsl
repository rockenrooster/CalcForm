// How bright the picture is: first in 32 x 64 fields, then in 4 x 8, every pixel of the small copy counted. r counts saturated
// red as bright as it is felt to be, g is luminance alone. (lib/final.glsl is put before this.)
//@frag
uniform sampler2D uStage;
uniform sampler2D uBloom;
uniform sampler2D uSrc;
uniform vec4 uPostB;   // w glow
uniform vec4 uA;       // xy target size, z 1 = from the picture, 0 = from the first step
layout(location = 0) out vec4 o;
void main() {
    vec2 cell = floor(gl_FragCoord.xy); vec2 s = vec2(0.0);
    for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++) {
        vec2 uv = (cell + (vec2(x, y) + 0.5) / 8.0) / uA.xy;
        if (uA.z < 0.5) { s += texture(uSrc, uv).rg; continue; }
        vec3 c = tone((texture(uStage, uv).rgb + texture(uBloom, uv).rgb * uPostB.w) * uPostA.x); float l = luma(c);
        s += vec2(l + 0.5 * max(c.r - max(c.g, c.b), 0.0), l);
    }
    o = vec4(s / 64.0, 0.0, 1.0);
}
