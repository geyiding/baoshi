-- 金银矿料与纯金属首饰配置（自然金/银矿 -> 熔炉提炼金/银/玫瑰金锭 -> 锻造足金足银成件 & 镶饰材料）
local Config = require("Config")
local M = {}

local floor, max, min = math.floor, math.max, math.min

M.ORE_ORDER = { "gold", "silver" }

M.ORES = {
    gold = {
        id = "gold",
        name = "自然金矿",
        short = "金矿",
        sellPrice = 3200,
        icon = "Textures/Metal/ore_gold.png",
        col = { 246, 212, 118, 255 },
        tint = { 1.0, 0.80, 0.24 },
    },
    silver = {
        id = "silver",
        name = "自然银矿",
        short = "银矿",
        sellPrice = 40,
        icon = "Textures/Metal/ore_silver.png",
        col = { 214, 230, 246, 255 },
        tint = { 0.92, 0.95, 1.0 },
    },
}

M.INGOT_ORDER = { "silver", "gold", "rose", "platinum" }
M.SMELT_ORDER = { "rose" }
M.DUST_PER_INGOT = 100

M.INGOTS = {
    silver = {
        id = "silver",
        name = "精银锭",
        short = "银锭",
        purity = "足银999",
        shopPrice = 110,
        urgentPrice = 130,
        sellPrice = 85,
        retailPerGram = 22,
        craftPerGram = 6,
        recipe = nil,
        recipeText = "坊市提纯",
        icon = "Textures/Metal/ingot_silver.png",
        tint = { 0.97, 0.96, 0.93 },
    },
    gold = {
        id = "gold",
        name = "纯金锭",
        short = "金锭",
        purity = "足金999",
        shopPrice = 8000,
        urgentPrice = 8800,
        sellPrice = 7600,
        retailPerGram = 1080,
        craftPerGram = 100,
        recipe = nil,
        recipeText = "坊市提纯",
        icon = "Textures/Metal/ingot_gold.png",
        tint = { 1.0, 0.78, 0.36 },
    },
    rose = {
        id = "rose",
        name = "玫瑰金锭",
        short = "玫金锭",
        purity = "18K玫瑰金",
        shopPrice = 6100,
        urgentPrice = 6700,
        sellPrice = 5600,
        retailPerGram = 800,
        craftPerGram = 100,
        recipe = nil,
        alloyRecipe = { gold = 3, silver = 1 },
        alloyYield = 4,
        recipeText = "3金锭+1银锭",
        icon = "Textures/Metal/ingot_silver.png",
        tint = { 0.97, 0.66, 0.55 },
    },
    platinum = {
        id = "platinum",
        name = "铂金锭",
        short = "铂锭",
        purity = "PT950铂金",
        shopPrice = 3400,
        urgentPrice = 3800,
        sellPrice = 3000,
        retailPerGram = 520,
        craftPerGram = 80,
        recipe = nil,
        recipeText = "市购珍料",
        icon = "Textures/Metal/ingot_silver.png",
        tint = { 0.86, 0.87, 0.90 },
    },
}

M.PRODUCT_ORDER = { "band", "earring", "bangle", "lock" }

M.MOLD_ORDER = { "band_mold", "earring_mold", "bangle_mold", "lock_mold" }

M.MOLDS = {
    band_mold = {
        id = "band_mold",
        product = "band",
        name = "竹节素模",
        short = "竹节模",
        finish = "ridge",
        patternName = "清雅竹节纹",
        price = 0,
        free = true,
        moldBonus = 1.04,
        icon = "Textures/Metal/metal_band.png",
    },
    earring_mold = {
        id = "earring_mold",
        product = "earring",
        name = "凤羽耳模",
        short = "凤羽模",
        finish = "feather",
        patternName = "凤羽细丝纹",
        price = 1500,
        moldBonus = 1.10,
        icon = "Textures/Metal/metal_earring.png",
    },
    bangle_mold = {
        id = "bangle_mold",
        product = "bangle",
        name = "缠枝镯模",
        short = "缠枝模",
        finish = "cloud",
        patternName = "缠枝云纹",
        price = 2800,
        moldBonus = 1.12,
        icon = "Textures/Metal/metal_bangle.png",
    },
    lock_mold = {
        id = "lock_mold",
        product = "lock",
        name = "如意锁模",
        short = "如意模",
        finish = "ruyi",
        patternName = "如意云肩纹",
        price = 3600,
        moldBonus = 1.14,
        icon = "Textures/Metal/metal_lock.png",
    },
}

M.FINISH_ORDER = { "smooth", "hammer", "twist", "ridge" }
M.FINISH_NAMES = {
    smooth = "素面",
    hammer = "锤纹",
    twist = "旋纹",
    ridge = "竹节",
    cloud = "缠枝纹",
    ruyi = "如意纹",
    feather = "凤羽纹",
}

M.PRODUCTS = {
    band = {
        id = "band",
        name = "竹节戒",
        ingots = 1,
        grams = 7.5,
        valMul = 1.70,
        icon = "Textures/Metal/metal_band.png",
    },
    earring = {
        id = "earring",
        name = "流苏耳环",
        ingots = 1,
        grams = 9.2,
        valMul = 1.80,
        icon = "Textures/Metal/metal_earring.png",
    },
    bangle = {
        id = "bangle",
        name = "古法手镯",
        ingots = 3,
        grams = 28.0,
        valMul = 1.95,
        icon = "Textures/Metal/metal_bangle.png",
    },
    lock = {
        id = "lock",
        name = "平安金锁",
        ingots = 2,
        grams = 20.0,
        valMul = 2.05,
        icon = "Textures/Metal/metal_lock.png",
    },
}

M.INLAY_ORDER = { "none", "diamond", "ruby", "emerald", "sapphire" }
M.INLAY_NAMES = {
    none = "素工",
    diamond = "嵌钻",
    ruby = "嵌红宝",
    emerald = "嵌祖母绿",
    sapphire = "嵌蓝宝",
}
M.INLAY_VALUE = {
    none = 0,
    diamond = 800,
    ruby = 600,
    emerald = 550,
    sapphire = 500,
}

function M.IngotDef(key)
    return M.INGOTS[key or "gold"] or M.INGOTS.gold
end

function M.ProductDef(key)
    return M.PRODUCTS[key or "band"] or M.PRODUCTS.band
end

function M.MoldDef(id)
    return M.MOLDS[id or "band_mold"] or M.MOLDS.band_mold
end

function M.MoldForProduct(prodKey)
    for _, mid in ipairs(M.MOLD_ORDER) do
        local def = M.MOLDS[mid]
        if def and def.product == prodKey then return def end
    end
    return M.MOLDS.band_mold
end

function M.FinishName(key)
    return M.FINISH_NAMES[key or "smooth"] or "素面"
end

function M.CanSmelt(st, ingotKey)
    local def = M.INGOTS[ingotKey]
    if not def or not def.recipe then return false end
    local ores = (st and st.ores) or {}
    for oreK, req in pairs(def.recipe) do
        if floor(tonumber(ores[oreK]) or 0) < req then
            return false
        end
    end
    return true
end

function M.CanAlloy(st, ingotKey)
    local def = M.INGOTS[ingotKey]
    if not def or not def.alloyRecipe then return false end
    local ingots = (st and st.ingots) or {}
    for mk, req in pairs(def.alloyRecipe) do
        if floor(tonumber(ingots[mk]) or 0) < req then
            return false
        end
    end
    return true
end

M.ORE_VEINS = {
    gold = {
        { id = "sand",   depth = 1, name = "浅层砂金", pMin = 0.15, pMax = 0.78, pMean = 0.42, clues = { "金星稀疏", "表皮泛淡黄", "砂岩夹金星" }, sell1 = 2800, sell4 = 8400 },
        { id = "quartz", depth = 2, name = "石英金脉", pMin = 0.28, pMax = 0.92, pMean = 0.60, clues = { "脉丝偶现", "白脉缠金丝", "手感略沉实" }, sell1 = 4000, sell4 = 12000 },
        { id = "iron",   depth = 3, name = "赤铁老金", pMin = 0.42, pMax = 0.99, pMean = 0.78, clues = { "暗铁裹金", "黑铁抱金核", "沉手泛暗金" }, sell1 = 5200, sell4 = 15600 },
    },
    silver = {
        { id = "sand",   depth = 1, name = "浅层铅银", pMin = 0.18, pMax = 0.80, pMean = 0.44, clues = { "银点稀疏", "灰岩夹银斑", "表皮泛冷灰" }, sell1 = 35, sell4 = 105 },
        { id = "quartz", depth = 2, name = "石英银脉", pMin = 0.30, pMax = 0.92, pMean = 0.62, clues = { "银丝细弱", "白脉隐银线", "质地较沉实" }, sell1 = 50, sell4 = 150 },
        { id = "iron",   depth = 3, name = "玄岩辉银", pMin = 0.45, pMax = 0.99, pMean = 0.80, clues = { "乌岩嵌银", "玄铁抱银核", "沉手泛亮银" }, sell1 = 65, sell4 = 195 },
    },
}

local function findOreVein(oreType, veinId, depthTier)
    local list = M.ORE_VEINS[(oreType == "silver") and "silver" or "gold"] or M.ORE_VEINS.gold
    if veinId then
        for _, v in ipairs(list) do
            if v.id == veinId then return v end
        end
    end
    local idx = max(1, min(#list, floor(tonumber(depthTier) or 1)))
    return list[idx]
end

function M.OreVeinInfo(ore)
    ore = ore or {}
    return findOreVein(ore.oreType, ore.veinId, ore.depthTier)
end

M.ORE_STACK_MAX_G = 1000

function M.OreWeightG(ore)
    if ore and tonumber(ore.weightG) then
        return max(10, floor(tonumber(ore.weightG) + 0.5))
    end
    local isBig = (ore and (ore.shapeId == "s2x2" or (tonumber(ore.mass) or 1) >= 3))
    return isBig and 3000 or 1000
end

function M.FormatWeight(g)
    g = max(0, floor((tonumber(g) or 0) + 0.5))
    if g >= 1000 then
        if g % 1000 == 0 then
            return string.format("%dkg", floor(g / 1000))
        end
        local s = string.format("%.2f", g / 1000):gsub("0+$", ""):gsub("%.$", "")
        return s .. "kg"
    end
    return string.format("%dg", g)
end

function M.RefineFee(ore)
    ore = ore or {}
    local kg = max(0.05, M.OreWeightG(ore) / 1000.0)
    local base = (ore.oreType == "silver") and 15 or 350
    local minFee = (ore.oreType == "silver") and 2 or 20
    return max(minFee, floor(base * kg + 0.5))
end

function M.OreSellPrice(ore)
    ore = ore or {}
    local v = findOreVein(ore.oreType, ore.veinId, ore.depthTier)
    local kg = max(0.05, M.OreWeightG(ore) / 1000.0)
    local base = v.sell1 or ((ore.oreType == "silver") and 35 or 2800)
    local minSell = (ore.oreType == "silver") and 5 or 100
    return max(minSell, floor(base * kg + 0.5))
end

function M.OrePurityTier(purity)
    local p = tonumber(purity) or 0.50
    if p >= 0.85 then
        return { tier = 4, name = "老脉母矿", seal = "绝" }
    elseif p >= 0.62 then
        return { tier = 3, name = "高纯富矿", seal = "富" }
    elseif p >= 0.35 then
        return { tier = 2, name = "普通成色", seal = "常" }
    end
    return { tier = 1, name = "贫矿含渣", seal = "贫" }
end

function M.RefineYieldPts(ore)
    ore = ore or {}
    local kg = max(0.05, M.OreWeightG(ore) / 1000.0)
    local p = max(0.12, min(0.99, tonumber(ore.purity) or 0.50))
    return max(5, floor(kg * p * 125 + 0.5))
end

function M.MakeOreChunk(seed, oreType, depthTier, opts)
    opts = opts or {}
    local ot = (oreType == "silver") and "silver" or "gold"
    local s = floor(math.abs(tonumber(seed) or 101)) % 2147483647
    if s < 1 then s = 101 end
    local function nextU()
        s = (s * 48271) % 2147483647
        return s / 2147483647
    end
    local r1, r2, r3, r4 = nextU(), nextU(), nextU(), nextU()

    local vein = findOreVein(ot, opts.veinId, depthTier)
    local depth = vein.depth

    local shapeId = opts.shapeId
    local weightG
    if opts.weightG then
        shapeId = "s1x1"
        weightG = max(10, floor(tonumber(opts.weightG) + 0.5))
    else
        if shapeId ~= "s1x1" and shapeId ~= "s2x2" then
            local bigChance = (depth == 1 and 0.20) or (depth == 2 and 0.42) or 0.65
            shapeId = (r1 < bigChance) and "s2x2" or "s1x1"
        end
        weightG = (shapeId == "s2x2") and 3000 or 1000
    end
    local mass = floor(weightG / 10 + 0.5) / 100

    local bell = 0.5 * (r2 + r3)
    local span = vein.pMax - vein.pMin
    local meanU = (vein.pMean - vein.pMin) / max(0.05, span)
    local shaped = bell * 0.72 + meanU * 0.28 + (r1 - 0.5) * 0.14
    local p = max(vein.pMin, min(vein.pMax, vein.pMin + span * shaped))
    p = floor(p * 100 + 0.5) / 100

    local normP = (p - vein.pMin) / max(0.05, span)
    local cIdx = (normP < 0.34 and 1) or (normP < 0.68 and 2) or 3
    if r4 >= 0.70 then
        cIdx = (r4 < 0.85) and max(1, cIdx - 1) or min(3, cIdx + 1)
    end
    local clue = (vein.clues and vein.clues[cIdx]) or "成色难辨"

    return {
        id = string.format("ore_%d_%d", floor(tonumber(seed) or s), floor(r4 * 9999)),
        kind = "ore",
        oreType = ot,
        shapeId = shapeId,
        seed = floor(tonumber(seed) or s),
        depthTier = depth,
        veinId = vein.id,
        veinName = vein.name,
        clue = clue,
        purity = p,
        weightG = weightG,
        mass = mass,
    }
end

function M.ShopPrice(ingotKey)
    local def = M.INGOTS[ingotKey]
    return def and def.shopPrice or 8000
end

function M.UrgentPrice(ingotKey)
    local def = M.INGOTS[ingotKey]
    return def and def.urgentPrice or 8800
end

local METAL_WORD = {
    silver = "足银",
    gold = "足金",
    rose = "玫瑰金",
    platinum = "铂金",
}

function M.MetalPieceName(metalKey, prodKey, inlayKey)
    local mw = METAL_WORD[metalKey or "gold"] or "足金"
    local pDef = M.ProductDef(prodKey)
    local prodName = pDef.name
    if prodKey == "lock" and metalKey == "silver" then
        prodName = "长命锁"
    elseif prodKey == "lock" and metalKey == "platinum" then
        prodName = "平安铂锁"
    elseif prodKey == "lock" and metalKey == "rose" then
        prodName = "如意锁"
    end
    local pre = (inlayKey and inlayKey ~= "none" and M.INLAY_NAMES[inlayKey]) or ""
    if pre ~= "" then
        return pre .. mw .. prodName
    end
    return mw .. prodName
end

local GRADE_META = {
    [1] = { grade = 1, name = "常品", seal = "常" },
    [2] = { grade = 2, name = "良品", seal = "良" },
    [3] = { grade = 3, name = "珍品", seal = "珍" },
    [4] = { grade = 4, name = "极品", seal = "极" },
}

function M.JudgeMetal(rec)
    rec = rec or {}
    local mDef = M.IngotDef(rec.metal)
    local pDef = M.ProductDef(rec.product)
    local craft = max(0.45, min(1.0, tonumber(rec.craft) or 0.85))
    local inlayKey = (rec.inlay and rec.inlay ~= "none") and rec.inlay or nil
    local inlayBonus = inlayKey and (M.INLAY_VALUE[inlayKey] or 200) or 0
    local shape = type(rec.shape) == "table" and rec.shape or nil
    local mode = shape and shape.mode or nil
    local finish = shape and shape.finish or nil
    local widthScale = shape and tonumber(shape.widthScale) or 1.0
    local handBonus = (mode == "hand" and craft >= 0.88) and 1.14 or (mode == "hand" and 1.04 or 1.0)
    local moldBonus = 1.0
    if mode == "mold" and shape.moldId then
        local mld = M.MOLDS[shape.moldId]
        moldBonus = mld and mld.moldBonus or 1.05
    end
    local q = max(0.35, min(0.99, craft * 0.88 + (inlayKey and 0.08 or 0.04) + (mode == "hand" and 0.02 or 0.0)))
    local g = q >= 0.86 and 4 or (q >= 0.72 and 3 or (q >= 0.55 and 2 or 1))
    local gm = GRADE_META[g] or GRADE_META[2]
    local gMul = g == 4 and 1.24 or (g == 3 and 1.12 or (g == 2 and 1.00 or 0.90))
    local perG = (mDef.retailPerGram or 1080) + (mDef.craftPerGram or 100)
    local baseVal = pDef.grams * perG * gMul * handBonus * moldBonus + inlayBonus
    local val = max(120, Config.RoundPrice(baseVal))
    local cw
    if mode == "hand" then
        cw = "手打·" .. M.FinishName(finish or "hammer")
    elseif mode == "mold" then
        cw = "精铸·" .. M.FinishName(finish or "smooth")
    else
        cw = craft >= 0.88 and "錾刻生辉" or (craft >= 0.72 and "锤纹匀密" or "器型周正")
    end
    local bodyWord = widthScale < 0.92 and "纤巧" or (widthScale > 1.10 and "敦厚" or "端方")
    local txt
    if mode == "hand" then
        txt = string.format("%s%s，%s。", bodyWord, cw, inlayKey and "金石相映" or "宝光温润")
    elseif mode == "mold" then
        txt = string.format("%s，%s。", cw, inlayKey and "金石相映" or "纹路清晰饱满")
    else
        txt = inlayKey and (cw .. "，金石映彩。") or (cw .. "，宝光温润。")
    end
    return {
        q = q,
        grade = g,
        gradeInfo = gm,
        unique = (g >= 4 and pDef.ingots >= 2 and (inlayKey ~= nil or (mode == "hand" and craft >= 0.90))),
        value = val,
        purityWord = mDef.purity,
        craftWord = cw,
        text = txt,
    }
end

return M
