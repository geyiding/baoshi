-- 2D 经营核心：职业声望段位、每日原石摊、客户委托、每7天拍卖会、工坊升级、图鉴收藏
local Config = require("Config")
local Store = require("Core/Store")
local Rough = require("Gem/Rough")
local Pack = require("Core/Pack")
local JadeData = require("Data/JadeData")
local CarveData = require("Data/CarveData")
local MultiData = require("Data/MultiData")
local Judge = require("Core/Judge")
local Species = require("Data/Species")
local Cuts = require("Data/Cuts")
local MineData = require("Data/MineData")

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
M.GEM_CUT_ORDER = { "round", "oval", "emerald", "princess", "cabochon" }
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

local CUT_SHORT = { round = "圆形", oval = "椭圆", emerald = "祖母绿", princess = "公主方", cabochon = "素面" }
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
    if piece.kind == "multi" then
        return string.format("tennis:%s", piece.species or "diamond")
    end
    if piece.kind ~= "jade" and type(piece.halo) == "table" then
        return string.format("halo:%s", piece.species or "sapphire")
    end
    if piece.kind == "jade" then
        local stone = piece.stone or "jade"
        local pr = piece.product or "buckle"
        if pr == "carving" then
            return string.format("carve:%s:%s", stone, piece.design or "leaf")
        end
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

local function recordKey(key, g)
    local prev = Store.state.codex[key]
    if prev == nil or g > prev then
        Store.state.codex[key] = g
        Store.MarkDirty()
        return true
    end
    return false
end

function M.RecordCodex(piece)
    if not piece then return false end
    local key = M.CodexKey(piece)
    if not key then return false end
    Store.state.codex = Store.state.codex or {}
    local g = piece.grade or 0
    local got = recordKey(key, g)
    -- 光环戒同时点亮主石本身的切工托型条目
    if piece.kind ~= "jade" and piece.kind ~= "multi" and type(piece.halo) == "table" then
        local sp = piece.species or "sapphire"
        local mt = (piece.mount == "pendant") and "pendant" or "ring"
        got = recordKey(string.format("gem:%s:%s:%s", sp, piece.cut or "round", mt), g) or got
    end
    return got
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

-- 按「11种矿石 × 各自可制饰品（宝石 5切工×2托型 + 光环戒 + 网球手链；玉石 3器型 + 4雕件题材）」构造图鉴树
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
        -- 多石作品：光环戒（以此为主石）+ 网球手链（以此为配石）
        local metalM = sk == "diamond" and "platinum" or ((sk == "amethyst" or sk == "aquamarine") and "silver" or "gold")
        local gH = codex["halo:" .. sk]
        if gH ~= nil then gotStone = gotStone + 1 end
        items[#items + 1] = {
            key = "halo:" .. sk,
            title = "光环戒",
            grade = gH,
            pieceSpec = {
                kind = "gem", species = sk, cut = "round", mount = "ring", metal = metalM, sat = 1.0, grade = gH or 3,
                halo = { seats = MultiData.UniformSeats("diamond", 20), word = "一色满镶" },
            },
        }
        local gT = codex["tennis:" .. sk]
        if gT ~= nil then gotStone = gotStone + 1 end
        items[#items + 1] = {
            key = "tennis:" .. sk,
            title = "网球手链",
            grade = gT,
            pieceSpec = {
                kind = "multi", product = "tennis", species = sk, metal = metalM, grade = gT or 3,
                seats = MultiData.UniformSeats(sk, MultiData.TENNIS.n), n = MultiData.TENNIS.n, word = "一色满镶",
            },
        }
        totalAll = totalAll + #items
        gotAll = gotAll + gotStone
        stones[#stones + 1] = {
            id = sk,
            cat = "gem",
            name = sp.name,
            icon = COMPARE_TEX[sk],
            note = sp.note,
            craftSummary = string.format("可制 %d 款饰品 · 5切工×2托型 · 光环/手链", #items),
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
        -- 雕件题材：每种玉石 4 款
        local defHueC = sk == "tianhuang" and "juhuang" or (sk == "jixue" and "dahong" or (sk == "hetian" and "biyu" or "green"))
        for _, did in ipairs(CarveData.ORDER) do
            local key = string.format("carve:%s:%s", sk, did)
            local g = codex[key]
            if g ~= nil then gotStone = gotStone + 1 end
            items[#items + 1] = {
                key = sk .. ":carve:" .. did,
                title = CarveData.DESIGNS[did].name,
                grade = g,
                pieceSpec = {
                    kind = "jade",
                    stone = sk,
                    product = "carving",
                    design = did,
                    qiaose = 0.7,
                    hue = defHueC,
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
            craftSummary = string.format("可制 %d 款器型 · 含 %d 款俏雕", #items, #CarveData.ORDER),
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
    -- 破产兜底：身无余金且仓囊皆空时，摊主免费让一块试手毛料
    if (Store.state.money or 0) < 480 and #(Store.state.warehouse or {}) == 0 and #(Store.state.haul or {}) == 0 then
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
-- 高级定制（声望 40 起）：多石作品，酬金高、声望加成大
local VIP_POOL = { "沈氏婚庆", "城东藏家", "周家二小姐", "外滩洋行" }

local function buildCustomOrder(seed, fame, rng)
    local client = VIP_POOL[floor(rng() * #VIP_POOL) + 1]
    local minG = fame >= 120 and 3 or 2
    local gWord = minG >= 3 and "珍品" or "良品"
    if rng() < 0.55 then
        local pool = fame >= 80 and { "ruby", "sapphire", "emerald", "diamond" } or { "amethyst", "aquamarine", "sapphire", "emerald" }
        local spk = pool[floor(rng() * #pool) + 1]
        local sp = Species.SPECIES[spk]
        local mount = rng() < 0.7 and "ring" or "pendant"
        local metal = (spk == "diamond") and "platinum" or ((spk == "amethyst" or spk == "aquamarine") and "silver" or "gold")
        local metalW = metal == "silver" and "银" or (metal == "platinum" and "铂" or "金")
        local reward = floor((sp.price * 2.55 * (minG >= 3 and 1.65 or 1.25) * 1.45 + 20 * MultiData.UnitValue("diamond")) / 50) * 50
        return {
            id = "ord_" .. tostring(seed),
            client = client,
            title = "定制·" .. gWord .. (spk == "diamond" and "光环" or "钻围") .. sp.name .. metalW .. (mount == "ring" and "戒" or "坠"),
            kind = "gem",
            species = spk,
            mount = mount,
            metal = metal,
            halo = "diamond",
            custom = true,
            minGrade = minG,
            reward = max(2400, reward),
            fame = minG * 8 + 12,
        }
    end
    local pool = fame >= 80 and { "diamond", "ruby", "sapphire", "emerald" } or { "diamond", "sapphire", "amethyst", "aquamarine" }
    local mel = pool[floor(rng() * #pool) + 1]
    local word = mel == "diamond" and "满钻" or (MultiData.SHORT[mel] .. "排")
    local reward = floor((MultiData.UnitValue(mel) * MultiData.TENNIS.n * 1.4 + 1100 + (minG >= 3 and 900 or 0)) / 50) * 50
    return {
        id = "ord_" .. tostring(seed),
        client = client,
        title = "定制·" .. gWord .. word .. "网球手链",
        kind = "multi",
        product = "tennis",
        melee = mel,
        custom = true,
        minGrade = minG,
        reward = max(1800, reward),
        fame = minG * 8 + 12,
    }
end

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
    if fame >= 40 and rng() < 0.3 then
        return buildCustomOrder(seed, fame, rng)
    end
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
    elseif (Store.state.money or 0) < 480 and #(Store.state.warehouse or {}) == 0 and #(Store.state.haul or {}) == 0 and not Store.state.market[1].rescue then
        M.GenerateDailyMarket(day)
    end

    Store.state.orders = Store.state.orders or {}
    while #Store.state.orders < 3 do
        local idx = #Store.state.orders + 1
        local first = (idx == 1 and fame < 20 and (Store.state.stats.sold or 0) == 0)
        Store.state.orders[idx] = buildOrder(day * 101 + idx * 37 + fame, fame, first)
        Store.MarkDirty()
    end

    M.EnsureBuyers(day)

    if M.IsAuctionDay(day) then
        M.EnsureAuction(day)
    end
end

function M.PieceMatchesOrder(piece, ord)
    if not piece or not ord or piece.master then return false end
    if (piece.grade or 0) < (ord.minGrade or 2) then return false end
    if piece.kind ~= ord.kind then return false end
    if ord.kind == "multi" then
        if (piece.product or "tennis") ~= (ord.product or "tennis") then return false end
        if ord.melee and (piece.species ~= ord.melee or (piece.nSpecies or 1) > 1) then return false end
        return true
    end
    if ord.kind == "jade" then
        if ord.stone and (piece.stone or "jade") ~= ord.stone then return false end
        return (piece.product or "buckle") == ord.product
    else
        if piece.species ~= ord.species then return false end
        if ord.cut and (piece.cut or "round") ~= ord.cut then return false end
        if ord.mount and piece.mount ~= ord.mount then return false end
        if ord.metal and piece.metal ~= ord.metal then return false end
        if ord.halo and (type(piece.halo) ~= "table" or piece.halo.dom ~= ord.halo or (piece.halo.nSpecies or 1) > 1) then return false end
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

function M.RecordChronicle(entry, force)
    if not entry then return false end
    local price = floor(entry.price or 0)
    local cost = floor(entry.cost or 0)
    local mult = entry.multiple or (cost > 0 and (price / cost) or 0)
    if not force and price < 2400 and mult < 3.0 and not entry.phenomName then
        return false
    end
    Store.state.chronicle = type(Store.state.chronicle) == "table" and Store.state.chronicle or {}
    local list = Store.state.chronicle
    local rec = {
        id = entry.id or Store.NewId(),
        name = entry.name or "传世佳作",
        origin = entry.origin or "本地老坑",
        phenomName = entry.phenomName,
        cost = cost,
        price = price,
        multiple = math.floor(mult * 10 + 0.5) / 10,
        day = entry.day or (Store.state.day or 1),
        soldVia = entry.soldVia or "前厅成交",
        pieceSpec = entry.pieceSpec,
    }
    local replaced = false
    for i, it in ipairs(list) do
        if it.id == rec.id then
            list[i] = rec
            replaced = true
            break
        end
    end
    if not replaced then
        list[#list + 1] = rec
    end
    table.sort(list, function(a, b) return (a.price or 0) > (b.price or 0) end)
    while #list > 36 do table.remove(list) end
    Store.MarkDirty()
    return true
end

local function pieceSpecSnapshot(piece)
    if not piece then return nil end
    if piece.kind == "multi" then
        return {
            kind = "multi",
            product = piece.product or "tennis",
            species = piece.species or "diamond",
            metal = piece.metal or "gold",
            seats = piece.seats,
            n = piece.n,
            word = piece.word,
            grade = piece.grade or 3,
        }
    end
    if piece.kind == "jade" then
        return {
            kind = "jade",
            stone = piece.stone or "jade",
            product = piece.product or "buckle",
            design = piece.design,
            qiaose = piece.qiaose,
            hue = piece.hue or "green",
            zhong = piece.zhong or 0.7,
            green = piece.green or 0.75,
            phenom = piece.phenom,
            grade = piece.grade or 3,
            unique = piece.unique,
        }
    end
    return {
        kind = "gem",
        species = piece.species or "sapphire",
        cut = piece.cut or "round",
        mount = piece.mount or "ring",
        metal = piece.metal or "gold",
        sat = piece.sat or 1.0,
        phenom = piece.phenom or piece.rare,
        grade = piece.grade or 3,
        unique = piece.unique,
        halo = type(piece.halo) == "table" and { seats = piece.halo.seats, word = piece.halo.word } or nil,
    }
end

function M.RecordPieceSold(piece, price, soldVia)
    if not piece then return false end
    local cost = floor(piece.costPaid or 0)
    local mult = cost > 0 and (price / cost) or 0
    return M.RecordChronicle({
        id = piece.id,
        name = piece.name or "珍品珠宝",
        origin = piece.originName or "自采矿脉",
        phenomName = piece.phenomName,
        cost = cost,
        price = price,
        multiple = mult,
        day = Store.state.day or 1,
        soldVia = soldVia or "成交",
        pieceSpec = pieceSpecSnapshot(piece),
    }, piece.unique == true or piece.phenomName ~= nil or (piece.grade or 0) >= 3)
end

function M.DeliverOrder(orderIdx, pieceId)
    local ord = Store.state.orders and Store.state.orders[orderIdx]
    local piece = Store.FindPiece(pieceId)
    if not ord or not piece or not M.PieceMatchesOrder(piece, ord) then
        return false, "成件不符合委托要求"
    end
    local reward = max(ord.reward or 1000, floor((piece.price or 0) * 1.18 + 200))
    local fameGain = ord.fame or 12
    M.RecordPieceSold(piece, reward, "委托交付")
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
    local cost = auc.lot.price or 2400
    if (Store.state.money or 0) < cost then return false, "金币不足" end
    Store.state.money = Store.state.money - cost
    Store.AddWarehouseRough(auc.lot.rough)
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

-- ---------------------------------------------------------------------------
-- 现货议价来客（性格识人 + 多轮讨价还价 + 亮艺溢价）
-- ---------------------------------------------------------------------------
local TRAIT_ORDER = { "impatient", "shrewd", "connoisseur", "stingy", "wealthy", "easygoing" }
M.BUYER_TRAITS = {
    impatient = {
        id = "impatient", name = "急性子", col = { 232, 118, 66, 255 },
        initMul = 0.94, maxMul = 1.32, maxPatience = 2, craftBonus = 0.08, smallCost = 1, bigCost = 2,
        lines = {
            intro = "看中这件了，快开个实价！",
            raised = "好吧，再添一点别磨蹭。",
            nearLimit = "别再加了，最后一口价！",
            pitched = "手艺倒真利落，多添点！",
            deal = "痛快成交，包起来吧！",
            walk = "太墨迹了，不伺候啦！",
        },
    },
    shrewd = {
        id = "shrewd", name = "精明算计", col = { 86, 134, 178, 255 },
        initMul = 0.72, maxMul = 1.24, maxPatience = 4, craftBonus = 0.14, smallCost = 1, bigCost = 2,
        lines = {
            intro = "成色不错，不过我只按行价收。",
            raised = "掌柜会做生意，稍微再让步。",
            nearLimit = "再往上就赔本了，到头啦。",
            pitched = "这手切工确有门道，重估！",
            deal = "算盘对齐，这单划算！",
            walk = "漫天要价，改日再来吧。",
        },
    },
    connoisseur = {
        id = "connoisseur", name = "懂行藏家", col = { 52, 158, 118, 255 },
        initMul = 0.88, maxMul = 1.42, maxPatience = 3, craftBonus = 0.24, smallCost = 1, bigCost = 1,
        lines = {
            intro = "火彩切棱顺眼，有意收归柜中。",
            raised = "佳器难得，愿再添几分润资。",
            nearLimit = "已近我心中最高估价了。",
            pitched = "好工艺！难得一见，重金相求！",
            deal = "承蒙割爱，必当珍藏！",
            walk = "缘分未到，另寻别家吧。",
        },
    },
    stingy = {
        id = "stingy", name = "锱铢必较", col = { 128, 114, 98, 255 },
        initMul = 0.68, maxMul = 1.08, maxPatience = 3, craftBonus = 0.06, smallCost = 1, bigCost = 3,
        lines = {
            intro = "也就一般品相，这个价肯卖不？",
            raised = "哎哟，勉强挤出几十金……",
            nearLimit = "真一分也掏不出来了！",
            pitched = "行吧行吧，多加一点点。",
            deal = "好歹没吃亏，拿货走人！",
            walk = "心太黑了，买不起买不起！",
        },
    },
    wealthy = {
        id = "wealthy", name = "豪阔名流", col = { 196, 146, 48, 255 },
        initMul = 1.04, maxMul = 1.56, maxPatience = 3, craftBonus = 0.18, smallCost = 1, bigCost = 1,
        lines = {
            intro = "这件甚合我意，价钱好商量。",
            raised = "爽快添金，配得上这手光彩。",
            nearLimit = "再抬就没意思了，就这价吧。",
            pitched = "原来大有来头，再加润礼！",
            deal = "合该归我，取金来！",
            walk = "扫兴，换下一家银楼！",
        },
    },
    easygoing = {
        id = "easygoing", name = "随和熟客", col = { 126, 156, 94, 255 },
        initMul = 0.90, maxMul = 1.26, maxPatience = 4, craftBonus = 0.12, smallCost = 1, bigCost = 2,
        lines = {
            intro = "常逛贵店，这件看着真喜欢。",
            raised = "好说好说，再多添些心意。",
            nearLimit = "快到预算顶了，看能定吗？",
            pitched = "原来费这么大工夫，值得加！",
            deal = "开心成交，下回还照顾您！",
            walk = "预算实在超了，改天再看。",
        },
    },
}

local function sellablePieces()
    local out = {}
    for _, p in ipairs(Store.state.pieces or {}) do
        if not p.master then out[#out + 1] = p end
    end
    return out
end

function M.EnsureBuyers(day)
    day = day or Store.state.day or 1
    Store.state.buyers = type(Store.state.buyers) == "table" and Store.state.buyers or {}
    local list = Store.state.buyers

    if (Store.state.buyersDay or 0) ~= day then
        list = {}
        Store.state.buyers = list
        Store.state.buyersDay = day
        Store.MarkDirty()
    else
        for i = #list, 1, -1 do
            local b = list[i]
            if b.state == "sold" or not Store.FindPiece(b.pieceId) then
                table.remove(list, i)
            end
        end
    end

    local cands = sellablePieces()
    if #cands == 0 then return list end

    local activeCnt = 0
    local usedPiece = {}
    for _, b in ipairs(list) do
        usedPiece[b.pieceId] = true
        if b.state == "active" then activeCnt = activeCnt + 1 end
    end

    local targetCnt = min(2, #cands)
    local seq = #list
    while activeCnt < targetCnt and #list < 4 do
        local avail = {}
        for _, p in ipairs(cands) do
            if not usedPiece[p.id] then avail[#avail + 1] = p end
        end
        if #avail == 0 then break end
        seq = seq + 1
        local rng = Judge.Rng((day * 919 + seq * 197 + (Store.state.fame or 0) * 13) & 0xFFFFFFFF)
        local piece = avail[floor(rng() * #avail) + 1]
        local client = CLIENT_POOL[floor(rng() * #CLIENT_POOL) + 1]
        local traitId = TRAIT_ORDER[floor(rng() * #TRAIT_ORDER) + 1]
        local tr = M.BUYER_TRAITS[traitId]
        local baseVal = max(100, floor(piece.price or 400))
        local offer = max(60, floor(baseVal * tr.initMul / 10) * 10)
        local maxP = max(offer + 20, floor(baseVal * tr.maxMul / 10) * 10)
        list[#list + 1] = {
            id = string.format("buy_%d_%d", day, seq),
            client = client,
            trait = traitId,
            pieceId = piece.id,
            baseVal = baseVal,
            offer = offer,
            maxPrice = maxP,
            patience = tr.maxPatience,
            maxPatience = tr.maxPatience,
            pitched = false,
            state = "active",
            moodLine = tr.lines.intro,
        }
        usedPiece[piece.id] = true
        activeCnt = activeCnt + 1
        Store.MarkDirty()
    end
    return list
end

function M.GetParlorGuests()
    local guests = {}
    local buyers = {}
    for _, b in ipairs(Store.state.buyers or {}) do
        local p = b.state ~= "sold" and Store.FindPiece(b.pieceId) or nil
        if p then
            buyers[#buyers + 1] = { guestType = "buyer", buyer = b, piece = p }
        end
    end
    local orders = Store.state.orders or {}
    local bi, oi = 1, 1
    while bi <= #buyers or oi <= #orders do
        if bi <= #buyers then
            guests[#guests + 1] = buyers[bi]
            bi = bi + 1
        end
        if oi <= #orders then
            guests[#guests + 1] = { guestType = "commission", order = orders[oi], orderIdx = oi }
            oi = oi + 1
        end
    end
    return guests
end

function M.HaggleAction(buyerId, action)
    local b = nil
    for _, it in ipairs(Store.state.buyers or {}) do
        if it.id == buyerId then b = it; break end
    end
    if not b or b.state ~= "active" then return false, "来客已离开" end
    local p = Store.FindPiece(b.pieceId)
    if not p then
        b.state = "walked"
        return false, "藏品已不在展柜"
    end
    local tr = M.BUYER_TRAITS[b.trait] or M.BUYER_TRAITS.easygoing

    if action == "accept" then
        local price = floor(b.offer or b.baseVal)
        local fameGain = max(4, floor((p.grade or 2) * 4 + (price > b.baseVal and 3 or 0)))
        M.RecordPieceSold(p, price, "前厅议价")
        Store.RemovePiece(b.pieceId)
        Store.state.money = (Store.state.money or 0) + price
        Store.state.fame = (Store.state.fame or 0) + fameGain
        Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
        b.state = "sold"
        b.moodLine = tr.lines.deal
        Store.MarkDirty()
        Store.Flush()
        return true, "sold", { price = price, fame = fameGain }
    elseif action == "pitch" then
        if b.pitched then return false, "已展示工艺" end
        local extra = 0
        if p.rare == "galaxy" then extra = extra + 0.08 end
        if (p.grade or 0) >= 4 then extra = extra + 0.08 end
        if (p.zhong or 0) >= 0.72 then extra = extra + 0.06 end
        -- 新作品的工艺看点：俏色天成的雕件、精镶的光环 / 手链
        if (p.qiaose or 0) >= 0.72 then extra = extra + 0.06 end
        if type(p.halo) == "table" and (p.halo.craft or 0) >= 0.92 then extra = extra + 0.05 end
        if p.kind == "multi" and (p.craft or 0) >= 0.92 then extra = extra + 0.05 end
        local cutKey = p.kind == "jade" and "jade" or (p.cut or "round")
        local mInfo = Config.CutMasteryInfo(Store.state, cutKey)
        local mBonus = min(0.08, (mInfo and mInfo.masteryLv or 0) * 0.015)
        local bonusPct = tr.craftBonus + extra + mBonus
        local addMax = max(20, floor(b.baseVal * bonusPct / 10) * 10)
        b.maxPrice = b.maxPrice + addMax
        local addOffer = max(20, floor(b.baseVal * bonusPct * 0.68 / 10) * 10)
        b.offer = min(b.maxPrice, b.offer + addOffer)
        b.pitched = true
        b.moodLine = tr.lines.pitched
        Store.MarkDirty()
        return true, "pitched", { offer = b.offer }
    elseif action == "small" or action == "big" then
        local cost = (action == "big") and tr.bigCost or tr.smallCost
        local mult = (action == "big") and 1.32 or 1.15
        b.patience = max(0, (b.patience or tr.maxPatience) - cost)
        local ask = floor(b.offer * mult / 10) * 10

        if b.patience <= 0 and (ask > b.maxPrice or action == "big") then
            b.state = "walked"
            b.moodLine = tr.lines.walk
            Store.MarkDirty()
            return true, "walked", {}
        elseif ask <= b.maxPrice then
            local step = max(10, floor((ask - b.offer) * 0.85 / 10) * 10)
            b.offer = min(b.maxPrice, b.offer + step)
            b.moodLine = (b.patience <= 0) and tr.lines.nearLimit or tr.lines.raised
            Store.MarkDirty()
            return true, "raised", { offer = b.offer, patience = b.patience }
        else
            local bump = max(10, floor((b.maxPrice - b.offer) * 0.45 / 10) * 10)
            b.offer = min(b.maxPrice, b.offer + bump)
            b.moodLine = tr.lines.nearLimit
            Store.MarkDirty()
            return true, "raised", { offer = b.offer, patience = b.patience }
        end
    end
    return false, "无效操作"
end

-- ---------------------------------------------------------------------------
-- 贵宾包厢多客抢拍（3 位高净值买手同台竞价：压灯显宝 / 借势抬价 / 落槌成交）
-- ---------------------------------------------------------------------------
local VIP_BUYER_POOL = {
    { client = "城东藏家", tag = "豪阔名流", openMul = 1.05, ceilMul = 1.95, intro = "此等神料，我志在必得！", lampLine = "灯下起荧，再加三成抢收！" },
    { client = "茶馆古玩客", tag = "懂行藏家", openMul = 0.98, ceilMul = 1.72, intro = "色水罕见，我先出个诚意价。", lampLine = "这成色过硬，不能让与别人！" },
    { client = "沈氏婚庆", tag = "御用行东", openMul = 1.02, ceilMul = 1.82, intro = "贵府主事点名要收一件镇宅宝！", lampLine = "罕见异象，我方再抬一档！" },
    { client = "南市玉器行", tag = "资深行家", openMul = 0.95, ceilMul = 1.62, intro = "好工配好料，行家价先报上。", lampLine = "绝品难逢，我也跟着加一口！" },
}

function M.StartVipBidding(piece)
    if not piece then return nil end
    local baseVal = max(600, floor(piece.price or 1200))
    local fameBonus = min(0.32, (Store.state.fame or 0) / 450.0)
    local uniqBonus = (piece.unique or piece.phenomName) and 0.25 or 0.0
    local rng = Judge.Rng(((piece.seed or 41) + (Store.state.day or 1) * 73) & 0xFFFFFFFF)

    local picked, used = {}, {}
    while #picked < 3 do
        local idx = floor(rng() * #VIP_BUYER_POOL) + 1
        if not used[idx] then
            used[idx] = true
            local tpl = VIP_BUYER_POOL[idx]
            local bid = floor(baseVal * (tpl.openMul + rng() * 0.14) / 50) * 50
            local ceilP = floor(baseVal * (tpl.ceilMul + fameBonus + uniqBonus + rng() * 0.25) / 50) * 50
            picked[#picked + 1] = {
                client = tpl.client,
                tag = tpl.tag,
                bid = bid,
                ceilPrice = max(bid + 200, ceilP),
                lampLine = tpl.lampLine,
                quote = tpl.intro,
                dropped = false,
            }
        end
    end
    local leadIdx, bestB = 1, 0
    for i, bd in ipairs(picked) do
        if bd.bid > bestB then bestB = bd.bid; leadIdx = i end
    end
    return {
        piece = piece,
        basePrice = baseVal,
        bidders = picked,
        leadIdx = leadIdx,
        currentBid = bestB,
        round = 1,
        maxRounds = 3,
        usedLamp = false,
        closed = false,
    }
end

function M.VipBidAction(sess, action)
    if not sess or sess.closed then return false, "抢拍已结束" end
    local bidders = sess.bidders or {}

    if action == "lamp" then
        if sess.usedLamp then return false, "已压灯展示" end
        sess.usedLamp = true
        local bump = max(100, floor(sess.currentBid * 0.18 / 50) * 50)
        for _, bd in ipairs(bidders) do
            bd.ceilPrice = floor(bd.ceilPrice * 1.24 / 50) * 50
            if bd.dropped and bd.ceilPrice > sess.currentBid + bump then
                bd.dropped = false
            end
        end
        local nextIdx = (sess.leadIdx % #bidders) + 1
        local b = bidders[nextIdx]
        if b then
            b.bid = min(b.ceilPrice, sess.currentBid + bump)
            b.quote = b.lampLine
            b.dropped = false
            if b.bid > sess.currentBid then
                sess.currentBid = b.bid
                sess.leadIdx = nextIdx
            end
        end
        return true, "lamped"
    elseif action == "push" then
        if (sess.round or 1) >= (sess.maxRounds or 3) then
            return false, "已至末轮，请落槌"
        end
        sess.round = (sess.round or 1) + 1
        local prevLead = sess.leadIdx or 1
        local raised = false
        for offset = 1, #bidders - 1 do
            local idx = ((prevLead - 1 + offset) % #bidders) + 1
            local bd = bidders[idx]
            if bd and not bd.dropped then
                local want = floor(sess.currentBid * 1.15 / 50) * 50
                if want <= bd.ceilPrice then
                    bd.bid = want
                    bd.quote = "我再加价，势在必得！"
                    sess.currentBid = want
                    sess.leadIdx = idx
                    raised = true
                    break
                else
                    bd.dropped = true
                    bd.quote = "超出预算，让与兄台。"
                end
            end
        end
        if not raised and bidders[prevLead] then
            local ld = bidders[prevLead]
            local extra = min(ld.ceilPrice, floor(sess.currentBid * 1.08 / 50) * 50)
            if extra > sess.currentBid then
                ld.bid = extra
                sess.currentBid = extra
            end
            ld.quote = "无人再竞，此宝归我！"
        end
        return true, "pushed"
    elseif action == "hammer" then
        local p = sess.piece
        local price = floor(sess.currentBid or sess.basePrice or 1000)
        local fameGain = max(10, floor((p.grade or 3) * 6 + ((p.unique or p.phenomName) and 18 or 0)))
        sess.closed = true
        if Store.FindPiece(p.id) then
            Store.RemovePiece(p.id)
        end
        Store.state.money = floor((Store.state.money or 0) + price)
        Store.state.fame = (Store.state.fame or 0) + fameGain
        Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
        M.RecordPieceSold(p, price, "包厢抢拍")
        Store.MarkDirty()
        Store.Flush()
        return true, "sold", { price = price, fame = fameGain, buyer = bidders[sess.leadIdx] }
    end
    return false, "无效操作"
end

-- ---------------------------------------------------------------------------
-- 全球五大矿区解锁、承包与每日原石直供
-- ---------------------------------------------------------------------------
function M.DistrictUnlockPrice(districtId)
    local d = MineData.GetDistrict(districtId)
    local base = d.unlockCost or 0
    if (Store.state.fame or 0) >= (d.unlockFame or 0) then
        return floor(base * 0.7 / 50) * 50
    end
    return base
end

function M.UnlockDistrict(districtId)
    local d = MineData.GetDistrict(districtId)
    Store.state.unlockedDistricts = Store.state.unlockedDistricts or { local_pit = true }
    if Store.state.unlockedDistricts[districtId] then
        return false, "矿区已解锁"
    end
    local cost = M.DistrictUnlockPrice(districtId)
    if (Store.state.money or 0) < cost then
        return false, string.format("金币不足（需 %d 金）", cost)
    end
    Store.state.money = floor((Store.state.money or 0) - cost)
    Store.state.unlockedDistricts[districtId] = true
    Store.state.activeDistrict = districtId
    Store.MarkDirty()
    Store.Flush()
    return true, d.name .. "已开放探采"
end

function M.LeaseDistrict(districtId)
    local d = MineData.GetDistrict(districtId)
    Store.state.unlockedDistricts = Store.state.unlockedDistricts or { local_pit = true }
    if not Store.state.unlockedDistricts[districtId] then
        return false, "请先解锁该矿区"
    end
    local cost = d.leaseCost or 2200
    if (Store.state.money or 0) < cost then
        return false, string.format("金币不足（需 %d 金）", cost)
    end
    Store.state.money = floor((Store.state.money or 0) - cost)
    Store.state.concessions = Store.state.concessions or {}
    local curRem = floor(tonumber(Store.state.concessions[districtId]) or 0)
    Store.state.concessions[districtId] = curRem + 3

    local batch = MineData.MakeConcessionBatch(districtId, (Store.state.day or 1) * 193 + curRem * 37, d.leaseBatch or 2)
    for _, r in ipairs(batch) do
        Store.AddWarehouseRough(r)
    end
    Store.MarkDirty()
    Store.Flush()
    return true, string.format("承包3天 · 首批%d石入仓", #batch)
end

function M.AdvanceDay()
    Store.state.day = (Store.state.day or 1) + 1
    Store.state.tripsToday = 0
    Store.state.buyers = {}
    Store.state.buyersDay = 0
    Store.state.pubAuction = nil

    -- 承包矿口每日自动送入原始产地毛料至工坊仓库
    local delivered = 0
    Store.state.concessions = Store.state.concessions or {}
    for _, dId in ipairs(MineData.DISTRICT_ORDER) do
        local rem = floor(tonumber(Store.state.concessions[dId]) or 0)
        if rem > 0 then
            local d = MineData.GetDistrict(dId)
            local batch = MineData.MakeConcessionBatch(dId, Store.state.day * 331 + rem * 71, d.leaseBatch or 2)
            for _, r in ipairs(batch) do
                Store.AddWarehouseRough(r)
                delivered = delivered + 1
            end
            Store.state.concessions[dId] = rem - 1
        end
    end

    M.GenerateDailyMarket(Store.state.day)
    M.EnsureBuyers(Store.state.day)
    if M.IsAuctionDay(Store.state.day) then
        M.EnsureAuction(Store.state.day)
    end
    Store.MarkDirty()
    Store.Flush()
    return Store.state.day, delivered
end

return M