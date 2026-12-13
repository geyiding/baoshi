// 存档：钱、店号、矿篓、藏品。藏品只存"重建它所需的最小数据"（最终刻面平面 + 每面抛光 + 判定输入）。
const KEY = 'baoshi.demo.v1';

export const state = {
  money: 3000,
  shopName: '',
  trips: 0,
  haul: [],     // 还没开的原石
  pieces: [],   // { id, slot, rec, planes, polishArr, cutScale, grade, value, name, date, master }
};

export function load() {
  try {
    const s = JSON.parse(localStorage.getItem(KEY) || 'null');
    if (s && s.v === 1) Object.assign(state, s.data);
  } catch (e) { /* ignore */ }
}
export function save() {
  try { localStorage.setItem(KEY, JSON.stringify({ v: 1, data: state })); } catch (e) { /* ignore */ }
}
export function reset() {
  state.money = 3000; state.shopName = ''; state.trips = 0; state.haul = []; state.pieces = []; state.seeded = false;
  save();
}

// 平面序列化（保留 4 位小数）
export function packPlanes(planes) {
  return planes.map((p) => [+p.n.x.toFixed(4), +p.n.y.toFixed(4), +p.n.z.toFixed(4), +p.d.toFixed(4), p.tier || '']);
}
export function unpackPlanes(arr, V3) {
  return arr.map(([x, y, z, d, tier]) => ({ n: new V3(x, y, z).normalize(), d, tier }));
}
