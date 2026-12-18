shader_type spatial;
render_mode shading_model_unlit, cull_back;

// 保留旧接口：env_atlas 仍可由 Lua 绑定（本版仅作极弱细节叠加）
uniform sampler2D env_atlas : filter_linear, repeat_enable;

// sRGB base metal color (converted to linear F0 in fragment)
uniform vec4 u_metal_color = vec4(1.0, 0.77, 0.36, 1.0);
// x = roughness, y = envI, z = lightScale, w = cabinetMode (0..1)
uniform vec4 u_params = vec4(0.12, 1.35, 1.0, 0.0);
uniform vec4 u_key_dir = vec4(-0.42, 0.78, -0.46, 1.5);
uniform vec4 u_rim_dir = vec4(0.58, 0.34, 0.74, 0.85);
// x = logMin, y = logSpan
uniform vec2 u_env_log = vec2(-14.0, 24.0);
// x = heatGlow (0..1 红热自发光), y = hammerRelief (0..1 古法锤纹), z = polishFlash (0..1 抛光完成扫光), w = flashPhase
uniform vec4 u_forge = vec4(0.0, 0.0, 0.0, 0.0);

varying vec3 v_obj;
varying vec3 v_onrm;

void vertex() {
    v_obj = VERTEX;
    v_onrm = NORMAL;
}

// ---------------------------------------------------------------------------
// 珠宝摄影棚：暗场柔光帐 + 大顶灯箱 + 左右竖条灯 + 前下白反光板 + 背后轮廓条 + 点状主光
// 抛光金属的“质感”来自明暗分明的反射带：亮处是灯箱、暗处是深色帐篷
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
    // 深色丝绒帐篷底色：上方微冷、下方丝绒暖红棕回弹
    vec3 col = mix(vec3(0.030, 0.027, 0.024), vec3(0.075, 0.070, 0.064), smoothstep(-0.3, 0.9, up));
    col += vec3(0.085, 0.050, 0.030) * smoothstep(0.05, -0.85, up);

    // 1. 大顶灯箱（暖白）
    col += vec3(1.00, 0.95, 0.88) * (6.5 * spread) * box_mask(d, normalize(vec3(-0.10, 1.0, -0.28)), vec3(0.0, 0.0, 1.0), vec2(1.05, 0.50), w);
    // 2. 左前竖条灯（主条形光）
    col += vec3(1.00, 0.97, 0.92) * (5.2 * spread) * box_mask(d, normalize(vec3(-0.86, 0.22, -0.48)), vec3(0.0, 1.0, 0.0), vec2(0.16, 0.95), w);
    // 3. 右前竖条灯（略暗、略冷）
    col += vec3(0.90, 0.94, 1.00) * (3.6 * spread) * box_mask(d, normalize(vec3(0.82, 0.16, -0.56)), vec3(0.0, 1.0, 0.0), vec2(0.12, 0.85), w);
    // 4. 前下白色反光板（给正面暗部提亮，保留金色中间调）
    col += vec3(1.00, 0.96, 0.90) * (2.1 * spread) * box_mask(d, normalize(vec3(0.0, -0.22, -1.0)), vec3(0.0, 1.0, 0.0), vec2(1.00, 0.34), w * 1.4);
    // 5. 背后冷色轮廓条
    col += vec3(0.80, 0.88, 1.00) * (2.6 * spread) * box_mask(d, normalize(vec3(0.34, 0.30, 0.90)), vec3(0.0, 1.0, 0.0), vec2(0.07, 0.75), w);
    // 6. 斜上方小型硬光点（让高光出现锐利星点）
    vec3 kd = normalize(u_key_dir.xyz);
    float kc = max(dot(d, kd), 0.0);
    float kr = 0.9993 - rough * 0.06;
    col += vec3(1.0, 0.95, 0.86) * (38.0 * spread * spread) * smoothstep(kr - 0.0012 - rough * 0.02, kr + 0.0004, kc);
    return col;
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
    float Vis = 0.5 / max(gv + gl, 1e-6);
    float f = 1.0 - vdh;
    float f2 = f * f;
    vec3 F = f0 + (vec3(1.0) - f0) * (f2 * f2 * f);
    return F * min(Vis * D * ndl, 40.0);
}

vec3 hash33(vec3 p) {
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.xxy + p.yxx) * p.zyx);
}

void fragment() {
    // 足金/K金色：用 1.8 次幂转线性，比 2.2 更金黄饱满、不发橙
    vec3 f0 = pow(clamp(u_metal_color.rgb, vec3(0.0), vec3(1.0)), vec3(1.8));
    float rough = clamp(u_params.x, 0.03, 0.96);
    float envI = u_params.y;
    float lightScale = u_params.z;
    float cab = clamp(u_params.w, 0.0, 1.0);

    vec3 nObj = normalize(v_onrm);
    float hammer = smoothstep(0.50, 0.88, u_forge.y);
    float ridgeEdge = 0.0;
    if (hammer > 0.002) {
        // 古法手打锤纹：对象空间 Voronoi 锤痕，每个锤坑是一个微凹镜面 + 随机倾角，随物体旋转不漂移
        vec3 p = v_obj * 12.0;
        vec3 ip = floor(p);
        vec3 fp = fract(p);
        float d1 = 8.0;
        float d2 = 8.0;
        vec3 bestDiff = vec3(0.0);
        vec3 bestRnd = vec3(0.5);
        for (int z = -1; z <= 1; z++) {
            for (int y = -1; y <= 1; y++) {
                for (int x = -1; x <= 1; x++) {
                    vec3 g = vec3(float(x), float(y), float(z));
                    vec3 rnd = hash33(ip + g);
                    vec3 diff = g + rnd * 0.86 + 0.07 - fp;
                    float dd = dot(diff, diff);
                    if (dd < d1) {
                        d2 = d1;
                        d1 = dd;
                        bestDiff = diff;
                        bestRnd = rnd;
                    } else if (dd < d2) {
                        d2 = dd;
                    }
                }
            }
        }
        vec3 toP = -bestDiff;
        vec3 tan = toP - nObj * dot(toP, nObj);
        vec3 tilt = bestRnd * 2.0 - 1.0;
        tilt = tilt - nObj * dot(tilt, nObj);
        float edge = sqrt(d2) - sqrt(d1);
        ridgeEdge = 1.0 - smoothstep(0.0, 0.07, edge);
        nObj = normalize(nObj - tan * (0.14 * hammer) + tilt * (0.022 * hammer));
    }
    vec3 N = normalize(MODEL_NORMAL_MATRIX * nObj);
    if (!FRONT_FACING) { N = -N; }
    rough = clamp(rough + ridgeEdge * 0.06 * hammer, 0.03, 0.96);

    vec3 V = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float ndv = max(dot(N, V), 0.001);
    vec3 R = reflect(-V, N);

    float envScale = envI * 0.52;
    vec3 er = studio_env(R, rough) * envScale;
    vec3 ir = studio_env(N, 0.85) * envScale;

    // Split-sum + 多次散射能量补偿（金属更厚实，不发灰）
    vec2 ab = dfg(rough, ndv);
    vec3 fss = f0 * ab.x + vec3(ab.y);
    float ess = ab.x + ab.y;
    float ems = 1.0 - ess;
    vec3 favg = f0 + (vec3(1.0) - f0) * (1.0 / 21.0);
    vec3 fms = fss * favg / max(vec3(0.001), vec3(1.0) - ems * favg) * ems;
    vec3 col = er * fss + ir * fms;

    float alpha = max(rough * rough, 0.0025);

    // 暖色主灯镜面（窄高光）
    vec3 kDir = normalize(u_key_dir.xyz);
    float ndlK = max(dot(N, kDir), 0.0);
    if (ndlK > 0.0) {
        vec3 Hk = normalize(kDir + V);
        col += ggx_conductor(alpha, ndlK, ndv, max(dot(N, Hk), 0.0), max(dot(V, Hk), 0.0), f0) * vec3(1.0, 0.94, 0.84) * (u_key_dir.w * 0.55);
    }
    // 冷色轮廓光镜面
    vec3 rDir = normalize(u_rim_dir.xyz);
    float ndlR = max(dot(N, rDir), 0.0);
    if (ndlR > 0.0) {
        vec3 Hr = normalize(rDir + V);
        col += ggx_conductor(alpha, ndlR, ndv, max(dot(N, Hr), 0.0), max(dot(V, Hr), 0.0), f0) * vec3(0.76, 0.84, 1.0) * (u_rim_dir.w * 0.45);
    }

    // 展柜：暖色顶射灯 + 丝绒暖底回弹
    if (cab > 0.005) {
        vec3 spotDir = normalize(vec3(0.0, 0.90, -0.43));
        float ndlS = max(dot(N, spotDir), 0.0);
        if (ndlS > 0.0) {
            vec3 Hs = normalize(spotDir + V);
            col += ggx_conductor(alpha, ndlS, ndv, max(dot(N, Hs), 0.0), max(dot(V, Hs), 0.0), f0) * vec3(1.0, 0.86, 0.64) * (1.6 * cab);
        }
        col += max(-N.y, 0.0) * f0 * vec3(0.30, 0.17, 0.10) * cab;
    }

    col *= mix(lightScale, lightScale * 0.65, clamp(u_forge.x, 0.0, 1.0));
    float fres = pow(1.0 - ndv, 3.0);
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
    ALBEDO = clamp(col, vec3(0.0), vec3(24.0));
}
