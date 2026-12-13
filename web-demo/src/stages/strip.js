// 开石：毛料是体素岩块，晶体藏在里面。锤凿快但可能伤晶（崩角 / 裂），打磨头慢但安全，透光灯能看见晶体的位置。
// 体验核心："赌" —— 外皮只说三分话；以及"露出来那一刻"的光。
import * as THREE from 'three';
import { h, topbar, toast, tween, ease, sleep, clamp } from '../core/ui.js';
import { Field, surfaceNets, fbm, vnoise } from '../rock/field.js';
import { rockMaterial } from '../rock/rockMaterial.js';
import { Debris, Puffs } from '../core/fx.js';
import { Gem, rng } from '../gem/gem.js';
import { crystalHabit } from '../gem/cuts.js';
import { buildPolytope, verticesOf, insideDepth, transformPlanes, volumeOf } from '../gem/poly.js';
import { SPECIES } from '../gem/species.js';
import { RIND, MATRIX, makeRough } from '../gem/rough.js';
import { PHENOMENA } from '../gem/quality.js';
import { sfx, buzz, rub } from '../core/audio.js';
import { makeBench, Turn } from './bench.js';

export const ROUGH_MM = 8; // 原石坐标 1 单位 = 8 mm
let S = null;

const ICONS = {
  hammer: '<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M6 26l11-11"/><path d="M14 8l6-3 7 7-3 6z" fill="currentColor" fill-opacity=".18"/></svg>',
  burr: '<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M5 27l10-10"/><circle cx="20" cy="12" r="5" fill="currentColor" fill-opacity=".18"/><path d="M17 9l6 6M20 7v10M15 12h10"/></svg>',
  light: '<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M12 22h8v4h-8z"/><path d="M11 20c-3-2-4-5-4-8a9 9 0 0118 0c0 3-1 6-4 8z" fill="currentColor" fill-opacity=".18"/><path d="M16 2v-1M4 6l-1-1M28 6l1-1"/></svg>',
};

// ---------------- 生成：毛料 = 体素岩块 + 晶体平面集 ----------------
function makeCrystal(rough) {
  const r = rng(rough.seed * 13 + 1);
  let planes = crystalHabit(rough.habit, r);
  const sc = rough.size * 0.8;
  planes = planes.map((p) => ({ ...p, d: p.d * sc, polish: 0.55 }));
  const rot = new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(r() * 6.28, r() * 6.28, r() * 6.28));
  planes = transformPlanes(planes, rot);
  const off = new THREE.Vector3((r() - 0.5) * 0.24, (r() - 0.5) * 0.2, (r() - 0.5) * 0.24);
  planes = transformPlanes(planes, new THREE.Matrix4().makeTranslation(off.x, off.y, off.z));
  return planes;
}

function crystalInfo(planes) {
  const poly = buildPolytope(planes);
  const vs = verticesOf(poly);
  const c = new THREE.Vector3();
  vs.forEach((v) => c.add(v)); c.multiplyScalar(1 / Math.max(1, vs.length));
  let ext = 0; for (const v of vs) ext = Math.max(ext, v.length());
  // 露出度采样点：面中心 + 顶点（外推一点点）
  const samples = [];
  for (const f of poly.faces) {
    const fc = new THREE.Vector3(); f.verts.forEach((v) => fc.add(v)); fc.multiplyScalar(1 / f.verts.length);
    const n = planes[f.pid].n;
    samples.push({ p: fc, n });
    for (const v of f.verts) samples.push({ p: v.clone().lerp(fc, 0.25), n });
  }
  return { poly, vs, c, ext, samples, vol: volumeOf(poly) };
}

function buildField(rough, info, planes) {
  const N = 46, cell = 0.074;
  const half = (N - 1) * cell / 2;
  const f = new Field(N, N, N, cell, new THREE.Vector3(-half, -half, -half));
  const lumpR = Math.min(half - 0.12, info.ext + 0.24 + (rough.lump - 1) * 1.05);
  const s = rough.seed % 113;
  const dir = new THREE.Vector3();
  f.fill((x, y, z) => {
    const L = Math.hypot(x, y, z) || 1e-6;
    dir.set(x / L, y / L, z / L);
    let R = lumpR * (1 + 0.17 * fbm(dir.x * 1.6, dir.y * 1.6, dir.z * 1.6, 3, s) + 0.05 * fbm(dir.x * 5, dir.y * 5, dir.z * 5, 2, s + 3));
    R = Math.min(half - 0.1, Math.max(R, info.ext + 0.16));
    if (y < -lumpR * 0.62) R = Math.min(R, (-lumpR * 0.62) / Math.min(-0.2, dir.y) + 0.02); // 底面略平（曾经躺在地上）
    let d = (R - L) * 4;
    const dc = -insideDepth(planes, new THREE.Vector3(x, y, z)); // >0：在晶体外
    if (dc < 0.035) d = Math.min(d, (dc - 0.035) * 8);
    const m = R - L < 0.09 ? 0 : 1; // 外皮 / 基质
    return { d, m: dc < 0.16 && m === 1 ? 2 : m };
  });
  return f;
}

function colorFn(rough) {
  const rind = RIND[rough.matrix], mat = MATRIX[rough.matrix], tint = SPECIES[rough.species].rough;
  const s = rough.seed % 71;
  return (x, y, z, m) => {
    const n = 0.8 + 0.35 * vnoise(x * 7, y * 7, z * 7, s) + 0.12 * vnoise(x * 23, y * 23, z * 23, s + 1);
    let c = m === 0 ? rind : mat;
    if (m === 2) c = [mat[0] * 0.5 + tint[0] * 0.5, mat[1] * 0.5 + tint[1] * 0.5, mat[2] * 0.5 + tint[2] * 0.5]; // 色根：快到晶体了
    if (m === 0) {
      // 外皮：风化发暗，带铁锈斑和黑色苔痕
      const st = 0.72 + 0.3 * vnoise(x * 3, y * 3, z * 3, s + 9);
      const rust = Math.max(0, vnoise(x * 2.2, y * 2.2, z * 2.2, s + 4)) * 0.9;
      const k = n * st * 0.66;
      return [(c[0] * (1 - rust) + 0.42 * rust) * k, (c[1] * (1 - rust) + 0.26 * rust) * k, (c[2] * (1 - rust) + 0.15 * rust) * k];
    }
    return [c[0] * n, c[1] * n, c[2] * n];
  };
}

function remesh() {
  const g = surfaceNets(S.field, S.colorFn, { ao: 0.6, aoR: 0.3 });
  S.rock.geometry.dispose();
  S.rock.geometry = g;
  S.dirty = false;
}

function exposure() {
  let open = 0;
  const q = new THREE.Vector3();
  for (const sm of S.info.samples) {
    q.copy(sm.p).addScaledVector(sm.n, 0.1);
    if (S.field.sample(q.x, q.y, q.z) <= 0) open++;
  }
  return open / S.info.samples.length;
}

function updateExposure() {
  S.exp = exposure();
  S.expFill.style.width = Math.round(S.exp * 100) + '%';
  S.expLab.textContent = Math.round(S.exp * 100) + '%';
  if (S.exp >= 0.82 && !S.ready) {
    S.ready = true;
    S.takeBtn.disabled = false; S.takeBtn.classList.add('pulse');
    hint('晶体露出来了 · 可以取出', 'good');
    sfx.sparkle();
  }
}

function hint(t, cls = '') { S.hint.className = 'hint ' + cls; S.hint.innerHTML = t; }

// ---------------- 工具 ----------------
const ray = new THREE.Raycaster();
function hitRock(p) {
  ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
  const hr = ray.intersectObject(S.rock, false)[0];
  const hg = ray.intersectObject(S.gem.mesh, false)[0];
  if (hg && (!hr || hg.distance < hr.distance)) return { gem: true, point: hg.point };
  if (!hr) return null;
  // 转到原石局部坐标
  const inv = new THREE.Matrix4().copy(S.spin.matrixWorld).invert();
  const lp = hr.point.clone().applyMatrix4(inv);
  const ln = hr.face.normal.clone(); // 几何局部法线
  return { point: hr.point, lp, ln };
}

function protect(x, y, z) { return insideDepth(S.planes, new THREE.Vector3(x, y, z)) > -0.035; }

function hammer(hit) {
  const c = hit.lp.clone().addScaledVector(hit.ln, -0.1);
  const radius = 0.34;
  S.field.carve(c, radius, 1, (S.n++ % 97), protect);
  remesh();
  sfx.chisel(); buzz(16);
  S.shake = 0.1;
  const wp = hit.point;
  const wn = hit.ln.clone().transformDirection(S.spin.matrixWorld);
  S.debris.burst(wp.clone().addScaledVector(wn, 0.05), 10, { speed: 1.8, up: 1.8, dir: wn, color: new THREE.Color(...MATRIX[S.rough.matrix]).multiplyScalar(0.9), scale: 0.8 });
  S.dust.emit(wp, 10, { speed: 0.6, up: 0.2, life: 1.6, dir: wn });
  // 伤晶判定：凿的球体扎进晶体多深
  const depth = insideDepth(S.planes, c) + radius * 0.75;
  if (depth > 0.02) {
    const tough = SPECIES[S.rough.species].tough;
    const risk = clamp(depth / 0.28, 0, 1) * (1.15 - tough);
    const roll = Math.random();
    if (!S.sess.crackInside && roll < risk * 0.5) {
      // 裂：一道白絮留在腹中
      const nrm = new THREE.Vector3().subVectors(c, S.info.c).normalize().cross(new THREE.Vector3(Math.random(), Math.random(), Math.random()).normalize()).normalize();
      const at = S.info.c.clone().lerp(c, 0.55);
      const rr = 0.16 + risk * 0.3;
      S.gem.addCrack(nrm, at, rr);
      S.sess.crackInside = true; S.sess.crackSevere = risk > 0.55;
      S.sess.crack = { n: nrm.toArray(), c: at.toArray(), r: rr };
      sfx.crack(); buzz(60); S.shake = 0.3;
      toast(S.ctx.ui, S.sess.crackSevere ? '一锤下去，晶体里炸开一道大裂！' : '晶体里裂了一道纹', true);
    } else {
      // 崩角：晶体被削去一块
      const u = new THREE.Vector3().subVectors(c, S.info.c).normalize();
      let sup = -Infinity; for (const v of S.info.vs) sup = Math.max(sup, u.dot(v));
      const cutD = sup - Math.min(0.18, depth * 0.6 + 0.03);
      const before = S.info.vol;
      S.planes = [...S.planes, { n: u, d: cutD, tier: 'chip', polish: 0.2 }];
      S.gem.setPlanes(S.planes);
      S.info = crystalInfo(S.planes);
      S.sess.chipLoss = (S.sess.chipLoss || 0) + (1 - S.info.vol / before);
      sfx.tink(); S.sparks.emit(wp, 18, { speed: 3, up: 0.4, life: 0.5, dir: wn, spread: 1.3 });
      toast(S.ctx.ui, '崩了一角，丢了些分量', true);
    }
  }
  updateExposure();
}

function burr(hit) {
  const c = hit.lp.clone().addScaledVector(hit.ln, -0.05);
  S.field.carve(c, 0.16, 0.42, (S.n++ % 97), protect);
  S.dirty = true;
  const wn = hit.ln.clone().transformDirection(S.spin.matrixWorld);
  S.dust.emit(hit.point, 3, { speed: 0.8, up: 0.25, life: 1.2, dir: wn, spread: 1.4 });
  if (Math.random() < 0.3) S.sparks.emit(hit.point, 2, { speed: 2.5, up: 0.3, life: 0.35, dir: wn });
}

function setLight(on) {
  if (on === S.lightOn) return;
  S.lightOn = on;
  const m = S.rock.material;
  m.transparent = on; m.opacity = on ? 0.26 : 1; m.depthWrite = !on; m.needsUpdate = true;
  const t = SPECIES[S.rough.species].tint;
  S.gem.mat.uniforms.uGlow.value.set(on ? t[0] * 0.5 : 0, on ? t[1] * 0.5 : 0, on ? t[2] * 0.5 : 0);
  S.lamp.intensity = on ? 9 : 0;
  if (on) { S.lightUses--; updateTools(); sfx.whoosh(); }
}

function updateTools() {
  for (const [k, el] of Object.entries(S.toolEls)) el.classList.toggle('on', S.tool === k);
  S.toolEls.light.querySelector('.cnt').textContent = `余 ${S.lightUses}`;
  if (S.lightUses <= 0) S.toolEls.light.style.opacity = 0.35;
}

// ---------------- 取出：基质崩落，晶体升起 ----------------
async function takeOut() {
  if (S.taking) return;
  S.taking = true;
  S.takeBtn.disabled = true; S.takeBtn.classList.remove('pulse');
  sfx.crumble(); buzz(40);
  // 剩下的基质全部崩掉
  const wp = new THREE.Vector3();
  for (let i = 0; i < 6; i++) {
    wp.set((Math.random() - 0.5) * 1.4, (Math.random() - 0.5) * 1.2, (Math.random() - 0.5) * 1.4).applyMatrix4(S.spin.matrixWorld);
    S.debris.burst(wp, 8, { speed: 2.2, up: 2.4, color: new THREE.Color(...MATRIX[S.rough.matrix]).multiplyScalar(0.85), scale: 1.1 });
    S.dust.emit(wp, 8, { speed: 1, up: 0.3, life: 2 });
  }
  const m = S.rock.material;
  m.transparent = true; m.depthWrite = false; m.needsUpdate = true;
  await tween(0.6, (k) => { m.opacity = 1 - k; S.rock.scale.setScalar(1 + k * 0.08); }, ease.out);
  S.rock.visible = false;
  hint('');
  // 晶体：洗净、升起、回正
  S.turn.auto = 0.5;
  S.gem.setPolishAll(0.7);
  const p0 = S.spin.position.clone();
  const c0 = S.camera.position.clone(), c1 = new THREE.Vector3(0, 1.3, 6.4);
  await tween(1.3, (k) => {
    S.spin.position.y = p0.y + k * 0.25;
    S.camera.position.lerpVectors(c0, c1, k);
    S.camera.lookAt(0, 0.2 + k * 0.05, 0);
  }, ease.inOut);
  const sp = SPECIES[S.rough.species];
  const sess = S.sess;
  sess.xtal = S.planes.map((p) => ({ n: p.n.toArray(), d: p.d, tier: p.tier }));
  sess.xtalVol = S.info.vol;
  const ct = S.info.vol * Math.pow(ROUGH_MM, 3) * 1e-3 * sp.density / 0.2;
  sess.roughCt = ct;
  sfx.reveal();
  const rv = h('div', { class: 'species-reveal' },
    h('div', { class: 'nm' }, sp.name),
    h('div', { class: 'ds' }, `原晶 ${ct.toFixed(2)} ct · ${sp.note}`),
    S.rough.rare ? h('div', { class: 'ds', style: { color: 'var(--brass-2)' } }, `异象 · ${PHENOMENA[S.rough.rare].name}：${PHENOMENA[S.rough.rare].note}`) : null,
  );
  S.ctx.ui.append(rv);
  requestAnimationFrame(() => rv.classList.add('on'));
  await sleep(900);
  S.bottom.innerHTML = '';
  S.bottom.append(h('button', { class: 'btn primary grow pulse', onclick: () => { sfx.click(); S.ctx.goto('plan', {}); } }, '设计切工'));
  S.toolsEl.style.display = 'none';
}

const stage = {
  bloom: true,
  async enter(ctx, data) {
    let rough = data && data.rough;
    if (!rough) rough = makeRough(((Date.now() / 1000) | 0) % 100000 + 7, { force: new URLSearchParams(location.search).get('s') || null });
    ctx.session = { rough, crackInside: false, crackSevere: false, chipLoss: 0 };
    const B = makeBench(ctx, { cam: [0, 2.3, 10.4], look: [0, 0.1, 0], floorY: -1.55, shadowR: 1.9, keyI: 62 });
    S = { ctx, rough, sess: ctx.session, B, scene: B.scene, camera: B.camera, n: 1, tool: 'hammer', lightUses: 3, shake: 0, exp: 0 };
    this.scene = B.scene; this.camera = B.camera;
    S.planes = makeCrystal(rough);
    S.info = crystalInfo(S.planes);
    S.field = buildField(rough, S.info, S.planes);
    S.colorFn = colorFn(rough);

    S.spin = new THREE.Group();
    S.spin.position.y = 0.15;
    B.scene.add(S.spin);
    S.rock = new THREE.Mesh(new THREE.BufferGeometry(), rockMaterial({ scale: 7, bump: 0.3, rough: 0.88, sparkle: 0.5 }));
    S.rock.castShadow = true; S.rock.receiveShadow = true;
    S.spin.add(S.rock);
    remesh();
    S.gem = new Gem(ctx.env, { species: rough.species, sat: rough.sat, clarity: rough.clarity, seed: rough.seed, planes: S.planes });
    S.gem.setClarity(rough.clarity, rough.seed, S.info.ext);
    if (rough.rare === 'galaxy') S.gem.setGalaxy(rough.seed, S.info.ext);
    S.spin.add(S.gem.group);
    S.turn = new Turn(S.spin, { yaw: 0.6, pitch: 0.25 });
    // 透光灯：在石头背后的一盏点光
    S.lamp = new THREE.PointLight(0xfff0d8, 0, 6, 1.2);
    S.lamp.position.set(0, 0.2, -1.8);
    B.scene.add(S.lamp);

    S.debris = new Debris(B.scene, { max: 120, size: 0.05, floorY: -1.53 });
    S.dust = new Puffs(B.scene, { max: 200, size: 0.45, color: 0xa89884, opacity: 0.3, drag: 1.6, gravity: -0.03 });
    S.sparks = new Puffs(B.scene, { max: 80, size: 0.1, color: 0xffc98a, additive: true, opacity: 1, drag: 2.4, gravity: 3 });

    // ---------------- UI ----------------
    topbar(ctx, 1);
    const sizeW = rough.lump > 1.22 ? '大块' : rough.lump > 1.1 ? '中块' : '小块';
    ctx.ui.append(h('div', { class: 'title', style: { top: '50px' } }, h('div', { class: 'k' }, `毛料 · ${sizeW}`)));
    S.expFill = h('div', { class: 'fill', style: { width: '0%' } });
    S.expLab = h('span', {}, '0%');
    ctx.ui.append(h('div', { class: 'meter', style: { top: '80px' } }, h('div', { class: 'lab' }, h('span', {}, '晶体露出'), S.expLab), h('div', { class: 'bar' }, S.expFill)));
    S.hint = h('div', { class: 'hint', style: { bottom: '196px' } });
    ctx.ui.append(S.hint);
    S.toolEls = {};
    S.toolsEl = h('div', { class: 'tools', style: { bottom: '92px' } });
    for (const [k, name, sub] of [['hammer', '锤凿', '快·伤晶'], ['burr', '打磨头', '慢·安全'], ['light', '透光', '']]) {
      const el = h('div', { class: 'tool', onclick: () => {
        sfx.click();
        if (k === 'light') { if (S.lightUses > 0) { S.tool = 'light'; updateTools(); hint('按住石头 · 透光看晶体'); } return; }
        S.tool = k; updateTools();
        hint(k === 'hammer' ? '点石头下凿 · 拖动转石头' : '在石头上拖动打磨 · 不伤晶体');
      } }, h('span', { html: ICONS[k] }), h('span', {}, name), h('span', { class: 'cnt' }, sub));
      S.toolEls[k] = el; S.toolsEl.append(el);
    }
    ctx.ui.append(S.toolsEl);
    S.takeBtn = h('button', { class: 'btn primary grow', disabled: true, onclick: () => { sfx.click(); takeOut(); } }, '取出晶体');
    S.bottom = h('div', { class: 'bottombar' }, h('button', { class: 'btn', onclick: () => { sfx.click(); ctx.goto('cabinet'); } }, '放弃'), S.takeBtn);
    ctx.ui.append(S.bottom);
    updateTools();
    hint('点石头下凿 · 拖动转石头<small>外皮只说三分话：先用透光看看晶体在哪</small>');
    updateExposure();
    const q = new URLSearchParams(location.search);
    if (q.get('auto')) this.autoplay(q.get('auto'));
  },
  async autoplay(mode) {
    await sleep(600);
    // 把晶体外 0.2 以外的岩石都去掉（调试用）
    const f = S.field;
    const P = new THREE.Vector3();
    for (let k = 0; k < f.nz; k++) for (let j = 0; j < f.ny; j++) for (let i = 0; i < f.nx; i++) {
      f.pos(i, j, k, P);
      const dc = -insideDepth(S.planes, P);
      const keep = mode === 'half' ? (P.z < -0.1 || P.y < -0.3) : false;
      if (dc > 0.03 && !keep) f.d[f.idx(i, j, k)] = Math.min(f.d[f.idx(i, j, k)], -0.5);
    }
    remesh(); updateExposure();
    if (mode === 'take') { await sleep(300); takeOut(); }
  },
  down(p) {
    S.down = p; S.last = p; S.moved = 0; S.mode = null;
    const hit = hitRock(p);
    if (S.taking) { S.mode = 'turn'; S.turn.start(); return; }
    if (S.tool === 'light' && S.lightUses > 0 && hit) { S.mode = 'light'; setLight(true); return; }
    if (S.tool === 'burr' && hit && !hit.gem) { S.mode = 'burr'; rub(0.8, 1.6); return; }
    S.mode = hit ? 'tap' : 'turn';
    if (S.mode === 'turn') S.turn.start();
  },
  move(p) {
    if (!S.down) return;
    const dx = p.x - S.last.x, dy = p.y - S.last.y;
    S.moved += Math.hypot(dx, dy);
    S.last = p;
    if (S.mode === 'tap' && S.moved > 10) { S.mode = 'turn'; S.turn.start(); }
    if (S.mode === 'turn') S.turn.move(dx, dy);
    else if (S.mode === 'burr') {
      const now = performance.now();
      if (!S.lastBurr || now - S.lastBurr > 45) {
        S.lastBurr = now;
        const hit = hitRock(p);
        if (hit && !hit.gem) burr(hit);
      }
    }
  },
  up(p) {
    if (!S.down) return;
    if (S.mode === 'tap') { const hit = hitRock(p); if (hit && !hit.gem) hammer(hit); else if (hit && hit.gem) { sfx.tink(); toast(S.ctx.ui, '别敲晶体'); } }
    if (S.mode === 'turn') S.turn.end();
    if (S.mode === 'burr') { rub(0); if (S.dirty) remesh(); updateExposure(); }
    if (S.mode === 'light') { setLight(false); if (S.lightUses <= 0) { S.tool = 'hammer'; updateTools(); hint('点石头下凿 · 拖动转石头'); } }
    S.down = null; S.mode = null;
  },
  update(dt, t) {
    S.turn.update(dt);
    if (S.dirty && (!S.lastMesh || t - S.lastMesh > 0.09)) { S.lastMesh = t; remesh(); if (Math.random() < 0.3) updateExposure(); }
    if (S.shake > 0) {
      S.shake = Math.max(0, S.shake - dt);
      S.spin.position.x = Math.sin(t * 80) * S.shake * 0.12;
    } else S.spin.position.x = 0;
    S.gem.update(S.camera);
    S.debris.update(dt); S.dust.update(dt); S.sparks.update(dt);
  },
  resize(w, h) { if (S) S.B.resize(w, h); },
  exit() { rub(0); S.gem.dispose(); S.scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); }); },
};
export default stage;
