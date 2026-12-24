// The world, small and blurred, for keys of frosted glass. uB.x 0: made smaller; 1: blurred along uB.yz (in texels of the source).
//@frag
uniform sampler2D uSrc;
uniform vec4 uA;   // xy source texel, zw 1 / target size
uniform vec4 uB;
layout(location = 0) out vec3 o;
void main() {
    vec2 uv = gl_FragCoord.xy * uA.zw; vec3 s = vec3(0.0);
    if (uB.x < 0.5) { for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) s += min(texture(uSrc, uv + (vec2(x, y) - 1.5) * 0.25 * uA.zw).rgb, vec3(12.0)); o = s / 16.0; return; }
    vec2 e = uA.xy * uB.yz; float w = 0.0;
    for (int i = -4; i <= 4; i++) { float k = exp(-float(i * i) * 0.13); s += texture(uSrc, uv + e * float(i) * 1.5).rgb * k; w += k; }
    o = s / w;
}
