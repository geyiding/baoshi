// 翡翠的两种材质：
// 1) 成品（手镯 / 平安扣 / 蛋面）：体积光线步进。光折射进去，在"料性场"里一步步被散射、被绿吸收，
//    种老（消光低）就透、灯下起荧；种嫩就闷、发白。棉是体内的白絮，裂是一片反光的薄面。
// 2) 毛料切面 / 擦窗：表面着色，同一个料性场直接上色 + 透光灯（打灯看种水）。
// 形状用 SDF 描述（与网格一致），宝石平面那套不适用：翡翠是圆润的。
import * as THREE from 'three';
import { JADE_GLSL } from './jadeNoise.js';
import { HUES, bodyColor, sigmaMM, RINDS } from './jadeData.js';
import { NOISE } from '../rock/rockMaterial.js';

export const SHAPE_ID = { bangle: 0, buckle: 1, cabochon: 2 };

const SDF_GLSL = /* glsl */`
uniform int uShape;
float sdRoundBox2(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r; }
float sdf(vec3 p) {
  if (uShape == 0) { vec2 q = vec2(length(p.xz) - 1.0, p.y); return length(q) - 0.17; }
  if (uShape == 1) { return sdRoundBox2(vec2(length(p.xz) - 0.66, p.y), vec2(0.34, 0.15), 0.13); }
  vec3 r = vec3(1.0, 0.5, 0.75);
  float k0 = length(p / r), k1 = length(p / (r * r));
  float e = k0 * (k0 - 1.0) / max(k1, 1e-4);
  return max(e, -p.y - 0.02);
}
vec3 sdfN(vec3 p) {
  const float h = 0.004;
  return normalize(vec3(sdf(p + vec3(h,0,0)) - sdf(p - vec3(h,0,0)), sdf(p + vec3(0,h,0)) - sdf(p - vec3(0,h,0)), sdf(p + vec3(0,0,h)) - sdf(p - vec3(0,0,h))));
}
vec2 polUV(vec3 p) { vec3 n = normalize(p + vec3(0.0, 1e-4, 0.0)); return vec2(atan(n.z, n.x) / 6.2831853 + 0.5, acos(clamp(n.y, -1.0, 1.0)) / 3.14159265); }
`;

// ---------------- 几何（轴 = y） ----------------
function blankAttr(geo, fn) {
  const pos = geo.getAttribute('position');
  const b = new Float32Array(pos.count * 3);
  const v = new THREE.Vector3();
  for (let i = 0; i < pos.count; i++) { v.fromBufferAttribute(pos, i); const w = fn(v.clone()); b[i * 3] = w.x; b[i * 3 + 1] = w.y; b[i * 3 + 2] = w.z; }
  geo.setAttribute('bpos', new THREE.BufferAttribute(b, 3));
  return geo;
}
export function shapeGeometry(kind) {
  if (kind === 'bangle') {
    const g = new THREE.TorusGeometry(1, 0.17, 48, 180);
    g.rotateX(Math.PI / 2);
    // 毛坯：方截面的厚圈
    return blankAttr(g, (p) => {
      const rr = Math.hypot(p.x, p.z) || 1;
      const ox = rr - 1, oy = p.y;
      const m = Math.max(Math.abs(ox), Math.abs(oy)) || 1;
      const nx = ox / m * 0.24, ny = oy / m * 0.24;
      return new THREE.Vector3(p.x / rr * (1 + nx), ny, p.z / rr * (1 + nx));
    });
  }
  if (kind === 'buckle') {
    const pts = [];
    const b = [0.34, 0.15], r = 0.13, cx = 0.66;
    const corners = [[cx + b[0] - r, -b[1] + r, -Math.PI / 2], [cx + b[0] - r, b[1] - r, 0], [cx - b[0] + r, b[1] - r, Math.PI / 2], [cx - b[0] + r, -b[1] + r, Math.PI]];
    for (const [x, y, a0] of corners) for (let i = 0; i <= 10; i++) { const a = a0 + i / 10 * Math.PI / 2; pts.push(new THREE.Vector2(x + Math.cos(a) * r, y + Math.sin(a) * r)); }
    pts.push(pts[0].clone());
    const g = new THREE.LatheGeometry(pts, 160);
    g.computeVertexNormals();
    return blankAttr(g, (p) => {
      const rr = Math.hypot(p.x, p.z) || 1;
      const R = rr > 0.66 ? 1.08 : 0.26;
      return new THREE.Vector3(p.x / rr * R, Math.sign(p.y || 1) * 0.22, p.z / rr * R);
    });
  }
  // 蛋面：椭圆穹顶 + 平底
  const pts = [];
  for (let i = 0; i <= 40; i++) { const a = (i / 40) * Math.PI / 2; pts.push(new THREE.Vector2(Math.cos(a) * 1, Math.sin(a) * 0.5)); }
  pts.reverse();
  const prof = [new THREE.Vector2(0.0001, -0.02), new THREE.Vector2(0.995, -0.02), ...pts.reverse().slice(0)];
  // prof：底面中心 → 底边 → 沿穹顶到顶点
  const dome = []; for (let i = 0; i <= 40; i++) { const a = (i / 40) * Math.PI / 2; dome.push(new THREE.Vector2(Math.cos(a), Math.sin(a) * 0.5)); }
  const g = new THREE.LatheGeometry([new THREE.Vector2(0.0001, -0.02), new THREE.Vector2(1, -0.02), ...dome.slice(0, 40), new THREE.Vector2(0.0001, 0.5)], 120);
  void prof;
  g.scale(1, 1, 0.75);
  g.computeVertexNormals();
  return blankAttr(g, (p) => {
    const k = Math.max(Math.abs(p.x) / 1.08, Math.abs(p.z) / 0.84) || 1;
    const top = p.y > 0.0;
    return new THREE.Vector3(p.x / k * (Math.hypot(p.x, p.z) > 0.02 ? 1 : 0), top ? 0.56 : -0.04, p.z / k * (Math.hypot(p.x, p.z) > 0.02 ? 1 : 0));
  });
}

// ---------------- 成品体积材质 ----------------
export function jadeMaterial(env, rough, { kind = 'bangle', mm = 33.7, toRough = new THREE.Matrix4(), polish = 0 } = {}) {
  const H = HUES[rough.hue];
  const polTex = new THREE.DataTexture(new Uint8Array(32 * 16 * 4).fill(Math.round(polish * 255)), 32, 16, THREE.RGBAFormat);
  polTex.magFilter = THREE.LinearFilter; polTex.minFilter = THREE.LinearFilter; polTex.wrapS = THREE.RepeatWrapping;
  polTex.needsUpdate = true;
  const cr = rough.crack;
  const mat = new THREE.ShaderMaterial({
    uniforms: {
      uEnv: { value: env.cubeColor || env.cube }, uEnvI: { value: 1.15 }, uRot: { value: new THREE.Matrix3() }, uCamObj: { value: new THREE.Vector3() },
      uToRough: { value: toRough.clone() }, uShape: { value: SHAPE_ID[kind] }, uMm: { value: mm }, uLight: { value: 1 },
      uHue: { value: new THREE.Vector3(...H.col) }, uHueDeep: { value: new THREE.Vector3(...H.deep) },
      uBody: { value: new THREE.Vector3(...bodyColor(rough.zhong)) }, uSigma: { value: sigmaMM(rough.zhong) },
      uBlank: { value: 0 }, uPolMap: { value: polTex },
      uCrack: { value: cr ? new THREE.Vector4(...cr.n, cr.d) : new THREE.Vector4(0, 1, 0, 99) }, uCrackR: { value: cr ? cr.r : 0 },
      uJ: { value: new THREE.Vector4(rough.J.scale, rough.J.thr, rough.J.vein, rough.J.warp) },
      uJ2: { value: new THREE.Vector4(rough.J.cotton, rough.zhong, rough.J.seed, 0) },
    },
    vertexShader: /* glsl */`
      attribute vec3 bpos;
      uniform float uBlank;
      varying vec3 vPos; varying vec3 vN;
      void main() {
        vec3 p = mix(position, bpos, uBlank);
        vPos = p; vN = normal;
        gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.0);
      }`,
    fragmentShader: /* glsl */`
      precision highp float;
      precision highp int;
      uniform samplerCube uEnv; uniform float uEnvI; uniform mat3 uRot; uniform vec3 uCamObj;
      uniform mat4 uToRough; uniform float uMm; uniform float uLight;
      uniform vec3 uHue; uniform vec3 uHueDeep; uniform vec3 uBody; uniform float uSigma; uniform float uBlank;
      uniform sampler2D uPolMap; uniform vec4 uCrack; uniform float uCrackR;
      varying vec3 vPos; varying vec3 vN;
      ${JADE_GLSL}
      ${SDF_GLSL}
      vec3 env(vec3 d, float lod) { return textureLod(uEnv, normalize(uRot * d), lod).rgb * uEnvI; }
      vec3 jadeCol(vec3 pl, out float cot, out vec3 pr) {
        pr = (uToRough * vec4(pl, 1.0)).xyz;
        vec2 gc = jadeAt(pr);
        vec3 hue = mix(uHue, uHueDeep, smoothstep(0.45, 1.0, gc.x));
        vec3 alb = mix(uBody, hue, gc.x);
        alb = mix(alb, vec3(0.94, 0.94, 0.91), gc.y * 0.85);
        cot = gc.y;
        return alb;
      }
      void main() {
        vec3 V = normalize(vPos - uCamObj);
        vec3 N = normalize(vN);
        if (uBlank > 0.001) {
          vec3 fn = normalize(cross(dFdx(vPos), dFdy(vPos)));
          if (dot(fn, V) > 0.0) fn = -fn;
          N = normalize(mix(N, fn, uBlank));
        }
        float pol = texture2D(uPolMap, polUV(vPos)).r * (1.0 - uBlank);
        const float ior = 1.66;
        float F0 = 0.062;
        float cosi = clamp(-dot(V, N), 0.0, 1.0);
        float F = F0 + (1.0 - F0) * pow(1.0 - cosi, 5.0);
        vec3 refl = env(reflect(V, N), (1.0 - pol) * 6.0) * mix(0.2, 1.0, pol);
        vec3 d = refract(V, N, 1.0 / ior);
        // 体内散射的光源：两处高度模糊的环境
        vec3 Ls = (env(vec3(0.0, 1.0, 0.0), 7.0) * 0.6 + env(d, 6.0) * 0.4 + env(-V, 6.5) * 0.35) * 1.1;
        float maxL = uShape == 2 ? 1.5 : (uShape == 1 ? 0.75 : 0.6);
        const int STEPS = 22;
        float ds = maxL / float(STEPS);
        float sMm = uSigma * uMm;
        vec3 T = vec3(1.0), L = vec3(0.0);
        vec3 p = vPos;
        bool out_ = false;
        float prevC = 0.0;
        for (int i = 0; i < STEPS; i++) {
          p += d * ds;
          if (sdf(p) > 0.0) { out_ = true; break; }
          float cot; vec3 pr;
          vec3 alb = jadeCol(p, cot, pr);
          float ss = sMm * (1.0 + cot * 7.0);
          vec3 sa = -log(max(alb, vec3(0.02))) * 0.1 * uMm * (1.0 - cot);
          L += T * (1.0 - exp(-ss * ds)) * alb * Ls;
          T *= exp(-(vec3(ss) + sa) * ds);
          // 裂：毛料空间里的一张圆形薄面
          float c = dot(uCrack.xyz, pr) - uCrack.w;
          if (i > 0 && c * prevC < 0.0 && length(pr - uCrack.xyz * uCrack.w) < uCrackR) { L += T * Ls * 0.55; T *= 0.55; }
          prevC = c;
        }
        if (out_) {
          // 回退到表面附近
          for (int k = 0; k < 4; k++) { float s = sdf(p); p -= d * s; }
          vec3 Ne = sdfN(p);
          vec3 o = refract(d, -Ne, ior);
          if (dot(o, o) < 1e-4) { o = reflect(d, -Ne); L += T * Ls * 0.35; }
          else L += T * env(o, 1.5 + (1.0 - pol) * 2.5);
        } else {
          L += T * Ls * 0.6;
        }
        vec3 col = refl * F + (1.0 - F) * L;
        // 没抛光：表面一层灰雾
        col = mix(col, Ls * uBody * 0.75 + col * 0.35, (1.0 - pol) * 0.5);
        col *= uLight;
        gl_FragColor = vec4(col, 1.0);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }`,
  });
  mat.userData.polTex = polTex;
  return mat;
}

export class JadePiece {
  constructor(env, rough, opts) {
    this.kind = opts.kind;
    this.geo = shapeGeometry(opts.kind);
    this.mat = jadeMaterial(env, rough, opts);
    this.mesh = new THREE.Mesh(this.geo, this.mat);
    this.mesh.castShadow = true;
    this.group = new THREE.Group();
    this.group.add(this.mesh);
    this.pol = this.mat.userData.polTex.image.data;
    // 这个形状实际用到抛光图的哪些格子（手镯只用到赤道附近两行）
    this.used = new Uint8Array(32 * 16);
    const pos = this.geo.getAttribute('position');
    const v = new THREE.Vector3();
    for (let i = 0; i < pos.count; i++) {
      v.fromBufferAttribute(pos, i).add(new THREE.Vector3(0, 1e-4, 0)).normalize();
      const u = Math.atan2(v.z, v.x) / (Math.PI * 2) + 0.5, w = Math.acos(Math.max(-1, Math.min(1, v.y))) / Math.PI;
      this.used[Math.min(15, Math.floor(w * 16)) * 32 + (Math.floor(u * 32) % 32)] = 1;
    }
  }
  update(camera) {
    this.mesh.updateWorldMatrix(true, false);
    const inv = this.mesh.matrixWorld.clone().invert();
    const cp = new THREE.Vector3(); camera.getWorldPosition(cp);
    this.mat.uniforms.uCamObj.value.copy(cp.applyMatrix4(inv));
    const e = this.mesh.matrixWorld.elements;
    const sx = Math.hypot(e[0], e[1], e[2]) || 1, sy = Math.hypot(e[4], e[5], e[6]) || 1, sz = Math.hypot(e[8], e[9], e[10]) || 1;
    this.mat.uniforms.uRot.value.set(e[0] / sx, e[4] / sy, e[8] / sz, e[1] / sx, e[5] / sy, e[9] / sz, e[2] / sx, e[6] / sy, e[10] / sz);
  }
  // 抛光：按方向在抛光图上刷
  rubDir(dir, amt, radius = 0.12) {
    const u0 = Math.atan2(dir.z, dir.x) / (Math.PI * 2) + 0.5, v0 = Math.acos(Math.max(-1, Math.min(1, dir.y))) / Math.PI;
    const d = this.pol;
    let changed = 0;
    for (let j = 0; j < 16; j++) for (let i = 0; i < 32; i++) {
      let du = Math.abs((i + 0.5) / 32 - u0); du = Math.min(du, 1 - du);
      const dv = Math.abs((j + 0.5) / 16 - v0);
      const dist = Math.hypot(du * Math.max(0.2, Math.sin(v0 * Math.PI)) * 2, dv);
      if (dist > radius) continue;
      const k = (j * 32 + i) * 4;
      const nv = Math.min(255, d[k] + amt * 255 * (1 - dist / radius));
      if (nv !== d[k]) { d[k] = nv; changed++; }
    }
    if (changed) this.mat.userData.polTex.needsUpdate = true;
    return changed;
  }
  setPolish(v) { this.pol.fill(Math.round(v * 255)); this.mat.userData.polTex.needsUpdate = true; }
  polish() { let s = 0, n = 0; for (let i = 0; i < 512; i++) if (this.used[i]) { s += this.pol[i * 4]; n++; } return n ? s / n / 255 : 0; }
  dispose() { this.geo.dispose(); this.mat.dispose(); this.mat.userData.polTex.dispose(); }
}

// ---------------- 毛料表面材质（皮壳 / 擦窗 / 切面） ----------------
export function boulderMaterial(rough) {
  const H = HUES[rough.hue];
  const mat = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.85, metalness: 0 });
  const u = {
    uJ: { value: new THREE.Vector4(rough.J.scale, rough.J.thr, rough.J.vein, rough.J.warp) },
    uJ2: { value: new THREE.Vector4(rough.J.cotton, rough.zhong, rough.J.seed, 0) },
    uHue: { value: new THREE.Vector3(...H.col) }, uHueDeep: { value: new THREE.Vector3(...H.deep) },
    uBody: { value: new THREE.Vector3(...bodyColor(rough.zhong)) },
    uTorch: { value: new THREE.Vector4(0, 0, 0, 0) },
    uSonghua: { value: rough.songhua ? 1 : 0 }, uMang: { value: rough.mang ? 1 : 0 },
    uMangAxis: { value: new THREE.Vector3(0.3, 1, 0.2).normalize() },
    uRind: { value: new THREE.Vector3(...RINDS[rough.rind].col) },
    uCrack: { value: rough.crack ? new THREE.Vector4(...rough.crack.n, rough.crack.d) : new THREE.Vector4(0, 1, 0, 99) },
    uCrackR: { value: rough.crack ? rough.crack.r : 0 },
  };
  mat.userData.u = u;
  mat.onBeforeCompile = (sh) => {
    Object.assign(sh.uniforms, u);
    sh.vertexShader = sh.vertexShader
      .replace('#include <common>', '#include <common>\nattribute float aux;\nvarying float vAux;\nvarying vec3 vRP;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvAux = aux; vRP = position;');
    sh.fragmentShader = sh.fragmentShader
      .replace('#include <common>', `#include <common>
        varying float vAux; varying vec3 vRP;
        uniform vec3 uHue; uniform vec3 uHueDeep; uniform vec3 uBody; uniform vec4 uTorch;
        uniform float uSonghua; uniform float uMang; uniform vec3 uMangAxis; uniform vec3 uRind; uniform vec4 uCrack; uniform float uCrackR;
        ${JADE_GLSL}
        ${NOISE}
        vec3 jadeSurf(vec3 p, out float cot) {
          vec2 gc = jadeAt(p);
          vec3 hue = mix(uHue, uHueDeep, smoothstep(0.45, 1.0, gc.x));
          vec3 alb = mix(uBody, hue, gc.x);
          cot = gc.y;
          return mix(alb, vec3(0.92, 0.92, 0.89), gc.y * 0.85);
        }
      `)
      .replace('#include <color_fragment>', `#include <color_fragment>
        float inner = smoothstep(0.35, 0.65, vAux);
        float zz = uJ2.y;
        float cot;
        vec3 jc = jadeSurf(vRP, cot);
        // 裂在切面上是一条白线
        float cd = abs(dot(uCrack.xyz, vRP) - uCrack.w);
        float crackLine = (1.0 - smoothstep(0.0, 0.012, cd)) * step(length(vRP - uCrack.xyz * uCrack.w), uCrackR);
        jc = mix(jc, vec3(0.95), crackLine * 0.9);
        // 透的料反射率低（光都进去了），切面显得"深"而"润"；种嫩发白发干
        vec3 jDiff = mix(pow(jc, vec3(1.6)), jc, 1.0 - zz) * mix(0.9, 0.3, zz);
        // 皮壳：砂粒 + 明暗斑驳 + 松花（皮下有绿处的一簇簇绿点）+ 蟒带
        float rn = rockH(vRP * 7.0);
        float grain = jn(vRP * 70.0, 3u) * 0.5 + 0.5;
        vec3 rind = uRind * (0.5 + 0.62 * rn) * (0.8 + 0.4 * grain);
        float g0 = jadeAt(vRP * 0.97).x;
        float clump = smoothstep(0.05, 0.45, jn(vRP * 5.0, 41u));
        float dots = smoothstep(0.42, 0.62, jn(vRP * 36.0, 57u));
        float speck = dots * clump * smoothstep(0.25, 0.65, g0) * uSonghua;
        rind = mix(rind, vec3(0.12, 0.26, 0.1), speck * 0.85);
        float band = (1.0 - smoothstep(0.05, 0.14, abs(dot(normalize(vRP), uMangAxis) + 0.06 * jn(vRP * 4.0, 9u)))) * uMang;
        rind = mix(rind, rind * vec3(0.66, 0.64, 0.58), band * 0.9);
        diffuseColor.rgb = mix(rind * vColor.rgb, jDiff, inner);
      `)
      .replace('#include <roughnessmap_fragment>', `
        float roughnessFactor = mix(0.9 - 0.12 * band, 0.16, inner);
      `)
      .replace('#include <normal_fragment_maps>', `
        #include <normal_fragment_maps>
        {
          float Hh = (rockH(vRP * 14.0) * 0.022 + (jn(vRP * 40.0, 3u)) * 0.0006) * (1.0 - inner);
          vec3 sx = dFdx(-vViewPosition), sy = dFdy(-vViewPosition);
          vec3 vN = normal;
          vec3 R1 = cross(sy, vN), R2 = cross(vN, sx);
          float fDet = dot(sx, R1) * (gl_FrontFacing ? 1.0 : -1.0);
          vec3 vGrad = sign(fDet) * (dFdx(Hh) * R1 + dFdy(Hh) * R2);
          normal = normalize(abs(fDet) * vN - vGrad);
        }
      `)
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
        // 水头：光进入体内散开再出来，好种的切面"起光"
        totalEmissiveRadiance += jc * inner * zz * zz * 0.14;
        // 打灯：强光手电贴着石头。种越老光晕越大；隔着皮也能透出一圈料的颜色（这就是看皮打灯）
        if (uTorch.w > 0.0) {
          float dist = length(vRP - uTorch.xyz);
          float k = mix(15.0, 2.0, zz);
          float glow = exp(-dist * k) * uTorch.w;
          totalEmissiveRadiance += jc * glow * mix(0.3, 3.0, inner) * (0.4 + 0.6 * zz);
          totalEmissiveRadiance += vec3(1.0, 0.97, 0.9) * exp(-dist * 40.0) * uTorch.w * 0.9;
        }
      `);
  };
  return mat;
}
