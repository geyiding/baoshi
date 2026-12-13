// 从矿工到珠宝大师 · 制作流程 Demo
// 珠宝柜 → 下矿 → 开石 → 设计 → 刻面 → 抛光 → 镶嵌 → 鉴定 → 入柜
import './style.css';
import { makeRenderer } from './core/render.js';
import { buildGemEnv } from './env.js';
import { stepTweens, clearTweens, sleep } from './core/ui.js';
import * as audio from './core/audio.js';
import * as store from './core/store.js';

import cabinet from './stages/cabinet.js';
import mine from './stages/mine.js';
import strip from './stages/strip.js';
import plan from './stages/plan.js';
import facet from './stages/facet.js';
import polish from './stages/polish.js';
import setting from './stages/setting.js';
import reveal from './stages/reveal.js';
import compare from './stages/compare.js';
import jadecut from './stages/jadecut.js';
import jadeplan from './stages/jadeplan.js';
import jadeshape from './stages/jadeshape.js';

const STAGES = { cabinet, mine, strip, plan, facet, polish, setting, reveal, compare, jadecut, jadeplan, jadeshape };

const app = document.getElementById('app');
const canvas = document.getElementById('gl');
const ui = document.getElementById('ui');
const cover = document.getElementById('cover');

const R = makeRenderer(canvas);
const ctx = {
  R, renderer: R.renderer, ui, app,
  env: buildGemEnv(R.renderer),
  w: 1, h: 1,
  session: null,
  store, audio,
  goto,
  stage: null, stageName: '',
};
window.__ctx = ctx;

function resize() {
  const r = app.getBoundingClientRect();
  ctx.w = Math.max(1, r.width); ctx.h = Math.max(1, r.height);
  R.setSize(ctx.w, ctx.h);
  if (ctx.stage && ctx.stage.resize) ctx.stage.resize(ctx.w, ctx.h);
}
window.addEventListener('resize', resize);

let busy = false;
async function goto(name, data = {}, { fade = true } = {}) {
  if (busy) return;
  busy = true;
  if (fade && ctx.stage) { cover.classList.add('on'); await sleep(380); }
  if (ctx.stage && ctx.stage.exit) ctx.stage.exit();
  clearTweens();
  audio.stopLoops();
  ui.innerHTML = '';
  const st = STAGES[name];
  ctx.stage = st; ctx.stageName = name;
  resize();
  await st.enter(ctx, data);
  if (st.resize) st.resize(ctx.w, ctx.h);
  cover.classList.remove('on');
  busy = false;
}

// ---------------- 输入 ----------------
function local(e) {
  const r = app.getBoundingClientRect();
  return { x: e.clientX - r.left, y: e.clientY - r.top, nx: ((e.clientX - r.left) / r.width) * 2 - 1, ny: -((e.clientY - r.top) / r.height) * 2 + 1, id: e.pointerId };
}
let activePointer = null;
app.addEventListener('pointerdown', (e) => {
  audio.unlock();
  if (e.target.closest('button, .card, .btn, .tool, .menu, .modal, .modal-mask, input, .iconbtn, .paper, .chip')) return;
  activePointer = e.pointerId;
  try { app.setPointerCapture(e.pointerId); } catch (err) { /* */ }
  ctx.stage && ctx.stage.down && ctx.stage.down(local(e));
});
app.addEventListener('pointermove', (e) => {
  if (activePointer !== e.pointerId) { ctx.stage && ctx.stage.hover && ctx.stage.hover(local(e)); return; }
  ctx.stage && ctx.stage.move && ctx.stage.move(local(e));
});
const up = (e) => {
  if (activePointer !== e.pointerId) return;
  activePointer = null;
  ctx.stage && ctx.stage.up && ctx.stage.up(local(e));
};
app.addEventListener('pointerup', up);
app.addEventListener('pointercancel', up);
for (const ev of ['pointerup', 'touchend', 'click', 'keydown']) window.addEventListener(ev, () => audio.unlock(), { capture: true, passive: true });
document.addEventListener('visibilitychange', () => { if (document.hidden) audio.stopLoops(); });

// ---------------- 主循环（dt 上限 0.05） ----------------
let last = performance.now();
function frame(now) {
  const dt = Math.min(0.05, (now - last) / 1000);
  last = now;
  stepTweens(dt);
  const st = ctx.stage;
  if (st) {
    st.update && st.update(dt, now / 1000);
    if (st.scene && st.camera) R.render(st.scene, st.camera, st.bloom !== false);
  }
  requestAnimationFrame(frame);
}

store.load();
resize();
async function fontsReady() {
  try {
    await Promise.race([
      Promise.all(['400 16px "BS Serif"', '600 16px "BS Serif"', '400 16px "BS Brush"'].map((f) => document.fonts.load(f, '珠宝'))),
      sleep(2500),
    ]);
  } catch (e) { /* 系统字兜底 */ }
}
const q = new URLSearchParams(location.search);
const startStage = STAGES[q.get('stage')] ? q.get('stage') : 'cabinet';
fontsReady().then(() => goto(startStage, {}, { fade: false })).then(() => requestAnimationFrame(frame));
