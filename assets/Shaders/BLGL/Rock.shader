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
    v += 0.11 * smoothstep(0.90, 1.0, vn3(p * vec3(0.7, 3.5, 0.7)));
    return v;
}

void vertex() {
    v_obj = VERTEX;
}

void fragment() {
    vec3 p = v_obj * u_scale;
    float h0 = rockH(p);
    float H = h0 * (u_bump / max(u_scale, 0.5));

    // 世界空间屏幕导数微凹凸法线（适配任意物体旋转）
    vec3 N = normalize(NORMAL);
    vec3 dpdx = dFdx(VERTEX);
    vec3 dpdy = dFdy(VERTEX);
    vec3 r1 = cross(dpdy, N);
    vec3 r2 = cross(N, dpdx);
    float det = dot(dpdx, r1);
    if (abs(det) > 1e-8) {
        vec3 grad = sign(det) * (dFdx(H) * r1 + dFdy(H) * r2);
        N = normalize(abs(det) * N - grad);
    }

    float wetPatch = clamp(UV.x, 0.0, 1.0) * smoothstep(0.42, 0.72, vn3(p * 0.52));
    float hMod = 0.72 + 0.56 * h0;

    NORMAL = N;
    ALBEDO = COLOR.rgb * hMod * mix(1.0, u_wet_darken, wetPatch);
    ROUGHNESS = clamp(u_roughness - wetPatch * 0.52 - (h0 - 0.5) * 0.24, 0.08, 0.98);
    METALLIC = 0.02;
    SPECULAR = mix(0.35, 0.82, wetPatch);
    AO = 1.0;

    vec3 glint = vec3(0.0);
    if (u_sparkle > 0.0) {
        vec3 gp = v_obj * u_scale * 16.0;
        vec3 cellP = floor(gp);
        float sv = h31(cellP);
        if (sv > 0.962) {
            vec3 off = vec3(h31(cellP + vec3(2.1)), h31(cellP + vec3(5.3)), h31(cellP + vec3(9.7))) * 0.4 - 0.2;
            float dist = length(fract(gp) - 0.5 - off);
            float speck = smoothstep(0.24, 0.04, dist);
            vec3 dir = normalize(vec3(h31(cellP + vec3(3.1)), h31(cellP + vec3(7.7)), h31(cellP + vec3(1.3))) - vec3(0.5));
            float fac = pow(max(0.0, dot(normalize(N + dir * 0.85), VIEW)), 48.0);
            glint = vec3(1.0, 0.92, 0.78) * fac * speck * (u_sparkle * 1.15);
        }
    }
    EMISSION = glint;
}
