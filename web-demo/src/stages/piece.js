// 成品：宝石 + 金属件。鉴定台、珠宝柜、对照都用它从存档数据重建（存的是平面，不是网格）。
import * as THREE from 'three';
import { Gem } from '../gem/gem.js';
import { buildJewelry } from '../metal/jewelry.js';
import { packPlanes, unpackPlanes } from '../core/store.js';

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
