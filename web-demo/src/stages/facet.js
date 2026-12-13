// 刻面：一层一层把刻面"推"到交汇点。按住 = 宝石落到转动的磨盘上研磨；松手 = 抬起。
// 磨不够：刻面交不上，漏光；磨过了：丢重量、比例走样。交汇那一刻有"叮"和一闪 —— 这是手艺的快感。
// 宝石的姿态是真实的八角机逻辑：分度（绕台面轴转到第 k 个刻面方位）+ 角度（让该刻面朝下贴盘）。
import * as THREE from 'three';
import { h, topbar, toast, tween, ease, sleep, clamp } from '../core/ui.js';
import { Gem, rng } from '../gem/gem.js';
import { CUTS, normalizeCut, TIER_NAMES, crystalHabit } from '../gem/cuts.js';
import { buildPolytope, verticesOf, volumeOf, transformPlanes } from '../gem/poly.js';
import { SPECIES } from '../gem/species.js';
import { makeRough } from '../gem/rough.js';
import { lapTexture } from '../core/tex.js';
import { Puffs } from '../core/fx.js';
import { sfx, lap, buzz } from '../core/audio.js';
import { makeBench } from './bench.js';
import { ROUGH_MM } from './strip.js';

let S = null;
const LAP_Y = -0.55;
const SWEET = 0.012;
const FINE = 0.06;
const GS = 0.6; // 宝石显示缩放（切工坐标 1 单位 = 腰围半径）

// 调试直达：造一份会话
export function debugSession(species = 'sapphire', cutId = 'round') {
  const rough = makeRough(4242, { force: species });
  rough.clarity = 0.08; rough.sat = 1.0;
  const r = rng(rough.seed * 13 + 1);
  let planes = crystalHabit(rough.habit, r).map((p) => ({ ...p, d: p.d * rough.size * 0.8 }));
  planes = transformPlanes(planes, new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(0.4, 0.3, 0.2)));
  const xtalVol = volumeOf(buildPolytope(planes));
  const vs = verticesOf(buildPolytope(planes));
  const c = new THREE.Vector3(); vs.forEach((v) => c.add(v)); c.multiplyScalar(1 / vs.length);
  const cut = normalizeCut(CUTS[cutId].make());
  const cvs = verticesOf(buildPolytope(cut.planes));
  let s = Infinity;
  for (const p of planes) { const room = p.d - p.n.dot(c); for (const v of cvs) { const k = p.n.dot(v); if (k > 1e-9) s = Math.min(s, room / k); } }
  s *= 0.97;
  return {
    rough, crackInside: false, chipLoss: 0, xtalVol, roughCt: 2,
    xtal: planes.map((p) => ({ n: p.n.toArray(), d: p.d, tier: p.tier })),
    cutId, fit: { R: new THREE.Matrix4().elements.slice(), c: c.toArray(), s, ct: 1 },
  };
}

// 调试：直接给出"磨好"的刻面结果（每层带一点误差）
export function autoFacet(sess, errScale = 0.01) {
  const f = sess.fit;
  const M = new THREE.Matrix4().makeTranslation(...f.c).multiply(new THREE.Matrix4().fromArray(f.R)).multiply(new THREE.Matrix4().makeScale(f.s, f.s, f.s));
  const base = transformPlanes(sess.xtal.map((p) => ({ n: new THREE.Vector3(...p.n), d: p.d, tier: 'xtal' })), M.clone().invert());
  const cut = normalizeCut(CUTS[sess.cutId].make());
  const tierErr = {};
  for (const t of cut.tiers) tierErr[t] = (Math.random() - 0.4) * errScale * 2;
  const planes = [...base, ...cut.planes.map((p) => ({ ...p, d: p.d + tierErr[p.tier] }))];
  const vol = volumeOf(buildPolytope(planes));
  const mm = f.s * ROUGH_MM;
  return { planes: planes.map((p) => ({ n: p.n.toArray(), d: p.d, tier: p.tier })), tierErr, vol, mmPerUnit: mm, carat: vol * mm * mm * mm * 1e-3 * SPECIES[sess.rough.species].density / 0.2 };
}

function tierLabel(t) { return TIER_NAMES[t] || t; }
function isCrown(t) { return t === 'table' || t.startsWith('crown') || t === 'star'; }

function gaugeV(off) {
  const o0 = Math.max(FINE + 0.01, S.off0);
  if (off >= FINE) return 0.6 * (1 - (off - FINE) / (o0 - FINE));
  return clamp(0.6 + 0.4 * (FINE - off) / 0.09, 0.6, 1);
}

function rebuild() {
  const planes = [...S.base];
  const cur = S.tiers[S.ti];
  if (cur) for (const p of S.tierPlanes[cur]) planes.push({ ...p, d: p.d + S.off, cur: true });
  S.planes = planes;
  S.gem.setPlanes(planes, false);
  // 抛光：晶面 0.55（天然），已磨刻面 0.22（磨砂），当前层 0.22 + 高亮
  S.gem.polish = planes.map((p) => (p.tier === 'xtal' || p.tier === 'chip' ? 0.5 : 0.24));
  S.gem.highlight = planes.map((p) => (p.cur ? 1 : 0));
  S.gem.uploadPlanes();
}

function startTier() {
  const t = S.tiers[S.ti];
  const poly = buildPolytope(S.base);
  const vs = verticesOf(poly);
  let off0 = 0;
  for (const p of S.tierPlanes[t]) {
    let sup = -Infinity; for (const v of vs) sup = Math.max(sup, p.n.dot(v));
    off0 = Math.max(off0, sup - p.d);
  }
  S.off0 = Math.max(0.02, off0 + 0.004);
  S.off = S.off0;
  S.k = 0; S.met = false; S.overWarned = false;
  rebuild();
  const n = S.tierPlanes[t].length;
  S.tierEl.innerHTML = '';
  S.tierEl.append(h('span', {}, `第 ${S.ti + 1} / ${S.tiers.length} 层`), h('b', {}, `${tierLabel(t)} × ${n}`));
  S.nextBtn.disabled = true;
  S.nextBtn.textContent = S.ti === S.tiers.length - 1 ? '完成刻面' : '下一层';
  hint('按住研磨 · 推到交汇点就松手');
  updateGauge();
}

function updateGauge() {
  const v = gaugeV(S.off);
  S.gFill.style.width = (v * 100) + '%';
  S.gMk.style.left = (v * 100) + '%';
  const a = gaugeV(SWEET), b = gaugeV(-SWEET);
  S.gSweet.style.left = (a * 100) + '%'; S.gSweet.style.width = ((b - a) * 100) + '%';
  const mm = S.off * S.mmPerUnit;
  S.gLab.textContent = S.off > SWEET ? `差 ${mm.toFixed(2)} mm` : S.off < -SWEET ? `过 ${(-mm).toFixed(2)} mm` : '交汇';
}

function hint(t, cls = '') { S.hint.className = 'hint ' + cls; S.hint.innerHTML = t; }

async function nextTier() {
  if (S.busy) return;
  S.busy = true;
  const t = S.tiers[S.ti];
  S.tierErr[t] = S.off;
  // 把这层固化进基础平面
  for (const p of S.tierPlanes[t]) S.base.push({ ...p, d: p.d + S.off });
  const wasPav = !isCrown(t);
  S.ti++;
  if (S.ti >= S.tiers.length) { await finish(); return; }
  const nt = S.tiers[S.ti];
  if (wasPav && isCrown(nt)) {
    // 转胶：换一头粘，磨冠部
    S.caption.innerHTML = '转胶<small>亭部完成 · 翻过来磨冠部</small>';
    S.caption.classList.add('on');
    sfx.whoosh();
    await sleep(1100);
    S.caption.classList.remove('on');
  }
  startTier();
  S.busy = false;
}

async function finish() {
  S.grinding = false; lap(0);
  rebuild();
  const sess = S.sess;
  const poly = buildPolytope(S.base);
  const vol = volumeOf(poly);
  const sp = SPECIES[sess.rough.species];
  sess.facet = {
    planes: S.base.map((p) => ({ n: p.n.toArray(), d: p.d, tier: p.tier })),
    tierErr: S.tierErr,
    vol,
    mmPerUnit: S.mmPerUnit,
    carat: vol * Math.pow(S.mmPerUnit, 3) * 1e-3 * sp.density / 0.2,
  };
  hint('刻面完成', 'good');
  sfx.meet();
  await sleep(500);
  S.ctx.goto('polish', {});
}

function facetPose(n) {
  // 分度：绕 y 轴把刻面方位转到 +x；角度：绕 z 轴把它转到正下方
  const phi = Math.atan2(n.z, n.x);
  const qi = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), phi);
  const n1 = n.clone().applyQuaternion(qi);
  const th = Math.atan2(n1.y, n1.x);
  const qa = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), -Math.PI / 2 - th);
  return qa.multiply(qi);
}

function placeArm() {
  // 夹具杆：从宝石中心沿台面轴（磨亭部时）或底尖方向（磨冠部时）伸出
  const t = S.tiers[Math.min(S.ti, S.tiers.length - 1)];
  const axis = new THREE.Vector3(0, isCrown(t) ? -1 : 1, 0).applyQuaternion(S.gemPivot.quaternion);
  const a = S.gemPivot.position.clone().addScaledVector(axis, 0.75 * GS);
  const b = S.gemPivot.position.clone().addScaledVector(axis, 5.5);
  setRod(S.dop, a, b);
  setRod(S.dopCap, S.gemPivot.position.clone().addScaledVector(axis, 0.45 * GS), a.clone().addScaledVector(axis, 0.05));
}
const _v = new THREE.Vector3(), _q = new THREE.Quaternion(), _up = new THREE.Vector3(0, 1, 0);
function setRod(mesh, a, b) {
  _v.subVectors(b, a);
  const L = _v.length();
  mesh.position.copy(a).addScaledVector(_v, 0.5);
  _q.setFromUnitVectors(_up, _v.normalize());
  mesh.quaternion.copy(_q);
  mesh.scale.set(1, L, 1);
}

const stage = {
  bloom: true,
  async enter(ctx) {
    const q = new URLSearchParams(location.search);
    if (!ctx.session || !ctx.session.fit) ctx.session = debugSession(q.get('s') || 'sapphire', q.get('c') || 'round');
    const sess = ctx.session;
    const B = makeBench(ctx, { cam: [1.1, 3.3, 8.2], look: [0, -0.15, 0], floorY: LAP_Y - 0.9, shadowR: 3.4, keyI: 75, keyPos: [-2.5, 7, 3] });
    S = { ctx, sess, B, scene: B.scene, camera: B.camera, tierErr: {}, ti: 0, off: 0, k: 0, grinding: false, kT: 0, spin: 0 };
    this.scene = B.scene; this.camera = B.camera;
    // 晶体 → 切工坐标系
    const f = sess.fit;
    const M = new THREE.Matrix4().makeTranslation(...f.c).multiply(new THREE.Matrix4().fromArray(f.R)).multiply(new THREE.Matrix4().makeScale(f.s, f.s, f.s));
    const Minv = M.clone().invert();
    const xtal = sess.xtal.map((p) => ({ n: new THREE.Vector3(...p.n), d: p.d, tier: p.tier === 'chip' ? 'chip' : 'xtal' }));
    S.base = transformPlanes(xtal, Minv);
    S.mmPerUnit = f.s * ROUGH_MM;
    const cut = normalizeCut(CUTS[sess.cutId].make());
    S.cut = cut;
    S.tiers = cut.tiers;
    S.tierPlanes = {};
    for (const t of S.tiers) S.tierPlanes[t] = cut.planes.filter((p) => p.tier === t);

    // 宝石
    const rough = sess.rough;
    S.gemPivot = new THREE.Group();
    S.gemPivot.scale.setScalar(GS);
    B.scene.add(S.gemPivot);
    S.gem = new Gem(ctx.env, { species: rough.species, sat: rough.sat, clarity: rough.clarity, seed: rough.seed, planes: S.base });
    S.gem.setClarity(rough.clarity, rough.seed, 1);
    if (rough.rare === 'galaxy') S.gem.setGalaxy(rough.seed, 1);
    if (sess.crack) {
      const n = new THREE.Vector3(...sess.crack.n).transformDirection(Minv);
      const c = new THREE.Vector3(...sess.crack.c).applyMatrix4(Minv);
      S.gem.addCrack(n, c, sess.crack.r / f.s);
      sess.crackLocal = { n: n.toArray(), c: c.toArray(), r: sess.crack.r / f.s };
    }
    S.gem.mat.uniforms.uEdge.value = 0.42;
    S.gemPivot.add(S.gem.group);

    // 八角机：磨盘 + 防溅圈 + 立柱 + 夹具杆
    const lapMap = lapTexture('steel');
    S.lap = new THREE.Mesh(new THREE.CylinderGeometry(2.7, 2.7, 0.1, 96), [
      new THREE.MeshStandardMaterial({ color: 0x2a2c30, metalness: 0.9, roughness: 0.35, envMap: ctx.env.metal }),
      new THREE.MeshStandardMaterial({ map: lapMap, metalness: 0.75, roughness: 0.32, envMap: ctx.env.metal, envMapIntensity: 0.9 }),
      new THREE.MeshStandardMaterial({ color: 0x202226, metalness: 0.9, roughness: 0.4 }),
    ]);
    S.lap.position.set(-1.45, LAP_Y - 0.05, -0.55);
    S.lap.receiveShadow = true;
    B.scene.add(S.lap);
    // 水膜：一层很薄的高光反射
    const water = new THREE.Mesh(new THREE.CircleGeometry(2.65, 96), new THREE.MeshPhysicalMaterial({ color: 0x0b0d10, metalness: 0, roughness: 0.04, transparent: true, opacity: 0.22, envMap: ctx.env.metal, envMapIntensity: 1.6, clearcoat: 1 }));
    water.rotation.x = -Math.PI / 2; water.position.set(-1.45, LAP_Y + 0.004, -0.55); B.scene.add(water);
    const pan = new THREE.Mesh(new THREE.CylinderGeometry(3.25, 3.1, 0.55, 96, 1, true), new THREE.MeshStandardMaterial({ color: 0x15201b, roughness: 0.45, metalness: 0.3, side: THREE.DoubleSide }));
    pan.position.set(-1.45, LAP_Y - 0.18, -0.55); B.scene.add(pan);
    const panRim = new THREE.Mesh(new THREE.TorusGeometry(3.25, 0.05, 10, 120), new THREE.MeshStandardMaterial({ color: 0xc9a66b, metalness: 1, roughness: 0.3, envMap: ctx.env.metal }));
    panRim.rotation.x = Math.PI / 2; panRim.position.set(-1.45, LAP_Y + 0.09, -0.55); B.scene.add(panRim);
    const brass = new THREE.MeshStandardMaterial({ color: 0xc9a66b, metalness: 1, roughness: 0.28, envMap: ctx.env.metal });
    const steel = new THREE.MeshStandardMaterial({ color: 0x9aa0a8, metalness: 1, roughness: 0.25, envMap: ctx.env.metal });
    S.dop = new THREE.Mesh(new THREE.CylinderGeometry(0.045, 0.045, 1, 16), brass); S.dop.castShadow = true; B.scene.add(S.dop);
    S.dopCap = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.05, 1, 20), new THREE.MeshStandardMaterial({ color: 0x3a1a10, roughness: 0.6 })); B.scene.add(S.dopCap); // 粘蜡

    S.slurry = new Puffs(B.scene, { max: 260, size: 0.1, color: 0xbfc4c8, opacity: 0.55, drag: 1.2, gravity: 3.5 });
    S.mist = new Puffs(B.scene, { max: 120, size: 0.6, color: 0xb6bcc2, opacity: 0.12, drag: 2, gravity: -0.2 });
    S.spark = new Puffs(B.scene, { max: 40, size: 0.22, color: 0xfff1d0, additive: true, opacity: 1, drag: 1 });

    // ---------------- UI ----------------
    topbar(ctx, 3);
    S.tierEl = h('div', { class: 'title', style: { top: '52px', display: 'flex', flexDirection: 'column', gap: '4px', fontSize: '12px', color: 'var(--text-2)', letterSpacing: '0.3em' } });
    ctx.ui.append(S.tierEl);
    S.tierEl.style.alignItems = 'center';
    S.gFill = h('div', { class: 'fill' });
    S.gSweet = h('div', { class: 'sweet' });
    S.gMk = h('div', { class: 'mk' });
    S.gLab = h('span', {});
    ctx.ui.append(h('div', { class: 'meter', style: { top: '104px', width: '260px', marginLeft: '-130px' } },
      h('div', { class: 'lab' }, h('span', {}, '距交汇点'), S.gLab), h('div', { class: 'bar' }, S.gFill, S.gSweet, S.gMk)));
    S.hint = h('div', { class: 'hint', style: { bottom: '100px' } });
    ctx.ui.append(S.hint);
    S.caption = h('div', { class: 'caption' });
    ctx.ui.append(S.caption);
    S.nextBtn = h('button', { class: 'btn primary grow', disabled: true, onclick: () => { sfx.click(); nextTier(); } }, '下一层');
    ctx.ui.append(h('div', { class: 'bottombar' }, S.nextBtn));
    const st = S.tierEl; st.style.fontFamily = 'var(--serif)';
    startTier();
    S.gemPivot.quaternion.copy(facetPose(S.tierPlanes[S.tiers[0]][0].n));
    placeArm();
    if (q.get('auto')) this.autoplay(+q.get('auto'));
  },
  // 调试：自动把每层磨到（带一点误差）
  async autoplay(nTiers) {
    await sleep(500);
    for (let i = 0; i < Math.min(nTiers || 99, S.tiers.length); i++) {
      S.off = (Math.random() - 0.5) * 0.012;
      rebuild();
      await nextTier();
      await sleep(80);
    }
    if (S.ti < S.tiers.length) { this.down(); await sleep(1500); }
  },
  down() {
    if (S.busy) return;
    S.grinding = true;
    lap(1, 1);
    buzz(10);
  },
  up() {
    if (!S.grinding) return;
    S.grinding = false;
    lap(0.25, 0);
    if (Math.abs(S.off) <= SWEET && !S.busy) {
      toast(S.ctx.ui, '交汇 · 刚刚好');
      setTimeout(() => { if (!S.grinding) nextTier(); }, 650);
    } else if (S.off < -SWEET) hint('磨过了 · 这层只能这样了', 'warn');
    else if (S.off < FINE) hint('快到了 · 轻点按', 'good');
  },
  update(dt, t) {
    const tier = S.tiers[Math.min(S.ti, S.tiers.length - 1)];
    const tp = S.tierPlanes[tier];
    // 磨盘转
    S.spin += dt * (S.grinding ? 9 : 5);
    S.lap.rotation.y = S.spin;
    // 研磨
    if (S.grinding && S.ti < S.tiers.length && !S.busy) {
      const speed = clamp(S.off * 1.25, 0.028, 0.7);
      const prev = S.off;
      S.off -= speed * dt;
      rebuild();
      updateGauge();
      if (prev > SWEET && S.off <= SWEET) { sfx.meet(); buzz(25); S.met = true; S.spark.emit(S.gemPivot.position.clone().setY(LAP_Y + 0.05), 12, { speed: 1.5, up: 1, life: 0.6 }); hint('交汇了 · 松手！', 'good'); }
      if (prev >= -SWEET && S.off < -SWEET && !S.overWarned) { S.overWarned = true; sfx.over(); buzz(40); hint('磨过了！', 'warn'); }
      if (S.off < FINE) S.nextBtn.disabled = false;
      lap(1, S.off < FINE ? 0.4 : 1);
      // 泥浆飞溅
      const cp = S.gemPivot.position.clone(); cp.y = LAP_Y + 0.03;
      S.slurry.emit(cp, 2, { speed: 2.4, up: 0.8, life: 0.7, dir: new THREE.Vector3(0.3, 0.1, 1), spread: 0.7 });
      if (Math.random() < 0.3) S.mist.emit(cp, 1, { speed: 0.4, up: 0.3, life: 1.6 });
    }
    // 分度：研磨时逐个刻面换位；空闲时慢慢换，便于观察
    S.kT += dt;
    const per = S.grinding ? 0.26 : 1.1;
    if (S.kT > per) { S.kT = 0; S.k = (S.k + 1) % tp.length; if (S.grinding) sfx.click(); }
    const p = tp[S.k];
    const target = facetPose(p.n);
    S.gemPivot.quaternion.slerp(target, 1 - Math.exp(-dt * (S.grinding ? 16 : 5)));
    // 高度：当前刻面贴盘（研磨）/ 抬起
    const dNow = p.d + S.off;
    const nW = p.n.clone().applyQuaternion(S.gemPivot.quaternion);
    const contact = Math.max(0.05, -nW.y) * dNow * GS; // 刻面朝下的程度
    const lift = S.grinding ? 0.0 : 0.22;
    S.gemPivot.position.y += ((LAP_Y + contact + lift) - S.gemPivot.position.y) * (1 - Math.exp(-dt * 10));
    S.gemPivot.position.x = 0; S.gemPivot.position.z = 0;
    if (S.grinding) S.gemPivot.position.x = Math.sin(t * 40) * 0.004;
    placeArm();
    S.gem.update(S.camera);
    S.slurry.update(dt); S.mist.update(dt); S.spark.update(dt);
  },
  resize(w, h) { if (S) S.B.resize(w, h); },
  exit() { lap(0); S.gem.dispose(); },
};
export default stage;
