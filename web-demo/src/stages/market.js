// 赌石市场（2D）：三块翡翠毛料，只看得到皮——皮色、松花、蟒带、个头和开价。
// 线索是诚实的（松花多半有绿、蟒带常伴好种），但不保证：这就是"赌"。
import { h, toast, fmtMoney } from '../core/ui.js';
import { makeJadeRough, RINDS } from '../jade/jadeData.js';
import { sfx, buzz } from '../core/audio.js';

// 毛料的 CSS 小样：皮色 + 砂粒 + 松花点 + 蟒带
export function jadeCss(r) {
  const c = RINDS[r.rind].col.map((v) => Math.round(Math.pow(v, 0.8) * 235));
  const base = `rgb(${c[0]},${c[1]},${c[2]})`;
  const dark = `rgb(${c[0] * 0.55 | 0},${c[1] * 0.55 | 0},${c[2] * 0.55 | 0})`;
  const layers = [];
  if (r.songhua) for (let i = 0; i < 7; i++) {
    const x = 20 + ((r.seed * 37 + i * 53) % 60), y = 18 + ((r.seed * 17 + i * 29) % 62);
    layers.push(`radial-gradient(circle at ${x}% ${y}%, rgba(60,120,50,0.95) 0 2px, transparent 3px)`);
  }
  if (r.mang) layers.push(`linear-gradient(${(r.seed * 23) % 180}deg, transparent 38%, rgba(0,0,0,0.28) 44%, rgba(0,0,0,0.28) 52%, transparent 58%)`);
  layers.push(`radial-gradient(circle at 34% 30%, rgba(255,255,255,0.22), transparent 45%)`);
  layers.push(`radial-gradient(circle at 70% 75%, ${dark}, transparent 70%)`);
  layers.push(base);
  return layers.join(',');
}

export function marketStock(ctx) {
  const st = ctx.store.state;
  const day = st.trips || 0;
  if (!st.market || st.market.day !== day) {
    const s0 = ((Date.now() / 1000) | 0) % 100000;
    const items = [0, 1, 2].map((i) => makeJadeRough(s0 + i * 977 + 13));
    // 摊上总有一块"有表现"的（松花或蟒带），也总有一块便宜的蒙头料
    if (!items.some((r) => r.songhua || r.mang)) for (let k = 1; k < 40; k++) { const r = makeJadeRough(s0 + 5000 + k * 131); if (r.songhua || r.mang) { items[2] = r; break; } }
    st.market = { day, items };
    ctx.store.save();
  }
  return st.market.items;
}

export function jadeMarket(ctx) {
  const st = ctx.store.state;
  const items = marketStock(ctx);
  const mask = h('div', { class: 'modal-mask' });
  const box = h('div', { class: 'modal', style: { background: 'rgba(16,18,16,0.97)', color: 'var(--text)', border: '1px solid var(--line-2)' } },
    h('h3', {}, '赌 石'),
    h('p', { style: { color: 'var(--text-2)' } }, '神仙难断寸玉。松花多半有绿，蟒带常伴好种，但只是多半。'),
  );
  const grid = h('div', { class: 'grid3' });
  items.forEach((r, i) => {
    const tags = [RINDS[r.rind].name, r.songhua ? '松花' : null, r.mang ? '蟒带' : null].filter(Boolean);
    const size = r.lump > 1.17 ? '大' : r.lump > 1.08 ? '中' : '小';
    const el = h('div', { class: 'card' + (r.sold ? ' sold' : ''), style: { padding: '10px 4px', opacity: r.sold ? 0.35 : 1 }, onclick: () => {
      if (r.sold) return;
      if (st.money < r.ask) { toast(ctx.ui, '金不够', true); return; }
      st.money -= r.ask; r.sold = true; ctx.store.save();
      sfx.coin(); buzz(20);
      mask.remove();
      ctx.goto('jadecut', { rough: r });
    } },
      h('div', { class: 'sw', style: { width: '58px', height: '50px', borderRadius: '52% 46% 50% 44% / 50% 54% 46% 50%', background: jadeCss(r) } }),
      h('div', { class: 'nm' }, size + '块'),
      h('div', { class: 'ds' }, tags.join('·')),
      h('div', { class: 'pr' }, r.sold ? '已买' : fmtMoney(r.ask) + ' 金'),
    );
    grid.append(el);
  });
  box.append(grid);
  box.append(h('div', { class: 'acts' }, h('button', { class: 'btn', style: { color: 'var(--text)', borderColor: 'var(--line-2)' }, onclick: () => { sfx.click(); mask.remove(); } }, '再看看')));
  mask.append(box);
  ctx.ui.append(mask);
}
