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
    scale = 3.2,
    bump = 0.42,
    rough = 0.92,
    wetDarken = 0.76,
    sparkle = 0.0,
    hardRock = 1.0,
    strata = 0.58,
    crease = 0.62,
    crack = 1.0,
}

local function ridge(x, y, s)
    return 1.0 - abs(Field.Fbm(x, y, 0.5, 3, s)) * 2.0
end

function M.SurfZ(x, y)
    local z = -0.45 * Field.Fbm(x * 0.24, y * 0.24, 0.5, 3, 3)
    z = z - 0.28 * ridge(x * 0.55, y * 0.55, 5)
    local layer = y * 0.65 + 0.88 * Field.Fbm(x * 0.26, y * 0.26, 1.5, 2, 7)
    local f = layer - floor(layer)
    z = z - (0.28 * (f ^ 3) - 0.12)
    z = z - 0.10 * Field.Fbm(x * 1.4, y * 1.4, 2.5, 2, 9)
    local side = max(0, min(1, (abs(x) - 1.35) / 1.4)) ^ 1.5
    local top = max(0, min(1, (y - 2.35) / 1.4)) ^ 1.5
    z = z - 1.05 * side - 0.85 * top
    return max(-0.95, min(0.90, z))
end

local function makeBoxBeam(parent, sx, sy, sz, pos, rotZ, mat)
    local n = parent:CreateChild("Beam")
    n.position = pos
    n.rotation = Quaternion(0, 0, rotZ)
    local cg = n:CreateComponent("CustomGeometry")
    cg.castShadows = false
    local hx, hy, hz = sx * 0.5, sy * 0.5, sz * 0.5
    local uF, vF = max(1, floor(sx * 1.2 + 0.5)), max(1, floor(sy * 1.2 + 0.5))
    local uS = max(1, floor(sz * 1.2 + 0.5))
    local faces = {
        { Vector3(0, 0, -1), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz), uF, vF },
        { Vector3(0, 0, 1), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz), uF, vF },
        { Vector3(-1, 0, 0), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz), uS, vF },
        { Vector3(1, 0, 0), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(hx, -hy, hz), uS, vF },
        { Vector3(0, 1, 0), Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), uF, uS },
        { Vector3(0, -1, 0), Vector3(-hx, -hy, hz), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), uF, uS },
    }
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for _, f in ipairs(faces) do
        local nrm, a, b, c, d, uu, vv = f[1], f[2], f[3], f[4], f[5], f[6], f[7]
        cg:DefineVertex(a); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(0, vv))
        cg:DefineVertex(b); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(0, 0))
        cg:DefineVertex(c); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(uu, 0))
        cg:DefineVertex(a); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(0, vv))
        cg:DefineVertex(c); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(uu, 0))
        cg:DefineVertex(d); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(uu, vv))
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
    headNode.position = Vector3(1.8, 2.6, -8.5)
    headNode:LookAt(Vector3(0, 0.3, -0.5))
    local headLight = headNode:CreateComponent("Light")
    headLight.lightType = LIGHT_SPOT
    headLight.color = Color(1.0, 0.95, 0.88)
    headLight.brightness = 6.2
    headLight.range = 28
    headLight.fov = 64
    headLight.castShadows = false

    local woodMat = Gfx.MatTex(Tex.Wood("#3a2617"), 0.86, 0.0)
    makeBoxBeam(rigRoot, 0.42, 7.6, 0.44, Vector3(-1.85, -0.1, -1.65), -2.2, woodMat)
    makeBoxBeam(rigRoot, 0.42, 7.6, 0.44, Vector3(1.85, -0.1, -1.65), 2.2, woodMat)
    makeBoxBeam(rigRoot, 4.35, 0.46, 0.52, Vector3(0, 3.15, -1.65), -1.2, woodMat)

    local ln = rigRoot:CreateChild("Lantern")
    ln.position = Vector3(-1.24, 1.95, -1.95)
    local ll = ln:CreateComponent("Light")
    ll.lightType = LIGHT_POINT
    ll.color = Color(1.0, 0.72, 0.38)
    ll.brightness = 2.2
    ll.range = 7.0
    local bulb = ln:CreateChild("Bulb")
    bulb.scale = Vector3(0.11, 0.18, 0.11)
    local bm = bulb:CreateComponent("StaticModel")
    local cylMdl = cache:GetResource("Model", "Models/Cylinder.mdl")
    if cylMdl then bm.model = cylMdl end
    local bulbMat = Gfx.MatUnlit({ 1.0, 0.56, 0.14 })
    bulbMat:SetShaderParameter("MatEmissiveColor", Variant(Color(2.4, 1.15, 0.24)))
    bm:SetMaterial(bulbMat)
    local brassMat = Gfx.MatMetal({ 0.48, 0.36, 0.22 }, 0.32)
    for _, dy in ipairs({ -0.10, 0.10 }) do
        local cap = ln:CreateChild("LanternCap")
        cap.position = Vector3(0, dy, 0)
        cap.scale = Vector3(0.16, 0.035, 0.16)
        local cm = cap:CreateComponent("StaticModel")
        if cylMdl then cm.model = cylMdl end
        cm:SetMaterial(brassMat)
    end
    local hook = ln:CreateChild("LanternHook")
    hook.position = Vector3(0, 0.58, 0)
    hook.scale = Vector3(0.025, 0.96, 0.025)
    local hm = hook:CreateComponent("StaticModel")
    if cylMdl then hm.model = cylMdl end
    hm:SetMaterial(brassMat)

    local debris = Fx.Debris.new(rigRoot, { max = 44, size = 0.075, floorY = -3.1, color = { 0.46, 0.48, 0.50 } })
    local dust = Fx.Puffs.new(rigRoot, { max = 80, size = 0.65, color = { 0.58, 0.60, 0.62 }, opacity = 0.32, drag = 1.4, gravity = -0.04 })
    local sparks = Fx.Puffs.new(rigRoot, { max = 48, size = 0.09, color = { 1.0, 0.84, 0.56 }, additive = true, opacity = 0.82, drag = 3.0, gravity = 4.2 })
    local gemSparks = Fx.Puffs.new(rigRoot, { max = 48, size = 0.20, color = { 1.0, 1.0, 1.0 }, additive = true, opacity = 0.98, drag = 2.1, gravity = 2.6 })
    local motes = Fx.Puffs.new(rigRoot, { max = 28, size = 0.08, color = { 0.74, 0.72, 0.68 }, additive = false, opacity = 0.14, drag = 0.2, gravity = -0.01 })
    local lightFx = MineFx.NewLightFx(rigRoot)

    rigRoot:SetDeepEnabled(false)

    local rig = {
        root = rigRoot,
        headNode = headNode,
        headLight = headLight,
        lantern = ll,
        debris = debris,
        dust = dust,
        sparks = sparks,
        gemSparks = gemSparks,
        motes = motes,
        lightFx = lightFx,
    }
    function rig.Reset()
        if rig.debris then rig.debris:Reset() end
        if rig.dust then rig.dust:Reset() end
        if rig.sparks then rig.sparks:Reset() end
        if rig.gemSparks then rig.gemSparks:Reset() end
        if rig.motes then rig.motes:Reset() end
        if rig.lightFx then rig.lightFx:Reset() end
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

    warmupHolder = wh
    warmupHoldFrames = 3
end

local function stepWarmup()
    if warmupStep >= 4 then return end
    warmupStep = warmupStep + 1
    if warmupStep == 1 then
        Tex.Wood("#3a2617")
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

local function buildVeins(seed)
    local flip = (seed % 2 == 0) and 1 or -1
    local function jit(tag)
        return Field.VNoise(tag * 1.37, seed * 0.17, 0.5, seed) * 0.18
    end
    local function pt(x, y, depthAdd, useAbsZ)
        x = clampVal(x, -1.42, 1.42)
        y = clampVal(y, -2.15, 1.95)
        local sz = M.SurfZ(x, y)
        local z = useAbsZ and min(3.15, depthAdd) or min(3.15, sz + depthAdd)
        return { x = x, y = y, z = z }
    end

    local v1 = {
        id = 1,
        kind = "quartz",
        matId = 1,
        radius = 0.33,
        pts = {
            pt(-1.30 * flip, 1.40, 0.02),
            pt(-0.42 * flip + jit(1) * 0.5, 0.60 + jit(2) * 0.5, 0.04),
            pt(0.28 * flip + jit(3) * 0.5, -0.25 + jit(4) * 0.5, 0.10),
            pt(0.78 * flip + jit(5), -1.05 + jit(6), 1.25),
            pt(1.12 * flip, -1.78, 2.40),
        },
    }
    local v2 = {
        id = 2,
        kind = "jade",
        matId = 4,
        radius = 0.28,
        pts = {
            pt(1.32 * flip, 0.68, 0.02),
            pt(0.48 * flip + jit(7) * 0.5, 0.08 + jit(8) * 0.5, 0.05),
            pt(-0.24 * flip + jit(9) * 0.5, -0.68 + jit(10) * 0.5, 0.16),
            pt(-0.82 * flip + jit(11), -1.38 + jit(12), 1.65),
            pt(-1.12 * flip, -1.98, 2.65),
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
            pt(-0.08 * flip + jit(13), -0.05 + jit(14), 1.20),
            pt(0.08 * flip + jit(15), 0.52 + jit(16), 1.92),
            pt(0.05 * flip, 0.95, 2.50),
        },
    }

    local veins = { v1, v2, v3 }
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

local function createJob(floorNum, rareBonus, _)
    local h = ensureHolder()
    if not h then return nil end

    local dId = "local_pit"
    local st = MineData.GetStratum(floorNum, dId)
    local seed = (baseSeed + floorNum * 313) % 1000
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
            local x = ax0 + math.random() * (ax1 - ax0)
            local y = ay0 + math.random() * (ay1 - ay0)
            local depth = depthMin + math.random() * (depthMax - depthMin)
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
            local t = tMin + math.random() * (tMax - tMin)
            local vx, vy, vz = samplePolyline(vein.pts, t)
            local shrink = (attempt > 20) and 0.10 or jxy
            local x = clampVal(vx + (math.random() * 2 - 1) * shrink, -1.28, 1.28)
            local y = clampVal(vy + (math.random() * 2 - 1) * shrink, -2.02, 1.92)
            local sz = M.SurfZ(x, y)
            local z
            if depthMin then
                local lo = sz + r + depthMin
                local hi = sz + r + (depthMax or (depthMin + 0.35))
                z = clampVal(vz + (math.random() * 2 - 1) * jz, lo, min(3.22, hi))
            else
                z = clampVal(vz + (math.random() * 2 - 1) * jz, sz + r + 0.02, 3.22)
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

    local function addNoduleObj(pos, seedVal, dTier, tierMin, forceKind, starterPeek, pocketId)
        if not pos then return nil end
        local rough = MineData.MakeFloorRough(seedVal, dTier, rareBonus, {
            districtId = dId,
            minTier = tierMin,
            forceKind = forceKind,
        })
        local nr = Pack.NoduleRadius(rough)
        if pocketId then nr = nr * 0.68 end
        local meta = MineData.ClassifyRough(rough)
        local nd = {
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
        local seedVal = (baseSeed + #specials * 59 + 173)
        if kind == "gold" then
            built = MineFx.BuildGoldNugget(floorRoot, pos, seedVal)
            if built and built.node and extra and extra.oreItem then
                local sc = (extra.oreItem.shapeId == "s2x2") and 1.26 or 0.88
                built.node.scale = Vector3(sc, sc, sc)
            end
        elseif kind == "silver" then
            built = MineFx.BuildSilverOre(floorRoot, pos, seedVal)
            if built and built.node and extra and extra.oreItem then
                local sc = (extra.oreItem.shapeId == "s2x2") and 1.26 or 0.88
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

    -- 先刻 2 个真·空心 3D 晶洞腔体（#1 浅中层保底可读，#2 深层），再布内部珍料
    local pockets = {}
    do
        local p1x, p1y = samplePolyline(veins[1].pts, 0.54)
        p1x = clampVal(p1x, -0.82, 0.82)
        p1y = clampVal(p1y, -1.05, 0.75)
        local p1sz = M.SurfZ(p1x, p1y)
        local pk1 = {
            id = 1,
            pos = Vector3(p1x, p1y, p1sz + 0.58 + 0.56),
            rx = 0.64, ry = 0.58, rz = 0.58, r = 0.60,
            veinKind = "quartz",
            glowRgb = { 0.42, 0.90, 0.68 },
            breached = false,
            echoed = false,
            items = {},
        }
        placed[#placed + 1] = { pos = pk1.pos, r = pk1.r + 0.18 }
        pockets[1] = pk1

        local p2x, p2y, p2z = samplePolyline(veins[2].pts, 0.72)
        p2x = clampVal(p2x, -0.92, 0.92)
        p2y = clampVal(p2y, -1.35, 1.15)
        local p2sz = M.SurfZ(p2x, p2y)
        local pk2 = {
            id = 2,
            pos = Vector3(p2x, p2y, min(2.82, max(p2sz + 0.60 + 1.35, p2z))),
            rx = 0.66, ry = 0.60, rz = 0.60, r = 0.62,
            veinKind = "jade",
            glowRgb = { 0.52, 0.88, 0.96 },
            breached = false,
            echoed = false,
            items = {},
        }
        placed[#placed + 1] = { pos = pk2.pos, r = pk2.r + 0.18 }
        pockets[2] = pk2

        local offList = {
            Vector3(-0.22, -0.12, 0.04),
            Vector3(0.20, -0.04, -0.02),
            Vector3(-0.02, 0.18, 0.08),
        }
        for _, pk in ipairs(pockets) do
            local dTier = (pk.id == 1) and 2 or 3
            local minT = (pk.id == 1) and 1 or 2
            local k1 = (pk.id == 1) and "jade" or "gem"
            local k2 = (pk.id == 1) and "gem" or "jade"
            local nd1 = addNoduleObj(pk.pos + offList[1], ((baseSeed * 41 + pk.id * 911 + 17) % 99991) + 1, dTier, minT, k1, false, pk.id)
            local nd2 = addNoduleObj(pk.pos + offList[2], ((baseSeed * 47 + pk.id * 1307 + 53) % 99991) + 1, dTier, minT, k2, false, pk.id)
            local sp3 = addSpecial("artifact", 0.24, pk.pos + offList[3], {
                findDef = MineData.RollExtraFind(dTier),
                inPocket = true,
                pocketId = pk.id,
            })
            if nd1 then pk.items[#pk.items + 1] = nd1 end
            if nd2 then pk.items[#pk.items + 1] = nd2 end
            if sp3 then pk.items[#pk.items + 1] = sp3 end
            if nd1 and nd1.meta and nd1.meta.glowRgb then
                pk.glowRgb = nd1.meta.glowRgb
            end
        end
    end

    -- 7 枚独立矿瘤严格沿对应 3D 矿脉伴生（亮白石英脉产宝石系，青玉脉产玉石系）
    local nodSpecs = {
        { vein = veins[1], t0 = 0.18, t1 = 0.28, dMin = 0.42, dMax = 0.58, tier = 1, minT = 0, kind = "gem",  peek = false },
        { vein = veins[2], t0 = 0.18, t1 = 0.36, dMin = 0.44, dMax = 0.78, tier = 1, minT = 0, kind = "jade", peek = false },
        { vein = veins[1], t0 = 0.34, t1 = 0.44, dMin = 0.50, dMax = 0.92, tier = 1, minT = 0, kind = "gem",  peek = false },
        { vein = veins[2], t0 = 0.40, t1 = 0.58, dMin = 0.85, dMax = 1.65, tier = 2, minT = 0, kind = "jade", peek = false },
        { vein = veins[3], t0 = 0.22, t1 = 0.52, dMin = 1.00, dMax = 1.95, tier = 2, minT = 1, kind = veins[3].kind, peek = false },
        { vein = veins[1], t0 = 0.74, t1 = 0.96, dMin = 1.80, dMax = 2.85, tier = 3, minT = 1, kind = "gem",  peek = false },
        { vein = veins[3], t0 = 0.68, t1 = 0.96, dMin = 2.00, dMax = 2.95, tier = 3, minT = 2, kind = "jade", peek = false },
    }
    for i, ns in ipairs(nodSpecs) do
        local r = 0.35 + math.random() * 0.10
        local pos = tryPlaceOnVein(ns.vein, ns.t0, ns.t1, r, 0.18, 0.16, 0.26, ns.dMin, ns.dMax, true)
        if pos then
            local rs = ((baseSeed * 31 + i * 7919 + ns.tier * 1301) % 99991) + 1
            addNoduleObj(pos, rs, ns.tier, ns.minT, ns.kind, ns.peek, nil)
        end
    end

    -- 3 簇自然金矿与 2 簇自然银矿严格绑定于亮白石英主脉沿线（无灯油瓶/爆裂晶）
    local goldZones = {
        { tier = 1, t0 = 0.12, t1 = 0.32, dMin = 0.44, dMax = 0.88 },
        { tier = 2, t0 = 0.64, t1 = 0.80, dMin = 1.15, dMax = 1.95 },
        { tier = 3, t0 = 0.82, t1 = 0.96, dMin = 2.05, dMax = 2.95 },
    }
    for gi, gz in ipairs(goldZones) do
        local gItem = MetalData.MakeOreChunk(baseSeed * 19 + gi * 353, "gold", gz.tier)
        local rad = (gItem.shapeId == "s2x2") and 0.36 or 0.28
        local pos = tryPlaceOnVein(veins[1], gz.t0, gz.t1, rad, 0.18, 0.18, 0.22, gz.dMin, gz.dMax, true)
        addSpecial("gold", rad, pos, { oreItem = gItem })
    end
    local silverZones = {
        { tier = 1, t0 = 0.24, t1 = 0.42, dMin = 0.48, dMax = 1.10 },
        { tier = (baseSeed % 2 == 0) and 3 or 2, t0 = 0.68, t1 = 0.88, dMin = 1.65, dMax = 2.75 },
    }
    for si, sz in ipairs(silverZones) do
        local sItem = MetalData.MakeOreChunk(baseSeed * 23 + si * 491, "silver", sz.tier)
        local rad = (sItem.shapeId == "s2x2") and 0.36 or 0.28
        local pos = tryPlaceOnVein(veins[1], sz.t0, sz.t1, rad, 0.18, 0.18, 0.22, sz.dMin, sz.dMax, true)
        addSpecial("silver", rad, pos, { oreItem = sItem })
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
                if z >= sz + 0.32 and cd < d then d = cd end
            end
        end
        for n = 1, specN do
            local fs = flatSpecs[n]
            local dx, dy, dz = x - fs.x, y - fs.y, z - fs.z
            local d2 = dx * dx + dy * dy + dz * dz
            if d2 < fs.r14sq then
                local dist = sqrt(d2)
                local cd = (dist - fs.r10) * 3.0
                if z >= sz + 0.32 and cd < d then d = cd end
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
        job.field.flatBlend = 0.56
        job.field:EnableDamage()
        local surfZGrid = job.surfZGrid
        local s1 = MineData.DEPTH_STRATA[1]
        local s2 = MineData.DEPTH_STRATA[2]
        local s3 = MineData.DEPTH_STRATA[3]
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
        end, 0.54, function(x, y, z, mid)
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

function M.EnsureAhead(_)
    if not floorCache[1] then
        queueFloor(1)
    end
end

function M.SetDistrict(_)
    activeDistrict = "local_pit"
end

function M.ResetForNextTrip()
    for _, job in pairs(floorCache) do
        destroyJob(job)
    end
    floorCache = {}
    queue = {}
    baseSeed = ((os.time() * 97 + math.random(1, 999)) % 99999)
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
        local rb = Config.MineRareBonus(Store.state)
        job = createJob(f, rb, activeDistrict)
        if not job then return end
        floorCache[f] = job
        return
    end
    if stepJob(job, 2, 3) then
        table.remove(queue, 1)
    end
end

function M.TakeFloor(floorNum, targetParent, rareBonus, _)
    local job = floorCache[floorNum]
    floorCache[floorNum] = nil
    baseSeed = ((baseSeed + 7919 + math.random(1, 999)) % 99999)
    for i = #queue, 1, -1 do
        if queue[i] == floorNum then
            table.remove(queue, i)
        end
    end
    if not job then
        job = createJob(floorNum, rareBonus or 0, activeDistrict)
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
