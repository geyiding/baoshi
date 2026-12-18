-- 玉石与名石（翡翠 / 田黄石 / 鸡血石 / 和田玉）：毛料生成、看皮线索、切面评估与品名
local JadeField = require("Core/JadeField")
local Config = require("Config")

local M = {}

local floor, max, min, sqrt, exp, log = math.floor, math.max, math.min, math.sqrt, math.exp, math.log

local function round(x)
    return floor(x + 0.5)
end

local function toBase36(n)
    local chars = "0123456789abcdefghijklmnopqrstuvwxyz"
    n = floor(n)
    if n == 0 then return "0" end
    local t = {}
    while n > 0 do
        local r = (n % 36) + 1
        t[#t + 1] = chars:sub(r, r)
        n = floor(n / 36)
    end
    return table.concat(t):reverse()
end

M.STONE_ORDER = { "jade", "tianhuang", "jixue", "hetian", "nanhong", "lapis" }

M.STONES = {
    jade = {
        name = "翡翠",
        prefix = "翡翠",
        note = "种水色并重，相石之王",
        products = { "bangle", "buckle", "cabochon" },
        rinds = { "huangsha", "wusha", "baiyan", "hongpi" },
        priceMul = 1.0,
    },
    tianhuang = {
        name = "田黄石",
        prefix = "田黄",
        note = "寿山石帝，温润凝脂带萝卜丝纹",
        products = { "seal", "plaque", "buckle" },
        rinds = { "wuyapi", "huangsha", "baishipi" },
        priceMul = 1.0,
    },
    jixue = {
        name = "鸡血石",
        prefix = "鸡血",
        note = "朱砂鲜血入冻地，印石至宝",
        products = { "seal", "plaque", "cabochon" },
        rinds = { "huipiqiao", "heipiqiao", "huangsha" },
        priceMul = 1.0,
    },
    hetian = {
        name = "和田玉",
        prefix = "和田",
        note = "羊脂油润如凝膏，君子佩玉",
        products = { "plaque", "bangle", "seal" },
        rinds = { "zaohong", "sajin", "qiulipi" },
        priceMul = 1.0,
    },
    nanhong = {
        name = "南红玛瑙",
        prefix = "南红",
        note = "锦红柿子冻润，中国红宝玉",
        products = { "buckle", "plaque", "cabochon" },
        rinds = { "hongpi", "wuyapi", "huangsha" },
        priceMul = 1.0,
    },
    lapis = {
        name = "青金石",
        prefix = "青金",
        note = "帝王深蓝洒金点，古域圣石",
        products = { "plaque", "seal", "cabochon" },
        rinds = { "huipiqiao", "baiyan", "wusha" },
        priceMul = 1.0,
    },
}

-- 色系（翡翠 + 田黄 + 鸡血 + 和田）
M.HUES = {
    -- 翡翠
    green = { name = "绿", col = { 0.06, 0.55, 0.2 }, deep = { 0.015, 0.36, 0.09 } },
    lavender = { name = "紫罗兰", col = { 0.6, 0.48, 0.8 }, deep = { 0.45, 0.3, 0.7 } },
    yellow = { name = "黄翡", col = { 0.86, 0.58, 0.16 }, deep = { 0.7, 0.36, 0.06 } },
    black = { name = "墨翠", col = { 0.07, 0.1, 0.07 }, deep = { 0.03, 0.05, 0.03 } },
    none = { name = "无色", col = { 0.86, 0.9, 0.86 }, deep = { 0.8, 0.84, 0.8 } },
    -- 田黄石
    juhuang = { name = "橘皮黄", col = { 0.94, 0.58, 0.08 }, deep = { 0.82, 0.36, 0.03 } },
    jinyou = { name = "黄金黄", col = { 0.96, 0.74, 0.16 }, deep = { 0.86, 0.50, 0.05 } },
    guihua = { name = "桂花黄", col = { 0.90, 0.72, 0.28 }, deep = { 0.74, 0.50, 0.10 } },
    -- 鸡血石
    dahong = { name = "大红袍", col = { 0.86, 0.06, 0.06 }, deep = { 0.52, 0.015, 0.02 } },
    xianxue = { name = "鲜鸡血", col = { 0.80, 0.10, 0.08 }, deep = { 0.46, 0.02, 0.03 } },
    niuxue = { name = "牛血红", col = { 0.56, 0.05, 0.06 }, deep = { 0.28, 0.015, 0.02 } },
    -- 和田玉
    yangzhi = { name = "羊脂白", col = { 0.96, 0.95, 0.91 }, deep = { 0.91, 0.89, 0.84 } },
    biyu = { name = "菠菜碧", col = { 0.12, 0.42, 0.20 }, deep = { 0.05, 0.24, 0.10 } },
    tangyu = { name = "红糖玉", col = { 0.64, 0.34, 0.14 }, deep = { 0.42, 0.18, 0.06 } },
    qingbai = { name = "青白玉", col = { 0.74, 0.82, 0.76 }, deep = { 0.60, 0.70, 0.63 } },
    -- 南红玛瑙
    shizihong = { name = "柿子红", col = { 0.94, 0.22, 0.08 }, deep = { 0.70, 0.10, 0.03 } },
    jinhong = { name = "锦红", col = { 0.88, 0.12, 0.12 }, deep = { 0.58, 0.04, 0.05 } },
    meiguihong = { name = "玫瑰红", col = { 0.82, 0.16, 0.28 }, deep = { 0.50, 0.06, 0.14 } },
    -- 青金石
    diwanglan = { name = "帝王蓝", col = { 0.10, 0.22, 0.78 }, deep = { 0.04, 0.10, 0.48 } },
    sajinlan = { name = "洒金青", col = { 0.18, 0.34, 0.82 }, deep = { 0.08, 0.16, 0.52 } },
}

M.RINDS = {
    huangsha = { name = "黄沙皮", col = { 0.5, 0.42, 0.3 } },
    wusha = { name = "黑乌沙", col = { 0.11, 0.11, 0.1 } },
    baiyan = { name = "白盐沙", col = { 0.72, 0.69, 0.62 } },
    hongpi = { name = "红蜡皮", col = { 0.5, 0.25, 0.14 } },
    wuyapi = { name = "乌鸦皮", col = { 0.15, 0.13, 0.11 } },
    baishipi = { name = "白石皮", col = { 0.76, 0.73, 0.64 } },
    huipiqiao = { name = "灰青皮", col = { 0.38, 0.37, 0.34 } },
    heipiqiao = { name = "黑铁皮", col = { 0.18, 0.17, 0.16 } },
    zaohong = { name = "枣红皮", col = { 0.52, 0.22, 0.14 } },
    sajin = { name = "洒金皮", col = { 0.66, 0.52, 0.24 } },
    qiulipi = { name = "秋梨皮", col = { 0.56, 0.44, 0.28 } },
}

M.PRODUCTS = {
    bangle = { name = "手镯", mm = 33.7, note = "最吃料 · 最值钱", mult = 1.00 },
    buckle = { name = "平安扣", mm = 20.0, note = "寓意好 · 好出手", mult = 0.26 },
    cabochon = { name = "蛋面", mm = 11.0, note = "取心戒面 · 高冰溢价", mult = 0.085 },
    plaque = { name = "无事牌", mm = 22.0, note = "端方温润 · 显地显纹", mult = 0.42 },
    seal = { name = "方章", mm = 18.0, note = "文人印石 · 镇纸藏珍", mult = 0.65 },
    carving = { name = "雕件", mm = 24.0, note = "因色取巧 · 俏色为王", mult = 0.46 },
    bead = { name = "车珠", mm = 6.2, note = "边角取珠 · 串珠散料", mult = 0.032 },
}

-- 各石种按种水/地子分档的对数价格基准曲线（以手镯基准档=1.0、常规干净好工为锚点）
M.PRICE_CURVES = {
    jade = { { 0.0, 500 }, { 0.20, 1200 }, { 0.36, 6000 }, { 0.54, 18000 }, { 0.74, 70000 }, { 0.90, 450000 }, { 1.0, 1000000 } },
    hetian = { { 0.0, 800 }, { 0.20, 2200 }, { 0.36, 12000 }, { 0.54, 55000 }, { 0.74, 220000 }, { 0.90, 900000 }, { 1.0, 1800000 } },
    tianhuang = { { 0.0, 80000 }, { 0.20, 200000 }, { 0.36, 380000 }, { 0.54, 1000000 }, { 0.74, 2800000 }, { 0.90, 5500000 }, { 1.0, 9000000 } },
    jixue = { { 0.0, 2500 }, { 0.20, 6500 }, { 0.36, 18000 }, { 0.54, 42000 }, { 0.74, 160000 }, { 0.90, 350000 }, { 1.0, 650000 } },
    nanhong = { { 0.0, 400 }, { 0.20, 900 }, { 0.36, 2800 }, { 0.54, 14000 }, { 0.74, 52000 }, { 0.90, 120000 }, { 1.0, 220000 } },
    lapis = { { 0.0, 500 }, { 0.20, 1000 }, { 0.36, 2000 }, { 0.54, 4000 }, { 0.74, 7200 }, { 0.90, 14000 }, { 1.0, 24000 } },
}

M.COLOR_GAIN = { jade = 2.6, hetian = 0.45, tianhuang = 0.40, jixue = 0.85, nanhong = 0.45, lapis = 0.35 }
M.UNIQ_MUL = { jade = 2.4, hetian = 1.6, tianhuang = 1.6, jixue = 1.6, nanhong = 1.5, lapis = 1.4 }

M.ROUGH_ASK = {
    lapis     = { 1800,   650,    800,    320 },
    nanhong   = { 5200,   1800,   2400,   900 },
    hetian    = { 29000,  10000,  13000,  5200 },
    jade      = { 2000,   1300,   1100,   400 },
    jixue     = { 30000,  10500,  13500,  5400 },
    tianhuang = { 440000, 150000, 195000, 78000 },
}

M.SHAPE_PRICE_MUL = { s1x1 = 0.54, s1x2 = 0.74, s1x3 = 0.66, sL3 = 0.82, s2x2 = 1.00, s2x3 = 1.10 }
M.SHAPE_PRICE_MUL_SMALL = { s1x1 = 0.88, s1x2 = 0.92, s1x3 = 0.94, sL3 = 1.00, s2x2 = 1.04, s2x3 = 1.10 }

local function defaultShapeIdForSeed(seed)
    local h = ((floor(tonumber(seed) or 17) * 2654435761) % 100 + 100) % 100
    if h < 35 then return "s1x1"
    elseif h < 67 then return "s2x2"
    elseif h < 80 then return "s1x2"
    elseif h < 90 then return "sL3"
    elseif h < 95 then return "s1x3"
    else return "s2x3" end
end

function M.ShapePriceMul(rec)
    local st = (rec and rec.stone) or "jade"
    local sid = (rec and rec.shapeId) or defaultShapeIdForSeed(rec and rec.seed)
    if st == "jade" or st == "hetian" then
        return M.SHAPE_PRICE_MUL[sid] or 1.00
    end
    return M.SHAPE_PRICE_MUL_SMALL[sid] or 1.00
end

M.NON_JADE_TIERS = {
    lapis = {
        entry = { zLo = 0.05, zHi = 0.40, zBurst = 0.58, burstP = 0.04, zPow = 1.90, askBase = 1000, shiftBias = -0.05, shiftSpread = 0.10, blindP = 0.12 },
        std   = { zLo = 0.14, zHi = 0.64, zBurst = 0.82, burstP = 0.05, zPow = 1.85, askBase = 2550, shiftBias = -0.05, shiftSpread = 0.12, blindP = 0.14 },
    },
    nanhong = {
        entry = { zLo = 0.04, zHi = 0.32, zBurst = 0.48, burstP = 0.04, zPow = 1.95, askBase = 850, shiftBias = -0.07, shiftSpread = 0.12, blindP = 0.12 },
        std   = { zLo = 0.14, zHi = 0.62, zBurst = 0.82, burstP = 0.05, zPow = 1.95, askBase = 6400, shiftBias = -0.07, shiftSpread = 0.14, blindP = 0.16 },
    },
    hetian = {
        entry = { zLo = 0.04, zHi = 0.26, zBurst = 0.42, burstP = 0.03, zPow = 1.95, askBase = 2600, shiftBias = -0.07, shiftSpread = 0.12, blindP = 0.12 },
        std   = { zLo = 0.18, zHi = 0.60, zBurst = 0.80, burstP = 0.05, zPow = 1.90, askBase = 42000, shiftBias = -0.06, shiftSpread = 0.14, blindP = 0.16 },
    },
    jixue = {
        entry = { zLo = 0.08, zHi = 0.38, zBurst = 0.54, burstP = 0.04, zPow = 1.80, askBase = 9800, shiftBias = -0.06, shiftSpread = 0.12, blindP = 0.14 },
        std   = { zLo = 0.18, zHi = 0.64, zBurst = 0.84, burstP = 0.05, zPow = 1.90, askBase = 44000, shiftBias = -0.06, shiftSpread = 0.14, blindP = 0.18 },
    },
    tianhuang = {
        entry = { zLo = 0.06, zHi = 0.34, zBurst = 0.50, burstP = 0.04, zPow = 1.80, askBase = 185000, shiftBias = -0.05, shiftSpread = 0.12, blindP = 0.14 },
        std   = { zLo = 0.14, zHi = 0.62, zBurst = 0.82, burstP = 0.05, zPow = 1.95, askBase = 630000, shiftBias = -0.05, shiftSpread = 0.14, blindP = 0.20 },
    },
}

local NON_JADE_WIN_PBASE = { hetian = 0.46, nanhong = 0.27, lapis = 0.48, jixue = 0.44, tianhuang = 0.48 }

function M.NonJadeTierDef(stone, tier)
    local t = M.NON_JADE_TIERS[stone]
    return (t and (t[tier or "std"] or t.std)) or nil
end

M.ORIGIN_ORDER = { "xinchang", "houjiang", "nanqi", "huika", "muna", "mowanji", "moxisha" }

M.ORIGINS = {
    xinchang = {
        id = "xinchang", name = "新场", rinds = { "huangsha", "baiyan" }, note = "种嫩水短 · 偶见糯冰",
        zLo = 0.03, zHi = 0.28, zBurst = 0.44, burstP = 0.03, zPow = 2.05,
        cLo = 0.01, cHi = 0.24, cBurst = 0.40, defect = 1.60, lumpLo = 0.90, lumpHi = 1.18,
        askBase = 1350, greenP = 0.28, rindNoise = 0.11, blindP = 0.12, phenomP = 0.00, phenoms = {},
        shiftBias = -0.10, shiftSpread = 0.14,
    },
    houjiang = {
        id = "houjiang", name = "老后江", rinds = { "huangsha", "baiyan" }, note = "体小皮薄 · 色易翻阳",
        zLo = 0.18, zHi = 0.52, zBurst = 0.68, burstP = 0.04, zPow = 1.80,
        cLo = 0.12, cHi = 0.52, cBurst = 0.72, defect = 1.18, lumpLo = 0.80, lumpHi = 0.96,
        askBase = 15000, greenP = 0.44, rindNoise = 0.10, blindP = 0.10, phenomP = 0.02, phenoms = { "spring_color" },
        shiftBias = -0.07, shiftSpread = 0.15,
    },
    nanqi = {
        id = "nanqi", name = "南齐", rinds = { "wusha", "huangsha" }, note = "皮紧棉少 · 常见阳绿",
        zLo = 0.24, zHi = 0.58, zBurst = 0.74, burstP = 0.05, zPow = 1.80,
        cLo = 0.14, cHi = 0.58, cBurst = 0.78, defect = 1.16, lumpLo = 0.86, lumpHi = 1.06,
        askBase = 21500, greenP = 0.46, rindNoise = 0.11, blindP = 0.18, phenomP = 0.03, phenoms = { "spring_color", "sky_blue" },
        shiftBias = -0.08, shiftSpread = 0.16,
    },
    huika = {
        id = "huika", name = "帕敢·会卡", rinds = { "hongpi", "huangsha" }, note = "十有九裂 · 压灯查裂",
        zLo = 0.28, zHi = 0.66, zBurst = 0.84, burstP = 0.06, zPow = 1.75,
        cLo = 0.20, cHi = 0.68, cBurst = 0.86, defect = 1.62, lumpLo = 0.94, lumpHi = 1.24,
        askBase = 44000, greenP = 0.52, rindNoise = 0.10, blindP = 0.14, phenomP = 0.04, phenoms = { "spring_color", "tricolor", "imperial_green" },
        shiftBias = -0.10, shiftSpread = 0.19,
    },
    muna = {
        id = "muna", name = "帕敢·木那", rinds = { "huangsha", "baiyan" }, note = "雪花飘逸 · 种水均衡",
        zLo = 0.34, zHi = 0.72, zBurst = 0.88, burstP = 0.06, zPow = 1.75,
        cLo = 0.18, cHi = 0.66, cBurst = 0.84, defect = 1.10, lumpLo = 0.96, lumpHi = 1.26,
        askBase = 60000, greenP = 0.48, rindNoise = 0.11, blindP = 0.12, phenomP = 0.06, phenoms = { "snow_cotton", "imperial_green", "spring_color" },
        shiftBias = -0.06, shiftSpread = 0.18,
    },
    mowanji = {
        id = "mowanji", name = "帕敢·莫湾基", rinds = { "wusha" }, note = "黑皮玄机 · 大涨大垮",
        zLo = 0.18, zHi = 0.74, zBurst = 0.92, burstP = 0.07, zPow = 1.80,
        cLo = 0.10, cHi = 0.72, cBurst = 0.90, defect = 1.30, lumpLo = 0.96, lumpHi = 1.28,
        askBase = 96000, greenP = 0.56, rindNoise = 0.14, blindP = 0.28, phenomP = 0.07, phenoms = { "imperial_green", "dragon_stone", "tricolor" },
        shiftBias = -0.10, shiftSpread = 0.24,
    },
    moxisha = {
        id = "moxisha", name = "帕敢·莫西沙", rinds = { "baiyan" }, note = "种老水长 · 偶出高冰",
        zLo = 0.40, zHi = 0.78, zBurst = 0.94, burstP = 0.07, zPow = 1.80,
        cLo = 0.08, cHi = 0.50, cBurst = 0.82, defect = 1.05, lumpLo = 0.96, lumpHi = 1.26,
        askBase = 88000, greenP = 0.38, rindNoise = 0.10, blindP = 0.12, phenomP = 0.08, phenoms = { "sky_blue", "imperial_green", "dragon_stone" },
        shiftBias = -0.05, shiftSpread = 0.16,
    },
}

M.FORM_LABELS = { raw = "全皮料", window = "开窗料", bright = "明窗料" }

function M.FormLabel(form)
    return M.FORM_LABELS[form] or "全皮料"
end

function M.OriginDef(id)
    return M.ORIGINS[id]
end

local DEFAULT_ORIGIN_WEIGHTS = {
    { "xinchang", 35 }, { "houjiang", 25 }, { "nanqi", 18 },
    { "huika", 10 }, { "muna", 6 }, { "mowanji", 4 }, { "moxisha", 2 },
}

function M.PickJadeOrigin(r, weights)
    local tbl = weights or DEFAULT_ORIGIN_WEIGHTS
    local tot = 0
    for _, w in ipairs(tbl) do tot = tot + w[2] end
    local x = r() * tot
    for _, w in ipairs(tbl) do
        x = x - w[2]
        if x <= 0 then return w[1] end
    end
    return tbl[1][1]
end

local HUE_MUL = {
    green = 1.0, lavender = 0.65, yellow = 0.45, black = 0.40, none = 0.0,
    juhuang = 1.0, jinyou = 0.92, guihua = 0.72,
    dahong = 1.0, xianxue = 0.82, niuxue = 0.55,
    yangzhi = 1.0, biyu = 0.75, tangyu = 0.55, qingbai = 0.45,
    shizihong = 1.0, jinhong = 0.96, meiguihong = 0.78,
    diwanglan = 1.0, sajinlan = 0.80,
}

local function logInterpCurve(knots, z)
    if not knots or #knots == 0 then return 1000 end
    if z <= knots[1][1] then return knots[1][2] end
    for i = 1, #knots - 1 do
        local k0, k1 = knots[i], knots[i + 1]
        if z <= k1[1] then
            local t = (z - k0[1]) / max(1e-6, k1[1] - k0[1])
            return exp(log(k0[2]) * (1 - t) + log(k1[2]) * t)
        end
    end
    return knots[#knots][2]
end

local function approxWindowVal(stone, z, hue, green, prodMult)
    local zBase = logInterpCurve(M.PRICE_CURVES[stone] or M.PRICE_CURVES.jade, z)
    local hm = HUE_MUL[hue or "green"] or 0.75
    local cMul = 1.0
    if hue ~= "none" and hm > 0 then
        local cs = min(1.0, (green or 0.30) * 1.25) * hm
        local cGain = (M.COLOR_GAIN and M.COLOR_GAIN[stone]) or 1.0
        cMul = 1.0 + (cs ^ 1.35) * cGain
    end
    return zBase * cMul * (prodMult or 0.46)
end

local function sampleWindowGreen(rec)
    if type(rec) == "table" and type(rec.preWindows) == "table" and #rec.preWindows > 0 and rec.J and M.SampleStats then
        local pw = rec.preWindows[1]
        local px, py, pz = pw.x or 0, pw.y or 0, pw.z or -0.8
        local pts = {
            { px, py, pz },
            { px + 0.08, py, pz },
            { px - 0.08, py, pz },
            { px, py + 0.08, pz },
            { px, py - 0.08, pz },
        }
        return M.SampleStats(rec, pts).green
    end
    return tonumber(rec and rec.colorAmt) or 0.30
end

local function seedJitter(seed)
    local jh = (JadeField.Imul32(floor(seed or 1), 747796405) ~ 0x2c9277b5) & 0xFFFFFFFF
    return 0.84 + (jh / 4294967295.0) * 0.34
end

function M.SurfaceZhong(rough)
    return tonumber(rough and rough.surfaceZhong) or tonumber(rough and rough.zhong) or 0.5
end

function M.CoreShiftInfo(rough)
    local stone = (rough and rough.stone) or "jade"
    local zCore = tonumber(rough and rough.zhong) or 0.5
    local zSurf = M.SurfaceZhong(rough)
    local diff = zCore - zSurf
    local surfWord = M.ZhongWord(zSurf, stone)
    local coreWord = M.ZhongWord(zCore, stone)
    if surfWord == coreWord or math.abs(diff) < 0.06 then
        return { kind = "steady", label = nil, diff = diff, surfWord = surfWord, coreWord = coreWord }
    end
    if diff > 0 then
        return {
            kind = "inward",
            label = (diff >= 0.16) and "大内化" or "石心内化",
            diff = diff,
            surfWord = surfWord,
            coreWord = coreWord,
        }
    end
    return {
        kind = "downgrade",
        label = (diff <= -0.16) and "大变种" or "切开变种",
        diff = diff,
        surfWord = surfWord,
        coreWord = coreWord,
    }
end

function M.RecordFoundCrack(rough, lp, crackIdx, isMajor, field)
    if not rough or not lp or not crackIdx then return false, false end
    rough.foundCracks = rough.foundCracks or {}
    rough.foundCrackMarks = rough.foundCrackMarks or {}
    local isNewCrack = true
    for _, idx in ipairs(rough.foundCracks) do
        if idx == crackIdx then
            isNewCrack = false
            break
        end
    end
    if isNewCrack then
        rough.foundCracks[#rough.foundCracks + 1] = crackIdx
    end
    local px, py, pz = lp.x or 0, lp.y or 0, lp.z or 0
    local cr = M.CracksOf(rough)[crackIdx]
    if cr and type(cr.n) == "table" then
        local nx, ny, nz = cr.n[1] or 0, cr.n[2] or 1, cr.n[3] or 0
        local cSeed = (rough.J and rough.J.seed) or 0
        local sd = JadeField.CrackSD(px, py, pz, cr, cSeed)
        local step = max(-0.07, min(0.07, sd))
        px = px - nx * step
        py = py - ny * step
        pz = pz - nz * step
    end
    if field and field.Sample then
        local rLen = sqrt(px * px + py * py + pz * pz)
        if rLen > 0.05 then
            local dx, dy, dz = px / rLen, py / rLen, pz / rLen
            local baseR = max(rLen, 0.80)
            local lo, hi = baseR * 0.30, baseR * 1.18
            if field:Sample(dx * lo, dy * lo, dz * lo) > 0 and field:Sample(dx * hi, dy * hi, dz * hi) <= 0 then
                for _ = 1, 7 do
                    local mid = (lo + hi) * 0.5
                    if field:Sample(dx * mid, dy * mid, dz * mid) > 0 then
                        lo = mid
                    else
                        hi = mid
                    end
                end
                local sr = (lo + hi) * 0.5
                px, py, pz = dx * sr, dy * sr, dz * sr
            end
        end
    end
    local tooClose = false
    for _, m in ipairs(rough.foundCrackMarks) do
        if m.ci == crackIdx then
            local dx, dy, dz = px - (m.x or 0), py - (m.y or 0), pz - (m.z or 0)
            if sqrt(dx * dx + dy * dy + dz * dz) < 0.16 then
                tooClose = true
                break
            end
        end
    end
    local isNewMark = false
    if not tooClose then
        rough.foundCrackMarks[#rough.foundCrackMarks + 1] = {
            x = px, y = py, z = pz, ci = crackIdx, major = (isMajor == true),
        }
        while #rough.foundCrackMarks > 18 do
            table.remove(rough.foundCrackMarks, 1)
        end
        isNewMark = true
    end
    return isNewCrack, isNewMark
end

function M.RepriceRough(rough)
    if not rough then return 0 end
    rough.ask = M.EstimateRoughAsk(rough, seedJitter(rough.seed))
    return rough.ask
end

function M.EstimateRoughAsk(rec, jitter)
    local st = (rec and rec.stone) or "jade"
    local jit = tonumber(jitter) or 1.0
    local lump = tonumber(rec and rec.lump) or 1.05
    local hasWin = (type(rec) == "table" and type(rec.preWindows) == "table" and #rec.preWindows > 0)
    local form = (rec and rec.form) or (hasWin and "window" or "raw")
    local shM = M.ShapePriceMul(rec)

    if st == "jade" then
        local orig = M.ORIGINS[rec and rec.originId] or M.ORIGINS.xinchang
        local rind = rec and rec.rind
        local goodRind = (rind == "wusha" or rind == "baiyan")
        local cue = 1.0
            + ((rec and rec.songhua) and 0.65 or 0.0)
            + ((rec and rec.mang) and 0.55 or 0.0)
            + (goodRind and 0.20 or 0.0)
        local rawAsk = orig.askBase * cue * shM * (lump ^ 1.25) * 0.72
        if form == "window" or form == "bright" then
            local adjZ = max(0.06, min(0.96, M.SurfaceZhong(rec) + (orig.shiftBias or -0.05) * 0.55))
            local effG = min(1.0, sampleWindowGreen(rec) * 0.74)
            local defDiv = 0.70 + 0.30 * (orig.defect or 1.0)
            local wv = approxWindowVal("jade", adjZ, (rec and rec.hue) or "green", effG, (form == "bright" and 0.84 or 0.66) * shM) / defDiv
            local base = (form == "bright")
                and max(rawAsk * 0.92, (rawAsk * 0.25 + wv * 0.75) * 1.04)
                or max(rawAsk * 0.90, (rawAsk * 0.35 + wv * 0.65) * 0.98)
            return max(300, Config.RoundPrice(base * jit))
        end
        return max(250, Config.RoundPrice(rawAsk * jit))
    end

    local tCfg = M.NonJadeTierDef(st, rec and rec.stoneTier)
    local rind = rec and rec.rind
    local goodRind = (rind == "wusha" or rind == "wuyapi" or rind == "sajin")
    local rawAsk
    if tCfg then
        local cue = 1.0
            + ((rec and rec.songhua) and 0.35 or 0.0)
            + ((rec and rec.mang) and 0.45 or 0.0)
            + (goodRind and 0.18 or 0.0)
        rawAsk = tCfg.askBase * cue * shM * lump * 0.78
    else
        local cfg = M.ROUGH_ASK[st] or M.ROUGH_ASK.jade
        local raw = cfg[1]
            + ((rec and rec.songhua) and cfg[2] or 0)
            + ((rec and rec.mang) and cfg[3] or 0)
            + (goodRind and cfg[4] or 0)
        rawAsk = raw * shM * lump
    end
    if form == "window" or form == "bright" then
        local shiftBias = (tCfg and tCfg.shiftBias) or -0.05
        local adjZ = max(0.06, min(0.96, M.SurfaceZhong(rec) + shiftBias * 0.55))
        local effG = min(1.0, sampleWindowGreen(rec) * 0.74)
        local pBase = (NON_JADE_WIN_PBASE[st] or 0.44) * (form == "bright" and 1.24 or 1.0)
        local wv = approxWindowVal(st, adjZ, rec and rec.hue, effG, pBase * shM)
        local base = max(rawAsk * 0.78, rawAsk * 0.30 + wv * 0.70)
        return max(300, Config.RoundPrice(base * jit))
    end
    return max(200, Config.RoundPrice(rawAsk * jit))
end

function M.EstimateWindowMarketVal(rec, zObs, effG, effCot, crackHits)
    local st = (rec and rec.stone) or "jade"
    local shM = M.ShapePriceMul(rec)
    local orig = (st == "jade" and rec and rec.originId) and M.ORIGINS[rec.originId] or nil
    local tCfg = (st ~= "jade") and M.NonJadeTierDef(st, rec and rec.stoneTier) or nil
    local shiftBias = (orig and orig.shiftBias) or (tCfg and tCfg.shiftBias) or -0.05
    local z = max(0.0, min(1.0, tonumber(zObs) or M.SurfaceZhong(rec)))
    local adjZ = max(0.06, min(0.96, z + shiftBias * 0.55))
    local g = max(0.0, min(1.0, tonumber(effG) or 0.0))
    local cot = max(0.0, min(1.0, tonumber(effCot) or 0.0))
    local ch = floor(tonumber(crackHits) or 0)
    local hue = (rec and rec.hue) or "green"
    local hm = HUE_MUL[hue] or 0.75
    local zBase = logInterpCurve(M.PRICE_CURVES[st] or M.PRICE_CURVES.jade, adjZ)
    local cMul = 1.0
    if hue ~= "none" and hm > 0 then
        local cs = min(1.0, g * 0.90 * 1.25) * hm
        local cGain = (M.COLOR_GAIN and M.COLOR_GAIN[st]) or 1.0
        cMul = 1.0 + (cs ^ 1.35) * cGain
    end
    local pBase = (st == "jade") and 0.50 or (NON_JADE_WIN_PBASE[st] or 0.44)
    local defDiv = (st == "jade") and (0.70 + 0.30 * ((orig and orig.defect) or 1.0)) or 1.0
    local cotMul = (cot <= 0.08) and 1.12 or max(0.38, 1.12 - (cot - 0.08) * 1.35)
    local crackMul = (ch == 0 and 1.00) or (ch == 1 and 0.84) or (ch == 2 and 0.62) or 0.46
    local phenomMul = (rec and rec.phenom and z >= 0.62 and g >= 0.45) and 1.35 or 1.0
    return max(100, Config.RoundPrice((zBase * cMul * shM * pBase / defDiv) * cotMul * crackMul * phenomMul))
end

function M.StoneName(stone)
    local def = M.STONES[stone or "jade"] or M.STONES.jade
    return def.name
end

function M.ProductsForStone(stone)
    local def = M.STONES[stone or "jade"] or M.STONES.jade
    return def.products
end

--- 取料台可选形制：本石三种器型 + 雕件（四种玉石都可俏色巧雕）
function M.PlanProductsForStone(stone)
    local list = {}
    for _, k in ipairs(M.ProductsForStone(stone)) do list[#list + 1] = k end
    list[#list + 1] = "carving"
    return list
end

function M.ZhongWord(z, stone)
    stone = stone or "jade"
    if stone == "tianhuang" then
        if z > 0.80 then return "田黄冻" end
        if z > 0.62 then return "银裹金冻" end
        if z > 0.44 then return "黄金冻" end
        if z > 0.26 then return "细田石" end
        return "粗石"
    elseif stone == "jixue" then
        if z > 0.80 then return "羊脂冻地" end
        if z > 0.62 then return "牛角冻地" end
        if z > 0.44 then return "灰冻地" end
        if z > 0.26 then return "藕粉地" end
        return "刚地"
    elseif stone == "hetian" then
        if z > 0.82 then return "羊脂籽" end
        if z > 0.62 then return "细籽料" end
        if z > 0.44 then return "油润料" end
        if z > 0.26 then return "山流水" end
        return "粗山料"
    elseif stone == "nanhong" then
        if z > 0.80 then return "满肉冰飘" end
        if z > 0.62 then return "锦红冻" end
        if z > 0.44 then return "柿子红" end
        if z > 0.26 then return "联合料" end
        return "粗红石"
    elseif stone == "lapis" then
        if z > 0.80 then return "7A帝青" end
        if z > 0.62 then return "高青无白" end
        if z > 0.44 then return "洒金青" end
        if z > 0.26 then return "催生石" end
        return "杂白石"
    end
    if z > 0.82 then return "玻璃种" end
    if z > 0.62 then return "冰种" end
    if z > 0.44 then return "糯冰种" end
    if z > 0.26 then return "糯种" end
    return "豆种"
end

function M.SigmaMM(z)
    return 0.04 + ((1.0 - z) ^ 2.2) * 0.72
end

function M.BodyColor(z, stone)
    local t = z ^ 0.8
    if stone == "tianhuang" then
        return { 0.78 + 0.16 * t, 0.56 + 0.18 * t, 0.20 + 0.08 * t }
    elseif stone == "jixue" then
        return { 0.54 + 0.24 * t, 0.50 + 0.22 * t, 0.46 + 0.20 * t }
    elseif stone == "hetian" then
        return { 0.78 + 0.18 * t, 0.79 + 0.16 * t, 0.73 + 0.15 * t }
    elseif stone == "nanhong" then
        return { 0.84 + 0.12 * t, 0.32 + 0.14 * t, 0.18 + 0.08 * t }
    elseif stone == "lapis" then
        return { 0.14 + 0.08 * t, 0.26 + 0.12 * t, 0.72 + 0.18 * t }
    end
    return { 0.6 + 0.3 * t, 0.68 + 0.25 * t, 0.58 + 0.29 * t }
end

local STONE_WEIGHTS = {
    { "jade", 38 },
    { "nanhong", 20 },
    { "lapis", 20 },
    { "hetian", 12 },
    { "jixue", 8 },
    { "tianhuang", 2 },
}

local function pickStone(r)
    local tot = 0
    for _, w in ipairs(STONE_WEIGHTS) do tot = tot + w[2] end
    local x = r() * tot
    for _, w in ipairs(STONE_WEIGHTS) do
        x = x - w[2]
        if x <= 0 then return w[1] end
    end
    return "jade"
end

local function pickHue(stone, r)
    local hr = r()
    if stone == "tianhuang" then
        if hr < 0.36 then return "juhuang"
        elseif hr < 0.74 then return "jinyou"
        else return "guihua" end
    elseif stone == "jixue" then
        if hr < 0.35 then return "dahong"
        elseif hr < 0.75 then return "xianxue"
        else return "niuxue" end
    elseif stone == "hetian" then
        if hr < 0.52 then return "yangzhi"
        elseif hr < 0.72 then return "qingbai"
        elseif hr < 0.88 then return "biyu"
        else return "tangyu" end
    elseif stone == "nanhong" then
        if hr < 0.46 then return "shizihong"
        elseif hr < 0.82 then return "jinhong"
        else return "meiguihong" end
    elseif stone == "lapis" then
        return hr < 0.55 and "diwanglan" or "sajinlan"
    end
    if hr < 0.58 then return "green"
    elseif hr < 0.72 then return "lavender"
    elseif hr < 0.82 then return "yellow"
    elseif hr < 0.87 then return "black"
    else return "none" end
end

local function pickRind(stone, z, r)
    local rk = r()
    if stone == "tianhuang" then
        return rk < 0.42 and "wuyapi" or (rk < 0.76 and "huangsha" or "baishipi")
    elseif stone == "jixue" then
        return rk < 0.45 and "huipiqiao" or (rk < 0.80 and "heipiqiao" or "huangsha")
    elseif stone == "hetian" then
        return rk < 0.38 and "sajin" or (rk < 0.72 and "zaohong" or "qiulipi")
    elseif stone == "nanhong" then
        return rk < 0.45 and "hongpi" or (rk < 0.78 and "wuyapi" or "huangsha")
    elseif stone == "lapis" then
        return rk < 0.48 and "huipiqiao" or (rk < 0.82 and "baiyan" or "wusha")
    end
    if z > 0.55 then
        return rk < 0.5 and "wusha" or (rk < 0.75 and "hongpi" or "huangsha")
    else
        return rk < 0.45 and "huangsha" or (rk < 0.8 and "baiyan" or "wusha")
    end
end

local STONE_DEFECT = {
    nanhong = 1.12,
    jixue = 1.04,
    jade = 1.05,
    tianhuang = 0.96,
    lapis = 0.92,
    hetian = 0.80,
}

function M.CracksOf(rough)
    local out = {}
    local function pushOne(cr, defKind)
        if type(cr) ~= "table" or type(cr.n) ~= "table" then return end
        local nx, ny, nz = cr.n[1] or 0, cr.n[2] or 1, cr.n[3] or 0
        local l = sqrt(nx * nx + ny * ny + nz * nz)
        if l < 1e-5 then nx, ny, nz, l = 0, 1, 0, 1 end
        local rVal = tonumber(cr.r) or 0.65
        out[#out + 1] = {
            n = { nx / l, ny / l, nz / l },
            d = tonumber(cr.d) or 0,
            r = rVal,
            kind = cr.kind or (rVal >= 0.70 and "major" or (defKind or "minor")),
            deep = (cr.deep == true),
        }
    end
    if type(rough) == "table" then
        if type(rough.cracks) == "table" and #rough.cracks > 0 then
            for i = 1, min(3, #rough.cracks) do
                pushOne(rough.cracks[i], i == 1 and "major" or "minor")
            end
        elseif type(rough.crack) == "table" then
            pushOne(rough.crack, "major")
        end
    end
    return out
end

function M.AnyCrackNear(rough, x, y, z, tol, shallowOnly)
    local cracks = M.CracksOf(rough)
    if #cracks == 0 then return false end
    tol = tol or 0.16
    local seed = rough and rough.J and rough.J.seed or 0
    for ci, cr in ipairs(cracks) do
        if not (shallowOnly and cr.deep) then
            local cx, cy, cz = cr.n[1] * cr.d, cr.n[2] * cr.d, cr.n[3] * cr.d
            local dx, dy, dz = x - cx, y - cy, z - cz
            if sqrt(dx * dx + dy * dy + dz * dz) <= (cr.r + 0.06) then
                local sd = JadeField.CrackSD(x, y, z, cr, seed)
                if math.abs(sd) < tol then
                    return true, cr, ci
                end
            end
        end
    end
    return false
end

function M.FlawColor(stone)
    if stone == "lapis" then
        return { 0.86, 0.85, 0.80 }
    elseif stone == "hetian" then
        return { 0.82, 0.78, 0.68 }
    end
    return { 0.09, 0.11, 0.08 }
end

function M.MakeJadeRough(seed, force)
    force = force or {}
    local r = JadeField.Rng((JadeField.Imul32(seed + 17, 2654435761) ~ 0x5bd1e995) & 0xFFFFFFFF)
    for _ = 1, 5 do r() end
    local stone = force.stone or pickStone(r)
    local originId = force.originId
    if stone == "jade" and originId == nil and force.zhong == nil then
        originId = M.PickJadeOrigin(r)
    end
    local orig = (stone == "jade" and originId) and M.ORIGINS[originId] or nil

    local stoneTier = (stone ~= "jade") and (force.stoneTier or "std") or nil
    local tCfg = (stone ~= "jade") and M.NonJadeTierDef(stone, stoneTier) or nil
    local z, hue, colorAmt, rind, lump, defectMul, phenom
    if orig then
        local isBurst = r() < orig.burstP
        if force.zhong ~= nil then
            z = force.zhong
        elseif isBurst then
            z = orig.zHi + (orig.zBurst - orig.zHi) * r()
        else
            z = orig.zLo + (orig.zHi - orig.zLo) * (r() ^ orig.zPow)
        end
        if force.colorAmt ~= nil then
            colorAmt = force.colorAmt
        elseif isBurst and r() < 0.60 then
            colorAmt = orig.cHi + (orig.cBurst - orig.cHi) * r()
        else
            colorAmt = orig.cLo + (orig.cHi - orig.cLo) * (r() ^ 1.85)
        end
        if force.hue ~= nil then
            hue = force.hue
        else
            hue = r() < orig.greenP and "green" or (r() < 0.22 and "lavender" or (r() < 0.80 and "none" or "yellow"))
        end
        if force.rind ~= nil then
            rind = force.rind
        else
            rind = orig.rinds[floor(r() * #orig.rinds) + 1]
        end
        lump = force.lump ~= nil and force.lump or (orig.lumpLo + (orig.lumpHi - orig.lumpLo) * r())
        defectMul = force.defectMul ~= nil and force.defectMul or orig.defect
        if force.phenom == false then
            phenom = nil
        elseif type(force.phenom) == "string" then
            phenom = force.phenom
        elseif z >= 0.82 and #orig.phenoms > 0 and r() < orig.phenomP then
            phenom = orig.phenoms[floor(r() * #orig.phenoms) + 1]
        end
    else
        if force.zhong ~= nil then
            z = force.zhong
        elseif tCfg then
            local isBurst = r() < tCfg.burstP
            z = isBurst and (tCfg.zHi + (tCfg.zBurst - tCfg.zHi) * r()) or (tCfg.zLo + (tCfg.zHi - tCfg.zLo) * (r() ^ tCfg.zPow))
        else
            z = min(0.97, r() ^ 1.45)
        end
        hue = force.hue or pickHue(stone, r)
        colorAmt = force.colorAmt ~= nil and force.colorAmt or (r() ^ 1.90)
        rind = force.rind or pickRind(stone, z, r)
        lump = force.lump ~= nil and force.lump or (0.94 + r() * 0.32)
        defectMul = force.defectMul ~= nil and force.defectMul or 1.0
        if type(force.phenom) == "string" then phenom = force.phenom end
    end

    local J
    if stone == "tianhuang" then
        J = {
            seed = (seed * 7 + 3) & 0xFFFFFFFF,
            scale = 2.4 + r() * 1.4,
            thr = 0.62 - colorAmt * 0.32,
            vein = 0.55 + r() * 0.35,
            warp = 0.9 + r() * 0.7,
            cotton = force.cotton ~= nil and force.cotton or min(0.90, (0.16 + (1.0 - z) * 0.58) * (0.55 + r() * 0.85)),
        }
    elseif stone == "jixue" then
        J = {
            seed = (seed * 7 + 3) & 0xFFFFFFFF,
            scale = 1.6 + r() * 1.2,
            thr = 0.76 - colorAmt * 0.44,
            vein = 0.65 + r() * 0.32,
            warp = 0.8 + r() * 0.8,
            cotton = force.cotton ~= nil and force.cotton or min(0.95, (0.22 + (1.0 - z) * 0.65) * (0.55 + r() * 0.85)),
        }
    elseif stone == "hetian" then
        J = {
            seed = (seed * 7 + 3) & 0xFFFFFFFF,
            scale = 1.1 + r() * 0.9,
            thr = 0.54 - colorAmt * 0.28,
            vein = 0.16 + r() * 0.25,
            warp = 0.4 + r() * 0.5,
            cotton = force.cotton ~= nil and force.cotton or min(0.85, (0.14 + (1.0 - z) * 0.55) * (0.55 + r() * 0.85)),
        }
    else
        J = {
            seed = (seed * 7 + 3) & 0xFFFFFFFF,
            scale = 1.3 + r() * 1.4,
            thr = 0.78 - colorAmt * 0.42,
            vein = 0.3 + r() * 0.6,
            warp = 0.6 + r() * 0.9,
            cotton = force.cotton ~= nil and force.cotton or min(1.0, (0.20 + (1.0 - z) * 0.68) * (0.55 + r() * 0.85)),
        }
    end
    J.dirt = force.dirt ~= nil and force.dirt or (r() < 0.68 and min(1.0, 0.28 + (1.0 - z) * 0.42 + r() * 0.28) or 0.0)
    local mossChance = (stone == "lapis") and 0.72 or 0.52
    J.moss = force.moss ~= nil and force.moss or (r() < mossChance and min(1.0, 0.25 + (1.0 - z) * 0.45 + r() * 0.30) or 0.0)

    local jit = seedJitter(seed)
    local cracks = {}
    if type(force.cracks) == "table" then
        for i = 1, min(3, #force.cracks) do
            local fc = force.cracks[i]
            if type(fc) == "table" and type(fc.n) == "table" then
                local nx, ny, nz = fc.n[1] or 0, fc.n[2] or 1, fc.n[3] or 0
                local l = sqrt(nx * nx + ny * ny + nz * nz)
                if l < 1e-5 then nx, ny, nz, l = 0, 1, 0, 1 end
                cracks[#cracks + 1] = {
                    n = { nx / l, ny / l, nz / l },
                    d = tonumber(fc.d) or 0,
                    r = tonumber(fc.r) or 0.65,
                    kind = fc.kind or (i == 1 and "major" or "minor"),
                    deep = (fc.deep == true),
                }
            end
        end
    else
        local defect = max(0.55, min(1.85, (STONE_DEFECT[stone] or 1.0) * (1.12 - z * 0.18) * defectMul))
        local p0 = max(0.04, min(0.32, 0.12 / defect))
        local rem = 1.0 - p0
        local p1 = rem * max(0.30, min(0.56, 0.45 / (0.85 + 0.15 * defect)))
        local p2 = rem * 0.36
        local rc = r()
        local nCracks = (rc < p0 and 0) or (rc < p0 + p1 and 1) or (rc < p0 + p1 + p2 and 2) or 3
        if force.minCracks ~= nil then nCracks = max(force.minCracks, nCracks) end
        if force.maxCracks ~= nil then nCracks = min(force.maxCracks, nCracks) end
        for i = 1, nCracks do
            local nx, ny, nz, L = 0.6, 0.7, 0.38, 1.0
            for _ = 1, 6 do
                local ax, ay, az = r() - 0.5, r() - 0.5, r() - 0.5
                local al = sqrt(ax * ax + ay * ay + az * az)
                if al >= 0.05 then
                    nx, ny, nz, L = ax, ay, az, al
                    break
                end
            end
            local dh = (JadeField.Imul32(floor(seed or 1) + i * 97, 2246822519) ~ 0x9e3779b9) & 0xFFFFFFFF
            local isMajor = (i == 1) or (i == 2 and (originId == "huika" or nCracks >= 3) and ((dh & 0xFFFF) / 65535.0) < 0.28)
            local deepP = isMajor and ((rind == "wusha" or originId == "huika") and 0.30 or 0.20) or 0.45
            local deep = (((dh >> 16) & 0xFFFF) / 65535.0) < deepP
            local cd = isMajor and ((r() - 0.5) * 0.58) or ((r() < 0.5 and -1 or 1) * (0.18 + r() * 0.42))
            local cr = isMajor and (deep and (0.66 + r() * 0.32) or (0.78 + r() * 0.52)) or (0.36 + r() * 0.30)
            cracks[#cracks + 1] = {
                n = { nx / L, ny / L, nz / L },
                d = cd,
                r = cr,
                kind = isMajor and "major" or "minor",
                deep = deep,
            }
        end
    end
    local crack = cracks[1]
    local preWin = force.preWindows
    local form = force.form or ((type(preWin) == "table" and #preWin > 0) and "window" or "raw")
    local surfaceZhong = z
    if force.surfaceZhong ~= nil then
        surfaceZhong = max(0.08, min(0.95, tonumber(force.surfaceZhong) or z))
    else
        local sh1 = (JadeField.Imul32(floor(seed or 1), 1597334677) ~ 0x6c8e9cf5) & 0xFFFFFFFF
        local sh2 = (JadeField.Imul32(floor(seed or 1) + 31, 3812015801) ~ 0x9e3779b9) & 0xFFFFFFFF
        local tri = (sh1 / 4294967295.0) + (sh2 / 4294967295.0) - 1.0
        local shiftCfg = orig or tCfg
        local bias = (shiftCfg and shiftCfg.shiftBias) or 0.0
        local spread = (shiftCfg and shiftCfg.shiftSpread) or 0.14
        local maxAbs = (stone == "jade") and 0.24 or 0.18
        local minNeg = (stone == "jade") and -0.26 or -0.18
        local shift = max(minNeg, min(maxAbs, bias + tri * spread))
        if math.abs(shift) < 0.03 then shift = 0.0 end
        local loZ = orig and max(0.08, orig.zLo - 0.04) or 0.06
        local hiZ = orig and min(0.95, orig.zBurst + 0.08) or 0.95
        surfaceZhong = max(loZ, min(hiZ, z - shift))
    end
    local songhua
    if force.songhua ~= nil then
        songhua = (force.songhua == true)
    else
        songhua = (colorAmt > 0.46 and hue ~= "none") or (r() < 0.18)
    end
    local mang
    if force.mang ~= nil then
        mang = (force.mang == true)
    else
        mang = (surfaceZhong > 0.54) and (r() < 0.72) or (r() < 0.20)
    end
    local rough = {
        kind = "jade",
        stone = stone,
        stoneTier = stoneTier,
        id = "j" .. toBase36(seed),
        seed = seed,
        originId = originId,
        originName = force.originName or (orig and orig.name) or nil,
        form = form,
        preWindows = preWin,
        zhong = z,
        surfaceZhong = surfaceZhong,
        hue = hue,
        colorAmt = colorAmt,
        J = J,
        rind = rind,
        crack = crack,
        cracks = cracks,
        lump = lump,
        songhua = songhua,
        mang = mang,
        phenom = phenom,
    }
    rough.ask = M.EstimateRoughAsk(rough, jit)
    return rough
end

function M.TorchReading(rough, lp)
    if not rough or not lp then
        return { water = "光散水短", tone = "底色难辨", crack = "点按石面打灯", hasCrack = false, isMajorCrack = false, verdictTone = "mid", blocked = false, inWindow = false, cotton = 0, dirt = 0, moss = 0 }
    end
    local inWin = false
    if type(rough.preWindows) == "table" then
        for _, pw in ipairs(rough.preWindows) do
            local dx = lp.x - (pw.x or 0)
            local dy = lp.y - (pw.y or 0)
            local dz = lp.z - (pw.z or -0.8)
            if sqrt(dx * dx + dy * dy + dz * dz) <= ((pw.r or 0.24) * 1.05) then
                inWin = true
                break
            end
        end
    end
    local hx = floor((lp.x or 0) / 0.32) + 2048
    local hy = floor((lp.y or 0) / 0.32) + 2048
    local hz = floor((lp.z or 0) / 0.32) + 2048
    local sd = floor(tonumber(rough.seed) or 1)
    local h = (JadeField.Imul32(hx, 73856093)
        ~ JadeField.Imul32(hy, 19349663)
        ~ JadeField.Imul32(hz, 83492791)
        ~ JadeField.Imul32(sd, 2654435761)) & 0xFFFFFFFF
    h = (h ~ (h >> 13)) & 0xFFFFFFFF
    local orig = rough.originId and M.ORIGINS[rough.originId] or nil
    local tCfg = (rough.stone ~= "jade") and M.NonJadeTierDef(rough.stone, rough.stoneTier) or nil
    if not inWin then
        local h2 = (JadeField.Imul32(h, 2246822519) ~ 0x85ebca6b) & 0xFFFFFFFF
        local blindRoll = ((h2 >> 8) & 0xFFFF) / 65535.0
        local darkRind = (rough.rind == "wusha" or rough.rind == "wuyapi" or rough.rind == "heipiqiao")
        local blindP = (orig and orig.blindP) or (darkRind and 0.26 or nil) or (tCfg and tCfg.blindP) or 0.12
        if blindRoll < blindP then
            return {
                water = "皮厚难透",
                tone = "吃光难辨",
                crack = "压灯不透 · 风险未知",
                hasCrack = false,
                isMajorCrack = false,
                verdictTone = "warn",
                blocked = true,
                inWindow = false,
                cotton = 0,
                dirt = 0,
                moss = 0,
            }
        end
    end

    local noise = ((h & 0xFFFF) / 32767.5) - 1.0
    local darkRind = (rough.rind == "wusha" or rough.rind == "wuyapi" or rough.rind == "heipiqiao")
    local amp = inWin and 0.0 or ((orig and orig.rindNoise) or (darkRind and 0.13 or 0.10))
    local zBias = inWin and 0.0 or 0.035
    local zObs = max(0.0, min(1.0, M.SurfaceZhong(rough) + zBias + noise * amp))

    local stone = rough.stone or "jade"
    local water
    if stone == "jade" then
        if zObs >= 0.80 then water = "全透起荧"
        elseif zObs >= 0.65 then water = "四分冰透"
        elseif zObs >= 0.50 then water = "三分水"
        elseif zObs >= 0.34 then water = "二分水"
        elseif zObs >= 0.20 then water = "一分水"
        else water = "光散水短" end
    else
        if zObs >= 0.72 then water = "通透凝润"
        elseif zObs >= 0.48 then water = "水头尚足"
        elseif zObs >= 0.26 then water = "微透泛光"
        else water = "质密难透" end
    end

    local gr, cot, dirt, moss = 0.0, 0.0, 0.0, 0.0
    if rough.J then
        local sx, sy, sz = lp.x or 0, lp.y or 0, lp.z or 0
        local dx2, dy2, dz2 = sx, sy, sz
        if not inWin then
            local len = sqrt(sx * sx + sy * sy + sz * sz)
            if len > 0.2 then
                local sc = (len - 0.095) / len
                sx, sy, sz = sx * sc, sy * sc, sz * sc
                local sc2 = max(0.05, len - 0.145) / len
                dx2, dy2, dz2 = (lp.x or 0) * sc2, (lp.y or 0) * sc2, (lp.z or 0) * sc2
            end
        end
        gr, cot, dirt, moss = JadeField.JadeAt(sx, sy, sz, rough.J)
        if not inWin then
            local gr2, cot2, dirt2, moss2 = JadeField.JadeAt(dx2, dy2, dz2, rough.J)
            gr = (gr + (gr2 or gr)) * 0.5
            cot = max(cot or 0, cot2 or 0)
            dirt = max(dirt or 0, dirt2 or 0)
            moss = max(moss or 0, moss2 or 0)
        end
    end
    local noiseG = (((h >> 16) & 0xFFFF) / 32767.5) - 1.0
    local grObs = inWin and gr or max(0.0, min(1.0, gr + noiseG * 0.06))
    local hue = rough.hue or "green"
    local tone
    if (dirt or 0) >= 0.20 or (moss or 0) >= 0.26 then
        tone = "底见暗杂"
    elseif (cot or 0) >= 0.24 then
        tone = "白棉偏厚"
    elseif stone == "jade" then
        if hue == "green" then
            if grObs > 0.56 then tone = "浓绿聚光"
            elseif grObs > 0.24 then tone = "泛青绿气"
            elseif (cot or 0) > 0.28 then tone = "白雾略厚"
            else tone = "底色偏淡" end
        elseif hue == "lavender" then
            tone = grObs > 0.24 and "透淡紫气" or "白雾微透"
        elseif hue == "yellow" then
            tone = "见黄雾气"
        elseif hue == "black" then
            tone = grObs > 0.35 and "透墨翠绿" or "黑底吃光"
        else
            tone = zObs >= 0.50 and "白冰清透" or "白底干涩"
        end
    else
        if grObs > 0.46 then tone = "色气聚浓"
        elseif grObs > 0.20 then tone = "隐见本色"
        else tone = "底灰偏暗" end
    end

    local near, cr, ci = M.AnyCrackNear(rough, lp.x or 0, lp.y or 0, lp.z or 0, inWin and 0.34 or 0.30, true)
    local isMaj = near and cr and cr.kind == "major" or false
    local crack, verdictTone
    if isMaj then
        crack, verdictTone = "断光大裂 · 风险极高", "bad"
    elseif near then
        crack, verdictTone = "隐见细裂 · 注意避裂", "warn"
    elseif (dirt or 0) >= 0.20 or (moss or 0) >= 0.26 then
        crack, verdictTone = "暗斑杂重 · 表现偏差", "bad"
    elseif (cot or 0) >= 0.24 then
        crack, verdictTone = "棉重发糊 · 表现偏弱", "warn"
    elseif stone == "jade" then
        local hasColor = (grObs >= 0.46 and hue ~= "none")
        if zObs < 0.26 then
            if grObs >= 0.45 and hue ~= "none" then
                crack, verdictTone = "种嫩带色 · 表现一般", "warn"
            else
                crack, verdictTone = "种粗水短 · 表现偏差", "bad"
            end
        elseif zObs < 0.48 then
            if grObs >= 0.48 and hue ~= "none" and (cot or 0) < 0.14 then
                crack, verdictTone = "水短带色 · 表现尚可", "mid"
            else
                crack, verdictTone = "水头偏短 · 表现一般", "warn"
            end
        elseif zObs < 0.65 then
            crack, verdictTone = hasColor and "种水带色 · 表现不错" or "水头尚足 · 表现中上", "good"
        elseif zObs < 0.80 then
            if grObs >= 0.48 and hue ~= "none" then
                crack, verdictTone = "冰透聚色 · 表现极佳", "top"
            else
                crack, verdictTone = "冰透净润 · 表现优良", "good"
            end
        else
            if grObs >= 0.48 and hue ~= "none" then
                crack, verdictTone = "起荧满色 · 顶级表现", "top"
            else
                crack, verdictTone = "高冰起荧 · 表现极佳", "top"
            end
        end
    else
        if zObs < 0.26 then
            crack, verdictTone = "质密干涩 · 表现偏差", "bad"
        elseif zObs < 0.48 then
            if grObs >= 0.36 then
                crack, verdictTone = "微透带色 · 表现尚可", "mid"
            else
                crack, verdictTone = "微透平平 · 表现一般", "warn"
            end
        elseif zObs < 0.72 then
            crack, verdictTone = (grObs >= 0.42) and "温润聚色 · 表现不错" or "水头尚足 · 表现中上", "good"
        else
            crack, verdictTone = (grObs >= 0.45) and "凝润满色 · 顶级表现" or "通透凝润 · 表现优良", "good"
        end
    end
    return {
        water = water,
        tone = tone,
        crack = crack,
        hasCrack = near == true,
        isMajorCrack = isMaj,
        verdictTone = verdictTone,
        cotton = cot,
        dirt = dirt,
        moss = moss,
        crackIndex = near and ci or nil,
        blocked = false,
        inWindow = inWin,
    }
end

function M.SampleStats(rough, pts)
    local g, gmax, cot, dirtSum, dirtMax, mossSum, mossMax, n = 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0
    local vals = {}
    for _, p in ipairs(pts) do
        local gr, ct, dt, ms = JadeField.JadeAt(p[1], p[2], p[3], rough.J)
        g = g + gr
        if gr > gmax then gmax = gr end
        cot = cot + ct
        dt = dt or 0.0
        ms = ms or 0.0
        dirtSum = dirtSum + dt
        if dt > dirtMax then dirtMax = dt end
        mossSum = mossSum + ms
        if ms > mossMax then mossMax = ms end
        n = n + 1
        vals[n] = gr
    end
    local denom = max(1, n)
    g = g / denom
    cot = cot / denom
    local dirt = min(1.0, (dirtSum / denom) * 0.65 + dirtMax * 0.35)
    local moss = min(1.0, (mossSum / denom) * 0.65 + mossMax * 0.35)
    local varr = 0.0
    for i = 1, n do
        local d = vals[i] - g
        varr = varr + d * d
    end
    return {
        green = g,
        gmax = gmax,
        cotton = cot,
        dirt = dirt,
        moss = moss,
        even = 1.0 - sqrt(varr / denom) * 2.0,
    }
end

function M.ColorWord(hue, green, stone)
    if stone == "tianhuang" then
        if hue == "juhuang" then return green > 0.50 and "浓橘皮黄" or "橘黄丝纹" end
        if hue == "jinyou" then return green > 0.45 and "黄金黄" or "淡金丝" end
        return green > 0.45 and "桂花黄" or "淡桂黄"
    elseif stone == "jixue" then
        if green < 0.14 then return "微血" end
        if hue == "dahong" then return green > 0.55 and "满血大红袍" or "大红血脉" end
        if hue == "xianxue" then return green > 0.45 and "鲜鸡血" or "条血带" end
        return green > 0.45 and "牛血红" or "暗红斑"
    elseif stone == "hetian" then
        if hue == "yangzhi" then return green > 0.35 and "羊脂凝白" or "暖白润" end
        if hue == "biyu" then return green > 0.48 and "菠菜浓绿" or "青碧" end
        if hue == "tangyu" then return green > 0.45 and "糖色浓" or "淡糖料" end
        return green > 0.42 and "青白温润" or "清青白"
    elseif stone == "nanhong" then
        if hue == "shizihong" then return green > 0.50 and "满肉柿子红" or "冰红料" end
        if hue == "jinhong" then return green > 0.48 and "满色锦红" or "匀红" end
        return green > 0.45 and "玫瑰红艳" or "浅红"
    elseif stone == "lapis" then
        if hue == "diwanglan" then return green > 0.52 and "无白帝青" or "正蓝" end
        return green > 0.46 and "星点洒金" or "少白青"
    end

    if hue == "none" or green < 0.08 then return "白底" end
    if hue == "green" then
        if green > 0.68 then return "帝王绿" end
        if green > 0.42 then return "阳绿" end
        if green > 0.2 then return "飘绿" end
        return "飘花"
    end
    if hue == "lavender" then
        if green > 0.5 then return "浓紫罗兰" end
        if green > 0.2 then return "紫罗兰" end
        return "春带彩"
    end
    if hue == "yellow" then
        return green > 0.45 and "黄翡" or "飘黄"
    end
    return green > 0.4 and "墨翠" or "飘墨"
end

function M.JadeName(rec)
    local stone = rec.stone or "jade"
    local p = (M.PRODUCTS[rec.product] or M.PRODUCTS.buckle).name
    local w = M.ColorWord(rec.hue, rec.green or 0.6, stone)
    local suffix = (p == "蛋面") and (rec.metal and "戒" or "蛋面") or p
    local zw = M.ZhongWord(rec.zhong or 0.6, stone)
    if stone ~= "jade" then
        local stPrefix = (M.STONES[stone] and M.STONES[stone].prefix) or ""
        return stPrefix .. zw .. suffix
    end
    return zw .. (w == "白底" and "" or w) .. suffix
end

return M
