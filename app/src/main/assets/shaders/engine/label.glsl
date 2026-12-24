// A line of text drawn by the system, tinted by the style, with a soft halo or shadow behind it. Straight to the screen, in linear light
// or encoded, whichever the screen's buffer takes.
//@vert
uniform vec4 uA;   // px: x, y (bottom left), width, height
out vec2 vUv;
void main() {
    vec2 q = vec2(gl_VertexID & 1, gl_VertexID >> 1);
    vUv = vec2(q.x, 1.0 - q.y);
    gl_Position = vec4((uA.xy + q * uA.zw) / uOut.xy * 2.0 - 1.0, 0.0, 1.0);
}
//@frag
uniform sampler2D uSrc;
uniform vec4 uB;   // colour, alpha
uniform vec4 uC;   // halo colour, strength
in vec2 vUv;
layout(location = 0) out vec4 o;
void main() {
    float a = texture(uSrc, vUv).r * uB.a;
    // Thin letters throw a halo as dense as bold ones: it fills up quickly. It ends before the picture of the words does.
    vec2 px = vec2(textureSize(uSrc, 0)), e = clamp(min(vUv, 1.0 - vUv) * px / (vec2(0.36, 0.20) * px.y), 0.0, 1.0); e *= e * (3.0 - 2.0 * e);
    float h = textureLod(uSrc, vUv, 2.0).r * 0.9 + textureLod(uSrc, vUv, 3.0).r * 1.5 + textureLod(uSrc, vUv, 4.0).r * 1.6 + textureLod(uSrc, vUv, 5.0).r * 0.8;
    h = min((1.0 - exp(-h * 1.9)) * e.x * e.y * uC.a, 1.0) * uB.a * (1.0 - a);
    o = vec4(uB.rgb * a + uC.rgb * h, a + h);
}
