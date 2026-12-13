// 宝石着色器：在片元里做"凸多面体内的光线追踪"。
//   入射：菲涅尔反射（看到的表面高光）+ 折射进体内
//   体内：在所有刻面平面里找出射面 → 全反射 / 部分折射出去，最多 6 次反弹
//   出射：R/G/B 三个折射率分别折射（色散 = 火彩），按 Beer–Lambert 吸收上色
//   瑕疵：若干包体小球（黑点）+ 一片羽裂（白絮）；未抛光的刻面法线抖动 + 取模糊环境（磨砂）
// 平面数据放在一张浮点贴图里（每列一个平面），不受 uniform 数量限制，移植 UrhoX 时同样用贴图传。
import * as THREE from 'three';

export const MAX_PLANES = 192;
export const MAX_INCL = 16;

const vert = /* glsl */`
attribute float fid;
attribute vec3 bary;
attribute vec3 emask;
varying vec3 vPos;
varying vec3 vN;
varying float vFid;
varying vec3 vBary;
varying vec3 vMask;
void main() {
  vPos = position;
  vN = normal;
  vFid = fid;
  vBary = bary;
  vMask = emask;
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
}
`;

const frag = /* glsl */`
precision highp float;
precision highp sampler2D;
#define MAXP ${MAX_PLANES}
#define MAXI ${MAX_INCL}
#define MAXB 6
uniform sampler2D uPlanes;     // row0: n.xyz, d   row1: polish, highlight, -, -
uniform int uNumPlanes;
uniform vec3 uCamObj;
uniform mat3 uRot;             // 物体 → 世界（取环境用）
uniform samplerCube uEnv;
uniform vec3 uIor;
uniform vec3 uSigma;
uniform float uEnvI;
uniform float uLight;          // 0..1 整体亮度（开箱渐亮）
uniform float uFrostLod;
uniform vec4 uIncl[MAXI];      // xyz 中心 w 半径
uniform vec4 uInclCol[MAXI];   // rgb 颜色 a 不透明度
uniform int uNumIncl;
uniform vec4 uFeather;         // 羽裂平面 n.xyz, d
uniform vec4 uFeatherC;        // 中心 xyz，半径 w（0 = 无）
uniform float uCloud;          // 雾状（降低透明度）
uniform vec3 uEdgeCol;
uniform float uEdge;           // 刻面棱线显示强度（切磨时）
uniform float uSeed;
uniform vec3 uGlow;            // 透光灯：体内自发光
varying vec3 vPos;
varying vec3 vN;
varying float vFid;
varying vec3 vBary;
varying vec3 vMask;

vec4 planeAt(int i) { return texelFetch(uPlanes, ivec2(i, 0), 0); }
vec4 infoAt(int i) { return texelFetch(uPlanes, ivec2(i, 1), 0); }

vec3 hash3(vec3 p) {
  p = fract(p * vec3(443.897, 441.423, 437.195) + uSeed);
  p += dot(p, p.yzx + 19.19);
  return fract((p.xxy + p.yzz) * p.zyx);
}

vec3 env(vec3 dObj, float lod) {
  vec3 w = normalize(uRot * dObj);
  return textureLod(uEnv, w, lod).rgb * uEnvI;
}

vec3 vnoise3(vec3 p) {
  vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(hash3(i), hash3(i + vec3(1,0,0)), f.x), mix(hash3(i + vec3(0,1,0)), hash3(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(hash3(i + vec3(0,0,1)), hash3(i + vec3(1,0,1)), f.x), mix(hash3(i + vec3(0,1,1)), hash3(i + vec3(1,1,1)), f.x), f.y), f.z);
}
// 磨砂面：平滑噪声扰动法线（不是逐像素随机，避免"雪花"），模糊交给环境图 mip
vec3 frostN(vec3 n, vec3 p, float pol) {
  if (pol > 0.995) return n;
  vec3 j = (vnoise3(p * 7.0) - 0.5) + (vnoise3(p * 19.0) - 0.5) * 0.5;
  return normalize(n + j * (1.0 - pol) * 0.32);
}

// 返回该段光线穿过包体的遮挡
vec3 inclusions(vec3 p0, vec3 d, float tmax, inout vec3 add) {
  vec3 att = vec3(1.0);
  for (int i = 0; i < MAXI; i++) {
    if (i >= uNumIncl) break;
    vec4 s = uIncl[i];
    vec3 oc = p0 - s.xyz;
    float b = dot(oc, d);
    float c = dot(oc, oc) - s.w * s.w;
    float h = b * b - c;
    if (h > 0.0) {
      float t = -b - sqrt(h);
      if (t > 0.0 && t < tmax) {
        float edge = clamp(h / (s.w * s.w), 0.0, 1.0);
        vec4 ic = uInclCol[i];
        if (ic.a < 0.0) add += ic.rgb * (-ic.a) * edge * edge * 1.5; // 发光包体（星河）
        else att *= mix(vec3(1.0), ic.rgb, ic.a * (0.55 + 0.45 * edge));
      }
    }
  }
  // 羽裂：一片带破碎边缘的平面，白色反光
  if (uFeatherC.w > 0.0) {
    float dn = dot(uFeather.xyz, d);
    if (abs(dn) > 1e-4) {
      float t = (uFeather.w - dot(uFeather.xyz, p0)) / dn;
      if (t > 0.0 && t < tmax) {
        vec3 q = p0 + d * t;
        float r = length(q - uFeatherC.xyz) / uFeatherC.w;
        float n = hash3(floor(q * 34.0)).x;
        float m = smoothstep(1.0, 0.75, r + n * 0.25);
        att *= 1.0 - 0.55 * m;
        add += m * 0.35 * env(reflect(d, uFeather.xyz), 3.0);
      }
    }
  }
  return att;
}

void main() {
  int fi = int(vFid + 0.5);
  vec4 info = infoAt(fi);
  float pol = info.x;
  vec3 N = normalize(vN);
  vec3 P = vPos;
  vec3 Vd = normalize(P - uCamObj);
  vec3 Nf = frostN(N, P, pol);
  float lodS = (1.0 - pol) * uFrostLod;

  float iorG = uIor.g;
  float F0 = pow((iorG - 1.0) / (iorG + 1.0), 2.0);
  float cosi = clamp(-dot(Vd, Nf), 0.0, 1.0);
  float Fr = F0 + (1.0 - F0) * pow(1.0 - cosi, 5.0);
  vec3 col = env(reflect(Vd, Nf), lodS) * Fr;

  vec3 d = refract(Vd, Nf, 1.0 / iorG);
  vec3 thr = vec3(1.0 - Fr);
  vec3 p = P;
  vec3 extra = vec3(0.0);
  float travelled = 0.0;
  float frostAcc = 1.0 - pol;

  for (int b = 0; b < MAXB; b++) {
    float tmin = 1e9;
    int ei = -1;
    for (int i = 0; i < MAXP; i++) {
      if (i >= uNumPlanes) break;
      vec4 pl = planeAt(i);
      float dn = dot(pl.xyz, d);
      if (dn > 1e-5) {
        float t = (pl.w - dot(pl.xyz, p)) / dn;
        if (t < tmin) { tmin = t; ei = i; }
      }
    }
    if (ei < 0) break;
    tmin = max(tmin, 0.0);
    thr *= inclusions(p, d, tmin, extra);
    thr *= exp(-uSigma * tmin);
    travelled += tmin;
    p += d * tmin;
    vec4 pl = planeAt(ei);
    float pe = infoAt(ei).x;
    frostAcc = max(frostAcc, 1.0 - pe);
    vec3 n = frostN(pl.xyz, p, pe);
    float lodE = mix((1.0 - pe) * uFrostLod, 4.5, uCloud * 0.6);
    float c = clamp(dot(d, n), 0.0, 1.0);
    float k = 1.0 - iorG * iorG * (1.0 - c * c);
    if (k > 0.0) {
      float ct = sqrt(k);
      float Fe = F0 + (1.0 - F0) * pow(1.0 - ct, 5.0);
      vec3 oR = refract(d, -n, uIor.r);
      vec3 oG = refract(d, -n, uIor.g);
      vec3 oB = refract(d, -n, uIor.b);
      vec3 o = vec3(0.0);
      if (dot(oR, oR) > 0.0) o.r = env(oR, lodE).r;
      if (dot(oG, oG) > 0.0) o.g = env(oG, lodE).g;
      if (dot(oB, oB) > 0.0) o.b = env(oB, lodE).b;
      col += thr * (1.0 - Fe) * o;
      thr *= Fe;
    }
    d = reflect(d, n);
    if (max(thr.r, max(thr.g, thr.b)) < 0.015) break;
  }
  // 剩下的能量按最后方向漫出去（避免死黑）
  col += thr * env(d, 5.0) * 0.6;
  col += extra;

  // 雾状：体色漫射
  vec3 body = exp(-uSigma * 0.8);
  col = mix(col, env(N, 6.0) * body * 1.6 + col * 0.25, uCloud);
  // 磨砂：整体蒙一层柔光
  col = mix(col, (env(N, 6.5) * 0.9 + env(reflect(Vd, N), 5.0) * 0.6) * mix(vec3(1.0), body, 0.65), frostAcc * 0.55 * (1.0 - pol));
  col += uGlow * body;
  col *= uLight;

  // 刻面棱线（切磨时提示）
  if (uEdge > 0.001) {
    vec3 bb = vBary + (1.0 - vMask);
    float e = min(bb.x, min(bb.y, bb.z));
    float w = fwidth(e) * 1.2;
    float line = 1.0 - smoothstep(0.0, w, e);
    col = mix(col, uEdgeCol, line * uEdge);
  }
  // 当前切磨层高亮
  col += info.y * vec3(0.10, 0.07, 0.03);

  gl_FragColor = vec4(col, 1.0);
  #include <tonemapping_fragment>
  #include <colorspace_fragment>
}
`;

export function makeGemMaterial(envCube) {
  const data = new Float32Array(MAX_PLANES * 2 * 4);
  const tex = new THREE.DataTexture(data, MAX_PLANES, 2, THREE.RGBAFormat, THREE.FloatType);
  tex.minFilter = tex.magFilter = THREE.NearestFilter;
  tex.needsUpdate = true;
  const incl = [], inclCol = [];
  for (let i = 0; i < MAX_INCL; i++) { incl.push(new THREE.Vector4()); inclCol.push(new THREE.Vector4(1, 1, 1, 0)); }
  const mat = new THREE.ShaderMaterial({
    vertexShader: vert,
    fragmentShader: frag,
    uniforms: {
      uPlanes: { value: tex },
      uNumPlanes: { value: 0 },
      uCamObj: { value: new THREE.Vector3() },
      uRot: { value: new THREE.Matrix3() },
      uEnv: { value: envCube },
      uIor: { value: new THREE.Vector3(1.5, 1.5, 1.5) },
      uSigma: { value: new THREE.Vector3() },
      uEnvI: { value: 1.0 },
      uLight: { value: 1.0 },
      uFrostLod: { value: 5.5 },
      uIncl: { value: incl },
      uInclCol: { value: inclCol },
      uNumIncl: { value: 0 },
      uFeather: { value: new THREE.Vector4(0, 1, 0, 0) },
      uFeatherC: { value: new THREE.Vector4(0, 0, 0, 0) },
      uCloud: { value: 0 },
      uEdgeCol: { value: new THREE.Color(0xffe2b0) },
      uEdge: { value: 0 },
      uSeed: { value: 0.37 },
      uGlow: { value: new THREE.Vector3() },
    },
    extensions: { derivatives: true },
  });
  mat.userData.data = data;
  mat.userData.tex = tex;
  return mat;
}
