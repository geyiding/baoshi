-- 玉石与名石（翡翠 / 田黄石 / 鸡血石 / 和田玉）：毛料生成、看皮线索、切面评估与品名
local JadeField = require("Core/JadeField")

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
        priceMul = 1.25,
    },
    jixue = {
        name = "鸡血石",
        prefix = "鸡血",
        note = "朱砂鲜血入冻地，印石至宝",
        products = { "seal", "plaque", "cabochon" },
        rinds = { "huipiqiao", "heipiqiao", "huangsha" },
        priceMul = 1.18,
    },
    hetian = {
        name = "和田玉",
        prefix = "和田",
        note = "羊脂油润如凝膏，君子佩玉",
        products = { "plaque", "bangle", "seal" },
        rinds = { "zaohong", "sajin", "qiulipi" },
        priceMul = 1.12,
    },
    nanhong = {
        name = "南红玛瑙",
        prefix = "南红",
        note = "锦红柿子冻润，中国红宝玉",
        products = { "buckle", "plaque", "cabochon" },
        rinds = { "hongpi", "wuyapi", "huangsha" },
        priceMul = 1.08,
    },
    lapis = {
        name = "青金石",
        prefix = "青金",
        note = "帝王深蓝洒金点，古域圣石",
        products = { "plaque", "seal", "cabochon" },
        rinds = { "huipiqiao", "baiyan", "wusha" },
        priceMul = 1.10,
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
    bangle = { name = "手镯", mm = 33.7, note = "最吃料 · 最值钱", mult = 3.0 },
    buckle = { name = "平安扣", mm = 20.0, note = "寓意好 · 好出手", mult = 1.6 },
    cabochon = { name = "蛋面", mm = 9.0, note = "只取最好的一小块", mult = 1.25 },
    plaque = { name = "无事牌", mm = 22.0, note = "端方温润 · 显地显纹", mult = 2.15 },
    seal = { name = "方章", mm = 18.0, note = "文人印石 · 镇纸藏珍", mult = 2.45 },
    carving = { name = "雕件", mm = 24.0, note = "因色取巧 · 俏色为王", mult = 2.4 },
}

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
    { "tianhuang", 14 },
    { "jixue", 14 },
    { "hetian", 14 },
    { "nanhong", 10 },
    { "lapis", 10 },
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
            cotton = force.cotton ~= nil and force.cotton or min(0.65, (1.0 - z) * 0.55 * r() + 0.04),
        }
    elseif stone == "jixue" then
        J = {
            seed = (seed * 7 + 3) & 0xFFFFFFFF,
            scale = 1.6 + r() * 1.2,
            thr = 0.76 - colorAmt * 0.44,
            vein = 0.65 + r() * 0.32,
            warp = 0.8 + r() * 0.8,
            cotton = force.cotton ~= nil and force.cotton or min(0.75, (1.0 - z) * 0.65 * r() + 0.06),
        }
    elseif stone == "hetian" then
        J = {
            seed = (seed * 7 + 3) & 0xFFFFFFFF,
            scale = 1.1 + r() * 0.9,
            thr = 0.54 - colorAmt * 0.28,
            vein = 0.16 + r() * 0.25,
            warp = 0.4 + r() * 0.5,
            cotton = force.cotton ~= nil and force.cotton or min(0.45, (1.0 - z) * 0.40 * r() + 0.02),
        }
    else
        J = {
            seed = (seed * 7 + 3) & 0xFFFFFFFF,
            scale = 1.3 + r() * 1.4,
            thr = 0.78 - colorAmt * 0.42,
            vein = 0.3 + r() * 0.6,
            warp = 0.6 + r() * 0.9,
            cotton = force.cotton ~= nil and force.cotton or min(1.0, (1.0 - z) * 0.9 * r() + 0.1),
        }
    end

    local rind = force.rind or pickRind(stone, z, r)
    local crack = nil
    if r() < 0.22 then
        local nx, ny, nz = r() - 0.5, r() - 0.5, r() - 0.5
        local cd = (r() - 0.5) * 0.6
        local cr = 0.5 + r() * 0.5
        local L = sqrt(nx * nx + ny * ny + nz * nz)
        if L == 0 then L = 1 end
        crack = { n = { nx / L, ny / L, nz / L }, d = cd, r = cr }
    end
    local lump = 0.94 + r() * 0.34
    local songhua = (colorAmt > 0.45 and hue ~= "none") and true or (r() < 0.15)
    local mang = z > 0.55 and (r() < 0.75) or (r() < 0.2)
    local sMul = (M.STONES[stone] and M.STONES[stone].priceMul) or 1.0
    local ask = round((620 + (songhua and 1180 or 0) + (mang and 960 or 0) + ((rind == "wusha" or rind == "wuyapi" or rind == "sajin") and 620 or 0)) * (0.8 + r() * 0.5) * lump * sMul / 10) * 10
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
        lump = lump,
        songhua = songhua,
        mang = mang,
        ask = ask,
    }
end

function M.SampleStats(rough, pts)
    local g, gmax, cot, n = 0.0, 0.0, 0.0, 0
    local vals = {}
    for _, p in ipairs(pts) do
        local gr, ct = JadeField.JadeAt(p[1], p[2], p[3], rough.J)
        g = g + gr
        if gr > gmax then gmax = gr end
        cot = cot + ct
        n = n + 1
        vals[n] = gr
    end
    local denom = max(1, n)
    g = g / denom
    cot = cot / denom
    local varr = 0.0
    for i = 1, n do
        local d = vals[i] - g
        varr = varr + d * d
    end
    return {
        green = g,
        gmax = gmax,
        cotton = cot,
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
