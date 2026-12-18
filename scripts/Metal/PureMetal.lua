-- 纯金/足银/玫瑰金/铂金 3D 熔炉坩埚与四款传世古法金银首饰（古法手镯 / 平安金锁 / 竹节戒 / 流苏耳环 + 宝石点缀）
local Gfx = require("Core/Gfx")
local Gem = require("Gem/Gem")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local Judge = require("Core/Judge")
local Multi = require("Metal/Multi")

local M = {}

local sin, cos, sqrt, abs, max, min, PI =
    math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.pi

local function cross(ax, ay, az, bx, by, bz)
    return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
end

local function norm(x, y, z)
    local l = sqrt(x * x + y * y + z * z)
    if l < 1e-7 then return 0, 1, 0 end
    return x / l, y / l, z / l
end

local function emitTri(cg, p0, n0, p1, n1, p2, n2)
    local cpx, cpy, cpz = cross(p1.x - p0.x, p1.y - p0.y, p1.z - p0.z, p2.x - p0.x, p2.y - p0.y, p2.z - p0.z)
    if cpx * n0.x + cpy * n0.y + cpz * n0.z >= 0 then
        cg:DefineVertex(p0); cg:DefineNormal(n0)
        cg:DefineVertex(p1); cg:DefineNormal(n1)
        cg:DefineVertex(p2); cg:DefineNormal(n2)
    else
        cg:DefineVertex(p0); cg:DefineNormal(n0)
        cg:DefineVertex(p2); cg:DefineNormal(n2)
        cg:DefineVertex(p1); cg:DefineNormal(n1)
    end
end

local function appendTorus(cg, majorR, minorR, segU, segV, cx, cy, cz, rxDeg, ryDeg, rzDeg, modFn)
    local q = Quaternion(rxDeg or 0, ryDeg or 0, rzDeg or 0)
    local off = Vector3(cx or 0, cy or 0, cz or 0)
    local verts, norms = {}, {}
    for i = 0, segU do
        local u = (i / segU) * PI * 2
        local cu, su = cos(u), sin(u)
        verts[i], norms[i] = {}, {}
        for j = 0, segV do
            local v = (j / segV) * PI * 2
            local cv, sv = cos(v), sin(v)
            local mr = modFn and modFn(u, minorR) or minorR
            local r = majorR + mr * cv
            local lp = Vector3(r * cu, mr * sv, r * su)
            local ln = Vector3(cv * cu, sv, cv * su)
            verts[i][j] = off + (q * lp)
            norms[i][j] = q * ln
        end
    end
    for i = 0, segU - 1 do
        for j = 0, segV - 1 do
            emitTri(cg, verts[i][j], norms[i][j], verts[i + 1][j], norms[i + 1][j], verts[i][j + 1], norms[i][j + 1])
            emitTri(cg, verts[i][j + 1], norms[i][j + 1], verts[i + 1][j], norms[i + 1][j], verts[i + 1][j + 1], norms[i + 1][j + 1])
        end
    end
end

local function appendLathe(cg, profile, segs, cx, cy, cz, rxDeg, ryDeg, rzDeg)
    local q = Quaternion(rxDeg or 0, ryDeg or 0, rzDeg or 0)
    local off = Vector3(cx or 0, cy or 0, cz or 0)
    local np = #profile
    local nr, ny = {}, {}
    for i = 1, np do
        local a = profile[max(1, i - 1)]
        local b = profile[min(np, i + 1)]
        local dr, dy = b[1] - a[1], b[2] - a[2]
        local l = sqrt(dr * dr + dy * dy)
        if l < 1e-7 then l = 1.0 end
        nr[i], ny[i] = dy / l, -dr / l
    end
    local gp, gn = {}, {}
    for i = 1, np do
        gp[i], gn[i] = {}, {}
        local r, y = profile[i][1], profile[i][2]
        for k = 0, segs do
            local a = (k / segs) * PI * 2
            local ca, sa = cos(a), sin(a)
            local p = Vector3(r * ca, y, r * sa)
            local nx, ny0, nz = norm(nr[i] * ca, ny[i], nr[i] * sa)
            gp[i][k] = off + (q * p)
            gn[i][k] = q * Vector3(nx, ny0, nz)
        end
    end
    for i = 1, np - 1 do
        for k = 0, segs - 1 do
            emitTri(cg, gp[i][k], gn[i][k], gp[i][k + 1], gn[i][k + 1], gp[i + 1][k], gn[i + 1][k])
            emitTri(cg, gp[i + 1][k], gn[i + 1][k], gp[i][k + 1], gn[i][k + 1], gp[i + 1][k + 1], gn[i + 1][k + 1])
        end
    end
end

local function appendSphere(cg, rad, cx, cy, cz, sx, sy, sz, segU, segV)
    segU, segV = segU or 14, segV or 10
    sx, sy, sz = sx or 1, sy or 1, sz or 1
    local verts, norms = {}, {}
    for i = 0, segV do
        local ph = (i / segV) * PI
        verts[i], norms[i] = {}, {}
        for j = 0, segU do
            local th = (j / segU) * PI * 2
            local dx, dy, dz = sin(ph) * cos(th), cos(ph), sin(ph) * sin(th)
            verts[i][j] = Vector3(cx + dx * rad * sx, cy + dy * rad * sy, cz + dz * rad * sz)
            local nx, ny, nz = norm(dx / sx, dy / sy, dz / sz)
            norms[i][j] = Vector3(nx, ny, nz)
        end
    end
    for i = 0, segV - 1 do
        for j = 0, segU - 1 do
            emitTri(cg, verts[i][j], norms[i][j], verts[i + 1][j], norms[i + 1][j], verts[i][j + 1], norms[i][j + 1])
            emitTri(cg, verts[i][j + 1], norms[i][j + 1], verts[i + 1][j], norms[i + 1][j], verts[i + 1][j + 1], norms[i + 1][j + 1])
        end
    end
end

local function appendBevelBar(cg, wTop, dTop, wBot, dBot, h, cx, cy, cz)
    local ht, hb = cy + h * 0.5, cy - h * 0.5
    local pts = {
        Vector3(cx - wBot, hb, cz - dBot),
        Vector3(cx + wBot, hb, cz - dBot),
        Vector3(cx + wBot, hb, cz + dBot),
        Vector3(cx - wBot, hb, cz + dBot),
        Vector3(cx - wTop, ht, cz - dTop),
        Vector3(cx + wTop, ht, cz - dTop),
        Vector3(cx + wTop, ht, cz + dTop),
        Vector3(cx - wTop, ht, cz + dTop),
    }
    local quads = {
        { 5, 6, 7, 8 }, { 4, 3, 2, 1 },
        { 1, 2, 6, 5 }, { 2, 3, 7, 6 },
        { 3, 4, 8, 7 }, { 4, 1, 5, 8 },
    }
    for _, q in ipairs(quads) do
        local a, b, c, d = pts[q[1]], pts[q[2]], pts[q[3]], pts[q[4]]
        local cpx, cpy, cpz = cross(b.x - a.x, b.y - a.y, b.z - a.z, c.x - a.x, c.y - a.y, c.z - a.z)
        local n = Vector3(norm(cpx, cpy, cpz))
        cg:DefineVertex(a); cg:DefineNormal(n)
        cg:DefineVertex(b); cg:DefineNormal(n)
        cg:DefineVertex(c); cg:DefineNormal(n)
        cg:DefineVertex(a); cg:DefineNormal(n)
        cg:DefineVertex(c); cg:DefineNormal(n)
        cg:DefineVertex(d); cg:DefineNormal(n)
    end
end

local function spawnInlayGem(parent, sp, scale, pos, rotDeg)
    if not sp or sp == "none" then return nil end
    local planes, poly = Multi.SingleCutPlanes()
    local def = Species.SPECIES[sp] or Species.SPECIES.diamond
    local gem = Gem.new(parent, {
        name = "AccentGem",
        species = sp,
        sat = 1.0,
        clarity = 0.04,
        seed = 313,
        cut = "round",
        isRough = false,
        tint = Judge.EffectiveTint and Judge.EffectiveTint(sp, nil) or def.tint,
    })
    local pol, hi = {}, {}
    for i = 1, #planes do pol[i] = 1.0; hi[i] = 0.0 end
    gem.planes, gem.polish, gem.highlight, gem.poly = planes, pol, hi, poly
    Poly.FillCustomGeometry(gem.geom, poly)
    gem.geom:SetMaterial(gem.gm.mat)
    gem:UploadPlanes()
    gem:SetMaxBounces(3)
    gem.node.position = pos
    gem.node.scale = Vector3(scale, scale, scale)
    if rotDeg then
        gem.node.rotation = Quaternion(rotDeg[1] or 0, rotDeg[2] or 0, rotDeg[3] or 0)
    end
    gem:Update(Gfx.cameraNode, true)
    return gem
end

-- 熔炉坩埚 + 液态金属池 + 铸成金银锭
function M.CreateCrucible(parent, metalKey)
    local root = (parent or Gfx.scene):CreateChild("CrucibleGroup")
    local mDef = Species.METALS[metalKey or "gold"] or Species.METALS.gold

    local potNode = root:CreateChild("CruciblePot")
    local potMat = Gfx.MatMetal({ 0.26, 0.24, 0.25 }, 0.58, { envI = 1.15 })
    local pcg = potNode:CreateComponent("CustomGeometry")
    pcg:SetNumGeometries(1)
    pcg:BeginGeometry(0, TRIANGLE_LIST)
    local prof = {
        { 0.002, -0.78 },
        { 0.56, -0.78 },
        { 0.62, -0.68 },
        { 0.86, 0.42 },
        { 0.90, 0.52 },
        { 0.72, 0.52 },
        { 0.60, -0.32 },
        { 0.002, -0.34 },
    }
    appendLathe(pcg, prof, 32, 0, 0, 0)
    pcg:Commit()
    pcg:SetMaterial(potMat)

    local poolNode = root:CreateChild("MoltenPool")
    local poolMat = Gfx.MatPBR(mDef.color, 0.14, 0.85)
    poolMat:SetShaderParameter("MatEmissiveColor", Variant(Color(1.0, 0.52, 0.10)))
    local lcg = poolNode:CreateComponent("CustomGeometry")
    lcg:SetNumGeometries(1)
    lcg:BeginGeometry(0, TRIANGLE_LIST)
    appendLathe(lcg, { { 0.002, 0.24 }, { 0.70, 0.24 }, { 0.70, 0.26 }, { 0.002, 0.26 } }, 28, 0, 0, 0)
    lcg:Commit()
    lcg:SetMaterial(poolMat)

    local ingotNode = root:CreateChild("BullionIngot")
    ingotNode.position = Vector3(1.18, -0.58, -0.25)
    ingotNode.rotation = Quaternion(0, -24, 0)
    local ingotMat = Gfx.MatMetal(mDef.color, 0.12, { envI = 2.0 })
    local icg = ingotNode:CreateComponent("CustomGeometry")
    icg:SetNumGeometries(1)
    icg:BeginGeometry(0, TRIANGLE_LIST)
    appendBevelBar(icg, 0.24, 0.52, 0.34, 0.66, 0.28, 0, 0, 0)
    icg:Commit()
    icg:SetMaterial(ingotMat)
    ingotNode:SetEnabled(false)

    local h = {
        node = root,
        potNode = potNode,
        poolNode = poolNode,
        poolMat = poolMat,
        ingotNode = ingotNode,
        ingotMat = ingotMat,
        metal = metalKey or "gold",
    }

    function h:SetMetal(mk)
        self.metal = mk or "gold"
        local md = Species.METALS[self.metal] or Species.METALS.gold
        self.ingotMat:SetShaderParameter("u_metal_color", Variant(Vector4(md.color[1], md.color[2], md.color[3], 1.0)))
    end

    function h:SetHeat(t)
        t = max(0, min(1, t or 0))
        local e = 0.25 + t * 2.2
        self.poolMat:SetShaderParameter("MatEmissiveColor", Variant(Color(1.0 * e, 0.46 * e, 0.08 * e)))
    end

    function h:SetIngotVisible(vis, sc)
        if not self.ingotNode then return end
        self.ingotNode:SetEnabled(vis == true)
        if sc then
            self.ingotNode.scale = Vector3(sc, sc, sc)
        end
    end

    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end

    h:SetHeat(0.25)
    return h
end

local function sampleBins(bins, tNorm)
    if type(bins) ~= "table" or #bins == 0 then return 0.0 end
    local n = #bins
    local x = (tNorm % 1.0) * n
    local i0 = math.floor(x) % n + 1
    local i1 = (i0 % n) + 1
    local f = x - math.floor(x)
    local sm = f * f * (3.0 - 2.0 * f)
    local a = tonumber(bins[i0]) or 0.0
    local b = tonumber(bins[i1]) or 0.0
    return a + (b - a) * sm
end

local FINISH_RELIEF = {
    smooth = 0.0,
    hammer = 0.90,
    twist = 0.22,
    ridge = 0.14,
    cloud = 0.48,
    ruyi = 0.42,
    feather = 0.38,
}

local function appendFinishMod(finish, t, v, e)
    if finish == "hammer" then
        -- 锤纹细节交给着色器的锤坑法线，几何只保留极轻微的手工起伏，轮廓干净不“融化”
        return 1.0 + 0.014 * e * sin(t * 6.0 * PI + 0.7) * (0.6 + 0.4 * cos(v * 2.0))
    elseif finish == "twist" then
        return 1.0 + 0.145 * e * sin(t * 10.0 * PI + v * 3.0)
    elseif finish == "ridge" then
        local ridge = abs(sin(t * 4.0 * PI))
        return 1.0 + e * (-0.10 + 0.18 * (1.0 - ridge ^ 0.52))
    elseif finish == "cloud" then
        return 1.0 + 0.12 * e * cos(t * 12.0 * PI) * (0.65 + 0.35 * cos(v * 2.0))
    elseif finish == "ruyi" then
        return 1.0 + 0.09 * e * cos(t * 8.0 * PI) * cos(v * 2.0)
    elseif finish == "feather" then
        return 1.0 + 0.10 * e * abs(sin(t * 10.0 * PI))
    end
    return 1.0
end

local function appendCap(cg, ring, segV, center, nDir)
    for j = 0, segV - 1 do
        emitTri(cg, center, nDir, ring[j], nDir, ring[j + 1], nDir)
    end
end

local function appendArcTube(cg, R, r0, segU, segV, morph, shape, finish, rxDeg, reliefScale)
    local m = max(0.0, min(1.0, morph ~= nil and morph or 1.0))
    local e = m * m * (3.0 - 2.0 * m)
    local relSc = reliefScale ~= nil and reliefScale or 1.0
    local wScale = max(0.75, min(1.35, tonumber(shape and shape.widthScale) or 1.0))
    local cScale = max(0.75, min(1.35, tonumber(shape and shape.curveScale) or 1.0))
    local bins = shape and shape.bins or nil
    local arcLen = 2.15 + (2.0 * PI * R - 2.15) * e
    local thetaMax = PI * (0.04 + 0.96 * (m ^ 1.15))
    local Rb = (arcLen * 0.5) / thetaMax
    local q = Quaternion(rxDeg or 0, 0, 0)
    local verts, norms = {}, {}
    for i = 0, segU do
        local u01 = i / segU
        local t = u01 * 2.0 - 1.0
        local ang = t * thetaMax
        local ca, sa = cos(ang), sin(ang)
        local cx = Rb * sa
        local cz = Rb * (1.0 - ca) - Rb * (1.0 - cos(thetaMax * 0.5)) * (1.0 - e) - R * e
        local tang = Vector3(ca, 0, sa)
        local radOut = Vector3(sa, 0, -ca)
        local upVec = Vector3(0, 1, 0)
        local binM = sampleBins(bins, u01) * e
        local wMul = (2.05 - 1.05 * e) * (1.0 + (wScale - 1.0) * e) * (1.0 + binM * 0.65)
        local cMul = (1.80 - 0.80 * e) * (1.0 + (cScale - 1.0) * e) * (1.0 + binM * 0.50)
        verts[i], norms[i] = {}, {}
        for j = 0, segV do
            local v = (j / segV) * PI * 2.0
            local cv, sv = cos(v), sin(v)
            local fm = appendFinishMod(finish, u01, v, e * relSc)
            local rRad = r0 * cMul * fm
            local rH = r0 * wMul * fm
            local pLocal = Vector3(cx, 0, cz) + radOut * (rRad * cv) + upVec * (rH * sv)
            local nLocal = (radOut * (cv / max(0.1, rRad)) + upVec * (sv / max(0.1, rH))):Normalized()
            verts[i][j] = q * pLocal
            norms[i][j] = q * nLocal
        end
        if i == 0 and m < 0.985 then
            local pCenter = q * Vector3(cx, 0, cz)
            appendCap(cg, verts[0], segV, pCenter, q * (-tang))
        elseif i == segU and m < 0.985 then
            local pCenter = q * Vector3(cx, 0, cz)
            appendCap(cg, verts[segU], segV, pCenter, q * tang)
        end
    end
    for i = 0, segU - 1 do
        for j = 0, segV - 1 do
            emitTri(cg, verts[i][j], norms[i][j], verts[i + 1][j], norms[i + 1][j], verts[i][j + 1], norms[i][j + 1])
            emitTri(cg, verts[i][j + 1], norms[i][j + 1], verts[i + 1][j], norms[i + 1][j], verts[i + 1][j + 1], norms[i + 1][j + 1])
        end
    end
end

local function buildGeometry(cg, prod, morph, shape, inlay, parts, reliefScale)
    local m = max(0.0, min(1.0, morph ~= nil and morph or 1.0))
    local e = m * m * (3.0 - 2.0 * m)
    local relSc = reliefScale ~= nil and reliefScale or 1.0
    local wScale = max(0.75, min(1.35, tonumber(shape and shape.widthScale) or 1.0))
    local cScale = max(0.75, min(1.35, tonumber(shape and shape.curveScale) or 1.0))
    local defaultFin = (prod == "band" and "ridge") or (prod == "bangle" and "hammer") or "smooth"
    local finish = (shape and shape.finish) or defaultFin
    local bodyOnly = (type(parts) == "table" and parts.bodyOnly == true)
    local showPending = (type(parts) == "table" and parts.showPending == true)

    local function partOffset(key)
        if type(parts) ~= "table" then return 1.0, 0.0, true end
        if bodyOnly then return 0.0, 0.0, false end
        local p = max(0.0, min(1.0, tonumber(parts[key]) or 0.0))
        if p >= 0.999 then return 1.0, 0.0, true end
        if showPending then return p, (1.0 - p) * 0.28, true end
        return p, 0.0, (p > 0.01)
    end

    if prod == "bangle" then
        appendArcTube(cg, 1.02, 0.19, 44, 16, m, shape, finish, 0, relSc)
        if e > 0.90 and not bodyOnly then
            local k = (e - 0.90) / 0.10
            local beadR = 0.042 * k
            local edgeY = 0.17 * wScale
            appendTorus(cg, 1.02, beadR, 36, 8, 0, edgeY, 0, 0, 0, 0)
            appendTorus(cg, 1.02, beadR, 36, 8, 0, -edgeY, 0, 0, 0, 0)
            if finish == "cloud" then
                appendTorus(cg, 1.02 + 0.19 * cScale * 0.92, 0.028 * k, 32, 6, 0, 0, 0, 0, 0, 0)
            end
            appendSphere(cg, 0.23 * k, 0, 0, -1.03 * cScale, 1.15, 0.85 * wScale, 0.72)
        end
    elseif prod == "band" then
        appendArcTube(cg, 0.96, 0.135, 44, 14, m, shape, finish, 90, relSc)
        if e > 0.90 and not bodyOnly then
            local k = (e - 0.90) / 0.10
            appendSphere(cg, 0.22 * k, 0, 1.04, 0, 1.15 * wScale, 0.72, 0.95, 12, 8)
        end
    elseif prod == "lock" then
        local bodySx = 1.10 * wScale
        local bodySy = 0.84
        local bodySz = 0.42
        appendSphere(cg, 0.66, 0, -0.05, 0, bodySx, bodySy, bodySz, 22, 14)
        appendTorus(cg, 0.62 * wScale, 0.052, 32, 10, 0, -0.05, 0, 90, 0, 0)
        if finish == "ruyi" and relSc > 0.05 then
            local kr = relSc
            appendTorus(cg, 0.36 * kr, 0.032 * kr, 24, 8, 0, -0.05, -0.22, 90, 0, 0)
            for _, ang in ipairs({ 0, 90, 180, 270 }) do
                local radA = math.rad(ang)
                appendSphere(cg, 0.055 * kr, cos(radA) * 0.48, -0.05 + sin(radA) * 0.36, -0.22, 1, 1, 1, 8, 6)
            end
        end
        if not bodyOnly then
            local _, offSh, visSh = partOffset("shoulders")
            if visSh then
                local dxS = 0.48 * wScale + offSh
                appendSphere(cg, 0.28, -dxS, 0.22, 0, 1.0, 0.92, 0.56, 12, 10)
                appendSphere(cg, 0.28, dxS, 0.22, 0, 1.0, 0.92, 0.56, 12, 10)
            end
            local _, offBail, visBail = partOffset("bail")
            if visBail then
                appendTorus(cg, 0.24, 0.054, 24, 8, 0, 0.50 + offBail, 0, 90, 0, 0)
            end
            local _, offBells, visBells = partOffset("bells")
            if visBells then
                for _, dx in ipairs({ -0.34 * wScale, 0.0, 0.34 * wScale }) do
                    local span = min(0.95, abs(dx) / (0.72 * wScale))
                    local rimY = -0.05 - 0.55 * sqrt(max(0.05, 1.0 - span * span))
                    appendTorus(cg, 0.058, 0.022, 14, 7, dx, rimY - 0.035 - offBells, 0, 90, 90, 0)
                    appendSphere(cg, 0.095, dx, rimY - 0.155 - offBells, 0, 0.90, 1.18, 0.90, 10, 8)
                end
            end
        end
        if inlay and not bodyOnly then
            appendTorus(cg, 0.22, 0.036, 20, 8, 0, -0.05, -0.25, 90, 0, 0)
        end
    else
        -- 流苏耳环（圆牌体 + 互锁焊环与弯钩 + 底部无缝三股流苏）
        local _, offHook, visHook = partOffset("hook")
        local _, offCtr, visCtr = partOffset("center")
        local _, offSide, visSide = partOffset("sides")
        for _, sx in ipairs({ -0.52, 0.52 }) do
            appendSphere(cg, 0.24, sx, 0.14, 0, 1.05 * wScale, 1.05 * cScale, 0.42, 16, 12)
            appendTorus(cg, 0.23 * wScale, 0.036, 24, 8, sx, 0.14, 0, 90, 0, 0)
            if finish == "feather" and relSc > 0.05 then
                local kf = relSc
                appendLathe(cg, { { 0.002, 0.06 }, { 0.024 * kf, 0.06 }, { 0.016 * kf, 0.34 }, { 0.002, 0.34 } }, 8, sx - 0.16, 0, -0.06)
                appendLathe(cg, { { 0.002, 0.06 }, { 0.024 * kf, 0.06 }, { 0.016 * kf, 0.34 }, { 0.002, 0.34 } }, 8, sx + 0.16, 0, -0.06)
            end
            if not bodyOnly and visHook then
                appendTorus(cg, 0.055, 0.020, 16, 8, sx, 0.39 + offHook, 0, 90, 90, 0)
                appendSphere(cg, 0.072, sx, 0.465 + offHook, 0, 1.0, 1.0, 1.0, 12, 8)
                appendTorus(cg, 0.155, 0.028, 22, 8, sx, 0.655 + offHook, 0, 90, 0, 0)
            end
            if not bodyOnly then
                local rimR = 0.23 * wScale
                for _, dx in ipairs({ -0.14 * wScale, 0.0, 0.14 * wScale }) do
                    local visT = (dx == 0) and visCtr or visSide
                    local offT = (dx == 0) and offCtr or offSide
                    if visT then
                        local rimY = 0.14 - sqrt(max(0.01, rimR * rimR - dx * dx))
                        local topY = rimY - 0.045 - offT
                        local botY = ((dx == 0) and -0.44 or -0.34) - offT
                        appendTorus(cg, 0.042, 0.017, 14, 7, sx + dx, rimY - 0.032 - offT, 0, 90, 90, 0)
                        appendLathe(cg, {
                            { 0.002, topY },
                            { 0.024, topY },
                            { 0.025, botY },
                            { 0.002, botY },
                        }, 10, sx + dx, 0, 0)
                        appendSphere(cg, 0.036, sx + dx, (topY + botY) * 0.5, 0, 1.0, 1.0, 1.0, 8, 6)
                        appendSphere(cg, 0.066, sx + dx, botY - 0.045, 0, 0.88, 1.22, 0.88, 10, 8)
                    end
                end
            end
        end
    end

    return (FINISH_RELIEF[finish] or 0.0) * relSc
end

-- 四款 3D 纯金/银首饰（支持实时变形 morph 0..1、手打轮廓、部件装配、7 种肌理与热辉扫光）
function M.CreatePiece(parent, spec, opts)
    opts = opts or {}
    spec = spec or {}
    local prod = spec.product or "bangle"
    local mKey = spec.metal or "gold"
    local mDef = Species.METALS[mKey] or Species.METALS.gold
    local rough = opts.rough or mDef.rough or 0.14
    local envI = opts.envI or 1.95
    local light = opts.light or 1.0
    local cabinet = opts.cabinet or 0.0
    local morph = opts.morph ~= nil and opts.morph or 1.0
    local shape = opts.shape or spec.shape or {}
    local parts = opts.parts
    local reliefScale = opts.reliefScale ~= nil and opts.reliefScale or 1.0

    local root = (parent or Gfx.scene):CreateChild("PureMetal_" .. prod)
    local mat = Gfx.MatMetal(mDef.color, rough, { envI = envI, light = light, cabinet = cabinet })
    local cg = root:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)

    local gems = {}
    local inlay = (spec.inlay and spec.inlay ~= "none") and spec.inlay or nil
    local relief = buildGeometry(cg, prod, morph, shape, inlay, parts, reliefScale)

    cg:Commit()
    cg:SetMaterial(mat)

    if inlay then
        if prod == "bangle" then
            gems[#gems + 1] = spawnInlayGem(root, inlay, 0.18, Vector3(0, 0, -1.16), { -90, 0, 0 })
        elseif prod == "lock" then
            gems[#gems + 1] = spawnInlayGem(root, inlay, 0.20, Vector3(0, -0.05, -0.28), { -90, 0, 0 })
        elseif prod == "band" then
            gems[#gems + 1] = spawnInlayGem(root, inlay, 0.17, Vector3(0, 1.16, 0), { 0, 0, 0 })
        else
            for _, sx in ipairs({ -0.52, 0.52 }) do
                gems[#gems + 1] = spawnInlayGem(root, inlay, 0.13, Vector3(sx, 0.14, -0.10), { -90, 0, 0 })
            end
        end
        if opts.hideInlay then
            for _, gm in ipairs(gems) do
                if gm.node then gm.node:SetDeepEnabled(false) end
            end
        end
    end

    local h = {
        node = root,
        cg = cg,
        mat = mat,
        gems = gems,
        prod = prod,
        inlay = inlay,
        shape = shape,
        morph = morph,
        rough = rough,
        envI = envI,
        light = light,
        cabinet = cabinet,
        heat = opts.heat or 0.0,
        relief = relief,
        flash = 0.0,
        flashPhase = 0.0,
        parts = parts,
        reliefScale = reliefScale,
        inlayBaseScale = (prod == "earring" and 0.13) or (prod == "lock" and 0.20) or (prod == "band" and 0.17) or 0.18,
    }
    h.mat:SetShaderParameter("u_forge", Variant(Vector4(h.heat, h.relief, 0.0, 0.0)))

    function h:Rebuild(newMorph, newShape, newParts, newRel)
        if not self.cg then return end
        if newMorph ~= nil then self.morph = newMorph end
        if newShape ~= nil then self.shape = newShape end
        if newParts ~= nil then self.parts = (newParts == false) and nil or newParts end
        if newRel ~= nil then self.reliefScale = newRel end
        self.cg:BeginGeometry(0, TRIANGLE_LIST)
        self.relief = buildGeometry(self.cg, self.prod, self.morph, self.shape, self.inlay, self.parts, self.reliefScale)
        self.cg:Commit()
        self.cg:SetMaterial(self.mat)
        self.mat:SetShaderParameter("u_forge", Variant(Vector4(self.heat, self.relief, self.flash, self.flashPhase)))
    end

    function h:SetParts(newParts)
        self:Rebuild(nil, nil, (newParts == nil) and false or newParts, nil)
    end

    function h:SetReliefScale(sc)
        self.reliefScale = max(0.0, min(1.0, tonumber(sc) or 1.0))
        self:Rebuild(nil, nil, nil, self.reliefScale)
    end

    function h:SetForge(heat, rel, flash, phase)
        if heat ~= nil then self.heat = heat end
        if rel ~= nil then self.relief = rel end
        if flash ~= nil then self.flash = flash end
        if phase ~= nil then self.flashPhase = phase end
        self.mat:SetShaderParameter("u_forge", Variant(Vector4(self.heat, self.relief, self.flash, self.flashPhase)))
    end

    function h:SetParams(r, env, lgt)
        if r ~= nil then self.rough = max(0.05, min(0.92, r)) end
        if env ~= nil then self.envI = env end
        if lgt ~= nil then self.light = lgt end
        self.mat:SetShaderParameter("u_params", Variant(Vector4(self.rough, self.envI, self.light, self.cabinet)))
        for _, gm in ipairs(self.gems) do
            if gm.SetLight then gm:SetLight(self.light) end
        end
    end

    function h:SetInlayVisible(vis, popScale)
        local sc = (popScale or 1.0) * self.inlayBaseScale
        for _, gm in ipairs(self.gems) do
            if gm.node then
                gm.node:SetDeepEnabled(vis == true)
                gm.node.scale = Vector3(sc, sc, sc)
            end
        end
    end

    function h:SetRoughness(r)
        self:SetParams(r, nil, nil)
    end

    function h:SetLight(v)
        self:SetParams(nil, nil, v)
    end

    function h:Update(cam)
        for _, gm in ipairs(self.gems) do
            if gm.Update and gm.node and gm.node:IsEnabled() then
                gm:Update(cam or Gfx.cameraNode)
            end
        end
    end

    function h:Destroy()
        for _, gm in ipairs(self.gems) do
            if gm.Destroy then gm:Destroy() end
        end
        self.gems = {}
        if self.node then self.node:Remove(); self.node = nil end
    end

    return h
end

-- 铁砧冷锻真实金胚（条胚 / 锁片 / 双耳片，底面严密贴合本地 y=0，冷金属零橘红自发光）
function M.CreateBlank(parent, kind, metalKey)
    local mKey = metalKey or "gold"
    local mDef = Species.METALS[mKey] or Species.METALS.gold
    local root = (parent or Gfx.scene):CreateChild("MetalBlank_" .. (kind or "bar"))
    local mat = Gfx.MatMetal(mDef.color, 0.42, { envI = 1.65 })
    mat:SetShaderParameter("u_forge", Variant(Vector4(0.0, 0.0, 0.0, 0.0)))
    local cg = root:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)

    local blankKind = kind or "bar"
    local prog = 0.0

    local function buildBlank(t)
        t = max(0.0, min(1.0, t or 0.0))
        local e = t * t * (3.0 - 2.0 * t)
        cg:BeginGeometry(0, TRIANGLE_LIST)
        local topY = 0.24
        if blankKind == "earring_sheet" then
            local h = 0.09 + 0.13 * e
            local rad = 0.25 + 0.03 * e
            for _, sx in ipairs({ -0.52, 0.52 }) do
                local prof = {
                    { 0.002, 0.0 },
                    { rad, 0.0 },
                    { rad * 1.03, 0.035 },
                    { rad * 0.96, 0.075 },
                    { rad * 0.72 * (1.0 - 0.18 * e), 0.075 + (h - 0.075) * 0.65 },
                    { 0.002, h },
                }
                appendLathe(cg, prof, 22, sx, 0, 0, 0, 0, 0)
            end
            topY = h
        elseif blankKind == "lock_sheet" then
            local dome = 0.04 + 0.30 * e
            local rx = 0.64 + 0.06 * e
            local rz = 0.46 + 0.02 * e
            local hBase = 0.08
            -- 底部平贴 y=0，上方鼓起成为空心隆起锁片
            local nx, nz = 20, 14
            local topP, topN = {}, {}
            for i = 0, nx do
                topP[i], topN[i] = {}, {}
                local u = (i / nx) * PI * 2.0
                for j = 0, nz do
                    local rf = j / nz
                    local px = cos(u) * rx * rf
                    local pz = sin(u) * rz * rf
                    local py = hBase + dome * max(0.0, 1.0 - rf * rf)
                    topP[i][j] = Vector3(px, py, pz)
                    topN[i] = topN[i] or {}
                    local dpx = cos(u) * (-2.0 * dome * rf / max(0.1, rx))
                    local dpz = sin(u) * (-2.0 * dome * rf / max(0.1, rz))
                    local nnx, nny, nnz = norm(-dpx, 1.0, -dpz)
                    topN[i][j] = Vector3(nnx, nny, nnz)
                end
            end
            for i = 0, nx - 1 do
                local i2 = i + 1
                for j = 0, nz - 1 do
                    emitTri(cg, topP[i][j], topN[i][j], topP[i][j + 1], topN[i][j + 1], topP[i2][j], topN[i2][j])
                    emitTri(cg, topP[i2][j], topN[i2][j], topP[i][j + 1], topN[i][j + 1], topP[i2][j + 1], topN[i2][j + 1])
                end
                local p0t = Vector3(cos((i / nx) * PI * 2) * rx, hBase, sin((i / nx) * PI * 2) * rz)
                local p1t = Vector3(cos((i2 / nx) * PI * 2) * rx, hBase, sin((i2 / nx) * PI * 2) * rz)
                local p0b = Vector3(p0t.x, 0.0, p0t.z)
                local p1b = Vector3(p1t.x, 0.0, p1t.z)
                local mid = ((i + 0.5) / nx) * PI * 2
                local nOut = Vector3(cos(mid), 0, sin(mid))
                emitTri(cg, p0t, nOut, p0b, nOut, p1t, nOut)
                emitTri(cg, p1t, nOut, p0b, nOut, p1b, nOut)
                emitTri(cg, Vector3(0, 0, 0), Vector3(0, -1, 0), p1b, Vector3(0, -1, 0), p0b, Vector3(0, -1, 0))
            end
            topY = hBase + dome
        else
            -- 条胚：延展拉长为细长金条
            local wHalf = 0.56 + 0.90 * e
            local h = 0.34 - 0.16 * e
            local dHalf = 0.23 - 0.11 * e
            appendBevelBar(cg, wHalf * 0.93, dHalf * 0.88, wHalf, dHalf, h, 0, h * 0.5, 0)
            topY = h
        end
        cg:Commit()
        cg:SetMaterial(mat)
        return topY
    end

    local topY = buildBlank(0.0)
    local h = {
        node = root,
        cg = cg,
        mat = mat,
        kind = blankKind,
        prog = prog,
        topY = topY,
        heat = 0.0,
    }
    function h:SetProgress(t)
        self.prog = max(0.0, min(1.0, t or 0.0))
        self.topY = buildBlank(self.prog)
    end
    function h:SetHeat(ht)
        self.heat = max(0.0, min(1.2, ht or 0.0))
        self.mat:SetShaderParameter("u_forge", Variant(Vector4(self.heat, 0.0, 0.0, 0.0)))
    end
    function h:SetRoughness(r)
        self.mat:SetShaderParameter("u_params", Variant(Vector4(r or 0.42, 1.65, 1.0, 0.0)))
    end
    function h:TopY()
        return self.topY or 0.20
    end
    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end
    return h
end

return M
