-- 成品统一构建与证书文案（宝石戒指/吊坠 + 翡翠手镯/平安扣/蛋面）
local Config = require("Config")
local Gfx = require("Core/Gfx")
local Cuts = require("Data/Cuts")
local Gem = require("Gem/Gem")
local Jewelry = require("Metal/Jewelry")
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local Judge = require("Core/Judge")
local Species = require("Data/Species")

local M = {}

local floor, cos, sin, PI = math.floor, math.cos, math.sin, math.pi

-- 为平安扣添加朱红绳结环
local function buildSilkCord(parent)
    local n = parent:CreateChild("SilkCord")
    n.position = Vector3(0, 0, 0.72)
    local cg = n:CreateComponent("CustomGeometry")
    local mat = Gfx.MatPBR({ 0.62, 0.12, 0.12 }, 0.72, 0.0)
    local segU, segV, R, r = 20, 8, 0.18, 0.032
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local function torusPt(u, v)
        local au = u / segU * PI * 2
        local av = v / segV * PI * 2
        local cx = (R + r * cos(av)) * cos(au)
        local cy = r * sin(av)
        local cz = (R + r * cos(av)) * sin(au)
        local nx = cos(av) * cos(au)
        local ny = sin(av)
        local nz = cos(av) * sin(au)
        return Vector3(cx, cy, cz), Vector3(nx, ny, nz).normalized
    end
    for i = 0, segU - 1 do
        for j = 0, segV - 1 do
            local p00, n00 = torusPt(i, j)
            local p10, n10 = torusPt(i + 1, j)
            local p01, n01 = torusPt(i, j + 1)
            local p11, n11 = torusPt(i + 1, j + 1)
            cg:DefineVertex(p00); cg:DefineNormal(n00)
            cg:DefineVertex(p10); cg:DefineNormal(n10)
            cg:DefineVertex(p01); cg:DefineNormal(n01)
            cg:DefineVertex(p01); cg:DefineNormal(n01)
            cg:DefineVertex(p10); cg:DefineNormal(n10)
            cg:DefineVertex(p11); cg:DefineNormal(n11)
        end
    end
    cg:Commit()
    cg:SetMaterial(mat)
    n.rotation = Quaternion(90, 0, 0)
    return n
end

-- 为蛋面添加 18K 金包边戒托框
local function buildGoldBezel(parent)
    local n = parent:CreateChild("GoldBezel")
    local cg = n:CreateComponent("CustomGeometry")
    local mat = Gfx.MatMetal({ 0.96, 0.80, 0.44 }, 0.18)
    local segs, r0, r1, h0, h1 = 36, 0.96, 1.07, -0.06, 0.12
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for i = 0, segs - 1 do
        local a0 = (i / segs) * PI * 2
        local a1 = ((i + 1) / segs) * PI * 2
        local c0, s0 = cos(a0), sin(a0)
        local c1, s1 = cos(a1), sin(a1)
        local nrm = Vector3((c0 + c1) * 0.5, 0.1, (s0 + s1) * 0.5 * 0.75).normalized
        local p00 = Vector3(c0 * r1, h0, s0 * r1 * 0.75)
        local p10 = Vector3(c1 * r1, h0, s1 * r1 * 0.75)
        local p01 = Vector3(c0 * r0, h1, s0 * r0 * 0.75)
        local p11 = Vector3(c1 * r0, h1, s1 * r0 * 0.75)
        cg:DefineVertex(p00); cg:DefineNormal(nrm)
        cg:DefineVertex(p01); cg:DefineNormal(nrm)
        cg:DefineVertex(p10); cg:DefineNormal(nrm)
        cg:DefineVertex(p10); cg:DefineNormal(nrm)
        cg:DefineVertex(p01); cg:DefineNormal(nrm)
        cg:DefineVertex(p11); cg:DefineNormal(nrm)
    end
    cg:Commit()
    cg:SetMaterial(mat)
    return n
end

function M.Build(parent, data, opts)
    opts = opts or {}
    local holder = (parent or Gfx.scene):CreateChild("PieceHolder")
    local h = { node = holder }

    if data.kind == "jade" then
        if not data.J then
            data.J = JadeData.MakeJadeRough(data.seed or 319).J
        end
        local prod = data.product or "buckle"
        local jp = JadeMat.CreatePiece(holder, data, {
            kind = prod,
            toRough = data.toRough,
            polish = data.polish or 0.96,
            steps = opts.steps or 18,
        })
        local sc = prod == "bangle" and 0.94 or (prod == "cabochon" and 1.25 or 1.15)
        jp.node.scale = Vector3(sc, sc, sc)
        if prod == "buckle" then
            buildSilkCord(jp.node)
        elseif prod == "cabochon" then
            buildGoldBezel(jp.node)
        end
        h.jp = jp
    else
        local cutKey = data.cut or "round"
        local cutDef = Cuts.CUTS[cutKey] or Cuts.CUTS.round
        local planes = Cuts.NormalizeCut(cutDef.make()).planes
        local mount = data.mount or data.kind or "ring"
        if mount == "gem" then mount = "ring" end
        local smm = (mount == "pendant") and 1.35 or 1.85
        if mount == "ring" or mount == "pendant" then
            local jw = Jewelry.Create(holder, {
                kind = mount,
                metal = data.metal or "gold",
                planes = planes,
                gemScaleMM = smm,
                prongs = data.prongs or 4,
            })
            jw:SetProngs(1.0)
            jw.root.scale = Vector3(Config.MM, Config.MM, Config.MM)
            h.jw = jw
            local gem = Gem.new(jw.seatNode, {
                species = data.species or "sapphire",
                sat = data.sat or 1.0,
                clarity = data.clarity or 0.08,
                cloud = data.cloud or 0.0,
                seed = data.seed or 101,
                planes = planes,
            })
            if data.rare == "galaxy" or data.unique then gem:SetGalaxy(data.seed or 101, 1.0) end
            gem:SetMaxBounces(opts.bounces or 4)
            gem.node.scale = Vector3(smm, smm, smm)
            h.gem = gem
        else
            local gem = Gem.new(holder, {
                species = data.species or "sapphire",
                sat = data.sat or 1.0,
                clarity = data.clarity or 0.08,
                cloud = data.cloud or 0.0,
                seed = data.seed or 101,
                planes = planes,
            })
            if data.rare == "galaxy" or data.unique then gem:SetGalaxy(data.seed or 101, 1.0) end
            gem:SetMaxBounces(opts.bounces or 4)
            gem.node.scale = Vector3(1.1, 1.1, 1.1)
            h.gem = gem
        end
    end

    function h:Update(cam)
        if self.gem then self.gem:Update(cam) end
        if self.jp then self.jp:Update(cam) end
    end

    function h:SetLight(v)
        if self.gem then self.gem:SetLight(v) end
        if self.jp then self.jp:SetLight(v) end
    end

    function h:Destroy()
        if self.gem then self.gem:Destroy(); self.gem = nil end
        if self.jw then self.jw:Destroy(); self.jw = nil end
        if self.jp then self.jp:Destroy(); self.jp = nil end
        if self.node then self.node:Remove(); self.node = nil end
    end

    return h
end

function M.CertInfo(data, outcome)
    if not data then return nil end
    if data.kind == "jade" then
        local out = outcome or Judge.JudgeJade({
            zhong = data.zhong or 0.72,
            hue = data.hue or "green",
            green = data.green or 0.75,
            cotton = data.cotton or 0.08,
            cracked = data.cracked or false,
            polish = data.polish or 0.94,
            shape = data.shape or 1.0,
            product = data.product or "buckle",
            metal = (data.product == "cabochon") and "gold" or nil,
        })
        local g = Judge.GRADES[data.grade or out.grade] or Judge.GRADES[2]
        local w = out.words or {}
        return {
            title = data.name or "翡翠成件",
            seal = (data.unique or out.unique) and "孤" or g.seal,
            gradeName = g.name,
            unique = data.unique or out.unique or false,
            price = floor(data.price or out.value or 0),
            quote = out.text or "水头温润，形制端庄。",
            facts = {
                { "种水", w.zhong or JadeData.ZhongWord(data.zhong or 0.7) },
                { "色相", w.color or JadeData.ColorWord(data.hue or "green", data.green or 0.7) },
                { "净度", w.clean or (data.cracked and "有裂" or "少棉") },
                { "工艺", w.work or "很好" },
            },
        }
    else
        local out = outcome or Judge.JudgeGem({
            species = data.species or "sapphire",
            sat = data.sat or 1.0,
            clarity = data.clarity or 0.08,
            rare = data.rare,
            crackInside = data.crackInside,
            crackSevere = data.crackSevere,
            tierErr = data.tierErr,
            polish = data.polish or 0.95,
            carat = data.carat or 1.2,
            cut = data.cut or "round",
            kind = data.mount or "ring",
            metal = data.metal or "gold",
        })
        local g = Judge.GRADES[data.grade or out.grade] or Judge.GRADES[2]
        local w = out.words or {}
        local sp = Species.SPECIES[data.species or "sapphire"]
        return {
            title = data.name or ((sp and sp.name or "") .. "珠宝"),
            seal = (data.unique or out.unique) and "孤" or g.seal,
            gradeName = g.name,
            unique = data.unique or out.unique or false,
            price = floor(data.price or out.value or 0),
            quote = out.text or "火彩明亮，镶口严密。",
            facts = {
                { "色彩", w.color or "鲜明" },
                { "净度", w.clarity or "VVS" },
                { "重量", string.format("%.2fct", data.carat or 1.2) },
                { "切抛", (w.cut or "很好") .. "/" .. (w.polish or "很好") },
            },
        }
    end
end

return M