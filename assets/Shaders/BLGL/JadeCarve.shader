// 翡翠雕件：浮雕高度场 + 外形距离场（carve_map）驱动的体积光步进，俏色随雕面显露
shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform sampler2D env_atlas : filter_linear, repeat_enable;
uniform sampler2D pol_map : filter_linear, repeat_enable;
// carve_map: R = 当前外形距离（(d*2)+0.5），G = 当前顶面高度，B = 目标高度，A = 目标外形距离（交互雕刻参考线）
uniform sampler2D carve_map : filter_linear, repeat_enable;

uniform vec3 u_cam_obj = vec3(0.0, 0.0, -4.0);
uniform vec3 u_rot_x = vec3(1.0, 0.0, 0.0);
uniform vec3 u_rot_y = vec3(0.0, 1.0, 0.0);
uniform vec3 u_rot_z = vec3(0.0, 0.0, 1.0);
uniform mat4 u_to_rough;

// u_j: scale, thr, vein, warp
uniform vec4 u_j = vec4(1.5, 0.5, 0.5, 0.8);
// u_j2: cotton, zhong, seed, unused
uniform vec4 u_j2 = vec4(0.1, 0.8, 7.0, 2.0);
// u_params: mm, envI, light, blank
uniform vec4 u_params = vec4(33.7, 1.15, 1.0, 0.0);
// u_params2: sigma, steps, outputMode, crackR
uniform vec4 u_params2 = vec4(0.1, 22.0, 0.0, 0.0);
// x = logMin, y = logSpan
uniform vec2 u_env_log = vec2(-14.0, 24.0);

uniform vec3 u_hue = vec3(0.06, 0.55, 0.2);
uniform vec3 u_hue_deep = vec3(0.015, 0.36, 0.09);
uniform vec3 u_body = vec3(0.85, 0.88, 0.82);
uniform vec4 u_crack = vec4(0.0, 1.0, 0.0, 99.0);
uniform vec4 u_crack2 = vec4(0.0, 1.0, 0.0, 99.0);
uniform vec4 u_crack3 = vec4(0.0, 1.0, 0.0, 99.0);
uniform vec4 u_flaw = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec3 u_flaw_col = vec3(0.09, 0.11, 0.08);
// u_carve: HX, HZ, mapW, mapH
uniform vec4 u_carve = vec4(0.7, 0.95, 57.0, 77.0);
// u_carve2: HY, rimR, hintPulse, guideMode
uniform vec4 u_carve2 = vec4(0.18, 0.11, 0.0, 0.0);

varying vec3 v_pos;
varying vec3 v_n;

void vertex() {
    v_pos = VERTEX;
    v_n = NORMAL;
}

vec3 sample_env_strip(vec3 w, float strip_idx) {
    float az = (abs(w.x) + abs(w.z) > 1e-6) ? atan(w.x, w.z) : 0.0;
    float u = fract(az * 0.15915494 + 0.5);
    float v_local = clamp(acos(clamp(w.y, -1.0, 1.0)) * 0.31830989, 0.00390625, 0.99609375);
    float v = (strip_idx + v_local) * 0.125;
    vec3 enc = textureLod(env_atlas, vec2(u, v), 0.0).rgb;
    return exp2(enc * u_env_log.y + u_env_log.x);
}

vec3 env(vec3 dObj, float lod) {
    vec3 w = normalize(u_rot_x * dObj.x + u_rot_y * dObj.y + u_rot_z * dObj.z);
    float l = clamp(lod, 0.0, 7.0);
    float s0 = floor(l);
    float s1 = min(7.0, s0 + 1.0);
    float t = l - s0;
    vec3 a = sample_env_strip(w, s0);
    if (t < 0.01) { return a * u_params.y; }
    vec3 b = sample_env_strip(w, s1);
    return mix(a, b, t) * u_params.y;
}

float jh(ivec3 p, uint s) {
    uint h = (uint(p.x) * 73856093u) ^ (uint(p.y) * 19349663u) ^ (uint(p.z) * 83492791u) ^ (s * 2654435761u);
    h ^= h >> 13u;
    h *= 1274126177u;
    h ^= h >> 16u;
    return float(h) * (1.0 / 4294967295.0);
}

float jn(vec3 x, uint s) {
    vec3 fl = floor(x);
    ivec3 i = ivec3(fl) + 4096;
    vec3 f = x - fl;
    f = f * f * (3.0 - 2.0 * f);
    float a = mix(
        mix(jh(i, s), jh(i + ivec3(1, 0, 0), s), f.x),
        mix(jh(i + ivec3(0, 1, 0), s), jh(i + ivec3(1, 1, 0), s), f.x),
        f.y
    );
    float b = mix(
        mix(jh(i + ivec3(0, 0, 1), s), jh(i + ivec3(1, 0, 1), s), f.x),
        mix(jh(i + ivec3(0, 1, 1), s), jh(i + ivec3(1, 1, 1), s), f.x),
        f.y
    );
    return mix(a, b, f.z) * 2.0 - 1.0;
}

float jfbm(vec3 x, int oct, uint s) {
    float a = 0.5;
    float v = 0.0;
    for (int o = 0; o < 4; o++) {
        if (o >= oct) { break; }
        v += a * jn(x, s + uint(o) * 17u);
        x *= 2.03;
        a *= 0.5;
    }
    return v;
}

float crackSD(vec3 p, vec4 cr, uint s) {
    float wig = jfbm(vec3(p.x * 3.2 + 4.1, p.y * 3.2 - 2.7, p.z * 3.2 + 1.9), 2, s + 67u) * 0.045;
    return dot(cr.xyz, p) - cr.w + wig;
}

vec4 jadeAt4(vec3 p) {
    uint s = uint(u_j2.z + 0.5);
    vec3 w = vec3(
        jfbm(p * 0.6 + 11.0, 2, s + 1u),
        jfbm(p * 0.6 + 23.0, 2, s + 2u),
        jfbm(p * 0.6 + 37.0, 2, s + 3u)
    );
    vec3 q = p * u_j.x + w * u_j.w;
    float g = jfbm(q, 4, s + 5u) * 0.5 + 0.5;
    float green = smoothstep(u_j.y, u_j.y + 0.16, g);
    float vv = max(0.0, 1.0 - abs(jfbm(q * 1.9 + 7.0, 3, s + 9u)));
    green = max(green, pow(vv, 10.0) * u_j.z);

    float clump = smoothstep(0.32, 0.68, jfbm(vec3(p.x * 2.3 + w.x * 0.8 + 5.2, p.y * 2.3 + w.y * 0.8, p.z * 2.3 + w.z * 0.8 - 3.1), 3, s + 11u) * 0.5 + 0.5);
    float wisp = smoothstep(0.36, 0.68, jfbm(p * 7.8 + w * 0.5, 3, s + 13u) * 0.5 + 0.5);
    float cotton = min(1.0, (clump * 0.72 + wisp * 0.58) * (0.45 + 0.75 * clump) * u_j2.x);

    float dirt = 0.0;
    if (u_flaw.x > 0.001) {
        float dZone = smoothstep(0.38, 0.68, jfbm(vec3(p.x * 2.7 - 8.3, p.y * 2.7 + 4.1, p.z * 2.7 + 2.9), 2, s + 29u) * 0.5 + 0.5);
        float dSpeck = smoothstep(0.62, 0.78, jn(p * 16.5 + w * 0.6, s + 31u) * 0.5 + 0.5);
        dirt = min(1.0, dSpeck * (0.25 + 0.95 * dZone) * u_flaw.x);
    }

    float moss = 0.0;
    if (u_flaw.y > 0.001) {
        vec3 mp = vec3(
            (p.x * 0.8 + p.y * 0.6) * 4.2 + w.x * 1.85 - 3.7,
            (-p.x * 0.6 + p.y * 0.8) * 4.2 + w.y * 1.85 + 6.4,
            (p.z * 0.86 + p.x * 0.51) * 4.2 + w.z * 1.85 + 1.9
        );
        float mN = jfbm(mp, 3, s + 43u) * 0.5 + 0.5;
        float mDet = jn(mp * 2.7 + vec3(2.3, -5.1, 3.4), s + 47u) * 0.10;
        moss = smoothstep(0.54, 0.84, mN + mDet) * u_flaw.y;
    }

    return vec4(green, cotton, dirt, moss);
}

vec2 jadeAt(vec3 p) {
    return jadeAt4(p).xy;
}

vec4 cmap(vec2 xz) {
    vec2 uv = vec2(
        ((xz.x / (2.0 * u_carve.x) + 0.5) * (u_carve.z - 1.0) + 0.5) / u_carve.z,
        ((xz.y / (2.0 * u_carve.y) + 0.5) * (u_carve.w - 1.0) + 0.5) / u_carve.w
    );
    return textureLod(carve_map, uv, 0.0);
}

// 外形边：侧壁 K0=0.55 起，抛物线圆过渡到满厚（与 CarveMesh.rimK 一致）
float rimK(float s) {
    float u = clamp(s / u_carve2.y, 0.0, 1.0);
    float k = 1.0 - u;
    return 0.55 + 0.45 * (1.0 - k * k);
}

float sdf(vec3 p) {
    vec4 c = cmap(p.xz);
    float d2 = (c.r - 0.5) * 0.5;
    float hy = u_carve2.x;
    float top = (c.g * 2.0 - 1.0) * hy;
    float k = rimK(-d2);
    float yt = top * k;
    float yb = -hy * k;
    return max(d2, max(p.y - yt, yb - p.y));
}

vec3 sdfN(vec3 p) {
    float h = 0.012;
    return normalize(vec3(
        sdf(p + vec3(h, 0.0, 0.0)) - sdf(p - vec3(h, 0.0, 0.0)),
        sdf(p + vec3(0.0, h, 0.0)) - sdf(p - vec3(0.0, h, 0.0)),
        sdf(p + vec3(0.0, 0.0, h)) - sdf(p - vec3(0.0, 0.0, h))
    ));
}

// 顶面法线按高度图一格中心差分重算：圆边处网格三角是按格点插值的，
// 法线会沿外形出现锯齿高光；高度图双线性 + 两格跨距是连续的
float topY(vec2 xz) {
    vec4 c = cmap(xz);
    float d2 = (c.r - 0.5) * 0.5;
    return (c.g * 2.0 - 1.0) * u_carve2.x * rimK(-d2);
}

vec3 topN(vec2 xz) {
    float ex = 2.0 * u_carve.x / (u_carve.z - 1.0);
    float ez = 2.0 * u_carve.y / (u_carve.w - 1.0);
    float fx = (topY(xz + vec2(ex, 0.0)) - topY(xz - vec2(ex, 0.0))) / (2.0 * ex);
    float fz = (topY(xz + vec2(0.0, ez)) - topY(xz - vec2(0.0, ez))) / (2.0 * ez);
    return normalize(vec3(-fx, 1.0, -fz));
}

vec2 polUV(vec3 p) {
    return vec2(p.x / (2.0 * u_carve.x) + 0.5, p.z / (2.0 * u_carve.y) + 0.5);
}

vec3 jadeCol(vec3 pl, out float cot, out vec3 pr) {
    pr = (u_to_rough * vec4(pl, 1.0)).xyz;
    vec4 gc = jadeAt4(pr);
    vec3 hue = mix(u_hue, u_hue_deep, smoothstep(0.45, 1.0, gc.x));
    vec3 alb = mix(u_body, hue, gc.x);
    alb = mix(alb, u_flaw_col, gc.w * 0.58);
    alb = mix(alb, vec3(0.06, 0.05, 0.05), gc.z * 0.92);
    alb = mix(alb, vec3(0.95, 0.95, 0.92), gc.y * 0.88);
    cot = gc.y;
    return alb;
}

vec3 neutral_tonemap(vec3 c) {
    float x = min(c.r, min(c.g, c.b));
    float off = (x < 0.08) ? (x - 6.25 * x * x) : 0.04;
    c -= vec3(off);
    float peak = max(c.r, max(c.g, c.b));
    if (peak < 0.76) { return max(c, vec3(0.0)); }
    float d = 0.24;
    float np = 1.0 - (d * d) / (peak + d - 0.76);
    float k = np / peak;
    c *= k;
    float gg = 1.0 - 1.0 / (0.15 * (peak - np) + 1.0);
    return mix(c, vec3(np), gg);
}

float aces_inv_ch(float z) {
    if (z <= 0.0) { return 0.0; }
    float zc = min(z, 0.992);
    float a = 2.51 - 2.43 * zc;
    float b = 0.03 - 0.59 * zc;
    float c = -0.14 * zc;
    return (-b + sqrt(max(0.0, b * b - 4.0 * a * c))) / (2.0 * a);
}

vec3 srgb_encode(vec3 c) {
    vec3 lo = c * 12.92;
    vec3 hi = 1.055 * pow(max(c, vec3(0.0031308)), vec3(1.0 / 2.4)) - 0.055;
    return mix(lo, hi, step(vec3(0.0031308), c));
}

void fragment() {
    vec3 V = normalize(v_pos - u_cam_obj);
    vec3 N = normalize(v_n);
    // 只在圆边带换法线：平面处网格法线本就平顺，8 位高度图反而会带出细台阶
    float rimW = smoothstep(0.2, 0.4, N.y) * (1.0 - smoothstep(0.82, 0.97, N.y));
    if (rimW > 0.001) {
        N = normalize(mix(N, topN(v_pos.xz), rimW));
    }

    float pol = texture(pol_map, polUV(v_pos)).r;
    float ior = 1.66;
    float F0 = 0.062;
    float cosi = clamp(-dot(V, N), 0.0, 1.0);
    float F = F0 + (1.0 - F0) * pow(1.0 - cosi, 5.0);
    // 圆边与侧壁上的反光略放柔，免网格折线在高光里显形
    float rimSoft = 1.0 - smoothstep(0.55, 0.9, abs(N.y));
    vec3 refl = env(reflect(V, N), (1.0 - pol) * 6.0 + rimSoft * 2.2) * mix(0.2, 1.0, pol);
    vec3 d = refract(V, N, 1.0 / ior);

    vec3 Ls = (env(vec3(0.0, 1.0, 0.0), 7.0) * 0.6 + env(d, 6.0) * 0.4 + env(-V, 6.5) * 0.35) * 1.1;
    float maxL = 0.62;
    int steps = int(u_params2.y + 0.5);
    float ds = maxL / max(float(steps), 1.0);
    float mm = u_params.x;
    float sMm = u_params2.x * mm;
    float crackR = u_params2.w;

    vec3 T = vec3(1.0);
    vec3 L = vec3(0.0);
    vec3 p = v_pos;
    bool out_ = false;
    bool entered = false;
    uint cSeed = uint(u_j2.z + 0.5);
    float prevC1 = 0.0;
    float prevC2 = 0.0;
    float prevC3 = 0.0;

    // 网格比距离场粗：起点可能略在槽沟上方，先穿过空气再入玉；外形边留 0.008 容差免侧壁漏光
    for (int i = 0; i < 24; i++) {
        if (i >= steps) { break; }
        p += d * ds;
        if (sdf(p) > 0.008) {
            if (entered) { out_ = true; break; }
            continue;
        }
        float cot;
        vec3 pr;
        vec3 alb = jadeCol(p, cot, pr);
        float ss = sMm * (1.0 + cot * 7.0);
        vec3 sa = -log(max(alb, vec3(0.02))) * 0.1 * mm * (1.0 - cot);
        L += T * (1.0 - exp(-ss * ds)) * alb * Ls;
        T *= exp(-(vec3(ss) + sa) * ds);
        float c1 = (crackR > 0.005) ? crackSD(pr, u_crack, cSeed) : 0.0;
        if (entered && crackR > 0.005 && c1 * prevC1 < 0.0 && length(pr - u_crack.xyz * u_crack.w) < crackR) {
            L += T * (Ls * 0.42 + vec3(0.06, 0.04, 0.03));
            T *= 0.48;
        }
        float c2 = (u_flaw.z > 0.005) ? crackSD(pr, u_crack2, cSeed) : 0.0;
        if (entered && u_flaw.z > 0.005 && c2 * prevC2 < 0.0 && length(pr - u_crack2.xyz * u_crack2.w) < u_flaw.z) {
            L += T * (Ls * 0.42 + vec3(0.06, 0.04, 0.03));
            T *= 0.48;
        }
        float c3 = (u_flaw.w > 0.005) ? crackSD(pr, u_crack3, cSeed) : 0.0;
        if (entered && u_flaw.w > 0.005 && c3 * prevC3 < 0.0 && length(pr - u_crack3.xyz * u_crack3.w) < u_flaw.w) {
            L += T * (Ls * 0.42 + vec3(0.06, 0.04, 0.03));
            T *= 0.48;
        }
        prevC1 = c1;
        prevC2 = c2;
        prevC3 = c3;
        entered = true;
    }

    if (out_) {
        for (int k = 0; k < 4; k++) {
            float s = sdf(p);
            p -= d * s;
        }
        vec3 Ne = sdfN(p);
        vec3 o = refract(d, -Ne, ior);
        if (dot(o, o) < 1e-4) {
            L += T * Ls * 0.35;
        } else {
            L += T * env(o, 1.5 + (1.0 - pol) * 2.5);
        }
    } else {
        L += T * Ls * 0.6;
    }

    vec3 col = refl * F + (1.0 - F) * L;
    // 未抛光的雾面随法线受光（浮雕起伏看得出），抛光后回到通透玉光
    vec3 Ld = env(N, 6.5) * 1.35;
    col = mix(col, Ld * u_body * 0.75 + col * 0.35, (1.0 - pol) * 0.5);
    // 刻线与地子凹处压暗（拉普拉斯取凹度），叶脉 / 竹节 / 鳞纹一眼可读
    float onTopC = smoothstep(0.3, 0.6, N.y);
    if (onTopC > 0.001) {
        float ex = 1.5 * 2.0 * u_carve.x / (u_carve.z - 1.0);
        float ez = 1.5 * 2.0 * u_carve.y / (u_carve.w - 1.0);
        float h0 = cmap(v_pos.xz).g;
        float ha = (cmap(v_pos.xz + vec2(ex, 0.0)).g + cmap(v_pos.xz - vec2(ex, 0.0)).g
                  + cmap(v_pos.xz + vec2(0.0, ez)).g + cmap(v_pos.xz - vec2(0.0, ez)).g) * 0.25;
        float cav = clamp((ha - h0) * 2.0 * u_carve2.x * 38.0, 0.0, 1.0);
        float ridge = clamp((h0 - ha) * 2.0 * u_carve2.x * 30.0, 0.0, 1.0);
        col *= 1.0 - (0.42 * cav - 0.10 * ridge) * onTopC;
    }
    vec3 prSurf = (u_to_rough * vec4(v_pos, 1.0)).xyz;
    vec4 scArr[3];
    scArr[0] = u_crack; scArr[1] = u_crack2; scArr[2] = u_crack3;
    float scRad[3];
    scRad[0] = crackR; scRad[1] = u_flaw.z; scRad[2] = u_flaw.w;
    for (int ci = 0; ci < 3; ci++) {
        float rC = scRad[ci];
        if (rC > 0.005) {
            vec4 cv = scArr[ci];
            if (length(prSurf - cv.xyz * cv.w) < rC) {
                float isMajS = step(0.70, rC);
                float cw = mix(0.0055, 0.011, isMajS);
                float hw = mix(0.014, 0.024, isMajS);
                float cdS = abs(crackSD(prSurf, cv, cSeed));
                float cCore = 1.0 - smoothstep(0.0, cw, cdS);
                float cHalo = (1.0 - smoothstep(cw * 0.6, hw, cdS)) * (1.0 - cCore);
                col = mix(col, vec3(0.78, 0.77, 0.74) * Ls * 0.75, cHalo * mix(0.22, 0.36, isMajS));
                col = mix(col, vec3(0.04, 0.03, 0.03), cCore * mix(0.48, 0.86, isMajS));
            }
        }
    }
    col *= u_params.z;

    // 交互雕刻视觉引导（仅 u_carve2.w > 0.5 时生效；构思/抛光/成品展示完全不受影响）
    float guideMode = u_carve2.w;
    if (guideMode > 0.5) {
        vec4 c0 = cmap(v_pos.xz);
        float hy = u_carve2.x;
        float rem = (c0.g - c0.b) * 2.0 * hy;
        float td = (c0.a - 0.5) * 0.5;
        float outerMask = smoothstep(-0.004, 0.014, td);
        float grain = jn(v_pos * 46.0 + vec3(3.1, 7.4, -2.2), 91u) * 0.5 + 0.5;
        float onTop = smoothstep(0.28, 0.65, N.y);
        // 1. 干哑石壳与未雕白霜（按 HDR 环境漫射 Ld 对齐曝光）
        vec3 crustBase = Ld * mix(u_body * 0.78, vec3(0.68, 0.65, 0.59), 0.52) * (0.90 + 0.16 * grain) * u_params.z;
        float frost = smoothstep(0.010, 0.068, rem) * (1.0 - outerMask) * onTop;
        col = mix(col, crustBase * 1.06, frost * 0.60);
        col = mix(col, crustBase * mix(0.76, 0.90, onTop), outerMask * 0.76);
        // 2. 已雕到位的浮雕显露淡湿润玉光（对比干哑毛壳）
        float carvedDone = (1.0 - smoothstep(0.008, 0.028, rem)) * (1.0 - outerMask) * onTop;
        vec3 wetSpec = env(reflect(V, N), 2.2) * (0.16 + 0.30 * F) * u_params.z;
        col += wetSpec * carvedDone * 0.45;
        // 3. 紧贴 3D 玉面的柔和金线底稿（雕净后自然淡去）
        float onLine = (1.0 - smoothstep(0.0035, 0.011, abs(td))) * onTop;
        float lineVis = max(outerMask, smoothstep(0.006, 0.024, rem));
        vec3 lineCol = vec3(0.92, 0.76, 0.44) * max(vec3(0.55), Ld * 0.72) * u_params.z;
        col = mix(col, lineCol, onLine * (0.24 + 0.58 * lineVis));
        // 4. 进度 >= 85% 时对极少剩余毛刺叠轻柔金光脉冲，避免找茬
        float hintPulse = u_carve2.z;
        if (hintPulse > 0.001) {
            float needMask = max(outerMask * onTop, smoothstep(0.016, 0.050, rem) * (1.0 - outerMask) * onTop);
            vec3 glowCol = vec3(1.0, 0.86, 0.50) * max(vec3(0.65), Ld * 0.85) * u_params.z;
            col = mix(col, glowCol, needMask * hintPulse * 0.36);
        }
    }

    if (u_params2.z > 0.5) {
        vec3 disp = neutral_tonemap(col);
        ALBEDO = srgb_encode(clamp(disp, vec3(0.0), vec3(1.0)));
    } else {
        ALBEDO = clamp(col, vec3(0.0), vec3(12.0));
    }
}
