shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform sampler2D env_atlas : filter_linear, repeat_enable;

// rgb = sRGB base color, w = mode (0=jade, 1=faceted gem/crystal, 2=pearl, 3=organic, 4=smooth polished gem bead)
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
varying vec3 v_onrm;

void vertex() {
    v_obj = VERTEX;
    v_onrm = NORMAL;
}

float h31(vec3 p) {
    p = fract(p * 0.3183099 + vec3(0.13, 0.17, 0.23));
    p *= 17.0;
    return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

vec3 hash33(vec3 p) {
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.xxy + p.yxx) * p.zyx);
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

// ---------------------------------------------------------------------------
// 珠宝摄影棚（与 Metal.shader 同一套灯位）：暗帐 + 顶灯箱 + 左右竖条灯 + 前下反光板 + 背后轮廓条 + 硬光点
// ---------------------------------------------------------------------------
float box_mask(vec3 d, vec3 c, vec3 upHint, vec2 hs, float w) {
    float t = dot(d, c);
    if (t <= 0.04) { return 0.0; }
    vec3 u = normalize(cross(upHint, c));
    vec3 v = cross(c, u);
    float x = abs(dot(d, u) / t);
    float y = abs(dot(d, v) / t);
    float mx = 1.0 - smoothstep(hs.x - w, hs.x + w, x);
    float my = 1.0 - smoothstep(hs.y - w, hs.y + w, y);
    return mx * my * smoothstep(0.04, 0.22, t);
}

vec3 studio_env(vec3 d, float rough) {
    float w = 0.012 + rough * 0.80;
    float spread = 1.0 / (1.0 + rough * 3.2);
    float up = d.y;
    vec3 col = mix(vec3(0.016, 0.014, 0.013), vec3(0.040, 0.037, 0.034), smoothstep(-0.3, 0.9, up));
    col += vec3(0.060, 0.034, 0.020) * smoothstep(0.05, -0.85, up);
    col += vec3(1.00, 0.95, 0.88) * (6.5 * spread) * box_mask(d, normalize(vec3(-0.10, 1.0, -0.28)), vec3(0.0, 0.0, 1.0), vec2(0.95, 0.42), w);
    col += vec3(1.00, 0.97, 0.92) * (5.2 * spread) * box_mask(d, normalize(vec3(-0.86, 0.22, -0.48)), vec3(0.0, 1.0, 0.0), vec2(0.13, 0.95), w);
    col += vec3(0.90, 0.94, 1.00) * (3.6 * spread) * box_mask(d, normalize(vec3(0.82, 0.16, -0.56)), vec3(0.0, 1.0, 0.0), vec2(0.10, 0.85), w);
    col += vec3(1.00, 0.96, 0.90) * (0.95 * spread) * box_mask(d, normalize(vec3(0.0, -0.30, -1.0)), vec3(0.0, 1.0, 0.0), vec2(0.80, 0.26), w * 1.4);
    col += vec3(0.80, 0.88, 1.00) * (2.6 * spread) * box_mask(d, normalize(vec3(0.34, 0.30, 0.90)), vec3(0.0, 1.0, 0.0), vec2(0.07, 0.75), w);
    vec3 kd = normalize(u_key_dir.xyz);
    float kc = max(dot(d, kd), 0.0);
    float kr = 0.9993 - rough * 0.06;
    col += vec3(1.0, 0.95, 0.86) * (38.0 * spread * spread) * smoothstep(kr - 0.0012 - rough * 0.02, kr + 0.0004, kc);
    return col;
}

float ggx_spec(float alpha, float ndl, float ndv, float ndh) {
    if (ndl <= 0.0 || ndv <= 0.0) { return 0.0; }
    float a2 = max(alpha * alpha, 0.0002);
    float dd = max(ndh * ndh * (a2 - 1.0) + 1.0, 0.0002);
    float D = a2 / (3.14159265 * dd * dd);
    float gv = ndl * sqrt(a2 + (1.0 - a2) * ndv * ndv);
    float gl = ndv * sqrt(a2 + (1.0 - a2) * ndl * ndl);
    float Vis = 0.5 / max(gv + gl, 1e-4);
    return min(Vis * D * ndl, 22.0);
}

float eval_spec_lights(vec3 N, vec3 V, float ndv, float alpha) {
    float acc = 0.0;
    vec3 kDir = normalize(u_key_dir.xyz);
    float ndlK = max(dot(N, kDir), 0.0);
    if (ndlK > 0.0) {
        vec3 Hk = normalize(kDir + V);
        acc += ggx_spec(alpha, ndlK, ndv, max(dot(N, Hk), 0.0)) * (u_key_dir.w * 0.55);
    }
    vec3 rDir = normalize(u_rim_dir.xyz);
    float ndlR = max(dot(N, rDir), 0.0);
    if (ndlR > 0.0) {
        vec3 Hr = normalize(rDir + V);
        acc += ggx_spec(alpha, ndlR, ndv, max(dot(N, Hr), 0.0)) * (u_rim_dir.w * 0.45);
    }
    return acc;
}

// 宝石内部反射光：带色散的三通道采样（火彩）
vec3 gem_inner(vec3 T2, float fireAmt, float rough) {
    vec3 side = normalize(cross(T2, vec3(0.0, 1.0, 0.0)) + vec3(1e-4, 0.0, 0.0));
    float disp = 0.020 + fireAmt * 0.075;
    vec3 c;
    c.r = studio_env(normalize(T2 - side * disp), rough).r;
    c.g = studio_env(T2, rough).g;
    c.b = studio_env(normalize(T2 + side * disp), rough).b;
    return c;
}

void fragment() {
    vec3 baseLin = pow(clamp(u_base_color.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
    vec3 deepLin = pow(clamp(u_deep_color.rgb, vec3(0.0), vec3(1.0)), vec3(2.2));
    float mode = u_base_color.w;
    float trans = clamp(u_deep_color.w, 0.0, 1.0);
    float rough = clamp(u_spec_params.x, 0.015, 0.85);
    float F0 = clamp(u_spec_params.y, 0.02, 0.25);
    float clearcoat = clamp(u_spec_params.z, 0.0, 1.0);
    float envI = u_spec_params.w;
    float lightScale = u_light_params.x;
    float cab = clamp(u_light_params.y, 0.0, 1.0);
    float facetFire = clamp(u_light_params.z, 0.0, 1.0);
    float seed = u_light_params.w;
    float envScale = envI * 0.52;

    vec3 N = normalize(NORMAL);
    if (!FRONT_FACING) { N = -N; }
    vec3 V = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float ndv = max(dot(N, V), 0.001);
    vec3 R = reflect(-V, N);

    float fres = pow(1.0 - ndv, 5.0);
    float F = F0 + (1.0 - F0) * fres;
    float coatF = 0.04 + 0.96 * fres;

    vec3 ir = studio_env(N, 0.85) * envScale;
    vec3 envR = studio_env(R, rough) * envScale;
    vec3 envCoat = studio_env(R, 0.02) * envScale;

    float alpha = max(rough * rough, 0.006);
    float specSum = eval_spec_lights(N, V, ndv, alpha);

    vec3 kDir = normalize(u_key_dir.xyz);
    float wrapK = clamp((dot(N, kDir) + 0.35) / 1.35, 0.0, 1.0);
    vec3 studioDiff = ir * 0.95 + vec3(1.0, 0.95, 0.88) * (wrapK * 0.55 + 0.10);

    vec3 col = vec3(0.0);
    // 由 F0 估算折射率：越高越“火”
    float sF = sqrt(F0);
    float ior = clamp((1.0 + sF) / (1.0 - sF), 1.45, 2.42);
    // Beer 吸收：颜色越饱和吸收越强 → 深邃纯正
    vec3 sigma = -log(clamp(baseLin, vec3(0.012), vec3(0.985)));

    if (mode < 0.5) {
        // 0: 翡翠/软玉（冰润起胶 + 3D 飘花 + 透光起莹 + 清漆镜面）
        vec3 mp = v_obj * 3.8 + vec3(seed * 0.31, seed * 0.57, seed * 0.73);
        float cloud = vn3(mp) * 0.62 + vn3(mp * 2.4 + vec3(4.1)) * 0.38;
        float vein = smoothstep(0.42, 0.76, cloud);
        vec3 jadeAlb = mix(baseLin, deepLin, vein * 0.65);
        vec3 T = refract(-V, N, 1.0 / 1.66);
        if (dot(T, T) < 1e-4) { T = -V; }
        vec3 sssEnv = studio_env(T, 0.45) * envScale + studio_env(-N, 0.70) * (envScale * 0.35);
        float rimTrans = 0.25 + 0.75 * pow(1.0 - ndv, 1.35);
        float backGlow = 0.55 + 0.45 * max(0.0, dot(N, -kDir));
        vec3 sss = sssEnv * mix(deepLin, baseLin * 1.45, rimTrans) * (trans * 1.25 * backGlow);
        vec3 diffuse = jadeAlb * studioDiff * mix(0.90, 0.40, trans * 0.75);
        // 透光聚焦：背光侧起莹
        vec3 glow = baseLin * (pow(clamp(dot(N, -kDir) * 0.5 + 0.5, 0.0, 1.0), 3.0) * 0.55 * trans);
        col = diffuse + sss + glow;
        col += envR * F + envCoat * (clearcoat * coatF * 0.85);
        col += vec3(1.0, 0.98, 0.94) * (specSum * (0.20 + 0.40 * clearcoat));
    } else if (mode < 1.5) {
        // 1: 刻面宝石/水晶：每个刻面独立折返、Beer 吸收深邃、三通道色散火彩、刻面星闪
        vec3 nF = normalize(v_onrm);
        vec3 hq = hash33(floor(nF * 9.0 + 0.5) * 1.37 + vec3(seed));
        vec3 T1 = refract(-V, N, 1.0 / ior);
        if (dot(T1, T1) < 1e-4) { T1 = -V; }
        vec3 pav = normalize(-N + (hq * 2.0 - 1.0) * 0.85);
        vec3 T2 = reflect(T1, pav);
        vec3 pav2 = normalize(-T2 + (hash33(hq * 17.0) * 2.0 - 1.0) * 0.6);
        vec3 T3 = reflect(T2, pav2);
        float pathLen = 1.0 + 0.9 * (1.0 - ndv) + hq.x * 0.6;
        vec3 tr = exp(-sigma * pathLen * 0.95);
        vec3 inner = gem_inner(T2, facetFire, 0.03) * 0.80 + studio_env(T3, 0.06) * 0.35;
        vec3 body = inner * envScale * tr;
        body += baseLin * studioDiff * 0.05 * trans;
        // 刻面星闪：少量刻面随时间间歇闪出白光
        float twinkle = pow(max(0.0, sin(TIME * 1.9 + hq.y * 37.0)), 28.0) * step(0.62, hq.z);
        body += vec3(1.0, 0.97, 0.92) * twinkle * (1.6 + 2.6 * facetFire);
        col = body * (1.0 - F) + envCoat * F * 1.05;
        col += vec3(1.0, 0.98, 0.95) * (specSum * 0.85);
    } else if (mode < 2.5) {
        // 2: 珍珠：柔润明暗 + 珠层虹彩 + 缎面镜面
        float angleShift = pow(1.0 - ndv, 2.0);
        vec3 orient = mix(vec3(1.0, 0.88, 0.94), vec3(0.82, 0.98, 0.94), 0.5 + 0.5 * sin(N.y * 4.5 + N.x * 3.0));
        vec3 pearlAlb = mix(deepLin, baseLin, 0.40 + 0.60 * wrapK);
        vec3 pearlDiff = pearlAlb * (studioDiff * 0.82 + vec3(0.03, 0.025, 0.02));
        col = pearlDiff + orient * (angleShift * 0.30 * envScale);
        col += studio_env(R, max(rough, 0.10)) * envScale * (F * 0.9 + 0.04);
        col += vec3(1.0, 0.97, 0.93) * (specSum * 0.35);
    } else if (mode < 3.5) {
        // 3: 有机/文玩珠（蜜蜡透光、绿松瓷釉、黑曜石黑镜、紫檀包浆）
        vec3 T = refract(-V, N, 1.0 / 1.54);
        if (dot(T, T) < 1e-4) { T = -V; }
        vec3 sss = studio_env(T, 0.40) * envScale * baseLin * (trans * 1.10 * (0.35 + 0.65 * (1.0 - ndv)));
        vec3 glow = baseLin * (pow(clamp(dot(N, -kDir) * 0.5 + 0.5, 0.0, 1.0), 3.0) * 0.70 * trans);
        vec3 tintAlb = mix(deepLin, baseLin, 0.55 + 0.45 * wrapK);
        col = tintAlb * studioDiff * mix(0.92, 0.55, trans * 0.6) + sss + glow;
        col += envR * F + envCoat * (clearcoat * coatF * 0.70);
        col += vec3(1.0, 0.97, 0.92) * (specSum * (0.12 + 0.40 * clearcoat));
    } else {
        // 4: 素面抛光宝石珠（红/蓝宝石圆珠）：内部透射放大的灯箱倒影 + 背光侧焦散聚光 + 深邃吸收
        vec3 T = refract(-V, N, 1.0 / ior);
        if (dot(T, T) < 1e-4) { T = -V; }
        vec3 Tb = reflect(T, normalize(-N * 0.55 + T * 0.45));
        float pathLen = 0.85 + 1.10 * ndv;
        vec3 tr = exp(-sigma * pathLen * 0.85);
        vec3 inner = (studio_env(Tb, 0.12) * 0.75 + studio_env(T, 0.22) * 0.45) * envScale * tr;
        float caus = pow(clamp(dot(N, -kDir) * 0.5 + 0.5, 0.0, 1.0), 2.6);
        vec3 causCol = exp(-sigma * 0.45) * (caus * (0.6 + 0.8 * (1.0 - ndv)) * 1.9);
        vec3 body = inner + causCol + baseLin * studioDiff * 0.04;
        col = body * (1.0 - F) + envCoat * F * 1.1;
        col += vec3(1.0, 0.98, 0.95) * (specSum * 0.70);
    }

    if (cab > 0.005) {
        vec3 spotDir = normalize(vec3(0.0, 0.90, -0.43));
        float ndlS = max(dot(N, spotDir), 0.0);
        if (ndlS > 0.0) {
            vec3 Hs = normalize(spotDir + V);
            col += vec3(1.0, 0.90, 0.72) * (ggx_spec(0.03, ndlS, ndv, max(dot(N, Hs), 0.0)) * 0.9 * cab);
        }
    }

    col *= lightScale;
    ALBEDO = clamp(col, vec3(0.0), vec3(24.0));
}
