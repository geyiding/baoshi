-- 成品统一构建与证书文案（宝石戒指/吊坠（可带光环）+ 网球手链 + 翡翠手镯/平安扣/蛋面/雕件）
local Config = require("Config")
local Gfx = require("Core/Gfx")
local Cuts = require("Data/Cuts")
local Poly = require("Gem/Poly")
local Gem = require("Gem/Gem")
local Jewelry = require("Metal/Jewelry")
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local CarveMesh = require("Jade/CarveMesh")
local CarveData = require("Data/CarveData")
local Multi = require("Metal/Multi")
local MultiData = require("Data/MultiData")
local BeadData = require("Data/BeadData")
local BeadMesh = require("Bead/BeadMesh")
local PureMetal = require("Metal/PureMetal")
local MetalData = require("Data/MetalData")
local Judge = require("Core/Judge")
local Species = require("Data/Species")

local M = {}

local floor, cos, sin, PI = math.floor, math.cos, math.sin, math.pi

local function cross(ax, ay, az, bx, by, bz)
    return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
end

local function emitTri(cg, p0, n0, p1, n1, p2, n2)
    local cx, cy, cz = cross(p1.x - p0.x, p1.y - p0.y, p1.z - p0.z, p2.x - p0.x, p2.y - p0.y, p2.z - p0.z)
    if cx * n0.x + cy * n0.y + cz * n0.z >= 0 then
        cg:DefineVertex(p0); cg:DefineNormal(n0)
        cg:DefineVertex(p1); cg:DefineNormal(n1)
        cg:DefineVertex(p2); cg:DefineNormal(n2)
    else
        cg:DefineVertex(p0); cg:DefineNormal(n0)
        cg:DefineVertex(p2); cg:DefineNormal(n2)
        cg:DefineVertex(p1); cg:DefineNormal(n1)
    end
end

-- 为平安扣/无事牌添加朱红绳结环 + 向上双股挂绳（挂在已立起的 jp.node 局部坐标，+Z 即世界 +Y）
local function buildSilkCord(parent, offZ, spec)
    offZ = offZ or 0.0
    -- spec（雕件）：{ x, z, r } 小绳圈穿过题材顶端的钻孔
    local cx = spec and spec.x or 0.0
    local cz = spec and spec.z or (0.65 + offZ)
    local cr = spec and spec.r or 0.39
    local sz = spec and (spec.z + spec.r) or (1.01 + offZ)
    local n = parent:CreateChild("SilkCord")
    local cg = n:CreateComponent("CustomGeometry")
    local mat = Gfx.MatPBR({ 0.34, 0.025, 0.03 }, 0.58, 0.0)
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)

    ---@param pts Vector3[]
    ---@param segV integer
    ---@param r number
    ---@param closed boolean
    local function addTube(pts, segV, r, closed)
        local K = #pts
        local rings, norms = {}, {}
        for k = 1, K do
            ---@type Vector3
            local p = pts[k]
            ---@type Vector3
            local prev = closed and pts[((k - 2) % K) + 1] or pts[math.max(1, k - 1)]
            ---@type Vector3
            local nxt = closed and pts[(k % K) + 1] or pts[math.min(K, k + 1)]
            ---@type Vector3
            local tang = (nxt - prev):Normalized()
            local ref = math.abs(tang.y) < 0.9 and Vector3(0, 1, 0) or Vector3(1, 0, 0)
            local ax = tang:CrossProduct(ref):Normalized()
            local bx = tang:CrossProduct(ax):Normalized()
            rings[k], norms[k] = {}, {}
            for j = 0, segV do
                local a = (j / segV) * PI * 2
                local ca, sa = cos(a), sin(a)
                local nrm = Vector3(ax.x * ca + bx.x * sa, ax.y * ca + bx.y * sa, ax.z * ca + bx.z * sa):Normalized()
                rings[k][j] = p + nrm * r
                norms[k][j] = nrm
            end
        end
        local lastK = closed and K or (K - 1)
        for k = 1, lastK do
            local kn = (k % K) + 1
            for j = 0, segV - 1 do
                emitTri(cg, rings[k][j], norms[k][j], rings[kn][j], norms[kn][j], rings[k][j + 1], norms[k][j + 1])
                emitTri(cg, rings[k][j + 1], norms[k][j + 1], rings[kn][j], norms[kn][j], rings[kn][j + 1], norms[kn][j + 1])
            end
        end
    end

    local loopPts = {}
    for i = 0, 27 do
        local a = (i / 28) * PI * 2
        loopPts[#loopPts + 1] = Vector3(cx, sin(a) * (spec and cr or 0.16), cz + cos(a) * cr)
    end
    addTube(loopPts, 8, 0.024, true)

    local strandA = {
        Vector3(cx - 0.022, 0.0, sz),
        Vector3(cx + 0.016, 0.015, sz + 0.17),
        Vector3(cx - 0.024, 0.0, sz + 0.35),
        Vector3(cx + 0.010, 0.0, sz + 0.53),
    }
    local strandB = {
        Vector3(cx + 0.036, 0.0, sz),
        Vector3(cx + 0.068, 0.015, sz + 0.17),
        Vector3(cx + 0.026, 0.0, sz + 0.35),
        Vector3(cx + 0.060, 0.0, sz + 0.53),
    }
    addTube(strandA, 7, 0.019, false)
    addTube(strandB, 7, 0.019, false)

    cg:Commit()
    cg:SetMaterial(mat)
    return n
end

-- 为蛋面添加对应金料包镶戒托 + 戒圈
local function buildCabochonRing(parent, metalId, opts)
    opts = opts or {}
    local mDef = Species.METALS[metalId or "gold"] or Species.METALS.gold
    local n = parent:CreateChild("GoldCabochonRing")
    local cg = n:CreateComponent("CustomGeometry")
    local mat = Gfx.MatMetal(mDef.color or { 1.0, 0.78, 0.38 }, mDef.rough or 0.16, { envI = opts.envI or 1.45, cabinet = opts.cabinet or 0.0, light = opts.light or 1.0 })
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)

    local function addTorus(majorR, minorR, segU, segV, transformFn)
        local verts, norms = {}, {}
        for i = 0, segU do
            local u = (i / segU) * PI * 2
            local cu, su = cos(u), sin(u)
            verts[i], norms[i] = {}, {}
            for j = 0, segV do
                local v = (j / segV) * PI * 2
                local cv, sv = cos(v), sin(v)
                local r = majorR + minorR * cv
                local p, nrm = transformFn(r * cu, minorR * sv, r * su, cv * cu, sv, cv * su)
                verts[i][j] = p
                norms[i][j] = nrm.normalized
            end
        end
        for i = 0, segU - 1 do
            for j = 0, segV - 1 do
                emitTri(cg, verts[i][j], norms[i][j], verts[i + 1][j], norms[i + 1][j], verts[i][j + 1], norms[i][j + 1])
                emitTri(cg, verts[i][j + 1], norms[i][j + 1], verts[i + 1][j], norms[i + 1][j], verts[i + 1][j + 1], norms[i + 1][j + 1])
            end
        end
    end

    -- 1. 椭圆包边圈
    addTorus(1.0, 0.075, 40, 10, function(x, y, z, nx, ny, nz)
        return Vector3(x, y + 0.02, z * 0.75), Vector3(nx, ny, nz / 0.75)
    end)

    -- 2. 包镶底座碗
    local segC = 36
    for i = 0, segC - 1 do
        local a0 = (i / segC) * PI * 2
        local a1 = ((i + 1) / segC) * PI * 2
        local c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
        local n0 = Vector3(c0, -0.25, s0 / 0.75).normalized
        local n1 = Vector3(c1, -0.25, s1 / 0.75).normalized
        local p0t = Vector3(c0 * 1.0, 0.02, s0 * 0.75)
        local p1t = Vector3(c1 * 1.0, 0.02, s1 * 0.75)
        local p0b = Vector3(c0 * 0.82, -0.20, s0 * 0.82 * 0.75)
        local p1b = Vector3(c1 * 0.82, -0.20, s1 * 0.82 * 0.75)
        emitTri(cg, p0t, n0, p1t, n1, p0b, n0)
        emitTri(cg, p0b, n0, p1t, n1, p1b, n1)
    end

    -- 3. 下方环形戒圈
    addTorus(1.05, 0.11, 44, 10, function(x, y, z, nx, ny, nz)
        -- 原 torus 在 XZ 平面，转到 XY 竖直平面并下移至 -1.16
        return Vector3(x, z - 1.16, y), Vector3(nx, nz, ny)
    end)

    cg:Commit()
    cg:SetMaterial(mat)
    return n, mat
end

local cutCache = {}
local function girdleFrame(planes)
    local poly = Poly.BuildPolytope(planes)
    local sumY, cnt = 0, 0
    for _, f in ipairs(poly.faces) do
        if planes[f.pid].tier == "girdle" then
            for _, v in ipairs(f.verts) do sumY = sumY + v.y; cnt = cnt + 1 end
        end
    end
    if cnt == 0 then
        for _, v in ipairs(Poly.VerticesOf(poly)) do sumY = sumY + v.y; cnt = cnt + 1 end
    end
    local gy = cnt > 0 and (sumY / cnt) or 0
    return Poly.TransformPlanes(planes, Poly.Mat4Translation(0, -gy, 0))
end

local function getCutInfo(cutKey)
    cutKey = cutKey or "round"
    local c = cutCache[cutKey]
    if c then return c.planes, c.vol end
    local cutDef = Cuts.CUTS[cutKey] or Cuts.CUTS.round
    local normCut = Cuts.NormalizeCut(cutDef.make())
    local planes = girdleFrame(normCut.planes)
    local vol = Poly.VolumeOf(Poly.BuildPolytope(planes))
    cutCache[cutKey] = { planes = planes, vol = vol }
    return planes, vol
end

local function resolveGemScaleMM(data, unitVol)
    local mm = tonumber(data and data.mmPerUnit)
    if not mm or mm <= 0 then
        local ct = tonumber(data and data.carat) or 1.2
        local sp = Species.SPECIES[(data and data.species) or "sapphire"]
        local density = (sp and sp.density) or 3.5
        local v = (unitVol and unitVol > 1e-4) and unitVol or 1.48
        mm = ((ct * 200.0) / (v * density)) ^ (1.0 / 3.0)
    end
    return math.max(1.70, math.min(5.25, mm))
end

function M.ResolveGemScaleMM(data)
    local cutKey = (data and data.cut) or "round"
    local _, unitVol = getCutInfo(cutKey)
    return resolveGemScaleMM(data, unitVol)
end

function M.Build(parent, data, opts)
    opts = opts or {}
    local holder = (parent or Gfx.scene):CreateChild("PieceHolder")
    local h = { node = holder }

    if data.kind == "metal" then
        local pm = PureMetal.CreatePiece(holder, data, {
            envI = opts.envI or 1.95,
            cabinet = opts.cabinet or 0.0,
            light = opts.light or 1.0,
        })
        if data.product == "bangle" then
            pm.node.rotation = Quaternion(-42, 0, 0)
            pm.node.position = Vector3(0, 0.06, 0)
        else
            pm.node.rotation = Quaternion(-12, 0, 0)
            pm.node.position = Vector3(0, 0.06, 0)
        end
        h.pm = pm
    elseif data.kind == "multi" then
        -- 多石手串 / 颈链 / 网球手链：斜立展示，一圈配石全部压好珠
        local styleKey = data.product or "tennis"
        local lay = Multi.StyleLayout(styleKey)
        local seats, nRec = MultiData.DecodeSeats(data.seats)
        local br = holder:CreateChild("Bracelet")
        local k = Config.MM * (styleKey == "beads" and 0.60 or (styleKey == "choker" and 0.56 or 0.55))
        br.scale = Vector3(k, k, k)
        br.rotation = Quaternion(-62, 0, 0)
        br.position = Vector3(0, 0.12, 0)
        local pave = Multi.CreatePave(br, {
            kind = lay.kind,
            R = lay.R,
            ovalZ = lay.ovalZ,
            n = lay.n,
            seatR = lay.seatR,
            metal = data.metal or "gold",
            accessory = data.accessory,
            seats = MultiData.RemapSeats(seats, nRec, lay.n),
            envI = opts.envI,
            cabinet = opts.cabinet,
            light = opts.light,
            bounces = 2,
        })
        pave:SetAllBeads(1.0)
        h.pave = pave
    elseif data.kind == "bracelet" then
        local bm = BeadMesh.Build(holder, data, opts)
        bm.node.scale = Vector3(0.82, 0.82, 0.82)
        bm.node.rotation = Quaternion(-54, 0, 0)
        bm.node.position = Vector3(0, 0.22, 0)
        h.pave = bm
    elseif data.kind == "jade" then
        if not data.J then
            data.J = JadeData.MakeJadeRough(data.seed or 319).J
        end
        local prod = data.product or "buckle"
        if prod == "carving" then
            -- 雕件：按题材目标浮雕重建（成品展示取理想雕面），立起正面朝相机，顶端穿红绳
            local cv = CarveMesh.CreateCarving(holder, data, {
                design = data.design or "leaf",
                place = data.place or CarveData.DefaultPlace(),
                toRough = CarveMesh.FlipMatrix(data.toRough, data.flip),
                polish = data.polish or 0.96,
                steps = opts.steps or 18,
                ideal = true,
            })
            cv.node.scale = Vector3(0.98, 0.98, 0.98)
            cv.node.rotation = Quaternion(-90, 0, 0)
            local tx, tz = cv:TopPoint()
            if not opts.noCord then
                buildSilkCord(cv.node, 0.0, { x = tx, z = tz - 0.07, r = 0.1 })
            end
            h.jp = cv
        else
            local jp = JadeMat.CreatePiece(holder, data, {
                kind = prod,
                toRough = data.toRough,
                polish = data.polish or 0.96,
                steps = opts.steps or 18,
            })
            local sc = prod == "bangle" and 0.92 or (prod == "cabochon" and 0.95 or (prod == "seal" and 0.94 or (prod == "plaque" and 0.96 or 1.08)))
            jp.node.scale = Vector3(sc, sc, sc)
            if prod == "seal" then
                jp.node.rotation = Quaternion(-90, 16, 0)
            elseif prod == "cabochon" then
                if data.metal then
                    local _, bezelMat = buildCabochonRing(jp.node, data.metal, opts)
                    h.metalMat = bezelMat
                else
                    -- 裸蛋面倾斜正面朝向镜头
                    jp.node.rotation = Quaternion(-58, 0, 0)
                end
            else
                -- 手镯 / 平安扣 / 无事牌立起展示（局部 +Y 转向 -Z 相机，局部 +Z 朝上 +Y）
                jp.node.rotation = Quaternion(-90, 0, 0)
            end
            if not opts.noCord then
                if prod == "buckle" then
                    buildSilkCord(jp.node, 0.0)
                elseif prod == "plaque" then
                    buildSilkCord(jp.node, 0.14)
                end
            end
            h.jp = jp
        end
    else
        local cutKey = data.cut or "round"
        local planes, unitVol = getCutInfo(cutKey)
        local mount = data.mount or data.kind or "ring"
        if mount == "gem" then mount = "ring" end
        local smm = resolveGemScaleMM(data, unitVol)
        if mount == "ring" or mount == "pendant" or mount == "earrings" or mount == "brooch" then
            local haloLay = (type(data.halo) == "table") and Multi.HaloLayout(planes, smm, data.halo.double == true) or nil
            local jw = Jewelry.Create(holder, {
                haloOuter = haloLay and haloLay.outer or nil,
                kind = mount,
                metal = data.metal or "gold",
                craft = data.craft or "plain",
                accessory = data.accessory,
                planes = planes,
                gemScaleMM = smm,
                prongs = data.prongs or 4,
                hideChain = opts.hideChain,
                cabinet = opts.cabinet,
                envI = opts.envI,
                light = opts.light,
            })
            jw:SetProngs(1.0)
            jw.root.scale = Vector3(Config.MM, Config.MM, Config.MM)
            h.jw = jw
            if haloLay then
                local seats, nRec = MultiData.DecodeSeats(data.halo.seats)
                local pave = Multi.CreatePave(jw.head, {
                    kind = "halo",
                    R = haloLay.R,
                    R2 = haloLay.R2,
                    n = haloLay.n,
                    nInner = haloLay.nInner,
                    double = haloLay.double,
                    seatR = haloLay.seatR,
                    metal = data.metal or "gold",
                    seats = MultiData.RemapSeats(seats, nRec, haloLay.n),
                    posts = (mount == "ring") and { yBand = 8.6 + 1.7 - jw.head.position.y + 0.3, halfW = 1.0 } or nil,
                    envI = opts.envI,
                    cabinet = opts.cabinet,
                    light = opts.light,
                    bounces = 2,
                })
                pave:SetAllBeads(1.0)
                h.pave = pave
            end
            local gem = Gem.new(jw.seatNode, {
                species = data.species or "sapphire",
                sat = data.sat or 1.0,
                clarity = data.clarity or 0.08,
                cloud = data.cloud or 0.0,
                seed = data.seed or 101,
                planes = planes,
                phenom = data.phenom or data.rare,
                cut = cutKey,
                isRough = false,
                tint = Judge.EffectiveTint(data.species or "sapphire", data.phenom or data.rare),
            })
            if data.rare == "galaxy" or data.unique then gem:SetGalaxy(data.seed or 101, 1.0) end
            if type(data.crackLocal) == "table" and type(data.crackLocal.n) == "table" and type(data.crackLocal.c) == "table" then
                local cl = data.crackLocal
                gem:AddCrack(Poly.V3(cl.n[1], cl.n[2], cl.n[3]), Poly.V3(cl.c[1], cl.c[2], cl.c[3]), cl.r or 0.25)
            end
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
                phenom = data.phenom or data.rare,
                cut = cutKey,
                isRough = false,
                tint = Judge.EffectiveTint(data.species or "sapphire", data.phenom or data.rare),
            })
            if data.rare == "galaxy" or data.unique then gem:SetGalaxy(data.seed or 101, 1.0) end
            if type(data.crackLocal) == "table" and type(data.crackLocal.n) == "table" and type(data.crackLocal.c) == "table" then
                local cl = data.crackLocal
                gem:AddCrack(Poly.V3(cl.n[1], cl.n[2], cl.n[3]), Poly.V3(cl.c[1], cl.c[2], cl.c[3]), cl.r or 0.25)
            end
            gem:SetMaxBounces(opts.bounces or 4)
            local looseSc = math.max(0.65, math.min(1.55, smm / 3.4))
            gem.node.scale = Vector3(looseSc, looseSc, looseSc)
            h.gem = gem
        end
    end

    function h:Update(cam)
        if self.gem then self.gem:Update(cam) end
        if self.pave then self.pave:Update(cam) end
        if self.jp then self.jp:Update(cam) end
        if self.pm then self.pm:Update(cam) end
    end

    function h:SetLight(v)
        if self.gem then self.gem:SetLight(v) end
        if self.jp then self.jp:SetLight(v) end
        if self.pm and self.pm.SetLight then self.pm:SetLight(v) end
        if self.pave then self.pave:SetLight(v) end
        if self.jw and self.jw.SetLight then self.jw:SetLight(v) end
        if self.metalMat then
            self.metalMat:SetShaderParameter("u_params", Variant(Vector4(0.16, opts.envI or 1.45, v or 1.0, opts.cabinet or 0.0)))
        end
    end

    function h:SetLab(uvOn, pulse, treatMode, loupeZoom)
        if self.gem and self.gem.SetLab then self.gem:SetLab(uvOn, pulse, treatMode, loupeZoom) end
        ---@type any
        local jp = self.jp
        if jp and jp.SetLab then jp:SetLab(uvOn, pulse, treatMode, loupeZoom) end
    end

    function h:Destroy()
        if self.gem then self.gem:Destroy(); self.gem = nil end
        if self.pave then self.pave:Destroy(); self.pave = nil end
        if self.jw then self.jw:Destroy(); self.jw = nil end
        if self.jp then self.jp:Destroy(); self.jp = nil end
        if self.pm then self.pm:Destroy(); self.pm = nil end
        if self.node then self.node:Remove(); self.node = nil end
    end

    return h
end

---@type string[]
local CN_NUM = { "一", "二", "三", "四", "五", "六", "七", "八", "九" }
local function cnCount(n)
    if n < 10 then return CN_NUM[n] or tostring(n) end
    local t, u = floor(n / 10), n % 10
    return (t == 1 and "" or (CN_NUM[t] or "")) .. "十" .. (u > 0 and CN_NUM[u] or "")
end

local function meleeFact(seats, n)
    local ev = MultiData.Evaluate(seats, n)
    if ev.nSpecies > 1 then return string.format("间色×%d", ev.filled), ev end
    return string.format("%s×%d", MultiData.SHORT[ev.dom or "diamond"] or "", ev.filled), ev
end

function M.CertInfo(data, outcome)
    if not data then return nil end
    if data.kind == "metal" then
        local out = outcome or MetalData.JudgeMetal(data)
        local g = Judge.GRADES[data.grade or out.grade or 2] or Judge.GRADES[2]
        local md = MetalData.IngotDef(data.metal)
        local pd = MetalData.ProductDef(data.product)
        local inlayName = (data.inlay and data.inlay ~= "none" and MetalData.INLAY_NAMES[data.inlay]) or ((md.short == "银锭" and "足银素工") or (md.short == "玫金锭" and "玫瑰金素工") or (md.short == "铂锭" and "铂金素工") or "纯金素工")
        return {
            title = data.name or MetalData.MetalPieceName(data.metal, data.product, data.inlay),
            seal = (data.unique or out.unique) and "孤" or g.seal,
            gradeName = g.name,
            unique = data.unique or out.unique or false,
            originName = data.originName,
            costPaid = data.costPaid,
            price = floor(data.price or out.value or 0),
            quote = out.text or "器型端庄，宝光内敛。",
            facts = {
                { "成色", data.purity or md.purity },
                { "克重", string.format("%.1f克", tonumber(data.grams) or pd.grams) },
                { "工艺", data.craftWord or out.craftWord or "古法锤揲" },
                { "镶饰", inlayName },
            },
        }
    end
    if data.kind == "bracelet" then
        local jd = BeadData.JudgeBracelet(data)
        local g = Judge.GRADES[data.grade or jd.grade or 2] or Judge.GRADES[2]
        local cordDef = BeadData.CordDef(data.cordId)
        local n = data.beadCount or #(data.items or {})
        local loops = data.loops or jd.loops or 1
        return {
            title = data.name or jd.name or "自由手串",
            seal = (data.unique or jd.unique) and "孤" or g.seal,
            gradeName = g.name,
            unique = data.unique or jd.unique or false,
            originName = data.originName,
            costPaid = data.costPaid,
            price = floor(data.price or jd.value or 0),
            quote = string.format("%d颗%s穿绳成串，配%s，%s。", n, loops >= 2 and string.format("绕%d圈", loops) or "珠玉", cordDef.short, data.word or jd.word),
            facts = {
                { "形制", loops >= 2 and string.format("%d圈手串", loops) or "自由手串" },
                { "颗数", string.format("%d 颗", n) },
                { "绳结", cordDef.short or "弹力线" },
                { "格局", data.word or jd.word or "雅致混搭" },
            },
        }
    end
    if data.kind == "multi" then
        local seats, n = MultiData.DecodeSeats(data.seats)
        local mf, ev = meleeFact(seats, n)
        local g = Judge.GRADES[data.grade or (outcome and outcome.grade) or 2] or Judge.GRADES[2]
        local mDef = Species.METALS[data.metal or "gold"] or Species.METALS.gold
        local stoneWord = ev.nSpecies > 1 and "彩宝" or (MultiData.SHORT[ev.dom or "diamond"] or "")
        local styleDef = MultiData.StyleDef(data.product)
        local accDef = MultiData.AccessoryDef(data.accessory)
        return {
            title = data.name or styleDef.name,
            seal = g.seal,
            gradeName = g.name,
            unique = false,
            originName = data.originName,
            costPaid = data.costPaid,
            price = floor(data.price or (outcome and outcome.value) or 0),
            quote = string.format("%s颗%s%s相映，%s，%s。", cnCount(n), stoneWord, accDef and ("配" .. accDef.short) or "相连", data.word or ev.word, data.craftWord or "细镶"),
            facts = {
                { "配石", mf },
                { "配色", data.word or ev.word },
                { "镶工", data.craftWord or MultiData.CraftWord(data.craft or 0.8) },
                { "金料", accDef and (mDef.name .. "·" .. accDef.short) or mDef.name },
            },
        }
    end
    if data.kind == "jade" then
        local stone = data.stone or "jade"
        local out = outcome or Judge.JudgeJade({
            stone = stone,
            zhong = data.zhong or 0.72,
            hue = data.hue or "green",
            green = data.green or 0.75,
            cotton = data.cotton or 0.08,
            dirt = data.dirt or 0,
            moss = data.moss or 0,
            cracked = data.cracked or false,
            crackCount = data.crackCount or (data.cracked and 1 or 0),
            majorCracks = data.majorCracks,
            minorCracks = data.minorCracks,
            phenom = data.phenom,
            polish = data.polish or 0.94,
            shape = data.shape or 1.0,
            product = data.product or "buckle",
            metal = data.metal,
            treat = data.treat,
        })
        local g = Judge.GRADES[data.grade or out.grade] or Judge.GRADES[2]
        local w = out.words or {}
        if data.product == "carving" then
            local def = CarveData.DESIGNS[data.design or "leaf"] or CarveData.DESIGNS.leaf
            local cq = data.carveQ or 0.7
            return {
                title = data.name or (JadeData.StoneName(stone) .. def.name),
                seal = (data.unique or out.unique) and "孤" or g.seal,
                gradeName = g.name,
                unique = data.unique or out.unique or false,
                phenomName = data.phenomName or out.phenomName,
                originName = data.originName,
                costPaid = data.costPaid,
                price = floor(data.price or out.value or 0),
                quote = out.text or (def.name .. "，" .. (data.qiaoseWord or "色随形走") .. "。"),
                facts = {
                    { stone == "jade" and "种水" or "地子", w.zhong or JadeData.ZhongWord(data.zhong or 0.7, stone) },
                    { "俏色", data.qiaoseWord or w.qiaose or CarveData.QiaoseWord(data.qiaose or 0.4) },
                    { "雕工", data.carveWord or w.carve or (cq > 0.9 and "精工" or (cq > 0.75 and "细工" or "中工")) },
                    { "净度", w.clean or (data.cracked and "有裂" or "少棉") },
                },
            }
        end
        return {
            title = data.name or (JadeData.StoneName(stone) .. "成件"),
            seal = (data.unique or out.unique) and "孤" or g.seal,
            gradeName = g.name,
            unique = data.unique or out.unique or false,
            phenomName = data.phenomName or out.phenomName,
            originName = data.originName,
            costPaid = data.costPaid,
            price = floor(data.price or out.value or 0),
            quote = out.text or "质地温润，形制端庄。",
            facts = {
                { stone == "jade" and "种水" or "地子", w.zhong or JadeData.ZhongWord(data.zhong or 0.7, stone) },
                { "色相", w.color or JadeData.ColorWord(data.hue or "green", data.green or 0.7, stone) },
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
            phenom = data.phenom or data.rare,
            crackInside = data.crackInside,
            crackSevere = data.crackSevere,
            tierErr = data.tierErr,
            polish = data.polish or 0.95,
            carat = data.carat or data.ct or 1.2,
            cut = data.cut or "round",
            kind = data.mount or "ring",
            metal = data.metal or "gold",
            treat = data.treat,
        })
        local g = Judge.GRADES[data.grade or out.grade] or Judge.GRADES[2]
        local w = out.words or {}
        local sp = Species.SPECIES[data.species or "sapphire"]
        if type(data.halo) == "table" then
            local seats, n = MultiData.DecodeSeats(data.halo.seats)
            local mf = meleeFact(seats, n)
            return {
                title = data.name or ((sp and sp.name or "") .. "光环戒"),
                seal = (data.unique or out.unique) and "孤" or g.seal,
                gradeName = g.name,
                unique = data.unique or out.unique or false,
                phenomName = data.phenomName or out.phenomName,
                originName = data.originName,
                costPaid = data.costPaid,
                price = floor(data.price or out.value or 0),
                quote = string.format("%s居中，%s颗配石围成光环，%s。", sp and sp.name or "主石", cnCount(n), data.halo.pairWord or data.halo.word or "一色满镶"),
                facts = {
                    { "色彩", w.color or "鲜明" },
                    { "重量", string.format("%.2fct", data.carat or data.ct or 1.2) },
                    { "配石", mf },
                    { "镶工", data.halo.craftWord or "细镶" },
                },
            }
        end
        return {
            title = data.name or ((sp and sp.name or "") .. "珠宝"),
            seal = (data.unique or out.unique) and "孤" or g.seal,
            gradeName = g.name,
            unique = data.unique or out.unique or false,
            phenomName = data.phenomName or out.phenomName,
            originName = data.originName,
            costPaid = data.costPaid,
            price = floor(data.price or out.value or 0),
            quote = out.text or "火彩明亮，镶口严密。",
            facts = {
                { "色彩", w.color or "鲜明" },
                { "净度", w.clarity or "VVS" },
                { "重量", string.format("%.2fct", data.carat or data.ct or 1.2) },
                { "切抛", (w.cut or "很好") .. "/" .. (w.polish or "很好") },
            },
        }
    end
end

return M