// 开发用：起一个本地静态服务，用无头 Chromium 打开 emulator.html 渲染导出的场景并截图。
// 用法：node tests/emu/render.js <scene.json> <out.png> [display|linear|hdr|preview|blgl] [srgb=1]（blgl：BLGL 表面着色器真跑；EMU_QUERY=side=back 可翻转剔除面）
// 依赖：playwright；three.module.js 取自 web-demo/node_modules/three（先在 web-demo 里 npm install）。
const http = require('http');
const fs = require('fs');
const path = require('path');
const { chromium } = require('playwright');

const [, , sceneFile, outFile, mode = 'display', srgb = '1'] = process.argv;  // mode: display | linear | hdr（见 emulator.html）
const here = __dirname;
const threeCandidates = [
  process.env.THREE_MODULE,
  path.join(here, '../../web-demo/node_modules/three/build/three.module.js'),
].filter(Boolean);
const threePath = threeCandidates.find((p) => fs.existsSync(p));
if (!threePath) { console.error('three.module.js not found (set THREE_MODULE)'); process.exit(1); }
const threeCore = path.join(path.dirname(threePath), 'three.core.js');

const server = http.createServer((req, res) => {
  const url = decodeURIComponent(req.url.split('?')[0]);
  let file;
  if (url === '/emulator.html') file = path.join(here, 'emulator.html');
  else if (url === '/preview.html') file = path.join(here, 'preview.html');
  else if (url === '/blgl.html') file = path.join(here, 'blgl.html');
  else if (url.startsWith('/assets/')) file = path.join(here, '../..', url);
  else if (url === '/three.module.js') file = threePath;
  else if (url === '/three.core.js') file = threeCore;
  else if (url === '/scene.json') file = path.resolve(sceneFile);
  if (!file || !fs.existsSync(file)) { res.writeHead(404); res.end(); return; }
  const type = file.endsWith('.html') ? 'text/html' : file.endsWith('.js') ? 'text/javascript' : file.endsWith('.png') ? 'image/png' : file.endsWith('.shader') ? 'text/plain' : 'application/json';
  res.writeHead(200, { 'Content-Type': type });
  fs.createReadStream(file).pipe(res);
});

server.listen(0, async () => {
  const port = server.address().port;
  const scene = JSON.parse(fs.readFileSync(sceneFile, 'utf8'));
  const browser = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const page = await browser.newPage({ viewport: { width: scene.camera.w, height: scene.camera.h }, deviceScaleFactor: 1 });
  page.on('console', (m) => { if (m.type() === 'error') console.error('[page]', m.text()); });
  page.on('pageerror', (e) => console.error('[pageerror]', e.message));
  const pageName = mode === 'preview' ? 'preview.html' : (mode === 'blgl' ? 'blgl.html' : 'emulator.html');
  const extra = process.env.EMU_QUERY ? '&' + process.env.EMU_QUERY : '';
  await page.goto(`http://127.0.0.1:${port}/${pageName}?scene=scene.json&mode=${mode}&srgb=${srgb}${extra}`);
  await page.waitForFunction(() => window.__done === true, null, { timeout: 120000 });
  const canvas = await page.$('canvas');
  await canvas.screenshot({ path: outFile });
  await browser.close();
  server.close();
  console.log('rendered', outFile);
});
