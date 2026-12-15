-- 矿洞 3D 光学特效（洞壁瞬闪点光 + 加法星芒贴图池 + 柔光波纹）、高质感 PBR 奇遇物件与电影感丝带横幅
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")
local RockMat = require("Rock/RockMat")
local Rough = require("Gem/Rough")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local JadeMat = require("Jade/JadeMat")
local Field = require("Rock/Field")
local Audio = require("Core/Audio")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.sqrt, math.pi

local function makeHaloSphere(parent, rad, rgb)
    local haloMat = Gfx.MatAlpha(rgb, 0.0, 1.0)
    haloMat:SetShaderParameter("MatEmissiveColor", Variant(Color(0, 0, 0)))
    local halo = parent:CreateChild("Halo")
    halo.scale = Vector3(rad, rad, rad)
    local hcg = halo:CreateComponent("CustomGeometry")
    hcg.castShadows = false
    hcg:SetNumGeometries(1)
    hcg:BeginGeometry(0, TRIANGLE_LIST)
    for i = 0, 7 do
        local phi0, phi1 = (i / 8) * PI, ((i + 1) / 8) * PI
        for j = 0, 11 do
            local th0, th1 = (j / 12) * PI * 2, ((j + 1) / 12) * PI * 2
            local function spPt(ph, th)
                return Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th))
            end
            local a, b, c2, d2 = spPt(phi0, th0), spPt(phi1, th0), spPt(phi0, th1), spPt(phi1, th1)
            hcg:DefineVertex(a); hcg:DefineNormal(a)
            hcg:DefineVertex(b); hcg:DefineNormal(b)
            hcg:DefineVertex(c2); hcg:DefineNormal(c2)
            hcg:DefineVertex(c2); hcg:DefineNormal(c2)
            hcg:DefineVertex(b); hcg:DefineNormal(b)
            hcg:DefineVertex(d2); hcg:DefineNormal(d2)
        end
    end
    hcg:Commit()
    hcg:SetMaterial(haloMat)
    halo:SetEnabled(false)
    return halo, haloMat
end

---@param cg CustomGeometry
---@param a Vector3
---@param b Vector3
---@param c Vector3
---@param cen Vector3
local function pushFacetTri(cg, a, b, c, cen, colC)
    local e1 = b - a
    local e2 = c - a
    ---@type Vector3
    local n = e1:CrossProduct(e2)
    if n:LengthSquared() < 1e-12 then return end
    n = n.normalized
    local triCen = (a + b + c) * (1.0 / 3.0)
    if n:DotProduct(triCen - cen) < 0 then
        b, c = c, b
        n = -n
    end
    cg:DefineVertex(a); cg:DefineNormal(n); if colC then cg:DefineColor(colC) end
    cg:DefineVertex(b); cg:DefineNormal(n); if colC then cg:DefineColor(colC) end
    cg:DefineVertex(c); cg:DefineNormal(n); if colC then cg:DefineColor(colC) end
end

local function buildFacetedLump(parent, name, r, mat, seed, ax, ay, az)
    local n = parent:CreateChild(name)
    local cg = n:CreateComponent("CustomGeometry")
    cg.castShadows = false
    local segU, segV = 10, 7
    local verts = {}
    for i = 0, segV do
        local phi = (i / segV) * PI
        verts[i] = {}
        for j = 0, segU do
            local th = (j / segU) * PI * 2
            local dx, dy, dz = sin(phi) * cos(th), cos(phi), sin(phi) * sin(th)
            local k = 1.0 + 0.22 * Field.Fbm(dx * 2.2, dy * 2.2, dz * 2.2, 2, seed % 97)
            verts[i][j] = Vector3(dx * ax * r * k, dy * ay * r * k, dz * az * r * k)
        end
    end
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local zero = Vector3(0, 0, 0)
    for i = 0, segV - 1 do
        for j = 0, segU - 1 do
            local p00, p10, p01, p11 = verts[i][j], verts[i + 1][j], verts[i][j + 1], verts[i + 1][j + 1]
            pushFacetTri(cg, p00, p10, p01, zero)
            pushFacetTri(cg, p01, p10, p11, zero)
        end
    end
    cg:Commit()
    cg:SetMaterial(mat)
    return n
end

local function addCrystalTip(parent, dir, pos, tr, bodyH, peakH, mat, rotDeg)
    local tip = parent:CreateChild("Tip")
    tip.position = pos
    local q = Quaternion()
    q:FromRotationTo(Vector3(0, 1, 0), dir.normalized)
    tip.rotation = q * Quaternion(rotDeg[1] or 0, rotDeg[2] or 0, rotDeg[3] or 0)
    local cg = tip:CreateComponent("CustomGeometry")
    cg.castShadows = false
    local apex = Vector3(0, peakH, 0)
    local bot, top = {}, {}
    for s = 0, 5 do
        local ang = (s / 6) * PI * 2
        local cx, cz = cos(ang) * tr, sin(ang) * tr
        bot[s] = Vector3(cx * 1.1, 0, cz * 1.1)
        top[s] = Vector3(cx, bodyH, cz)
    end
    local cen = Vector3(0, bodyH * 0.4, 0)
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for s = 0, 5 do
        local sn = (s + 1) % 6
        pushFacetTri(cg, bot[s], top[s], top[sn], cen)
        pushFacetTri(cg, bot[s], top[sn], bot[sn], cen)
        pushFacetTri(cg, top[s], apex, top[sn], cen)
    end
    cg:Commit()
    cg:SetMaterial(mat)
    return tip
end

-- 生成简化多面体矿瘤（翡翠圆砾 / 宝石皮壳 + 露尖晶粒 + 珍品岩缝渗光）
function M.BuildNoduleMesh(parent, nd)
    local grp = parent:CreateChild("Nodule")
    grp.position = nd.pos
    local rough = nd.rough
    Pack.InitRoughShape(rough)
    local sh = Pack.Shape3D(rough.shapeId)
    local isJade = rough.kind == "jade"

    local cg = grp:CreateComponent("CustomGeometry")
    local segU, segV = 16, 12
    ---@type Vector3[][]
    local verts = {}
    local col = isJade and { 1, 1, 1 } or Rough.RindColor(rough)
    if not isJade then
        col = { min(1.0, col[1] * 1.32), min(1.0, col[2] * 1.32), min(1.0, col[3] * 1.32) }
    end

    local seedMod = rough.seed % 97
    local baseR = 0.42
    for i = 0, segV do
        local phi = (i / segV) * PI
        verts[i] = {}
        for j = 0, segU do
            local theta = (j / segU) * PI * 2
            local dx = sin(phi) * cos(theta)
            local dy = cos(phi)
            local dz = sin(phi) * sin(theta)
            local k = isJade and (1 + 0.09 * Field.Fbm(dx * 1.6, dy * 1.6, dz * 1.6, 2, seedMod))
                or (1 + 0.14 * Field.Fbm(dx * 2.1, dy * 2.1, dz * 2.1, 3, seedMod))
            if sh.notch then
                k = max(0.32, k - Pack.CornerNotch(dx, dy) * 0.92)
            end
            verts[i][j] = Vector3(dx * sh.ax * baseR * k, dy * sh.ay * baseR * k, dz * sh.az * baseR * k)
        end
    end

    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local colC = isJade and Color(1.0, 1.0, 1.0, 0.0) or Color(col[1], col[2], col[3], 1.0)
    for i = 0, segV - 1 do
        for j = 0, segU - 1 do
            local p00, p10, p01, p11 = verts[i][j], verts[i + 1][j], verts[i][j + 1], verts[i + 1][j + 1]
            local n = (p00 + p10 + p01).normalized
            local cpx = (p10.y - p00.y) * (p01.z - p00.z) - (p10.z - p00.z) * (p01.y - p00.y)
            local cpy = (p10.z - p00.z) * (p01.x - p00.x) - (p10.x - p00.x) * (p01.z - p00.z)
            local cpz = (p10.x - p00.x) * (p01.y - p00.y) - (p10.y - p00.y) * (p01.x - p00.x)
            if cpx * n.x + cpy * n.y + cpz * n.z >= 0 then
                cg:DefineVertex(p00); cg:DefineNormal(p00.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p10); cg:DefineNormal(p10.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p01); cg:DefineNormal(p01.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p01); cg:DefineNormal(p01.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p10); cg:DefineNormal(p10.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p11); cg:DefineNormal(p11.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
            else
                cg:DefineVertex(p00); cg:DefineNormal(p00.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p01); cg:DefineNormal(p01.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p10); cg:DefineNormal(p10.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p01); cg:DefineNormal(p01.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p11); cg:DefineNormal(p11.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
                cg:DefineVertex(p10); cg:DefineNormal(p10.normalized); cg:DefineColor(colC); cg:DefineTexCoord(Vector2(0.1, 0))
            end
        end
    end
    cg:Commit()

    local haloRgb = nd.meta and nd.meta.glowRgb or (isJade and { 0.65, 0.88, 0.69 } or { 0.90, 0.79, 0.58 })
    local halo, haloMat = makeHaloSphere(grp, 0.435, haloRgb)
    halo.scale = Vector3(sh.ax * 0.435, sh.ay * 0.435, sh.az * 0.435)
    nd.halo = halo
    nd.haloMat = haloMat
    nd.haloRgb = haloRgb

    if nd.meta and nd.meta.tier >= 1 then
        nd.seep, nd.seepMat = M.BuildSeepGlow(parent, nd.pos, nd.r, nd.meta.glowRgb)
    end

    if isJade then
        cg:SetMaterial(JadeMat.BoulderMaterial(rough))
    else
        local rm = RockMat.Create({ scale = 8.0, bump = 0.25, rough = 0.58, sparkle = 1.6 })
        cg:SetMaterial(rm.opaque)
        local sp = Species.SPECIES[rough.species]
        local tipMat = Gfx.MatPBR(sp.tint, 0.05, 0.08)
        tipMat:SetShaderParameter("MatEmissiveColor", Variant(Color(sp.tint[1] * 0.30, sp.tint[2] * 0.30, sp.tint[3] * 0.30)))
        local cnt = 3 + (rough.seed % 3)
        for k = 1, cnt do
            local tip = grp:CreateChild("Tip" .. k)
            local tx = sin(k * 2.4 + rough.seed) * 0.68
            local ty = cos(k * 1.7 + rough.seed * 0.13) * 0.58
            if sh.notch and tx > 0.1 and ty > 0.1 then tx = -tx end
            local dir = Vector3(tx, ty, -0.78).normalized
            tip.position = Vector3(dir.x * sh.ax, dir.y * sh.ay, dir.z * sh.az) * (baseR * 0.72)
            local q = Quaternion()
            q:FromRotationTo(Vector3(0, 1, 0), dir)
            tip.rotation = q * Quaternion(((k % 3) - 1) * 10, k * 37, ((k % 2) * 2 - 1) * 8)

            local tcg = tip:CreateComponent("CustomGeometry")
            local tr = nd.r * (0.11 + 0.035 * (k % 2))
            local bodyH = tr * 1.55
            local peakH = bodyH + tr * 1.05
            local apex = Vector3(0, peakH, 0)
            local bot, top = {}, {}
            for s = 0, 5 do
                local ang = (s / 6) * PI * 2
                local cx, cz = cos(ang) * tr, sin(ang) * tr
                bot[s] = Vector3(cx * 1.08, 0, cz * 1.08)
                top[s] = Vector3(cx, bodyH, cz)
            end
            tcg:SetNumGeometries(1)
            tcg:BeginGeometry(0, TRIANGLE_LIST)
            ---@param a Vector3
            ---@param b Vector3
            ---@param c Vector3
            local function pushTri(a, b, c)
                local e1, e2 = b - a, c - a
                ---@type Vector3
                local n = e1:CrossProduct(e2)
                if n:LengthSquared() < 1e-12 then return end
                n = n.normalized
                local cen = (a + b + c) * (1.0 / 3.0)
                if n:DotProduct(cen - Vector3(0, bodyH * 0.35, 0)) < 0 then
                    b, c = c, b
                    n = -n
                end
                tcg:DefineVertex(a); tcg:DefineNormal(n)
                tcg:DefineVertex(b); tcg:DefineNormal(n)
                tcg:DefineVertex(c); tcg:DefineNormal(n)
            end
            for s = 0, 5 do
                local sn = (s + 1) % 6
                pushTri(bot[s], top[s], top[sn])
                pushTri(bot[s], top[sn], bot[sn])
                pushTri(top[s], apex, top[sn])
            end
            tcg:Commit()
            tcg:SetMaterial(tipMat)
        end
    end
    cg.castShadows = false
    return grp
end

-- 岩缝渗光：高阶矿瘤/晶洞将露未露时极柔和呼吸微光
function M.BuildSeepGlow(parent, pos, r, rgb)
    local node = parent:CreateChild("SeepGlow")
    node.position = pos + Vector3(0, 0, -r * 0.22)
    node.scale = Vector3(r * 1.32, r * 1.32, r * 1.32)
    local mat = Gfx.MatAlpha(rgb, 0.0, 1.0)
    mat:SetShaderParameter("MatEmissiveColor", Variant(Color(0, 0, 0)))
    local cg = node:CreateComponent("CustomGeometry")
    cg.castShadows = false
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for i = 0, 6 do
        local phi0, phi1 = (i / 7) * PI, ((i + 1) / 7) * PI
        for j = 0, 9 do
            local th0, th1 = (j / 10) * PI * 2, ((j + 1) / 10) * PI * 2
            local function spPt(ph, th)
                return Vector3(sin(ph) * cos(th), cos(ph), sin(ph) * sin(th))
            end
            local a, b, c2, d2 = spPt(phi0, th0), spPt(phi1, th0), spPt(phi0, th1), spPt(phi1, th1)
            cg:DefineVertex(a); cg:DefineNormal(a)
            cg:DefineVertex(b); cg:DefineNormal(b)
            cg:DefineVertex(c2); cg:DefineNormal(c2)
            cg:DefineVertex(c2); cg:DefineNormal(c2)
            cg:DefineVertex(b); cg:DefineNormal(b)
            cg:DefineVertex(d2); cg:DefineNormal(d2)
        end
    end
    cg:Commit()
    cg:SetMaterial(mat)
    node:SetEnabled(false)
    return node, mat
end

-- 1. 原生自然金矿（高反射精炼自然金块）
function M.BuildGoldNugget(parent, pos, seed)
    local grp = parent:CreateChild("SpecGold")
    grp.position = pos
    local mat = Gfx.MatMetal({ 1.0, 0.80, 0.22 }, 0.14, { envI = 2.6 })
    buildFacetedLump(grp, "GoldBody", 0.29, mat, seed, 1.15, 0.86, 0.92)
    local halo, haloMat = makeHaloSphere(grp, 0.30, { 0.98, 0.82, 0.34 })
    return { node = grp, halo = halo, haloMat = haloMat, glowRgb = { 0.98, 0.82, 0.34 } }
end

-- 1b. 原生自然银矿（冷冽镜面纯银矿簇）
function M.BuildSilverOre(parent, pos, seed)
    local grp = parent:CreateChild("SpecSilver")
    grp.position = pos
    local mat = Gfx.MatMetal({ 0.94, 0.96, 1.0 }, 0.12, { envI = 2.8 })
    buildFacetedLump(grp, "SilverBody", 0.28, mat, seed + 17, 1.08, 0.94, 0.88)
    local halo, haloMat = makeHaloSphere(grp, 0.30, { 0.80, 0.88, 1.0 })
    return { node = grp, halo = halo, haloMat = haloMat, glowRgb = { 0.80, 0.88, 1.0 } }
end

-- 2. 矿工灯油补给壶（翡翠绿琉璃油瓶 + 复古黄铜盖，与狗头金鲜明区分）
function M.BuildSupplyFlask(parent, pos, _)
    local grp = parent:CreateChild("SpecSupply")
    grp.position = pos
    grp.rotation = Quaternion(0, 0, 12)
    local oilGlass = Gfx.MatPBR({ 0.16, 0.76, 0.54 }, 0.14, 0.06)
    oilGlass:SetShaderParameter("MatEmissiveColor", Variant(Color(0.08, 0.34, 0.22)))
    local brass = Gfx.MatMetal({ 0.86, 0.66, 0.28 }, 0.18, { envI = 2.0 })
    local body = grp:CreateChild("FlaskBody")
    local mdl = cache:GetResource("Model", "Models/Cylinder.mdl")
    if mdl then
        local bm = body:CreateComponent("StaticModel")
        bm.model = mdl
        bm.castShadows = false
        bm:SetMaterial(oilGlass)
        body.scale = Vector3(0.30, 0.28, 0.30)
        local cap = grp:CreateChild("FlaskCap")
        cap.position = Vector3(0, 0.18, 0)
        cap.scale = Vector3(0.17, 0.11, 0.17)
        local cm = cap:CreateComponent("StaticModel")
        cm.model = mdl
        cm.castShadows = false
        cm:SetMaterial(brass)
    else
        buildFacetedLump(grp, "FlaskFallback", 0.22, oilGlass, 17, 0.9, 1.1, 0.9)
    end
    local halo, haloMat = makeHaloSphere(grp, 0.32, { 0.32, 0.90, 0.68 })
    return { node = grp, halo = halo, haloMat = haloMat, glowRgb = { 0.32, 0.90, 0.68 } }
end

-- 3. 震岩火石（深黑曜赤脉火晶，强折面光泽）
function M.BuildBlastCrystal(parent, pos, seed)
    local grp = parent:CreateChild("SpecBlast")
    grp.position = pos
    local mat = Gfx.MatPBR({ 0.56, 0.16, 0.10 }, 0.16, 0.08)
    mat:SetShaderParameter("MatEmissiveColor", Variant(Color(0.88, 0.24, 0.06)))
    for k = 1, 5 do
        local ang = (k / 5) * PI * 2 + seed * 0.2
        local dir = Vector3(cos(ang) * 0.55, sin(ang) * 0.55, -0.75).normalized
        addCrystalTip(grp, dir, dir * 0.06, 0.085, 0.19, 0.32, mat, { (k % 3) * 8, k * 33, 0 })
    end
    local halo, haloMat = makeHaloSphere(grp, 0.28, { 1.0, 0.44, 0.18 })
    return { node = grp, halo = halo, haloMat = haloMat, glowRgb = { 1.0, 0.44, 0.18 } }
end

-- 3b. 矿壁额外古件奇物（DIY古金/珍珠配件 + 镇店古玩奇物）
function M.BuildExtraFindMesh(parent, pos, findDef, seed)
    local grp = parent:CreateChild("SpecArtifact")
    grp.position = pos
    local rgb = (findDef and findDef.glow) or { 1.0, 0.82, 0.34 }
    if findDef and findDef.cat == "curio" then
        local cMat = Gfx.MatPBR(rgb, 0.10, 0.08)
        cMat:SetShaderParameter("MatEmissiveColor", Variant(Color(rgb[1] * 0.34, rgb[2] * 0.34, rgb[3] * 0.34)))
        buildFacetedLump(grp, "CurioCore", 0.25, cMat, (seed or 17) + 3, 1.05, 1.18, 0.84)
        for k = 1, 3 do
            local ang = (k / 3) * PI * 2
            local dir = Vector3(cos(ang) * 0.5, sin(ang) * 0.5, -0.82).normalized
            addCrystalTip(grp, dir, dir * 0.08, 0.06, 0.14, 0.24, cMat, { 0, k * 41, 0 })
        end
    else
        local mMat = Gfx.MatMetal(rgb, 0.14, { envI = 2.4 })
        buildFacetedLump(grp, "AccessoryCore", 0.23, mMat, (seed or 17) + 9, 1.12, 0.92, 0.72)
    end
    local halo, haloMat = makeHaloSphere(grp, 0.31, rgb)
    local seep, seepMat = M.BuildSeepGlow(parent, pos, 0.32, rgb)
    return { node = grp, halo = halo, haloMat = haloMat, seep = seep, seepMat = seepMat, glowRgb = rgb }
end

-- 4. 隐藏晶洞（玄武岩壳 + 低自发光高精 PBR 六方晶簇，保留明暗折面质感）
function M.BuildGeodeCluster(parent, pos, rgb, seed)
    local grp = parent:CreateChild("SpecGeode")
    grp.position = pos
    local shellMat = Gfx.MatPBR({ 0.28, 0.26, 0.28 }, 0.86, 0.0)
    buildFacetedLump(grp, "GeodeShell", 0.34, shellMat, seed + 13, 1.12, 1.06, 0.72)
    local cryMat = Gfx.MatPBR(rgb, 0.04, 0.10)
    cryMat:SetShaderParameter("MatEmissiveColor", Variant(Color(rgb[1] * 0.28, rgb[2] * 0.28, rgb[3] * 0.28)))
    for k = 1, 7 do
        local ang = (k / 7) * PI * 2 + (seed % 11) * 0.3
        local tilt = (k == 1) and 0.12 or 0.58
        local dir = Vector3(cos(ang) * tilt, sin(ang) * tilt, -0.82).normalized
        addCrystalTip(grp, dir, dir * 0.14, 0.075 + (k % 2) * 0.02, 0.20, 0.34 + (k % 3) * 0.05, cryMat, { 0, k * 29, 0 })
    end
    local halo, haloMat = makeHaloSphere(grp, 0.36, rgb)
    local seep, seepMat = M.BuildSeepGlow(parent, pos, 0.42, rgb)
    return {
        node = grp,
        halo = halo,
        haloMat = haloMat,
        seep = seep,
        seepMat = seepMat,
        glowRgb = rgb,
    }
end

-- 5. 深层暗道裂隙
function M.BuildDescentCrack(parent, pos)
    local grp = parent:CreateChild("SpecCrack")
    grp.position = pos
    local voidMat = Gfx.MatUnlit({ 0.02, 0.03, 0.04 })
    local rimMat = Gfx.MatPBR({ 0.52, 0.64, 0.42 }, 0.22, 0.35)
    rimMat:SetShaderParameter("MatEmissiveColor", Variant(Color(0.22, 0.42, 0.28)))
    buildFacetedLump(grp, "CrackVoid", 0.32, voidMat, 41, 1.25, 0.92, 0.45)
    for k = 1, 4 do
        local ang = (k / 4) * PI * 2 + 0.4
        local dir = Vector3(cos(ang) * 0.75, sin(ang) * 0.55, -0.5).normalized
        addCrystalTip(grp, dir, Vector3(cos(ang) * 0.24, sin(ang) * 0.18, -0.08), 0.05, 0.12, 0.20, rimMat, { 0, k * 40, 0 })
    end
    local halo, haloMat = makeHaloSphere(grp, 0.34, { 0.42, 0.88, 0.60 })
    return { node = grp, halo = halo, haloMat = haloMat, glowRgb = { 0.42, 0.88, 0.60 } }
end

-- ---------------------------------------------------------------------------
-- 3D 洞壁瞬闪点光源 + 加法光学星芒/柔光波纹池（零 2D 线框圈）
-- ---------------------------------------------------------------------------
local LightFx = {}
LightFx.__index = LightFx

local function makeAdditivePool(parent, name, tex, maxN)
    local node = parent:CreateChild(name)
    local cg = node:CreateComponent("CustomGeometry")
    cg:SetDynamic(true)
    local mat = Material:new()
    local tech = Gfx.Tech("Techniques/DiffAddAlpha.xml") or Gfx.Tech("Techniques/DiffUnlitAlpha.xml")
    if tech then mat:SetTechnique(0, tech) end
    if tex then mat:SetTexture(TU_DIFFUSE, tex) end
    mat:SetShaderParameter("MatDiffColor", Variant(Color(1.0, 1.0, 1.0, 1.0)))
    local items = {}
    for i = 1, maxN do
        items[i] = {
            px = 0, py = 0, pz = 0,
            vx = 0, vy = 0, vz = 0,
            rot = 0, vrot = 0,
            sz0 = 0.5, sz1 = 1.0,
            a0 = 0.8, r = 1, g = 1, b = 1,
            life = 0, maxLife = 1,
        }
    end
    return { node = node, cg = cg, mat = mat, items = items, max = maxN, next = 1, dirty = false }
end

local function emitPoolQuad(pool, px, py, pz, vx, vy, vz, sz0, sz1, a0, rgb, life, rot, vrot)
    local it = pool.items[pool.next]
    pool.next = (pool.next % pool.max) + 1
    it.px, it.py, it.pz = px, py, pz
    it.vx, it.vy, it.vz = vx or 0, vy or 0, vz or 0
    it.sz0, it.sz1 = sz0, sz1
    it.a0 = a0
    it.r, it.g, it.b = min(1, rgb[1]), min(1, rgb[2]), min(1, rgb[3])
    it.life, it.maxLife = life, max(0.05, life)
    it.rot, it.vrot = rot or 0, vrot or 0
    pool.dirty = true
end

local function updatePool(pool, dt, rx, ry, rz, ux, uy, uz, isRing)
    local items = pool.items
    local anyAlive = false
    for i = 1, pool.max do
        local it = items[i]
        if it.life > 0 then
            it.life = it.life - dt
            if it.life > 0 then
                anyAlive = true
                it.px = it.px + it.vx * dt
                it.py = it.py + it.vy * dt
                it.pz = it.pz + it.vz * dt
                local k = max(0, 1.0 - dt * 2.2)
                it.vx, it.vy, it.vz = it.vx * k, it.vy * k, it.vz * k
                it.rot = it.rot + it.vrot * dt
            end
        end
    end
    if not anyAlive and not pool.dirty then
        return
    end
    local cg = pool.cg
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local count = 0
    for i = 1, pool.max do
        local it = items[i]
        if it.life > 0 then
            count = count + 1
            local p = 1.0 - (it.life / it.maxLife)
            local fade
            if isRing then
                fade = (1.0 - p) ^ 1.5
            else
                fade = min(1.0, p / 0.14) * ((1.0 - p) ^ 1.35)
            end
            local ease = 1.0 - (1.0 - p) ^ 2
            local halfSz = (it.sz0 + (it.sz1 - it.sz0) * ease) * 0.5
            local a = it.a0 * fade
            local cr, sr = cos(it.rot) * halfSz, sin(it.rot) * halfSz
            local axx, axy, axz = rx * cr + ux * sr, ry * cr + uy * sr, rz * cr + uz * sr
            local ayx, ayy, ayz = ux * cr - rx * sr, uy * cr - ry * sr, uz * cr - rz * sr
            local c4 = Color(it.r, it.g, it.b, a)

            local p0 = Vector3(it.px - axx - ayx, it.py - axy - ayy, it.pz - axz - ayz)
            local p1 = Vector3(it.px + axx - ayx, it.py + axy - ayy, it.pz + axz - ayz)
            local p2 = Vector3(it.px + axx + ayx, it.py + axy + ayy, it.pz + axz + ayz)
            local p3 = Vector3(it.px - axx + ayx, it.py - axy + ayy, it.pz - axz + ayz)

            cg:DefineVertex(p0); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(0, 1))
            cg:DefineVertex(p1); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(1, 1))
            cg:DefineVertex(p2); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(1, 0))
            cg:DefineVertex(p0); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(0, 1))
            cg:DefineVertex(p2); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(1, 0))
            cg:DefineVertex(p3); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(0, 0))
        end
    end
    cg:Commit()
    if count > 0 then cg:SetMaterial(pool.mat) end
    pool.dirty = anyAlive
end

function M.NewLightFx(parent)
    local root = (parent or Gfx.scene):CreateChild("MineLightFx")
    local lights = {}
    for i = 1, 3 do
        local ln = root:CreateChild("FlashLight" .. i)
        local lt = ln:CreateComponent("Light")
        lt.lightType = LIGHT_POINT
        lt.castShadows = false
        lt.brightness = 0
        ln:SetEnabled(false)
        lights[i] = { node = ln, light = lt, life = 0, dur = 0.5, peak = 8.0 }
    end
    return setmetatable({
        root = root,
        lights = lights,
        lightIdx = 1,
        flares = makeAdditivePool(root, "FlarePool", Tex.StarFlare(), 24),
        rings = makeAdditivePool(root, "RingPool", Tex.GlowRing(), 8),
    }, LightFx)
end

function LightFx:Flash(worldPos, rgb, peakBrightness, range, dur)
    if not worldPos then return end
    rgb = rgb or { 1.0, 0.85, 0.50 }
    for _, other in ipairs(self.lights) do
        if other.life > 0 then
            other.peak = other.peak * 0.52
        end
    end
    local slot = self.lights[self.lightIdx]
    self.lightIdx = (self.lightIdx % #self.lights) + 1
    slot.node.position = Vector3(worldPos.x, worldPos.y, min(worldPos.z - 0.55, -1.20))
    slot.light.color = Color(min(1, rgb[1]), min(1, rgb[2]), min(1, rgb[3]))
    slot.light.range = range or 3.6
    slot.peak = peakBrightness or 3.4
    slot.dur = max(0.08, dur or 0.45)
    slot.life = slot.dur
    slot.light.brightness = slot.peak
    slot.node:SetEnabled(true)
end

function LightFx:Burst(worldPos, rgb, isEpic)
    if not worldPos then return end
    rgb = rgb or { 0.96, 0.80, 0.42 }
    self:Flash(worldPos, rgb, isEpic and 5.2 or 3.2, isEpic and 4.4 or 3.4, isEpic and 0.65 or 0.44)

    -- 前移至洞壁前端之前，杜绝与凹坑体素深度裁切出硬直边
    local fp = Vector3(worldPos.x, worldPos.y, min(worldPos.z - 0.72, -1.36))
    emitPoolQuad(
        self.flares,
        fp.x, fp.y, fp.z, 0, 0, 0,
        isEpic and 0.40 or 0.30,
        isEpic and 1.32 or 0.92,
        isEpic and 0.78 or 0.66,
        rgb,
        isEpic and 0.74 or 0.52,
        (math.random() - 0.5) * 0.3,
        isEpic and 0.28 or 0.20
    )
    if isEpic then
        emitPoolQuad(
            self.flares,
            fp.x, fp.y, fp.z - 0.03, 0, 0, 0,
            0.24, 0.86, 0.72, { 1.0, 0.98, 0.92 },
            0.50, 0.785, -0.32
        )
    end

    local nGlints = isEpic and 7 or 4
    for k = 1, nGlints do
        local ang = (k / nGlints) * PI * 2 + math.random() * 0.5
        local spd = (isEpic and 1.10 or 0.80) * (0.6 + math.random() * 0.7)
        emitPoolQuad(
            self.flares,
            fp.x + cos(ang) * 0.08, fp.y + sin(ang) * 0.08, fp.z - 0.02,
            cos(ang) * spd, sin(ang) * spd, -0.10,
            0.16, isEpic and 0.46 or 0.34,
            0.74,
            k % 2 == 0 and { 1.0, 0.96, 0.86 } or rgb,
            0.44 + math.random() * 0.22,
            math.random() * PI, (math.random() - 0.5) * 1.4
        )
    end

    emitPoolQuad(
        self.rings,
        fp.x, fp.y, fp.z + 0.02, 0, 0, 0,
        0.30, isEpic and 1.48 or 1.08,
        isEpic and 0.16 or 0.11,
        rgb,
        isEpic and 0.55 or 0.40,
        0, 0
    )
end

function LightFx:MiniGlint(worldPos, rgb, scale)
    if not worldPos then return end
    scale = scale or 1.0
    rgb = rgb or { 1.0, 0.94, 0.80 }
    local gx = worldPos.x + (math.random() - 0.5) * 0.16
    local gy = worldPos.y + (math.random() - 0.5) * 0.16
    local gz = min(worldPos.z - 0.65, -1.34)
    emitPoolQuad(
        self.flares,
        gx, gy, gz, 0, 0, 0,
        0.14 * scale, 0.54 * scale,
        0.68, rgb,
        0.42,
        math.random() * 0.6, 0.45
    )
end

function LightFx:Update(dt)
    for _, slot in ipairs(self.lights) do
        if slot.life > 0 then
            slot.life = slot.life - dt
            if slot.life <= 0 then
                slot.life = 0
                slot.light.brightness = 0
                slot.node:SetEnabled(false)
            else
                local p = slot.life / slot.dur
                slot.light.brightness = slot.peak * (p * p)
            end
        end
    end

    local cn = Gfx.cameraNode
    local rx, ry, rz = 1, 0, 0
    local ux, uy, uz = 0, 1, 0
    if cn then
        local rVec = cn.worldRotation * Vector3(1, 0, 0)
        local uVec = cn.worldRotation * Vector3(0, 1, 0)
        rx, ry, rz = rVec.x, rVec.y, rVec.z
        ux, uy, uz = uVec.x, uVec.y, uVec.z
    end
    updatePool(self.flares, dt, rx, ry, rz, ux, uy, uz, false)
    updatePool(self.rings, dt, rx, ry, rz, ux, uy, uz, true)
end

function LightFx:Reset()
    for _, slot in ipairs(self.lights) do
        slot.life = 0
        slot.light.brightness = 0
        slot.node:SetEnabled(false)
    end
    for _, pool in ipairs({ self.flares, self.rings }) do
        if pool then
            for i = 1, pool.max do
                pool.items[i].life = 0
            end
            pool.dirty = false
            if pool.cg then
                pool.cg:Clear()
                pool.cg:Commit()
            end
        end
    end
end

function LightFx:Destroy()
    if self.root then self.root:Remove() end
    self.root = nil
end

-- ---------------------------------------------------------------------------
-- NanoVG 2D 极简电影感丝带横幅与克制数值飘字（零 2D 圆环/直线）
-- ---------------------------------------------------------------------------
local Overlay = {}
Overlay.__index = Overlay

function M.NewOverlay()
    return setmetatable({
        floats = {},
        banner = nil,
        flashT = 0,
        flashRgb = { 0.95, 0.80, 0.42 },
        descent = nil,
        bagFlies = {},
        diveFlies = {},
        bagPulse = 0,
        bagPopChips = {},
        divePulse = 0,
        pulseClock = 0,
    }, Overlay)
end

function Overlay:SpawnBagFly(worldPos, rough, rgb, delay)
    if not worldPos or not rough then return end
    Pack.InitRoughShape(rough)
    local d = delay or 0
    self.bagFlies[#self.bagFlies + 1] = {
        pos = Vector3(worldPos.x, worldPos.y, worldPos.z),
        rough = rough,
        rgb = rgb or { 1.0, 0.82, 0.42 },
        t = -d,
        dur = 0.72,
        arrived = false,
    }
end

function Overlay:SpawnDiveFly(worldPos, rgb)
    if not worldPos then return end
    self.diveFlies[#self.diveFlies + 1] = {
        pos = Vector3(worldPos.x, worldPos.y, worldPos.z),
        rgb = rgb or { 0.42, 0.88, 0.60 },
        t = 0,
        dur = 0.60,
        arrived = false,
    }
end

function Overlay:SpawnFloat(worldPos, text, color, scale)
    if not worldPos or not text or text == "" then return end
    if #self.floats >= 10 then
        table.remove(self.floats, 1)
    end
    local staggerY = 0
    local n = #self.floats
    if n > 0 and self.floats[n].t < 0.45 then
        staggerY = -24
    end
    self.floats[#self.floats + 1] = {
        pos = Vector3(worldPos.x, worldPos.y, worldPos.z),
        text = text,
        color = color or C.gold,
        scale = scale or 1.0,
        t = 0,
        dur = 0.98,
        dx = (math.random() - 0.5) * 16,
        dy = staggerY,
    }
end

function Overlay:TriggerBanner(seal, title, sub, rgb, isEpic)
    self.banner = {
        seal = seal or "珍",
        title = title or "",
        sub = sub or "",
        rgb = rgb or { 0.92, 0.78, 0.44 },
        isEpic = isEpic and true or false,
        t = 0,
        dur = isEpic and 2.15 or 1.65,
    }
    if isEpic then
        self.flashT = 0.34
        self.flashRgb = rgb or { 0.96, 0.80, 0.40 }
    end
end

function Overlay:StartDescent(floorNum, stratumName, onMid)
    self.descent = {
        floorNum = floor(tonumber(floorNum) or 2),
        stratumName = stratumName or "",
        onMid = onMid,
        didMid = false,
        t = 0,
        dur = 0.48,
    }
end

function Overlay:IsTransitioning()
    return self.descent ~= nil
end

function Overlay:Update(dt)
    for i = #self.floats, 1, -1 do
        local f = self.floats[i]
        f.t = f.t + dt
        if f.t >= f.dur then
            table.remove(self.floats, i)
        end
    end
    if self.banner then
        self.banner.t = self.banner.t + dt
        if self.banner.t >= self.banner.dur then
            self.banner = nil
        end
    end
    if self.flashT > 0 then
        self.flashT = max(0, self.flashT - dt)
    end
    local ds = self.descent
    if ds then
        ds.t = ds.t + dt
        if not ds.didMid and ds.t >= 0.21 then
            ds.didMid = true
            if ds.onMid then ds.onMid() end
        end
        if ds.t >= ds.dur then
            self.descent = nil
        end
    end

    self.pulseClock = (self.pulseClock or 0) + dt
    self.bagPulse = max(0, (self.bagPulse or 0) - dt * 2.2)
    self.divePulse = max(0, (self.divePulse or 0) - dt * 1.4)

    for i = #self.bagFlies, 1, -1 do
        local bf = self.bagFlies[i]
        bf.t = bf.t + dt
        if bf.t >= bf.dur and not bf.arrived then
            bf.arrived = true
            self.bagPulse = 1.0
            self.bagPopChips[#self.bagPopChips + 1] = { t = 0, dur = 0.65, label = "+1 入囊" }
            Audio.Play("sparkle", 0.55)
            table.remove(self.bagFlies, i)
        end
    end

    for i = #self.diveFlies, 1, -1 do
        local df = self.diveFlies[i]
        df.t = df.t + dt
        if df.t >= df.dur and not df.arrived then
            df.arrived = true
            self.divePulse = 1.4
            Audio.Play("sparkle", 0.65)
            table.remove(self.diveFlies, i)
        end
    end

    for i = #self.bagPopChips, 1, -1 do
        local ch = self.bagPopChips[i]
        ch.t = ch.t + dt
        if ch.t >= ch.dur then
            table.remove(self.bagPopChips, i)
        end
    end
end

local SPECIAL_TAG_INFO = {
    gold = { label = "自然金矿", col = { 246, 212, 118, 255 }, w = 56 },
    silver = { label = "自然银矿", col = { 216, 232, 248, 255 }, w = 56 },
    blast = { label = "震岩爆破", col = { 255, 146, 92, 255 }, w = 56 },
    supply = { label = "+8体力", col = { 112, 224, 168, 255 }, w = 48 },
    geode = { label = "爆宝晶洞", col = { 255, 224, 136, 255 }, w = 56 },
    crack = { label = "暗道入口", col = { 112, 232, 176, 255 }, w = 56 },
}

function Overlay:Draw(vg, w, h, opts)
    opts = opts or {}

    -- 0. 已露出特殊机关精简标签（让金矿/爆破/体力/晶洞/暗道/奇物一眼可辨）
    if opts.specials then
        for _, sp in ipairs(opts.specials) do
            if sp.found and not sp.taken then
                local info = SPECIAL_TAG_INFO[sp.kind]
                if not info and sp.kind == "artifact" and sp.findDef then
                    local isCurio = sp.findDef.cat == "curio"
                    info = {
                        label = sp.findDef.name,
                        col = isCurio and { 136, 232, 246, 255 } or { 244, 214, 138, 255 },
                        w = 64,
                    }
                end
                if info then
                    local sx, sy = Kit.WorldToCanvas(sp.pos, w, h)
                    if sx and sy then
                        local pw, ph = info.w, 17
                        local px = max(8, min(w - pw - 8, sx - pw * 0.5))
                        local py = max(58, min(h - 104, sy + 20))
                        Draw.RoundRect(vg, px, py, pw, ph, 8, nvgRGBA(11, 17, 15, 212), nvgRGBA(223, 193, 134, 135), 0.9)
                        Draw.TextFit(vg, px + pw * 0.5, py + ph * 0.5, info.label, pw - 8, 10.5, info.col, "c", "m", "serif", "bold")
                    end
                end
            end
        end
    end
    -- 1. 绝品大货/晶洞全屏柔和边缘高光微闪
    if self.flashT > 0 and nvgRadialGradient and nvgFillPaint then
        local a = (self.flashT / 0.34) ^ 1.4
        local r, g, b = self.flashRgb[1], self.flashRgb[2], self.flashRgb[3]
        local pnt = nvgRadialGradient(
            vg, w * 0.5, h * 0.45, min(w, h) * 0.22, max(w, h) * 0.72,
            nvgRGBA(floor(r * 255), floor(g * 255), floor(b * 255), 0),
            nvgRGBA(floor(r * 255), floor(g * 255), floor(b * 255), floor(68 * a))
        )
        nvgBeginPath(vg)
        nvgRect(vg, 0, 0, w, h)
        nvgFillPaint(vg, pnt)
        nvgFill(vg)
    end

    -- 2. 克制数值飘字（仅 +体力 / +金）
    for _, f in ipairs(self.floats) do
        local sx, sy = Kit.WorldToCanvas(f.pos, w, h)
        if sx and sy then
            local p = f.t / f.dur
            local alpha = p < 0.14 and (p / 0.14) or (p < 0.58 and 1.0 or (1.0 - (p - 0.58) / 0.42))
            local a255 = floor(255 * max(0, min(1, alpha)))
            local lift = p * 38
            local tx = max(68, min(w - 68, sx + f.dx))
            local ty = sy - 14 + (f.dy or 0) - lift
            Draw.Text(vg, tx + 1, ty + 1.2, f.text, 13.5 * f.scale, { 10, 8, 8, 255 }, "c", "m", "serif", "bold", 0.5, a255)
            Draw.Text(vg, tx, ty, f.text, 13.5 * f.scale, f.color, "c", "m", "serif", "bold", 0.5, a255)
        end
    end

    -- 3. 电影感极简金线丝带横幅（y = 132，中段实底保障对比度，两侧翼渐透）
    local bn = self.banner
    if bn then
        local fadeIn = min(1.0, bn.t / 0.09)
        local fadeOut = min(1.0, (bn.dur - bn.t) / 0.30)
        local alpha = max(0, min(1, min(fadeIn, fadeOut)))
        local bw = min(w - 20, 336)
        local bh = 46
        local bx = (w - bw) * 0.5
        local midX = w * 0.5
        local coreW = bw * 0.56
        local wingW = (bw - coreW) * 0.5
        local cL, cR = midX - coreW * 0.5, midX + coreW * 0.5
        local by = 132 - (1.0 - fadeIn) * 5
        local a255 = floor(255 * alpha)
        local bgA = floor(228 * alpha)
        local lineA = floor(195 * alpha)

        nvgBeginPath(vg)
        nvgRect(vg, bx, by, wingW + 0.5, bh)
        nvgFillPaint(vg, nvgLinearGradient(vg, bx, by, cL, by, nvgRGBA(12, 17, 15, 0), nvgRGBA(12, 17, 15, bgA)))
        nvgFill(vg)

        nvgBeginPath(vg)
        nvgRect(vg, cL, by, coreW, bh)
        nvgFillColor(vg, nvgRGBA(12, 17, 15, bgA))
        nvgFill(vg)

        nvgBeginPath(vg)
        nvgRect(vg, cR - 0.5, by, wingW + 0.5, bh)
        nvgFillPaint(vg, nvgLinearGradient(vg, cR, by, bx + bw, by, nvgRGBA(12, 17, 15, bgA), nvgRGBA(12, 17, 15, 0)))
        nvgFill(vg)

        -- 上下极细香槟金光丝
        for _, ly in ipairs({ by, by + bh - 1 }) do
            nvgBeginPath(vg)
            nvgRect(vg, bx + 10, ly, wingW - 10, 1)
            nvgFillPaint(vg, nvgLinearGradient(vg, bx + 10, ly, cL, ly, nvgRGBA(223, 193, 134, 0), nvgRGBA(223, 193, 134, lineA)))
            nvgFill(vg)

            nvgBeginPath(vg)
            nvgRect(vg, cL, ly, coreW, 1)
            nvgFillColor(vg, nvgRGBA(223, 193, 134, lineA))
            nvgFill(vg)

            nvgBeginPath(vg)
            nvgRect(vg, cR, ly, wingW - 10, 1)
            nvgFillPaint(vg, nvgLinearGradient(vg, cR, ly, bx + bw - 10, ly, nvgRGBA(223, 193, 134, lineA), nvgRGBA(223, 193, 134, 0)))
            nvgFill(vg)
        end

        Draw.Seal(vg, midX - 96, by + bh * 0.5, 24, bn.seal, a255)
        Draw.TextFit(vg, midX - 74, by + 16, bn.title, bw - 110, 14.5, bn.isEpic and C.gold or C.paper, "l", "m", "serif", "bold", 1.0, a255)
        if bn.sub ~= "" then
            Draw.TextFit(vg, midX - 74, by + 33, bn.sub, bw - 110, 11, C.text2, "l", "m", "sans", "normal", 0.4, a255)
        end
    end

    -- 4. 下潜黑幕转场
    local ds = self.descent
    if ds then
        local k = ds.t < 0.21 and (ds.t / 0.21) or (1.0 - min(1.0, (ds.t - 0.21) / (ds.dur - 0.21)))
        local a = floor(235 * max(0, min(1, k)))
        nvgBeginPath(vg)
        nvgRect(vg, 0, 0, w, h)
        nvgFillColor(vg, nvgRGBA(6, 7, 8, a))
        nvgFill(vg)
        if a > 80 then
            Draw.Text(vg, w * 0.5, h * 0.46, string.format("第 %d 层 · %s", ds.floorNum, ds.stratumName), 18, C.gold, "c", "m", "serif", "bold", 1.5, a)
        end
    end

    -- 5. 矿囊收石弧线飞入特效与抵达脉冲
    local bagTarget = opts.bagTarget or { x = 60, y = h - 43 }
    for _, bf in ipairs(self.bagFlies) do
        if bf.t >= 0 then
            if not bf.sx then
                local sx, sy = Kit.WorldToCanvas(bf.pos, w, h)
                bf.sx = sx or (w * 0.5)
                bf.sy = sy or (h * 0.45)
            end
            local sx, sy = bf.sx, bf.sy
            local tx, ty = bagTarget.x, bagTarget.y
            local popEnd = 0.22
            local px, py, sc
            if bf.t <= popEnd then
                local k = bf.t / popEnd
                local ease = 1.0 - (1.0 - k) * (1.0 - k)
                px = sx
                py = sy - 26 * ease
                sc = 0.55 + (1.26 - 0.55) * ease
                local rr = 14 + 28 * ease
                nvgBeginPath(vg)
                nvgCircle(vg, px, py, rr)
                nvgStrokeColor(vg, nvgRGBA(242, 212, 138, floor(190 * (1.0 - k))))
                nvgStrokeWidth(vg, 2.0)
                nvgStroke(vg)
            else
                local u = min(1.0, (bf.t - popEnd) / max(0.05, bf.dur - popEnd))
                local e = u * u * (3.0 - 2.0 * u)
                local p0x, p0y = sx, sy - 26
                local cx = (p0x + tx) * 0.5 + (sx < w * 0.5 and 34 or -34)
                local cy = min(p0y, ty) - 46
                local omt = 1.0 - e
                px = omt * omt * p0x + 2 * omt * e * cx + e * e * tx
                py = omt * omt * p0y + 2 * omt * e * cy + e * e * ty
                sc = 1.26 + (0.42 - 1.26) * e

                for tr = 1, 5 do
                    local tu = max(0, e - tr * 0.055)
                    local tom = 1.0 - tu
                    local tpx = tom * tom * p0x + 2 * tom * tu * cx + tu * tu * tx
                    local tpy = tom * tom * p0y + 2 * tom * tu * cy + tu * tu * ty
                    nvgBeginPath(vg)
                    nvgCircle(vg, tpx, tpy, max(2.2, 6.2 - tr * 0.8))
                    nvgFillColor(vg, nvgRGBA(242, 212, 138, floor(165 * (1.0 - tr * 0.16))))
                    nvgFill(vg)
                end
            end

            local cr = floor(min(255, (bf.rgb[1] or 1) * 255))
            local cg = floor(min(255, (bf.rgb[2] or 0.8) * 255))
            local cb = floor(min(255, (bf.rgb[3] or 0.4) * 255))
            if nvgRadialGradient and nvgFillPaint then
                local gp = nvgRadialGradient(vg, px, py, 4, 28 * sc, nvgRGBA(cr, cg, cb, 145), nvgRGBA(cr, cg, cb, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, px, py, 28 * sc)
                nvgFillPaint(vg, gp)
                nvgFill(vg)
            end
            local imgSz = 42 * sc
            local drawn = bf.rough and bf.rough.sprite and Draw.ImageBox(vg, bf.rough.sprite, px, py, imgSz, imgSz, 0, 1.0)
            if not drawn then
                nvgBeginPath(vg)
                nvgCircle(vg, px, py, 14 * sc)
                nvgFillColor(vg, nvgRGBA(cr, cg, cb, 235))
                nvgFill(vg)
            end
        end
    end

    if self.bagPulse > 0 and nvgRadialGradient and nvgFillPaint then
        local bp = self.bagPulse
        local rad = 34 + 14 * (1.0 - bp)
        local bgp = nvgRadialGradient(vg, bagTarget.x, bagTarget.y, 4, rad, nvgRGBA(242, 212, 138, floor(95 * bp)), nvgRGBA(242, 212, 138, 0))
        nvgBeginPath(vg)
        nvgCircle(vg, bagTarget.x, bagTarget.y, rad)
        nvgFillPaint(vg, bgp)
        nvgFill(vg)
    end

    for _, ch in ipairs(self.bagPopChips) do
        local p = ch.t / ch.dur
        local ca = floor(255 * (1.0 - p))
        Draw.Text(vg, bagTarget.x, h - 76 - p * 26, ch.label, 12.5, C.gold, "c", "m", "serif", "bold", 0.6, ca)
    end

    -- 6. 暗道光球飞入下潜按钮 + 免费下潜呼吸金绿光晕
    local diveTarget = opts.diveTarget or { x = w * 0.5, y = h - 43 }
    for _, df in ipairs(self.diveFlies) do
        if not df.sx then
            local sx, sy = Kit.WorldToCanvas(df.pos, w, h)
            df.sx = sx or (w * 0.5)
            df.sy = sy or (h * 0.45)
        end
        local u = min(1.0, df.t / df.dur)
        local e = u * u * (3.0 - 2.0 * u)
        local omt = 1.0 - e
        local cx = (df.sx + diveTarget.x) * 0.5
        local cy = min(df.sy, diveTarget.y) - 36
        local px = omt * omt * df.sx + 2 * omt * e * cx + e * e * diveTarget.x
        local py = omt * omt * df.sy + 2 * omt * e * cy + e * e * diveTarget.y
        if nvgRadialGradient and nvgFillPaint then
            local dp = nvgRadialGradient(vg, px, py, 2, 20, nvgRGBA(112, 232, 176, 230), nvgRGBA(112, 232, 176, 0))
            nvgBeginPath(vg)
            nvgCircle(vg, px, py, 20)
            nvgFillPaint(vg, dp)
            nvgFill(vg)
        end
    end

    if (self.divePulse or 0) > 0 and nvgRadialGradient and nvgFillPaint then
        local k = min(1.0, self.divePulse)
        local rad = 52
        local dgp = nvgRadialGradient(vg, diveTarget.x, diveTarget.y, 6, rad, nvgRGBA(130, 232, 180, floor(85 * k)), nvgRGBA(130, 232, 180, 0))
        nvgBeginPath(vg)
        nvgCircle(vg, diveTarget.x, diveTarget.y, rad)
        nvgFillPaint(vg, dgp)
        nvgFill(vg)
    end
end

return M
