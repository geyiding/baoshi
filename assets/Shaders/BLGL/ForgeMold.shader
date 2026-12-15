shader_type spatial;
render_mode shading_model_pbr, cull_back;

uniform float u_scale = 7.5;
uniform float u_bump = 0.24;
uniform float u_roughness = 0.78;
uniform float u_metallic = 0.10;
uniform float u_sparkle = 0.42;
// x = fillProgress (0..1), y = glowIntensity (0..1.5)
uniform vec4 u_heat = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 u_glow_color = vec4(1.0, 0.42, 0.06, 1.0);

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
    v += 0.014 * sin(p.x * 16.0 + vn3(p * 2.0) * 2.8);
    return v;
}

void vertex() {
    v_obj = VERTEX;
}

void fragment() {
    vec3 p = v_obj * u_scale;
    float h0 = rockH(p);
    float H = h0 * (u_bump / max(u_scale, 0.5));

    // 物体空间屏幕导数微凹凸法线（对齐 Rock.shader 质感）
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

    float cavMask = clamp(UV.x, 0.0, 1.0);
    float flowPos = clamp(UV.y, 0.0, 1.0);
    float hMod = 0.76 + 0.48 * h0;

    NORMAL = N;
    ALBEDO = COLOR.rgb * hMod;
    ROUGHNESS = clamp(u_roughness - (h0 - 0.5) * 0.22 - (1.0 - cavMask) * 0.08, 0.28, 0.96);
    METALLIC = u_metallic;
    SPECULAR = mix(0.42, 0.65, 1.0 - cavMask);
    AO = mix(1.0, 0.68, cavMask * 0.5);

    vec3 emis = vec3(0.0);
    if (u_sparkle > 0.0) {
        vec3 gp = v_obj * u_scale * 16.0;
        vec3 cellP = floor(gp);
        float sv = h31(cellP);
        if (sv > 0.962) {
            vec3 off = vec3(h31(cellP + vec3(2.1)), h31(cellP + vec3(5.3)), h31(cellP + vec3(9.7))) * 0.4 - 0.2;
            float dist = length(fract(gp) - 0.5 - off);
            float speck = smoothstep(0.24, 0.04, dist);
            vec3 dir = normalize(vec3(h31(cellP + vec3(3.1)), h31(cellP + vec3(7.7)), h31(cellP + vec3(1.3))) - vec3(0.5));
            float fac = pow(max(0.0, dot(normalize(N + dir * 0.85), VIEW)), 44.0);
            emis += vec3(0.92, 0.90, 0.86) * fac * speck * (u_sparkle * 1.1);
        }
    }

    if (u_heat.y > 0.005 && cavMask > 0.01) {
        float reached = smoothstep(flowPos - 0.14, flowPos + 0.06, u_heat.x);
        emis += u_glow_color.rgb * (cavMask * reached * u_heat.y * 1.45);
    }

    EMISSION = emis;
}
