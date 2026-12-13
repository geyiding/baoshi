# 为网页 Demo 生成 woff2 字体子集：思源宋体（400 / 600）+ 马善政毛笔楷书（印章字与横幅）
# 字表 = src/ 与 index.html 里出现的全部字 + GB2312 一级常用字（店号可随意输入）+ ASCII + 常用标点
# 依赖：pip install fonttools brotli；npm i @fontsource/noto-serif-sc @fontsource/ma-shan-zheng
# 用法：FONTSOURCE=path/to/node_modules/@fontsource python3 devtools/subset_fonts.py
import re, glob, os
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.merge import Merger
from fontTools.merge.options import Options as MOpts

FS = os.environ.get('FONTSOURCE', 'node_modules/@fontsource')
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = ROOT + '/assets/fonts'
TMP = os.path.join(os.environ.get('TMPDIR', '/tmp'), 'bs-fonttmp')
os.makedirs(TMP, exist_ok=True)

text = ''
for f in glob.glob(ROOT + '/src/**/*.js', recursive=True) + [ROOT + '/index.html', ROOT + '/lab.html']:
    if os.path.exists(f): text += open(f, encoding='utf-8').read()
src = set(ch for ch in text if ord(ch) > 0x7f)
gb1 = set()
for hi in range(0xB0, 0xD8):
    for lo in range(0xA1, 0xFF):
        try: gb1.add(bytes([hi, lo]).decode('gb2312'))
        except Exception: pass
extra = set('¥°±–—·…×＋－～“”‘’％「」《》（），。、：；！？⋯')
serif = sorted(src | gb1 | extra | set(chr(c) for c in range(0x20, 0x7f)))
brush = sorted(set('残次良珍臻孤世上只此一颗件大涨了平垮'))
print('serif chars', len(serif), 'brush chars', len(brush))

def ranges(css):
    out = []
    for m in re.finditer(r"url\(\./files/([^)]+\.woff2)\).*?unicode-range:\s*([^;]+);", css, re.S):
        fn, rs = m.group(1), m.group(2)
        rr = []
        for part in rs.split(','):
            part = part.strip()[2:]
            if '-' in part: a, b = part.split('-'); rr.append((int(a, 16), int(b, 16)))
            else: rr.append((int(part, 16), int(part, 16)))
        out.append((fn, rr))
    return out

def build(pkg, weight, chars, outname):
    css = open(f'{FS}/{pkg}/{weight}.css', encoding='utf-8').read()
    chunks = ranges(css)
    need, missing = {}, []
    for ch in chars:
        cp = ord(ch)
        for fn, rr in chunks:
            if any(a <= cp <= b for a, b in rr):
                need.setdefault(fn, []).append(ch); break
        else:
            missing.append(ch)
    parts = []
    for fn, chs in need.items():
        f = TTFont(f'{FS}/{pkg}/files/{fn}')
        opts = subset.Options(); opts.flavor = None; opts.layout_features = []; opts.name_IDs = ['*']; opts.notdef_outline = True; opts.hinting = False
        sub = subset.Subsetter(opts); sub.populate(text=''.join(chs)); sub.subset(f)
        p = f'{TMP}/{outname}-{len(parts)}.ttf'; f.flavor = None; f.save(p); parts.append(p)
    m = Merger(options=MOpts(drop_tables=['vhea', 'vmtx', 'GSUB', 'GPOS', 'GDEF']))
    font = m.merge(parts)
    font.flavor = 'woff2'
    path = f'{OUT}/{outname}.woff2'
    font.save(path)
    print(outname, len(parts), 'chunks', os.path.getsize(path) // 1024, 'KB', 'missing', ''.join(missing)[:40])

build('noto-serif-sc', '400', serif, 'bs-serif-400')
build('noto-serif-sc', '600', serif, 'bs-serif-600')
build('ma-shan-zheng', '400', brush, 'bs-brush')
