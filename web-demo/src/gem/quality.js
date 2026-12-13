// 品质判定：颜色 / 净度 / 切工 / 抛光 → 品级。
// 铁律：判定的输入就是渲染的输入（浓度、包体、刻面几何、每面抛光），"看得出来的就是判出来的"。
import { SPECIES, caratOf, METALS } from './species.js';
import { GRADES } from '../core/ui.js';
import { rng } from './gem.js';

export const PHENOMENA = {
  galaxy: { name: '星河', note: '体内悬着一河金星，转动时明灭' },
};

// 颜色：浓度 sat 越接近 1.05 越好（太淡发白、太浓发黑）
export function colorScore(species, sat) {
  if (species === 'diamond') return Math.max(0, 1 - sat * 1.1); // 钻石：sat 表示发黄程度
  return Math.max(0, Math.min(1, 1 - Math.abs(sat - 1.05) * 1.5));
}
export function colorWord(species, sat) {
  if (species === 'diamond') {
    const letters = ['D', 'E', 'F', 'G', 'H', 'I', 'J', 'K', 'L', 'M'];
    return letters[Math.min(9, Math.floor(sat * 10))] + ' 色';
  }
  if (sat < 0.55) return '浅淡';
  if (sat < 0.8) return '中等';
  if (sat < 0.95) return '鲜明';
  if (sat < 1.2) return '浓艳';
  return '深沉';
}
export function clarityWord(c) {
  if (c < 0.04) return 'FL 无瑕';
  if (c < 0.15) return 'VVS 极微瑕';
  if (c < 0.32) return 'VS 微瑕';
  if (c < 0.55) return 'SI 小瑕';
  return 'I 重瑕';
}
export function cutWord(s) { return s >= 0.9 ? '极佳' : s >= 0.75 ? '很好' : s >= 0.55 ? '好' : s >= 0.35 ? '一般' : '差'; }
export function polishWord(s) { return s >= 0.95 ? '极佳' : s >= 0.82 ? '很好' : s >= 0.6 ? '好' : '差'; }

// 单层切磨误差 → 分数。err > 0 = 没磨到交汇点（漏光），err < 0 = 磨过了（丢重量、比例走样）
export function tierScore(err) {
  const e = err >= 0 ? err / 0.03 : -err / 0.02;
  return Math.exp(-e * e);
}

export function judgeGem(rec) {
  const sp = SPECIES[rec.species];
  const color = colorScore(rec.species, rec.sat);
  const clarityEff = Math.min(1, rec.clarity + (rec.crackInside ? 0.38 : 0));
  const clarity = 1 - clarityEff;
  const errs = Object.values(rec.tierErr || {});
  const cut = errs.length ? errs.reduce((a, e) => a + tierScore(e), 0) / errs.length : 0.3;
  const polish = Math.pow(Math.max(0, Math.min(1, rec.polish ?? 0)), 1.6);
  const r = rng((rec.seed || 1) * 31 + 7);
  let q = 0.24 * color + 0.24 * clarity + 0.36 * cut + 0.16 * polish + (r() - 0.35) * 0.05;
  // 致命：重裂直接残品
  if (rec.crackInside && rec.crackSevere) q = Math.min(q, 0.3);
  let g = q >= 0.86 ? 4 : q >= 0.72 ? 3 : q >= 0.55 ? 2 : q >= 0.38 ? 1 : 0;
  const unique = !!(rec.rare && g >= 3);
  const carat = rec.carat || 0;
  const metal = rec.metal ? METALS[rec.metal].price : 0;
  const mult = [0.06, 0.25, 0.7, 1.25, 2.3][g];
  const value = Math.round((sp.price * Math.pow(Math.max(0.05, carat), 1.5) * mult * (unique ? 3.2 : 1) + metal + (rec.kind && rec.kind !== 'loose' ? 120 : 0)) / 10) * 10;
  return {
    q, grade: g, gradeInfo: GRADES[g], unique, value,
    scores: { color, clarity, cut, polish },
    words: {
      color: colorWord(rec.species, rec.sat), clarity: clarityWord(clarityEff), cut: cutWord(cut), polish: polishWord(rec.polish ?? 0),
      carat: carat.toFixed(2) + ' ct',
    },
    text: appraisal(rec, { color, clarity, cut, polish, g, unique, clarityEff }),
  };
}

function appraisal(rec, s) {
  const sp = SPECIES[rec.species];
  if (s.unique) return `${PHENOMENA[rec.rare].note}。这块${sp.name}，世上只此一颗。`;
  const lines = [];
  // 最弱的一项先说
  const weakest = Object.entries({ cut: s.cut, clarity: s.clarity, color: s.color, polish: s.polish }).sort((a, b) => a[1] - b[1])[0];
  if (s.g >= 4) lines.push(rec.species === 'diamond' ? '光一进去就出不来，八心八箭，满面是火。' : `色正火足，每一面都在说话。`);
  else if (s.g === 3) lines.push('刻面交得利落，转一下，光就跟着跑。');
  const errs = Object.values(rec.tierErr || {});
  const under = errs.filter((e) => e > 0.04).length, over = errs.filter((e) => e < -0.03).length;
  if (weakest[0] === 'cut' && weakest[1] < 0.7) {
    if (under >= over) lines.push('刻面没交上点，光从底下漏走了，台面里一片暗窗。');
    else lines.push('磨过了头，比例走了样，克拉也丢了。');
  } else if (weakest[0] === 'clarity' && weakest[1] < 0.7) {
    lines.push(rec.crackInside ? '开石时那一锤，在腹中留下了一道白絮。' : '腹中有包体，迎光可见。');
  } else if (weakest[0] === 'color' && weakest[1] < 0.7) {
    lines.push(rec.species === 'diamond' ? '带了些黄气，不够白。' : rec.sat < 1 ? '颜色偏淡，像是洗过一遍。' : '色太浓，暗处发黑。');
  } else if (weakest[0] === 'polish' && weakest[1] < 0.7) {
    lines.push('面上还留着砂痕，光是糊的。');
  }
  if (!lines.length) lines.push('中规中矩，是一颗能卖的好石头。');
  return lines.join('');
}

export function caratOfGem(volUnits, scale, species) {
  return caratOf(volUnits * scale * scale * scale, SPECIES[species].density);
}

export function pieceName(rec) {
  const sp = SPECIES[rec.species];
  const kind = rec.kind === 'ring' ? '戒' : rec.kind === 'pendant' ? '坠' : '裸石';
  const metal = rec.metal ? { silver: '银', gold: '金', rose: '玫瑰金', platinum: '铂' }[rec.metal] : '';
  return rec.kind === 'loose' || !rec.kind ? sp.name + '裸石' : `${sp.name}${metal}${kind}`;
}
