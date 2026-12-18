-- 矿洞后台分帧预加载 + 启动热身 + 常驻灯光特效Rig（单一深岩老坑 · 3层纵深矿壁）
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")
local Fx = require("Core/Fx")
local Field = require("Rock/Field")
local RockMat = require("Rock/RockMat")
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local Pack = require("Core/Pack")
local Config = require("Config")
local Store = require("Core/Store")
local MineData = require("Data/MineData")
local MetalData = require("Data/MetalData")
local MineFx = require("Stages/MineFx")
local MinePickaxe = require("Stages/MinePickaxe")

local M = {}

local min, max, floor, sin, abs, sqrt =
    math.min, math.max, math.floor, math.sin, math.abs, math.sqrt

local holder = nil
local rigCache = nil
local warmupStep = 0
local warmupHolder = nil
local warmupHoldFrames = 0

local activeDistrict = "local_pit"
local baseSeed = ((os.time() * 97 + math.random(1, 999)) % 99999)
---@type table<integer, table>
local floorCache = {}     -- [floorNum] = job
---@type integer[]
local queue = {}     -- ordered floorNum list to step
local paused = false

local GRID_NX, GRID_NY, GRID_NZ = 26, 36, 26
local GRID_CELL = 0.23
local GRID_OX, GRID_OY, GRID_OZ = -2.875, -4.025, -1.40

local WALL_MAT_OPTS = {
    scale = 2.8,
    bump = 0.56,
    rough = 0.86,
    wetDarken = 0.80,
    sparkle = 0.0,
    hardRock = 1.0,
    strata = 0.44,
    crease = 0.92,
    crack = 1.0,
}

local function ridge(x, y, s)
    return 1.0 - abs(Field.Fbm(x, y, 0.5, 3, s)) * 2.0
end

function M.SurfZ(x, y)
    local z = -0.54 * Field.Fbm(x * 0.24, y * 0.24, 0.5, 3, 3)
    z = z - 0.34 * ridge(x * 0.55, y * 0.55, 5)
    local layer = y * 0.65 + 0.88 * Field.Fbm(x * 0.26, y * 0.26, 1.5, 2, 7)
    local f = layer - floor(layer)
    z = z - (0.30 * (f ^ 3) - 0.13)
    z = z - 0.10 * Field.Fbm(x * 1.4, y * 1.4, 2.5, 2, 9)
    local side = max(0, min(1, (abs(x) - 1.35) / 1.4)) ^ 1.5
    local top = max(0, min(1, (y - 2.35) / 1.4)) ^ 1.5
    z = z - 1.05 * side - 0.85 * top
    return max(-1.00, min(0.95, z))
end

local function makeBoxBeam(parent, sx, sy, sz, pos, rotZ, mat, nodeName)
    local n = parent:CreateChild(nodeName or "Beam")
    n.position = pos
    n.rotation = Quaternion(0, 0, rotZ)
    local cg = n:CreateComponent("CustomGeometry")
    cg.castShadows = false
    local hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
    local vertGrain = (sy > sx)
    local uX = max(1, floor(sx * 1.2 + 0.5))
    local vY = max(1, floor(sy * 1.2 + 0.5))
    local uZ = max(1, floor(sz * 1.2 + 0.5))
    local faces = {
        { Vector3(0, 0, -1), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz), uX, vY },
        { Vector3(0, 0, 1), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz), uX, vY },
        { Vector3(-1, 0, 0), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz), uZ, vY },
        { Vector3(1, 0, 0), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(hx, -hy, hz), uZ, vY },
        { Vector3(0, 1, 0), Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), uX, uZ },
        { Vector3(0, -1, 0), Vector3(-hx, -hy, hz), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), uX, uZ },
    }
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for fi, f in ipairs(faces) do
        local nrm, a, b, c, d, uu, vv = f[1], f[2], f[3], f[4], f[5], f[6], f[7]
        local t0, t1, t2, t3
        if vertGrain and fi <= 4 then
            t0 = Vector2(0, 0)
            t1 = Vector2(vv, 0)
            t2 = Vector2(vv, uu)
            t3 = Vector2(0, uu)
        else
            t0 = Vector2(0, vv)
            t1 = Vector2(0, 0)
            t2 = Vector2(uu, 0)
            t3 = Vector2(uu, vv)
        end
        cg:DefineVertex(a); cg:DefineNormal(nrm); cg:DefineTexCoord(t0)
        cg:DefineVertex(b); cg:DefineNormal(nrm); cg:DefineTexCoord(t1)
        cg:DefineVertex(c); cg:DefineNormal(nrm); cg:DefineTexCoord(t2)
        cg:DefineVertex(a); cg:DefineNormal(nrm); cg:DefineTexCoord(t0)
        cg:DefineVertex(c); cg:DefineNormal(nrm); cg:DefineTexCoord(t2)
        cg:DefineVertex(d); cg:DefineNormal(nrm); cg:DefineTexCoord(t3)
    end
    cg:Commit()
    cg:SetMaterial(mat)
    return n
end

function M.GetRig()
    if rigCache and rigCache.root and rigCache.root.scene then
        return rigCache
    end
    if not Gfx.scene then return nil end

    local rigRoot = Gfx.scene:CreateChild("MineRigHolder")
    rigRoot.position = Vector3(0, 0, 0)

    local headNode = rigRoot:CreateChild("Headlamp")
    headNode.position = Vector3(2.4, 3.0, -5.8)
    headNode:LookAt(Vector3(-0.2, -0.2, 0.2))
    local headLight = headNode:CreateComponent("Light")
    headLight.lightType = LIGHT_SPOT
    headLight.color = Color(1.0, 0.95, 0.88)
    headLight.brightness = 9.5
    headLight.range = 32
    headLight.fov = 76
    headLight.castShadows = false

    local woodMat = Gfx.MatTex(Tex.Wood("#7a5436"), 0.76, 0.0)
    makeBoxBeam(rigRoot, 0.44, 7.6, 0.48, Vector3(-1.82, -0.08, -1.65), -1.2, woodMat)
    makeBoxBeam(rigRoot, 0.44, 7.6, 0.48, Vector3(1.82, -0.08, -1.65), 1.2, woodMat)
    makeBoxBeam(rigRoot, 5.2, 0.44, 0.56, Vector3(0, 2.74, -1.65), -0.5, woodMat)
    makeBoxBeam(rigRoot, 0.26, 1.12, 0.28, Vector3(-1.38, 2.24, -1.65), -45, woodMat)
    makeBoxBeam(rigRoot, 0.26, 1.12, 0.28, Vector3(1.38, 2.24, -1.65), 45, woodMat)

    local darkRockMat = Gfx.MatPBR({ 0.055, 0.065, 0.085 }, 0.96, 0.0)
    makeBoxBeam(rigRoot, 1.25, 9.4, 0.85, Vector3(-2.60, 0, -1.78), 0, darkRockMat, "CaveFlank")
    makeBoxBeam(rigRoot, 1.25, 9.4, 0.85, Vector3(2.60, 0, -1.78), 0, darkRockMat, "CaveFlank")
    makeBoxBeam(rigRoot, 2.50, 2.00, 0.90, Vector3(-1.68, 3.76, -1.72), 12, darkRockMat, "CaveRoof")
    makeBoxBeam(rigRoot, 2.90, 2.00, 0.90, Vector3(0.0, 3.82, -1.70), -3, darkRockMat, "CaveRoof")
    makeBoxBeam(rigRoot, 2.50, 2.00, 0.90, Vector3(1.68, 3.76, -1.72), -12, darkRockMat, "CaveRoof")

    local floorMat = Gfx.MatPBR({ 0.14, 0.13, 0.13 }, 0.96, 0.0)
    makeBoxBeam(rigRoot, 5.4, 0.72, 2.6, Vector3(0, -3.55, -1.05), 0, floorMat, "CaveFloor")
    local rubbleMat = Gfx.MatPBR({ 0.20, 0.23, 0.27 }, 0.92, 0.0)
    local rubbles = {
        { -1.44, -3.16, -1.32, 0.30, 0.14, 0.24, -14 },
        { -1.04, -3.13, -1.04, 0.34, 0.16, 0.26, 18 },
        { -0.58, -3.17, -1.36, 0.26, 0.12, 0.22, -8 },
        { -0.14, -3.14, -1.16, 0.22, 0.11, 0.20, 24 },
        {  0.34, -3.16, -1.28, 0.28, 0.13, 0.22, -19 },
        {  0.76, -3.12, -1.08, 0.36, 0.16, 0.28, 12 },
        {  1.18, -3.15, -1.32, 0.30, 0.15, 0.24, -22 },
        {  1.46, -3.11, -1.18, 0.26, 0.14, 0.22, 9 },
    }
    for _, rb in ipairs(rubbles) do
        makeBoxBeam(rigRoot, rb[4], rb[5], rb[6], Vector3(rb[1], rb[2], rb[3]), rb[7], rubbleMat, "CaveRubble")
    end

    local ln = rigRoot:CreateChild("Lantern")
    ln.position = Vector3(-1.32, 1.80, -1.92)
    local ll = ln:CreateComponent("Light")
    ll.lightType = LIGHT_POINT
    ll.color = Color(1.0, 0.74, 0.36)
    ll.brightness = 5.2
    ll.range = 10.5

    local debris = Fx.Debris.new(rigRoot, { max = 44, size = 0.075, floorY = -3.1, color = { 0.46, 0.48, 0.50 } })
    local dust = Fx.Puffs.new(rigRoot, { max = 80, size = 0.65, color = { 0.58, 0.60, 0.62 }, opacity = 0.32, drag = 1.4, gravity = -0.04 })
    local sparks = Fx.Puffs.new(rigRoot, { max = 48, size = 0.09, color = { 1.0, 0.84, 0.56 }, additive = true, opacity = 0.82, drag = 3.0, gravity = 4.2 })
    local gemSparks = Fx.Puffs.new(rigRoot, { max = 48, size = 0.20, color = { 1.0, 1.0, 1.0 }, additive = true, opacity = 0.98, drag = 2.1, gravity = 2.6 })
    local motes = Fx.Puffs.new(rigRoot, { max = 28, size = 0.08, color = { 0.74, 0.72, 0.68 }, additive = false, opacity = 0.14, drag = 0.2, gravity = -0.01 })
    local lightFx = MineFx.NewLightFx(rigRoot)
    local pickaxe = MinePickaxe.Create(rigRoot)

    rigRoot:SetDeepEnabled(false)

    local rig = {
        root = rigRoot,
        headNode = headNode,
        headLight = headLight,
        lantern = ll,
        lanternHookPos = Vector3(-1.32, 2.38, -1.72),
        spotCornerPos = Vector3(1.48, 2.34, -1.65),
        debris = debris,
        dust = dust,
        sparks = sparks,
        gemSparks = gemSparks,
        motes = motes,
        lightFx = lightFx,
        pickaxe = pickaxe,
    }
    function rig.Reset()
        if rig.debris then rig.debris:Reset() end
        if rig.dust then rig.dust:Reset() end
        if rig.sparks then rig.sparks:Reset() end
        if rig.gemSparks then rig.gemSparks:Reset() end
        if rig.motes then rig.motes:Reset() end
        if rig.lightFx then rig.lightFx:Reset() end
        if rig.pickaxe then rig.pickaxe:Reset() end
    end

    rigCache = rig
    return rigCache
end

local function spawnShaderWarmup()
    if warmupHolder or not Gfx.scene then return end
    local wh = Gfx.scene:CreateChild("ShaderWarmupHolder")
    wh.position = Vector3(0, 0, 2.5)
    wh.scale = Vector3(0.0004, 0.0004, 0.0004)

    local function addProxyTri(name, mat)
        if not mat then return end
        local n = wh:CreateChild(name)
        local cg = n:CreateComponent("CustomGeometry")
        cg.castShadows = false
        cg:SetNumGeometries(1)
        cg:BeginGeometry(0, TRIANGLE_LIST)
        local nrm = Vector3(0, 0, -1)
        local c = Color(1, 1, 1, 1)
        cg:DefineVertex(Vector3(0, 1, 0)); cg:DefineNormal(nrm); cg:DefineColor(c); cg:DefineTexCoord(Vector2(0, 0))
        cg:DefineVertex(Vector3(1, -1, 0)); cg:DefineNormal(nrm); cg:DefineColor(c); cg:DefineTexCoord(Vector2(1, 1))
        cg:DefineVertex(Vector3(-1, -1, 0)); cg:DefineNormal(nrm); cg:DefineColor(c); cg:DefineTexCoord(Vector2(0, 1))
        cg:Commit()
        cg:SetMaterial(mat)
    end

    local rm = RockMat.Create(WALL_MAT_OPTS)
    addProxyTri("WarmRock", rm and rm.opaque)
    local jRough = JadeData.MakeJadeRough(7, { stone = "jade", zhong = 0.7, hue = "green", colorAmt = 0.6 })
    addProxyTri("WarmJade", JadeMat.BoulderMaterial(jRough))
    addProxyTri("WarmMetal", Gfx.MatMetal({ 1.0, 0.80, 0.22 }, 0.14, { envI = 2.6 }))
    local bmWarm = Material:new()
    if bmWarm.SetSurfaceShader and bmWarm:SetSurfaceShader("Shaders/BLGL/Bead.shader") then
        local envTex = Gfx.EnvAtlas("color")
        if envTex then bmWarm:SetSurfaceTexture("env_atlas", envTex) end
        addProxyTri("WarmBead", bmWarm)
    end

    warmupHolder = wh
    warmupHoldFrames = 3
end

local function stepWarmup()
    if warmupStep >= 4 then return end
    warmupStep = warmupStep + 1
    if warmupStep == 1 then
        Tex.Wood("#7a5436")
        Tex.Wood("#6e4326")
        Tex.Leather("#8a6134")
        Tex.Leather("#3d2b20")
        Tex.Dot()
    elseif warmupStep == 2 then
        Tex.StarFlare()
        Tex.GlowRing()
        cache:GetResource("Model", "Models/Cylinder.mdl")
        cache:GetResource("Sound", "Sounds/loop_cave.wav")
    elseif warmupStep == 3 then
        M.GetRig()
    elseif warmupStep == 4 then
        spawnShaderWarmup()
    end
end

local function ensureHolder()
    if holder and holder.scene then return holder end
    if not Gfx.scene then return nil end
    holder = Gfx.scene:CreateChild("MinePreloadHolder")
    holder.position = Vector3(0, 0, 0)
    holder:SetDeepEnabled(false)
    return holder
end

local function destroyJob(job)
    if not job then return end
    if job.field then job.field:Destroy(); job.field = nil end
    if job.floorRoot then job.floorRoot:Remove(); job.floorRoot = nil end
end

local function clampVal(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

local function samplePolyline(pts, t)
    local n = #pts
    if n == 0 then return 0, 0, 0 end
    if n == 1 then return pts[1].x, pts[1].y, pts[1].z end
    t = clampVal(t, 0.0, 1.0)
    local segF = t * (n - 1)
    local idx = min(n - 1, max(1, floor(segF) + 1))
    local u = segF - (idx - 1)
    local a, b = pts[idx], pts[idx + 1]
    return a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u, a.z + (b.z - a.z) * u
end

local function makeRng(seed)
    local s = floor(tonumber(seed) or 12345) % 2147483647
    if s <= 0 then s = 12345 end
    for _ = 1, 4 do
        s = (s * 48271) % 2147483647
    end
    return function()
        s = (s * 48271) % 2147483647
        return (s - 1) / 2147483646
    end
end

local function buildVeins(seed)
    local flip = (seed % 2 == 0) and 1 or -1
    local function jit(tag)
        return Field.VNoise(tag * 1.37, seed * 0.17, 0.5, seed) * 0.18
    end
    local function pt(x, y, depthAdd, useAbsZ)
        x = clampVal(x, -1.92, 1.92)
        y = clampVal(y, -2.85, 2.55)
        local sz = M.SurfZ(x, y)
        local z = useAbsZ and min(3.15, depthAdd) or min(3.15, sz + depthAdd)
        return { x = x, y = y, z = z }
    end

    local v1 = {
        id = 1,
        kind = "quartz",
        matId = 1,
        radius = 0.36,
        pts = {
            pt(-1.82 * flip, 2.15, 0.02),
            pt(-0.85 * flip + jit(1) * 0.45, 1.15 + jit(2) * 0.45, 0.05),
            pt(0.05 * flip + jit(3) * 0.40, 0.12 + jit(4) * 0.40, 0.14),
            pt(0.92 * flip + jit(5) * 0.45, -1.10 + jit(6) * 0.45, 0.06),
            pt(1.82 * flip, -2.35, 0.04),
        },
    }
    local v2 = {
        id = 2,
        kind = "jade",
        matId = 4,
        radius = 0.31,
        pts = {
            pt(1.82 * flip, 0.95, 0.03),
            pt(0.88 * flip + jit(7) * 0.45, 0.22 + jit(8) * 0.45, 0.05),
            pt(-0.10 * flip + jit(9) * 0.40, -0.78 + jit(10) * 0.40, 0.16),
            pt(-0.98 * flip + jit(11) * 0.45, -1.62 + jit(12) * 0.45, 0.06),
            pt(-1.82 * flip, -2.42, 0.04),
        },
    }
    local v3Kind = (seed % 3 == 0) and "quartz" or "jade"
    local v3Branch = v2.pts[3]
    local v3 = {
        id = 3,
        kind = v3Kind,
        matId = (v3Kind == "quartz") and 1 or 4,
        radius = 0.25,
        pts = {
            { x = v3Branch.x, y = v3Branch.y, z = v3Branch.z },
            pt(-0.08 * flip + jit(13), -0.05 + jit(14), 1.15),
            pt(0.08 * flip + jit(15), 0.52 + jit(16), 1.92),
            pt(0.12 * flip, 0.95, 2.45),
        },
    }
    local v4Branch = v1.pts[3]
    local v4 = {
        id = 4,
        kind = "quartz",
        matId = 1,
        radius = 0.24,
        pts = {
            { x = v4Branch.x, y = v4Branch.y, z = v4Branch.z },
            pt(0.10 * flip + jit(17), -0.45 + jit(18), 1.25),
            pt(-0.15 * flip, -1.42, 2.50),
        },
    }

    local veins = { v1, v2, v3, v4 }
    local flatSegs = {}
    for _, v in ipairs(veins) do
        local selvR = v.radius + 0.16
        for k = 1, #v.pts - 1 do
            local a, b = v.pts[k], v.pts[k + 1]
            local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
            local len2 = max(1e-6, dx * dx + dy * dy + dz * dz)
            flatSegs[#flatSegs + 1] = {
                ax = a.x, ay = a.y, az = a.z,
                dx = dx, dy = dy, dz = dz,
                invLen2 = 1.0 / len2,
                r = v.radius,
                selvR = selvR,
                matId = v.matId,
                minX = min(a.x, b.x) - selvR - 0.12,
                maxX = max(a.x, b.x) + selvR + 0.12,
                minY = min(a.y, b.y) - selvR - 0.12,
                maxY = max(a.y, b.y) + selvR + 0.12,
                minZ = min(a.z, b.z) - selvR - 0.12,
                maxZ = max(a.z, b.z) + selvR + 0.12,
            }
        end
    end

    local outcrops = {
        Vector3(v1.pts[2].x, v1.pts[2].y, v1.pts[2].z),
        Vector3(v2.pts[2].x, v2.pts[2].y, v2.pts[2].z),
        Vector3(v1.pts[3].x, v1.pts[3].y, v1.pts[3].z),
    }
    return veins, flatSegs, outcrops
end

function M.MakeTutorialRough(seed)
    local rough = JadeData.MakeJadeRough(tonumber(seed) or 101, {
        stone = "jade", rind = "huangsha", songhua = true,
        zhong = 0.28, hue = "green", colorAmt = 0.38,
    })
    rough.cracks = {}
    rough.crack = nil
    rough.J = rough.J or {}
    rough.J.cotton = 0.05
    rough.J.dirt = 0
    rough.J.moss = 0
    rough.size = 0.78
    rough.lump = 0.94
    rough.shapeId = "s1x1"
    rough.surfaceZhong = rough.zhong
    rough.tutorialRough = true
    return rough
end

local function createJob(floorNum, rareBonus, districtId, forcedSeed, seamIdx, baseDepthM)
    local h = ensureHolder()
    if not h then return nil end

    local dId = "local_pit"
    local seam = floor(tonumber(seamIdx) or max(0, floorNum - 1))
    local baseM = tonumber(baseDepthM) or (seam * MineData.SHAFT_SLAB_M)
    local st = MineData.GetStratum(baseM, dId)
    local seed = forcedSeed and floor(forcedSeed) or (((baseSeed + floorNum * 313) % 89999) + 1000)
    local rng = makeRng(seed)
    local floorRoot = h:CreateChild("Floor" .. tostring(floorNum))
    floorRoot:SetDeepEnabled(false)

    local veins, flatSegs, outcrops = buildVeins(seed)

    local placed = {}
    local function tryPlace(xMin, xMax, yMin, yMax, r, depthMin, depthMax, pad, mustPlace)
        for attempt = 1, (mustPlace and 90 or 45) do
            local useFull = mustPlace and attempt > 45
            local ax0 = useFull and -1.28 or xMin
            local ax1 = useFull and 1.28 or xMax
            local ay0 = useFull and -2.05 or yMin
            local ay1 = useFull and 2.05 or yMax
            local usePad = useFull and 0.10 or (pad or 0.30)
            local x = ax0 + rng() * (ax1 - ax0)
            local y = ay0 + rng() * (ay1 - ay0)
            local depth = depthMin + rng() * (depthMax - depthMin)
            local pos = Vector3(x, y, min(3.22, M.SurfZ(x, y) + r + depth))
            local ok = true
            for _, q in ipairs(placed) do
                if (q.pos - pos):Length() <= q.r + r + usePad then
                    ok = false
                    break
                end
            end
            if ok then
                placed[#placed + 1] = { pos = pos, r = r }
                return pos
            end
        end
        if mustPlace then
            local x = (xMin + xMax) * 0.5
            local y = (yMin + yMax) * 0.5
            local pos = Vector3(x, y, min(3.22, M.SurfZ(x, y) + r + depthMin))
            placed[#placed + 1] = { pos = pos, r = r }
            return pos
        end
        return nil
    end

    local function tryPlaceOnVein(vein, tMin, tMax, r, jitterXY, jitterZ, pad, depthMin, depthMax, mustPlace)
        local jxy = jitterXY or 0.18
        local jz = jitterZ or 0.16
        local uPad = pad or 0.24
        for attempt = 1, 36 do
            local t = tMin + rng() * (tMax - tMin)
            local vx, vy, vz = samplePolyline(vein.pts, t)
            local shrink = (attempt > 20) and 0.10 or jxy
            local x = clampVal(vx + (rng() * 2 - 1) * shrink, -1.28, 1.28)
            local y = clampVal(vy + (rng() * 2 - 1) * shrink, -2.02, 1.92)
            local sz = M.SurfZ(x, y)
            local z
            if depthMin then
                local lo = sz + r + depthMin
                local hi = sz + r + (depthMax or (depthMin + 0.35))
                z = clampVal(vz + (rng() * 2 - 1) * jz, lo, min(3.22, hi))
            else
                z = clampVal(vz + (rng() * 2 - 1) * jz, sz + r + 0.02, 3.22)
            end
            local pos = Vector3(x, y, z)
            local ok = true
            local usePad = (attempt > 24) and min(0.10, uPad) or uPad
            for _, q in ipairs(placed) do
                if (q.pos - pos):Length() <= q.r + r + usePad then
                    ok = false
                    break
                end
            end
            if ok then
                placed[#placed + 1] = { pos = pos, r = r }
                return pos
            end
        end
        if mustPlace then
            return tryPlace(-1.24, 1.24, -1.90, 1.85, r, depthMin or 0.35, depthMax or 1.40, 0.14, true)
        end
        return nil
    end

    local nodules = {}
    local specials = {}

    local function addNoduleObj(pos, seedVal, _dTier, tierMin, forceKind, starterPeek, pocketId)
        if not pos then return nil end
        local nodDepthM = baseM + clampVal((pos.z - 0.1) / 3.2, 0.0, 1.0) * MineData.SHAFT_SLAB_M
        local rough = MineData.MakeFloorRough(seedVal, nodDepthM, rareBonus, {
            exactDepth = true,
            minTier = tierMin,
            forceKind = forceKind,
        })
        local nr = Pack.NoduleRadius(rough)
        if pocketId then nr = nr * 0.68 end
        local meta = MineData.ClassifyRough(rough)
        local nd = {
            idx = #nodules + 1,
            pos = pos,
            r = nr,
            rough = rough,
            meta = meta,
            starterPeek = starterPeek and true or false,
            inPocket = pocketId ~= nil,
            pocketId = pocketId,
            exp = 0,
            found = false,
            taken = false,
        }
        nodules[#nodules + 1] = nd
        return nd
    end

    local function addSpecial(kind, rad, pos, extra)
        if not pos then return nil end
        local built
        local seedVal = (seed + #specials * 59 + 173)
        if kind == "gold" then
            built = MineFx.BuildGoldNugget(floorRoot, pos, seedVal)
            if built and built.node and extra and extra.oreItem then
                local wG = extra.oreItem.weightG or 1000
                local sc = (wG < 1000) and (0.66 + min(1.0, wG / 360) * 0.22) or ((extra.oreItem.shapeId == "s2x2") and 1.26 or 0.88)
                built.node.scale = Vector3(sc, sc, sc)
            end
        elseif kind == "silver" then
            built = MineFx.BuildSilverOre(floorRoot, pos, seedVal)
            if built and built.node and extra and extra.oreItem then
                local wG = extra.oreItem.weightG or 1000
                local sc = (wG < 1000) and (0.66 + min(1.0, wG / 360) * 0.22) or ((extra.oreItem.shapeId == "s2x2") and 1.26 or 0.88)
                built.node.scale = Vector3(sc, sc, sc)
            end
        elseif kind == "artifact" then
            built = MineFx.BuildExtraFindMesh(floorRoot, pos, extra.findDef, seedVal)
            if built and built.node and extra and extra.inPocket then
                built.node.scale = Vector3(0.75, 0.75, 0.75)
            end
        end
        if not built then return nil end
        if built.node then built.node:SetDeepEnabled(false) end
        if built.seep then built.seep:SetEnabled(false) end
        local sp = {
            idx = #specials + 1,
            kind = kind,
            pos = pos,
            r = rad,
            node = built.node,
            halo = built.halo,
            haloMat = built.haloMat,
            seep = built.seep,
            seepMat = built.seepMat,
            glowRgb = built.glowRgb,
            goldAmt = extra and extra.goldAmt or 0,
            oreQty = extra and extra.oreQty or 1,
            oreItem = extra and extra.oreItem or nil,
            findDef = extra and extra.findDef or nil,
            inPocket = extra and extra.inPocket or false,
            pocketId = extra and extra.pocketId or nil,
            exp = 0,
            found = false,
            taken = false,
        }
        specials[#specials + 1] = sp
        return sp
    end

    -- 1 个深藏空心 3D 晶洞腔体（2件：1枚高阶原石 + 1件天然奇物），搭配3枚独立矿瘤 + 10簇克重碎金银矿（密度降至约 1/3）
    local pockets = {}
    do
        local p1x, p1y = samplePolyline(veins[1].pts, 0.56)
        p1x = clampVal(p1x, -0.82, 0.82)
        p1y = clampVal(p1y, -1.05, 0.75)
        local p1sz = M.SurfZ(p1x, p1y)
        local pk1 = {
            id = 1,
            pos = Vector3(p1x, p1y, p1sz + 0.62 + 0.68),
            rx = 0.62, ry = 0.56, rz = 0.56, r = 0.58,
            veinKind = "quartz",
            glowRgb = { 0.42, 0.90, 0.68 },
            breached = false,
            echoed = false,
            items = {},
        }
        placed[#placed + 1] = { pos = pk1.pos, r = pk1.r + 0.18 }
        pockets[1] = pk1

        local offList = {
            Vector3(-0.18, -0.06, 0.02),
            Vector3(0.20, 0.06, 0.04),
        }
        local k1 = (dId == "local_pit") and ((seed % 2 == 0) and "jade" or "gem") or nil
        local pkMinT = ((baseM or 0) >= 25) and 2 or (((baseM or 0) >= 8) and 1 or 0)
        local nd1 = addNoduleObj(pk1.pos + offList[1], ((seed * 41 + 911 + 17) % 99991) + 1, 2, pkMinT, k1, false, pk1.id)
        local prof = MineData.DepthProfile(baseM or 0)
        local curioOdd = ((baseM or 0) >= 20.0) and clampVal(0.06 + 0.28 * (prof and prof.p or 0), 0.06, 0.36) or 0.0
        local sp2 = nil
        if rng() < curioOdd then
            local owned = (Store.state and Store.state.curios) or {}
            local availCurios = {}
            for _, ef in ipairs(MineData.EXTRA_FINDS or {}) do
                if ef.cat == "curio" and not ((tonumber(owned[ef.id]) or 0) > 0) then
                    availCurios[#availCurios + 1] = ef
                end
            end
            if #availCurios > 0 then
                local pickDef = availCurios[floor(rng() * #availCurios) + 1] or availCurios[1]
                sp2 = addSpecial("artifact", 0.24, pk1.pos + offList[2], {
                    findDef = pickDef,
                    inPocket = true,
                    pocketId = pk1.id,
                })
            end
        end
        if not sp2 then
            local wg = floor((280 + min(240, (baseM or 0) * 1.2)) / 10 + 0.5) * 10
            local oItem = MetalData.MakeOreChunk(seed * 43 + 701, "gold", ((baseM or 0) >= 80) and 3 or 2, { shapeId = "s1x1", weightG = wg })
            sp2 = addSpecial("gold", 0.22, pk1.pos + offList[2], {
                oreItem = oItem,
                inPocket = true,
                pocketId = pk1.id,
            })
        end
        if nd1 then pk1.items[#pk1.items + 1] = nd1 end
        if sp2 then pk1.items[#pk1.items + 1] = sp2 end
        if nd1 and nd1.meta and nd1.meta.glowRgb then
            pk1.glowRgb = nd1.meta.glowRgb
        end
    end

    -- 3 枚独立矿瘤沿矿脉伴生（浅、中、深各1处，连同晶洞共约1/3原密度）
    local deepNodMinT = ((baseM or 0) >= 20) and 1 or 0
    local nodSpecs = {
        { vein = veins[1], t0 = 0.20, t1 = 0.38, dMin = 0.48, dMax = 0.85, tier = 1, minT = 0, kind = "gem",  peek = false },
        { vein = veins[2], t0 = 0.26, t1 = 0.52, dMin = 0.65, dMax = 1.45, tier = 2, minT = 0, kind = "jade", peek = false },
        { vein = veins[3], t0 = 0.38, t1 = 0.86, dMin = 1.35, dMax = 2.60, tier = 3, minT = deepNodMinT, kind = veins[3].kind, peek = false },
    }
    for i, ns in ipairs(nodSpecs) do
        if i == 1 and floorNum == 1 and Store.state and Store.state.tutorialDone ~= true and Store.state.tutorialStoneMined ~= true then
            local tPos = Vector3(0.0, -0.10, M.SurfZ(0.0, -0.10) + 0.62)
            local rough = M.MakeTutorialRough(seed + 101)
            local nr = Pack.NoduleRadius(rough)
            placed[#placed + 1] = { pos = tPos, r = nr }
            local meta = MineData.ClassifyRough(rough)
            nodules[#nodules + 1] = {
                idx = #nodules + 1,
                pos = tPos,
                r = nr,
                rough = rough,
                meta = meta,
                starterPeek = false,
                inPocket = false,
                pocketId = nil,
                exp = 0,
                found = false,
                taken = false,
            }
        else
            local r = 0.35 + rng() * 0.10
            local pos = tryPlaceOnVein(ns.vein, ns.t0, ns.t1, r, 0.18, 0.16, 0.26, ns.dMin, ns.dMax, true)
            if pos then
                local rs = ((seed * 31 + i * 7919 + ns.tier * 1301) % 99991) + 1
                local fKind = (dId == "local_pit") and ns.kind or nil
                addNoduleObj(pos, rs, ns.tier, ns.minT, fKind, ns.peek, nil)
            end
        end
    end

    -- 10 簇小克重碎金/碎银矿（120g ~ 360g），矿囊同格累计至 1kg 才开下一格
    local smallOreSpots = {
        { ot = "gold",   vein = veins[1], tier = 1, t0 = 0.10, t1 = 0.26, dMin = 0.44, dMax = 0.72 },
        { ot = "silver", vein = veins[2], tier = 1, t0 = 0.12, t1 = 0.30, dMin = 0.46, dMax = 0.76 },
        { ot = "gold",   vein = veins[1], tier = 1, t0 = 0.28, t1 = 0.44, dMin = 0.48, dMax = 0.95 },
        { ot = "silver", vein = veins[1], tier = 1, t0 = 0.38, t1 = 0.56, dMin = 0.60, dMax = 1.15 },
        { ot = "gold",   vein = veins[2], tier = 2, t0 = 0.42, t1 = 0.64, dMin = 0.78, dMax = 1.48 },
        { ot = "silver", vein = veins[3], tier = 2, t0 = 0.20, t1 = 0.48, dMin = 0.95, dMax = 1.65 },
        { ot = "gold",   vein = veins[1], tier = 2, t0 = 0.62, t1 = 0.80, dMin = 1.25, dMax = 1.98 },
        { ot = "silver", vein = veins[2], tier = 2, t0 = 0.64, t1 = 0.86, dMin = 1.45, dMax = 2.25 },
        { ot = "gold",   vein = veins[3], tier = 3, t0 = 0.64, t1 = 0.94, dMin = 1.85, dMax = 2.65 },
        { ot = "silver", vein = veins[1], tier = 3, t0 = 0.78, t1 = 0.96, dMin = 1.95, dMax = 2.75 },
    }
    for oi, ospec in ipairs(smallOreSpots) do
        local weightG = floor((120 + rng() * 240) / 10 + 0.5) * 10
        local oItem = MetalData.MakeOreChunk(seed * 29 + oi * 389, ospec.ot, ospec.tier, { shapeId = "s1x1", weightG = weightG })
        local rad = 0.21 + min(1.0, weightG / 360) * 0.04
        local pos = tryPlaceOnVein(ospec.vein, ospec.t0, ospec.t1, rad, 0.26, 0.18, 0.12, ospec.dMin, ospec.dMax, false)
        if not pos then
            pos = tryPlace(-1.24, 1.24, -1.90, 1.85, rad, ospec.dMin, ospec.dMax, 0.10, true)
        end
        if pos then
            addSpecial(ospec.ot, rad, pos, { oreItem = oItem })
        end
    end

    floorRoot:SetDeepEnabled(false)

    -- 预缓存 2D SurfZ 查找表，消灭 fillFn / colorFn 16~32 倍冗余计算
    local surfZGrid = {}
    for j = 0, GRID_NY - 1 do
        local y = GRID_OY + j * GRID_CELL
        local rowOff = 1 + GRID_NX * j
        for i = 0, GRID_NX - 1 do
            local x = GRID_OX + i * GRID_CELL
            surfZGrid[rowOff + i] = M.SurfZ(x, y)
        end
    end

    -- 预扁平化纯标量包围表（跳过已安放在空心晶洞内的物件）
    local flatNods = {}
    for _, nd in ipairs(nodules) do
        if not nd.inPocket then
            local r15 = nd.r * 1.5
            flatNods[#flatNods + 1] = {
                x = nd.pos.x, y = nd.pos.y, z = nd.pos.z,
                r10 = nd.r * 1.02, r15sq = r15 * r15,
            }
        end
    end
    local flatSpecs = {}
    for _, sp in ipairs(specials) do
        if not sp.inPocket then
            local r14 = sp.r * 1.4
            flatSpecs[#flatSpecs + 1] = {
                x = sp.pos.x, y = sp.pos.y, z = sp.pos.z,
                r10 = sp.r * 1.0, r14sq = r14 * r14,
            }
        end
    end
    local flatPockets = {}
    for _, pk in ipairs(pockets) do
        local maxR = max(pk.rx, pk.ry, pk.rz) * 1.45
        flatPockets[#flatPockets + 1] = {
            x = pk.pos.x, y = pk.pos.y, z = pk.pos.z,
            invRx = 1.0 / pk.rx, invRy = 1.0 / pk.ry, invRz = 1.0 / pk.rz,
            rz15 = -0.15 * pk.rz,
            boxSq = maxR * maxR * 3.0,
        }
    end

    local field = Field.new(GRID_NX, GRID_NY, GRID_NZ, GRID_CELL, GRID_OX, GRID_OY, GRID_OZ)
    local nodN = #flatNods
    local specN = #flatSpecs
    local segN = #flatSegs
    local pkN = #flatPockets

    local function fillFn(x, y, z, i, j)
        local sz = surfZGrid[1 + i + GRID_NX * j]
        local d = (z - sz) * 2.0 + 0.24 * Field.Fbm(x * 0.85, y * 0.85, z * 0.85, 2, seed)
        if y < -3.05 then
            d = min(d, (-3.05 - y) * 2.0 + (z - (sz - 0.8)))
        end
        if z >= 3.68 then
            d = max(d, 2.5)
        end

        local mv = 0
        for s = 1, segN do
            local seg = flatSegs[s]
            if x >= seg.minX and x <= seg.maxX and y >= seg.minY and y <= seg.maxY and z >= seg.minZ and z <= seg.maxZ then
                local apx, apy, apz = x - seg.ax, y - seg.ay, z - seg.az
                local t = (apx * seg.dx + apy * seg.dy + apz * seg.dz) * seg.invLen2
                if t < 0.0 then t = 0.0 elseif t > 1.0 then t = 1.0 end
                local cx, cy, cz = apx - seg.dx * t, apy - seg.dy * t, apz - seg.dz * t
                local dist = sqrt(cx * cx + cy * cy + cz * cz) + 0.07 * Field.VNoise(x * 1.9, y * 1.9, z * 1.9, seed + 19)
                if dist <= seg.r then
                    mv = seg.matId
                    break
                elseif mv == 0 and dist <= seg.selvR and Field.VNoise(x * 2.4, y * 2.4, z * 2.4, seed + 29) > -0.18 then
                    mv = 3
                end
            end
        end

        if mv == 0 then
            local v = Field.VNoise(x * 0.45 + 3.1, y * 0.45, z * 0.45, seed + 5)
            if sin((y * 0.85 - x * 0.42) * 2.1 + v * 1.8) > 0.42 then
                mv = 2
            end
        end

        for n = 1, nodN do
            local fn = flatNods[n]
            local dx, dy, dz = x - fn.x, y - fn.y, z - fn.z
            local d2 = dx * dx + dy * dy + dz * dz
            if d2 < fn.r15sq then
                local dist = sqrt(d2)
                local cd = (dist - fn.r10) * 3.0
                if z >= sz + 0.42 and cd < d then d = cd end
            end
        end
        for n = 1, specN do
            local fs = flatSpecs[n]
            local dx, dy, dz = x - fs.x, y - fs.y, z - fs.z
            local d2 = dx * dx + dy * dy + dz * dz
            if d2 < fs.r14sq then
                local dist = sqrt(d2)
                local cd = (dist - fs.r10) * 3.0
                if z >= sz + 0.42 and cd < d then d = cd end
            end
        end

        -- 真正空心 3D 晶洞空腔：保留前方 ≥0.54m 密封薄壳，内壁覆幽暗晶簇底衬
        for p = 1, pkN do
            local fp = flatPockets[p]
            local dx, dy, dz = x - fp.x, y - fp.y, z - fp.z
            if dx * dx + dy * dy + dz * dz < fp.boxSq then
                local ex, ey, ez = dx * fp.invRx, dy * fp.invRy, dz * fp.invRz
                local ed = sqrt(ex * ex + ey * ey + ez * ez) + 0.12 * Field.VNoise(x * 2.2, y * 2.2, z * 2.2, seed + 71)
                if ed < 1.0 and z >= sz + 0.54 then
                    local hd = (ed - 1.0) * 2.8
                    if hd < d then d = hd end
                elseif ed < 1.34 then
                    mv = (dz <= fp.rz15) and 5 or 6
                end
            end
        end

        return d, mv, 0.0
    end

    return {
        floorNum = floorNum,
        districtId = dId,
        seam = seam,
        baseDepthM = baseM,
        seed = seed,
        stratum = st,
        floorRoot = floorRoot,
        field = field,
        fillFn = fillFn,
        surfZGrid = surfZGrid,
        nodules = nodules,
        specials = specials,
        veins = veins,
        flatSegs = flatSegs,
        pockets = pockets,
        outcrops = outcrops,
        sliceK = 0,
        phase = "fill",
    }
end

local function stepJob(job, sliceBudget, chunkBudget)
    if job.phase == "fill" then
        local endK = min(job.field.nz - 1, job.sliceK + (sliceBudget or 2) - 1)
        for k = job.sliceK, endK do
            job.field:FillSlice(k, job.fillFn)
        end
        job.sliceK = endK + 1
        if job.sliceK >= job.field.nz then
            job.phase = "attach"
        end
        return false
    elseif job.phase == "attach" then
        local wallMat = RockMat.Create(WALL_MAT_OPTS)
        job.field.flatBlend = 0.62
        job.field:EnableDamage()
        local surfZGrid = job.surfZGrid
        local baseD = tonumber(job.baseDepthM) or 0
        local s1 = MineData.BlendedStratumColors(baseD, 0)
        local s2 = MineData.BlendedStratumColors(baseD, 1)
        local s3 = MineData.BlendedStratumColors(baseD, 2)
        local invCell = 1.0 / GRID_CELL
        local flatSegs = job.flatSegs or {}
        local segN = #flatSegs
        local jobSeed = job.seed or 1
        local function sampleDepthColor(depth, colMid)
            if depth <= 1.10 then
                local c = s1[colMid] or s1[0]
                return c[1], c[2], c[3]
            elseif depth <= 1.40 then
                local t = (depth - 1.10) * 3.333333
                local a = s1[colMid] or s1[0]
                local b2 = s2[colMid] or s2[0]
                return a[1] + (b2[1] - a[1]) * t, a[2] + (b2[2] - a[2]) * t, a[3] + (b2[3] - a[3]) * t
            elseif depth <= 2.35 then
                local c = s2[colMid] or s2[0]
                return c[1], c[2], c[3]
            elseif depth <= 2.65 then
                local t = (depth - 2.35) * 3.333333
                local a = s2[colMid] or s2[0]
                local b2 = s3[colMid] or s3[0]
                return a[1] + (b2[1] - a[1]) * t, a[2] + (b2[2] - a[2]) * t, a[3] + (b2[3] - a[3]) * t
            else
                local c = s3[colMid] or s3[0]
                return c[1], c[2], c[3]
            end
        end
        local lastVx, lastVy, lastVz, lastAv = nil, nil, nil, 0.5
        local function computeVeinAlpha(x, y, z, mid)
            if mid == 5 or mid == 6 then
                return 0.5
            end
            local bestW, bestVeinMid = 0.0, 0
            local warp = 0.09 * Field.VNoise(x * 2.1, y * 2.1, z * 2.1, jobSeed + 19)
            for s = 1, segN do
                local seg = flatSegs[s]
                if x >= seg.minX - 0.15 and x <= seg.maxX + 0.15 and y >= seg.minY - 0.15 and y <= seg.maxY + 0.15 and z >= seg.minZ - 0.15 and z <= seg.maxZ + 0.15 then
                    local apx, apy, apz = x - seg.ax, y - seg.ay, z - seg.az
                    local t = (apx * seg.dx + apy * seg.dy + apz * seg.dz) * seg.invLen2
                    if t < 0.0 then t = 0.0 elseif t > 1.0 then t = 1.0 end
                    local cx, cy, cz = apx - seg.dx * t, apy - seg.dy * t, apz - seg.dz * t
                    local dist = sqrt(cx * cx + cy * cy + cz * cz) + warp
                    local innerR = seg.r * 0.18
                    local outerR = seg.r * 1.25
                    if dist < outerR then
                        local u = max(0.0, min(1.0, (outerR - dist) / max(1e-4, outerR - innerR)))
                        local w = u * u * (3.0 - 2.0 * u)
                        if w > bestW then
                            bestW = w
                            bestVeinMid = seg.matId
                        end
                    end
                end
            end
            if bestVeinMid == 1 then
                return 0.5 - 0.5 * bestW
            elseif bestVeinMid == 4 then
                return 0.5 + 0.5 * bestW
            end
            return 0.5
        end
        job.field:AttachDeferred(job.floorRoot, wallMat.opaque, function(x, y, z, mid)
            local gi = floor((x - GRID_OX) * invCell + 0.5)
            local gj = floor((y - GRID_OY) * invCell + 0.5)
            if gi < 0 then gi = 0 elseif gi >= GRID_NX then gi = GRID_NX - 1 end
            if gj < 0 then gj = 0 elseif gj >= GRID_NY then gj = GRID_NY - 1 end
            local sz = surfZGrid[1 + gi + GRID_NX * gj] or 0.0
            local depth = z - sz
            local r, g, b
            if mid == 5 or mid == 6 then
                r, g, b = sampleDepthColor(depth, mid)
            else
                local hostMid = (mid == 1 or mid == 4) and 0 or mid
                r, g, b = sampleDepthColor(depth, hostMid)
            end
            lastVx, lastVy, lastVz, lastAv = x, y, z, computeVeinAlpha(x, y, z, mid)
            local k = 0.90 + 0.16 * Field.VNoise(x * 2.0, y * 2.0, z * 2.0, 4)
            local dark = y < -3.0 and 0.6 or 1.0
            return r * k * dark, g * k * dark, b * k * dark
        end, function(x, y, z)
            return Field.VNoise(x * 0.9, y * 0.9, z * 0.9, 11) > 0.38 and 0.45 or 0.0
        end, 0.40, function(x, y, z, mid)
            if x == lastVx and y == lastVy and z == lastVz then
                return lastAv
            end
            return computeVeinAlpha(x, y, z, mid)
        end, false)
        for _, nd in ipairs(job.nodules) do
            nd.node = MineFx.BuildNoduleMesh(job.floorRoot, nd)
        end
        for _, pk in ipairs(job.pockets or {}) do
            local lining = MineFx.BuildGeodeLining(job.floorRoot, pk, job.seed + pk.id * 41)
            pk.liningNode = lining and lining.node
            pk.shellGlow = lining and lining.shellGlow
            pk.shellGlowMat = lining and lining.shellGlowMat
        end
        job.floorRoot:SetDeepEnabled(false)
        job.phase = "mesh"
        return false
    elseif job.phase == "mesh" then
        job.field:RebuildDirty(chunkBudget or 3)
        if #job.field.dirtyList == 0 then
            job.phase = "ready"
            return true
        end
        return false
    end
    return true
end

local function queueFloor(floorNum)
    if floorCache[floorNum] then return end
    for _, f in ipairs(queue) do
        if f == floorNum then return end
    end
    queue[#queue + 1] = floorNum
end

function M.Invalidate()
    for _, job in pairs(floorCache) do
        destroyJob(job)
    end
    floorCache = {}
    queue = {}
end

function M.EnsureAhead(_)
    if not floorCache[1] then
        queueFloor(1)
    end
end

function M.SetDistrict(districtId)
    local nextId = (type(districtId) == "string" and MineData.DISTRICTS[districtId]) and districtId or "local_pit"
    if nextId ~= activeDistrict then
        activeDistrict = nextId
        M.Invalidate()
    end
end

function M.ResetForNextTrip()
    M.Invalidate()
    baseSeed = ((os.time() * 97 + math.random(1, 999)) % 89999) + 1000
    M.EnsureAhead(1)
end

function M.SetPaused(v)
    paused = v and true or false
end

function M.IsReady(floorNum)
    local job = floorCache[floorNum or 1]
    return job ~= nil and job.phase == "ready"
end

function M.GetStats()
    local job = floorCache[1]
    return {
        warmupStep = warmupStep,
        warmupDone = warmupStep >= 4 and not warmupHolder,
        ready = job ~= nil and job.phase == "ready",
        phase = job and job.phase or "none",
    }
end

function M.Tick(_)
    if paused or not Gfx.scene then return end

    if warmupHolder then
        warmupHoldFrames = warmupHoldFrames - 1
        if warmupHoldFrames <= 0 then
            warmupHolder:Remove()
            warmupHolder = nil
        end
    end

    if warmupStep < 4 then
        stepWarmup()
        return
    end

    if #queue == 0 and not floorCache[1] then
        M.EnsureAhead(1)
    end
    local f = queue[1]
    if not f then return end
    local job = floorCache[f]
    if not job then
        local shaft = Store.GetMineShaft and Store.GetMineShaft(activeDistrict) or (Store.state and Store.state.mineShaft)
        local sSeed = (shaft and (tonumber(shaft.seed) or 0) > 0) and floor(shaft.seed) or nil
        local sSeam = (shaft and tonumber(shaft.seam)) or 0
        local sBaseM = (shaft and tonumber(shaft.baseM)) or (sSeam * MineData.SHAFT_SLAB_M)
        local prof = MineData.DepthProfile((shaft and shaft.totalM) or 0)
        local rb = Config.MineRareBonus(Store.state) + ((prof and prof.rareBonus) or 0)
        job = createJob(f, rb, activeDistrict, sSeed, sSeam, sBaseM)
        if not job then return end
        floorCache[f] = job
        return
    end
    if stepJob(job, 2, 3) then
        table.remove(queue, 1)
    end
end

function M.TakeFloor(floorNum, targetParent, rareBonus, districtId, opts)
    opts = opts or {}
    local reqDist = (type(districtId) == "string" and MineData.DISTRICTS[districtId]) and districtId or activeDistrict
    if reqDist ~= activeDistrict then
        activeDistrict = reqDist
    end
    local reqSeed = opts.seed and floor(opts.seed) or nil
    local reqSeam = opts.seam and floor(opts.seam) or nil
    local reqBaseM = opts.baseDepthM and tonumber(opts.baseDepthM) or nil
    local cacheKey = floorCache[1] and 1 or floorNum
    local job = floorCache[cacheKey]
    if job and ((job.districtId ~= reqDist) or (reqSeed and job.seed ~= reqSeed) or (reqSeam and job.seam ~= reqSeam)) then
        destroyJob(job)
        job = nil
    end
    floorCache[cacheKey] = nil
    floorCache[floorNum] = nil
    baseSeed = ((baseSeed + 7919 + math.random(1, 999)) % 89999) + 1000
    for i = #queue, 1, -1 do
        if queue[i] == floorNum or queue[i] == cacheKey then
            table.remove(queue, i)
        end
    end
    if not job then
        job = createJob(floorNum, rareBonus or 0, reqDist, reqSeed, reqSeam, reqBaseM)
    end
    while job and job.phase ~= "ready" do
        stepJob(job, 26, 9999)
    end
    if job and job.floorRoot then
        if targetParent then
            job.floorRoot.parent = targetParent
        end
        job.floorRoot.position = Vector3(0, 0, 0)
        job.floorRoot.rotation = Quaternion(0, 0, 0)
        job.floorRoot.scale = Vector3(1, 1, 1)
        job.floorRoot:SetDeepEnabled(true)
    end
    return job
end

return M
