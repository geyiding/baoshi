// 翡翠取料：在切面上摆手镯 / 平安扣 / 蛋面。金线圈到哪儿，成品里就是哪儿的料。
// "取料"是翡翠的设计环节：手镯最值钱但最吃料、最怕裂；蛋面只取最好的一小块；平安扣介于两者之间。
import * as THREE from 'three';
import { h, topbar, toast, sleep, fmtMoney, JADE_STEPS } from '../core/ui.js';
import { makeJadeRough, sampleStats, colorWord, PRODUCTS, judgeJade } from '../jade/jadeData.js';
import { boulderMaterial } from '../jade/jadeMat.js';
import { surfaceNets } from '../rock/field.js';
import { sfx } from '../core/audio.js';
import { makeBench } from './bench.js';
import { buildBoulderField } from '../jade/boulder.js';
import { JADE_UNIT_MM, pickMatrix, evalPick, faceBasis, outline, bestPlacements } from '../jade/pick.js';
export { pickMatrix, evalPick };

let S = null;
export const PRODUCT_ICONS = {
  bangle: '<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.2"><ellipse cx="22" cy="22" rx="17" ry="15"/><ellipse cx="22" cy="22" rx="12" ry="10.5"/><path d="M8 18c4-6 24-6 28 0" opacity=".5"/></svg>',
  buckle: '<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.2"><circle cx="22" cy="22" r="16"/><circle cx="22" cy="22" r="5.5"/><path d="M22 6v-3M20 3h4" /><path d="M11 13c3-3 7-4 11-4" opacity=".5"/></svg>',
  cabochon: '<svg viewBox="0 0 44 44" fill="none" stroke="currentColor" stroke-width="1.2"><ellipse cx="22" cy="22" rx="15" ry="11.5"/><ellipse cx="18" cy="18" rx="5" ry="3" opacity=".55"/></svg>',
};

function drawGhost() {
  if (S.ghost) { S.inner.remove(S.ghost); S.ghost.traverse((o) => o.geometry && o.geometry.dispose()); }
  const kind = S.kind;
  const M = pickMatrix(kind, S.cut.n, S.f);
  const e = evalPick(S.rough, S.fieldB, kind, M);
  S.cur = { M, e };
  const ok = e.fit > 0.985;
  const col = ok ? (e.cracked ? 0xff8a5a : 0xf0cf8e) : 0xff4a3a;
  const g = new THREE.Group();
  const s = PRODUCTS[kind].mm / JADE_UNIT_MM;
  const { u, v } = faceBasis(S.cut.n);
  const base = S.f.clone().addScaledVector(S.cut.n, -0.006);
  for (const loop of outline(kind)) for (const w of [0, 0.004, -0.004]) {
    const pts = loop.map(([x, z]) => base.clone().addScaledVector(u, x * s + w).addScaledVector(v, z * s + w));
    const geo = new THREE.BufferGeometry().setFromPoints(pts);
    g.add(new THREE.Line(geo, new THREE.LineBasicMaterial({ color: col, transparent: true, opacity: 0.95, depthTest: false })));
  }
  g.renderOrder = 10;
  g.traverse((o) => { o.renderOrder = 10; });
  S.ghost = g;
  S.inner.add(g);
  // 数据
  S.stat.innerHTML = '';
  S.stat.append(
    h('div', { class: 'st' }, h('div', { class: 'v', style: { fontSize: '17px' } }, e.words.color), h('div', { class: 'l' }, '色')),
    h('div', { class: 'st' }, h('div', { class: 'v', style: { fontSize: '17px' } }, e.cracked ? '有裂' : e.words.clean), h('div', { class: 'l' }, '净')),
    h('div', { class: 'st' }, h('div', { class: 'v', style: { fontSize: '17px', color: ok ? '' : '#ff7a6a' } }, ok ? '放得下' : '出界了'), h('div', { class: 'l' }, '料')),
    h('div', { class: 'st' }, h('div', { class: 'v', style: { fontSize: '17px', color: 'var(--brass-2)' } }, ok ? fmtMoney(e.value) : '—'), h('div', { class: 'l' }, '估价')),
  );
  S.goBtn.disabled = !ok;
  S.goBtn.style.opacity = ok ? 1 : 0.4;
}

function select(kind) {
  S.kind = kind;
  for (const [k, el] of Object.entries(S.cards)) el.classList.toggle('on', k === kind);
  S.f = S.best[kind].f.clone();
  drawGhost();
  S.note.textContent = `${PRODUCTS[kind].name} · ${PRODUCTS[kind].note}`;
}

export function debugJadeCut(seed) {
  const q = new URLSearchParams(location.search);
  const force = {};
  if (q.get('jz')) force.zhong = +q.get('jz');
  if (q.get('jc')) force.colorAmt = +q.get('jc');
  if (q.get('jh')) force.hue = q.get('jh');
  if (q.get('jn')) force.cotton = +q.get('jn');
  const rough = makeJadeRough(seed, force);
  if (q.get('nocrack')) rough.crack = null;
  const field = buildBoulderField(rough);
  const cut = { n: new THREE.Vector3(0.15, 0.05, 1).normalize(), d: 0.05 };
  const fieldB = field.clone(); fieldB.clipPlane(cut.n, cut.d, false); fieldB.depth = field.depth; fieldB.R0 = field.R0;
  return { jade: rough, cut: { n: cut.n.toArray(), d: cut.d }, fieldB, field };
}

const stage = {
  bloom: true,
  async enter(ctx) {
    const q = new URLSearchParams(location.search);
    let sess = ctx.session;
    if (!sess || !sess.jade || !sess.fieldB) {
      sess = ctx.session = debugJadeCut(+(q.get('seed') || 21));
    }
    const rough = sess.jade;
    const B = makeBench(ctx, { cam: [0, 1.1, 7.4], look: [0, 0.02, 0], floorY: -1.25, shadowR: 1.6, keyI: 60 });
    this.scene = B.scene; this.camera = B.camera;
    const cut = { n: new THREE.Vector3(...sess.cut.n), d: sess.cut.d };
    S = { ctx, sess, rough, B, cut, scene: B.scene, camera: B.camera, fieldB: sess.fieldB, field: sess.fieldB };
    S.mat = boulderMaterial(rough);
    S.spin = new THREE.Group(); S.spin.position.y = 0.05; S.spin.rotation.x = 0.12;
    S.inner = new THREE.Group(); S.spin.add(S.inner);
    B.scene.add(S.spin);
    const geo = surfaceNets(S.fieldB, () => [1, 1, 1], { ao: 0.55, aoR: 0.25, aux: (m, x, y, z) => Math.max(0, Math.min(1, (S.fieldB.depth(x, y, z) - 0.025) / 0.05)) });
    S.mesh = new THREE.Mesh(geo, S.mat); S.mesh.castShadow = true; S.mesh.receiveShadow = true;
    S.inner.add(S.mesh);
    // 切面正对镜头（微侧）
    S.spin.updateMatrixWorld();
    const camDir = B.camera.position.clone().sub(S.spin.position).normalize().applyQuaternion(S.spin.quaternion.clone().invert());
    S.inner.quaternion.setFromUnitVectors(cut.n.clone().negate(), camDir.add(new THREE.Vector3(0.1, 0.06, 0)).normalize());
    S.spin.updateMatrixWorld(true);

    // 每种成品的最佳位置
    S.best = sess.best || bestPlacements(rough, S.fieldB, cut);

    // ---------------- UI ----------------
    topbar(ctx, 2, JADE_STEPS);
    ctx.ui.append(h('div', { class: 'title', style: { top: '50px' } }, h('div', { class: 'k' }, '取 料'), h('div', { class: 'sub', style: { marginTop: '6px' } }, '拖动金线 · 把颜色圈进去，避开裂和棉')));
    const sheet = h('div', { class: 'sheet', style: { paddingBottom: '0', bottom: '84px' } });
    S.stat = h('div', { class: 'stat-row' });
    S.note = h('div', { class: 'hint', style: { position: 'static', fontSize: '12.5px', color: 'var(--text-2)', marginBottom: '10px', letterSpacing: '0.12em' } });
    const grid = h('div', { class: 'grid3' });
    S.cards = {};
    let top = null;
    for (const k of Object.keys(PRODUCTS)) {
      const b = S.best[k];
      const ok = b.e.fit > 0.985;
      if (ok && (!top || b.e.value > S.best[top].e.value)) top = k;
      const el = h('div', { class: 'card', onclick: () => { sfx.click(); select(k); } },
        h('div', { class: 'ic', html: PRODUCT_ICONS[k] }),
        h('div', { class: 'nm' }, PRODUCTS[k].name),
        h('div', { class: 'pr', style: ok ? {} : { color: '#9b8f84' } }, ok ? '≈ ' + fmtMoney(b.e.value) : '料不够'),
      );
      S.cards[k] = el; grid.append(el);
    }
    sheet.append(S.stat, S.note, grid);
    ctx.ui.append(sheet);
    S.goBtn = h('button', { class: 'btn primary grow', onclick: () => this.go() }, '开始成型');
    ctx.ui.append(h('div', { class: 'bottombar' }, S.goBtn));
    select(top || 'cabochon');
    if (top) S.cards[top].append(h('span', { class: 'tag' }, '最值'));
    if (q.get('auto') === 'go') { await sleep(600); this.go(); }
  },
  go() {
    if (!S.cur || S.cur.e.fit <= 0.985) { toast(S.ctx.ui, '金线出界了', true); return; }
    sfx.click();
    S.sess.pick = { kind: S.kind, M: S.cur.M.elements.slice(), e: S.cur.e };
    S.ctx.goto('jadeshape', {});
  },
  down(p) { S.down = p; this.move(p, true); },
  move(p, first) {
    if (!S.down) return;
    // 屏幕 → 切面平面
    const ray = new THREE.Raycaster();
    ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
    const qW = S.inner.getWorldQuaternion(new THREE.Quaternion());
    const nW = S.cut.n.clone().applyQuaternion(qW);
    const pW = S.inner.localToWorld(S.cut.n.clone().multiplyScalar(S.cut.d));
    const pl = new THREE.Plane().setFromNormalAndCoplanarPoint(nW, pW);
    const hit = new THREE.Vector3();
    if (!ray.ray.intersectPlane(pl, hit)) return;
    const fl = S.inner.worldToLocal(hit);
    if (first) { S.grab = fl.clone().sub(S.f); return; }
    S.f.copy(fl.sub(S.grab));
    const now = performance.now();
    if (!S.lastG || now - S.lastG > 50) { S.lastG = now; drawGhost(); }
  },
  up() { if (S.down) drawGhost(); S.down = null; },
  update(dt, t) {
    if (S.ghost) S.ghost.traverse((o) => { if (o.material) o.material.opacity = 0.75 + 0.2 * Math.sin(t * 3); });
  },
  resize(w, h) { if (S) S.B.resize(w, h); },
  exit() { S.scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); }); },
};
export default stage;
