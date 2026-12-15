shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform sampler2D env_atlas : filter_linear, repeat_enable;

// sRGB base metal color (converted to linear F0 in fragment)
uniform vec4 u_metal_color = vec4(1.0, 0.77, 0.36, 1.0);
// x = roughness, y = envI, z = lightScale, w = cabinetMode (0..1)
uniform vec4 u_params = vec4(0.12, 1.35, 1.0, 0.0);
uniform vec4 u_key_dir = vec4(-0.42, 0.78, -0.46, 1.5);
uniform vec4 u_rim_dir = vec4(0.58, 0.34, 0.74, 0.85);
// x = logMin, y = logSpan
uniform vec2 u_env_log = vec2(-14.0, 24.0);
// x = heatGlow (0..1 红热自发光), y = hammerRelief (0..1 古法锤纹微法线), z = polishFlash (0..1 抛光完成扫光), w = flashPhase
uniform vec4 u_forge = vec4(0.0, 0.0, 0.0, 0.0);

vec3 sample_env_strip(vec3 w, float strip_idx) {
    float az = (abs(w.x) + abs(w.z) > 1e-6) ? atan(w.x, w.z) : 0.0;
    float u = fract(az * 0.15915494 + 0.5);
    float v_local = clamp(acos(clamp(w.y, -1.0, 1.0)) * 0.31830989, 0.00390625, 0.99609375);
    float v = (strip_idx + v_local) * 0.125;
    vec3 enc = textureLod(env_atlas, vec2(u, v), 0.0).rgb;
    return exp2(enc * u_env_log.y + u_env_log.x);
}

// Roughness stops matching devtools/bake_env.mjs: 0.01, 0.06, 0.13, 0.22, 0.35, 0.52, 0.72, 1.0
vec3 sample_env_rough(vec3 w, float rough) {
    float lo_idx = 0.0;
    float hi_idx = 0.0;
    float t = 0.0;
    if (rough <= 0.01) {
        lo_idx = 0.0; hi_idx = 0.0; t = 0.0;
    } else if (rough < 0.06) {
        lo_idx = 0.0; hi_idx = 1.0; t = (rough - 0.01) / 0.05;
    } else if (rough < 0.13) {
        lo_idx = 1.0; hi_idx = 2.0; t = (rough - 0.06) / 0.07;
    } else if (rough < 0.22) {
        lo_idx = 2.0; hi_idx = 3.0; t = (rough - 0.13) / 0.09;
    } else if (rough < 0.35) {
        lo_idx = 3.0; hi_idx = 4.0; t = (rough - 0.22) / 0.13;
    } else if (rough < 0.52) {
        lo_idx = 4.0; hi_idx = 5.0; t = (rough - 0.35) / 0.17;
    } else if (rough < 0.72) {
        lo_idx = 5.0; hi_idx = 6.0; t = (rough - 0.52) / 0.20;
    } else if (rough < 1.00) {
        lo_idx = 6.0; hi_idx = 7.0; t = (rough - 0.72) / 0.28;
    } else {
        lo_idx = 7.0; hi_idx = 7.0; t = 0.0;
    }
    vec3 a = sample_env_strip(w, lo_idx);
    if (t < 0.01) { return a; }
    vec3 b = sample_env_strip(w, hi_idx);
    return mix(a, b, t);
}

vec2 dfg(float rough, float ndv) {
    float rx = 1.0 - rough;
    float a004 = min(rx * rx, exp2(-9.28 * ndv)) * rx + (0.0425 - 0.0275 * rough);
    return vec2(-1.04 * a004 + (1.04 - 0.572 * rough), 1.04 * a004 + (0.022 * rough - 0.04));
}

vec3 ggx_conductor(float alpha, float ndl, float ndv, float ndh, float vdh, vec3 f0) {
    if (ndl <= 0.0) { return vec3(0.0); }
    float a2 = alpha * alpha;
    float dd = ndh * ndh * (a2 - 1.0) + 1.0;
    float D = a2 / (3.14159265 * dd * dd);
    float gv = ndl * sqrt(a2 + (1.0 - a2) * ndv * ndv);
    float gl = ndv * sqrt(a2 + (1.0 - a2) * ndl * ndl);
    float V = 0.5 / max(gv + gl, 1e-6);
    float f = 1.0 - vdh;
    float f2 = f * f;
    vec3 F = f0 + (vec3(1.0) - f0) * (f2 * f2 * f);
    return F * (V * D * ndl);
}

void fragment() {
    vec3 f0 = pow(clamp(u_metal_color.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
    float rough = clamp(u_params.x, 0.04, 0.96);
    float envI = u_params.y;
    float lightScale = u_params.z;
    float cab = clamp(u_params.w, 0.0, 1.0);

    vec3 N = normalize(NORMAL);
    if (!FRONT_FACING) { N = -N; }
    if (u_forge.y > 0.005) {
        vec3 fp = VERTEX * 18.0;
        vec3 bump = vec3(
            sin(fp.x * 1.3 + cos(fp.y * 1.7)) + 0.5 * cos(fp.z * 2.3),
            cos(fp.y * 1.4 + sin(fp.z * 1.9)) + 0.5 * sin(fp.x * 2.1),
            sin(fp.z * 1.5 + cos(fp.x * 1.6)) + 0.5 * cos(fp.y * 2.4)
        );
        N = normalize(N + bump * clamp(u_forge.y, 0.0, 1.0) * 0.14);
    }
    vec3 V = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float ndv = max(dot(N, V), 0.001);
    vec3 R = reflect(-V, N);

    float r2 = rough * rough;
    float r4 = r2 * r2;
    vec3 envDir = normalize(mix(R, N, r4));
    vec3 erSharp = sample_env_rough(envDir, rough) * envI;
    vec3 erBroad = sample_env_rough(envDir, clamp(rough + 0.22, 0.24, 0.72)) * envI;
    vec3 er = erSharp * 0.85 + erBroad * 0.48;
    vec3 ir = sample_env_strip(N, 7.0) * envI;

    // Conductor multiple-scattering energy conservation (Fdez-Aguera)
    vec2 ab = dfg(rough, ndv);
    vec3 fss = f0 * ab.x + vec3(ab.y);
    float ess = ab.x + ab.y;
    float ems = 1.0 - ess;
    vec3 favg = f0 + (vec3(1.0) - f0) * (1.0 / 21.0);
    vec3 fms = fss * favg / max(vec3(0.001), vec3(1.0) - ems * favg) * ems;
    vec3 col = er * fss + ir * fms;

    float alpha = max(r2, 0.0028);
    float broadAlpha = max(pow(max(rough * 2.2, 0.26), 2.0), 0.04);

    // Warm key light
    vec3 kDir = normalize(u_key_dir.xyz);
    float ndlK = max(dot(N, kDir), 0.0);
    if (ndlK > 0.0) {
        vec3 Hk = normalize(kDir + V);
        float ndhK = max(dot(N, Hk), 0.0);
        float vdhK = max(dot(V, Hk), 0.0);
        col += ggx_conductor(alpha, ndlK, ndv, ndhK, vdhK, f0) * vec3(1.0, 0.94, 0.84) * (u_key_dir.w * 1.75);
    }

    // Front-upper studio softbox fill so rounded shanks stay luminous from camera angle
    vec3 fDir = normalize(vec3(0.14, 0.42, -0.90));
    float ndlF = max(dot(N, fDir), 0.0);
    if (ndlF > 0.0) {
        vec3 Hf = normalize(fDir + V);
        float ndhF = max(dot(N, Hf), 0.0);
        float vdhF = max(dot(V, Hf), 0.0);
        col += ggx_conductor(broadAlpha, ndlF, ndv, ndhF, vdhF, f0) * vec3(1.0, 0.95, 0.88) * 1.35;
    }

    // Cool rim light
    vec3 rDir = normalize(u_rim_dir.xyz);
    float ndlR = max(dot(N, rDir), 0.0);
    if (ndlR > 0.0) {
        vec3 Hr = normalize(rDir + V);
        float ndhR = max(dot(N, Hr), 0.0);
        float vdhR = max(dot(V, Hr), 0.0);
        col += ggx_conductor(alpha, ndlR, ndv, ndhR, vdhR, f0) * vec3(0.76, 0.84, 1.0) * (u_rim_dir.w * 1.35);
    }

    // Cabinet warm overhead spot + velvet/mahogany warm under-bounce
    if (cab > 0.005) {
        vec3 spotDir = normalize(vec3(0.0, 0.90, -0.43));
        float ndlS = max(dot(N, spotDir), 0.0);
        if (ndlS > 0.0) {
            vec3 Hs = normalize(spotDir + V);
            float ndhS = max(dot(N, Hs), 0.0);
            float vdhS = max(dot(V, Hs), 0.0);
            col += ggx_conductor(alpha, ndlS, ndv, ndhS, vdhS, f0) * vec3(1.0, 0.86, 0.64) * (3.8 * cab);
        }
        col += max(-N.y, 0.0) * f0 * vec3(0.42, 0.24, 0.14) * cab;
    }

    // Warm grazing Fresnel gleam crossing BloomUE threshold for realistic metallic sheen
    float fres = pow(1.0 - ndv, 3.6);
    col += f0 * (er + vec3(0.35, 0.28, 0.16)) * fres * 0.42;

    col *= mix(lightScale, lightScale * 0.65, clamp(u_forge.x, 0.0, 1.0));
    if (u_forge.x > 0.005) {
        float heat = clamp(u_forge.x, 0.0, 1.2);
        vec3 hc = mix(vec3(0.45, 0.04, 0.01), vec3(1.55, 0.38, 0.03), clamp(heat, 0.0, 1.0));
        float rim = 0.36 + 0.64 * (1.0 - ndv);
        col += hc * heat * rim;
    }
    if (u_forge.z > 0.005) {
        float coord = VERTEX.x + VERTEX.y * 0.6;
        float distBand = abs(coord - u_forge.w);
        float band = exp(-distBand * distBand * 18.0);
        col += vec3(3.2, 2.75, 1.85) * band * clamp(u_forge.z, 0.0, 1.5);
        col += f0 * vec3(1.4, 1.2, 0.85) * fres * clamp(u_forge.z, 0.0, 1.0);
    }
    ALBEDO = clamp(col, vec3(0.0), vec3(14.0));
}
