# 宝匠 · 网页 Demo（美术与手感基准）

从矿工到珠宝大师：**宝石线**（下矿 → 开石 → 设计 → 刻面 → 抛光 → 镶嵌 → 鉴定）与**翡翠线**（赌石 → 擦窗 · 打灯 · 切石 → 取料 → 成型 → 抛光 → 鉴定）的完整 3D 制作流程。经营部分只保留柜台与赌石摊（2D），完整设计见 `../docs/策划案-从矿工到珠宝大师.md`。

本目录是**美术标杆**，最终产品在 UrhoX（Lua）里实现；这里的着色器、判定、数值都可以照抄。

## 运行

```bash
npm install
npm run build
```

然后用浏览器打开 `index.html`（竖屏，手机尺寸最佳；桌面浏览器可用开发者工具切到 390×844）。

- `npm run dev`：监听改动自动重建
- `npm run lab`：构建材质实验页 `lab.html`（宝石英雄图）

## 怎么玩

- **柜台**：首次进入给铺子起名（会刻在戒圈内）。点柜里的作品看证书。
- **下矿**：点岩壁下镐，露出的矿瘤点一下收进矿篓；约三成是翡翠砾石。
- **开石**：锤（快，会敲裂晶体）/ 刻针（慢，安全）/ 灯（看清晶体位置）。露出够了就取出。
- **设计**：选切工，金线框是这块晶体里能放下的最大成品。
- **刻面**：按住磨，看刻度、听"叮"；在甜区松手自动下一层。
- **抛光**：手指擦，面一个个亮起来。
- **镶嵌**：选款式 / 金属 / 爪数，再点一下压一爪。
- **赌石**（柜台底栏）：三块毛料，只看得到皮（皮色、松花、蟒带）和开价。
- **切石**：擦窗（磨开皮看玉肉）/ 打灯（光晕越大种越老）/ 切石（划一条线，只有一刀）→ 涨或垮。
- **取料**：拖动金线，把颜色圈进去，避开裂和棉；手镯最值钱也最吃料。
- **成型**：按住磨，注意温度（太烫会起火裂）；**抛光**：来回擦出玻璃光。
- **品相**：七种宝石 + 翡翠，各五档并排；「盲看」遮住文字做排序测试。

## 调试入口（截图对比用）

| 参数 | 作用 |
|---|---|
| `?stage=mine&auto=1` | 下矿自动演示 |
| `?stage=strip&auto=half` / `auto=take` `&s=ruby` | 开石半开 / 取出 |
| `?stage=plan&s=sapphire` | 设计切工 |
| `?stage=facet&s=diamond&c=round` | 刻面 |
| `?stage=polish&s=ruby&auto=1` | 抛光 |
| `?stage=setting&k=pendant&m=platinum&auto=1` | 镶嵌 |
| `?stage=reveal&s=ruby&k=ring&m=gold` (`&rare=1` 星河孤品) | 宝石鉴定 |
| `?stage=jadecut&seed=21&auto=torch` / `torchrind` / `cut` | 翡翠：窗上打灯 / 皮上打灯 / 切石 |
| `?stage=jadeplan&seed=21` | 翡翠取料 |
| `?stage=jadeshape&k=bangle&auto=shape` | 成型（演示一半） |
| `?stage=jadeshape&k=cabochon&pv=1&jz=0.9&jc=1&jh=green&nocrack=1` | 直接看成品：`jz` 种 0–1，`jc` 色量 0–1，`jh` 色系 green/lavender/yellow/black/none |
| `?stage=reveal&jade=1&k=bangle&jz=0.85&jc=0.9&jh=green&nocrack=1` | 翡翠鉴定 |
| `?stage=compare&s=jade` | 翡翠五档对照（`s=ruby` 等看宝石） |

## 模块

| 目录 / 文件 | 内容 |
|---|---|
| `src/main.js` | 环节切换、输入、主循环 |
| `src/core/` | 渲染器（色调映射 + 泛光）、DOM UI 帮手与补间、合成音效、存档、粒子、程序纹理 |
| `src/env.js` | 两套摄影棚环境图（钻石高反差 / 彩宝翡翠）+ 金属环境 |
| `src/gem/poly.js` | 凸多面体：平面求交、顶点、体积、边 |
| `src/gem/cuts.js` | 切工（圆形明亮、椭圆、祖母绿形、公主方）与晶体习性 |
| `src/gem/gemShader.js` · `gem.js` | **宝石着色器**：多面体内光线追踪、色散、吸收、逐面抛光、包体、裂 |
| `src/gem/species.js` · `quality.js` · `rough.js` | 品种数据、判定与评语、原石生成 |
| `src/rock/` | 体素场 + Surface Nets、岩石材质 |
| `src/metal/jewelry.js` | 戒托、吊坠、爪、链、内圈刻字 |
| `src/jade/jadeNoise.js` | **翡翠料性场**（JS 与 GLSL 逐位一致） |
| `src/jade/jadeData.js` | 毛料生成、看皮线索、翡翠判定与价值 |
| `src/jade/jadeMat.js` | **翡翠体积着色器**（成品）+ 毛料皮壳 / 玉肉材质 |
| `src/jade/boulder.js` · `pick.js` | 毛料体素场；取料的纯计算（摆放矩阵、体积采样、最佳位置） |
| `src/stages/` | 每个环节一个文件（mine、strip、plan、facet、polish、setting、reveal、cabinet、compare、market、jadecut、jadeplan、jadeshape） |
| `devtools/subset_fonts.py` | 字体子集（改了文案要重跑） |

字体：思源宋体（Noto Serif SC）、马善政毛笔楷书（Ma Shan Zheng），均为 SIL OFL 1.1，许可证在 `assets/fonts/`。
