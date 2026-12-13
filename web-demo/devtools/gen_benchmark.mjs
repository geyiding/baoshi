// 生成 Lua 对拍基准：judge / poly / cuts / jadeData / jadeNoise 的纯逻辑输出
// 用法: node devtools/gen_benchmark.mjs > /tmp/gem_bench.json
import { judgeGem, colorScore, colorWord, clarityWord, cutWord, polishWord, tierScore, pieceName, caratOfGem } from '../src/gem/quality.js';
import { SPECIES, SPECIES_ORDER, DISP_BOOST, MM_PER_UNIT, caratOf, METALS } from '../src/gem/species.js';
import { roundBrilliant, ovalBrilliant, emeraldCut, princessCut, CUTS, crystalHabit, HABIT_OF, normalizeCut } from '../src/gem/cuts.js';
import * as THREE from 'three';
import { buildPolytope, volumeOf, verticesOf, maxScaleInside, insideDepth } from '../src/gem/poly.js';
import { rng } from '../src/gem/gem.js';

// quality.js 依赖 ui.js（浏览器 DOM），这里只取 GRADES
globalThis.__GRADES = null;

const out = { species: {}, cuts: {}, poly: {}, judge: [], jade: [] };

// ---- species ----
for (const k of SPECIES_ORDER) {
  const s = SPECIES[k];
  out.species[k] = { name: s.name, ior: s.ior, disp: s.disp, density: s.density, tough: s.tough, price: s.price, tint: s.tint };
}
out.mmPerUnit = MM_PER_UNIT;

// ---- cuts: 面数 + 各层平面数 + 体积 ----
for (const id of Object.keys(CUTS)) {
  const cut = CUTS[id].make();
  const poly = buildPolytope(cut.planes);
  const tierCount = {};
  for (const p of cut.planes) tierCount[p.tier] = (tierCount[p.tier] || 0) + 1;
  out.cuts[id] = { name: cut.name, planeCount: cut.planes.length, faceCount: poly.faces.length, volume: volumeOf(poly), tierCount, tiers: cut.tiers };
}

// ---- poly: 归一化后的尺寸 & 最大缩放 ----
for (const id of Object.keys(CUTS)) {
  const cut = normalizeCut(CUTS[id].make());
  const poly = buildPolytope(cut.planes);
  const vs = verticesOf(poly);
  out.poly[id] = {
    size: [cut.size.x, cut.size.y, cut.size.z],
    volume: volumeOf(poly),
  };
}

// ---- crystal habits ----
out.habits = {};
for (const h of ['octahedron', 'hexprism', 'barrel', 'dodeca', 'quartz']) {
  const r = rng(12345);
  const planes = crystalHabit(h, r);
  const poly = buildPolytope(planes);
  out.habits[h] = { planeCount: planes.length, faceCount: poly.faces.length, volume: volumeOf(poly) };
}

// ---- judge: 1000 组 ----
const r = rng(20241214);
const kinds = ['ring', 'pendant', 'loose'];
const metals = ['silver', 'gold', 'rose', 'platinum', null];
for (let i = 0; i < 1000; i++) {
  const rec = {
    species: SPECIES_ORDER[Math.floor(r() * SPECIES_ORDER.length)],
    sat: r() * 1.6,
    clarity: r() * 0.8,
    crackInside: r() < 0.15,
    crackSevere: r() < 0.08,
    tierErr: { a: (r() - 0.5) * 0.12, b: (r() - 0.5) * 0.12, c: (r() - 0.5) * 0.12 },
    polish: r(),
    seed: Math.floor(r() * 1e6),
    carat: 0.3 + r() * 5,
    metal: metals[Math.floor(r() * metals.length)],
    kind: kinds[Math.floor(r() * kinds.length)],
    rare: r() < 0.1 ? 'galaxy' : null,
  };
  const j = judgeGem(rec);
  out.judge.push({
    input: rec,
    q: j.q, grade: j.grade, unique: j.unique, value: j.value,
    scores: j.scores, words: j.words,
  });
}

// ---- jade ----
const { makeJadeRough, judgeJade, sampleStats, zhongWord, colorWord: jColorWord, sigmaMM, PRODUCTS } = await import('../src/jade/jadeData.js');
const { jadeAt } = await import('../src/jade/jadeNoise.js');
for (let i = 0; i < 300; i++) {
  const rough = makeJadeRough(i + 1);
  out.jade.push({
    seed: i + 1,
    zhong: rough.zhong, hue: rough.hue, colorAmt: rough.colorAmt,
    J: rough.J, rind: rough.rind, lump: rough.lump,
    songhua: rough.songhua, mang: rough.mang, ask: rough.ask,
    hasCrack: !!rough.crack,
    crack: rough.crack ? [rough.crack.n[0], rough.crack.n[1], rough.crack.n[2], rough.crack.d, rough.crack.r] : null,
    samples: [0.1, 0.4, 0.7].map((t) => jadeAt(t, t * 0.5 + 0.1, t * 0.3 + 0.2, rough.J)),
  });
}
// 翡翠判定 300 组
out.jadeJudge = [];
for (let i = 0; i < 300; i++) {
  const rec = {
    zhong: r(), hue: ['green', 'lavender', 'yellow', 'black', 'none'][Math.floor(r() * 5)],
    green: r(), cotton: r() * 0.6, cracked: r() < 0.2,
    polish: r(), shape: 0.7 + r() * 0.3, product: ['bangle', 'buckle', 'cabochon'][Math.floor(r() * 3)],
    metal: r() < 0.5,
  };
  const j = judgeJade(rec);
  out.jadeJudge.push({ input: rec, q: j.q, grade: j.grade, unique: j.unique, value: j.value, words: j.words });
}

console.log(JSON.stringify(out));
