// 设计：把切工"放进"晶体。同一块晶体，不同切工保重率完全不同：圆形明亮火彩最好但损耗大，祖母绿形保重高、显色。
// 画面：晶体在转台上慢转，金色线框是选中切工在晶体里能放下的最大成品。
import * as THREE from 'three';
import { h, topbar, toast, tween, ease, sleep } from '../core/ui.js';
import { Gem, rng } from '../gem/gem.js';
import { CUTS, normalizeCut, crystalHabit } from '../gem/cuts.js';
import { buildPolytope, verticesOf, volumeOf, polyEdges, transformPlanes, maxScaleInside } from '../gem/poly.js';
import { SPECIES } from '../gem/species.js';
import { makeRough } from '../gem/rough.js';
import { sfx } from '../core/audio.js';
import { makeBench, Turn } from './bench.js';
import { ROUGH_MM } from './strip.js';

let S = null;

export const CUT_ICONS = {
  round: '<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.1"><circle cx="22" cy="22" r="18"/><path d="M22 12l7 3 3 7-3 7-7 3-7-3-3-7 3-7z"/><path d="M22 4l0 8M40 22h-8M22 40v-8M4 22h8M9 9l6 6M35 9l-6 6M35 35l-6-6M9 35l6-6"/></svg>',
  oval: '<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.1"><ellipse cx="22" cy="22" rx="13" ry="19"/><path d="M22 12l5 4 2 6-2 6-5 4-5-4-2-6 2-6z"/><path d="M22 3v9M22 41v-9M9 22h6M35 22h-6"/></svg>',
  emerald: '<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.1"><path d="M14 4h16l8 8v20l-8 8H14l-8-8V12z"/><path d="M16 9h12l5 5v16l-5 5H16l-5-5V14z"/><path d="M18 14h8l2 2v12l-2 2h-8l-2-2V16z"/></svg>',
  princess: '<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.1"><rect x="5" y="5" width="34" height="34"/><rect x="13" y="13" width="18" height="18"/><path d="M5 5l8 8M39 5l-8 8M39 39l-8-8M5 39l8-8M22 5v8M22 39v-8M5 22h8M39 22h-8"/></svg>',
};

// 24 个轴向朝向 + 若干随机朝向，求每种切工在晶体里能放下的最大缩放
function fitCut(cut, xtal, seed) {
  const vs = verticesOf(buildPolytope(cut.planes));
  const xv = verticesOf(buildPolytope(xtal));
  const c0 = new THREE.Vector3(); xv.forEach((v) => c0.add(v)); c0.multiplyScalar(1 / xv.length);
  const rots = [];
  const axes = [[0, 0, 0], [Math.PI / 2, 0, 0], [-Math.PI / 2, 0, 0], [Math.PI, 0, 0], [0, 0, Math.PI / 2], [0, 0, -Math.PI / 2]];
  for (const a of axes) for (let k = 0; k < 4; k++) rots.push(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(a[0], k * Math.PI / 4, a[2])));
  const r = rng(seed);
  for (let i = 0; i < 40; i++) rots.push(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(r() * 6.28, r() * 6.28, r() * 6.28)));
  let best = { s: 0 };
  const tmp = vs.map((v) => v.clone());
  const tryFit = (R, c) => {
    for (let i = 0; i < vs.length; i++) tmp[i].copy(vs[i]).applyMatrix4(R);
    const s = maxScaleInside(tmp, xtal, c);
    if (s > best.s) best = { s, R: R.clone(), c: c.clone() };
  };
  for (const R of rots) tryFit(R, c0);
  // 微调：在最佳朝向附近抖动中心与角度
  for (let i = 0; i < 60; i++) {
    const k = 1 - i / 60;
    const R = best.R.clone().multiply(new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler((r() - 0.5) * 0.3 * k, (r() - 0.5) * 0.3 * k, (r() - 0.5) * 0.3 * k)));
    const c = best.c.clone().add(new THREE.Vector3(r() - 0.5, r() - 0.5, r() - 0.5).multiplyScalar(0.12 * k));
    tryFit(R, c);
  }
  best.s *= 0.985; // 留一点余量
  return best;
}

function select(id) {
  S.cutId = id;
  for (const [k, el] of Object.entries(S.cards)) el.classList.toggle('on', k === id);
  const f = S.fits[id];
  if (S.ghost) { S.spin.remove(S.ghost); S.ghost.geometry.dispose(); }
  const m = new THREE.Matrix4().makeTranslation(f.c.x, f.c.y, f.c.z).multiply(f.R).multiply(new THREE.Matrix4().makeScale(f.s, f.s, f.s));
  const planes = transformPlanes(f.cut.planes, m);
  S.ghost = new THREE.LineSegments(polyEdges(buildPolytope(planes)), new THREE.LineBasicMaterial({ color: 0xf0cf8e, transparent: true, opacity: 0.9, depthTest: false }));
  S.ghost.renderOrder = 10;
  S.spin.add(S.ghost);
  S.ghostT = 0;
  const sp = SPECIES[S.sess.rough.species];
  S.stat.innerHTML = '';
  S.stat.append(
    h('div', { class: 'st' }, h('div', { class: 'v' }, f.ct.toFixed(2), h('small', {}, 'ct')), h('div', { class: 'l' }, '成品估重')),
    h('div', { class: 'st' }, h('div', { class: 'v' }, Math.round(f.yield * 100), h('small', {}, '%')), h('div', { class: 'l' }, '保重率')),
    h('div', { class: 'st' }, h('div', { class: 'v' }, (f.s * ROUGH_MM * 2).toFixed(1), h('small', {}, 'mm')), h('div', { class: 'l' }, '腰径')),
  );
  S.note.textContent = `${CUTS[id].name} · ${CUTS[id].note}${id === 'emerald' && (sp.name === '祖母绿') ? ' · 祖母绿就该切祖母绿形' : ''}`;
}

const stage = {
  bloom: true,
  async enter(ctx) {
    if (!ctx.session || !ctx.session.xtal) {
      // 直接进入本关（调试）：现做一块晶体
      const rough = makeRough(4242, { force: new URLSearchParams(location.search).get('s') || 'sapphire' });
      const r = rng(rough.seed * 13 + 1);
      let planes = crystalHabit(rough.habit, r).map((p) => ({ ...p, d: p.d * rough.size * 0.8 }));
      planes = transformPlanes(planes, new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(0.4, 0.3, 0.2)));
      const xtalVol = volumeOf(buildPolytope(planes));
      ctx.session = { rough, crackInside: false, xtal: planes.map((p) => ({ n: p.n.toArray(), d: p.d, tier: p.tier })), xtalVol, roughCt: xtalVol * Math.pow(ROUGH_MM, 3) * 1e-3 * SPECIES[rough.species].density / 0.2 };
    }
    const sess = ctx.session;
    const xtal = sess.xtal.map((p) => ({ n: new THREE.Vector3(...p.n), d: p.d, tier: p.tier, polish: 0.7 }));
    const B = makeBench(ctx, { cam: [0, 1.6, 6.2], look: [0, 0.35, 0], floorY: -1.0, shadowR: 1.2, keyI: 55 });
    S = { ctx, sess, B, scene: B.scene, camera: B.camera, xtal };
    this.scene = B.scene; this.camera = B.camera;
    S.spin = new THREE.Group();
    S.spin.position.y = 0.35;
    B.scene.add(S.spin);
    const rough = sess.rough;
    S.gem = new Gem(ctx.env, { species: rough.species, sat: rough.sat, clarity: rough.clarity, seed: rough.seed, planes: xtal });
    const ext = Math.max(...verticesOf(buildPolytope(xtal)).map((v) => v.length()));
    S.gem.setClarity(rough.clarity, rough.seed, ext);
    if (rough.rare === 'galaxy') S.gem.setGalaxy(rough.seed, ext);
    if (sess.crack) S.gem.addCrack(new THREE.Vector3(...sess.crack.n), new THREE.Vector3(...sess.crack.c), sess.crack.r);
    S.gem.mat.uniforms.uLight.value = 0.75; // 压暗一点，让线框更清楚
    S.spin.add(S.gem.group);
    S.turn = new Turn(S.spin, { yaw: 0.3, pitch: 0.3, auto: 0.35 });
    // 转台
    const plate = new THREE.Mesh(new THREE.CylinderGeometry(1.05, 1.15, 0.12, 64), new THREE.MeshStandardMaterial({ color: 0x1b1310, roughness: 0.5, metalness: 0.2 }));
    plate.position.y = -0.94; plate.receiveShadow = true; B.scene.add(plate);
    const brassRing = new THREE.Mesh(new THREE.TorusGeometry(1.1, 0.025, 8, 96), new THREE.MeshStandardMaterial({ color: 0xc9a66b, metalness: 1, roughness: 0.3, envMap: ctx.env.metal }));
    brassRing.rotation.x = Math.PI / 2; brassRing.position.y = -0.88; B.scene.add(brassRing);

    // 各切工的最大可放
    const sp = SPECIES[rough.species];
    S.fits = {};
    for (const id of Object.keys(CUTS)) {
      const cut = normalizeCut(CUTS[id].make());
      const f = fitCut(cut, xtal, rough.seed + id.length * 31);
      const vol = volumeOf(buildPolytope(cut.planes)) * Math.pow(f.s, 3);
      f.cut = cut;
      f.yield = vol / sess.xtalVol;
      f.ct = vol * Math.pow(ROUGH_MM, 3) * 1e-3 * sp.density / 0.2;
      S.fits[id] = f;
    }
    // ---------------- UI ----------------
    topbar(ctx, 2);
    ctx.ui.append(h('div', { class: 'title', style: { top: '50px' } }, h('div', { class: 'k' }, `${sp.name} · 原晶 ${(sess.roughCt || 0).toFixed(2)} ct`)));
    const sheet = h('div', { class: 'sheet', style: { paddingBottom: '0' } });
    S.stat = h('div', { class: 'stat-row' });
    S.note = h('div', { class: 'hint', style: { position: 'static', fontSize: '12.5px', color: 'var(--text-2)', marginBottom: '10px', letterSpacing: '0.12em' } });
    const grid = h('div', { class: 'grid4' });
    S.cards = {};
    const bestId = Object.keys(S.fits).sort((a, b) => S.fits[b].ct - S.fits[a].ct)[0];
    for (const id of Object.keys(CUTS)) {
      const f = S.fits[id];
      const el = h('div', { class: 'card', onclick: () => { sfx.click(); select(id); } },
        h('div', { class: 'ic', html: CUT_ICONS[id] }),
        h('div', { class: 'nm' }, CUTS[id].name),
        h('div', { class: 'pr' }, f.ct.toFixed(2) + ' ct'),
        id === bestId ? h('span', { class: 'tag' }, '最保重') : null,
      );
      S.cards[id] = el; grid.append(el);
    }
    sheet.append(S.stat, S.note, grid);
    ctx.ui.append(sheet);
    sheet.style.bottom = '84px';
    ctx.ui.append(h('div', { class: 'bottombar' },
      h('button', { class: 'btn primary grow', onclick: () => this.go() }, '开始刻面'),
    ));
    select(rough.species === 'emerald' ? 'emerald' : 'round');
  },
  go() {
    sfx.click();
    const f = S.fits[S.cutId];
    S.sess.cutId = S.cutId;
    S.sess.fit = { R: f.R.elements.slice(), c: f.c.toArray(), s: f.s, ct: f.ct, yield: f.yield };
    S.ctx.goto('facet', {});
  },
  down(p) { S.down = p; S.turn.start(); },
  move(p) { if (!S.down) return; S.turn.move(p.x - S.down.x, p.y - S.down.y); S.down = p; },
  up() { S.down = null; S.turn.end(); },
  update(dt, t) {
    S.turn.update(dt);
    S.gem.update(S.camera);
    if (S.ghost) { S.ghostT += dt; S.ghost.material.opacity = Math.min(0.95, S.ghostT * 2) * (0.75 + 0.2 * Math.sin(t * 3)); }
  },
  resize(w, h) { if (S) S.B.resize(w, h); },
  exit() { S.gem.dispose(); },
};
export default stage;
