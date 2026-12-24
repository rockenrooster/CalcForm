// A style while it loads (and one that fails to): its colours, plain keys and figures. Read by engine/Loader.kt like a style.
//@style name="" base=#101018 accent=#8090ff ink=#ffffff
//@post exposure=1 bloom=0 vignette=0.2 grain=0.01
//@pad shape=round radius=0.42 gap=8 sink=2 label=0.40 shadow=0
//@type set=geo pen=0.15 change=pop leave=pop
//@main
vec3 world(vec2 P) {
    vec2 p = unit(P); float n = texture(uFbm, p * 0.18 + uT.z * 0.008).r, m = texture(uFbm, p * 0.32 - uT.z * 0.012 + n * 0.2).g, r = length((P - uBox.xy) / unitPx() * vec2(0.8, 1.0));
    vec3 dark = uBase.rgb * (0.55 + 0.9 * m) + uAccent.rgb * 0.10 * exp(-r * r * 1.8) * (0.6 + 0.8 * n), day = uBase.rgb * (0.94 + 0.12 * m) + uAccent.rgb * 0.03 * exp(-r * r * 2.0);
    return mix(dark, day, uBase.w);
}
//@keys
vec4 key(Key k) {
    vec3 body = k.kind == 3 ? uAccent.rgb : mix(uBase.rgb, uInk.rgb, k.kind == 0 ? 0.10 : 0.18); body *= 1.0 + 0.35 * k.hot;
    vec3 sign_ = k.kind == 3 ? (luma(uAccent.rgb) > 0.18 ? vec3(0.0) : vec3(1.0)) : uInk.rgb;
    return vec4(mix(body, sign_, fill(k.ink)), 1.0) * fill(k.d);
}
//@digits
vec4 digit(Digit k) { return vec4(uInk.rgb, 1.0) * fill(k.d); }
