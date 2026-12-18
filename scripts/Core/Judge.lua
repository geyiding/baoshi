-- 品质判定：颜色 / 净度 / 切工 / 抛光 -> 品级（宝石与翡翠共用）
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local JadeField = require("Core/JadeField")
local Cuts = require("Data/Cuts")
local Config = require("Config")

local M = {}

local floor, abs, max, min, exp, log = math.floor, math.abs, math.max, math.min, math.exp, math.log

local function round(x)
    return floor(x + 0.5)
end

M.Rng = JadeField.Rng

M.GRADES = {
    [0] = { id = 0, seal = "残", name = "残品", low = true },
    [1] = { id = 1, seal = "次", name = "次品", low = true },
    [2] = { id = 2, seal = "良", name = "良品" },
    [3] = { id = 3, seal = "珍", name = "珍品" },
    [4] = { id = 4, seal = "臻", name = "臻品" },
}

M.PHENOMENA = {
    -- 宝石天然异象
    galaxy       = { name = "星河", mult = 3.0, note = "体内金星流转，明灭如河" },
    pigeon_blood = { name = "鸽血红", mult = 3.4, tint = { 0.96, 0.03, 0.11 }, note = "赤血荧光炽烈，红宝极境" },
    cornflower   = { name = "矢车菊蓝", mult = 3.2, tint = { 0.14, 0.34, 0.98 }, note = "丝绒皇家蓝调，沉静高贵" },
    paraiba      = { name = "帕拉伊巴", mult = 12.0, tint = { 0.06, 0.88, 0.94 }, note = "霓虹电光蓝绿，稀世艳彩" },
    star         = { name = "六射星光", mult = 4.0, needCut = "cabochon", note = "高拱素面聚出六射星芒" },
    catseye      = { name = "灵动猫眼", mult = 3.8, needCut = "cabochon", note = "素面弧顶现灵动眼线" },
    trapiche     = { name = "达碧兹", mult = 3.8, note = "六辐天然星轮，世间奇观" },
    fancy_pink    = { name = "艳彩粉钻", mult = 4.6, tint = { 0.98, 0.42, 0.66 }, note = "岩筒奇珍粉钻，火彩如霞" },
    fancy_blue    = { name = "深海蓝钻", mult = 4.8, tint = { 0.28, 0.56, 0.98 }, note = "深渊蓝钻异象，孤品难求" },
    -- 彩钻：现实中是带颜色的钻石，稀有度 红 > 绿/蓝/粉 > 紫 > 橙 > 黄
    fancy_red     = { name = "血红彩钻", mult = 9.0, tint = { 0.92, 0.10, 0.16 }, note = "世间最稀的钻色，全球仅见数十颗" },
    fancy_green   = { name = "翡翠绿钻", mult = 5.4, tint = { 0.30, 0.86, 0.42 }, note = "天然辐照成色，绿钻可遇不可求" },
    fancy_purple  = { name = "兰紫彩钻", mult = 4.0, tint = { 0.66, 0.32, 0.92 }, note = "晶格变形生紫调，幽谧高贵" },
    fancy_orange  = { name = "烈焰橙钻", mult = 3.4, tint = { 0.98, 0.52, 0.14 }, note = "纯橙无棕调者极为难得" },
    fancy_yellow  = { name = "金丝雀黄钻", mult = 2.4, tint = { 0.98, 0.86, 0.22 }, note = "含氮成黄，浓艳者如阳光凝固" },
    -- 磷叶石高品：玻利维亚纯净蓝绿晶体
    bolivia_teal  = { name = "玻利维亚高品", mult = 2.2, tint = { 0.38, 0.88, 0.80 }, note = "净度高、蓝绿浓的玻利维亚磷叶石，藏家级" },
    play_of_color = { name = "七彩变彩", mult = 3.9, needCut = "cabochon", note = "虹彩流动如极光，欧泊极境" },
    adularescence = { name = "蓝月晕彩", mult = 3.2, needCut = "cabochon", note = "素面浮现幽蓝月晕" },
    watermelon    = { name = "西瓜双彩", mult = 3.4, tint = { 0.96, 0.28, 0.58 }, note = "红绿双色共生，碧玺名品" },
    jedi_neon     = { name = "绝地霓虹", mult = 3.6, tint = { 1.0, 0.14, 0.46 }, note = "暗光亦耀霓虹粉红" },
    -- 翡翠名石异象
    dragon_stone   = { name = "龙石种", mult = 3.4, note = "寒光起荧似龙鳞，无棉无裂" },
    imperial_green = { name = "帝王绿", mult = 2.6, note = "满色正阳浓绿，灯下起荧" },
    spring_color   = { name = "春带彩", mult = 2.6, note = "紫春翠彩双色共生" },
    tricolor       = { name = "福禄寿", mult = 3.4, note = "红绿紫三彩齐聚，万中无一" },
    snow_cotton    = { name = "木那雪花", mult = 2.5, note = "点点雪花绵浮，意境清绝" },
    sky_blue       = { name = "天空蓝", mult = 2.7, note = "冰晴蓝水通透，澄澈如空" },
    -- 地心太古神话异象（百米深井极境）
    cullinan_star      = { name = "库里南星辉", mult = 14.0, mythic = true, tint = { 0.96, 0.98, 1.0 }, note = "巨晶内部聚星如炬，可比库里南传世极品" },
    primordial_jade    = { name = "太古龙石种", mult = 10.0, mythic = true, note = "太古深脉凝成的帝王龙石，荧光如水柱冲宵" },
    imperial_tianhuang = { name = "帝王田黄冻", mult = 8.5, mythic = true, note = "地心凝脂黄金冻，萝卜丝纹宛若游龙" },
}

function M.PhenomInfo(key)
    if not key or key == "" then return nil end
    return M.PHENOMENA[key]
end

function M.EffectiveTint(species, phenom)
    local ph = phenom and M.PHENOMENA[phenom]
    if ph and ph.tint then return ph.tint end
    local sp = Species.SPECIES[species or "sapphire"]
    return (sp and sp.tint) or { 0.3, 0.5, 0.9 }
end

function M.ColorScore(species, sat)
    if species == "diamond" then
        return max(0.0, 1.0 - sat * 1.1)
    end
    return max(0.0, min(1.0, 1.0 - abs(sat - 1.05) * 1.5))
end

function M.ColorWord(species, sat)
    if species == "diamond" then
        local letters = { "D", "E", "F", "G", "H", "I", "J", "K", "L", "M" }
        local idx = min(9, floor(sat * 10)) + 1
        return letters[idx] .. " 色"
    end
    if sat < 0.55 then return "浅淡" end
    if sat < 0.8 then return "中等" end
    if sat < 0.95 then return "鲜明" end
    if sat < 1.2 then return "浓艳" end
    return "深沉"
end

function M.ClarityWord(c)
    if c < 0.04 then return "FL 无瑕" end
    if c < 0.15 then return "VVS 极微瑕" end
    if c < 0.32 then return "VS 微瑕" end
    if c < 0.55 then return "SI 小瑕" end
    return "I 重瑕"
end

function M.CutWord(s)
    if s >= 0.9 then return "极佳" end
    if s >= 0.75 then return "很好" end
    if s >= 0.55 then return "好" end
    if s >= 0.35 then return "一般" end
    return "差"
end

function M.PolishWord(s)
    if s >= 0.95 then return "极佳" end
    if s >= 0.82 then return "很好" end
    if s >= 0.6 then return "好" end
    return "差"
end

function M.TierScore(err)
    local e = err >= 0 and (err / 0.03) or (-err / 0.02)
    return math.exp(-e * e)
end

local function appraisalGem(rec, s)
    local sp = Species.SPECIES[rec.species]
    local ph = s.phenomInfo
    if s.phenomRuined and ph then
        return "刻面切碎丝绢，" .. ph.name .. "尽失"
    end
    if s.phenomActive and ph then
        return ph.note .. "，世间罕见"
    end
    if s.unique then
        return "色光极绝，这块" .. sp.name .. "难得一见。"
    end
    local lines = {}
    local dims = {
        { "cut", s.cut },
        { "clarity", s.clarity },
        { "color", s.color },
        { "polish", s.polish },
    }
    table.sort(dims, function(a, b) return a[2] < b[2] end)
    local weakest = dims[1]
    if s.g >= 4 then
        lines[#lines + 1] = rec.species == "diamond" and "光一进去就出不来，八心八箭，满面是火。" or "色正火足，每一面都在说话。"
    elseif s.g == 3 then
        lines[#lines + 1] = "刻面交得利落，转一下，光就跟着跑。"
    end
    local under, over = 0, 0
    if rec.tierErr then
        for _, e in pairs(rec.tierErr) do
            if e > 0.04 then under = under + 1 end
            if e < -0.03 then over = over + 1 end
        end
    end
    if rec.craftFlaw then
        lines[#lines + 1] = "熟练度未臻，交棱处带出些许细崩边。"
    elseif weakest[1] == "cut" and weakest[2] < 0.7 then
        if under >= over then
            lines[#lines + 1] = "刻面没交上点，光从底下漏走了，台面里一片暗窗。"
        else
            lines[#lines + 1] = "磨过了头，比例走了样，克拉也丢了。"
        end
    elseif weakest[1] == "clarity" and weakest[2] < 0.7 then
        if (rec.cut or "round") == "emerald" then
            lines[#lines + 1] = "祖母绿大台面如同开窗，腹中瑕翳一览无遗。"
        else
            lines[#lines + 1] = rec.crackInside and "开石时那一锤，在腹中留下了一道白絮。" or "腹中有包体，迎光可见。"
        end
    elseif weakest[1] == "color" and weakest[2] < 0.7 then
        if rec.species == "diamond" then
            lines[#lines + 1] = "带了些黄气，不够白。"
        elseif rec.sat < 1 then
            lines[#lines + 1] = "颜色偏淡，像是洗过一遍。"
        else
            lines[#lines + 1] = "色太浓，暗处发黑。"
        end
    elseif weakest[1] == "polish" and weakest[2] < 0.7 then
        lines[#lines + 1] = "面上还留着砂痕，光是糊的。"
    end
    if #lines == 0 then
        lines[#lines + 1] = "中规中矩，是一颗能卖的好石头。"
    end
    return table.concat(lines)
end

local MULT_LIST = { [0] = 0.06, [1] = 0.25, [2] = 0.55, [3] = 1.15, [4] = 2.30 }
local MOUNT_MUL = { ring = 1.0, pendant = 0.85, earrings = 1.15, brooch = 1.8 }

local TREAT_LABELS = {
    b_jade     = "酸洗充胶（B货）",
    lead_glass = "铅玻璃充填",
    oil        = "常规注油（优化）",
}

local function applyKnownTreat(rec, value, g, unique, phenomName, words, text)
    local tr = rec and rec.treat
    if type(tr) ~= "table" or not tr.known then
        return value, g, unique, phenomName, text
    end
    local mul = tonumber(tr.trueMul) or 0.1
    value = max(30, Config.RoundPrice((value or 100) * mul))
    local lbl = TREAT_LABELS[tr.kind] or "人工处理"
    if tr.level == "处理" then
        g = min(g, 1)
        unique = false
        phenomName = nil
        if words then words.work = "处理货" end
        text = string.format("【处理：%s】%s", lbl, text or "")
    else
        text = string.format("【优化：%s】%s", lbl, text or "")
    end
    return value, g, unique, phenomName, text
end

function M.JudgeGem(rec)
    local sp = Species.SPECIES[rec.species]
    local cutId = rec.cut or "round"
    local spec = Cuts.CUT_SPECS[cutId] or Cuts.CUT_SPECS.round
    local color = M.ColorScore(rec.species, rec.sat)
    local rawClarity = (rec.clarity or 0) + (rec.crackInside and 0.38 or 0.0) + (rec.craftFlaw and 0.22 or 0.0)
    local clarityEff = min(1.0, rawClarity * (spec.clarityWeight or 1.0))
    local clarity = 1.0 - clarityEff

    local cutSum, cutCnt = 0.0, 0
    if rec.tierErr then
        for _, e in pairs(rec.tierErr) do
            cutSum = cutSum + M.TierScore(e)
            cutCnt = cutCnt + 1
        end
    end
    local cut = cutCnt > 0 and (cutSum / cutCnt) or 0.3
    if rec.craftFlaw then
        cut = cut * 0.78
    end
    local polVal = max(0.0, min(1.0, rec.polish or 0.0))
    local polish = polVal ^ 1.6

    local r = M.Rng(((rec.seed or 1) * 31 + 7) & 0xFFFFFFFF)
    local q = 0.24 * color + 0.24 * clarity + 0.36 * cut + 0.16 * polish + (r() - 0.35) * 0.05
    if rec.crackInside and rec.crackSevere then
        q = min(q, 0.3)
    end
    local g
    if q >= 0.86 then g = 4
    elseif q >= 0.72 then g = 3
    elseif q >= 0.55 then g = 2
    elseif q >= 0.38 then g = 1
    else g = 0 end

    local phenomKey = rec.phenom or rec.rare
    local ph = phenomKey and M.PHENOMENA[phenomKey] or nil
    local phenomActive, phenomRuined, phenomMul = false, false, 1.0
    local unique = false
    if ph then
        if ph.mythic then
            g = max(g, 4)
            phenomActive = true
            phenomMul = ph.mult or 8.0
            unique = true
        elseif ph.needCut == "cabochon" then
            if cutId == "cabochon" then
                phenomActive = true
                phenomMul = ph.mult or 3.6
                unique = (g >= 2)
            else
                phenomRuined = true
                phenomMul = 0.62
                unique = false
            end
        else
            phenomActive = (g >= 3)
            phenomMul = phenomActive and (ph.mult or 3.0) or 1.25
            unique = phenomActive
        end
    end

    local carat = rec.carat or 0.0
    local mKey = rec.kind or rec.mount or "ring"
    local metal = (rec.metal and Species.METALS[rec.metal]) and (Species.METALS[rec.metal].price * (MOUNT_MUL[mKey] or 1.0)) or 0
    local mult = MULT_LIST[g]
    local dispExtra = (sp.disp >= 0.04) and (spec.dispBonus or 0) or 0
    local colorExtra = (rec.species ~= "diamond" and (rec.sat or 1.0) >= 0.85) and (spec.colorBonus or 0) or 0
    local cutMul = (spec.priceMul or 1.0) + dispExtra + colorExtra
    local settingFee = (rec.kind and rec.kind ~= "loose") and 350 or 0
    local value = max(20, Config.RoundPrice(sp.price * (max(0.05, carat) ^ 1.5) * mult * cutMul * phenomMul + metal + settingFee))
    local caratStr = (carat >= 20) and string.format("%.1f ct", carat) or string.format("%.2f ct", carat)
    local words = {
        color = M.ColorWord(rec.species, rec.sat),
        clarity = M.ClarityWord(clarityEff),
        cut = M.CutWord(cut),
        polish = M.PolishWord(rec.polish or 0.0),
        carat = caratStr,
    }
    local text = appraisalGem(rec, {
        color = color, clarity = clarity, cut = cut, polish = polish, g = g,
        unique = unique, clarityEff = clarityEff,
        phenomInfo = ph, phenomActive = phenomActive, phenomRuined = phenomRuined,
    })
    local phenomName = phenomActive and ph and ph.name or nil
    value, g, unique, phenomName, text = applyKnownTreat(rec, value, g, unique, phenomName, words, text)

    return {
        q = q,
        grade = g,
        gradeInfo = M.GRADES[g],
        unique = unique,
        phenom = phenomKey,
        phenomActive = phenomActive,
        phenomRuined = phenomRuined,
        phenomName = phenomName,
        value = value,
        scores = { color = color, clarity = clarity, cut = cut, polish = polish },
        words = words,
        text = text,
    }
end

-- 设计切工页用于估算每种切工预期裸石身价（按良好手工交棱基准）
function M.EstimatePlanValue(rough, cutId, carat, crackInside)
    if not rough then return 0 end
    local res = M.JudgeGem({
        species = rough.species,
        sat = rough.sat,
        clarity = rough.clarity,
        rare = rough.rare,
        phenom = rough.phenom or rough.rare,
        crackInside = crackInside,
        cut = cutId,
        carat = carat,
        polish = 0.94,
        tierErr = { t = 0.008 },
        seed = rough.seed or 1,
        kind = "loose",
    })
    return res and res.value or 0
end

function M.CaratOfGem(volUnits, scale, species)
    return Species.CaratOf(volUnits * scale * scale * scale, Species.SPECIES[species].density)
end

local METAL_CHAR = { silver = "银", gold = "金", rose = "玫瑰金", platinum = "铂" }
local MOUNT_WORDS = { ring = "戒", pendant = "坠", earrings = "耳饰", brooch = "胸针" }

function M.PieceName(rec)
    local sp = Species.SPECIES[rec.species]
    local kind = MOUNT_WORDS[rec.kind] or "裸石"
    local metal = rec.metal and (METAL_CHAR[rec.metal] or "") or ""
    if rec.kind == "loose" or not rec.kind then
        return sp.name .. "裸石"
    end
    return sp.name .. metal .. kind
end

local HUE_MUL = {
    green = 1.0, lavender = 0.65, yellow = 0.45, black = 0.40, none = 0.0,
    juhuang = 1.0, jinyou = 0.92, guihua = 0.72,
    dahong = 1.0, xianxue = 0.82, niuxue = 0.55,
    yangzhi = 1.0, biyu = 0.75, tangyu = 0.55, qingbai = 0.45,
    shizihong = 1.0, jinhong = 0.96, meiguihong = 0.78,
    diwanglan = 1.0, sajinlan = 0.80,
}

local function logInterpCurve(knots, z)
    if not knots or #knots == 0 then return 1000 end
    if z <= knots[1][1] then return knots[1][2] end
    for i = 1, #knots - 1 do
        local k0, k1 = knots[i], knots[i + 1]
        if z <= k1[1] then
            local t = (z - k0[1]) / max(1e-6, k1[1] - k0[1])
            return exp(log(k0[2]) * (1 - t) + log(k1[2]) * t)
        end
    end
    return knots[#knots][2]
end

local function jadeText(rec, w, unique, g, ph)
    local stone = rec.stone or "jade"
    if unique and ph then
        return ph.note
    end
    if unique then
        if stone == "tianhuang" then return "橘皮黄冻凝脂，萝卜丝纹毕现。仅此一方。"
        elseif stone == "jixue" then return "羊脂冻地大红袍，鲜活欲滴。难求一见。"
        elseif stone == "hetian" then return "羊脂籽料如凝膏，浑然无瑕。稀世之宝。"
        elseif stone == "nanhong" then return "满肉柿子红冰润若脂，绝品南红。"
        elseif stone == "lapis" then return "无白帝王蓝星点流金，古域罕见。"
        end
        return "玻璃地一汪帝王绿，灯下起荧。仅此一件。"
    end
    local L = {}
    if rec.zhong > 0.62 then
        L[#L + 1] = w.zhong .. "，温润通透，宝光内敛。"
    elseif rec.zhong > 0.3 then
        L[#L + 1] = w.zhong .. "，细糯温润。"
    else
        L[#L + 1] = w.zhong .. "，质地略粗，水头偏短。"
    end
    if stone == "jade" then
        if w.color == "帝王绿" or w.color == "阳绿" then
            L[#L + 1] = w.color .. "正而匀。"
        elseif w.color:find("飘", 1, true) then
            L[#L + 1] = "色飘在底子上，取料讨巧。"
        elseif w.color == "白底" then
            L[#L + 1] = "无色，靠种取胜。"
        else
            L[#L + 1] = w.color .. "，少见色相。"
        end
    else
        L[#L + 1] = w.color .. "。"
    end
    local cCnt = rec.crackCount or (rec.cracked and 1 or 0)
    local majorC = rec.majorCracks or ((rec.minorCracks == nil and cCnt > 0 and not ((rec.product == "carving" or rec.product == "seal") and cCnt == 1)) and cCnt or 0)
    local isCracked = (rec.cracked == true) or (cCnt > 0)
    local dirt = rec.dirt or 0
    local moss = rec.moss or 0
    if majorC >= 2 then
        L[#L + 1] = "惜有多道暗裂穿心，折价颇重。"
    elseif majorC >= 1 then
        L[#L + 1] = "惜有大裂穿心，折价颇重。"
    elseif isCracked then
        if rec.product == "carving" then
            L[#L + 1] = "顺细裂巧雕掩瑕，仍略损价值。"
        else
            L[#L + 1] = "略带细裂，价值有所折损。"
        end
    elseif dirt >= 0.16 or moss >= 0.24 then
        L[#L + 1] = "略见脏杂斑点。"
    elseif rec.cotton >= 0.26 then
        L[#L + 1] = "棉翳偏多，底子略糊。"
    elseif rec.cotton > 0.18 then
        L[#L + 1] = "棉翳略多，底子偏糊。"
    end
    if g >= 3 and not isCracked and dirt < 0.16 then
        L[#L + 1] = "值得珍藏。"
    end
    return table.concat(L)
end

function M.JudgeJade(rec)
    local stone = rec.stone or "jade"
    local z = rec.zhong
    local hueMul = HUE_MUL[rec.hue] or 0.75
    local colorS
    if rec.hue == "none" then
        colorS = 0.3 + 0.1 * z
    else
        colorS = min(1.0, rec.green * 1.25) * hueMul + 0.25 * (1.0 - hueMul) * rec.green
    end
    local ph = rec.phenom and M.PHENOMENA[rec.phenom] or nil
    local cCnt = rec.crackCount or (rec.cracked and 1 or 0)
    local majorC = rec.majorCracks
    local minorC = rec.minorCracks
    if majorC == nil and minorC == nil then
        if cCnt > 0 then
            if (rec.product == "carving" or rec.product == "seal") and cCnt == 1 then
                majorC, minorC = 0, 1
            else
                majorC, minorC = cCnt, 0
            end
        else
            majorC, minorC = 0, 0
        end
    else
        majorC = majorC or 0
        minorC = minorC or 0
        cCnt = max(cCnt, majorC + minorC)
    end
    local isCracked = (rec.cracked == true) or (cCnt > 0)
    local dirt = rec.dirt or 0
    local moss = rec.moss or 0
    local cot = rec.cotton or 0
    local isSnow = (rec.phenom == "snow_cotton" and not isCracked)
    local crackPen = majorC >= 2 and 0.85 or (majorC == 1 and 0.72 or (minorC >= 2 and 0.50 or (minorC == 1 and 0.34 or 0.0)))
    local clean = max(0.0, 1.0 - cot * 1.4 - dirt * 0.95 - moss * 0.70 - crackPen)
    if isSnow then
        clean = max(0.72, 1.0 - dirt * 0.95 - moss * 0.70)
    end
    local shape = rec.shape ~= nil and rec.shape or 1.0
    local work = (max(0.0, min(1.0, rec.polish)) ^ 1.4) * shape
    local q = 0.36 * z + 0.32 * colorS + 0.18 * clean + 0.14 * work
    if majorC >= 1 then
        q = min(q, 0.34)
    elseif minorC >= 2 then
        q = min(q, 0.44)
    elseif minorC == 1 then
        q = min(q, 0.56)
    end
    local g
    if q >= 0.8 then g = 4
    elseif q >= 0.64 then g = 3
    elseif q >= 0.48 then g = 2
    elseif q >= 0.32 then g = 1
    else g = 0 end

    local unique = false
    if not isCracked and dirt < 0.16 and moss < 0.24 then
        if stone == "jade" and rec.hue == "green" and z > 0.82 and rec.green > 0.62 then unique = true
        elseif stone == "tianhuang" and rec.hue == "juhuang" and z > 0.78 and rec.green > 0.52 then unique = true
        elseif stone == "jixue" and rec.hue == "dahong" and z > 0.76 and rec.green > 0.56 then unique = true
        elseif stone == "hetian" and rec.hue == "yangzhi" and z > 0.84 and cot < 0.06 then unique = true
        elseif stone == "nanhong" and rec.hue == "shizihong" and z > 0.78 and rec.green > 0.54 then unique = true
        elseif stone == "lapis" and rec.hue == "diwanglan" and z > 0.78 and cot < 0.08 then unique = true
        end
        if ph and (z >= 0.62 or ph.mythic or (rec.phenom == "snow_cotton" and z >= 0.55)) then
            unique = true
        end
    end
    if ph and ph.mythic and g >= 2 then
        g = 4
        unique = true
    end
    local uniqBase = (JadeData.UNIQ_MUL and JadeData.UNIQ_MUL[stone]) or 1.8
    local phMul = (unique and ph and ph.mult) or (unique and uniqBase or 1.0)
    local curves = JadeData.PRICE_CURVES or {}
    local zBase = logInterpCurve(curves[stone] or curves.jade, z)
    local cMul = 1.0
    if rec.hue ~= "none" and hueMul > 0 then
        local cs = min(1.0, (rec.green or 0) * 1.25) * hueMul
        local cGain = (JadeData.COLOR_GAIN and JadeData.COLOR_GAIN[stone]) or 1.0
        cMul = 1.0 + (cs ^ 1.35) * cGain
    end
    local prodKey = rec.product or "buckle"
    local prod = JadeData.PRODUCTS[prodKey] or JadeData.PRODUCTS.buckle
    local prodMult = prod.mult
    if prodKey == "cabochon" and not isCracked and z >= 0.62 and cot < 0.16 and dirt < 0.14 then
        local hiT = min(1.0, (z - 0.62) / 0.30)
        prodMult = prodMult * (1.0 + hiT * 0.85)
    end
    local cleanPriceBase = isSnow and 1.0 or (1.0 - min(0.10, cot) * 1.4)
    local qualMul = (0.35 + cleanPriceBase * 0.65) * (0.6 + work * 0.4) / 0.885

    local isCarve = (prodKey == "carving")
    local isSeal = (prodKey == "seal")
    local sens = (prodKey == "cabochon" or prodKey == "plaque") and 1.25
        or ((prodKey == "bangle" or prodKey == "buckle") and 1.05
        or (isSeal and 0.85 or 0.72))
    local cottonMul = 1.0
    if not isSnow and cot > 0.10 then
        local cotRate = (stone == "hetian") and 0.65 or 1.05
        cottonMul = max(0.40, 1.0 - (cot - 0.10) * cotRate * sens)
    end
    local dirtMul = (dirt > 0) and max(0.35, 1.0 - dirt * 0.95 * sens) or 1.0
    local mossMul = 1.0
    if moss > 0 then
        local mossRate = (stone == "lapis") and 1.25 or ((stone == "hetian") and 1.10 or 0.95)
        local mossFloor = (stone == "lapis") and 0.18 or ((stone == "hetian") and 0.35 or 0.38)
        mossMul = max(mossFloor, 1.0 - moss * mossRate * sens)
    end
    local crackMul = 1.0
    if majorC >= 2 then
        crackMul = 0.12
    elseif majorC == 1 then
        crackMul = 0.20
    elseif minorC >= 1 then
        if isCarve then
            crackMul = (minorC >= 2) and 0.48 or ((shape >= 0.85) and 0.80 or 0.68)
        elseif isSeal then
            crackMul = (minorC >= 2) and 0.45 or ((stone == "tianhuang") and 0.72 or 0.65)
        else
            crackMul = (minorC >= 2) and 0.42 or 0.55
        end
    end
    local flawMul = max(0.10, cottonMul * dirtMul * mossMul * crackMul)

    local metalAdd = rec.metal and ((Species.METALS[rec.metal] and Species.METALS[rec.metal].price or 2200) + 350) or 0
    local relicMul = max(1.0, tonumber(rec.relicMul) or 1.0)
    local value = max(80, Config.RoundPrice(zBase * cMul * prodMult * qualMul * flawMul * phMul * relicMul + metalAdd))
    local cleanW
    if majorC >= 1 and cCnt >= 2 then
        cleanW = "多裂穿心"
    elseif majorC >= 1 then
        cleanW = "大裂穿心"
    elseif minorC >= 2 then
        cleanW = isCarve and "多绺巧雕" or "多道细裂"
    elseif minorC == 1 then
        cleanW = isCarve and "避裂巧雕" or (isSeal and (stone == "tianhuang" and "带浅格" or "带细裂") or "带细裂")
    elseif dirt >= 0.16 or moss >= 0.24 then
        if stone == "lapis" and moss >= dirt then
            cleanW = moss >= 0.42 and "白斑重" or "带白斑"
        elseif stone == "hetian" and moss >= dirt then
            cleanW = moss >= 0.40 and "僵性重" or "带僵斑"
        elseif dirt >= 0.30 or moss >= 0.42 then
            cleanW = "脏杂重"
        else
            cleanW = "带脏点"
        end
    elseif rec.phenom == "snow_cotton" then
        cleanW = "雪花意境"
    elseif cot < 0.06 then
        cleanW = "无棉"
    elseif cot < 0.15 then
        cleanW = "少棉"
    elseif cot < 0.26 then
        cleanW = "略带棉"
    elseif cot < 0.40 then
        cleanW = "多棉"
    else
        cleanW = "死棉重"
    end
    local words = {
        zhong = (ph and rec.phenom == "dragon_stone") and "龙石种" or JadeData.ZhongWord(z, stone),
        color = (ph and unique) and ph.name or JadeData.ColorWord(rec.hue, rec.green, stone),
        clean = cleanW,
        work = work > 0.9 and "极佳" or (work > 0.75 and "很好" or (work > 0.55 and "好" or "一般")),
    }
    local text = jadeText(rec, words, unique, g, ph)
    local phenomName = (unique and ph) and ph.name or nil
    value, g, unique, phenomName, text = applyKnownTreat(rec, value, g, unique, phenomName, words, text)
    return {
        q = q,
        grade = g,
        gradeInfo = M.GRADES[g],
        unique = unique,
        phenom = rec.phenom,
        phenomName = phenomName,
        value = value,
        words = words,
        text = text,
    }
end

M.JadeName = JadeData.JadeName

return M
