// 渲染器 + 轻量泛光。只有宝石的星点闪光会越过阈值，泛光让它们"化开"，而不是硬边白点。
import * as THREE from 'three';
import { EffectComposer } from 'three/examples/jsm/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/examples/jsm/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/examples/jsm/postprocessing/OutputPass.js';

export function makeRenderer(canvas, { bloom = true } = {}) {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: false, powerPreference: 'high-performance' });
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  renderer.setPixelRatio(dpr);
  renderer.toneMapping = THREE.NeutralToneMapping;
  renderer.toneMappingExposure = 1.0;
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.setClearColor(0x050403, 1);

  const composer = new EffectComposer(renderer);
  composer.setPixelRatio(dpr);
  const rp = new RenderPass(new THREE.Scene(), new THREE.PerspectiveCamera());
  composer.addPass(rp);
  const bp = new UnrealBloomPass(new THREE.Vector2(256, 256), 0.22, 0.25, 2.6);
  composer.addPass(bp);
  composer.addPass(new OutputPass());

  const api = {
    renderer, composer, bloomPass: bp, bloom,
    setSize(w, h) {
      renderer.setSize(w, h, false);
      composer.setSize(w, h);
      bp.resolution.set(w * 0.5, h * 0.5);
    },
    render(scene, camera, useBloom = true) {
      if (api.bloom && useBloom) {
        rp.scene = scene; rp.camera = camera;
        composer.render();
      } else {
        renderer.render(scene, camera);
      }
    },
  };
  return api;
}
