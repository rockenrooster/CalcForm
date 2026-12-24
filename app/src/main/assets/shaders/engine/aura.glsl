// The halos of all figures, drawn a quarter of the size (engine/Renderer.kt, halos), laid under the figures in one go: they are
// soft, and at full size they would cover each other two or three times over. (lib/final.glsl is put before this.)
//@vert
uniform vec4 uA;   // middle, half size, px
VARY vec2 vUv; VARY mediump float vGain;
void main() {
    int cell = gl_VertexID / 6, v = gl_VertexID % 6; vec2 k = vec2(cell % 8, cell / 8) + vec2(v == 1 || v == 3 || v == 4 ? 1.0 : 0.0, v == 2 || v == 3 || v == 5 ? 1.0 : 0.0);
    vec2 P = uA.xy + (k / vec2(8.0, 6.0) * 2.0 - 1.0) * uA.zw; vUv = P / uOut.xy; vGain = limitAt(P); gl_Position = place(P);
}
//@frag
uniform mediump sampler2D uSrc;
VARY vec2 vUv; VARY mediump float vGain;
layout(location = 0) out mediump vec4 o;
void main() { o = shown(texture(uSrc, vUv), vGain); }
