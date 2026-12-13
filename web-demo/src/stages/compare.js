// 品相对照：同一品种、同一切工，五个品级并排。教玩家"好在哪、差在哪"：
// 残 = 颜色发灰 + 雾 + 刻面没交上（台面里一片暗窗） + 砂痕；臻 = 色正、净、刻面交得利落、满面是火。
// "遮字排序测试"：点「盲看」，标签全隐藏，玩家应该能凭画面排出顺序。
import * as THREE from 'three';
import { h, sleep, GRADES } from '../core/ui.js';
import { gradientBg, makeContactShadow } from '../env.js';
import { Gem } from '../gem/gem.js';
import { CUTS, normalizeCut } from '../gem/cuts.js';
import { SPECIES, SPECIES_ORDER } from '../gem/species.js';
import { sfx } from '../core/audio.js';
import { JadePiece } from '../jade/jadeMat.js';
import { makeJadeRough, sampleStats } from '../jade/jadeData.js';
import { pickMatrix } from './jadeplan.js';

// 翡翠五档：同样是蛋面，种、色、棉、裂、工一项项拉开
const JADE_LEVELS = [
  { z: 0.08, c: 0.12, n: 0.9, pol: 0.4, crack: true, why: '豆种 · 发干 · 有裂 · 没抛亮' },
  { z: 0.3, c: 0.3, n: 0.6, pol: 0.75, why: '糯种 · 飘花 · 棉多' },
  { z: 0.5, c: 0.5, n: 0.3, pol: 0.95, why: '糯冰 · 飘绿 · 少棉' },
  { z: 0.72, c: 0.8, n: 0.12, pol: 1, why: '冰种 · 阳绿 · 起光' },
  { z: 0.93, c: 1.0, n: 0.0, pol: 1, why: '玻璃种 · 帝王绿 · 起荧' },
];
function buildJade() {
  const M = pickMatrix('cabochon', new THREE.Vector3(0, 0, 1), new THREE.Vector3(0.02, 0.03, 0));
  JADE_LEVELS.forEach((L, i) => {
    // 挑一块"中心颜色正好是这一档"的料（同一个场，换种子）
    const want = [0.05, 0.25, 0.45, 0.7, 0.9][i];
    const probe = [[0, 0.2, 0], [0.4, 0.15, 0.2], [-0.4, 0.15, -0.2], [0, 0.35, 0]].map((p) => new THREE.Vector3(...p).applyMatrix4(M).toArray());
    let r = null, bestD = 9;
    for (let k = 0; k < 40; k++) {
      const c = makeJadeRough(9100 + i * 7 + k * 131, { zhong: L.z, hue: 'green', colorAmt: L.c, cotton: L.n });
      const g = sampleStats(c, probe).green;
      const dd = Math.abs(g - want);
      if (dd < bestD) { bestD = dd; r = c; }
      if (dd < 0.06) break;
    }
    r.crack = L.crack ? { n: [0.62, 0.3, 0.72], d: 0.0, r: 1 } : null;
    const jp = new JadePiece(S.ctx.env, r, { kind: 'cabochon', mm: 9, toRough: M, polish: L.pol });
    jp.group.position.set(POS[i][0], POS[i][1] - 0.12, 0);
    jp.group.scale.setScalar(i === 4 ? 0.58 : 0.46);
    jp.mesh.rotation.x = 0.95;
    S.scene.add(jp.group);
    S.gems.push({ group: jp.group, mesh: jp.mesh, update: (c) => jp.update(c), dispose: () => jp.dispose(), jade: true });
  });
}

let S = null;
// 每个品级的"可见"参数：浓度、净度、雾、抛光、切工误差（亭部偏浅 → 漏光）
const LEVELS = [
  { sat: 0.42, clarity: 0.9, cloud: 0.38, polish: 0.42, pavErr: 0.12, crownErr: 0.05, why: '发灰 · 雾 · 漏光 · 砂痕' },
  { sat: 0.66, clarity: 0.55, cloud: 0.14, polish: 0.72, pavErr: 0.07, crownErr: 0.03, why: '色淡 · 有瑕 · 暗窗' },
  { sat: 0.86, clarity: 0.3, cloud: 0.0, polish: 0.93, pavErr: 0.03, crownErr: 0.01, why: '干净 · 刻面略松' },
  { sat: 1.0, clarity: 0.12, cloud: 0, polish: 1, pavErr: 0.01, crownErr: 0, why: '色正 · 光跟着跑' },
  { sat: 1.08, clarity: 0.0, cloud: 0, polish: 1, pavErr: 0, crownErr: 0, why: '满面是火' },
];
const POS = [[-0.82, 1.22], [0.82, 1.22], [-0.82, -0.3], [0.82, -0.3], [0, -1.82]];

function build(species) {
  for (const g of S.gems) { S.scene.remove(g.group); g.dispose(); }
  S.gems = [];
  if (species === 'jade') { buildJade(); return; }
  const cutId = species === 'emerald' ? 'emerald' : 'round';
  const cut = normalizeCut(CUTS[cutId].make());
  LEVELS.forEach((L, i) => {
    const planes = cut.planes.map((p) => {
      let d = p.d;
      if (p.tier.startsWith('pav')) d += L.pavErr;
      else if (p.tier !== 'girdle') d += L.crownErr * (p.tier === 'table' ? -1 : 1);
      return { ...p, d };
    });
    const sat = species === 'diamond' ? [0.62, 0.4, 0.22, 0.08, 0.0][i] : L.sat;
    const g = new Gem(S.ctx.env, { species, sat, clarity: L.clarity, cloud: L.cloud, seed: 11 + i, planes });
    g.setPolishAll(L.polish);
    g.group.position.set(POS[i][0], POS[i][1], 0);
    g.group.scale.setScalar(i === 4 ? 0.62 : 0.48);
    g.mesh.rotation.x = 0.85;
    S.scene.add(g.group);
    S.gems.push(g);
  });
  S.cut = cutId;
}

function labels() {
  for (const el of S.labelEls) el.remove();
  S.labelEls = [];
  const v = new THREE.Vector3();
  S.camera.updateMatrixWorld();
  (S.species === 'jade' ? JADE_LEVELS : LEVELS).forEach((L, i) => {
    const g = GRADES[i];
    v.set(POS[i][0], POS[i][1] - (i === 4 ? 0.7 : 0.56), 0).project(S.camera);
    const el = h('div', { class: 'cmp-label', style: { left: ((v.x + 1) / 2 * S.ctx.w) + 'px', top: ((1 - v.y) / 2 * S.ctx.h) + 'px', opacity: S.blind ? 0 : 1 } },
      h('span', { class: 's' + (g.low ? ' low' : '') }, g.seal),
      h('div', { style: { fontSize: '11px', color: 'var(--text-2)', letterSpacing: '0.12em', marginTop: '6px', whiteSpace: 'nowrap' } }, L.why));
    S.ctx.ui.append(el);
    S.labelEls.push(el);
  });
}

const stage = {
  bloom: true,
  async enter(ctx) {
    const scene = new THREE.Scene();
    scene.background = gradientBg([[0, '#0b0909'], [1, '#040303']], 4, 512, [{ x: 0.5, y: 0.45, r: 0.6, color: 'rgba(80,64,50,0.25)' }]);
    const camera = new THREE.PerspectiveCamera(30, ctx.w / ctx.h, 0.1, 60);
    camera.position.set(0, 0.6, 12.6);
    camera.lookAt(0, -0.3, 0);
    S = { ctx, scene, camera, gems: [], labelEls: [], blind: false, species: new URLSearchParams(location.search).get('s') || 'ruby' };
    this.scene = scene; this.camera = camera;
    build(S.species);
    // UI
    ctx.ui.append(h('div', { class: 'cab-title' }, h('div', { class: 'k' }, '品 相 对 照'), h('div', { class: 'h', style: { fontSize: '17px' } }, '同一块料 · 五种下场')));
    const tabs = h('div', { class: 'tabs' });
    S.tabEls = {};
    for (const k of [...SPECIES_ORDER, 'jade']) {
      const el = h('span', { class: 't' + (k === S.species ? ' on' : ''), onclick: () => {
        sfx.click(); S.species = k; build(k); labels();
        Object.entries(S.tabEls).forEach(([kk, e]) => e.classList.toggle('on', kk === k));
      } }, k === 'jade' ? '翡翠' : SPECIES[k].name);
      S.tabEls[k] = el; tabs.append(el);
    }
    ctx.ui.append(tabs);
    S.blindBtn = h('button', { class: 'btn', onclick: () => {
      sfx.click(); S.blind = !S.blind;
      S.blindBtn.textContent = S.blind ? '揭晓' : '盲看';
      S.labelEls.forEach((e) => { e.style.opacity = S.blind ? 0 : 1; });
    } }, '盲看');
    ctx.ui.append(h('div', { class: 'bottombar' }, h('button', { class: 'btn', onclick: () => { sfx.click(); ctx.goto('cabinet'); } }, '回柜台'), S.blindBtn));
    labels();
  },
  update(dt, t) {
    S.gems.forEach((g, i) => { if (g.jade) g.group.rotation.y = Math.sin(t * 0.5 + i) * 0.5; else g.mesh.rotation.y = t * 0.3 + i * 0.4; g.update(S.camera); });
  },
  resize(w, h) { if (S) { S.camera.aspect = w / h; S.camera.updateProjectionMatrix(); labels(); } },
  exit() { for (const g of S.gems) g.dispose(); },
};
export default stage;
