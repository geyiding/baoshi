// 极简 DOM 帮手 + 补间
export function h(tag, attrs = {}, ...kids) {
  const el = document.createElement(tag);
  for (const k in attrs) {
    const v = attrs[k];
    if (k === 'class') el.className = v;
    else if (k === 'style' && typeof v === 'object') Object.assign(el.style, v);
    else if (k.startsWith('on') && typeof v === 'function') el.addEventListener(k.slice(2).toLowerCase(), v);
    else if (k === 'html') el.innerHTML = v;
    else if (v !== false && v != null) el.setAttribute(k, v);
  }
  for (const c of kids.flat()) if (c != null && c !== false) el.append(c.nodeType ? c : document.createTextNode(String(c)));
  return el;
}

export function toast(root, text, warn = false) {
  const t = h('div', { class: 'toast' + (warn ? ' warn' : '') }, text);
  root.append(t);
  setTimeout(() => t.remove(), 1700);
}

export const STEP_NAMES = ['下矿', '开石', '设计', '刻面', '抛光', '镶嵌', '鉴定'];
export const JADE_STEPS = ['选料', '切石', '取料', '成型', '抛光', '鉴定'];
export function steps(cur, names = STEP_NAMES) {
  const el = h('div', { class: 'steps' });
  names.forEach((n, i) => {
    if (i) el.append(h('span', { class: 'dot' }));
    el.append(h('span', { class: 's' + (i === cur ? ' on' : i < cur ? ' done' : '') }, n));
  });
  return el;
}

export function fmtMoney(n) { return Math.round(n).toLocaleString('en-US'); }

export function topbar(ctx, cur, names = STEP_NAMES) {
  const money = h('div', { class: 'money' }, h('b', {}, fmtMoney(ctx.store.state.money)), '金');
  const bar = h('div', { class: 'topbar' }, cur >= 0 ? steps(cur, names) : h('span'), money);
  ctx.ui.append(bar);
  return { bar, setMoney: (v) => { money.firstChild.textContent = fmtMoney(v); } };
}

export function modal(root, { title, text, input = null, ok = '确定', cancel = null, onOk, onCancel, closeOnMask = false }) {
  const inp = input ? h('input', { value: input.value || '', maxlength: input.max || 4, placeholder: input.placeholder || '' }) : null;
  const mask = h('div', { class: 'modal-mask' });
  const close = () => mask.remove();
  const box = h('div', { class: 'modal', onclick: (e) => e.stopPropagation() },
    h('h3', {}, title),
    text ? h('p', {}, text) : null,
    inp,
    h('div', { class: 'acts' },
      cancel ? h('button', { class: 'btn', onclick: () => { close(); onCancel && onCancel(); } }, cancel) : null,
      h('button', { class: 'btn primary', onclick: () => { close(); onOk && onOk(inp ? inp.value : undefined); } }, ok),
    ),
  );
  if (closeOnMask) mask.addEventListener('click', close);
  mask.append(box);
  root.append(mask);
  if (inp) setTimeout(() => inp.focus(), 50);
  return close;
}

export const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
export const ease = {
  inOut: (t) => t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2,
  out: (t) => 1 - Math.pow(1 - t, 3),
  in: (t) => t * t * t,
  outBack: (t) => { const c1 = 1.70158, c3 = c1 + 1; return 1 + c3 * Math.pow(t - 1, 3) + c1 * Math.pow(t - 1, 2); },
  linear: (t) => t,
};
export const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
export const lerp = (a, b, t) => a + (b - a) * t;
export const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); };

// 补间（主循环推进）
const tweens = new Set();
export function tween(dur, fn, easing = ease.inOut) {
  return new Promise((resolve) => {
    const tw = { t: 0, dur, fn, easing, resolve };
    tweens.add(tw);
    fn(0);
  });
}
export function stepTweens(dt) {
  for (const tw of [...tweens]) {
    tw.t += dt;
    const k = Math.min(1, tw.t / tw.dur);
    tw.fn(tw.easing(k));
    if (k >= 1) { tweens.delete(tw); tw.resolve(); }
  }
}
export function clearTweens() { for (const tw of tweens) tw.resolve(); tweens.clear(); }

// 品级（印章字 + 名称）
export const GRADES = [
  { id: 0, seal: '残', name: '残品', low: true },
  { id: 1, seal: '次', name: '次品', low: true },
  { id: 2, seal: '良', name: '良品' },
  { id: 3, seal: '珍', name: '珍品' },
  { id: 4, seal: '臻', name: '臻品' },
];
