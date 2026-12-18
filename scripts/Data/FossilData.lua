-- 中后期高价值可交易古化石系统（随深渊深度解锁，按品相完整度浮动作价，支持矿洞采集与坊市变现）
local Config = require("Config")

local M = {}

local floor, max, min, exp = math.floor, math.max, math.min, math.exp

M.ORDER = {
    "amber_fossil",
    "trilobite_fossil",
    "ammonite_fossil",
    "petrified_wood",
    "crinoid_fossil",
    "dino_egg_fossil",
}

M.FOSSILS = {
    amber_fossil = {
        id = "amber_fossil",
        name = "远古虫珀",
        rarity = 3,
        minDepth = 35,
        scale = 60,
        baseVal = 22000,
        era = "始新世 · 约4500万年",
        shapeId = "s1x1",
        sprite = "Textures/Rough/curio_amber_fossil.png",
        glow = { 0.96, 0.64, 0.16 },
        note = "古松脂封存太古飞虫，金珀通透珍稀",
    },
    trilobite_fossil = {
        id = "trilobite_fossil",
        name = "玉化三叶虫",
        rarity = 3,
        minDepth = 65,
        scale = 85,
        baseVal = 58000,
        era = "寒武纪 · 约5亿年",
        shapeId = "s1x1",
        sprite = "Textures/Minerals/fossil_trilobite.png",
        glow = { 0.78, 0.70, 0.54 },
        note = "古海甲壳玉髓矿化，节肢纹节清晰完整",
    },
    ammonite_fossil = {
        id = "ammonite_fossil",
        name = "斑彩菊石",
        rarity = 4,
        minDepth = 110,
        scale = 110,
        baseVal = 160000,
        era = "白垩纪 · 约7000万年",
        shapeId = "s1x2",
        sprite = "Textures/Minerals/fossil_ammonite.png",
        glow = { 0.36, 0.88, 0.72 },
        note = "螺壳矿化生七彩晕光，收藏界硬通货",
    },
    petrified_wood = {
        id = "petrified_wood",
        name = "硅化木玉髓",
        rarity = 4,
        minDepth = 165,
        scale = 135,
        baseVal = 380000,
        era = "侏罗纪 · 约1.5亿年",
        shapeId = "s2x2",
        sprite = "Textures/Minerals/fossil_wood.png",
        glow = { 0.86, 0.58, 0.32 },
        note = "太古巨木玉髓化，年轮纹理如玛瑙凝脂",
    },
    crinoid_fossil = {
        id = "crinoid_fossil",
        name = "金丝海百合",
        rarity = 5,
        minDepth = 230,
        scale = 160,
        baseVal = 920000,
        era = "三叠纪 · 约2.2亿年",
        shapeId = "s2x2",
        sprite = "Textures/Minerals/fossil_crinoid.png",
        glow = { 0.96, 0.82, 0.36 },
        note = "深海羽冠黄铁矿化，金丝流光稀世罕见",
    },
    dino_egg_fossil = {
        id = "dino_egg_fossil",
        name = "晶化恐龙卵",
        rarity = 5,
        minDepth = 310,
        scale = 190,
        baseVal = 2600000,
        era = "晚白垩世 · 约8000万年",
        shapeId = "s2x2",
        sprite = "Textures/Minerals/fossil_dino_egg.png",
        glow = { 0.74, 0.44, 0.96 },
        note = "蛋壳内壁满生紫晶簇，绝世镇馆奇珍",
    },
}

function M.Get(id)
    return id and M.FOSSILS[id] or nil
end

function M.GradeWord(integrity)
    local v = tonumber(integrity) or 1.0
    if v >= 1.25 then return "馆藏极品" end
    if v >= 1.02 then return "完整全品" end
    if v >= 0.85 then return "清晰良品" end
    return "微残古件"
end

function M.RollForDepth(depthM, rng)
    local d = max(0, tonumber(depthM) or 0)
    if d < 35.0 then return nil end
    local rfn = (type(rng) == "function") and rng or math.random
    local weights = {}
    local total = 0
    for i, id in ipairs(M.ORDER) do
        local def = M.FOSSILS[id]
        local w = 0
        if def and d >= (def.minDepth or 35) then
            local t = 1.0 - exp(-((d - def.minDepth) / max(1.0, def.scale or 80)) ^ 1.25)
            w = max(0.05, t) * (1.0 + (def.rarity or 3) * 0.12)
        end
        weights[i] = w
        total = total + w
    end
    if total <= 0 then return nil end
    local roll = rfn() * total
    local acc = 0
    for i, id in ipairs(M.ORDER) do
        acc = acc + (weights[i] or 0)
        if roll <= acc then
            return M.FOSSILS[id]
        end
    end
    return M.FOSSILS[M.ORDER[1]]
end

function M.MakeFossilItem(seed, depthM, forceId)
    local s = max(1, floor(tonumber(seed) or 17))
    local st = (s * 48271 + 137) % 2147483647
    local function rng()
        st = (st * 48271) % 2147483647
        return (st - 1) / 2147483646
    end
    for _ = 1, 3 do rng() end

    local def = (forceId and M.FOSSILS[forceId]) or M.RollForDepth(max(35, tonumber(depthM) or 50), rng) or M.FOSSILS.amber_fossil
    local r1, r2 = rng(), rng()
    local integrity = max(0.72, min(1.42, 0.72 + (r1 * 0.45 + r2 * 0.55) * 0.70))
    integrity = floor(integrity * 100 + 0.5) / 100
    local depthBonus = 1.0 + min(0.55, max(0.0, (tonumber(depthM) or def.minDepth) - def.minDepth) / 240.0)
    local sellVal = max(5000, Config.RoundPrice(def.baseVal * integrity * depthBonus))
    local gradeLabel = M.GradeWord(integrity)

    return {
        id = string.format("fos_%s_%d_%d", def.id, s, floor((tonumber(depthM) or 0) * 10)),
        kind = "fossil",
        fossilId = def.id,
        seed = s,
        shapeId = def.shapeId or "s1x1",
        name = def.name,
        rarity = def.rarity or 3,
        era = def.era,
        note = def.note,
        integrity = integrity,
        gradeLabel = gradeLabel,
        mineDepthM = floor((tonumber(depthM) or def.minDepth) * 10 + 0.5) / 10,
        sellVal = sellVal,
        ask = sellVal,
        sprite = def.sprite,
        glow = def.glow,
    }
end

return M
