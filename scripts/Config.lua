-- 全局配置、升级档位、兑换码与舞台常量
local M = {}

M.START_MONEY = 3000
M.BASE_STAMINA = 26
M.TRIPS_PER_DAY = 2
M.BASKET_MAX = 4
M.ROUGH_MM = 8.0
M.MM = 0.1
M.CABINET_BASE_CAP = 9

-- 工坊升级档位（每级提供真实机制加成）
---@type table<string, {name:string, max:integer, costs:integer[], descs:string[]}>
M.UPGRADES = {
    faceting = {
        name = "八角磨盘",
        max = 3,
        costs = { 800, 1800, 3500 },
        descs = { "交棱窗口 +35%", "交棱窗口 +70%", "交棱窗口 +110%" },
    },
    stripping = {
        name = "精雕台架",
        max = 3,
        costs = { 700, 1500, 3000 },
        descs = { "震裂风险 -25%", "震裂风险 -50%", "震裂风险 -75%" },
    },
    saw = {
        name = "油青玉锯",
        max = 2,
        costs = { 1200, 2600 },
        descs = { "切石更快", "切石快且稳" },
    },
    setting = {
        name = "金工锻台",
        max = 3,
        costs = { 900, 2000, 4200 },
        descs = { "成件估价 +10%", "成件估价 +20%", "成件估价 +35%" },
    },
    cabinet = {
        name = "紫檀展柜",
        max = 2,
        costs = { 1000, 2500 },
        descs = { "展位扩至 18", "展位扩至 36" },
    },
    license = {
        name = "老坑矿证",
        max = 3,
        costs = { 1000, 2400, 5000 },
        descs = { "体力+4·名贵增", "体力+8·翡翠增", "体力+12·出极品" },
    },
    backpack = {
        name = "行囊矿篓",
        max = 2,
        costs = { 900, 2200 },
        descs = { "背包扩至 5×4", "背包扩至 5×5" },
    },
}

M.REDEEM_CODES = {
    BAOJIANG2026 = { money = 500, label = "开张贺礼 +500金" },
    BAOSHIDASHI = { money = 800, label = "匠心赠礼 +800金" },
}

function M.UpgradeLevel(st, key)
    if not st or not st.upgrades then return 0 end
    return tonumber(st.upgrades[key]) or 0
end

local FACET_MULT = { 1.0, 1.35, 1.70, 2.10 }
local STRIP_MULT = { 1.0, 0.75, 0.50, 0.25 }
local SALE_MULT = { 1.0, 1.10, 1.20, 1.35 }

function M.FacetWindow(st)
    local lv = math.floor(M.UpgradeLevel(st, "faceting"))
    return FACET_MULT[lv + 1] or 2.10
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

function M.SaleMultiplier(st)
    local lv = math.floor(M.UpgradeLevel(st, "setting"))
    return SALE_MULT[lv + 1] or 1.35
end

function M.CabinetCapacity(st)
    local lv = M.UpgradeLevel(st, "cabinet")
    if lv >= 2 then return 36 end
    if lv == 1 then return 18 end
    return M.CABINET_BASE_CAP
end

function M.BackpackGrid(st)
    local lv = math.floor(M.UpgradeLevel(st, "backpack"))
    if lv >= 2 then return 5, 5 end
    if lv == 1 then return 5, 4 end
    return 4, 4
end

return M
