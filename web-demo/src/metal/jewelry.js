// 金属件：戒圈 / 吊坠 + 爪镶。单位：毫米。宝石台面朝 +y（戒指）或 +z（吊坠）。
// 每根爪是一条曲线管，t=0 张开（直立）→ t=1 压下（扣住腰棱、伏在冠部边缘）。
import * as THREE from 'three';
import { METALS } from '../gem/species.js';

export function metalMaterial(env, metalId, extra = {}) {
  const m = METALS[metalId];
  return new THREE.MeshPhysicalMaterial({
    color: new THREE.Color().setRGB(...m.color, THREE.SRGBColorSpace),
    metalness: 1, roughness: m.rough, envMap: env.metal, envMapIntensity: 0.95,
    ...extra,
  });
}

// 宝石腰棱在方位 phi 上的半径（由平面算支撑距离）
export function girdleRadiusAt(planes, phi, y = 0) {
  const u = new THREE.Vector3(Math.cos(phi), 0, Math.sin(phi));
  let r = Infinity;
  for (const p of planes) {
    const k = p.n.dot(u);
    if (k > 1e-4) r = Math.min(r, (p.d - p.n.y * y) / k);
  }
  return r;
}

function engraveTexture(text) {
  const c = document.createElement('canvas');
  c.width = 1024; c.height = 64;
  const g = c.getContext('2d');
  g.clearRect(0, 0, 1024, 64);
  g.font = '600 38px "BS Serif", "Noto Serif SC", serif';
  g.textAlign = 'center'; g.textBaseline = 'middle';
  g.fillStyle = 'rgba(30,22,14,0.9)';
  g.fillText(text, 256, 34);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = THREE.RepeatWrapping;
  return t;
}

// 圆角矩形截面绕 z 轴扫一圈 = 戒圈
function bandGeometry(rIn, thick, width, seg = 160) {
  const prof = [];
  const rr = Math.min(thick, width) * 0.42;
  const corners = [
    [rIn + thick - rr, width / 2 - rr, 0], [rIn + rr, width / 2 - rr, Math.PI / 2],
    [rIn + rr, -width / 2 + rr, Math.PI], [rIn + thick - rr, -width / 2 + rr, Math.PI * 1.5],
  ];
  for (const [cx, cz, a0] of corners) {
    for (let i = 0; i <= 6; i++) {
      const a = a0 + (i / 6) * Math.PI / 2;
      // 内圈做"舒适弧"：内侧再鼓一点
      prof.push([cx + Math.cos(a) * rr, cz + Math.sin(a) * rr]);
    }
  }
  const P = prof.length;
  const pos = [], nor = [], idx = [];
  for (let s = 0; s <= seg; s++) {
    const t = (s / seg) * Math.PI * 2;
    const ct = Math.cos(t), st = Math.sin(t);
    // 顶部（戒托处）略加厚
    const top = Math.max(0, st);
    const bulge = 1 + 0.35 * Math.pow(top, 6);
    for (let i = 0; i < P; i++) {
      const [r, z] = prof[i];
      const rr2 = rIn + (r - rIn) * bulge;
      pos.push(rr2 * ct, rr2 * st, z * (1 + 0.25 * Math.pow(top, 6)));
    }
  }
  for (let s = 0; s < seg; s++) for (let i = 0; i < P; i++) {
    const a = s * P + i, b = s * P + (i + 1) % P, c = (s + 1) * P + i, d = (s + 1) * P + (i + 1) % P;
    idx.push(a, c, b, b, c, d);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  return g;
}

class Prong {
  constructor(mat, base, girdle, phi, gemTopY, crownInset, radius, up) {
    this.mat = mat; this.base = base; this.girdle = girdle; this.phi = phi;
    this.gemTopY = gemTopY; this.crownInset = crownInset; this.r = radius; this.up = up;
    this.t = 0;
    this.mesh = new THREE.Mesh(new THREE.BufferGeometry(), mat);
    this.mesh.castShadow = true;
    this.cap = new THREE.Mesh(new THREE.SphereGeometry(radius * 1.05, 16, 12), mat);
    this.build();
  }
  points(t) {
    const u = new THREE.Vector3(Math.cos(this.phi), 0, Math.sin(this.phi));
    const g = this.girdle;           // 腰棱外侧一点
    const b = this.base;
    const mid = b.clone().lerp(g, 0.55).addScaledVector(u, this.r * 0.6);
    const tipOpen = g.clone().addScaledVector(this.up, (this.gemTopY - g.y) + this.r * 2.5).addScaledVector(u, this.r * 0.4);
    const tipClosed = g.clone().addScaledVector(u, -this.crownInset).setY(this.gemTopY - (this.gemTopY - g.y) * 0.55);
    const tip = tipOpen.clone().lerp(tipClosed, t);
    const knee = g.clone().addScaledVector(this.up, this.r * 1.2 * (1 - t) + this.r * 0.9 * t).addScaledVector(u, this.r * 0.25 * t);
    return [b, mid, g, knee, tip];
  }
  build() {
    const pts = this.points(this.t);
    const curve = new THREE.CatmullRomCurve3(pts, false, 'centripetal');
    const geo = new THREE.TubeGeometry(curve, 28, this.r, 10, false);
    this.mesh.geometry.dispose();
    this.mesh.geometry = geo;
    this.cap.position.copy(pts[pts.length - 1]);
  }
  setT(t) { this.t = t; this.build(); }
}

// opts: { kind:'ring'|'pendant', metal, planes(宝石切工平面, 单位 R≈1), gemScaleMM, prongs:4|6, engrave }
export function buildJewelry(env, opts) {
  const group = new THREE.Group();
  const mat = metalMaterial(env, opts.metal);
  const planes = opts.planes;
  const S = opts.gemScaleMM;
  // 宝石尺寸
  let top = -Infinity, bot = Infinity;
  for (const p of planes) { if (p.n.y > 0.999) top = p.d; }
  // 亭部底尖：沿 -y 的支撑距离
  bot = -Infinity;
  for (const p of planes) { if (p.n.y < -0.2) bot = Math.max(bot, 0); }
  let culet = Infinity;
  const dn = new THREE.Vector3(0, -1, 0);
  // 求 -y 方向最远点：用顶点更稳，这里用近似：沿轴线与亭部平面求交
  for (const p of planes) { const k = p.n.dot(dn); if (k > 1e-4) culet = Math.min(culet, p.d / k); }
  const crownH = top * S, pavD = culet * S;
  const gemGroup = new THREE.Group();
  const head = new THREE.Group();
  group.add(head);
  head.add(gemGroup);
  const prongs = [];
  const n = opts.prongs || 4;
  const cutIsStep = planes.some((p) => p.tier === 'pav1');
  const offs = cutIsStep ? Math.PI / 4 : Math.PI / 4;
  const pr = Math.max(0.38, S * 0.13);
  const up = new THREE.Vector3(0, 1, 0);

  if (opts.kind === 'ring') {
    const rIn = 8.6, thick = 1.7, width = 2.3;
    const band = new THREE.Mesh(bandGeometry(rIn, thick, width), mat);
    band.castShadow = true;
    group.add(band);
    // 内圈刻字（店号）
    if (opts.engrave) {
      const tex = engraveTexture(opts.engrave);
      const inner = new THREE.Mesh(
        new THREE.CylinderGeometry(rIn + 0.02, rIn + 0.02, width * 0.55, 96, 1, true),
        new THREE.MeshBasicMaterial({ map: tex, transparent: true, side: THREE.BackSide, depthWrite: false })
      );
      inner.rotation.x = Math.PI / 2;
      inner.rotation.y = Math.PI * 0.75;
      group.add(inner);
    }
    // 戒托：宝石腰棱中心高度
    const seatY = rIn + thick + pavD * 0.82 + 0.4;
    head.position.set(0, seatY, 0);
    // 下托圈 + 中托圈
    const rG = girdleRadiusAt(planes, 0) * S;
    const basket1 = new THREE.Mesh(new THREE.TorusGeometry(rG * 0.92, pr * 0.55, 10, 64), mat);
    basket1.rotation.x = Math.PI / 2; basket1.position.y = -pavD * 0.22; head.add(basket1);
    const basket2 = new THREE.Mesh(new THREE.TorusGeometry(rG * 0.48, pr * 0.5, 10, 48), mat);
    basket2.rotation.x = Math.PI / 2; basket2.position.y = -pavD * 0.68; head.add(basket2);
    for (let i = 0; i < n; i++) {
      const phi = offs + (i / n) * Math.PI * 2;
      const rg = girdleRadiusAt(planes, phi) * S;
      const u = new THREE.Vector3(Math.cos(phi), 0, Math.sin(phi));
      const base = u.clone().multiplyScalar(Math.min(width * 0.45, rg * 0.3)).setY(-seatY + rIn + thick * 0.6);
      base.x = u.x * rg * 0.25; base.z = Math.max(-width * 0.4, Math.min(width * 0.4, u.z * rg * 0.5));
      const girdle = u.clone().multiplyScalar(rg + pr * 0.55).setY(0);
      const p = new Prong(mat, base, girdle, phi, crownH, pr * 0.9, pr, up);
      head.add(p.mesh); head.add(p.cap);
      prongs.push(p);
    }
  } else {
    // 吊坠：整个托头转到台面朝 +z
    head.rotation.x = Math.PI / 2;
    const rG = girdleRadiusAt(planes, 0) * S;
    const basket = new THREE.Mesh(new THREE.TorusGeometry(rG * 0.9, pr * 0.55, 10, 64), mat);
    basket.rotation.x = Math.PI / 2; basket.position.y = -pavD * 0.3; head.add(basket);
    const back = new THREE.Mesh(new THREE.TorusGeometry(rG * 0.45, pr * 0.5, 10, 48), mat);
    back.rotation.x = Math.PI / 2; back.position.y = -pavD * 0.72; head.add(back);
    for (let i = 0; i < n; i++) {
      const phi = offs + (i / n) * Math.PI * 2;
      const rg = girdleRadiusAt(planes, phi) * S;
      const u = new THREE.Vector3(Math.cos(phi), 0, Math.sin(phi));
      const base = u.clone().multiplyScalar(rg * 0.45).setY(-pavD * 0.72);
      const girdle = u.clone().multiplyScalar(rg + pr * 0.55).setY(0);
      const p = new Prong(mat, base, girdle, phi, crownH, pr * 0.9, pr, up);
      head.add(p.mesh); head.add(p.cap);
      prongs.push(p);
    }
    // 坠头（瓜子扣）+ 链
    const rTop = girdleRadiusAt(planes, -Math.PI / 2) * S;
    const bail = new THREE.Mesh(new THREE.TorusGeometry(1.5, 0.42, 12, 40), mat);
    bail.position.set(0, rTop + 2.2, -0.2);
    bail.rotation.y = Math.PI / 2;
    group.add(bail);
    const jump = new THREE.Mesh(new THREE.TorusGeometry(0.75, 0.25, 10, 28), mat);
    jump.position.set(0, rTop + 0.9, -0.2);
    group.add(jump);
    // 链：两条向上的悬链线
    const links = 64;
    const linkGeo = new THREE.TorusGeometry(0.55, 0.16, 8, 18);
    linkGeo.scale(1.35, 1, 1);
    const chain = new THREE.InstancedMesh(linkGeo, mat, links * 2);
    const m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), sc = new THREE.Vector3(1, 1, 1);
    let k = 0;
    for (const side of [-1, 1]) {
      let prev = new THREE.Vector3(0, rTop + 2.2 + 1.2, -0.2);
      for (let i = 0; i < links; i++) {
        const t = (i + 1) / links;
        const p = new THREE.Vector3(side * (Math.sin(t * Math.PI * 0.5) * 16), rTop + 3.4 + t * 46 - Math.sin(t * Math.PI) * 4, -0.2 - t * 6);
        const dir = p.clone().sub(prev).normalize();
        q.setFromUnitVectors(new THREE.Vector3(1, 0, 0), dir);
        if (i % 2) q.multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(1, 0, 0), Math.PI / 2));
        m4.compose(prev.clone().lerp(p, 0.5), q, sc);
        chain.setMatrixAt(k++, m4);
        prev = p;
      }
    }
    group.add(chain);
  }
  return {
    group, head, gemGroup, prongs, mat, crownH, pavD,
    setProngs(t) { prongs.forEach((p) => p.setT(t)); },
    dispose() { group.traverse((o) => { if (o.geometry) o.geometry.dispose(); }); mat.dispose(); },
  };
}
