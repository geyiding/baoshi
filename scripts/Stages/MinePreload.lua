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

local function ridge(x, y, s)
    return 1.0 - abs(Field.Fbm(x, y, 0.5, 3, s)) * 2.0
end

function M.SurfZ(x, y)
    local z = -0.45 * Field.Fbm(x * 0.24, y * 0.24, 0.5, 3, 3)
    z = z - 0.24 * ridge(x * 0.55, y * 0.55, 5)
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
    headNode.position = Vector3(2.4, 3.4, -8.5)
    headNode:LookAt(Vector3(0, 0.3, -0.5))
    local headLight = headNode:CreateComponent("Light")
    headLight.lightType = LIGHT_SPOT
    headLight.color = Color(1.0, 0.94, 0.84)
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
    ll.color = Color(1.0, 0.68, 0.34)
    ll.brightness = 4.2
    ll.range = 9.5
    local bulb = ln:CreateChild("Bulb")
    bulb.scale = Vector3(0.11, 0.18, 0.11)
    local bm = bulb:CreateComponent("StaticModel")
    local cylMdl = cache:GetResource("Model", "Models/Cylinder.mdl")
    if cylMdl then bm.model = cylMdl end
    local bulbMat = Gfx.MatUnlit({ 1.0, 0.56, 0.14 })
    bulbMat:SetShaderParameter("MatEmissiveColor", Variant(Color(5.5, 2.2, 0.35)))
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

    local debris = Fx.Debris.new(rigRoot, { max = 44, size = 0.075, floorY = -3.1, color = { 0.48, 0.42, 0.37 } })
    local dust = Fx.Puffs.new(rigRoot, { max = 80, size = 0.65, color = { 0.62, 0.56, 0.48 }, opacity = 0.32, drag = 1.4, gravity = -0.04 })
    local sparks = Fx.Puffs.new(rigRoot, { max = 48, size = 0.16, color = { 1.0, 0.76, 0.46 }, additive = true, opacity = 0.95, drag = 2.4, gravity = 3.5 })
    local gemSparks = Fx.Puffs.new(rigRoot, { max = 48, size = 0.20, color = { 1.0, 1.0, 1.0 }, additive = true, opacity = 0.98, drag = 2.1, gravity = 2.6 })
    local motes = Fx.Puffs.new(rigRoot, { max = 28, size = 0.09, color = { 0.92, 0.79, 0.62 }, additive = true, opacity = 0.28, drag = 0.2, gravity = -0.01 })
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

    local rm = RockMat.Create({ scale = 3.4, bump = 0.52, rough = 0.78, wetDarken = 0.52, sparkle = 0.55 })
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

local function createJob(floorNum, rareBonus, _)
    local h = ensureHolder()
    if not h then return nil end

    local dId = "local_pit"
    local st = MineData.GetStratum(floorNum, dId)
    local seed = (baseSeed + floorNum * 313) % 1000
    local floorRoot = h:CreateChild("Floor" .. tostring(floorNum))
    floorRoot:SetDeepEnabled(false)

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
            local pos = Vector3(x, y, min(3.30, M.SurfZ(x, y) + r + depth))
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
            local pos = Vector3(x, y, min(3.30, M.SurfZ(x, y) + r + depthMin))
            placed[#placed + 1] = { pos = pos, r = r }
            return pos
        end
        return nil
    end

    -- 9 枚矿瘤：浅层 1~3 / 中层 4~6 / 深层 7~9（纵深越深，保底品质与高定异象越高）
    local nodules = {}
    for i = 1, 9 do
        local r = 0.36 + math.random() * 0.11
        local pos, dTier, tierMin
        if i == 1 then
            pos = tryPlace(-0.55, 0.55, -0.2, 0.8, r, 0.02, 0.04, 0.32, true)
            dTier, tierMin = 1, 0
        elseif i <= 3 then
            pos = tryPlace(-1.22, 1.22, -1.9, 1.9, r, 0.22, 0.75, 0.30, true)
            dTier, tierMin = 1, 0
        elseif i <= 6 then
            pos = tryPlace(-1.24, 1.24, -1.95, 1.95, r, 1.15, 1.95, 0.28, true)
            dTier, tierMin = 2, (i == 6 and 1 or 0)
        else
            pos = tryPlace(-1.20, 1.20, -1.85, 1.85, r, 2.20, 3.05, 0.28, true)
            dTier, tierMin = 3, (i == 9 and 2 or 1)
        end
        if pos then
            local rs = ((baseSeed * 31 + i * 7919 + dTier * 1301) % 99991) + 1
            local rough = MineData.MakeFloorRough(rs, dTier, rareBonus, { districtId = dId, minTier = tierMin })
            local nr = Pack.NoduleRadius(rough)
            local meta = MineData.ClassifyRough(rough)
            nodules[#nodules + 1] = {
                pos = pos,
                r = nr,
                rough = rough,
                meta = meta,
                starterPeek = (i == 1),
                exp = 0,
                found = false,
                taken = false,
            }
        end
    end

    local specials = {}
    local function addSpecial(kind, rad, pos, extra)
        if not pos then return end
        local built
        local seedVal = (baseSeed + #specials * 59 + 173)
        if kind == "supply" then
            built = MineFx.BuildSupplyFlask(floorRoot, pos, seedVal)
        elseif kind == "gold" then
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
        elseif kind == "blast" then
            built = MineFx.BuildBlastCrystal(floorRoot, pos, seedVal)
        elseif kind == "geode" then
            built = MineFx.BuildGeodeCluster(floorRoot, pos, extra.glowRgb, seedVal)
        elseif kind == "artifact" then
            built = MineFx.BuildExtraFindMesh(floorRoot, pos, extra.findDef, seedVal)
        end
        if not built then return end
        if built.node then built.node:SetDeepEnabled(false) end
        if built.seep then built.seep:SetEnabled(false) end
        specials[#specials + 1] = {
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
            exp = 0,
            found = false,
            taken = false,
        }
    end

    -- 2 瓶体力灯油补给（浅层 + 中层）
    addSpecial("supply", 0.30, tryPlace(-1.18, 1.18, -1.6, 1.7, 0.30, 0.30, 0.75, 0.24, true), {})
    addSpecial("supply", 0.30, tryPlace(-1.18, 1.18, -1.6, 1.7, 0.30, 1.30, 1.95, 0.24, true), {})

    -- 3 簇自然金矿与 2 簇自然银矿（浅/中/深三段矿脉 · 未知纯度整块占格入囊）
    local goldZones = {
        { tier = 1, zMin = 0.35, zMax = 0.95 },
        { tier = 2, zMin = 1.20, zMax = 1.90 },
        { tier = 3, zMin = 2.15, zMax = 3.00 },
    }
    for gi, gz in ipairs(goldZones) do
        local gItem = MetalData.MakeOreChunk(baseSeed * 19 + gi * 353, "gold", gz.tier)
        local rad = (gItem.shapeId == "s2x2") and 0.36 or 0.28
        addSpecial("gold", rad, tryPlace(-1.20, 1.20, -1.8, 1.8, rad, gz.zMin, gz.zMax, 0.24, true), { oreItem = gItem })
    end
    local silverZones = {
        { tier = 1, zMin = 0.45, zMax = 1.30 },
        { tier = (baseSeed % 2 == 0) and 3 or 2, zMin = 1.70, zMax = 2.75 },
    }
    for si, sz in ipairs(silverZones) do
        local sItem = MetalData.MakeOreChunk(baseSeed * 23 + si * 491, "silver", sz.tier)
        local rad = (sItem.shapeId == "s2x2") and 0.36 or 0.28
        addSpecial("silver", rad, tryPlace(-1.20, 1.20, -1.7, 1.7, rad, sz.zMin, sz.zMax, 0.24, true), { oreItem = sItem })
    end

    -- 2 簇震岩火石（爆开深层坑道）
    addSpecial("blast", 0.30, tryPlace(-1.10, 1.10, -1.4, 1.5, 0.30, 0.55, 1.25, 0.24, true), {})
    addSpecial("blast", 0.30, tryPlace(-1.10, 1.10, -1.4, 1.5, 0.30, 1.40, 2.10, 0.24, true), {})

    -- 1~2 个爆宝晶洞（中深层保底 1 个，深层 55% 几率再出 1 个）
    local gPos1 = tryPlace(-1.05, 1.05, -1.4, 1.4, 0.44, 1.60, 2.50, 0.26, true)
    if gPos1 then
        local gSample1 = MineData.MakeFloorRough(baseSeed + 991, 2, rareBonus, { minTier = 2, districtId = dId })
        addSpecial("geode", 0.44, gPos1, { glowRgb = MineData.RoughGlowRgb(gSample1) })
    end
    if math.random() < 0.55 then
        local gPos2 = tryPlace(-1.02, 1.02, -1.3, 1.4, 0.44, 2.35, 3.10, 0.26, false)
        if gPos2 then
            local gSample2 = MineData.MakeFloorRough(baseSeed + 1573, 3, rareBonus, { minTier = 2, districtId = dId })
            addSpecial("geode", 0.44, gPos2, { glowRgb = MineData.RoughGlowRgb(gSample2) })
        end
    end

    -- 2 件古件奇物（中层 + 深层）
    addSpecial("artifact", 0.30, tryPlace(-1.15, 1.15, -1.6, 1.6, 0.30, 0.90, 1.75, 0.24, true), { findDef = MineData.RollExtraFind(2) })
    addSpecial("artifact", 0.30, tryPlace(-1.15, 1.15, -1.6, 1.6, 0.30, 2.05, 3.00, 0.24, true), { findDef = MineData.RollExtraFind(3) })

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

    -- 预扁平化纯标量包围表（零 Vector3 分配）
    local flatNods = {}
    for _, nd in ipairs(nodules) do
        local r15 = nd.r * 1.5
        flatNods[#flatNods + 1] = {
            x = nd.pos.x, y = nd.pos.y, z = nd.pos.z,
            r10 = nd.r * 1.02, r15sq = r15 * r15,
        }
    end
    local flatSpecs = {}
    for _, sp in ipairs(specials) do
        local r14 = sp.r * 1.4
        flatSpecs[#flatSpecs + 1] = {
            x = sp.pos.x, y = sp.pos.y, z = sp.pos.z,
            r10 = sp.r * 1.0, r14sq = r14 * r14,
        }
    end
    local flatVeins = {}
    for _, nd in ipairs(nodules) do
        if nd.meta and nd.meta.tier >= 1 then
            flatVeins[#flatVeins + 1] = { x = nd.pos.x, y = nd.pos.y, z = nd.pos.z, r2 = (nd.r * 2.1) ^ 2 }
        end
    end
    for _, sp in ipairs(specials) do
        if sp.kind == "geode" or sp.kind == "gold" or sp.kind == "silver" then
            flatVeins[#flatVeins + 1] = { x = sp.pos.x, y = sp.pos.y, z = sp.pos.z, r2 = (sp.r * 2.0) ^ 2 }
        end
    end

    local field = Field.new(GRID_NX, GRID_NY, GRID_NZ, GRID_CELL, GRID_OX, GRID_OY, GRID_OZ)
    local nodN = #flatNods
    local specN = #flatSpecs
    local veinN = #flatVeins

    local function fillFn(x, y, z, i, j)
        local sz = surfZGrid[1 + i + GRID_NX * j]
        local d = (z - sz) * 2.0 + 0.28 * Field.Fbm(x * 0.85, y * 0.85, z * 0.85, 2, seed)
        if y < -3.05 then
            d = min(d, (-3.05 - y) * 2.0 + (z - (sz - 0.8)))
        end
        if z >= 3.68 then
            d = max(d, 2.5)
        end
        for n = 1, nodN do
            local fn = flatNods[n]
            local dx, dy, dz = x - fn.x, y - fn.y, z - fn.z
            local d2 = dx * dx + dy * dy + dz * dz
            if d2 < fn.r15sq then
                local dist = sqrt(d2)
                local cd = (dist - fn.r10) * 3.0
                if cd < d then d = cd end
            end
        end
        for n = 1, specN do
            local fs = flatSpecs[n]
            local dx, dy, dz = x - fs.x, y - fs.y, z - fs.z
            local d2 = dx * dx + dy * dy + dz * dz
            if d2 < fs.r14sq then
                local dist = sqrt(d2)
                local cd = (dist - fs.r10) * 3.0
                if cd < d then d = cd end
            end
        end
        local mv = 0
        for n = 1, veinN do
            local vs = flatVeins[n]
            local dx, dy, dz = x - vs.x, y - vs.y, z - vs.z
            if dx * dx + dy * dy + dz * dz < vs.r2 then
                mv = 4
                break
            end
        end
        if mv == 0 then
            local v = Field.VNoise(x * 0.45 + 3.1, y * 0.45, z * 0.45, seed + 5)
            if abs(v) < 0.045 then mv = 1
            elseif v > 0.36 then mv = 2
            elseif sin(y * 1.1 + v * 2.2) > 0.88 then mv = 3
            end
        end
        return d, mv, 0.82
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
        local wallMat = RockMat.Create({ scale = 3.4, bump = 0.52, rough = 0.78, wetDarken = 0.52, sparkle = 0.55 })
        local surfZGrid = job.surfZGrid
        local s1 = MineData.DEPTH_STRATA[1]
        local s2 = MineData.DEPTH_STRATA[2]
        local s3 = MineData.DEPTH_STRATA[3]
        local invCell = 1.0 / GRID_CELL
        job.field:AttachDeferred(job.floorRoot, wallMat.opaque, function(x, y, z, mid)
            local gi = floor((x - GRID_OX) * invCell + 0.5)
            local gj = floor((y - GRID_OY) * invCell + 0.5)
            if gi < 0 then gi = 0 elseif gi >= GRID_NX then gi = GRID_NX - 1 end
            if gj < 0 then gj = 0 elseif gj >= GRID_NY then gj = GRID_NY - 1 end
            local sz = surfZGrid[1 + gi + GRID_NX * gj] or 0.0
            local depth = z - sz
            local r, g, b
            if depth <= 1.10 then
                local c = s1[mid] or s1[0]
                r, g, b = c[1], c[2], c[3]
            elseif depth <= 1.40 then
                local t = (depth - 1.10) * 3.333333
                local a = s1[mid] or s1[0]
                local b2 = s2[mid] or s2[0]
                r = a[1] + (b2[1] - a[1]) * t
                g = a[2] + (b2[2] - a[2]) * t
                b = a[3] + (b2[3] - a[3]) * t
            elseif depth <= 2.35 then
                local c = s2[mid] or s2[0]
                r, g, b = c[1], c[2], c[3]
            elseif depth <= 2.65 then
                local t = (depth - 2.35) * 3.333333
                local a = s2[mid] or s2[0]
                local b2 = s3[mid] or s3[0]
                r = a[1] + (b2[1] - a[1]) * t
                g = a[2] + (b2[2] - a[2]) * t
                b = a[3] + (b2[3] - a[3]) * t
            else
                local c = s3[mid] or s3[0]
                r, g, b = c[1], c[2], c[3]
            end
            local k = 0.82 + 0.28 * Field.VNoise(x * 2.1, y * 2.1, z * 2.1, 4)
            local dark = y < -3.0 and 0.6 or 1.0
            return r * k * dark, g * k * dark, b * k * dark
        end, function() return 0.85 end, 0.80, nil, false)
        for _, nd in ipairs(job.nodules) do
            nd.node = MineFx.BuildNoduleMesh(job.floorRoot, nd)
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
