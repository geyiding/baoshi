-- 相石透检、行家收购报价、防倒卖锁价与售出后开底揭晓
local Config = require("Config")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local MetalData = require("Data/MetalData")
local Judge = require("Core/Judge")

local M = {}

local floor, max, min, abs = math.floor, math.max, math.min, math.abs

local function fmtCoins(n)
    n = max(0, floor((tonumber(n) or 0) + 0.5))
    if n >= 10000 then
        local w = n / 10000
        return (floor(w * 10 + 0.5) % 10 == 0)
            and string.format("%d万", floor(w + 0.5))
            or string.format("%.1f万", w)
    end
    return tostring(n)
end

local MATRIX_BASE = {
    geode = 380,
    pegmatite = 580,
    schist = 1150,
    serpentine = 1350,
    marble = 1850,
    kimberlite = 3200,
}

local MATRIX_FAMILY = {
    geode = "晶洞 · 紫晶/欧泊系",
    pegmatite = "伟晶 · 海蓝/托帕/碧玺",
    schist = "片岩 · 祖母绿/坦桑",
    marble = "灰岩 · 红蓝宝/尖晶",
    serpentine = "蛇纹 · 翠榴石矿脉",
    kimberlite = "角砾 · 元刚石母岩",
}

local BUYER_POOL = {
    {
        id = "jade_boss",
        client = "南市玉器行",
        role = "玉石行东",
        portrait = "Textures/Clients/jade_boss.png",
        loLine = "带皮看缘分",
        hiLine = "这皮相我看得准",
        style = "steady",
    },
    {
        id = "collector",
        client = "城东藏家",
        role = "稀珍藏家",
        portrait = "Textures/Clients/eastern_collector.png",
        loLine = "博一博内里成色",
        hiLine = "此料潜力难得",
        style = "bold",
    },
    {
        id = "silver_boss",
        client = "街口银楼",
        role = "金银行东",
        portrait = "Textures/Clients/silver_merchant.png",
        loLine = "按市价稳收一块",
        hiLine = "现货现结不拖沓",
        style = "steady",
    },
    {
        id = "tea_scholar",
        client = "茶馆雅客",
        role = "鉴藏名士",
        portrait = "Textures/Clients/tea_scholar.png",
        loLine = "带回去慢慢解",
        hiLine = "品相好我加价收",
        style = "bold",
    },
    {
        id = "embroidery_lady",
        client = "林家绣楼",
        role = "定制东家",
        portrait = "Textures/Clients/embroidery_lady.png",
        loLine = "正好缺一批配石料",
        hiLine = "成色若真我高收",
        style = "bold",
    },
}

local function hashSeed(r, salt)
    local h = floor(abs(tonumber(r and r.seed) or 73))
    local id = tostring((r and r.id) or "rough")
    for i = 1, #id do
        h = (h * 131 + string.byte(id, i)) % 2147483647
    end
    h = (h + (tonumber(salt) or 0) * 7919) % 2147483647
    if h <= 0 then h = 12345 end
    return h
end

local function makeRng(seed)
    local s = floor(abs(tonumber(seed) or 12345)) % 2147483647
    if s <= 0 then s = 12345 end
    for _ = 1, 4 do
        s = (s * 48271) % 2147483647
    end
    return function()
        s = (s * 48271) % 2147483647
        return (s - 1) / 2147483646
    end
end

function M.BlindMarketVal(r)
    if not r then return 0 end
    Pack.EnsureShape(r)
    local cat = Pack.CategoryOf(r)
    if cat == "jade" then
        return max(220, Config.RoundPrice(JadeData.EstimateRoughAsk(r, 1.0)))
    elseif cat == "crystal" then
        local ct = max(0.20, (tonumber(r.roughCt) or 1.0) * 0.42)
        local est = Judge.EstimatePlanValue(r, "round", ct, false)
        return max(180, Config.RoundPrice(est * 0.56))
    elseif cat == "ore" then
        local direct = MetalData.OreSellPrice(r)
        return max(50, Config.RoundPrice(direct * 1.08))
    elseif cat == "curio" then
        return max(500, Config.RoundPrice(tonumber(r.sellVal) or 1800))
    end
    local base = MATRIX_BASE[r.matrix] or 780
    local shM = JadeData.ShapePriceMul(r)
    local dm = tonumber(r.mineDepthM) or (max(0, (tonumber(r.depthTier) or 1) - 1) * 15)
    local depthMul = 1.0 + min(1.8, max(0.0, dm) / 140.0)
    local lump = max(0.85, min(1.45, tonumber(r.lump) or 1.05))
    return max(220, Config.RoundPrice(base * shM * depthMul * lump))
end

function M.TrueOpenedValue(r)
    if not r then return 0, "空料" end
    Pack.EnsureShape(r)
    local cat = Pack.CategoryOf(r)
    if cat == "jade" then
        local st = r.stone or "jade"
        local z = tonumber(r.zhong) or 0.35
        local c = tonumber(r.colorAmt) or 0.25
        local cot = tonumber(r.cotton) or 0.18
        local cr = JadeData.CracksOf(r)
        local crackPen = cr and #cr or 0
        local val = JadeData.EstimateWindowMarketVal(r, z, c, cot, crackPen)
        local zw = JadeData.ZhongWord(z, st)
        local sn = JadeData.StoneName(st)
        return max(80, Config.RoundPrice(val)), zw .. sn
    elseif cat == "crystal" then
        local sp = Species.SPECIES[r.species or "amethyst"] or Species.SPECIES.amethyst
        local ct = max(0.20, (tonumber(r.roughCt) or 1.0) * 0.45)
        local val = Judge.EstimatePlanValue(r, "round", ct, r.crackInside == true)
        return max(120, Config.RoundPrice(val)), string.format("%s %.1fct", sp.name, ct)
    elseif cat == "ore" then
        local pts = MetalData.RefineYieldPts(r)
        local ot = (r.oreType == "silver") and "silver" or "gold"
        local ingotVal = MetalData.ShopPrice(ot) * 0.85
        local fee = MetalData.RefineFee(r)
        local val = max(40, Config.RoundPrice((pts / (MetalData.DUST_PER_INGOT or 100)) * ingotVal - fee))
        local tier = MetalData.OrePurityTier(r.purity)
        return val, string.format("%s%s", tier.name, ot == "silver" and "银" or "元")
    elseif cat == "curio" then
        return max(500, tonumber(r.sellVal) or 2000), r.name or "天然奇物"
    end
    local sp = Species.SPECIES[r.species or "amethyst"] or Species.SPECIES.amethyst
    local sh = Pack.Shape3D(r.shapeId)
    local sz = tonumber(r.size) or 0.72
    local cs = sh.cryScale or 0.90
    local estRoughCt = max(0.35, (sz ^ 3) * (cs ^ 3) * 1.45 * ((sp.density or 3.0) / 3.0) * (tonumber(r.caratMul) or 1.0))
    local cutCt = estRoughCt * 0.42
    local est = Judge.EstimatePlanValue(r, "round", cutCt, false)
    local val = max(80, Config.RoundPrice(est * 0.78))
    return val, string.format("%s %.1fct", sp.name, cutCt)
end

function M.AppraiseInfo(r)
    if not r then return nil end
    Pack.EnsureShape(r)
    local cat = Pack.CategoryOf(r)
    local label = Pack.DisplayLabel(r)
    local blindVal = M.BlindMarketVal(r)
    local trueVal, trueName = M.TrueOpenedValue(r)
    local ratio = trueVal / max(1, blindVal)
    local appraised = (r.appraised == true) or (cat == "crystal")
    local cost = appraised and 0 or max(40, min(600, Config.RoundPrice(blindVal * 0.08)))
    if cat == "ore" and not appraised then
        cost = max(25, min(280, Config.RoundPrice(blindVal * 0.06)))
    end

    local tierTag = "成色中等"
    if ratio >= 1.25 then
        tierTag = "潜力上佳"
    elseif ratio < 0.78 then
        tierTag = "皮厚料薄"
    end

    local family = ""
    local colorHint = "未透检 · 难辨内光"
    local physHint = "未透检 · 硬韧未知"
    local hardness, tough, brittle = 7.0, 0.55, false

    if cat == "jade" then
        local orig = JadeData.ORIGINS[r.originId or "xinchang"] or JadeData.ORIGINS.xinchang
        family = (r.stone == "jade") and ("场口 · " .. (orig.name or "新场")) or JadeData.StoneName(r.stone)
        if appraised then
            local hDef = JadeData.HUES and JadeData.HUES[r.hue or "green"]
            local zw = JadeData.ZhongWord(JadeData.SurfaceZhong(r), r.stone)
            colorHint = string.format("透检：%s · %s", zw, (hDef and hDef.name) or "绿")
            local cr = JadeData.CracksOf(r)
            local crN = cr and #cr or 0
            physHint = (crN >= 2) and "内有深裂 · 避裂取料" or ((tonumber(r.cotton) or 0) > 0.35 and "带棉絮 · 需择料" or "肉质匀净 · 宜切配")
        else
            colorHint = r.songhua and "皮见色花 · 待透检" or "表皮紧实 · 待透检"
            physHint = "内部种裂未明"
        end
    elseif cat == "ore" then
        family = r.veinName or ((r.oreType == "silver") and "原生银矿脉" or "原生金矿脉")
        if appraised then
            local pPct = floor((tonumber(r.purity) or 0.5) * 100 + 0.5)
            local tInfo = MetalData.OrePurityTier(r.purity)
            colorHint = string.format("验金：%s（%d%%）", tInfo.name, pPct)
            physHint = string.format("约出 %d 成色精点", MetalData.RefineYieldPts(r))
        else
            colorHint = (r.clue or "成色难辨") .. " · 待验"
            physHint = string.format("矿重 %s · 可直售", Pack.FormatWeight(Pack.OreWeightG(r)))
        end
    elseif cat == "crystal" then
        local sp = Species.SPECIES[r.species or "amethyst"] or Species.SPECIES.amethyst
        hardness = sp.hardness or 7.0
        tough = sp.tough or 0.5
        brittle = tough <= 0.36
        family = "已剥原晶 · " .. sp.name
        colorHint = string.format("体色：%s", Judge.ColorWord(r.species or "amethyst", r.sat or 0.5))
        physHint = string.format("硬度%.1f · %s", hardness, brittle and "极脆轻打" or "适中可精切")
    else
        local sp = Species.SPECIES[r.species or "amethyst"] or Species.SPECIES.amethyst
        hardness = sp.hardness or 7.0
        tough = sp.tough or 0.5
        brittle = tough <= 0.36
        family = MATRIX_FAMILY[r.matrix] or "围岩共生矿脉"
        if appraised then
            colorHint = string.format("疑%s · %s", sp.name, Judge.ColorWord(r.species or "amethyst", r.sat or 0.5))
            physHint = string.format("硬度%.1f · %s", hardness, brittle and "极脆忌重敲" or (tough >= 0.7 and "韧佳耐剥" or "中等小心剥"))
        else
            colorHint = "强光微露 · 待透检"
            physHint = "硬度韧度未明 · 慎敲"
        end
    end

    return {
        cat = cat,
        label = label,
        family = family,
        colorHint = colorHint,
        physHint = physHint,
        hardness = hardness,
        tough = tough,
        brittle = brittle,
        tierTag = tierTag,
        appraised = appraised,
        appraiseCost = cost,
        blindVal = blindVal,
        trueVal = trueVal,
        trueName = trueName,
    }
end

function M.ShortClue(r)
    local info = M.AppraiseInfo(r)
    if not info then return "" end
    if info.cat == "jade" then
        return info.colorHint:gsub("^透检：", "") .. " · " .. info.tierTag
    elseif info.cat == "ore" then
        return info.colorHint:gsub("^验金：", "")
    elseif info.cat == "crystal" then
        return info.physHint
    end
    return info.colorHint .. " · " .. (info.brittle and "极脆" or string.format("硬%.1f", info.hardness))
end

function M.BuildBuyerOffers(r)
    if not r then return {} end
    local info = M.AppraiseInfo(r)
    local blind = info.blindVal
    local day = (Store.state and Store.state.day) or 1
    local rng = makeRng(hashSeed(r, day * 37 + 11))

    local idx1 = floor(rng() * #BUYER_POOL) + 1
    local idx2 = ((idx1 + floor(rng() * (#BUYER_POOL - 1))) % #BUYER_POOL) + 1
    local b1 = BUYER_POOL[idx1] or BUYER_POOL[1]
    local b2 = BUYER_POOL[idx2] or BUYER_POOL[2]

    local m1 = 0.86 + rng() * 0.18
    local m2 = 0.74 + rng() * 0.56
    if info.appraised and r.haggled and info.tierTag == "潜力上佳" then
        m1 = m1 * 1.18
        m2 = m2 * 1.22
    end

    local p1 = max(40, Config.RoundPrice(blind * m1))
    local p2 = max(40, Config.RoundPrice(blind * m2))

    -- 防市购未切毛料原价倒卖套利封顶
    local paid = tonumber(r.costPaid) or 0
    local hasWin = (type(r.preWindows) == "table" and #r.preWindows > 0)
    if paid > 0 and not hasWin and not r.preStripped then
        p1 = min(p1, max(40, floor(paid * 0.80)))
        p2 = min(p2, max(40, floor(paid * 0.88)))
    end

    local function pickLine(b, pr)
        return (pr >= blind * 1.05) and b.hiLine or b.loLine
    end

    return {
        {
            idx = 1,
            client = b1.client,
            role = b1.role,
            portrait = b1.portrait,
            line = pickLine(b1, p1),
            price = p1,
        },
        {
            idx = 2,
            client = b2.client,
            role = b2.role,
            portrait = b2.portrait,
            line = pickLine(b2, p2),
            price = p2,
        },
    }
end

function M.ExecuteAppraise(r)
    if not r then return false, "无效毛料" end
    local info = M.AppraiseInfo(r)
    if info.appraised then
        return true, info
    end
    local cost = info.appraiseCost or 0
    if cost > 0 then
        local ok, err = Economy.SpendMoney(cost, "原石透检")
        if not ok then
            return false, err or "资金不足"
        end
    end
    r.appraised = true
    Pack.InitRoughShape(r)
    Store.MarkDirty()
    Store.Flush()
    return true, M.AppraiseInfo(r)
end

function M.ExecuteHaggle(r)
    if not r or not r.appraised or r.haggled then
        return false, M.BuildBuyerOffers(r)
    end
    r.haggled = true
    Store.MarkDirty()
    Store.Flush()
    local info = M.AppraiseInfo(r)
    return info.tierTag == "潜力上佳", M.BuildBuyerOffers(r)
end

local function removeRoughFromWarehouse(r)
    local wh = Store.state and Store.state.warehouse
    if type(wh) ~= "table" then return false end
    for i = #wh, 1, -1 do
        local it = wh[i]
        if it == r or (r.id and it and it.id == r.id) then
            table.remove(wh, i)
            return true
        end
    end
    return false
end

function M.ExecuteSale(r, buyerIdx)
    if not r then return false, "无效原石" end
    local offers = M.BuildBuyerOffers(r)
    local offer = offers[buyerIdx or 1] or offers[1]
    if not offer then return false, "暂无买家" end

    removeRoughFromWarehouse(r)
    Store.DepositHaulToWarehouse()
    Economy.AddMoney(offer.price, "转卖原石·" .. offer.client)
    Store.state.stats = Store.state.stats or {}
    Store.state.stats.roughSold = (Store.state.stats.roughSold or 0) + 1
    Store.MarkDirty()
    Store.Flush()

    local trueVal, trueName = M.TrueOpenedValue(r)
    local sold = offer.price
    local delta = sold - trueVal
    local verdict = "fair"
    local badge = "稳妥落袋"
    local summary = string.format("实开约%s元 · 持平", fmtCoins(trueVal))
    if sold >= trueVal * 1.18 then
        verdict = "win"
        badge = "慧眼止损"
        summary = string.format("自开仅%s元 · 赚%s", fmtCoins(trueVal), fmtCoins(delta))
    elseif trueVal >= sold * 1.35 then
        verdict = "miss"
        badge = "错失大货"
        summary = string.format("%s值%s元 · 亏%s", trueName, fmtCoins(trueVal), fmtCoins(-delta))
    end

    return true, {
        soldPrice = sold,
        buyer = offer,
        trueVal = trueVal,
        trueName = trueName,
        delta = delta,
        verdict = verdict,
        badge = badge,
        summary = summary,
        glowRgb = Pack.RoughGlowRgb(r) or { 0.85, 0.72, 0.36 },
        sprite = Pack.RoughSprite(r),
    }
end

return M
