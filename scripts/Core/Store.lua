-- 双端存档（prefs.json + 原子 save.json/.tmp/.bak + clientCloud 三键同步 + 10秒看门狗）
local Config = require("Config")
local Rough = require("Gem/Rough")
local JadeData = require("Data/JadeData")
local MultiData = require("Data/MultiData")
local Judge = require("Core/Judge")
local Cuts = require("Data/Cuts")
local Poly = require("Gem/Poly")
local MetalData = require("Data/MetalData")
local CertData = require("Data/CertData")

local M = {}

local okJson, cjson = pcall(require, "cjson")
if not okJson then cjson = _G.cjson end

local PREFS_FILE = "prefs.json"
local SAVE_FILE = "save.json"
local TMP_FILE = "save.json.tmp"
local BAK_FILE = "save.json.bak"
local VERSION = 1
local PRICE_VER = Config.PRICE_VER or 2

local KEY_META = "bj_meta"
local KEY_PROG = "bj_prog"
local KEY_PIECES = "bj_pieces"

M.prefs = {
    sound = true,
    music = true,
    seenUpdateNoteId = "",
}

M.state = {}
M.dirty = false
M.cloudDirty = false
M.localTimer = 0
M.cloudTimer = 0
M.localSavedAt = 0
M.cloudSavedAt = 0
M.localStatus = "就绪"
M.cloudStatus = "本地模式"
M.cloudError = nil
M.syncBusy = false
M.cloudReady = false
M.saveSeq = 0

---@type fun(reason:string)|nil
M.onCloudError = nil
---@type fun()|nil
M.onStatusChanged = nil

local watchdog = nil

local function nowSec()
    if common and type(common.get_server_time) == "function" then
        local ok, t = pcall(common.get_server_time)
        if ok and type(t) == "number" and t > 0 then
            return math.floor(t)
        end
    end
    return os.time()
end

local function notifyStatus()
    if M.onStatusChanged then pcall(M.onStatusChanged) end
end

function M.IsCloudAvailable()
    if not clientCloud then return false end
    local ok, uid = pcall(function() return clientCloud.userId end)
    if not ok or not uid then return false end
    local n = tonumber(uid)
    return n ~= nil and n > 0
end

local function freshState()
    local st = {
        v = VERSION,
        priceVer = PRICE_VER,
        savedAt = 0,
        saveSeq = 0,
        money = Config.START_MONEY,
        shopName = "",
        day = 1,
        fame = 0,
        trips = 0,
        tripsToday = 0,
        haul = {},
        warehouse = {},
        jadeSlabs = {},
        looseGems = {},
        pieces = {},
        upgrades = {},
        mastery = { round = 0, oval = 0, emerald = 0, princess = 0, cabochon = 0, jade = 0 },
        orders = {},
        ordersDay = 0,
        ledger = {},
        buyers = {},
        buyersDay = 0,
        parlorDay = 0,
        parlorQueue = {},
        parlorTotal = 0,
        market = {},
        auction = {},
        pubAuction = nil,
        codex = {},
        mineralCodex = {},
        activeDistrict = "local_pit",
        unlockedDistricts = { local_pit = true },
        concessions = {},
        chronicle = {},
        redeemedCodes = {},
        melee = {},
        ores = { gold = 0, silver = 0 },
        rawOres = {},
        dust = { gold = 0, silver = 0 },
        seenRefineryGuide = false,
        seenAuctionGuide = false,
        tutorialDone = false,
        tutorialStoneMined = false,
        tutorialOrderId = nil,
        achievements = {
            unlocked = {},
            records = { maxRoughVal = 0, maxPieceVal = 0, maxDealVal = 0, maxProfitVal = 0, originCerts = 0, mythicCount = 0 },
        },
        ingots = { silver = 2, gold = 1, rose = 0, platinum = 0 },
        molds = { band_mold = true },
        beads = {},
        cords = { elastic = 99, red_silk = 2, wax_green = 0, wax_brown = 0, gold_braid = 0 },
        showcasePieceId = nil,
        minerGuideDay = 0,
        mineShaft = nil,
        mineShafts = nil,
        minePermit = nil,
        accessories = {},
        curios = {},
        sellers = {},
        sellersDay = 0,
        buybackRefreshDay = 0,
        buybackRefreshEpoch = 0,
        lab = { tools = { loupe = 1, uv = 0, spec = 0 }, sentToday = 0, sentDay = 0, caughtToday = 0, caughtDay = 0, liabilities = {} },
        stats = { mined = 0, cut = 0, jadeCut = 0, carved = 0, paved = 0, forged = 0, sold = 0, unique = 0, deepestFloor = 1, deepestM = 0, geodes = 0, fakesCaught = 0, fakesSold = 0 },
    }
    return st
end

local function round1(v)
    return math.floor((tonumber(v) or 0) * 10 + 0.5) / 10
end

local function round3(v)
    return math.floor((tonumber(v) or 0) * 1000 + 0.5) / 1000
end

local function sanitizeKeySet(arr, maxLen)
    local out, seen = {}, {}
    if type(arr) ~= "table" then return out end
    local cap = maxLen or 96
    for _, v in ipairs(arr) do
        local key = nil
        if type(v) == "string" then
            if v ~= "" and #v <= 40 then key = v end
        elseif type(v) == "number" then
            local n = math.floor(v)
            if n > 0 then key = tostring(n) end
        end
        if key and not seen[key] then
            seen[key] = true
            out[#out + 1] = key
            if #out >= cap then break end
        end
    end
    return out
end

local function sanitizeMineShaft(raw, dayNow)
    if type(raw) ~= "table" then return nil end
    local seed = math.max(0, math.floor(tonumber(raw.seed) or 0))
    if seed <= 0 then return nil end
    local ver = math.floor(tonumber(raw.shaftVer) or 1)
    local dayRef = math.max(1, math.floor(tonumber(raw.dayRef) or (dayNow or 1)))
    if ver >= 3 then
        local wCells = math.max(0, math.floor(tonumber(raw.windowCells) or 0))
        local windowZ = round3(wCells * 0.23)
        local totalM = round1(math.max(0, tonumber(raw.totalM) or 0))
        local deepestReachZ = round3(math.max(windowZ, tonumber(raw.deepestReachZ) or windowZ))
        local dayStartM = round1(math.max(0, math.min(totalM, tonumber(raw.dayStartM) or totalM)))
        local ops = {}
        if type(raw.ops) == "table" then
            for _, op in ipairs(raw.ops) do
                if type(op) == "table" and #op >= 4 then
                    local cleanOp = {}
                    for j = 1, math.min(10, #op) do
                        cleanOp[j] = math.floor(tonumber(op[j]) or 0)
                    end
                    ops[#ops + 1] = cleanOp
                    if #ops >= 320 then break end
                end
            end
        end
        return {
            shaftVer = 3,
            seed = seed,
            windowCells = wCells,
            windowZ = windowZ,
            deepestReachZ = deepestReachZ,
            totalM = totalM,
            dayRef = dayRef,
            dayStartM = dayStartM,
            milestoneIdx = math.max(0, math.floor(tonumber(raw.milestoneIdx) or 0)),
            totalStrikes = math.max(0, math.floor(tonumber(raw.totalStrikes) or 0)),
            ops = ops,
            takenNods = sanitizeKeySet(raw.takenNods, 96),
            takenSpecs = sanitizeKeySet(raw.takenSpecs, 128),
            breached = sanitizeKeySet(raw.breached, 48),
        }
    end
    -- 旧版 v1/v2 分层矿井迁移为 v3 连续深洞，保留历史总深度
    local seam = math.max(0, math.floor(tonumber(raw.seam) or 0))
    local baseM = (ver >= 2) and round1(math.max(seam * 1.0, tonumber(raw.baseM) or (seam * 1.0))) or round1(seam * 1.0)
    local slabM = (ver >= 2) and round1(math.max(0, math.min(1.0, tonumber(raw.slabM) or 0))) or round1(math.max(0, math.min(1.0, (tonumber(raw.slabM) or 0) * 0.1)))
    local totalM = round1(math.max(0, baseM + slabM))
    local worldZ = totalM / 0.30
    local wCells = math.max(0, math.floor(worldZ / 1.84) * 8)
    local windowZ = round3(wCells * 0.23)
    return {
        shaftVer = 3,
        seed = seed,
        windowCells = wCells,
        windowZ = windowZ,
        deepestReachZ = round3(math.max(windowZ, worldZ)),
        totalM = totalM,
        dayRef = dayRef,
        dayStartM = round1(math.max(0, math.min(totalM, (ver >= 2) and (tonumber(raw.dayStartM) or totalM) or totalM))),
        milestoneIdx = math.max(0, math.floor(tonumber(raw.milestoneIdx) or 0)),
        totalStrikes = math.max(0, math.floor(tonumber(raw.totalStrikes) or 0)),
        ops = {},
        takenNods = {},
        takenSpecs = {},
        breached = {},
    }
end

local function sanitizeMinePermit(raw, dayNow)
    if type(raw) ~= "table" then return nil end
    -- 单次进矿证：旧版终身买断标记(owned==true且非singleUse)迁移为未持证
    if raw.owned == true and raw.singleUse ~= true then return nil end
    local dId = type(raw.districtId) == "string" and raw.districtId or ""
    if dId == "" then return nil end
    return {
        districtId = "local_pit",
        day = math.max(1, math.floor(tonumber(raw.day) or (dayNow or 1))),
        paid = math.max(0, math.floor(tonumber(raw.paid) or 0)),
        free = raw.free == true,
        singleUse = true,
    }
end

local function hashDistrict(s)
    local h = 5381
    for i = 1, #(s or "") do
        h = (h * 33 + string.byte(s, i)) % 89999
    end
    return h
end

local function reappraiseSavedPiece(p, st)
    if type(p) ~= "table" or p.master then return end
    local oldVal = tonumber(p.price) or 0
    local outVal = nil
    if p.kind == "jade" then
        local prod = p.product or (p.design and "carving" or "buckle")
        local out = Judge.JudgeJade({
            stone = p.stone or "jade",
            zhong = p.zhong or 0.5,
            hue = p.hue or "green",
            green = p.green or 0.5,
            cotton = p.cotton or 0.10,
            dirt = p.dirt or 0,
            moss = p.moss or 0,
            cracked = p.cracked or false,
            crackCount = p.crackCount or (p.cracked and 1 or 0),
            majorCracks = p.majorCracks,
            minorCracks = p.minorCracks,
            phenom = p.phenom,
            polish = p.polish or 0.92,
            shape = p.shape or 1.0,
            product = prod,
            metal = p.metal,
            treat = p.treat,
        })
        outVal = out and out.value
    elseif p.kind == "gem" then
        local out = Judge.JudgeGem({
            species = p.species or "amethyst",
            sat = p.sat or 0.9,
            clarity = p.clarity or 0.10,
            rare = p.rare,
            phenom = p.phenom or p.rare,
            crackInside = p.crackInside,
            crackSevere = p.crackSevere,
            tierErr = p.tierErr or { crown = 0.02, pav = 0.02 },
            polish = p.polish or 0.92,
            carat = p.carat or p.ct or 1.2,
            cut = p.cut or "round",
            kind = p.mount or "ring",
            mount = p.mount or "ring",
            metal = p.metal or "gold",
            treat = p.treat,
        })
        outVal = out and out.value
        if outVal and type(p.halo) == "table" and p.halo.seats then
            local hSeats, hN = MultiData.DecodeSeats(p.halo.seats)
            local hEv = MultiData.Evaluate(hSeats, hN)
            local mv = MultiData.MeleeValue(hEv, p.halo.craft or 0.85) * (p.halo.double and 1.8 or 1.0)
            outVal = outVal * 1.12 + mv
        end
    elseif p.kind == "metal" then
        local out = MetalData.JudgeMetal(p)
        outVal = out and out.value
    elseif p.kind == "multi" and p.seats then
        local seats, n = MultiData.DecodeSeats(p.seats)
        local ev = MultiData.Evaluate(seats, n)
        local out = MultiData.JudgeTennis(ev, p.craft or 0.85, p.metal or "gold", p.product or "tennis", p.accessory)
        outVal = out and out.value
    elseif p.kind == "bracelet" then
        local out = require("Data/BeadData").JudgeBracelet(p)
        outVal = out and out.value
    end
    if not outVal or outVal <= 0 then return end
    local mult = (p.bought or p.fromAuction) and 1.0 or Config.SaleMultiplier(st)
    local baseVal = math.max(50, Config.RoundPrice(outVal * mult))
    p.basePrice = baseVal
    local vMul = (type(p.cert) == "table" and p.cert.authentic == true) and CertData.ValMul(p) or 1.0
    local newVal = (vMul > 1.0) and Config.RoundPrice(baseVal * vMul) or baseVal
    p.price = newVal
    if type(p.cert) == "table" then
        p.cert.price = newVal
    end
    if p.apparentPrice ~= nil then
        if type(p.treat) == "table" and p.treat.known then
            p.apparentPrice = Config.RoundPrice(newVal / math.max(0.05, tonumber(p.treat.trueMul) or 0.1))
        else
            p.apparentPrice = newVal
        end
    end
    if (tonumber(p.costPaid) or 0) > 0 and oldVal > 0 then
        local ratio = math.max(1.0, math.min(50.0, newVal / oldVal))
        p.costPaid = Config.RoundPrice((tonumber(p.costPaid) or 0) * ratio)
    end
end

local function roundN(v, scale)
    scale = scale or 10000
    return math.floor((tonumber(v) or 0) * scale + 0.5) / scale
end

local function cloneRoughForStore(r)
    if type(r) ~= "table" then return nil end
    local copy = {}
    for k, v in pairs(r) do
        if k ~= "gx" and k ~= "gy" and k ~= "rot" and k ~= "stack" then
            copy[k] = v
        end
    end
    if copy.kind == "jade" and (not copy.stone or not JadeData.STONES[copy.stone]) then
        copy.stone = "jade"
    end
    return copy
end

local function sanitizeJadeSlab(s)
    if type(s) ~= "table" or type(s.rough) ~= "table" or type(s.cut) ~= "table" then return nil end
    local usedB = (s.usedB == true)
    local usedA = (s.usedA == true)
    if usedB and usedA then return nil end
    local nRaw = s.cut.n
    if type(nRaw) ~= "table" then return nil end
    local nx = tonumber(nRaw.x or nRaw[1])
    local ny = tonumber(nRaw.y or nRaw[2])
    local nz = tonumber(nRaw.z or nRaw[3])
    if not nx or not ny or not nz then return nil end
    local dVal = tonumber(s.cut.d) or 0
    local rough = cloneRoughForStore(s.rough)
    if not rough then return nil end
    local fitVals = nil
    if type(s.fitVals) == "table" then
        fitVals = {}
        for k, v in pairs(s.fitVals) do
            if type(k) == "string" then
                local iv = math.floor(tonumber(v) or 0)
                if iv > 0 then
                    fitVals[k] = iv
                end
            end
        end
    end
    return {
        id = (type(s.id) == "string" and s.id ~= "") and s.id or M.NewId(),
        rough = rough,
        cut = { n = { roundN(nx, 100000), roundN(ny, 100000), roundN(nz, 100000) }, d = roundN(dVal, 100000) },
        bestVal = math.max(0, math.floor(tonumber(s.bestVal) or 0)),
        usedB = usedB,
        usedA = usedA,
        fitVals = fitVals,
        day = math.max(1, math.floor(tonumber(s.day) or 1)),
    }
end

local function sanitizeLooseGem(g)
    if type(g) ~= "table" or type(g.rough) ~= "table" or type(g.planes) ~= "table" or #g.planes == 0 then
        return nil
    end
    local planes = {}
    for _, pl in ipairs(g.planes) do
        local nRaw = pl and pl.n
        if type(nRaw) == "table" then
            local nx = tonumber(nRaw.x or nRaw[1])
            local ny = tonumber(nRaw.y or nRaw[2])
            local nz = tonumber(nRaw.z or nRaw[3])
            if nx and ny and nz then
                planes[#planes + 1] = {
                    n = { roundN(nx, 10000), roundN(ny, 10000), roundN(nz, 10000) },
                    d = roundN(pl.d or 0, 10000),
                    tier = pl.tier,
                }
            end
        end
    end
    if #planes == 0 then return nil end
    local rough = cloneRoughForStore(g.rough)
    if not rough then return nil end
    return {
        id = (type(g.id) == "string" and g.id ~= "") and g.id or M.NewId(),
        rough = rough,
        cutId = type(g.cutId) == "string" and g.cutId or "round",
        carat = roundN(g.carat or 1.0, 10000),
        mmPerUnit = roundN(g.mmPerUnit or 1.0, 10000),
        tierErr = type(g.tierErr) == "table" and g.tierErr or { crown = 0.02, pav = 0.02 },
        vol = roundN(g.vol or 1.0, 10000),
        planes = planes,
        polish = math.max(0.5, math.min(1.0, roundN(g.polish or 0.96, 10000))),
        crackInside = g.crackInside == true,
        crackSevere = g.crackSevere == true,
        crackLocal = type(g.crackLocal) == "table" and g.crackLocal or nil,
        craftFlaw = g.craftFlaw == true,
        meleeGiven = true,
        day = math.max(1, math.floor(tonumber(g.day) or 1)),
    }
end

local function sanitizeRawOre(r, idx)
    if type(r) ~= "table" then return nil end
    local ot = (r.oreType == "silver") and "silver" or "gold"
    local dt = math.max(1, math.min(3, math.floor(tonumber(r.depthTier) or 2)))
    local v = MetalData.OreVeinInfo({ oreType = ot, veinId = r.veinId, depthTier = dt })
    local weightG = math.max(10, math.min(5000, math.floor(tonumber(r.weightG) or ((r.shapeId == "s2x2" or (tonumber(r.mass) or 1) >= 3) and 3000 or 1000) + 0.5)))
    local shapeId = (weightG > 1000 and r.shapeId == "s2x2") and "s2x2" or "s1x1"
    local mass = math.floor(weightG / 10 + 0.5) / 100
    local purity = math.max(0.12, math.min(0.99, tonumber(r.purity) or v.pMean or 0.50))
    return {
        id = type(r.id) == "string" and r.id ~= "" and r.id or string.format("ore_%d_%d", math.floor(tonumber(r.seed) or idx or 1), idx or 1),
        kind = "ore",
        oreType = ot,
        shapeId = shapeId,
        seed = math.floor(tonumber(r.seed) or idx or 1),
        depthTier = v.depth,
        veinId = v.id,
        veinName = type(r.veinName) == "string" and r.veinName ~= "" and r.veinName or v.name,
        clue = type(r.clue) == "string" and r.clue ~= "" and r.clue or (v.clues and v.clues[2]) or "成色难辨",
        purity = math.floor(purity * 100 + 0.5) / 100,
        weightG = weightG,
        mass = mass,
    }
end

local function normalizeState(d)
    local st = freshState()
    if type(d) ~= "table" then return st end
    st.savedAt = tonumber(d.savedAt) or 0
    st.saveSeq = tonumber(d.saveSeq) or 0
    st.money = math.max(0, math.floor(tonumber(d.money) or Config.START_MONEY))
    st.shopName = type(d.shopName) == "string" and d.shopName or ""
    st.day = math.max(1, math.floor(tonumber(d.day) or 1))
    st.fame = math.max(0, math.floor(tonumber(d.fame) or 0))
    st.trips = math.max(0, math.floor(tonumber(d.trips) or 0))
    st.tripsToday = math.max(0, math.floor(tonumber(d.tripsToday) or 0))
    st.haul = type(d.haul) == "table" and d.haul or {}
    st.rawOres = {}
    local rawWh = type(d.warehouse) == "table" and d.warehouse or {}
    st.warehouse = {}
    for _, it in ipairs(rawWh) do
        if type(it) == "table" and it.kind == "ore" then
            if #st.rawOres < 48 then
                local clean = sanitizeRawOre(it, #st.rawOres + 1)
                if clean then st.rawOres[#st.rawOres + 1] = clean end
            end
        elseif type(it) == "table" then
            st.warehouse[#st.warehouse + 1] = it
        end
    end
    if #st.haul > 0 and #st.warehouse == 0 and (type(d.rawOres) ~= "table" or #d.rawOres == 0) then
        for _, it in ipairs(st.haul) do
            if type(it) == "table" and it.kind == "ore" then
                if #st.rawOres < 48 then
                    local clean = sanitizeRawOre(it, #st.rawOres + 1)
                    if clean then st.rawOres[#st.rawOres + 1] = clean end
                end
            else
                st.warehouse[#st.warehouse + 1] = it
            end
        end
        st.haul = {}
    end
    if type(d.pieces) == "table" and #d.pieces > 0 then
        local clean = {}
        for _, p in ipairs(d.pieces) do
            if type(p) == "table" and not p.master then
                clean[#clean + 1] = p
            end
        end
        st.pieces = clean
    end
    st.upgrades = {}
    if type(d.upgrades) == "table" then
        for k, v in pairs(d.upgrades) do
            st.upgrades[k] = v
        end
    end
    local dm = type(d.mastery) == "table" and d.mastery or {}
    st.mastery = {
        round = math.max(0, math.floor(tonumber(dm.round) or 0)),
        oval = math.max(0, math.floor(tonumber(dm.oval) or 0)),
        emerald = math.max(0, math.floor(tonumber(dm.emerald) or 0)),
        princess = math.max(0, math.floor(tonumber(dm.princess) or 0)),
        cabochon = math.max(0, math.floor(tonumber(dm.cabochon) or 0)),
        jade = math.max(0, math.floor(tonumber(dm.jade) or 0)),
    }
    st.orders = type(d.orders) == "table" and d.orders or {}
    for _, ord in ipairs(st.orders) do
        if type(ord) == "table" then
            if ord.due == nil then
                ord.due = st.day + 7
                ord.createdDay = ord.createdDay or st.day
            elseif ord.createdDay == nil then
                ord.createdDay = math.max(1, math.floor(ord.due) - 7)
            end
            if ord.accepted == nil then
                ord.accepted = true
            end
            ord.urgency = ord.urgency or "normal"
            ord.urgencyLabel = ord.urgencyLabel or "常规"
            ord.penalty = math.max(0, math.floor(tonumber(ord.penalty) or 0))
            ord.famePenalty = math.max(0, math.floor(tonumber(ord.famePenalty) or 2))
        end
    end
    st.ordersDay = math.max(0, math.floor(tonumber(d.ordersDay) or 0))
    st.ledger = {}
    if type(d.ledger) == "table" then
        local startIdx = math.max(1, #d.ledger - 49)
        for i = startIdx, #d.ledger do
            if type(d.ledger[i]) == "table" then
                st.ledger[#st.ledger + 1] = d.ledger[i]
            end
        end
    end
    st.buyers = type(d.buyers) == "table" and d.buyers or {}
    st.buyersDay = math.max(0, math.floor(tonumber(d.buyersDay) or 0))
    st.parlorDay = math.max(0, math.floor(tonumber(d.parlorDay) or 0))
    st.parlorQueue = type(d.parlorQueue) == "table" and d.parlorQueue or {}
    st.parlorTotal = math.max(#st.parlorQueue, math.floor(tonumber(d.parlorTotal) or 0))
    st.market = type(d.market) == "table" and d.market or {}
    st.auction = type(d.auction) == "table" and d.auction or {}
    st.pubAuction = type(d.pubAuction) == "table" and d.pubAuction or nil
    st.codex = type(d.codex) == "table" and d.codex or {}
    st.mineralCodex = {}
    if type(d.mineralCodex) == "table" then
        for k, v in pairs(d.mineralCodex) do
            if type(k) == "string" and k ~= "" and #k <= 64 then
                if type(v) == "table" then
                    local cnt = math.max(1, math.floor(tonumber(v.count) or 1))
                    local bv = math.max(0, math.floor(tonumber(v.bestVal) or 0))
                    local fd = math.max(1, math.floor(tonumber(v.firstDay) or st.day or 1))
                    st.mineralCodex[k] = { count = cnt, bestVal = bv, firstDay = fd }
                elseif v == true or (tonumber(v) or 0) > 0 then
                    st.mineralCodex[k] = { count = 1, bestVal = 0, firstDay = st.day or 1 }
                end
            end
        end
    end
    st.activeDistrict = type(d.activeDistrict) == "string" and d.activeDistrict or "local_pit"
    st.unlockedDistricts = type(d.unlockedDistricts) == "table" and d.unlockedDistricts or { local_pit = true }
    st.unlockedDistricts.local_pit = true
    st.concessions = type(d.concessions) == "table" and d.concessions or {}
    st.chronicle = type(d.chronicle) == "table" and d.chronicle or {}
    for _, p in ipairs(st.pieces) do
        if type(p) == "table" and p.kind == "jade" then
            if not p.stone or not JadeData.STONES[p.stone] then p.stone = "jade" end
            if not p.hue or not JadeData.HUES[p.hue] then p.hue = "green" end
            if p.green == nil then p.green = tonumber(p.color) or 0.75 end
            if p.crack ~= nil and type(p.crack) ~= "table" then p.crack = nil end
            if not p.J then p.J = JadeData.MakeJadeRough(p.seed or 319, { stone = p.stone }).J end
            if p.product == "cabochon" and not p.metal and type(p.name) == "string" and p.name:sub(-3) == "戒" then
                p.metal = "gold"
            end
            if not p.master and p.product == "plaque" and p.stored ~= true then
                p.stored = true
                p.slot = nil
                if st.showcasePieceId == p.id then st.showcasePieceId = nil end
            end
        end
    end
    for _, r in ipairs(st.haul) do
        if type(r) == "table" and r.kind == "jade" then
            if not r.stone or not JadeData.STONES[r.stone] then r.stone = "jade" end
        end
    end
    for _, r in ipairs(st.warehouse) do
        if type(r) == "table" and r.kind == "jade" then
            if not r.stone or not JadeData.STONES[r.stone] then r.stone = "jade" end
        end
    end
    M.slabBestsCache = {}
    st.jadeSlabs = {}
    if type(d.jadeSlabs) == "table" then
        local cap = M.JADE_SLAB_CAP or 40
        for _, s in ipairs(d.jadeSlabs) do
            if #st.jadeSlabs >= cap then break end
            local clean = sanitizeJadeSlab(s)
            if clean then
                if not clean.usedB and not clean.usedA then
                    local halfV = math.floor((clean.bestVal or 0) * 0.5)
                    local remV = (clean.bestVal or 0) - halfV
                    local sB = sanitizeJadeSlab({
                        id = clean.id,
                        rough = clean.rough,
                        cut = clean.cut,
                        bestVal = halfV,
                        usedB = false,
                        usedA = true,
                        day = clean.day,
                    })
                    if sB then st.jadeSlabs[#st.jadeSlabs + 1] = sB end
                    if #st.jadeSlabs < cap then
                        local sA = sanitizeJadeSlab({
                            id = tostring(clean.id) .. "_a",
                            rough = clean.rough,
                            cut = clean.cut,
                            bestVal = remV,
                            usedB = true,
                            usedA = false,
                            day = clean.day,
                        })
                        if sA then st.jadeSlabs[#st.jadeSlabs + 1] = sA end
                    end
                else
                    st.jadeSlabs[#st.jadeSlabs + 1] = clean
                end
            end
        end
    end
    st.looseGems = {}
    if type(d.looseGems) == "table" then
        for _, g in ipairs(d.looseGems) do
            if #st.looseGems >= (M.LOOSE_GEM_CAP or 30) then break end
            local clean = sanitizeLooseGem(g)
            if clean then st.looseGems[#st.looseGems + 1] = clean end
        end
    end
    st.redeemedCodes = type(d.redeemedCodes) == "table" and d.redeemedCodes or {}
    st.melee = MultiData.Normalize(d.melee)
    if type(d.rawOres) == "table" then
        for _, r in ipairs(d.rawOres) do
            if #st.rawOres >= 48 then break end
            local clean = sanitizeRawOre(r, #st.rawOres + 1)
            if clean then st.rawOres[#st.rawOres + 1] = clean end
        end
    elseif type(d.ores) == "table" then
        for _, k in ipairs({ "gold", "silver" }) do
            local cnt = math.min(24, math.max(0, math.floor(tonumber(d.ores[k]) or 0)))
            for i = 1, cnt do
                if #st.rawOres >= 48 then break end
                st.rawOres[#st.rawOres + 1] = MetalData.MakeOreChunk(1000 + i * 73 + (k == "gold" and 1 or 500), k, 2, { shapeId = "s1x1" })
            end
        end
    end
    st.ores = { gold = 0, silver = 0 }
    st.dust = {
        gold = (type(d.dust) == "table" and math.max(0, math.min(99, math.floor(tonumber(d.dust.gold) or 0)))) or 0,
        silver = (type(d.dust) == "table" and math.max(0, math.min(99, math.floor(tonumber(d.dust.silver) or 0)))) or 0,
    }
    st.seenRefineryGuide = (d.seenRefineryGuide == true)
    st.seenAuctionGuide = (d.seenAuctionGuide == true)
    if type(d.ingots) == "table" then
        st.ingots = {
            silver   = math.max(0, math.floor(tonumber(d.ingots.silver) or 0)),
            gold     = math.max(0, math.floor(tonumber(d.ingots.gold) or 0)),
            rose     = math.max(0, math.floor(tonumber(d.ingots.rose) or 0)),
            platinum = math.max(0, math.floor(tonumber(d.ingots.platinum) or 0)),
        }
    end
    st.molds = { band_mold = true }
    if type(d.molds) == "table" then
        for k, v in pairs(d.molds) do
            if type(k) == "string" and v == true then
                st.molds[k] = true
            end
        end
    end
    st.showcasePieceId = nil
    if type(d.showcasePieceId) == "string" then
        for _, p in ipairs(st.pieces) do
            if p.id == d.showcasePieceId and M.IsInCabinet(p) then
                st.showcasePieceId = d.showcasePieceId
                break
            end
        end
    end
    st.minerGuideDay = math.max(0, math.floor(tonumber(d.minerGuideDay) or 0))
    st.accessories = {}
    if type(d.accessories) == "table" then
        for k, v in pairs(d.accessories) do
            local cnt = math.max(0, math.floor(tonumber(v) or 0))
            if type(k) == "string" and cnt > 0 then st.accessories[k] = cnt end
        end
    end
    st.curios = {}
    if type(d.curios) == "table" then
        for k, v in pairs(d.curios) do
            local cnt = math.max(0, math.floor(tonumber(v) or 0))
            if type(k) == "string" and cnt > 0 then st.curios[k] = cnt end
        end
    end
    st.sellers = type(d.sellers) == "table" and d.sellers or {}
    st.sellersDay = math.max(0, math.floor(tonumber(d.sellersDay) or 0))
    st.buybackRefreshDay = math.max(0, math.floor(tonumber(d.buybackRefreshDay) or 0))
    st.buybackRefreshEpoch = math.max(0, math.floor(tonumber(d.buybackRefreshEpoch) or 0))
    if type(d.lab) == "table" then
        local lt = type(d.lab.tools) == "table" and d.lab.tools or {}
        st.lab = {
            tools = {
                loupe = math.max(1, math.floor(tonumber(lt.loupe) or 1)),
                uv    = math.max(0, math.floor(tonumber(lt.uv) or 0)),
                spec  = math.max(0, math.floor(tonumber(lt.spec) or 0)),
            },
            sentToday = math.max(0, math.floor(tonumber(d.lab.sentToday) or 0)),
            sentDay   = math.max(0, math.floor(tonumber(d.lab.sentDay) or 0)),
            caughtToday = math.max(0, math.floor(tonumber(d.lab.caughtToday) or 0)),
            caughtDay   = math.max(0, math.floor(tonumber(d.lab.caughtDay) or 0)),
            liabilities = type(d.lab.liabilities) == "table" and d.lab.liabilities or {},
        }
    end
    if type(d.stats) == "table" then
        local defStats = st.stats
        st.stats = {}
        for k, v in pairs(d.stats) do
            if type(k) == "string" and tonumber(v) then
                st.stats[k] = math.max(0, tonumber(v))
            end
        end
        for k, v in pairs(defStats) do
            if st.stats[k] == nil then st.stats[k] = v end
        end
        st.stats.deepestFloor = math.max(1, math.floor(st.stats.deepestFloor or 1))
        st.stats.deepestM = round1(math.max(0, tonumber(st.stats.deepestM) or 0))
    end
    st.tutorialOrderId = (type(d.tutorialOrderId) == "string" and d.tutorialOrderId ~= "") and d.tutorialOrderId or nil
    if d.tutorialDone ~= nil then
        st.tutorialDone = (d.tutorialDone == true)
    else
        st.tutorialDone = (st.day > 1 or (st.stats.sold or 0) > 0 or (st.stats.mined or 0) > 0 or #st.pieces > 0)
    end
    st.tutorialStoneMined = (d.tutorialStoneMined == true) or (st.tutorialDone == true)
    do
        local rawAch = type(d.achievements) == "table" and d.achievements or {}
        local rawUnl = type(rawAch.unlocked) == "table" and rawAch.unlocked or {}
        local cleanUnl = {}
        for k, v in pairs(rawUnl) do
            if type(k) == "string" and type(v) == "table" then
                cleanUnl[k] = {
                    day = math.max(1, math.floor(tonumber(v.day) or st.day)),
                    val = tonumber(v.val) or 0,
                    seen = (v.seen ~= false),
                }
            elseif type(k) == "string" and v == true then
                cleanUnl[k] = { day = st.day, val = 0, seen = true }
            end
        end
        local rawRec = type(rawAch.records) == "table" and rawAch.records or {}
        st.achievements = {
            unlocked = cleanUnl,
            records = {
                maxRoughVal = math.max(0, math.floor(tonumber(rawRec.maxRoughVal) or 0)),
                maxPieceVal = math.max(0, math.floor(tonumber(rawRec.maxPieceVal) or 0)),
                maxDealVal = math.max(0, math.floor(tonumber(rawRec.maxDealVal) or 0)),
                maxProfitVal = math.max(0, math.floor(tonumber(rawRec.maxProfitVal) or 0)),
                originCerts = math.max(0, math.floor(tonumber(rawRec.originCerts) or 0)),
                mythicCount = math.max(0, math.floor(tonumber(rawRec.mythicCount) or 0)),
            },
        }
    end
    st.mineShaft = sanitizeMineShaft(d.mineShaft, st.day)
    st.mineShafts = {}
    local bestSh = st.mineShaft
    if type(d.mineShafts) == "table" then
        for k, v in pairs(d.mineShafts) do
            if type(k) == "string" and k ~= "" then
                local clean = sanitizeMineShaft(v, st.day)
                if clean and ((not bestSh) or (clean.totalM or 0) > (bestSh.totalM or 0)) then
                    bestSh = clean
                end
            end
        end
    end
    if bestSh then
        st.mineShaft = bestSh
        st.mineShafts.local_pit = bestSh
        if (bestSh.totalM or 0) > (st.stats.deepestM or 0) then
            st.stats.deepestM = bestSh.totalM
        end
    end
    st.activeDistrict = "local_pit"
    st.unlockedDistricts = { local_pit = true }
    st.minePermit = sanitizeMinePermit(d.minePermit, st.day)
    st.beads = {}
    if type(d.beads) == "table" then
        for _, b in ipairs(d.beads) do
            if type(b) == "table" and (tonumber(b.qty) or 0) > 0 then
                b.id = (type(b.id) == "string" and b.id ~= "") and b.id or M.NewId()
                b.qty = math.max(1, math.floor(tonumber(b.qty) or 1))
                st.beads[#st.beads + 1] = b
            end
        end
    end
    if type(d.cords) == "table" then
        st.cords = {
            elastic = 99,
            red_silk = math.max(0, math.floor(tonumber(d.cords.red_silk) or 0)),
            wax_green = math.max(0, math.floor(tonumber(d.cords.wax_green) or 0)),
            wax_brown = math.max(0, math.floor(tonumber(d.cords.wax_brown) or 0)),
            gold_braid = math.max(0, math.floor(tonumber(d.cords.gold_braid) or 0)),
        }
    end
    local pv = math.floor(tonumber(d.priceVer) or 1)
    if pv < PRICE_VER then
        st.money = math.max(Config.START_MONEY, math.floor((tonumber(st.money) or 0) * 10))
        for _, p in ipairs(st.pieces) do
            reappraiseSavedPiece(p, st)
        end
        for _, r in ipairs(st.warehouse) do
            if type(r) == "table" and r.kind == "jade" and not r.rescue then
                r.ask = JadeData.EstimateRoughAsk(r)
            end
        end
        for _, r in ipairs(st.haul) do
            if type(r) == "table" and r.kind == "jade" and not r.rescue then
                r.ask = JadeData.EstimateRoughAsk(r)
            end
        end
        st.sellers = {}
        st.sellersDay = 0
        st.buybackRefreshDay = 0
        st.buybackRefreshEpoch = 0
        st.buyers = {}
        st.buyersDay = 0
        st.parlorQueue = {}
        st.parlorDay = 0
        st.parlorTotal = 0
        st.market = {}
        st.marketDay = 0
        st.auction = {}
        st.pubAuction = nil
        st._migratedPriceVer = true
    end
    st.priceVer = PRICE_VER
    local legacySaw = math.max(0, math.min(2, math.floor(tonumber(st.upgrades.saw) or 0)))
    if legacySaw > 0 then
        local sawCosts = { 3000, 9500 }
        for idx = 1, legacySaw do
            st.money = st.money + (sawCosts[idx] or 0)
        end
        st.upgrades.saw = nil
    end
    local legacyLic = math.max(0, math.floor(tonumber(st.upgrades.license) or 0))
    if legacyLic > 3 then
        st.money = st.money + 180000
        st.upgrades.license = 3
    end
    return st
end

local function readJsonFile(path)
    if not fileSystem or not fileSystem:FileExists(path) then return nil end
    local f = File(path, FILE_READ)
    if not f or not f:IsOpen() then return nil end
    local raw = f:ReadString()
    f:Close()
    if not raw or raw == "" then return nil end
    local ok, decoded = pcall(cjson.decode, raw)
    if not ok or type(decoded) ~= "table" then return nil end
    return decoded
end

local function writeJsonAtomic(path, tmpPath, bakPath, tbl)
    if not File then return false end
    local ok, encoded = pcall(cjson.encode, tbl)
    if not ok or not encoded then return false end
    -- 1. 写临时文件并回读校验
    local ft = File(tmpPath, FILE_WRITE)
    if not ft or not ft:IsOpen() then return false end
    ft:WriteString(encoded)
    ft:Close()
    local verify = readJsonFile(tmpPath)
    if not verify then return false end
    -- 2. 备份现有主文件
    if fileSystem and fileSystem:FileExists(path) and bakPath then
        local cur = File(path, FILE_READ)
        if cur and cur:IsOpen() then
            local prev = cur:ReadString()
            cur:Close()
            if prev and prev ~= "" then
                local fb = File(bakPath, FILE_WRITE)
                if fb and fb:IsOpen() then fb:WriteString(prev); fb:Close() end
            end
        end
    end
    -- 3. 写入正式文件
    local fp = File(path, FILE_WRITE)
    if not fp or not fp:IsOpen() then return false end
    fp:WriteString(encoded)
    fp:Close()
    return true
end

function M.SavePrefs()
    if not File or not cjson then return end
    local ok, s = pcall(cjson.encode, M.prefs)
    if not ok or not s then return end
    local f = File(PREFS_FILE, FILE_WRITE)
    if f and f:IsOpen() then f:WriteString(s); f:Close() end
end

local function loadPrefs()
    local p = readJsonFile(PREFS_FILE)
    if p then
        if p.sound ~= nil then M.prefs.sound = p.sound and true or false end
        if p.music ~= nil then M.prefs.music = p.music and true or false end
        if type(p.seenUpdateNoteId) == "string" then M.prefs.seenUpdateNoteId = p.seenUpdateNoteId end
    end
end

function M.PushLedger(kind, delta, balance, reason)
    if not M.state then return end
    M.state.ledger = type(M.state.ledger) == "table" and M.state.ledger or {}
    local list = M.state.ledger
    list[#list + 1] = {
        day = M.state.day or 1,
        kind = kind,
        delta = delta,
        balance = balance,
        reason = reason or "",
    }
    while #list > 50 do
        table.remove(list, 1)
    end
end

function M.MarkDirty()
    M.dirty = true
    M.cloudDirty = true
end

function M.SaveLocal(keepTimestamp)
    local st = M.state
    if not keepTimestamp then
        st.savedAt = nowSec()
        M.saveSeq = (tonumber(st.saveSeq) or 0) + 1
        st.saveSeq = M.saveSeq
    else
        M.saveSeq = math.max(M.saveSeq, tonumber(st.saveSeq) or 0)
    end
    local ok = writeJsonAtomic(SAVE_FILE, TMP_FILE, BAK_FILE, { v = VERSION, data = st })
    if ok then
        M.dirty = false
        M.localTimer = 0
        M.localSavedAt = st.savedAt
        M.localStatus = "已保存"
    else
        M.localStatus = "保存失败"
    end
    notifyStatus()
    return ok
end

local function packCloudData()
    local st = M.state
    local meta = {
        v = VERSION,
        priceVer = st.priceVer or PRICE_VER,
        savedAt = st.savedAt,
        saveSeq = st.saveSeq,
        day = st.day,
        fame = st.fame,
        money = math.floor(st.money),
        shopName = st.shopName,
        trips = st.trips,
        tripsToday = st.tripsToday,
    }
    local prog = {
        upgrades = st.upgrades,
        mastery = st.mastery,
        haul = st.haul,
        warehouse = st.warehouse,
        jadeSlabs = st.jadeSlabs,
        looseGems = st.looseGems,
        orders = st.orders,
        ordersDay = st.ordersDay,
        ledger = st.ledger,
        melee = st.melee,
        ores = st.ores,
        rawOres = st.rawOres,
        dust = st.dust,
        seenRefineryGuide = st.seenRefineryGuide,
        seenAuctionGuide = st.seenAuctionGuide,
        tutorialDone = st.tutorialDone,
        tutorialStoneMined = st.tutorialStoneMined,
        tutorialOrderId = st.tutorialOrderId,
        achievements = st.achievements,
        ingots = st.ingots,
        molds = st.molds,
        beads = st.beads,
        cords = st.cords,
        showcasePieceId = st.showcasePieceId,
        minerGuideDay = st.minerGuideDay,
        mineShaft = st.mineShaft,
        mineShafts = st.mineShafts,
        minePermit = st.minePermit,
        accessories = st.accessories,
        curios = st.curios,
        sellers = st.sellers,
        sellersDay = st.sellersDay,
        buybackRefreshDay = st.buybackRefreshDay,
        buybackRefreshEpoch = st.buybackRefreshEpoch,
        lab = st.lab,
        buyers = st.buyers,
        buyersDay = st.buyersDay,
        parlorDay = st.parlorDay,
        parlorQueue = st.parlorQueue,
        parlorTotal = st.parlorTotal,
        market = st.market,
        auction = st.auction,
        pubAuction = st.pubAuction,
        codex = st.codex,
        mineralCodex = st.mineralCodex,
        activeDistrict = st.activeDistrict,
        unlockedDistricts = st.unlockedDistricts,
        concessions = st.concessions,
        chronicle = st.chronicle,
        stats = st.stats,
        redeemedCodes = st.redeemedCodes,
    }
    local pieces = st.pieces
    return meta, prog, pieces
end

local function clearWatchdog()
    watchdog = nil
end

function M.SaveCloud(reason, cb)
    if not M.IsCloudAvailable() then
        M.cloudStatus = "离线本地"
        notifyStatus()
        if cb then cb(false, "no_cloud") end
        return
    end
    if M.syncBusy then
        if cb then cb(false, "busy") end
        return
    end
    M.syncBusy = true
    M.cloudStatus = "同步中"
    notifyStatus()

    local meta, prog, pieces = packCloudData()
    local done = false
    local reqId = tostring(nowSec()) .. "_" .. tostring(math.random(1000, 9999))
    watchdog = { id = reqId, remain = 10.0, onTimeout = function()
        if done then return end
        done = true
        M.syncBusy = false
        M.cloudStatus = "保存失败"
        M.cloudError = "连接超时"
        notifyStatus()
        if cb then cb(false, "timeout") end
    end }

    local req = clientCloud:BatchSet()
        :Set(KEY_META, meta)
        :Set(KEY_PROG, prog)
        :Set(KEY_PIECES, pieces)
    req:Save(reason or "save", {
        ok = function()
            if done then return end
            done = true
            clearWatchdog()
            M.syncBusy = false
            M.cloudDirty = false
            M.cloudTimer = 0
            M.cloudSavedAt = M.state.savedAt
            M.cloudStatus = "已同步"
            M.cloudError = nil
            M.cloudReady = true
            notifyStatus()
            if cb then cb(true) end
        end,
        error = function(_, errMsg)
            if done then return end
            done = true
            clearWatchdog()
            M.syncBusy = false
            M.cloudStatus = "保存失败"
            M.cloudError = tostring(errMsg or "保存失败")
            notifyStatus()
            if cb then cb(false, M.cloudError) end
        end,
        timeout = function()
            if done then return end
            done = true
            clearWatchdog()
            M.syncBusy = false
            M.cloudStatus = "保存失败"
            M.cloudError = "请求超时"
            notifyStatus()
            if cb then cb(false, "timeout") end
        end,
    })
end

function M.FetchCloud(cb)
    if not M.IsCloudAvailable() then
        M.cloudStatus = "离线本地"
        M.cloudReady = false
        notifyStatus()
        if cb then cb(false, "no_cloud") end
        return
    end
    if M.syncBusy then return end
    M.syncBusy = true
    M.cloudStatus = "检查云档"
    notifyStatus()

    local done = false
    watchdog = { id = "fetch", remain = 10.0, onTimeout = function()
        if done then return end
        done = true
        M.syncBusy = false
        M.cloudStatus = "读取失败"
        M.cloudError = "云档超时"
        notifyStatus()
        if M.onCloudError then M.onCloudError(M.cloudError) end
        if cb then cb(false, "timeout") end
    end }

    clientCloud:BatchGet()
        :Key(KEY_META)
        :Key(KEY_PROG)
        :Key(KEY_PIECES)
        :Fetch({
            ok = function(values)
                if done then return end
                done = true
                clearWatchdog()
                M.syncBusy = false
                local cMeta = values and values[KEY_META] or nil
                local cProg = values and values[KEY_PROG] or nil
                local cPieces = values and values[KEY_PIECES] or nil
                if type(cMeta) == "table" and tonumber(cMeta.savedAt) then
                    local cAt = tonumber(cMeta.savedAt) or 0
                    local cSeq = tonumber(cMeta.saveSeq) or 0
                    local lAt = tonumber(M.state.savedAt) or 0
                    local lSeq = tonumber(M.state.saveSeq) or 0
                    local cloudNewer = (cAt > lAt) or (cAt == lAt and cSeq > lSeq)
                    if cloudNewer then
                        local merged = {
                            priceVer = cMeta.priceVer,
                            savedAt = cAt,
                            saveSeq = cSeq,
                            day = cMeta.day,
                            fame = cMeta.fame,
                            money = cMeta.money,
                            shopName = cMeta.shopName,
                            trips = cMeta.trips,
                            tripsToday = cMeta.tripsToday,
                            upgrades = cProg and cProg.upgrades,
                            mastery = cProg and cProg.mastery,
                            haul = cProg and cProg.haul,
                            warehouse = cProg and cProg.warehouse,
                            jadeSlabs = cProg and cProg.jadeSlabs,
                            looseGems = cProg and cProg.looseGems,
                            orders = cProg and cProg.orders,
                            ordersDay = cProg and cProg.ordersDay,
                            ledger = cProg and cProg.ledger,
                            melee = cProg and cProg.melee,
                            ores = cProg and cProg.ores,
                            rawOres = cProg and cProg.rawOres,
                            dust = cProg and cProg.dust,
                            seenRefineryGuide = cProg and cProg.seenRefineryGuide,
                            seenAuctionGuide = cProg and cProg.seenAuctionGuide,
                            tutorialDone = cProg and cProg.tutorialDone,
                            tutorialStoneMined = cProg and cProg.tutorialStoneMined,
                            tutorialOrderId = cProg and cProg.tutorialOrderId,
                            achievements = cProg and cProg.achievements,
                            ingots = cProg and cProg.ingots,
                            molds = cProg and cProg.molds,
                            beads = cProg and cProg.beads,
                            cords = cProg and cProg.cords,
                            showcasePieceId = cProg and cProg.showcasePieceId,
                            minerGuideDay = cProg and cProg.minerGuideDay,
                            mineShaft = cProg and cProg.mineShaft,
                            mineShafts = cProg and cProg.mineShafts,
                            minePermit = cProg and cProg.minePermit,
                            accessories = cProg and cProg.accessories,
                            curios = cProg and cProg.curios,
                            sellers = cProg and cProg.sellers,
                            sellersDay = cProg and cProg.sellersDay,
                            buybackRefreshDay = cProg and cProg.buybackRefreshDay,
                            buybackRefreshEpoch = cProg and cProg.buybackRefreshEpoch,
                            lab = cProg and cProg.lab,
                            buyers = cProg and cProg.buyers,
                            buyersDay = cProg and cProg.buyersDay,
                            parlorDay = cProg and cProg.parlorDay,
                            parlorQueue = cProg and cProg.parlorQueue,
                            parlorTotal = cProg and cProg.parlorTotal,
                            market = cProg and cProg.market,
                            auction = cProg and cProg.auction,
                            pubAuction = cProg and cProg.pubAuction,
                            codex = cProg and cProg.codex,
                            mineralCodex = cProg and cProg.mineralCodex,
                            activeDistrict = cProg and cProg.activeDistrict,
                            unlockedDistricts = cProg and cProg.unlockedDistricts,
                            concessions = cProg and cProg.concessions,
                            chronicle = cProg and cProg.chronicle,
                            stats = cProg and cProg.stats,
                            redeemedCodes = cProg and cProg.redeemedCodes,
                            pieces = cPieces,
                        }
                        M.state = normalizeState(merged)
                        M.state._migratedPriceVer = nil
                        M.SaveLocal(true)
                        M.cloudSavedAt = cAt
                    end
                    M.cloudReady = true
                    M.cloudStatus = "已同步"
                    M.cloudError = nil
                else
                    M.cloudReady = true
                    M.cloudStatus = "云端新建"
                    M.cloudError = nil
                end
                notifyStatus()
                if cb then cb(true) end
            end,
            error = function(_, errMsg)
                if done then return end
                done = true
                clearWatchdog()
                M.syncBusy = false
                M.cloudStatus = "读取失败"
                M.cloudError = tostring(errMsg or "读取失败")
                notifyStatus()
                if M.onCloudError then M.onCloudError(M.cloudError) end
                if cb then cb(false, M.cloudError) end
            end,
            timeout = function()
                if done then return end
                done = true
                clearWatchdog()
                M.syncBusy = false
                M.cloudStatus = "读取失败"
                M.cloudError = "读取超时"
                notifyStatus()
                if M.onCloudError then M.onCloudError(M.cloudError) end
                if cb then cb(false, "timeout") end
            end,
        })
end

function M.Load()
    loadPrefs()
    local decoded = readJsonFile(SAVE_FILE)
    if not decoded then decoded = readJsonFile(BAK_FILE) end
    if decoded and decoded.v == VERSION and type(decoded.data) == "table" then
        M.state = normalizeState(decoded.data)
        if M.state._migratedPriceVer then
            M.state._migratedPriceVer = nil
            M.SaveLocal(false)
        end
        M.localSavedAt = M.state.savedAt
        M.localStatus = "已读取"
    else
        M.state = freshState()
        M.SaveLocal(false)
    end
    if M.IsCloudAvailable() then
        M.FetchCloud()
    else
        M.cloudStatus = "离线本地"
    end
    notifyStatus()
end

function M.Flush()
    M.SaveLocal(false)
    if M.IsCloudAvailable() and M.cloudReady then
        M.SaveCloud("flush")
    end
end

function M.Tick(dt)
    if watchdog then
        watchdog.remain = watchdog.remain - dt
        if watchdog.remain <= 0 then
            local fn = watchdog.onTimeout
            watchdog = nil
            if fn then fn() end
        end
    end
    if M.dirty then
        M.localTimer = M.localTimer + dt
        if M.localTimer >= 30.0 then
            M.SaveLocal(false)
        end
    end
    if M.cloudDirty and M.IsCloudAvailable() and M.cloudReady then
        M.cloudTimer = M.cloudTimer + dt
        if M.cloudTimer >= 120.0 then
            M.SaveCloud("auto")
        end
    end
end

function M.Reset()
    M.state = freshState()
    M.SaveLocal(false)
    if M.IsCloudAvailable() then
        M.SaveCloud("reset")
    end
    notifyStatus()
end

function M.HasMinePermit()
    local st = M.state
    local p = st and st.minePermit
    return type(p) == "table" and p.districtId == "local_pit" and p.owned ~= true
end

function M.ConsumeMinePermit()
    local st = M.state
    if not st or not st.minePermit then return end
    st.minePermit = nil
    M.MarkDirty()
    M.Flush()
end

function M.GetMineShaft(_)
    local st = M.state
    if not st then return nil end
    if type(st.mineShafts) == "table" and type(st.mineShafts.local_pit) == "table" then
        return st.mineShafts.local_pit
    end
    if type(st.mineShaft) == "table" then
        return st.mineShaft
    end
    return nil
end

function M.EnsureMineShaft(_)
    M.state = M.state or freshState()
    local dId = "local_pit"
    M.state.activeDistrict = dId
    local curDay = math.max(1, math.floor(tonumber(M.state.day) or 1))
    M.state.mineShafts = type(M.state.mineShafts) == "table" and M.state.mineShafts or {}
    local raw = M.state.mineShafts[dId] or M.state.mineShaft
    local sh = sanitizeMineShaft(raw, curDay)
    if not sh then
        local seed = ((os.time() * 97 + math.random(1, 999) + hashDistrict(dId)) % 89999) + 1000
        sh = {
            shaftVer = 3,
            seed = seed,
            windowCells = 0,
            windowZ = 0,
            deepestReachZ = 0,
            totalM = 0,
            dayRef = curDay,
            dayStartM = 0,
            milestoneIdx = 0,
            totalStrikes = 0,
            ops = {},
            takenNods = {},
            takenSpecs = {},
            breached = {},
        }
        M.MarkDirty()
    elseif sh.dayRef ~= curDay then
        sh.dayRef = curDay
        sh.dayStartM = sh.totalM
        M.MarkDirty()
    end
    M.state.mineShafts[dId] = sh
    M.state.mineShaft = sh
    return sh
end

function M.WarehouseCap()
    return Config.WarehouseCapacity(M.state)
end

function M.WarehouseFree()
    local list = (M.state and M.state.warehouse) or {}
    return math.max(0, M.WarehouseCap() - #list)
end

M.RAW_ORE_CAP = 48

function M.OreCount(kind)
    local list = (M.state and M.state.rawOres) or {}
    if not kind then return #list end
    local cnt = 0
    for _, it in ipairs(list) do
        if it.oreType == kind then cnt = cnt + 1 end
    end
    return cnt
end

function M.AddRawOreChunk(chunk)
    if not M.state or type(chunk) ~= "table" then return nil end
    M.state.rawOres = M.state.rawOres or {}
    if #M.state.rawOres >= M.RAW_ORE_CAP then return nil end
    local clean = sanitizeRawOre(chunk, #M.state.rawOres + 1)
    if not clean then return nil end
    clean.gx, clean.gy, clean.rot, clean.stack = nil, nil, nil, nil
    table.insert(M.state.rawOres, 1, clean)
    M.MarkDirty()
    return clean
end

function M.RemoveRawOre(oreId)
    if not M.state or type(M.state.rawOres) ~= "table" or not oreId then return nil end
    local list = M.state.rawOres
    for i = 1, #list do
        if list[i].id == oreId then
            local rem = table.remove(list, i)
            M.MarkDirty()
            return rem
        end
    end
    return nil
end

function M.AddOre(kind, delta)
    if not M.state or type(kind) ~= "string" then return 0 end
    M.state.rawOres = M.state.rawOres or {}
    local list = M.state.rawOres
    local d = math.floor(tonumber(delta) or 1)
    if d > 0 then
        for i = 1, d do
            if #list >= M.RAW_ORE_CAP then break end
            local sd = (os.time() * 19 + #list * 131 + i * 73 + math.random(1, 997)) % 999983
            local tier = ((#list + i) % 3) + 1
            local chunk = MetalData.MakeOreChunk(sd, kind, tier)
            chunk.id = M.NewId()
            list[#list + 1] = chunk
        end
        M.MarkDirty()
    elseif d < 0 then
        local rem = -d
        for i = #list, 1, -1 do
            if rem <= 0 then break end
            if list[i].oreType == kind then
                table.remove(list, i)
                rem = rem - 1
            end
        end
        M.MarkDirty()
    end
    M._NormalizeState = normalizeState

return M.OreCount(kind)
end

function M.DustCount(kind)
    local dust = M.state and M.state.dust
    return math.max(0, math.floor(tonumber(dust and dust[kind]) or 0))
end

function M.AddDust(kind, pts)
    if not M.state or (kind ~= "gold" and kind ~= "silver") then return 0, 0 end
    M.state.dust = M.state.dust or { gold = 0, silver = 0 }
    local add = math.max(0, math.floor(tonumber(pts) or 0))
    local total = math.max(0, math.floor(tonumber(M.state.dust[kind]) or 0)) + add
    local per = MetalData.DUST_PER_INGOT or 100
    local gained = math.floor(total / per)
    local rem = total % per
    M.state.dust[kind] = rem
    if gained > 0 then
        M.AddIngot(kind, gained)
    end
    M.MarkDirty()
    return gained, rem
end

function M.IngotCount(kind)
    local ingots = M.state and M.state.ingots
    return math.max(0, math.floor(tonumber(ingots and ingots[kind]) or 0))
end

function M.AddIngot(kind, delta)
    if not M.state or type(kind) ~= "string" then return 0 end
    M.state.ingots = M.state.ingots or {}
    local nxt = math.max(0, math.floor((tonumber(M.state.ingots[kind]) or 0) + (delta or 1)))
    M.state.ingots[kind] = nxt
    M.MarkDirty()
    return nxt
end

function M.ConsumeIngot(kind, count)
    count = math.max(1, math.floor(tonumber(count) or 1))
    local cur = M.IngotCount(kind)
    if cur < count then return false end
    M.state.ingots[kind] = cur - count
    M.MarkDirty()
    return true
end

function M.TotalIngots()
    local tot = 0
    for _, k in ipairs(MetalData.INGOT_ORDER) do
        tot = tot + M.IngotCount(k)
    end
    return tot
end

function M.FirstOwnedMetal(prefer)
    if prefer and M.IngotCount(prefer) >= 1 then return prefer end
    for _, k in ipairs({ "gold", "silver", "rose", "platinum" }) do
        if M.IngotCount(k) >= 1 then return k end
    end
    return nil
end

function M.BestOwnedMetal(need, prefer)
    need = math.max(1, math.floor(tonumber(need) or 1))
    if prefer and M.IngotCount(prefer) >= need then return prefer end
    for _, k in ipairs({ "gold", "silver", "rose", "platinum" }) do
        if M.IngotCount(k) >= need then return k end
    end
    return nil
end

function M.HasMold(moldId)
    if moldId == "band_mold" then return true end
    local molds = M.state and M.state.molds
    return type(molds) == "table" and molds[moldId] == true
end

function M.UnlockMold(moldId)
    if not M.state or type(moldId) ~= "string" then return false end
    M.state.molds = M.state.molds or { band_mold = true }
    M.state.molds[moldId] = true
    M.MarkDirty()
    return true
end

function M.DepositHaulToWarehouse()
    local haul = M.state.haul
    if type(haul) ~= "table" or #haul == 0 then return 0, 0, 0, 0 end
    M.state.warehouse = M.state.warehouse or {}
    M.state.rawOres = M.state.rawOres or {}
    local cap = M.WarehouseCap()
    local flat = {}
    for i = 1, #haul do
        local it = haul[i]
        local extras = it.stack
        it.gx, it.gy, it.rot, it.stack = nil, nil, nil, nil
        flat[#flat + 1] = it
        if type(extras) == "table" then
            for j = 1, #extras do
                local sub = extras[j]
                if type(sub) == "table" then
                    sub.gx, sub.gy, sub.rot, sub.stack = nil, nil, nil, nil
                    flat[#flat + 1] = sub
                end
            end
        end
    end
    local movedStones = 0
    local movedOres = 0
    local movedCurios = 0
    local overflow = {}
    for _, item in ipairs(flat) do
        if type(item) == "table" and item.kind == "curio" and item.curioId then
            M.AddCurio(item.curioId, 1)
            M.RecordMineralCodex("fossil:" .. tostring(item.curioId), tonumber(item.sellVal) or 0)
            movedCurios = movedCurios + 1
        elseif type(item) == "table" and item.kind == "ore" then
            local clean = sanitizeRawOre(item, #M.state.rawOres + 1)
            if clean then
                local remG = clean.weightG or 1000
                local mergedAny = false
                if remG <= 1000 and clean.shapeId == "s1x1" then
                    for _, ex in ipairs(M.state.rawOres) do
                        if remG <= 0 then break end
                        local exG = MetalData.OreWeightG(ex)
                        if ex.oreType == clean.oreType and ex.shapeId == "s1x1" and exG < 1000 then
                            local addG = math.min(remG, 1000 - exG)
                            local newG = exG + addG
                            local exP = tonumber(ex.purity) or 0.50
                            local cP = tonumber(clean.purity) or 0.50
                            ex.purity = math.floor(((exP * exG + cP * addG) / newG) * 100 + 0.5) / 100
                            ex.depthTier = math.max(tonumber(ex.depthTier) or 1, clean.depthTier or 1)
                            ex.weightG = newG
                            ex.mass = math.floor(newG / 10 + 0.5) / 100
                            remG = remG - addG
                            mergedAny = true
                        end
                    end
                end
                if remG > 0 then
                    if #M.state.rawOres < M.RAW_ORE_CAP then
                        clean.weightG = remG
                        clean.mass = math.floor(remG / 10 + 0.5) / 100
                        table.insert(M.state.rawOres, 1, clean)
                        movedOres = movedOres + 1
                    else
                        local remItem = sanitizeRawOre(clean, #overflow + 1)
                        if remItem then
                            remItem.weightG = remG
                            remItem.mass = math.floor(remG / 10 + 0.5) / 100
                            overflow[#overflow + 1] = remItem
                        end
                    end
                elseif mergedAny then
                    movedOres = movedOres + 1
                end
            end
        elseif #M.state.warehouse < cap then
            if type(item) == "table" and item.kind == "fossil" and item.fossilId then
                M.RecordMineralCodex("fossil:" .. tostring(item.fossilId), tonumber(item.sellVal) or 0)
            elseif type(item) == "table" and item.kind == "jade" then
                M.RecordMineralCodex("jade:" .. tostring(item.stone or "jade"), tonumber(item.ask) or 0)
            end
            table.insert(M.state.warehouse, 1, item)
            movedStones = movedStones + 1
        else
            overflow[#overflow + 1] = item
        end
    end
    M.state.haul = overflow
    if movedStones > 0 or movedOres > 0 or movedCurios > 0 then M.MarkDirty() end
    return movedStones, #overflow, movedOres, movedCurios
end

M.JADE_SLAB_CAP = 40
M.LOOSE_GEM_CAP = 30
M.slabBestsCache = {}

function M.AddJadeSlab(rough, cut, bestVal, opts)
    if not M.state or type(rough) ~= "table" or type(cut) ~= "table" then
        return nil, "无效切料"
    end
    M.state.jadeSlabs = M.state.jadeSlabs or {}
    if #M.state.jadeSlabs >= M.JADE_SLAB_CAP then
        return nil, "切料库已满"
    end
    opts = opts or {}
    local clean = sanitizeJadeSlab({
        id = opts.id or M.NewId(),
        rough = rough,
        cut = cut,
        bestVal = bestVal,
        usedB = opts.usedB == true,
        usedA = opts.usedA == true,
        fitVals = opts.fitVals,
        day = M.state.day or 1,
    })
    if not clean then
        return nil, "切面数据无效"
    end
    table.insert(M.state.jadeSlabs, 1, clean)
    M.MarkDirty()
    return clean
end

function M.FindJadeSlab(id)
    if not id or not M.state then return nil end
    for _, s in ipairs(M.state.jadeSlabs or {}) do
        if s.id == id then return s end
    end
    return nil
end

function M.RemoveJadeSlab(id)
    if not id or not M.state or type(M.state.jadeSlabs) ~= "table" then return nil end
    M.slabBestsCache[id] = nil
    local list = M.state.jadeSlabs
    for i = 1, #list do
        if list[i].id == id then
            local rem = table.remove(list, i)
            M.MarkDirty()
            return rem
        end
    end
    return nil
end

function M.MarkJadeSlabHalves(id, usedB, usedA)
    local slab = M.FindJadeSlab(id)
    if not slab then return false end
    if usedB ~= nil then slab.usedB = (usedB == true) end
    if usedA ~= nil then slab.usedA = (usedA == true) end
    if slab.usedB and slab.usedA then
        M.RemoveJadeSlab(id)
        return false
    end
    M.MarkDirty()
    return true
end

function M.EnsureSlabFitVals(slab)
    if type(slab) ~= "table" or (slab.usedB and slab.usedA) or type(slab.rough) ~= "table" then
        return {}, false
    end
    if type(slab.fitVals) == "table" then
        return slab.fitVals, false
    end
    local Pick = require("Jade/Pick")
    local fv, bests = Pick.ComputeSlabFitVals(slab)
    slab.fitVals = fv
    if slab.id and bests then
        M.slabBestsCache[slab.id] = bests
    end
    M.MarkDirty()
    return fv, true
end

function M.JadeSlabSupportsProduct(slab, prodKind)
    if type(slab) ~= "table" or (slab.usedB and slab.usedA) or type(slab.rough) ~= "table" then
        return false
    end
    if type(slab.fitVals) == "table" then
        return (tonumber(slab.fitVals[prodKind]) or 0) > 0
    end
    local stone = slab.rough.stone or "jade"
    for _, k in ipairs(JadeData.PlanProductsForStone(stone)) do
        if k == prodKind then return true end
    end
    return false
end

function M.AddLooseGem(sess)
    if not M.state or type(sess) ~= "table" or type(sess.rough) ~= "table" or type(sess.facet) ~= "table" then
        return nil, 0, "无效裸石"
    end
    M.state.looseGems = M.state.looseGems or {}
    if #M.state.looseGems >= M.LOOSE_GEM_CAP then
        return nil, 0, "裸石库已满"
    end
    local meleeAdded = 0
    if not sess.meleeGiven then
        sess.meleeGiven = true
        meleeAdded = MultiData.Byproduct(sess.facet.carat)
        if meleeAdded > 0 then
            MultiData.Add(M.state, sess.rough.species, meleeAdded)
        end
    end
    local clean = sanitizeLooseGem({
        id = M.NewId(),
        rough = sess.rough,
        cutId = sess.cutId or "round",
        carat = sess.facet.carat,
        mmPerUnit = sess.facet.mmPerUnit,
        tierErr = sess.facet.tierErr,
        vol = sess.facet.vol,
        planes = sess.facet.planes,
        polish = sess.polish or 0.96,
        crackInside = sess.crackInside,
        crackSevere = sess.crackSevere,
        crackLocal = sess.crackLocal,
        craftFlaw = sess.craftFlaw,
        meleeGiven = true,
        day = M.state.day or 1,
    })
    if not clean then
        return nil, 0, "裸石切面无效"
    end
    table.insert(M.state.looseGems, 1, clean)
    M.MarkDirty()
    return clean, meleeAdded
end

function M.FindLooseGem(id)
    if not id or not M.state then return nil end
    for _, g in ipairs(M.state.looseGems or {}) do
        if g.id == id then return g end
    end
    return nil
end

function M.RemoveLooseGem(id)
    if not id or not M.state or type(M.state.looseGems) ~= "table" then return nil end
    local list = M.state.looseGems
    for i = 1, #list do
        if list[i].id == id then
            local rem = table.remove(list, i)
            M.MarkDirty()
            return rem
        end
    end
    return nil
end

function M.BuildSessionFromLooseGem(lg)
    if type(lg) ~= "table" or type(lg.rough) ~= "table" then return nil end
    return {
        rough = cloneRoughForStore(lg.rough),
        cutId = lg.cutId or "round",
        facet = {
            planes = lg.planes or {},
            tierErr = lg.tierErr or { crown = 0.02, pav = 0.02 },
            vol = lg.vol or 1.0,
            mmPerUnit = lg.mmPerUnit or 1.0,
            carat = lg.carat or 1.0,
        },
        polish = lg.polish or 0.96,
        crackInside = lg.crackInside == true,
        crackSevere = lg.crackSevere == true,
        crackLocal = lg.crackLocal,
        craftFlaw = lg.craftFlaw == true,
        meleeGiven = true,
    }
end

function M.AddWarehouseRough(r)
    if not r then return nil, "无效原石" end
    M.state.warehouse = M.state.warehouse or {}
    if #M.state.warehouse >= M.WarehouseCap() then
        return nil, "原石仓库已满"
    end
    r.gx, r.gy, r.rot, r.stack = nil, nil, nil, nil
    table.insert(M.state.warehouse, 1, r)
    M.MarkDirty()
    return r
end

function M.ReturnWarehouseRough(r)
    if not r or not M.state then return nil end
    M.state.warehouse = M.state.warehouse or {}
    if r.id then
        for i = #M.state.warehouse, 1, -1 do
            if M.state.warehouse[i] and M.state.warehouse[i].id == r.id then
                table.remove(M.state.warehouse, i)
            end
        end
    end
    r.gx, r.gy, r.rot, r.stack = nil, nil, nil, nil
    table.insert(M.state.warehouse, 1, r)
    M.MarkDirty()
    M.Flush()
    return r
end

function M.AddAccessory(id, delta)
    if not M.state or type(id) ~= "string" then return 0 end
    M.state.accessories = M.state.accessories or {}
    local nxt = math.max(0, math.floor((M.state.accessories[id] or 0) + (delta or 1)))
    M.state.accessories[id] = nxt > 0 and nxt or nil
    M.MarkDirty()
    return nxt
end

function M.AddCurio(id, delta)
    if not M.state or type(id) ~= "string" then return 0 end
    M.state.curios = M.state.curios or {}
    local nxt = math.max(0, math.floor((M.state.curios[id] or 0) + (delta or 1)))
    M.state.curios[id] = nxt > 0 and nxt or nil
    M.MarkDirty()
    return nxt
end

function M.RecordMineralCodex(entryKey, estVal)
    if not M.state or type(entryKey) ~= "string" or entryKey == "" then return false end
    M.state.mineralCodex = M.state.mineralCodex or {}
    local cur = M.state.mineralCodex[entryKey]
    local val = math.max(0, math.floor(tonumber(estVal) or 0))
    local dayNow = math.max(1, math.floor(tonumber(M.state.day) or 1))
    if type(cur) ~= "table" then
        M.state.mineralCodex[entryKey] = { count = 1, bestVal = val, firstDay = dayNow }
        M.MarkDirty()
        return true
    end
    cur.count = math.max(1, math.floor(tonumber(cur.count) or 0) + 1)
    if val > (tonumber(cur.bestVal) or 0) then
        cur.bestVal = val
    end
    M.MarkDirty()
    return false
end

local function utf8Trunc(str, maxChars)
    if type(str) ~= "string" then return "" end
    local clean = str:gsub("[\r\n]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    if clean == "" then return "" end
    local lim = math.max(1, math.floor(tonumber(maxChars) or 6))
    local cnt = 0
    local outEnd = #clean
    for pos, _ in utf8.codes(clean) do
        cnt = cnt + 1
        if cnt > lim then
            outEnd = pos - 1
            break
        end
    end
    return clean:sub(1, outEnd)
end

function M.ShopName()
    local n = M.state and M.state.shopName
    if type(n) ~= "string" then return "宝匠珠宝" end
    local trimmed = n:gsub("^%s+", ""):gsub("%s+$", "")
    if trimmed == "" or trimmed == "宝匠" then
        return "宝匠珠宝"
    end
    return trimmed
end

function M.SetShopName(raw)
    if not M.state then return "宝匠珠宝" end
    local trimmed = utf8Trunc(tostring(raw or ""), 6)
    M.state.shopName = (trimmed ~= "") and trimmed or "宝匠珠宝"
    M.MarkDirty()
    M.Flush()
    return M.ShopName()
end

function M.IsInVault(p)
    return type(p) == "table" and p.stored == true
end

function M.IsInCabinet(p)
    return type(p) == "table" and p.stored ~= true
end

function M.CanCarvePiece(p)
    return type(p) == "table" and not p.master and p.kind == "jade" and p.product == "plaque"
end

function M.CanDisplayInCabinet(p)
    if type(p) ~= "table" then return false, "无效藏品" end
    if M.CanCarvePiece(p) then
        return false, "素面无事牌为半成品，精雕后方可上架展柜"
    end
    return true
end

function M.CanMountPiece(p)
    return type(p) == "table" and not p.master and p.kind == "jade" and p.product == "cabochon" and not p.metal
end

function M.CanMountInBracelet(p)
    if type(p) ~= "table" or p.master then return false end
    if p.kind == "jade" then
        local prod = p.product or (p.design and "carving" or "buckle")
        return prod == "buckle" or prod == "plaque" or prod == "carving" or prod == "cabochon"
    elseif p.kind == "metal" then
        return p.product == "lock"
    elseif p.kind == "gem" then
        return (p.mount == "pendant")
    end
    return false
end

function M.BraceletCharmCandidates()
    local out = {}
    for _, p in ipairs(M.state and M.state.pieces or {}) do
        if M.CanMountInBracelet(p) then
            out[#out + 1] = p
        end
    end
    return out
end

function M.AddBeads(beadSpec, qty)
    M.state = M.state or freshState()
    M.state.beads = M.state.beads or {}
    qty = math.max(1, math.floor(tonumber(qty) or 1))
    if type(beadSpec) ~= "table" then return nil end
    local BeadData = require("Data/BeadData")
    local sk = BeadData.StackKey(beadSpec)
    for _, ex in ipairs(M.state.beads) do
        if BeadData.StackKey(ex) == sk then
            ex.qty = (tonumber(ex.qty) or 0) + qty
            M.MarkDirty()
            return ex
        end
    end
    local copy = {}
    for k, v in pairs(beadSpec) do
        copy[k] = v
    end
    copy.id = copy.id or M.NewId()
    copy.qty = qty
    table.insert(M.state.beads, 1, copy)
    M.MarkDirty()
    return copy
end

function M.FindBead(id)
    for _, b in ipairs((M.state and M.state.beads) or {}) do
        if b.id == id then return b end
    end
    return nil
end

function M.TakeBeads(id, qty)
    local list = M.state and M.state.beads
    if type(list) ~= "table" then return false end
    qty = math.max(1, math.floor(tonumber(qty) or 1))
    for i = 1, #list do
        local b = list[i]
        if b.id == id then
            if (b.qty or 0) < qty then return false end
            b.qty = b.qty - qty
            if b.qty <= 0 then
                table.remove(list, i)
            end
            M.MarkDirty()
            return true
        end
    end
    return false
end

function M.TotalBeadCount()
    local tot = 0
    for _, b in ipairs((M.state and M.state.beads) or {}) do
        tot = tot + math.max(0, math.floor(tonumber(b.qty) or 0))
    end
    return tot
end

function M.CordCount(cordId)
    if cordId == "elastic" then return 99 end
    local cords = M.state and M.state.cords
    return cords and math.max(0, math.floor(tonumber(cords[cordId]) or 0)) or 0
end

function M.AddCord(cordId, qty)
    if not cordId or cordId == "elastic" then return 99 end
    M.state = M.state or freshState()
    M.state.cords = M.state.cords or { elastic = 99, red_silk = 2, wax_green = 0, wax_brown = 0, gold_braid = 0 }
    local nextV = M.CordCount(cordId) + math.max(1, math.floor(tonumber(qty) or 1))
    M.state.cords[cordId] = nextV
    M.MarkDirty()
    return nextV
end

function M.TakeCord(cordId, qty)
    if not cordId or cordId == "elastic" then return true end
    local cur = M.CordCount(cordId)
    local need = math.max(1, math.floor(tonumber(qty) or 1))
    if cur < need then return false end
    M.state.cords[cordId] = cur - need
    M.MarkDirty()
    return true
end

function M.CabinetPieces()
    local out = {}
    for _, p in ipairs(M.state.pieces or {}) do
        if type(p) == "table" and p.stored ~= true then
            out[#out + 1] = p
        end
    end
    return out
end

function M.VaultPieces()
    local out = {}
    for _, p in ipairs(M.state.pieces or {}) do
        if type(p) == "table" and p.stored == true then
            out[#out + 1] = p
        end
    end
    return out
end

function M.CabinetCount()
    return #M.CabinetPieces()
end

function M.VaultCount(filter)
    if filter == "craftable" then
        local cnt = 0
        for _, p in ipairs(M.state.pieces or {}) do
            if type(p) == "table" and p.stored == true and (M.CanCarvePiece(p) or M.CanMountPiece(p)) then
                cnt = cnt + 1
            end
        end
        return cnt
    end
    return #M.VaultPieces()
end

function M.BuildRoughFromPiece(p)
    local seed = p.seed or 421
    local stone = p.stone or "jade"
    local hue = p.hue or "green"
    local zhong = p.zhong or 0.6
    local J = p.J
    if not J then
        J = JadeData.MakeJadeRough(seed, { stone = stone, zhong = zhong, hue = hue, colorAmt = p.green or 0.5 }).J
    end
    local rough = {
        id = p.id,
        kind = "jade",
        stone = stone,
        hue = hue,
        zhong = zhong,
        seed = seed,
        J = J,
        crack = p.crack,
        cracks = p.cracks,
        phenom = p.phenom,
        originId = p.originId,
        originName = p.originName,
        costPaid = p.costPaid,
        partner = p.partner,
        treat = p.treat,
    }
    return rough, (p.toRough or Poly.MatScale(0.48, 0.48, 0.48))
end

---@param piece table
---@param opts table|nil
function M.AddPiece(piece, opts)
    if piece.id then
        local ex = M.FindPiece(piece.id)
        if ex then
            return ex, (ex.stored == true)
        end
    end
    piece.id = piece.id or M.NewId()
    M.state.pieces = M.state.pieces or {}
    if (opts and opts.toVault) or (not M.CanDisplayInCabinet(piece)) then
        piece.stored = true
        piece.slot = nil
    else
        local used = {}
        for _, p in ipairs(M.CabinetPieces()) do
            if type(p.slot) == "number" then used[p.slot] = true end
        end
        local cap = Config.CabinetCapacity(M.state)
        local chosen = nil
        if opts and type(opts.slot) == "number" and opts.slot >= 1 and opts.slot <= cap and not used[opts.slot] then
            chosen = opts.slot
        else
            for s = 1, cap do
                if not used[s] then
                    chosen = s
                    break
                end
            end
        end
        if chosen then
            piece.stored = nil
            piece.slot = chosen
        else
            piece.stored = true
            piece.slot = nil
        end
    end
    table.insert(M.state.pieces, 1, piece)
    M.MarkDirty()
    M.Flush()
    return piece, (piece.stored == true)
end

function M.FindPiece(id)
    for _, p in ipairs(M.state.pieces or {}) do
        if p.id == id then return p end
    end
    return nil
end

function M.MoveToVault(id)
    local p = M.FindPiece(id)
    if not p then return false, "未找到藏品" end
    if p.master then return false, "赠藏不可下架" end
    if p.stored == true then return true end
    if M.state.showcasePieceId == id then M.state.showcasePieceId = nil end
    p.stored = true
    p.slot = nil
    M.MarkDirty()
    M.Flush()
    return true
end

function M.MoveToCabinet(id, targetSlot)
    local p = M.FindPiece(id)
    if not p then return false, "未找到藏品" end
    local canDisp, reason = M.CanDisplayInCabinet(p)
    if not canDisp then return false, reason end
    if p.stored ~= true then return true, p.slot end
    local cap = Config.CabinetCapacity(M.state)
    local used = {}
    for _, it in ipairs(M.CabinetPieces()) do
        if type(it.slot) == "number" then used[it.slot] = true end
    end
    local chosen = nil
    if type(targetSlot) == "number" and targetSlot >= 1 and targetSlot <= cap and not used[targetSlot] then
        chosen = targetSlot
    else
        for s = 1, cap do
            if not used[s] then
                chosen = s
                break
            end
        end
    end
    if not chosen then
        return false, "展柜已满，先下架或升级"
    end
    p.stored = nil
    p.slot = chosen
    M.MarkDirty()
    M.Flush()
    return true, chosen
end

function M.ReplacePiece(oldId, newPiece)
    newPiece.id = newPiece.id or M.NewId()
    local ps = M.state.pieces or {}
    for i = 1, #ps do
        if ps[i].id == oldId then
            local old = ps[i]
            newPiece.stored = old.stored
            newPiece.slot = old.slot
            if not M.CanDisplayInCabinet(newPiece) then
                newPiece.stored = true
                newPiece.slot = nil
            end
            ps[i] = newPiece
            if M.state.showcasePieceId == oldId then
                M.state.showcasePieceId = M.IsInCabinet(newPiece) and newPiece.id or nil
            end
            M.MarkDirty()
            M.Flush()
            return newPiece, true
        end
    end
    return M.AddPiece(newPiece, { toVault = true })
end

function M.RemovePiece(id)
    ---@type table[]
    local ps = M.state.pieces
    for i = #ps, 1, -1 do
        if ps[i].id == id then
            table.remove(ps, i)
            if M.state.showcasePieceId == id then M.state.showcasePieceId = nil end
            M.MarkDirty()
            M.Flush()
            return true
        end
    end
    return false
end

function M.Redeem(code)
    local key = string.upper((code or ""):gsub("%s+", ""))
    if key == "" then return false, "请输入兑换码" end
    local reward = Config.REDEEM_CODES[key]
    if not reward then return false, "兑换码无效" end
    M.state.redeemedCodes = M.state.redeemedCodes or {}
    if M.state.redeemedCodes[key] then return false, "已领过该兑换码" end
    M.state.redeemedCodes[key] = true
    local addGold = reward.money or 0
    M.state.money = math.max(0, math.floor((M.state.money or 0) + addGold))
    M.PushLedger("money", addGold, M.state.money, "兑换码：" .. key)
    M.MarkDirty()
    M.Flush()
    return true, reward.label or "兑换成功"
end

function M.FormatTime(sec)
    if not sec or sec <= 0 then return "--" end
    return os.date("%m-%d %H:%M", sec)
end

function M.AddMastery(key, delta)
    M.state.mastery = M.state.mastery or {}
    local prevXp = math.floor(tonumber(M.state.mastery[key]) or 0)
    local prevLv = Config.MasteryLevel(prevXp)
    local newXp = prevXp + (delta or 1)
    M.state.mastery[key] = newXp
    local newLv = Config.MasteryLevel(newXp)
    M.MarkDirty()
    return newLv, newLv > prevLv, newXp
end

local idSeq = 0
function M.NewId()
    idSeq = idSeq + 1
    return string.format("p%x%02x%x", os.time() % 65536, idSeq % 256, math.random(0, 4095))
end

M._NormalizeState = normalizeState

return M
