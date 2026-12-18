-- 宝石品种表（真实宝石学数据，色散做了"游戏化放大"以便手机屏上看得见火彩）
-- tint: 光走 1 个单位长度后的透射色（Beer–Lambert）；sat: 颜色浓度基准
-- density: g/cm³，用于克拉换算；hardness: 莫氏；tough: 韧性 0~1（开石易裂程度）

local M = {}

M.SPECIES = {
    amethyst = {
        name = "紫水晶", envI = 1.1, ior = 1.544, disp = 0.013,
        tint = { 0.62, 0.30, 0.78 }, density = 2.65, hardness = 7, tough = 0.6,
        habit = "quartz", price = 110, rarity = 1, matrix = "geode",
        note = "石英家族，颜色越浓越贵",
        rough = { 0.42, 0.30, 0.50 },
    },
    aquamarine = {
        name = "海蓝宝", envI = 1.0, ior = 1.577, disp = 0.014,
        tint = { 0.62, 0.84, 0.95 }, density = 2.72, hardness = 7.5, tough = 0.55,
        habit = "hexprism", price = 450, rarity = 1, matrix = "pegmatite",
        note = "海水般的蓝，干净通透",
        rough = { 0.55, 0.70, 0.74 },
    },
    emerald = {
        name = "祖母绿", envI = 1.15, ior = 1.577, disp = 0.014,
        tint = { 0.10, 0.62, 0.36 }, density = 2.72, hardness = 7.5, tough = 0.25,
        habit = "hexprism", price = 16000, rarity = 3, matrix = "schist",
        note = "包体是它的身份证，怕敲",
        rough = { 0.20, 0.45, 0.28 },
    },
    ruby = {
        name = "红宝石", envI = 1.1, ior = 1.770, disp = 0.018,
        tint = { 0.90, 0.06, 0.16 }, density = 4.0, hardness = 9, tough = 0.8,
        habit = "barrel", price = 19500, rarity = 3, matrix = "marble",
        note = "鸽血红者，价比钻石",
        rough = { 0.55, 0.16, 0.20 },
    },
    sapphire = {
        name = "蓝宝石", envI = 1.1, ior = 1.770, disp = 0.018,
        tint = { 0.16, 0.30, 0.92 }, density = 4.0, hardness = 9, tough = 0.8,
        habit = "barrel", price = 13500, rarity = 3, matrix = "marble",
        note = "矢车菊蓝是极品",
        rough = { 0.20, 0.26, 0.50 },
    },
    demantoid = {
        name = "翠榴石", envI = 1.0, ior = 1.888, disp = 0.057,
        tint = { 0.30, 0.72, 0.16 }, density = 3.84, hardness = 6.5, tough = 0.45,
        habit = "dodeca", price = 9200, rarity = 4, matrix = "serpentine",
        note = "火彩胜过钻石的绿宝石",
        rough = { 0.33, 0.48, 0.22 },
    },
    diamond = {
        name = "钻石", contrast = true, envI = 1.0, ior = 2.417, disp = 0.044,
        tint = { 0.985, 0.985, 0.975 }, density = 3.52, hardness = 10, tough = 0.7,
        habit = "octahedron", price = 46000, rarity = 4, matrix = "kimberlite",
        note = "光的囚笼：一进去就出不来",
        rough = { 0.62, 0.62, 0.58 },
    },
    garnet = {
        name = "石榴石", envI = 1.05, ior = 1.770, disp = 0.024,
        tint = { 0.74, 0.08, 0.14 }, density = 3.95, hardness = 7, tough = 0.65,
        habit = "dodeca", price = 70, rarity = 1, matrix = "schist",
        note = "酒红深邃，光泽温润",
        rough = { 0.44, 0.12, 0.16 },
    },
    topaz = {
        name = "帝王托帕", envI = 1.10, ior = 1.620, disp = 0.014,
        tint = { 0.96, 0.58, 0.10 }, density = 3.53, hardness = 8, tough = 0.35,
        habit = "hexprism", price = 1300, rarity = 2, matrix = "pegmatite",
        note = "金橘如蜜，脆忌重敲",
        rough = { 0.58, 0.38, 0.14 },
    },
    moonstone = {
        name = "月光石", envI = 1.05, ior = 1.520, disp = 0.012,
        tint = { 0.78, 0.88, 0.98 }, density = 2.57, hardness = 6, tough = 0.32,
        habit = "hexprism", price = 270, rarity = 2, matrix = "pegmatite",
        note = "冰透泛蓝晕，宜磨素面",
        rough = { 0.62, 0.68, 0.74 },
    },
    tourmaline = {
        name = "碧玺", envI = 1.12, ior = 1.630, disp = 0.017,
        tint = { 0.94, 0.22, 0.52 }, density = 3.06, hardness = 7.5, tough = 0.45,
        habit = "hexprism", price = 2800, rarity = 2, matrix = "pegmatite",
        note = "落入人间彩虹，色泽浓烈",
        rough = { 0.56, 0.22, 0.38 },
    },
    tanzanite = {
        name = "坦桑石", envI = 1.12, ior = 1.690, disp = 0.021,
        tint = { 0.28, 0.24, 0.92 }, density = 3.35, hardness = 6.5, tough = 0.30,
        habit = "hexprism", price = 2900, rarity = 3, matrix = "schist",
        note = "蓝紫双色交融，脆忌重锤",
        rough = { 0.26, 0.24, 0.56 },
    },
    spinel = {
        name = "绝地尖晶", envI = 1.15, ior = 1.718, disp = 0.020,
        tint = { 0.98, 0.16, 0.44 }, density = 3.60, hardness = 8, tough = 0.72,
        habit = "octahedron", price = 16000, rarity = 3, matrix = "marble",
        note = "霓虹红艳，火彩锐利",
        rough = { 0.58, 0.18, 0.32 },
    },
    opal = {
        name = "黑欧泊", envI = 1.15, ior = 1.450, disp = 0.068,
        tint = { 0.24, 0.82, 0.88 }, density = 2.10, hardness = 6, tough = 0.22,
        habit = "quartz", price = 12000, rarity = 4, matrix = "geode",
        note = "极脆变彩奇石，宜素面",
        rough = { 0.22, 0.44, 0.48 },
    },
    padparadscha = {
        name = "帕帕拉恰", envI = 1.12, ior = 1.770, disp = 0.018,
        tint = { 0.98, 0.46, 0.42 }, density = 4.00, hardness = 9, tough = 0.80,
        habit = "barrel", price = 26000, rarity = 4, matrix = "marble",
        note = "夕阳莲花色，刚玉稀珍",
        rough = { 0.62, 0.34, 0.30 },
    },
    -- 世界级稀有宝石（稀有度：帕伊石 > 塔菲石 > 格兰迪尔石 > 磷叶石）
    phosphophyllite = {
        name = "磷叶石", envI = 1.10, ior = 1.600, disp = 0.016,
        tint = { 0.62, 0.90, 0.84 }, density = 3.10, hardness = 3.5, tough = 0.12,
        habit = "hexprism", price = 12000, rarity = 4, matrix = "pegmatite",
        note = "嫩薄荷蓝绿，极软易碎，经不起重锤",
        rough = { 0.48, 0.62, 0.58 },
    },
    grandidierite = {
        name = "格兰迪尔石", envI = 1.12, ior = 1.600, disp = 0.017,
        tint = { 0.22, 0.68, 0.72 }, density = 2.98, hardness = 7.5, tough = 0.45,
        habit = "hexprism", price = 28000, rarity = 4, matrix = "pegmatite",
        note = "深郃蓝绿，宝石级晶体少之又少",
        rough = { 0.22, 0.44, 0.46 },
    },
    taaffeite = {
        name = "塔菲石", envI = 1.14, ior = 1.720, disp = 0.019,
        tint = { 0.80, 0.52, 0.84 }, density = 3.61, hardness = 8.5, tough = 0.72,
        habit = "barrel", price = 36000, rarity = 5, matrix = "marble",
        note = "淡紫粉彩，曾被误认作尖晶石",
        rough = { 0.52, 0.40, 0.54 },
    },
    painite = {
        name = "帕伊石", envI = 1.14, ior = 1.810, disp = 0.016,
        tint = { 0.86, 0.28, 0.18 }, density = 4.01, hardness = 8, tough = 0.70,
        habit = "hexprism", price = 52000, rarity = 5, matrix = "marble",
        note = "红硅硼铝钙石，红棕如炎，曾是世界最稀有的宝石",
        rough = { 0.50, 0.24, 0.18 },
    },
}

M.SPECIES_ORDER = {
    "garnet", "amethyst", "moonstone", "aquamarine", "topaz", "tourmaline",
    "tanzanite", "demantoid", "opal", "sapphire", "emerald", "spinel",
    "ruby", "padparadscha", "diamond",
    "phosphophyllite", "grandidierite", "taaffeite", "painite",
}

M.DISP_BOOST = 2.6
M.MM_PER_UNIT = 3.25

function M.CaratOf(volumeUnits, density)
    local mm3 = volumeUnits * (M.MM_PER_UNIT ^ 3)
    return mm3 * 1e-3 * density / 0.2
end

M.METALS = {
    silver = { name = "925 银", color = { 0.97, 0.96, 0.93 }, rough = 0.14, price = 120 },
    gold = { name = "18K 黄金", color = { 1.0, 0.77, 0.36 }, rough = 0.12, price = 2200 },
    rose = { name = "18K 玫瑰金", color = { 0.97, 0.66, 0.55 }, rough = 0.13, price = 2200 },
    platinum = { name = "铂金", color = { 0.86, 0.86, 0.85 }, rough = 0.10, price = 2500 },
}

return M
