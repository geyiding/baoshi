// 程序化贴图：木、丝绒、皮革、磨盘。全部 canvas 生成，零外部资源。
import * as THREE from 'three';

function mk(w, h, draw, repeat = null) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  draw(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c);
  t.colorSpace = THREE.SRGBColorSpace;
  t.anisotropy = 4;
  if (repeat) { t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(...repeat); }
  return t;
}

export function woodTexture(base = '#3b2618', repeat = [1, 1]) {
  return mk(512, 512, (g, w, h) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 140; i++) {
      const y = Math.random() * h, a = 0.05 + Math.random() * 0.12;
      g.strokeStyle = Math.random() < 0.5 ? `rgba(15,8,4,${a})` : `rgba(140,96,60,${a * 0.6})`;
      g.lineWidth = 0.5 + Math.random() * 2.5;
      g.beginPath(); g.moveTo(0, y);
      for (let x = 0; x <= w; x += 32) g.lineTo(x, y + Math.sin(x * 0.012 + i) * 6 + Math.sin(x * 0.05 + i * 3) * 1.5);
      g.stroke();
    }
    for (let i = 0; i < 4; i++) { // 节疤
      const x = Math.random() * w, y = Math.random() * h;
      const grd = g.createRadialGradient(x, y, 0, x, y, 18 + Math.random() * 14);
      grd.addColorStop(0, 'rgba(20,10,4,0.7)'); grd.addColorStop(1, 'rgba(20,10,4,0)');
      g.fillStyle = grd; g.beginPath(); g.ellipse(x, y, 40, 14, 0, 0, Math.PI * 2); g.fill();
    }
  }, repeat);
}

export function velvetTexture(base = '#16090d', repeat = [1, 1]) {
  return mk(256, 256, (g, w, h) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    const img = g.getImageData(0, 0, w, h);
    for (let i = 0; i < img.data.length; i += 4) {
      const n = (Math.random() - 0.5) * 14;
      img.data[i] = Math.max(0, img.data[i] + n); img.data[i + 1] = Math.max(0, img.data[i + 1] + n * 0.8); img.data[i + 2] = Math.max(0, img.data[i + 2] + n * 0.8);
    }
    g.putImageData(img, 0, 0);
  }, repeat);
}

export function leatherTexture(base = '#2b1c14', repeat = [2, 2]) {
  return mk(512, 512, (g, w, h) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    for (let i = 0; i < 2600; i++) {
      const x = Math.random() * w, y = Math.random() * h, r = 2 + Math.random() * 7;
      g.strokeStyle = `rgba(0,0,0,${0.06 + Math.random() * 0.08})`;
      g.lineWidth = 0.8;
      g.beginPath(); g.arc(x, y, r, 0, Math.PI * 2); g.stroke();
    }
    for (let i = 0; i < 30; i++) { // 磨损
      const x = Math.random() * w, y = Math.random() * h;
      const grd = g.createRadialGradient(x, y, 0, x, y, 60);
      grd.addColorStop(0, 'rgba(120,85,60,0.12)'); grd.addColorStop(1, 'rgba(120,85,60,0)');
      g.fillStyle = grd; g.fillRect(x - 60, y - 60, 120, 120);
    }
  }, repeat);
}

// 磨盘：同心细纹 + 径向反光，旋转时"看得出在转"
export function lapTexture(kind = 'steel') {
  return mk(1024, 1024, (g, w, h) => {
    const cx = w / 2, cy = h / 2;
    const base = kind === 'steel' ? [92, 96, 104] : kind === 'copper' ? [150, 92, 62] : [70, 74, 82];
    g.fillStyle = `rgb(${base.join(',')})`; g.fillRect(0, 0, w, h);
    for (let r = 20; r < w / 2; r += 1.3) {
      const k = (Math.random() - 0.5) * 30;
      g.strokeStyle = `rgba(${base[0] + k},${base[1] + k},${base[2] + k},0.55)`;
      g.lineWidth = 1;
      g.beginPath(); g.arc(cx, cy, r, 0, Math.PI * 2); g.stroke();
    }
    // 金刚砂颗粒
    for (let i = 0; i < 9000; i++) {
      const a = Math.random() * Math.PI * 2, r = 30 + Math.random() * (w / 2 - 30);
      g.fillStyle = `rgba(${Math.random() < 0.5 ? '30,30,34' : '210,214,222'},${Math.random() * 0.35})`;
      g.fillRect(cx + Math.cos(a) * r, cy + Math.sin(a) * r, 1.5, 1.5);
    }
    // 刻度 / 不对称污渍（让旋转可见）
    for (let i = 0; i < 5; i++) {
      const a = Math.random() * Math.PI * 2, r = 120 + Math.random() * 300;
      const grd = g.createRadialGradient(cx + Math.cos(a) * r, cy + Math.sin(a) * r, 0, cx + Math.cos(a) * r, cy + Math.sin(a) * r, 60);
      grd.addColorStop(0, 'rgba(20,18,16,0.35)'); grd.addColorStop(1, 'rgba(20,18,16,0)');
      g.fillStyle = grd; g.fillRect(0, 0, w, h);
    }
    g.fillStyle = '#222'; g.beginPath(); g.arc(cx, cy, 26, 0, Math.PI * 2); g.fill();
  });
}

export function radialGlow(color = 'rgba(255,200,140,1)') {
  return mk(128, 128, (g) => {
    const grd = g.createRadialGradient(64, 64, 0, 64, 64, 64);
    grd.addColorStop(0, color); grd.addColorStop(1, 'rgba(0,0,0,0)');
    g.fillStyle = grd; g.fillRect(0, 0, 128, 128);
  });
}
