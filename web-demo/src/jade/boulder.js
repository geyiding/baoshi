// 翡翠毛料（砾石）的体素场：原始外形 + 深度（aux = 离皮面多深，用来区分皮壳 / 玉肉）。
import * as THREE from 'three';
import { Field, surfaceNets, fbm } from '../rock/field.js';

export function buildBoulderField(rough) {
  const N = 48, cell = 0.058;
  const half = (N - 1) * cell / 2;
  const f = new Field(N, N, N, cell, new THREE.Vector3(-half, -half, -half));
  const R0 = Math.min(half - 0.2, 0.9 + (rough.lump - 1) * 0.8);
  const s = rough.seed % 97;
  // 原始外形（皮面）：河床里滚出来的砾石，扁圆、有大起伏和小坑
  const depth = (x, y, z) => {
    const ex = x / 1.0, ey = y / 0.8, ez = z / 0.92;
    const L = Math.hypot(ex, ey, ez) || 1e-6;
    const R = R0 * (1 + 0.15 * fbm(x * 0.8, y * 0.8, z * 0.8, 3, s) + 0.035 * fbm(x * 3.2, y * 3.2, z * 3.2, 2, s + 4));
    return R - L;
  };
  f.fill((x, y, z) => ({ d: depth(x, y, z) * 4, m: 1 }));
  f.R0 = R0; f.depth = depth;
  return f;
}

// aux：顶点离原皮面有多深。皮面上 = 0（画皮壳），擦开 / 切开的面 > 0（画玉肉）
export function meshBoulder(field) {
  return surfaceNets(field, () => [1, 1, 1], { ao: 0.55, aoR: 0.25, aux: (m, x, y, z) => Math.max(0, Math.min(1, (field.depth(x, y, z) - 0.025) / 0.05)) });
}

