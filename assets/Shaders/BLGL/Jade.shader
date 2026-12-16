shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform sampler2D env_atlas : filter_linear, repeat_enable;
uniform sampler2D pol_map : filter_linear, repeat_enable;

uniform vec3 u_cam_obj = vec3(0.0, 0.0, -4.0);
uniform vec3 u_rot_x = vec3(1.0, 0.0, 0.0);
uniform vec3 u_rot_y = vec3(0.0, 1.0, 0.0);
uniform vec3 u_rot_z = vec3(0.0, 0.0, 1.0);
uniform mat4 u_to_rough;

// u_j: scale, thr, vein, warp
uniform vec4 u_j = vec4(1.5, 0.5, 0.5, 0.8);
// u_j2: cotton, zhong, seed, shapeId (0=bangle, 1=buckle, 2=cabochon)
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
// x = uvOn, y = uvPulse, z = treatMode (0=none, 1=b_jade, 2=oil), w = loupeZoom
uniform vec4 u_lab = vec4(0.0, 0.0, 0.0, 0.0);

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

float sdRoundBox2(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sdRoundBox3(vec3 p, vec3 b, float r) {
    vec3 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r;
}

float sdf(vec3 p, int shapeId) {
    if (shapeId == 0) {
        vec2 q = vec2(length(p.xz) - 1.0, p.y);
        return length(q) - 0.17;
    }
    if (shapeId == 1) {
        return sdRoundBox2(vec2(length(p.xz) - 0.66, p.y), vec2(0.34, 0.15), 0.13);
    }
    if (shapeId == 3) {
        return sdRoundBox3(p, vec3(0.62, 0.16, 0.92), 0.08);
    }
    if (shapeId == 4) {
        return sdRoundBox3(p, vec3(0.46, 0.36, 0.86), 0.05);
    }
    vec3 r = vec3(1.0, 0.5, 0.75);
    float k0 = length(p / r);
    float k1 = length(p / (r * r));
    float e = k0 * (k0 - 1.0) / max(k1, 1e-4);
    return max(e, -p.y - 0.02);
}

vec3 sdfN(vec3 p, int shapeId) {
    float h = 0.004;
    return normalize(vec3(
        sdf(p + vec3(h, 0.0, 0.0), shapeId) - sdf(p - vec3(h, 0.0, 0.0), shapeId),
        sdf(p + vec3(0.0, h, 0.0), shapeId) - sdf(p - vec3(0.0, h, 0.0), shapeId),
        sdf(p + vec3(0.0, 0.0, h), shapeId) - sdf(p - vec3(0.0, 0.0, h), shapeId)
    ));
}

vec2 polUV(vec3 p) {
    vec3 n = normalize(p + vec3(0.0, 1e-4, 0.0));
    return vec2(atan(n.z, n.x) / 6.2831853 + 0.5, acos(clamp(n.y, -1.0, 1.0)) / 3.14159265);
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
    int shapeId = int(u_j2.w + 0.5);
    float blank = u_params.w;
    vec3 V = normalize(v_pos - u_cam_obj);
    vec3 N = normalize(v_n);
    if (blank > 0.001) {
        vec3 fn = normalize(cross(dFdx(v_pos), dFdy(v_pos)));
        if (dot(fn, V) > 0.0) { fn = -fn; }
        N = normalize(mix(N, fn, blank));
    }

    float pol = texture(pol_map, polUV(v_pos)).r * (1.0 - blank);
    float ior = 1.66;
    float F0 = 0.062;
    float cosi = clamp(-dot(V, N), 0.0, 1.0);
    float F = F0 + (1.0 - F0) * pow(1.0 - cosi, 5.0);
    vec3 refl = env(reflect(V, N), (1.0 - pol) * 6.0) * mix(0.2, 1.0, pol);
    vec3 d = refract(V, N, 1.0 / ior);

    vec3 Ls = (env(vec3(0.0, 1.0, 0.0), 7.0) * 0.6 + env(d, 6.0) * 0.4 + env(-V, 6.5) * 0.35) * 1.1;
    float maxL = (shapeId == 2) ? 1.5 : ((shapeId == 4) ? 1.15 : ((shapeId == 3) ? 0.85 : ((shapeId == 1) ? 0.75 : 0.6)));
    int steps = int(u_params2.y + 0.5);
    float ds = maxL / max(float(steps), 1.0);
    float mm = u_params.x;
    float sMm = u_params2.x * mm;
    float crackR = u_params2.w;

    vec3 T = vec3(1.0);
    vec3 L = vec3(0.0);
    vec3 p = v_pos;
    bool out_ = false;
    uint cSeed = uint(u_j2.z + 0.5);
    float prevC1 = 0.0;
    float prevC2 = 0.0;
    float prevC3 = 0.0;

    for (int i = 0; i < 22; i++) {
        if (i >= steps) { break; }
        p += d * ds;
        if (sdf(p, shapeId) > 0.0) { out_ = true; break; }
        float cot;
        vec3 pr;
        vec3 alb = jadeCol(p, cot, pr);
        float ss = sMm * (1.0 + cot * 7.0);
        vec3 sa = -log(max(alb, vec3(0.02))) * 0.1 * mm * (1.0 - cot);
        L += T * (1.0 - exp(-ss * ds)) * alb * Ls;
        T *= exp(-(vec3(ss) + sa) * ds);
        float c1 = (crackR > 0.005) ? crackSD(pr, u_crack, cSeed) : 0.0;
        if (i > 0 && crackR > 0.005 && c1 * prevC1 < 0.0 && length(pr - u_crack.xyz * u_crack.w) < crackR) {
            L += T * (Ls * 0.42 + vec3(0.06, 0.04, 0.03));
            T *= 0.48;
        }
        float c2 = (u_flaw.z > 0.005) ? crackSD(pr, u_crack2, cSeed) : 0.0;
        if (i > 0 && u_flaw.z > 0.005 && c2 * prevC2 < 0.0 && length(pr - u_crack2.xyz * u_crack2.w) < u_flaw.z) {
            L += T * (Ls * 0.42 + vec3(0.06, 0.04, 0.03));
            T *= 0.48;
        }
        float c3 = (u_flaw.w > 0.005) ? crackSD(pr, u_crack3, cSeed) : 0.0;
        if (i > 0 && u_flaw.w > 0.005 && c3 * prevC3 < 0.0 && length(pr - u_crack3.xyz * u_crack3.w) < u_flaw.w) {
            L += T * (Ls * 0.42 + vec3(0.06, 0.04, 0.03));
            T *= 0.48;
        }
        prevC1 = c1;
        prevC2 = c2;
        prevC3 = c3;
    }

    if (out_) {
        for (int k = 0; k < 4; k++) {
            float s = sdf(p, shapeId);
            p -= d * s;
        }
        vec3 Ne = sdfN(p, shapeId);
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
    col = mix(col, Ls * u_body * 0.75 + col * 0.35, (1.0 - pol) * 0.5);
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
                col = mix(col, vec3(0.78, 0.77, 0.74) * Ls * 0.75, cHalo * mix(0.24, 0.38, isMajS));
                col = mix(col, vec3(0.04, 0.03, 0.03), cCore * mix(0.62, 0.88, isMajS));
            }
        }
    }
    col *= u_params.z;

    if (u_lab.z > 0.5) {
        if (u_lab.w > 0.01 && u_lab.z < 1.5) {
            float e1 = abs(jfbm(v_pos * 18.0 + 3.1, 2, uint(u_j2.z + 41.0)));
            float etch = pow(max(0.0, 1.0 - e1 * 4.2), 3.0) * clamp(u_lab.w, 0.0, 1.0);
            col = mix(col, vec3(0.08, 0.10, 0.09), clamp(etch * 0.78, 0.0, 0.85));
            col += vec3(0.32, 0.36, 0.34) * etch * 0.25;
        }
        if (u_lab.x > 0.01 && u_lab.z < 1.5) {
            vec3 prLab = (u_to_rough * vec4(v_pos, 1.0)).xyz;
            float nLab = abs(jfbm(prLab * 6.5 + 1.7, 3, uint(u_j2.z + 29.0)));
            float web = pow(max(0.0, 1.0 - nLab * 3.0), 2.2);
            float rimGlow = pow(1.0 - cosi, 2.0) * 0.45 + 0.55;
            col += vec3(0.28, 0.64, 1.0) * (web * 1.15 + 0.14 * rimGlow) * u_lab.x * (0.72 + 0.35 * u_lab.y);
        } else if (u_lab.x > 0.01 && u_lab.z >= 1.5) {
            float oilWeb = pow(max(0.0, 1.0 - abs(jfbm(v_pos * 12.0, 2, uint(u_j2.z + 19.0))) * 4.5), 2.0);
            col += vec3(0.45, 0.82, 0.32) * oilWeb * u_lab.x * 0.28;
        }
    }

    if (u_params2.z > 0.5) {
        vec3 disp = neutral_tonemap(col);
        ALBEDO = srgb_encode(clamp(disp, vec3(0.0), vec3(1.0)));
    } else {
        ALBEDO = clamp(col, vec3(0.0), vec3(12.0));
    }
}
