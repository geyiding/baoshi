-- 原石公盘核心逻辑：每日 6 块真 3D 公盘原石（含开窗明料/暗皮捡漏/做局暗裂/异象原晶/标王巨料）与连续压灯电量管理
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

local function buildLotFromRough(idx, title, originName, buzz, rough, reserve, archetype, opts)
    opts = opts or {}
    rough.originName = originName
    Pack.InitRoughShape(rough)
    return {
        idx = idx,
        title = title,
        originName = originName,
        buzz = buzz or "场内竞标",
        archetype = archetype,
        reserve = max(600, floor(reserve / 50) * 50),
        coInvest = opts.coInvest == true,
        partner = opts.partner,
        sold = false,
        wonByPlayer = false,
        rough = rough,
    }
end

function M.EnsureSession(day)
    day = day or (Store.state and Store.state.day) or 1
    local cur = Store.state.pubAuction
    if type(cur) == "table" and cur.version == 2 and cur.day == day and type(cur.lots) == "table" and #cur.lots >= 6 and cur.lampSecLeft ~= nil then
        return cur
    end

    local fame = (Store.state and Store.state.fame) or 0
    local rng = Judge.Rng((day * 887 + fame * 13 + 73) & 0xFFFFFFFF)
    for _ = 1, 4 do rng() end

    local isGrand = (day % 7) == 0
    local lots = {}

    -- #1 帕敢明窗料（3D 正面真实预磨窗口）
    local o1 = MineData.HPAKANT_ORIGINS[floor(rng() * #MineData.HPAKANT_ORIGINS) + 1]
    local r1 = JadeData.MakeJadeRough(day * 101 + 11, {
        stone = "jade",
        zhong = 0.58 + rng() * 0.24,
        hue = "green",
        colorAmt = 0.56 + rng() * 0.28,
        rind = o1.rind,
    })
    r1.songhua = true
    r1.shapeId = "s2x2"
    r1.preWindows = { { x = 0.08, y = 0.16, z = -0.82, r = 0.26 } }
    lots[1] = buildLotFromRough(1, "帕敢明窗料", o1.name, "稳健明窗", r1, 1400 + rng() * 1400, "windowed")

    -- #2 莫湾基暗皮捡漏料（无松花无蟒带无窗口，真高种水 + 龙石/帝王绿，仅 3D 压灯看吃光透出）
    local r2 = JadeData.MakeJadeRough(day * 157 + 29, {
        stone = "jade",
        zhong = 0.84 + rng() * 0.12,
        hue = "green",
        colorAmt = 0.72 + rng() * 0.20,
        rind = "wusha",
        cotton = 0.04,
    })
    r2.crack = nil
    r2.songhua = false
    r2.mang = false
    r2.preWindows = nil
    r2.phenom = rng() < 0.45 and "dragon_stone" or "imperial_green"
    r2.shapeId = "s2x2"
    lots[2] = buildLotFromRough(2, "莫湾基暗皮", "帕敢·莫湾基", "场内冷门", r2, 1100 + rng() * 900, "sleeper")

    -- #3 满花松花做局料（皮壳满松花带蟒且底价虚高，背面藏真实贯穿暗裂，压灯时显阻光断影）
    local r3 = JadeData.MakeJadeRough(day * 211 + 43, {
        stone = "jade",
        zhong = 0.46 + rng() * 0.10,
        hue = "green",
        colorAmt = 0.28 + rng() * 0.14,
        rind = "huangsha",
        cotton = 0.36,
    })
    r3.songhua = true
    r3.mang = true
    r3.preWindows = nil
    r3.crack = { n = { 0.90, 0.22, 0.38 }, d = 0.24, r = 1.25 }
    r3.shapeId = "s2x2"
    lots[3] = buildLotFromRough(3, "满花松花料", "老坑·黄沙皮", "众人哄抬", r3, 3600 + rng() * 2600, "trap")

    -- #4 名贵异象原晶（真实 3D 围岩 + 内部光学多面体原晶，压灯透视可见晶体轮廓与异象）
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
    r4.size = 0.78 + rng() * 0.22
    r4.shapeId = "s2x2"
    local dObj = MineData.GetDistrict(gemDist)
    local spName = Species.SPECIES[spk] and Species.SPECIES[spk].name or "名贵"
    lots[4] = buildLotFromRough(4, dObj.name .. spName, dObj.name, "原晶暗标", r4, 1800 + rng() * 2400, "gem_lot")

    -- #5 特色名石（木那雪花 / 田黄 / 鸡血）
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
    r5.preWindows = { { x = -0.18, y = 0.10, z = -0.80, r = 0.22 } }
    lots[5] = buildLotFromRough(5, title5, origin5, "行家注目", r5, 1600 + rng() * 1600, "classic")

    -- #6 标王巨料（大块头带预磨大窗 + 可邀客合股 50% 出资）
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
    r6.preWindows = { { x = 0.14, y = 0.18, z = -0.82, r = 0.28 } }
    if grandGood then
        r6.phenom = isGrand and "dragon_stone" or (rng() < 0.6 and "imperial_green" or "tricolor")
        r6.crack = nil
    end
    local partner = RIVAL_DEALERS[floor(rng() * #RIVAL_DEALERS) + 1]
    local res6 = isGrand and (5200 + rng() * 2800) or (3800 + rng() * 2200)
    lots[6] = buildLotFromRough(6, isGrand and "七日标王巨料" or "压轴大巨料", o6.name, isGrand and "七日标王" or "焦点巨料", r6, res6, "grand", {
        coInvest = true,
        partner = partner,
    })

    local maxLampSec = 14.0 + Config.UpgradeLevel(Store.state, "headlamp") * 4.0
    Store.state.pubAuction = {
        version = 2,
        day = day,
        isGrand = isGrand,
        maxLampSec = maxLampSec,
        lampSecLeft = maxLampSec,
        lots = lots,
    }
    Store.MarkDirty()
    return Store.state.pubAuction
end

function M.DrainLamp(dt)
    local sess = M.EnsureSession()
    local prev = tonumber(sess.lampSecLeft) or 0
    local nxt = max(0, prev - max(0, tonumber(dt) or 0))
    sess.lampSecLeft = nxt
    if floor(prev * 2) ~= floor(nxt * 2) or (prev > 0 and nxt <= 0) then
        Store.MarkDirty()
    end
    return nxt, nxt > 0.01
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
