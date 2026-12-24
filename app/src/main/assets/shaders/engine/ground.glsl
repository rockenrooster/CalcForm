// The world and all glow, at the screen's own size: what keys and figures stand on. (lib/final.glsl is put before this.) A net
// of quads: what changes slowly over the screen (vignette, the limit on flashes, how shock rings bend the picture) is worked
// out at its knots, and the pixels between them have next to nothing to do.
//@vert
uniform vec2 uNet;    // columns, rows
uniform vec4 uPostB;  // x vignette, y softness behind a sheet, z bend of the shock rings (0 = none under way), w glow
uniform vec4 uWaveLight; // colour of the light that runs with the shock rings, w its width (of the screen's shorter side)
VARY vec2 vUv; VARY mediump vec2 vLight; VARY mediump vec3 vWave;
void main() {
    int cell = gl_VertexID / 6, v = gl_VertexID % 6, cols = int(uNet.x);
    vec2 k = vec2(cell % cols, cell / cols) + vec2(v == 1 || v == 3 || v == 4 ? 1.0 : 0.0, v == 2 || v == 3 || v == 5 ? 1.0 : 0.0), uv = k / uNet, P = uv * uOut.xy, Q = P;
    if (uPostB.z > 0.0) {
        float U = unitPx();
        for (int i = 0; i < 4; i++) {
            vec4 r = uWave[i]; if (r.z > 0.7) break;
            vec2 d = P - r.xy; float l = length(d) + 1.0, x = (l / U - r.z * 3.4 - 0.06) / 0.16;
            Q -= d / l * x * exp(-x * x) * exp(-r.z * 4.5) * r.w * uPostB.z * U;
        }
    }
    vUv = (Q - uShake) / uOut.xy; vWave = uWaveLight.rgb * ringLight(P, uWaveLight.w);
    vec2 q = uv - 0.5; q.x *= mix(1.0, uOut.x / uOut.y, 0.6);
    vLight = vec2((1.0 - uPostB.x * smoothstep(0.03, 0.66, dot(q, q) * 1.25)) * uPostA.x * (1.0 - 0.45 * uVeil.x), limitAt(P));
    gl_Position = vec4(uv * 2.0 - 1.0, 0.0, 1.0);
}
//@frag
uniform mediump sampler2D uScene;
uniform mediump sampler2D uBloom;
uniform vec4 uPostB;
uniform vec4 uPostC;  // x glow alone (for the softness)
VARY vec2 vUv; VARY mediump vec2 vLight; VARY mediump vec3 vWave;
layout(location = 0) out mediump vec4 o;
void main() {
    mediump vec3 c = texture(uScene, vUv).rgb;
    if (uRaw > 0.5) { vec2 e = uPx * 0.25 / uOut.xy; o = vec4(0.25 * (texture(uScene, vUv + e).rgb + texture(uScene, vUv - e).rgb + texture(uScene, vUv + vec2(e.x, -e.y)).rgb + texture(uScene, vUv + vec2(-e.x, e.y)).rgb) + vWave, 1.0);
        oLight = vec4(graded((o.rgb + texture(uBloom, vUv).rgb * uPostB.w) * vLight.x), 1.0); return; }      // with the glow of the frame before
    mediump vec3 glow = texture(uBloom, vUv).rgb;
    if (uPostB.y > 0.0) c = mix(c, glow * uPostC.x + c * 0.25, uPostB.y);
    o = vec4(finish((c + vWave + glow * uPostB.w) * vLight.x, vLight.y), 1.0);
}
