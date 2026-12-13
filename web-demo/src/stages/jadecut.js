// 翡翠开石（赌石）：看皮（松花 / 蟒带）→ 擦窗 → 打灯看种水 → 一刀切开："一刀穷，一刀富"。
// 切面上的每一丝绿都来自同一个料性场，后面取料、成品、鉴定用的都是它。
import * as THREE from 'three';
import { h, topbar, toast, tween, ease, sleep, clamp, fmtMoney, JADE_STEPS } from '../core/ui.js';
import { Field, surfaceNets, fbm } from '../rock/field.js';
import { Debris, Puffs } from '../core/fx.js';
import { makeJadeRough, sampleStats, zhongWord, colorWord, RINDS, judgeJade, HUES } from '../jade/jadeData.js';
import { boulderMaterial } from '../jade/jadeMat.js';
import { buildBoulderField, meshBoulder as meshField } from '../jade/boulder.js';
import { bestPlacements } from '../jade/pick.js';
export { buildBoulderField };
import { sfx, buzz, rub, lap } from '../core/audio.js';
import { makeBench, Turn } from './bench.js';

let S = null;

const ICONS = {
  window: '<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M5 27l10-10"/><circle cx="20" cy="12" r="5" fill="currentColor" fill-opacity=".18"/><path d="M17 9l6 6M20 7v10M15 12h10"/></svg>',
  torch: '<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><path d="M6 22l8-8 4 4-8 8z" fill="currentColor" fill-opacity=".18"/><path d="M18 14l6-6M20 6l6 6M24 4l1 1M27 8l1 1M22 2l1 1"/></svg>',
  saw: '<svg viewBox="0 0 32 32" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round"><circle cx="16" cy="16" r="10" fill="currentColor" fill-opacity=".12"/><circle cx="16" cy="16" r="2"/><path d="M16 4l2 3M28 16l-3 2M16 28l-2-3M4 16l3-2M24.5 7.5l-1 3.4M24.5 24.5l-3.4-1M7.5 24.5l1-3.4M7.5 7.5l3.4 1"/></svg>',
};

function hint(t, cls = '') { S.hint.className = 'hint ' + cls; S.hint.innerHTML = t; }

function setTool(k) {
  S.tool = k;
  for (const [kk, el] of Object.entries(S.toolEls)) el.classList.toggle('on', kk === k);
  hint(k === 'window' ? '在皮上来回擦 · 开个窗看看' : k === 'torch' ? '按住石头 · 打灯看种水<small>光晕越大越亮，种越老</small>' : '在屏幕上划一条线 · 沿线下刀<small>只有一刀</small>');
}

const ray = new THREE.Raycaster();
function hitBoulder(p) {
  ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
  const hit = ray.intersectObject(S.mesh, false)[0];
  if (!hit) return null;
  const lp = S.inner.worldToLocal(hit.point.clone());
  return { point: hit.point, lp, ln: hit.face.normal.clone() };
}

function grindWindow(hit) {
  const c = hit.lp.clone().addScaledVector(hit.ln, -0.03);
  S.field.carve(c, 0.15, 0.3, (S.n++ % 50));
  S.dirty = true;
  const wn = hit.ln.clone().transformDirection(S.inner.matrixWorld);
  S.dust.emit(hit.point, 2, { speed: 0.7, up: 0.2, life: 1.1, dir: wn });
  if (Math.random() < 0.3) S.water.emit(hit.point, 2, { speed: 1.5, up: 0.4, life: 0.6, dir: wn });
}

// 屏幕上的一条线 → 毛料空间里的切割平面
function planeFromLine(a, b) {
  const P = (p) => {
    ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
    const pl = new THREE.Plane().setFromNormalAndCoplanarPoint(S.camera.getWorldDirection(new THREE.Vector3()).negate(), S.spin.position);
    const out = new THREE.Vector3(); ray.ray.intersectPlane(pl, out); return out;
  };
  const A = P(a), B = P(b);
  const mid = A.clone().add(B).multiplyScalar(0.5);
  const L = B.clone().sub(A).normalize();
  const Vd = mid.clone().sub(S.camera.position).normalize();
  const nW = new THREE.Vector3().crossVectors(L, Vd).normalize();
  const q = S.inner.getWorldQuaternion(new THREE.Quaternion()).invert();
  const n = nW.clone().applyQuaternion(q);
  const mL = S.inner.worldToLocal(mid.clone());
  return { n, d: n.dot(mL), nW, mid, L };
}

async function doCut(cp) {
  if (Math.abs(cp.d) > S.field.R0 * 0.75) { toast(S.ctx.ui, '没切到石头', true); return; }
  S.cutting = true;
  S.toolsEl.style.display = 'none';
  hint('');
  S.turn.auto = 0;
  // 锯片：钢盘，平面 = 切割面
  const blade = new THREE.Mesh(new THREE.CylinderGeometry(2.2, 2.2, 0.025, 96), new THREE.MeshStandardMaterial({ color: 0xb8bcc4, metalness: 1, roughness: 0.22, envMap: S.ctx.env.metal }));
  const hub = new THREE.Mesh(new THREE.CylinderGeometry(0.4, 0.4, 0.08, 32), new THREE.MeshStandardMaterial({ color: 0x2a2a2e, metalness: 0.8, roughness: 0.4 }));
  const saw = new THREE.Group(); saw.add(blade, hub);
  S.inner.add(saw);
  saw.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), cp.n);
  const inPlane = new THREE.Vector3(0, 1, 0).applyQuaternion(S.inner.getWorldQuaternion(new THREE.Quaternion()).invert());
  const along = inPlane.sub(cp.n.clone().multiplyScalar(inPlane.dot(cp.n))).normalize();
  const base = cp.n.clone().multiplyScalar(cp.d);
  lap(1, 1); buzz(30);
  await tween(2.4, (k) => {
    saw.position.copy(base).addScaledVector(along, 3.6 - k * 3.6);
    blade.rotation.y += 0.5;
    const contact = base.clone().addScaledVector(along, 1.4 - k * 2.4);
    if (k > 0.1 && k < 0.95) {
      const wp = S.inner.localToWorld(contact.clone());
      S.sparks.emit(wp, 2, { speed: 3, up: 0.6, life: 0.4 });
      S.water.emit(wp, 3, { speed: 2.2, up: 1, life: 0.7 });
    }
  }, ease.linear);
  lap(0);
  sfx.crack(); buzz(60);
  S.inner.remove(saw);
  // 分成两半
  const fA = S.field.clone(); fA.clipPlane(cp.n, cp.d, true); fA.depth = S.field.depth; fA.R0 = S.field.R0;
  const fB = S.field.clone(); fB.clipPlane(cp.n, cp.d, false); fB.depth = S.field.depth; fB.R0 = S.field.R0;
  S.halfA = new THREE.Mesh(meshField(fA), S.mat); S.halfB = new THREE.Mesh(meshField(fB), S.mat);
  for (const m of [S.halfA, S.halfB]) { m.castShadow = true; m.receiveShadow = true; S.inner.add(m); }
  S.mesh.visible = false;
  S.ctx.session.cut = { n: cp.n.toArray(), d: cp.d };
  S.ctx.session.fieldB = fB;
  // 两半掰开，切面转向镜头：外层 Turn 回正，内层把 B 的切面（-n）转向相机
  const T = S.turn, y0 = T.yaw, p0 = T.pitch, y1 = 0, p1 = 0.12;
  T.vy = 0; T.vp = 0;
  const spinEnd = new THREE.Quaternion().setFromEuler(new THREE.Euler(p1, y1, 0, 'XYZ'));
  const camDir = S.camera.position.clone().sub(S.spin.position).normalize().applyQuaternion(spinEnd.clone().invert());
  const camDirTilt = camDir.clone().add(new THREE.Vector3(0.18, 0.12, 0)).normalize(); // 微侧一点，看得出厚度
  const qi1 = new THREE.Quaternion().setFromUnitVectors(cp.n.clone().negate(), camDirTilt);
  const qi0 = S.inner.quaternion.clone();
  S.splitting = true;
  const c0 = S.camera.position.clone(), c1 = new THREE.Vector3(0, 1.1, 7.4), L0 = new THREE.Vector3(0, 0.15, 0), L1 = new THREE.Vector3(0, 0.02, 0);
  await tween(1.6, (k) => {
    S.camera.position.lerpVectors(c0, c1, k); S.camera.lookAt(L0.clone().lerp(L1, k));
    T.yaw = y0 + (y1 - y0) * k; T.pitch = p0 + (p1 - p0) * k;
    S.inner.quaternion.slerpQuaternions(qi0, qi1, k);
    S.halfA.position.copy(cp.n).multiplyScalar(k * 1.6);
    S.halfA.visible = k < 0.6;
  }, ease.inOut);
  S.splitting = false;
  S.halfA.visible = false;
  verdict(cp);
}

function faceStats(cp) {
  // 在切面上撒点（只取石头内部）
  const n = cp.n;
  const t1 = new THREE.Vector3(1, 0, 0); if (Math.abs(n.x) > 0.8) t1.set(0, 1, 0);
  const u = t1.sub(n.clone().multiplyScalar(t1.dot(n))).normalize(), v = new THREE.Vector3().crossVectors(n, u);
  const pts = [];
  const c = n.clone().multiplyScalar(cp.d);
  for (let i = -14; i <= 14; i++) for (let j = -14; j <= 14; j++) {
    const p = c.clone().addScaledVector(u, i * 0.09).addScaledVector(v, j * 0.09);
    if (S.field.sample(p.x, p.y, p.z) > 0.15) pts.push([p.x, p.y, p.z]);
  }
  return sampleStats(S.rough, pts);
}

async function verdict(cp) {
  const st = faceStats(cp);
  const r = S.rough;
  // 切开估：这半块料上，三种成品各自最值钱的摆法里取最高（和取料界面的标价同一套算法）
  const best = bestPlacements(r, S.ctx.session.fieldB, { n: cp.n.clone(), d: cp.d });
  S.ctx.session.best = best;
  const est = Math.max(0, ...Object.values(best).map((b) => (b.e.fit > 0.985 ? b.e.value : 0)));
  const ratio = est / Math.max(1, r.ask);
  const word = ratio > 2.2 ? '大涨' : ratio > 1.15 ? '涨了' : ratio > 0.6 ? '平' : '垮了';
  S.ctx.session.verdict = { word, est };
  sfx[ratio > 1.15 ? 'reveal' : 'over']();
  const big = h('div', { class: 'unique-banner', style: { top: '19%', fontSize: '64px', color: ratio > 1.15 ? '#f6e6c4' : '#b9aea0', textShadow: ratio > 1.15 ? '0 0 30px rgba(140,230,160,0.55), 0 0 80px rgba(40,140,80,0.5)' : '0 0 20px rgba(0,0,0,0.8)' } }, word);
  S.ctx.ui.append(big);
  requestAnimationFrame(() => { big.style.animation = 'uniq 2.4s ease forwards'; });
  await sleep(1500);
  const info = h('div', { class: 'species-reveal' },
    h('div', { class: 'nm', style: { fontSize: '26px' } }, `${zhongWord(r.zhong)} · ${colorWord(r.hue, st.green * 0.6 + st.gmax * 0.4)}`),
    h('div', { class: 'ds' }, `棉${st.cotton < 0.06 ? '少' : st.cotton < 0.18 ? '中' : '多'} · 看皮估 ${fmtMoney(r.ask)} 金 · 切开估 ${fmtMoney(est)} 金`),
  );
  info.style.top = '15%';
  S.ctx.ui.append(info);
  requestAnimationFrame(() => info.classList.add('on'));
  S.bottom.innerHTML = '';
  S.bottom.append(h('button', { class: 'btn primary grow pulse', onclick: () => { sfx.click(); S.ctx.goto('jadeplan', {}); } }, '取料'));
}

const stage = {
  bloom: true,
  async enter(ctx, data = {}) {
    const q = new URLSearchParams(location.search);
    let rough = data.rough;
    if (!rough || rough.kind !== 'jade') rough = makeJadeRough(+(q.get('seed') || ((Date.now() / 1000) | 0) % 100000), q.get('jz') ? { zhong: +q.get('jz'), colorAmt: +(q.get('jc') || 0.6), hue: q.get('jh') || 'green' } : {});
    ctx.session = { jade: rough };
    const B = makeBench(ctx, { cam: [0, 2.1, 9.6], look: [0, 0.15, 0], floorY: -1.25, shadowR: 1.7, keyI: 60 });
    S = { ctx, rough, B, scene: B.scene, camera: B.camera, tool: 'window', n: 1, torchUses: 3, dim: 0, dimT: 0 };
    this.scene = B.scene; this.camera = B.camera;
    S.field = buildBoulderField(rough);
    S.mat = boulderMaterial(rough);
    S.spin = new THREE.Group(); S.spin.position.y = 0.05;
    S.inner = new THREE.Group(); S.spin.add(S.inner);
    B.scene.add(S.spin);
    S.mesh = new THREE.Mesh(meshField(S.field), S.mat);
    S.mesh.castShadow = true; S.mesh.receiveShadow = true;
    S.inner.add(S.mesh);
    S.turn = new Turn(S.spin, { yaw: 0.4, pitch: 0.2 });
    S.dust = new Puffs(B.scene, { max: 160, size: 0.35, color: 0xb8ab98, opacity: 0.3, drag: 1.6, gravity: -0.03 });
    S.water = new Puffs(B.scene, { max: 200, size: 0.1, color: 0xd8e2ea, opacity: 0.6, drag: 1, gravity: 4 });
    S.sparks = new Puffs(B.scene, { max: 80, size: 0.14, color: 0xffd9a0, additive: true, opacity: 1, drag: 2, gravity: 3 });
    S.torchLight = new THREE.PointLight(0xfff4e0, 0, 2.5, 1.5);
    B.scene.add(S.torchLight);

    // ---------------- UI ----------------
    topbar(ctx, 1, JADE_STEPS);
    const R = RINDS[rough.rind];
    const tags = [R.name, rough.songhua ? '有松花' : null, rough.mang ? '有蟒带' : null].filter(Boolean).join(' · ');
    ctx.ui.append(h('div', { class: 'title', style: { top: '50px' } }, h('div', { class: 'k' }, '翡翠毛料'), h('div', { class: 'sub', style: { marginTop: '6px' } }, tags)));
    S.hint = h('div', { class: 'hint', style: { bottom: '196px' } });
    ctx.ui.append(S.hint);
    S.lineSvg = h('div', { style: { position: 'absolute', inset: '0', pointerEvents: 'none' }, html: '<svg width="100%" height="100%" style="position:absolute;inset:0"><line x1="0" y1="0" x2="0" y2="0" stroke="#ff5a4a" stroke-width="2" stroke-dasharray="6 5" opacity="0"/></svg>' });
    ctx.ui.append(S.lineSvg);
    S.toolEls = {};
    S.toolsEl = h('div', { class: 'tools', style: { bottom: '92px' } });
    for (const [k, name, sub] of [['window', '擦窗', '磨掉一点皮'], ['torch', '打灯', '余 3'], ['saw', '切石', '一刀定生死']]) {
      const el = h('div', { class: 'tool', onclick: () => { sfx.click(); if (k === 'torch' && S.torchUses <= 0) return; setTool(k); } }, h('span', { html: ICONS[k] }), h('span', {}, name), h('span', { class: 'cnt' }, sub));
      S.toolEls[k] = el; S.toolsEl.append(el);
    }
    ctx.ui.append(S.toolsEl);
    S.bottom = h('div', { class: 'bottombar' }, h('button', { class: 'btn', onclick: () => { sfx.click(); ctx.goto('cabinet'); } }, '先不切'));
    ctx.ui.append(S.bottom);
    setTool('window');
    if (q.get('auto')) this.autoplay(q.get('auto'));
  },
  async autoplay(mode) {
    await sleep(500);
    // 擦一个窗
    for (let i = 0; i < 30; i++) { grindWindow({ lp: new THREE.Vector3(0.15 + Math.sin(i) * 0.08, 0.2 + Math.cos(i * 1.3) * 0.08, 0.95), ln: new THREE.Vector3(0, 0, 1), point: new THREE.Vector3() }); }
    S.mesh.geometry.dispose(); S.mesh.geometry = meshField(S.field); S.dirty = false;
    if (mode === 'torch' || mode === 'torchrind') {
      const lp = mode === 'torch' ? new THREE.Vector3(0.15, 0.2, 0.9) : new THREE.Vector3(-0.35, 0.3, 0.86);
      S.mat.userData.u.uTorch.value.set(lp.x, lp.y, lp.z, 1); S.dimT = 1; return;
    }
    if (mode === 'cut') { await sleep(300); doCut({ n: new THREE.Vector3(0.15, 0.05, 1).normalize(), d: 0.05 }); }
  },
  down(p) {
    if (S.cutting) return;
    S.down = p; S.last = p; S.moved = 0;
    const hit = hitBoulder(p);
    if (S.tool === 'saw') { S.mode = 'line'; return; }
    if (S.tool === 'torch' && hit) {
      S.mode = 'torch'; S.torchUses--;
      S.toolEls.torch.querySelector('.cnt').textContent = `余 ${S.torchUses}`;
      S.mat.userData.u.uTorch.value.set(hit.lp.x, hit.lp.y, hit.lp.z, 1);
      S.torchLight.position.copy(hit.point).add(S.camera.position.clone().sub(hit.point).normalize().multiplyScalar(0.2));
      S.torchLight.intensity = 2; S.dimT = 1;
      sfx.click();
      return;
    }
    if (S.tool === 'window' && hit) { S.mode = 'grind'; rub(0.7, 1.4); return; }
    S.mode = 'turn'; S.turn.start();
  },
  move(p) {
    if (!S.down) return;
    const dx = p.x - S.last.x, dy = p.y - S.last.y;
    S.moved += Math.hypot(dx, dy); S.last = p;
    if (S.mode === 'turn') S.turn.move(dx, dy);
    else if (S.mode === 'grind') {
      const now = performance.now();
      if (!S.lastG || now - S.lastG > 40) { S.lastG = now; const hit = hitBoulder(p); if (hit) grindWindow(hit); }
    } else if (S.mode === 'line') {
      const ln = S.lineSvg.querySelector('line');
      ln.setAttribute('x1', S.down.x); ln.setAttribute('y1', S.down.y); ln.setAttribute('x2', p.x); ln.setAttribute('y2', p.y); ln.setAttribute('opacity', 0.9);
    } else if (S.mode === 'torch') {
      const hit = hitBoulder(p);
      if (hit) { S.mat.userData.u.uTorch.value.set(hit.lp.x, hit.lp.y, hit.lp.z, 1); S.torchLight.position.copy(hit.point).add(S.camera.position.clone().sub(hit.point).normalize().multiplyScalar(0.2)); }
    }
  },
  up(p) {
    if (!S.down) return;
    if (S.mode === 'turn') S.turn.end();
    if (S.mode === 'grind') { rub(0); }
    if (S.mode === 'torch') {
      S.mat.userData.u.uTorch.value.w = 0; S.torchLight.intensity = 0; S.dimT = 0;
      if (S.torchUses <= 0) { S.toolEls.torch.style.opacity = 0.35; setTool('window'); }
    }
    if (S.mode === 'line') {
      S.lineSvg.querySelector('line').setAttribute('opacity', 0);
      if (S.moved > 90) doCut(planeFromLine(S.down, p));
    }
    S.down = null; S.mode = null;
  },
  update(dt) {
    S.turn.update(dt);
    // 打灯时把台灯压暗，只看手电透进石头的那团光
    S.dim += ((S.dimT || 0) - S.dim) * Math.min(1, dt * 7);
    S.B.key.intensity = 60 * (1 - 0.86 * S.dim); S.B.rim.intensity = 1.2 * (1 - 0.6 * S.dim); S.B.fill.intensity = 0.25 * (1 - 0.8 * S.dim);
    if (S.dirty && (!S.lastM || performance.now() - S.lastM > 90)) { S.lastM = performance.now(); S.mesh.geometry.dispose(); S.mesh.geometry = meshField(S.field); S.dirty = false; }
    S.dust.update(dt); S.water.update(dt); S.sparks.update(dt);
  },
  resize(w, h) { if (S) S.B.resize(w, h); },
  exit() { rub(0); lap(0); S.scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); }); },
};
void clamp; void HUES; void Debris;
export default stage;
