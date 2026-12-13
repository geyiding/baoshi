// 美术基准台：lab.html?s=diamond&c=round&g=4  同一颗宝石，各品种/切工/品级并排。
import * as THREE from 'three';
import { makeRenderer } from '../core/render.js';
import { buildGemEnv, gradientBg, makeContactShadow } from '../env.js';
import { Gem } from '../gem/gem.js';
import { CUTS, normalizeCut, crystalHabit } from '../gem/cuts.js';
import { SPECIES_ORDER, SPECIES } from '../gem/species.js';

const q = new URLSearchParams(location.search);
const canvas = document.getElementById('gl');
const R = makeRenderer(canvas);
const env = buildGemEnv(R.renderer);
const W = canvas.clientWidth, H = canvas.clientHeight;
R.setSize(W, H);

const scene = new THREE.Scene();
scene.background = gradientBg([[0, '#0c0a09'], [0.6, '#070605'], [1, '#030302']], 4, 512, [{ x: 0.5, y: 0.42, r: 0.55, color: 'rgba(70,58,46,0.35)' }]);
const cam = new THREE.PerspectiveCamera(30, W / H, 0.1, 100);
const mode = q.get('m') || 'species';
cam.position.set(0, 4.2, 9.5 * Math.max(1, (W / H < 1 ? 1.25 / (W / H) * 0.8 : 1)));
cam.lookAt(0, 0, 0);

const gems = [];
function add(x, y, opts, cut, tilt = 0.9) {
  const g = new Gem(env, opts);
  g.setPlanes(cut.planes);
  g.group.position.set(x, y, 0);
  g.group.scale.setScalar(opts.size || 0.9);
  g.mesh.rotation.x = tilt;
  scene.add(g.group);
  const sh = makeContactShadow(1.1, 0.5);
  sh.position.set(x, y - 0.9, 0);
  gems.push(g);
  return g;
}

const cutId = q.get('c') || 'round';
const cut = normalizeCut(CUTS[cutId].make());
if (mode === 'species') {
  SPECIES_ORDER.forEach((s, i) => {
    const col = i % 3, row = Math.floor(i / 3);
    add((col - 1) * 2.3, 2.2 - row * 2.3, { species: s, sat: 1, clarity: 0.08, seed: i + 3, size: 0.75 }, cut);
  });
} else if (mode === 'grades') {
  const s = q.get('s') || 'ruby';
  const grades = [
    { sat: 0.45, clarity: 0.95, cloud: 0.45, polish: 0.4, deform: 0.18 },
    { sat: 0.7, clarity: 0.6, cloud: 0.15, polish: 0.75, deform: 0.08 },
    { sat: 0.9, clarity: 0.3, cloud: 0, polish: 1, deform: 0.03 },
    { sat: 1.05, clarity: 0.1, cloud: 0, polish: 1, deform: 0 },
    { sat: 1.15, clarity: 0, cloud: 0, polish: 1, deform: 0 },
  ];
  grades.forEach((gd, i) => {
    const x = i < 4 ? ((i % 2) - 0.5) * 2.6 : 0, y = i < 4 ? 2.4 - Math.floor(i / 2) * 2.5 : -2.6;
    const g = add(x, y, { species: s, sat: gd.sat, clarity: gd.clarity, cloud: gd.cloud, seed: 11 + i, size: i === 4 ? 1.15 : 0.95 }, cut);
    g.setPolishAll(gd.polish);
  });
} else if (mode === 'cuts') {
  Object.keys(CUTS).forEach((k, i) => {
    const c = normalizeCut(CUTS[k].make());
    add((i % 2 - 0.5) * 2.6, 1.3 - Math.floor(i / 2) * 2.6, { species: q.get('s') || 'diamond', sat: 1, clarity: 0, seed: 5 }, c);
  });
} else if (mode === 'rough') {
  ['octahedron', 'barrel', 'hexprism', 'quartz', 'dodeca'].forEach((h, i) => {
    const sp = ['diamond', 'ruby', 'emerald', 'amethyst', 'demantoid'][i];
    let s = 7 + i;
    const r = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
    const g = add((i % 3 - 1) * 2.3, 1.2 - Math.floor(i / 3) * 2.4, { species: sp, sat: 0.9, clarity: 0.4, seed: i }, { planes: crystalHabit(h, r) }, 0.3);
    g.setPolishAll(0.45);
  });
} else if (mode === 'hero') {
  const g = add(0, 0, { species: q.get('s') || 'diamond', sat: 1, clarity: +(q.get('cl') || 0), seed: 3, size: 1.6 }, cut, 0.75);
  cam.position.set(0, 3.2, 11);
  cam.lookAt(0, -0.2, 0);
}

let t0 = performance.now();
function frame(now) {
  const t = (now - t0) / 1000;
  for (const g of gems) { g.mesh.rotation.y = t * 0.25 + (q.get('a') ? +q.get('a') : 0); g.update(cam); }
  R.render(scene, cam, q.get('bloom') !== '0');
  requestAnimationFrame(frame);
}
requestAnimationFrame(frame);
window.__ready = true;
