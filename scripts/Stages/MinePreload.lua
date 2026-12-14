-- 矿洞第 1~4 层分帧增量后台预加载器（每帧只做少量切片/块网格化，零卡顿秒进深潜）
local Gfx = require("Core/Gfx")
local Field = require("Rock/Field")
local RockMat = require("Rock/RockMat")
local Pack = require("Core/Pack")
local Config = require("Config")
local Store = require("Core/Store")
local MineData = require("Data/MineData")
local MineFx = require("Stages/MineFx")

local M = {}

local min, max, floor, sin, abs =
    math.min, math.max, math.floor, math.sin, math.abs

local holder = nil
local activeDistrict = "local_pit"
local baseSeed = ((os.time() * 97 + math.random(1, 999)) % 99999)
---@type table<integer, table>
local cache = {}     -- [floorNum] = job
---@type integer[]
local queue = {}     -- ordered floorNum list to step
local paused = false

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
    return max(-1.30, min(0.90, z))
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

local function createJob(floorNum, rareBonus, districtId)
    local h = ensureHolder()
    if not h then return nil end

    local dId = districtId or activeDistrict or "local_pit"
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
            local usePad = useFull and 0.10 or (pad or 0.34)
            local x = ax0 + math.random() * (ax1 - ax0)
            local y = ay0 + math.random() * (ay1 - ay0)
            local depth = depthMin + math.random() * (depthMax - depthMin)
            local pos = Vector3(x, y, min(1.02, M.SurfZ(x, y) + r + depth))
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
            local pos = Vector3(x, y, min(1.02, M.SurfZ(x, y) + r + depthMin))
            placed[#placed + 1] = { pos = pos, r = r }
            return pos
        end
        return nil
    end

    local nodules = {}
    for i = 1, 5 do
        local r = 0.36 + math.random() * 0.11
        local pos
        if floorNum == 1 and i == 1 then
            pos = tryPlace(-0.55, 0.55, -0.2, 0.8, r, 0.02, 0.04, 0.35)
        else
            pos = tryPlace(-1.25, 1.25, -2.0, 2.0, r, 0.22, 0.56, 0.34)
        end
        if pos then
            local rs = ((baseSeed * 31 + floorNum * 1301 + i * 7919) % 99991) + 1
            local rough = MineData.MakeFloorRough(rs, floorNum, rareBonus, { districtId = dId })
            local nr = Pack.NoduleRadius(rough)
            local meta = MineData.ClassifyRough(rough)
            nodules[#nodules + 1] = {
                pos = pos,
                r = nr,
                rough = rough,
                meta = meta,
                starterPeek = (floorNum == 1 and i == 1),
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
        local seedVal = (baseSeed + floorNum * 173 + #specials * 59)
        if kind == "supply" then
            built = MineFx.BuildSupplyFlask(floorRoot, pos, seedVal)
        elseif kind == "gold" then
            built = MineFx.BuildGoldNugget(floorRoot, pos, seedVal)
        elseif kind == "blast" then
            built = MineFx.BuildBlastCrystal(floorRoot, pos, seedVal)
        elseif kind == "geode" then
            built = MineFx.BuildGeodeCluster(floorRoot, pos, extra.glowRgb, seedVal)
        elseif kind == "crack" then
            built = MineFx.BuildDescentCrack(floorRoot, pos)
        end
        if not built then return end
        if built.node then built.node:SetDeepEnabled(false) end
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
            exp = 0,
            found = false,
            taken = false,
        }
    end

    addSpecial("supply", 0.30, tryPlace(-1.2, 1.2, -1.6, 1.8, 0.30, 0.22, 0.42, 0.24, true), {})
    local goldCount = (floorNum >= 4 and math.random() < 0.5) and 2 or 1
    for gi = 1, goldCount do
        local gAmt = math.random(st.goldMin, st.goldMax)
        addSpecial("gold", 0.28, tryPlace(-1.25, 1.25, -1.9, 1.9, 0.28, 0.24, 0.46, 0.24, gi == 1), { goldAmt = gAmt })
    end
    if floorNum == 3 or math.random() < st.geodeChance then
        local gPos = tryPlace(-1.05, 1.05, -1.3, 1.5, 0.44, 0.28, 0.54, 0.26, true)
        if gPos then
            local gSample = MineData.MakeFloorRough(baseSeed + floorNum * 991, floorNum + 1, rareBonus, { minTier = 2, districtId = dId })
            addSpecial("geode", 0.44, gPos, { glowRgb = MineData.RoughGlowRgb(gSample) })
        end
    end
    if math.random() < 0.45 then
        addSpecial("blast", 0.30, tryPlace(-1.15, 1.15, -1.5, 1.5, 0.30, 0.22, 0.40, 0.24, false), {})
    end
    local cX = (math.random() < 0.5 and -1 or 1) * (0.45 + math.random() * 0.65)
    addSpecial("crack", 0.36, tryPlace(cX - 0.35, cX + 0.35, -2.0, -0.7, 0.36, 0.20, 0.36, 0.22, true), {})
    floorRoot:SetDeepEnabled(false)

    local veinSources = {}
    for _, nd in ipairs(nodules) do
        if nd.meta and nd.meta.tier >= 1 then
            veinSources[#veinSources + 1] = { pos = nd.pos, r2 = (nd.r * 2.1) ^ 2 }
        end
    end
    for _, sp in ipairs(specials) do
        if sp.kind == "geode" or sp.kind == "gold" then
            veinSources[#veinSources + 1] = { pos = sp.pos, r2 = (sp.r * 2.0) ^ 2 }
        end
    end

    local field = Field.new(32, 44, 18, 0.19, -2.95, -4.08, -1.45)
    local function fillFn(x, y, z)
        local d = (z - M.SurfZ(x, y)) * 2.0 + 0.28 * Field.Fbm(x * 0.9, y * 0.9, z * 0.9, 3, seed)
        if y < -3.05 then
            d = min(d, (-3.05 - y) * 2.0 + (z - (M.SurfZ(x, y) - 0.8)))
        end
        for _, nd in ipairs(nodules) do
            local dist = (Vector3(x, y, z) - nd.pos):Length()
            if dist < nd.r * 1.5 then
                d = min(d, (dist - nd.r * 1.02) * 3.0)
            end
        end
        for _, sp in ipairs(specials) do
            local dist = (Vector3(x, y, z) - sp.pos):Length()
            if dist < sp.r * 1.4 then
                d = min(d, (dist - sp.r * 1.0) * 3.0)
            end
        end
        local mv = 0
        for _, vs in ipairs(veinSources) do
            local dx, dy, dz = x - vs.pos.x, y - vs.pos.y, z - vs.pos.z
            if dx * dx + dy * dy + dz * dz < vs.r2 then
                mv = 4
                break
            end
        end
        if mv == 0 then
            local v = Field.Fbm(x * 0.3 + 3.1, y * 0.3, z * 0.3, 3, seed + 5)
            if abs(v) < 0.018 then mv = 1
            elseif Field.Fbm(x * 0.5, y * 0.5, z * 0.5, 2, seed + 8) > 0.35 then mv = 2
            elseif sin(y * 1.1 + Field.Fbm(x * 0.3, y * 0.3, z * 0.3, 2, seed) * 3) > 0.88 then mv = 3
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
        local wColors = job.stratum.wallColors
        job.field:AttachDeferred(job.floorRoot, wallMat.opaque, function(x, y, z, mid)
            local c = wColors[mid] or wColors[0]
            local k = 0.82 + 0.28 * Field.VNoise(x * 2.1, y * 2.1, z * 2.1, 4)
            local dark = y < -3.0 and 0.6 or 1.0
            return c[1] * k * dark, c[2] * k * dark, c[3] * k * dark
        end, function() return 0.85 end, 0.80, nil, false)
        for _, nd in ipairs(job.nodules) do
            nd.node = MineFx.BuildNoduleMesh(job.floorRoot, nd)
        end
        job.floorRoot:SetDeepEnabled(false)
        job.phase = "mesh"
        return false
    elseif job.phase == "mesh" then
        job.field:RebuildDirty(chunkBudget or 4)
        if #job.field.dirtyList == 0 then
            job.phase = "ready"
            return true
        end
        return false
    end
    return true
end

local function queueFloor(floorNum)
    if cache[floorNum] then return end
    for _, f in ipairs(queue) do
        if f == floorNum then return end
    end
    queue[#queue + 1] = floorNum
end

function M.EnsureAhead(fromFloor)
    local f0 = max(1, floor(tonumber(fromFloor) or 1))
    for f = f0, max(4, f0 + 2) do
        if not cache[f] then
            queueFloor(f)
        end
    end
end

function M.SetDistrict(districtId)
    local dId = districtId or "local_pit"
    if dId == activeDistrict then return end
    activeDistrict = dId
    M.ResetForNextTrip()
end

function M.ResetForNextTrip()
    for _, job in pairs(cache) do
        destroyJob(job)
    end
    cache = {}
    queue = {}
    baseSeed = ((os.time() * 97 + math.random(1, 999)) % 99999)
    M.EnsureAhead(1)
end

function M.SetPaused(v)
    paused = v and true or false
end

function M.IsReady(floorNum)
    local job = cache[floorNum]
    return job ~= nil and job.phase == "ready"
end

function M.Tick(_)
    if paused or not Gfx.scene then return end
    if #queue == 0 and not cache[1] then
        M.EnsureAhead(1)
    end
    local f = queue[1]
    if not f then return end
    local job = cache[f]
    if not job then
        local rb = Config.MineRareBonus(Store.state)
        job = createJob(f, rb, activeDistrict)
        if not job then return end
        cache[f] = job
        return
    end
    if stepJob(job, 1, 2) then
        table.remove(queue, 1)
    end
end

function M.TakeFloor(floorNum, targetParent, rareBonus, districtId)
    if districtId and districtId ~= activeDistrict then
        M.SetDistrict(districtId)
    end
    local job = cache[floorNum]
    cache[floorNum] = nil
    for i = #queue, 1, -1 do
        if queue[i] == floorNum then
            table.remove(queue, i)
        end
    end
    if not job then
        job = createJob(floorNum, rareBonus or 0, activeDistrict)
    end
    while job and job.phase ~= "ready" do
        stepJob(job, 18, 9999)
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
    M.EnsureAhead(floorNum + 1)
    return job
end

return M
