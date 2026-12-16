-- 玉石与名石（翡翠 / 田黄石 / 鸡血石 / 和田玉）：毛料生成、看皮线索、切面评估与品名
local JadeField = require("Core/JadeField")
local Config = require("Config")

local M = {}

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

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
    cabochon = { name = "蛋面", mm = 9.0, note = "只取最好的一小块", mult = 0.18 },
    plaque = { name = "无事牌", mm = 22.0, note = "端方温润 · 显地显纹", mult = 0.42 },
    seal = { name = "方章", mm = 18.0, note = "文人印石 · 镇纸藏珍", mult = 0.65 },
    carving = { name = "雕件", mm = 24.0, note = "因色取巧 · 俏色为王", mult = 0.46 },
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
    lapis     = { 300,   300,   250,   150 },
    nanhong   = { 450,   650,   500,   350 },
    hetian    = { 1200,  2200,  1800,  1600 },
    jade      = { 1000,  2200,  1800,  1200 },
    jixue     = { 1800,  3200,  2600,  1800 },
    tianhuang = { 18000, 28000, 24000, 15000 },
}

function M.EstimateRoughAsk(rec, jitter)
    local st = (rec and rec.stone) or "jade"
    local cfg = M.ROUGH_ASK[st] or M.ROUGH_ASK.jade
    local rind = rec and rec.rind
    local goodRind = (rind == "wusha" or rind == "wuyapi" or rind == "sajin")
    local raw = cfg[1]
        + ((rec and rec.songhua) and cfg[2] or 0)
        + ((rec and rec.mang) and cfg[3] or 0)
        + (goodRind and cfg[4] or 0)
    local lump = tonumber(rec and rec.lump) or 1.05
    local jit = tonumber(jitter) or 1.05
    return max(200, Config.RoundPrice(raw * jit * lump))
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
    jixue = 1.02,
    jade = 1.00,
    tianhuang = 0.96,
    lapis = 0.92,
    hetian = 0.76,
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

function M.AnyCrackNear(rough, x, y, z, tol)
    local cracks = M.CracksOf(rough)
    if #cracks == 0 then return false end
    tol = tol or 0.16
    local seed = rough and rough.J and rough.J.seed or 0
    for _, cr in ipairs(cracks) do
        local cx, cy, cz = cr.n[1] * cr.d, cr.n[2] * cr.d, cr.n[3] * cr.d
        local dx, dy, dz = x - cx, y - cy, z - cz
        if sqrt(dx * dx + dy * dy + dz * dz) <= (cr.r + 0.06) then
            local sd = JadeField.CrackSD(x, y, z, cr, seed)
            if math.abs(sd) < tol then
                return true, cr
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
    local z = force.zhong ~= nil and force.zhong or min(0.97, r() ^ 1.45)
    local hue = force.hue or pickHue(stone, r)
    local colorAmt = force.colorAmt ~= nil and force.colorAmt or (r() ^ 1.55)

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

    local rind = force.rind or pickRind(stone, z, r)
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
                }
            end
        end
    else
        local defect = max(0.4, min(1.5, (STONE_DEFECT[stone] or 1.0) * (1.10 - z * 0.20) * (force.defectMul or 1.0)))
        local p0 = max(0.08, min(0.55, 0.22 / defect))
        local rem = 1.0 - p0
        local p1 = rem * max(0.34, min(0.62, 0.51 / (0.85 + 0.15 * defect)))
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
            local isMajor = (i == 1)
            local cd = isMajor and ((r() - 0.5) * 0.58) or ((r() < 0.5 and -1 or 1) * (0.18 + r() * 0.42))
            local cr = isMajor and (0.78 + r() * 0.52) or (0.36 + r() * 0.30)
            cracks[#cracks + 1] = {
                n = { nx / L, ny / L, nz / L },
                d = cd,
                r = cr,
                kind = isMajor and "major" or "minor",
            }
        end
    end
    local crack = cracks[1]
    local lump = 0.94 + r() * 0.34
    local songhua = (colorAmt > 0.45 and hue ~= "none") and true or (r() < 0.15)
    local mang = z > 0.55 and (r() < 0.75) or (r() < 0.2)
    local ask = M.EstimateRoughAsk({ stone = stone, songhua = songhua, mang = mang, rind = rind, lump = lump }, 0.8 + r() * 0.5)
    return {
        kind = "jade",
        stone = stone,
        id = "j" .. toBase36(seed),
        seed = seed,
        zhong = z,
        hue = hue,
        colorAmt = colorAmt,
        J = J,
        rind = rind,
        crack = crack,
        cracks = cracks,
        lump = lump,
        songhua = songhua,
        mang = mang,
        ask = ask,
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
