-- 原石公盘核心逻辑：每日 6 块明码标价原石（摊位挑石、压灯鉴皮、直购后可选带回或公切）
local Config = require("Config")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local JadeData = require("Data/JadeData")
local MineData = require("Data/MineData")
local Rough = require("Gem/Rough")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local Judge = require("Core/Judge")
local Boulder = require("Jade/Boulder")

local M = {}

local floor, max, min = math.floor, math.max, math.min

local function buildLotFromRough(idx, title, originName, buzz, rough, price, archetype, minPrice)
    rough.originName = originName
    Pack.InitRoughShape(rough)
    local p = max(minPrice or 1000, Config.RoundPrice(price))
    return {
        idx = idx,
        title = title,
        originName = originName,
        buzz = buzz or "场口好料",
        archetype = archetype,
        price = p,
        reserve = p,
        sold = false,
        wonByPlayer = false,
        disposed = false,
        rough = rough,
    }
end

function M.EnsureSession(day)
    day = day or (Store.state and Store.state.day) or 1
    local cur = Store.state.pubAuction
    if type(cur) == "table" and cur.version == 10 and cur.day == day and type(cur.lots) == "table" and #cur.lots >= 6 and cur.lampSecLeft ~= nil then
        return cur
    end

    local fame = (Store.state and Store.state.fame) or 0
    local sh = Store.GetMineShaft and Store.GetMineShaft("local_pit") or (Store.state and Store.state.mineShaft)
    local deepM = max((sh and sh.totalM) or 0, (Store.state and Store.state.stats and Store.state.stats.deepestM) or 0)
    local rng = Judge.Rng((day * 887 + fame * 13 + 73) & 0xFFFFFFFF)
    for _ = 1, 4 do rng() end

    local isGrand = (day % 7) == 0
    local lots = {}

    -- #1 合并原「毛料早市」亲民练手料（含破产0元兜底；付费料同样遵循高风险切开亏多赢少）
    if (Store.state.money or 0) < 600 and #(Store.state.warehouse or {}) == 0 and #(Store.state.haul or {}) == 0 then
        local rescue = JadeData.MakeJadeRough(day * 43 + 7, {
            stone = "jade", originId = "xinchang", zhong = 0.44, hue = "green", colorAmt = 0.36,
            form = "window",
        })
        rescue.preWindows = { Boulder.PickBestWindow(rescue, 0.22) }
        rescue.ask = 0
        rescue.rescue = true
        lots[1] = buildLotFromRough(1, "学徒试手料", "新场口", "免费救济", rescue, 0, "windowed", 0)
    elseif rng() < 0.45 then
        local nonJade = (fame < 20 and deepM < 25) and { "lapis", "nanhong" } or { "lapis", "nanhong", "hetian" }
        local nonJadeOrig = { lapis = "青金原石", nanhong = "南红联合料", hetian = "和田山流水" }
        local st = nonJade[floor(rng() * #nonJade) + 1]
        local roll1 = rng()
        local r1 = JadeData.MakeJadeRough(day * 977 + 150, {
            stone = st, stoneTier = "entry", originName = nonJadeOrig[st], form = "raw",
            zhong = roll1 < 0.50 and (0.14 + rng() * 0.14) or (roll1 < 0.78 and (0.46 + rng() * 0.16) or (0.64 + rng() * 0.16)),
            surfaceZhong = roll1 < 0.50 and (0.34 + rng() * 0.14) or nil,
            colorAmt = roll1 < 0.50 and (0.14 + rng() * 0.16) or (0.44 + rng() * 0.28),
            minCracks = (roll1 < 0.50) and 1 or 0,
            maxCracks = (roll1 >= 0.50) and 0 or 2,
        })
        r1.shapeId = "s2x2"
        JadeData.RepriceRough(r1)
        local p1 = max(650, min(2800, Config.RoundPrice((r1.ask or 1100) * (1.02 + rng() * 0.18))))
        lots[1] = buildLotFromRough(1, nonJadeOrig[st], nonJadeOrig[st], "早市亲民料", r1, p1, "classic", 650)
    else
        local oidPool1 = (fame < 20) and { { "xinchang", 88 }, { "houjiang", 12 } } or { { "xinchang", 70 }, { "houjiang", 30 } }
        local o1Id = JadeData.PickJadeOrigin(rng, oidPool1)
        local o1 = JadeData.OriginDef(o1Id) or JadeData.ORIGINS.xinchang
        local roll1 = rng()
        local hasWin1 = rng() < 0.45
        local r1 = JadeData.MakeJadeRough(day * 101 + 11, {
            stone = "jade", originId = o1Id, form = hasWin1 and "window" or "raw", songhua = (rng() < 0.50),
            zhong = roll1 < 0.50 and (0.14 + rng() * 0.14) or (roll1 < 0.78 and (0.46 + rng() * 0.16) or (0.66 + rng() * 0.16)),
            surfaceZhong = (roll1 < 0.50 and hasWin1) and (0.38 + rng() * 0.14) or nil,
            colorAmt = roll1 < 0.50 and (0.12 + rng() * 0.16) or (0.48 + rng() * 0.28),
            minCracks = (roll1 < 0.50) and 1 or 0,
            maxCracks = (roll1 >= 0.50) and 0 or 2,
        })
        r1.shapeId = "s2x2"
        if r1.form == "window" then
            r1.preWindows = { Boulder.PickBestWindow(r1, 0.24) }
        end
        JadeData.RepriceRough(r1)
        local p1 = max(700, min(2800, Config.RoundPrice((r1.ask or 1400) * (1.02 + rng() * 0.20))))
        lots[1] = buildLotFromRough(1, o1.name .. (r1.form == "window" and "明窗料" or "练手料"), o1.name, "早市亲民料", r1, p1, r1.form == "window" and "windowed" or "classic", 700)
    end

    -- #2/#3 之一：场内冷门暗皮料（52%切垮砖头裂料 / 26%小赚 / 22%内化大涨；定价仅看皮壳不剧透）
    local slIds = { "nanqi", "huika", "mowanji" }
    local slId = slIds[floor(rng() * #slIds) + 1]
    local slOrig = JadeData.OriginDef(slId) or JadeData.ORIGINS.mowanji
    local slRoll = rng()
    local rSl
    if slRoll < 0.52 then
        rSl = JadeData.MakeJadeRough(day * 157 + 29, {
            stone = "jade", originId = slId, form = "raw", songhua = false, mang = false,
            zhong = 0.12 + rng() * 0.16, surfaceZhong = 0.24 + rng() * 0.14,
            colorAmt = 0.10 + rng() * 0.16, cotton = 0.36 + rng() * 0.20, dirt = 0.42, minCracks = 1, phenom = false,
        })
    elseif slRoll < 0.78 then
        rSl = JadeData.MakeJadeRough(day * 157 + 29, {
            stone = "jade", originId = slId, form = "raw", songhua = false, mang = false,
            zhong = 0.58 + rng() * 0.14, surfaceZhong = 0.36 + rng() * 0.14,
            colorAmt = 0.52 + rng() * 0.24, cotton = 0.08, dirt = 0.0, moss = 0.0, maxCracks = 0, phenom = false,
        })
    else
        local zHi = 0.78 + rng() * 0.16
        local cHi = 0.64 + rng() * 0.24
        local ph = (zHi >= 0.84 and cHi >= 0.74 and rng() < 0.30)
            and (rng() < 0.45 and "dragon_stone" or "imperial_green") or false
        rSl = JadeData.MakeJadeRough(day * 157 + 29, {
            stone = "jade", originId = slId, form = "raw", songhua = false, mang = false,
            zhong = zHi, surfaceZhong = 0.44 + rng() * 0.16, colorAmt = cHi, cotton = 0.06, dirt = 0.0, moss = 0.0, maxCracks = 0, phenom = ph,
        })
    end
    rSl.preWindows = nil
    rSl.shapeId = "s2x2"
    JadeData.RepriceRough(rSl)
    local resSl = max(4800, Config.RoundPrice((rSl.ask or 8500) * (0.94 + rng() * 0.18)))
    local lotSleeper = buildLotFromRough(2, slOrig.name .. "暗皮", slOrig.name, "低调暗皮", rSl, resSl, "sleeper")

    -- #2/#3 之一：外显高表现料（64%皮花内垮含裂做局 / 36%表里如一真大涨；表面3D忠实呈现高表现）
    local cueIds = { "huika", "muna", "mowanji" }
    local cueId = cueIds[floor(rng() * #cueIds) + 1]
    local cueOrig = JadeData.OriginDef(cueId) or JadeData.ORIGINS.huika
    local isTrap = rng() < 0.64
    local rCu
    if isTrap then
        rCu = JadeData.MakeJadeRough(day * 211 + 43, {
            stone = "jade", originId = cueId, form = "raw", songhua = true, mang = true,
            zhong = 0.14 + rng() * 0.16, surfaceZhong = 0.60 + rng() * 0.14, colorAmt = 0.18 + rng() * 0.16,
            cotton = 0.42, dirt = 0.52, moss = 0.42, phenom = false,
            cracks = {
                { n = { 0.8987, 0.2197, 0.3795 }, d = 0.24, r = 1.22, kind = "major", deep = false },
                { n = { -0.3511, 0.8225, 0.4514 }, d = -0.22, r = 0.64, kind = "minor", deep = true },
            },
        })
    else
        rCu = JadeData.MakeJadeRough(day * 211 + 43, {
            stone = "jade", originId = cueId, form = "raw", songhua = true, mang = true,
            zhong = 0.72 + rng() * 0.18, surfaceZhong = 0.62 + rng() * 0.14, colorAmt = 0.62 + rng() * 0.26,
            cotton = 0.06, dirt = 0.0, moss = 0.0, maxCracks = 0,
        })
    end
    rCu.preWindows = nil
    rCu.shapeId = "s2x2"
    JadeData.RepriceRough(rCu)
    local rindName = (JadeData.RINDS[rCu.rind] and JadeData.RINDS[rCu.rind].name) or "黄沙皮"
    local resCu = max(13000, Config.RoundPrice((rCu.ask or 16000) * (1.16 + rng() * 0.22)))
    local lotCue = buildLotFromRough(3, "满花" .. rindName .. "料", cueOrig.name, "皮面显花", rCu, resCu, isTrap and "trap" or "hype")

    if rng() < 0.5 then
        lots[2], lots[3] = lotCue, lotSleeper
    else
        lots[2], lots[3] = lotSleeper, lotCue
    end
    lots[2].idx, lots[3].idx = 2, 3

    -- #4 围岩原晶（52%绵杂震裂小晶大亏 / 28%中品小盈 / 20%极品异象暴涨；价格按场口围岩盲定）
    local gemDist = (fame >= 120 or deepM >= 200) and "kimberlite" or ((fame >= 40 or deepM >= 70) and "muzo" or "mogok")
    local gemPool = gemDist == "kimberlite" and { "diamond", "ruby" } or (gemDist == "muzo" and { "emerald", "aquamarine" } or { "ruby", "sapphire" })
    local spk = gemPool[floor(rng() * #gemPool) + 1]
    local r4 = Rough.MakeRough(day * 269 + 59, { force = spk })
    local roll4 = rng()
    if roll4 < 0.52 then
        r4.phenom = nil
        r4.rare = nil
        r4.clarity = 0.46 + rng() * 0.30
        r4.sat = 0.36 + rng() * 0.26
        r4.size = 0.52 + rng() * 0.14
        r4.crackInside = (rng() < 0.48)
    elseif roll4 < 0.80 then
        r4.phenom = nil
        r4.rare = nil
        r4.clarity = 0.08 + rng() * 0.12
        r4.sat = 0.80 + rng() * 0.14
        r4.size = 0.80 + rng() * 0.14
        r4.crackInside = false
    else
        if spk == "ruby" then
            r4.phenom = rng() < 0.55 and "star" or "pigeon_blood"
        elseif spk == "sapphire" then
            r4.phenom = rng() < 0.55 and "star" or "cornflower"
        elseif spk == "emerald" then
            r4.phenom = rng() < 0.55 and "trapiche" or "catseye"
        elseif spk == "aquamarine" then
            r4.phenom = "paraiba"
        else
            r4.phenom = rng() < 0.55 and "fancy_pink" or "fancy_blue"
        end
        r4.clarity = min(0.12, 0.05 + rng() * 0.07)
        r4.sat = 0.90 + rng() * 0.10
        r4.size = 0.86 + rng() * 0.14
        r4.crackInside = false
    end
    r4.shapeId = "s2x2"
    local dObj = MineData.GetDistrict(gemDist)
    local spName = Species.SPECIES[spk] and Species.SPECIES[spk].name or "名贵"
    local res4 = (gemDist == "kimberlite") and (48000 + rng() * 32000) or ((gemDist == "muzo") and (18000 + rng() * 16000) or (16000 + rng() * 14000))
    lots[4] = buildLotFromRough(4, dObj.name .. spName, dObj.name, "原晶毛料", r4, res4, "gem_lot")

    -- #5 特色名石开窗（54%外窗好看内里变种带深裂 / 24%稳赚 / 22%内化大涨）
    local stonePick = rng()
    local roll5 = rng()
    local winOpts = {}
    if roll5 < 0.54 then
        winOpts = { zhong = 0.18 + rng() * 0.16, surfaceZhong = 0.62 + rng() * 0.14, colorAmt = 0.24 + rng() * 0.16, cotton = 0.36, minCracks = 2, phenom = false }
    elseif roll5 < 0.78 then
        winOpts = { zhong = 0.64 + rng() * 0.12, surfaceZhong = 0.56 + rng() * 0.12, colorAmt = 0.54 + rng() * 0.20, cotton = 0.06, dirt = 0.0, moss = 0.0, maxCracks = 0 }
    else
        winOpts = { zhong = 0.78 + rng() * 0.16, surfaceZhong = 0.62 + rng() * 0.12, colorAmt = 0.64 + rng() * 0.24, cotton = 0.05, dirt = 0.0, moss = 0.0, maxCracks = 0 }
    end
    local r5, title5, origin5
    if stonePick < 0.45 then
        winOpts.stone, winOpts.originId, winOpts.form, winOpts.hue = "jade", "muna", "window", "green"
        r5 = JadeData.MakeJadeRough(day * 317 + 71, winOpts)
        if r5.zhong >= 0.62 and rng() < 0.55 then r5.phenom = "snow_cotton" end
        title5, origin5 = "木那飘花料", "帕敢·木那"
    elseif stonePick < 0.75 then
        winOpts.stone, winOpts.form, winOpts.hue = "jixue", "window", "dahong"
        r5 = JadeData.MakeJadeRough(day * 317 + 71, winOpts)
        title5, origin5 = "昌化冻地料", "昌化玉岩山"
    elseif fame >= 120 or deepM >= 220 then
        winOpts.stone, winOpts.form, winOpts.hue = "tianhuang", "window", "juhuang"
        r5 = JadeData.MakeJadeRough(day * 317 + 71, winOpts)
        title5, origin5 = "寿山乌鸦皮", "寿山溪坂坑"
    else
        winOpts.stone, winOpts.form, winOpts.hue = "hetian", "window", "yangzhi"
        r5 = JadeData.MakeJadeRough(day * 317 + 71, winOpts)
        title5, origin5 = "和田籽料窗", "和田玉龙河"
    end
    r5.shapeId = "sL3"
    r5.preWindows = { Boulder.PickBestWindow(r5, 0.22) }
    JadeData.RepriceRough(r5)
    local res5 = max(6800, Config.RoundPrice((r5.ask or 12000) * (1.02 + rng() * 0.16)))
    lots[5] = buildLotFromRough(5, title5, origin5, "精品明窗", r5, res5, "classic")

    -- #6 标王巨料（大块头明窗高货：58%常规 / 52%标王切垮变种深裂 vs 42%~48%真高冰帝王绿）
    local grandGood = isGrand and (rng() < 0.48) or (rng() < 0.42)
    local o6Id = rng() < 0.55 and "mowanji" or "moxisha"
    local o6 = JadeData.OriginDef(o6Id) or JadeData.ORIGINS.mowanji
    local r6
    if grandGood then
        local z6 = 0.80 + rng() * 0.15
        local c6 = 0.66 + rng() * 0.24
        local ph6 = (z6 >= 0.85 and c6 >= 0.72 and rng() < 0.45)
            and (isGrand and "dragon_stone" or (rng() < 0.60 and "imperial_green" or "tricolor")) or false
        r6 = JadeData.MakeJadeRough(day * 401 + 97, {
            stone = "jade", originId = o6Id, form = "bright", songhua = true, mang = true,
            zhong = z6, hue = "green", colorAmt = c6, cotton = 0.05, dirt = 0.0, moss = 0.0, maxCracks = 0,
            phenom = ph6,
        })
    else
        r6 = JadeData.MakeJadeRough(day * 401 + 97, {
            stone = "jade", originId = o6Id, form = "bright", songhua = true, mang = true,
            zhong = 0.20 + rng() * 0.18, surfaceZhong = 0.64 + rng() * 0.14, hue = "green",
            colorAmt = 0.22 + rng() * 0.16, cotton = 0.38, dirt = 0.40,
            minCracks = 2, phenom = false,
        })
    end
    r6.shapeId = "s2x3"
    r6.preWindows = { Boulder.PickBestWindow(r6, 0.28) }
    JadeData.RepriceRough(r6)
    local res6 = max(isGrand and 220000 or 98000, Config.RoundPrice((r6.ask or 110000) * (isGrand and 1.02 or 0.96)))
    lots[6] = buildLotFromRough(6, isGrand and "七日标王巨料" or "压轴大巨料", o6.name, isGrand and "七日镇摊" or "镇摊巨料", r6, res6, "grand")

    local wcCnt = (Store.state and Store.state.curios and min(2, max(0, floor(tonumber(Store.state.curios.water_crystal) or 0)))) or 0
    local bonusSec = wcCnt * 3.0
    local maxLampSec = 14.0 + Config.UpgradeLevel(Store.state, "headlamp") * 4.0 + bonusSec
    local perLotLamp = Config.HasAbility(Store.state, "headlamp")
    if perLotLamp then
        local perSec = 6.0 + bonusSec
        for _, lot in ipairs(lots) do
            lot.lampSecLeft = perSec
        end
        maxLampSec = perSec
    end

    Store.state.pubAuction = {
        version = 10,
        day = day,
        isGrand = isGrand,
        perLotLamp = perLotLamp,
        maxLampSec = maxLampSec,
        lampSecLeft = maxLampSec,
        lots = lots,
    }
    Store.MarkDirty()
    return Store.state.pubAuction
end

function M.IsPerLotLamp(sess)
    sess = sess or M.EnsureSession()
    return sess.perLotLamp == true or Config.HasAbility(Store.state, "headlamp")
end

function M.GetLampLeft(lotIdx)
    local sess = M.EnsureSession()
    if M.IsPerLotLamp(sess) then
        local lot = sess.lots and sess.lots[lotIdx or 1]
        if lot then
            local perMax = tonumber(sess.maxLampSec) or 6.0
            if lot.lampSecLeft == nil then lot.lampSecLeft = perMax end
            return tonumber(lot.lampSecLeft) or 0, perMax
        end
    end
    return tonumber(sess.lampSecLeft) or 0, tonumber(sess.maxLampSec) or 14.0
end

function M.DrainLamp(dt, lotIdx)
    local sess = M.EnsureSession()
    if M.IsPerLotLamp(sess) then
        local lot = sess.lots and sess.lots[lotIdx or 1]
        if lot then
            local perMax = tonumber(sess.maxLampSec) or 6.0
            if lot.lampSecLeft == nil then lot.lampSecLeft = perMax end
            local prev = tonumber(lot.lampSecLeft) or 0
            local nxt = max(0, prev - max(0, tonumber(dt) or 0))
            lot.lampSecLeft = nxt
            if floor(prev * 2) ~= floor(nxt * 2) or (prev > 0 and nxt <= 0) then
                Store.MarkDirty()
            end
            return nxt, nxt > 0.01
        end
    end
    local prev = tonumber(sess.lampSecLeft) or 0
    local nxt = max(0, prev - max(0, tonumber(dt) or 0))
    sess.lampSecLeft = nxt
    if floor(prev * 2) ~= floor(nxt * 2) or (prev > 0 and nxt <= 0) then
        Store.MarkDirty()
    end
    return nxt, nxt > 0.01
end

function M.BuyLot(lotIdx)
    local sess = M.EnsureSession()
    local lot = sess.lots and sess.lots[lotIdx]
    if not lot or not lot.rough then return false, "原石无效" end
    if lot.sold then return false, "该原石已购入" end
    local price = max(0, floor(tonumber(lot.price or lot.reserve) or 0))
    if price > 0 and (Store.state.money or 0) < price then
        return false, string.format("资金不足（需 %s 元）", Config.FmtMoney(price))
    end
    if price > 0 then
        local okPay, err = Economy.SpendMoney(price, "原石公盘：" .. (lot.title or ""))
        if not okPay then return false, err or "资金不足" end
    end
    lot.sold = true
    lot.wonByPlayer = true
    lot.disposed = false
    lot.rough.costPaid = price
    lot.rough.originName = lot.originName
    lot.rough.partner = nil
    lot.rough.fromAuction = true
    lot.rough.hadAuctionWindow = (lot.rough.form == "window" or lot.rough.form == "bright" or (type(lot.rough.preWindows) == "table" and #lot.rough.preWindows > 0))
    lot.rough.auctionWinCount = (type(lot.rough.preWindows) == "table") and #lot.rough.preWindows or 0
    if lot.rough.kind == "jade" then
        Store.RecordMineralCodex("jade:" .. tostring(lot.rough.stone or "jade"), price)
    elseif lot.rough.preStripped and lot.rough.species then
        Store.RecordMineralCodex("gem:" .. tostring(lot.rough.species), price)
    end
    Store.MarkDirty()
    Store.Flush()
    return true, { price = price, lot = lot }
end

function M.MarketItems()
    local mkt = Store.state.market or {}
    local out = {}
    for i, r in ipairs(mkt) do
        local sName = JadeData.StoneName(r.stone)
        local rind = (JadeData.RINDS[r.rind] or JadeData.RINDS.huangsha).name
        local clue = r.rescue and "学徒试手" or (r.songhua and "见松花" or (r.mang and "见皮脉" or "皮壳紧"))
        out[i] = {
            idx = i, rough = r,
            title = r.rescue and "学徒试手料" or ((r.originName or sName) .. " · " .. JadeData.FormLabel(r.form)),
            originName = r.originName or sName,
            buzz = rind .. " · " .. clue,
            reserve = floor(r.ask or 0),
            sold = r.bought == true,
            wonByPlayer = r.bought == true,
            isMarket = true,
        }
    end
    return out
end

function M.GetMarketLamp()
    local mx = 8 + Config.UpgradeLevel(Store.state, "headlamp") * 3
    if (Store.state.marketLampDay or 0) ~= (Store.state.day or 1) or Store.state.marketLamp == nil then
        Store.state.marketLamp = mx
        Store.state.marketLampDay = Store.state.day or 1
    end
    return tonumber(Store.state.marketLamp) or 0, mx
end

function M.DrainMarketLamp(dt)
    local cur = M.GetMarketLamp()
    local nxt = max(0, cur - max(0, tonumber(dt) or 0))
    Store.state.marketLamp = nxt
    return nxt, nxt > 0.01
end

return M
