-- 单一深渊矿洞配置、无极连续深度概率加权、库里南级巨晶与分级播报
local JadeField = require("Core/JadeField")
local Species = require("Data/Species")
local Rough = require("Gem/Rough")
local JadeData = require("Data/JadeData")
local Pack = require("Core/Pack")

local M = {}

local floor, min, max, sqrt, exp, log, sin, pi =
    math.floor, math.min, math.max, math.sqrt, math.exp, math.log, math.sin, math.pi

local function clamp(x, a, b)
    if x < a then return a end
    if x > b then return b end
    return x
end

local function lerp(a, b, t)
    return a + (b - a) * clamp(t, 0, 1)
end

local function lerpColor(ca, cb, t)
    t = clamp(t, 0, 1)
    return {
        lerp(ca[1], cb[1], t),
        lerp(ca[2], cb[2], t),
        lerp(ca[3], cb[3], t),
    }
end

M.SINGLE_DISTRICT = "local_pit"
M.PERMIT_BASE_COST = 300
M.PERMIT_COST = 300
M.SHAFT_SLAB_M = 1.0
M.REF_DEPTH_M = 600.0
M.MAX_DEPTH_M = 600.0

---@type table[]
M.STRATA = {
    {
        id = 1,
        name = "浅岩风化层",
        geodeChance = 0.24,
        goldMin = 120,
        goldMax = 280,
        stabDrain = 0,
        jadeChance = 0.42,
        rareBias = 0,
        bigChance = 0.14,
        galaxyChance = 0.02,
        zhongMin = 0.05,
        lampColor = { 1.0, 0.94, 0.86 },
        rimColor = { 0.52, 0.66, 0.86 },
        bgColor = { 0.022, 0.025, 0.032 },
        wallColors = {
            [0] = { 0.38, 0.42, 0.47 },
            [1] = { 0.72, 0.70, 0.65 },
            [2] = { 0.30, 0.34, 0.40 },
            [3] = { 0.18, 0.21, 0.25 },
            [4] = { 0.34, 0.60, 0.46 },
        },
    },
    {
        id = 2,
        name = "石英老脉",
        geodeChance = 0.44,
        goldMin = 420,
        goldMax = 820,
        stabDrain = 0,
        jadeChance = 0.48,
        rareBias = 1,
        bigChance = 0.24,
        galaxyChance = 0.06,
        zhongMin = 0.22,
        lampColor = { 0.97, 0.96, 0.94 },
        rimColor = { 0.52, 0.62, 0.82 },
        bgColor = { 0.020, 0.022, 0.028 },
        wallColors = {
            [0] = { 0.36, 0.38, 0.42 },
            [1] = { 0.76, 0.74, 0.66 },
            [2] = { 0.34, 0.32, 0.40 },
            [3] = { 0.17, 0.18, 0.22 },
            [4] = { 0.68, 0.60, 0.36 },
        },
    },
    {
        id = 3,
        name = "赤铁古坑",
        geodeChance = 0.60,
        goldMin = 780,
        goldMax = 1380,
        stabDrain = 2.4,
        jadeChance = 0.52,
        rareBias = 2,
        bigChance = 0.36,
        galaxyChance = 0.12,
        zhongMin = 0.38,
        lampColor = { 1.0, 0.88, 0.74 },
        rimColor = { 0.74, 0.44, 0.32 },
        bgColor = { 0.026, 0.016, 0.014 },
        wallColors = {
            [0] = { 0.40, 0.31, 0.29 },
            [1] = { 0.74, 0.66, 0.58 },
            [2] = { 0.44, 0.24, 0.20 },
            [3] = { 0.19, 0.14, 0.14 },
            [4] = { 0.72, 0.38, 0.30 },
        },
    },
    {
        id = 4,
        name = "幽岩暗河",
        geodeChance = 0.72,
        goldMin = 1200,
        goldMax = 2100,
        stabDrain = 3.0,
        jadeChance = 0.50,
        rareBias = 3,
        bigChance = 0.48,
        galaxyChance = 0.18,
        zhongMin = 0.50,
        lampColor = { 0.88, 0.98, 0.94 },
        rimColor = { 0.32, 0.74, 0.66 },
        bgColor = { 0.012, 0.022, 0.024 },
        wallColors = {
            [0] = { 0.24, 0.34, 0.37 },
            [1] = { 0.56, 0.70, 0.68 },
            [2] = { 0.20, 0.30, 0.34 },
            [3] = { 0.12, 0.17, 0.20 },
            [4] = { 0.26, 0.72, 0.60 },
        },
    },
    {
        id = 5,
        name = "金伯利角砾",
        geodeChance = 0.82,
        goldMin = 1800,
        goldMax = 3000,
        stabDrain = 3.4,
        jadeChance = 0.42,
        rareBias = 4,
        bigChance = 0.58,
        galaxyChance = 0.26,
        zhongMin = 0.60,
        lampColor = { 0.92, 0.95, 1.0 },
        rimColor = { 0.54, 0.54, 0.88 },
        bgColor = { 0.016, 0.018, 0.030 },
        wallColors = {
            [0] = { 0.24, 0.25, 0.32 },
            [1] = { 0.54, 0.56, 0.68 },
            [2] = { 0.26, 0.26, 0.38 },
            [3] = { 0.12, 0.13, 0.19 },
            [4] = { 0.56, 0.52, 0.86 },
        },
    },
    {
        id = 6,
        name = "地心太古脉",
        geodeChance = 0.90,
        goldMin = 2600,
        goldMax = 4500,
        stabDrain = 3.8,
        jadeChance = 0.46,
        rareBias = 5,
        bigChance = 0.68,
        galaxyChance = 0.35,
        zhongMin = 0.68,
        lampColor = { 1.0, 0.92, 0.72 },
        rimColor = { 0.88, 0.68, 0.32 },
        bgColor = { 0.018, 0.012, 0.018 },
        wallColors = {
            [0] = { 0.22, 0.19, 0.25 },
            [1] = { 0.78, 0.70, 0.50 },
            [2] = { 0.30, 0.22, 0.32 },
            [3] = { 0.11, 0.09, 0.14 },
            [4] = { 0.90, 0.70, 0.30 },
        },
    },
}

-- 统一单一深井，兼容旧档引用的DISTRICT表
---@type string[]
M.DISTRICT_ORDER = { "local_pit" }
---@type string[]
M.PERMIT_ORDER = { "local_pit" }

---@type table<string, table>
M.DISTRICTS = {
    local_pit = {
        id = "local_pit",
        name = "深渊矿洞",
        short = "深渊",
        sub = "单一深井 · 无极纵深 · 愈深愈珍",
        pin = { 0.50, 0.50 },
        unlockFame = 0,
        unlockCost = 0,
        leaseCost = 12000,
        leaseBatch = 2,
        permitCost = M.PERMIT_COST,
        permanent = false,
        oddsTag = "无极纵深矿脉 · 每次下矿办证",
        bigTag = "每深一米，极品与巨晶概率平滑递增",
        riskTag = "深掘",
        fragileMul = 1.0,
        specialty = "全谱玉石 · 名矿彩宝 · 深渊巨晶",
        icon = "Textures/Compare/jade.png",
    },
}

-- 帕敢经典名场口（中深层逐步解锁）
---@type table[]
M.HPAKANT_ORIGINS = {
    {
        id = "moxisha", name = "帕敢·莫西沙", rind = "baiyan",
        zhongFloor = 0.68, greenBias = 0.45, cottonMax = 0.14, crackOdd = 0.14,
        phenoms = { "sky_blue", "imperial_green", "dragon_stone" },
    },
    {
        id = "muna", name = "帕敢·木那", rind = "huangsha",
        zhongFloor = 0.58, greenBias = 0.55, cottonMax = 0.34, crackOdd = 0.12,
        phenoms = { "snow_cotton", "imperial_green", "spring_color" },
    },
    {
        id = "huika", name = "帕敢·会卡", rind = "hongpi",
        zhongFloor = 0.52, greenBias = 0.62, cottonMax = 0.22, crackOdd = 0.26,
        phenoms = { "spring_color", "tricolor", "imperial_green" },
    },
    {
        id = "mowanji", name = "帕敢·莫湾基", rind = "wusha",
        zhongFloor = 0.62, greenBias = 0.68, cottonMax = 0.20, crackOdd = 0.22,
        phenoms = { "imperial_green", "dragon_stone", "tricolor" },
    },
}

M.DEPTH_STRATA = {
    [1] = {
        name = "浅岩风化层",
        [0] = { 0.40, 0.43, 0.48 },
        [1] = { 0.74, 0.72, 0.67 },
        [2] = { 0.30, 0.34, 0.40 },
        [3] = { 0.19, 0.22, 0.26 },
        [4] = { 0.34, 0.60, 0.46 },
        [5] = { 0.50, 0.54, 0.60 },
        [6] = { 0.16, 0.19, 0.23 },
    },
    [2] = {
        name = "石英老脉",
        [0] = { 0.36, 0.38, 0.43 },
        [1] = { 0.76, 0.74, 0.66 },
        [2] = { 0.29, 0.31, 0.38 },
        [3] = { 0.17, 0.19, 0.24 },
        [4] = { 0.68, 0.58, 0.36 },
        [5] = { 0.48, 0.50, 0.56 },
        [6] = { 0.15, 0.17, 0.22 },
    },
    [3] = {
        name = "赤铁古坑",
        [0] = { 0.44, 0.34, 0.32 },
        [1] = { 0.76, 0.68, 0.60 },
        [2] = { 0.38, 0.25, 0.22 },
        [3] = { 0.21, 0.15, 0.15 },
        [4] = { 0.72, 0.38, 0.30 },
        [5] = { 0.52, 0.42, 0.39 },
        [6] = { 0.17, 0.13, 0.13 },
    },
    [4] = {
        name = "幽岩暗河",
        [0] = { 0.26, 0.36, 0.40 },
        [1] = { 0.64, 0.74, 0.73 },
        [2] = { 0.20, 0.30, 0.34 },
        [3] = { 0.13, 0.19, 0.22 },
        [4] = { 0.26, 0.72, 0.58 },
        [5] = { 0.38, 0.50, 0.54 },
        [6] = { 0.12, 0.17, 0.20 },
    },
    [5] = {
        name = "金伯利角砾",
        [0] = { 0.26, 0.27, 0.36 },
        [1] = { 0.64, 0.66, 0.76 },
        [2] = { 0.24, 0.25, 0.38 },
        [3] = { 0.14, 0.15, 0.22 },
        [4] = { 0.54, 0.50, 0.84 },
        [5] = { 0.42, 0.44, 0.56 },
        [6] = { 0.13, 0.14, 0.21 },
    },
    [6] = {
        name = "地心太古脉",
        [0] = { 0.24, 0.20, 0.27 },
        [1] = { 0.82, 0.74, 0.54 },
        [2] = { 0.28, 0.20, 0.30 },
        [3] = { 0.13, 0.10, 0.16 },
        [4] = { 0.90, 0.70, 0.28 },
        [5] = { 0.46, 0.38, 0.48 },
        [6] = { 0.11, 0.09, 0.14 },
    },
}

function M.DepthProfile(depthM)
    local d = max(0, tonumber(depthM) or 0)
    local p = 1.0 - exp(-((d / 285.0) ^ 1.05))
    local overTail = log(1.0 + d / 600.0)
    local p115 = p ^ 1.15
    local p125 = p ^ 1.25
    local p135 = p ^ 1.35
    return {
        depthM = d,
        p = p,
        overTail = overTail,
        rareBonus = clamp(p * 1.05 + overTail * 0.10, 0.0, 1.35),
        rarePct = clamp(floor((0.08 + p * 0.84 + overTail * 0.06) * 100 + 0.5), 8, 99),
        giantScaleMax = floor((1.40 * exp(5.45 * p125) * (1.0 + 0.25 * overTail)) * 10 + 0.5) / 10,
        phenomPct = clamp(floor((0.005 + 0.39 * (p ^ 1.25) + 0.04 * overTail) * 100 + 0.5), 1, 55),
        geodeChance = clamp(0.24 + 0.68 * p, 0.24, 0.95),
        bigChance = clamp(0.14 + 0.58 * p, 0.14, 0.82),
        jadeChance = 0.42 + 0.08 * sin(p * pi),
        galaxyChance = clamp(0.004 + 0.40 * (p ^ 1.35) + 0.04 * overTail, 0.004, 0.52),
        stabDrain = max(0.0, (p - 0.10) * 4.2),
        goldMin = floor(120 + 2600 * p135 * (1.0 + 0.20 * overTail)),
        goldMax = floor(280 + 4400 * p135 * (1.0 + 0.20 * overTail)),
    }
end

function M.DistrictStratumColors(_, zIdx)
    local idx = max(1, min(#M.DEPTH_STRATA, floor(tonumber(zIdx) or 1)))
    return M.DEPTH_STRATA[idx]
end

function M.BlendedStratumColors(depthM, offsetSteps)
    local prof = M.DepthProfile((tonumber(depthM) or 0) + (tonumber(offsetSteps) or 0) * 12.0)
    local n = #M.DEPTH_STRATA
    local fIdx = clamp(1.0 + prof.p * (n - 1) + (tonumber(offsetSteps) or 0) * 0.45, 1.0, n * 1.0)
    local i0 = floor(fIdx)
    local i1 = min(n, i0 + 1)
    local frac = fIdx - i0
    local a, b = M.DEPTH_STRATA[i0], M.DEPTH_STRATA[i1]
    local out = { name = a.name }
    for cid = 0, 6 do
        out[cid] = lerpColor(a[cid] or a[0], b[cid] or b[0], frac)
    end
    return out
end

M.SHAFT_ZONES = {
    { minM = 0,   short = "浅表岩壁", name = "浅表岩壁", desc = "普料试手·金银散矿", stratum = 1 },
    { minM = 20,  short = "石英岩脉", name = "石英岩脉", desc = "彩宝渐显·老坑玉籽", stratum = 2 },
    { minM = 65,  short = "赤铁幽岩", name = "赤铁幽岩", desc = "名矿原石·百万珍品", stratum = 3 },
    { minM = 140, short = "暗河老脉", name = "暗河老脉", desc = "巨晶老料·千万重器", stratum = 4 },
    { minM = 260, short = "金伯利带", name = "金伯利带", desc = "钻脉巨胚·亿元藏珍", stratum = 5 },
    { minM = 420, short = "深渊极脉", name = "深渊极脉", desc = "库里南级·无极极境", stratum = 6 },
}

function M.ShaftZone(totalM)
    local m = max(0, tonumber(totalM) or 0)
    local prof = M.DepthProfile(m)
    local out = M.SHAFT_ZONES[1]
    for i = 2, #M.SHAFT_ZONES do
        if m >= M.SHAFT_ZONES[i].minM then
            out = M.SHAFT_ZONES[i]
        end
    end
    local copy = {}
    for k, v in pairs(out) do copy[k] = v end
    copy.rareBonus = prof.rareBonus
    copy.atPeak = false
    return copy
end

M.SHAFT_MILESTONES = {
    { m = 5,   title = "5米 · 初入矿脉",   gold = 250 },
    { m = 15,  title = "15米 · 石英老脉",  gold = 800 },
    { m = 30,  title = "30米 · 越过古井",  gold = 1800 },
    { m = 50,  title = "50米 · 赤铁古坑",  gold = 4000 },
    { m = 80,  title = "80米 · 暗河初现",  gold = 8000 },
    { m = 120, title = "120米 · 幽岩巨晶", gold = 16000 },
    { m = 180, title = "180米 · 百丈深坑", gold = 30000 },
    { m = 240, title = "240米 · 金伯利管", gold = 60000 },
    { m = 320, title = "320米 · 亿元名脉", gold = 120000 },
    { m = 400, title = "400米 · 地心太古", gold = 250000 },
    { m = 500, title = "500米 · 传世圣窟", gold = 500000 },
    { m = 600, title = "600米 · 太古巅峰", gold = 1000000 },
}

-- 矿洞额外天然奇珍产出
M.EXTRA_FINDS = {
    { id = "gold_spacer",    cat = "accessory", name = "鎏金隔珠",   effectShort = "高定手链/戒托金件辅料", glow = { 1.0, 0.84, 0.34 }, sprite = "Textures/Metal/acc_gold_spacer.png" },
    { id = "baroque_pearl",  cat = "accessory", name = "南洋异形珠", effectShort = "DIY巴洛克镶饰辅料",     glow = { 0.96, 0.92, 0.84 }, sprite = "Textures/Metal/acc_baroque_pearl.png" },
    { id = "filigree_crown", cat = "accessory", name = "掐丝金花托", effectShort = "高定花丝工艺托架料",   glow = { 0.98, 0.76, 0.38 }, sprite = "Textures/Cabinet/pendant_frame.png" },
    { id = "meteor_clasp",   cat = "accessory", name = "天铁星纹扣", effectShort = "高定吊坠/手链珍稀扣件", glow = { 0.70, 0.84, 0.98 }, sprite = "Textures/Cabinet/gem_brooch.png" },
    { id = "amber_fossil",   cat = "curio",     name = "远古虫珀",   effectShort = "镇店光环·成件售价+5%", glow = { 0.96, 0.64, 0.16 }, sprite = "Textures/Rough/curio_amber_fossil.png" },
    { id = "water_crystal",  cat = "curio",     name = "水胆晶簇",   effectShort = "公盘压灯续航+3秒",     glow = { 0.52, 0.90, 0.98 }, sprite = "Textures/Rough/curio_water_crystal.png" },
}

local EXTRA_BY_ID = {}
for _, it in ipairs(M.EXTRA_FINDS) do EXTRA_BY_ID[it.id] = it end

function M.ExtraFindById(id)
    return EXTRA_BY_ID[id]
end

local NATURAL_CURIOS = {}
for _, it in ipairs(M.EXTRA_FINDS) do
    if it.cat == "curio" then
        NATURAL_CURIOS[#NATURAL_CURIOS + 1] = it
    end
end

function M.RollExtraFind(_, rng)
    local rfn = (type(rng) == "function") and rng or math.random
    local idx = floor(rfn() * #NATURAL_CURIOS) + 1
    return NATURAL_CURIOS[idx] or M.EXTRA_FINDS[5]
end

function M.GetDistrict(_)
    return M.DISTRICTS.local_pit
end

local function resolvePermitDepth(st, depthOrDist)
    if type(depthOrDist) == "number" then
        return max(0, depthOrDist)
    end
    local sh = st and ((st.mineShafts and st.mineShafts.local_pit) or st.mineShaft)
    return max(0, tonumber(sh and sh.totalM) or 0)
end

local function computeRawPermitFee(depthM)
    local d = clamp(tonumber(depthM) or 0, 0, 1200)
    return M.PERMIT_BASE_COST + floor(d * 15 / 10 + 0.5) * 10
end

function M.CanUseRescuePermit(st, depthOrDist)
    local fee = computeRawPermitFee(resolvePermitDepth(st, depthOrDist))
    if (st and tonumber(st.money) or 0) >= fee then return false end
    if not st then return true end
    local oreG = (st.ores and ((tonumber(st.ores.gold) or 0) + (tonumber(st.ores.silver) or 0))) or 0
    local ingCnt = (st.ingots and ((tonumber(st.ingots.gold) or 0) + (tonumber(st.ingots.silver) or 0) + (tonumber(st.ingots.rose) or 0) + (tonumber(st.ingots.platinum) or 0))) or 0
    return #(st.pieces or {}) == 0
        and #(st.warehouse or {}) == 0
        and #(st.haul or {}) == 0
        and #(st.jadeSlabs or {}) == 0
        and #(st.looseGems or {}) == 0
        and #(st.rawOres or {}) == 0
        and #(st.beads or {}) == 0
        and oreG == 0
        and ingCnt == 0
end

function M.PermitFee(st, depthOrDist)
    local fee = computeRawPermitFee(resolvePermitDepth(st, depthOrDist))
    if M.CanUseRescuePermit(st, depthOrDist) then
        return 0, true
    end
    return fee, false
end

function M.GetStratum(depthOrFloor, _)
    local num = tonumber(depthOrFloor) or 0
    local depthM = (num > 0 and num <= 6 and floor(num) == num) and ((num - 1) * 90) or max(0, num)
    local prof = M.DepthProfile(depthM)
    local n = #M.STRATA
    local fIdx = clamp(1.0 + prof.p * (n - 1), 1.0, n * 1.0)
    local i0 = floor(fIdx)
    local i1 = min(n, i0 + 1)
    local frac = fIdx - i0
    local a = M.STRATA[i0] or M.STRATA[1]
    local b = M.STRATA[i1] or a
    local walls = {}
    for cid = 0, 4 do
        walls[cid] = lerpColor(a.wallColors[cid] or a.wallColors[0], b.wallColors[cid] or b.wallColors[0], frac)
    end
    return {
        id = M.ShaftZone(depthM).stratum,
        name = M.ShaftZone(depthM).name,
        districtId = M.SINGLE_DISTRICT,
        geodeChance = prof.geodeChance,
        goldMin = prof.goldMin,
        goldMax = prof.goldMax,
        stabDrain = prof.stabDrain,
        jadeChance = prof.jadeChance,
        rareBias = prof.p * 5.0,
        bigChance = prof.bigChance,
        galaxyChance = prof.galaxyChance,
        zhongMin = lerp(0.05, 0.72, prof.p),
        lampColor = lerpColor(a.lampColor, b.lampColor, frac),
        rimColor = lerpColor(a.rimColor, b.rimColor, frac),
        bgColor = lerpColor(a.bgColor, b.bgColor, frac),
        wallColors = walls,
    }
end

local function pickWeighted(tbl, r)
    local tot = 0
    for _, w in ipairs(tbl) do tot = tot + w[2] end
    local x = r() * tot
    for _, w in ipairs(tbl) do
        x = x - w[2]
        if x <= 0 then return w[1] end
    end
    return tbl[1][1]
end

local function pickDepthShape(r, bigChance, minTier, p)
    local qBig = clamp(bigChance + p * 0.20 + (minTier or 0) * 0.22, 0.14, 0.92)
    local pr = r()
    if pr < qBig then
        local q = r()
        local bigPush = clamp(p * 0.25 + (minTier or 0) * 0.18, 0, 0.55)
        if q < (0.42 - bigPush * 0.35) then return "s2x2"
        elseif q < (0.68 - bigPush * 0.20) then return "sL3"
        elseif q < (0.84 - bigPush * 0.15) then return "s1x3"
        else return "s2x3" end
    end
    return r() < lerp(0.60, 0.32, p) and "s1x1" or "s1x2"
end

local function buildJadePool(p)
    return {
        { "lapis",     lerp(34.0, 5.5, p) },
        { "nanhong",   lerp(30.0, 7.5, p) },
        { "jade",      lerp(30.0, 48.0, p) },
        { "hetian",    lerp(5.0,  16.5, p) },
        { "jixue",     lerp(1.0,  12.5, p) },
        { "tianhuang", 0.002 + 12.0 * (p ^ 2.15) },
    }
end

local function buildGemPool(p, minTier)
    local p125 = p ^ 1.25
    local p145 = p ^ 1.45
    local p165 = p ^ 1.65
    local pool = {
        { "garnet",       lerp(28.0, 1.8, p ^ 0.9) },
        { "amethyst",     lerp(26.0, 1.8, p ^ 0.9) },
        { "moonstone",    lerp(18.0, 2.5, p) },
        { "aquamarine",   lerp(16.0, 3.2, p) },
        { "topaz",        lerp(12.0, 3.5, p) },
        { "tourmaline",   lerp(4.0,  7.5, p) },
        { "emerald",      lerp(1.0,  14.5, p125) },
        { "sapphire",     lerp(0.8,  15.5, p125) },
        { "ruby",         lerp(0.5,  16.5, p125) },
        { "tanzanite",    0.15 + 9.0 * p125 },
        { "spinel",       0.01 + 9.2 * (p ^ 1.75) },
        { "demantoid",    0.008 + 7.5 * (p ^ 1.85) },
        { "opal",         0.006 + 6.5 * (p ^ 1.90) },
        { "padparadscha", 0.005 + 8.5 * (p ^ 2.00) },
        { "diamond",      0.0005 + 30.0 * (p ^ 2.35) },
    }
    local mt = tonumber(minTier) or 0
    if mt > 0 then
        local n = #pool
        for idx, entry in ipairs(pool) do
            local rankFrac = (idx - 1) / (n - 1)
            entry[2] = entry[2] * (1.0 + rankFrac * mt * (0.45 + 1.65 * p))
        end
    end
    return pool
end

local function rollGemPhenom(species, rng, p, overTail, galOdd, minTier, caratMul)
    local thresh = clamp(galOdd + (minTier or 0) * (0.12 + 0.14 * p), 0.02, 0.72)
    if rng() >= thresh then return nil end
    -- 深层大克拉原晶按无极曲线连续提高「库里南星辉」觉醒几率
    if species == "diamond" or species == "ruby" or species == "sapphire" or species == "emerald" or species == "padparadscha" then
        local sizeFac = clamp((tonumber(caratMul) or 1.0) / 36.0, 0.0, 1.0)
        local mythOdd = clamp((p ^ 3.2) * (0.04 + 0.22 * sizeFac + 0.04 * overTail) + (minTier >= 2 and 0.16 * (p ^ 2.0) or 0.0), 0.0, 0.36)
        if rng() < mythOdd then
            return "cullinan_star"
        end
    end
    if species == "ruby" then
        local q = rng()
        if q < 0.44 then return "pigeon_blood"
        elseif q < 0.78 then return "star"
        else return "galaxy" end
    elseif species == "sapphire" then
        local q = rng()
        if q < 0.45 then return "cornflower"
        elseif q < 0.78 then return "star"
        else return "galaxy" end
    elseif species == "emerald" then
        return rng() < 0.55 and "trapiche" or "catseye"
    elseif species == "aquamarine" then
        return rng() < 0.62 and "paraiba" or "catseye"
    elseif species == "diamond" then
        local q = rng()
        if q < 0.48 then return "fancy_pink"
        elseif q < 0.85 then return "fancy_blue"
        else return "galaxy" end
    elseif species == "opal" then
        return "play_of_color"
    elseif species == "moonstone" then
        return "adularescence"
    elseif species == "tourmaline" then
        return "watermelon"
    elseif species == "spinel" then
        return "jedi_neon"
    elseif species == "padparadscha" then
        return rng() < 0.5 and "star" or "galaxy"
    end
    return "galaxy"
end

local function tagGiantScale(m)
    if m >= 50.0 then return "库里南级巨晶"
    elseif m >= 12.0 then return "传世巨晶"
    elseif m >= 4.0 then return "罕世巨晶"
    elseif m >= 1.8 then return "大原晶"
    end
    return nil
end

local function tagRelicScale(m)
    if m >= 18.0 then return "太古龙脉巨胚"
    elseif m >= 5.0 then return "镇馆老坑"
    elseif m >= 1.8 then return "老坑厚料"
    end
    return nil
end

local function rollGiantCaratScale(p, overTail, minTier, rng)
    local giantOdd = clamp(0.001 + 0.25 * (p ^ 1.25) + 0.03 * overTail + ((minTier >= 2) and (0.20 + 0.30 * p) or ((minTier >= 1) and (0.06 + 0.12 * p) or 0)), 0.001, 0.82)
    local scale
    if rng() < giantOdd then
        local lo = 1.15 * exp(3.95 * (p ^ 1.35))
        local hi = 1.40 * exp(5.55 * (p ^ 1.25)) * (1.0 + 0.28 * overTail)
        scale = lerp(lo, hi, rng() ^ 1.35)
    else
        local base = 1.0 + 6.5 * (p ^ 2.2) * (1.0 + 0.15 * overTail)
        scale = base * lerp(0.82, 1.35, rng())
        if minTier >= 1 then scale = scale * (1.0 + 0.45 * minTier * p) end
    end
    scale = max(1.0, floor(scale * 10 + 0.5) / 10)
    return scale, tagGiantScale(scale)
end

local function rollRelicJadeScale(p, overTail, minTier, rng)
    local relicOdd = clamp(0.001 + 0.23 * (p ^ 1.25) + 0.03 * overTail + ((minTier >= 2) and (0.20 + 0.30 * p) or ((minTier >= 1) and (0.06 + 0.12 * p) or 0)), 0.001, 0.80)
    local scale
    if rng() < relicOdd then
        local lo = 1.12 * exp(2.90 * (p ^ 1.35))
        local hi = 1.35 * exp(4.15 * (p ^ 1.25)) * (1.0 + 0.25 * overTail)
        scale = lerp(lo, hi, rng() ^ 1.35)
    else
        local base = 1.0 + 3.2 * (p ^ 2.3) * (1.0 + 0.15 * overTail)
        scale = base * lerp(0.85, 1.28, rng())
        if minTier >= 1 then scale = scale * (1.0 + 0.35 * minTier * p) end
    end
    scale = max(1.0, floor(scale * 10 + 0.5) / 10)
    return scale, tagRelicScale(scale)
end

function M.MakeFloorRough(seed, depthOrFloor, rareBonus, opts)
    opts = opts or {}
    local rawDepth = tonumber(depthOrFloor) or 0
    local depthM
    if opts.depthM ~= nil then
        depthM = max(0, tonumber(opts.depthM) or 0)
    elseif opts.exactDepth then
        depthM = max(0, rawDepth)
    elseif rawDepth <= 3 and rawDepth >= 1 and floor(rawDepth) == rawDepth then
        -- 兼容旧调用(1/2/3段位)
        depthM = (rawDepth == 1 and 4) or (rawDepth == 2 and 65) or 220
    else
        depthM = max(0, rawDepth)
    end

    local prof = M.DepthProfile(depthM)
    local p = prof.p
    local overTail = prof.overTail
    local pCurve = p ^ 1.15
    local zone = M.ShaftZone(depthM)
    local minTier = opts.minTier or 0

    local salt = floor(depthM * 10 + 0.5)
    local rng = JadeField.Rng((seed * 131 + salt * 97 + 19) & 0xFFFFFFFF)
    for _ = 1, 3 do rng() end

    local rb = max(0, min(1.35, tonumber(rareBonus) or prof.rareBonus or 0))
    local jadeOdd = clamp(prof.jadeChance + rb * 0.02, 0.32, 0.65)
    local isJade = opts.forceKind == "jade" or (opts.forceKind ~= "gem" and rng() < jadeOdd)

    local rough
    if isJade then
        local stWeights = buildJadePool(p)
        local stone = pickWeighted(stWeights, rng)
        local relicMul, relicTag = rollRelicJadeScale(p, overTail, minTier, rng)

        if stone == "jade" then
            local originPool = {
                { "xinchang", lerp(78.0, 3.0, p) },
                { "houjiang", lerp(15.0, 8.0, p) },
                { "nanqi",    lerp(7.0,  12.0, p) },
                { "huika",    0.02 + 24.0 * (p ^ 1.60) },
                { "muna",     0.01 + 25.0 * (p ^ 1.90) },
                { "mowanji",  0.004 + 26.0 * (p ^ 2.25) },
                { "moxisha",  0.002 + 29.0 * (p ^ 2.55) },
            }
            local oid = JadeData.PickJadeOrigin(rng, originPool)
            local zFloor = clamp(lerp(0.08, 0.58, pCurve) + (minTier >= 2 and 0.24 or (minTier >= 1 and 0.14 or 0)), 0.05, 0.92)
            local zCeil = clamp(lerp(0.72, 0.98, p ^ 0.52) + (minTier >= 2 and 0.12 or 0), 0.72, 0.98)
            rough = JadeData.MakeJadeRough(seed, { stone = "jade", originId = oid, phenom = false })
            local zLifted = clamp(max(zFloor, lerp(rough.zhong or 0.25, 0.97, pCurve * 0.44 + rb * 0.08)), 0.05, zCeil)
            rough.zhong = zLifted
            if zLifted >= 0.74 and rng() < clamp(0.004 + 0.18 * (p ^ 1.45), 0.004, 0.24) then
                local origDef = JadeData.OriginDef(oid)
                local phList = origDef and origDef.phenoms
                if phList and #phList > 0 then
                    rough.phenom = phList[floor(rng() * #phList) + 1]
                end
            end
            local mythOdd = clamp((p ^ 3.2) * (0.04 + 0.16 * clamp((relicMul - 3.0) / 24.0, 0, 1)) * clamp(zLifted / 0.85, 0.2, 1.1), 0, 0.28)
            if zLifted >= 0.72 and ((minTier >= 2 and p > 0.55 and rng() < 0.25) or rng() < mythOdd) then
                rough.phenom = "primordial_jade"
                rough.hue = "green"
                rough.green = max(rough.green or 0.75, 0.86)
            end
            local orig = JadeData.OriginDef(oid)
            rough.originId = oid
            rough.originName = (orig and orig.name) or zone.name
        else
            local zMin = clamp(lerp(0.04, 0.50, pCurve) + (minTier >= 2 and 0.26 or (minTier >= 1 and 0.14 or 0)), 0.03, 0.88)
            local zCeil = clamp(lerp(0.68, 0.98, p ^ 0.52) + (minTier >= 2 and 0.14 or 0), 0.68, 0.98)
            local z = min(zCeil, zMin + (zCeil - zMin) * (rng() ^ lerp(2.8, 1.30, p)))
            local tierName = (rng() < (1.0 - p ^ 0.65)) and "entry" or "std"
            rough = JadeData.MakeJadeRough(seed, { stone = stone, zhong = z, stoneTier = tierName })
            if stone == "tianhuang" and z >= 0.70 then
                local thOdd = clamp((p ^ 3.2) * (0.04 + 0.16 * clamp((relicMul - 3.0) / 24.0, 0, 1)), 0, 0.25)
                if (minTier >= 2 and p > 0.55 and rng() < 0.22) or rng() < thOdd then
                    rough.phenom = "imperial_tianhuang"
                end
            end
            rough.originId = M.SINGLE_DISTRICT
            rough.originName = zone.name
        end

        rough.relicMul = relicMul
        rough.relicTag = relicTag
        rough.ask = JadeData.EstimateRoughAsk(rough, 1.0)
        if relicMul > 1.0 then
            rough.ask = max(rough.ask or 100, floor((rough.ask or 100) * relicMul))
        end
        rough.shapeId = pickDepthShape(rng, prof.bigChance, minTier, p)
    else
        local species = pickWeighted(buildGemPool(p, minTier), rng)
        rough = Rough.MakeRough(seed, { force = species })
        rough.rare = nil
        local caratMul, giantTag = rollGiantCaratScale(p, overTail, minTier, rng)
        local galOdd = clamp(prof.galaxyChance + rb * 0.05, 0.004, 0.52)
        local ph = rollGemPhenom(species, rng, p, overTail, galOdd, minTier, caratMul)
        if ph then
            rough.phenom = ph
            if ph == "galaxy" then rough.rare = "galaxy" end
        end
        if species == "diamond" then
            rough.sat = clamp((rough.sat or 0.45) * lerp(1.0, 0.40, pCurve), 0.02, 0.85)
        else
            rough.sat = clamp((rough.sat or 0.7) + lerp(0.0, 0.32, pCurve), 0.25, 1.25)
        end
        rough.clarity = clamp((rough.clarity or 0.28) * lerp(1.0, 0.35, pCurve), 0.02, 0.75)
        rough.size = clamp((rough.size or 0.75) + lerp(0.0, 0.36, pCurve), 0.65, 1.24)
        rough.caratMul = caratMul
        rough.giantTag = giantTag
        rough.originId = M.SINGLE_DISTRICT
        rough.originName = zone.name
        rough.shapeId = pickDepthShape(rng, prof.bigChance, minTier, p)
    end

    rough.depthM = floor(depthM * 10 + 0.5) / 10
    rough.depthTier = zone.stratum
    rough.costPaid = 0
    Pack.InitRoughShape(rough)
    return rough
end

function M.MakeConcessionBatch(_, seed, count)
    count = count or 2
    local out = {}
    for i = 1, count do
        local s = ((seed or 101) * 41 + i * 257 + 13) & 0x7FFFFFFF
        local r = M.MakeFloorRough(s, 140, 0.5, { exactDepth = true, minTier = (i == 1 and 1 or 0) })
        r.originName = (r.originName or "深渊矿洞") .. "·矿队"
        r.costPaid = 0
        out[i] = r
    end
    return out
end

local JADE_GLOW = {
    green    = { 0.18, 0.92, 0.48 },
    lavender = { 0.76, 0.56, 0.96 },
    yellow   = { 0.98, 0.74, 0.24 },
    black    = { 0.32, 0.76, 0.52 },
    none     = { 0.82, 0.96, 0.90 },
    juhuang  = { 0.98, 0.68, 0.16 },
    jinyou   = { 1.00, 0.82, 0.24 },
    guihua   = { 0.96, 0.78, 0.36 },
    dahong   = { 0.96, 0.22, 0.20 },
    xianxue  = { 0.92, 0.26, 0.22 },
    niuxue   = { 0.78, 0.16, 0.18 },
    yangzhi  = { 0.98, 0.94, 0.82 },
    biyu     = { 0.22, 0.82, 0.44 },
    tangyu   = { 0.86, 0.52, 0.24 },
    qingbai  = { 0.70, 0.92, 0.80 },
    shizihong  = { 0.98, 0.28, 0.14 },
    jinhong    = { 0.94, 0.16, 0.16 },
    meiguihong = { 0.88, 0.22, 0.36 },
    diwanglan  = { 0.18, 0.36, 0.96 },
    sajinlan   = { 0.28, 0.48, 0.98 },
}

function M.RoughGlowRgb(rough)
    if not rough then return { 0.92, 0.78, 0.46 } end
    if rough.kind == "jade" then
        return JADE_GLOW[rough.hue] or { 0.26, 0.88, 0.52 }
    end
    local sp = Species.SPECIES[rough.species]
    if sp and sp.tint then
        if rough.species == "diamond" then
            return { 0.88, 0.96, 1.0 }
        end
        return { min(1.0, sp.tint[1] * 1.15), min(1.0, sp.tint[2] * 1.15), min(1.0, sp.tint[3] * 1.15) }
    end
    return { 0.92, 0.78, 0.46 }
end

function M.ClassifyRough(rough)
    Pack.InitRoughShape(rough)
    local cells = Pack.CellCount(rough.shapeId)
    local glow = M.RoughGlowRgb(rough)
    local lbl = Pack.DisplayLabel(rough)
    local tier = 0

    local ph = rough.phenom or rough.rare
    local bigMul = max(tonumber(rough.caratMul) or 1.0, tonumber(rough.relicMul) or 1.0)
    if ph or rough.shapeId == "s2x3" or bigMul >= 4.0 then
        tier = 2
    elseif rough.kind == "jade" then
        local z = tonumber(rough.zhong) or 0.3
        if z >= 0.78 then
            tier = 2
        elseif z >= 0.50 or rough.stone == "tianhuang" or rough.stone == "jixue" or cells >= 4 or bigMul >= 1.8 then
            tier = 1
        end
    else
        local sp = rough.species
        if sp == "diamond" or sp == "demantoid" or (sp == "emerald" and (rough.sat or 0) >= 0.85) then
            tier = 2
        elseif sp == "ruby" or sp == "sapphire" or sp == "emerald" or cells >= 4 or bigMul >= 1.8 then
            tier = 1
        end
    end

    if tier == 2 then
        local phInfo = ph and require("Core/Judge").PhenomInfo(ph) or nil
        local tag = rough.giantTag or rough.relicTag
        local sub = phInfo
            and string.format("%s异象 · %s", phInfo.name, tag or string.format("%d格奇珍", floor(cells)))
            or (tag and string.format("%s · %d格老坑表现", tag, floor(cells)) or string.format("%d格老坑表现", floor(cells)))
        return {
            tier = 2,
            glowRgb = glow,
            seal = "绝",
            title = (tag and (tag .. " · ") or "稀世大货 · ") .. lbl,
            sub = sub,
        }
    elseif tier == 1 then
        local tag = rough.giantTag or rough.relicTag
        return {
            tier = 1,
            glowRgb = glow,
            seal = "珍",
            title = "透光佳料 · " .. lbl,
            sub = tag and string.format("%s · %d格带光毛料", tag, floor(cells)) or string.format("%d格带光毛料", floor(cells)),
        }
    end
    return {
        tier = 0,
        glowRgb = glow,
        seal = "石",
        title = lbl,
        sub = string.format("%d格毛料", floor(cells)),
    }
end

function M.OrderableJadeWeights(depthM)
    local d = max(0, tonumber(depthM) or 0)
    local prof = M.DepthProfile(d)
    local pool = buildJadePool(prof.p or 0)
    local tot = 0
    for _, w in ipairs(pool) do tot = tot + (w[2] or 0) end
    local out = {}
    if tot > 0 then
        for _, w in ipairs(pool) do
            local st, wt = w[1], w[2] or 0
            local share = wt / tot
            local allow = share >= 0.025
            if st == "hetian" and d < 15 and share < 0.055 then allow = false end
            if st == "tianhuang" and d < 220 then allow = false end
            if st == "jixue" and d < 80 and share < 0.030 then allow = false end
            if allow then
                out[#out + 1] = { st, wt }
            end
        end
    end
    if #out == 0 then
        return { { "jade", 34 }, { "nanhong", 30 }, { "lapis", 34 } }
    end
    return out
end

function M.OrderableGemWeights(depthM)
    local d = max(0, tonumber(depthM) or 0)
    local prof = M.DepthProfile(d)
    local pool = buildGemPool(prof.p or 0, 0)
    local tot = 0
    for _, w in ipairs(pool) do tot = tot + (w[2] or 0) end
    local out = {}
    if tot > 0 then
        for _, w in ipairs(pool) do
            local sp, wt = w[1], w[2] or 0
            if (wt / tot) >= 0.022 then
                out[#out + 1] = { sp, wt }
            end
        end
    end
    if #out == 0 then
        return { { "garnet", 28 }, { "amethyst", 26 }, { "moonstone", 18 }, { "aquamarine", 16 }, { "topaz", 12 } }
    end
    return out
end

return M
