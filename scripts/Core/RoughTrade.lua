-- 相石打灯看皮估价、行家公道报价、防倒卖锁价与当场解石情绪揭晓
local Config = require("Config")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local MetalData = require("Data/MetalData")
local Judge = require("Core/Judge")
local Achievements = require("Core/Achievements")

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
    kimberlite = "角砾 · 金刚石母岩",
}

local BUYER_POOL = {
    {
        id = "jade_boss",
        client = "南市玉器行",
        role = "玉石行东",
        portrait = "Textures/Clients/jade_boss.png",
        loLine = "皮面平平，稳价收一块",
        hiLine = "这皮相我看得准",
        style = "steady",
    },
    {
        id = "collector",
        client = "城东藏家",
        role = "稀珍藏家",
        portrait = "Textures/Clients/eastern_collector.png",
        loLine = "蒙头拼个内里造化",
        hiLine = "这表现敢往上加价",
        style = "bold",
    },
    {
        id = "silver_boss",
        client = "街口银楼",
        role = "金银行东",
        portrait = "Textures/Clients/silver_merchant.png",
        loLine = "按外相市价现结",
        hiLine = "带窗见绿我就多出",
        style = "steady",
    },
    {
        id = "tea_scholar",
        client = "茶馆雅客",
        role = "鉴藏名士",
        portrait = "Textures/Clients/tea_scholar.png",
        loLine = "拿回去亲自慢慢解",
        hiLine = "打灯看着水头足，加收",
        style = "bold",
    },
    {
        id = "embroidery_lady",
        client = "林家绣楼",
        role = "定制东家",
        portrait = "Textures/Clients/embroidery_lady.png",
        loLine = "看着勉强，按普通料收",
        hiLine = "底色透润，我高价收了",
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

local function countShallowCracks(r)
    local cr = JadeData.CracksOf(r) or {}
    local shallow = 0
    for _, c in ipairs(cr) do
        if type(c) == "table" and c.deep ~= true then
            shallow = shallow + 1
        end
    end
    return shallow
end

function M.ExteriorMarketVal(r)
    if not r then return 0 end
    Pack.EnsureShape(r)
    local cat = Pack.CategoryOf(r)
    if cat == "jade" then
        local base = JadeData.EstimateRoughAsk(r, 1.0)
        local sc = countShallowCracks(r)
        local scMul = (sc == 0 and 1.00) or (sc == 1 and 0.84) or 0.70
        return max(200, Config.RoundPrice(base * scMul))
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
M.BlindMarketVal = M.ExteriorMarketVal

function M.TrueOpenedValue(r)
    if not r then return 0, "空料", "未成料", { cat = "empty" } end
    Pack.EnsureShape(r)
    local cat = Pack.CategoryOf(r)
    if cat == "jade" then
        local st = r.stone or "jade"
        local z = tonumber(r.zhong) or 0.35
        local c = tonumber(r.colorAmt) or 0.25
        local cot = (r.J and tonumber(r.J.cotton)) or tonumber(r.cotton) or 0.18
        local dirt = (r.J and tonumber(r.J.dirt)) or tonumber(r.dirt) or 0.0
        local moss = (r.J and tonumber(r.J.moss)) or tonumber(r.moss) or 0.0
        local cr = JadeData.CracksOf(r) or {}
        local crackScore = 0
        for _, one in ipairs(cr) do
            crackScore = crackScore + ((one.kind == "major") and 1.15 or 0.75)
        end
        local crackHits = (#cr > 0) and max(1, floor(crackScore + 0.3)) or 0
        local defectPen = max(0.56, 1.0 - dirt * 0.22 - moss * 0.16)
        local val = JadeData.EstimateWindowMarketVal(r, z, c, cot, crackHits) * defectPen
        local zw = JadeData.ZhongWord(z, st)
        local sn = JadeData.StoneName(st)
        local shift = JadeData.CoreShiftInfo(r)
        local parts = {}
        if shift.label then parts[#parts + 1] = shift.label end
        if #cr >= 2 then
            parts[#parts + 1] = string.format("内藏%d裂", #cr)
        elseif #cr == 1 then
            parts[#parts + 1] = "含1裂"
        elseif cot >= 0.34 or dirt >= 0.35 then
            parts[#parts + 1] = "棉重带脏"
        elseif #cr == 0 and cot <= 0.14 and z >= 0.65 then
            parts[#parts + 1] = "肉净无裂"
        end
        local cutNote = (#parts > 0) and table.concat(parts, "·") or "成色平平"
        return max(80, Config.RoundPrice(val)), zw .. sn, cutNote, {
            cat = "jade",
            stone = st,
            zhong = z,
            hue = r.hue or "green",
            colorAmt = c,
            cotton = cot,
            dirt = dirt,
            moss = moss,
            cracks = #cr,
            phenom = r.phenom,
        }
    elseif cat == "crystal" then
        local sp = Species.SPECIES[r.species or "amethyst"] or Species.SPECIES.amethyst
        local ct = max(0.20, (tonumber(r.roughCt) or 1.0) * 0.45)
        local val = Judge.EstimatePlanValue(r, "round", ct, r.crackInside == true)
        local note = r.phenom and "光学异象显色" or (r.crackInside and "内含暗裂" or ((tonumber(r.clarity) or 0.2) > 0.40 and "棉絮偏重" or "晶透净洁"))
        return max(120, Config.RoundPrice(val)), string.format("%s %.1fct", sp.name, ct), note, {
            cat = "crystal",
            species = r.species or "amethyst",
            sat = r.sat or 0.7,
            clarity = r.clarity or 0.2,
            phenom = r.phenom or r.rare,
            crackInside = r.crackInside == true,
        }
    elseif cat == "ore" then
        local pts = MetalData.RefineYieldPts(r)
        local ot = (r.oreType == "silver") and "silver" or "gold"
        local ingotVal = MetalData.ShopPrice(ot) * 0.85
        local fee = MetalData.RefineFee(r)
        local val = max(40, Config.RoundPrice((pts / (MetalData.DUST_PER_INGOT or 100)) * ingotVal - fee))
        local tier = MetalData.OrePurityTier(r.purity)
        return val, string.format("%s%s", tier.name, ot == "silver" and "银矿" or "金矿"),
            string.format("火炼实出 %d 精点", pts), {
                cat = "ore",
                oreType = ot,
                purity = tonumber(r.purity) or 0.5,
            }
    elseif cat == "curio" then
        return max(500, tonumber(r.sellVal) or 2000), r.name or "天然奇物", "完整奇珍", { cat = "curio" }
    end
    local sp = Species.SPECIES[r.species or "amethyst"] or Species.SPECIES.amethyst
    local sh = Pack.Shape3D(r.shapeId)
    local sz = tonumber(r.size) or 0.72
    local cs = sh.cryScale or 0.90
    local estRoughCt = max(0.35, (sz ^ 3) * (cs ^ 3) * 1.45 * ((sp.density or 3.0) / 3.0) * (tonumber(r.caratMul) or 1.0))
    local cutCt = estRoughCt * 0.42
    local est = Judge.EstimatePlanValue(r, "round", cutCt, r.crackInside == true)
    local val = max(80, Config.RoundPrice(est * 0.78))
    local note = r.phenom and "异象名晶现世" or (r.crackInside and "围岩震裂晶心" or ((tonumber(r.clarity) or 0.25) > 0.42 and "杂绵较重" or "晶体尚可"))
    return val, string.format("%s %.1fct", sp.name, cutCt), note, {
        cat = "gem",
        species = r.species or "amethyst",
        sat = r.sat or 0.7,
        clarity = r.clarity or 0.25,
        phenom = r.phenom or r.rare,
        crackInside = r.crackInside == true,
    }
end

function M.InspectInfo(r)
    if not r then return nil end
    Pack.EnsureShape(r)
    local cat = Pack.CategoryOf(r)
    local label = Pack.DisplayLabel(r)
    local extVal = M.ExteriorMarketVal(r)
    local hasWin = (r.form == "window" or r.form == "bright" or (type(r.preWindows) == "table" and #r.preWindows > 0))
    local shallowCracks = (cat == "jade") and countShallowCracks(r) or 0

    local family, colorHint, physHint
    if cat == "jade" then
        local orig = JadeData.ORIGINS[r.originId or "xinchang"] or JadeData.ORIGINS.xinchang
        local rind = (JadeData.RINDS[r.rind] and JadeData.RINDS[r.rind].name) or "沙皮"
        local prefix = (r.stone == "jade") and orig.name or (r.originName or JadeData.StoneName(r.stone))
        family = prefix .. " · " .. rind
        if hasWin then
            local hDef = JadeData.HUES and JadeData.HUES[r.hue or "green"]
            local zw = JadeData.ZhongWord(JadeData.SurfaceZhong(r), r.stone)
            colorHint = string.format("窗口打灯：见%s · %s", zw, (hDef and hDef.name) or "绿")
        elseif r.songhua and r.mang then
            colorHint = "皮相打灯：见松花伴莽带"
        elseif r.songhua then
            colorHint = "皮相打灯：表皮散见松花"
        elseif r.mang then
            colorHint = "皮相打灯：隐见细密莽带"
        else
            colorHint = "皮相打灯：全皮紧致难透光"
        end
        physHint = (shallowCracks >= 1)
            and string.format("皮见 %d 道浅裂 · 深裂未明", shallowCracks)
            or "皮面无明裂 · 内部切后方知"
    elseif cat == "ore" then
        family = r.veinName or ((r.oreType == "silver") and "原生银矿脉" or "原生金矿脉")
        colorHint = (r.clue or "含脉原矿") .. " · 纯度须火炼"
        physHint = string.format("矿重 %s · 可直售或自炼", Pack.FormatWeight(Pack.OreWeightG(r)))
    elseif cat == "crystal" then
        local sp = Species.SPECIES[r.species or "amethyst"] or Species.SPECIES.amethyst
        family = "已剥原晶 · " .. sp.name
        colorHint = string.format("体色：%s", Judge.ColorWord(r.species or "amethyst", r.sat or 0.5))
        physHint = string.format("%.2fct · 硬度%.1f", tonumber(r.roughCt) or 1.0, sp.hardness or 7.0)
    else
        family = MATRIX_FAMILY[r.matrix] or "围岩共生矿脉"
        colorHint = "强光微露晶影 · 内质未明"
        physHint = string.format("%d格围岩包壳 · 剥后知纯裂", Pack.RoughCells(r))
    end

    return {
        cat = cat,
        label = label,
        family = family,
        colorHint = colorHint,
        physHint = physHint,
        hasWin = hasWin,
        shallowCracks = shallowCracks,
        extVal = extVal,
        blindVal = extVal,
    }
end
M.AppraiseInfo = M.InspectInfo

function M.ShortClue(r)
    local info = M.InspectInfo(r)
    return info and info.colorHint or ""
end

function M.BuildBuyerOffers(r)
    if not r then return {} end
    local info = M.InspectInfo(r)
    local extVal = info.extVal
    local day = (Store.state and Store.state.day) or 1
    local rng = makeRng(hashSeed(r, day * 37 + 11))

    local idx1 = floor(rng() * #BUYER_POOL) + 1
    local idx2 = ((idx1 + floor(rng() * (#BUYER_POOL - 1))) % #BUYER_POOL) + 1
    local b1 = BUYER_POOL[idx1] or BUYER_POOL[1]
    local b2 = BUYER_POOL[idx2] or BUYER_POOL[2]

    local m1 = 0.86 + rng() * 0.16
    local m2 = 0.76 + rng() * 0.44
    local p1 = max(40, Config.RoundPrice(extVal * m1))
    local p2 = max(40, Config.RoundPrice(extVal * m2))

    -- 仅对刚拍回未动过的全皮原石做防套利折价封顶；玩家自己擦过窗/剥过皮则按真实外相成交
    local paid = tonumber(r.costPaid) or 0
    local playerWorked = (r.playerWindowed == true) or (r.preStripped == true)
    if paid > 0 and not playerWorked then
        p1 = min(p1, max(40, floor(paid * 0.82)))
        p2 = min(p2, max(40, floor(paid * 0.90)))
    end

    local function pickLine(b, pr)
        if info.shallowCracks >= 1 and pr < extVal * 0.98 then
            return "皮见浅裂，得压点价"
        end
        if info.hasWin and pr >= extVal * 1.02 then
            return "窗口水头不错，我高收"
        end
        return (pr >= extVal * 1.04) and b.hiLine or b.loLine
    end

    return {
        {
            idx = 1,
            client = b1.client,
            role = b1.role,
            portrait = b1.portrait,
            style = b1.style,
            line = pickLine(b1, p1),
            price = p1,
        },
        {
            idx = 2,
            client = b2.client,
            role = b2.role,
            portrait = b2.portrait,
            style = b2.style,
            line = pickLine(b2, p2),
            price = p2,
        },
    }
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
    local cost = floor(tonumber(r.boughtPrice) or 0)
    local netProfit = max(0, floor((tonumber(offer.price) or 0) - cost))
    Achievements.CheckRoughSale(offer.price, netProfit)
    Store.MarkDirty()
    Store.Flush()

    local trueVal, trueName, cutNote, cutSpec = M.TrueOpenedValue(r)
    local sold = offer.price
    local delta = sold - trueVal
    local ratio = trueVal / max(1, sold)
    local verdict = "fair"
    local badge = "稳妥落袋"
    local npcMoodTag = "点头称善"
    local npcMoodLine = "成色地道，价钱公道，双赢！"
    local summary = ""

    if ratio >= 1.80 then
        verdict = "miss"
        badge = "错失大货"
        npcMoodTag = "狂喜拍案"
        npcMoodLine = string.format("哈哈！出了%s，今儿捡大漏了！", trueName)
        summary = string.format("少赚 %s元 · 买家赚翻", fmtCoins(-delta))
    elseif ratio >= 1.25 then
        verdict = "slight_miss"
        badge = "略亏一筹"
        npcMoodTag = "暗自得意"
        npcMoodLine = string.format("稳赚！竟出了%s，好眼力！", trueName)
        summary = string.format("少卖约 %s元", fmtCoins(-delta))
    elseif ratio < 0.50 then
        verdict = "big_win"
        badge = "神机止损"
        npcMoodTag = "捶胸顿足"
        npcMoodLine = string.format("栽了！%s，亏麻了！", cutNote or "内里崩裂")
        summary = string.format("成功止损净赚 +%s元", fmtCoins(delta))
    elseif ratio < 0.82 then
        verdict = "win"
        badge = "慧眼止损"
        npcMoodTag = "连连叹气"
        npcMoodLine = string.format("失算！%s，替你接盘了。", cutNote or "内质偏薄")
        summary = string.format("避坑止损 +%s元", fmtCoins(delta))
    else
        summary = (delta >= 0)
            and string.format("多赚 +%s元 · 见好就收", fmtCoins(delta))
            or string.format("实亏 %s元 · 基本持平", fmtCoins(-delta))
    end

    return true, {
        soldPrice = sold,
        buyer = offer,
        trueVal = trueVal,
        trueName = trueName,
        cutNote = cutNote,
        cutSpec = cutSpec,
        npcMoodTag = npcMoodTag,
        npcMoodLine = npcMoodLine,
        delta = delta,
        verdict = verdict,
        badge = badge,
        summary = summary,
        glowRgb = Pack.RoughGlowRgb(r) or { 0.85, 0.72, 0.36 },
        sprite = Pack.RoughSprite(r),
    }
end

return M
