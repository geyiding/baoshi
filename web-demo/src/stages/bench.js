// 工作台场景：开石 / 设计 / 刻面 / 抛光 / 镶嵌共用。
// 一盏暖色台灯（主光，投影）+ 冷色轮廓光 + 极暗环境；背景是近黑的暖棕渐变，宝石是唯一亮点。
import * as THREE from 'three';
import { gradientBg, makeContactShadow } from '../env.js';
import { leatherTexture, woodTexture } from '../core/tex.js';

export function makeBench(ctx, {
  fov = 36, cam = [0, 2.2, 8.6], look = [0, 0, 0], floorY = -1.4, floor = 'leather', keyPos = [-3.2, 6.5, 3.5], keyI = 70, rimI = 1.2,
  bg = null, shadowR = 1.6,
} = {}) {
  const scene = new THREE.Scene();
  scene.background = bg || gradientBg([[0, '#0b0908'], [0.55, '#080605'], [1, '#040303']], 4, 512, [{ x: 0.5, y: 0.5, r: 0.5, color: 'rgba(72,56,42,0.28)' }]);
  const camera = new THREE.PerspectiveCamera(fov, ctx.w / ctx.h, 0.05, 80);
  camera.position.set(...cam);
  const target = new THREE.Vector3(...look);
  camera.lookAt(target);

  scene.add(new THREE.HemisphereLight(0x8a7a68, 0x0b0807, 0.22));
  const key = new THREE.SpotLight(0xffe6c4, keyI, 30, 0.55, 0.75, 1.4);
  key.position.set(...keyPos);
  key.target.position.set(look[0], look[1] - 0.3, look[2]);
  key.castShadow = true;
  key.shadow.mapSize.set(1024, 1024);
  key.shadow.bias = -0.0004; key.shadow.normalBias = 0.03;
  key.shadow.camera.near = 2; key.shadow.camera.far = 20;
  scene.add(key, key.target);
  const rim = new THREE.DirectionalLight(0x9db4d6, rimI);
  rim.position.set(4, 2.5, -5);
  scene.add(rim);
  const fill = new THREE.DirectionalLight(0xffd6a8, 0.25);
  fill.position.set(3, 1, 6);
  scene.add(fill);

  let floorMesh = null;
  if (floor) {
    const map = floor === 'wood' ? woodTexture('#2c1b10', [2, 2]) : leatherTexture('#22160f', [3, 3]);
    floorMesh = new THREE.Mesh(new THREE.CircleGeometry(9, 64), new THREE.MeshStandardMaterial({ map, roughness: 0.78, metalness: 0 }));
    floorMesh.rotation.x = -Math.PI / 2;
    floorMesh.position.y = floorY;
    floorMesh.receiveShadow = true;
    scene.add(floorMesh);
    // 地面边缘渐隐进黑暗
    const ring = new THREE.Mesh(new THREE.RingGeometry(3.2, 9.2, 64, 1), new THREE.ShaderMaterial({
      transparent: true, depthWrite: false,
      vertexShader: 'varying vec2 vP; void main(){ vP = position.xy; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.0); }',
      fragmentShader: 'varying vec2 vP; void main(){ float r = length(vP); gl_FragColor = vec4(0.012,0.01,0.009, smoothstep(3.2, 7.5, r)); }',
    }));
    ring.rotation.x = -Math.PI / 2;
    ring.position.y = floorY + 0.002;
    scene.add(ring);
  }
  const shadow = makeContactShadow(shadowR, 0.55);
  shadow.position.y = floorY + 0.004;
  scene.add(shadow);

  return {
    scene, camera, target, key, rim, fill, floor: floorMesh, shadow,
    resize(w, h) { camera.aspect = w / h; camera.updateProjectionMatrix(); },
  };
}

// 拖动旋转（带惯性）：给 group 做"手里转石头"的手感
export class Turn {
  constructor(obj, { yaw = 0, pitch = 0.35, minP = -1.2, maxP = 1.2, auto = 0 } = {}) {
    this.obj = obj; this.yaw = yaw; this.pitch = pitch; this.minP = minP; this.maxP = maxP;
    this.vy = 0; this.vp = 0; this.auto = auto; this.drag = false;
  }
  start() { this.drag = true; this.vy = 0; this.vp = 0; }
  move(dx, dy) {
    this.yaw += dx * 0.011; this.pitch = Math.max(this.minP, Math.min(this.maxP, this.pitch + dy * 0.009));
    this.vy = dx * 0.011 * 60; this.vp = dy * 0.009 * 60;
  }
  end() { this.drag = false; }
  update(dt) {
    if (!this.drag) {
      this.yaw += this.vy * dt; this.pitch = Math.max(this.minP, Math.min(this.maxP, this.pitch + this.vp * dt));
      const k = Math.exp(-dt * 3.2);
      this.vy *= k; this.vp *= k;
      this.yaw += this.auto * dt;
    }
    this.obj.rotation.set(this.pitch, this.yaw, 0, 'XYZ');
  }
}
