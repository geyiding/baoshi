// 鉴定：黑暗里灯一盏盏亮起，成品在丝绒台上转；朱印落下，证书从下方推上来。
// "看得出来的就是判出来的"：证书上每一句评语都对应画面里能看见的东西。
import * as THREE from 'three';
import { h, topbar, toast, tween, ease, sleep, fmtMoney, GRADES } from '../core/ui.js';
import { judgeGem, pieceName, PHENOMENA } from '../gem/quality.js';
import { SPECIES, METALS } from '../gem/species.js';
import { gradientBg, makeContactShadow } from '../env.js';
import { velvetTexture } from '../core/tex.js';
import { sfx, buzz } from '../core/audio.js';
import { Turn } from './bench.js';
import { makePiece, pieceData, MM, jadePieceData, certInfo } from './piece.js';
import { judgeJade, jadeName } from '../jade/jadeData.js';
import { debugJadeCut, pickMatrix, evalPick } from './jadeplan.js';
import { JADE_STEPS } from '../core/ui.js';
import { girdleFrame } from './setting.js';
import { debugSession, autoFacet } from './facet.js';

let S = null;

function cert(data, judge, sess) {
  const g = GRADES[judge.grade];
  const sp = data.look ? SPECIES[data.look.species] : null; void sp;
  const st = S.ctx.store.state;
  const name = data.jade ? jadeName({ zhong: data.jade.zhong, hue: data.jade.hue, green: sess.pick.e.green, product: data.kind, metal: data.metal }) : pieceName({ species: data.look.species, kind: data.kind, metal: data.metal });
  data.name = name;
  const ci = certInfo(data);
  const el = h('div', { class: 'cert paper' },
    h('div', { class: 'row1' },
      h('div', { class: 'mini-seal' + (g.low ? ' low' : '') }, judge.unique ? '孤' : g.seal),
      h('div', {},
        h('div', { class: 'nm' }, name, judge.unique ? h('span', { class: 'uniq-tag' }, '孤品') : null),
        h('div', { class: 'meta' }, data.jade ? `${ci.meta} · ${st.shopName ? st.shopName + '珠宝' : '无名铺子'}` : `${CUTNAME[sess.cutId] || ''} · ${data.carat.toFixed(2)} ct · ${data.metal ? METALS[data.metal].name : '裸石'} · ${st.shopName ? st.shopName + '珠宝' : '无名铺子'}`),
      ),
    ),
    h('div', { class: 'tx' }, judge.text),
    h('div', { class: 'facts' }, ci.facts.map(([k, v]) => h('div', {}, k, h('b', {}, v)))),
    h('div', { class: 'price' }, h('span', {}, '估价'), h('b', {}, fmtMoney(judge.value) + ' 金')),
    h('div', { class: 'acts' },
      h('button', { class: 'btn', onclick: () => sell(data) }, '出售'),
      h('button', { class: 'btn primary', onclick: () => keep(data) }, '入柜'),
    ),
  );
  return el;
}
const CUTNAME = { round: '圆形明亮', oval: '椭圆', emerald: '祖母绿形', princess: '公主方' };

function sell(data) {
  const st = S.ctx.store.state;
  st.money += data.value;
  S.ctx.store.save();
  sfx.coin(); buzz(20);
  toast(S.ctx.ui, `卖了 ${fmtMoney(data.value)} 金`);
  S.ctx.session = null;
  setTimeout(() => S.ctx.goto('cabinet', {}), 700);
}

function keep(data) {
  const st = S.ctx.store.state;
  const used = new Set(st.pieces.map((p) => p.slot));
  let slot = 0; while (used.has(slot) && slot < 9) slot++;
  if (slot >= 9) { toast(S.ctx.ui, '柜子满了，先卖一件', true); return; }
  st.pieces.push({ ...data, slot });
  S.ctx.store.save();
  sfx.drop();
  S.ctx.session = null;
  S.ctx.goto('cabinet', { focus: data.id });
}

const stage = {
  bloom: true,
  async enter(ctx) {
    const q = new URLSearchParams(location.search);
    if ((!ctx.session || !ctx.session.pick) && q.get('jade')) {
      const sess0 = ctx.session = debugJadeCut(+(q.get('seed') || 21));
      const kind = q.get('k') || 'bangle';
      const n = new THREE.Vector3(...sess0.cut.n);
      const M = pickMatrix(kind, n, n.clone().multiplyScalar(sess0.cut.d));
      sess0.pick = { kind, M: M.elements.slice(), e: evalPick(sess0.jade, sess0.fieldB, kind, M) };
      sess0.jpolish = +(q.get('pol') || 0.97); sess0.shapeQ = 1;
    }
    if (ctx.session && ctx.session.pick) return this.enterJade(ctx);
    if (!ctx.session || !ctx.session.facet) {
      ctx.session = debugSession(q.get('s') || 'sapphire', q.get('c') || 'round');
      if (q.get('rare')) ctx.session.rough.rare = 'galaxy';
      ctx.session.facet = autoFacet(ctx.session, +(q.get('err') || 0.01));
      ctx.session.polish = +(q.get('pol') || 0.98);
      ctx.session.piece = { kind: q.get('k') || 'ring', metal: q.get('m') || 'gold', prongs: 4 };
    }
    const sess = ctx.session;
    const st = ctx.store.state;
    const scene = new THREE.Scene();
    scene.background = gradientBg([[0, '#0a0708'], [0.5, '#0d090a'], [1, '#030202']], 4, 512, [{ x: 0.5, y: 0.36, r: 0.42, color: 'rgba(110,60,50,0.22)' }]);
    const camera = new THREE.PerspectiveCamera(30, ctx.w / ctx.h, 0.05, 80);
    S = { ctx, sess, scene, camera };
    this.scene = scene; this.camera = camera;
    void JADE_STEPS;
    const planes = girdleFrame(sess.facet.planes.map((p) => ({ n: new THREE.Vector3(...p.n), d: p.d, tier: p.tier })));
    const rec = {
      species: sess.rough.species, sat: sess.rough.sat, clarity: sess.rough.clarity, seed: sess.rough.seed, rare: sess.rough.rare,
      crackInside: sess.crackInside, crackSevere: sess.crackSevere, tierErr: sess.facet.tierErr, polish: sess.polish ?? 0.9,
      carat: sess.facet.carat, metal: sess.piece && sess.piece.metal, kind: sess.piece ? sess.piece.kind : 'loose',
    };
    const judge = judgeGem(rec);
    S.judge = judge;
    const data = pieceData(sess, planes, judge, st.shopName);
    S.data = data;
    S.piece = makePiece(ctx, data);
    const holder = new THREE.Group();
    holder.add(S.piece.group);
    holder.position.y = data.kind === 'pendant' ? 0.75 : 0.62;
    scene.add(holder);
    S.turn = new Turn(holder, { yaw: -0.6, pitch: 0.1, auto: 0.35, minP: -0.5, maxP: 0.8 });

    // 丝绒台
    const velvet = new THREE.MeshStandardMaterial({ map: velvetTexture('#2a0d14', [2, 1]), color: 0xffffff, roughness: 0.95 });
    const ped = new THREE.Mesh(new THREE.CylinderGeometry(0.8, 0.86, 0.3, 64), velvet);
    ped.position.y = data.kind === 'pendant' ? -0.75 : 0.62 - (8.6 + 1.7) * MM - 0.15;
    ped.visible = data.kind !== 'pendant';
    ped.receiveShadow = true;
    scene.add(ped);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(0.81, 0.016, 8, 96), new THREE.MeshStandardMaterial({ color: 0xc9a66b, metalness: 1, roughness: 0.3, envMap: ctx.env.metal }));
    rim.rotation.x = Math.PI / 2; rim.position.y = ped.position.y + 0.15; rim.visible = ped.visible; scene.add(rim);
    const sh = makeContactShadow(0.7, 0.6); sh.position.y = ped.position.y + 0.152; scene.add(sh);
    if (data.kind === 'pendant') sh.visible = false;

    // 灯（从黑暗里亮起来）
    S.hemi = new THREE.HemisphereLight(0x8a7a68, 0x0b0807, 0);
    S.key = new THREE.SpotLight(0xfff0dc, 0, 25, 0.42, 0.7, 1.3);
    S.key.position.set(-2.5, 6.5, 3.5); S.key.target.position.set(0, 0.4, 0);
    S.key.castShadow = true; S.key.shadow.mapSize.set(1024, 1024); S.key.shadow.bias = -0.0004;
    S.rimL = new THREE.DirectionalLight(0xa8c0e0, 0);
    S.rimL.position.set(3, 3, -4);
    scene.add(S.hemi, S.key, S.key.target, S.rimL);
    S.piece.gem.mat.uniforms.uLight.value = 0;
    S.envI = S.piece.jw ? S.piece.jw.mat.envMapIntensity : 1;
    if (S.piece.jw) S.piece.jw.mat.envMapIntensity = 0;

    camera.position.set(0, 2.6, 19);
    camera.lookAt(0, 0.2, 0);

    // ---------------- UI ----------------
    topbar(ctx, 6);
    S.seal = h('div', { class: 'seal' + (GRADES[judge.grade].low ? ' low' : '') }, judge.unique ? '孤' : GRADES[judge.grade].seal);
    Object.assign(S.seal.style, { top: '92px', left: 'auto', right: '18px', marginLeft: '0', width: '84px', height: '84px', fontSize: '50px' });
    ctx.ui.append(S.seal);
    S.banner = h('div', { class: 'unique-banner' }, '世上只此一颗');
    ctx.ui.append(S.banner);
    S.cert = cert(data, judge, sess);
    ctx.ui.append(S.cert);
    this.play();
  },
  enterJade(ctx) {
    const sess = ctx.session;
    const st = ctx.store.state;
    const scene = new THREE.Scene();
    scene.background = gradientBg([[0, '#07090a'], [0.5, '#0a0c0b'], [1, '#020303']], 4, 512, [{ x: 0.5, y: 0.36, r: 0.42, color: 'rgba(60,90,70,0.2)' }]);
    const camera = new THREE.PerspectiveCamera(30, ctx.w / ctx.h, 0.05, 80);
    S = { ctx, sess, scene, camera, jade: true };
    this.scene = scene; this.camera = camera;
    const e = sess.pick.e;
    const judge = judgeJade({ zhong: sess.jade.zhong, hue: sess.jade.hue, green: e.green, cotton: e.cotton, cracked: e.cracked || (sess.shapeQ ?? 1) < 0.9, polish: sess.jpolish ?? 1, shape: sess.shapeQ ?? 1, product: sess.pick.kind, metal: sess.pick.kind === 'cabochon' ? 'gold' : null });
    S.judge = judge;
    const data = jadePieceData(sess, judge, st.shopName);
    S.data = data;
    S.piece = makePiece(ctx, data);
    const kind = data.kind;
    const R = kind === 'bangle' ? 1.0 : kind === 'buckle' ? 0.78 : 0.62;
    const holder = new THREE.Group();
    const pedTop = -0.41;
    S.piece.group.scale.setScalar(R);
    if (kind === 'cabochon') { S.piece.group.rotation.x = 0.3; holder.position.y = pedTop + 2.25 * R * 0.96; }
    else holder.position.y = pedTop + R * 1.01;
    holder.add(S.piece.group);
    scene.add(holder);
    S.turn = new Turn(holder, { yaw: -0.5, pitch: 0.0, auto: 0.3, minP: -0.4, maxP: 0.5 });
    const velvet = new THREE.MeshStandardMaterial({ map: velvetTexture('#0e2418', [2, 1]), color: 0xffffff, roughness: 0.95 });
    const ped = new THREE.Mesh(new THREE.CylinderGeometry(0.8, 0.86, 0.3, 64), velvet);
    ped.position.y = pedTop - 0.15; ped.receiveShadow = true; scene.add(ped);
    const rim = new THREE.Mesh(new THREE.TorusGeometry(0.81, 0.016, 8, 96), new THREE.MeshStandardMaterial({ color: 0xc9a66b, metalness: 1, roughness: 0.3, envMap: ctx.env.metal }));
    rim.rotation.x = Math.PI / 2; rim.position.y = pedTop; scene.add(rim);
    const sh = makeContactShadow(0.7, 0.6); sh.position.y = pedTop + 0.002; scene.add(sh);
    S.hemi = new THREE.HemisphereLight(0x8a9a88, 0x0b0807, 0);
    S.key = new THREE.SpotLight(0xfff0dc, 0, 25, 0.42, 0.7, 1.3);
    S.key.position.set(-2.5, 6.5, 3.5); S.key.target.position.set(0, 0.4, 0);
    S.key.castShadow = true; S.key.shadow.mapSize.set(1024, 1024); S.key.shadow.bias = -0.0004;
    S.rimL = new THREE.DirectionalLight(0xa8c0e0, 0);
    S.rimL.position.set(3, 3, -4);
    scene.add(S.hemi, S.key, S.key.target, S.rimL);
    S.piece.gem.mat.uniforms.uLight.value = 0;
    S.camEnd = { p: new THREE.Vector3(0, 1.5, 9.4), ly: holder.position.y - 0.78 };
    camera.position.set(0, 2.6, 19);
    camera.lookAt(0, 0.2, 0);
    topbar(ctx, 5, JADE_STEPS);
    S.seal = h('div', { class: 'seal' + (GRADES[judge.grade].low ? ' low' : '') }, judge.unique ? '孤' : GRADES[judge.grade].seal);
    Object.assign(S.seal.style, { top: '92px', left: 'auto', right: '18px', marginLeft: '0', width: '84px', height: '84px', fontSize: '50px' });
    ctx.ui.append(S.seal);
    S.banner = h('div', { class: 'unique-banner' }, '世上只此一件');
    ctx.ui.append(S.banner);
    S.cert = cert(data, judge, sess);
    ctx.ui.append(S.cert);
    this.play();
  },
  async play() {
    await sleep(500);
    sfx.reveal();
    const pend = S.data.kind === 'pendant';
    const c0 = S.camera.position.clone(), c1 = S.camEnd ? S.camEnd.p : pend ? new THREE.Vector3(0, 1.0, 5.4) : new THREE.Vector3(0, 2.8, 8.2);
    const ly = S.camEnd ? S.camEnd.ly : pend ? 0.3 : 0.95;
    const gemU = S.piece.gem.mat.uniforms.uLight;
    await tween(2.2, (k) => {
      S.key.intensity = 48 * k; S.hemi.intensity = 0.22 * k; S.rimL.intensity = 1.1 * k;
      gemU.value = Math.min(1, k * 1.3);
      if (S.piece.jw) S.piece.jw.mat.envMapIntensity = S.envI * k;
      S.camera.position.lerpVectors(c0, c1, k);
      S.camera.lookAt(0, 0.2 + (ly - 0.2) * k, 0);
    }, ease.inOut);
    await sleep(250);
    S.seal.classList.add('stamp');
    sfx.stamp(); buzz(30);
    if (S.judge.unique) { await sleep(500); S.banner.classList.add('go'); sfx.sparkle(); await sleep(1600); }
    await sleep(450);
    S.cert.classList.add('show');
  },
  down(p) { S.down = p; S.turn.start(); },
  move(p) { if (!S.down) return; S.turn.move(p.x - S.down.x, p.y - S.down.y); S.down = p; },
  up() { S.down = null; S.turn.end(); },
  update(dt) { S.turn.update(dt); S.piece.update(S.camera); },
  resize(w, h) { if (S) { S.camera.aspect = w / h; S.camera.updateProjectionMatrix(); } },
  exit() { S.piece.dispose(); },
};
export default stage;
