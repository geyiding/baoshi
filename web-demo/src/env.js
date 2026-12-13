// 珠宝摄影棚环境光。
// 宝石的"火"和"闪"全部来自环境：大面积黑 + 几块高亮柔光箱 + 一圈小而极亮的点光。
// 黑是必须的：钻石里黑白相间的马赛克（明暗对比）就是观者自己挡住了光。
// 移植 UrhoX：离线把这个场景渲染成立方体贴图（RGBA8 对数编码，参考 ciqi 的 EnvData 做法），挂到宝石材质上。
import * as THREE from 'three';

function softTex(round = false) {
  const c = document.createElement('canvas');
  c.width = c.height = 128;
  const g = c.getContext('2d');
  if (round) {
    const grd = g.createRadialGradient(64, 64, 0, 64, 64, 64);
    grd.addColorStop(0, 'rgba(255,255,255,1)');
    grd.addColorStop(0.55, 'rgba(255,255,255,1)');
    grd.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = grd; g.fillRect(0, 0, 128, 128);
  } else {
    const grd = g.createLinearGradient(0, 0, 128, 0);
    grd.addColorStop(0, 'rgba(255,255,255,0)');
    grd.addColorStop(0.14, 'rgba(255,255,255,1)');
    grd.addColorStop(0.86, 'rgba(255,255,255,1)');
    grd.addColorStop(1, 'rgba(255,255,255,0)');
    g.fillStyle = grd; g.fillRect(0, 0, 128, 128);
    const g2 = g.createLinearGradient(0, 0, 0, 128);
    g2.addColorStop(0, 'rgba(0,0,0,1)'); g2.addColorStop(0.1, 'rgba(0,0,0,0)'); g2.addColorStop(0.9, 'rgba(0,0,0,0)'); g2.addColorStop(1, 'rgba(0,0,0,1)');
    g.globalCompositeOperation = 'destination-out';
    g.fillStyle = g2; g.fillRect(0, 0, 128, 128);
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}

function lightCard(scene, tex, w, h, color, intensity, pos, look = [0, 0, 0]) {
  const m = new THREE.Mesh(
    new THREE.PlaneGeometry(w, h),
    new THREE.MeshBasicMaterial({ color: new THREE.Color(color).multiplyScalar(intensity), map: tex, transparent: true, side: THREE.DoubleSide, depthWrite: false, toneMapped: false })
  );
  m.position.set(...pos);
  m.lookAt(...look);
  scene.add(m);
  return m;
}

function studioScene({ warm = 1.0, room = 0x29282a, roomI = 1, spots = 1, front = 0 } = {}) {
  const scene = new THREE.Scene();
  const soft = softTex(false), round = softTex(true);
  // 暗房：上方略亮，地面（丝绒台）极暗
  const roomGeo = new THREE.SphereGeometry(50, 48, 24);
  const cols = [];
  const pos = roomGeo.getAttribute('position');
  const base = new THREE.Color(room).multiplyScalar(roomI);
  for (let i = 0; i < pos.count; i++) {
    const y = pos.getY(i) / 50;
    const z = pos.getZ(i) / 50;
    // 观者方向（+z，略高）压黑，形成钻石的明暗马赛克
    const viewer = Math.max(0, z) * Math.max(0, 1 - Math.abs(y - 0.3) * 1.6);
    // 顶部只是"不那么黑"：亮度主要交给灯箱和点光，否则台面会被一整片亮穹顶洗白
    const k = (0.22 + 1.7 * Math.pow(Math.max(0, y), 2)) * (1 - (front > 0 ? 0 : 0.92) * viewer) * (y < -0.05 ? 0.25 : 1);
    const c = base.clone().multiplyScalar(k);
    cols.push(c.r, c.g, c.b);
  }
  roomGeo.setAttribute('color', new THREE.Float32BufferAttribute(cols, 3));
  scene.add(new THREE.Mesh(roomGeo, new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.BackSide, toneMapped: false })));

  const key = new THREE.Color(1.0, 0.95 * warm + (1 - warm), 0.88 * warm + (1 - warm));
  // 顶部大柔光箱（台面亮的来源）
  // 拆成四条（正上方留黑缝，像摄影师在宝石头顶挡的黑卡）：台面上出现明暗条纹，而不是一整片白
  for (const x of [-14, -6, 6, 14]) lightCard(scene, soft, 5, 26, key, 4.4, [x, 24, -2]);
  // 左右两条竖长灯带（侧面火彩）
  lightCard(scene, soft, 4, 26, key, 8.0, [-20, 6, 2]);
  lightCard(scene, soft, 3.2, 22, 0xd8e2ff, 6.0, [19, 5, -5]);
  // 背后一条暖色轮廓
  lightCard(scene, soft, 20, 3, 0xffd9a8, 3.5, [0, 9, -22]);
  // 有色宝石：观者身后一块大柔光（光从正面进、经亭部反射回来，透出体色）
  if (front > 0) {
    lightCard(scene, soft, 34, 15, key, front, [0, 7, 24]);
    lightCard(scene, soft, 14, 8, key, front * 0.8, [0, 16, 18]);
  }
  // 一圈小而极亮的点光：闪烁（scintillation）
  const ring = [
    [-9, 20, 8], [9, 21, 6], [-14, 15, -9], [13, 17, -10], [0, 22, 11], [-4, 16, -16], [5, 15, -17],
    [-17, 11, 4], [17, 12, 1], [-7, 25, -2], [7, 24, -1], [0, 13, -20], [-12, 22, -3], [12, 22, 3],
  ];
  ring.forEach((p, i) => {
    const col = i % 3 === 0 ? 0xfff3df : i % 3 === 1 ? 0xffffff : 0xe8efff;
    lightCard(scene, round, 1.1, 1.1, col, 60 * spots, p);
  });
  return { scene, dispose: () => { soft.dispose(); round.dispose(); } };
}

// 宝石用：带 mip 的 HDR 立方体贴图（textureLod 模拟磨砂面）
function renderCube(renderer, opts) {
  const { scene, dispose } = studioScene(opts);
  const rt = new THREE.WebGLCubeRenderTarget(opts.size || 256, {
    type: THREE.HalfFloatType, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter, magFilter: THREE.LinearFilter,
  });
  const cam = new THREE.CubeCamera(0.1, 100, rt);
  const prevTM = renderer.toneMapping;
  renderer.toneMapping = THREE.NoToneMapping;
  cam.update(renderer, scene);
  renderer.toneMapping = prevTM;
  scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); if (o.material) o.material.dispose(); });
  dispose();
  return rt.texture;
}

// 两套宝石环境：contrast（钻石/翠榴石：观者方向压黑，出明暗马赛克与火彩）与 color（有色宝石：正面柔光透出体色）
export function buildGemEnv(renderer, opts = {}) {
  const cubeColor = renderCube(renderer, { ...opts, front: 1.15 });
  const { scene, dispose } = studioScene(opts);
  const rt = new THREE.WebGLCubeRenderTarget(opts.size || 256, {
    type: THREE.HalfFloatType,
    generateMipmaps: true,
    minFilter: THREE.LinearMipmapLinearFilter,
    magFilter: THREE.LinearFilter,
  });
  const cam = new THREE.CubeCamera(0.1, 100, rt);
  const prevTM = renderer.toneMapping;
  renderer.toneMapping = THREE.NoToneMapping;
  cam.update(renderer, scene);
  renderer.toneMapping = prevTM;
  // 金属用：PMREM 预过滤
  const pmrem = new THREE.PMREMGenerator(renderer);
  const metal = pmrem.fromScene(scene, 0.02).texture;
  pmrem.dispose();
  scene.traverse((o) => { if (o.geometry) o.geometry.dispose(); if (o.material) o.material.dispose(); });
  dispose();
  return { cube: rt.texture, cubeColor, metal };
}

// 地面接触阴影（柔和径向暗斑）
let shadowTex = null;
export function makeContactShadow(radius, opacity = 0.6) {
  if (!shadowTex) {
    const c = document.createElement('canvas');
    c.width = c.height = 256;
    const g = c.getContext('2d');
    const grd = g.createRadialGradient(128, 128, 0, 128, 128, 128);
    grd.addColorStop(0, 'rgba(0,0,0,0.9)');
    grd.addColorStop(0.35, 'rgba(0,0,0,0.55)');
    grd.addColorStop(0.7, 'rgba(0,0,0,0.15)');
    grd.addColorStop(1, 'rgba(0,0,0,0)');
    g.fillStyle = grd; g.fillRect(0, 0, 256, 256);
    shadowTex = new THREE.CanvasTexture(c);
  }
  const m = new THREE.Mesh(
    new THREE.PlaneGeometry(1, 1),
    new THREE.MeshBasicMaterial({ map: shadowTex, transparent: true, opacity, depthWrite: false })
  );
  m.rotation.x = -Math.PI / 2;
  m.scale.set(radius * 2, radius * 2, 1);
  m.renderOrder = -1;
  return m;
}

// 背景渐变贴图（场景背景，不用 CSS，以便泛光后处理）
export function gradientBg(stops, w = 4, h = 512, radial = null) {
  const c = document.createElement('canvas');
  c.width = radial ? 512 : w; c.height = h;
  const g = c.getContext('2d');
  const grd = g.createLinearGradient(0, 0, 0, h);
  stops.forEach(([t, col]) => grd.addColorStop(t, col));
  g.fillStyle = grd; g.fillRect(0, 0, c.width, h);
  if (radial) {
    for (const r of radial) {
      const rg = g.createRadialGradient(r.x * c.width, r.y * h, 0, r.x * c.width, r.y * h, r.r * h);
      rg.addColorStop(0, r.color); rg.addColorStop(1, 'rgba(0,0,0,0)');
      g.fillStyle = rg; g.fillRect(0, 0, c.width, h);
    }
  }
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  return t;
}
