-- 全局配置、升级档位、兑换码与舞台常量
local M = {}

M.START_MONEY = 3000
M.CURRENCY = "元"
M.PRICE_VER = 2
M.BASE_STAMINA = 40
M.TRIPS_PER_DAY = 2
M.BASKET_MAX = 4
M.ROUGH_MM = 8.0
M.MM = 0.1
M.CABINET_BASE_CAP = 9
M.WAREHOUSE_BASE_CAP = 18

M.ENFORCE_FAME_GATES = false

function M.RoundPrice(x)
    local v = tonumber(x) or 0
    if v <= 0 then return 0 end
    local step = 10
    if v >= 1000000 then step = 10000
    elseif v >= 100000 then step = 1000
    elseif v >= 10000 then step = 100
    elseif v >= 1000 then step = 50 end
    return math.floor(v / step + 0.5) * step
end

function M.FmtMoney(n, withUnit)
    local v = math.floor((tonumber(n) or 0) + 0.5)
    local sign = v < 0 and "-" or ""
    local a = math.abs(v)
    local body
    if a >= 100000000 then
        local y = math.floor(a / 1000000 + 0.5) / 100
        local s = string.format("%.2f", y):gsub("%.?0+$", "")
        body = s .. "亿"
    elseif a >= 1000000 then
        body = string.format("%d万", math.floor(a / 10000 + 0.5))
    elseif a >= 10000 then
        local w = math.floor(a / 100 + 0.5) / 100
        local s = string.format("%.2f", w):gsub("%.?0+$", "")
        body = s .. "万"
    else
        body = string.format("%d", a)
    end
    local suf = ""
    if withUnit == true then
        suf = " 元"
    elseif type(withUnit) == "string" then
        suf = (withUnit == "金" or withUnit == "元") and "元" or withUnit
    end
    return sign .. body .. suf
end

-- 工坊升级档位（每级提供真实机制加成；Lv4 为大师级）
---@type table<string, {name:string, max:integer, costs:integer[], descs:string[], reqFame?:integer[]}>
M.UPGRADES = {
    faceting = {
        name = "切工技艺",
        max = 4,
        costs = { 2500, 8000, 22000, 80000 },
        reqFame = { 0, 0, 0, 150 },
        descs = { "甜区+12%·风险-3%", "甜区+25%·风险-6%", "甜区+38%·显甜区色带", "大师阶·甜区+50%·风险-12%" },
    },
    stripping = {
        name = "剥皮夹具",
        max = 3,
        costs = { 1500, 4500, 14000 },
        descs = { "震裂风险 -10%", "震裂风险 -20%", "震裂 -30%·临裂闪警" },
    },
    setting = {
        name = "金工锻台",
        max = 4,
        costs = { 3000, 10000, 30000, 120000 },
        reqFame = { 0, 0, 0, 150 },
        descs = { "成件估价 +3%", "成件估价 +6%", "成件估价 +10%·双层光环", "大师阶·成件估价 +15%" },
    },
    cabinet = {
        name = "紫檀展柜",
        max = 2,
        costs = { 4500, 15000 },
        descs = { "展位扩至 18", "展位 36·镇店之宝(+5%溢价)" },
    },
    license = {
        name = "勘探资质",
        max = 3,
        costs = { 5000, 16000, 48000 },
        descs = { "下矿体力 +3", "下矿体力 +6", "体力+10·每日首矿指路" },
    },
    headlamp = {
        name = "矿工头灯",
        max = 3,
        costs = { 600, 1800, 5000 },
        descs = { "矿洞微亮·挑料灯+3次", "矿洞明亮·公盘灯更久", "广角强灯·公盘每石6秒" },
    },
    backpack = {
        name = "行囊矿篓",
        max = 2,
        costs = { 1200, 4000 },
        descs = { "背包扩至 5×4", "背包 5×5·同种原石自动叠放" },
    },
    warehouse = {
        name = "原石库房",
        max = 2,
        costs = { 4000, 14000 },
        descs = { "原石仓扩至 27 格", "原石仓扩至 36 格" },
    },
}

M.ABILITY_LEVELS = {
    faceting = 3,
    stripping = 3,
    setting = 3,
    cabinet = 2,
    license = 3,
    headlamp = 3,
    backpack = 2,
}

M.LAB_TOOLS = {
    loupe = { id = "loupe", name = "十倍镜", price = 0 },
    uv    = { id = "uv",    name = "紫外灯", price = 1000 },
    spec  = { id = "spec",  name = "光谱仪", price = 18000 },
}

M.REDEEM_CODES = {
    BAOJIANG2026 = { money = 5000, label = "开张贺礼 +5000元" },
    BAOSHIDASHI = { money = 8000, label = "匠心赠礼 +8000元" },
}

function M.UpgradeLevel(st, key)
    if not st or not st.upgrades then return 0 end
    return tonumber(st.upgrades[key]) or 0
end

function M.HasAbility(st, key)
    local req = M.ABILITY_LEVELS[key]
    if not req then return false end
    return math.floor(M.UpgradeLevel(st, key)) >= req
end

local FACET_MULT = { 1.0, 1.12, 1.25, 1.38, 1.50 }
local STRIP_MULT = { 1.0, 0.90, 0.80, 0.70 }
local SALE_MULT = { 1.0, 1.03, 1.06, 1.10, 1.15 }
local STAM_BONUS = { 0, 3, 6, 10 }

local MASTERY_XP = { 0, 2, 5, 10 }
local CUT_BASE = {
    round    = { diff = 3, sweet = 0.78, risk = 32 },
    princess = { diff = 2, sweet = 0.90, risk = 18 },
    oval     = { diff = 2, sweet = 0.95, risk = 14 },
    emerald  = { diff = 1, sweet = 1.12, risk = 6  },
    cabochon = { diff = 1, sweet = 1.18, risk = 4  },
}

function M.MasteryLevel(xp)
    xp = math.floor(tonumber(xp) or 0)
    local lv = 0
    for i = 2, #MASTERY_XP do
        if xp >= MASTERY_XP[i] then lv = i - 1 end
    end
    return lv
end

function M.CutMasteryInfo(st, cutId)
    local meta = CUT_BASE[cutId] or CUT_BASE.round
    local xp = st and st.mastery and tonumber(st.mastery[cutId]) or 0
    local mLv = M.MasteryLevel(xp)
    local shopLv = math.floor(M.UpgradeLevel(st, "faceting"))
    local skillLv = mLv + shopLv
    local deficit = math.max(0, meta.diff - skillLv)
    local riskPct = math.max(4, math.min(48, meta.risk + deficit * 6 - skillLv * 3))
    local sweetScale = (FACET_MULT[shopLv + 1] or 1.50) * meta.sweet * (1.0 + mLv * 0.06)
    local riskText
    if riskPct <= 6 then riskText = "稳妥"
    elseif riskPct <= 18 then riskText = string.format("微险 %d%%", riskPct)
    else riskText = string.format("高险 %d%%", riskPct) end
    return {
        xp = xp,
        masteryLv = mLv,
        shopLv = shopLv,
        skillLv = skillLv,
        difficulty = meta.diff,
        deficit = deficit,
        riskPct = riskPct,
        sweetScale = sweetScale,
        riskText = riskText,
    }
end

function M.FacetWindow(st)
    local lv = math.floor(M.UpgradeLevel(st, "faceting"))
    return FACET_MULT[lv + 1] or 1.50
end

function M.StripChipScale(st)
    local lv = math.floor(M.UpgradeLevel(st, "stripping"))
    return STRIP_MULT[lv + 1] or 0.70
end

function M.MineStamina(st)
    local lv = math.max(0, math.min(3, math.floor(M.UpgradeLevel(st, "license"))))
    return M.BASE_STAMINA + (STAM_BONUS[lv + 1] or 10)
end

function M.MineRareBonus(_)
    return 0
end

local HEADLAMP_TIERS = {
    [0] = { lv = 0, fov = 64, brightness = 6.2, range = 28, ambientMul = 1.00, keyI = 0.36, rimI = 0.56, seepExp = 0.06 },
    [1] = { lv = 1, fov = 70, brightness = 6.8, range = 30, ambientMul = 1.08, keyI = 0.40, rimI = 0.60, seepExp = 0.04 },
    [2] = { lv = 2, fov = 76, brightness = 7.4, range = 32, ambientMul = 1.16, keyI = 0.44, rimI = 0.64, seepExp = 0.025 },
    [3] = { lv = 3, fov = 82, brightness = 8.0, range = 35, ambientMul = 1.24, keyI = 0.48, rimI = 0.68, seepExp = 0.015 },
}

function M.MineHeadlamp(st)
    local lv = math.max(0, math.min(3, math.floor(M.UpgradeLevel(st, "headlamp"))))
    return HEADLAMP_TIERS[lv] or HEADLAMP_TIERS[0]
end

function M.SaleMultiplier(st)
    local lv = math.floor(M.UpgradeLevel(st, "setting"))
    local base = SALE_MULT[lv + 1] or 1.15
    local amber = (st and st.curios and math.min(3, math.max(0, math.floor(tonumber(st.curios.amber_fossil) or 0)))) or 0
    return base + amber * 0.05
end

function M.CabinetCapacity(st)
    local lv = M.UpgradeLevel(st, "cabinet")
    if lv >= 2 then return 36 end
    if lv == 1 then return 18 end
    return M.CABINET_BASE_CAP
end

function M.WarehouseCapacity(st)
    local lv = math.max(0, math.min(2, math.floor(M.UpgradeLevel(st, "warehouse"))))
    return M.WAREHOUSE_BASE_CAP + lv * 9
end

function M.BackpackGrid(st)
    local lv = math.floor(M.UpgradeLevel(st, "backpack"))
    if lv >= 2 then return 5, 5 end
    if lv == 1 then return 5, 4 end
    return 4, 4
end

return M
