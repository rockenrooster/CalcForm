// The keys' shadows on the world: soft, so they are painted with it at its own scale. (lib/shape and SHAPE are put before this.)
//@vert
uniform vec4 uA;   // x strength, y blur px, z how far it falls px, w sinks so far when pressed, px
uniform vec4 uB;   // x corner radius 0..1 of the half height, y hop of the = shock
VARY vec2 vP; flat VARY vec4 vA; flat VARY vec2 vB;
void main() {
    int i = gl_InstanceID; vec4 box = uKeyBox[i]; vec2 m = box.zw + uA.y * 1.3; vP = corner() * m;
    float down = sat(uKey[i].x);
    vA = vec4(box.zw, min(box.z, box.w) * uB.x, 0.0); vB = vec2(uA.x * (1.0 - 0.35 * down), hash1(float(i) * 7.31 + 3.0));
    gl_Position = box.z < 1.0 ? GONE : place(box.xy + shove(box.xy) * uB.y + vP - vec2(uA.z * 0.35, uA.z * (1.0 - 0.6 * down) + uA.w * down));
}
//@frag
uniform vec4 uA;
VARY vec2 vP; flat VARY vec4 vA; flat VARY vec2 vB;
layout(location = 0) out vec4 o;
void main() { float d = keyShape(vP, vA.xy, vA.z, vB.y), a = 1.0 - smoothstep(-uA.y * 0.5, uA.y, d); o = vec4(0.0, 0.0, 0.0, a * a * vB.x); }
