shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform sampler2D env_atlas : filter_linear, repeat_enable;

uniform vec4 u_j = vec4(1.5, 0.5, 0.5, 0.8);
uniform vec4 u_j2 = vec4(0.1, 0.5, 7.0, 0.0);
uniform vec3 u_hue = vec3(0.06, 0.55, 0.2);
uniform vec3 u_hue_deep = vec3(0.015, 0.36, 0.09);
uniform vec3 u_body = vec3(0.75, 0.80, 0.72);
uniform vec3 u_body_surf = vec3(0.75, 0.80, 0.72);
// x = surfaceZhong, y = coreReveal (0 = pre-cut surface only, 1 = post-cut organic blend)
uniform vec4 u_shell = vec4(0.5, 0.0, 0.0, 0.0);
uniform vec4 u_torch = vec4(0.0, 0.0, 0.0, 0.0);
// x = songhua (0/1), y = mang (0/1), z = crackR, w = outputMode
uniform vec4 u_flags = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec3 u_mang_axis = vec3(0.28, 0.94, 0.19);
uniform vec3 u_rind = vec3(0.5, 0.42, 0.3);
uniform vec4 u_crack = vec4(0.0, 1.0, 0.0, 99.0);
uniform vec4 u_crack2 = vec4(0.0, 1.0, 0.0, 99.0);
uniform vec4 u_crack3 = vec4(0.0, 1.0, 0.0, 99.0);
// x = dirt, y = moss, z = crack2R, w = crack3R
uniform vec4 u_flaw = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec3 u_flaw_col = vec3(0.09, 0.11, 0.08);
uniform vec2 u_env_log = vec2(-14.0, 24.0);
uniform vec4 u_key_dir = vec4(-0.4, 0.82, -0.45, 0.65);
uniform vec3 u_key_col = vec3(1.0, 0.95, 0.88);
uniform vec4 u_rim_dir = vec4(0.65, 0.35, 0.65, 0.25);
uniform vec3 u_rim_col = vec3(0.55, 0.65, 0.85);
// xyz = overhead hemisphere ambient, w = stageMix (0 = studio, 1 = aligned 2D stage)
uniform vec4 u_amb_sky = vec4(0.62, 0.58, 0.50, 0.0);
// xyz = upward ground bounce color (e.g. green felt)
uniform vec4 u_amb_gnd = vec4(0.16, 0.27, 0.23, 0.0);
// x = world tableY, y = AO fade height, z = AO strength, w = enabled (0/1)
uniform vec4 u_ground = vec4(0.0, 0.42, 0.0, 0.0);

varying vec3 v_rp;
varying vec4 v_col;
varying vec3 v_n_obj;
varying float v_depth;

void vertex() {
    v_rp = VERTEX;
    v_col = VERTEX_COLOR;
    v_n_obj = NORMAL;
    v_depth = UV.x;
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

vec2 jadeFast(vec3 p) {
    uint s = uint(u_j2.z + 0.5);
    vec3 q = p * u_j.x;
    float g = jfbm(q, 2, s + 5u) * 0.5 + 0.5;
    float green = smoothstep(u_j.y, u_j.y + 0.16, g);
    float vv = max(0.0, 1.0 - abs(jn(q * 1.9 + 7.0, s + 9u)));
    green = max(green, pow(vv, 8.0) * u_j.z);
    float clump = smoothstep(0.32, 0.68, jn(vec3(p.x * 2.3 + 5.2, p.y * 2.3, p.z * 2.3 - 3.1), s + 11u) * 0.5 + 0.5);
    float cotton = min(1.0, clump * u_j2.x);
    return vec2(green, cotton);
}

float rindHeight(vec3 p, float fineLod) {
    vec3 warp = vec3(
        jn(p * 2.6 + vec3(3.1, 0.0, 1.7), 61u),
        jn(p * 2.6 + vec3(7.4, 5.2, 0.0), 67u),
        jn(p * 2.6 + vec3(0.0, 2.9, 8.3), 71u)
    ) * 0.16;
    vec3 pw = p + warp;
    float ridge1 = 1.0 - abs(jfbm(pw * 3.4, 3, 91u));
    float ridge2 = 1.0 - abs(jn(pw * 9.5, 109u));
    float sand = jn(p * 28.0, 131u) * 0.5 + 0.5;
    float grit = (jn(p * 52.0, 149u) * 0.5 + 0.5) * fineLod;
    return ridge1 * 0.48 + ridge2 * 0.24 + sand * 0.18 + grit * 0.10;
}

vec3 jadeSurf(vec3 p, vec3 bodyCol, out float cot, out float flawRough) {
    vec4 gc = jadeAt4(p);
    vec3 hue = mix(u_hue, u_hue_deep, smoothstep(0.45, 1.0, gc.x));
    vec3 alb = mix(bodyCol, hue, gc.x);
    alb = mix(alb, u_flaw_col, gc.w * 0.58);
    alb = mix(alb, vec3(0.06, 0.05, 0.05), gc.z * 0.92);
    cot = gc.y;
    flawRough = clamp(gc.y * 0.35 + gc.z * 0.25 + gc.w * 0.25, 0.0, 0.65);
    return mix(alb, vec3(0.96, 0.96, 0.94), gc.y * 0.88);
}

vec3 sample_env_strip(vec3 w, float strip_idx) {
    float az = (abs(w.x) + abs(w.z) > 1e-6) ? atan(w.x, w.z) : 0.0;
    float u = fract(az * 0.15915494 + 0.5);
    float v_local = clamp(acos(clamp(w.y, -1.0, 1.0)) * 0.31830989, 0.00390625, 0.99609375);
    float v = (strip_idx + v_local) * 0.125;
    vec3 enc = textureLod(env_atlas, vec2(u, v), 0.0).rgb;
    return exp2(enc * u_env_log.y + u_env_log.x);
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

void fragment() {
    float fw = clamp(length(fwidth(v_rp)), 0.004, 0.12);
    float fineLod = 1.0 - smoothstep(0.018, 0.068, fw);
    float h0 = rindHeight(v_rp, fineLod);

    float winRaw = v_col.a + (h0 - 0.55) * 0.14;
    float inner = smoothstep(0.34, 0.62, winRaw);
    float frostCollar = smoothstep(0.24, 0.40, winRaw) * (1.0 - smoothstep(0.42, 0.60, winRaw));
    float wetHalo = smoothstep(0.06, 0.28, winRaw) * (1.0 - smoothstep(0.32, 0.52, winRaw));

    uint cSeed = uint(u_j2.z + 0.5);
    float coreW = 0.0;
    if (u_shell.y > 0.001) {
        float nWarp1 = jfbm(v_rp * 1.65 + vec3(5.3, -3.7, 2.9), 3, cSeed + 101u);
        float nWarp2 = jfbm(v_rp * 3.8 + vec3(nWarp1 * 1.8, -nWarp1 * 1.4, 4.1), 2, cSeed + 137u);
        vec3 biasDir = normalize(vec3(
            jh(ivec3(11, 2, 7), cSeed + 151u) - 0.5,
            jh(ivec3(3, 19, 5), cSeed + 157u) - 0.5,
            jh(ivec3(17, 7, 13), cSeed + 163u) - 0.5
        ) + vec3(0.01));
        float asym = dot(v_rp, biasDir) * 0.16;
        float organicD = v_depth + nWarp1 * 0.24 + nWarp2 * 0.10 + asym;
        coreW = smoothstep(0.12, 0.62, organicD) * clamp(u_shell.y, 0.0, 1.0);
    }
    float zz = mix(u_shell.x, u_j2.y, coreW);
    vec3 bodyCol = mix(u_body_surf, u_body, coreW);
    float bean = 1.0 - smoothstep(0.18, 0.60, zz);
    float ice = smoothstep(0.36, 0.88, zz);

    vec3 V = normalize(CAMERA_POSITION_WORLD - VERTEX);
    vec3 nRaw = normalize(v_n_obj);
    vec3 col0 = MODEL_NORMAL_MATRIX[0];
    vec3 col1 = MODEL_NORMAL_MATRIX[1];
    vec3 col2 = MODEL_NORMAL_MATRIX[2];
    vec3 vObj = normalize(vec3(dot(col0, -V), dot(col1, -V), dot(col2, -V)));
    vec3 rayIn = refract(vObj, nRaw, 0.6024);
    if (dot(rayIn, rayIn) < 0.001) { rayIn = -nRaw; }
    rayIn = normalize(rayIn);

    float cot;
    float flawRough;
    vec3 jc = jadeSurf(v_rp, bodyCol, cot, flawRough);

    float maxCore = 0.0;
    vec4 crArr[3];
    crArr[0] = u_crack; crArr[1] = u_crack2; crArr[2] = u_crack3;
    float crRad[3];
    crRad[0] = u_flags.z; crRad[1] = u_flaw.z; crRad[2] = u_flaw.w;
    for (int ci = 0; ci < 3; ci++) {
        float crR = crRad[ci];
        if (crR > 0.005) {
            vec4 crV = crArr[ci];
            float inDisc = step(length(v_rp - crV.xyz * crV.w), crR);
            float cd = abs(crackSD(v_rp, crV, cSeed));
            float isMaj = step(0.70, crR);
            float crCoreW = mix(0.0055, 0.0115, isMaj);
            float haloW = mix(0.014, 0.025, isMaj);
            float crCoreA = mix(0.68, 0.94, isMaj);
            float haloA = mix(0.30, 0.48, isMaj);
            float crCore = (1.0 - smoothstep(0.0, crCoreW, cd)) * inDisc;
            float halo = (1.0 - smoothstep(crCoreW * 0.6, haloW, cd)) * (1.0 - crCore) * inDisc;
            jc = mix(jc, vec3(0.88, 0.87, 0.84), halo * haloA);
            jc = mix(jc, vec3(0.09, 0.07, 0.06), crCore * crCoreA);
            maxCore = max(maxCore, crCore * isMaj);
        }
    }

    // 豆种斜向扭曲晶体粒感（无晶格圆点/黑坑，呈白雾干粉质感）
    vec3 rotP = vec3(
        v_rp.x * 0.80 + v_rp.z * 0.60,
        v_rp.y * 0.86 - v_rp.x * 0.51,
        v_rp.z * 0.78 + v_rp.y * 0.62
    );
    float nCellW = jn(rotP * 7.5, cSeed + 209u);
    vec3 grainP = rotP * 26.0 + vec3(nCellW * 1.9, -nCellW * 1.5, nCellW * 1.3);
    float gCoarse = jn(grainP, cSeed + 211u);
    float gFine = jn(grainP * 2.1 + vec3(4.2, -3.1, 1.7), cSeed + 223u) * fineLod;
    float grainVal = gCoarse * 0.60 + gFine * 0.40;
    float grainSpec = smoothstep(0.55, 0.92, abs(jn(grainP * 2.4 + vec3(V.x * 2.0, V.y * 2.0, 0.0), cSeed + 241u))) * fineLod;

    // 不透干粉漫反射（豆种 / 粗糯：干白米汤质感，色淡偏粉哑光）
    float lumaJc = dot(jc, vec3(0.299, 0.587, 0.114));
    vec3 dryCol = mix(jc, vec3(lumaJc * 1.04) + vec3(0.05, 0.05, 0.03), bean * 0.48);
    dryCol = mix(dryCol, dryCol * 1.12 + vec3(0.05, 0.05, 0.04), max(0.0, grainVal) * bean * 0.55);
    dryCol = dryCol * (1.0 + grainVal * 0.06 * bean) + vec3(0.07, 0.07, 0.05) * bean;
    vec3 jDiff = dryCol * 0.90;

    // 半透双层 Beer-Lambert 光学纵深（糯冰 -> 冰种 -> 玻璃种）
    float deepCot = cot;
    if (inner > 0.05 && ice > 0.01) {
        float sigma = mix(10.5, 1.55, pow(ice, 0.78));
        float dScale = mix(0.40, 1.25, ice);
        vec3 T = vec3(1.0);
        vec3 L = vec3(0.0);
        vec3 glassBody = bodyCol * vec3(0.30, 0.50, 0.42);

        float ds1 = 0.065 * dScale;
        float ss1 = sigma * (1.0 + cot * 5.5);
        vec3 sa1 = -log(max(jc, vec3(0.025))) * mix(0.24, 0.52, ice) * (1.0 - cot * 0.75);
        L += T * (1.0 - exp(-ss1 * ds1)) * mix(glassBody, jc, 0.76);
        T *= exp(-(vec3(ss1 * 0.78) + sa1) * ds1);

        float ds2 = 0.14 * dScale;
        vec3 sp2 = v_rp + rayIn * (ds1 + ds2);
        vec2 gc2 = jadeFast(sp2);
        vec3 hue2 = mix(u_hue, u_hue_deep, smoothstep(0.35, 0.95, gc2.x));
        vec3 vivid2 = pow(max(hue2, vec3(0.004)), vec3(1.22)) * 1.18;
        vec3 alb2 = mix(glassBody, vivid2, gc2.x);
        alb2 = mix(alb2, vec3(0.92, 0.96, 0.96), gc2.y * 0.85);
        float ss2 = sigma * (1.0 + gc2.y * 6.5);
        vec3 sa2 = -log(max(alb2, vec3(0.025))) * mix(0.30, 0.60, ice) * (1.0 - gc2.y * 0.8);
        L += T * (1.0 - exp(-ss2 * ds2)) * alb2 * 0.88;
        T *= exp(-(vec3(ss2 * 0.80) + sa2) * ds2);
        deepCot = max(deepCot, gc2.y * 0.7);

        vec3 deepVoid = bodyCol * vec3(0.07, 0.15, 0.13);
        L += T * deepVoid;
        L = mix(L, vec3(0.05, 0.04, 0.04), maxCore * 0.88);
        jDiff = mix(jDiff, L, smoothstep(0.0, 1.0, ice));
    }

    float mBroad = jfbm(v_rp * 1.9 + vec3(h0 * 0.35), 3, 73u) * 0.5 + 0.5;
    float mPatch = 1.0 - abs(jn(v_rp * 5.8 + vec3(h0 * 0.25), 83u));
    float mSand = jn(v_rp * 30.0, 3u) * 0.5 + 0.5;
    float mGrit = mix(0.5, jn(v_rp * 56.0, 29u) * 0.5 + 0.5, fineLod);
    vec3 rind = u_rind * (0.48 + 0.58 * mBroad) * (0.80 + 0.30 * mPatch) * (0.84 + 0.30 * mSand) * (0.90 + 0.20 * mGrit);
    float trough = 1.0 - smoothstep(0.36, 0.72, h0);
    vec3 warmDust = u_rind * vec3(1.18, 1.04, 0.86) + vec3(0.005, 0.004, 0.0025);
    rind = mix(rind, warmDust, trough * 0.38);

    float g0 = jadeAt(v_rp * 0.90).x;
    float clump = smoothstep(0.05, 0.45, jn(v_rp * 5.0, 41u));
    float dots = smoothstep(0.42, 0.62, jn(v_rp * 36.0, 57u));
    float speck = dots * clump * smoothstep(0.25, 0.65, g0) * u_flags.x;
    rind = mix(rind, vec3(0.12, 0.26, 0.1), speck * 0.85);
    float band = (1.0 - smoothstep(0.05, 0.14, abs(dot(normalize(v_rp + vec3(1e-5)), normalize(u_mang_axis)) + 0.06 * jn(v_rp * 4.0, 9u)))) * u_flags.y;
    rind = mix(rind, rind * vec3(0.66, 0.64, 0.58), band * 0.9);
    rind *= 1.0 - wetHalo * 0.24;

    vec3 albedo = mix(rind * v_col.rgb, jDiff, inner);
    vec3 frostCol = mix(u_rind * 1.35 + vec3(0.06, 0.07, 0.06), u_body_surf * 0.58, 0.40);
    albedo = mix(albedo, frostCol * (0.68 + 0.32 * v_col.r), frostCollar * 0.22);

    vec3 nObj = normalize(v_n_obj);
    if (inner < 0.98) {
        float eps = 0.014;
        float hx = rindHeight(v_rp + vec3(eps, 0.0, 0.0), fineLod);
        float hy = rindHeight(v_rp + vec3(0.0, eps, 0.0), fineLod);
        float hz = rindHeight(v_rp + vec3(0.0, 0.0, eps), fineLod);
        vec3 gObj = vec3(hx - h0, hy - h0, hz - h0) / eps;
        vec3 gTan = gObj - nObj * dot(gObj, nObj);
        float bumpStr = 0.14 * (1.0 - inner) * (1.0 - 0.35 * band);
        nObj = normalize(nObj - gTan * bumpStr);
    }
    if (inner > 0.05 && bean > 0.02) {
        float ge = 0.012;
        float gx = jn(grainP + vec3(ge * 26.0, 0.0, 0.0), cSeed + 211u) - gCoarse;
        float gy = jn(grainP + vec3(0.0, ge * 26.0, 0.0), cSeed + 211u) - gCoarse;
        float gz = jn(grainP + vec3(0.0, 0.0, ge * 26.0), cSeed + 211u) - gCoarse;
        vec3 gJ = vec3(gx, gy, gz) / ge;
        vec3 gJT = gJ - nObj * dot(gJ, nObj);
        nObj = normalize(nObj - gJT * (0.0022 * bean * inner * fineLod));
    }
    vec3 N = normalize(MODEL_NORMAL_MATRIX * nObj);

    float ndv = max(dot(N, V), 0.0);
    float stageMix = clamp(u_amb_sky.w, 0.0, 1.0);
    float innerRough = clamp(mix(0.78, 0.11, pow(zz, 0.85)) + flawRough + maxCore * 0.45 + stageMix * 0.06, 0.09, 0.92);
    float rough = mix(0.90 - 0.12 * band - 0.24 * wetHalo, innerRough, inner);
    vec3 keyDir = normalize(u_key_dir.xyz);
    vec3 rimDir = normalize(u_rim_dir.xyz);
    float ndl = max(dot(N, keyDir), 0.0);
    float ndlRim = max(dot(N, rimDir), 0.0);
    vec3 H = normalize(keyDir + V);
    float specPow = mix(8.0, 96.0, pow(1.0 - rough, 1.25));
    float innerSpecAmt = mix(0.03, 0.42, pow(ice, 0.85)) * mix(1.0, 0.72, stageMix);
    float spec = pow(max(dot(N, H), 0.0), specPow) * mix(0.035 + 0.05 * wetHalo, innerSpecAmt, inner);
    spec += grainSpec * bean * inner * 0.14 * (0.4 + 0.6 * ndl);
    vec3 specCol = mix(vec3(1.0), u_key_col, stageMix * 0.75);

    vec3 irrad = sample_env_strip(N, 7.0) * 0.45;
    vec3 hemi = mix(u_amb_gnd.rgb, u_amb_sky.rgb, N.y * 0.5 + 0.5) * 0.60;
    irrad = mix(irrad, hemi, stageMix * mix(0.86, 0.48, inner));

    // 在固定 strip 内插值，严禁随 zz 跨 env_atlas strip 边界产生亮白环纹
    vec3 rDir = reflect(-V, N);
    float fres = 0.06 + 0.94 * pow(1.0 - ndv, 4.0);
    vec3 envBlur = sample_env_strip(rDir, 5.4);
    vec3 envSharp = sample_env_strip(rDir, 1.35);
    vec3 innerEnv = mix(envBlur, envSharp, smoothstep(0.15, 0.90, ice));
    float innerReflAmt = mix(0.03, 0.52, pow(ice, 0.85)) * (0.45 + 0.55 * fres);
    vec3 refl = (inner > 0.05)
        ? mix(envBlur * 0.04, innerEnv * innerReflAmt, inner)
        : (envBlur * 0.04);
    vec3 softRefl = (refl / (vec3(1.0) + refl * 0.42)) * vec3(1.00, 0.96, 0.86) * mix(0.24, 0.68, inner);
    refl = mix(refl, softRefl, stageMix);

    vec3 lit = albedo * (irrad + u_key_col * ndl * u_key_dir.w + u_rim_col * ndlRim * u_rim_dir.w) + refl + specCol * spec;

    // Tight value-proportional warm lantern rim & subtle painterly contour grounding
    float rindLuma = dot(u_rind, vec3(0.299, 0.587, 0.114));
    float fresTop = pow(1.0 - ndv, 4.2) * (0.20 + 0.80 * smoothstep(-0.1, 0.75, N.y));
    lit += u_rim_col * fresTop * mix(0.024 + 0.032 * rindLuma, 0.15, inner) * stageMix;
    float edgeInk = pow(1.0 - ndv, 2.4) * (1.0 - smoothstep(0.15, 0.75, N.y)) * (1.0 - inner) * stageMix;
    lit *= mix(1.0, 0.74, edgeInk);

    // Match painted courtyard shadow floor before contact AO
    lit = mix(lit, max(lit, vec3(0.006, 0.008, 0.007) * (1.0 - inner)), stageMix);

    // World-space table-contact AO & subtle green-felt underside bounce
    if (u_ground.w > 0.5) {
        float hAbove = max(0.0, VERTEX.y - u_ground.x);
        float aoH = max(0.05, u_ground.y);
        float gAo = mix(1.0 - u_ground.z, 1.0, smoothstep(0.0, aoH, hAbove));
        float downMask = smoothstep(0.25, -0.85, N.y);
        lit *= mix(1.0, gAo, 0.55 + 0.45 * downMask);
        float bounceBand = (1.0 - smoothstep(0.0, aoH * 1.4, hAbove)) * downMask * (1.0 - inner);
        lit += albedo * u_amb_gnd.rgb * bounceBand * 0.32;
    }

    // Dim ambient cleanly while holding the inspection torch
    float torchAmt = clamp(u_torch.w, 0.0, 1.0);
    lit *= mix(1.0, 0.22, torchAmt);

    // 冰种/玻璃种起荧起胶感（豆种不泛假光）
    vec3 iceFluor = mix(vec3(0.42, 0.72, 0.76), jc * 1.15, 0.48);
    lit += iceFluor * inner * ice * ice * (0.04 + 0.18 * pow(1.0 - ndv, 1.7) + 0.09 * ndl) * (1.0 - deepCot * 0.65);

    // 强光手电打灯（含真实隔裂阻光断影，多道裂隙联动）
    if (u_torch.w > 0.0) {
        float dist = length(v_rp - u_torch.xyz);
        float crackShadow = 1.0;
        float crackSeam = 0.0;
        for (int ci = 0; ci < 3; ci++) {
            float crR = crRad[ci];
            if (crR > 0.005) {
                vec4 crV = crArr[ci];
                float sd_p = crackSD(v_rp, crV, cSeed);
                float sd_t = crackSD(u_torch.xyz, crV, cSeed);
                float inCrackDisc = step(length(v_rp - crV.xyz * crV.w), crR);
                float isMajT = step(0.70, crR);
                float acrossCrack = step(0.0, -sd_p * sd_t) * smoothstep(0.0, 0.016, abs(sd_p)) * inCrackDisc;
                crackShadow = min(crackShadow, mix(1.0, mix(0.30, 0.06, isMajT), acrossCrack));
                float seam = (1.0 - smoothstep(0.0, 0.024, abs(sd_p))) * inCrackDisc;
                crackSeam = max(crackSeam, seam);
            }
        }

        float k = mix(13.5, 1.8, zz);
        float glow = exp(-dist * k) * u_torch.w * crackShadow;
        vec3 torchCol = jc;
        if (inner < 0.95 && dist < 1.6) {
            float tCot, tRough;
            vec3 subCol = jadeSurf(v_rp - nRaw * 0.095, bodyCol, tCot, tRough);
            torchCol = mix(subCol, jc, inner);
        }
        lit += torchCol * glow * mix(0.75, 3.0, inner) * (0.28 + 0.82 * zz * zz);
        lit += vec3(1.0, 0.97, 0.9) * exp(-dist * 34.0) * u_torch.w * 0.95 * crackShadow;
        lit *= mix(1.0, 0.06, crackSeam * clamp(exp(-dist * 3.8) * u_torch.w * 2.5, 0.0, 1.0));
    }

    ALBEDO = clamp(lit, vec3(0.0), vec3(12.0));
}
