// Development: the finished picture made smaller by eight, as luminance, and in g as saturated red (engine/Flash.kt, FlashMeter).
//@frag
uniform sampler2D uSrc;
uniform vec4 uA;   // xy target size, z 1 = the source is a picture (w 1: encoded, else linear), 0 = luminance
layout(location = 0) out vec4 o;
void main() {
    vec2 cell = floor(gl_FragCoord.xy); vec2 s = vec2(0.0);
    for (int y = 0; y < 8; y++) for (int x = 0; x < 8; x++) {
        vec3 c = texture(uSrc, (cell + (vec2(x, y) + 0.5) / 8.0) / uA.xy).rgb;
        if (uA.z > 0.5) { if (uA.w > 0.5) c = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); c.rg = vec2(luma(c), max(c.r - c.g - c.b, 0.0)); }
        s += c.rg;
    }
    o = vec4(s / 64.0, 0.0, 1.0);
}
