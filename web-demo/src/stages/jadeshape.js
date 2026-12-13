// 翡翠成型 + 抛光：毛坯在金刚砂轮下一点点变圆（按住磨、松手冷却，磨太久会"起火裂"），
// 然后用手在玉上来回擦，看它从"雾"变成"玻璃光"。成品材质就是体积着色器：种、色、棉、裂都在里面。
import * as THREE from 'three';
import { h, topbar, toast, tween, ease, sleep, clamp, JADE_STEPS } from '../core/ui.js';
import { PRODUCTS } from '../jade/jadeData.js';
import { JadePiece } from '../jade/jadeMat.js';
import { Puffs } from '../core/fx.js';
import { sfx, buzz, lap, rub } from '../core/audio.js';
import { makeBench, Turn } from './bench.js';
import { debugJadeCut, pickMatrix, evalPick } from './jadeplan.js';

let S = null;
const VIEW_S = { bangle: 0.74, buckle: 0.82, cabochon: 0.95 };
const OUT_R = { bangle: 1.17, buckle: 1.0, cabochon: 1.0 };
const BLANK_R = { bangle: 1.24, buckle: 1.08, cabochon: 1.08 };

function hint(t) { S.hint.innerHTML = t; }

function setPhase(ph) {
  S.phase = ph;
  if (ph === 'shape') {
    hint('按住 · 砂轮成型<small>松手让水冷一冷，磨太久会起火裂</small>');
    S.meterLab.textContent = '成型';
  } else {
    hint('在玉上来回擦 · 抛出玻璃光<small>拖空白处可以转动</small>');
    S.meterLab.textContent = '光泽';
    S.heatWrap.style.display = 'none';
    S.doneBtn.style.display = '';
  }
}

function finish() {
  if (S.done) return;
  S.done = true;
  rub(0); lap(0);
  S.sess.shapeQ = S.shapeQ;
  S.sess.jpolish = S.piece.polish();
  sfx.meet(); buzz(20);
  setTimeout(() => S.ctx.goto('reveal', {}), 650);
}

const stage = {
  bloom: true,
  async enter(ctx) {
    const q = new URLSearchParams(location.search);
    let sess = ctx.session;
    if (!sess || !sess.pick) {
      sess = ctx.session = debugJadeCut(+(q.get('seed') || 21));
      const kind = q.get('k') || 'bangle';
      const n = new THREE.Vector3(...sess.cut.n);
      const f = n.clone().multiplyScalar(sess.cut.d);
      const M = pickMatrix(kind, n, f);
      sess.pick = { kind, M: M.elements.slice(), e: evalPick(sess.jade, sess.fieldB, kind, M) };
    }
    const kind = sess.pick.kind;
    const B = makeBench(ctx, { fov: 36, cam: [0, 0.75, 8.6], look: [0, 0.35, 0], floorY: -1.75, shadowR: 1.5, keyI: 64, keyPos: [-2.6, 6.8, 4.2] });
    this.scene = B.scene; this.camera = B.camera;
    S = { ctx, sess, kind, B, scene: B.scene, camera: B.camera, phase: 'shape', shapeQ: 1, heat: 0, blank: 1, grinding: false };
    S.piece = new JadePiece(ctx.env, sess.jade, { kind, mm: PRODUCTS[kind].mm, toRough: new THREE.Matrix4().fromArray(sess.pick.M), polish: 0 });
    S.piece.mat.uniforms.uBlank.value = 1;
    S.holder = new THREE.Group();
    S.holder.position.y = -0.4;
    S.holder.rotation.x = Math.PI / 2 - 0.22; // 轴（蛋面的顶）朝镜头、微微后仰：看得见厚度
    S.spinG = new THREE.Group();
    S.spinG.scale.setScalar(VIEW_S[kind]);
    S.spinG.add(S.piece.group);
    S.holder.add(S.spinG);
    S.turn = new Turn(S.holder, { yaw: 0, pitch: Math.PI / 2 - 0.22, minP: -0.6, maxP: 2.6 });
    S.turn.update(0);
    B.scene.add(S.holder);

    // 金刚砂轮（竖直，和玉件同轴向）
    const wheelMat = new THREE.MeshStandardMaterial({ color: 0x5d6068, metalness: 0.85, roughness: 0.38, envMap: ctx.env.metal });
    const grit = new THREE.MeshStandardMaterial({ color: 0x8a8e96, metalness: 0.4, roughness: 0.9 });
    S.wheel = new THREE.Group();
    const disc = new THREE.Mesh(new THREE.CylinderGeometry(0.85, 0.85, 0.12, 96, 1), [grit, wheelMat, wheelMat]);
    disc.rotation.x = Math.PI / 2;
    const hub = new THREE.Mesh(new THREE.CylinderGeometry(0.22, 0.22, 0.2, 32), new THREE.MeshStandardMaterial({ color: 0x1d1d20, metalness: 0.7, roughness: 0.4 }));
    hub.rotation.x = Math.PI / 2;
    const spokes = new THREE.Mesh(new THREE.TorusGeometry(0.55, 0.018, 6, 64), wheelMat);
    spokes.position.z = 0.065;
    S.disc = new THREE.Group(); S.disc.add(disc, hub, spokes);
    S.wheel.add(S.disc);
    B.scene.add(S.wheel);
    S.wheelR = 0.85;

    S.water = new Puffs(B.scene, { max: 260, size: 0.09, color: 0xdfe8ee, opacity: 0.7, drag: 1, gravity: 5 });
    S.slurry = new Puffs(B.scene, { max: 160, size: 0.22, color: 0xc8d4c6, opacity: 0.35, drag: 2, gravity: 1.2 });
    S.cloth = new Puffs(B.scene, { max: 80, size: 0.25, color: 0xfff6e6, opacity: 0.18, drag: 2.5, gravity: -0.1, additive: true });

    // ---------------- UI ----------------
    topbar(ctx, 3, JADE_STEPS);
    ctx.ui.append(h('div', { class: 'title', style: { top: '50px' } }, h('div', { class: 'k' }, PRODUCTS[kind].name)));
    S.fill = h('div', { class: 'fill', style: { width: '0%' } });
    S.meterLab = h('span', {}, '成型');
    S.pct = h('span', {}, '0%');
    ctx.ui.append(h('div', { class: 'meter', style: { top: '92px' } }, h('div', { class: 'lab' }, S.meterLab, S.pct), h('div', { class: 'bar' }, S.fill)));
    S.heatFill = h('div', { class: 'fill', style: { width: '0%', background: 'linear-gradient(90deg,#5a7a9a,#e0a050,#ff4a3a)' } });
    S.heatWrap = h('div', { class: 'meter', style: { top: '128px' } }, h('div', { class: 'lab' }, h('span', {}, '温度'), h('span', {}, '')), h('div', { class: 'bar' }, S.heatFill));
    ctx.ui.append(S.heatWrap);
    S.hint = h('div', { class: 'hint', style: { bottom: '100px' } });
    ctx.ui.append(S.hint);
    S.doneBtn = h('button', { class: 'btn primary grow', onclick: () => { if (S.piece.polish() < 0.5) { toast(ctx.ui, '还是雾的，再擦擦', true); return; } sfx.click(); finish(); } }, '就这样');
    S.doneBtn.style.display = 'none';
    ctx.ui.append(h('div', { class: 'bottombar' }, S.doneBtn));
    setPhase('shape');
    if (q.get('pv')) { // 调试：直接看成品
      S.blank = 0; S.shapeDone = true; S.wheel.visible = false; S.piece.mat.uniforms.uBlank.value = 0;
      S.piece.setPolish(+q.get('pv')); setPhase('polish');
      S.turn.auto = 0.25; S.lab = true;
    }
    if (q.get('auto')) this.autoplay(q.get('auto'));
  },
  async autoplay(mode) {
    // shape：磨到一半停下；polish：磨完 + 抛一半；done：全部完成
    const target = mode === 'shape' ? 0.45 : 0;
    S.grinding = true;
    while (S.blank > target) { await sleep(50); S.heat = 0; }
    S.grinding = false;
    if (mode === 'shape') return;
    await sleep(300);
    const steps = mode === 'polish' ? 14 : 60;
    for (let i = 0; i < steps; i++) {
      const a = i * 0.7;
      S.piece.rubDir(new THREE.Vector3(Math.cos(a), Math.sin(i * 0.37) * 0.3, Math.sin(a)).normalize(), 0.5, 0.35);
    }
    if (mode === 'done') finish();
  },
  down(p) {
    S.down = p; S.last = p;
    if (S.done) return;
    if (S.phase === 'shape') { S.grinding = true; lap(1, 1); return; }
    const hit = this.hitPiece(p);
    if (hit) { S.mode = 'rub'; rub(0.6, 1.6); } else { S.mode = 'turn'; S.turn.start(); }
  },
  hitPiece(p) {
    const ray = new THREE.Raycaster();
    ray.setFromCamera(new THREE.Vector2(p.nx, p.ny), S.camera);
    const hit = ray.intersectObject(S.piece.mesh, false)[0];
    if (!hit) return null;
    return { point: hit.point, local: S.piece.mesh.worldToLocal(hit.point.clone()) };
  },
  move(p) {
    if (!S.down) return;
    const dx = p.x - S.last.x, dy = p.y - S.last.y; S.last = p;
    if (S.phase !== 'polish') return;
    if (S.mode === 'turn') { S.turn.move(dx, dy); return; }
    const hit = this.hitPiece(p);
    if (hit && S.mode === 'rub') {
      const sp = Math.min(1, Math.hypot(dx, dy) / 18);
      S.piece.rubDir(hit.local.clone().normalize(), 0.08 * sp + 0.012, 0.26);
      if (Math.random() < 0.5) S.cloth.emit(hit.point, 1, { speed: 0.3, up: 0.1, life: 0.6 });
    }
  },
  up() {
    if (S.mode === 'turn') S.turn.end();
    if (S.mode === 'rub') rub(0);
    S.down = null; S.mode = null;
    if (S.phase === 'shape') { S.grinding = false; lap(0); }
  },
  update(dt, t) {
    S.turn.update(dt);
    const k = S.kind;
    // 成型
    if (S.phase === 'shape') {
      if (S.grinding) {
        S.blank = Math.max(0, S.blank - dt * 0.14);
        S.heat += dt * 0.32;
        S.spinG.rotation.y += dt * 2.6;
        S.disc.rotation.z -= dt * 26;
        if (S.heat > 1 && !S.burnt) {
          S.burnt = true; S.shapeQ = Math.max(0.55, S.shapeQ - 0.25);
          sfx.crack(); buzz(80);
          toast(S.ctx.ui, '过热了 · 起了一道火裂', true);
          S.heat = 0.6;
        }
      } else {
        S.heat = Math.max(0, S.heat - dt * 0.55);
        S.disc.rotation.z -= dt * 26 * 0.25;
        S.spinG.rotation.y += dt * 0.3;
      }
      S.piece.mat.uniforms.uBlank.value = S.blank;
      const pct = Math.round((1 - S.blank) * 100);
      S.fill.style.width = pct + '%'; S.pct.textContent = pct + '%';
      S.heatFill.style.width = Math.min(100, S.heat * 100) + '%';
      if (S.blank <= 0 && !S.shapeDone) {
        S.shapeDone = true; S.grinding = false; lap(0); sfx.meet();
        tween(0.9, (e) => { S.wheel.position.y = S.wheelY0 + e * 3.2; }, ease.in).then(() => { S.wheel.visible = false; });
        setPhase('polish');
      }
    } else if (S.phase === 'polish' && !S.done) {
      const v = S.piece.polish();
      const pct = Math.round(v * 100);
      S.fill.style.width = pct + '%'; S.pct.textContent = pct + '%';
      if (v >= 0.965 && !S.lab) finish();
    }
    // 砂轮贴着玉件顶边
    if (!S.shapeDone) {
      const rOut = (BLANK_R[k] * S.blank + OUT_R[k] * (1 - S.blank)) * VIEW_S[k];
      const top = S.holder.position.y + rOut * Math.cos(0.22) + 0.02;
      S.wheelY0 = top + S.wheelR;
      S.wheel.position.set(0, S.wheelY0 + (S.grinding ? 0 : 0.08), 0.1);
      if (S.grinding) {
        const cp = new THREE.Vector3(0, top, 0.2);
        S.water.emit(cp, 3, { speed: 2.2, up: 1.2, life: 0.7, dir: new THREE.Vector3(Math.random() < 0.5 ? 1 : -1, 0.3, 0.4) });
        if (Math.random() < 0.6) S.slurry.emit(cp, 1, { speed: 0.6, up: 0.3, life: 1.2 });
      }
    }
    S.water.update(dt); S.slurry.update(dt); S.cloth.update(dt);
    S.piece.update(S.camera);
    void t; void clamp;
  },
  resize(w, h) { if (S) S.B.resize(w, h); },
  exit() { lap(0); rub(0); S.piece.dispose(); S.scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); }); },
};
export default stage;
