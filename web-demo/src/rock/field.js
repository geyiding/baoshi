// 体素密度场 + Surface Nets 网格化。
// 矿壁与原石都是"密度场"：>0 是实心岩石。凿 = 在某处减密度；网格每次只在需要时重建。
// 移植 UrhoX：纯数学，Lua 版写进 CustomGeometry；格子数控制在 4~5 万以内，重建一次约 10ms。
import * as THREE from 'three';

// ---------------- 噪声 ----------------
function hash(i, j, k, s) {
  let h = (i * 374761393 + j * 668265263 + k * 2147483647 + s * 1442695041) | 0;
  h = (h ^ (h >>> 13)) * 1274126177 | 0;
  h = h ^ (h >>> 16);
  return (h >>> 0) / 4294967296;
}
const fade = (t) => t * t * (3 - 2 * t);
export function vnoise(x, y, z, s = 0) {
  const i = Math.floor(x), j = Math.floor(y), k = Math.floor(z);
  const fx = fade(x - i), fy = fade(y - j), fz = fade(z - k);
  const l = (a, b, t) => a + (b - a) * t;
  return l(
    l(l(hash(i, j, k, s), hash(i + 1, j, k, s), fx), l(hash(i, j + 1, k, s), hash(i + 1, j + 1, k, s), fx), fy),
    l(l(hash(i, j, k + 1, s), hash(i + 1, j, k + 1, s), fx), l(hash(i, j + 1, k + 1, s), hash(i + 1, j + 1, k + 1, s), fx), fy),
    fz,
  ) * 2 - 1;
}
export function fbm(x, y, z, oct = 4, s = 0) {
  let a = 0.5, f = 1, v = 0;
  for (let o = 0; o < oct; o++) { v += a * vnoise(x * f, y * f, z * f, s + o * 17); a *= 0.5; f *= 2.03; }
  return v;
}

export class Field {
  constructor(nx, ny, nz, cell, origin) {
    this.nx = nx; this.ny = ny; this.nz = nz; this.cell = cell;
    this.origin = origin.clone();
    this.d = new Float32Array(nx * ny * nz);
    this.m = new Uint8Array(nx * ny * nz); // 材质 id
  }
  idx(i, j, k) { return i + this.nx * (j + this.ny * k); }
  clone() { const f = new Field(this.nx, this.ny, this.nz, this.cell, this.origin); f.d.set(this.d); f.m.set(this.m); return f; }
  // 用平面切开：只保留 n·x < d 的一侧（切面是平的）
  clipPlane(n, dd, keepNeg = true) {
    const p = new THREE.Vector3();
    for (let k = 0; k < this.nz; k++) for (let j = 0; j < this.ny; j++) for (let i = 0; i < this.nx; i++) {
      this.pos(i, j, k, p);
      const s = (dd - n.dot(p)) * (keepNeg ? 1 : -1);
      const id = this.idx(i, j, k);
      if (s * 4 < this.d[id]) this.d[id] = s * 4;
    }
  }
  pos(i, j, k, out = new THREE.Vector3()) { return out.set(this.origin.x + i * this.cell, this.origin.y + j * this.cell, this.origin.z + k * this.cell); }
  fill(fn) {
    const p = new THREE.Vector3();
    for (let k = 0; k < this.nz; k++) for (let j = 0; j < this.ny; j++) for (let i = 0; i < this.nx; i++) {
      this.pos(i, j, k, p);
      const r = fn(p.x, p.y, p.z, i, j, k);
      const id = this.idx(i, j, k);
      this.d[id] = r.d; this.m[id] = r.m || 0;
    }
    // 边界一圈强制为空，保证网格闭合
    for (let k = 0; k < this.nz; k++) for (let j = 0; j < this.ny; j++) for (let i = 0; i < this.nx; i++) {
      if (i === 0 || j === 0 || k === 0 || i === this.nx - 1 || j === this.ny - 1 || k === this.nz - 1) this.d[this.idx(i, j, k)] = Math.min(this.d[this.idx(i, j, k)], -1);
    }
  }
  // 三线性采样（世界坐标）
  sample(x, y, z) {
    const fx = (x - this.origin.x) / this.cell, fy = (y - this.origin.y) / this.cell, fz = (z - this.origin.z) / this.cell;
    if (fx < 0 || fy < 0 || fz < 0 || fx >= this.nx - 1 || fy >= this.ny - 1 || fz >= this.nz - 1) return -1;
    const i = Math.floor(fx), j = Math.floor(fy), k = Math.floor(fz);
    const tx = fx - i, ty = fy - j, tz = fz - k;
    const D = this.d, I = (a, b, c) => D[this.idx(a, b, c)];
    const l = (a, b, t) => a + (b - a) * t;
    return l(
      l(l(I(i, j, k), I(i + 1, j, k), tx), l(I(i, j + 1, k), I(i + 1, j + 1, k), tx), ty),
      l(l(I(i, j, k + 1), I(i + 1, j, k + 1), tx), l(I(i, j + 1, k + 1), I(i + 1, j + 1, k + 1), tx), ty),
      tz,
    );
  }
  // 凿掉一块：球形 + 噪声边缘。protect(x,y,z) 返回 true 的格子不动（宝石所在）
  carve(c, radius, strength = 1, seed = 0, protect = null) {
    const r = radius / this.cell;
    const ci = (c.x - this.origin.x) / this.cell, cj = (c.y - this.origin.y) / this.cell, ck = (c.z - this.origin.z) / this.cell;
    const i0 = Math.max(1, Math.floor(ci - r - 1)), i1 = Math.min(this.nx - 2, Math.ceil(ci + r + 1));
    const j0 = Math.max(1, Math.floor(cj - r - 1)), j1 = Math.min(this.ny - 2, Math.ceil(cj + r + 1));
    const k0 = Math.max(1, Math.floor(ck - r - 1)), k1 = Math.min(this.nz - 2, Math.ceil(ck + r + 1));
    let removed = 0;
    const p = new THREE.Vector3();
    for (let k = k0; k <= k1; k++) for (let j = j0; j <= j1; j++) for (let i = i0; i <= i1; i++) {
      const dx = i - ci, dy = j - cj, dz = k - ck;
      const dist = Math.sqrt(dx * dx + dy * dy + dz * dz);
      const nz = vnoise(i * 0.55, j * 0.55, k * 0.55, seed) * 0.35 * r;
      const f = (r + nz - dist) / Math.max(0.6, r * 0.35);
      if (f <= 0) continue;
      const id = this.idx(i, j, k);
      if (protect) { this.pos(i, j, k, p); if (protect(p.x, p.y, p.z)) continue; }
      const before = this.d[id];
      const after = Math.min(before, before - Math.min(1, f) * strength * 1.6);
      if (before > 0) removed += Math.min(before, before - after);
      this.d[id] = after;
    }
    return removed;
  }
}

const AO_DIRS = [[0, 0, 0], [0.6, 0, 0], [-0.6, 0, 0], [0, 0.6, 0], [0, -0.6, 0], [0.4, 0.4, 0.3], [-0.4, -0.4, 0.3]];

// Surface Nets：每个跨零的格子放一个顶点（边交点平均），每条跨零的边出一个四边形
export function surfaceNets(field, colorFn, { ao = 0, aoR = 0.5, aux = null } = {}) {
  const { nx, ny, nz, d } = field;
  const vid = new Int32Array(nx * ny * nz).fill(-1);
  const pos = [], col = [], nor = [], idx = [], auxA = [];
  const p = new THREE.Vector3();
  const cornerOff = [[0, 0, 0], [1, 0, 0], [0, 1, 0], [1, 1, 0], [0, 0, 1], [1, 0, 1], [0, 1, 1], [1, 1, 1]];
  const edges = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]];
  const cv = new Float32Array(8);
  const cell = field.cell;
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
    let mask = 0;
    for (let c = 0; c < 8; c++) {
      const o = cornerOff[c];
      const v = d[field.idx(i + o[0], j + o[1], k + o[2])];
      cv[c] = v;
      if (v > 0) mask |= 1 << c;
    }
    if (mask === 0 || mask === 255) continue;
    let sx = 0, sy = 0, sz = 0, n = 0;
    for (const [a, b] of edges) {
      const va = cv[a], vb = cv[b];
      if ((va > 0) === (vb > 0)) continue;
      const t = va / (va - vb);
      const oa = cornerOff[a], ob = cornerOff[b];
      sx += oa[0] + (ob[0] - oa[0]) * t; sy += oa[1] + (ob[1] - oa[1]) * t; sz += oa[2] + (ob[2] - oa[2]) * t;
      n++;
    }
    const x = field.origin.x + (i + sx / n) * cell, y = field.origin.y + (j + sy / n) * cell, z = field.origin.z + (k + sz / n) * cell;
    vid[field.idx(i, j, k)] = pos.length / 3;
    pos.push(x, y, z);
    // 法线：密度梯度（指向密度下降方向 = 外侧）
    const e = cell * 0.7;
    const gx = field.sample(x + e, y, z) - field.sample(x - e, y, z);
    const gy = field.sample(x, y + e, z) - field.sample(x, y - e, z);
    const gz = field.sample(x, y, z + e) - field.sample(x, y, z - e);
    p.set(-gx, -gy, -gz).normalize();
    nor.push(p.x, p.y, p.z);
    // 材质：取该格子 8 角里最"实"的那个
    let best = 0, bv = -1e9;
    for (let c = 0; c < 8; c++) if (cv[c] > bv) { bv = cv[c]; best = c; }
    const o = cornerOff[best];
    const mid = field.m[field.idx(i + o[0], j + o[1], k + o[2])];
    const cc = colorFn(x, y, z, mid);
    if (aux) auxA.push(aux(mid, x, y, z));
    let shade = 1;
    if (ao > 0) {
      // 体素 AO：沿法线与几个斜向取样，周围越"实"越暗 —— 缝里黑、凸处亮
      let occ = 0;
      for (let a = 0; a < AO_DIRS.length; a++) {
        const dv = AO_DIRS[a];
        const tx = p.x * 0.8 + dv[0], ty = p.y * 0.8 + dv[1], tz = p.z * 0.8 + dv[2];
        const L = Math.hypot(tx, ty, tz) || 1;
        for (const r of [0.45, 1]) {
          const v = field.sample(x + tx / L * aoR * r, y + ty / L * aoR * r, z + tz / L * aoR * r);
          occ += Math.max(0, Math.min(1, v * 1.5 + 0.5)) * (r < 0.5 ? 0.6 : 0.4);
        }
      }
      occ /= AO_DIRS.length;
      shade = 1 - ao * Math.min(1, occ * 1.6);
    }
    col.push(cc[0] * shade, cc[1] * shade, cc[2] * shade);
  }
  // 面
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) {
    const s0 = d[field.idx(i, j, k)] > 0;
    // x 方向边 (i,j,k)-(i+1,j,k)：周围格子 (i, j-1..j, k-1..k)
    if (i < nx - 1) {
      const s1 = d[field.idx(i + 1, j, k)] > 0;
      if (s0 !== s1) quad(vid[field.idx(i, j - 1, k - 1)], vid[field.idx(i, j, k - 1)], vid[field.idx(i, j, k)], vid[field.idx(i, j - 1, k)], s0);
    }
    if (j < ny - 1) {
      const s1 = d[field.idx(i, j + 1, k)] > 0;
      if (s0 !== s1) quad(vid[field.idx(i - 1, j, k - 1)], vid[field.idx(i - 1, j, k)], vid[field.idx(i, j, k)], vid[field.idx(i, j, k - 1)], s0);
    }
    if (k < nz - 1) {
      const s1 = d[field.idx(i, j, k + 1)] > 0;
      if (s0 !== s1) quad(vid[field.idx(i - 1, j - 1, k)], vid[field.idx(i, j - 1, k)], vid[field.idx(i, j, k)], vid[field.idx(i - 1, j, k)], s0);
    }
  }
  // 绕序按密度梯度定（比查表稳）
  function quad(a, b, c, e) {
    if (a < 0 || b < 0 || c < 0 || e < 0) return;
    const ax = pos[a * 3], ay = pos[a * 3 + 1], az = pos[a * 3 + 2];
    const ux = pos[b * 3] - ax, uy = pos[b * 3 + 1] - ay, uz = pos[b * 3 + 2] - az;
    const vx = pos[c * 3] - ax, vy = pos[c * 3 + 1] - ay, vz = pos[c * 3 + 2] - az;
    const cx = uy * vz - uz * vy, cy = uz * vx - ux * vz, cz = ux * vy - uy * vx;
    const nx_ = nor[a * 3] + nor[c * 3], ny_ = nor[a * 3 + 1] + nor[c * 3 + 1], nz_ = nor[a * 3 + 2] + nor[c * 3 + 2];
    if (cx * nx_ + cy * ny_ + cz * nz_ >= 0) idx.push(a, b, c, a, c, e);
    else idx.push(a, c, b, a, e, c);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('color', new THREE.Float32BufferAttribute(col, 3));
  if (aux) g.setAttribute('aux', new THREE.Float32BufferAttribute(auxA, 1));
  g.setIndex(idx);
  g.computeBoundingSphere();
  return g;
}
