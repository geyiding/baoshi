// 下矿：一面体素岩壁，点哪儿凿哪儿。矿瘤（原石）藏在岩壁里，露出来后点一下取下。
// 美术目标：矿灯打出的硬影 + 湿岩反光 + 碎石飞溅；露出一角的晶尖在灯下一闪。
import * as THREE from 'three';
import { h, topbar, toast, tween, ease, sleep, clamp, lerp } from '../core/ui.js';
import { Field, surfaceNets, fbm, vnoise } from '../rock/field.js';
import { rockMaterial } from '../rock/rockMaterial.js';
import { Debris, Puffs } from '../core/fx.js';
import { woodTexture } from '../core/tex.js';
import { makeRough, rindColor, rindCss } from '../gem/rough.js';
import { makeJadeRough, RINDS } from '../jade/jadeData.js';
import { boulderMaterial } from '../jade/jadeMat.js';
import { jadeCss } from './market.js';
const roughCss = (r) => (r.kind === 'jade' ? jadeCss(r) : rindCss(r));
import { SPECIES } from '../gem/species.js';
import { sfx, cave, buzz } from '../core/audio.js';

const STAMINA = 26;
let S = null;

function ridge(x, y, s) { return 1 - Math.abs(fbm(x, y, 0.5, 3, s)) * 2; }
function surfZ(x, y) {
  let z = 0.7 * fbm(x * 0.22, y * 0.22, 0.5, 3, 3);                 // 大起伏
  z += 0.32 * ridge(x * 0.55, y * 0.55, 5);                         // 棱脊
  // 层理：一层层向外突出的岩檐，顶光下形成横向的明暗带
  const layer = y * 0.62 + 0.9 * fbm(x * 0.25, y * 0.25, 1.5, 2, 7);
  const f = layer - Math.floor(layer);
  z += 0.28 * Math.pow(f, 3) - 0.12;
  z += 0.1 * fbm(x * 1.4, y * 1.4, 2.5, 3, 9);
  z += 1.3 * Math.pow(clamp((Math.abs(x) - 1.7) / 1.6, 0, 1), 1.5);  // 两侧坑道壁向前弯
  z += 1.1 * Math.pow(clamp((y - 3.4) / 1.8, 0, 1), 1.5);            // 顶
  return Math.min(z, 1.9);
}

function buildWall(seed) {
  const nx = 38, ny = 62, nz = 25, cell = 0.2;
  const field = new Field(nx, ny, nz, cell, new THREE.Vector3(-3.7, -5.6, -2.8));
  const nod = S.nodules;
  field.fill((x, y, z) => {
    let d = (surfZ(x, y) - z) * 2.0 + 0.3 * fbm(x * 0.9, y * 0.9, z * 0.9, 3, seed);
    // 地面：下方是碎石地
    if (y < -4.7) d = Math.min(d, (-4.7 - y) * 2 + (surfZ(x, y) + 1.2 - z));
    for (const n of nod) {
      const dist = Math.hypot(x - n.pos.x, y - n.pos.y, z - n.pos.z);
      if (dist < n.r * 1.6) d = Math.min(d, (dist - n.r * 1.02) * 3);
    }
    // 材质
    let m = 0;
    const v = fbm(x * 0.28 + 3.1, y * 0.28, z * 0.28, 3, seed + 5);
    if (Math.abs(v) < 0.016) m = 1;                                  // 石英脉
    else if (fbm(x * 0.5, y * 0.5, z * 0.5, 2, seed + 8) > 0.36) m = 2; // 铁锈染
    else if (Math.sin(y * 1.1 + fbm(x * 0.3, y * 0.3, z * 0.3, 2, seed) * 3) > 0.9) m = 3; // 暗色岩层
    return { d, m };
  });
  return field;
}

const WALL_COLORS = [[0.25, 0.215, 0.19], [0.52, 0.5, 0.46], [0.36, 0.24, 0.16], [0.12, 0.11, 0.11]];
function wallColor(x, y, z, m) {
  const c = WALL_COLORS[m] || WALL_COLORS[0];
  const k = 0.82 + 0.3 * vnoise(x * 2.1, y * 2.1, z * 2.1, 4);
  const dark = y < -4.6 ? 0.55 : 1;
  return [c[0] * k * dark, c[1] * k * dark, c[2] * k * dark];
}

function noduleMesh(n, env) {
  const g = new THREE.IcosahedronGeometry(n.r, 4);
  const pos = g.getAttribute('position');
  const cols = [];
  const jade = n.rough.kind === 'jade';
  const rc = jade ? RINDS[n.rough.rind].col : rindColor(n.rough);
  const v = new THREE.Vector3();
  for (let i = 0; i < pos.count; i++) {
    v.fromBufferAttribute(pos, i);
    const k = jade ? 1 + 0.09 * fbm(v.x * 1.6, v.y * 1.6, v.z * 1.6, 2, n.rough.seed % 97) : 1 + 0.16 * fbm(v.x * 2.2, v.y * 2.2, v.z * 2.2, 3, n.rough.seed % 97) + 0.05 * vnoise(v.x * 9, v.y * 9, v.z * 9, 3);
    v.multiplyScalar(k);
    pos.setXYZ(i, v.x, v.y, v.z);
    const t = 0.75 + 0.4 * vnoise(v.x * 5, v.y * 5, v.z * 5, 11);
    if (jade) cols.push(1, 1, 1); else cols.push(rc[0] * t, rc[1] * t, rc[2] * t);
  }
  g.setAttribute('color', new THREE.Float32BufferAttribute(cols, 3));
  if (jade) { g.scale(1, 0.82, 0.92); g.setAttribute('aux', new THREE.Float32BufferAttribute(new Float32Array(pos.count), 1)); }
  g.computeVertexNormals();
  const mesh = new THREE.Mesh(g, jade ? boulderMaterial(n.rough) : rockMaterial({ scale: 9, bump: 0.3, rough: 0.6, sparkle: 1.6 }));
  mesh.castShadow = true; mesh.receiveShadow = true;
  const grp = new THREE.Group();
  grp.add(mesh);
  if (jade) {
    grp.position.copy(n.pos);
    const halo = new THREE.Mesh(new THREE.IcosahedronGeometry(n.r * 1.18, 3), new THREE.MeshBasicMaterial({ color: 0xa8e0b0, transparent: true, opacity: 0, side: THREE.BackSide, blending: THREE.AdditiveBlending, depthWrite: false }));
    grp.add(halo);
    return { grp, mesh, halo };
  }
  // 晶尖：露在外皮上的几粒小晶体，暗示里面是什么
  const sp = SPECIES[n.rough.species];
  const tipMat = new THREE.MeshPhysicalMaterial({
    color: new THREE.Color(...sp.tint.map((c) => Math.pow(c, 1.4))), roughness: 0.06, metalness: 0.1, clearcoat: 1, clearcoatRoughness: 0.03,
    envMap: env.metal, envMapIntensity: 2.4, emissive: new THREE.Color(...sp.tint).multiplyScalar(0.04),
  });
  const cnt = 3 + (n.rough.seed % 3);
  for (let i = 0; i < cnt; i++) {
    const tip = new THREE.Mesh(new THREE.OctahedronGeometry(n.r * (0.1 + 0.05 * (i % 2)), 0), tipMat);
    const dir = new THREE.Vector3(Math.sin(i * 2.4 + n.rough.seed) * 0.8, Math.cos(i * 1.7) * 0.6, 0.7 + 0.3 * Math.sin(i)).normalize();
    tip.position.copy(dir).multiplyScalar(n.r * 0.98);
    tip.scale.set(1, 1.9, 1);
    tip.lookAt(dir.clone().multiplyScalar(5));
    tip.rotateX(Math.PI / 2);
    grp.add(tip);
  }
  grp.position.copy(n.pos);
  grp.rotation.set(Math.random() * 0.6, Math.random() * Math.PI, 0);
  // 发现后的描边光
  const halo = new THREE.Mesh(new THREE.IcosahedronGeometry(n.r * 1.18, 3), new THREE.MeshBasicMaterial({ color: 0xe6c995, transparent: true, opacity: 0, side: THREE.BackSide, blending: THREE.AdditiveBlending, depthWrite: false }));
  grp.add(halo);
  return { grp, mesh, halo };
}

function exposure(n) {
  // 前半球采样：采样点外侧是空气就算露出
  let open = 0, tot = 0;
  for (let i = 0; i < 26; i++) {
    const a = (i / 26) * Math.PI * 2 * 2.618, b = Math.acos(1 - (i + 0.5) / 26);
    const dir = new THREE.Vector3(Math.sin(b) * Math.cos(a), Math.sin(b) * Math.sin(a), Math.cos(b));
    const p = n.pos.clone().addScaledVector(dir, n.r * 1.25);
    tot++;
    if (S.field.sample(p.x, p.y, p.z) <= 0) open++;
  }
  return open / tot;
}

function remesh() {
  const g = surfaceNets(S.field, wallColor, { ao: 0.85, aoR: 0.7 });
  S.wall.geometry.dispose();
  S.wall.geometry = g;
}

function haulUI() {
  S.haulEl.innerHTML = '';
  for (let i = 0; i < 4; i++) {
    const r = S.haul[i];
    S.haulEl.append(h('div', { class: 'slot' + (r ? ' full' : ''), style: r ? { '--rc': roughCss(r) } : {} }));
  }
  S.doneBtn.disabled = S.haul.length === 0;
  S.doneBtn.classList.toggle('pulse', S.haul.length > 0 && S.stamina <= 6);
}

function setStamina(v) {
  S.stamina = v;
  S.staminaFill.style.width = (v / STAMINA * 100) + '%';
  S.staminaLab.textContent = `${v} / ${STAMINA}`;
}

function hint(t, cls = '') { S.hint.className = 'hint ' + cls; S.hint.innerHTML = t; }

const ray = new THREE.Raycaster();
function pick(p) {
  ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
  // 先看矿瘤
  const live = S.nodules.filter((n) => !n.taken);
  const hitsN = ray.intersectObjects(live.map((n) => n.vis.mesh), false);
  const hitW = ray.intersectObject(S.wall, false)[0];
  if (hitsN.length && (!hitW || hitsN[0].distance <= hitW.distance + 0.05)) {
    const n = live.find((x) => x.vis.mesh === hitsN[0].object);
    return { nodule: n, point: hitsN[0].point };
  }
  if (hitW) return { wall: true, point: hitW.point, normal: hitW.face ? hitW.face.normal.clone() : new THREE.Vector3(0, 0, 1) };
  return null;
}

async function collect(n) {
  if (S.haul.length >= 4) { toast(S.ctx.ui, '矿篓满了', true); return; }
  n.taken = true;
  sfx.pop(); buzz(18);
  S.haul.push(n.rough);
  const start = n.vis.grp.position.clone();
  const to = new THREE.Vector3(-1.2 + S.haul.length * 0.6, -4.2, 8.5);
  S.dust.emit(start, 12, { speed: 1.2, up: 0.2, life: 1.5 });
  await tween(0.7, (k) => {
    n.vis.grp.position.lerpVectors(start, to, k);
    n.vis.grp.position.y += Math.sin(k * Math.PI) * 1.2;
    n.vis.grp.scale.setScalar(1 - k * 0.6);
    n.vis.grp.rotation.y += 0.08;
  }, ease.inOut);
  S.scene.remove(n.vis.grp);
  haulUI();
  toast(S.ctx.ui, `收下一块原石（${S.haul.length}/4）`);
}

function strike(hit) {
  if (S.stamina <= 0) { hint('镐使不动了，收工吧', 'warn'); return; }
  setStamina(S.stamina - 1);
  const p = hit.point;
  const n = hit.normal.lengthSq() > 0 ? hit.normal : new THREE.Vector3(0, 0, 1);
  const c = p.clone().addScaledVector(n, -0.22);
  const removed = S.field.carve(c, 0.62 + Math.random() * 0.16, 1, (S.seed++ % 89));
  remesh();
  S.lampTarget.copy(p);
  sfx.pick(); buzz(14);
  S.shake = 0.12;
  S.debris.burst(p.clone().addScaledVector(n, 0.15), 6 + Math.min(10, Math.round(removed * 0.6)), { speed: 2.6, up: 2.5, dir: n, color: 0x8a7d70 });
  S.dust.emit(p.clone().addScaledVector(n, 0.2), 14, { speed: 0.9, up: 0.25, life: 2.2, dir: n, spread: 1.5 });
  // 碰到矿瘤外壳：叮的一声 + 火星
  let near = null;
  for (const nd of S.nodules) if (!nd.taken && p.distanceTo(nd.pos) < nd.r + 0.45) near = nd;
  if (near) { sfx.tink(); S.sparks.emit(p, 14, { speed: 4, up: 0.5, life: 0.5, dir: n, spread: 1.4 }); }
  // 更新露出度
  for (const nd of S.nodules) {
    if (nd.taken) continue;
    nd.exp = exposure(nd);
    if (!nd.found && nd.exp >= 0.34) {
      nd.found = true;
      setTimeout(() => { sfx.sparkle(); toast(S.ctx.ui, '发现矿瘤！点它取下'); }, 260);
    }
  }
  if (S.stamina === 0) hint(S.haul.length ? '镐使不动了 · 收工开石' : '镐使不动了 · 再挖挖露出的矿瘤', 'warn');
  else if (S.stamina <= 6) hint(`还能挖 ${S.stamina} 镐`, 'warn');
  else hint('点岩壁下镐 · 露出的矿瘤点一下取下');
}

function finishTrip() {
  const ctx = S.ctx;
  const st = ctx.store.state;
  st.trips = (st.trips || 0) + 1;
  st.haul = [...(st.haul || []), ...S.haul].slice(-8);
  ctx.store.save();
  chooseRough(ctx);
}

export function chooseRough(ctx, back = 'cabinet') {
  const st = ctx.store.state;
  const mask = h('div', { class: 'modal-mask' });
  const box = h('div', { class: 'modal', style: { background: 'rgba(22,17,16,0.97)', color: 'var(--text)', border: '1px solid var(--line-2)' } },
    h('h3', {}, '挑一块开石'),
    h('p', { style: { color: 'var(--text-2)' } }, '外皮只说三分话。大的不一定好，好的不一定大。'),
  );
  const grid = h('div', { class: 'grid4', style: { gridTemplateColumns: 'repeat(4, 1fr)' } });
  st.haul.forEach((r, i) => {
    const jade = r.kind === 'jade';
    const sizeW = jade ? (r.lump > 1.17 ? '大' : r.lump > 1.08 ? '中' : '小') : r.lump > 1.22 ? '大' : r.lump > 1.1 ? '中' : '小';
    grid.append(h('div', { class: 'card', onclick: () => {
      sfx.click();
      st.haul.splice(i, 1); ctx.store.save();
      mask.remove();
      ctx.goto(jade ? 'jadecut' : 'strip', { rough: r });
    } }, h('div', { class: 'sw', style: { background: roughCss(r), borderRadius: jade ? '52% 46% 50% 44% / 50% 54% 46% 50%' : '50%' } }), h('div', { class: 'nm' }, sizeW + '块'), h('div', { class: 'ds' }, jade ? '翡翠' : '宝石')));
  });
  box.append(grid);
  box.append(h('div', { class: 'acts' }, h('button', { class: 'btn', style: { color: 'var(--text)', borderColor: 'var(--line-2)' }, onclick: () => { mask.remove(); ctx.goto(back); } }, '先放着')));
  mask.append(box);
  ctx.ui.append(mask);
}

const stage = {
  bloom: true,
  async enter(ctx) {
    const seed = ((Date.now() / 1000) | 0) ^ ((Math.random() * 1e9) | 0);
    S = { ctx, seed: seed % 1000, haul: [], stamina: STAMINA, shake: 0, lampTarget: new THREE.Vector3(0, 0, 0), lampNow: new THREE.Vector3(0, 0.5, 0), t: 0, nodules: [] };
    const scene = new THREE.Scene();
    scene.background = new THREE.Color(0x030202);
    scene.fog = new THREE.Fog(0x050403, 10, 22);
    const camera = new THREE.PerspectiveCamera(50, ctx.w / ctx.h, 0.1, 60);
    camera.position.set(0, 0.2, 11);
    camera.lookAt(0, -0.2, 0);
    S.scene = scene; S.camera = camera; this.scene = scene; this.camera = camera;

    // 矿瘤：保证有一颗很浅、靠中间
    const placed = [];
    const nCount = 5;
    for (let i = 0; i < nCount; i++) {
      let pos;
      for (let tries = 0; tries < 40; tries++) {
        const x = i === 0 ? (Math.random() - 0.5) * 1.6 : (Math.random() - 0.5) * 3.6;
        const y = i === 0 ? -0.5 + Math.random() * 1.5 : -3.6 + Math.random() * 7.2;
        const r = 0.48 + Math.random() * 0.18;
        const depth = i === 0 ? 0.05 : 0.2 + Math.random() * 0.8;
        pos = new THREE.Vector3(x, y, surfZ(x, y) - r - depth);
        if (placed.every((q) => q.pos.distanceTo(pos) > q.r + r + 0.5)) { placed.push({ pos, r }); break; }
      }
    }
    placed.forEach((p, i) => {
      const rs = ((seed * 31 + i * 7919) >>> 0) || 1;
      // 三成是翡翠砾石（老场口的"水石"），其余是宝石矿瘤
      const rough = i === 1 || (i > 1 && (rs % 10) < 3) ? makeJadeRough(rs) : makeRough(rs);
      S.nodules.push({ pos: p.pos, r: p.r * (0.92 + rough.lump * 0.1), rough, exp: 0, found: false, taken: false });
    });

    S.field = buildWall(S.seed);
    const wallMat = rockMaterial({ scale: 3.2, bump: 0.6, rough: 0.78, wet: 0.75, sparkle: 0.35 });
    S.wall = new THREE.Mesh(new THREE.BufferGeometry(), wallMat);
    S.wall.castShadow = true; S.wall.receiveShadow = true;
    scene.add(S.wall);
    remesh();

    for (const n of S.nodules) { n.vis = noduleMesh(n, ctx.env); scene.add(n.vis.grp); n.exp = exposure(n); }

    // 木支架：贴着岩壁的一副门框，压住画面两侧
    const wood = new THREE.MeshStandardMaterial({ map: woodTexture('#3a2617', [1, 3]), roughness: 0.85 });
    const postGeo = new THREE.BoxGeometry(0.5, 11, 0.5);
    for (const sx of [-1, 1]) {
      const post = new THREE.Mesh(postGeo, wood);
      post.position.set(sx * 2.15, -0.3, 1.9);
      post.rotation.z = sx * 0.035;
      post.castShadow = true; post.receiveShadow = true;
      scene.add(post);
    }
    const cap = new THREE.Mesh(new THREE.BoxGeometry(5.2, 0.55, 0.6), wood);
    cap.position.set(0, 4.25, 1.9); cap.rotation.z = 0.02; cap.castShadow = true; cap.receiveShadow = true;
    scene.add(cap);

    // 灯：钉在横梁上的马灯（暖、闪）+ 右上方的头灯（掠射，照出岩檐的明暗）
    scene.add(new THREE.HemisphereLight(0x6d625a, 0x0a0706, 0.06));
    const lantern = new THREE.PointLight(0xffa860, 9, 12, 1.6);
    lantern.position.set(-1.3, 3.0, 2.2);
    scene.add(lantern);
    const glass = new THREE.Mesh(new THREE.CylinderGeometry(0.09, 0.09, 0.22, 16), new THREE.MeshBasicMaterial({ color: new THREE.Color(0xff9a40).multiplyScalar(2.5) }));
    glass.position.copy(lantern.position); scene.add(glass);
    const brass = new THREE.MeshStandardMaterial({ color: 0x3a2c1c, metalness: 0.8, roughness: 0.4 });
    for (const dy of [-0.18, 0.18]) { const c = new THREE.Mesh(new THREE.CylinderGeometry(0.11, 0.12, 0.05, 16), brass); c.position.copy(lantern.position); c.position.y += dy * 0.7; scene.add(c); }
    const hook = new THREE.Mesh(new THREE.CylinderGeometry(0.015, 0.015, 0.55, 6), brass);
    hook.position.set(-1.3, 3.45, 2.2); scene.add(hook);
    const head = new THREE.SpotLight(0xfff1de, 48, 30, 0.36, 0.9, 1.3);
    head.position.set(2.6, 3.6, 9.2);
    head.castShadow = true;
    head.shadow.mapSize.set(1024, 1024);
    head.shadow.bias = -0.0005; head.shadow.normalBias = 0.05;
    head.shadow.camera.near = 4; head.shadow.camera.far = 20;
    scene.add(head); scene.add(head.target);
    const fill = new THREE.DirectionalLight(0x5f7590, 0.25);
    fill.position.set(-3, -2, 6); scene.add(fill);
    S.head = head; S.lantern = lantern;

    S.debris = new Debris(scene, { max: 90, size: 0.09, floorY: -4.75, color: 0x7a6d62 });
    S.dust = new Puffs(scene, { max: 220, size: 0.9, color: 0x9d8e7e, opacity: 0.35, drag: 1.4, gravity: -0.05 });
    S.sparks = new Puffs(scene, { max: 80, size: 0.18, color: 0xffc27a, additive: true, opacity: 1, drag: 2.5, gravity: 4 });
    S.motes = new Puffs(scene, { max: 40, size: 0.12, color: 0xe8c9a0, opacity: 0.3, drag: 0.2, additive: true });

    // ---------------- UI ----------------
    ctx.ui.append(h('div', { class: 'vignette' }));
    topbar(ctx, 0);
    const title = h('div', { class: 'title', style: { top: '52px' } }, h('div', { class: 'k' }, `深岩矿洞 · 第 ${(ctx.store.state.trips || 0) + 1} 趟`));
    ctx.ui.append(title);
    S.staminaFill = h('div', { class: 'fill', style: { width: '100%' } });
    S.staminaLab = h('span', {}, '');
    ctx.ui.append(h('div', { class: 'meter', style: { top: '82px' } }, h('div', { class: 'lab' }, h('span', {}, '体力'), S.staminaLab), h('div', { class: 'bar' }, S.staminaFill)));
    S.hint = h('div', { class: 'hint', style: { bottom: '150px' } });
    ctx.ui.append(S.hint);
    S.haulEl = h('div', { class: 'haul', style: { bottom: '92px' } });
    ctx.ui.append(S.haulEl);
    S.doneBtn = h('button', { class: 'btn primary grow', onclick: () => { sfx.click(); finishTrip(); } }, '收工开石');
    ctx.ui.append(h('div', { class: 'bottombar' }, h('button', { class: 'btn', onclick: () => { sfx.click(); ctx.goto('cabinet'); } }, '回店'), S.doneBtn));
    setStamina(STAMINA);
    haulUI();
    hint('点岩壁下镐 · 露出的矿瘤点一下取下');
    cave(1);
    if (new URLSearchParams(location.search).get('auto')) this.autoplay();
  },
  // 调试：自动挖几镐
  async autoplay() {
    for (let i = 0; i < 8; i++) {
      const n = S.nodules[0];
      const p = n.pos.clone(); p.z += 1.2; p.x += (Math.random() - 0.5) * 0.6; p.y += (Math.random() - 0.5) * 0.6;
      const v = p.clone().project(S.camera);
      this.down({ x: 0, y: 0, nx: v.x, ny: v.y });
      this.up({ x: 0, y: 0, nx: v.x, ny: v.y });
      await sleep(250);
    }
  },
  down(p) { S.downP = p; S.downT = performance.now(); },
  move() { },
  up(p) {
    if (!S.downP) return;
    const moved = Math.hypot((p.nx - S.downP.nx) * S.ctx.w, (p.ny - S.downP.ny) * S.ctx.h) / 2;
    S.downP = null;
    if (moved > 18) return;
    const hit = pick(p);
    if (!hit) return;
    if (hit.nodule) {
      if (hit.nodule.exp >= 0.34) collect(hit.nodule);
      else { strike({ point: hit.point, normal: new THREE.Vector3(0, 0, 1) }); }
      return;
    }
    strike(hit);
  },
  update(dt, t) {
    S.t += dt;
    // 灯
    S.lampNow.lerp(S.lampTarget, 1 - Math.exp(-dt * 4));
    S.head.target.position.copy(S.lampNow);
    S.lantern.intensity = 9 + Math.sin(t * 13) * 0.5 + Math.sin(t * 7.3) * 0.7 + (Math.random() - 0.5) * 0.7;
    // 震屏
    if (S.shake > 0) {
      S.shake = Math.max(0, S.shake - dt);
      const k = S.shake * 0.5;
      S.camera.position.set(Math.sin(t * 90) * k * 0.3, 0.2 + Math.cos(t * 77) * k * 0.3, 11);
    } else S.camera.position.set(Math.sin(t * 0.3) * 0.05, 0.2 + Math.sin(t * 0.21) * 0.04, 11);
    S.camera.lookAt(0, -0.2, 0);
    // 发现的矿瘤描边呼吸
    for (const n of S.nodules) {
      if (n.taken) continue;
      const target = n.found ? 0.16 + 0.1 * Math.sin(t * 3 + n.pos.x) : 0;
      n.vis.halo.material.opacity += (target - n.vis.halo.material.opacity) * Math.min(1, dt * 4);
    }
    if (Math.random() < dt * 2.5) S.motes.emit(new THREE.Vector3((Math.random() - 0.5) * 5, (Math.random() - 0.5) * 7, 1 + Math.random() * 6), 1, { speed: 0.06, up: 0.02, life: 6 });
    if (Math.random() < dt * 0.25) sfx.drip();
    S.debris.update(dt); S.dust.update(dt); S.sparks.update(dt); S.motes.update(dt);
  },
  resize(w, h) { if (S) { S.camera.aspect = w / h; S.camera.updateProjectionMatrix(); } },
  exit() {
    S.scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); });
  },
};
export default stage;
