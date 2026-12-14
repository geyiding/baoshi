-- 2D 经营核心：职业声望段位、每日原石摊、客户委托、每7天拍卖会、工坊升级、图鉴收藏
local Config = require("Config")
local Store = require("Core/Store")
local Rough = require("Gem/Rough")
local Pack = require("Core/Pack")
local JadeData = require("Data/JadeData")
local Judge = require("Core/Judge")
local Species = require("Data/Species")
local Cuts = require("Data/Cuts")

local M = {}

local floor, max, min = math.floor, math.max, math.min

---@type table[]
M.RANKS = {
    { minFame = 0, name = "学徒" },
    { minFame = 20, name = "切工匠" },
    { minFame = 60, name = "鉴宝师" },
    { minFame = 150, name = "玉雕名家" },
    { minFame = 320, name = "珠宝大师" },
}

function M.GetRank(fame)
    fame = fame or (Store.state and Store.state.fame) or 0
    ---@type table
    local cur = M.RANKS[1]
    ---@type table|nil
    local nextRank = M.RANKS[2]
    for i, r in ipairs(M.RANKS) do
        if fame >= r.minFame then
            cur = r
            nextRank = M.RANKS[i + 1]
        end
    end
    return cur, nextRank
end

function M.IsAuctionDay(day)
    day = day or (Store.state and Store.state.day) or 1
    return (day % 7) == 0
end

function M.DaysToAuction(day)
    day = day or (Store.state and Store.state.day) or 1
    local rem = 7 - (day % 7)
    return rem == 7 and 0 or rem
end

-- ---------------------------------------------------------------------------
-- 图鉴键生成与统计（28 宝石 + 15 翡翠 = 43 项）
-- ---------------------------------------------------------------------------
M.GEM_SPECIES_ORDER = { "amethyst", "aquamarine", "emerald", "ruby", "sapphire", "demantoid", "diamond" }
M.GEM_CUT_ORDER = { "round", "oval", "emerald", "princess" }
M.GEM_MOUNT_ORDER = { "ring", "pendant" }
M.JADE_ZHONG_NAMES = { "豆种", "糯种", "糯冰种", "冰种", "玻璃种" }
M.JADE_PROD_ORDER = { "bangle", "buckle", "cabochon" }
M.EXOTIC_STONES = { "tianhuang", "jixue", "hetian" }

local COMPARE_TEX = {
    amethyst = "Textures/Compare/amethyst.png",
    aquamarine = "Textures/Compare/aquamarine.png",
    emerald = "Textures/Compare/emerald.png",
    ruby = "Textures/Compare/ruby.png",
    sapphire = "Textures/Compare/sapphire.png",
    demantoid = "Textures/Compare/demantoid.png",
    diamond = "Textures/Compare/diamond.png",
    jade = "Textures/Compare/jade.png",
    tianhuang = "Textures/Compare/tianhuang.png",
    jixue = "Textures/Compare/jixue.png",
    hetian = "Textures/Compare/hetian.png",
}

local CUT_SHORT = { round = "圆形", oval = "椭圆", emerald = "祖母绿", princess = "公主方" }
local MOUNT_SHORT = { ring = "戒", pendant = "坠" }

local function zhongBucket(z)
    if z > 0.82 then return 5 end
    if z > 0.62 then return 4 end
    if z > 0.44 then return 3 end
    if z > 0.26 then return 2 end
    return 1
end

function M.CodexKey(piece)
    if not piece then return nil end
    if piece.kind == "jade" then
        local stone = piece.stone or "jade"
        local pr = piece.product or "buckle"
        if stone ~= "jade" then
            return string.format("stone:%s:%s", stone, pr)
        end
        local zb = zhongBucket(piece.zhong or 0.5)
        return string.format("jade:%d:%s", zb, pr)
    else
        local sp = piece.species or "sapphire"
        local ct = piece.cut or "round"
        local mt = (piece.mount == "pendant" or piece.kind == "pendant") and "pendant" or "ring"
        return string.format("gem:%s:%s:%s", sp, ct, mt)
    end
end

function M.RecordCodex(piece)
    if not piece then return false end
    local key = M.CodexKey(piece)
    if not key then return false end
    Store.state.codex = Store.state.codex or {}
    local g = piece.grade or 0
    local prev = Store.state.codex[key]
    if prev == nil or g > prev then
        Store.state.codex[key] = g
        Store.MarkDirty()
        return true
    end
    return false
end

function M.EnsureStarterCodex()
    Store.state.codex = Store.state.codex or {}
    if Store.state.pieces then
        for _, p in ipairs(Store.state.pieces) do
            if p.master then
                M.RecordCodex(p)
            end
        end
    end
end

-- 按「11种矿石 × 各自可制饰品（共68款）」构造图鉴树
function M.GetStoneCodexCatalog()
    M.EnsureStarterCodex()
    local codex = Store.state.codex or {}
    local stones = {}
    local totalAll, gotAll = 0, 0

    for _, sk in ipairs(M.GEM_SPECIES_ORDER) do
        local sp = Species.SPECIES[sk]
        local items = {}
        local gotStone = 0
        for _, ck in ipairs(M.GEM_CUT_ORDER) do
            for _, mt in ipairs(M.GEM_MOUNT_ORDER) do
                local key = string.format("gem:%s:%s:%s", sk, ck, mt)
                local legacyKey = (mt == "ring") and string.format("gem:%s:%s", sk, ck) or nil
                local g = codex[key] or (legacyKey and codex[legacyKey]) or nil
                if g ~= nil then gotStone = gotStone + 1 end
                items[#items + 1] = {
                    key = key,
                    title = CUT_SHORT[ck] .. MOUNT_SHORT[mt],
                    grade = g,
                    pieceSpec = {
                        kind = "gem",
                        species = sk,
                        cut = ck,
                        mount = mt,
                        metal = sk == "diamond" and "platinum" or ((sk == "amethyst" or sk == "aquamarine") and "silver" or "gold"),
                        sat = 1.0,
                        grade = g or 3,
                    },
                }
            end
        end
        totalAll = totalAll + #items
        gotAll = gotAll + gotStone
        stones[#stones + 1] = {
            id = sk,
            cat = "gem",
            name = sp.name,
            icon = COMPARE_TEX[sk],
            note = sp.note,
            craftSummary = string.format("可制 %d 款饰品 · 4切工×2托型", #items),
            unlocked = gotStone,
            total = #items,
            items = items,
        }
    end

    for _, sk in ipairs(JadeData.STONE_ORDER) do
        local stDef = JadeData.STONES[sk]
        local prods = JadeData.ProductsForStone(sk)
        local items = {}
        local gotStone = 0
        for _, pk in ipairs(prods) do
            local pName = JadeData.PRODUCTS[pk].name
            local g = nil
            if sk == "jade" then
                for zi = 1, #M.JADE_ZHONG_NAMES do
                    local k = string.format("jade:%d:%s", zi, pk)
                    if codex[k] ~= nil and (g == nil or codex[k] > g) then g = codex[k] end
                end
            else
                g = codex[string.format("stone:%s:%s", sk, pk)]
            end
            if g ~= nil then gotStone = gotStone + 1 end
            local defHue = sk == "tianhuang" and "juhuang" or (sk == "jixue" and "dahong" or (sk == "hetian" and "yangzhi" or "green"))
            items[#items + 1] = {
                key = sk .. ":" .. pk,
                title = pName,
                grade = g,
                pieceSpec = {
                    kind = "jade",
                    stone = sk,
                    product = pk,
                    hue = defHue,
                    zhong = 0.78,
                    green = 0.80,
                    grade = g or 3,
                },
            }
        end
        totalAll = totalAll + #items
        gotAll = gotAll + gotStone
        stones[#stones + 1] = {
            id = sk,
            cat = "jade",
            name = stDef.name,
            icon = COMPARE_TEX[sk],
            note = stDef.note,
            craftSummary = string.format("可雕 %d 款器型", #items),
            unlocked = gotStone,
            total = #items,
            items = items,
        }
    end

    return stones, gotAll, totalAll
end

function M.CodexStats()
    local _, got, total = M.GetStoneCodexCatalog()
    return got, total
end

function M.GetCodexEntries(cat)
    local stones = M.GetStoneCodexCatalog()
    local list = {}
    for _, st in ipairs(stones) do
        if (cat == "jade" and st.cat == "jade") or (cat ~= "jade" and st.cat == "gem") then
            for _, it in ipairs(st.items) do
                list[#list + 1] = {
                    key = it.key,
                    title = st.name .. it.title,
                    sub = st.note,
                    grade = it.grade,
                }
            end
        end
    end
    return list
end

-- ---------------------------------------------------------------------------
-- 每日原石摊（3 块毛料 + 破产救济 0 金学徒试手料）
-- ---------------------------------------------------------------------------
function M.GenerateDailyMarket(day)
    day = day or Store.state.day or 1
    local list = {}
    for i = 1, 3 do
        local seed = day * 977 + i * 131 + 19
        local r = JadeData.MakeJadeRough(seed)
        if i == 1 and not r.songhua and not r.mang then
            r.songhua = true
            r.ask = max(r.ask, 1450)
        end
        r.ask = max(480, min(4200, r.ask))
        list[i] = r
    end
    -- 破产兜底：身无余金且矿篓为空时，摊主免费让一块试手毛料
    if (Store.state.money or 0) < 480 and #(Store.state.haul or {}) == 0 then
        local rescue = JadeData.MakeJadeRough(day * 43 + 7, { zhong = 0.48, hue = "green", colorAmt = 0.42 })
        rescue.ask = 0
        rescue.rescue = true
        list[1] = rescue
    end
    Store.state.market = list
    Store.state.marketDay = day
    return list
end

-- ---------------------------------------------------------------------------
-- 客户委托（3 笔长期订单，随声望提升档位）
-- ---------------------------------------------------------------------------
local CLIENT_POOL = { "街口银楼", "南市玉器行", "林家绣楼", "沈氏婚庆", "茶馆古玩客", "城东藏家" }

local function buildOrder(seed, fame, forceFirst)
    if forceFirst then
        return {
            id = "ord_" .. tostring(seed),
            client = "街口银楼",
            title = "良品圆形紫水晶银戒",
            kind = "gem",
            species = "amethyst",
            cut = "round",
            mount = "ring",
            metal = "silver",
            minGrade = 2,
            reward = 1650,
            fame = 12,
        }
    end
    local rng = Judge.Rng((seed * 73 + 17) & 0xFFFFFFFF)
    local client = CLIENT_POOL[floor(rng() * #CLIENT_POOL) + 1]
    if rng() < 0.48 then
        local stones = fame >= 40 and { "jade", "tianhuang", "jixue", "hetian" } or { "jade", "hetian", "tianhuang" }
        local stone = stones[floor(rng() * #stones) + 1]
        local prods = JadeData.ProductsForStone(stone)
        local prod = prods[floor(rng() * #prods) + 1]
        if fame < 60 and prod == "bangle" then prod = prods[2] or "buckle" end
        local minG = fame >= 120 and 3 or 2
        local gWord = minG >= 3 and "珍品" or "良品"
        local pName = JadeData.PRODUCTS[prod].name
        local sDef = JadeData.STONES[stone] or JadeData.STONES.jade
        local baseRew = prod == "bangle" and (minG >= 3 and 5800 or 3600) or (minG >= 3 and 3500 or 2200)
        local reward = floor(baseRew * (sDef.priceMul or 1.0) / 50) * 50
        return {
            id = "ord_" .. tostring(seed),
            client = client,
            title = gWord .. sDef.prefix .. pName,
            kind = "jade",
            stone = stone,
            product = prod,
            minGrade = minG,
            reward = reward,
            fame = minG * 8,
        }
    else
        local pool = fame >= 60 and { "ruby", "sapphire", "emerald", "diamond" } or { "amethyst", "aquamarine", "emerald", "ruby" }
        local spk = pool[floor(rng() * #pool) + 1]
        local sp = Species.SPECIES[spk]
        local cutId = M.GEM_CUT_ORDER[floor(rng() * #M.GEM_CUT_ORDER) + 1]
        local metal = (spk == "amethyst" or spk == "aquamarine") and "silver" or (spk == "diamond" and "platinum" or "gold")
        local metalW = metal == "silver" and "银" or (metal == "platinum" and "铂" or "金")
        local mount = rng() < 0.65 and "ring" or "pendant"
        local mountW = mount == "ring" and "戒" or "坠"
        local minG = fame >= 120 and 3 or 2
        local gWord = minG >= 3 and "珍品" or "良品"
        local reward = floor(sp.price * 2.55 * (minG >= 3 and 1.65 or 1.25) / 50) * 50
        reward = max(1450, reward)
        return {
            id = "ord_" .. tostring(seed),
            client = client,
            title = gWord .. (CUT_SHORT[cutId] or "") .. sp.name .. metalW .. mountW,
            kind = "gem",
            species = spk,
            cut = cutId,
            mount = mount,
            metal = metal,
            minGrade = minG,
            reward = reward,
            fame = minG * 8,
        }
    end
end

function M.EnsureDaily()
    local day = Store.state.day or 1
    local fame = Store.state.fame or 0
    if Store.state.marketDay ~= day or not Store.state.market or #Store.state.market == 0 then
        M.GenerateDailyMarket(day)
        Store.MarkDirty()
    elseif (Store.state.money or 0) < 480 and #(Store.state.haul or {}) == 0 and not Store.state.market[1].rescue then
        M.GenerateDailyMarket(day)
    end

    Store.state.orders = Store.state.orders or {}
    while #Store.state.orders < 3 do
        local idx = #Store.state.orders + 1
        local first = (idx == 1 and fame < 20 and (Store.state.stats.sold or 0) == 0)
        Store.state.orders[idx] = buildOrder(day * 101 + idx * 37 + fame, fame, first)
        Store.MarkDirty()
    end

    if M.IsAuctionDay(day) then
        M.EnsureAuction(day)
    end
end

function M.PieceMatchesOrder(piece, ord)
    if not piece or not ord or piece.master then return false end
    if (piece.grade or 0) < (ord.minGrade or 2) then return false end
    if piece.kind ~= ord.kind then return false end
    if ord.kind == "jade" then
        if ord.stone and (piece.stone or "jade") ~= ord.stone then return false end
        return (piece.product or "buckle") == ord.product
    else
        if piece.species ~= ord.species then return false end
        if ord.cut and (piece.cut or "round") ~= ord.cut then return false end
        if ord.mount and piece.mount ~= ord.mount then return false end
        if ord.metal and piece.metal ~= ord.metal then return false end
        return true
    end
end

function M.FindOrderForCut(species, cutId)
    for _, ord in ipairs(Store.state.orders or {}) do
        if ord.kind == "gem" and ord.species == species and (not ord.cut or ord.cut == cutId) then
            return ord
        end
    end
    return nil
end

function M.FindMatchingPieces(ord)
    local out = {}
    for _, p in ipairs(Store.state.pieces or {}) do
        if M.PieceMatchesOrder(p, ord) then
            out[#out + 1] = p
        end
    end
    return out
end

function M.FindMatchingOrderForPiece(piece)
    for idx, ord in ipairs(Store.state.orders or {}) do
        if M.PieceMatchesOrder(piece, ord) then
            return idx, ord
        end
    end
    return nil, nil
end

function M.HasDeliverableOrder()
    for _, ord in ipairs(Store.state.orders or {}) do
        if #M.FindMatchingPieces(ord) > 0 then return true end
    end
    return false
end

function M.DeliverOrder(orderIdx, pieceId)
    local ord = Store.state.orders and Store.state.orders[orderIdx]
    local piece = Store.FindPiece(pieceId)
    if not ord or not piece or not M.PieceMatchesOrder(piece, ord) then
        return false, "成件不符合委托要求"
    end
    local reward = max(ord.reward or 1000, floor((piece.price or 0) * 1.18 + 200))
    local fameGain = ord.fame or 12
    Store.RemovePiece(pieceId)
    Store.state.money = Store.state.money + reward
    Store.state.fame = (Store.state.fame or 0) + fameGain
    Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
    Store.state.orders[orderIdx] = buildOrder((Store.state.day or 1) * 313 + (Store.state.stats.sold or 1) * 29, Store.state.fame, false)
    Store.MarkDirty()
    Store.Flush()
    return true, reward, fameGain
end

-- ---------------------------------------------------------------------------
-- 拍卖行（逢 7 日开拍：稀罕拍品竞拍 + 藏品送拍多轮喊价）
-- ---------------------------------------------------------------------------
function M.EnsureAuction(day)
    day = day or Store.state.day or 1
    local auc = Store.state.auction
    if type(auc) == "table" and auc.day == day and auc.lot then
        return auc
    end
    local seed = day * 613 + 41
    local lot
    if (day % 14) == 0 then
        local r = JadeData.MakeJadeRough(seed, { zhong = 0.86, hue = "green", colorAmt = 0.78 })
        r.songhua = true
        r.mang = true
        r.ask = 2600
        lot = { kind = "jade", title = "老坑满松花翡翠料", price = 2600, rough = r }
    else
        local r = Rough.MakeRough(seed, { force = "sapphire", rare = "galaxy" })
        lot = { kind = "gem", title = "带星河蓝宝石原晶", price = 2400, rough = r }
    end
    Store.state.auction = { day = day, lot = lot, bought = false, soldCount = 0 }
    return Store.state.auction
end

function M.BuyAuctionLot()
    if not M.IsAuctionDay() then return false, "未到拍卖日" end
    local auc = M.EnsureAuction()
    if auc.bought then return false, "本期拍品已买走" end
    local cols, rows = Config.BackpackGrid(Store.state)
    Store.state.haul = Store.state.haul or {}
    Pack.EnsurePacked(Store.state.haul, cols, rows)
    if Pack.FindSpot(Store.state.haul, cols, rows, auc.lot.rough) == nil then
        return false, "行囊空间不足，先整理或开石"
    end
    local cost = auc.lot.price or 2400
    if (Store.state.money or 0) < cost then return false, "金币不足" end
    Store.state.money = Store.state.money - cost
    Pack.TryAdd(Store.state.haul, cols, rows, auc.lot.rough)
    auc.bought = true
    Store.MarkDirty()
    Store.Flush()
    return true, auc.lot
end

local BIDDERS = { "王掌柜", "林藏家", "沈夫人", "苏行家" }

function M.ConsignAuction(pieceId)
    if not M.IsAuctionDay() then return false, "未到拍卖日" end
    local piece = Store.FindPiece(pieceId)
    if not piece or piece.master then return false, "该藏品不可上拍" end
    local auc = M.EnsureAuction()
    local base = max(200, floor(piece.price or 400))
    local fameMul = 1.0 + min(0.45, (Store.state.fame or 0) / 500.0)
    local uniqMul = piece.unique and 1.45 or 1.0
    local seed = ((piece.seed or 77) + (Store.state.day or 1) * 19 + os.time() % 97) & 0xFFFFFFFF
    local r = Judge.Rng(seed)

    local logs = {}
    local p1 = floor(base * (0.85 + r() * 0.25) / 10) * 10
    local p2 = floor(p1 * (1.14 + r() * 0.20) * fameMul / 10) * 10
    local p3 = floor(p2 * (1.15 + r() * 0.28) * uniqMul / 10) * 10
    local b1 = BIDDERS[floor(r() * #BIDDERS) + 1]
    local b2 = BIDDERS[(floor(r() * (#BIDDERS - 1)) + 2) % #BIDDERS + 1]
    logs[1] = { who = b1, price = p1 }
    logs[2] = { who = b2, price = p2 }
    logs[3] = { who = b1, price = p3 }

    local fameGain = max(4, (piece.grade or 1) * 6 + (piece.unique and 15 or 0))
    Store.RemovePiece(pieceId)
    Store.state.money = Store.state.money + p3
    Store.state.fame = (Store.state.fame or 0) + fameGain
    Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
    auc.soldCount = (auc.soldCount or 0) + 1
    Store.MarkDirty()
    Store.Flush()
    return true, { finalPrice = p3, fame = fameGain, logs = logs, name = piece.name }
end

-- ---------------------------------------------------------------------------
-- 工坊升级与日历推进
-- ---------------------------------------------------------------------------
function M.BuyUpgrade(key)
    local u = Config.UPGRADES[key]
    if not u then return false, "未知工坊项目" end
    local lv = math.floor(Config.UpgradeLevel(Store.state, key))
    if lv >= u.max then return false, "已达满级" end
    local cost = u.costs[lv + 1] or 0
    if (Store.state.money or 0) < cost then return false, "金币不足" end
    Store.state.money = Store.state.money - cost
    Store.state.upgrades = Store.state.upgrades or {}
    Store.state.upgrades[key] = lv + 1
    Store.MarkDirty()
    Store.Flush()
    return true, u.name .. "升至 Lv." .. tostring(lv + 1)
end

function M.AdvanceDay()
    Store.state.day = (Store.state.day or 1) + 1
    Store.state.tripsToday = 0
    M.GenerateDailyMarket(Store.state.day)
    if M.IsAuctionDay(Store.state.day) then
        M.EnsureAuction(Store.state.day)
    end
    Store.MarkDirty()
    Store.Flush()
    return Store.state.day
end

return M