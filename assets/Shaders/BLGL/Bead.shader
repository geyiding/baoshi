shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform sampler2D env_atlas : filter_linear, repeat_enable;

// rgb = sRGB base color, w = mode (0=jade, 1=faceted gem/crystal, 2=pearl, 3=organic)
uniform vec4 u_base_color = vec4(0.14, 0.72, 0.38, 0.0);
// rgb = sRGB deep body color, w = translucency (0..1)
uniform vec4 u_deep_color = vec4(0.03, 0.36, 0.14, 0.72);
// x = roughness, y = F0, z = clearcoat (0..1), w = envI
uniform vec4 u_spec_params = vec4(0.04, 0.075, 0.92, 1.85);
// x = lightScale, y = cabinetMode, z = facetFire (0..1), w = seed
uniform vec4 u_light_params = vec4(1.0, 0.0, 0.35, 7.0);

uniform vec4 u_key_dir = vec4(-0.42, 0.78, -0.46, 1.85);
uniform vec4 u_rim_dir = vec4(0.58, 0.34, 0.74, 1.05);
uniform vec2 u_env_log = vec2(-14.0, 24.0);

varying vec3 v_obj;

void vertex() {
    v_obj = VERTEX;
}

float h31(vec3 p) {
    p = fract(p * 0.3183099 + vec3(0.13, 0.17, 0.23));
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

vec3 sample_env_strip(vec3 w, float strip_idx) {
    float az = (abs(w.x) + abs(w.z) > 1e-6) ? atan(w.x, w.z) : 0.0;
    float u = fract(az * 0.15915494 + 0.5);
    float v_local = clamp(acos(clamp(w.y, -1.0, 1.0)) * 0.31830989, 0.00390625, 0.99609375);
    float v = (strip_idx + v_local) * 0.125;
    vec3 enc = textureLod(env_atlas, vec2(u, v), 0.0).rgb;
    return exp2(enc * u_env_log.y + u_env_log.x);
}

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

float ggx_spec(float alpha, float ndl, float ndv, float ndh) {
    if (ndl <= 0.0 || ndv <= 0.0) { return 0.0; }
    float a2 = max(alpha * alpha, 0.0002);
    float dd = max(ndh * ndh * (a2 - 1.0) + 1.0, 0.0002);
    float D = a2 / (3.14159265 * dd * dd);
    float gv = ndl * sqrt(a2 + (1.0 - a2) * ndv * ndv);
    float gl = ndv * sqrt(a2 + (1.0 - a2) * ndl * ndl);
    float V = 0.5 / max(gv + gl, 1e-4);
    return min(V * D * ndl, 22.0);
}

float eval_spec_lights(vec3 N, vec3 V, float ndv, float alpha, float coatAlpha, float clearcoat) {
    float acc = 0.0;
    // 1. 暖色主灯（左上方）
    vec3 kDir = normalize(u_key_dir.xyz);
    float ndlK = max(dot(N, kDir), 0.0);
    if (ndlK > 0.0) {
        vec3 Hk = normalize(kDir + V);
        float ndhK = max(dot(N, Hk), 0.0);
        acc += ggx_spec(alpha, ndlK, ndv, ndhK) * (u_key_dir.w * 1.45);
        if (clearcoat > 0.01) {
            acc += ggx_spec(coatAlpha, ndlK, ndv, ndhK) * clearcoat * (u_key_dir.w * 0.95);
        }
    }
    // 2. 前上方柔光箱补光（确保相机正面角度总有饱满亮眼高光）
    vec3 fDir = normalize(vec3(0.22, 0.48, -0.85));
    float ndlF = max(dot(N, fDir), 0.0);
    if (ndlF > 0.0) {
        vec3 Hf = normalize(fDir + V);
        float ndhF = max(dot(N, Hf), 0.0);
        acc += ggx_spec(max(alpha, 0.016), ndlF, ndv, ndhF) * 1.65;
        if (clearcoat > 0.01) {
            acc += ggx_spec(coatAlpha, ndlF, ndv, ndhF) * clearcoat * 1.25;
        }
    }
    // 3. 冷色边缘轮廓光
    vec3 rDir = normalize(u_rim_dir.xyz);
    float ndlR = max(dot(N, rDir), 0.0);
    if (ndlR > 0.0) {
        vec3 Hr = normalize(rDir + V);
        float ndhR = max(dot(N, Hr), 0.0);
        acc += ggx_spec(alpha, ndlR, ndv, ndhR) * (u_rim_dir.w * 1.05);
    }
    return acc;
}

void fragment() {
    vec3 baseLin = pow(clamp(u_base_color.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
    vec3 deepLin = pow(clamp(u_deep_color.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
    float mode = u_base_color.w;
    float trans = clamp(u_deep_color.w, 0.0, 1.0);
    float rough = clamp(u_spec_params.x, 0.02, 0.85);
    float F0 = clamp(u_spec_params.y, 0.02, 0.25);
    float clearcoat = clamp(u_spec_params.z, 0.0, 1.0);
    float envI = u_spec_params.w;
    float lightScale = u_light_params.x;
    float cab = clamp(u_light_params.y, 0.0, 1.0);
    float facetFire = clamp(u_light_params.z, 0.0, 1.0);
    float seed = u_light_params.w;

    vec3 N = normalize(NORMAL);
    if (!FRONT_FACING) { N = -N; }
    vec3 V = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float ndv = max(dot(N, V), 0.001);
    vec3 R = reflect(-V, N);

    float fres = pow(1.0 - ndv, 4.2);
    float F = F0 + (1.0 - F0) * fres;
    float coatF = 0.055 + 0.945 * pow(1.0 - ndv, 5.0);

    vec3 ir = sample_env_strip(N, 7.0) * envI;
    vec3 envR = sample_env_rough(R, rough) * envI;
    vec3 envCoat = sample_env_rough(R, 0.022) * envI;

    float alpha = max(rough * rough, 0.008);
    float coatAlpha = 0.028;
    float specSum = eval_spec_lights(N, V, ndv, alpha, coatAlpha, clearcoat);

    vec3 kDir = normalize(u_key_dir.xyz);
    vec3 fDir = normalize(vec3(0.22, 0.48, -0.85));
    float wrapK = clamp((dot(N, kDir) + 0.35) / 1.35, 0.0, 1.0);
    float wrapF = clamp((dot(N, fDir) + 0.30) / 1.30, 0.0, 1.0);
    vec3 studioDiff = ir * 0.85 + vec3(1.0, 0.95, 0.88) * (wrapK * 0.72 + wrapF * 0.48);

    vec3 bodyCol = vec3(0.0);
    vec3 reflCol = envR * F + envCoat * (clearcoat * coatF * 0.52);

    if (mode < 0.5) {
        // 0: 翡翠/软玉（冰润果冻起胶感 + 3D飘花纹理 + 透光起莹）
        vec3 mp = v_obj * 3.8 + vec3(seed * 0.31, seed * 0.57, seed * 0.73);
        float cloud = vn3(mp) * 0.62 + vn3(mp * 2.4 + vec3(4.1)) * 0.38;
        float vein = smoothstep(0.42, 0.76, cloud);
        vec3 jadeAlb = mix(baseLin, deepLin, vein * 0.65);

        vec3 T = refract(-V, N, 1.0 / 1.66);
        if (dot(T, T) < 1e-4) { T = -V; }
        vec3 sssEnv = sample_env_rough(T, 0.34) * envI + sample_env_strip(-N, 6.0) * (envI * 0.42);
        float rimTrans = 0.25 + 0.75 * pow(1.0 - ndv, 1.35);
        float backGlow = max(0.0, dot(V, -kDir)) * 0.45 + 0.55;
        vec3 sss = sssEnv * mix(deepLin, baseLin * 1.45, rimTrans) * (trans * 1.38 * backGlow);
        vec3 diffuse = jadeAlb * studioDiff * mix(0.95, 0.42, trans * 0.75);
        bodyCol = diffuse + sss;
        reflCol += vec3(1.0, 0.98, 0.94) * (specSum * (0.28 + 0.55 * clearcoat));
    } else if (mode < 1.5) {
        // 1: 刻面宝石/白水晶（内部二次折射折返火彩 + 棱角闪烁高光）
        vec3 T1 = refract(-V, N, 1.0 / 1.77);
        if (dot(T1, T1) < 1e-4) { T1 = -V; }
        vec3 pavN = normalize(-N + vec3(0.24, -0.36, 0.16));
        vec3 T2 = reflect(T1, pavN);
        vec3 bounceA = sample_env_rough(T2, 0.04) * envI;
        vec3 bounceB = sample_env_rough(T1, 0.12) * envI;
        vec3 beer = mix(deepLin * 0.85, baseLin * 1.25, 0.52 + 0.48 * fres);
        vec3 internalLight = (bounceA * 1.15 + bounceB * 0.55 + studioDiff * 0.28) * beer * (0.72 + 0.48 * trans);

        // 微弱色散火彩（钻石/翠榴石/白水晶显著，红蓝宝适中）
        vec3 fireDir = normalize(T2 + vec3(0.18, 0.12, -0.15));
        float firePulse = pow(max(0.0, dot(fireDir, kDir)), 4.0) + pow(max(0.0, dot(T2, normalize(vec3(0.0, 1.0, 0.0)))), 6.0);
        vec3 dispCol = vec3(1.15, 0.96, 1.25) * envR + vec3(0.45, 0.75, 1.25) * firePulse;
        bodyCol = internalLight + dispCol * (facetFire * 0.45 * (0.3 + 0.7 * F));
        reflCol = envR * (F * 1.25) + envCoat * (coatF * 0.75) + vec3(1.0, 0.98, 0.95) * (specSum * 0.85);
    } else if (mode < 2.5) {
        // 2: 南洋珍珠（柔润球体明暗立体感 + 虹彩珠晕伴色 + 缎面清晰镜面光斑）
        float angleShift = pow(1.0 - ndv, 2.0);
        vec3 orient = mix(vec3(1.0, 0.88, 0.94), vec3(0.82, 0.98, 0.94), 0.5 + 0.5 * sin(N.y * 4.5 + N.x * 3.0));
        vec3 pearlAlb = mix(deepLin, baseLin, 0.42 + 0.58 * wrapK);
        vec3 pearlDiff = pearlAlb * (studioDiff * 0.78 + vec3(0.03, 0.025, 0.02));
        bodyCol = pearlDiff + orient * (angleShift * 0.36 * envI);
        reflCol += vec3(1.0, 0.97, 0.93) * (specSum * 0.46);
    } else {
        // 3: 有机/文玩珠（蜜蜡透光、高瓷绿松瓷釉反光、黑曜石黑镜、紫檀包浆）
        vec3 T = refract(-V, N, 1.0 / 1.54);
        if (dot(T, T) < 1e-4) { T = -V; }
        vec3 sss = sample_env_rough(T, 0.38) * envI * baseLin * (trans * 1.15 * (0.35 + 0.65 * (1.0 - ndv)));
        vec3 tintAlb = mix(deepLin, baseLin, 0.55 + 0.45 * wrapK);
        bodyCol = tintAlb * studioDiff * mix(0.95, 0.55, trans * 0.6) + sss;
        reflCol += vec3(1.0, 0.97, 0.92) * (specSum * (0.18 + 0.62 * clearcoat));
    }

    vec3 col = bodyCol + reflCol;
    if (cab > 0.005) {
        vec3 spotDir = normalize(vec3(0.0, 0.90, -0.43));
        float ndlS = max(dot(N, spotDir), 0.0);
        if (ndlS > 0.0) {
            vec3 Hs = normalize(spotDir + V);
            float ndhS = max(dot(N, Hs), 0.0);
            col += vec3(1.0, 0.90, 0.72) * (ggx_spec(coatAlpha, ndlS, ndv, ndhS) * 1.65 * cab);
        }
    }

    col *= lightScale;
    ALBEDO = clamp(col, vec3(0.0), vec3(14.0));
}
