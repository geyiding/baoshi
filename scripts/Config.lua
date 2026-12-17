-- 全局配置、升级档位、兑换码与舞台常量
local M = {}

M.START_MONEY = 30000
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
        suf = " 金"
    elseif type(withUnit) == "string" then
        suf = withUnit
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
        descs = { "熟练+1·甜区+35%·瑕疵-10%", "熟练+2·甜区+70%·瑕疵-18%", "熟练+3·甜区翻倍·显甜区色带", "大师阶·甜区×2.6·极稳出精工" },
    },
    stripping = {
        name = "精雕台架",
        max = 3,
        costs = { 1500, 4500, 14000 },
        descs = { "震裂风险 -25%", "震裂风险 -50%", "震裂 -75%·临裂 0.5秒闪警" },
    },
    saw = {
        name = "油青玉锯",
        max = 2,
        costs = { 3000, 9500 },
        descs = { "切石更快", "切石快稳·每石可回刀一次" },
    },
    setting = {
        name = "金工锻台",
        max = 4,
        costs = { 3000, 10000, 30000, 120000 },
        reqFame = { 0, 0, 0, 150 },
        descs = { "成件估价 +10%", "成件估价 +20%", "成件估价 +35%·解锁双层光环", "大师阶·成件估价 +55%" },
    },
    cabinet = {
        name = "紫檀展柜",
        max = 2,
        costs = { 4500, 15000 },
        descs = { "展位扩至 18", "展位 36·设镇店之宝(+0.1溢价)" },
    },
    license = {
        name = "老坑矿证",
        max = 4,
        costs = { 5000, 16000, 48000, 180000 },
        reqFame = { 0, 0, 0, 150 },
        descs = { "体力+4·名贵增", "体力+8·翡翠增", "体力+12·每日首下矿老矿工指路", "大师阶·体力+16·矿脉丰沛" },
    },
    headlamp = {
        name = "矿工头灯",
        max = 3,
        costs = { 600, 1800, 5000 },
        descs = { "照亮+20%·微光早现", "广角强光·深层透亮", "强灯透脉·公盘每石独立6秒" },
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
    saw = 2,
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
    BAOJIANG2026 = { money = 5000, label = "开张贺礼 +5000金" },
    BAOSHIDASHI = { money = 8000, label = "匠心赠礼 +8000金" },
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

local FACET_MULT = { 1.0, 1.35, 1.70, 2.10, 2.60 }
local STRIP_MULT = { 1.0, 0.75, 0.50, 0.25 }
local SALE_MULT = { 1.0, 1.10, 1.20, 1.35, 1.55 }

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
    local riskPct = math.max(0, math.min(48, meta.risk + deficit * 9 - skillLv * 7))
    local sweetScale = (FACET_MULT[shopLv + 1] or 2.60) * meta.sweet * (1.0 + mLv * 0.12)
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
    return FACET_MULT[lv + 1] or 2.60
end

function M.StripChipScale(st)
    local lv = math.floor(M.UpgradeLevel(st, "stripping"))
    return STRIP_MULT[lv + 1] or 0.25
end

function M.MineStamina(st)
    local lv = math.floor(M.UpgradeLevel(st, "license"))
    return M.BASE_STAMINA + lv * 4
end

function M.MineRareBonus(st)
    return M.UpgradeLevel(st, "license")
end

local HEADLAMP_TIERS = {
    [0] = { lv = 0, fov = 64, brightness = 6.2, range = 28, ambientMul = 1.00, keyI = 0.36, rimI = 0.56, seepExp = 0.06 },
    [1] = { lv = 1, fov = 72, brightness = 7.4, range = 30, ambientMul = 1.22, keyI = 0.44, rimI = 0.65, seepExp = 0.04 },
    [2] = { lv = 2, fov = 80, brightness = 8.6, range = 32, ambientMul = 1.45, keyI = 0.52, rimI = 0.74, seepExp = 0.025 },
    [3] = { lv = 3, fov = 88, brightness = 9.8, range = 36, ambientMul = 1.68, keyI = 0.62, rimI = 0.84, seepExp = 0.015 },
}

function M.MineHeadlamp(st)
    local lv = math.max(0, math.min(3, math.floor(M.UpgradeLevel(st, "headlamp"))))
    return HEADLAMP_TIERS[lv] or HEADLAMP_TIERS[0]
end

function M.SaleMultiplier(st)
    local lv = math.floor(M.UpgradeLevel(st, "setting"))
    local base = SALE_MULT[lv + 1] or 1.55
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
