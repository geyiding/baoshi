// 翡翠的"料性场"：同一块毛料里，哪里有绿、绿有多浓、哪里有棉，全部由这一个三维场决定。
// JS 版与 GLSL 版逐位一致（整数哈希），所以：切面上看见的绿 = 取料时采样到的绿 = 成品里透出来的绿 = 鉴定判的绿。
// 坐标：毛料空间，1 单位 = 50 mm。
// 移植 UrhoX：GLSL 段原样放进 BLGL surface shader（需要 uint 运算；不支持时退化为离线烘焙一张 64³ 体纹理）。

const OFF = 4096;
function jh(x, y, z, s) {
  let h = (Math.imul(x, 73856093) ^ Math.imul(y, 19349663) ^ Math.imul(z, 83492791) ^ Math.imul(s, 2654435761 | 0)) >>> 0;
  h = (h ^ (h >>> 13)) >>> 0;
  h = Math.imul(h, 1274126177) >>> 0;
  h = (h ^ (h >>> 16)) >>> 0;
  return h / 4294967295;
}
const sm = (t) => t * t * (3 - 2 * t);
export function jn(x, y, z, s) {
  const fx = Math.floor(x), fy = Math.floor(y), fz = Math.floor(z);
  const ix = fx + OFF, iy = fy + OFF, iz = fz + OFF;
  const u = sm(x - fx), v = sm(y - fy), w = sm(z - fz);
  const L = (a, b, t) => a + (b - a) * t;
  const r = L(
    L(L(jh(ix, iy, iz, s), jh(ix + 1, iy, iz, s), u), L(jh(ix, iy + 1, iz, s), jh(ix + 1, iy + 1, iz, s), u), v),
    L(L(jh(ix, iy, iz + 1, s), jh(ix + 1, iy, iz + 1, s), u), L(jh(ix, iy + 1, iz + 1, s), jh(ix + 1, iy + 1, iz + 1, s), u), v),
    w);
  return r * 2 - 1;
}
export function jfbm(x, y, z, oct, s) {
  let a = 0.5, v = 0;
  for (let o = 0; o < oct; o++) { v += a * jn(x, y, z, (s + o * 17) >>> 0); x *= 2.03; y *= 2.03; z *= 2.03; a *= 0.5; }
  return v;
}
const smoothstep = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

// J: { seed, scale(色块尺度), thr(出绿阈值，越低绿越多), vein(色根), warp, cotton }
// 返回 [green 0..1, cotton 0..1]
export function jadeAt(x, y, z, J) {
  const s = J.seed >>> 0;
  const wx = jfbm(x * 0.6 + 11, y * 0.6 + 11, z * 0.6 + 11, 2, s + 1);
  const wy = jfbm(x * 0.6 + 23, y * 0.6 + 23, z * 0.6 + 23, 2, s + 2);
  const wz = jfbm(x * 0.6 + 37, y * 0.6 + 37, z * 0.6 + 37, 2, s + 3);
  const qx = x * J.scale + wx * J.warp, qy = y * J.scale + wy * J.warp, qz = z * J.scale + wz * J.warp;
  const g = jfbm(qx, qy, qz, 4, s + 5) * 0.5 + 0.5;
  let green = smoothstep(J.thr, J.thr + 0.16, g);
  const vv = Math.max(0, 1 - Math.abs(jfbm(qx * 1.9 + 7, qy * 1.9 + 7, qz * 1.9 + 7, 3, s + 9)));
  green = Math.max(green, Math.pow(vv, 10) * J.vein);
  const c = jfbm(x * 9 + wx * 0.5, y * 9 + wy * 0.5, z * 9 + wz * 0.5, 3, s + 13) * 0.5 + 0.5;
  const cotton = smoothstep(0.4, 0.64, c) * J.cotton;
  return [green, cotton];
}

export const JADE_GLSL = /* glsl */`
uniform vec4 uJ;    // scale, thr, vein, warp
uniform vec4 uJ2;   // cotton, zhong, seed(float), _
float jh(ivec3 p, uint s) {
  uint h = (uint(p.x) * 73856093u) ^ (uint(p.y) * 19349663u) ^ (uint(p.z) * 83492791u) ^ (s * 2654435761u);
  h ^= h >> 13u; h *= 1274126177u; h ^= h >> 16u;
  return float(h) * (1.0 / 4294967295.0);
}
float jn(vec3 x, uint s) {
  vec3 fl = floor(x);
  ivec3 i = ivec3(fl) + 4096;
  vec3 f = x - fl; f = f * f * (3.0 - 2.0 * f);
  float a = mix(mix(jh(i, s), jh(i + ivec3(1,0,0), s), f.x), mix(jh(i + ivec3(0,1,0), s), jh(i + ivec3(1,1,0), s), f.x), f.y);
  float b = mix(mix(jh(i + ivec3(0,0,1), s), jh(i + ivec3(1,0,1), s), f.x), mix(jh(i + ivec3(0,1,1), s), jh(i + ivec3(1,1,1), s), f.x), f.y);
  return mix(a, b, f.z) * 2.0 - 1.0;
}
float jfbm(vec3 x, int oct, uint s) {
  float a = 0.5, v = 0.0;
  for (int o = 0; o < 4; o++) { if (o >= oct) break; v += a * jn(x, s + uint(o) * 17u); x *= 2.03; a *= 0.5; }
  return v;
}
// 返回 (green, cotton)
vec2 jadeAt(vec3 p) {
  uint s = uint(uJ2.z + 0.5);
  vec3 w = vec3(jfbm(p * 0.6 + 11.0, 2, s + 1u), jfbm(p * 0.6 + 23.0, 2, s + 2u), jfbm(p * 0.6 + 37.0, 2, s + 3u));
  vec3 q = p * uJ.x + w * uJ.w;
  float g = jfbm(q, 4, s + 5u) * 0.5 + 0.5;
  float green = smoothstep(uJ.y, uJ.y + 0.16, g);
  float vv = max(0.0, 1.0 - abs(jfbm(q * 1.9 + 7.0, 3, s + 9u)));
  green = max(green, pow(vv, 10.0) * uJ.z);
  float c = jfbm(p * 9.0 + w * 0.5, 3, s + 13u) * 0.5 + 0.5;
  float cotton = smoothstep(0.4, 0.64, c) * uJ2.x;
  return vec2(green, cotton);
}
`;
