// 凸多面体：一颗宝石 = 若干平面围成的凸体（半空间交集）。
// 同一组平面同时驱动三件事：网格（看到的刻面）、着色器（光在体内的反射/折射）、判定（克拉/比例）。
// 移植 UrhoX：本文件是纯数学，逐行翻成 Lua 即可（CustomGeometry 写顶点，平面数组写进材质参数）。
import * as THREE from 'three';

const EPS = 1e-6;

// 平面：{ n: Vector3(单位外法线), d: number, tier: string, id: number }，内部满足 n·x <= d
export function plane(n, d, tier = '', extra = {}) {
  const nn = n.clone().normalize();
  return { n: nn, d: d / n.length(), tier, ...extra };
}

// 过三点的平面，法线指向远离 inside 点的一侧
export function planeFrom3(a, b, c, inside = new THREE.Vector3(), tier = '') {
  const n = new THREE.Vector3().subVectors(b, a).cross(new THREE.Vector3().subVectors(c, a)).normalize();
  let d = n.dot(a);
  if (n.dot(inside) > d) { n.negate(); d = -d; }
  return { n, d, tier };
}

// 用平面集合裁剪出凸多边形面片。返回 { faces:[{pid, verts:[V3]}], planes }
export function buildPolytope(planes, bound = 4) {
  // 起始包围盒
  const B = bound;
  const box = [
    [[-B, -B, -B], [-B, -B, B], [-B, B, B], [-B, B, -B]],
    [[B, -B, -B], [B, B, -B], [B, B, B], [B, -B, B]],
    [[-B, -B, -B], [B, -B, -B], [B, -B, B], [-B, -B, B]],
    [[-B, B, -B], [-B, B, B], [B, B, B], [B, B, -B]],
    [[-B, -B, -B], [-B, B, -B], [B, B, -B], [B, -B, -B]],
    [[-B, -B, B], [B, -B, B], [B, B, B], [-B, B, B]],
  ];
  let faces = box.map((f) => ({ pid: -1, verts: f.map((p) => new THREE.Vector3(...p)) }));
  planes.forEach((pl, pi) => {
    faces = clipFaces(faces, pl, pi);
  });
  // 去掉包围盒残留（说明平面没把体围住）
  faces = faces.filter((f) => f.pid >= 0 && f.verts.length >= 3);
  return { faces, planes };
}

function clipFaces(faces, pl, pi) {
  const out = [];
  const capPts = [];
  for (const f of faces) {
    const vs = f.verts;
    const res = [];
    for (let i = 0; i < vs.length; i++) {
      const a = vs[i], b = vs[(i + 1) % vs.length];
      const da = pl.n.dot(a) - pl.d, db = pl.n.dot(b) - pl.d;
      const ina = da <= EPS, inb = db <= EPS;
      if (ina) res.push(a);
      if (ina !== inb) {
        const t = da / (da - db);
        const p = a.clone().lerp(b, t);
        res.push(p);
        capPts.push(p);
      } else if (ina && Math.abs(da) <= EPS) {
        capPts.push(a);
      }
    }
    if (res.length >= 3) out.push({ pid: f.pid, verts: dedupe(res) });
  }
  // 封口
  const cap = dedupe(capPts);
  if (cap.length >= 3) {
    const c = new THREE.Vector3();
    cap.forEach((p) => c.add(p));
    c.multiplyScalar(1 / cap.length);
    const u = new THREE.Vector3().subVectors(cap[0], c).normalize();
    const v = new THREE.Vector3().crossVectors(pl.n, u).normalize();
    cap.sort((p, q) => {
      const ap = Math.atan2(v.dot(new THREE.Vector3().subVectors(p, c)), u.dot(new THREE.Vector3().subVectors(p, c)));
      const aq = Math.atan2(v.dot(new THREE.Vector3().subVectors(q, c)), u.dot(new THREE.Vector3().subVectors(q, c)));
      return ap - aq;
    });
    // 逆时针（从外法线方向看）
    const nn = new THREE.Vector3().subVectors(cap[1], cap[0]).cross(new THREE.Vector3().subVectors(cap[2], cap[0]));
    if (nn.dot(pl.n) < 0) cap.reverse();
    out.push({ pid: pi, verts: cap });
  }
  return out.map((f) => ({ pid: f.pid, verts: f.verts }));
}

function dedupe(pts) {
  const out = [];
  for (const p of pts) {
    if (!out.some((q) => q.distanceToSquared(p) < 1e-10)) out.push(p);
  }
  // 去掉共线点
  if (out.length > 3) {
    const r = [];
    for (let i = 0; i < out.length; i++) {
      const a = out[(i + out.length - 1) % out.length], b = out[i], c = out[(i + 1) % out.length];
      const cr = new THREE.Vector3().subVectors(b, a).cross(new THREE.Vector3().subVectors(c, b));
      if (cr.lengthSq() > 1e-12) r.push(b);
    }
    if (r.length >= 3) return r;
  }
  return out;
}

// 体积（克拉换算用）
export function volumeOf(poly) {
  let v = 0;
  for (const f of poly.faces) {
    const a = f.verts[0];
    for (let i = 1; i < f.verts.length - 1; i++) {
      v += a.dot(new THREE.Vector3().crossVectors(f.verts[i], f.verts[i + 1])) / 6;
    }
  }
  return Math.abs(v);
}

export function verticesOf(poly) {
  const out = [];
  for (const f of poly.faces) for (const p of f.verts) if (!out.some((q) => q.distanceToSquared(p) < 1e-9)) out.push(p);
  return out;
}

export function boundsOf(poly) {
  const b = new THREE.Box3();
  for (const f of poly.faces) for (const p of f.verts) b.expandByPoint(p);
  return b;
}

// 生成平面着色网格：每个三角形带 facet id（平面序号）与面法线
export function polyGeometry(poly) {
  const pos = [], nor = [], fid = [], bary = [], emask = [];
  for (const f of poly.faces) {
    const n = poly.planes[f.pid].n;
    const a = f.verts[0];
    for (let i = 1; i < f.verts.length - 1; i++) {
      const b = f.verts[i], c = f.verts[i + 1];
      pos.push(a.x, a.y, a.z, b.x, b.y, b.z, c.x, c.y, c.z);
      for (let k = 0; k < 3; k++) { nor.push(n.x, n.y, n.z); fid.push(f.pid); }
      bary.push(1, 0, 0, 0, 1, 0, 0, 0, 1);
      // 边线掩码：只有多边形真实边才描（扇形三角的内部对角线不描）
      // k=0: b-c（永远是真实边） k=1: c-a（最后一个扇形） k=2: a-b（第一个扇形）
      const m0 = 1, m1 = i === f.verts.length - 2 ? 1 : 0, m2 = i === 1 ? 1 : 0;
      for (let k = 0; k < 3; k++) emask.push(m0, m1, m2);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
  g.setAttribute('fid', new THREE.Float32BufferAttribute(fid, 1));
  g.setAttribute('bary', new THREE.Float32BufferAttribute(bary, 3));
  g.setAttribute('emask', new THREE.Float32BufferAttribute(emask, 3));
  g.computeBoundingSphere();
  g.computeBoundingBox();
  return g;
}

// 线框（用于"规划切工"的幽灵轮廓）
export function polyEdges(poly) {
  const pts = [];
  const seen = new Set();
  const key = (p) => `${p.x.toFixed(4)},${p.y.toFixed(4)},${p.z.toFixed(4)}`;
  for (const f of poly.faces) {
    for (let i = 0; i < f.verts.length; i++) {
      const a = f.verts[i], b = f.verts[(i + 1) % f.verts.length];
      const ka = key(a), kb = key(b);
      const k = ka < kb ? ka + '|' + kb : kb + '|' + ka;
      if (seen.has(k)) continue;
      seen.add(k);
      pts.push(a.x, a.y, a.z, b.x, b.y, b.z);
    }
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pts, 3));
  return g;
}

// 变换平面（对凸体施加仿射变换后重算平面）
export function transformPlanes(planes, m) {
  const nm = new THREE.Matrix3().getNormalMatrix(m);
  return planes.map((p) => {
    const pt = p.n.clone().multiplyScalar(p.d).applyMatrix4(m);
    const n = p.n.clone().applyMatrix3(nm).normalize();
    return { ...p, n, d: n.dot(pt) };
  });
}

// 把凸体 A 的顶点集 vs（单位尺寸）放进凸体 B（平面集 bp）里，求最大缩放 s（中心 c 固定）
export function maxScaleInside(vs, bp, c = new THREE.Vector3()) {
  let s = Infinity;
  for (const p of bp) {
    const room = p.d - p.n.dot(c);
    for (const v of vs) {
      const k = p.n.dot(v);
      if (k > 1e-9) s = Math.min(s, room / k);
    }
  }
  return s;
}

// 点到凸体内部的"深度"（最近平面距离，负数 = 在体外）
export function insideDepth(planes, p) {
  let m = Infinity;
  for (const pl of planes) m = Math.min(m, pl.d - pl.n.dot(p));
  return m;
}
