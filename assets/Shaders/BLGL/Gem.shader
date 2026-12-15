shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform sampler2D plane_tex : filter_nearest, repeat_disable;
uniform sampler2D env_atlas : filter_linear, repeat_enable;

uniform vec3 u_cam_obj = vec3(0.0, 0.0, -4.0);
uniform vec3 u_rot_x = vec3(1.0, 0.0, 0.0);
uniform vec3 u_rot_y = vec3(0.0, 1.0, 0.0);
uniform vec3 u_rot_z = vec3(0.0, 0.0, 1.0);
uniform vec3 u_ior = vec3(1.53, 1.544, 1.56);
uniform vec3 u_sigma = vec3(0.4, 1.0, 0.25);

// x = numPlanes, y = numIncl, z = envI, w = light
uniform vec4 u_params = vec4(0.0, 0.0, 1.0, 1.0);
// x = frostLod, y = cloud, z = edge, w = seed
uniform vec4 u_params2 = vec4(5.5, 0.0, 0.0, 0.37);
// x = maxBounces, y = outputMode (0=ACES inv, 1=sRGB), z = logMin, w = logSpan
uniform vec4 u_params3 = vec4(6.0, 0.0, -14.0, 24.0);

uniform vec4 u_feather = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 u_feather_c = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec4 u_edge_col = vec4(1.0, 0.886, 0.69, 1.0);
uniform vec4 u_glow = vec4(0.0, 0.0, 0.0, 0.0);
// x = mode (0=none, 1=star, 2=catseye, 3=trapiche, 4=fluorescence), y = strength, z = tintShift, w = boost
uniform vec4 u_phenom = vec4(0.0, 0.0, 0.0, 0.0);
// x = uvOn, y = uvPulse, z = treatMode (0=none, 1=lead_glass, 2=oil), w = loupeZoom
uniform vec4 u_lab = vec4(0.0, 0.0, 0.0, 0.0);

varying vec3 v_pos;
varying vec3 v_n;
varying vec4 v_bary_fid;
varying float v_emask;

void vertex() {
    v_pos = VERTEX;
    v_n = NORMAL;
    v_bary_fid = vec4(VERTEX_COLOR.rgb, UV.x);
    v_emask = UV.y;
}

vec4 decode16(float col, float rowHi, float rowLo) {
    float u = (col + 0.5) / 192.0;
    vec4 hi = textureLod(plane_tex, vec2(u, (rowHi + 0.5) / 6.0), 0.0);
    vec4 lo = textureLod(plane_tex, vec2(u, (rowLo + 0.5) / 6.0), 0.0);
    vec4 qh = floor(hi * 255.0 + 0.5);
    vec4 ql = floor(lo * 255.0 + 0.5);
    return (qh * 256.0 + ql) * (8.0 / 65535.0) - 4.0;
}

vec4 planeAt(int i) {
    return decode16(float(i), 0.0, 1.0);
}

vec4 infoAt(int i) {
    float u = (float(i) + 0.5) / 192.0;
    return textureLod(plane_tex, vec2(u, 2.5 / 6.0), 0.0);
}

vec4 inclAt(int i) {
    return decode16(float(i), 3.0, 4.0);
}

vec4 inclColAt(int i) {
    float u = (float(i) + 0.5) / 192.0;
    vec4 c = textureLod(plane_tex, vec2(u, 5.5 / 6.0), 0.0);
    c.a = c.a * 4.0 - 2.0;
    return c;
}

vec3 sample_env_strip(vec3 w, float strip_idx) {
    float az = (abs(w.x) + abs(w.z) > 1e-6) ? atan(w.x, w.z) : 0.0;
    float u = fract(az * 0.15915494 + 0.5);
    float v_local = clamp(acos(clamp(w.y, -1.0, 1.0)) * 0.31830989, 0.00390625, 0.99609375);
    float v = (strip_idx + v_local) * 0.125;
    vec3 enc = textureLod(env_atlas, vec2(u, v), 0.0).rgb;
    return exp2(enc * u_params3.w + u_params3.z);
}

vec3 env(vec3 dObj, float lod) {
    vec3 w = normalize(u_rot_x * dObj.x + u_rot_y * dObj.y + u_rot_z * dObj.z);
    float l = clamp(lod, 0.0, 7.0);
    float s0 = floor(l);
    float s1 = min(7.0, s0 + 1.0);
    float t = l - s0;
    vec3 a = sample_env_strip(w, s0);
    if (t < 0.01) { return a * u_params.z; }
    vec3 b = sample_env_strip(w, s1);
    return mix(a, b, t) * u_params.z;
}

vec3 hash3(vec3 p) {
    p = fract(p * vec3(443.897, 441.423, 437.195) + u_params2.w);
    p += dot(p, p.yzx + 19.19);
    return fract((p.xxy + p.yzz) * p.zyx);
}

vec3 vnoise3(vec3 p) {
    vec3 i = floor(p);
    vec3 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(mix(hash3(i), hash3(i + vec3(1.0, 0.0, 0.0)), f.x),
            mix(hash3(i + vec3(0.0, 1.0, 0.0)), hash3(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
        mix(mix(hash3(i + vec3(0.0, 0.0, 1.0)), hash3(i + vec3(1.0, 0.0, 1.0)), f.x),
            mix(hash3(i + vec3(0.0, 1.0, 1.0)), hash3(i + vec3(1.0, 1.0, 1.0)), f.x), f.y),
        f.z
    );
}

vec3 frostN(vec3 n, vec3 p, float pol) {
    if (pol > 0.995) { return n; }
    vec3 j = (vnoise3(p * 7.0) - 0.5) + (vnoise3(p * 19.0) - 0.5) * 0.5;
    return normalize(n + j * (1.0 - pol) * 0.32);
}

vec3 inclusions(vec3 p0, vec3 d, float tmax, inout vec3 add) {
    vec3 att = vec3(1.0);
    int numI = int(u_params.y + 0.5);
    for (int i = 0; i < 16; i++) {
        if (i >= numI) { break; }
        vec4 s = inclAt(i);
        vec3 oc = p0 - s.xyz;
        float b = dot(oc, d);
        float c = dot(oc, oc) - s.w * s.w;
        float h = b * b - c;
        if (h > 0.0) {
            float t = -b - sqrt(h);
            if (t > 0.0 && t < tmax) {
                float edge = clamp(h / max(s.w * s.w, 1e-6), 0.0, 1.0);
                vec4 ic = inclColAt(i);
                if (ic.a < 0.0) {
                    add += ic.rgb * (-ic.a) * edge * edge * 1.5;
                } else {
                    att *= mix(vec3(1.0), ic.rgb, ic.a * (0.55 + 0.45 * edge));
                }
            }
        }
    }
    if (u_feather_c.w > 0.0) {
        float dn = dot(u_feather.xyz, d);
        if (abs(dn) > 1e-4) {
            float t = (u_feather.w - dot(u_feather.xyz, p0)) / dn;
            if (t > 0.0 && t < tmax) {
                vec3 q = p0 + d * t;
                float r = length(q - u_feather_c.xyz) / u_feather_c.w;
                float n = hash3(floor(q * 34.0)).x;
                float m = smoothstep(1.0, 0.75, r + n * 0.25);
                att *= 1.0 - 0.55 * m;
                add += m * 0.35 * env(reflect(d, u_feather.xyz), 3.0);
            }
        }
    }
    return att;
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
    int fi = int(v_bary_fid.w + 0.5);
    vec4 info = infoAt(fi);
    float pol = info.x;
    vec3 N = normalize(v_n);
    vec3 P = v_pos;
    vec3 Vd = normalize(P - u_cam_obj);
    vec3 Nf = frostN(N, P, pol);
    float frostLod = u_params2.x;
    float cloud = u_params2.y;
    float lodS = (1.0 - pol) * frostLod;

    float iorG = u_ior.g;
    float F0 = pow((iorG - 1.0) / (iorG + 1.0), 2.0);
    float cosi = clamp(-dot(Vd, Nf), 0.0, 1.0);
    float Fr = F0 + (1.0 - F0) * pow(1.0 - cosi, 5.0);
    vec3 col = env(reflect(Vd, Nf), lodS) * Fr;

    vec3 d = refract(Vd, Nf, 1.0 / iorG);
    vec3 thr = vec3(1.0 - Fr);
    vec3 p = P;
    vec3 extra = vec3(0.0);
    float frostAcc = 1.0 - pol;

    int numP = int(u_params.x + 0.5);
    int maxB = int(u_params3.x + 0.5);

    for (int b = 0; b < 6; b++) {
        if (b >= maxB) { break; }
        float tmin = 1e9;
        int ei = -1;
        for (int i = 0; i < 192; i++) {
            if (i >= numP) { break; }
            vec4 pl = planeAt(i);
            float dn = dot(pl.xyz, d);
            if (dn > 1e-5) {
                float t = (pl.w - dot(pl.xyz, p)) / dn;
                if (t < tmin) { tmin = t; ei = i; }
            }
        }
        if (ei < 0) { break; }
        tmin = max(tmin, 0.0);
        thr *= inclusions(p, d, tmin, extra);
        thr *= exp(-u_sigma * tmin);
        p += d * tmin;
        vec4 pl = planeAt(ei);
        float pe = infoAt(ei).x;
        frostAcc = max(frostAcc, 1.0 - pe);
        vec3 n = frostN(pl.xyz, p, pe);
        float lodE = mix((1.0 - pe) * frostLod, 4.5, cloud * 0.6);
        float c = clamp(dot(d, n), 0.0, 1.0);
        float k = 1.0 - iorG * iorG * (1.0 - c * c);
        if (k > 0.0) {
            float ct = sqrt(k);
            float Fe = F0 + (1.0 - F0) * pow(1.0 - ct, 5.0);
            vec3 oR = refract(d, -n, u_ior.r);
            vec3 oG = refract(d, -n, u_ior.g);
            vec3 oB = refract(d, -n, u_ior.b);
            vec3 o = vec3(0.0);
            if (dot(oR, oR) > 0.0) { o.r = env(oR, lodE).r; }
            if (dot(oG, oG) > 0.0) { o.g = env(oG, lodE).g; }
            if (dot(oB, oB) > 0.0) { o.b = env(oB, lodE).b; }
            col += thr * (1.0 - Fe) * o;
            thr *= Fe;
        }
        d = reflect(d, n);
        if (max(thr.r, max(thr.g, thr.b)) < 0.015) { break; }
    }

    col += thr * env(d, 5.0) * 0.6;
    col += extra;

    vec3 body = exp(-u_sigma * 0.8);
    col = mix(col, env(N, 6.0) * body * 1.6 + col * 0.25, cloud);
    col = mix(col, (env(N, 6.5) * 0.9 + env(reflect(Vd, N), 5.0) * 0.6) * mix(vec3(1.0), body, 0.65), frostAcc * 0.55 * (1.0 - pol));
    col += u_glow.rgb * body;
    if (u_phenom.x > 0.5 && u_phenom.y > 0.01) {
        vec3 Lw = normalize(vec3(-0.32, 0.86, -0.40));
        vec3 L_obj = normalize(vec3(dot(u_rot_x, Lw), dot(u_rot_y, Lw), dot(u_rot_z, Lw)));
        vec3 V_in = normalize(u_cam_obj - P);
        vec3 H_obj = normalize(V_in + L_obj);
        float domeMask = smoothstep(-0.08, 0.25, N.y) * smoothstep(-0.1, 0.35, dot(N, H_obj));
        vec3 diff = N - H_obj;
        float d2 = dot(diff.xz, diff.xz);
        if (u_phenom.x < 1.5) {
            float r0 = exp(-pow(max(abs(diff.z), 0.0001), 1.35) * 30.0);
            float r1 = exp(-pow(max(abs(diff.x * 0.8660254 + diff.z * 0.5), 0.0001), 1.35) * 30.0);
            float r2 = exp(-pow(max(abs(diff.x * 0.8660254 - diff.z * 0.5), 0.0001), 1.35) * 30.0);
            float core = exp(-d2 * 22.0) * 0.9;
            float star = (r0 + r1 + r2 + core) * exp(-d2 * 3.0) * domeMask * u_phenom.y;
            col += mix(vec3(1.0, 0.97, 0.95), body + vec3(0.75), 0.35) * star * 1.45;
        } else if (u_phenom.x < 2.5) {
            float slit = exp(-pow(max(abs(diff.x), 0.0001), 1.3) * 38.0) * exp(-diff.z * diff.z * 2.2) * domeMask * u_phenom.y;
            float silkGlow = exp(-d2 * 4.5) * 0.25 * domeMask * u_phenom.y;
            col += vec3(1.0, 0.96, 0.80) * (slit * 1.85 + silkGlow);
        } else if (u_phenom.x < 3.5) {
            float rad = length(P.xz);
            vec2 pn = P.xz / max(rad, 0.001);
            float s0 = 1.0 - smoothstep(0.04, 0.11, abs(pn.y));
            float s1 = 1.0 - smoothstep(0.04, 0.11, abs(pn.x * 0.8660254 + pn.y * 0.5));
            float s2 = 1.0 - smoothstep(0.04, 0.11, abs(pn.x * 0.8660254 - pn.y * 0.5));
            float hexCore = 1.0 - smoothstep(0.10, 0.17, rad);
            float spokeMask = clamp(max(max(s0, max(s1, s2)) * smoothstep(0.08, 0.15, rad), hexCore), 0.0, 1.0) * u_phenom.y;
            col += mix(body, vec3(0.16, 0.96, 0.42), 0.55) * (1.0 - spokeMask) * 1.15 * u_phenom.y;
            col = mix(col, col * vec3(0.04, 0.07, 0.05), spokeMask * 0.92);
        } else {
            float fres = pow(1.0 - cosi, 2.2);
            col += body * vec3(1.18, 1.02, 1.12) * (0.24 + 0.48 * fres) * u_phenom.y;
        }
    }
    col *= u_params.w;

    if (u_lab.z > 0.5) {
        vec3 fnLab = vnoise3(P * 11.0 + 2.3);
        float fissure = pow(max(0.0, 1.0 - abs(fnLab.x - 0.5) * 4.2), 2.4);
        if (u_lab.w > 0.01 && u_lab.z < 1.5) {
            float viewShift = clamp(dot(Vd, normalize(fnLab - 0.5)) * 0.5 + 0.5, 0.0, 1.0);
            vec3 flashCol = mix(vec3(0.18, 0.52, 1.0), vec3(1.0, 0.44, 0.12), smoothstep(0.25, 0.75, viewShift));
            col += flashCol * fissure * u_lab.w * 0.95;
        }
        if (u_lab.x > 0.01 && u_lab.z < 1.5) {
            col += mix(vec3(0.35, 0.56, 0.95), vec3(0.95, 0.48, 0.24), fnLab.y) * fissure * u_lab.x * (0.48 + 0.25 * u_lab.y);
        } else if (u_lab.x > 0.01 && u_lab.z >= 1.5) {
            col += vec3(0.45, 0.85, 0.30) * fissure * u_lab.x * (0.30 + 0.18 * u_lab.y);
        }
    }

    float edgeStr = u_params2.z;
    if (edgeStr > 0.001) {
        float em = floor(v_emask + 0.5);
        float m0 = mod(em, 2.0);
        float m1 = mod(floor(em * 0.5), 2.0);
        float m2 = mod(floor(em * 0.25), 2.0);
        vec3 bb = v_bary_fid.rgb + (1.0 - vec3(m0, m1, m2));
        float e = min(bb.x, min(bb.y, bb.z));
        float w = fwidth(e) * 1.2;
        float edgeLine = 1.0 - smoothstep(0.0, max(w, 1e-4), e);
        col = mix(col, u_edge_col.rgb, edgeLine * edgeStr);
    }
    col += info.y * vec3(0.10, 0.07, 0.03);

    if (u_params3.y > 0.5) {
        vec3 disp = neutral_tonemap(col);
        ALBEDO = srgb_encode(clamp(disp, vec3(0.0), vec3(1.0)));
    } else {
        ALBEDO = clamp(col, vec3(0.0), vec3(16.0));
    }
}
