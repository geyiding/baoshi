// 离线烘焙珠宝摄影棚 HDR 环境图集与立方体贴图（匹配 web-demo/src/env.js）
// 输出到 assets/Textures/Env/:
//   StudioContrastAtlas.png + .xml (256x1024 RGBA8, 8 档粗糙度条带, log2 编码 lo=-14 span=24)
//   StudioColorAtlas.png    + .xml (同上, front=1.15)
//   Studio_{PosX,NegX,PosY,NegY,PosZ,NegZ}.png + Studio.xml (256x256 sRGB 立方体贴图)
import fs from 'node:fs';
import path from 'node:path';
import { execFileSync } from 'node:child_process';

const ROOT = path.resolve('c:/Users/Administrator/Desktop/从矿工到珠宝大师');
const OUT = path.join(ROOT, 'assets/Textures/Env');
const PY = 'C:/Users/Administrator/.taptap-maker/python/uv/cpython-3.12-windows-x86_64-none/python.exe';

const LOG_MIN = -14.0;
const LOG_SPAN = 24.0;
const ATLAS_W = 256;
const STRIP_H = 128;
const ROUGH_STOPS = [0.01, 0.06, 0.13, 0.22, 0.35, 0.52, 0.72, 1.0];

function srgbToLin(c) {
  return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4);
}
function linToSrgb(c) {
  c = Math.max(0, Math.min(1, c));
  return c <= 0.0031308 ? c * 12.92 : 1.055 * Math.pow(c, 1 / 2.4) - 0.055;
}
function hexLin(h) {
  return [srgbToLin(((h >> 16) & 255) / 255), srgbToLin(((h >> 8) & 255) / 255), srgbToLin((h & 255) / 255)];
}
function mul3(c, s) { return [c[0] * s, c[1] * s, c[2] * s]; }

function makeCard(w, h, col, intensity, pos, round = false) {
  const look = [0, 0, 0];
  let zx = look[0] - pos[0], zy = look[1] - pos[1], zz = look[2] - pos[2];
  const zl = Math.hypot(zx, zy, zz) || 1;
  zx /= zl; zy /= zl; zz /= zl;
  let xx = -zz, xy = 0, xz = zx; // cross(up=(0,1,0), z)
  let xl = Math.hypot(xx, xy, xz);
  if (xl < 1e-6) { xx = 1; xy = 0; xz = 0; xl = 1; }
  xx /= xl; xy /= xl; xz /= xl;
  const yx = zy * xz - zz * xy;
  const yy = zz * xx - zx * xz;
  const yz = zx * xy - zy * xx;
  const dist = Math.hypot(pos[0], pos[1], pos[2]);
  return {
    w, h, col: mul3(col, intensity), pos, n: [zx, zy, zz], x: [xx, xy, xz], y: [yx, yy, yz],
    round, dist, dotPN: pos[0] * zx + pos[1] * zy + pos[2] * zz,
  };
}

function buildCards(front = 0, warm = 1.0, spots = 1.0) {
  const key = [
    srgbToLin(1.0),
    srgbToLin(0.95 * warm + (1 - warm)),
    srgbToLin(0.88 * warm + (1 - warm)),
  ];
  const cards = [];
  for (const x of [-14, -6, 6, 14]) cards.push(makeCard(5, 26, key, 4.4, [x, 24, -2], false));
  cards.push(makeCard(4, 26, key, 8.0, [-20, 6, 2], false));
  cards.push(makeCard(3.2, 22, hexLin(0xd8e2ff), 6.0, [19, 5, -5], false));
  cards.push(makeCard(20, 3, hexLin(0xffd9a8), 3.5, [0, 9, -22], false));
  if (front > 0) {
    cards.push(makeCard(34, 15, key, front, [0, 7, 24], false));
    cards.push(makeCard(14, 8, key, front * 0.8, [0, 16, 18], false));
  }
  const ring = [
    [-9, 20, 8], [9, 21, 6], [-14, 15, -9], [13, 17, -10], [0, 22, 11], [-4, 16, -16], [5, 15, -17],
    [-17, 11, 4], [17, 12, 1], [-7, 25, -2], [7, 24, -1], [0, 13, -20], [-12, 22, -3], [12, 22, 3],
  ];
  ring.forEach((p, i) => {
    const hex = i % 3 === 0 ? 0xfff3df : i % 3 === 1 ? 0xffffff : 0xe8efff;
    cards.push(makeCard(1.1, 1.1, hexLin(hex), 60 * spots, p, true));
  });
  // Sort far-to-near so nearer cards overwrite correctly
  cards.sort((a, b) => b.dist - a.dist);
  return { cards, base: hexLin(0x29282a) };
}

// UrhoX direction (dx, dy, dz) -> Three.js (dx, dy, -dz)
function shadeDir(dx, dy, dz, scene, front) {
  const tx = dx, ty = dy, tz = -dz;
  const viewer = Math.max(0, tz) * Math.max(0, 1 - Math.abs(ty - 0.3) * 1.6);
  const k = (0.22 + 1.7 * Math.pow(Math.max(0, ty), 2)) * (1 - (front > 0 ? 0 : 0.92) * viewer) * (ty < -0.05 ? 0.25 : 1);
  let r = scene.base[0] * k, g = scene.base[1] * k, b = scene.base[2] * k;
  for (const c of scene.cards) {
    const dn = tx * c.n[0] + ty * c.n[1] + tz * c.n[2];
    if (Math.abs(dn) < 1e-6) continue;
    const t = c.dotPN / dn;
    if (t <= 0) continue;
    const hx = tx * t - c.pos[0], hy = ty * t - c.pos[1], hz = tz * t - c.pos[2];
    const u = (hx * c.x[0] + hy * c.x[1] + hz * c.x[2]) / c.w + 0.5;
    const v = (hx * c.y[0] + hy * c.y[1] + hz * c.y[2]) / c.h + 0.5;
    if (u < 0 || u > 1 || v < 0 || v > 1) continue;
    let a;
    if (c.round) {
      const dist = Math.hypot(u - 0.5, v - 0.5) * 2;
      a = dist <= 0.55 ? 1 : (dist >= 1 ? 0 : 1 - (dist - 0.55) / 0.45);
    } else {
      const ax = Math.max(0, Math.min(1, Math.min(u / 0.14, (1 - u) / 0.14)));
      const ay = Math.max(0, Math.min(1, Math.min(v / 0.10, (1 - v) / 0.10)));
      a = ax * ay;
    }
    if (a > 0) {
      r = r * (1 - a) + c.col[0] * a;
      g = g * (1 - a) + c.col[1] * a;
      b = b * (1 - a) + c.col[2] * a;
    }
  }
  return [r, g, b];
}

function equirectDirs(w, h) {
  const dirs = new Float32Array(w * h * 3);
  for (let py = 0; py < h; py++) {
    const v = (py + 0.5) / h;
    const th = v * Math.PI;
    const st = Math.sin(th), ct = Math.cos(th);
    for (let px = 0; px < w; px++) {
      const u = (px + 0.5) / w;
      const lon = (u - 0.5) * 2 * Math.PI;
      const i = (py * w + px) * 3;
      dirs[i] = st * Math.sin(lon);
      dirs[i + 1] = ct;
      dirs[i + 2] = st * Math.cos(lon);
    }
  }
  return dirs;
}

function solidAngles(w, h) {
  const sa = new Float32Array(w * h);
  for (let py = 0; py < h; py++) {
    const th0 = (py / h) * Math.PI;
    const th1 = ((py + 1) / h) * Math.PI;
    const val = (Math.cos(th0) - Math.cos(th1)) * (2 * Math.PI / w);
    sa.fill(val, py * w, (py + 1) * w);
  }
  return sa;
}

function bakeAtlas(name, front) {
  const scene = buildCards(front);
  // 2x2 supersample to 256x128 for crisp lod=0, and 96x48 source for GGX filtered mip strips
  const hiW = 512, hiH = 256;
  const hiDirs = equirectDirs(hiW, hiH);
  const hiCol = new Float32Array(hiW * hiH * 3);
  for (let i = 0; i < hiW * hiH; i++) {
    const [r, g, b] = shadeDir(hiDirs[i * 3], hiDirs[i * 3 + 1], hiDirs[i * 3 + 2], scene, front);
    hiCol[i * 3] = r; hiCol[i * 3 + 1] = g; hiCol[i * 3 + 2] = b;
  }

  const baseW = ATLAS_W, baseH = STRIP_H;
  const baseCol = new Float32Array(baseW * baseH * 3);
  for (let py = 0; py < baseH; py++) {
    for (let px = 0; px < baseW; px++) {
      let r = 0, g = 0, b = 0;
      for (let sy = 0; sy < 2; sy++) for (let sx = 0; sx < 2; sx++) {
        const idx = ((py * 2 + sy) * hiW + (px * 2 + sx)) * 3;
        r += hiCol[idx]; g += hiCol[idx + 1]; b += hiCol[idx + 2];
      }
      const o = (py * baseW + px) * 3;
      baseCol[o] = r * 0.25; baseCol[o + 1] = g * 0.25; baseCol[o + 2] = b * 0.25;
    }
  }

  // Downsampled source 64x32 for fast GGX prefiltering on strips 1..7
  const sw = 64, sh = 32;
  const srcDirs = equirectDirs(sw, sh);
  const srcSA = solidAngles(sw, sh);
  const srcCol = new Float32Array(sw * sh * 3);
  for (let py = 0; py < sh; py++) {
    for (let px = 0; px < sw; px++) {
      let r = 0, g = 0, b = 0;
      for (let sy = 0; sy < 4; sy++) for (let sx = 0; sx < 4; sx++) {
        const idx = ((py * 4 + sy) * baseW + (px * 4 + sx)) * 3;
        r += baseCol[idx]; g += baseCol[idx + 1]; b += baseCol[idx + 2];
      }
      const o = (py * sw + px) * 3;
      srcCol[o] = r / 16; srcCol[o + 1] = g / 16; srcCol[o + 2] = b / 16;
    }
  }

  const outRGBA = Buffer.alloc(ATLAS_W * STRIP_H * ROUGH_STOPS.length * 4);
  const dstDirs = equirectDirs(ATLAS_W, STRIP_H);

  const encode = (val) => {
    const v = Math.max(val, Math.pow(2, LOG_MIN));
    const t = Math.max(0, Math.min(1, (Math.log2(v) - LOG_MIN) / LOG_SPAN));
    return Math.round(t * 255);
  };

  for (let sIdx = 0; sIdx < ROUGH_STOPS.length; sIdx++) {
    const rough = ROUGH_STOPS[sIdx];
    const yOff = sIdx * ATLAS_W * STRIP_H * 4;
    if (sIdx === 0) {
      for (let i = 0; i < ATLAS_W * STRIP_H; i++) {
        outRGBA[yOff + i * 4] = encode(baseCol[i * 3]);
        outRGBA[yOff + i * 4 + 1] = encode(baseCol[i * 3 + 1]);
        outRGBA[yOff + i * 4 + 2] = encode(baseCol[i * 3 + 2]);
        outRGBA[yOff + i * 4 + 3] = 255;
      }
    } else {
      const a = Math.max(rough * rough, 0.008);
      const a2 = a * a;
      const nSrc = sw * sh;
      // Prefilter at 128x64 then bilinear upsample to 256x128 for smooth gradients
      const fw = 128, fh = 64;
      const fDirs = equirectDirs(fw, fh);
      const fCol = new Float32Array(fw * fh * 3);
      for (let i = 0; i < fw * fh; i++) {
        const rx = fDirs[i * 3], ry = fDirs[i * 3 + 1], rz = fDirs[i * 3 + 2];
        let sr = 0, sg = 0, sb = 0, wsum = 0;
        for (let j = 0; j < nSrc; j++) {
          const c = rx * srcDirs[j * 3] + ry * srcDirs[j * 3 + 1] + rz * srcDirs[j * 3 + 2];
          if (c <= 0) continue;
          const nh2 = Math.max(0, Math.min(1, (1 + c) * 0.5));
          const dd = nh2 * (a2 - 1) + 1;
          const D = a2 / (Math.PI * dd * dd);
          const w = D * c * srcSA[j];
          sr += srcCol[j * 3] * w;
          sg += srcCol[j * 3 + 1] * w;
          sb += srcCol[j * 3 + 2] * w;
          wsum += w;
        }
        const inv = wsum > 1e-12 ? 1 / wsum : 0;
        fCol[i * 3] = sr * inv; fCol[i * 3 + 1] = sg * inv; fCol[i * 3 + 2] = sb * inv;
      }
      for (let py = 0; py < STRIP_H; py++) {
        const fy = (py + 0.5) / STRIP_H * fh - 0.5;
        const y0 = Math.max(0, Math.min(fh - 1, Math.floor(fy)));
        const y1 = Math.min(fh - 1, y0 + 1);
        const ty = Math.max(0, fy - y0);
        for (let px = 0; px < ATLAS_W; px++) {
          const fx = (px + 0.5) / ATLAS_W * fw - 0.5;
          const x0 = ((Math.floor(fx) % fw) + fw) % fw;
          const x1 = (x0 + 1) % fw;
          const tx = fx - Math.floor(fx);
          const w00 = (1 - tx) * (1 - ty), w10 = tx * (1 - ty), w01 = (1 - tx) * ty, w11 = tx * ty;
          const i00 = (y0 * fw + x0) * 3, i10 = (y0 * fw + x1) * 3;
          const i01 = (y1 * fw + x0) * 3, i11 = (y1 * fw + x1) * 3;
          const r = fCol[i00] * w00 + fCol[i10] * w10 + fCol[i01] * w01 + fCol[i11] * w11;
          const g = fCol[i00 + 1] * w00 + fCol[i10 + 1] * w10 + fCol[i01 + 1] * w01 + fCol[i11 + 1] * w11;
          const b = fCol[i00 + 2] * w00 + fCol[i10 + 2] * w10 + fCol[i01 + 2] * w01 + fCol[i11 + 2] * w11;
          const oi = yOff + (py * ATLAS_W + px) * 4;
          outRGBA[oi] = encode(r);
          outRGBA[oi + 1] = encode(g);
          outRGBA[oi + 2] = encode(b);
          outRGBA[oi + 3] = 255;
        }
      }
    }
    console.log(`[${name}] strip ${sIdx} rough=${rough} done`);
  }

  const rawBin = path.join(OUT, `${name}.rgba`);
  const outPng = path.join(OUT, `${name}.png`);
  fs.writeFileSync(rawBin, outRGBA);
  execFileSync(PY, [
    '-c',
    `from PIL import Image; import os; data=open(r'${rawBin}','rb').read(); Image.frombytes('RGBA',(${ATLAS_W},${STRIP_H * ROUGH_STOPS.length}),data).save(r'${outPng}',optimize=True); os.remove(r'${rawBin}')`
  ]);
  fs.writeFileSync(path.join(OUT, `${name}.xml`), `<texture>\n    <srgb enable="false" />\n    <mipmap enable="false" />\n    <filter mode="bilinear" />\n    <address coord="u" mode="wrap" />\n    <address coord="v" mode="clamp" />\n</texture>\n`);
}

function bakeCubemap() {
  const scene = buildCards(0);
  const N = 256;
  const faces = ['PosX', 'NegX', 'PosY', 'NegY', 'PosZ', 'NegZ'];
  for (const face of faces) {
    const buf = Buffer.alloc(N * N * 3);
    for (let py = 0; py < N; py++) {
      const tc = 2 * ((py + 0.5) / N) - 1;
      for (let px = 0; px < N; px++) {
        const sc = 2 * ((px + 0.5) / N) - 1;
        let x, y, z;
        if (face === 'PosX') { x = 1; y = -tc; z = -sc; }
        else if (face === 'NegX') { x = -1; y = -tc; z = sc; }
        else if (face === 'PosY') { x = sc; y = 1; z = tc; }
        else if (face === 'NegY') { x = sc; y = -1; z = -tc; }
        else if (face === 'PosZ') { x = sc; y = -tc; z = 1; }
        else { x = -sc; y = -tc; z = -1; }
        const l = Math.hypot(x, y, z);
        const [r, g, b] = shadeDir(x / l, y / l, z / l, scene, 0);
        const o = (py * N + px) * 3;
        buf[o] = Math.round(linToSrgb(r) * 255);
        buf[o + 1] = Math.round(linToSrgb(g) * 255);
        buf[o + 2] = Math.round(linToSrgb(b) * 255);
      }
    }
    const rawBin = path.join(OUT, `Studio_${face}.rgb`);
    const outPng = path.join(OUT, `Studio_${face}.png`);
    fs.writeFileSync(rawBin, buf);
    execFileSync(PY, [
      '-c',
      `from PIL import Image; import os; data=open(r'${rawBin}','rb').read(); Image.frombytes('RGB',(${N},${N}),data).save(r'${outPng}',optimize=True); os.remove(r'${rawBin}')`
    ]);
  }
  fs.writeFileSync(
    path.join(OUT, 'Studio.xml'),
    '<cubemap>\n' + faces.map((f) => `    <face name="Studio_${f}.png" />`).join('\n') + '\n</cubemap>\n'
  );
  console.log('[Studio] cubemap baked');
}

fs.mkdirSync(OUT, { recursive: true });
bakeAtlas('StudioContrastAtlas', 0);
bakeAtlas('StudioColorAtlas', 1.15);
bakeCubemap();
