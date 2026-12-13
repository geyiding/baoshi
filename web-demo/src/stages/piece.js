// 成品：宝石 + 金属件。鉴定台、珠宝柜、对照都用它从存档数据重建（存的是平面，不是网格）。
import * as THREE from 'three';
import { Gem } from '../gem/gem.js';
import { buildJewelry } from '../metal/jewelry.js';
import { packPlanes, unpackPlanes } from '../core/store.js';
import { JadePiece } from '../jade/jadeMat.js';
import { PRODUCTS } from '../jade/jadeData.js';

export const MM = 0.1;

// 会话 → 存档用的成品数据
export function pieceData(sess, planes, judge, shopName) {
  const r = sess.rough;
  return {
    id: 'p' + Date.now().toString(36),
    date: new Date().toISOString().slice(0, 10),
    look: { species: r.species, sat: r.sat, clarity: r.clarity, seed: r.seed, rare: r.rare || null, crack: sess.crackLocal || null },
    planes: packPlanes(planes),
    polish: (sess.polishArr || planes.map(() => sess.polish ?? 1)).map((v) => +(+v).toFixed(2)),
    mm: +sess.facet.mmPerUnit.toFixed(4),
    kind: sess.piece ? sess.piece.kind : 'loose',
    metal: sess.piece ? sess.piece.metal : null,
    prongs: sess.piece ? sess.piece.prongs : 4,
    engrave: shopName ? shopName + '珠宝' : '',
    grade: judge.grade, unique: judge.unique, value: judge.value, carat: +sess.facet.carat.toFixed(2),
    words: judge.words, text: judge.text, name: '',
  };
}

export function makePiece(ctx, data, { prongsT = 1 } = {}) {
  if (data.jade) return makeJadePiece(ctx, data);
  const planes = unpackPlanes(data.planes, THREE.Vector3);
  const L = data.look;
  const gem = new Gem(ctx.env, { species: L.species, sat: L.sat, clarity: L.clarity, seed: L.seed, planes });
  gem.setClarity(L.clarity, L.seed, 1);
  if (L.rare === 'galaxy') gem.setGalaxy(L.seed, 1);
  if (L.crack) gem.addCrack(new THREE.Vector3(...L.crack.n), new THREE.Vector3(...L.crack.c), L.crack.r);
  if (data.polish && data.polish.length === planes.length) { gem.polish = data.polish.slice(); gem.uploadPlanes(); }
  const group = new THREE.Group();
  group.scale.setScalar(MM);
  let jw = null;
  gem.group.scale.setScalar(data.mm);
  if (data.kind && data.kind !== 'loose') {
    jw = buildJewelry(ctx.env, { kind: data.kind, metal: data.metal, planes, gemScaleMM: data.mm, prongs: data.prongs || 4, engrave: data.engrave || '' });
    jw.setProngs(prongsT);
    jw.group.traverse((m) => { if (m.isMesh) m.castShadow = true; });
    jw.gemGroup.add(gem.group);
    group.add(jw.group);
  } else {
    gem.group.rotation.x = 0.5;
    group.add(gem.group);
  }
  return {
    group, gem, jw, data,
    update(camera) { gem.update(camera); },
    dispose() { gem.dispose(); if (jw) jw.dispose(); },
  };
}

// ---------------- 翡翠成品 ----------------
// 存档里存的是"料"（种 / 色系 / 料性场参数 / 裂）+ 取料矩阵 + 抛光度：重建出来和做的时候一模一样。
export const JADE_KINDS = { bangle: 1, buckle: 1, cabochon: 1 };
const OUT_R = { bangle: 1.17, buckle: 1.0, cabochon: 1.0 };

export function jadePieceData(sess, judge, shopName) {
  const r = sess.jade;
  const kind = sess.pick.kind;
  return {
    id: 'j' + Date.now().toString(36),
    date: new Date().toISOString().slice(0, 10),
    jade: { zhong: r.zhong, hue: r.hue, J: r.J, crack: r.crack, seed: r.seed, rind: r.rind },
    M: sess.pick.M.map((v) => +v.toFixed(5)),
    kind, metal: kind === 'cabochon' ? 'gold' : null,
    polish: +(sess.jpolish ?? 1).toFixed(2),
    engrave: shopName ? shopName + '珠宝' : '',
    grade: judge.grade, unique: judge.unique, value: judge.value, carat: 0,
    words: judge.words, text: judge.text, name: '',
  };
}

// 柜子 / 对照里的显示尺寸与离台面高度
export function displayScale(d) {
  if (d.jade) return { bangle: 0.3, buckle: 0.3, cabochon: 0.17 }[d.kind];
  return d.kind === 'ring' ? 0.27 : d.kind === 'pendant' ? 0.42 : 0.25 / (d.mm * 0.1);
}
export function displayLift(d) {
  if (d.jade) return { bangle: -0.12, buckle: -0.12, cabochon: -0.05 }[d.kind];
  return d.kind === 'ring' ? -0.12 : d.kind === 'pendant' ? -0.05 : 0;
}

export function certInfo(d) {
  if (d.jade) {
    const sz = d.kind === 'bangle' ? '圈口 56 mm' : d.kind === 'buckle' ? '直径 40 mm' : '18 × 13.5 mm';
    const nm = { bangle: '手镯', buckle: '平安扣', cabochon: '蛋面戒' }[d.kind];
    return { meta: `${nm} · ${sz}`, facts: [['种水', d.words.zhong], ['颜色', d.words.color], ['净度', d.words.clean], ['工艺', d.words.work]] };
  }
  return { meta: `${d.carat.toFixed(2)} ct`, facts: [['颜色', d.words.color], ['净度', d.words.clarity.split(' ')[0]], ['切工', d.words.cut], ['抛光', d.words.polish]] };
}

function cordGeometry() {
  // 平安扣的红绳：穿过中孔、绕过上沿，再打个结往上走
  const pts = [];
  for (let i = 0; i <= 48; i++) { const a = i / 48 * Math.PI * 2; pts.push(new THREE.Vector3(0, Math.sin(a) * 0.45 * 0.5, 0.66 + Math.cos(a) * 0.45)); }
  const loop = new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts, true), 64, 0.035, 8, true);
  const up = new THREE.TubeGeometry(new THREE.CatmullRomCurve3([new THREE.Vector3(0, 0, 1.1), new THREE.Vector3(0.05, 0.02, 1.35), new THREE.Vector3(-0.04, 0, 1.7), new THREE.Vector3(0.02, 0, 2.3)]), 24, 0.03, 8, false);
  const up2 = up.clone(); up2.translate(0.07, 0, 0);
  return [loop, up, up2];
}

function makeJadePiece(ctx, data) {
  const kind = data.kind;
  const jp = new JadePiece(ctx.env, data.jade, { kind, mm: PRODUCTS[kind].mm, toRough: new THREE.Matrix4().fromArray(data.M), polish: data.polish ?? 1 });
  const group = new THREE.Group();
  const norm = new THREE.Group();
  norm.scale.setScalar(1 / OUT_R[kind]);
  if (kind !== 'cabochon') norm.rotation.x = -Math.PI / 2; // 手镯 / 平安扣立起来，绳在上
  norm.add(jp.group);
  const extra = [];
  if (kind === 'buckle') {
    const red = new THREE.MeshStandardMaterial({ color: 0x9a1418, roughness: 0.62, metalness: 0 });
    for (const g of cordGeometry()) { const m = new THREE.Mesh(g, red); m.castShadow = true; jp.group.add(m); extra.push(g); }
    extra.push(red);
  }
  if (kind === 'cabochon') {
    // 18K 金包镶 + 戒圈
    const gold = new THREE.MeshStandardMaterial({ color: 0xe9c27a, metalness: 1, roughness: 0.2, envMap: ctx.env.metal, envMapIntensity: 0.95 });
    const bezel = new THREE.TorusGeometry(1.0, 0.07, 12, 96); bezel.rotateX(Math.PI / 2); bezel.scale(1, 1, 0.75); bezel.translate(0, 0.02, 0);
    const cup = new THREE.CylinderGeometry(1.0, 0.86, 0.22, 64, 1, true); cup.scale(1, 1, 0.75); cup.translate(0, -0.1, 0);
    const shank = new THREE.TorusGeometry(1.05, 0.09, 12, 96, Math.PI * 1.7); shank.rotateZ(-Math.PI / 2 - Math.PI * 0.85); shank.translate(0, -1.2, 0);
    for (const g of [bezel, cup, shank]) { const m = new THREE.Mesh(g, gold); m.castShadow = true; jp.group.add(m); extra.push(g); }
    gold.side = THREE.DoubleSide;
    extra.push(gold);
  }
  group.add(norm);
  return {
    group, gem: { mat: jp.mat }, jw: null, data, jade: jp,
    update(camera) { jp.update(camera); },
    dispose() { jp.dispose(); extra.forEach((e) => e.dispose()); },
  };
}
