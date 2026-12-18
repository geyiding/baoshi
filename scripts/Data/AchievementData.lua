-- 里程碑成就定义：6 大类 × 6 阶（共 36 项纵深里程碑，覆盖采矿/原石/巨作/大单/暴利/名望）
local M = {}

M.CATEGORIES = {
    { id = "mine",   label = "采矿", icon = "Textures/Achievements/ach_mine.png",   rgb = { 0.24, 0.82, 0.56 } },
    { id = "rough",  label = "原石", icon = "Textures/Achievements/ach_rough.png",  rgb = { 0.16, 0.88, 0.48 } },
    { id = "craft",  label = "巨作", icon = "Textures/Achievements/ach_craft.png",  rgb = { 0.78, 0.62, 1.00 } },
    { id = "deal",   label = "大单", icon = "Textures/Achievements/ach_deal.png",   rgb = { 0.96, 0.74, 0.30 } },
    { id = "profit", label = "暴利", icon = "Textures/Achievements/ach_profit.png", rgb = { 0.98, 0.78, 0.28 } },
    { id = "master", label = "名望", icon = "Textures/Achievements/ach_master.png", rgb = { 1.00, 0.84, 0.42 } },
}

local CAT_MAP = {}
for _, c in ipairs(M.CATEGORIES) do
    CAT_MAP[c.id] = c
end

M.ITEMS = {
    -- 1. 采矿深度（6 项）
    { id = "depth_10",  cat = "mine", tier = 1, title = "初探浅渊", desc = "深渊掘进达 10 米",  metric = "deepestM", target = 10,  unit = "m" },
    { id = "depth_30",  cat = "mine", tier = 2, title = "老脉开山", desc = "深渊掘进达 30 米",  metric = "deepestM", target = 30,  unit = "m" },
    { id = "depth_80",  cat = "mine", tier = 2, title = "赤铁寻踪", desc = "深渊掘进达 80 米",  metric = "deepestM", target = 80,  unit = "m" },
    { id = "depth_160", cat = "mine", tier = 3, title = "暗河行者", desc = "深渊掘进达 160 米", metric = "deepestM", target = 160, unit = "m" },
    { id = "depth_300", cat = "mine", tier = 4, title = "金伯利客", desc = "深渊掘进达 300 米", metric = "deepestM", target = 300, unit = "m" },
    { id = "depth_500", cat = "mine", tier = 4, title = "地心征服", desc = "深渊掘进达 500 米", metric = "deepestM", target = 500, unit = "m" },

    -- 2. 原石爆品（6 项：1万 ~ 5000万）
    { id = "rough_1w",    cat = "rough", tier = 1, title = "初识玉骨", desc = "单石真价破 1 万元",    metric = "maxRoughVal", target = 10000,    unit = "money" },
    { id = "rough_10w",   cat = "rough", tier = 2, title = "十万见涨", desc = "单石真价破 10 万元",   metric = "maxRoughVal", target = 100000,   unit = "money" },
    { id = "rough_100w",  cat = "rough", tier = 3, title = "百万老坑", desc = "单石真价破 100 万元",  metric = "maxRoughVal", target = 1000000,  unit = "money" },
    { id = "rough_500w",  cat = "rough", tier = 3, title = "五百珍胚", desc = "单石真价破 500 万元",  metric = "maxRoughVal", target = 5000000,  unit = "money" },
    { id = "rough_2000w", cat = "rough", tier = 4, title = "千万石王", desc = "单石真价破 2000 万元", metric = "maxRoughVal", target = 20000000, unit = "money" },
    { id = "rough_5000w", cat = "rough", tier = 4, title = "旷世巨胚", desc = "单石真价破 5000 万元", metric = "maxRoughVal", target = 50000000, unit = "money" },

    -- 3. 匠心巨作（6 项：1万 ~ 1亿 + 神话异象）
    { id = "piece_1w",     cat = "craft", tier = 1, title = "巧手成器", desc = "制成万元级以上珠宝",   metric = "maxPieceVal", target = 10000,     unit = "money" },
    { id = "piece_10w",    cat = "craft", tier = 2, title = "匠心名作", desc = "制成 10 万元以上珍宝", metric = "maxPieceVal", target = 100000,    unit = "money" },
    { id = "piece_100w",   cat = "craft", tier = 3, title = "百万传世", desc = "制成百万元级绝品首饰", metric = "maxPieceVal", target = 1000000,   unit = "money" },
    { id = "piece_1000w",  cat = "craft", tier = 4, title = "千万国宝", desc = "制成千万元级镇馆重器", metric = "maxPieceVal", target = 10000000,  unit = "money" },
    { id = "piece_1y",     cat = "craft", tier = 4, title = "亿元传奇", desc = "制成亿元级旷世圣品",   metric = "maxPieceVal", target = 100000000, unit = "money" },
    { id = "piece_mythic", cat = "craft", tier = 4, title = "神话异象", desc = "觉醒太古或库里南异象", metric = "mythicCount", target = 1,         unit = "count" },

    -- 4. 豪客大单（6 项：2万 ~ 3亿）
    { id = "deal_2w",    cat = "deal", tier = 1, title = "万金首捷", desc = "单笔成交突破 2 万元",   metric = "maxDealVal", target = 20000,     unit = "money" },
    { id = "deal_15w",   cat = "deal", tier = 2, title = "朱印满堂", desc = "单笔成交突破 15 万元",  metric = "maxDealVal", target = 150000,    unit = "money" },
    { id = "deal_100w",  cat = "deal", tier = 3, title = "百万名单", desc = "单笔成交突破 100 万元", metric = "maxDealVal", target = 1000000,   unit = "money" },
    { id = "deal_1000w", cat = "deal", tier = 3, title = "千万重约", desc = "单笔成交破 1000 万元",  metric = "maxDealVal", target = 10000000,  unit = "money" },
    { id = "deal_1y",    cat = "deal", tier = 4, title = "亿金落锤", desc = "单笔成交突破 1 亿元",   metric = "maxDealVal", target = 100000000, unit = "money" },
    { id = "deal_3y",    cat = "deal", tier = 4, title = "三亿传世", desc = "单笔成交突破 3 亿元",   metric = "maxDealVal", target = 300000000, unit = "money" },

    -- 5. 慧眼暴利（6 项：1万 ~ 1亿 + 产地大证）
    { id = "profit_1w",    cat = "profit", tier = 1, title = "初尝盈余", desc = "单件净利突破 1 万元",   metric = "maxProfitVal", target = 10000,     unit = "money" },
    { id = "profit_10w",   cat = "profit", tier = 2, title = "慧眼如炬", desc = "单件净利突破 10 万元",  metric = "maxProfitVal", target = 100000,    unit = "money" },
    { id = "profit_100w",  cat = "profit", tier = 3, title = "百万暴涨", desc = "单件净利突破 100 万元", metric = "maxProfitVal", target = 1000000,   unit = "money" },
    { id = "profit_1000w", cat = "profit", tier = 4, title = "千万大涨", desc = "单件净利破 1000 万元",  metric = "maxProfitVal", target = 10000000,  unit = "money" },
    { id = "profit_1y",    cat = "profit", tier = 4, title = "一石破亿", desc = "单件净利突破 1 亿元",   metric = "maxProfitVal", target = 100000000, unit = "money" },
    { id = "cert_origin",  cat = "profit", tier = 2, title = "名证加身", desc = "首次获颁国际产地大证",  metric = "originCerts",  target = 1,         unit = "flag" },

    -- 6. 名望财富（6 项）
    { id = "wealth_10w",   cat = "master", tier = 1, title = "初成小康", desc = "流动资金达到 10 万元",  metric = "money",       target = 100000,    unit = "money" },
    { id = "wealth_100w",  cat = "master", tier = 2, title = "百万宝阁", desc = "流动资金达到 100 万元", metric = "money",       target = 1000000,   unit = "money" },
    { id = "wealth_1000w", cat = "master", tier = 3, title = "千万巨贾", desc = "流动资金达 1000 万元",  metric = "money",       target = 10000000,  unit = "money" },
    { id = "wealth_1y",    cat = "master", tier = 4, title = "亿万宝主", desc = "流动资金突破 1 亿元",   metric = "money",       target = 100000000, unit = "money" },
    { id = "fakes_5",      cat = "master", tier = 2, title = "火眼金睛", desc = "累计识破处理假货 5 件", metric = "fakesCaught", target = 5,         unit = "count" },
    { id = "orders_25",    cat = "master", tier = 3, title = "名震宝界", desc = "累计成交精品 25 件",    metric = "sold",        target = 25,        unit = "count" },
}

local BY_ID = {}
local BY_CAT = {}
for _, c in ipairs(M.CATEGORIES) do
    BY_CAT[c.id] = {}
end
for idx, it in ipairs(M.ITEMS) do
    local cm = CAT_MAP[it.cat] or M.CATEGORIES[1]
    it.order = idx
    it.icon = it.icon or cm.icon
    it.rgb = it.rgb or cm.rgb
    BY_ID[it.id] = it
    if BY_CAT[it.cat] then
        BY_CAT[it.cat][#BY_CAT[it.cat] + 1] = it
    end
end

function M.Get(id)
    return BY_ID[id]
end

function M.ItemsForCategory(catId)
    return BY_CAT[catId] or {}
end

return M
