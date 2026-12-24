// CalcForm: from HDR to the screen. Everything the eye sees goes through finish() on its way into the screen's buffer; there is
// no pass over the whole finished picture, which alone would take a third of a small GPU's frame. Every operation here is paid
// for by every pixel of the screen.
uniform vec4 uPostA;      // x exposure, y saturation, z contrast
uniform float uRaw;       // 1 = into the small copy that glow (as it is) and the limit on flashes (as the screen would get it) are made from
uniform sampler2D uLimit; // engine/limit: its last eight rows say what is left of the light in 4 x 8 fields
/** What the limit leaves at a place on the screen. */
mediump float limitAt(vec2 P) { vec2 uv = P / uOut.xy; return textureLod(uLimit, vec2(clamp(uv.x * 4.0, 0.5, 3.5) / 8.0, (9.0 + clamp(uv.y * 8.0, 0.5, 7.5)) / 17.0), 0.0).a; }
/** The light of the shock rings at a place (light: colour, width). HUE: in colours that change on the way. */
vec3 ringColour(vec2 P, vec4 light) {
#ifdef HUE
    vec3 s = vec3(0.0); float U = unitPx(); if (uBoom.x > 1.0) return s;
    for (int i = 0; i < 4; i++) {
        vec4 r = uWave[i]; if (r.z > 0.9) break; float l = length(P - r.xy) / U, x = (l - r.z * 3.4) / light.w;
        // Yellow is four times as bright as blue: evened out, or a yellow front would drown the signs it runs over.
        vec3 h = 0.5 + 0.5 * cos(TAU * (l * 0.55 - r.z * 0.9 + uBoomB.z * 0.37 + vec3(0.0, 0.67, 0.33))); h *= 0.60 / (0.30 + dot(h, vec3(0.2126, 0.7152, 0.0722)));
        s += h * exp(-x * x) * exp(-r.z * 2.2) * (0.4 + 0.8 * r.w);
    }
    return light.rgb * s;
#else
    return light.rgb * ringLight(P, light.w);
#endif
}
/** How bright a field is when g of the light is left, [f] as engine/meter has it: for all of it, a half, a quarter, an eighth. */
float lightAt(vec4 f, float g) { return g > 0.5 ? mix(f.y, f.x, g * 2.0 - 1.0) : g > 0.25 ? mix(f.z, f.y, g * 4.0 - 1.0) : g > 0.125 ? mix(f.w, f.z, g * 8.0 - 1.0) : f.w * g * 8.0; }
#ifdef FRAGMENT
layout(location = 1) out mediump vec4 oLight;   // only when uRaw: what this adds to the light of the screen, before the limit
uniform float uMask;      // 0 = paint; 1 = only what has to be read, white (development); 2 = where particles keep clear of it
/** Particles keep clear of a figure or sign this far away. */
float clearing(float d, float cap) { return 1.0 - smoothstep(0.07, 0.23, d / cap); }
#ifdef ENCODE
uniform float uLinear;    // 1 = into a texture that encodes by itself (the cache of finished keys), though the screen's buffer does not
#endif
mediump vec3 encode(mediump vec3 c) { c = clamp(c, 0.0, 1.0); return mix(c * 12.92, 1.055 * pow(c, vec3(0.41666)) - 0.055, step(vec3(0.0031308), c)); }
/** Linear up to 0.75, then a shoulder on the brightest channel [m]: hues survive, white-hot cores burn out to white. */
mediump vec3 shoulder(mediump vec3 c, mediump float m) { mediump float k = 1.0 - 0.0625 / (m - 0.5); return mix(c * (k / m), vec3(k), clamp(m * 0.13 - 0.17, 0.0, 0.92)); }
/** From light to the colour on the screen; [c] already multiplied by the exposure. FLAT, SATURATION and CONTRAST: only where the
 *  style's //@post asks for them (engine/Look.kt), a question put to every pixel costs as much as the answer. */
mediump vec3 graded(mediump vec3 c, out mediump float m) {
    c = max(c, 0.0); m = max(c.r, max(c.g, c.b));
#ifdef FLAT
    c = min(c, 1.0);
#else
    if (m > 0.75) c = shoulder(c, m);
#endif
#ifdef SATURATION
    c = max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, uPostA.y), 0.0);
#endif
#ifdef CONTRAST
    { mediump vec3 s = sqrt(c); s = mix(s, s * s * (3.0 - 2.0 * s), uPostA.z); c = s * s; }
#endif
    return c;
}
mediump vec3 graded(mediump vec3 c) { mediump float m; return graded(c, m); }
/** The same after the limit on flashes, ready for the screen's buffer, with just enough noise to hide the steps of eight bits. */
mediump vec3 finish(mediump vec3 c, mediump float gain) {
    mediump float m; c = graded(c, m) * gain;
    c += (fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)))) - 0.5) * 0.0085 * sqrt(min(m, 1.0) + 0.0006);
#ifdef ENCODE
    return uLinear > 0.5 ? c : encode(c);
#else
    return c;                                                             // the screen's buffer does the encoding
#endif
}
mediump float exposure() { return uPostA.x * (1.0 - 0.45 * uVeil.x); }
/** The same for something premultiplied that lies over the rest. */
mediump vec4 shown(mediump vec4 c, mediump float gain) {
    if (uRaw > 0.5) { oLight = c.a > 0.004 ? vec4(graded(c.rgb * (uPostA.x / c.a)) * c.a, c.a) : vec4(graded(c.rgb * uPostA.x), c.a); return c; }
    if (c.a > 0.996) return vec4(finish(c.rgb * exposure(), gain), 1.0);
    return c.a > 0.004 ? vec4(finish(c.rgb * (exposure() / c.a), gain) * c.a, c.a) : vec4(graded(c.rgb * exposure()) * gain, c.a);
}
#endif
