// 抛光：刚磨出来的刻面是磨砂的（雾、发白、看不出颜色）。手指在宝石上擦过，擦到的刻面一点点变成镜面，
// 颜色和火彩从雾里"浮"出来 —— 像擦掉玻璃上的哈气。拖空白处转宝石。
import * as THREE from 'three';
import { h, topbar, toast, sleep, clamp } from '../core/ui.js';
import { Gem } from '../gem/gem.js';
import { buildPolytope } from '../gem/poly.js';
import { Puffs } from '../core/fx.js';
import { sfx, rub, buzz } from '../core/audio.js';
import { makeBench, Turn } from './bench.js';
import { debugSession, autoFacet } from './facet.js';

let S = null;
const GS = 0.82;

function progress() {
  let s = 0, n = 0;
  for (const i of S.live) { s += Math.min(1, S.gem.polish[i]); n++; }
  return n ? s / n : 0;
}

function updateMeter() {
  const p = progress();
  S.fill.style.width = (p * 100) + '%';
  S.lab.textContent = Math.round(p * 100) + '%';
  S.doneBtn.disabled = p < 0.55;
  if (p >= 0.985 && !S.done) { S.done = true; finish(); }
  return p;
}

async function finish() {
  rub(0);
  S.done = true;
  S.sess.polish = progress();
  S.sess.polishArr = S.gem.polish.slice();
  sfx.sparkle(); buzz(30);
  hint('镜面了', 'good');
  S.turn.auto = 0.6;
  await sleep(900);
  S.ctx.goto('setting', {});
}

function hint(t, cls = '') { S.hint.className = 'hint ' + cls; S.hint.innerHTML = t; }

const ray = new THREE.Raycaster();
const _inv = new THREE.Matrix4();
function rubAt(p, dt) {
  ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
  const hit = ray.intersectObject(S.gem.mesh, false)[0];
  if (!hit) return false;
  _inv.copy(S.gem.mesh.matrixWorld).invert();
  const lp = hit.point.clone().applyMatrix4(_inv);
  const fid = Math.round(S.gem.mesh.geometry.getAttribute('fid').getX(hit.face.a));
  const hn = S.gem.planes[fid].n;
  const R = 0.32;
  let changed = 0;
  for (const i of S.live) {
    const pl = S.gem.planes[i];
    if (pl.n.dot(hn) < 0.35) continue;
    const dist = Math.abs(pl.n.dot(lp) - pl.d);
    if (dist > R && i !== fid) continue;
    const w = i === fid ? 1 : 1 - dist / R;
    const before = S.gem.polish[i];
    if (before >= 1) continue;
    S.gem.polish[i] = Math.min(1, before + dt * 2.6 * w * (0.5 + S.speed));
    if (before < 1 && S.gem.polish[i] >= 1) { sfx.tink(); S.glint.emit(hit.point, 4, { speed: 0.4, up: 0.1, life: 0.5 }); }
    changed++;
  }
  if (changed) S.gem.uploadPlanes();
  S.powder.emit(hit.point, 1, { speed: 0.3, up: 0.05, life: 0.9 });
  return true;
}

const stage = {
  bloom: true,
  async enter(ctx) {
    const q = new URLSearchParams(location.search);
    if (!ctx.session || !ctx.session.facet) {
      // 调试直达：自动磨好
      ctx.session = debugSession(q.get('s') || 'ruby', q.get('c') || 'round');
      ctx.session.facet = null;
    }
    const sess = ctx.session;
    if (!sess.facet) sess.facet = autoFacet(sess);
    const B = makeBench(ctx, { fov: 34, cam: [0, 1.6, 7.6], look: [0, 0.25, 0], floorY: -1.25, shadowR: 1.1, keyI: 60 });
    S = { ctx, sess, B, scene: B.scene, camera: B.camera, speed: 0, done: false };
    this.scene = B.scene; this.camera = B.camera;
    const planes = sess.facet.planes.map((p) => ({ n: new THREE.Vector3(...p.n), d: p.d, tier: p.tier }));
    const rough = sess.rough;
    S.spin = new THREE.Group();
    S.spin.position.y = 0.3;
    S.spin.scale.setScalar(GS);
    B.scene.add(S.spin);
    S.gem = new Gem(ctx.env, { species: rough.species, sat: rough.sat, clarity: rough.clarity, seed: rough.seed, planes });
    S.gem.setClarity(rough.clarity, rough.seed, 1);
    if (rough.rare === 'galaxy') S.gem.setGalaxy(rough.seed, 1);
    if (sess.crackLocal) S.gem.addCrack(new THREE.Vector3(...sess.crackLocal.n), new THREE.Vector3(...sess.crackLocal.c), sess.crackLocal.r);
    S.gem.polish = planes.map((p) => (p.tier === 'xtal' || p.tier === 'chip' ? 0.5 : 0.22));
    S.gem.uploadPlanes();
    S.spin.add(S.gem.group);
    const poly = buildPolytope(planes);
    S.live = [...new Set(poly.faces.map((f) => f.pid))];
    S.turn = new Turn(S.spin, { yaw: 0.4, pitch: 0.55, auto: 0.12, minP: -1.5, maxP: 1.5 });
    S.powder = new Puffs(B.scene, { max: 160, size: 0.12, color: 0xf2ece2, opacity: 0.5, drag: 2.5, gravity: 0.6 });
    S.glint = new Puffs(B.scene, { max: 60, size: 0.3, color: 0xfff6e8, additive: true, opacity: 1, drag: 2 });

    topbar(ctx, 4);
    ctx.ui.append(h('div', { class: 'title', style: { top: '52px' } }, h('div', { class: 'k' }, '氧化铈 · 羊毛轮')));
    S.fill = h('div', { class: 'fill' });
    S.lab = h('span', {}, '0%');
    ctx.ui.append(h('div', { class: 'meter', style: { top: '82px' } }, h('div', { class: 'lab' }, h('span', {}, '镜面'), S.lab), h('div', { class: 'bar' }, S.fill)));
    S.hint = h('div', { class: 'hint', style: { bottom: '100px' } });
    ctx.ui.append(S.hint);
    S.doneBtn = h('button', { class: 'btn primary grow', disabled: true, onclick: () => { sfx.click(); finish(); } }, '就这样');
    ctx.ui.append(h('div', { class: 'bottombar' }, S.doneBtn));
    hint('在宝石上来回擦 · 拖空白处翻转<small>每一面都要擦到，背面也是</small>');
    updateMeter();
    if (q.get('auto')) { await sleep(400); S.gem.polish = S.gem.polish.map((v, i) => (i % 3 ? 1 : v)); S.gem.uploadPlanes(); updateMeter(); }
  },
  down(p) {
    S.down = p; S.last = p;
    ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
    S.mode = ray.intersectObject(S.gem.mesh, false).length ? 'rub' : 'turn';
    if (S.mode === 'turn') S.turn.start();
    else { rub(0.5, 1); S.turn.auto = 0; }
  },
  move(p) {
    if (!S.down) return;
    const dx = p.x - S.last.x, dy = p.y - S.last.y;
    S.last = p;
    if (S.mode === 'turn') { S.turn.move(dx, dy); return; }
    const dist = Math.hypot(dx, dy);
    S.speed = clamp(S.speed * 0.8 + dist * 0.02, 0, 1.4);
    if (rubAt(p, Math.min(0.05, dist / 600))) {
      const pr = updateMeter();
      rub(0.4 + S.speed * 0.6, 0.8 + pr * 1.2);
    } else rub(0.1, 1);
  },
  up() {
    if (S.mode === 'turn') S.turn.end();
    if (S.mode === 'rub') { rub(0); S.turn.auto = 0.12; }
    S.down = null; S.mode = null; S.speed = 0;
  },
  update(dt) {
    S.turn.update(dt);
    S.gem.update(S.camera);
    S.powder.update(dt); S.glint.update(dt);
  },
  resize(w, h) { if (S) S.B.resize(w, h); },
  exit() { rub(0); S.gem.dispose(); },
};
export default stage;
