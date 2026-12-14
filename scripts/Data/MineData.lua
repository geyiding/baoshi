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
        goldMin = 60,
        goldMax = 110,
        stabDrain = 0,
        jadeChance = 0.34,
        rareBias = 0,
        bigChance = 0.16,
        galaxyChance = 0.04,
        zhongMin = 0.12,
        lampColor = { 1.0, 0.94, 0.84 },
        rimColor = { 0.38, 0.48, 0.64 },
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
        goldMin = 100,
        goldMax = 175,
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
        goldMin = 150,
        goldMax = 250,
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
        goldMin = 210,
        goldMax = 340,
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
        goldMin = 290,
        goldMax = 460,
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

---@type table<string, table>
M.DISTRICTS = {
    local_pit = {
        id = "local_pit",
        name = "本地老坑",
        pin = { 0.28, 0.72 },
        unlockFame = 0,
        unlockCost = 0,
        leaseCost = 2200,
        leaseBatch = 2,
        fragileMul = 1.0,
        specialty = "和田·田黄·入门料",
        icon = "Textures/Compare/jade.png",
    },
    hpakant = {
        id = "hpakant",
        name = "帕敢场口",
        pin = { 0.28, 0.50 },
        unlockFame = 20,
        unlockCost = 3200,
        leaseCost = 5500,
        leaseBatch = 2,
        fragileMul = 1.0,
        specialty = "莫西沙·木那·帝王绿",
        icon = "Textures/Compare/jade.png",
    },
    mogok = {
        id = "mogok",
        name = "抹谷红宝",
        pin = { 0.71, 0.54 },
        unlockFame = 60,
        unlockCost = 7500,
        leaseCost = 9800,
        leaseBatch = 2,
        fragileMul = 1.05,
        specialty = "鸽血红·矢车菊·星光",
        icon = "Textures/Compare/ruby.png",
    },
    muzo = {
        id = "muzo",
        name = "木佐矿崖",
        pin = { 0.29, 0.28 },
        unlockFame = 120,
        unlockCost = 14000,
        leaseCost = 16000,
        leaseBatch = 2,
        fragileMul = 1.35,
        specialty = "达碧兹·祖母绿·猫眼",
        icon = "Textures/Compare/emerald.png",
    },
    kimberlite = {
        id = "kimberlite",
        name = "金伯利筒",
        pin = { 0.71, 0.21 },
        unlockFame = 200,
        unlockCost = 24000,
        leaseCost = 26000,
        leaseBatch = 2,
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
    hpakant = {
        prefix = "翡翠脉",
        jadeChance = 0.76,
        lampColor = { 0.88, 0.99, 0.92 },
        rimColor = { 0.26, 0.78, 0.54 },
        bgColor = { 0.006, 0.014, 0.011 },
        wallColors = {
            [0] = { 0.14, 0.22, 0.18 }, [1] = { 0.34, 0.54, 0.44 },
            [2] = { 0.20, 0.32, 0.26 }, [3] = { 0.08, 0.13, 0.11 }, [4] = { 0.28, 0.78, 0.52 },
        },
    },
    mogok = {
        prefix = "红宝岩",
        jadeChance = 0.14,
        lampColor = { 1.0, 0.88, 0.78 },
        rimColor = { 0.84, 0.32, 0.34 },
        bgColor = { 0.018, 0.007, 0.008 },
        wallColors = {
            [0] = { 0.32, 0.19, 0.19 }, [1] = { 0.64, 0.50, 0.46 },
            [2] = { 0.48, 0.18, 0.20 }, [3] = { 0.16, 0.09, 0.10 }, [4] = { 0.82, 0.32, 0.36 },
        },
    },
    muzo = {
        prefix = "幽绿岩",
        jadeChance = 0.18,
        lampColor = { 0.84, 0.98, 0.86 },
        rimColor = { 0.22, 0.74, 0.42 },
        bgColor = { 0.006, 0.015, 0.009 },
        wallColors = {
            [0] = { 0.15, 0.21, 0.17 }, [1] = { 0.36, 0.48, 0.38 },
            [2] = { 0.19, 0.34, 0.22 }, [3] = { 0.08, 0.12, 0.09 }, [4] = { 0.26, 0.80, 0.48 },
        },
    },
    kimberlite = {
        prefix = "角砾筒",
        jadeChance = 0.08,
        lampColor = { 0.90, 0.95, 1.0 },
        rimColor = { 0.44, 0.62, 0.94 },
        bgColor = { 0.007, 0.010, 0.018 },
        wallColors = {
            [0] = { 0.16, 0.20, 0.28 }, [1] = { 0.38, 0.46, 0.58 },
            [2] = { 0.22, 0.28, 0.42 }, [3] = { 0.08, 0.10, 0.16 }, [4] = { 0.58, 0.76, 0.98 },
        },
    },
}

function M.GetDistrict(districtId)
    return M.DISTRICTS[districtId or "local_pit"] or M.DISTRICTS.local_pit
end

function M.GetStratum(floorNum, districtId)
    local fn = max(1, floor(tonumber(floorNum) or 1))
    local base = fn <= #M.STRATA and M.STRATA[fn] or M.STRATA[#M.STRATA]
    local extra = max(0, fn - #M.STRATA)
    local out = {}
    for k, v in pairs(base) do out[k] = v end
    if extra > 0 then
        out.name = string.format("地心深%d层", fn)
        out.goldMin = base.goldMin + extra * 70
        out.goldMax = base.goldMax + extra * 110
        out.stabDrain = min(5.4, base.stabDrain + extra * 0.35)
        out.galaxyChance = min(0.28, base.galaxyChance + extra * 0.02)
        out.bigChance = min(0.76, base.bigChance + extra * 0.03)
        out.zhongMin = min(0.72, base.zhongMin + extra * 0.03)
    end

    local dId = districtId or "local_pit"
    local th = DISTRICT_THEME[dId]
    local dist = M.GetDistrict(dId)
    if th then
        out.jadeChance = th.jadeChance
        out.lampColor = th.lampColor
        out.rimColor = th.rimColor
        out.bgColor = th.bgColor
        out.wallColors = th.wallColors
        if fn <= 5 then
            out.name = string.format("%s%d层", th.prefix, fn)
        end
        if dId == "muzo" then
            out.stabDrain = max(fn >= 2 and 2.8 or 0, (out.stabDrain or 0) * (dist.fragileMul or 1.35))
        elseif dId == "kimberlite" then
            out.goldMin = floor(out.goldMin * 1.45)
            out.goldMax = floor(out.goldMax * 1.55)
            out.galaxyChance = min(0.36, (out.galaxyChance or 0.1) + 0.08)
            out.bigChance = min(0.84, (out.bigChance or 0.3) + 0.14)
        elseif dId == "mogok" or dId == "hpakant" then
            out.goldMin = floor(out.goldMin * 1.2)
            out.goldMax = floor(out.goldMax * 1.25)
            out.galaxyChance = min(0.32, (out.galaxyChance or 0.08) + 0.05)
        end
    end
    out.districtId = dId
    return out
end

local GEM_WEIGHTS_BY_FLOOR = {
    [1] = { { "amethyst", 32 }, { "aquamarine", 26 }, { "emerald", 13 }, { "ruby", 10 }, { "sapphire", 10 }, { "demantoid", 5 }, { "diamond", 4 } },
    [2] = { { "amethyst", 20 }, { "aquamarine", 24 }, { "emerald", 18 }, { "ruby", 14 }, { "sapphire", 13 }, { "demantoid", 6 }, { "diamond", 5 } },
    [3] = { { "amethyst", 12 }, { "aquamarine", 16 }, { "emerald", 20 }, { "ruby", 18 }, { "sapphire", 17 }, { "demantoid", 9 }, { "diamond", 8 } },
    [4] = { { "amethyst", 7 },  { "aquamarine", 11 }, { "emerald", 20 }, { "ruby", 19 }, { "sapphire", 18 }, { "demantoid", 13 }, { "diamond", 12 } },
    [5] = { { "amethyst", 4 },  { "aquamarine", 8 },  { "emerald", 18 }, { "ruby", 19 }, { "sapphire", 18 }, { "demantoid", 16 }, { "diamond", 17 } },
}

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
    end
    return "galaxy"
end

function M.MakeFloorRough(seed, floorNum, rareBonus, opts)
    opts = opts or {}
    local dId = opts.districtId or "local_pit"
    local dist = M.GetDistrict(dId)
    local st = M.GetStratum(floorNum, dId)
    local minTier = opts.minTier or 0
    local rng = JadeField.Rng((seed * 131 + floorNum * 977 + 19) & 0xFFFFFFFF)
    for _ = 1, 3 do rng() end

    local rb = max(0, floor(tonumber(rareBonus) or 0))
    local jadeOdd = min(0.84, st.jadeChance + rb * 0.03)
    local isJade = opts.forceKind == "jade" or (opts.forceKind ~= "gem" and rng() < jadeOdd)

    local rough
    if isJade then
        if dId == "hpakant" then
            local orig = M.HPAKANT_ORIGINS[floor(rng() * #M.HPAKANT_ORIGINS) + 1]
            local zMin = max(st.zhongMin or 0.4, orig.zhongFloor - 0.14 + rb * 0.03)
            if minTier >= 2 then zMin = max(zMin, 0.82)
            elseif minTier >= 1 then zMin = max(zMin, 0.64) end
            local z = min(0.97, zMin + (1.0 - zMin) * (rng() ^ 1.15))
            local hue = rng() < 0.72 and "green" or (rng() < 0.6 and "lavender" or "none")
            local cAmt = min(0.98, orig.greenBias * 0.65 + rng() * 0.55)
            rough = JadeData.MakeJadeRough(seed, {
                stone = "jade", zhong = z, hue = hue, colorAmt = cAmt, rind = orig.rind,
            })
            if rng() < orig.crackOdd and not rough.crack then
                rough.crack = { n = { 0.4, 0.8, 0.44 }, d = 0.12, r = 0.65 }
            end
            rough.originId = orig.id
            rough.originName = orig.name
            if z >= 0.72 and rng() < (0.22 + rb * 0.04) then
                rough.phenom = orig.phenoms[floor(rng() * #orig.phenoms) + 1]
            end
        else
            local stWeights
            if floorNum <= 1 then
                stWeights = { { "jade", 56 }, { "hetian", 18 }, { "tianhuang", 13 }, { "jixue", 13 } }
            elseif floorNum == 2 then
                stWeights = { { "jade", 46 }, { "hetian", 20 }, { "tianhuang", 17 }, { "jixue", 17 } }
            else
                stWeights = { { "jade", 36 }, { "tianhuang", 23 }, { "jixue", 22 }, { "hetian", 19 } }
            end
            local stone = pickWeighted(stWeights, rng)
            local zMin = st.zhongMin + rb * 0.03
            if minTier >= 2 then zMin = max(zMin, 0.80)
            elseif minTier >= 1 then zMin = max(zMin, 0.54) end
            local z = min(0.97, zMin + (1.0 - zMin) * (rng() ^ 1.35))
            rough = JadeData.MakeJadeRough(seed, { stone = stone, zhong = z })
            rough.originId = dId
            rough.originName = dist.name
            if stone == "jade" and z >= 0.82 and rng() < 0.25 then
                rough.phenom = "imperial_green"
            end
        end
        rough.shapeId = pickDepthShape(rng, st.bigChance, minTier)
    else
        local species
        if dId == "mogok" then
            local pool = { { "ruby", 42 }, { "sapphire", 34 }, { "demantoid", 12 }, { "aquamarine", 12 } }
            species = pickWeighted(pool, rng)
        elseif dId == "muzo" then
            local pool = { { "emerald", 54 }, { "aquamarine", 24 }, { "demantoid", 14 }, { "amethyst", 8 } }
            species = pickWeighted(pool, rng)
        elseif dId == "kimberlite" then
            local pool = { { "diamond", 58 }, { "demantoid", 22 }, { "ruby", 10 }, { "sapphire", 10 } }
            species = pickWeighted(pool, rng)
        else
            local wIdx = min(5, max(1, floor(floorNum or 1)))
            local wList = GEM_WEIGHTS_BY_FLOOR[wIdx]
            if minTier >= 2 then
                local t2Pool = { { "diamond", 34 }, { "demantoid", 32 }, { "emerald", 18 }, { "ruby", 16 } }
                species = pickWeighted(t2Pool, rng)
            elseif minTier >= 1 then
                local t1Pool = { { "ruby", 28 }, { "sapphire", 26 }, { "emerald", 26 }, { "demantoid", 12 }, { "diamond", 8 } }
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
        if floorNum >= 3 or dId ~= "local_pit" then
            local lift = (dId ~= "local_pit") and 0.08 or 0.0
            rough.sat = min(1.30, (rough.sat or 0.7) + 0.08 * min(3, max(0, floorNum - 2)) + lift)
            rough.size = min(1.0, (rough.size or 0.75) + 0.06 * min(3, max(0, floorNum - 2)) + lift)
        end
        rough.originId = dId
        rough.originName = dist.name
        rough.shapeId = pickDepthShape(rng, st.bigChance, minTier)
    end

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
    tangyu   = { 0.86, 0.52, 0.24 },
    qingbai  = { 0.70, 0.92, 0.80 },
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
