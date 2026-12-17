-- 3D 矿镐实体模块：全 3D PBR 雕塑矿镐 + 真实物理挥砍弧线（对齐 gear_pickaxe.png）
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")

local M = {}

local sin, cos, sqrt, abs, max, min, PI =
    math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.pi

local L_HEAD = 0.88
local BASE_SCALE = 1.22
local IMPACT_U = 0.24
local TIP_LOCAL = Vector3(0, L_HEAD - 0.14, 0.50)

local function emitTri(cg, p0, n0, p1, n1, p2, n2, uv0, uv1, uv2)
    local c = (p1 - p0):CrossProduct(p2 - p0)
    if c:LengthSquared() < 1e-12 then return end
    if c:DotProduct(n0) < 0 then
        p1, p2 = p2, p1
        n1, n2 = n2, n1
        uv1, uv2 = uv2, uv1
    end
    cg:DefineVertex(p0); cg:DefineNormal(n0); cg:DefineTexCoord(uv0 or Vector2(0, 0))
    cg:DefineVertex(p1); cg:DefineNormal(n1); cg:DefineTexCoord(uv1 or Vector2(0, 0))
    cg:DefineVertex(p2); cg:DefineNormal(n2); cg:DefineTexCoord(uv2 or Vector2(0, 0))
end

local function emitFlatQuad(cg, a, b, c, d, centerRef, uv)
    local mid = (a + b + c + d) * 0.25
    local outRef = mid - centerRef
    local fn1 = (b - a):CrossProduct(c - a)
    if fn1:LengthSquared() > 1e-12 then
        local n1 = fn1:Normalized()
        if n1:DotProduct(outRef) < 0 then n1 = -n1 end
        emitTri(cg, a, n1, b, n1, c, n1, uv, uv, uv)
    end
    local fn2 = (c - a):CrossProduct(d - a)
    if fn2:LengthSquared() > 1e-12 then
        local n2 = fn2:Normalized()
        if n2:DotProduct(outRef) < 0 then n2 = -n2 end
        emitTri(cg, a, n2, c, n2, d, n2, uv, uv, uv)
    end
end

local function emitFlatTri(cg, a, b, c, outDir, uv)
    local fn = (b - a):CrossProduct(c - a)
    if fn:LengthSquared() <= 1e-12 then return end
    local n = fn:Normalized()
    if n:DotProduct(outDir) < 0 then n = -n end
    emitTri(cg, a, n, b, n, c, n, uv, uv, uv)
end

-- 沿 +Y 放样椭圆截面管体（Tex.Wood/Leather 条纹沿 U 方向，故 u = y * uScale）
local function buildOvalLoft(cg, stations, segs, uScale, vScale)
    local ns = #stations
    local ny, nrX, nrZ = {}, {}, {}
    for i = 1, ns do
        local a = stations[max(1, i - 1)]
        local b = stations[min(ns, i + 1)]
        local dy = b.y - a.y
        local drx = b.rx - a.rx
        local drz = b.rz - a.rz
        local lx = sqrt(dy * dy + drx * drx)
        local lz = sqrt(dy * dy + drz * drz)
        ny[i] = (abs(dy) > 1e-6) and (-0.5 * (drx / max(1e-5, lx) + drz / max(1e-5, lz))) or 0
        nrX[i] = dy / max(1e-5, lx)
        nrZ[i] = dy / max(1e-5, lz)
    end

    local gp, gn, guv = {}, {}, {}
    for i = 1, ns do
        gp[i], gn[i], guv[i] = {}, {}, {}
        local st = stations[i]
        local u = st.y * (uScale or 2.4)
        for k = 0, segs do
            local ang = (k / segs) * PI * 2
            local ca, sa = cos(ang), sin(ang)
            local px = st.rx * ca
            local pz = st.rz * sa
            local nrm = Vector3(nrX[i] * ca / max(1e-4, st.rx), ny[i], nrZ[i] * sa / max(1e-4, st.rz)):Normalized()
            gp[i][k] = Vector3(px, st.y, pz)
            gn[i][k] = nrm
            guv[i][k] = Vector2(u, (k / segs) * (vScale or 1.2))
        end
    end

    for i = 1, ns - 1 do
        for k = 0, segs - 1 do
            emitTri(cg, gp[i][k], gn[i][k], gp[i + 1][k], gn[i + 1][k], gp[i][k + 1], gn[i][k + 1], guv[i][k], guv[i + 1][k], guv[i][k + 1])
            emitTri(cg, gp[i][k + 1], gn[i][k + 1], gp[i + 1][k], gn[i + 1][k], gp[i + 1][k + 1], gn[i + 1][k + 1], guv[i][k + 1], guv[i + 1][k], guv[i + 1][k + 1])
        end
    end
end

local function appendOvalRingCap(cg, y, rx, rz, dirY, segs)
    local cen = Vector3(0, y, 0)
    local n = Vector3(0, dirY, 0)
    local uvC = Vector2(0.5, 0.5)
    for k = 0, segs - 1 do
        local a0 = (k / segs) * PI * 2
        local a1 = ((k + 1) / segs) * PI * 2
        local p1 = Vector3(cos(a0) * rx, y, sin(a0) * rz)
        local p2 = Vector3(cos(a1) * rx, y, sin(a1) * rz)
        emitTri(cg, cen, n, p1, n, p2, n, uvC, uvC, uvC)
    end
end

local function appendOvalTorus(cg, yc, rx, rz, tubeR, tiltDeg, segU, segV)
    local tr = tiltDeg * PI / 180
    local gp, gn, guv = {}, {}, {}
    for i = 0, segU do
        gp[i], gn[i], guv[i] = {}, {}, {}
        local u = (i / segU) * PI * 2
        local cu, su = cos(u), sin(u)
        local cx, cz = rx * cu, rz * su
        local outX, outZ = cu / max(1e-4, rx), su / max(1e-4, rz)
        local oLen = sqrt(outX * outX + outZ * outZ)
        outX, outZ = outX / max(1e-5, oLen), outZ / max(1e-5, oLen)
        local cy = yc + cu * sin(tr) * rx * 0.35
        for j = 0, segV do
            local v = (j / segV) * PI * 2
            local cv, sv = cos(v), sin(v)
            local p = Vector3(cx + outX * cv * tubeR, cy + sv * tubeR, cz + outZ * cv * tubeR)
            local n = Vector3(outX * cv, sv, outZ * cv):Normalized()
            gp[i][j] = p
            gn[i][j] = n
            guv[i][j] = Vector2((i / segU) * 2.0, (j / segV) * 1.0)
        end
    end
    for i = 0, segU - 1 do
        for j = 0, segV - 1 do
            emitTri(cg, gp[i][j], gn[i][j], gp[i + 1][j], gn[i + 1][j], gp[i][j + 1], gn[i][j + 1], guv[i][j], guv[i + 1][j], guv[i][j + 1])
            emitTri(cg, gp[i][j + 1], gn[i][j + 1], gp[i + 1][j], gn[i + 1][j], gp[i + 1][j + 1], gn[i + 1][j + 1], guv[i][j + 1], guv[i + 1][j], guv[i + 1][j + 1])
        end
    end
end

local function appendSphereCap(cg, cx, cy, cz, rx, ry, rz, segU, segV)
    local cen = Vector3(cx, cy, cz)
    local verts, norms = {}, {}
    for i = 0, segV do
        local phi = (i / segV) * PI
        verts[i], norms[i] = {}, {}
        for j = 0, segU do
            local th = (j / segU) * PI * 2
            local dx, dy, dz = sin(phi) * cos(th), cos(phi), sin(phi) * sin(th)
            verts[i][j] = Vector3(cx + dx * rx, cy + dy * ry, cz + dz * rz)
            norms[i][j] = Vector3(dx / max(1e-4, rx), dy / max(1e-4, ry), dz / max(1e-4, rz)):Normalized()
        end
    end
    for i = 0, segV - 1 do
        for j = 0, segU - 1 do
            emitTri(cg, verts[i][j], norms[i][j], verts[i + 1][j], norms[i + 1][j], verts[i][j + 1], norms[i][j + 1])
            emitTri(cg, verts[i][j + 1], norms[i][j + 1], verts[i + 1][j], norms[i + 1][j], verts[i + 1][j + 1], norms[i + 1][j + 1])
        end
    end
    return cen
end

local function bladeRing(center, rx, ry, tang, isFront)
    local up = (Vector3(0, 1, 0) - tang * tang.y):Normalized()
    local side = Vector3(1, 0, 0)
    -- 六边形双面棱脊截面（上脊、右上斜、右下斜、下脊、左下斜、左上斜）
    local top = center + up * ry
    local bot = center - up * ry
    local sEdge = isFront and 0.62 or 0.92
    local yEdge = isFront and 0.34 or 0.28
    local rTop = center + side * (rx * sEdge) + up * (ry * yEdge)
    local rBot = center + side * (rx * sEdge) - up * (ry * yEdge)
    local lBot = center - side * (rx * sEdge) - up * (ry * yEdge)
    local lTop = center - side * (rx * sEdge) + up * (ry * yEdge)
    if not isFront then
        local rOut = center + side * rx
        local lOut = center - side * rx
        return { top, rOut, bot, lOut, top } -- 扁平双刃斧锛用棱菱截面过渡更利落
    end
    return { top, rTop, rBot, bot, lBot, lTop }
end

local function buildFrontPick(ironCg, edgeCg)
    local steps = 16
    local splitIdx = 10 -- s = 0.625 前段为锻铁主体，后段为淬火精钢尖刃
    local rings, centers = {}, {}
    for i = 0, steps do
        local s = i / steps
        local z = 0.04 + 0.46 * s
        local y = L_HEAD - 0.14 * (s ^ 1.85)
        local dydz = (s > 1e-4) and ((-0.14 * 1.85 * (s ^ 0.85)) / 0.46) or 0.0
        local tang = Vector3(0, dydz, 1.0):Normalized()
        local rx = 0.044 * ((1 - s) ^ 0.88) + 0.0025
        local ry = 0.052 * ((1 - s) ^ 0.84) + 0.0025
        centers[i] = Vector3(0, y, z)
        rings[i] = bladeRing(centers[i], rx, ry, tang, true)
    end

    local uv = Vector2(0, 0)
    for i = 0, steps - 1 do
        local r0, r1 = rings[i], rings[i + 1]
        local cMid = (centers[i] + centers[i + 1]) * 0.5
        local cg = (i >= splitIdx) and edgeCg or ironCg
        if i == steps - 1 then
            local endOut = (TIP_LOCAL - centers[i]):Normalized()
            for k = 1, 6 do
                local kn = (k % 6) + 1
                emitFlatTri(cg, r0[k], r0[kn], TIP_LOCAL, ((r0[k] + r0[kn]) * 0.5 - centers[i] + endOut):Normalized(), uv)
            end
        else
            for k = 1, 6 do
                local kn = (k % 6) + 1
                emitFlatQuad(cg, r0[k], r1[k], r1[kn], r0[kn], cMid, uv)
            end
        end
    end
end

local function buildRearAdze(ironCg, edgeCg)
    local steps = 12
    local splitIdx = 8 -- s >= 0.67 淬火平铲利刃
    local rings, centers, tangs = {}, {}, {}
    for i = 0, steps do
        local s = i / steps
        local z = -0.04 - 0.36 * s
        local y = L_HEAD - 0.11 * (s ^ 1.75)
        local dydz = (s > 1e-4) and ((-0.11 * 1.75 * (s ^ 0.75)) / 0.36) or 0.0
        local tang = Vector3(0, dydz, -1.0):Normalized()
        local rx = 0.042 + 0.032 * (s ^ 1.05)
        local ry = 0.050 * ((1 - s * 0.88) ^ 1.1) + 0.003
        centers[i] = Vector3(0, y, z)
        tangs[i] = tang
        local up = (Vector3(0, 1, 0) - tang * tang.y):Normalized()
        local side = Vector3(1, 0, 0)
        local top = centers[i] + up * ry
        local bot = centers[i] - up * ry
        local sShoulder = 0.52
        local yShoulder = 0.62
        local rTop = centers[i] + side * (rx * sShoulder) + up * (ry * yShoulder)
        local rEdge = centers[i] + side * rx
        local rBot = centers[i] + side * (rx * sShoulder) - up * (ry * yShoulder)
        local lBot = centers[i] - side * (rx * sShoulder) - up * (ry * yShoulder)
        local lEdge = centers[i] - side * rx
        local lTop = centers[i] - side * (rx * sShoulder) + up * (ry * yShoulder)
        rings[i] = { top, rTop, rEdge, rBot, bot, lBot, lEdge, lTop }
    end

    local uv = Vector2(0, 0)
    for i = 0, steps - 1 do
        local r0, r1 = rings[i], rings[i + 1]
        local cMid = (centers[i] + centers[i + 1]) * 0.5
        local cg = (i >= splitIdx) and edgeCg or ironCg
        for k = 1, 8 do
            local kn = (k % 8) + 1
            emitFlatQuad(cg, r0[k], r1[k], r1[kn], r0[kn], cMid, uv)
        end
    end

    -- 封口平刃端面
    local rEnd = rings[steps]
    local cEnd = centers[steps]
    local outEnd = tangs[steps]
    for k = 1, 8 do
        local kn = (k % 8) + 1
        emitFlatTri(edgeCg, cEnd, rEnd[k], rEnd[kn], outEnd, uv)
    end
end

local function makeMetal(col, rough, envI)
    return Gfx.MatMetal(col, rough, {
        envI = envI or 1.65,
        keyDir = Vector4(0.45, 0.62, -0.64, 1.65),
        rimDir = Vector4(-0.62, 0.22, -0.75, 0.95),
    })
end

function M.Create(parent)
    local pivotNode = (parent or Gfx.scene):CreateChild("MinePickaxePivot")
    local armNode = pivotNode:CreateChild("MinePickaxeArm")
    armNode.scale = Vector3(BASE_SCALE, BASE_SCALE, BASE_SCALE)

    -- 1. 胡桃木长柄（椭圆截面 + 掌心微膨）
    local woodNode = armNode:CreateChild("HandleWood")
    local woodCg = woodNode:CreateComponent("CustomGeometry")
    woodCg.castShadows = false
    woodCg:SetNumGeometries(1)
    woodCg:BeginGeometry(0, TRIANGLE_LIST)
    buildOvalLoft(woodCg, {
        { y = -0.22, rx = 0.036, rz = 0.048 },
        { y = -0.14, rx = 0.042, rz = 0.056 },
        { y = -0.02, rx = 0.039, rz = 0.052 },
        { y =  0.14, rx = 0.036, rz = 0.048 },
        { y =  0.34, rx = 0.037, rz = 0.050 },
        { y =  0.54, rx = 0.039, rz = 0.053 },
        { y =  0.70, rx = 0.043, rz = 0.058 },
        { y =  0.82, rx = 0.046, rz = 0.062 },
        { y =  0.96, rx = 0.045, rz = 0.060 },
    }, 16, 2.4, 1.2)
    appendOvalRingCap(woodCg, -0.22, 0.036, 0.048, -1, 16)
    appendOvalRingCap(woodCg,  0.96, 0.045, 0.060,  1, 16)
    woodCg:Commit()
    woodCg:SetMaterial(Gfx.MatTex(Tex.Wood("#6e4326"), 0.58, 0.0))

    -- 2. 下段暗褐皮革防滑握把
    local gripNode = armNode:CreateChild("HandleGrip")
    local gripCg = gripNode:CreateComponent("CustomGeometry")
    gripCg.castShadows = false
    gripCg:SetNumGeometries(1)
    gripCg:BeginGeometry(0, TRIANGLE_LIST)
    buildOvalLoft(gripCg, {
        { y = -0.14, rx = 0.044, rz = 0.058 },
        { y = -0.10, rx = 0.048, rz = 0.063 },
        { y = -0.06, rx = 0.044, rz = 0.058 },
        { y = -0.02, rx = 0.047, rz = 0.062 },
        { y =  0.02, rx = 0.043, rz = 0.056 },
    }, 16, 3.0, 1.0)
    gripCg:Commit()
    gripCg:SetMaterial(Gfx.MatTex(Tex.Leather("#3d2b20"), 0.74, 0.0))

    -- 3. 镐颈多层黄棕缠绳护套（6 道交替斜绕椭圆环）
    local cordNode = armNode:CreateChild("HandleCord")
    local cordCg = cordNode:CreateComponent("CustomGeometry")
    cordCg.castShadows = false
    cordCg:SetNumGeometries(1)
    cordCg:BeginGeometry(0, TRIANGLE_LIST)
    for k = 0, 5 do
        local yc = 0.675 + k * 0.022
        local tilt = ((k % 2 == 0) and 5 or -5)
        appendOvalTorus(cordCg, yc, 0.045 + k * 0.0012, 0.060 + k * 0.0014, 0.012, tilt, 16, 8)
    end
    cordCg:Commit()
    cordCg:SetMaterial(Gfx.MatTex(Tex.Leather("#8a6134"), 0.68, 0.0))

    -- 4. 仿古黄铜镐眼箍套、顶盖、下护环与尾锤帽
    local brassNode = armNode:CreateChild("BrassFittings")
    local brassCg = brassNode:CreateComponent("CustomGeometry")
    brassCg.castShadows = false
    brassCg:SetNumGeometries(1)
    brassCg:BeginGeometry(0, TRIANGLE_LIST)
    -- 镐眼包裹箍套
    buildOvalLoft(brassCg, {
        { y = 0.795, rx = 0.066, rz = 0.086 },
        { y = 0.810, rx = 0.072, rz = 0.092 },
        { y = 0.840, rx = 0.065, rz = 0.085 },
        { y = 0.915, rx = 0.065, rz = 0.085 },
        { y = 0.942, rx = 0.072, rz = 0.092 },
        { y = 0.955, rx = 0.064, rz = 0.084 },
    }, 16, 1.0, 1.0)
    -- 顶部圆顶楔帽
    buildOvalLoft(brassCg, {
        { y = 0.955, rx = 0.056, rz = 0.072 },
        { y = 0.975, rx = 0.048, rz = 0.062 },
        { y = 0.992, rx = 0.030, rz = 0.040 },
        { y = 1.000, rx = 0.004, rz = 0.005 },
    }, 16, 1.0, 1.0)
    appendOvalRingCap(brassCg, 0.795, 0.066, 0.086, -1, 16)
    -- 侧面黄铜铆钉凸饰
    appendSphereCap(brassCg,  0.066, 0.875, 0, 0.014, 0.022, 0.022, 10, 6)
    appendSphereCap(brassCg, -0.066, 0.875, 0, 0.014, 0.022, 0.022, 10, 6)
    -- 握把上护环
    buildOvalLoft(brassCg, {
        { y = 0.020, rx = 0.044, rz = 0.058 },
        { y = 0.034, rx = 0.048, rz = 0.063 },
        { y = 0.066, rx = 0.047, rz = 0.062 },
        { y = 0.080, rx = 0.043, rz = 0.056 },
    }, 16, 1.0, 1.0)
    -- 底部车削尾帽
    buildOvalLoft(brassCg, {
        { y = -0.240, rx = 0.034, rz = 0.044 },
        { y = -0.225, rx = 0.050, rz = 0.064 },
        { y = -0.195, rx = 0.052, rz = 0.067 },
        { y = -0.175, rx = 0.046, rz = 0.060 },
        { y = -0.140, rx = 0.048, rz = 0.062 },
    }, 16, 1.0, 1.0)
    appendOvalRingCap(brassCg, -0.240, 0.034, 0.044, -1, 16)
    brassCg:Commit()
    brassCg:SetMaterial(makeMetal({ 0.90, 0.72, 0.32 }, 0.24, 1.65))

    -- 5. 锻铁镐头中桥与前后镐体 + 淬火精钢刃尖
    local ironNode = armNode:CreateChild("PickIron")
    local ironCg = ironNode:CreateComponent("CustomGeometry")
    ironCg.castShadows = false
    ironCg:SetNumGeometries(1)
    ironCg:BeginGeometry(0, TRIANGLE_LIST)

    local edgeNode = armNode:CreateChild("PickEdge")
    local edgeCg = edgeNode:CreateComponent("CustomGeometry")
    edgeCg.castShadows = false
    edgeCg:SetNumGeometries(1)
    edgeCg:BeginGeometry(0, TRIANGLE_LIST)

    -- 镐眼中桥护颊（实心衔接双刃）
    local cheekPts = {
        Vector3(-0.050, 0.815, -0.075), Vector3(0.050, 0.815, -0.075),
        Vector3(0.050,  0.815,  0.075), Vector3(-0.050, 0.815,  0.075),
        Vector3(-0.048, 0.940, -0.075), Vector3(0.048,  0.940, -0.075),
        Vector3(0.048,  0.940,  0.075), Vector3(-0.048, 0.940,  0.075),
    }
    local cCen = Vector3(0, 0.878, 0)
    local cQuads = {
        { 5, 6, 7, 8 }, { 4, 3, 2, 1 },
        { 1, 2, 6, 5 }, { 2, 3, 7, 6 },
        { 3, 4, 8, 7 }, { 4, 1, 5, 8 },
    }
    for _, q in ipairs(cQuads) do
        emitFlatQuad(ironCg, cheekPts[q[1]], cheekPts[q[2]], cheekPts[q[3]], cheekPts[q[4]], cCen)
    end

    buildFrontPick(ironCg, edgeCg)
    buildRearAdze(ironCg, edgeCg)

    ironCg:Commit()
    local ironMat = makeMetal({ 0.48, 0.51, 0.56 }, 0.32, 1.55)
    ironMat:SetShaderParameter("u_forge", Variant(Vector4(0.0, 0.42, 0.0, 0.0)))
    ironCg:SetMaterial(ironMat)

    edgeCg:Commit()
    edgeCg:SetMaterial(makeMetal({ 0.84, 0.87, 0.92 }, 0.15, 1.75))

    pivotNode:SetDeepEnabled(false)

    local obj = {
        pivotNode = pivotNode,
        armNode = armNode,
        active = false,
        t = 0.0,
        dur = 0.38,
        u = 0.0,
        pitchSign = 1,
        pitch = 0.0,
        side = 1,
        strikeScale = BASE_SCALE,
        F = Vector3(0, 0, 1),
        U = Vector3(0, 1, 0),
        R = Vector3(1, 0, 0),
        baseRot = Quaternion(0, 0, 0),
        impactPivot = Vector3(0, 0, 0),
        targetTip = Vector3(0, 0, 0),
        isCrit = false,
        didBreak = false,
        impactFired = false,
        onImpact = nil,
    }

    local function applyPose(self, u)
        self.u = max(0.0, min(1.0, u))
        local side = self.side
        local windPitch = self.isCrit and -60.0 or -50.0
        local pitch, yaw, roll, scMul = 0.0, 0.0, 0.0, 1.0
        local off = Vector3(0, 0, 0)

        if self.u < IMPACT_U then
            local k = (self.u / IMPACT_U) ^ 2.2
            pitch = windPitch * (1.0 - k)
            off = self.F * (-0.20 * (1.0 - k)) + self.U * (0.08 * (1.0 - k))
            yaw = side * 6.0 * (1.0 - k)
        elseif self.u < 0.44 then
            if not self.impactFired then
                self.impactFired = true
                if self.onImpact then
                    self.onImpact(self.targetTip)
                end
            end
            local k = (self.u - IMPACT_U) / (0.44 - IMPACT_U)
            if self.didBreak then
                pitch = (self.isCrit and 4.5 or 3.0) * sin(k * PI)
                off = self.F * (0.04 * sin(k * PI))
            else
                pitch = -5.5 * (k ^ 1.2) + sin(k * PI * 4.0) * 1.4 * (1.0 - k)
                off = self.F * (-0.02 * k)
            end
        elseif self.u < 0.78 then
            local k = 1.0 - (1.0 - (self.u - 0.44) / 0.34) ^ 2.4
            local startPitch = self.didBreak and 0.0 or -5.5
            pitch = startPitch + (-34.0 - startPitch) * k
            off = self.F * (-0.24 * k) + self.U * (-0.04 * k)
            yaw = side * 8.0 * k
            roll = side * 4.0 * k
        else
            local k = ((self.u - 0.78) / 0.22) ^ 1.8
            pitch = -34.0 - 14.0 * k
            off = self.F * (-0.24 - 0.30 * k) + self.U * (-0.04 - 0.34 * k) + self.R * (0.24 * side * k)
            yaw = side * (8.0 + 8.0 * k)
            roll = side * (4.0 + 6.0 * k)
            scMul = 1.0 - 0.38 * k
        end

        local baseSc = self.strikeScale or BASE_SCALE
        local offMul = baseSc / BASE_SCALE
        self.pitch = pitch * self.pitchSign
        self.pivotNode.worldPosition = self.impactPivot + off * offMul
        self.armNode.rotation = Quaternion(self.pitch, yaw, roll)
        local sc = baseSc * scMul
        self.armNode.scale = Vector3(sc, sc, sc)
    end

    function obj:Strike(wPos, wNorm, isCrit, didBreak, onImpact)
        if not self.pivotNode or not wPos then return end
        local camX = (Gfx.cameraNode and Gfx.cameraNode.worldPosition.x) or 0.0
        local side = ((wPos.x - camX) > 0.20) and -1 or 1

        local fBase = Vector3(-0.72 * side, -0.24, 0.65):Normalized()
        local inNorm = (wNorm and wNorm:LengthSquared() > 1e-4) and (-wNorm:Normalized()) or Vector3(0, 0, 1)
        local F = (fBase * 0.80 + inNorm * 0.20):Normalized()
        if F.z < 0.55 then
            F = Vector3(F.x, F.y, 0.55):Normalized()
        end
        local uRaw = Vector3(-0.32 * side, 0.90, 0.29):Normalized()

        self.pivotNode.worldPosition = Vector3(0, 0, 0)
        self.pivotNode:LookAt(F, uRaw, TS_WORLD)
        local baseRot = self.pivotNode.worldRotation
        local R = (baseRot * Vector3(1, 0, 0)):Normalized()
        local U = (baseRot * Vector3(0, 1, 0)):Normalized()
        local fReal = (baseRot * Vector3(0, 0, 1)):Normalized()

        local tipBaseProj = (baseRot * TIP_LOCAL):DotProduct(fReal)
        local tipNegProj = (baseRot * (Quaternion(-50.0, 0, 0) * TIP_LOCAL)):DotProduct(fReal)
        self.pitchSign = (tipNegProj < tipBaseProj) and 1 or -1

        local biteDist = didBreak and (isCrit and 0.16 or 0.12) or (isCrit and 0.03 or 0.015)
        local targetTip = Vector3(wPos.x, wPos.y, wPos.z) + fReal * biteDist
        local camPos = Gfx.cameraNode and Gfx.cameraNode.worldPosition
        local camDist = camPos and (wPos - camPos):Length() or 6.4
        local distMul = max(0.92, min(1.52, camDist / 6.4))
        local strikeScale = BASE_SCALE * distMul
        self.strikeScale = strikeScale
        local impactPivot = targetTip - (baseRot * (TIP_LOCAL * strikeScale))

        self.side = side
        self.F = fReal
        self.U = U
        self.R = R
        self.baseRot = baseRot
        self.targetTip = targetTip
        self.impactPivot = impactPivot
        self.isCrit = isCrit and true or false
        self.didBreak = didBreak and true or false
        self.onImpact = onImpact
        self.impactFired = false
        self.active = true
        self.t = 0.0
        self.dur = self.isCrit and 0.44 or 0.38

        self.pivotNode:SetDeepEnabled(true)
        applyPose(self, 0.0)
    end

    function obj:SetFrac(u)
        if not self.pivotNode then return end
        self.active = true
        self.t = max(0.0, min(1.0, u)) * self.dur
        self.pivotNode:SetDeepEnabled(true)
        applyPose(self, u)
    end

    function obj:Update(dt)
        if not self.active or not self.pivotNode then return end
        self.t = self.t + dt
        local u = self.t / max(0.01, self.dur)
        if u >= 1.0 then
            self:Reset()
            return
        end
        applyPose(self, u)
    end

    function obj:Reset()
        self.active = false
        self.u = 0.0
        self.t = 0.0
        self.impactFired = false
        self.onImpact = nil
        if self.pivotNode then
            self.pivotNode:SetDeepEnabled(false)
        end
    end

    function obj:GetDebugInfo()
        local tipW = self.armNode and self.armNode:LocalToWorld(TIP_LOCAL) or Vector3(0, 0, 0)
        local pivW = self.pivotNode and self.pivotNode.worldPosition or Vector3(0, 0, 0)
        return {
            active = self.active,
            u = self.u,
            side = self.side,
            strikeScale = self.strikeScale or BASE_SCALE,
            tipWorld = tipW,
            targetTip = self.targetTip,
            pivotWorld = pivW,
            pitch = self.pitch,
        }
    end

    function obj:Destroy()
        self:Reset()
        if self.pivotNode then
            self.pivotNode:Remove()
            self.pivotNode = nil
            self.armNode = nil
        end
    end

    return obj
end

return M
