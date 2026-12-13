// 原石（毛料）：挖出来时只看得见外皮，品种、晶体大小、颜色、净度都藏在里面 —— "赌石"。
import { rng } from './gem.js';
import { SPECIES } from './species.js';

// 矿脉产出权重（越稀有越少）
const WEIGHTS = [['amethyst', 26], ['aquamarine', 20], ['emerald', 13], ['ruby', 11], ['sapphire', 11], ['demantoid', 8], ['diamond', 11]];

// 外皮颜色：按围岩类型
export const RIND = {
  geode: [0.42, 0.38, 0.34], pegmatite: [0.56, 0.52, 0.47], schist: [0.33, 0.33, 0.30], marble: [0.62, 0.60, 0.56],
  serpentine: [0.30, 0.34, 0.28], kimberlite: [0.26, 0.28, 0.27],
};
// 原石内部基质颜色
export const MATRIX = {
  geode: [0.50, 0.46, 0.42], pegmatite: [0.72, 0.66, 0.58], schist: [0.36, 0.38, 0.34], marble: [0.80, 0.78, 0.74],
  serpentine: [0.32, 0.42, 0.32], kimberlite: [0.22, 0.26, 0.26],
};

export function makeRough(seed, { force = null } = {}) {
  const r = rng(seed);
  let species = force;
  if (!species) {
    const tot = WEIGHTS.reduce((a, w) => a + w[1], 0);
    let x = r() * tot;
    for (const [k, w] of WEIGHTS) { if ((x -= w) <= 0) { species = k; break; } }
  }
  const sp = SPECIES[species];
  const sat = species === 'diamond' ? Math.pow(r(), 1.4) * 0.65 : 0.55 + r() * 0.75;
  const clarity = Math.pow(r(), 1.7) * (species === 'emerald' ? 0.95 : 0.7);
  return {
    id: 'r' + seed.toString(36),
    seed,
    species,
    habit: sp.habit,
    matrix: sp.matrix,
    size: 0.62 + r() * 0.38,       // 晶体在原石里的尺寸
    lump: 1.0 + r() * 0.35,         // 原石外形大小（大块不一定好）
    sat, clarity,
    rare: r() < 0.06 ? 'galaxy' : null,
  };
}

export function rindColor(rough) { return RIND[rough.matrix] || [0.45, 0.42, 0.38]; }
export function rindCss(rough) {
  const c = rindColor(rough);
  return `rgb(${Math.round(c[0] * 200)},${Math.round(c[1] * 190)},${Math.round(c[2] * 180)})`;
}
