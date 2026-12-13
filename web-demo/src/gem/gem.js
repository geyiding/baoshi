// 宝石对象：平面集合 → 网格 + 着色器参数。原石、切磨中、成品都是同一个对象，只是平面在变。
import * as THREE from 'three';
import { buildPolytope, polyGeometry, volumeOf } from './poly.js';
import { makeGemMaterial, MAX_PLANES, MAX_INCL } from './gemShader.js';
import { SPECIES, DISP_BOOST } from './species.js';

const tmpM = new THREE.Matrix4();
const tmpV = new THREE.Vector3();

export function rng(seed) {
  let s = (seed >>> 0) || 1;
  return () => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return s / 4294967296; };
}

export class Gem {
  // opts: { env, species, planes, sat(0~1.6 颜色浓度), clarity(0 洁净~1 多瑕), seed, size }
  constructor(env, opts = {}) {
    this.env = env;
    this.mat = makeGemMaterial(env.cube);
    this.mesh = new THREE.Mesh(new THREE.BufferGeometry(), this.mat);
    this.group = new THREE.Group();
    this.group.add(this.mesh);
    this.planes = [];
    this.polish = [];
    this.highlight = [];
    this.setLook(opts);
    if (opts.planes) this.setPlanes(opts.planes);
  }

  setLook({ species = 'amethyst', sat = 1, clarity = 0.2, seed = 1, cloud = 0, tint = null } = {}) {
    this.species = species;
    const sp = SPECIES[species];
    const u = this.mat.uniforms;
    const dsp = sp.disp * DISP_BOOST;
    u.uIor.value.set(sp.ior - dsp * 0.5, sp.ior, sp.ior + dsp * 0.5);
    const t = tint || sp.tint;
    // 浓度：透射色的指数
    const k = Math.max(0.05, sat) * 0.9;
    u.uSigma.value.set(-Math.log(t[0]) * k, -Math.log(t[1]) * k, -Math.log(t[2]) * k);
    u.uCloud.value = cloud;
    u.uEnvI.value = sp.envI || 1;
    u.uEnv.value = sp.contrast || !this.env.cubeColor ? this.env.cube : this.env.cubeColor; // 有色宝石用正面柔光环境
    u.uSeed.value = (seed % 1000) / 1000;
    this.setClarity(clarity, seed);
  }

  // 净度 → 包体：0 = 无瑕；1 = 明显黑点 + 羽裂
  setClarity(clarity, seed = 1, scale = 1) {
    const r = rng(seed * 7919 + 13);
    const u = this.mat.uniforms;
    const n = Math.min(MAX_INCL, Math.round(clarity * 9 + (clarity > 0.05 ? 1 : 0)));
    for (let i = 0; i < MAX_INCL; i++) {
      if (i < n) {
        const rad = (0.018 + r() * 0.05 * (0.4 + clarity)) * scale;
        u.uIncl.value[i].set((r() - 0.5) * 0.9 * scale, (r() - 0.6) * 0.5 * scale, (r() - 0.5) * 0.9 * scale, rad);
        const dark = r() < 0.7;
        u.uInclCol.value[i].set(dark ? 0.05 : 0.9, dark ? 0.04 : 0.88, dark ? 0.03 : 0.82, dark ? 0.85 : 0.4);
      } else u.uIncl.value[i].set(0, 0, 0, 0);
    }
    u.uNumIncl.value = n;
    if (clarity > 0.45) {
      const nn = new THREE.Vector3(r() - 0.5, r() - 0.5, r() - 0.5).normalize();
      const c = new THREE.Vector3((r() - 0.5) * 0.6, (r() - 0.5) * 0.3, (r() - 0.5) * 0.6).multiplyScalar(scale);
      u.uFeather.value.set(nn.x, nn.y, nn.z, nn.dot(c));
      u.uFeatherC.value.set(c.x, c.y, c.z, (0.25 + clarity * 0.35) * scale);
    } else u.uFeatherC.value.set(0, 0, 0, 0);
  }

  // 异象 · 星河：体内悬着一河金星（发光包体，沿一条带状分布）
  setGalaxy(seed, scale = 1) {
    const r = rng(seed * 31 + 5);
    const u = this.mat.uniforms;
    const axis = new THREE.Vector3(r() - 0.5, (r() - 0.5) * 0.4, r() - 0.5).normalize();
    for (let i = 0; i < MAX_INCL; i++) {
      const t = (i / (MAX_INCL - 1) - 0.5) * 1.1;
      const p = axis.clone().multiplyScalar(t * scale).add(new THREE.Vector3((r() - 0.5) * 0.25, (r() - 0.5) * 0.2, (r() - 0.5) * 0.25).multiplyScalar(scale));
      u.uIncl.value[i].set(p.x, p.y, p.z, (0.01 + r() * 0.018) * scale);
      u.uInclCol.value[i].set(1.0, 0.8 + r() * 0.15, 0.45 + r() * 0.2, -(0.8 + r() * 0.8));
    }
    u.uNumIncl.value = MAX_INCL;
  }

  // 额外指定一条裂（开石砸重了）
  addCrack(n, c, radius) {
    const u = this.mat.uniforms;
    u.uFeather.value.set(n.x, n.y, n.z, n.dot(c));
    u.uFeatherC.value.set(c.x, c.y, c.z, radius);
  }

  setPlanes(planes, keepPolish = false) {
    const old = this.planes;
    this.planes = planes.slice(0, MAX_PLANES);
    if (!keepPolish || this.polish.length !== this.planes.length) {
      this.polish = this.planes.map((p, i) => (keepPolish && old[i] && this.polish[i] != null ? this.polish[i] : (p.polish != null ? p.polish : 1)));
      this.highlight = this.planes.map(() => 0);
    }
    this.poly = buildPolytope(this.planes);
    const g = polyGeometry(this.poly);
    this.mesh.geometry.dispose();
    this.mesh.geometry = g;
    this.uploadPlanes();
    return this.poly;
  }

  uploadPlanes() {
    const data = this.mat.userData.data;
    const W = MAX_PLANES;
    for (let i = 0; i < this.planes.length; i++) {
      const p = this.planes[i];
      data[i * 4] = p.n.x; data[i * 4 + 1] = p.n.y; data[i * 4 + 2] = p.n.z; data[i * 4 + 3] = p.d;
      data[(W + i) * 4] = this.polish[i];
      data[(W + i) * 4 + 1] = this.highlight[i] || 0;
    }
    this.mat.uniforms.uNumPlanes.value = this.planes.length;
    this.mat.userData.tex.needsUpdate = true;
  }

  setPolishAll(v) { this.polish = this.planes.map(() => v); this.uploadPlanes(); }
  setTierPolish(tier, v) { this.planes.forEach((p, i) => { if (p.tier === tier) this.polish[i] = v; }); this.uploadPlanes(); }
  setHighlight(fn) { this.highlight = this.planes.map((p, i) => fn(p, i)); this.uploadPlanes(); }

  volume() { return this.poly ? volumeOf(this.poly) : 0; }

  // 每帧：把相机位置换到物体空间
  update(camera) {
    this.mesh.updateWorldMatrix(true, false);
    tmpM.copy(this.mesh.matrixWorld).invert();
    tmpV.copy(camera.position);
    camera.parent && camera.getWorldPosition(tmpV);
    this.mat.uniforms.uCamObj.value.copy(tmpV.applyMatrix4(tmpM));
    // 旋转部分（去掉缩放）
    const e = this.mesh.matrixWorld.elements;
    const sx = Math.hypot(e[0], e[1], e[2]) || 1, sy = Math.hypot(e[4], e[5], e[6]) || 1, sz = Math.hypot(e[8], e[9], e[10]) || 1;
    this.mat.uniforms.uRot.value.set(
      e[0] / sx, e[4] / sy, e[8] / sz,
      e[1] / sx, e[5] / sy, e[9] / sz,
      e[2] / sx, e[6] / sy, e[10] / sz,
    );
  }

  dispose() { this.mesh.geometry.dispose(); this.mat.dispose(); this.mat.userData.tex.dispose(); }
}
