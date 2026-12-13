// 翡翠：毛料生成、看皮线索、切面评估、成品判定。
// 翡翠不是"刻面"玩法，是"赌"和"取"：赌皮下有没有绿、种老不老；切开后决定从哪儿取手镯 / 平安扣 / 蛋面。
import { rng } from '../gem/gem.js';
import { jadeAt } from './jadeNoise.js';
import { GRADES } from '../core/ui.js';

// 色系：albedo（线性）；墨翠反光近黑、透光是绿
export const HUES = {
  green: { name: '绿', col: [0.06, 0.55, 0.2], deep: [0.015, 0.36, 0.09] },
  lavender: { name: '紫罗兰', col: [0.6, 0.48, 0.8], deep: [0.45, 0.3, 0.7] },
  yellow: { name: '黄翡', col: [0.86, 0.58, 0.16], deep: [0.7, 0.36, 0.06] },
  black: { name: '墨翠', col: [0.07, 0.1, 0.07], deep: [0.03, 0.05, 0.03] },
  none: { name: '无色', col: [0.86, 0.9, 0.86], deep: [0.8, 0.84, 0.8] },
};
export const RINDS = {
  huangsha: { name: '黄沙皮', col: [0.5, 0.42, 0.3] },
  wusha: { name: '黑乌沙', col: [0.11, 0.11, 0.1] },
  baiyan: { name: '白盐沙', col: [0.72, 0.69, 0.62] },
  hongpi: { name: '红蜡皮', col: [0.5, 0.25, 0.14] },
};

// 种：0 豆种 → 1 玻璃种
export function zhongWord(z) { return z > 0.82 ? '玻璃种' : z > 0.62 ? '冰种' : z > 0.44 ? '糯冰种' : z > 0.26 ? '糯种' : '豆种'; }
// 种 → 每毫米消光（越老越透）
export function sigmaMM(z) { return 0.04 + Math.pow(1 - z, 2.2) * 0.72; }
export function bodyColor(z) {
  // 豆种灰绿发闷，糯种奶白，冰/玻璃近无色
  const t = Math.pow(z, 0.8);
  return [0.6 + 0.3 * t, 0.68 + 0.25 * t, 0.58 + 0.29 * t];
}

export function makeJadeRough(seed, force = {}) {
  const r = rng((Math.imul(seed + 17, 2654435761) ^ 0x5bd1e995) >>> 0);
  for (let i = 0; i < 5; i++) r(); // xorshift 的前几个数和种子相关，丢掉
  const z = force.zhong ?? Math.min(0.97, Math.pow(r(), 1.5));
  const hr = r();
  const hue = force.hue || (hr < 0.58 ? 'green' : hr < 0.72 ? 'lavender' : hr < 0.82 ? 'yellow' : hr < 0.87 ? 'black' : 'none');
  const colorAmt = force.colorAmt ?? Math.pow(r(), 1.6);
  const J = {
    seed: (seed * 7 + 3) >>> 0,
    scale: 1.3 + r() * 1.4,
    thr: 0.78 - colorAmt * 0.42,
    vein: 0.3 + r() * 0.6,
    warp: 0.6 + r() * 0.9,
    cotton: force.cotton ?? Math.min(1, (1 - z) * 0.9 * r() + 0.1),
  };
  // 皮壳：老坑料多黑乌沙 / 红蜡皮（线索，不是保证）
  const rk = r();
  const rind = z > 0.55 ? (rk < 0.5 ? 'wusha' : rk < 0.75 ? 'hongpi' : 'huangsha') : (rk < 0.45 ? 'huangsha' : rk < 0.8 ? 'baiyan' : 'wusha');
  const crack = r() < 0.22 ? { n: [r() - 0.5, r() - 0.5, r() - 0.5], d: (r() - 0.5) * 0.6, r: 0.5 + r() * 0.5 } : null;
  if (crack) { const L = Math.hypot(...crack.n) || 1; crack.n = crack.n.map((v) => v / L); }
  const rough = {
    kind: 'jade', id: 'j' + seed.toString(36), seed, zhong: z, hue, colorAmt, J, rind, crack,
    lump: 1.0 + r() * 0.25,
    // 看皮线索：松花（皮上的绿点，皮下大概率有绿）与蟒带（一圈带状纹，常伴好种）
    songhua: colorAmt > 0.45 && hue !== 'none' ? true : r() < 0.15,
    mang: z > 0.55 ? r() < 0.75 : r() < 0.2,
  };
  // 市场"看皮估价"：只看得到线索
  rough.ask = Math.round((620 + (rough.songhua ? 1250 : 0) + (rough.mang ? 1000 : 0) + (rind === 'wusha' || rind === 'hongpi' ? 680 : 0)) * (0.8 + r() * 0.5) * rough.lump / 10) * 10;
  return rough;
}

// 在若干采样点上评估料性（切面 / 成品体积）
export function sampleStats(rough, pts) {
  let g = 0, gmax = 0, cot = 0, n = 0;
  const vals = [];
  for (const p of pts) {
    const [gr, ct] = jadeAt(p[0], p[1], p[2], rough.J);
    g += gr; gmax = Math.max(gmax, gr); cot += ct; n++;
    vals.push(gr);
  }
  g /= Math.max(1, n); cot /= Math.max(1, n);
  let varr = 0; for (const v of vals) varr += (v - g) * (v - g);
  return { green: g, gmax, cotton: cot, even: 1 - Math.sqrt(varr / Math.max(1, n)) * 2 };
}

export function colorWord(hue, green) {
  if (hue === 'none' || green < 0.08) return '白底';
  if (hue === 'green') return green > 0.68 ? '帝王绿' : green > 0.42 ? '阳绿' : green > 0.2 ? '飘绿' : '飘花';
  if (hue === 'lavender') return green > 0.5 ? '浓紫罗兰' : green > 0.2 ? '紫罗兰' : '春带彩';
  if (hue === 'yellow') return green > 0.45 ? '黄翡' : '飘黄';
  return green > 0.4 ? '墨翠' : '飘墨';
}

export const PRODUCTS = {
  bangle: { name: '手镯', mm: 33.7, note: '最吃料 · 最值钱', mult: 3.0 },
  buckle: { name: '平安扣', mm: 20, note: '寓意好 · 好出手', mult: 1.6 },
  cabochon: { name: '蛋面', mm: 9, note: '只取最好的一小块', mult: 1.25 },
};

// 成品判定：种 / 色 / 净（棉、裂）/ 工（成型 + 抛光）
export function judgeJade(rec) {
  const z = rec.zhong;
  const hueMul = { green: 1, lavender: 0.75, yellow: 0.55, black: 0.6, none: 0.25 }[rec.hue];
  const colorS = rec.hue === 'none' ? 0.3 + 0.1 * z : Math.min(1, rec.green * 1.25) * hueMul + 0.25 * (1 - hueMul) * rec.green;
  const clean = Math.max(0, 1 - rec.cotton * 1.4 - (rec.cracked ? 0.6 : 0));
  const work = Math.pow(Math.max(0, Math.min(1, rec.polish)), 1.4) * (rec.shape ?? 1);
  let q = 0.36 * z + 0.32 * colorS + 0.18 * clean + 0.14 * work;
  if (rec.cracked) q = Math.min(q, 0.5);
  const g = q >= 0.8 ? 4 : q >= 0.64 ? 3 : q >= 0.48 ? 2 : q >= 0.32 ? 1 : 0;
  const unique = rec.hue === 'green' && z > 0.82 && rec.green > 0.62 && !rec.cracked;
  const zMul = 24 + Math.pow(z, 3) * 1600;
  const cMul = 1 + colorS * 9 * hueMul;
  const value = Math.round(zMul * cMul * PRODUCTS[rec.product].mult * (0.35 + clean * 0.65) * (0.6 + work * 0.4) * (unique ? 2.5 : 1) * (rec.metal ? 1.1 : 1) / 10) * 10 + (rec.metal ? 260 : 0);
  const words = { zhong: zhongWord(z), color: colorWord(rec.hue, rec.green), clean: rec.cracked ? '有裂' : rec.cotton < 0.06 ? '无棉' : rec.cotton < 0.18 ? '少棉' : '多棉', work: work > 0.9 ? '极佳' : work > 0.75 ? '很好' : work > 0.55 ? '好' : '一般' };
  return { q, grade: g, gradeInfo: GRADES[g], unique, value, words, text: jadeText(rec, words, unique, g) };
}

function jadeText(rec, w, unique, g) {
  if (unique) return '玻璃地子上一汪帝王绿，灯下起荧。这样的料，世上只此一件。';
  const L = [];
  if (rec.zhong > 0.62) L.push(`${w.zhong}，水头足，灯一打就透。`);
  else if (rec.zhong > 0.3) L.push(`${w.zhong}，细糯温润。`);
  else L.push('豆种，颗粒粗，水头短。');
  if (w.color === '帝王绿' || w.color === '阳绿') L.push(`${w.color}正而匀，满眼的春色。`);
  else if (w.color.includes('飘')) L.push('色飘在底子上，取料取得巧。');
  else if (w.color === '白底') L.push('无色，靠种取胜。');
  else L.push(`${w.color}，少见的颜色。`);
  if (rec.cracked) L.push('可惜有一道裂，走了价。');
  else if (rec.cotton > 0.18) L.push('棉多了些，底子发白。');
  if (g >= 3 && !rec.cracked) L.push('值得留着。');
  return L.join('');
}

export function jadeName(rec) {
  const p = PRODUCTS[rec.product].name;
  const w = colorWord(rec.hue, rec.green);
  return `${zhongWord(rec.zhong)}${w === '白底' ? '' : w}${p === '蛋面' ? (rec.metal ? '戒' : '蛋面') : p}`;
}
