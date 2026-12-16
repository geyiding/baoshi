-- 原石公盘核心逻辑：每日 6 块真 3D 公盘原石（含开窗明料/暗皮捡漏/做局暗裂/异象原晶/标王巨料）与连续压灯电量管理
local Config = require("Config")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local JadeData = require("Data/JadeData")
local MineData = require("Data/MineData")
local Rough = require("Gem/Rough")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local Judge = require("Core/Judge")

local M = {}

local floor, max, min = math.floor, math.max, math.min

M.RIVAL_PROFILES = {
    { name = "南市玉器行", short = "南市", trait = "迷恋松花" },
    { name = "城东藏家", short = "城东", trait = "稳盯异象" },
    { name = "沈氏婚庆", short = "沈氏", trait = "热场跟风" },
    { name = "茶馆古玩客", short = "茶馆", trait = "只捡冷门" },
}

local RIVAL_BY_NAME = {}
local RIVAL_DEALERS = {}
for _, prof in ipairs(M.RIVAL_PROFILES) do
    RIVAL_BY_NAME[prof.name] = prof
    RIVAL_DEALERS[#RIVAL_DEALERS + 1] = prof.name
end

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
        reserve = max(1000, Config.RoundPrice(reserve)),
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
    if type(cur) == "table" and cur.version == 4 and cur.day == day and type(cur.lots) == "table" and #cur.lots >= 6 and cur.lampSecLeft ~= nil then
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
    lots[1] = buildLotFromRough(1, "帕敢明窗料", o1.name, "稳健明窗", r1, 12000 + rng() * 14000, "windowed")

    -- #2 莫湾基暗皮捡漏料（无松花无蟒带无窗口，真高种水 + 龙石/帝王绿，仅 3D 压灯看吃光透出）
    local r2 = JadeData.MakeJadeRough(day * 157 + 29, {
        stone = "jade",
        zhong = 0.84 + rng() * 0.12,
        hue = "green",
        colorAmt = 0.72 + rng() * 0.20,
        rind = "wusha",
        cotton = 0.04,
        maxCracks = 0,
        dirt = 0,
        moss = 0,
    })
    r2.crack = nil
    r2.cracks = {}
    r2.songhua = false
    r2.mang = false
    r2.preWindows = nil
    r2.phenom = rng() < 0.45 and "dragon_stone" or "imperial_green"
    r2.shapeId = "s2x2"
    lots[2] = buildLotFromRough(2, "莫湾基暗皮", "帕敢·莫湾基", "场内冷门", r2, 8000 + rng() * 7000, "sleeper")

    -- #3 满花松花做局料（皮壳满松花带蟒且底价虚高，背面藏真实贯穿暗裂与脏杂，压灯时显阻光断影）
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
    r3.cracks = {
        { n = { 0.8987, 0.2197, 0.3795 }, d = 0.24, r = 1.25, kind = "major" },
        { n = { -0.3511, 0.8225, 0.4514 }, d = -0.22, r = 0.68, kind = "minor" },
    }
    r3.crack = r3.cracks[1]
    r3.J.dirt = 0.55
    r3.J.moss = 0.45
    r3.shapeId = "s2x2"
    lots[3] = buildLotFromRough(3, "满花松花料", "老坑·黄沙皮", "众人哄抬", r3, 28000 + rng() * 20000, "trap")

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
    local res4 = (gemDist == "kimberlite") and (65000 + rng() * 55000) or ((gemDist == "muzo") and (28000 + rng() * 24000) or (22000 + rng() * 20000))
    lots[4] = buildLotFromRough(4, dObj.name .. spName, dObj.name, "原晶暗标", r4, res4, "gem_lot")

    -- #5 特色名石（木那雪花 / 田黄 / 鸡血）
    local o5 = MineData.HPAKANT_ORIGINS[2]
    local stonePick = rng()
    local r5, title5, origin5, res5
    if stonePick < 0.45 then
        r5 = JadeData.MakeJadeRough(day * 317 + 71, { stone = "jade", zhong = 0.68 + rng() * 0.20, hue = "green", colorAmt = 0.52 + rng() * 0.25, rind = o5.rind })
        r5.phenom = "snow_cotton"
        title5, origin5, res5 = "木那飘花料", o5.name, 14000 + rng() * 12000
    elseif stonePick < 0.72 then
        r5 = JadeData.MakeJadeRough(day * 317 + 71, { stone = "tianhuang", zhong = 0.66 + rng() * 0.24, hue = "juhuang", colorAmt = 0.58 + rng() * 0.24 })
        title5, origin5, res5 = "寿山乌鸦皮", "寿山溪坂坑", 45000 + rng() * 50000
    else
        r5 = JadeData.MakeJadeRough(day * 317 + 71, { stone = "jixue", zhong = 0.64 + rng() * 0.26, hue = "dahong", colorAmt = 0.58 + rng() * 0.24 })
        title5, origin5, res5 = "昌化冻地料", "昌化玉岩山", 12000 + rng() * 16000
    end
    r5.shapeId = "sL3"
    r5.preWindows = { { x = -0.18, y = 0.10, z = -0.80, r = 0.22 } }
    lots[5] = buildLotFromRough(5, title5, origin5, "行家注目", r5, res5, "classic")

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
        r6.cracks = {}
        r6.J.dirt = 0
        r6.J.moss = 0
    end
    local partner = RIVAL_DEALERS[floor(rng() * #RIVAL_DEALERS) + 1]
    local res6 = isGrand and (120000 + rng() * 100000) or (60000 + rng() * 50000)
    lots[6] = buildLotFromRough(6, isGrand and "七日标王巨料" or "压轴大巨料", o6.name, isGrand and "七日标王" or "焦点巨料", r6, res6, "grand", {
        coInvest = true,
        partner = partner,
    })

    local maxLampSec = 14.0 + Config.UpgradeLevel(Store.state, "headlamp") * 4.0
    local perLotLamp = Config.HasAbility(Store.state, "headlamp")
    if perLotLamp then
        for _, lot in ipairs(lots) do
            lot.lampSecLeft = 6.0
        end
        maxLampSec = 6.0
    end
    local extraApp = (Store.state and Store.state.curios and min(2, max(0, floor(tonumber(Store.state.curios.water_crystal) or 0)))) or 0
    Store.state.pubAuction = {
        version = 4,
        day = day,
        isGrand = isGrand,
        perLotLamp = perLotLamp,
        maxLampSec = maxLampSec,
        lampSecLeft = maxLampSec,
        appraisalsLeft = 2 + extraApp,
        lastSoldMul = 1.0,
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
            if lot.lampSecLeft == nil then lot.lampSecLeft = 6.0 end
            return tonumber(lot.lampSecLeft) or 0, 6.0
        end
    end
    return tonumber(sess.lampSecLeft) or 0, tonumber(sess.maxLampSec) or 14.0
end

function M.DrainLamp(dt, lotIdx)
    local sess = M.EnsureSession()
    if M.IsPerLotLamp(sess) then
        local lot = sess.lots and sess.lots[lotIdx or 1]
        if lot then
            if lot.lampSecLeft == nil then lot.lampSecLeft = 6.0 end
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

local function computeRivalMul(profName, lot, sess, rng)
    local r = lot.rough or {}
    local rmul
    if profName == "茶馆古玩客" then
        if lot.archetype == "sleeper" then
            rmul = 1.08 + rng() * 0.20
        else
            rmul = 0.82 + rng() * 0.12
        end
        return max(0.78, min(1.68, rmul))
    end

    if profName == "城东藏家" then
        rmul = 0.98 + (rng() - 0.5) * 0.14
        if lot.archetype == "gem_lot" or r.phenom ~= nil or r.rare ~= nil then
            rmul = rmul + 0.20
        end
        return max(0.78, min(1.68, rmul))
    end

    if lot.archetype == "trap" then
        rmul = 1.06 + rng() * 0.22
    elseif lot.archetype == "sleeper" then
        rmul = 0.86 + rng() * 0.18
    elseif lot.archetype == "grand" then
        rmul = 1.04 + rng() * 0.28
    else
        rmul = 0.92 + rng() * 0.24
    end

    if profName == "南市玉器行" then
        if r.songhua then rmul = rmul + 0.15 end
        if lot.archetype == "trap" then rmul = max(rmul, 1.26 + rng() * 0.20) end
    elseif profName == "沈氏婚庆" then
        if (sess.lastSoldMul or 1.0) >= 1.20 then
            rmul = rmul + 0.16
        else
            rmul = rmul - 0.04
        end
    end
    return max(0.78, min(1.68, rmul))
end

function M.AppraiseCost(lot)
    local res = (lot and lot.reserve) or 10000
    return max(500, min(5000, Config.RoundPrice(res * 0.05)))
end

function M.Appraise(lotIdx)
    local sess = M.EnsureSession()
    local lot = sess.lots and sess.lots[lotIdx]
    if not lot then return false, "标的无效" end
    if lot.sold then return false, "该标已落槌" end
    if (sess.appraisalsLeft or 0) <= 0 then return false, "本场掌眼次数已用完" end

    lot.appraisals = lot.appraisals or {}
    local seen = {}
    for _, a in ipairs(lot.appraisals) do seen[a.cat] = true end

    local r = lot.rough or {}
    local clues = {}
    if not seen.crack then
        local hasCrack = (r.crack ~= nil or r.crackInside == true)
        clues[#clues + 1] = {
            cat = "crack",
            text = hasCrack and "掌眼·内部隐见断纹暗裂" or "掌眼·皮肉完整未见大裂",
        }
    end
    if not seen.zhong then
        local txt
        if r.kind == "jade" then
            local z = r.zhong or 0.5
            txt = z >= 0.80 and "掌眼·高冰以上极清透" or (z >= 0.60 and "掌眼·糯冰水头颇润" or "掌眼·肉粗棉多底干")
        else
            local cl = r.clarity or 0.2
            txt = cl <= 0.12 and "掌眼·晶核极净透亮" or (cl <= 0.25 and "掌眼·偶见微絮可雕" or "掌眼·棉絮偏重")
        end
        clues[#clues + 1] = { cat = "zhong", text = txt }
    end
    if not seen.color then
        local txt
        if r.kind == "jade" then
            local ca = r.colorAmt or 0.4
            txt = ca >= 0.70 and "掌眼·浓正聚色带翠" or (ca >= 0.45 and "掌眼·中等飘色尚匀" or "掌眼·色淡偏浅")
        else
            local sat = r.sat or 0.7
            txt = sat >= 0.90 and "掌眼·浓艳火彩极强" or (sat >= 0.70 and "掌眼·色泽纯正" or "掌眼·色调微淡")
        end
        clues[#clues + 1] = { cat = "color", text = txt }
    end

    if #clues == 0 then return false, "此标已看透，无需再掌眼" end

    local cost = M.AppraiseCost(lot)
    local okPay, err = Economy.SpendMoney(cost, "公盘掌眼：" .. (lot.title or ""))
    if not okPay then return false, err end

    local rng = Judge.Rng(((sess.day or 1) * 353 + lotIdx * 71 + #lot.appraisals * 19) & 0xFFFFFFFF)
    local pick = clues[floor(rng() * #clues) + 1]
    lot.appraisals[#lot.appraisals + 1] = pick
    sess.appraisalsLeft = max(0, (sess.appraisalsLeft or 0) - 1)
    Store.MarkDirty()
    Store.Flush()
    return true, {
        cat = pick.cat,
        text = pick.text,
        cost = cost,
        left = sess.appraisalsLeft,
    }
end

function M.SubmitBid(lotIdx, tierIdx, useCoInvest)
    local sess = M.EnsureSession()
    local lot = sess.lots and sess.lots[lotIdx]
    if not lot then return false, "标的无效" end
    if lot.sold then return false, "该标已落槌" end
    if lot.round1Done then return false, "首轮已毕，请决胜次轮" end

    local tierMults = { 1.0, 1.20, 1.45 }
    local mult = tierMults[tierIdx or 1] or 1.0
    local playerBid = max(500, Config.RoundPrice((lot.reserve or 10000) * mult))
    local isPartner = (useCoInvest == true and lot.coInvest == true)
    local playerPay = isPartner and max(250, Config.RoundPrice(playerBid * 0.5)) or playerBid

    if (Store.state.money or 0) < playerPay then
        return false, string.format("金币不足（需 %s 金）", Config.FmtMoney(playerPay))
    end

    local rng = Judge.Rng(((sess.day or 1) * 439 + lotIdx * 113 + (lot.rough.seed or 7)) & 0xFFFFFFFF)
    local rivals = {}
    local maxRival = 0
    local topEntry = nil
    local beaters = 0
    for i = 1, 3 do
        local name = RIVAL_DEALERS[i]
        if name == lot.partner and isPartner then
            name = RIVAL_DEALERS[4]
        end
        local prof = RIVAL_BY_NAME[name] or { name = name, short = name, trait = "同行" }
        local rmul = computeRivalMul(name, lot, sess, rng)
        local rbid = Config.RoundPrice((lot.reserve or 10000) * rmul)
        local entry = { who = prof.name, short = prof.short, trait = prof.trait, bid = rbid }
        rivals[i] = entry
        if rbid > maxRival then
            maxRival = rbid
            topEntry = entry
        end
        if rbid > playerBid then
            beaters = beaters + 1
        end
    end

    -- A4：标王（grand）改为两轮：首轮明标前两名进次轮暗标
    if lot.archetype == "grand" then
        if beaters >= 2 then
            lot.sold = true
            sess.lastSoldMul = maxRival / max(1, lot.reserve or 1000)
            Store.MarkDirty()
            return true, {
                won = false,
                round = 1,
                eliminated = true,
                playerBid = playerBid,
                topRival = maxRival,
                rivals = rivals,
                lot = lot,
            }
        end
        lot.round1Done = true
        lot.round1 = {
            playerBid = playerBid,
            isPartner = isPartner,
            finalist = topEntry,
            floorBid = max(playerBid, maxRival),
            rivals = rivals,
        }
        Store.MarkDirty()
        return true, {
            won = false,
            round = 1,
            advanced = true,
            playerBid = playerBid,
            finalist = topEntry,
            floorBid = lot.round1.floorBid,
            rivals = rivals,
            lot = lot,
        }
    end

    lot.sold = true
    local won = playerBid >= maxRival
    sess.lastSoldMul = max(playerBid, maxRival) / max(1, lot.reserve or 1000)
    if won then
        lot.wonByPlayer = true
        Economy.SpendMoney(playerPay, "原石公盘：" .. (lot.title or ""))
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

function M.SubmitGrandFinal(lotIdx, extraTierIdx)
    local sess = M.EnsureSession()
    local lot = sess.lots and sess.lots[lotIdx]
    if not lot or lot.archetype ~= "grand" or not lot.round1Done or lot.sold or not lot.round1 then
        return false, "尚未进入标王次轮"
    end

    local r1 = lot.round1
    local extraMults = { 1.10, 1.25, 1.40 }
    local mult = extraMults[extraTierIdx or 1] or 1.10
    local playerBid = max(1000, Config.RoundPrice((r1.floorBid or lot.reserve or 40000) * mult))
    local isPartner = (r1.isPartner == true)
    local playerPay = isPartner and max(500, Config.RoundPrice(playerBid * 0.5)) or playerBid

    if (Store.state.money or 0) < playerPay then
        return false, string.format("金币不足（需 %s 金）", Config.FmtMoney(playerPay))
    end

    local fin = r1.finalist or { who = "南市玉器行", short = "南市", trait = "迷恋松花" }
    local rng = Judge.Rng(((sess.day or 1) * 971 + lotIdx * 179 + (r1.floorBid or 40000)) & 0xFFFFFFFF)
    local traitAdj = (fin.who == "南市玉器行" and lot.rough.songhua) and 0.08 or (fin.who == "茶馆古玩客" and -0.06 or 0.02)
    local rivalFinal = Config.RoundPrice((r1.floorBid or 40000) * (1.06 + rng() * 0.28 + traitAdj))

    lot.sold = true
    local won = playerBid >= rivalFinal
    sess.lastSoldMul = max(playerBid, rivalFinal) / max(1, lot.reserve or 1000)

    local finalRivals = { { who = fin.who, short = fin.short, trait = fin.trait, bid = rivalFinal } }
    if won then
        lot.wonByPlayer = true
        Economy.SpendMoney(playerPay, "公盘标王决胜：" .. (lot.title or ""))
        lot.rough.costPaid = playerPay
        lot.rough.originName = lot.originName
        lot.rough.partner = isPartner and lot.partner or nil
        lot.rough.fromAuction = true
        Store.MarkDirty()
        Store.Flush()
        return true, {
            won = true,
            round = 2,
            playerBid = playerBid,
            playerPay = playerPay,
            isPartner = isPartner,
            partner = lot.partner,
            topRival = rivalFinal,
            rivals = finalRivals,
            lot = lot,
        }
    end

    Store.MarkDirty()
    return true, {
        won = false,
        round = 2,
        playerBid = playerBid,
        topRival = rivalFinal,
        rivals = finalRivals,
        lot = lot,
    }
end

return M
