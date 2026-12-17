-- 矿洞地层配置、深度加权产料、稀有度分级与大货播报词条
local JadeField = require("Core/JadeField")
local Species = require("Data/Species")
local Rough = require("Gem/Rough")
local JadeData = require("Data/JadeData")
local Pack = require("Core/Pack")

local M = {}

local floor, min, max = math.floor, math.min, math.max

---@type table[]
M.STRATA = {
    {
        id = 1,
        name = "浅岩砾层",
        geodeChance = 0.20,
        goldMin = 120,
        goldMax = 280,
        stabDrain = 0,
        jadeChance = 0.34,
        rareBias = 0,
        bigChance = 0.14,
        galaxyChance = 0.02,
        zhongMin = 0.05,
        lampColor = { 1.0, 0.94, 0.84 },
        rimColor = { 0.44, 0.58, 0.78 },
        bgColor = { 0.010, 0.008, 0.008 },
        wallColors = {
            [0] = { 0.27, 0.23, 0.20 },
            [1] = { 0.55, 0.52, 0.47 },
            [2] = { 0.39, 0.26, 0.17 },
            [3] = { 0.14, 0.125, 0.12 },
            [4] = { 0.58, 0.52, 0.36 },
        },
    },
    {
        id = 2,
        name = "石英晶脉",
        geodeChance = 0.45,
        goldMin = 550,
        goldMax = 950,
        stabDrain = 0,
        jadeChance = 0.44,
        rareBias = 1,
        bigChance = 0.28,
        galaxyChance = 0.07,
        zhongMin = 0.24,
        lampColor = { 0.96, 0.97, 1.0 },
        rimColor = { 0.46, 0.56, 0.78 },
        bgColor = { 0.010, 0.012, 0.018 },
        wallColors = {
            [0] = { 0.26, 0.27, 0.31 },
            [1] = { 0.66, 0.68, 0.74 },
            [2] = { 0.35, 0.32, 0.42 },
            [3] = { 0.14, 0.15, 0.19 },
            [4] = { 0.52, 0.66, 0.74 },
        },
    },
    {
        id = 3,
        name = "赤铁老坑",
        geodeChance = 0.65,
        goldMin = 900,
        goldMax = 1500,
        stabDrain = 3.0,
        jadeChance = 0.50,
        rareBias = 2,
        bigChance = 0.40,
        galaxyChance = 0.10,
        zhongMin = 0.36,
        lampColor = { 1.0, 0.86, 0.70 },
        rimColor = { 0.72, 0.44, 0.30 },
        bgColor = { 0.018, 0.009, 0.007 },
        wallColors = {
            [0] = { 0.31, 0.20, 0.16 },
            [1] = { 0.56, 0.44, 0.34 },
            [2] = { 0.48, 0.20, 0.12 },
            [3] = { 0.16, 0.11, 0.10 },
            [4] = { 0.68, 0.42, 0.26 },
        },
    },
    {
        id = 4,
        name = "暗河玄岩",
        geodeChance = 0.78,
        goldMin = 1400,
        goldMax = 2200,
        stabDrain = 3.6,
        jadeChance = 0.54,
        rareBias = 3,
        bigChance = 0.52,
        galaxyChance = 0.14,
        zhongMin = 0.48,
        lampColor = { 0.88, 0.98, 0.92 },
        rimColor = { 0.35, 0.72, 0.64 },
        bgColor = { 0.007, 0.015, 0.014 },
        wallColors = {
            [0] = { 0.16, 0.24, 0.23 },
            [1] = { 0.38, 0.56, 0.50 },
            [2] = { 0.24, 0.34, 0.30 },
            [3] = { 0.09, 0.13, 0.13 },
            [4] = { 0.34, 0.72, 0.58 },
        },
    },
    {
        id = 5,
        name = "地心宝窟",
        geodeChance = 0.88,
        goldMin = 2000,
        goldMax = 3200,
        stabDrain = 4.2,
        jadeChance = 0.52,
        rareBias = 4,
        bigChance = 0.64,
        galaxyChance = 0.18,
        zhongMin = 0.60,
        lampColor = { 1.0, 0.90, 0.66 },
        rimColor = { 0.65, 0.52, 0.26 },
        bgColor = { 0.012, 0.008, 0.005 },
        wallColors = {
            [0] = { 0.17, 0.15, 0.16 },
            [1] = { 0.58, 0.48, 0.28 },
            [2] = { 0.34, 0.22, 0.16 },
            [3] = { 0.08, 0.07, 0.08 },
            [4] = { 0.78, 0.64, 0.28 },
        },
    },
}

---@type string[]
M.DISTRICT_ORDER = { "local_pit", "hpakant", "mogok", "muzo", "kimberlite" }

---@type string[]
M.PERMIT_ORDER = { "local_pit", "muzo", "mogok", "hpakant", "kimberlite" }

---@type table<string, table>
M.DISTRICTS = {
    local_pit = {
        id = "local_pit",
        name = "本地老坑",
        short = "老坑",
        pin = { 0.28, 0.72 },
        unlockFame = 0,
        unlockCost = 0,
        leaseCost = 12000,
        leaseBatch = 2,
        permitCost = 600,
        oddsTag = "玉34% · 宝66% · 异象2%",
        bigTag = "大料14%",
        riskTag = "平稳",
        fragileMul = 1.0,
        specialty = "新场·青金·普通彩宝",
        icon = "Textures/Compare/hetian.png",
    },
    hpakant = {
        id = "hpakant",
        name = "帕敢场口",
        short = "帕敢",
        pin = { 0.28, 0.50 },
        unlockFame = 20,
        unlockCost = 25000,
        leaseCost = 45000,
        leaseBatch = 2,
        permitCost = 20000,
        oddsTag = "名场翡翠78% · 异象18%",
        bigTag = "大料44%",
        riskTag = "平稳",
        fragileMul = 1.0,
        specialty = "莫西沙·木那·帝王绿",
        icon = "Textures/Compare/jade.png",
    },
    mogok = {
        id = "mogok",
        name = "抹谷红宝",
        short = "抹谷",
        pin = { 0.71, 0.54 },
        unlockFame = 60,
        unlockCost = 68000,
        leaseCost = 95000,
        leaseBatch = 2,
        permitCost = 14000,
        oddsTag = "彩宝86% · 红蓝宝58% · 异象18%",
        bigTag = "大料42%",
        riskTag = "平稳",
        fragileMul = 1.05,
        specialty = "鸽血红·矢车菊·星光",
        icon = "Textures/Compare/ruby.png",
    },
    muzo = {
        id = "muzo",
        name = "木佐矿崖",
        short = "木佐",
        pin = { 0.29, 0.28 },
        unlockFame = 120,
        unlockCost = 140000,
        leaseCost = 180000,
        leaseBatch = 2,
        permitCost = 9000,
        oddsTag = "彩宝82% · 祖母绿38% · 异象20%",
        bigTag = "大料48%",
        riskTag = "易塌",
        fragileMul = 1.35,
        specialty = "达碧兹·祖母绿·猫眼",
        icon = "Textures/Compare/emerald.png",
    },
    kimberlite = {
        id = "kimberlite",
        name = "金伯利筒",
        short = "金伯利",
        pin = { 0.71, 0.21 },
        unlockFame = 200,
        unlockCost = 280000,
        leaseCost = 360000,
        leaseBatch = 2,
        permitCost = 32000,
        oddsTag = "彩宝92% · 钻石40% · 异象24%",
        bigTag = "大料54%",
        riskTag = "深岩",
        fragileMul = 1.15,
        specialty = "艳彩粉蓝钻·巨晶",
        icon = "Textures/Compare/diamond.png",
    },
}

-- 帕敢经典名场口（皮壳与内部表现真实规律）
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

local DISTRICT_THEME = {
    local_pit = {
        title = "深岩老坑",
        jadeChance = 0.34,
        geodeChance = 0.28,
        goldMin = 120,
        goldMax = 300,
        bigChance = 0.14,
        galaxyChance = 0.02,
        zhongMin = 0.05,
        stabDrain = 0,
        lampColor = { 1.0, 0.95, 0.88 },
        rimColor = { 0.66, 0.78, 0.96 },
        bgColor = { 0.032, 0.036, 0.044 },
        wallColors = {
            [0] = { 0.39, 0.43, 0.49 }, [1] = { 0.76, 0.74, 0.69 },
            [2] = { 0.30, 0.34, 0.40 }, [3] = { 0.19, 0.22, 0.26 }, [4] = { 0.34, 0.62, 0.48 },
        },
    },
    hpakant = {
        title = "帕敢场口 · 翡翠矿脉",
        jadeChance = 0.78,
        geodeChance = 0.66,
        bigChance = 0.44,
        lampColor = { 0.88, 0.99, 0.92 },
        rimColor = { 0.26, 0.78, 0.54 },
        bgColor = { 0.018, 0.034, 0.026 },
        wallColors = {
            [0] = { 0.14, 0.22, 0.18 }, [1] = { 0.34, 0.54, 0.44 },
            [2] = { 0.20, 0.32, 0.26 }, [3] = { 0.08, 0.13, 0.11 }, [4] = { 0.28, 0.78, 0.52 },
        },
    },
    mogok = {
        title = "抹谷红宝 · 红宝矿壁",
        jadeChance = 0.14,
        geodeChance = 0.68,
        bigChance = 0.42,
        lampColor = { 1.0, 0.88, 0.78 },
        rimColor = { 0.84, 0.32, 0.34 },
        bgColor = { 0.036, 0.018, 0.020 },
        wallColors = {
            [0] = { 0.32, 0.19, 0.19 }, [1] = { 0.64, 0.50, 0.46 },
            [2] = { 0.48, 0.18, 0.20 }, [3] = { 0.16, 0.09, 0.10 }, [4] = { 0.82, 0.32, 0.36 },
        },
    },
    muzo = {
        title = "木佐矿崖 · 幽绿岩壁",
        jadeChance = 0.18,
        geodeChance = 0.72,
        bigChance = 0.48,
        lampColor = { 0.84, 0.98, 0.86 },
        rimColor = { 0.22, 0.74, 0.42 },
        bgColor = { 0.016, 0.034, 0.020 },
        wallColors = {
            [0] = { 0.15, 0.21, 0.17 }, [1] = { 0.36, 0.48, 0.38 },
            [2] = { 0.19, 0.34, 0.22 }, [3] = { 0.08, 0.12, 0.09 }, [4] = { 0.26, 0.80, 0.48 },
        },
    },
    kimberlite = {
        title = "金伯利筒 · 角砾矿壁",
        jadeChance = 0.08,
        geodeChance = 0.80,
        bigChance = 0.54,
        lampColor = { 0.90, 0.95, 1.0 },
        rimColor = { 0.44, 0.62, 0.94 },
        bgColor = { 0.018, 0.024, 0.040 },
        wallColors = {
            [0] = { 0.16, 0.20, 0.28 }, [1] = { 0.38, 0.46, 0.58 },
            [2] = { 0.22, 0.28, 0.42 }, [3] = { 0.08, 0.10, 0.16 }, [4] = { 0.58, 0.76, 0.98 },
        },
    },
}

M.DEPTH_STRATA = {
    [1] = {
        name = "浅层·风化灰岩",
        [0] = { 0.39, 0.43, 0.49 },
        [1] = { 0.76, 0.74, 0.69 },
        [2] = { 0.30, 0.34, 0.40 },
        [3] = { 0.19, 0.22, 0.26 },
        [4] = { 0.34, 0.62, 0.48 },
        [5] = { 0.50, 0.54, 0.60 },
        [6] = { 0.16, 0.19, 0.23 },
    },
    [2] = {
        name = "中层·青灰板岩",
        [0] = { 0.34, 0.39, 0.47 },
        [1] = { 0.74, 0.75, 0.74 },
        [2] = { 0.26, 0.31, 0.38 },
        [3] = { 0.17, 0.20, 0.25 },
        [4] = { 0.32, 0.60, 0.49 },
        [5] = { 0.46, 0.51, 0.58 },
        [6] = { 0.15, 0.18, 0.23 },
    },
    [3] = {
        name = "深层·赤铁老脉",
        [0] = { 0.42, 0.36, 0.34 },
        [1] = { 0.76, 0.71, 0.64 },
        [2] = { 0.34, 0.26, 0.24 },
        [3] = { 0.20, 0.16, 0.16 },
        [4] = { 0.36, 0.58, 0.45 },
        [5] = { 0.50, 0.44, 0.41 },
        [6] = { 0.16, 0.14, 0.14 },
    },
    [4] = {
        name = "暗河·玄武幽岩",
        [0] = { 0.28, 0.38, 0.41 },
        [1] = { 0.68, 0.76, 0.75 },
        [2] = { 0.21, 0.30, 0.33 },
        [3] = { 0.14, 0.20, 0.22 },
        [4] = { 0.30, 0.66, 0.56 },
        [5] = { 0.40, 0.50, 0.53 },
        [6] = { 0.12, 0.17, 0.19 },
    },
    [5] = {
        name = "地心·古矿宝窟",
        [0] = { 0.32, 0.30, 0.39 },
        [1] = { 0.80, 0.75, 0.60 },
        [2] = { 0.24, 0.22, 0.31 },
        [3] = { 0.16, 0.14, 0.21 },
        [4] = { 0.38, 0.64, 0.52 },
        [5] = { 0.46, 0.42, 0.52 },
        [6] = { 0.13, 0.12, 0.17 },
    },
}

local DISTRICT_STRATA_TINT = {
    hpakant    = { 0.82, 1.08, 0.90 },
    mogok      = { 1.12, 0.84, 0.82 },
    muzo       = { 0.78, 1.06, 0.80 },
    kimberlite = { 0.80, 0.90, 1.18 },
}
local DISTRICT_STRATA_CACHE = {}

function M.DistrictStratumColors(districtId, zIdx)
    local idx = max(1, min(#M.DEPTH_STRATA, floor(tonumber(zIdx) or 1)))
    local dId = (type(districtId) == "string" and DISTRICT_STRATA_TINT[districtId]) and districtId or "local_pit"
    if dId == "local_pit" then
        return M.DEPTH_STRATA[idx]
    end
    local byDist = DISTRICT_STRATA_CACHE[dId]
    if not byDist then
        byDist = {}
        DISTRICT_STRATA_CACHE[dId] = byDist
    end
    if byDist[idx] then
        return byDist[idx]
    end
    local base = M.DEPTH_STRATA[idx]
    local tint = DISTRICT_STRATA_TINT[dId]
    local out = { name = base.name }
    for mid = 0, 6 do
        local c = base[mid] or base[0]
        out[mid] = {
            max(0.12, min(0.88, c[1] * tint[1])),
            max(0.12, min(0.88, c[2] * tint[2])),
            max(0.12, min(0.88, c[3] * tint[3])),
        }
    end
    byDist[idx] = out
    return out
end

M.SHAFT_SLAB_M = 10.0

M.SHAFT_ZONES = {
    { minM = 0,   short = "浅层", name = "浅层·风化灰岩", stratum = 1, rareBonus = 0.00 },
    { minM = 10,  short = "中层", name = "中层·青灰板岩", stratum = 2, rareBonus = 0.06 },
    { minM = 25,  short = "深层", name = "深层·赤铁老脉", stratum = 3, rareBonus = 0.12 },
    { minM = 50,  short = "暗河", name = "暗河·玄武幽岩", stratum = 4, rareBonus = 0.18 },
    { minM = 100, short = "地心", name = "地心·古矿宝窟", stratum = 5, rareBonus = 0.25 },
}

function M.ShaftZone(totalM)
    local m = tonumber(totalM) or 0
    local out = M.SHAFT_ZONES[1]
    for i = 2, #M.SHAFT_ZONES do
        if m >= M.SHAFT_ZONES[i].minM then
            out = M.SHAFT_ZONES[i]
        end
    end
    return out
end

M.SHAFT_MILESTONES = {
    { m = 5,   title = "5米 · 破土初探",   gold = 200 },
    { m = 10,  title = "10米 · 三层楼深",  gold = 500 },
    { m = 20,  title = "20米 · 越过古井",  gold = 1000 },
    { m = 35,  title = "35米 · 地铁隧道",  gold = 1800 },
    { m = 50,  title = "50米 · 百尺老坑",  gold = 3000 },
    { m = 80,  title = "80米 · 暗河裂谷",  gold = 5000 },
    { m = 120, title = "120米 · 深岩秘窟", gold = 8000 },
}

-- 矿洞额外天然奇珍产出（人工首饰配件已移入坊市；矿洞仅产出天然奇物）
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

function M.GetDistrict(districtId)
    return M.DISTRICTS[districtId or "local_pit"] or M.DISTRICTS.local_pit
end

function M.CanUseRescuePermit(st, districtId)
    if districtId ~= "local_pit" then return false end
    local minCost = (M.DISTRICTS.local_pit and M.DISTRICTS.local_pit.permitCost) or 600
    if (st and tonumber(st.money) or 0) >= minCost then return false end
    if not st then return true end
    local oreG = (st.ores and ((tonumber(st.ores.gold) or 0) + (tonumber(st.ores.silver) or 0))) or 0
    local ingCnt = (st.ingots and ((tonumber(st.ingots.gold) or 0) + (tonumber(st.ingots.silver) or 0) + (tonumber(st.ingots.rose) or 0) + (tonumber(st.ingots.platinum) or 0))) or 0
    return #(st.pieces or {}) == 0
        and #(st.warehouse or {}) == 0
        and #(st.haul or {}) == 0
        and #(st.jadeSlabs or {}) == 0
        and #(st.looseGems or {}) == 0
        and #(st.rawOres or {}) == 0
        and oreG == 0
        and ingCnt == 0
end

function M.PermitFee(st, districtId)
    local dId = districtId or "local_pit"
    if M.CanUseRescuePermit(st, dId) then
        return 0, true
    end
    local d = M.GetDistrict(dId)
    return (d and d.permitCost) or 600, false
end

function M.GetStratum(floorNum, districtId)
    local fn = max(1, floor(tonumber(floorNum) or 1))
    local base = M.STRATA[fn] or M.STRATA[2] or {}
    ---@type table<string, any>
    local out = {}
    for k, v in pairs(base) do out[k] = v end

    local dId = districtId or "local_pit"
    local th = DISTRICT_THEME[dId] or DISTRICT_THEME.local_pit
    local dist = M.GetDistrict(dId)
    out.name = th.title
    out.jadeChance = th.jadeChance
    out.geodeChance = th.geodeChance or 0.60
    out.bigChance = th.bigChance or 0.36
    out.lampColor = th.lampColor
    out.rimColor = th.rimColor
    out.bgColor = th.bgColor
    out.wallColors = th.wallColors
    if dId == "local_pit" then
        out.goldMin = th.goldMin
        out.goldMax = th.goldMax
        out.galaxyChance = th.galaxyChance
        out.zhongMin = th.zhongMin
        out.stabDrain = th.stabDrain
    elseif dId == "muzo" then
        out.stabDrain = max(2.8, (out.stabDrain or 2.0) * (dist.fragileMul or 1.35))
        out.goldMin = floor(M.STRATA[4].goldMin * 1.10)
        out.goldMax = floor(M.STRATA[4].goldMax * 1.15)
        out.galaxyChance = 0.20
        out.zhongMin = 0.44
    elseif dId == "kimberlite" then
        out.goldMin = floor(M.STRATA[4].goldMin * 1.35)
        out.goldMax = floor(M.STRATA[4].goldMax * 1.45)
        out.galaxyChance = 0.24
        out.zhongMin = 0.56
    elseif dId == "mogok" or dId == "hpakant" then
        out.goldMin = floor(M.STRATA[3].goldMin * 1.15)
        out.goldMax = floor(M.STRATA[3].goldMax * 1.20)
        out.galaxyChance = 0.18
        out.zhongMin = 0.42
    end
    out.districtId = dId
    return out
end

local GEM_WEIGHTS_BY_FLOOR = {
    [1] = {
        { "garnet", 28 }, { "amethyst", 26 }, { "moonstone", 16 }, { "aquamarine", 14 },
        { "topaz", 10 }, { "tourmaline", 3.5 }, { "emerald", 1.0 }, { "sapphire", 0.8 },
        { "ruby", 0.5 }, { "tanzanite", 0.2 },
    },
    [2] = {
        { "garnet", 16 }, { "amethyst", 16 }, { "moonstone", 13 }, { "aquamarine", 13 },
        { "topaz", 12 }, { "tourmaline", 9 }, { "emerald", 6 }, { "sapphire", 5 },
        { "ruby", 4.5 }, { "tanzanite", 2.5 }, { "spinel", 1.5 }, { "demantoid", 0.6 },
        { "opal", 0.5 }, { "padparadscha", 0.2 }, { "diamond", 0.2 },
    },
    [3] = {
        { "garnet", 10 }, { "amethyst", 10 }, { "moonstone", 10 }, { "aquamarine", 10 },
        { "topaz", 10 }, { "tourmaline", 10 }, { "emerald", 9 }, { "ruby", 8 },
        { "sapphire", 8 }, { "tanzanite", 5 }, { "spinel", 4 }, { "demantoid", 2.2 },
        { "opal", 1.8 }, { "padparadscha", 1.0 }, { "diamond", 1.0 },
    },
}
GEM_WEIGHTS_BY_FLOOR[4] = GEM_WEIGHTS_BY_FLOOR[3]
GEM_WEIGHTS_BY_FLOOR[5] = GEM_WEIGHTS_BY_FLOOR[3]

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

local function pickDepthShape(r, bigChance, minTier)
    local p = r()
    if minTier and minTier >= 2 then
        if p < 0.42 then return "s2x3"
        elseif p < 0.72 then return "s2x2"
        elseif p < 0.88 then return "sL3"
        else return "s1x3" end
    end
    if p < bigChance then
        local q = r()
        if q < 0.44 then return "s2x2"
        elseif q < 0.68 then return "sL3"
        elseif q < 0.84 then return "s1x3"
        else return "s2x3" end
    end
    return r() < 0.56 and "s1x1" or "s1x2"
end

local function rollGemPhenom(species, rng, galOdd, minTier)
    local rVal = rng()
    local thresh = minTier >= 2 and max(0.38, galOdd * 1.6) or galOdd
    if rVal >= thresh then return nil end
    if species == "ruby" then
        local p = rng()
        if p < 0.44 then return "pigeon_blood"
        elseif p < 0.78 then return "star"
        else return "galaxy" end
    elseif species == "sapphire" then
        local p = rng()
        if p < 0.45 then return "cornflower"
        elseif p < 0.78 then return "star"
        else return "galaxy" end
    elseif species == "emerald" then
        return rng() < 0.55 and "trapiche" or "catseye"
    elseif species == "aquamarine" then
        return rng() < 0.62 and "paraiba" or "catseye"
    elseif species == "diamond" then
        local p = rng()
        if p < 0.50 then return "fancy_pink"
        elseif p < 0.85 then return "fancy_blue"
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

local DEPTH_SHORT = { [1] = "浅层砂岩", [2] = "中层石英脉", [3] = "深层玄岩脉" }

function M.MakeFloorRough(seed, floorNum, rareBonus, opts)
    opts = opts or {}
    local dId = opts.districtId or "local_pit"
    local dist = M.GetDistrict(dId)
    local st = M.GetStratum(floorNum, dId)
    local dTier = max(1, min(3, floor(tonumber(floorNum) or 1)))
    local minTier = opts.minTier or 0
    local rng = JadeField.Rng((seed * 131 + floorNum * 977 + 19) & 0xFFFFFFFF)
    for _ = 1, 3 do rng() end

    local rb = max(0, min(1.0, tonumber(rareBonus) or 0))
    local jadeOdd = min(0.84, st.jadeChance + rb * 0.03)
    local isJade = opts.forceKind == "jade" or (opts.forceKind ~= "gem" and rng() < jadeOdd)

    local rough
    if isJade then
        if dId == "hpakant" then
            local oid = JadeData.PickJadeOrigin(rng, { { "huika", 25 }, { "muna", 25 }, { "mowanji", 25 }, { "moxisha", 25 } })
            rough = JadeData.MakeJadeRough(seed, { stone = "jade", originId = oid })
            local zFloor = (minTier >= 2 and 0.76) or (minTier >= 1 and 0.60 or 0.0)
            local lifted = min(0.97, max(zFloor, (rough.zhong or 0.4) + rb * 0.02))
            if lifted ~= rough.zhong then
                rough.zhong = lifted
                rough.ask = JadeData.EstimateRoughAsk(rough, 1.0)
            end
            local orig = JadeData.OriginDef(oid)
            rough.originId = oid
            rough.originName = (orig and orig.name) or "帕敢场口"
        else
            local depthTier = dTier
            local stWeights = (depthTier >= 3)
                and { { "jade", 38 }, { "nanhong", 20 }, { "lapis", 16 }, { "hetian", 14 }, { "jixue", 10.5 }, { "tianhuang", 1.5 } }
                or ((depthTier == 2)
                    and { { "jade", 36 }, { "nanhong", 24 }, { "lapis", 24 }, { "hetian", 10 }, { "jixue", 5.5 }, { "tianhuang", 0.5 } }
                    or { { "lapis", 36 }, { "nanhong", 30 }, { "jade", 29 }, { "hetian", 4 }, { "jixue", 1 } })
            local stone = pickWeighted(stWeights, rng)
            if stone == "jade" then
                local originPool = (depthTier >= 3)
                    and { { "xinchang", 15 }, { "houjiang", 25 }, { "nanqi", 28 }, { "huika", 20 }, { "muna", 12 } }
                    or ((depthTier == 2)
                        and { { "xinchang", 52 }, { "houjiang", 28 }, { "nanqi", 15 }, { "huika", 5 } }
                        or { { "xinchang", 84 }, { "houjiang", 12 }, { "nanqi", 4 } })
                local zFloor = (depthTier >= 3)
                    and ((minTier >= 2 and 0.66) or (minTier >= 1 and 0.52 or 0.0))
                    or ((depthTier == 2)
                        and ((minTier >= 2 and 0.58) or (minTier >= 1 and 0.44 or 0.0))
                        or ((minTier >= 2 and 0.48) or (minTier >= 1 and 0.30 or 0.0)))
                local oid = JadeData.PickJadeOrigin(rng, originPool)
                rough = JadeData.MakeJadeRough(seed, { stone = "jade", originId = oid })
                local lifted = min(0.97, max(zFloor, (rough.zhong or 0.25) + rb * 0.015))
                if lifted ~= rough.zhong then
                    rough.zhong = lifted
                    rough.ask = JadeData.EstimateRoughAsk(rough, 1.0)
                end
                local orig = JadeData.OriginDef(oid)
                rough.originId = oid
                rough.originName = (orig and orig.name) or (DEPTH_SHORT[dTier] or dist.name)
            else
                local zBase = (depthTier == 1 and 0.03) or (depthTier == 2 and 0.12) or 0.24
                local zMin = zBase + rb * 0.03
                if minTier >= 2 then
                    zMin = max(zMin, depthTier == 1 and 0.60 or 0.80)
                elseif minTier >= 1 then
                    zMin = max(zMin, depthTier == 1 and 0.42 or 0.62)
                end
                local z = min(0.97, zMin + (1.0 - zMin) * (rng() ^ 2.35))
                rough = JadeData.MakeJadeRough(seed, { stone = stone, zhong = z, stoneTier = (depthTier == 1) and "entry" or "std" })
                rough.originId = dId
                rough.originName = (dId == "local_pit") and (DEPTH_SHORT[dTier] or dist.name) or dist.name
            end
        end
        rough.shapeId = pickDepthShape(rng, st.bigChance, minTier)
    else
        local species
        if dId == "mogok" then
            local pool = { { "ruby", 32 }, { "sapphire", 26 }, { "spinel", 16 }, { "padparadscha", 10 }, { "demantoid", 8 }, { "aquamarine", 8 } }
            species = pickWeighted(pool, rng)
        elseif dId == "muzo" then
            local pool = { { "emerald", 38 }, { "tourmaline", 18 }, { "aquamarine", 14 }, { "tanzanite", 14 }, { "demantoid", 10 }, { "amethyst", 6 } }
            species = pickWeighted(pool, rng)
        elseif dId == "kimberlite" then
            local pool = { { "diamond", 40 }, { "opal", 16 }, { "demantoid", 16 }, { "padparadscha", 10 }, { "ruby", 9 }, { "sapphire", 9 } }
            species = pickWeighted(pool, rng)
        else
            local wIdx = min(5, max(1, floor(floorNum or 1)))
            local wList = GEM_WEIGHTS_BY_FLOOR[wIdx]
            if minTier >= 2 then
                local t2Pool = { { "diamond", 24 }, { "padparadscha", 18 }, { "opal", 16 }, { "demantoid", 16 }, { "spinel", 14 }, { "tanzanite", 12 } }
                species = pickWeighted(t2Pool, rng)
            elseif minTier >= 1 then
                local t1Pool = { { "ruby", 20 }, { "sapphire", 20 }, { "emerald", 18 }, { "tourmaline", 14 }, { "spinel", 10 }, { "tanzanite", 10 }, { "topaz", 8 } }
                species = pickWeighted(t1Pool, rng)
            else
                species = pickWeighted(wList, rng)
            end
        end
        rough = Rough.MakeRough(seed, { force = species })
        local galOdd = min(0.36, st.galaxyChance + rb * 0.025)
        local ph = rollGemPhenom(species, rng, galOdd, minTier)
        if ph then
            rough.phenom = ph
            if ph == "galaxy" then rough.rare = "galaxy" end
        end
        if floorNum >= 2 or dId ~= "local_pit" then
            local lift = (dId ~= "local_pit") and 0.08 or 0.0
            rough.sat = min(1.30, (rough.sat or 0.7) + 0.07 * min(3, max(0, floorNum - 1)) + lift)
            rough.size = min(1.0, (rough.size or 0.75) + 0.05 * min(3, max(0, floorNum - 1)) + lift)
        end
        rough.originId = dId
        rough.originName = (dId == "local_pit") and (DEPTH_SHORT[dTier] or dist.name) or dist.name
        rough.shapeId = pickDepthShape(rng, st.bigChance, minTier)
    end

    rough.depthTier = dTier
    rough.costPaid = 0
    Pack.InitRoughShape(rough)
    return rough
end

function M.MakeConcessionBatch(districtId, seed, count)
    count = count or 2
    local out = {}
    for i = 1, count do
        local s = ((seed or 101) * 41 + i * 257 + 13) & 0x7FFFFFFF
        local r = M.MakeFloorRough(s, 3, 1, { districtId = districtId, minTier = (i == 1 and 1 or 0) })
        r.originName = (r.originName or M.GetDistrict(districtId).name) .. "·矿队"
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
    tangyu     = { 0.86, 0.52, 0.24 },
    qingbai    = { 0.70, 0.92, 0.80 },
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
    if ph or rough.shapeId == "s2x3" then
        tier = 2
    elseif rough.kind == "jade" then
        local z = tonumber(rough.zhong) or 0.3
        if z >= 0.78 then
            tier = 2
        elseif z >= 0.50 or rough.stone == "tianhuang" or rough.stone == "jixue" or cells >= 4 then
            tier = 1
        end
    else
        local sp = rough.species
        if sp == "diamond" or sp == "demantoid" or (sp == "emerald" and (rough.sat or 0) >= 0.85) then
            tier = 2
        elseif sp == "ruby" or sp == "sapphire" or sp == "emerald" or cells >= 4 then
            tier = 1
        end
    end

    if tier == 2 then
        local ph = rough.phenom or rough.rare
        local phInfo = ph and require("Core/Judge").PhenomInfo(ph) or nil
        local sub = phInfo
            and string.format("%s异象 · %d格奇珍", phInfo.name, floor(cells))
            or string.format("%d格老坑表现", floor(cells))
        return {
            tier = 2,
            glowRgb = glow,
            seal = "绝",
            title = "老坑大货 · " .. lbl,
            sub = sub,
        }
    elseif tier == 1 then
        return {
            tier = 1,
            glowRgb = glow,
            seal = "珍",
            title = "透光佳料 · " .. lbl,
            sub = string.format("%d格带光毛料", floor(cells)),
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

return M
