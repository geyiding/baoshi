-- 相石打灯看皮估价、行家公道报价、防倒卖锁价与当场解石情绪揭晓
local Config = require("Config")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local MetalData = require("Data/MetalData")
local MultiData = require("Data/MultiData")
local BeadData = require("Data/BeadData")
local CertData = require("Data/CertData")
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
        physHint = string.format("%d格围岩包壳 · 剥后知纯裂", floor(Pack.RoughCells(r)))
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

local function buybackEpoch()
    local st = Store and Store.state
    local day = (st and tonumber(st.day)) or 1
    if st and tonumber(st.buybackRefreshDay) == day then
        return math.max(0, math.floor(tonumber(st.buybackRefreshEpoch) or 0))
    end
    return 0
end

function M.CanFreeRefreshBuyback()
    local st = Store and Store.state
    if not st then return true end
    local day = math.max(1, math.floor(tonumber(st.day) or 1))
    if math.floor(tonumber(st.buybackRefreshDay) or 0) ~= day then
        return true
    end
    return (math.floor(tonumber(st.buybackRefreshEpoch) or 0) < 1)
end

function M.UseFreeRefreshBuyback()
    local st = Store and Store.state
    if not st then return false end
    local day = math.max(1, math.floor(tonumber(st.day) or 1))
    if math.floor(tonumber(st.buybackRefreshDay) or 0) ~= day then
        st.buybackRefreshDay = day
        st.buybackRefreshEpoch = 1
        Store.MarkDirty()
        return true
    end
    local ep = math.floor(tonumber(st.buybackRefreshEpoch) or 0)
    if ep >= 1 then return false end
    st.buybackRefreshEpoch = ep + 1
    Store.MarkDirty()
    return true
end

function M.BuildBuyerOffers(r)
    if not r then return {} end
    local info = M.InspectInfo(r)
    local extVal = info.extVal
    local day = (Store.state and Store.state.day) or 1
    local ep = buybackEpoch()
    local rng = makeRng(hashSeed(r, day * 37 + ep * 101 + 11))

    local idx1 = floor(rng() * #BUYER_POOL) + 1
    local idx2 = ((idx1 + floor(rng() * (#BUYER_POOL - 1))) % #BUYER_POOL) + 1
    local b1 = BUYER_POOL[idx1] or BUYER_POOL[1]
    local b2 = BUYER_POOL[idx2] or BUYER_POOL[2]

    -- 原石直卖略低于精工切出，但保留皮相博弈涨跌波动；玩家自擦过窗/剥皮按真实外相成交
    local m1 = 0.64 + rng() * 0.16
    local m2 = 0.56 + rng() * 0.36
    local p1 = max(40, Config.RoundPrice(extVal * m1))
    local p2 = max(40, Config.RoundPrice(extVal * m2))

    -- 仅对刚拍回未动过的全皮原石做防套利折价封顶；玩家自己擦过窗/剥过皮则按真实外相成交
    local paid = tonumber(r.costPaid) or 0
    local playerWorked = (r.playerWindowed == true) or (r.preStripped == true)
    if paid > 0 and not playerWorked then
        p1 = min(p1, max(40, floor(paid * 0.72)))
        p2 = min(p2, max(40, floor(paid * 0.78)))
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

-- ---------------------------------------------------------------------------
-- 坊市统一「收购」：支持 成品 / 半料 / 原石 / 杂料 全品类，难以预判但均价远低于委托
-- ---------------------------------------------------------------------------
local BUYBACK_BUYERS = {
    {
        id = "bb_expert",
        client = "南市老行家",
        role = "鹰眼行家",
        archetype = "expert",
        portrait = "Textures/Clients/jade_boss.png",
        cleanLine = "看透成色，按批发收",
        flawLine = "带瑕压价，行内底价",
        fakeLine = "一眼处理货只给工本",
    },
    {
        id = "bb_lowball",
        client = "街口典当",
        role = "压价快收",
        archetype = "lowball",
        portrait = "Textures/Clients/silver_merchant.png",
        cleanLine = "急变现就这价，不二",
        flawLine = "毛病不少，折价现结",
        fakeLine = "不对路，只低价收",
    },
    {
        id = "bb_normal_tea",
        client = "茶馆雅客",
        role = "随缘藏家",
        archetype = "normal",
        portrait = "Textures/Clients/tea_scholar.png",
        cleanLine = "眼缘不错，实在价",
        flawLine = "略有小疵，收着玩",
        fakeLine = "灯下看着挺润，收",
    },
    {
        id = "bb_normal_lin",
        client = "林家绣楼",
        role = "熟客东家",
        archetype = "normal",
        portrait = "Textures/Clients/embroidery_lady.png",
        cleanLine = "看着顺眼，现结价",
        flawLine = "质地一般，日常价收",
        fakeLine = "花色合意，我收了",
    },
    {
        id = "bb_whale",
        client = "城东阔少",
        role = "豪气买家",
        archetype = "whale",
        portrait = "Textures/Clients/eastern_collector.png",
        cleanLine = "真气派！高价拿下",
        flawLine = "看着气派，照样高收",
        fakeLine = "亮堂气派！高价收",
    },
}

local function assetUidKey(asset)
    if type(asset) ~= "table" then return "asset" end
    local k = asset.kind or "item"
    if asset.piece then return k .. ":" .. tostring(asset.piece.id or asset.piece.seed or "p") end
    if asset.slab then return k .. ":" .. tostring(asset.slab.id or "s") end
    if asset.looseGem then return k .. ":" .. tostring(asset.looseGem.id or "lg") end
    if asset.rough then return k .. ":" .. tostring(asset.rough.id or asset.rough.seed or "r") end
    if asset.ore then return k .. ":" .. tostring(asset.ore.id or asset.ore.seed or "o") end
    return k .. ":" .. tostring(asset.metalKey or asset.beadId or asset.cordId or asset.species or asset.accId or "x")
end

local function pieceHasFlaw(p)
    if type(p) ~= "table" then return false end
    if p.cracked or p.crackInside or p.craftFlaw or (tonumber(p.grade) or 2) <= 1 then
        return true
    end
    local cert = type(p.cert) == "table" and p.cert or nil
    if cert and cert.authentic == false then return true end
    return false
end

local function isHiddenFakePiece(p)
    if type(p) ~= "table" then return false end
    local tr = p.treat
    if type(tr) == "table" and tr.level == "处理" and not tr.known then
        return true
    end
    return false
end

function M.AssetBaseValue(asset)
    if type(asset) ~= "table" then return nil end
    local k = asset.kind
    if k == "rough" and asset.rough then
        local info = M.InspectInfo(asset.rough)
        return {
            kind = "rough",
            label = info.label,
            family = info.family,
            colorHint = info.colorHint,
            physHint = info.physHint,
            baseVal = max(60, floor(info.extVal or 200)),
            shopCap = ((tonumber(asset.rough.costPaid) or 0) > 0 and not asset.rough.playerWindowed and not asset.rough.preStripped)
                and max(40, floor(asset.rough.costPaid * 0.72)) or nil,
            hasFlaw = (info.shallowCracks or 0) >= 1,
            isFake = false,
            isKnownFake = false,
        }
    elseif k == "piece" and asset.piece then
        local p = asset.piece
        local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
        local hasCert = type(p.cert) == "table"
        local isKnownFake = hasCert and p.cert.authentic == false
        local isHiddenFake = isHiddenFakePiece(p)
        local hasFlaw = pieceHasFlaw(p)
        local baseVal = max(40, floor(tonumber(p.price) or 100))
        local boughtP = (p.bought and tonumber(p.bought.price)) or tonumber(p.costPaid) or 0
        local shopCap = (boughtP > 0) and max(30, floor(boughtP * 0.68)) or nil
        local statusTxt = Store.IsInCabinet(p) and ("展柜第" .. tostring(p.slot or 1) .. "位") or "库存藏品"
        return {
            kind = "piece",
            label = p.name or "珠宝成件",
            family = string.format("%s · %s", g.name, statusTxt),
            colorHint = string.format("当前估价：%s元", fmtCoins(baseVal)),
            physHint = isKnownFake and "已检出处理货 · 行内压价" or (hasCert and "带权威证 · 成色明确" or "未出证书 · 买家凭眼力出价"),
            baseVal = baseVal,
            shopCap = shopCap,
            hasFlaw = hasFlaw,
            isFake = isHiddenFake or isKnownFake,
            isKnownFake = isKnownFake,
        }
    elseif k == "slab" and asset.slab then
        local sl = asset.slab
        local r = sl.rough or {}
        local zw = JadeData.ZhongWord(r.zhong or 0.6, r.stone)
        local sn = JadeData.StoneName(r.stone)
        local bv = max(120, floor(tonumber(sl.bestVal) or JadeData.EstimateWindowMarketVal(r, r.zhong or 0.5, r.colorAmt or 0.3, r.cotton or 0.2, 0)))
        local crN = #(JadeData.CracksOf(r) or {})
        return {
            kind = "slab",
            label = string.format("%s%s切料", zw, sn),
            family = "半料 · 待取件片料",
            colorHint = string.format("参考坯价：%s元", fmtCoins(bv)),
            physHint = crN > 0 and string.format("片面含%d道裂 · 可整片出手", floor(crN)) or "可留待取件或整片出手",
            baseVal = bv,
            shopCap = nil,
            hasFlaw = crN > 0,
            isFake = false,
            isKnownFake = false,
        }
    elseif k == "loose_gem" and asset.looseGem then
        local lg = asset.looseGem
        local sp = Species.SPECIES[(lg.rough and lg.rough.species) or "ruby"]
        local bv = max(120, floor(tonumber(lg.val) or 400))
        return {
            kind = "loose_gem",
            label = string.format("%s裸石 · %.2fct", (sp and sp.name) or "彩宝", tonumber(lg.carat) or 0),
            family = "半料 · 已切刻面裸石",
            colorHint = string.format("裸石估价：%s元", fmtCoins(bv)),
            physHint = (lg.crackInside or lg.craftFlaw) and "内含暗裂 · 买家按瑕还价" or "尚未镶嵌 · 现结变现",
            baseVal = bv,
            shopCap = nil,
            hasFlaw = (lg.crackInside == true or lg.craftFlaw == true),
            isFake = false,
            isKnownFake = false,
        }
    elseif k == "ingot" and asset.metalKey then
        local def = MetalData.IngotDef(asset.metalKey)
        local shopP = MetalData.ShopPrice(asset.metalKey)
        return {
            kind = "ingot",
            label = def.name,
            family = string.format("贵金属 · %s", def.purity or "足金足银"),
            colorHint = string.format("料行市价：%s元/锭", fmtCoins(shopP)),
            physHint = "出1锭 · 按行内回收价结算",
            baseVal = max(40, floor(shopP)),
            shopCap = max(30, floor(shopP * 0.68)),
            hasFlaw = false,
            isFake = false,
            isKnownFake = false,
        }
    elseif k == "raw_ore" and asset.ore then
        local o = asset.ore
        local base = max(40, floor(MetalData.OreSellPrice(o)))
        return {
            kind = "raw_ore",
            label = Pack.DisplayLabel(o),
            family = string.format("原矿 · %s", Pack.FormatWeight(Pack.OreWeightG(o))),
            colorHint = string.format("矿石参考：%s元", fmtCoins(base)),
            physHint = "按含金银估值现结",
            baseVal = base,
            shopCap = nil,
            hasFlaw = false,
            isFake = false,
            isKnownFake = false,
        }
    elseif k == "bead" and asset.bead then
        local b = asset.bead
        local qty = max(1, min(6, floor(tonumber(b.qty) or 1)))
        local uVal = max(40, floor(tonumber(b.unitVal) or tonumber(b.unitPrice) or 120))
        local base = max(60, uVal * qty)
        return {
            kind = "bead",
            label = string.format("%s ×%d颗", b.name or "手串散珠", qty),
            family = "手串散珠 · 批量出手",
            colorHint = string.format("配珠参考：%s元", fmtCoins(base)),
            physHint = string.format("本次收购 %d 颗", floor(qty)),
            qty = qty,
            baseVal = base,
            shopCap = max(30, floor(base * 0.68)),
            hasFlaw = false,
            isFake = false,
            isKnownFake = false,
        }
    elseif k == "cord" and asset.cordId then
        local cdef = BeadData.CordDef(asset.cordId)
        local base = max(40, floor(tonumber(cdef and cdef.price) or 180))
        return {
            kind = "cord",
            label = cdef and cdef.name or "编绳",
            family = "配饰耗材 · 手串编绳",
            colorHint = string.format("市购参考：%s元", fmtCoins(base)),
            physHint = "按辅料折价回收 1 条",
            baseVal = base,
            shopCap = max(25, floor(base * 0.68)),
            hasFlaw = false,
            isFake = false,
            isKnownFake = false,
        }
    elseif k == "melee" and asset.species then
        local cnt = MultiData.Count(Store.state, asset.species)
        local qty = max(1, min(MultiData.PACK or 12, cnt))
        local base = max(40, floor(MultiData.UnitCost(asset.species) * qty))
        local spName = MultiData.SHORT[asset.species] or asset.species
        return {
            kind = "melee",
            label = string.format("%s配石 ×%d颗", spName, qty),
            family = "微镶配石 · 碎石辅料",
            colorHint = string.format("配石参考：%s元", fmtCoins(base)),
            physHint = string.format("本次回收 %d 颗", floor(qty)),
            qty = qty,
            baseVal = base,
            shopCap = max(25, floor(base * 0.68)),
            hasFlaw = false,
            isFake = false,
            isKnownFake = false,
        }
    elseif k == "accessory" and asset.accId then
        local def = MultiData.AccessoryDef(asset.accId)
        local base = max(200, floor(tonumber(def and def.price) or 3500))
        return {
            kind = "accessory",
            label = def and def.name or "高定辅料",
            family = "高定镶饰配件",
            colorHint = string.format("市购参考：%s元", fmtCoins(base)),
            physHint = "按配件回收 1 件",
            baseVal = base,
            shopCap = max(100, floor(base * 0.68)),
            hasFlaw = false,
            isFake = false,
            isKnownFake = false,
        }
    end
    return nil
end

function M.BuildAssetOffers(asset)
    if type(asset) ~= "table" then return {} end
    if asset.kind == "rough" and asset.rough then
        return M.BuildBuyerOffers(asset.rough)
    end
    local info = M.AssetBaseValue(asset)
    if not info then return {} end

    local day = (Store.state and Store.state.day) or 1
    local ep = buybackEpoch()
    local uid = assetUidKey(asset)
    local h = 17
    for i = 1, #uid do
        h = (h * 131 + string.byte(uid, i)) % 2147483647
    end
    local rng = makeRng((h + day * 7919 + ep * 104729) % 2147483647)

    local picked = {}
    local usedIdx = {}
    local hasWhale = false
    for slot = 1, 2 do
        local bIdx
        if (not hasWhale) and (not info.shopCap) and (not info.isKnownFake) and rng() < 0.11 then
            bIdx = 5 -- 稀有的豪气阔少，盲收溢价仅限非市购且未出伪证之品
            hasWhale = true
        else
            repeat
                bIdx = floor(rng() * 4) + 1
            until not usedIdx[bIdx]
        end
        usedIdx[bIdx] = true
        local b = BUYBACK_BUYERS[bIdx] or BUYBACK_BUYERS[1]
        local mul, line
        if info.isKnownFake then
            mul = 0.10 + rng() * 0.10
            line = b.fakeLine
        elseif b.archetype == "whale" then
            if info.isFake then
                mul = 0.62 + rng() * 0.22
                line = b.fakeLine
            elseif info.hasFlaw then
                mul = 0.72 + rng() * 0.22
                line = b.flawLine
            else
                mul = 0.86 + rng() * 0.24
                line = b.cleanLine
            end
        elseif b.archetype == "expert" then
            if info.isFake then
                mul = 0.12 + rng() * 0.10
                line = b.fakeLine
            elseif info.hasFlaw then
                mul = 0.28 + rng() * 0.14
                line = b.flawLine
            else
                mul = 0.42 + rng() * 0.14
                line = b.cleanLine
            end
        elseif b.archetype == "lowball" then
            if info.isFake then
                mul = 0.18 + rng() * 0.12
                line = b.fakeLine
            else
                mul = 0.34 + rng() * 0.14
                line = info.hasFlaw and b.flawLine or b.cleanLine
            end
        else
            if info.isFake then
                mul = 0.36 + rng() * 0.18
                line = b.fakeLine
            elseif info.hasFlaw then
                mul = 0.40 + rng() * 0.14
                line = b.flawLine
            else
                mul = 0.46 + rng() * 0.20
                line = b.cleanLine
            end
        end

        local pr = max(25, Config.RoundPrice(info.baseVal * mul))
        if info.shopCap then
            pr = min(pr, info.shopCap)
        end
        picked[slot] = {
            idx = slot,
            client = b.client,
            role = b.role,
            archetype = b.archetype,
            portrait = b.portrait,
            line = line,
            price = pr,
            ratio = pr / max(1, info.baseVal),
        }
    end
    return picked
end

function M.ExecuteAssetSale(asset, buyerIdx)
    if type(asset) ~= "table" then return false, "无效货品" end
    if asset.kind == "rough" and asset.rough then
        local ok, res = M.ExecuteSale(asset.rough, buyerIdx)
        if ok and res then res.isRoughCut = true end
        return ok, res
    end

    local info = M.AssetBaseValue(asset)
    if not info then return false, "货品信息缺失" end
    local offers = M.BuildAssetOffers(asset)
    local offer = offers[buyerIdx or 1] or offers[1]
    if not offer then return false, "暂无买家" end

    local k = asset.kind
    local removed = false
    if k == "piece" and asset.piece then
        local rem = Store.RemovePiece(asset.piece.id)
        removed = (rem ~= nil)
        if removed then
            Store.state.stats = Store.state.stats or {}
            Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
            Economy.RecordPieceSold(asset.piece, offer.price, "坊市收购")
        end
    elseif k == "slab" and asset.slab then
        removed = (Store.RemoveJadeSlab(asset.slab.id) ~= nil)
    elseif k == "loose_gem" and asset.looseGem then
        removed = (Store.RemoveLooseGem(asset.looseGem.id) ~= nil)
    elseif k == "ingot" and asset.metalKey then
        removed = Store.ConsumeIngot(asset.metalKey, 1)
    elseif k == "raw_ore" and asset.ore then
        removed = (Store.RemoveRawOre(asset.ore.id) ~= nil)
    elseif k == "bead" and asset.bead then
        removed = Store.TakeBeads(asset.bead.id, info.qty or 1)
    elseif k == "cord" and asset.cordId then
        removed = Store.TakeCord(asset.cordId, 1)
    elseif k == "melee" and asset.species then
        removed = MultiData.Take(Store.state, { [asset.species] = info.qty or 1 })
    elseif k == "accessory" and asset.accId then
        local cur = (Store.state and Store.state.accessories and Store.state.accessories[asset.accId]) or 0
        if cur >= 1 then
            Store.AddAccessory(asset.accId, -1)
            removed = true
        end
    end

    if not removed then
        return false, "货品已不在库中"
    end

    Economy.AddMoney(offer.price, "坊市收购·" .. offer.client)
    Store.MarkDirty()
    Store.Flush()

    local sold = offer.price
    local baseVal = info.baseVal
    local delta = sold - baseVal
    local ratio = sold / max(1, baseVal)
    local verdict, badge, moodTag, moodLine, summary

    if ratio >= 0.85 then
        verdict = "big_win"
        badge = "高价套现"
        moodTag = "豪气落槌"
        moodLine = "好东西！银货两讫，交个朋友！"
        summary = string.format("成交 %s元（参考 %s元）", fmtCoins(sold), fmtCoins(baseVal))
    elseif ratio < 0.35 then
        verdict = "miss"
        badge = "折价急售"
        moodTag = "暗自窃喜"
        moodLine = "行内收货就是这个价，多谢让利！"
        summary = string.format("低于参考约 %s元", fmtCoins(max(0, -delta)))
    else
        verdict = "fair"
        badge = "现款落袋"
        moodTag = "爽快成交"
        moodLine = "银货两讫，以后有货尽管拿来。"
        summary = string.format("现结 %s元 · 货款即时到账", fmtCoins(sold))
    end

    return true, {
        isRoughCut = false,
        soldPrice = sold,
        buyer = offer,
        trueVal = baseVal,
        trueName = info.label,
        cutNote = info.family,
        npcMoodTag = moodTag,
        npcMoodLine = moodLine,
        delta = delta,
        verdict = verdict,
        badge = badge,
        summary = summary,
        thumb = asset.thumb,
    }
end

return M
