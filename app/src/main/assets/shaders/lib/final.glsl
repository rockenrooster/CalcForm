// CalcForm: from HDR to the screen. Everything the eye sees goes through finish() on its way into the screen's buffer; there is
// no pass over the whole finished picture, which alone would take a third of a small GPU's frame. Every operation here is paid
// for by every pixel of the screen.
uniform vec4 uPostA;      // x exposure, y saturation, z contrast, w grain
uniform float uRaw;       // 1 = into the small copy that glow and the limit on flashes are made from: as it is
uniform sampler2D uLimit; // what the limit on flashes leaves of the light, 4 x 8 fields (and a row of its own)
/** What the limit leaves at a place on the screen. */
mediump float limitAt(vec2 P) { vec2 uv = P / uOut.xy; return textureLod(uLimit, vec2(uv.x, clamp(uv.y * 8.0, 0.5, 7.5) / 9.0), 0.0).a; }
#ifdef FRAGMENT
mediump vec3 encode(mediump vec3 c) { c = clamp(c, 0.0, 1.0); return mix(c * 12.92, 1.055 * pow(c, vec3(0.41666)) - 0.055, step(vec3(0.0031308), c)); }
/** Linear up to 0.75, then a shoulder on the brightest channel: hues survive, white-hot cores burn out to white. */
mediump vec3 tone(mediump vec3 c) {
    mediump float m = max(max(c.r, c.g), max(c.b, 1e-3));
    mediump float k = m < 0.75 ? m : 1.0 - 0.0625 / (m - 0.5);
    return mix(c * (k / m), vec3(k), clamp(m * 0.13 - 0.17, 0.0, 0.92));
}
/** [c] already multiplied by the exposure. */
mediump vec3 finish(mediump vec3 c, mediump float gain) {
    c = tone(max(c, 0.0)) * gain;
    if (uPostA.y != 1.0) c = max(mix(vec3(dot(c, vec3(0.2126, 0.7152, 0.0722))), c, uPostA.y), 0.0);
    if (uPostA.z != 0.0) { mediump vec3 s = sqrt(c); s = mix(s, s * s * (3.0 - 2.0 * s), uPostA.z); c = s * s; }
    // Grain that moves, and enough of it everywhere to hide the steps of eight bits: as large as the eye sees it.
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715)) + uT.x * 7.0)) - 0.5;
    c += n * (uPostA.w * 2.0 + 0.0085) * sqrt(max(c.g, max(c.r, c.b)) + 0.0006);
#ifdef ENCODE
    return encode(c);
#else
    return c;                                                             // the screen's buffer does the encoding
#endif
}
mediump float exposure() { return uPostA.x * (1.0 - 0.45 * uVeil.x); }
/** The same for something premultiplied that lies over the rest. */
mediump vec4 shown(mediump vec4 c, mediump float gain) {
    if (uRaw > 0.5) return c;
    if (c.a > 0.996) return vec4(finish(c.rgb * exposure(), gain), 1.0);
    return c.a > 0.004 ? vec4(finish(c.rgb * (exposure() / c.a), gain) * c.a, c.a) : vec4(tone(max(c.rgb, 0.0) * exposure()) * gain, c.a);
}
#endif
