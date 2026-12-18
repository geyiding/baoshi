-- 多石作品：配石（小钻 / 小彩宝）库存、光环与网球手链的排布规格、配色评分、镶工与估价
-- 配石来源：① 微镶台 / 光环镶时「补一包」现买；② 每切成一颗主石，边角料磨出几颗同种配石
local Species = require("Data/Species")
local MetalData = require("Data/MetalData")
local Config = require("Config")

local M = {}

local floor, max, min, abs, PI = math.floor, math.max, math.min, math.abs, math.pi

M.ORDER = Species.SPECIES_ORDER
M.PACK = 12                 -- 一包配石颗数

M.SHORT = {
    amethyst = "紫晶", aquamarine = "海蓝", garnet = "石榴", topaz = "托帕",
    moonstone = "月光", tourmaline = "碧玺", emerald = "祖母绿", ruby = "红宝",
    sapphire = "蓝宝", tanzanite = "坦桑", spinel = "尖晶", demantoid = "翠榴",
    opal = "欧泊", padparadscha = "帕帕", diamond = "钻石",
    phosphophyllite = "磷叶", grandidierite = "格兰", taaffeite = "塔菲", painite = "帕伊",
}

-- 网球手链规格：一圈 36 个方形链节，每节一颗 2.4 mm 配石（毫米）
M.TENNIS = { n = 36, stoneMM = 2.4, pitchMM = 3.0 }
M.TENNIS.radiusMM = M.TENNIS.n * M.TENNIS.pitchMM / (2 * PI)

-- 多石高定款型规格（网球手链 / 古法手串 / 星轨颈链）
M.STYLE_ORDER = { "tennis", "beads", "choker" }
M.STYLES = {
    tennis = { key = "tennis", name = "网球手链", short = "手链", n = 36, stoneMM = 2.4, pitchMM = 3.0, metalMul = 2.0, ingots = 1, grams = 10, setFee = 1800, ovalZ = 1.0, craftBonus = 1.00 },
    beads  = { key = "beads",  name = "古法手串", short = "手串", n = 16, stoneMM = 4.2, pitchMM = 5.8, metalMul = 1.5, ingots = 1, grams = 10, setFee = 800,  ovalZ = 1.0, craftBonus = 1.12 },
    choker = { key = "choker", name = "星轨颈链", short = "颈链", n = 24, stoneMM = 2.7, pitchMM = 3.8, metalMul = 2.4, ingots = 2, grams = 20, setFee = 2600, ovalZ = 1.18, craftBonus = 1.18 },
}

-- 坊市高定辅料增益、定价与适配款式
M.ACCESSORY_ORDER = { "gold_spacer", "baroque_pearl", "meteor_clasp", "filigree_crown" }
M.ACCESSORY_BONUS = {
    gold_spacer    = { id = "gold_spacer",    name = "鎏金隔珠",   short = "鎏金珠", prefix = "鎏金",   mul = 1.15, price = 3200, note = "手串/手链售价+15%",   icon = "Textures/Metal/acc_gold_spacer.png",    styles = { beads = true, tennis = true } },
    baroque_pearl  = { id = "baroque_pearl",  name = "南洋异形珠", short = "南洋珠", prefix = "南洋珠", mul = 1.22, price = 4800, note = "手串/颈链售价+22%",   icon = "Textures/Metal/acc_baroque_pearl.png",  styles = { beads = true, choker = true } },
    meteor_clasp   = { id = "meteor_clasp",   name = "天铁星纹扣", short = "星纹扣", prefix = "星纹",   mul = 1.20, price = 4500, note = "手链/颈链售价+20%",   icon = "Textures/Cabinet/gem_brooch.png",       styles = { tennis = true, choker = true } },
    filigree_crown = { id = "filigree_crown", name = "掐丝金花托", short = "金花托", prefix = "掐丝",   mul = 1.18, price = 3800, note = "单石光环售价+18%",   icon = "Textures/Cabinet/pendant_frame.png",    styles = { ring = true, pendant = true, earrings = true, brooch = true } },
}

function M.StyleDef(styleKey)
    return M.STYLES[styleKey or "tennis"] or M.STYLES.tennis
end

function M.AccessoryDef(accId)
    return accId and M.ACCESSORY_BONUS[accId] or nil
end

-- ---------------------------------------------------------------------------
-- 价格
-- ---------------------------------------------------------------------------
-- 买入单价（金/颗，0.05ct 厘石配石）
function M.UnitCost(sp)
    local def = Species.SPECIES[sp] or Species.SPECIES.amethyst
    return max(5, floor(def.price * 0.0065 / 5 + 0.5) * 5)
end

function M.PackCost(sp)
    return M.UnitCost(sp) * M.PACK
end

-- 镶成后的单颗估值（含微镶工费）
function M.UnitValue(sp)
    local def = Species.SPECIES[sp] or Species.SPECIES.amethyst
    return max(12, floor(def.price * 0.009 + 25 + 0.5))
end

function M.MetalValue(metal, styleKey)
    local stDef = M.StyleDef(styleKey)
    local mIng = MetalData.IngotDef(metal or "gold")
    local perG = (metal == "gold") and 900 or (mIng.retailPerGram or 800)
    return floor((stDef.grams or 10) * perG + 0.5)
end

-- 切一颗主石，边角料磨出的配石颗数
function M.Byproduct(carat)
    return max(2, min(10, floor(2 + (carat or 1.0) * 3)))
end

-- ---------------------------------------------------------------------------
-- 库存（Store.state.melee = { [species] = 颗数 }）
-- ---------------------------------------------------------------------------
function M.Normalize(raw)
    local out = {}
    if type(raw) == "table" then
        for _, sp in ipairs(M.ORDER) do
            local n = floor(tonumber(raw[sp]) or 0)
            if n > 0 then out[sp] = n end
        end
    end
    return out
end

function M.Inv(st)
    st.melee = st.melee or {}
    return st.melee
end

function M.Count(st, sp)
    return (st.melee and st.melee[sp]) or 0
end

function M.Total(st)
    local n = 0
    for _, v in pairs(st.melee or {}) do n = n + v end
    return n
end

function M.Add(st, sp, n)
    local inv = M.Inv(st)
    inv[sp] = max(0, (inv[sp] or 0) + n)
    if inv[sp] == 0 then inv[sp] = nil end
end

-- counts = { [species] = 颗数 }；不够则不扣并返回 false
function M.Take(st, counts)
    for sp, n in pairs(counts) do
        if M.Count(st, sp) < n then return false end
    end
    for sp, n in pairs(counts) do M.Add(st, sp, -n) end
    return true
end

function M.CountsOf(seats, n)
    local c = {}
    for i = 1, n do
        local sp = seats[i]
        if sp then c[sp] = (c[sp] or 0) + 1 end
    end
    return c
end

-- ---------------------------------------------------------------------------
-- 排布评分（seats[i] = 种类或 nil，环形排布）
-- ---------------------------------------------------------------------------
local function periodicScore(seats, n, p)
    local ok = 0
    for i = 1, n do
        if seats[i] == seats[((i - 1 + p) % n) + 1] then ok = ok + 1 end
    end
    return ok / n
end

-- 镜像对称：对每根过座位 / 过座缝的轴取最好的一根
local function mirrorScore(seats, n)
    local best = 0
    for axis = 0, n - 1 do
        local ok = 0
        for i = 0, n - 1 do
            local j = (axis - i) % n
            if seats[i + 1] == seats[j + 1] then ok = ok + 1 end
        end
        best = max(best, ok / n)
    end
    return best
end

-- 主石与配石的搭配：经典「彩宝围钻」最受欢迎
local function pairBonus(center, dom)
    if not center or not dom then return 1.0, nil end
    if dom == "diamond" and center ~= "diamond" then return 1.10, "彩宝围钻" end
    if dom == center then return 1.05, "同色晕染" end
    return 1.0, nil
end

-- 返回 { filled, n, counts, dom, nSpecies, harmony(0~1), word, mul, pairWord }
function M.Evaluate(seats, n, center)
    local counts = M.CountsOf(seats, n)
    local filled, dom, domN, nSp = 0, nil, 0, 0
    for _, sp in ipairs(M.ORDER) do
        local c = counts[sp]
        if c then
            filled = filled + c
            nSp = nSp + 1
            if c > domN or (c == domN and sp == "diamond") then dom, domN = sp, c end
        end
    end
    local r = { filled = filled, n = n, counts = counts, dom = dom, nSpecies = nSp }
    if filled < n then
        r.harmony = filled / max(1, n) * 0.5
        r.word, r.mul = "未镶满", 0.5
    elseif nSp <= 1 then
        r.harmony, r.word, r.mul = 1.0, "一色满镶", 1.0
    else
        local per = 0
        for p = 2, 4 do
            if n % p == 0 then per = max(per, periodicScore(seats, n, p)) end
        end
        local mir = mirrorScore(seats, n)
        if per >= 0.999 then
            r.harmony, r.word, r.mul = 1.0, "间色成章", 1.15
        elseif mir >= 0.999 then
            r.harmony, r.word, r.mul = 0.92, "左右对称", 1.05
        else
            local hm = max(per, mir) * 0.8
            r.harmony = hm
            r.word = hm >= 0.6 and "配色略乱" or "杂色无章"
            r.mul = 0.6 + 0.35 * hm
        end
    end
    local pb, pw = pairBonus(center, dom)
    if filled >= n and nSp == 1 then
        r.mul = r.mul * pb
        r.pairWord = pw
    end
    return r
end

-- 镶工：每座压珠进度 prog[i]（1 = 恰好压牢，> 1.45 压过头）
function M.Craft(prog, n)
    local sum, over = 0, 0
    for i = 1, n do
        local p = prog[i] or 0
        sum = sum + min(1.0, p)
        if p > 1.45 then over = over + 1 end
    end
    local c = (sum / max(1, n)) * (1.0 - 0.6 * over / max(1, n))
    return max(0, min(1, c))
end

function M.CraftWord(c)
    if c >= 0.92 then return "精镶" end
    if c >= 0.8 then return "细镶" end
    if c >= 0.6 then return "中镶" end
    return "粗镶"
end

-- 配石总估值
function M.MeleeValue(ev, craft)
    local v = 0
    for sp, c in pairs(ev.counts) do v = v + M.UnitValue(sp) * c end
    return v * ev.mul * (0.55 + 0.45 * craft)
end

-- 多石高定定级（无主石：配色 + 镶工 + 石种 + 款式/辅料加成）
function M.JudgeTennis(ev, craft, metal, styleKey, accId)
    local rare = 0
    for sp, c in pairs(ev.counts) do
        rare = rare + ((Species.SPECIES[sp] or {}).rarity or 1) * c
    end
    rare = rare / max(1, ev.filled) / 4
    local q = 0.42 * ev.harmony + 0.43 * craft + 0.15 * rare
    local g
    if q >= 0.86 then g = 4
    elseif q >= 0.72 then g = 3
    elseif q >= 0.55 then g = 2
    elseif q >= 0.38 then g = 1
    else g = 0 end
    local stDef = M.StyleDef(styleKey)
    local acc = M.AccessoryDef(accId)
    local accMul = (acc and acc.styles and acc.styles[stDef.key]) and acc.mul or 1.0
    local feeScale = (metal == "silver") and 0.45 or 1.0
    local setFee = floor((stDef.setFee or 1200) * feeScale)
    local value = (M.MeleeValue(ev, craft) * (stDef.craftBonus or 1.0) + M.MetalValue(metal, styleKey) + setFee) * accMul
    value = max(200, Config.RoundPrice(value))
    return { q = q, grade = g, value = value }
end

-- 名称前缀：钻围 / 红宝围 / 彩围（钻石主石配钻石光环叫「光环」）
function M.HaloPrefix(ev, center)
    if ev.nSpecies > 1 then return "彩围" end
    if ev.dom == "diamond" and center == "diamond" then return "光环" end
    if ev.dom == "diamond" then return "钻围" end
    return (M.SHORT[ev.dom] or "") .. "围"
end

function M.TennisName(ev, metal, styleKey, accId)
    local mw = metal == "platinum" and "铂金" or (metal == "silver" and "银" or (metal == "rose" and "玫瑰金" or "金"))
    local stDef = M.StyleDef(styleKey)
    local acc = M.AccessoryDef(accId)
    local accPre = (acc and acc.styles and acc.styles[stDef.key]) and acc.prefix or ""
    if ev.nSpecies > 1 then return accPre .. "间色" .. mw .. stDef.name end
    local lead = (ev.dom == "diamond") and (stDef.key == "tennis" and "满钻" or "璀璨") or ((M.SHORT[ev.dom] or "") .. (stDef.key == "beads" and "珠" or "排"))
    return accPre .. lead .. mw .. stDef.name
end

-- 座位序列 <-> 紧凑字符串（存档用：每座一个字母，"." 为空）
local CODE = {
    amethyst = "a", aquamarine = "q", emerald = "e", ruby = "r", sapphire = "s", demantoid = "d", diamond = "D",
    garnet = "g", topaz = "t", moonstone = "m", tourmaline = "w", tanzanite = "z", spinel = "p", opal = "o", padparadscha = "l",
    phosphophyllite = "h", grandidierite = "G", taaffeite = "f", painite = "I",
}
local DECODE = {}
for k, v in pairs(CODE) do DECODE[v] = k end

function M.EncodeSeats(seats, n)
    local buf = {}
    for i = 1, n do buf[i] = CODE[seats[i]] or "." end
    return table.concat(buf)
end

function M.DecodeSeats(s)
    local out = {}
    if type(s) ~= "string" then return out, 0 end
    for i = 1, #s do
        out[i] = DECODE[s:sub(i, i)]
    end
    return out, #s
end

-- 存档座位数与显示时的座位数不同（主石托量不同）：按比例映射
function M.RemapSeats(seats, nRec, n)
    local out = {}
    if nRec <= 0 then return out end
    for i = 1, n do
        out[i] = seats[floor((i - 1) * nRec / n) + 1]
    end
    return out
end

function M.UniformSeats(sp, n)
    return string.rep(CODE[sp] or "D", n)
end

return M
