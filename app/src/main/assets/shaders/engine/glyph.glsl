// Bakes one sign into its atlas cell: every pen segment as a quad, nearest wins by depth.
uniform float uPad;
uniform vec2 uCell;
//@vert
layout(location = 0) in vec4 aSeg;
layout(location = 1) in vec4 aR;
layout(location = 2) in vec4 aS;
layout(location = 3) in vec4 aE;
layout(location = 4) in vec4 aF;
out vec2 vP;
flat out vec4 vSeg; flat out vec4 vR; flat out vec4 vS; flat out vec4 vE; flat out vec4 vF;
void main() {
    vSeg = aSeg; vR = aR; vS = aS; vE = aE; vF = aF;
    vec2 d = aSeg.zw - aSeg.xy;
    float l = max(length(d), 1e-5), R = max(aR.x, aR.y) * 1.45 + uPad;
    vec2 t = d / l, n = vec2(-t.y, t.x), q = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2.0 - 1.0;
    vP = 0.5 * (aSeg.xy + aSeg.zw) + t * q.x * (0.5 * l + R) + n * q.y * R;
    gl_Position = vec4((vP + uPad) / uCell * 2.0 - 1.0, 0.0, 1.0);
}
//@frag
in vec2 vP;
flat in vec4 vSeg; flat in vec4 vR; flat in vec4 vS; flat in vec4 vE; flat in vec4 vF;
layout(location = 0) out vec4 o;
void main() {
    vec2 pa = vP - vSeg.xy, ba = vSeg.zw - vSeg.xy;
    float h = sat(dot(pa, ba) / max(dot(ba, ba), 1e-10));
    float len = length(pa - ba * h), u = mix(vR.z, vR.w, h);
    float r = max(mix(vR.x, vR.y, h), 1e-4), d = len - r;
    if (vF.y > 1.5 && vF.z > 1.5) {
        // A square-ended bar: a true box, so that pixels and bricks keep their corners at any distance.
        vec2 t = normalize(ba + vec2(1e-9, 0.0)), m = vP - 0.5 * (vSeg.xy + vSeg.zw); d = sdBox(vec2(dot(m, t), dot(m, vec2(-t.y, t.x))), vec2(0.5 * length(ba), r));
    } else {
        if (vF.y > 0.5) d = max(d, -dot(vP - vS.xy, vS.zw) - (vF.y > 1.5 ? vR.x : 0.0));
        if (vF.z > 0.5) d = max(d, dot(vP - vE.xy, vE.zw) - (vF.z > 1.5 ? vR.y : 0.0));
    }
    float v = clamp(sign(ba.x * pa.y - ba.y * pa.x) * len / r, -4.0, 4.0);
    if (d > uPad) discard;
    gl_FragDepth = sat(d + 0.5);
    o = vec4(d, min(u, 0.998), v, vF.x);
}
