// 切工库：每种切工 = 分"层(tier)"的一组平面。刻面玩法就是按层把平面一刀刀推到交汇点。
// 原石晶形 = 另一组平面（八面体、六方柱、菱形十二面体……）。
import * as THREE from 'three';
import { planeFrom3, plane, transformPlanes, buildPolytope, verticesOf } from './poly.js';

const D2R = Math.PI / 180;
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const az = (phi, r, y) => V(r * Math.cos(phi), y, r * Math.sin(phi));

// ---------------------------------------------------------------------------
// 圆形明亮式（57 面）。参数单位：腰围半径 R = 1
// ---------------------------------------------------------------------------
export function roundBrilliant(o = {}) {
  const p = {
    table: 0.56,        // 台面（对角）/ 直径
    crown: 34.5,        // 冠角
    pavilion: 40.8,     // 亭角
    girdle: 0.028,      // 腰厚的一半
    star: 0.5,          // 星刻面长度
    lower: 0.78,        // 下腰面长度
    girdleN: 32,
    ...o,
  };
  const R = 1, g = p.girdle;
  const b = p.crown * D2R, gm = p.pavilion * D2R;
  const rt = p.table;
  const yt = g + (R - rt) * Math.tan(b);
  const c22 = Math.cos(22.5 * D2R);
  const planes = [];
  const O = V(0, 0, 0);
  // 腰棱
  for (let i = 0; i < p.girdleN; i++) {
    const phi = (i + 0.5) / p.girdleN * Math.PI * 2;
    planes.push({ ...plane(V(Math.cos(phi), 0, Math.sin(phi)), R), tier: 'girdle' });
  }
  // 亭部主刻面
  const dP = Math.sin(gm) * R + Math.cos(gm) * g;
  const pavN = [];
  for (let k = 0; k < 8; k++) {
    const phi = k * 45 * D2R;
    const n = V(Math.sin(gm) * Math.cos(phi), -Math.cos(gm), Math.sin(gm) * Math.sin(phi));
    pavN.push(n);
    planes.push({ n, d: dP, tier: 'pav_main' });
  }
  // 下腰面
  const rl = R * (1 - p.lower);
  for (let k = 0; k < 8; k++) {
    const phi = k * 45 * D2R, ph2 = phi + 22.5 * D2R;
    const yl = (Math.sin(gm) * rl * c22 - dP) / Math.cos(gm);
    const L = az(ph2, rl, yl);
    const G0 = az(phi, R, -g), G1 = az(ph2, R, -g), G2 = az(phi + 45 * D2R, R, -g);
    planes.push({ ...planeFrom3(L, G0, G1, O), tier: 'pav_lower' });
    planes.push({ ...planeFrom3(L, G1, G2, O), tier: 'pav_lower' });
  }
  // 台面
  planes.push({ n: V(0, 1, 0), d: yt, tier: 'table' });
  // 冠部主刻面（风筝面）
  const dC = Math.sin(b) * R + Math.cos(b) * g;
  for (let k = 0; k < 8; k++) {
    const phi = k * 45 * D2R;
    planes.push({ n: V(Math.sin(b) * Math.cos(phi), Math.cos(b), Math.sin(b) * Math.sin(phi)), d: dC, tier: 'crown_main' });
  }
  // 星刻面 + 上腰面
  const rtm = rt * c22;
  const rs = rtm + p.star * (R - rtm);
  const ys = (dC - Math.sin(b) * rs * c22) / Math.cos(b);
  const stars = [], uppers = [];
  for (let k = 0; k < 8; k++) {
    const phi = k * 45 * D2R, ph2 = phi + 22.5 * D2R;
    const T0 = az(phi, rt, yt), T1 = az(phi + 45 * D2R, rt, yt);
    const S = az(ph2, rs, ys);
    stars.push({ ...planeFrom3(T0, T1, S, O), tier: 'star' });
    const G0 = az(phi, R, g), G1 = az(ph2, R, g), G2 = az(phi + 45 * D2R, R, g);
    uppers.push({ ...planeFrom3(S, G0, G1, O), tier: 'crown_upper' });
    uppers.push({ ...planeFrom3(S, G1, G2, O), tier: 'crown_upper' });
  }
  planes.push(...stars, ...uppers);
  return {
    id: 'round', name: '圆形明亮式', planes, params: p,
    tiers: ['girdle', 'pav_main', 'pav_lower', 'table', 'crown_main', 'star', 'crown_upper'],
  };
}

export function ovalBrilliant(o = {}) {
  const c = roundBrilliant({ table: 0.55, crown: 35, pavilion: 41.2, ...o });
  const m = new THREE.Matrix4().makeScale(1, 1, 0.74);
  return { ...c, id: 'oval', name: '椭圆形', planes: transformPlanes(c.planes, m) };
}

// ---------------------------------------------------------------------------
// 阶梯式：祖母绿形 / 阿斯切形。outline 是八边形（四边 + 四个 45° 斜角），各层按等距内缩
// ---------------------------------------------------------------------------
export function stepCut(o = {}) {
  const p = {
    a: 1, b: 0.72, corner: 0.24, girdle: 0.026,
    crown: [{ ang: 50, w: 0.09 }, { ang: 38, w: 0.085 }, { ang: 27, w: 0.075 }],
    pav: [{ ang: 58, w: 0.13 }, { ang: 49, w: 0.15 }, { ang: 41, w: 1.0 }],
    id: 'emerald', name: '祖母绿形',
    ...o,
  };
  const s2 = Math.SQRT1_2;
  const dirs = [
    [V(1, 0, 0), p.a], [V(s2, 0, s2), (p.a + p.b - p.corner) * s2],
    [V(0, 0, 1), p.b], [V(-s2, 0, s2), (p.a + p.b - p.corner) * s2],
    [V(-1, 0, 0), p.a], [V(-s2, 0, -s2), (p.a + p.b - p.corner) * s2],
    [V(0, 0, -1), p.b], [V(s2, 0, -s2), (p.a + p.b - p.corner) * s2],
  ];
  const planes = [];
  const g = p.girdle;
  for (const [u, d] of dirs) planes.push({ n: u.clone(), d, tier: 'girdle' });
  // 亭部（从腰往下）
  let inset = 0, y = -g;
  p.pav.forEach((t, i) => {
    const th = t.ang * D2R;
    for (const [u, d] of dirs) {
      const n = V(Math.sin(th) * u.x, -Math.cos(th), Math.sin(th) * u.z);
      const P = u.clone().multiplyScalar(d - inset).setY(y);
      planes.push({ n, d: n.dot(P), tier: 'pav' + (i + 1) });
    }
    inset += t.w; y -= t.w * Math.tan(th);
  });
  // 冠部
  inset = 0; y = g;
  const crownTiers = [];
  p.crown.forEach((t, i) => {
    const th = t.ang * D2R;
    for (const [u, d] of dirs) {
      const n = V(Math.sin(th) * u.x, Math.cos(th), Math.sin(th) * u.z);
      const P = u.clone().multiplyScalar(d - inset).setY(y);
      crownTiers.push({ n, d: n.dot(P), tier: 'crown' + (i + 1) });
    }
    inset += t.w; y += t.w * Math.tan(th);
  });
  planes.push({ n: V(0, 1, 0), d: y, tier: 'table' });
  planes.push(...crownTiers);
  return {
    id: p.id, name: p.name, planes, params: p,
    tiers: ['girdle', 'pav1', 'pav2', 'pav3', 'table', 'crown1', 'crown2', 'crown3'],
  };
}

export function emeraldCut(o = {}) { return stepCut(o); }
export function asscherCut(o = {}) {
  return stepCut({ a: 1, b: 1, corner: 0.42, id: 'asscher', name: '阿斯切形', crown: [{ ang: 48, w: 0.1 }, { ang: 36, w: 0.09 }, { ang: 26, w: 0.08 }], pav: [{ ang: 56, w: 0.15 }, { ang: 48, w: 0.17 }, { ang: 41, w: 1.0 }], ...o });
}

// 公主方：方形轮廓 + 亭部四向多层"人字"刻面（近似为四向多级角度）
export function princessCut(o = {}) {
  const p = { girdle: 0.024, crownAng: 36, table: 0.7, ...o };
  const planes = [];
  const g = p.girdle;
  const dirs = [V(1, 0, 0), V(0, 0, 1), V(-1, 0, 0), V(0, 0, -1)];
  for (const u of dirs) planes.push({ n: u.clone(), d: 1, tier: 'girdle' });
  // 四个角稍微倒一点，防止尖角崩
  const s2 = Math.SQRT1_2;
  for (const u of [V(s2, 0, s2), V(-s2, 0, s2), V(-s2, 0, -s2), V(s2, 0, -s2)]) planes.push({ n: u, d: 1.36, tier: 'girdle' });
  // 亭部：每个方向 3 级（陡→缓），偏转出人字纹
  // 每一级的起点落在上一级的面上（否则陡的那级会被缓的整个吃掉）
  const pavA = [[64, 0], [54, 0.16], [43, 0.4]];
  let py = -g, pIns = 0, pAng = 64;
  pavA.forEach(([ang, ins], i) => {
    const th = ang * D2R;
    py -= (ins - pIns) * Math.tan(pAng * D2R);
    pIns = ins; pAng = ang;
    for (const u of dirs) {
      for (const tw of [-14, 14]) {
        const r = u.clone().applyAxisAngle(V(0, 1, 0), tw * D2R);
        const n = V(Math.sin(th) * r.x, -Math.cos(th), Math.sin(th) * r.z);
        const P = u.clone().multiplyScalar(1 - ins).setY(py + 0.004 * i);
        planes.push({ n, d: n.dot(P), tier: 'pav' + (i + 1) });
      }
    }
  });
  const th = p.crownAng * D2R;
  const yt = g + (1 - p.table) * Math.tan(th);
  planes.push({ n: V(0, 1, 0), d: yt, tier: 'table' });
  for (const u of dirs) {
    const n = V(Math.sin(th) * u.x, Math.cos(th), Math.sin(th) * u.z);
    planes.push({ n, d: n.dot(u.clone().setY(g)), tier: 'crown1' });
    for (const tw of [-30, 30]) {
      const r = u.clone().applyAxisAngle(V(0, 1, 0), tw * D2R);
      const th2 = (p.crownAng + 6) * D2R;
      const n2 = V(Math.sin(th2) * r.x, Math.cos(th2), Math.sin(th2) * r.z);
      planes.push({ n: n2, d: n2.dot(u.clone().multiplyScalar(0.98).setY(g)) + 0.004, tier: 'crown2' });
    }
  }
  return { id: 'princess', name: '公主方', planes, params: p, tiers: ['girdle', 'pav1', 'pav2', 'pav3', 'table', 'crown1', 'crown2'] };
}

export const CUTS = {
  round: { make: roundBrilliant, name: '圆形明亮', note: '火彩最盛', yieldHint: '损耗大' },
  oval: { make: ovalBrilliant, name: '椭圆', note: '显大', yieldHint: '损耗中' },
  emerald: { make: emeraldCut, name: '祖母绿', note: '显色显净', yieldHint: '保重高' },
  princess: { make: princessCut, name: '公主方', note: '锋利明亮', yieldHint: '保重中' },
};

export const TIER_NAMES = {
  girdle: '腰棱', pav_main: '亭部主面', pav_lower: '下腰面', table: '台面', crown_main: '冠部主面', star: '星刻面', crown_upper: '上腰面',
  pav1: '亭部一级', pav2: '亭部二级', pav3: '亭部三级', crown1: '冠部一级', crown2: '冠部二级', crown3: '冠部三级',
};

// 单位化：把切工缩放到"内接球/外接尺寸"便于放进原石
export function normalizeCut(cut) {
  const poly = buildPolytope(cut.planes);
  const vs = verticesOf(poly);
  const box = new THREE.Box3().setFromPoints(vs);
  const c = box.getCenter(new THREE.Vector3());
  // 平移到中心
  const m = new THREE.Matrix4().makeTranslation(-c.x, -c.y, -c.z);
  return { ...cut, planes: transformPlanes(cut.planes, m), size: box.getSize(new THREE.Vector3()) };
}

// ---------------------------------------------------------------------------
// 原石晶形（单位尺寸，含一点随机畸变，让每块原石都不一样）
// ---------------------------------------------------------------------------
export function crystalHabit(kind, rnd = Math.random) {
  const jit = (a) => 1 + (rnd() - 0.5) * a;
  const planes = [];
  const push = (n, d, tier = 'xtal') => planes.push({ ...plane(n, d), tier });
  if (kind === 'octahedron') {
    for (const sx of [-1, 1]) for (const sy of [-1, 1]) for (const sz of [-1, 1]) push(V(sx, sy * 1.05, sz), 1.0 * jit(0.16));
    // 立方体小截角
    for (const [x, y, z] of [[1, 0, 0], [-1, 0, 0], [0, 1, 0], [0, -1, 0], [0, 0, 1], [0, 0, -1]]) push(V(x, y, z), 0.86 * jit(0.12));
  } else if (kind === 'hexprism') { // 绿柱石：六方柱 + 平顶
    const h = 1.05 * jit(0.2);
    for (let k = 0; k < 6; k++) { const a = k * 60 * D2R; push(V(Math.cos(a), 0, Math.sin(a)), 0.62 * jit(0.1)); }
    push(V(0, 1, 0), h); push(V(0, -1, 0), h * jit(0.2));
    for (let k = 0; k < 6; k++) { const a = (k * 60 + 30) * D2R; push(V(Math.cos(a) * 0.9, 1.4, Math.sin(a) * 0.9), h * 0.98); }
  } else if (kind === 'barrel') { // 刚玉：六方双锥（桶状）
    for (let k = 0; k < 6; k++) { const a = k * 60 * D2R; push(V(Math.cos(a), 0, Math.sin(a)), 0.7 * jit(0.1)); }
    for (let k = 0; k < 6; k++) {
      const a = (k * 60) * D2R;
      push(V(Math.cos(a), 0.32, Math.sin(a)), 0.76 * jit(0.08));
      push(V(Math.cos(a), -0.32, Math.sin(a)), 0.76 * jit(0.08));
    }
    push(V(0, 1, 0), 0.9 * jit(0.15)); push(V(0, -1, 0), 0.9 * jit(0.15));
  } else if (kind === 'dodeca') { // 石榴石：菱形十二面体
    const vs = [[1, 1, 0], [1, -1, 0], [-1, 1, 0], [-1, -1, 0], [1, 0, 1], [1, 0, -1], [-1, 0, 1], [-1, 0, -1], [0, 1, 1], [0, 1, -1], [0, -1, 1], [0, -1, -1]];
    for (const [x, y, z] of vs) push(V(x, y, z), 0.9 * jit(0.12));
  } else if (kind === 'quartz') { // 石英：六方柱 + 菱面体尖顶，底部是断口
    for (let k = 0; k < 6; k++) { const a = k * 60 * D2R; push(V(Math.cos(a), 0, Math.sin(a)), 0.55 * jit(0.14)); }
    for (let k = 0; k < 6; k++) { const a = k * 60 * D2R; push(V(Math.cos(a), 0.75, Math.sin(a)), 0.85 * (k % 2 ? 1.04 : 0.98) * jit(0.06)); }
    push(V((rnd() - 0.5) * 0.4, -1, (rnd() - 0.5) * 0.4), 0.9 * jit(0.2));
  } else { // 随机碎块
    for (let i = 0; i < 14; i++) {
      const n = V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5).normalize();
      push(n, 0.8 * jit(0.3));
    }
  }
  return planes;
}

// 宝石品种 → 晶形
export const HABIT_OF = {
  diamond: 'octahedron', spinel: 'octahedron', ruby: 'barrel', sapphire: 'barrel',
  emerald: 'hexprism', aquamarine: 'hexprism', amethyst: 'quartz', citrine: 'quartz',
  demantoid: 'dodeca', garnet: 'dodeca', peridot: 'dodeca', tanzanite: 'barrel', tourmaline: 'hexprism',
};
