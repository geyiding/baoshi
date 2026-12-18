-- 自由手串散珠、绳结、市集配珠、盘绕3D物理排版与综合鉴价
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local Judge = require("Core/Judge")
local Config = require("Config")

local M = {}

local floor, ceil, max, min, abs, sin, cos, sqrt, PI =
    math.floor, math.ceil, math.max, math.min, math.abs, math.sin, math.cos, math.sqrt, math.pi

local function clamp(x, a, b)
    if x < a then return a end
    if x > b then return b end
    return x
end

M.WRIST_MM = 165.0

M.SHAPES = {
    round   = { id = "round",   name = "圆珠",   icon = "Textures/Beads/bead_round.png",   arc = 1.00, mm = 8.5, valueMul = 1.00 },
    barrel  = { id = "barrel",  name = "桶珠",   icon = "Textures/Beads/bead_barrel.png",  arc = 1.18, mm = 9.5, valueMul = 1.12 },
    abacus  = { id = "abacus",  name = "算盘珠", icon = "Textures/Beads/bead_abacus.png",  arc = 0.68, mm = 9.0, valueMul = 0.92 },
    faceted = { id = "faceted", name = "切面珠", icon = "Textures/Beads/bead_faceted.png", arc = 1.00, mm = 8.0, valueMul = 1.25 },
    disc    = { id = "disc",    name = "金隔片", icon = "Textures/Beads/bead_gold.png",    arc = 0.36, mm = 7.5, valueMul = 1.00 },
    lotus   = { id = "lotus",   name = "莲花托", icon = "Textures/Beads/spacer_lotus.png", arc = 0.44, mm = 8.5, valueMul = 1.08 },
    guru    = { id = "guru",    name = "三通珠", icon = "Textures/Beads/bead_guru.png",    arc = 1.08, mm = 10.0, valueMul = 1.15 },
}

M.CORDS = {
    elastic = {
        id = "elastic", name = "弹力隐线", short = "弹力线",
        price = 0, free = true, rgb = { 0.88, 0.90, 0.92 }, alpha = 0.42, radius = 0.022,
        icon = "Textures/Beads/cord_wax.png", style = "清透百搭", bonus = 0,
    },
    red_silk = {
        id = "red_silk", name = "朱砂编绳", short = "朱砂红绳",
        price = 180, rgb = { 0.78, 0.14, 0.12 }, alpha = 1.0, radius = 0.044,
        icon = "Textures/Beads/cord_red.png", style = "鸿运转运", bonus = 160,
    },
    wax_green = {
        id = "wax_green", name = "墨绿蜡线", short = "墨绿蜡线",
        price = 220, rgb = { 0.10, 0.38, 0.25 }, alpha = 1.0, radius = 0.040,
        icon = "Textures/Beads/cord_wax.png", style = "古风清雅", bonus = 180,
    },
    wax_brown = {
        id = "wax_brown", name = "咖啡金刚线", short = "金刚咖绳",
        price = 240, rgb = { 0.36, 0.22, 0.13 }, alpha = 1.0, radius = 0.042,
        icon = "Textures/Beads/cord_wax.png", style = "沉稳文玩", bonus = 200,
    },
    gold_braid = {
        id = "gold_braid", name = "鎏金股绳", short = "金丝编绳",
        price = 480, rgb = { 0.86, 0.70, 0.28 }, alpha = 1.0, radius = 0.044,
        icon = "Textures/Beads/cord_wax.png", style = "华贵宫廷", bonus = 420,
    },
}

M.CORD_ORDER = { "elastic", "red_silk", "wax_green", "wax_brown", "gold_braid" }

M.ORGANICS = {
    pearl_akoya = {
        id = "pearl_akoya", name = "南洋圆珠", matType = "organic", shape = "round", mm = 8.5,
        rgb = { 0.96, 0.93, 0.88 }, emit = { 0.10, 0.09, 0.07 }, rough = 0.18, metal = 0.12,
        unitVal = 360, packPrice = 1600, packQty = 6, icon = "Textures/Beads/bead_round.png",
        sub = "温润虹彩 · 6颗/包",
    },
    amber_honey = {
        id = "amber_honey", name = "鸡油蜜蜡珠", matType = "organic", shape = "barrel", mm = 9.5,
        rgb = { 0.92, 0.64, 0.14 }, emit = { 0.16, 0.09, 0.02 }, rough = 0.12, metal = 0.0,
        unitVal = 280, packPrice = 1280, packQty = 6, icon = "Textures/Beads/bead_barrel.png",
        sub = "暖蜜凝脂 · 6颗/包",
    },
    sandalwood = {
        id = "sandalwood", name = "小叶紫檀珠", matType = "organic", shape = "round", mm = 8.5,
        rgb = { 0.34, 0.10, 0.09 }, emit = { 0.02, 0.01, 0.01 }, rough = 0.46, metal = 0.0,
        unitVal = 120, packPrice = 720, packQty = 8, icon = "Textures/Beads/bead_round.png",
        sub = "盘玩高密 · 8颗/包",
    },
    obsidian = {
        id = "obsidian", name = "黑曜曜石珠", matType = "organic", shape = "round", mm = 8.5,
        rgb = { 0.09, 0.10, 0.13 }, emit = { 0.02, 0.02, 0.04 }, rough = 0.08, metal = 0.08,
        unitVal = 110, packPrice = 660, packQty = 8, icon = "Textures/Beads/bead_round.png",
        sub = "幽暗镜面 · 8颗/包",
    },
    turquoise = {
        id = "turquoise", name = "高瓷绿松珠", matType = "organic", shape = "abacus", mm = 9.0,
        rgb = { 0.14, 0.72, 0.68 }, emit = { 0.04, 0.12, 0.11 }, rough = 0.18, metal = 0.0,
        unitVal = 310, packPrice = 1400, packQty = 6, icon = "Textures/Beads/bead_abacus.png",
        sub = "瓷釉高蓝 · 6颗/包",
    },
    crystal_white = {
        id = "crystal_white", name = "白水晶刻珠", matType = "organic", shape = "faceted", mm = 8.0,
        rgb = { 0.90, 0.95, 1.00 }, emit = { 0.14, 0.16, 0.18 }, rough = 0.04, metal = 0.05,
        unitVal = 140, packPrice = 840, packQty = 8, icon = "Textures/Beads/bead_faceted.png",
        sub = "净透生火 · 8颗/包",
    },
    spacer_lotus_gold = {
        id = "spacer_lotus_gold", name = "古法金莲花托", matType = "spacer", shape = "lotus", mm = 8.0,
        metal = "gold", rgb = { 0.94, 0.76, 0.32 },
        unitVal = 380, packPrice = 1800, packQty = 6, icon = "Textures/Beads/spacer_lotus.png",
        sub = "绝佳点睛隔片 · 6枚/包",
    },
    guru_gold = {
        id = "guru_gold", name = "古法三通佛头", matType = "guru", shape = "guru", mm = 10.5,
        metal = "gold", rgb = { 0.94, 0.76, 0.32 },
        unitVal = 680, packPrice = 1150, packQty = 2, icon = "Textures/Beads/bead_guru.png",
        sub = "主位收口三通 · 2套/包",
    },
}

M.SHOP_BEADS = {
    "pearl_akoya", "amber_honey", "turquoise", "crystal_white",
    "sandalwood", "obsidian", "spacer_lotus_gold", "guru_gold",
}

M.SHOP_CORDS = { "red_silk", "wax_green", "wax_brown", "gold_braid" }

function M.CordDef(cordId)
    return M.CORDS[cordId or "elastic"] or M.CORDS.elastic
end

function M.ShapeDef(shapeId)
    return M.SHAPES[shapeId or "round"] or M.SHAPES.round
end

function M.MakeOrganicBead(organicId)
    local def = M.ORGANICS[organicId]
    if not def then return nil end
    return {
        matType = def.matType or "organic",
        organicId = def.id,
        shape = def.shape or "round",
        mm = def.mm or 8.5,
        metal = def.metal,
        rgb = def.rgb,
        unitVal = def.unitVal or 150,
        name = def.name,
    }
end

function M.BeadColorRgb(item)
    if type(item) ~= "table" then return { 0.55, 0.82, 0.65 } end
    if type(item.rgb) == "table" and #item.rgb >= 3 then
        return item.rgb
    end
    if item.type == "charm" and item.pieceSpec then
        local ps = item.pieceSpec
        if ps.kind == "metal" then
            local m = Species.METALS[ps.metal or "gold"]
            return (m and m.col) or { 0.94, 0.76, 0.32 }
        elseif ps.kind == "jade" then
            local h = JadeData.HUES[ps.hue or "green"]
            return (h and h.col) or { 0.14, 0.66, 0.34 }
        else
            local sp = Species.SPECIES[ps.species or "ruby"]
            return (sp and sp.tint) or { 0.90, 0.25, 0.35 }
        end
    end
    local mt = item.matType or "jade"
    if mt == "jade" then
        local h = JadeData.HUES[item.hue or "green"]
        local base = (h and h.col) or { 0.12, 0.62, 0.30 }
        local g = tonumber(item.green) or 0.65
        return {
            0.78 + (base[1] - 0.78) * g,
            0.84 + (base[2] - 0.84) * g,
            0.80 + (base[3] - 0.80) * g,
        }
    elseif mt == "gem" then
        local ph = item.phenom and Judge.PhenomInfo(item.phenom)
        if ph and ph.tint then return ph.tint end
        local sp = Species.SPECIES[item.species or "ruby"]
        return (sp and sp.tint) or { 0.90, 0.25, 0.35 }
    elseif mt == "metal" or mt == "spacer" or mt == "guru" then
        local md = Species.METALS[item.metal or "gold"]
        return (md and md.col) or { 0.94, 0.76, 0.32 }
    elseif item.organicId and M.ORGANICS[item.organicId] then
        return M.ORGANICS[item.organicId].rgb
    end
    return { 0.82, 0.82, 0.78 }
end

function M.BeadIcon(item)
    if type(item) ~= "table" then return "Textures/Beads/bead_round.png" end
    if item.type == "charm" and item.pieceSpec then
        local prod = item.pieceSpec.product
        if prod == "buckle" then return "Textures/Cabinet/jade_buckle.png"
        elseif prod == "plaque" then return "Textures/Cabinet/jade_plaque.png"
        elseif prod == "seal" then return "Textures/Cabinet/jade_seal.png"
        elseif prod == "carving" then return "Textures/Cabinet/jade_carving.png"
        elseif prod == "lock" then return "Textures/Cabinet/metal_lock.png"
        end
    end
    if item.organicId and M.ORGANICS[item.organicId] and M.ORGANICS[item.organicId].icon then
        return M.ORGANICS[item.organicId].icon
    end
    local sh = M.SHAPES[item.shape or "round"]
    return (sh and sh.icon) or "Textures/Beads/bead_round.png"
end

function M.StackKey(b)
    if type(b) ~= "table" then return "unknown" end
    local mt = b.matType or "organic"
    local shp = b.shape or "round"
    local mmBucket = floor((tonumber(b.mm) or 8.5) * 2 + 0.5)
    if mt == "jade" then
        local zB = floor((tonumber(b.zhong) or 0.5) * 10 + 0.5)
        local gB = floor((tonumber(b.green) or 0.5) * 10 + 0.5)
        return string.format("jade:%s:%s:%s:%s:%d:%d:%d",
            b.stone or "jade", b.hue or "green", shp, b.phenom or "", zB, gB, mmBucket)
    elseif mt == "gem" then
        local sB = floor((tonumber(b.sat) or 0.8) * 10 + 0.5)
        return string.format("gem:%s:%s:%s:%d:%d",
            b.species or "ruby", shp, b.phenom or "", sB, mmBucket)
    elseif mt == "metal" or mt == "spacer" or mt == "guru" then
        return string.format("%s:%s:%s:%d", mt, b.metal or "gold", shp, mmBucket)
    else
        return string.format("org:%s:%s:%d", b.organicId or b.name or "pearl", shp, mmBucket)
    end
end

function M.ItemLengthMM(item)
    if type(item) ~= "table" then return 8.5 end
    if item.type == "charm" then
        return 10.5
    end
    local sh = M.SHAPES[item.shape or "round"] or M.SHAPES.round
    local mm = tonumber(item.mm) or sh.mm or 8.5
    return mm * (sh.arc or 1.0)
end

function M.ItemDisplayName(item)
    if type(item) ~= "table" then return "散珠" end
    if item.type == "charm" then
        return (item.pieceSpec and item.pieceSpec.name) or item.name or "精品挂件"
    end
    if item.name and item.name ~= "" then return item.name end
    local sh = M.SHAPES[item.shape or "round"] or M.SHAPES.round
    if item.matType == "jade" then
        return JadeData.StoneName(item.stone or "jade") .. sh.name
    elseif item.matType == "gem" then
        local sp = Species.SPECIES[item.species or "ruby"]
        return (sp and sp.name or "彩宝") .. sh.name
    elseif item.matType == "metal" or item.matType == "spacer" or item.matType == "guru" then
        local md = Species.METALS[item.metal or "gold"]
        return (md and md.name or "古法金") .. sh.name
    end
    return sh.name
end

function M.ComputeLayout(items, wristMM)
    wristMM = tonumber(wristMM) or M.WRIST_MM
    items = items or {}
    local n = #items
    local lens = {}
    local totalMM = 0
    local gapMM = 0.65
    for i = 1, n do
        local L = M.ItemLengthMM(items[i]) + gapMM
        lens[i] = L
        totalMM = totalMM + L
    end

    local mode, loops, R, pitchZ
    if n == 0 or totalMM < wristMM * 0.82 then
        mode = "cord_fill"
        loops = 1
        R = wristMM / (2 * PI)
        pitchZ = 0
    elseif totalMM <= wristMM * 1.38 then
        mode = "single"
        loops = 1
        R = max(wristMM, totalMM) / (2 * PI)
        pitchZ = 0
    else
        mode = "coil"
        loops = max(2, min(4, ceil(totalMM / wristMM)))
        R = max(wristMM / (2 * PI), totalMM / (2 * PI * loops))
        pitchZ = 9.8
    end

    local scale = 0.042
    local placements = {}
    if n > 0 then
        local totalArc = (mode == "cord_fill") and (totalMM / max(1, R)) or (2 * PI * loops)
        local arcStart = (mode == "cord_fill") and (-PI * 0.5 - totalArc * 0.5) or (-PI * 0.5)
        local accum = 0
        for i = 1, n do
            local midL = accum + lens[i] * 0.5
            local frac = (totalMM > 1e-4) and (midL / totalMM) or 0
            local th = arcStart + frac * totalArc
            local turnFrac = (loops > 1) and ((th - arcStart) / (2 * PI) - (loops - 1) * 0.5) or 0
            local rx = R * cos(th) * scale
            local rz = R * sin(th) * scale
            local ry = turnFrac * pitchZ * scale
            local tx = -sin(th)
            local tz = cos(th)
            local ox = cos(th)
            local oz = sin(th)
            placements[i] = {
                idx = i,
                item = items[i],
                theta = th,
                pos = { rx, ry, rz },
                tan = { tx, (loops > 1 and 0.045 or 0), tz },
                out = { ox, 0, oz },
            }
            accum = accum + lens[i]
        end
    end

    local cordPts = {}
    local segs = max(64, loops * 56)
    local startTh = -PI * 0.5
    local spanTh = 2 * PI * loops
    for s = 0, segs do
        local f = s / segs
        local th = startTh + f * spanTh
        local turnFrac = (loops > 1) and (f * loops - (loops - 1) * 0.5) or 0
        cordPts[#cordPts + 1] = {
            R * cos(th) * scale,
            turnFrac * pitchZ * scale,
            R * sin(th) * scale,
        }
    end

    return {
        mode = mode,
        loops = loops,
        totalMM = floor(totalMM + 0.5),
        radius = R * scale,
        Rmm = R,
        placements = placements,
        cordPts = cordPts,
    }
end

function M.JudgeBracelet(spec)
    spec = spec or {}
    local items = spec.items or {}
    local cord = M.CordDef(spec.cordId)
    local layout = M.ComputeLayout(items, spec.wristMM)

    local sumVal = 0
    local nSpacers, nMetals, nCharms, nJade, nGem = 0, 0, 0, 0, 0
    local keys = {}
    local hasRelic, hasGiant = false, false

    for i, it in ipairs(items) do
        if it.type == "charm" and it.pieceSpec then
            local p = it.pieceSpec
            sumVal = sumVal + max(300, floor(tonumber(p.price) or tonumber(it.unitVal) or 1200))
            nCharms = nCharms + 1
            keys[i] = "charm:" .. (p.product or p.kind or "c")
        else
            local uv = max(40, floor(tonumber(it.unitVal) or 180))
            sumVal = sumVal + uv
            local mt = it.matType or "organic"
            if mt == "spacer" or mt == "guru" then nSpacers = nSpacers + 1
            elseif mt == "metal" then nMetals = nMetals + 1
            elseif mt == "jade" then nJade = nJade + 1
            elseif mt == "gem" then nGem = nGem + 1 end
            if (tonumber(it.relicMul) or 1) >= 2 then hasRelic = true end
            if (tonumber(it.caratMul) or 1) >= 2 then hasGiant = true end
            keys[i] = M.StackKey(it)
        end
    end

    local n = #items
    -- 对称性与层次谐和度评分 (0 ~ 1)
    local symScore = 1.0
    if n >= 4 then
        local matches, checks = 0, floor(n / 2)
        for i = 1, checks do
            if keys[i] == keys[n + 1 - i] then
                matches = matches + 1
            end
        end
        symScore = 0.55 + 0.45 * (matches / max(1, checks))
    elseif n >= 1 and spec.cordId == "red_silk" then
        symScore = 0.92
    end

    local accentBonus = (nSpacers > 0 or nMetals > 0) and 0.08 or 0.0
    local charmBonus = (nCharms > 0) and 0.08 or 0.0
    local auspicious = (n == 1 or n == 12 or n == 14 or n == 16 or n == 18 or n == 27 or n == 36 or n == 54 or n == 108)
    local ausBonus = auspicious and 0.06 or 0.0
    local loopBonus = (layout.loops >= 2) and (0.05 * min(3, layout.loops)) or 0.0

    local craftMul = (0.94 + 0.14 * symScore + accentBonus + charmBonus + ausBonus + loopBonus)
    local rawVal = (sumVal + (cord.bonus or 0) + 180) * craftMul
    local value = max(200, Config.RoundPrice(rawVal))

    local harmony = min(1.0, 0.58 * symScore + 0.20 + accentBonus + charmBonus + ausBonus)
    local grade = 2
    if value >= 120000 or hasRelic or hasGiant or (nCharms > 0 and value >= 30000) then
        grade = 4
    elseif value >= 16000 or harmony >= 0.88 then
        grade = 3
    elseif n == 0 then
        grade = 1
    end

    local word = (layout.mode == "cord_fill" and n <= 3) and "雅致转运结"
        or (symScore >= 0.92 and n >= 6) and "对称工整"
        or (nSpacers >= 2) and "金隔点睛"
        or (layout.loops >= 2) and string.format("%d圈绕腕", layout.loops)
        or "自由混搭"

    local styleName = (layout.mode == "cord_fill" and n <= 3)
        and (cord.short .. (nCharms > 0 and "挂件" or "转运") .. "串")
        or (layout.loops >= 2 and string.format("%d圈%s多宝串", layout.loops, nJade >= nGem and "翠" or "宝"))
        or (nJade > 0 and (nMetals + nSpacers > 0)) and "翡翠金隔手串"
        or (nGem > 0 and nJade > 0) and "玉石彩宝多宝串"
        or (nJade > 0) and "天然玉石手串"
        or (nGem > 0) and "星辉彩宝手串"
        or "古韵文玩手串"

    return {
        value = value,
        grade = grade,
        q = harmony,
        harmony = harmony,
        unique = (grade >= 4 and (value >= 150000 or hasRelic or hasGiant)),
        word = word,
        name = styleName,
        beadCount = n,
        totalMM = layout.totalMM,
        loops = layout.loops,
        mode = layout.mode,
    }
end

-- 将玉料切片评估直接车制为同等材质的玉石散珠
function M.MakeJadeBeadsFromSlab(rough, greenAvg, shapeId, count)
    rough = rough or {}
    shapeId = (shapeId == "barrel" or shapeId == "abacus") and shapeId or "round"
    local shp = M.ShapeDef(shapeId)
    local stone = rough.stone or "jade"
    local z = tonumber(rough.zhong) or 0.45
    local g = tonumber(greenAvg) or tonumber(rough.colorAmt) or 0.45
    local out = Judge.JudgeJade({
        stone = stone,
        zhong = z,
        hue = rough.hue or "green",
        green = g,
        cotton = (rough.J and rough.J.cotton) or 0.12,
        polish = 0.94,
        shape = 1.0,
        product = "buckle",
        relicMul = rough.relicMul,
    })
    local singleVal = max(160, Config.RoundPrice((out.value or 800) / max(8, count or 8) * (shp.valueMul or 1.0)))
    local sName = JadeData.StoneName(stone)
    local zWord = JadeData.ZhongWord(z, stone)
    local spec = {
        matType = "jade",
        shape = shapeId,
        mm = shp.mm,
        stone = stone,
        hue = rough.hue or "green",
        zhong = z,
        green = g,
        cotton = (rough.J and rough.J.cotton) or 0.12,
        phenom = rough.phenom,
        relicMul = rough.relicMul,
        J = rough.J,
        unitVal = singleVal,
        name = sName .. zWord .. shp.name,
    }
    return spec, max(4, floor(tonumber(count) or 8))
end

-- 将单颗取料车珠图形转化为 1 颗对应水色估价的玉石散珠
function M.MakeSingleJadeBead(rough, eval, shapeId)
    rough = rough or {}
    shapeId = (shapeId == "barrel" or shapeId == "abacus") and shapeId or "round"
    local shp = M.ShapeDef(shapeId)
    local stone = rough.stone or "jade"
    local z = tonumber(rough.zhong) or 0.45
    local g = tonumber(eval and eval.green) or tonumber(rough.colorAmt) or 0.45
    local cot = tonumber(eval and eval.cotton) or (rough.J and rough.J.cotton) or 0.12
    local unitVal = max(80, Config.RoundPrice(tonumber(eval and eval.value) or 160))
    local sName = JadeData.StoneName(stone)
    local zWord = JadeData.ZhongWord(z, stone)
    return {
        matType = "jade",
        shape = shapeId,
        mm = shp.mm,
        stone = stone,
        hue = rough.hue or "green",
        zhong = z,
        green = g,
        cotton = cot,
        phenom = rough.phenom,
        relicMul = rough.relicMul,
        J = rough.J,
        unitVal = unitVal,
        name = sName .. zWord .. shp.name,
    }
end

-- 将剥皮宝石原晶直接磨制为切面珠/圆珠
function M.MakeGemBeadsFromRough(rough, roughCt, shapeId)
    rough = rough or {}
    shapeId = (shapeId == "round") and "round" or "faceted"
    local shp = M.ShapeDef(shapeId)
    local spk = rough.species or "amethyst"
    local sp = Species.SPECIES[spk] or Species.SPECIES.amethyst
    local ct = max(0.35, tonumber(roughCt) or 1.2)
    local qty = clamp(floor(3 + sqrt(ct) * 3.5 + 0.5), 4, 16)
    local perCt = max(0.18, ct * 0.52 / qty)
    local out = Judge.JudgeGem({
        species = spk,
        sat = rough.sat or 0.85,
        clarity = rough.clarity or 0.16,
        rare = rough.rare,
        phenom = rough.phenom or rough.rare,
        cut = (shapeId == "round") and "cabochon" or "round",
        carat = perCt,
        polish = 0.94,
        tierErr = { crown = 0.015, pav = 0.015 },
        kind = "loose",
        seed = rough.seed or 11,
    })
    local singleVal = max(140, Config.RoundPrice((out.value or 400) * (shp.valueMul or 1.0)))
    local spec = {
        matType = "gem",
        shape = shapeId,
        mm = shp.mm,
        species = spk,
        sat = rough.sat or 0.85,
        clarity = rough.clarity or 0.16,
        phenom = rough.phenom or rough.rare,
        caratMul = rough.caratMul,
        unitVal = singleVal,
        name = sp.name .. shp.name,
    }
    return spec, qty
end

return M
