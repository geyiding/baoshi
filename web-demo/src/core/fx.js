// 粒子：全部预分配、对象池，每帧不分配。
import * as THREE from 'three';

let dotTex = null;
export function dotTexture() {
  if (dotTex) return dotTex;
  const c = document.createElement('canvas'); c.width = c.height = 64;
  const g = c.getContext('2d');
  const grd = g.createRadialGradient(32, 32, 0, 32, 32, 32);
  grd.addColorStop(0, 'rgba(255,255,255,1)'); grd.addColorStop(0.35, 'rgba(255,255,255,0.55)'); grd.addColorStop(1, 'rgba(255,255,255,0)');
  g.fillStyle = grd; g.fillRect(0, 0, 64, 64);
  dotTex = new THREE.CanvasTexture(c);
  return dotTex;
}

// 碎石：小多面体实例，带重力与地面反弹
export class Debris {
  constructor(scene, { max = 80, size = 0.12, color = 0x6b5f55, floorY = -10, mat = null } = {}) {
    const geo = new THREE.DodecahedronGeometry(size, 0);
    this.mat = mat || new THREE.MeshStandardMaterial({ color, roughness: 0.9, flatShading: true });
    this.mesh = new THREE.InstancedMesh(geo, this.mat, max);
    this.mesh.castShadow = true;
    this.mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    this.mesh.frustumCulled = false;
    if (this.mesh.instanceColor === null) this.mesh.instanceColor = new THREE.InstancedBufferAttribute(new Float32Array(max * 3), 3);
    scene.add(this.mesh);
    this.max = max; this.floorY = floorY;
    this.p = new Float32Array(max * 3); this.v = new Float32Array(max * 3);
    this.r = new Float32Array(max * 3); this.w = new Float32Array(max * 3);
    this.life = new Float32Array(max); this.s = new Float32Array(max);
    this.next = 0;
    this.m4 = new THREE.Matrix4(); this.q = new THREE.Quaternion(); this.e = new THREE.Euler(); this.sc = new THREE.Vector3(); this.pos = new THREE.Vector3();
    this.col = new THREE.Color();
    for (let i = 0; i < max; i++) { this.m4.makeScale(0, 0, 0); this.mesh.setMatrixAt(i, this.m4); }
  }
  burst(at, n, { speed = 3, up = 2, dir = null, scale = 1, color = null, spread = 1 } = {}) {
    for (let k = 0; k < n; k++) {
      const i = this.next; this.next = (this.next + 1) % this.max;
      this.p[i * 3] = at.x; this.p[i * 3 + 1] = at.y; this.p[i * 3 + 2] = at.z;
      const dx = (Math.random() - 0.5) * 2 * spread, dy = Math.random() * up, dz = (Math.random() - 0.5) * 2 * spread;
      const sp = speed * (0.4 + Math.random() * 0.8);
      this.v[i * 3] = (dir ? dir.x * sp : 0) + dx * sp * 0.6;
      this.v[i * 3 + 1] = (dir ? dir.y * sp : 0) + dy;
      this.v[i * 3 + 2] = (dir ? dir.z * sp : 0) + dz * sp * 0.6;
      for (let a = 0; a < 3; a++) { this.r[i * 3 + a] = Math.random() * 6; this.w[i * 3 + a] = (Math.random() - 0.5) * 14; }
      this.life[i] = 2.2 + Math.random();
      this.s[i] = scale * (0.4 + Math.random() * 0.9);
      if (color) { this.col.set(color).multiplyScalar(0.7 + Math.random() * 0.5); this.mesh.setColorAt(i, this.col); }
      else { this.col.setRGB(1, 1, 1).multiplyScalar(0.75 + Math.random() * 0.4); this.mesh.setColorAt(i, this.col); }
    }
    this.mesh.instanceColor.needsUpdate = true;
  }
  update(dt) {
    for (let i = 0; i < this.max; i++) {
      if (this.life[i] <= 0) continue;
      this.life[i] -= dt;
      const j = i * 3;
      this.v[j + 1] -= 9.8 * dt;
      this.p[j] += this.v[j] * dt; this.p[j + 1] += this.v[j + 1] * dt; this.p[j + 2] += this.v[j + 2] * dt;
      if (this.p[j + 1] < this.floorY) { this.p[j + 1] = this.floorY; this.v[j + 1] *= -0.3; this.v[j] *= 0.6; this.v[j + 2] *= 0.6; for (let a = 0; a < 3; a++) this.w[j + a] *= 0.5; }
      for (let a = 0; a < 3; a++) this.r[j + a] += this.w[j + a] * dt;
      const s = this.s[i] * Math.min(1, this.life[i] * 2);
      this.e.set(this.r[j], this.r[j + 1], this.r[j + 2]);
      this.q.setFromEuler(this.e);
      this.m4.compose(this.pos.set(this.p[j], this.p[j + 1], this.p[j + 2]), this.q, this.sc.set(s, s, s));
      this.mesh.setMatrixAt(i, this.m4);
    }
    this.mesh.instanceMatrix.needsUpdate = true;
  }
}

// 点粒子：尘 / 火星 / 泥浆。additive=true 为发光（火星、闪光）
export class Puffs {
  constructor(scene, { max = 200, size = 0.5, color = 0xb8a690, additive = false, gravity = 0, drag = 1.2, opacity = 0.5 } = {}) {
    this.max = max; this.gravity = gravity; this.drag = drag;
    const g = new THREE.BufferGeometry();
    this.pos = new Float32Array(max * 3); this.vel = new Float32Array(max * 3); this.life = new Float32Array(max); this.maxLife = new Float32Array(max);
    this.alpha = new Float32Array(max);
    g.setAttribute('position', new THREE.BufferAttribute(this.pos, 3));
    g.setAttribute('alpha', new THREE.BufferAttribute(this.alpha, 1));
    this.mat = new THREE.ShaderMaterial({
      uniforms: { uTex: { value: dotTexture() }, uColor: { value: new THREE.Color(color) }, uSize: { value: size }, uOpacity: { value: opacity }, uScale: { value: 400 } },
      vertexShader: `attribute float alpha; varying float vA; uniform float uSize; uniform float uScale;
        void main(){ vA = alpha; vec4 mv = modelViewMatrix * vec4(position,1.0); gl_PointSize = uSize * uScale / -mv.z * (0.6 + 0.6 * (1.0 - alpha)); gl_Position = projectionMatrix * mv; }`,
      fragmentShader: `uniform sampler2D uTex; uniform vec3 uColor; uniform float uOpacity; varying float vA;
        void main(){ vec4 t = texture2D(uTex, gl_PointCoord); gl_FragColor = vec4(uColor, t.a * vA * uOpacity); }`,
      transparent: true, depthWrite: false, blending: additive ? THREE.AdditiveBlending : THREE.NormalBlending,
    });
    this.points = new THREE.Points(g, this.mat);
    this.points.frustumCulled = false;
    this.next = 0;
    scene.add(this.points);
  }
  emit(at, n, { speed = 1, up = 0.5, life = 1.2, dir = null, spread = 1 } = {}) {
    for (let k = 0; k < n; k++) {
      const i = this.next; this.next = (this.next + 1) % this.max;
      const j = i * 3;
      this.pos[j] = at.x + (Math.random() - 0.5) * 0.1; this.pos[j + 1] = at.y + (Math.random() - 0.5) * 0.1; this.pos[j + 2] = at.z + (Math.random() - 0.5) * 0.1;
      const s = speed * (0.3 + Math.random());
      this.vel[j] = (dir ? dir.x : 0) * s + (Math.random() - 0.5) * s * spread;
      this.vel[j + 1] = (dir ? dir.y : 0) * s + (Math.random() - 0.3) * s * spread * 0.6 + up;
      this.vel[j + 2] = (dir ? dir.z : 0) * s + (Math.random() - 0.5) * s * spread;
      this.life[i] = this.maxLife[i] = life * (0.6 + Math.random() * 0.8);
    }
  }
  update(dt) {
    const k = Math.exp(-this.drag * dt);
    for (let i = 0; i < this.max; i++) {
      const j = i * 3;
      if (this.life[i] <= 0) { this.alpha[i] = 0; continue; }
      this.life[i] -= dt;
      this.vel[j] *= k; this.vel[j + 1] = this.vel[j + 1] * k - this.gravity * dt; this.vel[j + 2] *= k;
      this.pos[j] += this.vel[j] * dt; this.pos[j + 1] += this.vel[j + 1] * dt; this.pos[j + 2] += this.vel[j + 2] * dt;
      const t = this.life[i] / this.maxLife[i];
      this.alpha[i] = Math.max(0, Math.min(1, t * 1.6)) * Math.min(1, (1 - t) * 8);
    }
    this.points.geometry.attributes.position.needsUpdate = true;
    this.points.geometry.attributes.alpha.needsUpdate = true;
  }
}
