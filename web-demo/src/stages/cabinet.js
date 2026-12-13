// 珠宝柜（首页）：九格丝绒柜，每一格是自己做出来的成品，在灯下慢慢转。
// 获得感来自这里："这一柜子都是我从石头里磨出来的"。2D 经营（订单、拍卖、店铺升级）在正式版里挂在这一页上。
import * as THREE from 'three';
import { h, toast, modal, sleep, fmtMoney, GRADES } from '../core/ui.js';
import { gradientBg } from '../env.js';
import { velvetTexture, woodTexture } from '../core/tex.js';
import { CUTS, normalizeCut } from '../gem/cuts.js';
import { judgeGem, pieceName } from '../gem/quality.js';
import { SPECIES, METALS, caratOf } from '../gem/species.js';
import { buildPolytope, volumeOf } from '../gem/poly.js';
import { packPlanes } from '../core/store.js';
import { sfx, setEnabled, isEnabled } from '../core/audio.js';
import { makePiece } from './piece.js';
import { girdleFrame } from './setting.js';
import { chooseRough } from './mine.js';
import { jadeMarket } from './market.js';
import { makeJadeRough, sampleStats, judgeJade, jadeName } from '../jade/jadeData.js';
import { pickMatrix } from './jadeplan.js';
import { displayScale, displayLift, certInfo } from './piece.js';

let S = null;
const COLS = [-0.86, 0, 0.86];
const ROWS = [1.12, 0.12, -0.88];

// 师父旧藏：开局两件，告诉玩家"好东西长什么样"
function masterPiece(species, cutId, kind, metal, mm, slot, sat) {
  const cut = normalizeCut(CUTS[cutId].make());
  const planes = girdleFrame(cut.planes);
  const vol = volumeOf(buildPolytope(planes));
  const carat = caratOf(vol * Math.pow(mm / 3.25, 3), SPECIES[species].density);
  const tierErr = {}; cut.tiers.forEach((t) => { tierErr[t] = 0.002; });
  const rec = { species, sat, clarity: 0.05, seed: 77 + slot, tierErr, polish: 1, carat, metal, kind };
  const j = judgeGem(rec);
  return {
    id: 'm' + slot, slot, master: true, date: '旧藏',
    look: { species, sat, clarity: 0.05, seed: 77 + slot, rare: null, crack: null },
    planes: packPlanes(planes), polish: planes.map(() => 1), mm, kind, metal, prongs: 4, engrave: '',
    grade: j.grade, unique: false, value: j.value, carat: +carat.toFixed(2), words: j.words, text: '师父留下的。' + j.text,
    name: pieceName({ species, kind, metal }),
  };
}

// 师父旧藏的翡翠：冰种阳绿平安扣（不是孤品，但足够让人知道"好翡翠"是什么样）
function masterJade(slot) {
  const r = makeJadeRough(4317, { zhong: 0.74, hue: 'green', colorAmt: 0.78, cotton: 0.08 });
  r.crack = null;
  const kind = 'buckle';
  const THREEv = THREE.Vector3;
  const M = pickMatrix(kind, new THREEv(0, 0, 1), new THREEv(0.05, -0.05, 0));
  const pts = [];
  for (let i = 0; i < 60; i++) { const a = i / 60 * Math.PI * 2, rr = 0.4 + (i % 3) * 0.25; pts.push(new THREEv(Math.cos(a) * rr, (i % 2) * 0.1 - 0.05, Math.sin(a) * rr).applyMatrix4(M).toArray()); }
  const stt = sampleStats(r, pts);
  const green = Math.min(1, stt.green * 0.55 + stt.gmax * 0.45);
  const j = judgeJade({ zhong: r.zhong, hue: r.hue, green, cotton: stt.cotton, cracked: false, polish: 1, shape: 1, product: kind });
  return {
    id: 'mj' + slot, slot, master: true, date: '旧藏',
    jade: { zhong: r.zhong, hue: r.hue, J: r.J, crack: null, seed: r.seed, rind: r.rind },
    M: M.elements.slice(), kind, metal: null, polish: 1, engrave: '',
    grade: j.grade, unique: j.unique, value: j.value, carat: 0, words: j.words, text: '师父留下的。' + j.text,
    name: jadeName({ zhong: r.zhong, hue: r.hue, green, product: kind }),
  };
}

function seedMaster(st) {
  if (st.seeded) return;
  st.seeded = true;
  st.pieces.push(masterPiece('sapphire', 'oval', 'ring', 'gold', 2.6, 0, 1.08));
  st.pieces.push(masterPiece('amethyst', 'emerald', 'pendant', 'silver', 3.2, 1, 1.05));
  st.pieces.push(masterJade(2));
}

function slotPos(slot) { return new THREE.Vector3(COLS[slot % 3], ROWS[Math.floor(slot / 3)], 0); }

function buildCase(scene, env) {
  const velvet = new THREE.MeshStandardMaterial({ map: velvetTexture('#1d0a0f', [3, 3]), roughness: 0.96 });
  const back = new THREE.Mesh(new THREE.PlaneGeometry(4.2, 5.2), velvet);
  back.position.set(0, 0.1, -0.6); back.receiveShadow = true; scene.add(back);
  const wood = new THREE.MeshStandardMaterial({ map: woodTexture('#2a170d', [1, 2]), roughness: 0.55, metalness: 0.05 });
  const brass = new THREE.MeshStandardMaterial({ color: 0xc9a66b, metalness: 1, roughness: 0.32, envMap: env.metal, envMapIntensity: 0.8 });
  // 隔板 + 黄铜压条
  for (const y of [1.62, 0.62, -0.38, -1.38]) {
    const shelf = new THREE.Mesh(new THREE.BoxGeometry(2.9, 0.07, 0.9), wood);
    shelf.position.set(0, y, -0.15); shelf.receiveShadow = true; shelf.castShadow = true; scene.add(shelf);
    const strip = new THREE.Mesh(new THREE.BoxGeometry(2.9, 0.018, 0.02), brass);
    strip.position.set(0, y + 0.03, 0.3); scene.add(strip);
  }
  for (const x of [-1.45, -0.43, 0.43, 1.45]) {
    const post = new THREE.Mesh(new THREE.BoxGeometry(x === -1.45 || x === 1.45 ? 0.12 : 0.03, 3.05, 0.9), wood);
    post.position.set(x, 0.12, -0.15); post.castShadow = true; scene.add(post);
  }
  // 每格的小丝绒台
  const cushionMat = new THREE.MeshStandardMaterial({ map: velvetTexture('#3a1019', [1, 1]), roughness: 0.92 });
  for (let i = 0; i < 9; i++) {
    const p = slotPos(i);
    const c = new THREE.Mesh(new THREE.CylinderGeometry(0.26, 0.29, 0.08, 40), cushionMat);
    c.position.set(p.x, p.y - 0.46, 0.0); c.receiveShadow = true; scene.add(c);
  }
}

function inspect(item) {
  const d = item.data;
  const g = GRADES[d.grade];
  const ci = certInfo(d);
  S.focus = item;
  sfx.click();
  const mask = h('div', { class: 'modal-mask', style: { background: 'rgba(6,4,5,0.25)', alignItems: 'end', display: 'flex' } });
  const close = () => { mask.remove(); S.focus = null; };
  mask.addEventListener('click', (e) => { if (e.target === mask) close(); });
  const el = h('div', { class: 'cert paper show', style: { position: 'relative', left: 'auto', right: 'auto', bottom: 'auto', margin: '0 14px 14px', width: '100%' } },
    h('div', { class: 'row1' },
      h('div', { class: 'mini-seal' + (g.low ? ' low' : '') }, d.unique ? '孤' : g.seal),
      h('div', {}, h('div', { class: 'nm' }, d.name, d.unique ? h('span', { class: 'uniq-tag' }, '孤品') : null),
        h('div', { class: 'meta' }, `${ci.meta} · ${d.jade ? '' : (d.metal ? METALS[d.metal].name + ' · ' : '裸石 · ')}${d.master ? '师父旧藏' : d.date}`))),
    h('div', { class: 'tx' }, d.text),
    h('div', { class: 'facts' }, ci.facts.map(([k, v]) => h('div', {}, k, h('b', {}, v)))),
    h('div', { class: 'price' }, h('span', {}, '估价'), h('b', {}, fmtMoney(d.value) + ' 金')),
    h('div', { class: 'acts' },
      d.master ? null : h('button', { class: 'btn', onclick: () => { sell(item); close(); } }, '出售'),
      h('button', { class: 'btn primary', onclick: close }, '放回'),
    ),
  );
  mask.append(el);
  S.ctx.ui.append(mask);
}

function sell(item) {
  const st = S.ctx.store.state;
  st.money += item.data.value;
  st.pieces = st.pieces.filter((p) => p.id !== item.data.id);
  S.ctx.store.save();
  sfx.coin();
  toast(S.ctx.ui, `卖了 ${fmtMoney(item.data.value)} 金`);
  S.ctx.goto('cabinet', {}, { fade: false });
}

function menu() {
  const ctx = S.ctx;
  if (S.menuEl) { S.menuEl.remove(); S.menuEl = null; return; }
  sfx.click();
  const st = ctx.store.state;
  S.menuEl = h('div', { class: 'menu' },
    h('div', { onclick: () => { S.menuEl.remove(); S.menuEl = null; askName(true); } }, '改店号'),
    h('div', { onclick: (e) => { setEnabled(!isEnabled()); e.target.textContent = isEnabled() ? '声音：开' : '声音：关'; } }, isEnabled() ? '声音：开' : '声音：关'),
    h('div', { onclick: () => { S.menuEl.remove(); S.menuEl = null; modal(ctx.ui, { title: '重新开始', text: '柜子里的东西和金都会清空。', ok: '清空', cancel: '算了', onOk: () => { ctx.store.reset(); ctx.goto('cabinet'); } }); } }, '重新开始'),
  );
  ctx.ui.append(S.menuEl);
  void st;
}

function askName(rename = false) {
  const ctx = S.ctx;
  modal(ctx.ui, {
    title: rename ? '改店号' : '给铺子起个号',
    text: '两个字最好。会刻在你做的每一枚戒指内圈。',
    input: { value: ctx.store.state.shopName || '', max: 4, placeholder: '如：拾光' },
    ok: '挂匾',
    onOk: (v) => {
      v = (v || '').trim().slice(0, 4) || '拾光';
      ctx.store.state.shopName = v; ctx.store.save();
      S.nameEl.textContent = v + '珠宝';
      sfx.stamp();
    },
  });
}

const stage = {
  bloom: true,
  async enter(ctx, data = {}) {
    const st = ctx.store.state;
    seedMaster(st);
    ctx.store.save();
    const scene = new THREE.Scene();
    scene.background = gradientBg([[0, '#090607'], [1, '#030202']], 4, 256);
    const camera = new THREE.PerspectiveCamera(30, ctx.w / ctx.h, 0.1, 50);
    camera.position.set(0, 0.25, 9.6);
    camera.lookAt(0, 0.12, 0);
    S = { ctx, scene, camera, items: [], focus: null };
    this.scene = scene; this.camera = camera;
    buildCase(scene, ctx.env);
    scene.add(new THREE.HemisphereLight(0x9a8a78, 0x100a08, 0.35));
    // 每层一盏顶灯
    for (const y of ROWS) {
      const L = new THREE.SpotLight(0xffe8c8, 7, 4, 0.95, 0.8, 1.6);
      L.position.set(0, y + 0.42, 0.55); L.target.position.set(0, y - 0.5, 0);
      scene.add(L, L.target);
    }
    const key = new THREE.DirectionalLight(0xfff0dc, 0.8);
    key.position.set(-2, 4, 6); scene.add(key);

    for (const pd of st.pieces) {
      if (pd.slot == null || pd.slot > 8) continue;
      const pc = makePiece(ctx, pd);
      // 柜里不显示长链
      if (pc.jw) pc.jw.group.traverse((o) => { if (o.isInstancedMesh) o.visible = false; });
      const holder = new THREE.Group();
      const p = slotPos(pd.slot);
      holder.position.copy(p);
      holder.scale.setScalar(displayScale(pd));
      holder.position.y += displayLift(pd);
      holder.add(pc.group);
      scene.add(holder);
      S.items.push({ data: pd, pc, holder, base: holder.position.clone(), phase: pd.slot * 0.7 });
    }

    // ---------------- UI ----------------
    if (!st.shopName) st.shopName = '';
    S.nameEl = h('div', { class: 'h', onclick: () => askName(true) }, (st.shopName || '无名') + '珠宝');
    ctx.ui.append(h('div', { class: 'cab-title' }, h('div', { class: 'k' }, '柜 台'), S.nameEl));
    ctx.ui.append(h('div', { class: 'cab-money' }, '金', h('b', {}, fmtMoney(st.money))));
    ctx.ui.append(h('div', { class: 'iconbtn', style: { position: 'absolute', right: '14px', top: 'max(14px, env(safe-area-inset-top))' }, onclick: menu }, '⋯'));
    S.labels = [];
    for (let i = 0; i < 9; i++) {
      const it = S.items.find((x) => x.data.slot === i);
      const lab = h('div', { class: 'slot-label' });
      if (it) {
        const g = GRADES[it.data.grade];
        lab.append(h('span', { class: 'g' }, it.data.unique ? '孤' : g.seal), it.data.name);
      } else lab.append(h('span', { style: { opacity: 0.35 } }, '空'));
      ctx.ui.append(lab);
      S.labels.push(lab);
    }
    const haulN = (st.haul || []).length;
    ctx.ui.append(h('div', { class: 'bottombar' },
      h('button', { class: 'btn', onclick: () => { sfx.click(); ctx.goto('compare'); } }, '品相'),
      h('button', { class: 'btn brass', onclick: () => { sfx.click(); jadeMarket(ctx); } }, '赌石'),
      haulN ? h('button', { class: 'btn brass', onclick: () => { sfx.click(); chooseRough(ctx, 'cabinet'); } }, `开石 ${haulN}`) : null,
      h('button', { class: 'btn primary grow', onclick: () => { sfx.click(); ctx.goto('mine'); } }, '下矿'),
    ));
    if (!st.shopName) setTimeout(() => askName(false), 500);
    if (data.focus) { const it = S.items.find((x) => x.data.id === data.focus); if (it) { it.pop = 1; sfx.sparkle(); } }
    this.placeLabels();
  },
  placeLabels() {
    const v = new THREE.Vector3();
    S.camera.updateMatrixWorld();
    for (let i = 0; i < 9; i++) {
      const p = slotPos(i);
      v.set(p.x, p.y - 0.52, 0.3).project(S.camera);
      const el = S.labels[i];
      el.style.left = ((v.x + 1) / 2 * S.ctx.w) + 'px';
      el.style.top = ((1 - v.y) / 2 * S.ctx.h) + 'px';
    }
  },
  down(p) { S.down = p; },
  up(p) {
    if (!S.down) return;
    const moved = Math.hypot(p.x - S.down.x, p.y - S.down.y);
    S.down = null;
    if (moved > 10 || S.menuEl) { if (S.menuEl) { S.menuEl.remove(); S.menuEl = null; } return; }
    // 点到哪一格
    const ray = new THREE.Raycaster();
    ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
    const pt = new THREE.Vector3();
    ray.ray.intersectPlane(new THREE.Plane(new THREE.Vector3(0, 0, 1), 0), pt);
    let best = null, bd = 0.45;
    for (const it of S.items) { const d = pt.distanceTo(it.base); if (d < bd) { bd = d; best = it; } }
    if (best) inspect(best);
  },
  update(dt, t) {
    for (const it of S.items) {
      const focus = S.focus === it;
      it.holder.rotation.y = t * 0.35 + it.phase;
      if (it.pop) { it.pop = Math.max(0, it.pop - dt * 0.6); }
      const k = focus ? 1.35 : 1 + (it.pop || 0) * 0.3;
      it.cur = (it.cur || 1) + (k - (it.cur || 1)) * Math.min(1, dt * 6);
      it.holder.scale.setScalar(displayScale(it.data) * it.cur);
      it.pc.update(S.camera);
    }
  },
  resize(w, h) { if (S) { S.camera.aspect = w / h; S.camera.updateProjectionMatrix(); this.placeLabels(); } },
  exit() { for (const it of S.items) it.pc.dispose(); },
};
export default stage;
