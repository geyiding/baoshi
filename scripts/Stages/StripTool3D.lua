-- 开石台 3D 锤凿双形态工具：锻钢剥石小锤（锤凿）+ 精密钢錾（精修），支持物理挥击与贴石微振
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")

local M = {}

local sin, cos, sqrt, abs, max, min, PI =
    math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.pi

local HAMMER_BASE_SCALE = 0.90
local CHISEL_BASE_SCALE = 0.92
local IMPACT_U = 0.36
local TIP_HAMMER = Vector3(0, 0.62, 0.24)
local TIP_CHISEL = Vector3(0, 0.0, 0.64)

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

local function buildLoftY(cg, stations, segs, uScale, vScale)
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
            gp[i][k] = Vector3(st.rx * ca, st.y, st.rz * sa)
            gn[i][k] = Vector3(nrX[i] * ca / max(1e-4, st.rx), ny[i], nrZ[i] * sa / max(1e-4, st.rz)):Normalized()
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

local function appendCapY(cg, y, rx, rz, dirY, segs)
    local cen = Vector3(0, y, 0)
    local n = Vector3(0, dirY, 0)
    local uvC = Vector2(0.5, 0.5)
    for k = 0, segs - 1 do
        local a0 = (k / segs) * PI * 2
        local a1 = ((k + 1) / segs) * PI * 2
        emitTri(cg, cen, n, Vector3(cos(a0) * rx, y, sin(a0) * rz), n, Vector3(cos(a1) * rx, y, sin(a1) * rz), n, uvC, uvC, uvC)
    end
end

local function buildLoftZ(cg, stations, segs, uScale, vScale)
    local ns = #stations
    local nz, nrX, nrY = {}, {}, {}
    for i = 1, ns do
        local a = stations[max(1, i - 1)]
        local b = stations[min(ns, i + 1)]
        local dz = b.z - a.z
        local drx = b.rx - a.rx
        local dry = b.ry - a.ry
        local lx = sqrt(dz * dz + drx * drx)
        local ly = sqrt(dz * dz + dry * dry)
        nz[i] = (abs(dz) > 1e-6) and (-0.5 * (drx / max(1e-5, lx) + dry / max(1e-5, ly))) or 0
        nrX[i] = dz / max(1e-5, lx)
        nrY[i] = dz / max(1e-5, ly)
    end
    local gp, gn, guv = {}, {}, {}
    for i = 1, ns do
        gp[i], gn[i], guv[i] = {}, {}, {}
        local st = stations[i]
        local u = st.z * (uScale or 2.4)
        for k = 0, segs do
            local ang = (k / segs) * PI * 2
            local ca, sa = cos(ang), sin(ang)
            gp[i][k] = Vector3(st.rx * ca, st.ry * sa, st.z)
            gn[i][k] = Vector3(nrX[i] * ca / max(1e-4, st.rx), nrY[i] * sa / max(1e-4, st.ry), nz[i]):Normalized()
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

local function appendCapZ(cg, z, rx, ry, dirZ, segs)
    local cen = Vector3(0, 0, z)
    local n = Vector3(0, 0, dirZ)
    local uvC = Vector2(0.5, 0.5)
    for k = 0, segs - 1 do
        local a0 = (k / segs) * PI * 2
        local a1 = ((k + 1) / segs) * PI * 2
        emitTri(cg, cen, n, Vector3(cos(a0) * rx, sin(a0) * ry, z), n, Vector3(cos(a1) * rx, sin(a1) * ry, z), n, uvC, uvC, uvC)
    end
end

local function makeMetal(col, rough, envI)
    return Gfx.MatMetal(col, rough, {
        envI = envI or 1.75,
        keyDir = Vector4(0.42, 0.65, -0.64, 1.65),
        rimDir = Vector4(-0.62, 0.25, -0.75, 0.95),
    })
end

local function buildHammerMesh(armNode)
    -- 1. 胡桃木短柄
    local woodCg = armNode:CreateChild("HammerWood"):CreateComponent("CustomGeometry")
    woodCg.castShadows = false
    woodCg:SetNumGeometries(1)
    woodCg:BeginGeometry(0, TRIANGLE_LIST)
    buildLoftY(woodCg, {
        { y = -0.18, rx = 0.032, rz = 0.042 },
        { y = -0.06, rx = 0.038, rz = 0.048 },
        { y =  0.14, rx = 0.033, rz = 0.042 },
        { y =  0.42, rx = 0.035, rz = 0.044 },
        { y =  0.56, rx = 0.040, rz = 0.050 },
        { y =  0.69, rx = 0.039, rz = 0.049 },
    }, 16, 2.8, 1.2)
    appendCapY(woodCg, -0.18, 0.032, 0.042, -1, 16)
    appendCapY(woodCg,  0.69, 0.039, 0.049,  1, 16)
    woodCg:Commit()
    woodCg:SetMaterial(Gfx.MatTex(Tex.Wood("#6e4326"), 0.54, 0.0))

    -- 2. 黄铜护箍与尾帽
    local brassCg = armNode:CreateChild("HammerBrass"):CreateComponent("CustomGeometry")
    brassCg.castShadows = false
    brassCg:SetNumGeometries(1)
    brassCg:BeginGeometry(0, TRIANGLE_LIST)
    buildLoftY(brassCg, {
        { y = 0.535, rx = 0.046, rz = 0.056 },
        { y = 0.555, rx = 0.050, rz = 0.060 },
        { y = 0.675, rx = 0.050, rz = 0.060 },
        { y = 0.695, rx = 0.044, rz = 0.054 },
    }, 16, 1.0, 1.0)
    buildLoftY(brassCg, {
        { y = -0.20, rx = 0.028, rz = 0.038 },
        { y = -0.18, rx = 0.040, rz = 0.050 },
        { y = -0.14, rx = 0.039, rz = 0.049 },
    }, 16, 1.0, 1.0)
    appendCapY(brassCg, -0.20, 0.028, 0.038, -1, 16)
    brassCg:Commit()
    brassCg:SetMaterial(makeMetal({ 0.92, 0.74, 0.34 }, 0.22, 1.70))

    -- 3. 锻铁锤头与淬火亮钢敲面
    local ironCg = armNode:CreateChild("HammerIron"):CreateComponent("CustomGeometry")
    ironCg.castShadows = false
    ironCg:SetNumGeometries(1)
    ironCg:BeginGeometry(0, TRIANGLE_LIST)

    local faceCg = armNode:CreateChild("HammerFace"):CreateComponent("CustomGeometry")
    faceCg.castShadows = false
    faceCg:SetNumGeometries(1)
    faceCg:BeginGeometry(0, TRIANGLE_LIST)

    -- 锤头中腰（+Z 朝前打击面，-Z 朝后楔尾）
    local yc = 0.62
    buildLoftZ(ironCg, {
        { z = -0.15, rx = 0.056, ry = 0.042 },
        { z = -0.06, rx = 0.062, ry = 0.064 },
        { z =  0.06, rx = 0.062, ry = 0.064 },
        { z =  0.17, rx = 0.058, ry = 0.058 },
    }, 8, 1.0, 1.0)
    -- 手动沿 +Y 移到 yc：用 Transform 挂载节点最省心！
    local hHeadNode = ironCg.node
    hHeadNode.position = Vector3(0, yc, 0)
    local faceNode = faceCg.node
    faceNode.position = Vector3(0, yc, 0)

    -- 扁凿尾端（-Z = -0.15 -> -0.25）
    local uv = Vector2(0, 0)
    local backBase = {
        Vector3(-0.046,  0.034, -0.145), Vector3(0.046,  0.034, -0.145),
        Vector3( 0.046, -0.034, -0.145), Vector3(-0.046, -0.034, -0.145),
    }
    local backTip = {
        Vector3(-0.054,  0.008, -0.255), Vector3(0.054,  0.008, -0.255),
        Vector3( 0.054, -0.008, -0.255), Vector3(-0.054, -0.008, -0.255),
    }
    local cenB = Vector3(0, 0, -0.19)
    for k = 1, 4 do
        local kn = (k % 4) + 1
        emitFlatQuad(ironCg, backBase[k], backTip[k], backTip[kn], backBase[kn], cenB, uv)
    end
    emitFlatQuad(faceCg, backTip[1], backTip[2], backTip[3], backTip[4], cenB, uv)

    -- 前部淬火亮钢锤面（z = 0.168 -> 0.24）
    buildLoftZ(faceCg, {
        { z = 0.168, rx = 0.060, ry = 0.060 },
        { z = 0.228, rx = 0.064, ry = 0.064 },
        { z = 0.242, rx = 0.054, ry = 0.054 },
    }, 12, 1.0, 1.0)
    appendCapZ(faceCg, 0.242, 0.054, 0.054, 1, 12)

    ironCg:Commit()
    ironCg:SetMaterial(makeMetal({ 0.44, 0.48, 0.54 }, 0.34, 1.55))
    faceCg:Commit()
    faceCg:SetMaterial(makeMetal({ 0.88, 0.90, 0.95 }, 0.14, 1.85))
end

local function buildChiselMesh(armNode)
    -- 精密钢錾沿 +Z 指向 TIP_CHISEL (0, 0, 0.64)
    local woodCg = armNode:CreateChild("ChiselWood"):CreateComponent("CustomGeometry")
    woodCg.castShadows = false
    woodCg:SetNumGeometries(1)
    woodCg:BeginGeometry(0, TRIANGLE_LIST)
    buildLoftZ(woodCg, {
        { z = -0.34, rx = 0.028, ry = 0.028 },
        { z = -0.22, rx = 0.044, ry = 0.044 },
        { z = -0.05, rx = 0.036, ry = 0.036 },
        { z =  0.14, rx = 0.040, ry = 0.040 },
    }, 16, 2.8, 1.0)
    appendCapZ(woodCg, -0.34, 0.028, 0.028, -1, 16)
    woodCg:Commit()
    woodCg:SetMaterial(Gfx.MatTex(Tex.Wood("#6e4326"), 0.52, 0.0))

    local brassCg = armNode:CreateChild("ChiselBrass"):CreateComponent("CustomGeometry")
    brassCg.castShadows = false
    brassCg:SetNumGeometries(1)
    brassCg:BeginGeometry(0, TRIANGLE_LIST)
    buildLoftZ(brassCg, {
        { z = 0.13, rx = 0.044, ry = 0.044 },
        { z = 0.16, rx = 0.048, ry = 0.048 },
        { z = 0.22, rx = 0.042, ry = 0.042 },
        { z = 0.24, rx = 0.032, ry = 0.032 },
    }, 16, 1.0, 1.0)
    brassCg:Commit()
    brassCg:SetMaterial(makeMetal({ 0.92, 0.74, 0.34 }, 0.20, 1.75))

    local steelCg = armNode:CreateChild("ChiselSteel"):CreateComponent("CustomGeometry")
    steelCg.castShadows = false
    steelCg:SetNumGeometries(1)
    steelCg:BeginGeometry(0, TRIANGLE_LIST)
    buildLoftZ(steelCg, {
        { z = 0.23, rx = 0.024, ry = 0.024 },
        { z = 0.44, rx = 0.020, ry = 0.020 },
        { z = 0.58, rx = 0.011, ry = 0.011 },
        { z = 0.64, rx = 0.002, ry = 0.002 },
    }, 8, 1.0, 1.0)
    appendCapZ(steelCg, 0.64, 0.002, 0.002, 1, 8)
    steelCg:Commit()
    steelCg:SetMaterial(makeMetal({ 0.90, 0.93, 0.97 }, 0.12, 1.85))
end

function M.Create(parent)
    local rootNode = (parent or Gfx.scene):CreateChild("StripTool3DRoot")
    local hammerPivot = rootNode:CreateChild("StripHammerPivot")
    local hammerArm = hammerPivot:CreateChild("StripHammerArm")
    hammerArm.scale = Vector3(HAMMER_BASE_SCALE, HAMMER_BASE_SCALE, HAMMER_BASE_SCALE)
    buildHammerMesh(hammerArm)

    local chiselPivot = rootNode:CreateChild("StripChiselPivot")
    local chiselArm = chiselPivot:CreateChild("StripChiselArm")
    chiselArm.scale = Vector3(CHISEL_BASE_SCALE, CHISEL_BASE_SCALE, CHISEL_BASE_SCALE)
    buildChiselMesh(chiselArm)

    hammerPivot:SetDeepEnabled(false)
    chiselPivot:SetDeepEnabled(false)

    local obj = {
        rootNode = rootNode,
        hammerPivot = hammerPivot,
        hammerArm = hammerArm,
        chiselPivot = chiselPivot,
        chiselArm = chiselArm,
        swingActive = false,
        swingT = 0,
        swingDur = 0.24,
        swingU = 0,
        side = 1,
        pitchSign = 1,
        F = Vector3(0, 0, 1),
        U = Vector3(0, 1, 0),
        R = Vector3(1, 0, 0),
        impactPivot = Vector3(0, 0, 0),
        impactFired = false,
        onImpact = nil,
        chiselActive = false,
        chiselReleasing = false,
        chiselReleaseT = 0,
        chiselTime = 0,
        chiselBasePos = Vector3(0, 0, 0),
        chiselDir = Vector3(0, 0, 1),
    }

    local function applyHammerPose(self, u)
        self.swingU = max(0.0, min(1.0, u))
        local side = self.side
        local pitch, yaw, roll, scMul = 0.0, 0.0, 0.0, 1.0
        local off = Vector3(0, 0, 0)
        if self.swingU < IMPACT_U then
            local k = (self.swingU / IMPACT_U) ^ 2.1
            pitch = -48.0 * (1.0 - k)
            off = self.F * (-0.16 * (1.0 - k)) + self.U * (0.06 * (1.0 - k))
            yaw = side * 6.0 * (1.0 - k)
        elseif self.swingU < 0.62 then
            if not self.impactFired then
                self.impactFired = true
                if self.onImpact then
                    local fn = self.onImpact
                    self.onImpact = nil
                    fn()
                end
            end
            local k = (self.swingU - IMPACT_U) / (0.62 - IMPACT_U)
            pitch = -12.0 * (k ^ 1.2)
            off = self.F * (-0.03 * k)
        else
            local k = ((self.swingU - 0.62) / 0.38) ^ 1.5
            pitch = -12.0 - 28.0 * k
            off = self.F * (-0.03 - 0.24 * k) + self.U * (-0.18 * k) + self.R * (0.18 * side * k)
            yaw = side * (6.0 * k)
            scMul = 1.0 - 0.36 * k
        end
        self.hammerPivot.worldPosition = self.impactPivot + off
        self.hammerArm.rotation = Quaternion(pitch * self.pitchSign, yaw, roll)
        local sc = HAMMER_BASE_SCALE * scMul
        self.hammerArm.scale = Vector3(sc, sc, sc)
    end

    function obj:FlushPendingImpact()
        if self.swingActive and not self.impactFired and self.onImpact then
            self.impactFired = true
            local fn = self.onImpact
            self.onImpact = nil
            fn()
        end
    end

    function obj:SwingAt(wPos, wNorm, onImpact)
        if not self.hammerPivot or not wPos then return end
        self:FlushPendingImpact()
        self.chiselActive = false
        self.chiselReleasing = false
        if self.chiselPivot then self.chiselPivot:SetDeepEnabled(false) end

        local camX = (Gfx.cameraNode and Gfx.cameraNode.worldPosition.x) or 0.0
        local side = ((wPos.x - camX) > 0.12) and -1 or 1
        local fBase = Vector3(-0.62 * side, -0.22, 0.75):Normalized()
        local inNorm = (wNorm and wNorm:LengthSquared() > 1e-4) and (-wNorm:Normalized()) or Vector3(0, 0, 1)
        local F = (fBase * 0.76 + inNorm * 0.24):Normalized()
        if F.z < 0.45 then
            F = Vector3(F.x, F.y, 0.45):Normalized()
        end
        local uRaw = Vector3(-0.28 * side, 0.92, 0.26):Normalized()

        self.hammerPivot.worldPosition = Vector3(0, 0, 0)
        self.hammerPivot:LookAt(F, uRaw, TS_WORLD)
        local baseRot = self.hammerPivot.worldRotation
        local R = (baseRot * Vector3(1, 0, 0)):Normalized()
        local U = (baseRot * Vector3(0, 1, 0)):Normalized()
        local fReal = (baseRot * Vector3(0, 0, 1)):Normalized()

        local tipBaseProj = (baseRot * TIP_HAMMER):DotProduct(fReal)
        local tipNegProj = (baseRot * (Quaternion(-48.0, 0, 0) * TIP_HAMMER)):DotProduct(fReal)
        self.pitchSign = (tipNegProj < tipBaseProj) and 1 or -1

        local targetTip = Vector3(wPos.x, wPos.y, wPos.z) + fReal * 0.02
        self.impactPivot = targetTip - (baseRot * (TIP_HAMMER * HAMMER_BASE_SCALE))
        self.side = side
        self.F = fReal
        self.U = U
        self.R = R
        self.onImpact = onImpact
        self.impactFired = false
        self.swingActive = true
        self.swingT = 0
        self.hammerPivot:SetDeepEnabled(true)
        applyHammerPose(self, 0.0)
    end

    function obj:EngageChisel(wPos, wNorm)
        if not self.chiselPivot or not wPos then return end
        self:FlushPendingImpact()
        if self.hammerPivot then self.hammerPivot:SetDeepEnabled(false) end
        self.swingActive = false

        local camX = (Gfx.cameraNode and Gfx.cameraNode.worldPosition.x) or 0.0
        local side = ((wPos.x - camX) > 0.10) and -1 or 1
        local fBase = Vector3(-0.56 * side, 0.34, 0.75):Normalized()
        local inNorm = (wNorm and wNorm:LengthSquared() > 1e-4) and (-wNorm:Normalized()) or Vector3(0, 0, 1)
        local F = (fBase * 0.72 + inNorm * 0.28):Normalized()
        if F.z < 0.38 then
            F = Vector3(F.x, F.y, 0.38):Normalized()
        end

        self.chiselPivot.worldPosition = Vector3(0, 0, 0)
        self.chiselPivot:LookAt(F, Vector3(0, 1, 0), TS_WORLD)
        local baseRot = self.chiselPivot.worldRotation
        local fReal = (baseRot * Vector3(0, 0, 1)):Normalized()
        local tipW = Vector3(wPos.x, wPos.y, wPos.z) + inNorm * 0.015
        self.chiselBasePos = tipW - (baseRot * (TIP_CHISEL * CHISEL_BASE_SCALE))
        self.chiselDir = fReal
        self.chiselPivot.worldPosition = self.chiselBasePos
        self.chiselArm.scale = Vector3(CHISEL_BASE_SCALE, CHISEL_BASE_SCALE, CHISEL_BASE_SCALE)
        self.chiselActive = true
        self.chiselReleasing = false
        self.chiselReleaseT = 0
        self.chiselPivot:SetDeepEnabled(true)
    end

    function obj:ReleaseChisel()
        if self.chiselActive then
            self.chiselActive = false
            self.chiselReleasing = true
            self.chiselReleaseT = 0
        end
    end

    function obj:SetHammerFrac(u)
        if not self.hammerPivot then return end
        self.swingActive = true
        self.swingT = max(0.0, min(1.0, u)) * self.swingDur
        self.hammerPivot:SetDeepEnabled(true)
        applyHammerPose(self, u)
    end

    function obj:Update(dt)
        if self.swingActive and self.hammerPivot then
            self.swingT = self.swingT + dt
            local u = self.swingT / max(0.01, self.swingDur)
            if u >= 1.0 then
                self:FlushPendingImpact()
                self.swingActive = false
                self.hammerPivot:SetDeepEnabled(false)
            else
                applyHammerPose(self, u)
            end
        end
        if self.chiselActive and self.chiselPivot then
            self.chiselTime = self.chiselTime + dt
            local jab = (sin(self.chiselTime * 72.0) * 0.5 + 0.5) * 0.025
            self.chiselPivot.worldPosition = self.chiselBasePos + self.chiselDir * (-jab)
        elseif self.chiselReleasing and self.chiselPivot then
            self.chiselReleaseT = self.chiselReleaseT + dt
            local k = min(1.0, self.chiselReleaseT / 0.14)
            self.chiselPivot.worldPosition = self.chiselBasePos + self.chiselDir * (-0.32 * k)
            local sc = CHISEL_BASE_SCALE * (1.0 - 0.35 * k)
            self.chiselArm.scale = Vector3(sc, sc, sc)
            if k >= 1.0 then
                self.chiselReleasing = false
                self.chiselPivot:SetDeepEnabled(false)
            end
        end
    end

    function obj:Reset()
        self:FlushPendingImpact()
        self.swingActive = false
        self.chiselActive = false
        self.chiselReleasing = false
        if self.hammerPivot then self.hammerPivot:SetDeepEnabled(false) end
        if self.chiselPivot then self.chiselPivot:SetDeepEnabled(false) end
    end

    function obj:Destroy()
        self:Reset()
        if self.rootNode then
            self.rootNode:Remove()
            self.rootNode = nil
        end
        self.hammerPivot = nil
        self.hammerArm = nil
        self.chiselPivot = nil
        self.chiselArm = nil
    end

    return obj
end

return M
