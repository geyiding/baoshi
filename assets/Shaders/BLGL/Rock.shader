shader_type spatial;
render_mode shading_model_pbr, cull_back;

uniform float u_scale = 5.5;
uniform float u_bump = 0.28;
uniform float u_roughness = 0.86;
uniform float u_wet_darken = 0.54;
uniform float u_sparkle = 0.35;

varying vec3 v_obj;

float h31(vec3 p) {
    p = fract(p * 0.3183099 + vec3(0.1, 0.1, 0.1));
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vn3(vec3 x) {
    vec3 i = floor(x);
    vec3 f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    float n000 = h31(i);
    float n100 = h31(i + vec3(1.0, 0.0, 0.0));
    float n010 = h31(i + vec3(0.0, 1.0, 0.0));
    float n110 = h31(i + vec3(1.0, 1.0, 0.0));
    float n001 = h31(i + vec3(0.0, 0.0, 1.0));
    float n101 = h31(i + vec3(1.0, 0.0, 1.0));
    float n011 = h31(i + vec3(0.0, 1.0, 1.0));
    float n111 = h31(i + vec3(1.0, 1.0, 1.0));
    float nx00 = mix(n000, n100, f.x);
    float nx10 = mix(n010, n110, f.x);
    float nx01 = mix(n001, n101, f.x);
    float nx11 = mix(n011, n111, f.x);
    return mix(mix(nx00, nx10, f.y), mix(nx01, nx11, f.y), f.z);
}

float rockH(vec3 p) {
    float v = vn3(p) * 0.5 + vn3(p * 2.13) * 0.25 + vn3(p * 4.7) * 0.14 + vn3(p * 11.3) * 0.08;
    v += 0.1 * smoothstep(0.90, 1.0, vn3(p * vec3(0.7, 3.5, 0.7)));
    return v;
}

void vertex() {
    v_obj = VERTEX;
}

void fragment() {
    vec3 p = v_obj * u_scale;
    float eps = 0.04;
    float h0 = rockH(p);
    float gx = rockH(p + vec3(eps, 0.0, 0.0)) - h0;
    float gy = rockH(p + vec3(0.0, eps, 0.0)) - h0;
    float gz = rockH(p + vec3(0.0, 0.0, eps)) - h0;
    vec3 grad = vec3(gx, gy, gz) * (u_bump / eps);

    float wet = clamp(UV.x, 0.0, 1.0);
    float hMod = 0.74 + 0.52 * h0;

    NORMAL = normalize(NORMAL - grad * (0.28 - wet * 0.10));
    ALBEDO = COLOR.rgb * hMod * mix(1.0, u_wet_darken, wet);
    ROUGHNESS = clamp(u_roughness - wet * 0.54 - (h0 - 0.5) * 0.22, 0.10, 0.98);
    METALLIC = 0.02;
    SPECULAR = mix(0.35, 0.75, wet);
    AO = 1.0;

    vec3 glint = vec3(0.0);
    if (u_sparkle > 0.0) {
        vec3 cellP = floor(v_obj * u_scale * 22.0);
        float sv = h31(cellP);
        if (sv > 0.94) {
            vec3 dir = normalize(vec3(h31(cellP + vec3(3.1)), h31(cellP + vec3(7.7)), h31(cellP + vec3(1.3))) - vec3(0.5));
            float fac = pow(max(0.0, dot(normalize(NORMAL + dir * 0.85), VIEW)), 54.0);
            glint = vec3(1.0, 0.92, 0.78) * fac * (u_sparkle * 0.55);
        }
    }
    EMISSION = glint;
}
