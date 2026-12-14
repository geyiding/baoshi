-- 原石公盘核心逻辑：每日 6 块公盘毛料（含捡漏暗皮/高价做局料/宝石异象/标王巨料）、强光压灯鉴皮与暗标竞料
local Config = require("Config")
local Store = require("Core/Store")
local JadeData = require("Data/JadeData")
local MineData = require("Data/MineData")
local Rough = require("Gem/Rough")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local Judge = require("Core/Judge")

local M = {}

local floor, max, min = math.floor, math.max, math.min

local RIVAL_DEALERS = { "南市玉器行", "城东藏家", "沈氏婚庆", "茶馆古玩客" }

local function buildLotFromRough(idx, title, originName, rough, reserve, archetype, opts)
    opts = opts or {}
    rough.originName = originName
    Pack.InitRoughShape(rough)
    local rng = Judge.Rng(((rough.seed or 7) * 97 + idx * 31) & 0xFFFFFFFF)

    local glowRgb = MineData.RoughGlowRgb(rough)
    local hasCrack = rough.crack ~= nil or opts.forceCrack == true

    local frontTag, sideTag, backTag
    local frontPow, sidePow, backPow = 0.26, 0.32, 0.24
    local frontCrack, sideCrack, backCrack = false, false, false

    if archetype == "sleeper" then
        frontTag = "暗皮厚壳"
        frontPow = 0.22
        sideTag = "水头透亮"
        sidePow = 0.88
        backTag = rough.phenom == "dragon_stone" and "寒光起荧" or "浓绿入肉"
        backPow = 0.94
    elseif archetype == "trap" then
        frontTag = "表皮见色"
        frontPow = 0.72
        sideTag = "水短微棉"
        sidePow = 0.34
        backCrack = true
        backTag = "背面贯穿裂"
        backPow = 0.16
    elseif archetype == "gem_lot" then
        local ph = rough.phenom and Judge.PhenomInfo(rough.phenom) or nil
        frontTag = "晶壳微透"
        frontPow = 0.44
        sideTag = (rough.phenom == "star" or rough.phenom == "catseye") and "见定向丝绢" or (ph and ph.name or "强光荧光")
        sidePow = 0.86
        backTag = (rough.clarity or 0.2) < 0.16 and "腹中净透" or "略带包体"
        backPow = (rough.clarity or 0.2) < 0.16 and 0.78 or 0.45
    elseif archetype == "grand" then
        frontTag = rough.songhua and "满带松花" or "皮紧老象"
        frontPow = (rough.zhong or 0.5) >= 0.72 and 0.78 or 0.46
        sideTag = rough.mang and "绿蟒缠腰" or "水头尚可"
        sidePow = (rough.zhong or 0.5) >= 0.72 and 0.86 or 0.52
        backCrack = hasCrack
        backTag = hasCrack and "侧有浅裂" or "底水稳实"
        backPow = hasCrack and 0.28 or 0.74
    else
        frontTag = rough.songhua and "松花聚点" or "皮紧砂匀"
        frontPow = min(0.92, max(0.24, (rough.zhong or 0.45) * 0.9 + (rng() - 0.5) * 0.15))
        sideTag = rough.mang and "见水路蟒" or "雾层柔和"
        sidePow = min(0.92, max(0.24, (rough.colorAmt or 0.45) * 0.88 + 0.15))
        backCrack = hasCrack
        backTag = hasCrack and "隐带细裂" or ((rough.zhong or 0.45) >= 0.65 and "水头透彻" or "底水偏糯")
        backPow = hasCrack and 0.22 or min(0.90, (rough.zhong or 0.45) * 0.95)
    end

    return {
        idx = idx,
        title = title,
        originName = originName,
        archetype = archetype,
        reserve = max(600, floor(reserve / 50) * 50),
        coInvest = opts.coInvest == true,
        partner = opts.partner,
        sold = false,
        wonByPlayer = false,
        rough = rough,
        angles = {
            front = { seen = false, glowRgb = glowRgb, glowPower = frontPow, hasCrack = frontCrack, tag = frontTag },
            side  = { seen = false, glowRgb = glowRgb, glowPower = sidePow,  hasCrack = sideCrack,  tag = sideTag },
            back  = { seen = false, glowRgb = glowRgb, glowPower = backPow,  hasCrack = backCrack,  tag = backTag },
        },
    }
end

function M.EnsureSession(day)
    day = day or (Store.state and Store.state.day) or 1
    local cur = Store.state.pubAuction
    if type(cur) == "table" and cur.day == day and type(cur.lots) == "table" and #cur.lots >= 6 then
        return cur
    end

    local fame = (Store.state and Store.state.fame) or 0
    local rng = Judge.Rng((day * 887 + fame * 13 + 73) & 0xFFFFFFFF)
    for _ = 1, 4 do rng() end

    local isGrand = (day % 7) == 0
    local lots = {}

    -- #1 开窗明料（稳定场口基准料）
    local o1 = MineData.HPAKANT_ORIGINS[floor(rng() * #MineData.HPAKANT_ORIGINS) + 1]
    local r1 = JadeData.MakeJadeRough(day * 101 + 11, {
        stone = "jade",
        zhong = 0.56 + rng() * 0.24,
        hue = "green",
        colorAmt = 0.52 + rng() * 0.30,
        rind = o1.rind,
    })
    r1.songhua = true
    r1.shapeId = "s2x2"
    lots[1] = buildLotFromRough(1, "帕敢明窗料", o1.name, r1, 1400 + rng() * 1400, "windowed")

    -- #2 暗皮捡漏料（外观平凡低底价，压灯侧/背透出极高种水与正绿）
    local r2 = JadeData.MakeJadeRough(day * 157 + 29, {
        stone = "jade",
        zhong = 0.80 + rng() * 0.14,
        hue = "green",
        colorAmt = 0.68 + rng() * 0.22,
        rind = "wusha",
        cotton = 0.05,
    })
    r2.crack = nil
    r2.songhua = false
    r2.mang = false
    r2.phenom = rng() < 0.45 and "dragon_stone" or "imperial_green"
    r2.shapeId = "s2x2"
    lots[2] = buildLotFromRough(2, "莫湾基暗皮", "帕敢·莫湾基", r2, 1100 + rng() * 900, "sleeper")

    -- #3 表面松花陷阱料（虚高底价，背面藏贯穿重裂或干白底）
    local r3 = JadeData.MakeJadeRough(day * 211 + 43, {
        stone = "jade",
        zhong = 0.20 + rng() * 0.14,
        hue = "green",
        colorAmt = 0.18 + rng() * 0.14,
        rind = "huangsha",
        cotton = 0.46,
    })
    r3.songhua = true
    r3.mang = true
    r3.crack = { n = { 0.25, 0.88, 0.40 }, d = 0.05, r = 0.92 }
    r3.shapeId = "s2x2"
    lots[3] = buildLotFromRough(3, "满花松花料", "老坑·黄沙皮", r3, 3600 + rng() * 2600, "trap", { forceCrack = true })

    -- #4 名贵异象原晶（抹谷/木佐/金伯利按声望登场）
    local gemDist = fame >= 120 and "kimberlite" or (fame >= 40 and "muzo" or "mogok")
    local gemPool = gemDist == "kimberlite" and { "diamond", "ruby" } or (gemDist == "muzo" and { "emerald", "aquamarine" } or { "ruby", "sapphire" })
    local spk = gemPool[floor(rng() * #gemPool) + 1]
    local r4 = Rough.MakeRough(day * 269 + 59, { force = spk })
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
    r4.clarity = min(0.18, r4.clarity or 0.12)
    r4.sat = max(0.88, r4.sat or 0.96)
    r4.shapeId = "s2x2"
    local dObj = MineData.GetDistrict(gemDist)
    local spName = Species.SPECIES[spk] and Species.SPECIES[spk].name or "名贵"
    lots[4] = buildLotFromRough(4, dObj.name .. spName, dObj.name, r4, 1800 + rng() * 2400, "gem_lot")

    -- #5 特色名石（田黄/鸡血/木那雪花）
    local o5 = MineData.HPAKANT_ORIGINS[2]
    local stonePick = rng()
    local r5, title5, origin5
    if stonePick < 0.45 then
        r5 = JadeData.MakeJadeRough(day * 317 + 71, { stone = "jade", zhong = 0.68 + rng() * 0.20, hue = "green", colorAmt = 0.52 + rng() * 0.25, rind = o5.rind })
        r5.phenom = "snow_cotton"
        title5, origin5 = "木那飘花料", o5.name
    elseif stonePick < 0.72 then
        r5 = JadeData.MakeJadeRough(day * 317 + 71, { stone = "tianhuang", zhong = 0.66 + rng() * 0.24, hue = "juhuang", colorAmt = 0.58 + rng() * 0.24 })
        title5, origin5 = "寿山乌鸦皮", "寿山溪坂坑"
    else
        r5 = JadeData.MakeJadeRough(day * 317 + 71, { stone = "jixue", zhong = 0.64 + rng() * 0.26, hue = "dahong", colorAmt = 0.58 + rng() * 0.24 })
        title5, origin5 = "昌化冻地料", "昌化玉岩山"
    end
    r5.shapeId = "sL3"
    lots[5] = buildLotFromRough(5, title5, origin5, r5, 1600 + rng() * 1600, "classic")

    -- #6 标王巨料（大块头 + 可邀客合股 50% 出资）
    local grandGood = isGrand or (rng() < 0.72)
    local o6 = MineData.HPAKANT_ORIGINS[4]
    local r6 = JadeData.MakeJadeRough(day * 401 + 97, {
        stone = "jade",
        zhong = grandGood and (0.80 + rng() * 0.16) or (0.32 + rng() * 0.18),
        hue = "green",
        colorAmt = grandGood and (0.72 + rng() * 0.24) or (0.28 + rng() * 0.20),
        rind = o6.rind,
        cotton = grandGood and 0.06 or 0.34,
    })
    r6.songhua = true
    r6.mang = true
    r6.shapeId = "s2x3"
    if grandGood then
        r6.phenom = isGrand and "dragon_stone" or (rng() < 0.6 and "imperial_green" or "tricolor")
        r6.crack = nil
    end
    local partner = RIVAL_DEALERS[floor(rng() * #RIVAL_DEALERS) + 1]
    local res6 = isGrand and (5200 + rng() * 2800) or (3800 + rng() * 2200)
    lots[6] = buildLotFromRough(6, isGrand and "七日标王巨料" or "压轴大巨料", o6.name, r6, res6, "grand", {
        coInvest = true,
        partner = partner,
    })

    local maxLamps = 6 + Config.UpgradeLevel(Store.state, "headlamp") * 2
    Store.state.pubAuction = {
        day = day,
        isGrand = isGrand,
        maxLamps = maxLamps,
        lampsLeft = maxLamps,
        lots = lots,
    }
    Store.MarkDirty()
    return Store.state.pubAuction
end

function M.InspectAngle(lotIdx, angleKey)
    local sess = M.EnsureSession()
    local lot = sess.lots and sess.lots[lotIdx]
    local ang = lot and lot.angles and lot.angles[angleKey]
    if not lot or not ang then return false, "未找到标的" end
    if ang.seen then
        return true, ang, false
    end
    if (sess.lampsLeft or 0) <= 0 then
        return false, "今日压灯次数已尽"
    end
    sess.lampsLeft = sess.lampsLeft - 1
    ang.seen = true
    Store.MarkDirty()
    return true, ang, true
end

function M.SubmitBid(lotIdx, tierIdx, useCoInvest)
    local sess = M.EnsureSession()
    local lot = sess.lots and sess.lots[lotIdx]
    if not lot then return false, "标的无效" end
    if lot.sold then return false, "该标已落槌" end

    local tierMults = { 1.0, 1.20, 1.45 }
    local mult = tierMults[tierIdx or 1] or 1.0
    local playerBid = max(100, floor((lot.reserve or 1000) * mult / 50) * 50)
    local isPartner = (useCoInvest == true and lot.coInvest == true)
    local playerPay = isPartner and max(50, floor(playerBid * 0.5 / 10) * 10) or playerBid

    if (Store.state.money or 0) < playerPay then
        return false, string.format("金币不足（需 %d 金）", playerPay)
    end

    local rng = Judge.Rng(((sess.day or 1) * 439 + lotIdx * 113 + (lot.rough.seed or 7)) & 0xFFFFFFFF)
    local rivals = {}
    local maxRival = 0
    for i = 1, 3 do
        local name = RIVAL_DEALERS[i]
        if name == lot.partner and isPartner then
            name = RIVAL_DEALERS[4]
        end
        local rmul
        if lot.archetype == "trap" then
            rmul = 1.12 + rng() * 0.28
        elseif lot.archetype == "sleeper" then
            rmul = 0.85 + rng() * 0.23
        elseif lot.archetype == "grand" then
            rmul = 1.02 + rng() * 0.34
        else
            rmul = 0.92 + rng() * 0.32
        end
        local rbid = floor((lot.reserve or 1000) * rmul / 50) * 50
        if rbid > maxRival then maxRival = rbid end
        rivals[i] = { who = name, bid = rbid }
    end

    lot.sold = true
    local won = playerBid >= maxRival
    if won then
        lot.wonByPlayer = true
        Store.state.money = floor((Store.state.money or 0) - playerPay)
        lot.rough.costPaid = playerPay
        lot.rough.originName = lot.originName
        lot.rough.partner = isPartner and lot.partner or nil
        lot.rough.fromAuction = true
        Store.MarkDirty()
        Store.Flush()
        return true, {
            won = true,
            playerBid = playerBid,
            playerPay = playerPay,
            isPartner = isPartner,
            partner = lot.partner,
            rivals = rivals,
            lot = lot,
        }
    end

    Store.MarkDirty()
    return true, {
        won = false,
        playerBid = playerBid,
        topRival = maxRival,
        rivals = rivals,
        lot = lot,
    }
end

return M
