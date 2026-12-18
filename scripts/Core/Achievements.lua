-- 里程碑成就核心判定、持久化纪录与红点统计（纯逻辑层，不反向 require Gui）
local Store = require("Core/Store")
local Config = require("Config")
local AchievementData = require("Data/AchievementData")

local M = {}

local floor, max, min = math.floor, math.max, math.min

---@type fun(def:table, unlockInfo:table)|nil
M.onUnlock = nil
---@type fun()|nil
M.onChanged = nil

local MYTHIC_PHENOMS = {
    cullinan_star = true,
    primordial_jade = true,
    imperial_tianhuang = true,
}

function M.EnsureState()
    local st = Store.state
    if type(st) ~= "table" then return nil end
    if type(st.achievements) ~= "table" then
        st.achievements = {}
    end
    local ach = st.achievements
    if type(ach.unlocked) ~= "table" then
        ach.unlocked = {}
    end
    if type(ach.records) ~= "table" then
        ach.records = {}
    end
    local rec = ach.records
    rec.maxRoughVal = max(0, floor(tonumber(rec.maxRoughVal) or 0))
    rec.maxPieceVal = max(0, floor(tonumber(rec.maxPieceVal) or 0))
    rec.maxDealVal = max(0, floor(tonumber(rec.maxDealVal) or 0))
    rec.maxProfitVal = max(0, floor(tonumber(rec.maxProfitVal) or 0))
    rec.originCerts = max(0, floor(tonumber(rec.originCerts) or 0))
    rec.mythicCount = max(0, floor(tonumber(rec.mythicCount) or 0))
    return ach
end

local function metricValue(metric)
    local st = Store.state
    local ach = M.EnsureState()
    if not st or not ach then return 0 end
    local rec = ach.records
    local stats = st.stats or {}
    if metric == "deepestM" then
        return tonumber(stats.deepestM) or 0
    elseif metric == "money" then
        return tonumber(st.money) or 0
    elseif metric == "sold" then
        return tonumber(stats.sold) or 0
    elseif metric == "fakesCaught" then
        return tonumber(stats.fakesCaught) or 0
    elseif metric == "maxRoughVal" then
        return rec.maxRoughVal or 0
    elseif metric == "maxPieceVal" then
        return rec.maxPieceVal or 0
    elseif metric == "maxDealVal" then
        return rec.maxDealVal or 0
    elseif metric == "maxProfitVal" then
        return rec.maxProfitVal or 0
    elseif metric == "originCerts" then
        return rec.originCerts or 0
    elseif metric == "mythicCount" then
        return rec.mythicCount or 0
    end
    return 0
end

local function evaluateMetric(metric, observedVal)
    local ach = M.EnsureState()
    if not ach then return 0 end
    local st = Store.state
    local dayNow = max(1, floor(tonumber(st and st.day) or 1))
    local val = max(tonumber(observedVal) or 0, metricValue(metric))
    local newly = 0
    for _, def in ipairs(AchievementData.ITEMS) do
        if def.metric == metric and not ach.unlocked[def.id] and val >= (def.target or 1) then
            local info = {
                day = dayNow,
                val = (def.unit == "m") and (floor(val * 10 + 0.5) / 10) or floor(val + 0.5),
                seen = false,
            }
            ach.unlocked[def.id] = info
            newly = newly + 1
            if M.onUnlock then
                pcall(M.onUnlock, def, info)
            end
        end
    end
    if newly > 0 then
        Store.MarkDirty()
        Store.Flush()
        if M.onChanged then pcall(M.onChanged) end
    end
    return newly
end

function M.CheckDepth(m)
    local ach = M.EnsureState()
    if not ach then return 0 end
    local v = max(0, tonumber(m) or 0)
    if Store.state and Store.state.stats then
        Store.state.stats.deepestM = max(tonumber(Store.state.stats.deepestM) or 0, v)
    end
    return evaluateMetric("deepestM", v)
end

function M.CheckRoughMined(rough, trueVal)
    local ach = M.EnsureState()
    if not ach or not rough then return 0 end
    local v = max(0, floor(tonumber(trueVal) or 0))
    if v > ach.records.maxRoughVal then
        ach.records.maxRoughVal = v
        Store.MarkDirty()
    end
    return evaluateMetric("maxRoughVal", v)
end

function M.CheckPieceCrafted(piece)
    local ach = M.EnsureState()
    if not ach or not piece then return 0 end
    local v = max(0, floor(tonumber(piece.price) or 0))
    if v > ach.records.maxPieceVal then
        ach.records.maxPieceVal = v
        Store.MarkDirty()
    end
    local ph = piece.phenom or piece.rare
    local isMythic = (ph ~= nil and MYTHIC_PHENOMS[ph] == true)
    if isMythic and ach.records.mythicCount < 1 then
        ach.records.mythicCount = 1
        Store.MarkDirty()
    end
    local n1 = evaluateMetric("maxPieceVal", v)
    local n2 = isMythic and evaluateMetric("mythicCount", ach.records.mythicCount) or 0
    return n1 + n2
end

function M.CheckSale(dealPrice, netProfit, _soldVia, _piece)
    local ach = M.EnsureState()
    if not ach then return 0 end
    local dp = max(0, floor(tonumber(dealPrice) or 0))
    local np = max(0, floor(tonumber(netProfit) or 0))
    if dp > ach.records.maxDealVal then
        ach.records.maxDealVal = dp
        Store.MarkDirty()
    end
    if np > ach.records.maxProfitVal then
        ach.records.maxProfitVal = np
        Store.MarkDirty()
    end
    local n1 = evaluateMetric("maxDealVal", dp)
    local n2 = evaluateMetric("maxProfitVal", np)
    local n3 = evaluateMetric("sold", Store.state and Store.state.stats and Store.state.stats.sold or 0)
    return n1 + n2 + n3
end

function M.CheckRoughSale(soldPrice, netProfit)
    local ach = M.EnsureState()
    if not ach then return 0 end
    local sp = max(0, floor(tonumber(soldPrice) or 0))
    local np = max(0, floor(tonumber(netProfit) or 0))
    if sp > ach.records.maxDealVal then
        ach.records.maxDealVal = sp
        Store.MarkDirty()
    end
    if np > ach.records.maxProfitVal then
        ach.records.maxProfitVal = np
        Store.MarkDirty()
    end
    local n1 = evaluateMetric("maxDealVal", sp)
    local n2 = evaluateMetric("maxProfitVal", np)
    return n1 + n2
end

function M.CheckWealth(money)
    local ach = M.EnsureState()
    if not ach then return 0 end
    return evaluateMetric("money", tonumber(money) or 0)
end

function M.CheckCertificate(tier, piece)
    local ach = M.EnsureState()
    if not ach then return 0 end
    local n1 = 0
    if tier == "origin" then
        ach.records.originCerts = (ach.records.originCerts or 0) + 1
        Store.MarkDirty()
        n1 = evaluateMetric("originCerts", ach.records.originCerts)
    end
    local n2 = piece and evaluateMetric("maxPieceVal", tonumber(piece.price) or 0) or 0
    return n1 + n2
end

function M.CheckFakes(cnt)
    local ach = M.EnsureState()
    if not ach then return 0 end
    return evaluateMetric("fakesCaught", tonumber(cnt) or 0)
end

function M.IsUnlocked(id)
    local ach = M.EnsureState()
    return ach ~= nil and ach.unlocked[id] ~= nil
end

function M.GetUnlockInfo(id)
    local ach = M.EnsureState()
    return ach and ach.unlocked[id] or nil
end

function M.ProgressOf(def)
    if not def then return 0, 1, 0, false end
    local info = M.GetUnlockInfo(def.id)
    local tgt = max(1, tonumber(def.target) or 1)
    local cur = metricValue(def.metric)
    if info then
        cur = max(cur, tonumber(info.val) or tgt, tgt)
    end
    local frac = min(1.0, max(0.0, cur / tgt))
    return cur, tgt, frac, (info ~= nil)
end

function M.FormatMetricVal(def, val)
    val = max(0, tonumber(val) or 0)
    if not def then return tostring(floor(val)) end
    if def.unit == "m" then
        local r = floor(val * 10 + 0.5) / 10
        if r % 1 == 0 then return string.format("%d米", floor(r)) end
        return string.format("%.1f米", r)
    elseif def.unit == "money" then
        return Config.FmtMoney(val, true)
    elseif def.unit == "flag" then
        return val >= 1 and "已达成" or "未获取"
    else
        return string.format("%d", floor(val + 0.5))
    end
end

function M.Summary()
    local ach = M.EnsureState()
    local total = #AchievementData.ITEMS
    local done = 0
    local unseen = 0
    if ach then
        for _, def in ipairs(AchievementData.ITEMS) do
            local u = ach.unlocked[def.id]
            if u then
                done = done + 1
                if u.seen == false then
                    unseen = unseen + 1
                end
            end
        end
    end
    return done, total, unseen
end

function M.HasUnseen()
    local _, _, unseen = M.Summary()
    return unseen > 0
end

function M.MarkAllSeen()
    local ach = M.EnsureState()
    if not ach then return false end
    local dirty = false
    for _, info in pairs(ach.unlocked) do
        if type(info) == "table" and info.seen == false then
            info.seen = true
            dirty = true
        end
    end
    if dirty then
        Store.MarkDirty()
        Store.Flush()
        if M.onChanged then pcall(M.onChanged) end
    end
    return dirty
end

-- QA / 管理员调试：强制解锁一项成就以验弹窗特效
function M.DebugUnlock(id)
    local def = AchievementData.Get(id) or AchievementData.ITEMS[1]
    local ach = M.EnsureState()
    if not ach or not def then return false end
    local dayNow = max(1, floor(tonumber(Store.state and Store.state.day) or 1))
    local info = {
        day = dayNow,
        val = def.target or 1,
        seen = false,
    }
    ach.unlocked[def.id] = info
    if def.metric == "maxRoughVal" then ach.records.maxRoughVal = max(ach.records.maxRoughVal, info.val)
    elseif def.metric == "maxPieceVal" then ach.records.maxPieceVal = max(ach.records.maxPieceVal, info.val)
    elseif def.metric == "maxDealVal" then ach.records.maxDealVal = max(ach.records.maxDealVal, info.val)
    elseif def.metric == "maxProfitVal" then ach.records.maxProfitVal = max(ach.records.maxProfitVal, info.val)
    elseif def.metric == "originCerts" then ach.records.originCerts = max(ach.records.originCerts, 1)
    elseif def.metric == "mythicCount" then ach.records.mythicCount = max(ach.records.mythicCount, 1)
    end
    Store.MarkDirty()
    if M.onUnlock then pcall(M.onUnlock, def, info) end
    if M.onChanged then pcall(M.onChanged) end
    return true, def, info
end

return M
