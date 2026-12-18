-- 2D 经营核心：职业声望段位、每日原石摊、客户委托、每7天拍卖会、工坊升级、图鉴收藏
local Config = require("Config")
local Store = require("Core/Store")
local Rough = require("Gem/Rough")
local Pack = require("Core/Pack")
local JadeData = require("Data/JadeData")
local CarveData = require("Data/CarveData")
local MultiData = require("Data/MultiData")
local MetalData = require("Data/MetalData")
local FossilData = require("Data/FossilData")
local Judge = require("Core/Judge")
local Species = require("Data/Species")
local Cuts = require("Data/Cuts")
local MineData = require("Data/MineData")
local CertData = require("Data/CertData")
local Boulder = require("Jade/Boulder")
local Achievements = require("Core/Achievements")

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

-- ---------------------------------------------------------------------------
-- S3 · 统一资金与声望收支入口（防负、记 50 条流水、支持馆藏声誉等监听）
-- ---------------------------------------------------------------------------
---@type fun(delta:number, total:number, reason:string)|nil
M.onFameChanged = nil

function M.AddMoney(n, reason)
    local amt = floor(tonumber(n) or 0)
    if amt < 0 then return M.SpendMoney(-amt, reason) end
    local cur = max(0, floor((Store.state.money or 0) + amt))
    Store.state.money = cur
    if amt > 0 and Store.PushLedger then
        Store.PushLedger("money", amt, cur, reason or "收入")
    end
    Achievements.CheckWealth(cur)
    Store.MarkDirty()
    return true, cur
end

function M.SpendMoney(n, reason)
    local cost = max(0, floor(tonumber(n) or 0))
    local prev = floor(Store.state.money or 0)
    if prev < cost then
        return false, "资金不足"
    end
    local cur = prev - cost
    Store.state.money = cur
    if cost > 0 and Store.PushLedger then
        Store.PushLedger("money", -cost, cur, reason or "支出")
    end
    Store.MarkDirty()
    return true, cur
end

function M.AddFame(n, reason)
    local delta = floor(tonumber(n) or 0)
    local prev = max(0, floor(Store.state.fame or 0))
    local cur = max(0, prev + delta)
    local actual = cur - prev
    Store.state.fame = cur
    if actual ~= 0 then
        if Store.PushLedger then
            Store.PushLedger("fame", actual, cur, reason or (actual > 0 and "声望提升" or "声望扣除"))
        end
        if M.onFameChanged then
            pcall(M.onFameChanged, actual, cur, reason or "")
        end
    end
    Store.MarkDirty()
    return true, cur
end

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

function M.AuctionTargetDay(day)
    day = day or (Store.state and Store.state.day) or 1
    if M.IsAuctionDay(day) then return day end
    return day + M.DaysToAuction(day)
end

function M.IsCatalogDay(day)
    return M.IsAuctionDay(day) or M.DaysToAuction(day) == 1
end

-- ---------------------------------------------------------------------------
-- 图鉴键生成与统计（28 宝石 + 15 翡翠 = 43 项）
-- ---------------------------------------------------------------------------
M.GEM_SPECIES_ORDER = Species.SPECIES_ORDER
M.GEM_CUT_ORDER = { "round", "oval", "emerald", "princess", "cabochon" }
M.GEM_MOUNT_ORDER = { "ring", "pendant" }
M.JADE_ZHONG_NAMES = { "豆种", "糯种", "糯冰种", "冰种", "玻璃种" }
M.JADE_PROD_ORDER = { "bangle", "buckle", "cabochon" }
M.EXOTIC_STONES = { "tianhuang", "jixue", "hetian", "nanhong", "lapis" }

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
    if piece.kind == "metal" then
        return string.format("metal:%s:%s", piece.metal or "gold", piece.product or "bangle")
    end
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
    -- 同步点亮底层「矿物与化石图鉴」
    if piece.kind == "jade" then
        Store.RecordMineralCodex("jade:" .. tostring(piece.stone or "jade"), tonumber(piece.price) or 0)
    elseif piece.kind == "metal" then
        local okKey = (piece.metal == "silver") and "ore:silver" or "ore:gold"
        Store.RecordMineralCodex(okKey, tonumber(piece.price) or 0)
    elseif piece.kind == "gem" or piece.kind == "multi" then
        Store.RecordMineralCodex("gem:" .. tostring(piece.species or "sapphire"), tonumber(piece.price) or 0)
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
            thumbSpec = {
                kind = "gem", species = sk, cut = "round", mount = "ring",
                metal = metalM, sat = 1.0, grade = 3,
            },
            note = sp.note,
            craftSummary = string.format("可制 %d 款 · 5切工×2托 · 光环/手链", #items),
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
            local defHue = sk == "tianhuang" and "juhuang"
                or (sk == "jixue" and "dahong"
                or (sk == "hetian" and "yangzhi"
                or (sk == "nanhong" and "shizihong"
                or (sk == "lapis" and "diwanglan" or "green"))))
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
        local defHueC = sk == "tianhuang" and "juhuang"
            or (sk == "jixue" and "dahong"
            or (sk == "hetian" and "biyu"
            or (sk == "nanhong" and "jinhong"
            or (sk == "lapis" and "diwanglan" or "green"))))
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
            thumbSpec = {
                kind = "jade", stone = sk,
                product = (sk == "tianhuang" or sk == "jixue") and "seal" or "buckle",
                hue = defHueC, zhong = 0.78, green = 0.80, grade = 3,
            },
            note = stDef.note,
            craftSummary = string.format("可制 %d 款 · 含 %d 款俏雕", #items, #CarveData.ORDER),
            unlocked = gotStone,
            total = #items,
            items = items,
        }
    end

    return stones, gotAll, totalAll
end

function M.CodexStats()
    local _, _, _, gotAll, totalAll = M.GetMineralCodexCatalog("all")
    return gotAll, totalAll
end

local MINERAL_SPEC_META = {
    garnet       = { icon = "Textures/Minerals/garnet.png",       origin = "片岩 · 变质岩系", depthHint = "出没：0–80米浅中矿脉" },
    amethyst     = { icon = "Textures/Compare/amethyst.png",      origin = "晶洞 · 石英热液", depthHint = "出没：0–60米风化晶洞" },
    moonstone    = { icon = "Textures/Minerals/moonstone.png",    origin = "伟晶 · 长石矿脉", depthHint = "出没：15–100米石英老脉" },
    aquamarine   = { icon = "Textures/Compare/aquamarine.png",    origin = "伟晶 · 绿柱石脉", depthHint = "出没：20–120米石英老脉" },
    topaz        = { icon = "Textures/Minerals/topaz.png",        origin = "伟晶 · 含氟气成", depthHint = "出没：35–160米赤铁坑" },
    tourmaline   = { icon = "Textures/Minerals/tourmaline.png",   origin = "伟晶 · 复三方晶", depthHint = "出没：45–180米中深矿脉" },
    tanzanite    = { icon = "Textures/Minerals/tanzanite.png",    origin = "片岩 · 黝帘石脉", depthHint = "出没：75–220米暗河层" },
    demantoid    = { icon = "Textures/Compare/demantoid.png",     origin = "蛇纹 · 翠绿榴石", depthHint = "出没：100–260米幽岩层" },
    opal         = { icon = "Textures/Minerals/opal.png",         origin = "晶洞 · 含水硅胶", depthHint = "出没：110–280米幽岩层" },
    sapphire     = { icon = "Textures/Compare/sapphire.png",      origin = "灰岩 · 刚玉原生", depthHint = "出没：120–320米深矿脉" },
    emerald      = { icon = "Textures/Compare/emerald.png",       origin = "片岩 · 祖母绿脉", depthHint = "出没：140–360米深岩脉" },
    spinel       = { icon = "Textures/Minerals/spinel.png",       origin = "灰岩 · 尖晶共生", depthHint = "出没：150–400米深坑" },
    ruby         = { icon = "Textures/Compare/ruby.png",          origin = "灰岩 · 鸽血刚玉", depthHint = "出没：180–450米深坑" },
    padparadscha = { icon = "Textures/Minerals/padparadscha.png", origin = "灰岩 · 莲花刚玉", depthHint = "出没：220–520米太古层" },
    diamond      = { icon = "Textures/Compare/diamond.png",       origin = "角砾 · 金伯利岩", depthHint = "出没：240–600米极深脉（可觉醒黄/橙/粉/蓝/紫/绿/红彩钻）" },
    phosphophyllite = { icon = "Textures/Minerals/phosphophyllite.png", origin = "热液 · 玻利维亚锡矿", depthHint = "出没：95米以下深脉，越深越多" },
    grandidierite   = { icon = "Textures/Minerals/grandidierite.png",   origin = "伟晶 · 马达加斯加", depthHint = "出没：130米以下深脉，越深越多" },
    taaffeite       = { icon = "Textures/Minerals/taaffeite.png",       origin = "灰岩 · 斯里兰卡砂矿", depthHint = "出没：160米以下太古层，越深越多" },
    painite         = { icon = "Textures/Minerals/painite.png",         origin = "灰岩 · 缅甸抹谷", depthHint = "出没：200米以下极深脉，越深越多" },
}

local JADE_MINERAL_LIST = {
    {
        id = "jade",
        name = "缅甸翡翠",
        rarity = 4,
        hardness = 7.0,
        origin = "硬玉 · 钠铝硅酸盐",
        depthHint = "出没：全深度矿脉与玉市公盘",
        note = "玉石之王，以种水色底工五维定高低",
        icon = "Textures/Rough/slab_jade_green.png",
        glow = { 0.24, 0.78, 0.46 },
    },
    {
        id = "hetian",
        name = "和田美玉",
        rarity = 3,
        hardness = 6.5,
        origin = "透闪石 · 软玉系",
        depthHint = "出没：20米以上老坑与坊市",
        note = "温润如羊脂凝白，内敛油脂光泽",
        icon = "Textures/Rough/slab_hetian_white.png",
        glow = { 0.90, 0.88, 0.78 },
    },
    {
        id = "nanhong",
        name = "保山南红",
        rarity = 2,
        hardness = 7.0,
        origin = "赤玉 · 隐晶玛瑙",
        depthHint = "出没：浅中矿脉与早市原石",
        note = "柿子红锦红浓艳凝润，满肉少裂为贵",
        icon = "Textures/Minerals/nanhong.png",
        glow = { 0.90, 0.26, 0.16 },
    },
    {
        id = "lapis",
        name = "青金石",
        rarity = 2,
        hardness = 5.5,
        origin = "方钠石 · 含金星斑",
        depthHint = "出没：浅层岩脉与早市原石",
        note = "帝王青底色纯正，金星细点如夜空",
        icon = "Textures/Minerals/lapis.png",
        glow = { 0.18, 0.36, 0.86 },
    },
    {
        id = "tianhuang",
        name = "寿山田黄",
        rarity = 5,
        hardness = 2.5,
        origin = "地开石 · 寿山溪卵",
        depthHint = "出没：80米以上深矿与奇珍会",
        note = "微透明橘黄温泽，隐见萝卜丝纹与红筋",
        icon = "Textures/Rough/slab_tianhuang_gold.png",
        glow = { 0.96, 0.72, 0.18 },
    },
    {
        id = "jixue",
        name = "昌化鸡血",
        rarity = 5,
        hardness = 3.0,
        origin = "辰砂 · 迪开石",
        depthHint = "出没：100米以上深脉与公盘",
        note = "朱砂鲜红血脉贯通玉地，血活地透为珍",
        icon = "Textures/Compare/jixue.png",
        glow = { 0.88, 0.16, 0.18 },
    },
}

local ORE_MINERAL_LIST = {
    {
        id = "gold",
        name = "原生金矿",
        rarity = 2,
        hardness = 2.8,
        origin = "自然金 · 石英矿脉",
        depthHint = "出没：全深度伴生矿簇（需提纯）",
        note = "延展绝佳的天然金矿块，火炼可铸999足金锭",
        icon = "Textures/Metal/ore_gold.png",
        glow = { 0.98, 0.78, 0.28 },
    },
    {
        id = "silver",
        name = "原生银矿",
        rarity = 1,
        hardness = 2.7,
        origin = "自然银 · 热液矿脉",
        depthHint = "出没：全深度伴生矿簇（需提纯）",
        note = "冷冽皎洁的天然银脉矿，火炼铸造足银与镶托",
        icon = "Textures/Metal/ore_silver.png",
        glow = { 0.80, 0.86, 0.96 },
    },
}

function M.SyncMineralCodexFromState()
    if not Store.state then return end
    Store.state.mineralCodex = Store.state.mineralCodex or {}
    local mc = Store.state.mineralCodex
    local dayNow = max(1, floor(tonumber(Store.state.day) or 1))
    local function mark(k, v)
        if type(k) ~= "string" or k == "" then return end
        local val = max(0, floor(tonumber(v) or 0))
        local cur = mc[k]
        if type(cur) ~= "table" then
            mc[k] = { count = 1, bestVal = val, firstDay = dayNow }
        elseif val > (tonumber(cur.bestVal) or 0) then
            cur.bestVal = val
        end
    end

    for _, p in ipairs(Store.state.pieces or {}) do
        if type(p) == "table" and not p.master then
            if p.kind == "jade" then
                mark("jade:" .. tostring(p.stone or "jade"), p.price)
            elseif p.kind == "metal" then
                mark((p.metal == "silver") and "ore:silver" or "ore:gold", p.price)
            elseif p.kind == "gem" or p.kind == "multi" then
                mark("gem:" .. tostring(p.species or "sapphire"), p.price)
            end
        end
    end
    for _, r in ipairs(Store.state.warehouse or {}) do
        if type(r) == "table" then
            if r.kind == "fossil" and r.fossilId then
                mark("fossil:" .. tostring(r.fossilId), r.sellVal)
            elseif r.kind == "jade" then
                mark("jade:" .. tostring(r.stone or "jade"), r.ask)
            elseif r.kind == "ore" then
                mark((r.oreType == "silver") and "ore:silver" or "ore:gold", 0)
            elseif r.preStripped and r.species then
                mark("gem:" .. tostring(r.species), r.ask)
            end
        end
    end
    for _, sl in ipairs(Store.state.jadeSlabs or {}) do
        if type(sl) == "table" and sl.rough then
            mark("jade:" .. tostring(sl.rough.stone or "jade"), sl.bestVal)
        end
    end
    for _, lg in ipairs(Store.state.looseGems or {}) do
        if type(lg) == "table" and lg.rough and lg.rough.species then
            mark("gem:" .. tostring(lg.rough.species), lg.val)
        end
    end
    for _, o in ipairs(Store.state.rawOres or {}) do
        if type(o) == "table" then
            mark((o.oreType == "silver") and "ore:silver" or "ore:gold", 0)
        end
    end
    for cid, cnt in pairs(Store.state.curios or {}) do
        if (tonumber(cnt) or 0) > 0 then
            mark("fossil:" .. tostring(cid), 2000)
        end
    end
    for k, _ in pairs(Store.state.codex or {}) do
        local gemSp = k:match("^gem:([^:]+)") or k:match("^halo:([^:]+)") or k:match("^tennis:([^:]+)")
        if gemSp and Species.SPECIES[gemSp] then
            mark("gem:" .. gemSp, 0)
        else
            local stKey = k:match("^stone:([^:]+)") or k:match("^carve:([^:]+)")
            if stKey and JadeData.STONES[stKey] then
                mark("jade:" .. stKey, 0)
            elseif k:match("^jade:") then
                mark("jade:jade", 0)
            elseif k:match("^metal:silver") then
                mark("ore:silver", 0)
            elseif k:match("^metal:") then
                mark("ore:gold", 0)
            end
        end
    end
end

function M.GetMineralCodexCatalog(catFilter)
    M.SyncMineralCodexFromState()
    local mc = (Store.state and Store.state.mineralCodex) or {}
    local all = {}

    for _, spKey in ipairs(Species.SPECIES_ORDER or {}) do
        local sp = Species.SPECIES[spKey]
        if sp then
            local meta = MINERAL_SPEC_META[spKey] or {}
            local key = "gem:" .. spKey
            local rec = type(mc[key]) == "table" and mc[key] or nil
            all[#all + 1] = {
                id = spKey,
                key = key,
                cat = "gem",
                catLabel = "彩宝",
                name = sp.name,
                rarity = sp.rarity or 1,
                icon = meta.icon or ("Textures/Compare/" .. spKey .. ".png"),
                glow = sp.tint or { 0.72, 0.80, 0.92 },
                specLine = string.format("莫氏%.1f · %s", tonumber(sp.hardness) or 7.0, meta.origin or "天然矿脉"),
                note = sp.note or "天然彩色宝石原矿",
                depthHint = meta.depthHint or "出没：矿脉与深坑岩壁",
                discovered = (rec ~= nil),
                count = (rec and rec.count) or 0,
                bestVal = (rec and rec.bestVal) or 0,
                tradeable = false,
            }
        end
    end

    for _, jd in ipairs(JADE_MINERAL_LIST) do
        local key = "jade:" .. jd.id
        local rec = type(mc[key]) == "table" and mc[key] or nil
        all[#all + 1] = {
            id = jd.id,
            key = key,
            cat = "jade",
            catLabel = "名玉",
            name = jd.name,
            rarity = jd.rarity,
            icon = jd.icon,
            glow = jd.glow,
            specLine = string.format("莫氏%.1f · %s", jd.hardness, jd.origin),
            note = jd.note,
            depthHint = jd.depthHint,
            discovered = (rec ~= nil),
            count = (rec and rec.count) or 0,
            bestVal = (rec and rec.bestVal) or 0,
            tradeable = false,
        }
    end

    for _, od in ipairs(ORE_MINERAL_LIST) do
        local key = "ore:" .. od.id
        local rec = type(mc[key]) == "table" and mc[key] or nil
        all[#all + 1] = {
            id = od.id,
            key = key,
            cat = "ore",
            catLabel = "金银",
            name = od.name,
            rarity = od.rarity,
            icon = od.icon,
            glow = od.glow,
            specLine = string.format("莫氏%.1f · %s", od.hardness, od.origin),
            note = od.note,
            depthHint = od.depthHint,
            discovered = (rec ~= nil),
            count = (rec and rec.count) or 0,
            bestVal = (rec and rec.bestVal) or 0,
            tradeable = true,
        }
    end

    for _, fid in ipairs(FossilData.ORDER or {}) do
        local fdef = FossilData.Get(fid)
        if fdef then
            local key = "fossil:" .. fid
            local rec = type(mc[key]) == "table" and mc[key] or nil
            all[#all + 1] = {
                id = fid,
                key = key,
                cat = "fossil",
                catLabel = "化石",
                name = fdef.name,
                rarity = fdef.rarity or 4,
                icon = fdef.sprite,
                glow = fdef.glow,
                specLine = string.format("%s · 高价可交易", fdef.era or "古生物化石"),
                note = fdef.note,
                depthHint = string.format("出没：%d米以下中深矿脉（可直售坊市）", floor(fdef.minDepth or 40)),
                discovered = (rec ~= nil),
                count = (rec and rec.count) or 0,
                bestVal = (rec and rec.bestVal) or 0,
                tradeable = true,
                baseVal = fdef.baseVal,
            }
        end
    end

    do
        local wc = MineData.ExtraFindById and MineData.ExtraFindById("water_crystal")
        if wc then
            local key = "fossil:water_crystal"
            local rec = type(mc[key]) == "table" and mc[key] or nil
            all[#all + 1] = {
                id = "water_crystal",
                key = key,
                cat = "fossil",
                catLabel = "奇晶",
                name = wc.name,
                rarity = 4,
                icon = wc.sprite,
                glow = wc.glow,
                specLine = "天然水胆包裹体 · 镇店奇珍",
                note = wc.effectShort or "公盘压灯续航+3秒",
                depthHint = "出没：20米以下空心晶洞腔体",
                discovered = (rec ~= nil),
                count = (rec and rec.count) or 0,
                bestVal = (rec and rec.bestVal) or 0,
                tradeable = false,
            }
        end
    end

    local gotAll, totalAll = 0, #all
    local filtered = {}
    local gotInCat = 0
    for _, it in ipairs(all) do
        if it.discovered then gotAll = gotAll + 1 end
        if not catFilter or catFilter == "all" or it.cat == catFilter then
            filtered[#filtered + 1] = it
            if it.discovered then gotInCat = gotInCat + 1 end
        end
    end
    return filtered, gotInCat, #filtered, gotAll, totalAll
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
-- 每日原石摊（3 块毛料 + 破产救济 0 元学徒试手料）
-- ---------------------------------------------------------------------------
function M.GenerateDailyMarket(day)
    day = day or Store.state.day or 1
    local fame = (Store.state and Store.state.fame) or 0
    local rng = Judge.Rng((day * 977 + fame * 19 + 131) & 0xFFFFFFFF)
    for _ = 1, 3 do rng() end
    local list = {}

    -- 槽 1：亲民练手全皮料（入门青金/南红或新场/老后江，确保 3000 起步金买得起）
    local s1 = day * 977 + 150
    if rng() < 0.45 then
        local nonJade = (fame < 20) and { "lapis", "nanhong" } or { "lapis", "nanhong", "hetian" }
        local nonJadeOrig = { lapis = "青金原石", nanhong = "南红联合料", hetian = "和田山流水" }
        local st = nonJade[floor(rng() * #nonJade) + 1]
        list[1] = JadeData.MakeJadeRough(s1, {
            stone = st,
            stoneTier = "entry",
            originName = nonJadeOrig[st],
            form = "raw",
        })
    else
        local oidPool1 = (fame < 20) and { { "xinchang", 88 }, { "houjiang", 12 } } or { { "xinchang", 70 }, { "houjiang", 30 } }
        local oid = JadeData.PickJadeOrigin(rng, oidPool1)
        list[1] = JadeData.MakeJadeRough(s1, { stone = "jade", originId = oid, form = "raw" })
    end

    -- 槽 2：进度贴合场口料（50% 开窗 / 50% 全皮）
    local s2 = day * 977 + 281
    local pool2 = fame < 20
        and { { "xinchang", 60 }, { "houjiang", 30 }, { "nanqi", 10 } }
        or (fame < 60
            and { { "houjiang", 25 }, { "nanqi", 35 }, { "huika", 25 }, { "muna", 15 } }
            or { { "nanqi", 15 }, { "huika", 25 }, { "muna", 30 }, { "mowanji", 20 }, { "moxisha", 10 } })
    local oid2 = JadeData.PickJadeOrigin(rng, pool2)
    local hasWin2 = rng() < 0.50
    local r2 = JadeData.MakeJadeRough(s2, {
        stone = "jade", originId = oid2,
        form = hasWin2 and "window" or "raw",
    })
    if hasWin2 then
        r2.preWindows = { Boulder.PickBestWindow(r2, 0.22) }
        JadeData.RepriceRough(r2)
    end
    list[2] = r2

    -- 槽 3：今日高档名场口料（按真实场口与窗口标价，不强压上限）
    local s3 = day * 977 + 412
    local oid3 = JadeData.PickJadeOrigin(rng, { { "huika", 30 }, { "muna", 28 }, { "mowanji", 24 }, { "moxisha", 18 } })
    local hasWin3 = rng() < 0.60
    local r3 = JadeData.MakeJadeRough(s3, {
        stone = "jade", originId = oid3,
        form = hasWin3 and "window" or "raw",
    })
    if hasWin3 then
        r3.preWindows = { Boulder.PickBestWindow(r3, 0.24) }
        JadeData.RepriceRough(r3)
    end
    list[3] = r3

    -- 破产兜底：身无余金且仓囊皆空时，摊主免费让一块试手毛料
    if (Store.state.money or 0) < 600 and #(Store.state.warehouse or {}) == 0 and #(Store.state.haul or {}) == 0 then
        local rescue = JadeData.MakeJadeRough(day * 43 + 7, {
            stone = "jade", originId = "xinchang", zhong = 0.44, hue = "green", colorAmt = 0.36,
            form = "window",
        })
        rescue.preWindows = { Boulder.PickBestWindow(rescue, 0.22) }
        rescue.ask = 0
        rescue.rescue = true
        list[1] = rescue
    end
    Store.state.market = list
    Store.state.marketDay = day
    Store.state.marketLamp = 8 + Config.UpgradeLevel(Store.state, "headlamp") * 3
    Store.state.marketLampDay = day
    return list
end

-- ---------------------------------------------------------------------------
-- 客户委托（3 笔长期订单，随声望提升档位）
-- ---------------------------------------------------------------------------
local CLIENT_POOL = { "街口银楼", "南市玉器行", "林家绣楼", "沈氏婚庆", "茶馆古玩客", "城东藏家" }
-- 高级定制（声望 40 起）：多石作品，酬金高、声望加成大
local VIP_POOL = { "沈氏婚庆", "城东藏家", "周家二小姐", "外滩洋行" }

local CLIENT_TRAIT_POOL = {
    ["街口银楼"]   = { "shrewd", "stingy" },
    ["南市玉器行"] = { "connoisseur", "shrewd" },
    ["林家绣楼"]   = { "easygoing", "impatient" },
    ["沈氏婚庆"]   = { "wealthy", "impatient" },
    ["茶馆古玩客"] = { "connoisseur", "easygoing" },
    ["城东藏家"]   = { "connoisseur", "wealthy" },
    ["周家二小姐"] = { "wealthy", "impatient" },
    ["外滩洋行"]   = { "wealthy", "shrewd" },
}

local function pickClientTrait(client, rng)
    local pool = CLIENT_TRAIT_POOL[client]
    if pool and #pool > 0 then
        local idx = rng and (floor(rng() * #pool) + 1) or 1
        return pool[idx] or pool[1]
    end
    return "easygoing"
end

M.MAX_ACTIVE_ORDERS = 4
M.ORDER_URGENCIES = {
    rush   = { id = "rush",   label = "特急", rewardMul = 1.45, fameBonus = 4, penaltyRate = 0.25, famePenalty = 4 },
    urgent = { id = "urgent", label = "加急", rewardMul = 1.20, fameBonus = 2, penaltyRate = 0.20, famePenalty = 3 },
    normal = { id = "normal", label = "常规", rewardMul = 1.00, fameBonus = 0, penaltyRate = 0.15, famePenalty = 2 },
}

local function applyOrderUrgency(ord, rng, day, isCustom, forceNormal)
    day = day or (Store.state and Store.state.day) or 1
    local tierId = "normal"
    if not forceNormal and rng then
        local roll = rng()
        if roll < 0.25 then
            tierId = "rush"
        elseif roll < 0.62 then
            tierId = "urgent"
        end
    end
    local cfg = M.ORDER_URGENCIES[tierId]
    local span
    if forceNormal then
        span = 7
    elseif tierId == "rush" then
        span = isCustom and 2 or ((rng and rng() < 0.45) and 1 or 2)
    elseif tierId == "urgent" then
        span = 3 + (rng and floor(rng() * 2) or 0)
    else
        span = 5 + (rng and floor(rng() * 3) or 1)
    end
    local baseRew = max(400, floor(ord.reward or 1000))
    local rew = max(baseRew, Config.RoundPrice(baseRew * cfg.rewardMul))
    ord.urgency = cfg.id
    ord.urgencyLabel = cfg.label
    ord.span = span
    ord.createdDay = day
    ord.due = day + span
    ord.reward = rew
    ord.fame = (ord.fame or 10) + cfg.fameBonus
    ord.penalty = max(50, Config.RoundPrice(rew * cfg.penaltyRate))
    ord.famePenalty = cfg.famePenalty
    ord.trait = ord.trait or pickClientTrait(ord.client, rng)
    ord.accepted = false
    return ord
end

local DEFAULT_STONE_HUE = {
    jade = "green",
    hetian = "yangzhi",
    tianhuang = "juhuang",
    jixue = "dahong",
    nanhong = "shizihong",
    lapis = "diwanglan",
}

local function currentMineDepthM(st)
    st = st or Store.state or {}
    local sh = Store.GetMineShaft and Store.GetMineShaft("local_pit") or (st.mineShaft)
    return max((sh and sh.totalM) or 0, (st.stats and st.stats.deepestM) or 0)
end

local function playerOwnedStoneSets(st)
    st = st or Store.state or {}
    local jOwned, gOwned = {}, {}
    for _, p in ipairs(st.pieces or {}) do
        if type(p) == "table" then
            if p.kind == "jade" and p.stone then jOwned[p.stone] = true end
            if p.kind == "gem" and p.species then gOwned[p.species] = true end
        end
    end
    for _, r in ipairs(st.warehouse or {}) do
        if type(r) == "table" then
            if r.kind == "jade" and r.stone then jOwned[r.stone] = true end
            if r.kind ~= "jade" and r.species then gOwned[r.species] = true end
        end
    end
    for _, sl in ipairs(st.jadeSlabs or {}) do
        if type(sl) == "table" and sl.rough and sl.rough.stone then
            jOwned[sl.rough.stone] = true
        end
    end
    for _, lg in ipairs(st.looseGems or {}) do
        if type(lg) == "table" and lg.rough and lg.rough.species then
            gOwned[lg.rough.species] = true
        end
    end
    return jOwned, gOwned
end

local function pickWeightedKey(weights, rng)
    local tot = 0
    for _, w in ipairs(weights) do tot = tot + (w[2] or 0) end
    if tot <= 0 then return weights[1] and weights[1][1] end
    local x = rng() * tot
    for _, w in ipairs(weights) do
        x = x - (w[2] or 0)
        if x <= 0 then return w[1] end
    end
    return weights[#weights][1]
end

local function mergeOwnedWeights(baseWeights, ownedMap, extraWeight)
    local out, seen = {}, {}
    for _, w in ipairs(baseWeights or {}) do
        out[#out + 1] = { w[1], w[2] }
        seen[w[1]] = true
    end
    for k, has in pairs(ownedMap or {}) do
        if has and not seen[k] then
            out[#out + 1] = { k, extraWeight or 6 }
            seen[k] = true
        end
    end
    return out
end

function M.GetProgressTier(st)
    st = st or Store.state or {}
    local fame = st.fame or 0
    local deepM = currentMineDepthM(st)
    if deepM >= 240 or (deepM >= 180 and fame >= 140) then return 4 end
    if deepM >= 95 or (deepM >= 60 and fame >= 65) then return 3 end
    if deepM >= 25 or (deepM >= 12 and fame >= 25) then return 2 end
    return 1
end

local function buildCustomOrder(seed, fame, rng, day)
    day = day or (Store.state and Store.state.day) or 1
    local saleMul = Config.SaleMultiplier(Store.state)
    local client = VIP_POOL[floor(rng() * #VIP_POOL) + 1]
    local deepM = currentMineDepthM(Store.state)
    local ownedJade, ownedGem = playerOwnedStoneSets(Store.state)
    local minG = fame >= 120 and 3 or 2
    local gWord = minG >= 3 and "珍品" or "良品"
    if fame >= 180 and (deepM >= 220 or ownedJade.tianhuang) and rng() < 0.20 then
        local prod = rng() < 0.55 and "seal" or "plaque"
        local pName = prod == "seal" and "方章" or "无事牌"
        local est = Judge.JudgeJade({
            stone = "tianhuang", product = prod, zhong = 0.64,
            hue = "juhuang", green = 0.50, cotton = 0.10, polish = 0.90,
        }).value
        local reward = max(12000, Config.RoundPrice(est * saleMul * 1.20))
        return applyOrderUrgency({
            id = "ord_" .. tostring(seed),
            client = client,
            title = "定制·珍品田黄" .. pName,
            kind = "jade",
            stone = "tianhuang",
            product = prod,
            custom = true,
            minGrade = 3,
            tier = 4,
            reward = reward,
            fame = 40,
        }, rng, day, true, false)
    end
    if rng() < 0.55 then
        local gWeights = mergeOwnedWeights(MineData.OrderableGemWeights(deepM), ownedGem, 8)
        local spk = pickWeightedKey(gWeights, rng) or "amethyst"
        local sp = Species.SPECIES[spk]
        local mount = rng() < 0.7 and "ring" or "pendant"
        local metal = (spk == "diamond") and "platinum" or ((spk == "amethyst" or spk == "aquamarine") and "silver" or "gold")
        local metalW = metal == "silver" and "银" or (metal == "platinum" and "铂" or "金")
        local estMain = Judge.JudgeGem({
            species = spk, cut = "round", mount = mount, kind = mount, metal = metal,
            carat = 1.25, sat = (spk == "diamond" and 0.20 or 0.96), clarity = (minG >= 3 and 0.08 or 0.20),
            polish = 0.92, tierErr = { t = 0.015 },
        }).value
        local reward = Config.RoundPrice((estMain * 1.12 + 20 * MultiData.UnitValue("diamond") + 1500) * saleMul * 1.22)
        return applyOrderUrgency({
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
            tier = M.GetProgressTier(),
            reward = max(3000, reward),
            fame = minG * 8 + 12,
        }, rng, day, true, false)
    end
    local pool = (fame >= 120 or deepM >= 160)
        and { "diamond", "ruby", "sapphire", "emerald" }
        or { "amethyst", "aquamarine", "tourmaline", "sapphire" }
    local mel = pool[floor(rng() * #pool) + 1]
    local word = mel == "diamond" and "满钻" or (MultiData.SHORT[mel] .. "排")
    local seats, nSeats = MultiData.DecodeSeats(MultiData.UniformSeats(mel, MultiData.TENNIS.n))
    local ev = MultiData.Evaluate(seats, nSeats)
    local estTennis = MultiData.JudgeTennis(ev, minG >= 3 and 0.92 or 0.78, "gold", "tennis").value
    local reward = Config.RoundPrice(estTennis * saleMul * 1.22)
    return applyOrderUrgency({
        id = "ord_" .. tostring(seed),
        client = client,
        title = "定制·" .. gWord .. word .. "网球手链",
        kind = "multi",
        product = "tennis",
        melee = mel,
        custom = true,
        minGrade = minG,
        tier = M.GetProgressTier(),
        reward = max(12000, reward),
        fame = minG * 8 + 12,
    }, rng, day, true, false)
end

local JADE_ORDER_TIERS = {
    [1] = { stones = { "jade", "nanhong", "lapis" }, minG = 2, z = 0.30, g = 0.38, noBangle = true },
    [2] = { stones = { "jade", "hetian", "nanhong", "lapis" }, minG = 2, z = 0.46, g = 0.42 },
    [3] = { stones = { "jade", "hetian", "jixue", "nanhong" }, minG = 3, z = 0.66, g = 0.52 },
    [4] = { stones = { "jade", "hetian", "jixue", "nanhong" }, minG = 3, z = 0.69, g = 0.55 },
}

local GEM_ORDER_TIERS = {
    [1] = { pool = { "garnet", "amethyst", "moonstone", "aquamarine", "topaz", "tourmaline" }, carat = 0.95 },
    [2] = { pool = { "amethyst", "aquamarine", "topaz", "tourmaline", "tanzanite", "opal" }, carat = 1.15 },
    [3] = { pool = { "tourmaline", "tanzanite", "emerald", "sapphire", "ruby", "opal", "demantoid" }, carat = 1.35 },
    [4] = { pool = { "ruby", "sapphire", "emerald", "spinel", "padparadscha", "diamond" }, carat = 1.55 },
}

local function buildOrder(seed, fame, forceFirst, day)
    day = day or (Store.state and Store.state.day) or 1
    local tier = M.GetProgressTier()
    local saleMul = Config.SaleMultiplier(Store.state)
    if forceFirst then
        local est1 = Judge.JudgeJade({
            stone = "jade", product = "buckle",
            zhong = 0.28, hue = "green", green = 0.38,
            cotton = 0.05, polish = 0.88,
        }).value
        local rew1 = max(1200, Config.RoundPrice(est1 * saleMul * 1.22))
        return applyOrderUrgency({
            id = "ord_" .. tostring(seed),
            client = "南市玉器行",
            title = "良品翡翠平安扣",
            kind = "jade",
            stone = "jade",
            product = "buckle",
            minGrade = 2,
            tier = 1,
            reward = rew1,
            fame = 12,
            tutorial = true,
        }, nil, day, false, true)
    end
    local rng = Judge.Rng((seed * 73 + 17) & 0xFFFFFFFF)
    local client = CLIENT_POOL[floor(rng() * #CLIENT_POOL) + 1]
    if fame >= 40 and rng() < 0.3 then
        return buildCustomOrder(seed, fame, rng, day)
    end
    if rng() < 0.22 then
        local mKeys = (tier <= 1) and { "silver" } or ((tier == 2) and { "silver", "rose", "gold" } or { "gold", "silver", "rose" })
        local mk = mKeys[floor(rng() * #mKeys) + 1]
        local pk = MetalData.PRODUCT_ORDER[floor(rng() * #MetalData.PRODUCT_ORDER) + 1]
        local minG = tier >= 3 and 3 or 2
        local gWord = minG >= 3 and "珍品" or "良品"
        local est = MetalData.JudgeMetal({ metal = mk, product = pk, craft = (minG >= 3 and 0.90 or 0.72) }).value
        local reward = max(400, Config.RoundPrice(est * saleMul * 1.18))
        return applyOrderUrgency({
            id = "ord_" .. tostring(seed),
            client = client,
            title = gWord .. MetalData.MetalPieceName(mk, pk, nil),
            kind = "metal",
            metal = mk,
            product = pk,
            minGrade = minG,
            tier = tier,
            reward = reward,
            fame = minG * 7,
        }, rng, day, false, false)
    end
    local deepM = currentMineDepthM(Store.state)
    local ownedJade, ownedGem = playerOwnedStoneSets(Store.state)
    if rng() < 0.48 then
        local jt = JADE_ORDER_TIERS[tier] or JADE_ORDER_TIERS[1]
        local jWeights = mergeOwnedWeights(MineData.OrderableJadeWeights(deepM), ownedJade, 7)
        local stone = pickWeightedKey(jWeights, rng) or "jade"
        local prods = JadeData.ProductsForStone(stone)
        local prod = prods[floor(rng() * #prods) + 1]
        if jt.noBangle and prod == "bangle" then prod = prods[2] or "buckle" end
        local minG = jt.minG
        local gWord = minG >= 3 and "珍品" or "良品"
        local pName = JadeData.PRODUCTS[prod].name
        local sDef = JadeData.STONES[stone] or JadeData.STONES.jade
        local zMid = max(0.18, min(0.88, jt.z + (rng() - 0.5) * 0.06))
        local gMid = max(0.14, min(0.85, jt.g + (rng() - 0.5) * 0.06))
        local est = Judge.JudgeJade({
            stone = stone, product = prod,
            zhong = zMid,
            hue = DEFAULT_STONE_HUE[stone] or "green",
            green = gMid,
            cotton = 0.10, polish = 0.90,
        }).value
        local reward = max(600, Config.RoundPrice(est * saleMul * 1.18))
        return applyOrderUrgency({
            id = "ord_" .. tostring(seed),
            client = client,
            title = gWord .. sDef.prefix .. pName,
            kind = "jade",
            stone = stone,
            product = prod,
            minGrade = minG,
            tier = tier,
            reward = reward,
            fame = minG * 8,
        }, rng, day, false, false)
    else
        local gt = GEM_ORDER_TIERS[tier] or GEM_ORDER_TIERS[1]
        local gWeights = mergeOwnedWeights(MineData.OrderableGemWeights(deepM), ownedGem, 8)
        local spk = pickWeightedKey(gWeights, rng) or "amethyst"
        local sp = Species.SPECIES[spk]
        local cutId = M.GEM_CUT_ORDER[floor(rng() * #M.GEM_CUT_ORDER) + 1]
        local metal = (spk == "amethyst" or spk == "aquamarine" or spk == "garnet" or spk == "moonstone") and "silver" or (spk == "diamond" and "platinum" or "gold")
        local metalW = metal == "silver" and "银" or (metal == "platinum" and "铂" or "金")
        local mount = rng() < 0.65 and "ring" or "pendant"
        local mountW = mount == "ring" and "戒" or "坠"
        local minG = tier >= 3 and 3 or 2
        local gWord = minG >= 3 and "珍品" or "良品"
        local est = Judge.JudgeGem({
            species = spk, cut = cutId, mount = mount, kind = mount, metal = metal,
            carat = gt.carat, sat = (spk == "diamond" and 0.25 or 0.95),
            clarity = (minG >= 3 and 0.08 or 0.22), polish = 0.92, tierErr = { t = 0.015 },
        }).value
        local reward = max(600, Config.RoundPrice(est * saleMul * 1.22))
        return applyOrderUrgency({
            id = "ord_" .. tostring(seed),
            client = client,
            title = gWord .. (CUT_SHORT[cutId] or "") .. sp.name .. metalW .. mountW,
            kind = "gem",
            species = spk,
            cut = cutId,
            mount = mount,
            metal = metal,
            minGrade = minG,
            tier = tier,
            reward = reward,
            fame = minG * 8,
        }, rng, day, false, false)
    end
end
M._BuildOrder = buildOrder

function M.OrderDaysLeft(ord, day)
    day = day or (Store.state and Store.state.day) or 1
    local due = (ord and ord.due) or (day + 7)
    return floor(due - day)
end

function M.EnsureOrders(day)
    day = day or Store.state.day or 1
    Store.state.orders = type(Store.state.orders) == "table" and Store.state.orders or {}
    local orders = Store.state.orders
    local expired, totalFine = 0, 0
    for i = #orders, 1, -1 do
        local ord = orders[i]
        if ord.due == nil then
            ord.due = day + 7
            ord.createdDay = ord.createdDay or day
            Store.MarkDirty()
        elseif ord.due < day then
            table.remove(orders, i)
            local rawPen = max(0, floor(tonumber(ord.penalty) or 0))
            local actualPen = min(floor(Store.state.money or 0), rawPen)
            if actualPen > 0 then
                Store.state.money = max(0, floor((Store.state.money or 0) - actualPen))
                Store.PushLedger("out", actualPen, Store.state.money, "委托违约：" .. (ord.title or ""))
                totalFine = totalFine + actualPen
            end
            M.AddFame(-(tonumber(ord.famePenalty) or 2), "委托违约：" .. (ord.title or ""))
            expired = expired + 1
            Store.MarkDirty()
        end
    end
    Store.state.ordersDay = day
    return expired, totalFine
end

function M.EnsureDaily()
    local day = Store.state.day or 1
    if Store.state.marketDay ~= day or not Store.state.market or #Store.state.market == 0 then
        M.GenerateDailyMarket(day)
        Store.MarkDirty()
    elseif (Store.state.money or 0) < 500 and #(Store.state.warehouse or {}) == 0 and #(Store.state.haul or {}) == 0 and not Store.state.market[1].rescue then
        M.GenerateDailyMarket(day)
    end

    if (Store.state.marketLampDay or 0) ~= day or Store.state.marketLamp == nil then
        Store.state.marketLamp = 8 + Config.UpgradeLevel(Store.state, "headlamp") * 3
        Store.state.marketLampDay = day
    end

    M.EnsureOrders(day)
    M.EnsureParlorQueue(day)

    if M.IsCatalogDay(day) then
        M.EnsureAuction(day)
    end
end

function M.PieceMatchesOrder(piece, ord)
    if not piece or not ord or piece.master then return false end
    if (piece.grade or 0) < (ord.minGrade or 2) then return false end
    if ord.kind == "bracelet" or (ord.kind == "multi" and ord.product == "beads") then
        if piece.kind == "bracelet" then
            return true
        end
    end
    if piece.kind ~= ord.kind then return false end
    if ord.kind == "metal" then
        if ord.metal and piece.metal ~= ord.metal then return false end
        if ord.product and piece.product ~= ord.product then return false end
        return true
    end
    if ord.kind == "multi" then
        if (piece.product or "tennis") ~= (ord.product or "tennis") then return false end
        if ord.melee and (piece.species ~= ord.melee or (piece.nSpecies or 1) > 1) then return false end
        return true
    end
    if ord.kind == "jade" then
        if ord.stone and (piece.stone or "jade") ~= ord.stone then return false end
        if ord.product == "cabochon" and not ord.metal and piece.metal ~= nil then return false end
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
        name = entry.name or "神料佳作",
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
    if piece.kind == "bracelet" then
        return {
            kind = "bracelet",
            product = "bracelet",
            cordId = piece.cordId or "elastic",
            beadCount = piece.beadCount or #(piece.items or {}),
            loops = piece.loops or 1,
            grade = piece.grade or 3,
        }
    end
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
    local cost = floor((piece.bought and piece.bought.price) or piece.costPaid or 0)
    local dealVal = floor(tonumber(price) or 0)
    local netProfit = max(0, dealVal - cost)
    local mult = cost > 0 and (dealVal / cost) or 0
    local ok = M.RecordChronicle({
        id = piece.id,
        name = piece.name or "珍品珠宝",
        origin = (piece.bought and piece.bought.from) or piece.originName or "自采矿脉",
        phenomName = piece.phenomName,
        cost = cost,
        price = dealVal,
        multiple = mult,
        day = Store.state.day or 1,
        soldVia = soldVia or "成交",
        pieceSpec = pieceSpecSnapshot(piece),
    }, piece.unique == true or piece.phenomName ~= nil or (piece.grade or 0) >= 3)
    Achievements.CheckSale(dealVal, netProfit, soldVia, piece)
    return ok
end

function M.EstimateOrderPayout(ord, piece, day)
    day = day or (Store.state and Store.state.day) or 1
    local span = max(1, (ord.due or (day + 7)) - (ord.createdDay or day))
    local rem = (ord.due or (day + 7)) - day
    local earlyBonus = (rem >= span * 0.5)
    local contract = max(100, floor(ord.reward or 1000))
    local cb = piece and CertData.GetBonus(piece) or nil
    local certValMul = (cb and cb.valMul) or 1.0
    local certContract = Config.RoundPrice(contract * certValMul)
    local budgetCap = Config.RoundPrice(contract * 1.15 * certValMul)
    local piecePrice = floor((piece and piece.price) or 0)
    local basePay = min(budgetCap, max(certContract, floor(piecePrice * 1.05)))
    local pay = basePay
    if earlyBonus then
        pay = floor(pay * 1.10 / 10 + 0.5) * 10
    end
    local fameGain = ord.fame or 12
    if cb then
        fameGain = fameGain + 2
    end
    return {
        payout = pay,
        contract = contract,
        basePay = basePay,
        budgetCap = budgetCap,
        earlyAmt = max(0, pay - basePay),
        extraAmt = max(0, pay - contract),
        diff = pay - piecePrice,
        isLoss = pay < piecePrice,
        earlyBonus = earlyBonus,
        certed = cb ~= nil,
        fameGain = fameGain,
    }
end

function M.FormatOrderPayoutTag(est)
    if type(est) ~= "table" then return "如约交付" end
    local c = tonumber(est.contract) or 0
    local bp = tonumber(est.basePay) or c
    local ea = tonumber(est.earlyAmt) or 0
    local xa = tonumber(est.extraAmt) or 0
    if est.certed and ea > 0 then
        return string.format("约赏%s · 带证提前+%s", Config.FmtMoney(c), Config.FmtMoney(xa))
    elseif ea > 0 and bp > c then
        return string.format("约赏%s · 溢价提前+%s", Config.FmtMoney(c), Config.FmtMoney(xa))
    elseif ea > 0 then
        return string.format("约赏%s + 提前奖%s", Config.FmtMoney(bp), Config.FmtMoney(ea))
    elseif est.certed then
        return string.format("约赏%s + 带证奖%s", Config.FmtMoney(c), Config.FmtMoney(xa))
    elseif bp > c then
        return string.format("约赏%s + 品相溢价%s", Config.FmtMoney(c), Config.FmtMoney(bp - c))
    end
    return "如约交付"
end

local function settleOrderDelivery(ord, piece)
    local est = M.EstimateOrderPayout(ord, piece)
    Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
    M.RecordPieceSold(piece, est.payout, "委托交付")
    Store.RemovePiece(piece.id)
    M.AddMoney(est.payout, "委托交付：" .. (ord.title or ""))
    M.AddFame(est.fameGain, "委托交付：" .. (ord.title or ""))
    return est.payout, est.fameGain, est.earlyBonus, est.certed, est
end

function M.DeliverOrder(orderIdx, pieceId)
    local ord = Store.state.orders and Store.state.orders[orderIdx]
    local piece = Store.FindPiece(pieceId)
    if not ord or not piece or not M.PieceMatchesOrder(piece, ord) then
        return false, "成件不符合委托要求"
    end
    local reward, fameGain, earlyBonus, certed, est = settleOrderDelivery(ord, piece)
    table.remove(Store.state.orders, orderIdx)
    if not Store.state.tutorialDone and (ord.tutorial or ord.id == Store.state.tutorialOrderId or (Store.state.stats.sold or 0) >= 1) then
        Store.state.tutorialDone = true
        Store.state.tutorialOrderId = nil
        Store.state._tutorialJustCompleted = true
    end
    Store.MarkDirty()
    Store.Flush()
    return true, reward, fameGain, earlyBonus, certed, est
end

function M.AcceptParlorOrder(queueIdx)
    local qList = Store.state.parlorQueue or {}
    local q = qList[queueIdx]
    if not q or q.handled or q.kind ~= "commission" or not q.order then
        return false, "委托无效"
    end
    Store.state.orders = type(Store.state.orders) == "table" and Store.state.orders or {}
    if #Store.state.orders >= M.MAX_ACTIVE_ORDERS then
        return false, string.format("已接委托已满(%d/%d)", #Store.state.orders, M.MAX_ACTIVE_ORDERS)
    end
    local day = Store.state.day or 1
    local ord = q.order
    ord.accepted = true
    ord.acceptedDay = day
    ord.createdDay = day
    ord.due = day + (ord.span or 5)
    Store.state.orders[#Store.state.orders + 1] = ord
    q.handled = true
    if not Store.state.tutorialDone and (ord.tutorial or not Store.state.tutorialOrderId) then
        Store.state.tutorialOrderId = ord.id
    end
    Store.MarkDirty()
    Store.Flush()
    return true, ord
end

function M.DeliverParlorOrder(queueIdx, pieceId)
    local qList = Store.state.parlorQueue or {}
    local q = qList[queueIdx]
    local piece = Store.FindPiece(pieceId)
    if not q or q.handled or q.kind ~= "commission" or not q.order then
        return false, "委托无效"
    end
    if not piece or not M.PieceMatchesOrder(piece, q.order) then
        return false, "成件不符合委托要求"
    end
    local reward, fameGain, earlyBonus, certed, est = settleOrderDelivery(q.order, piece)
    q.handled = true
    if not Store.state.tutorialDone and (q.order.tutorial or q.order.id == Store.state.tutorialOrderId or (Store.state.stats.sold or 0) >= 1) then
        Store.state.tutorialDone = true
        Store.state.tutorialOrderId = nil
        Store.state._tutorialJustCompleted = true
    end
    Store.MarkDirty()
    Store.Flush()
    return true, reward, fameGain, earlyBonus, certed, est
end

function M.DeclineParlorOrder(queueIdx)
    local qList = Store.state.parlorQueue or {}
    local q = qList[queueIdx]
    if not q or q.handled or q.kind ~= "commission" or not q.order then
        return false, "委托不存在"
    end
    q.handled = true
    Store.MarkDirty()
    Store.Flush()
    return true, q.order.title or "委托"
end

function M.DeclineOrder(orderIdx)
    local ord = Store.state.orders and Store.state.orders[orderIdx]
    if not ord then return false, "委托不存在" end
    local title = ord.title or "委托"
    local actualPen = min(floor(Store.state.money or 0), max(0, floor(tonumber(ord.penalty) or 0)))
    if actualPen > 0 then
        Store.state.money = max(0, floor((Store.state.money or 0) - actualPen))
        Store.PushLedger("out", actualPen, Store.state.money, "委托解约：" .. title)
    end
    local famePen = max(1, floor(tonumber(ord.famePenalty) or 2))
    table.remove(Store.state.orders, orderIdx)
    if ord.tutorial or ord.id == Store.state.tutorialOrderId then
        Store.state.tutorialDone = true
        Store.state.tutorialOrderId = nil
    end
    M.AddFame(-famePen, "委托解约：" .. title)
    Store.state.ordersDay = Store.state.day or 1
    Store.MarkDirty()
    Store.Flush()
    return true, title, actualPen, famePen
end

-- ---------------------------------------------------------------------------
-- 拍卖行（逢 7 日开拍 · 前一日出图录：3件拍品竞拍 + 寄拍保留价/流拍/8%抽佣）
-- ---------------------------------------------------------------------------
M.CONSIGN_RESERVES = {
    { tier = 1, label = "无保留价", mul = 0 },
    { tier = 2, label = "保底 ×1.0", mul = 1.0 },
    { tier = 3, label = "高保 ×1.3", mul = 1.3 },
}

local FAMOUS_LOT_DEFS = {
    { species = "ruby", rare = "pigeon_blood", title = "抹谷鸽血红宝料", origin = "抹谷老脉", baseEst = 68000, cert = "鸽血红名矿折拍 · 极佳升值" },
    { species = "emerald", rare = "trapiche", title = "木佐达碧玺奇原晶", origin = "木佐深坑", baseEst = 58000, cert = "达碧玺稀脉 · 收藏级别" },
    { jade = true, phenom = "imperial_green", title = "帕敢帝王绿翡翠料", origin = "帕敢·莫湾基", baseEst = 160000, cert = "玻璃种帝王绿 · 极品名料" },
    { species = "sapphire", rare = "cornflower", title = "克什米尔蓝宝原晶", origin = "古脉冰砾", baseEst = 62000, cert = "矢车菊浓蓝 · 名矿孤脉" },
}

local function buildCatalogPiece(rng, targetDay, hasCert)
    local isJade = rng() < 0.45
    local sleeper = (not hasCert) and (rng() < 0.55)
    local grade = hasCert and (rng() < 0.45 and 4 or 3) or (sleeper and 4 or 2)
    local gInfo = Judge.GRADES[grade] or Judge.GRADES[3]
    if isJade then
        local prods = { "bangle", "buckle", "cabochon" }
        local prod = prods[floor(rng() * #prods) + 1]
        local prodNames = { bangle = "翡翠手镯", buckle = "翡翠平安扣", cabochon = "翡翠蛋面" }
        local zhong = grade == 4 and (0.82 + rng() * 0.10) or (grade == 3 and (0.64 + rng() * 0.14) or (0.38 + rng() * 0.14))
        local green = grade == 4 and (0.64 + rng() * 0.20) or (0.40 + rng() * 0.24)
        local jr = JadeData.MakeJadeRough(targetDay * 719 + 17, { stone = "jade", zhong = zhong, hue = "green", colorAmt = green })
        local cracked = (not hasCert and not sleeper)
        local p = {
            id = "auc_" .. tostring(targetDay) .. "_p2",
            kind = "jade",
            stone = "jade",
            product = prod,
            hue = "green",
            zhong = zhong,
            green = green,
            cotton = grade == 4 and 0.04 or 0.10,
            polish = 0.90 + rng() * 0.08,
            shape = 1.0,
            seed = targetDay * 719 + 17,
            J = jr.J,
            crack = cracked and { n = { 0.8, 0.2, 0.5 }, d = 0.3 } or nil,
            cracked = cracked,
            originName = "帕敢旧藏",
            fromAuction = true,
        }
        local jOut = Judge.JudgeJade(p)
        local realVal = max(1000, jOut.value)
        local estPrice = hasCert and realVal or max(600, Config.RoundPrice(realVal * 0.78))
        p.grade = jOut.grade
        p.gradeName = (Judge.GRADES[jOut.grade] or gInfo).name
        p.name = p.gradeName .. (prodNames[prod] or "翡翠挂件")
        p.phenomName = jOut.phenomName or (jOut.grade >= 4 and "满绿起莹" or nil)
        p.price = realVal
        p.score = jOut.q
        p.unique = jOut.unique
        if hasCert then
            p.cert = CertData.BuildCert(p, p.grade >= 4 and "origin" or "std", targetDay)
        end
        return p, estPrice
    else
        local sps = { "sapphire", "ruby", "emerald", "diamond" }
        local spk = sps[floor(rng() * #sps) + 1]
        local sp = Species.SPECIES[spk] or Species.SPECIES.sapphire
        local cuts = { "round", "oval", "emerald" }
        local cut = cuts[floor(rng() * #cuts) + 1]
        local mounts = { "ring", "pendant" }
        local mount = mounts[floor(rng() * #mounts) + 1]
        local mName = mount == "ring" and "戒" or "坠"
        local ct = floor((1.1 + rng() * 1.1) * 100) / 100
        local metal = grade >= 3 and "gold" or "silver"
        local clarity = (not hasCert and not sleeper) and 0.34 or 0.08
        local sat = spk == "diamond" and (grade >= 3 and 0.12 or 0.38) or (grade >= 3 and 0.96 or 0.72)
        local err = grade >= 4 and 0.008 or (grade == 3 and 0.018 or 0.032)
        local gOut = Judge.JudgeGem({
            species = spk, cut = cut, mount = mount, kind = mount, metal = metal,
            carat = ct, sat = sat, clarity = clarity, polish = 0.92,
            crackInside = (not hasCert and not sleeper),
            tierErr = { crown = err, pavilion = err },
        })
        local realVal = max(1200, gOut.value)
        local estPrice = hasCert and realVal or max(800, Config.RoundPrice(realVal * 0.78))
        local p = {
            id = "auc_" .. tostring(targetDay) .. "_p2",
            kind = "gem",
            species = spk,
            cut = cut,
            mount = mount,
            metal = metal,
            grade = gOut.grade,
            gradeName = (Judge.GRADES[gOut.grade] or gInfo).name,
            name = ((Judge.GRADES[gOut.grade] or gInfo).name) .. sp.name .. (grade >= 3 and "金" or "银") .. mName,
            ct = ct,
            carat = ct,
            sat = sat,
            clarity = clarity,
            polish = 0.92,
            crackInside = (not hasCert and not sleeper),
            originName = sleeper and "老宅旧藏" or "坊间收储",
            phenomName = gOut.phenomName or (gOut.grade >= 4 and "高火彩异象" or nil),
            seed = targetDay * 733 + 29,
            price = realVal,
            score = gOut.q,
            unique = gOut.unique,
            fromAuction = true,
        }
        if hasCert then
            p.cert = CertData.BuildCert(p, p.grade >= 4 and "origin" or "std", targetDay)
        end
        return p, estPrice
    end
end

function M.EnsureAuction(day)
    day = day or Store.state.day or 1
    local targetDay = M.AuctionTargetDay(day)
    local auc = Store.state.auction
    if type(auc) == "table" and auc.version == 4 and auc.targetDay == targetDay and type(auc.lots) == "table" and #auc.lots >= 3 then
        return auc
    end

    local rng = Judge.Rng((targetDay * 613 + 41) & 0xFFFFFFFF)
    for _ = 1, 3 do rng() end

    -- #1 原有原晶/翡翠毛料
    local r1, t1, c1, e1
    if (targetDay % 14) == 0 then
        r1 = JadeData.MakeJadeRough(targetDay * 613 + 41, {
            stone = "jade", originId = "mowanji", form = "window",
            zhong = 0.86, surfaceZhong = 0.86, hue = "green", colorAmt = 0.78,
        })
        r1.songhua = true
        r1.mang = true
        r1.shapeId = "s2x2"
        r1.originName = "帕敢老坑"
        r1.preWindows = { Boulder.PickBestWindow(r1, 0.24) }
        e1 = max(180000, Config.RoundPrice(JadeData.RepriceRough(r1) * 0.92))
        t1, c1 = "老坑满松花翡翠料", "帕敢老坑 · 满松花蟒带"
    else
        r1 = Rough.MakeRough(targetDay * 613 + 41, { force = "sapphire", rare = "galaxy" })
        r1.originName = "深脉矿区"
        t1, c1, e1 = "带星河蓝宝石原晶", "深脉星河晶 · 稀罕异象", 42000
    end
    Pack.InitRoughShape(r1)
    local lot1 = {
        idx = 1, lotType = "rough", kind = r1.kind or "gem",
        title = t1, subtitle = r1.kind == "jade" and "老坑原石" or "异象原晶",
        estPrice = e1, startPrice = max(1000, Config.RoundPrice(e1 * 0.75)),
        hasCert = true, certLine = c1,
        rough = r1, bought = false,
    }

    -- #2 坊间成件（有证/无证）
    local hasCert = rng() < 0.65
    local p2, est2 = buildCatalogPiece(rng, targetDay, hasCert)
    local lot2 = {
        idx = 2, lotType = "piece", kind = p2.kind,
        title = p2.name, subtitle = hasCert and "带证成件" or "无证私藏",
        estPrice = est2, startPrice = max(600, Config.RoundPrice(est2 * 0.75)),
        hasCert = hasCert, certLine = hasCert and "附权威证书 · 品相实保" or "无证私藏 · 成色自辨",
        piece = p2, bought = false,
    }

    -- #3 名矿折拍稀料
    local fDef = FAMOUS_LOT_DEFS[((floor(targetDay / 7) - 1) % #FAMOUS_LOT_DEFS) + 1]
    local r3
    if fDef.jade then
        r3 = JadeData.MakeJadeRough(targetDay * 829 + 53, {
            stone = "jade", originId = "mowanji", form = "window",
            zhong = 0.90, surfaceZhong = 0.90, hue = "green", colorAmt = 0.84,
            phenom = fDef.phenom,
        })
        r3.phenom = fDef.phenom
        r3.songhua = true
        r3.shapeId = "s2x2"
        r3.preWindows = { Boulder.PickBestWindow(r3, 0.24) }
        JadeData.RepriceRough(r3)
    else
        r3 = Rough.MakeRough(targetDay * 829 + 53, { force = fDef.species, rare = fDef.rare })
        r3.sat = max(0.92, r3.sat or 0.96)
        r3.clarity = min(0.14, r3.clarity or 0.12)
    end
    r3.originName = fDef.origin
    Pack.InitRoughShape(r3)
    local rawEst3 = fDef.jade
        and max(fDef.baseEst, Config.RoundPrice((r3.ask or fDef.baseEst) * 1.05 + rng() * 20000))
        or Config.RoundPrice(fDef.baseEst + rng() * 12000)
    local est3 = Config.RoundPrice(rawEst3 * 0.82)
    local lot3 = {
        idx = 3, lotType = "famous_rough", kind = r3.kind or "gem",
        title = fDef.title, subtitle = "名料折拍",
        estPrice = est3, startPrice = max(2000, Config.RoundPrice(est3 * 0.75)),
        hasCert = true, certLine = fDef.cert,
        rough = r3, bought = false,
    }

    Store.state.auction = {
        version = 4,
        day = day,
        targetDay = targetDay,
        lots = { lot1, lot2, lot3 },
        lot = lot1,
        bought = false,
        soldCount = 0,
    }
    return Store.state.auction
end

function M.BuyAuctionLot(lotIdx)
    if not M.IsAuctionDay() then return false, "未到拍卖日" end
    local auc = M.EnsureAuction()
    local lot = auc.lots and auc.lots[lotIdx or 1] or auc.lot
    if not lot or lot.bought then return false, "该拍品已落槌" end
    local cost = lot.estPrice or lot.price or 2400
    local okPay, err = M.SpendMoney(cost, "夜市拍得：" .. (lot.title or ""))
    if not okPay then return false, err end
    if lot.lotType == "piece" and lot.piece then
        lot.piece.costPaid = cost
        lot.piece.id = lot.piece.id or Store.NewId()
        Store.AddPiece(lot.piece)
    elseif lot.rough then
        lot.rough.costPaid = cost
        Store.AddWarehouseRough(lot.rough)
    end
    lot.bought = true
    lot.soldTo = "player"
    lot.finalPrice = cost
    if lotIdx == nil or lotIdx == 1 then auc.bought = true end
    Store.MarkDirty()
    Store.Flush()
    return true, lot
end

local BIDDERS = { "王掌柜", "林藏家", "沈夫人", "苏行家" }

function M.ConsignAuction(pieceId, reserveTier)
    if not M.IsAuctionDay() then return false, "未到拍卖日" end
    local piece = Store.FindPiece(pieceId)
    if not piece or piece.master then return false, "该藏品不可上拍" end
    local auc = M.EnsureAuction()
    local tierIdx = max(1, min(3, floor(tonumber(reserveTier) or 1)))
    local rCfg = M.CONSIGN_RESERVES[tierIdx] or M.CONSIGN_RESERVES[1]
    local base = max(200, floor(piece.price or 400))
    local reservePrice = floor(base * (rCfg.mul or 0) / 10) * 10

    local fameMul = 1.0 + min(0.45, (Store.state.fame or 0) / 500.0)
    local uniqMul = piece.unique and 1.42 or 1.0
    local cb = CertData.GetBonus(piece)
    local certMul = cb and cb.aucMul or 1.0
    local seed = ((piece.seed or 77) + (Store.state.day or 1) * 19 + os.time() % 97) & 0xFFFFFFFF
    local r = Judge.Rng(seed)

    local logs = {}
    local openMul = tierIdx == 3 and (0.90 + r() * 0.22) or (tierIdx == 2 and (0.86 + r() * 0.22) or (0.82 + r() * 0.20))
    local p1 = floor(base * openMul * (cb and 1.04 or 1.0) / 10) * 10
    local p2 = floor(p1 * (1.10 + r() * 0.18) * fameMul * (cb and 1.04 or 1.0) / 10) * 10
    local step3 = tierIdx == 3 and (1.10 + r() * 0.28) or (1.08 + r() * 0.24)
    local p3 = floor(p2 * step3 * uniqMul * certMul / 10) * 10
    local b1 = BIDDERS[floor(r() * #BIDDERS) + 1]
    local b2 = BIDDERS[(floor(r() * (#BIDDERS - 1)) + 2) % #BIDDERS + 1]
    logs[1] = { who = b1, price = p1 }
    logs[2] = { who = b2, price = p2 }
    logs[3] = { who = b1, price = p3 }

    local topBid = max(p1, max(p2, p3))
    if reservePrice > 0 and topBid < reservePrice then
        local fee = max(20, floor(base * 0.03 / 10) * 10)
        local actualFee = min(floor(Store.state.money or 0), fee)
        if actualFee > 0 then
            M.SpendMoney(actualFee, "夜市流拍手续费：" .. (piece.name or ""))
        end
        Store.MarkDirty()
        Store.Flush()
        return true, {
            sold = false,
            passed = true,
            topBid = topBid,
            reservePrice = reservePrice,
            fee = actualFee,
            logs = logs,
            name = piece.name,
        }
    end

    local commission = max(10, floor(topBid * 0.08 / 10) * 10)
    local netIncome = max(10, topBid - commission)
    local fameGain = max(4, (piece.grade or 1) * 6 + (piece.unique and 15 or 0))
    Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
    M.RecordPieceSold(piece, topBid, "夜市寄拍")
    Store.RemovePiece(pieceId)
    M.AddMoney(netIncome, "夜市寄拍实得：" .. (piece.name or ""))
    M.AddFame(fameGain, "夜市寄拍：" .. (piece.name or ""))
    auc.soldCount = (auc.soldCount or 0) + 1
    Store.MarkDirty()
    Store.Flush()
    return true, {
        sold = true,
        passed = false,
        finalPrice = topBid,
        commission = commission,
        netIncome = netIncome,
        reservePrice = reservePrice,
        fame = fameGain,
        logs = logs,
        name = piece.name,
    }
end

-- ---------------------------------------------------------------------------
-- 工坊升级与日历推进
-- ---------------------------------------------------------------------------
function M.BuyUpgrade(key)
    local u = Config.UPGRADES[key]
    if not u then return false, "未知工坊项目" end
    local lv = math.floor(Config.UpgradeLevel(Store.state, key))
    if lv >= u.max then return false, "已达满级" end
    if Config.ENFORCE_FAME_GATES and u.reqFame and u.reqFame[lv + 1] then
        local reqF = u.reqFame[lv + 1]
        if (Store.state.fame or 0) < reqF then
            return false, string.format("需声望 %d 解锁大师阶", reqF)
        end
    end
    local cost = u.costs[lv + 1] or 0
    local okPay, err = M.SpendMoney(cost, "工坊升级：" .. u.name)
    if not okPay then return false, err end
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
        likes = { phenom = true, color = true },
        dislikes = { craft = true, pave = true },
        lines = {
            intro = "看中这件了，快开个实价！",
            raised = "好吧，再添一点别磨蹭。",
            nearLimit = "别再加了，最后一口价！",
            pitched = "手艺倒真利落，多添点！",
            pitchedGood = "一眼惊艳！痛快给你再加一笔！",
            pitchedMiss = "少跟我扯工艺，耐心不多了！",
            deal = "痛快成交，包起来吧！",
            walk = "太墨迹了，不伺候啦！",
            orderNormal = "掌柜，按单打一件，麻利点！",
            orderUrgent = "急着戴呢，这几天能赶出来不？",
            orderCustom = "要件定制货，越快交货越好！",
            sellerReal = "急着脱手，价钱合适马上拿走！",
            sellerTreated = "爽快点，晚了这成色就被抢光！",
        },
    },
    shrewd = {
        id = "shrewd", name = "精明算计", col = { 86, 134, 178, 255 },
        initMul = 0.72, maxMul = 1.24, maxPatience = 4, craftBonus = 0.14, smallCost = 1, bigCost = 2,
        likes = { origin = true, cert = true },
        dislikes = { lore = true, qiaose = true },
        lines = {
            intro = "成色不错，不过我只按行价收。",
            raised = "掌柜会做生意，稍微再让步。",
            nearLimit = "再往上就赔本了，到头啦。",
            pitched = "这手切工确有门道，重估！",
            pitchedGood = "矿源凭证过硬，算盘重打，添金！",
            pitchedMiss = "听故事可值不了钱，别虚抬。",
            deal = "算盘对齐，这单划算！",
            walk = "漫天要价，改日再来吧。",
            orderNormal = "按市价开单，工细就准时结账。",
            orderUrgent = "工期紧加了赏，晚了按约扣金。",
            orderCustom = "这件定制要严丝合缝，别糊弄。",
            sellerReal = "照行价让两成，掌柜掌掌眼？",
            sellerTreated = "急需回款才出，不二价看看吧。",
        },
    },
    connoisseur = {
        id = "connoisseur", name = "懂行藏家", col = { 52, 158, 118, 255 },
        initMul = 0.88, maxMul = 1.42, maxPatience = 3, craftBonus = 0.24, smallCost = 1, bigCost = 1,
        likes = { craft = true, qiaose = true, pave = true },
        dislikes = { origin = true },
        lines = {
            intro = "火彩切棱顺眼，有意收归柜中。",
            raised = "佳器难得，愿再添几分润资。",
            nearLimit = "已近我心中最高估价了。",
            pitched = "好工艺！难得一见，重金相求！",
            pitchedGood = "内行手笔！这工值千金，必须加价！",
            pitchedMiss = "老藏家只看眼前这手做工，不听产地。",
            deal = "承蒙割爱，必当珍藏！",
            walk = "缘分未到，另寻别家吧。",
            orderNormal = "劳烦掌柜慢工细活，品相要正。",
            orderUrgent = "赴雅集急用，成色万不可将就。",
            orderCustom = "久闻大名，特来托付这件定制。",
            sellerReal = "旧藏腾柜，诚心寻个懂行买家。",
            sellerTreated = "老物件出手，掌柜不妨细细品。",
        },
    },
    stingy = {
        id = "stingy", name = "锱铢必较", col = { 128, 114, 98, 255 },
        initMul = 0.68, maxMul = 1.08, maxPatience = 3, craftBonus = 0.06, smallCost = 1, bigCost = 3,
        likes = { clean = true, cert = true },
        dislikes = { phenom = true },
        lines = {
            intro = "也就一般品相，这个价肯卖不？",
            raised = "哎哟，勉强挤出几十金……",
            nearLimit = "真一分也掏不出来了！",
            pitched = "行吧行吧，多加一点点。",
            pitchedGood = "难得无裂净润，勉强给你添点！",
            pitchedMiss = "花里胡哨少吹嘘，差点不想谈了！",
            deal = "好歹没吃亏，拿货走人！",
            walk = "心太黑了，买不起买不起！",
            orderNormal = "钱我可数好了，按样做别多收。",
            orderUrgent = "加急费已算满，千万别拖期啊！",
            orderCustom = "定制虽贵点，手艺可得值回价。",
            sellerReal = "少一分都不卖，够便宜你了！",
            sellerTreated = "亏本转出的，别再狠压价啦！",
        },
    },
    wealthy = {
        id = "wealthy", name = "豪阔名流", col = { 196, 146, 48, 255 },
        initMul = 1.04, maxMul = 1.56, maxPatience = 3, craftBonus = 0.18, smallCost = 1, bigCost = 1,
        likes = { phenom = true, origin = true, pave = true },
        dislikes = { clean = true },
        lines = {
            intro = "这件甚合我意，价钱好商量。",
            raised = "爽快添金，配得上这手光彩。",
            nearLimit = "再抬就没意思了，就这价吧。",
            pitched = "原来大有来头，再加润礼！",
            pitchedGood = "稀罕派头！重赏不眨眼，再加一笔！",
            pitchedMiss = "我挑宝贝看排面，少聊琐碎瑕丝。",
            deal = "合该归我，取金来！",
            walk = "扫兴，换下一家银楼！",
            orderNormal = "钱不是问题，只管照体面了做！",
            orderUrgent = "加急重赏！务必准时送到府上。",
            orderCustom = "替我精制一件压场，重金酬谢。",
            sellerReal = "闲置小玩意，你看着给个价吧。",
            sellerTreated = "收着占地方，凑个整数带走吧。",
        },
    },
    easygoing = {
        id = "easygoing", name = "随和熟客", col = { 126, 156, 94, 255 },
        initMul = 0.90, maxMul = 1.26, maxPatience = 4, craftBonus = 0.12, smallCost = 1, bigCost = 2,
        likes = { qiaose = true, color = true, lore = true },
        dislikes = {},
        lines = {
            intro = "常逛贵店，这件看着真喜欢。",
            raised = "好说好说，再多添些心意。",
            nearLimit = "快到预算顶了，看能定吗？",
            pitched = "原来费这么大工夫，值得加！",
            pitchedGood = "听得心里舒坦，多添些讨个好彩！",
            pitchedMiss = "哈哈，这个我不太懂，稍加一点。",
            deal = "开心成交，下回还照顾您！",
            walk = "预算实在超了，改天再看。",
            orderNormal = "掌柜手艺稳，再劳您打一件。",
            orderUrgent = "这回有点赶，辛苦掌柜加个班！",
            orderCustom = "家里有喜事，专门来找您定制！",
            sellerReal = "家传老物件，熟客优先让给您。",
            sellerTreated = "手头紧转给您，您看着拿主意。",
        },
    },
}

local METAL_SHORT = { silver = "925银", gold = "18K金", rose = "玫瑰金", platinum = "铂金" }
local METAL_PROD = { band = "竹节戒", earring = "流苏耳环", bangle = "古法手镯", lock = "平安金锁" }

function M.GetGuestTrait(entity)
    local tid = entity and entity.trait
    if tid and M.BUYER_TRAITS[tid] then
        return M.BUYER_TRAITS[tid]
    end
    local fb = pickClientTrait(entity and entity.client)
    return M.BUYER_TRAITS[fb] or M.BUYER_TRAITS.easygoing
end

function M.OrderSpeakLine(ord)
    local tr = M.GetGuestTrait(ord)
    local L = tr.lines or {}
    if ord and ord.custom then
        return L.orderCustom or L.orderNormal or "劳烦掌柜定制一件。"
    elseif ord and (ord.urgency == "rush" or ord.urgency == "urgent") then
        return L.orderUrgent or L.orderNormal or "烦请掌柜加急赶制。"
    end
    return L.orderNormal or "劳烦掌柜按单制一件。"
end

function M.SellerSpeakLine(sl)
    local tr = M.GetGuestTrait(sl)
    local L = tr.lines or {}
    local treated = (sl and sl.isTreated == true)
        or (sl and sl.piece and type(sl.piece.treat) == "table" and sl.piece.treat.level == "处理")
    if treated then
        return L.sellerTreated or (sl and sl.quote) or "急转一件旧货，掌柜给个价？"
    end
    return L.sellerReal or (sl and sl.quote) or "旧藏腾柜，诚心寻个懂行买家。"
end

function M.OrderSpecSummary(ord)
    ord = ord or {}
    local gWord = ((ord.minGrade or 2) >= 3) and "珍品" or "良品"
    local gVal = gWord .. "起"
    if ord.kind == "gem" then
        local sp = Species.SPECIES[ord.species]
        local spName = (sp and sp.name) or "宝石"
        local mShort = METAL_SHORT[ord.metal] or "18K金"
        local mtW = (ord.mount == "pendant") and "吊坠" or "戒指"
        local mtShort = (ord.mount == "pendant") and "坠" or "戒"
        if ord.halo then
            return {
                itemName = "钻围" .. spName .. mtW,
                minGradeWord = gWord,
                specs = { { "主石", spName }, { "工艺", "钻围光环" }, { "款式", mShort .. mtShort }, { "品级", gVal } },
                specLine = string.format("钻围 · %s · %s", mShort, gVal),
                shortLine = "钻围·" .. gVal,
            }
        else
            local cutW = CUT_SHORT[ord.cut] or "不限"
            return {
                itemName = spName .. mtW,
                minGradeWord = gWord,
                specs = { { "主石", spName }, { "切工", cutW }, { "款式", mShort .. mtShort }, { "品级", gVal } },
                specLine = string.format("%s · %s · %s", cutW, mShort, gVal),
                shortLine = cutW .. "·" .. gVal,
            }
        end
    elseif ord.kind == "jade" then
        local sDef = JadeData.STONES[ord.stone] or JadeData.STONES.jade
        local pDef = JadeData.PRODUCTS[ord.product] or JadeData.PRODUCTS.buckle
        local sName = sDef.name or sDef.prefix or "玉石"
        local pName = pDef.name or "玉件"
        return {
            itemName = (sDef.prefix or sDef.name or "") .. pName,
            minGradeWord = gWord,
            specs = { { "玉料", sName }, { "器型", pName }, { "品级", gVal } },
            specLine = string.format("%s · %s", pName, gVal),
            shortLine = gVal,
        }
    elseif ord.kind == "metal" then
        local mShort = METAL_SHORT[ord.metal] or "18K金"
        local pName = (MetalData.PRODUCTS and MetalData.PRODUCTS[ord.product] and MetalData.PRODUCTS[ord.product].name) or METAL_PROD[ord.product] or "金饰"
        return {
            itemName = MetalData.MetalPieceName(ord.metal, ord.product, nil),
            minGradeWord = gWord,
            specs = { { "金料", mShort }, { "款式", pName }, { "品级", gVal } },
            specLine = string.format("%s · %s · %s", mShort, pName, gVal),
            shortLine = gVal,
        }
    elseif ord.kind == "multi" then
        local mel = ord.melee or "diamond"
        local word = (mel == "diamond") and "满钻" or ((MultiData.SHORT[mel] or "碎钻") .. "排")
        return {
            itemName = word .. "手链",
            minGradeWord = gWord,
            specs = { { "配石", word }, { "款式", "网球手链" }, { "品级", gVal } },
            specLine = string.format("%s · 网球链 · %s", word, gVal),
            shortLine = gVal,
        }
    end
    return {
        itemName = ord.title or "定制件",
        minGradeWord = gWord,
        specs = { { "品级", gVal } },
        specLine = gVal,
        shortLine = gVal,
    }
end

-- A2：从作品真实属性提炼 2~3 个可讲工艺卖点（只列作品真具备的）
---@param piece table|nil
---@return table[]
function M.PitchPoints(piece)
    if not piece then return {} end
    local pts = {}
    local cb = CertData.GetBonus(piece)
    if cb then
        pts[#pts + 1] = { id = "cert", label = cb.pitchLabel, bonus = cb.pitchBonus }
    end
    if piece.phenom or piece.rare then
        pts[#pts + 1] = { id = "phenom", label = piece.phenomName or "天然异象", bonus = 0.08 }
    end
    if (piece.qiaose or 0) >= 0.45 then
        pts[#pts + 1] = { id = "qiaose", label = "俏色巧雕", bonus = (piece.qiaose >= 0.72) and 0.07 or 0.04 }
    end
    if type(piece.halo) == "table" or piece.kind == "multi" then
        local c = type(piece.halo) == "table" and (piece.halo.craft or 0.85) or (piece.craft or 0.85)
        pts[#pts + 1] = { id = "pave", label = "精工微镶", bonus = c >= 0.92 and 0.06 or 0.04 }
    end
    if piece.originName and piece.originName ~= "" then
        pts[#pts + 1] = { id = "origin", label = "名矿出身", bonus = 0.05 }
    end
    if (piece.kind == "jade" and not piece.cracked and (piece.cotton or 0) < 0.12)
        or (piece.kind ~= "jade" and not piece.crackInside and (piece.clarity or 0.1) <= 0.10) then
        pts[#pts + 1] = { id = "clean", label = "净度无裂", bonus = 0.05 }
    end
    if (piece.grade or 0) >= 3 or (piece.carveQ or 0) >= 0.80 or (piece.polish or 0) >= 0.92 then
        local clbl = (piece.product == "carving" and "精工浮雕") or (piece.kind == "jade" and "油润起光") or "切棱锐利"
        pts[#pts + 1] = { id = "craft", label = clbl, bonus = 0.06 }
    end
    if piece.kind == "jade" and (piece.zhong or 0) >= 0.70 or piece.kind == "gem" and (piece.sat or 0) >= 0.95 or (piece.green or 0) >= 0.70 then
        pts[#pts + 1] = { id = "color", label = "色水饱满", bonus = 0.05 }
    elseif piece.kind == "metal" then
        pts[#pts + 1] = { id = "craft", label = "足金足工", bonus = 0.06 }
    end
    if #pts < 3 and (piece.product == "carving" or piece.product == "buckle" or piece.kind == "multi") then
        pts[#pts + 1] = { id = "lore", label = "吉庆寓意", bonus = 0.04 }
    end
    if #pts < 2 then
        pts[#pts + 1] = { id = "craft", label = "匠心手艺", bonus = 0.03 }
    end
    local out = {}
    for i = 1, min(3, #pts) do out[i] = pts[i] end
    return out
end

local function sellablePieces()
    local out = {}
    for _, p in ipairs(Store.CabinetPieces()) do
        if not p.master then out[#out + 1] = p end
    end
    return out
end

local function makeBuyerEntry(piece, day, seq, fame)
    local rng = Judge.Rng((day * 919 + seq * 197 + (fame or 0) * 13) & 0xFFFFFFFF)
    local client = CLIENT_POOL[floor(rng() * #CLIENT_POOL) + 1]
    local traitId = TRAIT_ORDER[floor(rng() * #TRAIT_ORDER) + 1]
    local tr = M.BUYER_TRAITS[traitId]
    local baseVal = max(100, floor(piece.price or 400))
    local cb = CertData.GetBonus(piece)
    local initAdd = cb and cb.buyerInitBonus or 0.0
    local maxAdd = cb and cb.buyerMaxBonus or 0.0
    local offer = max(60, floor(baseVal * (tr.initMul + initAdd) / 10) * 10)
    local showcaseBonus = (Config.HasAbility(Store.state, "cabinet") and Store.state.showcasePieceId and Store.IsInCabinet(Store.FindPiece(Store.state.showcasePieceId))) and 0.05 or 0.0
    local maxP = max(offer + 20, floor(baseVal * (tr.maxMul + showcaseBonus + maxAdd) / 10) * 10)
    return {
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
end

local function findBuyerById(buyerId)
    for _, it in ipairs(Store.state.buyers or {}) do
        if it.id == buyerId then return it end
    end
    return nil
end

local function markQueueHandled(kind, refId)
    for _, q in ipairs(Store.state.parlorQueue or {}) do
        if not q.handled and q.kind == kind and q.refId == refId then
            q.handled = true
            break
        end
    end
end

function M.DailyGuestRange(fame)
    fame = tonumber(fame) or (Store.state and Store.state.fame) or 0
    if fame >= 320 then return 6, 10 end
    if fame >= 150 then return 5, 8 end
    if fame >= 60 then return 4, 6 end
    if fame >= 20 then return 3, 5 end
    return 2, 4
end

function M.EnsureBuyers(day)
    day = (type(day) == "number") and day or Store.state.day or 1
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
            if b.state == "sold" or b.state == "dismissed" or not Store.IsInCabinet(Store.FindPiece(b.pieceId)) then
                table.remove(list, i)
            end
        end
    end
    return list
end

function M.HaggleAction(buyerId, action, pointId)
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
        local trKnown = type(p.treat) == "table" and p.treat.known
        if type(p.treat) == "table" and p.treat.level == "处理" and not trKnown then
            local detChance = (b.trait == "connoisseur") and 0.60 or 0.15
            local rng = Judge.Rng(((Store.state.day or 1) * 313 + (p.seed or 17) * 29) & 0xFFFFFFFF)
            if rng() < detChance then
                p.treat.known = true
                M.RefreshPieceAppraisal(p)
                M.AddFame(-15, "售出未明示处理货被识破")
                b.state = "walked"
                b.moodLine = "这成色不对！竟拿处理货充真品！"
                Store.MarkDirty()
                Store.Flush()
                return true, "fake_caught", { fameLoss = 15 }
            else
                local price = floor(b.offer or b.baseVal)
                Store.state.lab = Store.state.lab or { tools = { loupe = 1, uv = 0, spec = 0 }, liabilities = {} }
                Store.state.lab.liabilities = Store.state.lab.liabilities or {}
                Store.state.lab.liabilities[#Store.state.lab.liabilities + 1] = {
                    pieceName = p.name or "处理藏品",
                    price = price,
                    dueDay = (Store.state.day or 1) + 2 + floor(rng() * 3),
                    client = b.client,
                }
                Store.state.stats.fakesSold = (Store.state.stats.fakesSold or 0) + 1
            end
        end
        local price = floor(b.offer or b.baseVal)
        local cb = CertData.GetBonus(p)
        local fameGain = max(4, floor((p.grade or 2) * 4 + (price > b.baseVal and 3 or 0) + (cb and cb.fameBonus or 0)))
        Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
        M.RecordPieceSold(p, price, "前厅议价")
        Store.RemovePiece(b.pieceId)
        M.AddMoney(price, "前厅议价：" .. (p.name or ""))
        M.AddFame(fameGain, "前厅议价：" .. (p.name or ""))
        b.state = "sold"
        b.moodLine = tr.lines.deal
        markQueueHandled("buyer", b.id)
        Store.MarkDirty()
        Store.Flush()
        return true, "sold", { price = price, fame = fameGain }
    elseif action == "pitch" then
        if b.pitched then return false, "已展示工艺" end
        local pts = M.PitchPoints(p)
        ---@type table|nil
        local chosen = pts and pts[1] or nil
        if pointId then
            for _, pt in ipairs(pts) do
                if pt.id == pointId then chosen = pt; break end
            end
        end
        local cutKey = p.kind == "jade" and "jade" or (p.cut or "round")
        local mInfo = Config.CutMasteryInfo(Store.state, cutKey)
        local mBonus = min(0.03, (mInfo and mInfo.masteryLv or 0) * 0.01)
        local basePct = tr.craftBonus + (chosen and chosen.bonus or 0.05) + mBonus
        local fit = "neutral"
        local fitMul = 1.0
        if chosen and tr.likes and tr.likes[chosen.id] then
            fit = "hit"
            fitMul = 1.5
            b.moodLine = tr.lines.pitchedGood or tr.lines.pitched
        elseif chosen and tr.dislikes and tr.dislikes[chosen.id] then
            fit = "miss"
            fitMul = 0.5
            b.patience = max(0, (b.patience or tr.maxPatience) - 1)
            b.moodLine = tr.lines.pitchedMiss or tr.lines.pitched
        else
            b.moodLine = tr.lines.pitched
        end
        local bonusPct = basePct * fitMul
        local addMax = max(20, floor(b.baseVal * bonusPct / 10) * 10)
        b.maxPrice = b.maxPrice + addMax
        local addOffer = max(20, floor(b.baseVal * bonusPct * 0.68 / 10) * 10)
        b.offer = min(b.maxPrice, b.offer + addOffer)
        b.pitched = true
        Store.MarkDirty()
        return true, "pitched", {
            offer = b.offer,
            fit = fit,
            pointId = chosen and chosen.id,
            pointLabel = chosen and chosen.label,
            patience = b.patience,
        }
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
    local cb = CertData.GetBonus(piece)
    local certCeil = cb and cb.vipBonus or 0.0
    local certOpen = certCeil * 0.5
    local rng = Judge.Rng(((piece.seed or 41) + (Store.state.day or 1) * 73) & 0xFFFFFFFF)

    local picked, used = {}, {}
    while #picked < 3 do
        local idx = floor(rng() * #VIP_BUYER_POOL) + 1
        if not used[idx] then
            used[idx] = true
            local tpl = VIP_BUYER_POOL[idx]
            local bid = floor(baseVal * (tpl.openMul + certOpen + rng() * 0.14) / 50) * 50
            local ceilP = floor(baseVal * (tpl.ceilMul + fameBonus + uniqBonus + certCeil + rng() * 0.25) / 50) * 50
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
        M.AddMoney(price, "包厢抢拍：" .. (p.name or ""))
        M.AddFame(fameGain, "包厢抢拍：" .. (p.name or ""))
        Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
        M.RecordPieceSold(p, price, "包厢抢拍")
        Store.MarkDirty()
        Store.Flush()
        return true, "sold", { price = price, fame = fameGain, buyer = bidders[sess.leadIdx] }
    end
    return false, "无效操作"
end

-- ---------------------------------------------------------------------------
-- A1 · 夜市图录多方举牌竞拍（跟 / 加一档 / 放弃）
-- ---------------------------------------------------------------------------
function M.StartAuctionLotBid(lotIdx)
    if not M.IsAuctionDay() then return false, "未到拍卖日" end
    local auc = M.EnsureAuction()
    local lot = auc.lots and auc.lots[lotIdx or 1]
    if not lot then return false, "拍品无效" end
    if lot.bought then return false, "该拍品已落槌" end

    local rng = Judge.Rng(((auc.targetDay or 7) * 521 + (lot.idx or 1) * 89 + (Store.state.fame or 0) * 7) & 0xFFFFFFFF)
    local picked, used = {}, {}
    while #picked < 3 do
        local idx = floor(rng() * #VIP_BUYER_POOL) + 1
        if not used[idx] then
            used[idx] = true
            local tpl = VIP_BUYER_POOL[idx]
            ---@type number
            local pref = 0.0
            if tpl.client == "南市玉器行" and (lot.kind == "jade" or lot.lotType == "famous_rough") then
                pref = 0.15
            elseif tpl.client == "城东藏家" and (lot.kind == "gem" or lot.hasCert) then
                pref = 0.18
            elseif tpl.client == "茶馆古玩客" then
                pref = (lot.lotType == "piece" and not lot.hasCert) and 0.14 or (lot.lotType == "famous_rough" and -0.10 or 0.04)
            elseif tpl.client == "沈氏婚庆" and (lot.lotType == "piece" or lot.lotType == "famous_rough") then
                pref = 0.14
            end
            local ceilP = Config.RoundPrice((lot.estPrice or 2000) * (0.90 + rng() * 0.70 + pref))
            local startP = lot.startPrice or Config.RoundPrice((lot.estPrice or 2000) * 0.75)
            picked[#picked + 1] = {
                client = tpl.client,
                tag = tpl.tag,
                bid = startP,
                ceilPrice = max(startP + 150, ceilP),
                quote = tpl.intro,
                dropped = false,
            }
        end
    end

    local openIdx, bestCeil = 1, 0
    for i, bd in ipairs(picked) do
        if bd.ceilPrice > bestCeil then bestCeil = bd.ceilPrice; openIdx = i end
    end
    local openPrice = lot.startPrice or 1000
    for i, bd in ipairs(picked) do
        if i == openIdx then
            bd.bid = openPrice
            bd.quote = "我先应价开盘！"
        else
            bd.bid = 0
        end
    end

    local step = max(50, Config.RoundPrice((lot.estPrice or 2000) * 0.08))
    return true, {
        lotIdx = lot.idx,
        lot = lot,
        bidders = picked,
        currentBid = openPrice,
        step = step,
        leadIdx = openIdx,
        playerLeading = false,
        round = 1,
        closed = false,
    }
end

function M.AuctionBidAction(sess, action)
    if not sess or sess.closed then return false, "竞拍已结束" end
    local lot = sess.lot
    if not lot or lot.bought then
        sess.closed = true
        return false, "拍品已成交"
    end

    if action == "fold" then
        sess.closed = true
        lot.bought = true
        lot.soldTo = "rival"
        lot.finalPrice = sess.currentBid
        Store.MarkDirty()
        return true, "folded", { price = sess.currentBid, lot = lot }
    end

    if action ~= "follow" and action ~= "raise" then
        return false, "无效出价"
    end

    local step = max(50, sess.step or 100)
    local mult = (action == "raise") and 2 or 1
    local want = sess.currentBid + step * mult
    if (Store.state.money or 0) < want then
        return false, string.format("资金不足（需 %s 元）", Config.FmtMoney(want))
    end

    sess.currentBid = want
    sess.playerLeading = true
    sess.leadIdx = 0
    sess.round = (sess.round or 1) + 1

    local bidders = sess.bidders or {}
    local bestIdx, bestCeil = nil, 0
    for i, bd in ipairs(bidders) do
        if not bd.dropped then
            local limitNeed = (action == "raise") and (want + step * 1.45) or (want + step)
            if bd.ceilPrice < limitNeed then
                bd.dropped = true
                bd.quote = "超出预算，让与掌柜。"
            elseif bd.ceilPrice > bestCeil then
                bestCeil = bd.ceilPrice
                bestIdx = i
            end
        end
    end

    if bestIdx then
        local bd = bidders[bestIdx]
        local counter = min(bd.ceilPrice, want + step)
        counter = max(want + 50, floor(counter / 50) * 50)
        if counter <= bd.ceilPrice then
            bd.bid = counter
            bd.quote = "这件志在必得，我再跟一口！"
            sess.currentBid = counter
            sess.leadIdx = bestIdx
            sess.playerLeading = false
            return true, "rival_bid", { who = bd.client, bid = counter, lot = lot }
        else
            bd.dropped = true
            bd.quote = "已达顶价，不跟了。"
        end
    end

    -- 全部对手弃权，玩家成交
    local okPay, err = M.SpendMoney(want, "夜市竞拍：" .. (lot.title or ""))
    if not okPay then return false, err end
    lot.bought = true
    lot.soldTo = "player"
    lot.finalPrice = want
    sess.closed = true
    if lot.lotType == "piece" and lot.piece then
        lot.piece.costPaid = want
        lot.piece.id = lot.piece.id or Store.NewId()
        Store.AddPiece(lot.piece)
    elseif lot.rough then
        lot.rough.costPaid = want
        Store.AddWarehouseRough(lot.rough)
    end
    local auc = M.EnsureAuction()
    if lot.idx == 1 then auc.bought = true end
    Store.MarkDirty()
    Store.Flush()
    return true, "won", { price = want, lot = lot }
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
        return false, string.format("资金不足（需 %s 元）", Config.FmtMoney(cost))
    end
    M.SpendMoney(cost, "解锁矿区：" .. d.name)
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
    local cost = d.leaseCost or 12000
    if (Store.state.money or 0) < cost then
        return false, string.format("资金不足（需 %s 元）", Config.FmtMoney(cost))
    end
    M.SpendMoney(cost, "承包矿区：" .. d.name)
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

-- ---------------------------------------------------------------------------
-- 鉴伪卖货客与 3D 实验室仪器 / 送检 / 售后赔付机制
-- ---------------------------------------------------------------------------
function M.RefreshPieceAppraisal(piece)
    if not piece then return nil end
    local out
    if piece.kind == "jade" then
        out = Judge.JudgeJade({
            stone = piece.stone or "jade",
            zhong = piece.zhong or 0.7,
            hue = piece.hue or "green",
            green = piece.green or 0.7,
            cotton = piece.cotton or 0.08,
            dirt = piece.dirt or 0,
            moss = piece.moss or 0,
            cracked = piece.cracked or false,
            crackCount = piece.crackCount or (piece.cracked and 1 or 0),
            majorCracks = piece.majorCracks,
            minorCracks = piece.minorCracks,
            phenom = piece.phenom,
            polish = piece.polish or 0.92,
            shape = piece.shape or 1.0,
            product = piece.product or "buckle",
            metal = piece.metal,
            relicMul = piece.relicMul,
            treat = piece.treat,
        })
    elseif piece.kind == "gem" then
        out = Judge.JudgeGem({
            species = piece.species or "ruby",
            sat = piece.sat or 1.0,
            clarity = piece.clarity or 0.08,
            rare = piece.rare,
            phenom = piece.phenom or piece.rare,
            crackInside = piece.crackInside,
            crackSevere = piece.crackSevere,
            tierErr = piece.tierErr or { crown = 0.03, pav = 0.03 },
            polish = piece.polish or 0.92,
            carat = piece.carat or piece.ct or 1.2,
            cut = piece.cut or "round",
            kind = piece.mount or "ring",
            metal = piece.metal or "gold",
            treat = piece.treat,
        })
    elseif piece.kind == "metal" then
        out = MetalData.JudgeMetal(piece)
    elseif piece.kind == "multi" and piece.seats then
        local seats, n = MultiData.DecodeSeats(piece.seats)
        local ev = MultiData.Evaluate(seats, n)
        out = MultiData.JudgeTennis(ev, piece.craft or 0.85, piece.metal or "gold", piece.product or "tennis", piece.accessory)
    elseif piece.kind == "bracelet" then
        out = require("Data/BeadData").JudgeBracelet(piece)
    end
    if out then
        piece.basePrice = out.value
        local vMul = CertData.ValMul(piece)
        piece.price = (vMul > 1.0) and Config.RoundPrice(out.value * vMul) or out.value
        if type(piece.cert) == "table" then
            piece.cert.price = piece.price
        end
        piece.grade = out.grade
        piece.score = out.q
        piece.unique = out.unique
        piece.phenomName = out.phenomName
    end
    return out
end

local DOWNGRADE_PROD = { bangle = "plaque", plaque = "buckle", buckle = "cabochon" }

local function makeSellerPiece(seed, isTreated, forceKind, tier, budgetCap)
    tier = tier or 4
    local rng = Judge.Rng((seed * 7919 + 41) & 0xFFFFFFFF)
    local pickJade = (forceKind == "jade") or (forceKind ~= "gem" and rng() < 0.55)
    local piece, apparentA, treat
    if pickJade then
        local stonePool = (tier <= 1) and { "jade", "nanhong", "lapis", "hetian" }
            or ((tier == 2) and { "jade", "hetian", "nanhong", "lapis", "jixue" } or { "jade", "hetian", "jixue", "nanhong", "lapis" })
        local stKey = (forceKind == "jade" and "jade") or stonePool[floor(rng() * #stonePool) + 1]
        local r = JadeData.MakeJadeRough(seed, { stone = stKey })
        local prods = JadeData.ProductsForStone(stKey)
        local prod = prods[floor(rng() * #prods) + 1]
        if tier <= 1 and prod == "bangle" then
            prod = ({ "cabochon", "buckle", "plaque" })[floor(rng() * 3) + 1]
        end
        local zHi = tier <= 1 and 0.44 or (tier == 2 and 0.66 or (tier == 3 and 0.82 or 0.94))
        local zLo = tier <= 1 and 0.20 or (tier == 2 and 0.34 or (tier == 3 and 0.50 or 0.55))
        local z = min(zHi, max(zLo, (r.zhong or 0.45) + (tier <= 1 and -0.05 or 0.10)))
        local greenAmt = min(tier <= 1 and 0.36 or 0.85, r.colorAmt or r.green or 0.42)
        local cotton = max(0.02, ((r.J and r.J.cotton) or 0.14) * 0.35)
        if isTreated then
            if stKey ~= "jade" and stKey ~= "nanhong" then
                stKey = "jade"
                r = JadeData.MakeJadeRough(seed, { stone = "jade" })
            end
            prod = (tier <= 1)
                and ({ "cabochon", "buckle", "plaque" })[floor(rng() * 3) + 1]
                or ({ "buckle", "plaque", "bangle" })[floor(rng() * 3) + 1]
            z = min(zHi + 0.04, z + 0.10)
            cotton = max(0.01, cotton * 0.3)
            treat = {
                kind = "b_jade",
                level = "处理",
                tells = { loupe = rng() < 0.55, uv = rng() < 0.88, spec = true },
                spots3D = { { 0.42, 0.24, -0.62 }, { -0.36, 0.16, -0.58 } },
                found = { loupe = false, uv = false, spec = false },
                known = false,
                trueMul = floor((0.06 + rng() * 0.04) * 100) / 100,
            }
        end
        piece = {
            id = Store.NewId(),
            kind = "jade",
            stone = stKey,
            product = prod,
            hue = r.hue or DEFAULT_STONE_HUE[stKey] or "green",
            zhong = z,
            green = greenAmt,
            cotton = cotton,
            cracked = false,
            polish = 0.90 + rng() * 0.08,
            shape = 1.0,
            metal = (prod == "cabochon" and tier >= 2 and rng() < 0.55) and "gold" or nil,
            seed = seed,
            J = r.J,
            treat = treat,
        }
        local out
        for _ = 1, 8 do
            out = Judge.JudgeJade(piece)
            if not budgetCap or out.value * 0.80 <= budgetCap then break end
            if DOWNGRADE_PROD[piece.product] then
                piece.product = DOWNGRADE_PROD[piece.product]
            else
                piece.zhong = max(0.14, piece.zhong * 0.76)
                piece.green = max(0.08, piece.green * 0.76)
            end
        end
        piece.name = JadeData.JadeName(piece)
        apparentA = out.value
        piece.price = apparentA
        piece.apparentPrice = apparentA
        piece.grade = out.grade
        piece.score = out.q
        piece.unique = out.unique
        piece.phenomName = out.phenomName
    else
        local isOil = (not isTreated) and tier >= 2 and (rng() < 0.28)
        local gemPool = (tier <= 1) and { "amethyst", "aquamarine", "topaz", "tourmaline", "tanzanite", "moonstone" }
            or ((tier == 2) and { "tourmaline", "tanzanite", "emerald", "sapphire", "ruby", "opal", "demantoid" }
                or ((tier == 3) and { "ruby", "sapphire", "emerald", "spinel", "padparadscha", "diamond" }
                    or { "ruby", "sapphire", "emerald", "spinel", "padparadscha", "diamond" }))
        local treatPool = (tier <= 1) and { "topaz", "tourmaline", "tanzanite" } or { "ruby", "sapphire", "tourmaline" }
        local spId = isOil and "emerald" or (isTreated and treatPool[floor(rng() * #treatPool) + 1] or gemPool[floor(rng() * #gemPool) + 1])
        local r = Rough.MakeRough(seed, { force = spId })
        local carat = (tier <= 1 and (0.55 + rng() * 0.55) or (0.85 + rng() * 1.25))
        local clarity = max(0.02, (r.clarity or 0.14) * (isTreated and 0.25 or 0.55))
        local err = 0.02 + rng() * 0.04
        local cutId = rng() < 0.55 and "round" or "oval"
        local mountId = rng() < 0.65 and "ring" or "pendant"
        local metalId = (tier <= 1 and (spId == "amethyst" or spId == "aquamarine" or spId == "moonstone")) and "silver" or (rng() < 0.7 and "gold" or "platinum")
        if isTreated then
            treat = {
                kind = "lead_glass",
                level = "处理",
                tells = { loupe = rng() < 0.65, uv = rng() < 0.35, spec = true },
                spots3D = { { 0.30, 0.22, -0.24 }, { -0.26, 0.18, -0.22 } },
                found = { loupe = false, uv = false, spec = false },
                known = false,
                trueMul = floor((0.08 + rng() * 0.04) * 100) / 100,
            }
        elseif isOil then
            treat = {
                kind = "oil",
                level = "优化",
                tells = { loupe = true, uv = rng() < 0.50, spec = true },
                spots3D = { { 0.18, 0.24, -0.20 } },
                found = { loupe = false, uv = false, spec = false },
                known = false,
                trueMul = 0.90,
            }
        end
        piece = {
            id = Store.NewId(),
            kind = "gem",
            species = spId,
            cut = cutId,
            mount = mountId,
            metal = metalId,
            prongs = 4,
            sat = r.sat or 1.0,
            clarity = clarity,
            cloud = 0.0,
            carat = floor(carat * 100) / 100,
            tierErr = { crown = err, pavilion = err },
            polish = 0.92,
            seed = seed,
            treat = treat,
        }
        local out
        for _ = 1, 8 do
            out = Judge.JudgeGem({
                species = spId, sat = piece.sat, clarity = clarity, tierErr = piece.tierErr,
                polish = piece.polish, carat = piece.carat, cut = cutId, kind = mountId, metal = piece.metal,
            })
            if not budgetCap or out.value * 0.80 <= budgetCap then break end
            if piece.metal ~= "silver" then
                piece.metal = "silver"
            else
                piece.carat = max(0.25, floor(piece.carat * 0.72 * 100) / 100)
            end
        end
        piece.name = Judge.PieceName({ species = spId, kind = mountId, metal = piece.metal })
        apparentA = out.value
        piece.price = apparentA
        piece.apparentPrice = apparentA
        piece.grade = out.grade
        piece.score = out.q
    end
    return piece, apparentA, rng
end

local function makeSellerEntry(day, seq, fame)
    fame = tonumber(fame) or (Store.state and Store.state.fame) or 0
    local cash = max(800, floor((Store.state and Store.state.money) or Config.START_MONEY))
    local progTier = M.GetProgressTier()
    local tier, budgetCap
    if day == 1 then
        tier = 1
        budgetCap = min(1600, max(700, floor(cash * 0.55)))
    elseif progTier <= 1 and fame < 20 then
        tier, budgetCap = 1, min(6000, max(1400, floor(cash * 0.68)))
    elseif progTier <= 2 and fame < 60 then
        tier, budgetCap = 2, min(24000, max(3500, floor(cash * 0.78)))
    elseif progTier <= 3 and fame < 150 then
        tier, budgetCap = 3, min(90000, max(12000, floor(cash * 0.85)))
    else
        tier, budgetCap = 4, min(350000, max(35000, floor(cash * 0.90)))
    end
    local treatRate = (fame >= 150) and 0.45 or 0.35
    local seed = (day * 733 + seq * 211 + fame * 7) & 0xFFFFFFFF
    local rng = Judge.Rng(seed)
    local isTreated = (seq == 1 and day == 1) and true or (rng() < treatRate)
    local forceKind = (seq == 1 and day == 1) and "jade" or nil
    local piece, A, pr = makeSellerPiece(seed, isTreated, forceKind, tier, budgetCap)
    local askMul = isTreated and (0.62 + pr() * 0.16) or (0.45 + pr() * 0.20)
    local ask = max(120, Config.RoundPrice(A * askMul))
    if budgetCap and ask > budgetCap then
        ask = max(120, Config.RoundPrice(budgetCap))
    end
    local client = CLIENT_POOL[floor(pr() * #CLIENT_POOL) + 1]
    local trait = pickClientTrait(client, pr)
    local slObj = {
        id = string.format("sell_%d_%d", day, seq),
        client = client,
        trait = trait,
        isTreated = isTreated == true,
        state = "active",
        ask = ask,
        apparentPrice = A,
        haggled = false,
        piece = piece,
    }
    slObj.quote = M.SellerSpeakLine(slObj)
    return slObj
end

function M.EnsureSellers(day)
    day = (type(day) == "number") and day or Store.state.day or 1
    Store.state.sellers = type(Store.state.sellers) == "table" and Store.state.sellers or {}
    local list = Store.state.sellers
    if (Store.state.sellersDay or 0) ~= day then
        list = {}
        Store.state.sellers = list
        Store.state.sellersDay = day
        Store.MarkDirty()
    end
    return list
end

function M.EnsureParlorQueue(day)
    day = (type(day) == "number") and day or Store.state.day or 1
    if (Store.state.parlorDay or 0) == day and type(Store.state.parlorQueue) == "table" and #Store.state.parlorQueue > 0 then
        return Store.state.parlorQueue
    end
    local fame = Store.state.fame or 0
    local rng = Judge.Rng((day * 811 + fame * 17 + 53) & 0xFFFFFFFF)
    local lo, hi = M.DailyGuestRange(fame)
    local total = lo + floor(rng() * (hi - lo + 1))

    local sellerCnt = (total >= 5 and rng() < 0.55) and 2 or 1
    local commCnt = max(1, min(total - sellerCnt, floor(total * 0.40 + rng() * 0.6)))
    local cands = sellablePieces()
    local buyerCnt = min(#cands, max(0, total - sellerCnt - commCnt))
    local rem = total - sellerCnt - commCnt - buyerCnt
    if rem > 0 then
        commCnt = commCnt + rem
    end

    local buyers = {}
    local usedPiece = {}
    for seq = 1, buyerCnt do
        local avail = {}
        for _, p in ipairs(cands) do
            if not usedPiece[p.id] then avail[#avail + 1] = p end
        end
        if #avail == 0 then break end
        local pick = avail[floor(rng() * #avail) + 1]
        usedPiece[pick.id] = true
        buyers[#buyers + 1] = makeBuyerEntry(pick, day, seq, fame)
    end
    while #buyers < buyerCnt do
        commCnt = commCnt + 1
        buyerCnt = buyerCnt - 1
    end

    local sellers = {}
    for seq = 1, sellerCnt do
        sellers[#sellers + 1] = makeSellerEntry(day, seq, fame)
    end

    local items = {}
    for ci = 1, commCnt do
        local first = (day == 1 and ci == 1 and fame < 20 and (Store.state.stats.sold or 0) == 0)
        local ord = buildOrder(day * 101 + ci * 37 + fame, fame, first, day)
        items[#items + 1] = { kind = "commission", order = ord, handled = false }
    end
    for _, b in ipairs(buyers) do
        items[#items + 1] = { kind = "buyer", refId = b.id, handled = false }
    end
    for _, s in ipairs(sellers) do
        items[#items + 1] = { kind = "seller", refId = s.id, handled = false }
    end

    local startIdx = (day == 1 and (Store.state.stats.sold or 0) == 0 and #items > 1) and 2 or 1
    for i = #items, startIdx + 1, -1 do
        local j = startIdx + floor(rng() * (i - startIdx + 1))
        items[i], items[j] = items[j], items[i]
    end

    Store.state.buyers = buyers
    Store.state.buyersDay = day
    Store.state.sellers = sellers
    Store.state.sellersDay = day
    Store.state.parlorQueue = items
    Store.state.parlorDay = day
    Store.state.parlorTotal = #items
    Store.MarkDirty()
    return items
end

local function materializeQueueGuest(q, idx)
    if not q or q.handled then return nil end
    if q.kind == "buyer" then
        local b = findBuyerById(q.refId)
        local cand = b and b.state ~= "sold" and b.state ~= "dismissed" and Store.FindPiece(b.pieceId) or nil
        local p = (cand and Store.IsInCabinet(cand)) and cand or nil
        if not b or not p then
            q.handled = true
            return nil
        end
        return { guestType = "buyer", queueIdx = idx, buyer = b, piece = p }
    elseif q.kind == "seller" then
        local s = M.FindSeller(q.refId)
        if not s or s.state ~= "active" or not s.piece then
            q.handled = true
            return nil
        end
        return { guestType = "seller", queueIdx = idx, seller = s, piece = s.piece }
    elseif q.kind == "commission" and q.order then
        return { guestType = "commission", queueIdx = idx, order = q.order }
    end
    q.handled = true
    return nil
end

function M.GetCurrentParlorGuest()
    local qList = Store.state.parlorQueue or {}
    local total = max(#qList, Store.state.parlorTotal or #qList)
    local curGuest = nil
    local handledCnt = 0
    for idx, q in ipairs(qList) do
        if not q.handled then
            local g = materializeQueueGuest(q, idx)
            if g and not curGuest then
                curGuest = g
            end
        end
        if q.handled then
            handledCnt = handledCnt + 1
        end
    end
    if not curGuest then
        return nil, total, total, 0
    end
    local remaining = max(0, total - handledCnt)
    return curGuest, min(total, handledCnt + 1), total, remaining
end

function M.GetParlorGuests()
    local out = {}
    for idx, q in ipairs(Store.state.parlorQueue or {}) do
        local g = materializeQueueGuest(q, idx)
        if g then out[#out + 1] = g end
    end
    return out
end

function M.DismissBuyer(buyerId)
    local b = findBuyerById(buyerId)
    if not b then return false end
    if b.state ~= "sold" then
        b.state = "dismissed"
    end
    markQueueHandled("buyer", buyerId)
    Store.MarkDirty()
    Store.Flush()
    return true
end

function M.FinishWalkedBuyer(buyerId)
    local b = findBuyerById(buyerId)
    if b and b.state == "walked" then
        b.state = "dismissed"
    end
    markQueueHandled("buyer", buyerId)
    Store.MarkDirty()
    Store.Flush()
    return true
end

function M.FindSeller(sellerId)
    for _, s in ipairs(Store.state.sellers or {}) do
        if s.id == sellerId then return s end
    end
    return nil
end

function M.BuyFromSeller(sellerId, customPrice)
    local s = M.FindSeller(sellerId)
    if not s or s.state ~= "active" or not s.piece then return false, "卖货客已离开" end
    local price = floor(customPrice or s.ask or 0)
    if not M.SpendMoney(price, "前厅收货：" .. (s.piece.name or "")) then
        return false, string.format("现金不足 %s 元", Config.FmtMoney(price))
    end
    local p = s.piece
    p.bought = { from = "卖货客·" .. (s.client or ""), price = price, day = Store.state.day or 1 }
    p.costPaid = price
    M.RefreshPieceAppraisal(p)
    local _, inVault = Store.AddPiece(p)
    s.state = "bought"
    markQueueHandled("seller", sellerId)
    Store.MarkDirty()
    Store.Flush()
    return true, p, price, inVault
end

function M.RefuseSeller(sellerId)
    local s = M.FindSeller(sellerId)
    if not s or s.state ~= "active" then return false end
    s.state = "refused"
    markQueueHandled("seller", sellerId)
    local p = s.piece
    local lab = Store.state.lab or { caughtToday = 0, caughtDay = 0 }
    Store.state.lab = lab
    local day = Store.state.day or 1
    if (lab.caughtDay or 0) ~= day then
        lab.caughtDay = day
        lab.caughtToday = 0
    end
    local bonus = 0
    if p and p.treat and p.treat.known and p.treat.level == "处理" then
        Store.state.stats.fakesCaught = (Store.state.stats.fakesCaught or 0) + 1
        Achievements.CheckFakes(Store.state.stats.fakesCaught)
        if (lab.caughtToday or 0) < 2 then
            lab.caughtToday = (lab.caughtToday or 0) + 1
            bonus = 3
            M.AddFame(bonus, "好眼力拒收处理货")
        end
    end
    Store.MarkDirty()
    Store.Flush()
    return true, bonus
end

function M.HaggleSeller(sellerId)
    local s = M.FindSeller(sellerId)
    if not s or s.state ~= "active" or not s.piece then return false, "卖货客已离开" end
    local tr = s.piece.treat
    if type(tr) == "table" and tr.known and tr.level == "处理" then
        local low = max(30, Config.RoundPrice((s.apparentPrice or s.piece.apparentPrice or 400) * 0.15))
        s.ask = min(s.ask, low)
        s.haggled = true
        s.quote = "行家眼里不揉沙，按原料价折算……"
        Store.MarkDirty()
        return true, s.ask, "处理破绽压价"
    elseif type(tr) == "table" and tr.known and tr.level == "优化" then
        s.ask = max(40, Config.RoundPrice(s.ask * 0.95))
        s.haggled = true
        s.quote = "常规注油行业都认，给你再让五厘。"
        Store.MarkDirty()
        return true, s.ask, "优化让利"
    end
    if s.haggled then return false, "卖家已到最低价" end
    s.ask = max(40, Config.RoundPrice(s.ask * 0.90))
    s.haggled = true
    s.quote = "看您诚心要，再让一成！"
    Store.MarkDirty()
    return true, s.ask, "诚心让价"
end

function M.BuyLabTool(toolKey)
    local cfg = Config.LAB_TOOLS and Config.LAB_TOOLS[toolKey]
    if not cfg then return false, "未知仪器" end
    Store.state.lab = Store.state.lab or { tools = { loupe = 1, uv = 0, spec = 0 }, liabilities = {} }
    Store.state.lab.tools = Store.state.lab.tools or { loupe = 1, uv = 0, spec = 0 }
    if (Store.state.lab.tools[toolKey] or 0) >= 1 then
        return true, "已配备"
    end
    if not M.SpendMoney(cfg.price, "购置鉴宝仪器：" .. cfg.name) then
        return false, string.format("%s需 %s 元", cfg.name, Config.FmtMoney(cfg.price))
    end
    Store.state.lab.tools[toolKey] = 1
    Store.MarkDirty()
    Store.Flush()
    return true, cfg.name .. "已入台"
end

function M.LabSendFee(piece)
    local a = (piece and (piece.apparentPrice or piece.price)) or 600
    return max(150, min(400, floor(a * 0.01 / 10) * 10))
end

function M.IssueCertificate(piece, tier)
    if not piece then return false, "无检件" end
    if piece.master then return false, "恩师赠藏免检" end
    local req = (tier == "origin") and "origin" or "std"
    if req == "origin" and not CertData.CanIssueOrigin(piece) then
        return false, "未达名矿产地大证规格"
    end
    if type(piece.cert) == "table" then
        if piece.cert.authentic == false then
            return false, "已检为处理货"
        end
        if piece.cert.authentic == true and (piece.cert.tier == "origin" or piece.cert.tier == req) then
            return false, "已持该级证书"
        end
    end
    local fee = CertData.Fee(piece, req)
    if not M.SpendMoney(fee, "鉴证出证：" .. (piece.name or "")) then
        return false, string.format("出证费需 %s 元", Config.FmtMoney(fee))
    end
    local oldPrice = floor(piece.price or 0)
    if type(piece.treat) == "table" then
        piece.treat.found = piece.treat.found or {}
        piece.treat.found.spec = true
        piece.treat.known = true
    end
    local cert = CertData.BuildCert(piece, req, Store.state.day or 1)
    piece.cert = cert
    M.RefreshPieceAppraisal(piece)
    if cert.authentic then
        Achievements.CheckCertificate(req, piece)
    end
    if cert.authentic and piece.id then
        local cb = CertData.GetBonus(piece)
        local newBase = max(100, floor(piece.price or 400))
        local showcaseBonus = (Config.HasAbility(Store.state, "cabinet") and Store.state.showcasePieceId and Store.IsInCabinet(Store.FindPiece(Store.state.showcasePieceId))) and 0.05 or 0.0
        for _, b in ipairs(Store.state.buyers or {}) do
            if b.pieceId == piece.id and b.state == "active" then
                local tr = M.BUYER_TRAITS[b.trait] or M.BUYER_TRAITS.easygoing
                local initAdd = cb and cb.buyerInitBonus or 0.0
                local maxAdd = cb and cb.buyerMaxBonus or 0.0
                b.baseVal = max(b.baseVal or 0, newBase)
                local boostedMax = floor(b.baseVal * (tr.maxMul + showcaseBonus + maxAdd) / 10) * 10
                b.maxPrice = max(b.maxPrice or 0, boostedMax)
                local boostedOffer = floor(b.baseVal * (tr.initMul + initAdd) / 10) * 10
                b.offer = max(b.offer or 0, min(b.maxPrice, boostedOffer))
            end
        end
    end
    Store.MarkDirty()
    Store.Flush()
    return true, cert, fee, oldPrice, floor(piece.price or 0)
end

function M.SendToLab(piece, isOwned)
    if not piece then return false, "无检件" end
    if isOwned then
        local ok, certOrErr, fee, oldP, newP = M.IssueCertificate(piece, "std")
        if not ok then return false, certOrErr end
        return true, fee, certOrErr, oldP, newP
    end
    Store.state.lab = Store.state.lab or { tools = { loupe = 1, uv = 0, spec = 0 }, sentToday = 0, sentDay = 0, liabilities = {} }
    local lab = Store.state.lab
    local day = Store.state.day or 1
    if (lab.sentDay or 0) ~= day then
        lab.sentDay = day
        lab.sentToday = 0
    end
    if (lab.sentToday or 0) >= 2 then
        return false, "外检站今日已满 2 件"
    end
    local fee = M.LabSendFee(piece)
    if not M.SpendMoney(fee, "权威检测站送检") then
        return false, string.format("送检费需 %s 元", Config.FmtMoney(fee))
    end
    lab.sentToday = (lab.sentToday or 0) + 1
    piece.labVerified = true
    if type(piece.treat) == "table" then
        piece.treat.found = piece.treat.found or {}
        piece.treat.found.spec = true
        piece.treat.known = true
    end
    M.RefreshPieceAppraisal(piece)
    Store.MarkDirty()
    Store.Flush()
    return true, fee
end

function M.AdvanceDay()
    Store.state.day = (Store.state.day or 1) + 1
    Store.state.tripsToday = 0
    Store.state.buyers = {}
    Store.state.buyersDay = 0
    Store.state.sellers = {}
    Store.state.sellersDay = 0
    Store.state.parlorDay = 0
    Store.state.parlorQueue = {}
    Store.state.parlorTotal = 0
    Store.state.pubAuction = nil
    Store.state.marketLampDay = 0

    -- 结算到期未曝光处理货的售后退货赔付
    local returns = {}
    local lab = Store.state.lab
    if lab and type(lab.liabilities) == "table" and #lab.liabilities > 0 then
        local keep = {}
        for _, liab in ipairs(lab.liabilities) do
            if (liab.dueDay or 99999) <= Store.state.day then
                local refund = floor(liab.price or 0)
                if refund > 0 then
                    Store.state.money = max(0, (Store.state.money or 0) - refund)
                    Store.PushLedger("out", refund, Store.state.money, "售假退赔：" .. (liab.pieceName or ""))
                end
                M.AddFame(-25, "售后退货重罚：" .. (liab.pieceName or ""))
                returns[#returns + 1] = { pieceName = liab.pieceName, refund = refund, client = liab.client }
            else
                keep[#keep + 1] = liab
            end
        end
        lab.liabilities = keep
    end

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
    local expired, totalFine = M.EnsureOrders(Store.state.day)
    M.EnsureParlorQueue(Store.state.day)
    if M.IsCatalogDay(Store.state.day) then
        M.EnsureAuction(Store.state.day)
    end
    Store.MarkDirty()
    Store.Flush()
    return Store.state.day, delivered, expired, returns, totalFine
end

return M