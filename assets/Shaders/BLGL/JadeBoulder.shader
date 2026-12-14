shader_type spatial;
render_mode shading_model_unlit, cull_back;

uniform sampler2D env_atlas : filter_linear, repeat_enable;

uniform vec4 u_j = vec4(1.5, 0.5, 0.5, 0.8);
uniform vec4 u_j2 = vec4(0.1, 0.5, 7.0, 0.0);
uniform vec3 u_hue = vec3(0.06, 0.55, 0.2);
uniform vec3 u_hue_deep = vec3(0.015, 0.36, 0.09);
uniform vec3 u_body = vec3(0.75, 0.80, 0.72);
uniform vec4 u_torch = vec4(0.0, 0.0, 0.0, 0.0);
// x = songhua (0/1), y = mang (0/1), z = crackR, w = outputMode
uniform vec4 u_flags = vec4(0.0, 0.0, 0.0, 0.0);
uniform vec3 u_mang_axis = vec3(0.28, 0.94, 0.19);
uniform vec3 u_rind = vec3(0.5, 0.42, 0.3);
uniform vec4 u_crack = vec4(0.0, 1.0, 0.0, 99.0);
uniform vec2 u_env_log = vec2(-14.0, 24.0);

varying vec3 v_rp;
varying vec4 v_col;
varying vec3 v_n_obj;

void vertex() {
    v_rp = VERTEX;
    v_col = VERTEX_COLOR;
    v_n_obj = NORMAL;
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

vec2 jadeAt(vec3 p) {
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
    float c = jfbm(p * 9.0 + w * 0.5, 3, s + 13u) * 0.5 + 0.5;
    float cotton = smoothstep(0.4, 0.64, c) * u_j2.x;
    return vec2(green, cotton);
}

float rockH(vec3 p) {
    return jfbm(p * 1.2, 3, 91u) * 0.5 + 0.5;
}

vec3 jadeSurf(vec3 p, out float cot) {
    vec2 gc = jadeAt(p);
    vec3 hue = mix(u_hue, u_hue_deep, smoothstep(0.45, 1.0, gc.x));
    vec3 alb = mix(u_body, hue, gc.x);
    cot = gc.y;
    return mix(alb, vec3(0.92, 0.92, 0.89), gc.y * 0.85);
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
    float inner = smoothstep(0.35, 0.65, v_col.a);
    float zz = u_j2.y;
    float cot;
    vec3 jc = jadeSurf(v_rp, cot);

    float cd = abs(dot(u_crack.xyz, v_rp) - u_crack.w);
    float crackLine = (1.0 - smoothstep(0.0, 0.012, cd)) * step(length(v_rp - u_crack.xyz * u_crack.w), u_flags.z);
    jc = mix(jc, vec3(0.95), crackLine * 0.9);
    vec3 jDiff = mix(pow(jc, vec3(1.6)), jc, 1.0 - zz) * mix(0.9, 0.3, zz);

    float rn = rockH(v_rp * 7.0);
    float grain = jn(v_rp * 70.0, 3u) * 0.5 + 0.5;
    vec3 rind = u_rind * (0.5 + 0.62 * rn) * (0.8 + 0.4 * grain);
    float g0 = jadeAt(v_rp * 0.97).x;
    float clump = smoothstep(0.05, 0.45, jn(v_rp * 5.0, 41u));
    float dots = smoothstep(0.42, 0.62, jn(v_rp * 36.0, 57u));
    float speck = dots * clump * smoothstep(0.25, 0.65, g0) * u_flags.x;
    rind = mix(rind, vec3(0.12, 0.26, 0.1), speck * 0.85);
    float band = (1.0 - smoothstep(0.05, 0.14, abs(dot(normalize(v_rp + vec3(1e-5)), normalize(u_mang_axis)) + 0.06 * jn(v_rp * 4.0, 9u)))) * u_flags.y;
    rind = mix(rind, rind * vec3(0.66, 0.64, 0.58), band * 0.9);

    vec3 albedo = mix(rind * v_col.rgb, jDiff, inner);

    vec3 N = normalize(NORMAL);
    vec3 V = normalize(CAMERA_POSITION_WORLD - VERTEX);
    float Hh = (rockH(v_rp * 14.0) * 0.03 + jn(v_rp * 40.0, 3u) * 0.002) * (1.0 - inner);
    vec3 dpdx = dFdx(VERTEX);
    vec3 dpdy = dFdy(VERTEX);
    vec3 r1 = cross(dpdy, N);
    vec3 r2 = cross(N, dpdx);
    float det = dot(dpdx, r1);
    if (abs(det) > 1e-8) {
        vec3 grad = sign(det) * (dFdx(Hh) * r1 + dFdy(Hh) * r2);
        N = normalize(abs(det) * N - grad);
    }

    float rough = mix(0.9 - 0.12 * band, 0.16, inner);
    vec3 keyDir = normalize(vec3(-0.4, 0.82, -0.45));
    vec3 rimDir = normalize(vec3(0.65, 0.35, 0.65));
    float ndl = max(dot(N, keyDir), 0.0);
    float ndlRim = max(dot(N, rimDir), 0.0);
    vec3 H = normalize(keyDir + V);
    float specPow = mix(8.0, 96.0, 1.0 - rough);
    float spec = pow(max(dot(N, H), 0.0), specPow) * mix(0.04, 0.35, inner);

    vec3 irrad = sample_env_strip(N, 7.0) * 0.45;
    vec3 refl = sample_env_strip(reflect(-V, N), mix(6.0, 1.2, inner)) * mix(0.05, 0.45, inner);
    vec3 lit = albedo * (irrad + vec3(1.0, 0.95, 0.88) * ndl * 0.65 + vec3(0.55, 0.65, 0.85) * ndlRim * 0.25) + refl + vec3(spec);

    // 水头自发光
    lit += jc * inner * zz * zz * 0.14;

    // 强光手电打灯（含真实隔裂阻光断影）
    if (u_torch.w > 0.0) {
        float dist = length(v_rp - u_torch.xyz);
        float sd_p = dot(u_crack.xyz, v_rp) - u_crack.w;
        float sd_t = dot(u_crack.xyz, u_torch.xyz) - u_crack.w;
        float inCrackDisc = step(length(v_rp - u_crack.xyz * u_crack.w), u_flags.z) * step(0.01, u_flags.z);
        float acrossCrack = step(0.0, -sd_p * sd_t) * smoothstep(0.0, 0.016, abs(sd_p)) * inCrackDisc;
        float crackShadow = mix(1.0, 0.06, acrossCrack);
        float crackSeam = (1.0 - smoothstep(0.0, 0.024, abs(sd_p))) * inCrackDisc;

        float k = mix(13.5, 1.8, zz);
        float glow = exp(-dist * k) * u_torch.w * crackShadow;
        lit += jc * glow * mix(0.75, 3.0, inner) * (0.28 + 0.82 * zz * zz);
        lit += vec3(1.0, 0.97, 0.9) * exp(-dist * 34.0) * u_torch.w * 0.95 * crackShadow;
        lit *= mix(1.0, 0.06, crackSeam * clamp(exp(-dist * 3.8) * u_torch.w * 2.5, 0.0, 1.0));
    }

    ALBEDO = clamp(lit, vec3(0.0), vec3(12.0));
}
