// 镶嵌：选款式（戒指 / 吊坠）、金属、爪数 → 宝石落进托里 → 点一下压一根爪 → 戒圈内刻上店号。
// 美术目标：金属的高光与宝石的火彩同框；压爪时那一下"咔"。
import * as THREE from 'three';
import { h, topbar, toast, tween, ease, sleep } from '../core/ui.js';
import { Gem } from '../gem/gem.js';
import { buildPolytope, verticesOf, transformPlanes } from '../gem/poly.js';
import { METALS } from '../gem/species.js';
import { buildJewelry } from '../metal/jewelry.js';
import { sfx, buzz } from '../core/audio.js';
import { makeBench, Turn } from './bench.js';
import { debugSession, autoFacet } from './facet.js';

let S = null;
const MM = 0.1; // 场景 1 单位 = 10 mm

// 把切工坐标平移到"腰棱在 y=0"
export function girdleFrame(planes) {
  const poly = buildPolytope(planes);
  let ys = [];
  for (const f of poly.faces) if (planes[f.pid].tier === 'girdle') for (const v of f.verts) ys.push(v.y);
  if (!ys.length) { const vs = verticesOf(poly); ys = vs.map((v) => v.y); }
  const gy = ys.reduce((a, b) => a + b, 0) / ys.length;
  return transformPlanes(planes, new THREE.Matrix4().makeTranslation(0, -gy, 0));
}

const KIND = { ring: '戒指', pendant: '吊坠' };
const METAL_CSS = { silver: '#dcdad4', gold: '#e8c26c', rose: '#e8a993', platinum: '#c9cbcc' };

function build() {
  if (S.jw) { S.piece.remove(S.jw.group); S.jw.dispose(); }
  const o = S.opt;
  S.jw = buildJewelry(S.ctx.env, { kind: o.kind, metal: o.metal, planes: S.planes, gemScaleMM: S.mm, prongs: o.prongs, engrave: S.ctx.store.state.shopName ? S.ctx.store.state.shopName + '珠宝' : '' });
  S.jw.group.traverse((m) => { if (m.isMesh) m.castShadow = true; });
  S.piece.add(S.jw.group);
  S.gem.group.scale.setScalar(S.mm);
  S.jw.gemGroup.add(S.gem.group);
  S.jw.setProngs(S.phase === 'set' ? 0 : 0);
  const ring = o.kind === 'ring';
  S.piece.position.y = ring ? 0.25 : -0.1;
  S.B.floor.position.y = ring ? 0.25 - (8.6 + 1.7) * MM : -1.6;
  S.B.floor.visible = ring; S.B.shadow.visible = ring;
  S.B.shadow.position.y = S.B.floor.position.y + 0.004;
  S.camTo = ring ? { p: [0, 1.7, 11.2], l: [0, -0.45, 0] } : { p: [0, 0.5, 5.2], l: [0, -0.35, 0] };
  S.closed = 0;
}

function optionsUI() {
  const sheet = h('div', { class: 'sheet', style: { bottom: '78px', paddingBottom: '6px' } });
  const row = (title, items, key) => {
    const grid = h('div', { class: items.length === 4 ? 'grid4' : 'grid2', style: { marginBottom: '10px' } });
    const els = {};
    for (const [val, label, sub, sw] of items) {
      const el = h('div', { class: 'card' + (S.opt[key] === val ? ' on' : ''), style: { padding: '7px 4px' }, onclick: () => {
        sfx.click(); S.opt[key] = val;
        Object.entries(els).forEach(([k, e]) => e.classList.toggle('on', k === String(val)));
        build(); updatePrice();
      } },
      sw ? h('div', { class: 'sw', style: { width: '22px', height: '22px', margin: '0 auto 4px', background: sw } }) : null,
      h('div', { class: 'nm', style: { fontSize: '13px' } }, label), sub ? h('div', { class: 'ds' }, sub) : null);
      els[String(val)] = el; grid.append(el);
    }
    return [h('div', { class: 'sec-h' }, h('span', { class: 't' }, title)), grid];
  };
  sheet.append(
    ...row('款式', [['ring', '戒指', '日常佩戴'], ['pendant', '吊坠', '更显石头']], 'kind'),
    ...row('金属', Object.entries(METALS).map(([k, m]) => [k, m.name.replace('18K ', ''), m.price + ' 金', METAL_CSS[k]]), 'metal'),
    ...row('镶爪', [[4, '四爪', '露石多'], [6, '六爪', '更牢']], 'prongs'),
  );
  return sheet;
}

function updatePrice() {
  const m = METALS[S.opt.metal];
  S.cost.textContent = `金料 ${m.price} 金`;
}

async function startSetting() {
  const m = METALS[S.opt.metal];
  const st = S.ctx.store.state;
  if (st.money < m.price) { toast(S.ctx.ui, '金不够，换个便宜的金属', true); return; }
  st.money -= m.price; S.ctx.store.save(); S.money.setMoney(st.money);
  sfx.coin();
  S.phase = 'drop';
  S.sheet.remove();
  S.bottom.innerHTML = '';
  S.turn.auto = 0;
  // 宝石从上方落进托
  const g = S.gem.group;
  const y0 = 2.5 / MM;
  g.position.y = y0;
  await tween(0.7, (k) => { g.position.y = y0 * (1 - k); }, ease.in);
  sfx.drop(); buzz(20);
  S.phase = 'prong';
  hint('点一下 · 压一根爪');
  S.bottom.append(h('div', { class: 'hint', style: { position: 'static' } }, `${S.closed} / ${S.jw.prongs.length}`));
}

async function pressProng() {
  if (S.phase !== 'prong' || S.pressing) return;
  const p = S.jw.prongs[S.closed];
  if (!p) return;
  S.pressing = true;
  sfx.prong(); buzz(18);
  await tween(0.22, (k) => p.setT(k), ease.outBack);
  p.setT(1);
  S.closed++;
  S.bottom.firstChild.textContent = `${S.closed} / ${S.jw.prongs.length}`;
  S.pressing = false;
  if (S.closed >= S.jw.prongs.length) done();
}

async function done() {
  S.phase = 'done';
  sfx.sparkle();
  const st = S.ctx.store.state;
  S.sess.piece = { kind: S.opt.kind, metal: S.opt.metal, prongs: S.opt.prongs };
  S.turn.auto = 0.5;
  if (S.opt.kind === 'ring' && st.shopName) hint(`镶好了 · 戒圈内刻「${st.shopName}珠宝」`, 'good');
  else hint('镶好了', 'good');
  await sleep(600);
  S.bottom.innerHTML = '';
  S.bottom.append(h('button', { class: 'btn primary grow pulse', onclick: () => { sfx.click(); S.ctx.goto('reveal', {}); } }, '送去鉴定'));
}

function hint(t, cls = '') { S.hint.className = 'hint ' + cls; S.hint.innerHTML = t; }

const stage = {
  bloom: true,
  async enter(ctx) {
    const q = new URLSearchParams(location.search);
    if (!ctx.session || !ctx.session.facet) {
      ctx.session = debugSession(q.get('s') || 'sapphire', q.get('c') || 'round');
      ctx.session.facet = autoFacet(ctx.session);
      ctx.session.polish = 0.97;
    }
    const sess = ctx.session;
    const B = makeBench(ctx, { fov: 32, cam: [0, 1.7, 11.2], look: [0, -0.45, 0], floorY: -0.8, shadowR: 1.2, keyI: 65, floor: 'leather' });
    S = { ctx, sess, B, scene: B.scene, camera: B.camera, phase: 'choose', opt: { kind: q.get('k') || 'ring', metal: q.get('m') || 'gold', prongs: 4 } };
    this.scene = B.scene; this.camera = B.camera;
    S.planes = girdleFrame(sess.facet.planes.map((p) => ({ n: new THREE.Vector3(...p.n), d: p.d, tier: p.tier })));
    S.mm = sess.facet.mmPerUnit;
    const rough = sess.rough;
    S.gem = new Gem(ctx.env, { species: rough.species, sat: rough.sat, clarity: rough.clarity, seed: rough.seed, planes: S.planes });
    S.gem.setClarity(rough.clarity, rough.seed, 1);
    if (rough.rare === 'galaxy') S.gem.setGalaxy(rough.seed, 1);
    if (sess.crackLocal) S.gem.addCrack(new THREE.Vector3(...sess.crackLocal.n), new THREE.Vector3(...sess.crackLocal.c), sess.crackLocal.r);
    if (sess.polishArr && sess.polishArr.length === S.planes.length) { S.gem.polish = sess.polishArr.slice(); S.gem.uploadPlanes(); }
    else S.gem.setPolishAll(sess.polish ?? 1);
    S.piece = new THREE.Group();
    S.piece.scale.setScalar(MM);
    B.scene.add(S.piece);
    S.turn = new Turn(S.piece, { yaw: -0.55, pitch: 0.12, auto: 0.25, minP: -0.6, maxP: 0.9 });
    build();

    S.money = topbar(ctx, 5);
    ctx.ui.append(h('div', { class: 'title', style: { top: '52px' } }, h('div', { class: 'k' }, '起版 · 镶嵌')));
    S.hint = h('div', { class: 'hint', style: { top: '84px' } });
    ctx.ui.append(S.hint);
    S.sheet = optionsUI();
    ctx.ui.append(S.sheet);
    S.cost = h('span', { style: { fontSize: '12px', color: 'var(--text-2)', letterSpacing: '0.1em', whiteSpace: 'nowrap' } });
    S.bottom = h('div', { class: 'bottombar' }, S.cost, h('button', { class: 'btn primary grow', onclick: () => { sfx.click(); startSetting(); } }, '镶上去'));
    ctx.ui.append(S.bottom);
    updatePrice();
    hint('拖动转着看');
    if (q.get('auto')) (async () => { await sleep(300); await startSetting(); for (let i = 0; i < 6; i++) { await pressProng(); await sleep(60); } })();
  },
  down(p) { S.down = p; S.last = p; S.moved = 0; S.turn.start(); },
  move(p) {
    if (!S.down) return;
    const dx = p.x - S.last.x, dy = p.y - S.last.y;
    S.moved += Math.hypot(dx, dy); S.last = p;
    S.turn.move(dx, dy);
  },
  up() {
    S.turn.end();
    if (S.down && S.moved < 10) pressProng();
    S.down = null;
  },
  update(dt) {
    S.turn.update(dt);
    if (S.camTo) {
      const k = 1 - Math.exp(-dt * 4);
      S.camera.position.lerp(new THREE.Vector3(...S.camTo.p), k);
      S.camLook = (S.camLook || new THREE.Vector3(...S.camTo.l)).lerp(new THREE.Vector3(...S.camTo.l), k);
      S.camera.lookAt(S.camLook);
    }
    S.gem.update(S.camera);
  },
  resize(w, h) { if (S) S.B.resize(w, h); },
  exit() { S.gem.dispose(); if (S.jw) S.jw.dispose(); },
};
export default stage;
