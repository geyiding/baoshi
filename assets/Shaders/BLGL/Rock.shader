shader_type spatial;
render_mode shading_model_pbr, cull_back;

uniform float u_scale = 5.5;
uniform float u_bump = 0.28;
uniform float u_roughness = 0.86;
uniform float u_wet_darken = 0.54;
uniform float u_sparkle = 0.35;
uniform float u_hard_rock = 0.0;
uniform float u_strata_strength = 0.0;
uniform float u_crease_strength = 0.0;
uniform float u_crack_strength = 0.0;

varying vec3 v_obj;
varying vec3 v_objN;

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

vec2 h22(vec2 p) {
    vec3 p3 = fract(vec3(p.x, p.y, p.x) * vec3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + vec3(33.33));
    return fract((p3.xx + p3.yz) * p3.zy);
}

vec3 vor2(vec2 x) {
    vec2 n = floor(x);
    vec2 f = fract(x);
    float d1 = 8.0;
    float d2 = 8.0;
    float cellH = 0.0;
    float cellH2 = 0.0;
    for (int y = -1; y <= 1; y++) {
        for (int x0 = -1; x0 <= 1; x0++) {
            vec2 g = vec2(float(x0), float(y));
            vec2 o = h22(n + g);
            vec2 r = g + o - f;
            float d = dot(r, r);
            if (d < d1) {
                d2 = d1;
                d1 = d;
                cellH = o.x;
                cellH2 = o.y;
            } else if (d < d2) {
                d2 = d;
            }
        }
    }
    return vec3(sqrt(d2) - sqrt(d1), cellH, cellH2);
}

vec3 triVor(vec3 wp, vec3 nw, float sc) {
    vec3 q = wp * sc + vec3(vn3(wp * (sc * 2.1)) - 0.5, vn3(wp * (sc * 2.1) + vec3(7.3)) - 0.5, vn3(wp * (sc * 2.1) + vec3(13.1)) - 0.5) * 0.24;
    vec3 res = vec3(0.0);
    float wsum = 0.0;
    float wx = smoothstep(0.05, 0.18, nw.x);
    float wy = smoothstep(0.05, 0.18, nw.y);
    float wz = smoothstep(0.05, 0.18, nw.z);
    if (wx > 0.001) {
        res += vor2(q.yz) * wx;
        wsum += wx;
    }
    if (wy > 0.001) {
        res += vor2(q.xz + vec2(17.3, -9.1)) * wy;
        wsum += wy;
    }
    if (wz > 0.001) {
        res += vor2(q.xy + vec2(-5.7, 21.9)) * wz;
        wsum += wz;
    }
    return res / max(wsum, 0.001);
}

void vertex() {
    v_obj = VERTEX;
    v_objN = NORMAL;
}

void fragment() {
    vec3 p = v_obj * u_scale;
    float h0 = rockH(p);
    vec3 N = normalize(NORMAL);
    vec3 dpdx = dFdx(VERTEX);
    vec3 dpdy = dFdy(VERTEX);
    vec3 r1 = cross(dpdy, N);
    vec3 r2 = cross(N, dpdx);
    float det = dot(dpdx, r1);
    float H = (u_hard_rock <= 0.001)
        ? (h0 * (u_bump / max(u_scale, 0.5)))
        : (h0 * 0.032 * (u_bump / 0.42));
    vec3 dH = vec3(dFdx(H), dFdy(H), 0.0);
    if (abs(det) > 1e-8) {
        vec3 grad = sign(det) * (dH.x * r1 + dH.y * r2);
        float gLen = length(grad);
        float maxG = abs(det) * 0.65;
        if (gLen > maxG && gLen > 1e-8) {
            grad *= (maxG / gLen);
        }
        vec3 nCand = abs(det) * N - grad;
        float nCandLen = length(nCand);
        if (nCandLen > 1e-6) {
            N = nCand / nCandLen;
        }
    }
    if (dot(N, VIEW) < 0.16) {
        vec3 nv = N * 0.5 + VIEW * 0.86;
        float nvl = length(nv);
        if (nvl > 1e-6) N = nv / nvl;
    }

    if (u_hard_rock <= 0.001) {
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
    } else {
        vec3 nObjLen = v_objN;
        float nL = length(nObjLen);
        vec3 nObj = (nL > 1e-5) ? (nObjLen / nL) : vec3(0.0, 0.0, -1.0);
        vec3 aN = abs(nObj);
        vec3 aN2 = aN * aN;
        vec3 nw = aN2 * aN2;
        nw /= max(nw.x + nw.y + nw.z, 1e-4);

        vec3 tv = triVor(v_obj, nw, 0.80);
        vec3 tv2 = triVor(v_obj + vec3(4.7, -2.9, 6.1), nw, 1.75);
        float va = COLOR.a;
        float qRaw = clamp((0.48 - va) * 2.08, 0.0, 1.0);
        float jRaw = clamp((va - 0.52) * 2.08, 0.0, 1.0);
        float vWarp = (vn3(v_obj * 3.8 + vec3(4.1, -2.7, 1.9)) - 0.5) * 0.36
                    + (vn3(v_obj * 9.5 + vec3(-6.3, 5.2, 3.1)) - 0.5) * 0.18
                    + (tv.y - 0.5) * 0.16;
        float qEdge = qRaw + vWarp * smoothstep(0.02, 0.22, qRaw);
        float jEdge = jRaw + vWarp * smoothstep(0.02, 0.22, jRaw);
        float qMask = smoothstep(0.46, 0.58, qEdge);
        float jMask = smoothstep(0.46, 0.58, jEdge);
        float vAny = max(qMask, jMask);
        float vEdgeRaw = max(qEdge, jEdge);
        float selv = smoothstep(0.36, 0.45, vEdgeRaw) * (1.0 - smoothstep(0.48, 0.56, vEdgeRaw));
        float veinLuma = vAny;
        float jointMask = smoothstep(0.20, 0.58, vn3(v_obj * 1.25 + vec3(9.2, -3.4, 5.1)));
        float seam1 = (1.0 - smoothstep(0.008, 0.044, tv.x)) * mix(0.55, 1.0, jointMask);
        float seam2 = (1.0 - smoothstep(0.005, 0.022, tv2.x)) * 0.34;
        float seam = clamp(seam1 + seam2, 0.0, 1.0) * mix(1.0, 0.42, veinLuma);
        float bevel = smoothstep(0.036, 0.082, tv.x) * (1.0 - smoothstep(0.082, 0.165, tv.x)) * mix(0.50, 1.0, jointMask);
        float slabShade = 0.78 + 0.40 * tv.y;

        vec3 upRef = (abs(N.y) < 0.9) ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0);
        vec3 rU = normalize(cross(upRef, N));
        vec3 rV = cross(N, rU);
        float edgeDamp = smoothstep(0.015, 0.095, tv.x);
        vec2 cellTilt = vec2(tv.y - 0.5, tv.z - 0.5) * 0.46 * edgeDamp * mix(1.0, 0.45, veinLuma);
        N = normalize(N + rU * cellTilt.x + rV * cellTilt.y);

        float bevelH = smoothstep(0.016, 0.13, tv.x) * 0.032 * mix(1.0, 0.35, veinLuma);
        vec3 dBevel = vec3(dFdx(bevelH), dFdy(bevelH), 0.0);
        if (abs(det) > 1e-8) {
            vec3 bGrad = sign(det) * (dBevel.x * r1 + dBevel.y * r2);
            float bLen = length(bGrad);
            float bMax = abs(det) * 0.55;
            if (bLen > bMax && bLen > 1e-8) {
                bGrad *= (bMax / bLen);
            }
            vec3 bCand = abs(det) * N - bGrad;
            float bCandLen = length(bCand);
            if (bCandLen > 1e-6) {
                N = bCand / bCandLen;
            }
        }
        if (dot(N, VIEW) < 0.18) {
            vec3 nv2 = N * 0.5 + VIEW * 0.86;
            float nvl2 = length(nv2);
            if (nvl2 > 1e-6) N = nv2 / nvl2;
        }

        float st = (v_obj.y * 0.82 - v_obj.x * 0.44 + v_obj.z * 0.18) * 2.6 + vn3(v_obj * 0.85) * 0.85;
        float sf = fract(st);
        float stLine = (1.0 - smoothstep(0.02, 0.08, min(sf, 1.0 - sf))) * mix(1.0, 0.55, veinLuma);
        float stBand = (sf < 0.5) ? 0.92 : 1.06;

        float dmg = clamp(UV.y, 0.0, 1.0);
        float crack = 0.0;
        float crackLip = 0.0;
        if (dmg > 0.02 && u_crack_strength > 0.001) {
            vec3 fv = triVor(v_obj + vec3(3.1, -1.7, 5.4), nw, 2.75);
            float cW = mix(0.042, 0.175, dmg);
            float c1 = 1.0 - smoothstep(cW * 0.22, cW, fv.x);
            float ridge = abs(vn3(v_obj * 6.2 + vec3(vn3(v_obj * 11.5) * 0.42)) - 0.5);
            float c2 = (1.0 - smoothstep(0.014, 0.055 * dmg + 0.020, ridge)) * smoothstep(0.16, 0.48, dmg);
            float fadeIn = smoothstep(0.02, 0.12, dmg);
            crack = clamp((c1 + c2 * 0.72) * fadeIn, 0.0, 1.0) * u_crack_strength;
            crackLip = smoothstep(cW, cW * 1.4, fv.x) * (1.0 - smoothstep(cW * 1.4, cW * 2.1, fv.x)) * fadeIn * u_crack_strength * 0.75;
        }

        float wetMask = clamp(UV.x, 0.0, 1.0) * smoothstep(0.04, 0.008, tv.x) * smoothstep(0.48, 0.78, vn3(p * 0.6));
        float hMod = 0.84 + 0.30 * h0;

        vec3 surfBase = COLOR.rgb;
        float hostLuma = dot(surfBase, vec3(0.3, 0.59, 0.11));
        float hostAO = clamp(hostLuma / 0.36, 0.42, 1.15);
        float qGrain = 0.88 + 0.20 * vn3(v_obj * 11.5) + 0.08 * smoothstep(0.38, 0.64, vn3(v_obj * vec3(7.0, 15.0, 7.0)));
        float jGrain = 0.86 + 0.22 * vn3(v_obj * 10.2 + vec3(2.3, -4.1, 1.7));
        vec3 qCol = vec3(0.76, 0.74, 0.69) * qGrain * hostAO;
        vec3 jCol = (vec3(0.34, 0.62, 0.48) + vec3(0.10, 0.14, 0.11) * smoothstep(0.55, 0.85, vn3(v_obj * 6.5))) * jGrain * hostAO;
        surfBase = mix(surfBase, qCol, qMask);
        surfBase = mix(surfBase, jCol, jMask * (1.0 - qMask * 0.5));
        surfBase *= mix(1.0, 0.66, selv * (1.0 - vAny * 0.4));

        vec3 gp = v_obj * 11.5;
        vec3 gCell = floor(gp);
        float gHash = h31(gCell + vec3(5.2, 11.7, 3.4));
        float gFleck = 0.0;
        if (gHash > 0.915 && qMask > 0.50) {
            vec3 gOff = vec3(h31(gCell + vec3(1.1)), h31(gCell + vec3(2.7)), h31(gCell + vec3(4.9))) * 0.42 - 0.21;
            gFleck = smoothstep(0.36, 0.10, length(fract(gp) - 0.5 - gOff)) * qMask;
        }
        surfBase = mix(surfBase, vec3(1.0, 0.78, 0.22), gFleck);

        NORMAL = N;
        ALBEDO = surfBase * hMod * slabShade
            * mix(1.0, stBand, u_strata_strength * 0.68)
            * mix(1.0, 0.28, seam * u_crease_strength)
            * mix(1.0, 0.64, stLine * u_strata_strength * 0.60)
            * mix(1.0, 1.07, bevel * u_crease_strength)
            * mix(1.0, 0.84, dmg * 0.35)
            * mix(1.0, 0.08, crack)
            * mix(1.0, u_wet_darken, wetMask)
            + vec3(0.13, 0.14, 0.16) * bevel * u_crease_strength
            + vec3(0.11, 0.12, 0.13) * crackLip;
        float baseRough = clamp(u_roughness - wetMask * 0.18 + (0.5 - h0) * 0.12 - bevel * 0.08 - vAny * 0.10 + crack * 0.15, 0.52, 0.98);
        ROUGHNESS = mix(baseRough, 0.26, gFleck);
        METALLIC = mix(0.02, 0.78, gFleck);
        SPECULAR = mix(0.28, 0.52, clamp(wetMask + bevel * 0.55 + vAny * 0.35, 0.0, 1.0));
        AO = 1.0;

        EMISSION = vec3(0.0);
    }
}
