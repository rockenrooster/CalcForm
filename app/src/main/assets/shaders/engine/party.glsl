// The celebration of a new name of size (million, billion ...) for styles that have none of their own (a sprite with when=party):
// paper in the style's colours, thrown in from both sides. Read by engine/Loader.kt like a part of the style.
//@sprites party count=180 layer=stage when=party life=2.7
VARY vec2 vP; flat VARY vec4 vC; flat VARY vec2 vK;
//@vert
void main() {
    float n = float(gl_InstanceID), side = (gl_InstanceID & 1) == 0 ? -1.0 : 1.0, U = unitPx(); vec4 h = hash4(n + uParty.z * 913.0), g = hash4(n + 0.41 + uParty.z * 377.0);
    float t = uParty.x - 0.16 * h.w; if (t < 0.0 || uParty.x > 2.7) { gl_Position = GONE; return; }
    vec2 from = vec2(uPanel.x + side * (uPanel.z + 0.05 * U), uPanel.y - 0.55 * uPanel.w);
    vec2 P = from + thrown(vec2(-side * (0.4 + 2.6 * h.x), 1.5 + 3.4 * h.y) * U, 1.9, 2.5 * U, t) + vec2(sin(t * (3.0 + 4.0 * h.z) + h.w * 6.28) * 0.05 * U, 0.0);
    // Paper turns as it falls: seen from the side it is thin, and its back is darker.
    float turn = cos(t * (6.0 + 9.0 * g.x) + g.y * 6.28), size = mix(4.0, 8.5, g.z) * uOut.z, k = floor(g.w * 3.0);
    vec3 c = k < 0.5 ? uAccent.rgb * 1.3 : k < 1.5 ? uAccent.gbr * 1.2 + 0.08 : mix(uAccent.brg, vec3(1.1), 0.55);
    vC = vec4(c * (turn > 0.0 ? 1.0 : 0.62), 1.0 - smoothstep(2.2, 2.7, uParty.x)); vK = vec2(step(0.8, h.z), size);
    vP = corner(); gl_Position = place(P + rot(g.y * 6.28 + t * (g.x - 0.5) * 7.0) * (vP * vec2(size * max(abs(turn), 0.12), size * mix(1.0, 1.7, g.x))));
}
//@frag
vec4 sprite() { float d = vK.x > 0.5 ? length(vP) - 0.95 : max(abs(vP.x), abs(vP.y)) - 0.95; return vec4(vC.rgb, 1.0) * vC.a * fill(d * vK.y); }
