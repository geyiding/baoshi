-- 珠宝权威鉴定证书配置：常规鉴证 / 名矿产地大证 / 宝石学参数与结论档案
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local MetalData = require("Data/MetalData")
local MultiData = require("Data/MultiData")
local Judge = require("Core/Judge")

local M = {}

local floor, max, min = math.floor, math.max, math.min

M.TIERS = {
    std = {
        id = "std",
        name = "常规鉴证",
        title = "权威鉴定证书",
        agency = "宝匠玉石检测中心",
        minFee = 200,
        maxFee = 500,
        rate = 0.015,
        bg = "Textures/UI/cert_bg_std.png",
        valMul = 1.10,
        buyerInitBonus = 0.03,
        buyerMaxBonus = 0.0,
        fameBonus = 2,
        pitchBonus = 0.08,
        pitchLabel = "权威证书",
        vipBonus = 0.02,
        aucMul = 1.0,
        orderBonus = 0.0,
    },
    origin = {
        id = "origin",
        name = "产地大证",
        title = "名矿产地证书",
        agency = "宝匠名矿鉴证院",
        minFee = 600,
        maxFee = 1400,
        rate = 0.03,
        bg = "Textures/UI/cert_bg_origin.png",
        valMul = 1.18,
        buyerInitBonus = 0.05,
        buyerMaxBonus = 0.0,
        fameBonus = 4,
        pitchBonus = 0.12,
        pitchLabel = "产地大证",
        vipBonus = 0.04,
        aucMul = 1.0,
        orderBonus = 0.0,
    },
}

local GEM_RI = {
    diamond = "2.417",
    ruby = "1.762-1.770",
    sapphire = "1.762-1.770",
    padparadscha = "1.762-1.770",
    emerald = "1.577-1.583",
    aquamarine = "1.577-1.583",
    amethyst = "1.544-1.553",
    garnet = "1.730-1.770",
    topaz = "1.619-1.627",
    moonstone = "1.518-1.526",
    tourmaline = "1.624-1.644",
    tanzanite = "1.691-1.700",
    spinel = "1.718",
    demantoid = "1.880",
    opal = "1.450",
    phosphophyllite = "1.595-1.621",
    grandidierite = "1.583-1.639",
    taaffeite = "1.717-1.723",
    painite = "1.787-1.816",
}

local STONE_RI = {
    jade = { ri = "1.66 (点测)", sg = "3.34" },
    hetian = { ri = "1.61 (点测)", sg = "2.95" },
    tianhuang = { ri = "1.56 (点测)", sg = "2.60" },
    jixue = { ri = "1.56 (点测)", sg = "2.62" },
    nanhong = { ri = "1.54 (点测)", sg = "2.60" },
    lapis = { ri = "1.50 (点测)", sg = "2.75" },
}

local JADE_DEFAULT_GRAMS = {
    bangle = 52.0,
    buckle = 14.5,
    plaque = 26.0,
    seal = 38.0,
    cabochon = 4.2,
    carving = 22.0,
}

local CUT_NAMES = {
    round = "圆形明亮式",
    oval = "椭圆形",
    emerald = "祖母绿切",
    princess = "公主方",
    cabochon = "高拱素面",
    pear = "水滴形",
    cushion = "枕形",
}

local JADE_PRODUCT_NAMES = {
    bangle = "手镯",
    buckle = "平安扣",
    plaque = "挂牌",
    seal = "印章",
    cabochon = "蛋面",
    carving = "巧雕",
}

local function hash16(s)
    local h = 5381
    for i = 1, #s do
        h = ((h * 33) + string.byte(s, i)) % 65536
    end
    return h
end

function M.IsAuthentic(piece)
    return type(piece) == "table" and type(piece.cert) == "table" and piece.cert.authentic == true
end

function M.IsUnverified(piece)
    if type(piece) ~= "table" or piece.master then return false end
    if not piece.bought then return false end
    if type(piece.cert) == "table" then return false end
    if piece.labVerified == true then return false end
    if type(piece.treat) == "table" and piece.treat.known == true then return false end
    return true
end

function M.GetBonus(piece)
    if not M.IsAuthentic(piece) then return nil end
    return M.TIERS[piece.cert.tier or "std"] or M.TIERS.std
end

function M.ValMul(piece)
    local cfg = M.GetBonus(piece)
    return (cfg and cfg.valMul) or 1.0
end

function M.CanIssueOrigin(piece)
    if type(piece) ~= "table" or piece.master then return false end
    if piece.kind ~= "gem" and piece.kind ~= "jade" then return false end
    local hasFamousOrigin = type(piece.originName) == "string" and piece.originName ~= "" and piece.originName ~= "本地老坑"
    return (piece.grade or 0) >= 3 or piece.unique == true or piece.phenomName ~= nil or hasFamousOrigin
end

function M.Fee(piece, tier)
    if type(piece) ~= "table" then return 200 end
    local req = (tier == "origin") and "origin" or "std"
    local cfg = M.TIERS[req]
    local base = max(100, floor(piece.basePrice or piece.apparentPrice or piece.price or 400))
    local fee = floor(base * cfg.rate / 10 + 0.5) * 10
    fee = max(cfg.minFee, min(cfg.maxFee, fee))
    if req == "origin" and M.IsAuthentic(piece) and piece.cert.tier == "std" then
        local stdCfg = M.TIERS.std
        local stdFee = max(stdCfg.minFee, min(stdCfg.maxFee, floor(base * stdCfg.rate / 10 + 0.5) * 10))
        return max(150, fee - stdFee)
    end
    return fee
end

function M.FormatWeight(piece)
    if type(piece) ~= "table" then return "-" end
    if piece.kind == "gem" then
        return string.format("%.2f ct", tonumber(piece.carat or piece.ct) or 1.2)
    elseif piece.kind == "metal" then
        local pd = MetalData.ProductDef(piece.product)
        return string.format("%.1f g", tonumber(piece.grams) or (pd and pd.grams) or 10.0)
    elseif piece.kind == "multi" then
        local _, n = MultiData.DecodeSeats(piece.seats)
        return string.format("%d 颗", tonumber(piece.n) or n or 36)
    else
        local g = tonumber(piece.grams) or JADE_DEFAULT_GRAMS[piece.product or "buckle"] or 18.0
        return string.format("%.1f g", g)
    end
end

function M.Gemology(piece)
    if type(piece) ~= "table" then
        return { ri = "-", sg = "-", mag = "未见异常", material = "-" }
    end
    local tr = type(piece.treat) == "table" and piece.treat or nil
    local mag = "天然生长纹"
    if tr and tr.level == "处理" then
        mag = tr.kind == "b_jade" and "酸蚀网纹充胶" or "裂隙充填残留"
    elseif tr and tr.level == "优化" then
        mag = "微隙无色净油"
    end

    if piece.kind == "gem" or piece.kind == "multi" then
        local spk = piece.species or "sapphire"
        local sp = Species.SPECIES[spk] or Species.SPECIES.sapphire
        local mt = Species.METALS[piece.metal or "gold"]
        return {
            ri = GEM_RI[spk] or "1.650",
            sg = string.format("%.2f", sp.density or 3.20),
            mag = mag,
            material = (mt and mt.name or "18K 黄金") .. "/" .. (sp.name or "宝石"),
        }
    elseif piece.kind == "metal" then
        local md = MetalData.IngotDef(piece.metal)
        local sg = piece.metal == "gold" and "19.32" or (piece.metal == "platinum" and "21.45" or (piece.metal == "rose" and "15.40" or "10.49"))
        return {
            ri = "金属不透光",
            sg = sg,
            mag = "锤纹致密无砂眼",
            material = md and md.purity or "足金999",
        }
    else
        local sk = piece.stone or "jade"
        local stDef = JadeData.STONES[sk] or JadeData.STONES.jade
        local sr = STONE_RI[sk] or STONE_RI.jade
        return {
            ri = sr.ri,
            sg = sr.sg,
            mag = mag,
            material = stDef.name or "翡翠",
        }
    end
end

function M.BuildCert(piece, tier, day)
    day = floor(tonumber(day) or 1)
    local req = (tier == "origin" and M.CanIssueOrigin(piece)) and "origin" or "std"
    local cfg = M.TIERS[req]
    local gemInfo = M.Gemology(piece)
    local tr = type(piece.treat) == "table" and piece.treat or nil
    local tag = tostring(piece.id or piece.name or "piece") .. "_" .. tostring(day) .. "_" .. req
    local hex = string.format("%04X", hash16(tag))

    if tr and tr.level == "处理" then
        local reason = tr.kind == "b_jade" and "酸洗充胶处理(B货)" or "铅玻璃充填处理"
        return {
            authentic = false,
            tier = "report",
            title = "非天然处理报告",
            agency = M.TIERS.std.agency,
            code = string.format("BJ-R%03d-%s", day % 1000, hex),
            issuedDay = day,
            badge = "处理",
            conclusion = reason,
            origin = "不予认矿",
            ri = gemInfo.ri,
            sg = gemInfo.sg,
            mag = gemInfo.mag,
            weight = M.FormatWeight(piece),
        }
    end

    local isOpt = (tr and tr.level == "优化")
    local catName = "天然宝石"
    if piece.kind == "jade" then
        local stDef = JadeData.STONES[piece.stone or "jade"] or JadeData.STONES.jade
        catName = "天然" .. (stDef.name or "玉石") .. ((piece.stone or "jade") == "jade" and "(A货)" or "")
    elseif piece.kind == "metal" then
        local md = MetalData.IngotDef(piece.metal)
        catName = (md and md.name or "贵金属") .. "成品"
    elseif piece.kind == "gem" then
        local sp = Species.SPECIES[piece.species or "sapphire"]
        catName = (isOpt and "优化" or "天然") .. (sp and sp.name or "宝石")
    elseif piece.kind == "multi" then
        catName = "天然多石镶嵌"
    end

    local orig = (type(piece.originName) == "string" and piece.originName ~= "") and piece.originName or "老矿脉"
    if piece.phenomName and piece.phenomName ~= "" and req == "origin" then
        catName = catName .. "·" .. piece.phenomName
    end

    return {
        authentic = true,
        tier = req,
        title = cfg.title,
        agency = cfg.agency,
        code = string.format("BJ-%s%03d-%s", req == "origin" and "G" or "D", day % 1000, hex),
        issuedDay = day,
        badge = isOpt and "优化" or "天然",
        conclusion = catName,
        origin = orig,
        ri = gemInfo.ri,
        sg = gemInfo.sg,
        mag = gemInfo.mag,
        weight = M.FormatWeight(piece),
    }
end

function M.SpecRows(piece, hideTruth)
    if type(piece) ~= "table" then return {} end
    local cert = type(piece.cert) == "table" and piece.cert or nil
    local gemInfo = M.Gemology(piece)
    local wt = M.FormatWeight(piece)
    local tr = type(piece.treat) == "table" and piece.treat or nil

    local concl = "未送检(外观参考)"
    if hideTruth then
        concl = "待鉴定(未检真伪)"
    elseif cert and cert.conclusion then
        concl = cert.conclusion
    elseif tr and tr.known then
        concl = tr.level == "处理" and "非天然处理货" or "传统净油优化"
    end

    local rows
    if piece.kind == "jade" then
        local sk = piece.stone or "jade"
        local stDef = JadeData.STONES[sk] or JadeData.STONES.jade
        local pName = JADE_PRODUCT_NAMES[piece.product or "buckle"] or "饰件"
        local clTxt = piece.cracked and "可见石纹" or ((piece.cotton or 0.08) < 0.12 and "微棉" or "略棉")
        rows = {
            { "品名", (stDef.name or "玉石") .. pName },
            { "重量", wt },
            { sk == "jade" and "种水" or "地子", JadeData.ZhongWord(piece.zhong or 0.7, sk) },
            { "颜色", JadeData.ColorWord(piece.hue or "green", piece.green or 0.7, sk) },
            { "净度", clTxt },
            { (cert and cert.tier == "origin") and "产地" or "质地", (cert and cert.tier == "origin") and (cert.origin or "老矿脉") or stDef.name },
            { "结论", concl },
        }
    elseif piece.kind == "metal" then
        local md = MetalData.IngotDef(piece.metal)
        local pd = MetalData.ProductDef(piece.product)
        local fin = piece.shape and piece.shape.finish and MetalData.FinishName(piece.shape.finish) or "古法锤揲"
        rows = {
            { "品名", (md and md.name or "足金") .. (pd and pd.name or "首饰") },
            { "重量", wt },
            { "成色", piece.purity or (md and md.purity) or "足金999" },
            { "镶饰", (piece.inlay and piece.inlay ~= "none" and MetalData.INLAY_NAMES[piece.inlay]) or "纯金素工" },
            { "工艺", piece.craftWord or fin },
            { "形制", pd and pd.name or "典藏器型" },
            { "结论", concl },
        }
    elseif piece.kind == "multi" then
        local styleDef = MultiData.StyleDef(piece.product)
        local mt = Species.METALS[piece.metal or "gold"]
        rows = {
            { "品名", piece.name or (styleDef and styleDef.name) or "多石高定" },
            { "粒数", wt },
            { "主石", MultiData.SHORT[piece.species or "diamond"] or "钻石" },
            { "配色", piece.word or "典雅谐色" },
            { "镶工", piece.craftWord or MultiData.CraftWord(piece.craft or 0.85) },
            { "材质", mt and mt.name or "18K 黄金" },
            { "结论", concl },
        }
    else
        local spk = piece.species or "sapphire"
        local sp = Species.SPECIES[spk] or Species.SPECIES.sapphire
        local mt = Species.METALS[piece.metal or "gold"]
        local mountW = piece.mount == "pendant" and "吊坠" or "戒指"
        local colW = piece.phenomName or Judge.ColorWord(spk, piece.sat or 0.9)
        local cutW = CUT_NAMES[piece.cut or "round"] or "刻面切"
        local origOrMat = (cert and cert.tier == "origin" and cert.origin) or (mt and mt.name or "18K 黄金")
        local fieldLbl = (cert and cert.tier == "origin") and "产地" or "材质"
        rows = {
            { "品名", (sp.name or "宝石") .. mountW },
            { "重量", wt },
            { "颜色", colW },
            { "净度", Judge.ClarityWord(piece.clarity or 0.08) },
            { "切工", cutW },
            { fieldLbl, origOrMat },
            { "结论", concl },
        }
    end

    local extra = {
        { "折射率", hideTruth and "未检" or gemInfo.ri },
        { "密度", hideTruth and "未检" or gemInfo.sg },
        { "放大查", hideTruth and "待实验台检视" or gemInfo.mag },
    }
    return rows, extra
end

return M
