shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform vec4 u_base_color = vec4(1.0, 0.76, 0.28, 1.0);
// x = fill (0..1), y = time, z = heat (0..1), w = isStream (0/1)
uniform vec4 u_molten = vec4(0.0, 0.0, 1.0, 1.0);

varying vec3 v_obj;

float hash31(vec3 p) {
    p = fract(p * 0.3183099 + vec3(0.1, 0.1, 0.1));
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
    vec3 i = floor(x);
    vec3 f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = hash31(i);
    float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
    float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
    float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
    float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
    float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
    float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
    float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
    float nx00 = mix(n000, n100, f.x);
    float nx10 = mix(n010, n110, f.x);
    float nx01 = mix(n001, n101, f.x);
    float nx11 = mix(n011, n111, f.x);
    return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

void vertex() {
    v_obj = VERTEX;
}

void fragment() {
    vec3 N = normalize(NORMAL);
    if (!FRONT_FACING) { N = -N; }
    vec3 V = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float ndv = max(dot(N, V), 0.05);

    float fill = clamp(u_molten.x, 0.0, 1.0);
    float tm = u_molten.y;
    float heat = clamp(u_molten.z, 0.0, 1.0);
    float isStream = u_molten.w;

    vec3 p = v_obj * 9.0 + vec3(0.0, tm * (isStream > 0.5 ? 4.8 : 1.25), tm * 0.7);
    float sw1 = vnoise(p);
    float sw2 = vnoise(p * 2.25 + vec3(sw1 * 1.35, -tm * 0.9, -sw1 * 1.1));
    float swirl = clamp(sw1 * 0.52 + sw2 * 0.48, 0.0, 1.0);

    float warm = clamp((u_base_color.r - u_base_color.b) * 1.6, 0.0, 1.0);
    vec3 darkMetal = u_base_color.rgb * vec3(0.78, 0.60, 0.36);
    vec3 orangeCore = mix(vec3(0.95, 0.58, 0.34), vec3(0.88, 0.16, 0.004), warm);
    vec3 brightGold = mix(vec3(1.85, 1.55, 1.25), vec3(1.75, 0.62, 0.015), warm);
    vec3 hotWhite = mix(vec3(2.90, 2.75, 2.60), vec3(2.65, 1.48, 0.18), warm);

    vec3 hotCol = mix(orangeCore, brightGold, smoothstep(0.24, 0.68, swirl));
    hotCol = mix(hotCol, hotWhite, smoothstep(0.70, 0.96, swirl));

    if (isStream < 0.5) {
        float frontGlow = exp(-pow((clamp(UV.y, 0.0, 1.0) - fill) / 0.055, 2.0));
        hotCol += hotWhite * frontGlow * 0.48;
    }

    vec3 coolCol = darkMetal * (0.45 + 0.55 * ndv) + orangeCore * (0.22 * swirl);
    vec3 col = mix(coolCol, hotCol, heat);
    col *= (0.80 + 0.20 * (1.0 - ndv));

    ALBEDO = clamp(col, vec3(0.0), vec3(12.0));
}
