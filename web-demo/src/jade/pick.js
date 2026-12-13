// 翡翠取料的纯计算：成品摆放矩阵、成品体积采样、最佳位置。
// 不依赖画面，切石（估价）、取料、成型、鉴定、对照共用；移植 UrhoX 时原样翻成 Lua。
import * as THREE from 'three';
import { sampleStats, PRODUCTS, judgeJade } from './jadeData.js';

export const JADE_UNIT_MM = 50; // 毛料空间 1 单位 = 50 mm

// 各成品体积内的采样点（成品局部坐标，轴 = y）
const LOCAL_PTS = {};
function localPts(kind) {
  if (LOCAL_PTS[kind]) return LOCAL_PTS[kind];
  const P = [];
  if (kind === 'bangle') {
    for (let i = 0; i < 40; i++) {
      const a = i / 40 * Math.PI * 2;
      for (const [dr, dy] of [[0, 0], [0.1, 0], [-0.1, 0], [0, 0.1], [0, -0.1]]) P.push(new THREE.Vector3(Math.cos(a) * (1 + dr), dy, Math.sin(a) * (1 + dr)));
    }
  } else if (kind === 'buckle') {
    for (let i = 0; i < 28; i++) {
      const a = i / 28 * Math.PI * 2;
      for (const r of [0.38, 0.62, 0.9]) for (const dy of [-0.08, 0.08]) P.push(new THREE.Vector3(Math.cos(a) * r, dy, Math.sin(a) * r));
    }
  } else {
    for (let i = -4; i <= 4; i++) for (let k = -4; k <= 4; k++) for (const y of [0.05, 0.22, 0.38]) {
      const x = i / 4.4, z = k / 4.4 * 0.75;
      if ((x * x) + (y / 0.5) ** 2 + (z / 0.75) ** 2 < 0.95) P.push(new THREE.Vector3(x, y, z));
    }
  }
  LOCAL_PTS[kind] = P;
  return P;
}
// 成品在面上的外轮廓（局部 xz）
export function outline(kind) {
  const loops = [];
  const circ = (r, sz = 1) => { const L = []; for (let i = 0; i <= 96; i++) { const a = i / 96 * Math.PI * 2; L.push([Math.cos(a) * r, Math.sin(a) * r * sz]); } return L; };
  if (kind === 'bangle') { loops.push(circ(1.17), circ(0.83)); }
  else if (kind === 'buckle') { loops.push(circ(1.0), circ(0.32)); }
  else loops.push(circ(1, 0.75));
  return loops;
}
// 成品半厚（局部单位）：中心离切面多远
export const HALF_T = { bangle: 0.18, buckle: 0.16, cabochon: 0.0 };

// 面上一点 f（毛料坐标）→ 成品局部 → 毛料 的矩阵
export function pickMatrix(kind, n, f, rotA = 0) {
  const mm = PRODUCTS[kind].mm, s = mm / JADE_UNIT_MM;
  const t1 = Math.abs(n.x) > 0.8 ? new THREE.Vector3(0, 1, 0) : new THREE.Vector3(1, 0, 0);
  let u = t1.sub(n.clone().multiplyScalar(t1.dot(n))).normalize();
  let v = new THREE.Vector3().crossVectors(u, n);
  if (rotA) { const c = Math.cos(rotA), sn = Math.sin(rotA); const u2 = u.clone().multiplyScalar(c).addScaledVector(v, sn); v = v.clone().multiplyScalar(c).addScaledVector(u, -sn); u = u2; }
  const c = f.clone().addScaledVector(n, (HALF_T[kind] + 0.03) * s);
  const R = new THREE.Matrix4().makeBasis(u, n, v);
  return new THREE.Matrix4().makeTranslation(c.x, c.y, c.z).multiply(R).multiply(new THREE.Matrix4().makeScale(s, s, s));
}

// 这一摆放下，成品里是什么料
export function evalPick(rough, fieldB, kind, M) {
  const P = localPts(kind);
  const pts = [];
  let inside = 0;
  const cr = rough.crack;
  let crPos = 0, crNeg = 0;
  const q = new THREE.Vector3();
  for (const p of P) {
    q.copy(p).applyMatrix4(M);
    if (fieldB.sample(q.x, q.y, q.z) > 0.04) inside++;
    pts.push([q.x, q.y, q.z]);
    if (cr) {
      const cx = cr.n[0] * cr.d, cy = cr.n[1] * cr.d, cz = cr.n[2] * cr.d;
      if (Math.hypot(q.x - cx, q.y - cy, q.z - cz) < cr.r) {
        const sd = cr.n[0] * q.x + cr.n[1] * q.y + cr.n[2] * q.z - cr.d;
        if (sd > 0) crPos++; else crNeg++;
      }
    }
  }
  const st = sampleStats(rough, pts);
  const green = Math.min(1, st.green * 0.55 + st.gmax * 0.45);
  const cracked = crPos > 0 && crNeg > 0;
  const fit = inside / P.length;
  const j = judgeJade({ zhong: rough.zhong, hue: rough.hue, green, cotton: st.cotton, cracked, polish: 1, shape: 1, product: kind });
  return { fit, green, cotton: st.cotton, cracked, value: fit > 0.985 ? j.value : 0, words: j.words };
}

export function faceBasis(n) {
  const t1 = Math.abs(n.x) > 0.8 ? new THREE.Vector3(0, 1, 0) : new THREE.Vector3(1, 0, 0);
  const u = t1.sub(n.clone().multiplyScalar(t1.dot(n))).normalize();
  return { u, v: new THREE.Vector3().crossVectors(u, n) };
}

// 自动找每种成品"最值钱的位置"（给卡片标价，也作初始摆放，切石时的"切开估"也用它）
export function bestPlacement(rough, fieldB, cut, kind) {
  const { n, d } = cut;
  const { u, v } = faceBasis(n);
  const c0 = n.clone().multiplyScalar(d);
  let best = { value: -1 };
  const R = fieldB.R0;
  for (let i = -6; i <= 6; i++) for (let j = -6; j <= 6; j++) {
    const f = c0.clone().addScaledVector(u, i / 6 * R * 0.8).addScaledVector(v, j / 6 * R * 0.8);
    const M = pickMatrix(kind, n, f);
    const e = evalPick(rough, fieldB, kind, M);
    const score = e.value + e.fit * 10;
    if (score > best.value) best = { value: score, f, e };
  }
  return best;
}
export function bestPlacements(rough, fieldB, cut) {
  const out = {};
  for (const k of Object.keys(PRODUCTS)) out[k] = bestPlacement(rough, fieldB, cut, k);
  return out;
}
