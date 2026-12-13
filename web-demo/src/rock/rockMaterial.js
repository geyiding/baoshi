// 岩石材质：引擎自带 PBR + 程序化凹凸（屏幕空间求导的高度场）。
// 体素顶点色给大色块，着色器里的多层噪声给"石头的颗粒感"和湿润的反光差异。
// 移植 UrhoX：顶点色 + 一张平铺岩石法线贴图即可近似（三平面映射）。
import * as THREE from 'three';

export const NOISE = /* glsl */`
float h31(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn3(vec3 x) {
  vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
             mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
float rockH(vec3 p) {
  float v = vn3(p) * 0.5 + vn3(p * 2.13) * 0.25 + vn3(p * 4.7) * 0.14 + vn3(p * 11.3) * 0.08;
  // 层理 / 裂隙
  v += 0.1 * smoothstep(0.92, 1.0, vn3(p * vec3(0.7, 3.5, 0.7)));
  return v;
}
`;

export function rockMaterial({ scale = 6, bump = 0.35, rough = 0.86, wet = 0.0, sparkle = 0.0 } = {}) {
  const mat = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: rough, metalness: 0 });
  mat.userData.u = { uScale: { value: scale }, uBump: { value: bump }, uWet: { value: wet }, uSparkle: { value: sparkle }, uTime: { value: 0 } };
  mat.onBeforeCompile = (sh) => {
    Object.assign(sh.uniforms, mat.userData.u);
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\nvarying vec3 vRockP;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvRockP = position;');
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', `#include <common>\nvarying vec3 vRockP;\nuniform float uScale; uniform float uBump; uniform float uWet; uniform float uSparkle; uniform float uTime;\n${NOISE}`)
      .replace('#include <roughnessmap_fragment>', `
        float roughnessFactor = roughness;
        float hh = rockH(vRockP * uScale);
        roughnessFactor = clamp(roughness - uWet * smoothstep(0.45, 0.7, vn3(vRockP * uScale * 0.5)) * 0.5 - (hh - 0.5) * 0.25, 0.08, 1.0);
        diffuseColor.rgb *= 0.72 + 0.56 * hh;
      `)
      .replace('#include <normal_fragment_maps>', `
        #include <normal_fragment_maps>
        {
          float H = rockH(vRockP * uScale) * uBump / uScale;
          vec3 vSigmaX = dFdx(-vViewPosition), vSigmaY = dFdy(-vViewPosition);
          vec3 vN = normal;
          vec3 R1 = cross(vSigmaY, vN), R2 = cross(vN, vSigmaX);
          float fDet = dot(vSigmaX, R1) * (gl_FrontFacing ? 1.0 : -1.0);
          vec3 vGrad = sign(fDet) * (dFdx(H) * R1 + dFdy(H) * R2);
          normal = normalize(abs(fDet) * vN - vGrad);
        }
      `)
      .replace('#include <emissivemap_fragment>', `
        #include <emissivemap_fragment>
        if (uSparkle > 0.0) {
          // 云母 / 碎晶的点状闪光：只在特定视角亮
          vec3 cellP = floor(vRockP * uScale * 9.0);
          float s = h31(cellP);
          vec3 dir = normalize(vec3(h31(cellP + 3.1), h31(cellP + 7.7), h31(cellP + 1.3)) - 0.5);
          float facing = pow(max(0.0, dot(normalize(normal + dir * 0.9), normalize(vViewPosition))), 60.0);
          totalEmissiveRadiance += vec3(1.0, 0.92, 0.8) * step(0.93, s) * facing * uSparkle;
        }
      `);
  };
  return mat;
}
