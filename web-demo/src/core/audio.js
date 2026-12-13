// 合成音效：全部 WebAudio 现场合成，不依赖音频文件（移植 UrhoX 时离线渲染成 WAV，参考 ciqi）。
let ctx = null, master = null, noiseBuf = null;
let enabled = true;

export function unlock() {
  if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
  const AC = window.AudioContext || window.webkitAudioContext;
  if (!AC) return;
  ctx = new AC();
  master = ctx.createGain();
  master.gain.value = enabled ? 0.8 : 0;
  const comp = ctx.createDynamicsCompressor();
  master.connect(comp); comp.connect(ctx.destination);
  const len = ctx.sampleRate * 2;
  noiseBuf = ctx.createBuffer(1, len, ctx.sampleRate);
  const d = noiseBuf.getChannelData(0);
  let b = 0;
  for (let i = 0; i < len; i++) { const w = Math.random() * 2 - 1; b = (b + 0.02 * w) / 1.02; d[i] = w * 0.6 + b * 3.0; }
}
export function isEnabled() { return enabled; }
export function setEnabled(v) { enabled = v; if (master) master.gain.value = v ? 0.8 : 0; }
const ok = () => ctx && enabled;

function noise(dur, { type = 'bandpass', freq = 1000, q = 1, gain = 0.3, attack = 0.005, release = null, f2 = null, when = 0 } = {}) {
  if (!ok()) return;
  const t = ctx.currentTime + when;
  const src = ctx.createBufferSource(); src.buffer = noiseBuf; src.loop = true;
  const f = ctx.createBiquadFilter(); f.type = type; f.frequency.setValueAtTime(freq, t); f.Q.value = q;
  if (f2) f.frequency.exponentialRampToValueAtTime(f2, t + dur);
  const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(gain, t + attack);
  g.gain.exponentialRampToValueAtTime(0.0001, t + (release ?? dur));
  src.connect(f); f.connect(g); g.connect(master);
  src.start(t, Math.random()); src.stop(t + (release ?? dur) + 0.05);
}
function tone(freq, dur, { type = 'sine', gain = 0.2, attack = 0.005, f2 = null, when = 0 } = {}) {
  if (!ok()) return;
  const t = ctx.currentTime + when;
  const o = ctx.createOscillator(); o.type = type; o.frequency.setValueAtTime(freq, t);
  if (f2) o.frequency.exponentialRampToValueAtTime(f2, t + dur);
  const g = ctx.createGain(); g.gain.setValueAtTime(0.0001, t);
  g.gain.exponentialRampToValueAtTime(gain, t + attack);
  g.gain.exponentialRampToValueAtTime(0.0001, t + dur);
  o.connect(g); g.connect(master); o.start(t); o.stop(t + dur + 0.05);
}

let loops = {};
function loop(name, build) {
  if (!ok()) return null;
  if (!loops[name]) loops[name] = build();
  return loops[name];
}
export function stopLoops() {
  for (const k in loops) { try { loops[k].stop(); } catch (e) { /* */ } }
  loops = {};
}

// 磨盘：电机嗡声 + 磨削沙沙（level 0~1，pitch 随压力）
export function lap(level, grind = 0) {
  const L = loop('lap', () => {
    const o = ctx.createOscillator(); o.type = 'sawtooth'; o.frequency.value = 96;
    const lf = ctx.createBiquadFilter(); lf.type = 'lowpass'; lf.frequency.value = 260;
    const g = ctx.createGain(); g.gain.value = 0;
    const src = ctx.createBufferSource(); src.buffer = noiseBuf; src.loop = true;
    const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 3200; f.Q.value = 0.9;
    const g2 = ctx.createGain(); g2.gain.value = 0;
    o.connect(lf); lf.connect(g); g.connect(master); src.connect(f); f.connect(g2); g2.connect(master);
    o.start(); src.start();
    return { g, g2, f, stop: () => { o.stop(); src.stop(); } };
  });
  if (!L) return;
  L.g.gain.setTargetAtTime(0.05 * level, ctx.currentTime, 0.1);
  L.g2.gain.setTargetAtTime(0.16 * grind, ctx.currentTime, 0.04);
  L.f.frequency.setTargetAtTime(2400 + 2200 * grind, ctx.currentTime, 0.06);
}
// 打磨头 / 抛光：持续摩擦
export function rub(level, pitch = 1) {
  const L = loop('rub', () => {
    const src = ctx.createBufferSource(); src.buffer = noiseBuf; src.loop = true;
    const f = ctx.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 1200; f.Q.value = 1.2;
    const g = ctx.createGain(); g.gain.value = 0;
    src.connect(f); f.connect(g); g.connect(master); src.start();
    return { g, f, stop: () => src.stop() };
  });
  if (!L) return;
  L.g.gain.setTargetAtTime(0.2 * level, ctx.currentTime, 0.04);
  L.f.frequency.setTargetAtTime(700 + 1800 * pitch, ctx.currentTime, 0.06);
}
// 矿洞底噪：滴水 + 低风
export function cave(level) {
  const L = loop('cave', () => {
    const src = ctx.createBufferSource(); src.buffer = noiseBuf; src.loop = true;
    const f = ctx.createBiquadFilter(); f.type = 'lowpass'; f.frequency.value = 160;
    const g = ctx.createGain(); g.gain.value = 0;
    src.connect(f); f.connect(g); g.connect(master); src.start();
    return { g, stop: () => src.stop() };
  });
  if (!L) return;
  L.g.gain.setTargetAtTime(0.18 * level, ctx.currentTime, 0.5);
}

export const sfx = {
  click() { tone(1320, 0.05, { type: 'triangle', gain: 0.04 }); noise(0.03, { freq: 3500, q: 2, gain: 0.03 }); },
  pick() { // 镐击岩石
    tone(70 + Math.random() * 30, 0.22, { gain: 0.32, f2: 40 });
    noise(0.18, { type: 'lowpass', freq: 2600, f2: 400, gain: 0.35, attack: 0.002 });
    noise(0.05, { type: 'highpass', freq: 4000, gain: 0.12, attack: 0.001 });
    for (let i = 0; i < 4; i++) noise(0.04, { freq: 1500 + Math.random() * 3000, q: 5, gain: 0.06, when: 0.08 + Math.random() * 0.35 });
  },
  tink() { const f = 2200 + Math.random() * 600; tone(f, 0.5, { gain: 0.08, attack: 0.001 }); tone(f * 2.71, 0.25, { gain: 0.03, attack: 0.001 }); noise(0.03, { type: 'highpass', freq: 5000, gain: 0.1 }); },
  chisel() { // 锤凿
    tone(160, 0.08, { type: 'square', gain: 0.05, f2: 90 });
    noise(0.12, { type: 'bandpass', freq: 2200, q: 1.5, gain: 0.3, attack: 0.001, f2: 900 });
    for (let i = 0; i < 3; i++) noise(0.03, { freq: 2500 + Math.random() * 2500, q: 6, gain: 0.07, when: 0.05 + Math.random() * 0.25 });
  },
  crack() { noise(0.16, { type: 'highpass', freq: 1800, gain: 0.3 }); tone(64, 0.4, { gain: 0.22, f2: 40 }); },
  pop() { tone(420, 0.12, { gain: 0.12, f2: 900 }); noise(0.1, { type: 'lowpass', freq: 1200, gain: 0.15 }); },
  crumble() { for (let i = 0; i < 9; i++) noise(0.06, { type: 'bandpass', freq: 600 + Math.random() * 1800, q: 1.5, gain: 0.12, when: i * 0.045 + Math.random() * 0.03 }); tone(90, 0.4, { gain: 0.12, f2: 50 }); },
  drip() { tone(1400 + Math.random() * 600, 0.12, { gain: 0.035, f2: 700, attack: 0.002 }); },
  meet() { [1, 1.5, 2].forEach((m, i) => tone(1760 * m, 0.6 - i * 0.12, { gain: 0.04 - i * 0.01, attack: 0.002, when: i * 0.04 })); },
  over() { tone(220, 0.3, { type: 'triangle', gain: 0.08, f2: 140 }); },
  prong() { tone(3100 + Math.random() * 300, 0.18, { gain: 0.06, attack: 0.001 }); noise(0.05, { type: 'highpass', freq: 3000, gain: 0.14 }); tone(220, 0.06, { type: 'square', gain: 0.03 }); },
  drop() { tone(2600, 0.8, { gain: 0.05, attack: 0.001 }); tone(4100, 0.5, { gain: 0.02, attack: 0.001 }); noise(0.04, { type: 'highpass', freq: 4000, gain: 0.08 }); },
  stamp() { tone(90, 0.22, { gain: 0.4, f2: 50 }); noise(0.08, { type: 'lowpass', freq: 1500, gain: 0.3 }); },
  coin() { tone(1900, 0.15, { gain: 0.06 }); tone(2850, 0.32, { gain: 0.05, when: 0.06 }); },
  sparkle() { for (let i = 0; i < 6; i++) tone(2400 + Math.random() * 3600, 0.5 + Math.random() * 0.6, { gain: 0.018, attack: 0.002, when: i * 0.06 + Math.random() * 0.05 }); },
  reveal() {
    [523.25, 659.25, 783.99, 1046.5].forEach((f, i) => tone(f, 2.6 - i * 0.3, { gain: 0.06, attack: 0.01, when: i * 0.09 }));
    for (let i = 0; i < 10; i++) tone(2000 + Math.random() * 4000, 0.9, { gain: 0.012, attack: 0.002, when: 0.4 + i * 0.08 });
  },
  whoosh() { noise(0.5, { type: 'bandpass', freq: 400, f2: 1800, q: 0.7, gain: 0.12, attack: 0.15 }); },
};

export function buzz(ms = 12) { try { navigator.vibrate && navigator.vibrate(ms); } catch (e) { /* */ } }
