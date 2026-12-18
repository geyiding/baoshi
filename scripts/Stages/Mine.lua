-- 下矿采石：后台4层预加载 + 矿工头灯照明 + 体素矿壁 + 3D光学爆宝 + 收工入仓
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")
local Fx = require("Core/Fx")
local Field = require("Rock/Field")
local Pack = require("Core/Pack")
local Backpack = require("Gui/Backpack")
local MineData = require("Data/MineData")
local MetalData = require("Data/MetalData")
local MineFx = require("Stages/MineFx")
local MinePreload = require("Stages/MinePreload")
local LootReveal = require("Gui/LootReveal")
local RoughTrade = require("Core/RoughTrade")
local Achievements = require("Core/Achievements")
local MineSummaryModal = require("Gui/MineSummaryModal")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, abs, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.abs, math.sqrt, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, doneBtn, bagBtn, zoomOutBtn, zoomOutWrap, revealCanvas, mineCanvas
local revealVis = false

local LANTERN_ART = {
    path = "Textures/Mine/mine_lantern.png",
}

local SHAFT_OP_CAP = 320
local STRIKE_MIN_INTERVAL = 0.14
local HINT_SLICE = { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }
local ZOOM_LEVELS = {
    { label = "放大",   z = -10.8, panScale = 0.0,  depthMul = 1.0, skin = "ink" },
    { label = "再放大", z = -7.6,  panScale = 0.72, depthMul = 1.0, skin = "inkActive" },
    { label = "全景",   z = -5.8,  panScale = 1.00, depthMul = 1.0, skin = "gold" },
}
local DEPTH_DEADBAND = 0.95 -- 深度变化 >= 0.95 世界单位（约 2.85 米）才步进镜头距离

local function round3(v)
    return floor((tonumber(v) or 0) * 1000 + 0.5) / 1000
end

local function curShaft()
    return Store.GetMineShaft and Store.GetMineShaft((S and S.districtId) or "local_pit") or (Store.state and Store.state.mineShaft)
end

local function applyDepthWithDeadband(rawZ, force)
    if not S then return false end
    local minZ = S.windowZ or 0
    local z = max(minZ, tonumber(rawZ) or minZ)
    if z < minZ + 0.25 then z = minZ end
    if force or abs(z - (S.camTargetZ or minZ)) >= DEPTH_DEADBAND then
        S.camTargetZ = z
        return true
    end
    return false
end

local function setZoomIdx(idx, instant)
    if not S then return end
    local n = #ZOOM_LEVELS
    local nextIdx = max(1, min(n, floor(tonumber(idx) or 1)))
    local cfg = ZOOM_LEVELS[nextIdx]
    S.zoomIdx = nextIdx
    S.camMode = (nextIdx > 1) and "mining" or "overview"
    if nextIdx == 1 then
        S.panTargetX, S.panTargetY = 0, 0
        applyDepthWithDeadband(S.windowZ or 0, true)
    else
        S.panTargetX = max(-1.05 * cfg.panScale, min(1.05 * cfg.panScale, S.panTargetX or 0))
        S.panTargetY = max(-1.60 * cfg.panScale, min(1.35 * cfg.panScale, S.panTargetY or 0))
    end
    if instant then
        S.camZBase = cfg.z
        S.camPanScale = cfg.panScale
        S.camDepthMul = cfg.depthMul
        S.camZoomFrac = max(0, min(1, (cfg.z - (-10.8)) / 5.0))
        S.panX = S.panTargetX
        S.panY = S.panTargetY
        S.camFocusZ = S.camTargetZ or 0
    end
    if zoomOutBtn then
        zoomOutBtn:SetText(cfg.label)
        if cfg.skin == "ink" then
            zoomOutBtn:SetActive(false, "ink", false)
        else
            zoomOutBtn:SetActive(true, cfg.skin, false)
        end
    end
    if zoomOutWrap then
        zoomOutWrap:SetVisible(true)
    end
end

local function syncRevealVisible()
    local act = (S ~= nil and S.reveal ~= nil and S.reveal:IsActive()) and true or false
    if S then S.revealVisible = act end
    if revealCanvas and act ~= revealVis then
        revealVis = act
        revealCanvas:SetVisible(act)
    end
end

local function openReveal(info, onClose)
    if not S or not S.reveal then return end
    S.reveal:Play(info, function(closedInfo)
        if onClose then onClose(closedInfo) end
        syncRevealVisible()
    end)
    syncRevealVisible()
end

local function windowBackProtect(_, _, pz)
    local f = S and S.field
    if not f then return false end
    return pz >= (f.oz + (f.nz - 2.3) * f.cell)
end

local function computeExposure(pos, rad)
    local camPos = (Gfx.cameraNode and Gfx.cameraNode.worldPosition) or Vector3(0, 0.1, -9.2)
    local rOff = rad * 0.56
    local rDiag = rad * 0.40
    local rays = {
        { 0, 0, 0.24 },
        { rOff, 0, 0.11 },
        { -rOff, 0, 0.11 },
        { 0, rOff, 0.11 },
        { 0, -rOff, 0.11 },
        { rDiag, rDiag, 0.08 },
        { -rDiag, rDiag, 0.08 },
        { rDiag, -rDiag, 0.08 },
        { -rDiag, -rDiag, 0.08 },
    }
    local clearScore = 0.0
    local minSolidSteps = 99
    for _, rv in ipairs(rays) do
        local p0 = Vector3(pos.x + rv[1], pos.y + rv[2], pos.z - rad * 1.05)
        local dir = (camPos - p0):Normalized()
        local dx, dy, dz = dir.x * 0.20, dir.y * 0.20, dir.z * 0.20
        local px, py, pz = p0.x, p0.y, p0.z
        local solidSteps = 0
        for _ = 1, 30 do
            if pz <= -1.45 then break end
            if S.field:Sample(px, py, pz) > 0.04 then
                solidSteps = solidSteps + 1
            end
            px = px + dx
            py = py + dy
            pz = pz + dz
        end
        if solidSteps == 0 then
            clearScore = clearScore + rv[3]
        end
        if solidSteps < minSolidSteps then
            minSolidSteps = solidSteps
        end
    end
    if clearScore > 0 then
        return min(1.0, clearScore)
    elseif minSolidSteps == 1 then
        return 0.10
    elseif minSolidSteps == 2 then
        return 0.065
    elseif minSolidSteps == 3 then
        return 0.045
    elseif minSolidSteps == 4 then
        return 0.030
    elseif minSolidSteps == 5 then
        return 0.018
    end
    return 0.0
end

local function requiredExposure(item, kind)
    if not item then return 0.72 end
    if item.pocketId then return 0.50 end
    if kind == "special" and (item.kind == "gold" or item.kind == "silver") then
        return 0.60
    end
    return 0.72
end

local function spawnPickSwing(wPos, wNorm, isCrit, didBreak)
    if not S or not wPos or not S.pickaxe then return end
    S.pickaxe:Strike(wPos, wNorm, isCrit, didBreak, function(tipPos)
        if not S then return end
        local impactAt = tipPos or wPos
        local dirVec = wNorm or Vector3(0, 0, -1)
        if S.sparks then
            S.sparks:Emit(impactAt + dirVec * 0.04, isCrit and 10 or (didBreak and 7 or 5), { speed = isCrit and 3.0 or 2.3, up = 0.45, life = 0.28, dir = dirVec })
        end
        if S.lightFx then
            S.lightFx:MiniGlint(impactAt, isCrit and { 1.0, 0.90, 0.56 } or { 1.0, 0.95, 0.84 }, isCrit and 1.15 or 0.78)
        end
    end)
end

local function refreshMineButtons()
    if not S then return end
    local cols, rows = Config.BackpackGrid(Store.state)
    local haul = Store.state.haul or {}
    Pack.EnsurePacked(haul, cols, rows)
    local used = Pack.UsedCells(haul)
    local total = cols * rows
    if bagBtn then
        bagBtn:SetText(string.format("矿囊 %d/%d", floor(used), floor(total)))
    end
    if doneBtn then
        local hasAny = (#haul > 0)
            or ((S.artifactsFound or 0) > 0)
            or ((S.goldOreG or 0) > 0)
            or ((S.silverOreG or 0) > 0)
            or ((S.goldOreEarned or 0) > 0)
            or ((S.silverOreEarned or 0) > 0)
        doneBtn:SetDisabled((not hasAny) and S.stamina > 0)
    end
end

local function triggerFullBagBanner(item)
    if not S then return end
    Audio.Play("drop", 0.65)
    local sub = "点矿囊整理或收工"
    if item then
        Pack.InitRoughShape(item)
        sub = string.format("%s·%d格，点矿囊腾位", Pack.DisplayLabel(item), floor(Pack.CellCount(item.shapeId)))
    end
    if S.overlay then
        S.overlay:TriggerBanner("满", "矿囊已满", sub, { 0.94, 0.48, 0.36 }, false)
    end
end

local function disposeMineItem(item)
    if not item then return end
    if item.node then
        item.node:SetDeepEnabled(false)
        item.node:Remove()
        item.node = nil
    end
    if item.seep then
        item.seep:SetDeepEnabled(false)
        item.seep:Remove()
        item.seep = nil
    end
    item.halo = nil
    item.haloMat = nil
    item.seepMat = nil
end

local pushUniqueKey, markShaftDirty

local function recordTripItem(thumbEntry, estDelta, stoneInc, goldGInc, silverGInc)
    if not S or not S.tripStats then return end
    local ts = S.tripStats
    ts.stoneCnt = (ts.stoneCnt or 0) + (stoneInc or 0)
    ts.goldG = (ts.goldG or 0) + (goldGInc or 0)
    ts.silverG = (ts.silverG or 0) + (silverGInc or 0)
    ts.estValue = (ts.estValue or 0) + max(0, floor(tonumber(estDelta) or 0))
    if not thumbEntry then return end
    ts.thumbs = ts.thumbs or {}
    if thumbEntry.kind == "ore" then
        for _, ex in ipairs(ts.thumbs) do
            if ex.kind == "ore" and ex.oreType == thumbEntry.oreType then
                ex.weightG = (ex.weightG or 0) + (thumbEntry.weightG or 0)
                ex.estVal = (ex.estVal or 0) + (thumbEntry.estVal or 0)
                ex.badge = (ex.weightG > 0) and (tostring(floor(ex.weightG)) .. "g") or ex.badge
                return
            end
        end
    end
    if #ts.thumbs < 24 then
        ts.thumbs[#ts.thumbs + 1] = thumbEntry
    end
end

local function collectNodule(nd)
    if not S or nd.taken then return end
    local cols, rows = Config.BackpackGrid(Store.state)
    Store.state.haul = Store.state.haul or {}
    Pack.EnsurePacked(Store.state.haul, cols, rows)

    if Store.state and Store.state.tutorialDone ~= true and Store.state.tutorialStoneMined ~= true and nd.rough then
        local cat = Pack.CategoryOf(nd.rough)
        if cat ~= "ore" and cat ~= "curio" and not nd.rough.tutorialRough then
            nd.rough = MinePreload.MakeTutorialRough((tonumber(nd.rough.seed) or 101) + 17)
            nd.meta = MineData.ClassifyRough(nd.rough)
        end
    end

    local function finishTake()
        nd.taken = true
        if nd.rough and nd.rough.tutorialRough and Store.state then
            Store.state.tutorialStoneMined = true
        end
        local savedPos = nd.pos
        disposeMineItem(nd)
        Pack.InitRoughShape(nd.rough)
        local meta = nd.meta or MineData.ClassifyRough(nd.rough)
        local rgb = meta.glowRgb or MineData.RoughGlowRgb(nd.rough) or { 1.0, 0.80, 0.44 }
        local trueVal = RoughTrade.TrueOpenedValue(nd.rough)
        local stars, rTier, ribbonTxt = MineData.RateRoughStars(nd.rough, trueVal)

        if stars >= 7 then
            Audio.Play("reveal", 0.95)
            Audio.Play("stamp", 0.72)
            Audio.Play("sparkle", 0.90)
        elseif stars >= 5 then
            Audio.Play("reveal", 0.90)
            Audio.Play("sparkle", 0.80)
        elseif stars >= 4 then
            Audio.Play("reveal", 0.86)
        else
            Audio.Play("pop", 0.94)
        end

        if savedPos then S.lampTarget = savedPos end
        S.recentItem = nd.rough
        S.recentItemT = 0.85
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        S.floorCollected = (S.floorCollected or 0) + 1
        local sh = curShaft()
        local nodKey = nd.key or nd.idx
        if sh and nodKey then
            pushUniqueKey(sh.takenNods, nodKey)
        end
        local info = RoughTrade.InspectInfo(nd.rough)
        if nd.rough and nd.rough.kind == "jade" then
            Store.RecordMineralCodex("jade:" .. tostring(nd.rough.stone or "jade"), info and info.extVal or trueVal or 0)
        end
        recordTripItem(MineSummaryModal.BuildThumbEntry({ kind = "rough", rough = nd.rough, estVal = info and info.extVal or 0 }), info and info.extVal or 0, 1, 0, 0)
        markShaftDirty(true)
        refreshMineButtons()

        Achievements.CheckRoughMined(nd.rough, trueVal)

        if stars >= 4 then
            openReveal({
                tier = rTier,
                stars = stars,
                maxStars = MineData.STAR_MAX or 10,
                ribbon = ribbonTxt,
                image = nd.rough.sprite,
                name = Pack.DisplayLabel(nd.rough),
                note = Pack.ClueLine(nd.rough),
                rgb = rgb,
            }, function()
                if S and S.overlay and savedPos then
                    S.overlay:SpawnBagFly(savedPos, nd.rough, rgb, 0)
                end
                refreshMineButtons()
            end)
        else
            if S and S.overlay and savedPos then
                S.overlay:SpawnBagFly(savedPos, nd.rough, rgb, 0)
                S.overlay:SpawnFloat(savedPos, Pack.DisplayLabel(nd.rough), C.paper, 0.95)
            end
        end
    end

    if Pack.TryAdd(Store.state.haul, cols, rows, nd.rough, Config.HasAbility(Store.state, "backpack")) then
        finishTake()
        if not S.hintWarn then S.hintMain = "" end
        return
    end

    triggerFullBagBanner(nd.rough)
end

local function pocketById(id)
    if not S or not S.pockets then return nil end
    for _, pk in ipairs(S.pockets) do
        if pk.id == id then return pk end
    end
    return nil
end

local function pocketFrontSolidSteps(pk)
    if not S or not S.field or not pk then return 0 end
    local px, py, pz = pk.pos.x, pk.pos.y, pk.pos.z - pk.rz * 0.75
    local solid = 0
    for _ = 1, 30 do
        if pz <= -1.45 then break end
        if S.field:Sample(px, py, pz) > 0.04 then
            solid = solid + 1
        end
        pz = pz - 0.14
    end
    return solid
end

local function round1(v)
    return floor((tonumber(v) or 0) * 10 + 0.5) / 10
end

local function q100(v)
    return floor((tonumber(v) or 0) * 100 + 0.5)
end

pushUniqueKey = function(arr, val)
    if type(arr) ~= "table" or not val or val == "" then return end
    if type(val) == "number" and val <= 0 then return end
    for _, existing in ipairs(arr) do
        if existing == val then return end
    end
    arr[#arr + 1] = val
end

markShaftDirty = function(soon)
    Store.MarkDirty()
    if soon then
        Store.localTimer = max(Store.localTimer or 0, 28.0)
    end
end

local function recordShaftOp(op)
    local sh = curShaft()
    if not sh or type(sh.ops) ~= "table" then return end
    local ops = sh.ops
    if op[1] == 2 or op[1] == 3 then
        local cx, cy, cz = op[2], op[3], op[4]
        local rad = (op[1] == 2) and (op[8] or 0) or (op[5] or 0)
        local r2 = (rad * 0.55) ^ 2
        for i = #ops, 1, -1 do
            local old = ops[i]
            if old and old[1] == 1 then
                local dx, dy, dz = (old[2] or 0) - cx, (old[3] or 0) - cy, (old[4] or 0) - cz
                if dx * dx + dy * dy + dz * dz <= r2 then
                    table.remove(ops, i)
                end
            end
        end
    end
    if #ops >= SHAFT_OP_CAP then
        for i = 1, #ops do
            if ops[i] and ops[i][1] == 1 then
                table.remove(ops, i)
                break
            end
        end
        if #ops >= SHAFT_OP_CAP then
            table.remove(ops, 1)
        end
    end
    ops[#ops + 1] = op
end

local function checkMilestones(sh)
    if not sh or not MineData.SHAFT_MILESTONES then return end
    local cur = sh.milestoneIdx or 0
    local total = sh.totalM or 0
    while cur < #MineData.SHAFT_MILESTONES do
        local nxt = MineData.SHAFT_MILESTONES[cur + 1]
        if not nxt or total < nxt.m then break end
        cur = cur + 1
        sh.milestoneIdx = cur
        Store.state.money = (Store.state.money or 0) + (nxt.gold or 0)
        Audio.Play("reveal", 0.82)
        if S and S.overlay then
            S.overlay:TriggerBanner("深", nxt.title, string.format("里程碑赏金 +%d元", nxt.gold or 0), nil, false)
        end
        Kit.RefreshChrome()
    end
end

local function replayShaftOps(sh)
    if not S or not S.field or not sh or type(sh.ops) ~= "table" or #sh.ops == 0 then
        return -9.0
    end
    local rebuilt = false
    local maxReachZ = -9.0
    for _, op in ipairs(sh.ops) do
        local k = op[1]
        if k == 1 and #op >= 9 then
            S.field:DamagePoly(op[2] * 0.01, op[3] * 0.01, op[4] * 0.01, op[5] * 0.01, op[6] * 0.01, op[7] * 0.01, 0.74, op[8] * 0.01, op[9])
            S.field:CarvePoly(op[2] * 0.01, op[3] * 0.01, op[4] * 0.01, op[5] * 0.01, op[6] * 0.01, op[7] * 0.01, 0.18, 0.28, (op[9] % 89) + 17, windowBackProtect, 3, true)
            rebuilt = true
        elseif k == 2 and #op >= 10 then
            S.field:CarvePoly(op[2] * 0.01, op[3] * 0.01, op[4] * 0.01, op[5] * 0.01, op[6] * 0.01, op[7] * 0.01, op[8] * 0.01, op[9] * 0.01, op[10], windowBackProtect, 4 + (op[10] % 2), false)
            local rz = op[4] * 0.01 + op[8] * 0.01 * 0.42
            if rz > maxReachZ then maxReachZ = rz end
            rebuilt = true
        elseif k == 3 and #op >= 6 then
            S.field:CarvePoly(op[2] * 0.01, op[3] * 0.01, op[4] * 0.01, 0, 0, -1, op[5] * 0.01, 1.85, op[6], windowBackProtect, 5, false)
            local rz = op[4] * 0.01
            if rz > maxReachZ then maxReachZ = rz end
            rebuilt = true
        end
    end
    if rebuilt then
        S.field:RebuildDirty(9999)
    end
    S.carveSeed = (#sh.ops % 89) + 1
    return maxReachZ
end

local function syncTotalDepth(rawM)
    if not S then return end
    local sh = curShaft()
    local cand = round1(max(0, tonumber(rawM) or 0))
    if sh then
        if cand > (sh.totalM or 0) then
            sh.totalM = cand
        end
        S.totalDepthM = sh.totalM
        S.stratum = MineData.GetStratum(sh.totalM or 0, S.districtId)
        if Store.state.stats then
            Store.state.stats.deepestM = max(Store.state.stats.deepestM or 0, sh.totalM)
        end
        Achievements.CheckDepth(sh.totalM)
        checkMilestones(sh)
    else
        S.totalDepthM = max(S.totalDepthM or 0, cand)
    end
end

local function maybeShiftTunnel()
    if not S or not S.job or not S.field then return false end
    local shifted = false
    while (S.deepestReachZ or 0) >= (S.windowZ or 0) + 2.30 do
        S.windowCells = (S.windowCells or 0) + MinePreload.SHIFT_CELLS
        S.windowZ = round3(S.windowCells * MinePreload.GRID_CELL)
        MinePreload.ShiftWindow(S.job, S.windowZ, true)
        S.nodules = S.job.nodules or {}
        S.specials = S.job.specials or {}
        S.pockets = S.job.pockets or {}
        S.field:RebuildDirty(48)
        local sh = curShaft()
        if sh then
            sh.windowCells = S.windowCells
            sh.windowZ = S.windowZ
            sh.deepestReachZ = round3(S.deepestReachZ or 0)
            if type(sh.ops) == "table" then
                local minKeepZ = (S.field.oz - 1.0) * 100
                local kept = {}
                for _, op in ipairs(sh.ops) do
                    if (op[4] or 0) >= minKeepZ then
                        kept[#kept + 1] = op
                    end
                end
                sh.ops = kept
            end
        end
        shifted = true
    end
    if shifted then
        markShaftDirty(true)
    end
    return shifted
end

local function updateDepthFromWorld(_, _, reachZ)
    if not S then return end
    local rZ = max(S.windowZ or 0, tonumber(reachZ) or 0)
    if rZ > (S.deepestReachZ or 0) then
        S.deepestReachZ = rZ
    end
    local sh = curShaft()
    if sh then
        sh.deepestReachZ = round3(max(sh.deepestReachZ or 0, S.deepestReachZ or 0))
    end
    local rawM = max(0, ((S.deepestReachZ or 0) - 0.1) * MinePreload.DEPTH_M_PER_Z)
    syncTotalDepth(rawM)
    maybeShiftTunnel()
    local targetZ = max(S.windowZ or 0, rZ - 0.55)
    applyDepthWithDeadband(targetZ, false)
end

local CAM_DEPTH_OFFSETS = {
    { 0.00,  0.00, 0.40 },
    { -0.28, 0.00, 0.15 },
    { 0.28,  0.00, 0.15 },
    { 0.00, -0.28, 0.15 },
    { 0.00,  0.28, 0.15 },
}

local function sampleFocusZ(wx, wy)
    local wz = S and S.windowZ or 0
    if not S or not S.field then
        local sz = max(wz, MinePreload.SurfZ(wx, wy))
        return max(wz, sz - 0.55), sz
    end
    local sumZ = 0.0
    local fwd = Vector3(0, 0, 1)
    for _, o in ipairs(CAM_DEPTH_OFFSETS) do
        local sx, sy = wx + o[1], wy + o[2]
        local hit = S.field:Raycast(Ray(Vector3(sx, sy, wz - 4.0), fwd), 14.0)
        local pz = (hit and hit.worldPos) and hit.worldPos.z or max(wz, MinePreload.SurfZ(sx, sy))
        sumZ = sumZ + pz * o[3]
    end
    return max(wz, sumZ - 0.55), sumZ
end

local function syncPanFocus(force)
    if not S or (S.zoomIdx or 1) <= 1 or not S.field then return end
    local px = S.panTargetX or 0
    local py = S.panTargetY or 0
    if not force then
        local dPan = abs(px - (S.lastSamplePanX or 0)) + abs(py - (S.lastSamplePanY or 0))
        if dPan < 0.06 or ((S.t or 0) - (S.lastCamSampleT or -9)) < 0.06 then
            return
        end
    end
    local tz, avgZ = sampleFocusZ(px, py)
    applyDepthWithDeadband(tz, false)
    S.lastSamplePanX = px
    S.lastSamplePanY = py
    S.lastCamSampleT = S.t or 0
    S.lampTarget = Vector3(px, py, avgZ)
end

local function breachPocket(pk, silent)
    if not S or not pk or pk.breached then return end
    pk.breached = true
    local seedUsed = (S.carveSeed % 89)
    if S.field then
        S.field:CarvePoly(pk.pos.x, pk.pos.y, pk.pos.z - pk.rz * 0.72, 0, 0, -1, pk.r * 0.86, 1.85, seedUsed, windowBackProtect, 5, false)
        S.carveSeed = S.carveSeed + 1
        S.field:RebuildDirty(8)
    end
    if pk.liningNode then pk.liningNode:SetDeepEnabled(true) end
    if pk.shellGlow then pk.shellGlow:SetEnabled(false) end

    local sh = curShaft()
    if sh and not silent then
        recordShaftOp({ 3, q100(pk.pos.x), q100(pk.pos.y), q100(pk.pos.z - pk.rz * 0.72), q100(pk.r * 0.86), seedUsed })
        pushUniqueKey(sh.breached, pk.key or pk.id)
    end

    S.geodesOpened = (S.geodesOpened or 0) + 1
    if not silent and Store.state.stats then
        Store.state.stats.geodes = (Store.state.stats.geodes or 0) + 1
    end
    for _, it in ipairs(pk.items or {}) do
        if not it.taken then
            it.found = true
            it.exp = 1.0
            if it.node then it.node:SetDeepEnabled(true) end
        end
    end

    if not silent then
        Audio.Play("geode_breach", 0.95)
        S.lampTarget = pk.pos
        S.hitstop = 0.08
        S.zoomKick = 0
        S.shake = 0.15
        if S.debris then S.debris:Burst(pk.pos, 18, { speed = 3.2, up = 2.2 }) end
        if S.dust then S.dust:Emit(pk.pos, 16, { speed = 1.0, up = 0.25, life = 1.6 }) end
        if S.sparks then S.sparks:Emit(pk.pos, 8, { speed = 2.6, up = 0.6, life = 0.32 }) end
        if S.overlay then
            S.overlay:TriggerBanner("洞", "发现空心晶洞", string.format("内藏矿料×%d", #(pk.items or {})), nil, false)
        end
        updateDepthFromWorld(pk.pos.x, pk.pos.y, pk.pos.z)
        markShaftDirty(true)
    end
end

local function refreshExposures(silent, nearPos)
    if not S then return end
    local nx, ny, nz
    if nearPos then nx, ny, nz = nearPos.x, nearPos.y, nearPos.z end
    local function inNearRange(p)
        if not nearPos or not p then return true end
        local dx, dy, dz = p.x - nx, p.y - ny, p.z - nz
        return (dx * dx + dy * dy + dz * dz) <= 4.84
    end

    for _, pk in ipairs(S.pockets or {}) do
        if not pk.breached and inNearRange(pk.pos) then
            local steps = pocketFrontSolidSteps(pk)
            if steps == 0 then
                breachPocket(pk, silent)
            end
        end
    end

    for _, nd in ipairs(S.nodules) do
        if nd.taken then
            disposeMineItem(nd)
        elseif nd.pocketId then
            local pk = pocketById(nd.pocketId)
            if pk and pk.breached then
                nd.exp = 1.0
                nd.found = true
                nd.collectible = true
                if nd.node then nd.node:SetDeepEnabled(true) end
            else
                nd.exp = 0.0
                nd.found = false
                nd.collectible = false
                if nd.node then nd.node:SetDeepEnabled(false) end
            end
        elseif inNearRange(nd.pos) then
            nd.exp = computeExposure(nd.pos, nd.r)
            nd.collectible = (nd.exp >= requiredExposure(nd, "nodule"))
            if not nd.found and nd.exp >= 0.25 then
                nd.found = true
                local meta = nd.meta or { tier = 0 }
                if not silent then
                    if meta.tier >= 1 then
                        Audio.Play("tink", 0.72)
                    else
                        Audio.Play("sparkle", 0.55)
                    end
                end
            end
            local vis = (nd.starterPeek or nd.exp >= 0.15 or nd.found) and true or false
            if nd.node then nd.node:SetDeepEnabled(vis) end
        end
    end

    for _, sp in ipairs(S.specials) do
        if sp.taken then
            disposeMineItem(sp)
        elseif sp.pocketId then
            local pk = pocketById(sp.pocketId)
            if pk and pk.breached then
                sp.exp = 1.0
                sp.found = true
                sp.collectible = true
                if sp.node then sp.node:SetDeepEnabled(true) end
            else
                sp.exp = 0.0
                sp.found = false
                sp.collectible = false
                if sp.node then sp.node:SetDeepEnabled(false) end
            end
        elseif inNearRange(sp.pos) then
            sp.exp = computeExposure(sp.pos, sp.r)
            sp.collectible = (sp.exp >= requiredExposure(sp, "special"))
            if not sp.found and sp.exp >= 0.25 then
                sp.found = true
                if not silent then
                    if sp.kind == "crack" then
                        S.crackFound = true
                        Audio.Play("sparkle", 0.55)
                        S.overlay:SpawnFloat(sp.pos, "暗道已露", C.jade, 0.95)
                        S.overlay.divePulse = 1.0
                    else
                        Audio.Play("tink", 0.70)
                    end
                elseif sp.kind == "crack" then
                    S.crackFound = true
                end
            end
            local vis = (sp.exp >= 0.15 or sp.found) and true or false
            if sp.node then sp.node:SetDeepEnabled(vis) end
        end
    end
end

local buildFloor

local function descendNextFloor(_)
end

local function collectSpecial(sp)
    if not S or sp.taken then return end
    if sp.kind == "gold" or sp.kind == "silver" then
        local ore = sp.oreItem or MetalData.MakeOreChunk(
            (os.time() * 31 + S.floor * 197 + math.random(1, 997)) % 999983,
            sp.kind,
            (sp.pos.z >= 2.2) and 3 or ((sp.pos.z >= 1.2) and 2 or 1),
            { weightG = math.random(140, 320), shapeId = "s1x1" }
        )
        Pack.InitRoughShape(ore)
        local cols, rows = Config.BackpackGrid(Store.state)
        Store.state.haul = Store.state.haul or {}
        Pack.EnsurePacked(Store.state.haul, cols, rows)
        local addedG = MetalData.OreWeightG(ore)
        local ok, _, targetItem = Pack.TryAdd(Store.state.haul, cols, rows, ore, Config.HasAbility(Store.state, "backpack"))
        if not ok then
            triggerFullBagBanner(ore)
            return
        end
        local savedPos = sp.pos
        sp.taken = true
        disposeMineItem(sp)
        local purity = tonumber(ore.purity) or 0
        local isBigReveal = (addedG >= 1000 and purity >= 0.88)
        local rgb = (sp.kind == "gold") and { 255, 206, 78 } or { 196, 222, 250 }
        if isBigReveal then
            Audio.Play("coin", sp.kind == "gold" and 0.95 or 0.92)
            Audio.Play("reveal", 0.85)
        else
            Audio.Play("coin", sp.kind == "gold" and 0.90 or 0.86)
        end
        if savedPos then S.lampTarget = savedPos end
        S.recentItem = targetItem or ore
        S.recentItemT = 0.85
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        S.floorCollected = (S.floorCollected or 0) + 1
        if sp.kind == "gold" then
            S.goldOreEarned = (S.goldOreEarned or 0) + 1
            S.goldOreG = (S.goldOreG or 0) + addedG
        else
            S.silverOreEarned = (S.silverOreEarned or 0) + 1
            S.silverOreG = (S.silverOreG or 0) + addedG
        end
        if not S.hintWarn then S.hintMain = "" end
        local sh = curShaft()
        local spKey = sp.key or sp.idx
        if sh and spKey then
            pushUniqueKey(sh.takenSpecs, spKey)
        end
        local oreSell = MetalData.OreSellPrice(ore)
        Store.RecordMineralCodex("ore:" .. tostring(sp.kind or "gold"), oreSell)
        recordTripItem(
            MineSummaryModal.BuildThumbEntry({ kind = "ore", oreType = sp.kind, weightG = addedG, estVal = oreSell }),
            oreSell,
            0,
            (sp.kind == "gold") and addedG or 0,
            (sp.kind == "silver") and addedG or 0
        )
        markShaftDirty(true)
        refreshMineButtons()

        if isBigReveal then
            openReveal({
                tier = 2,
                stars = 3,
                maxStars = MineData.STAR_MAX or 10,
                ribbon = (sp.kind == "gold") and "获得金矿" or "获得银矿",
                image = ore.sprite,
                name = string.format("%s·%s", Pack.DisplayLabel(ore), MetalData.FormatWeight(addedG)),
                note = Pack.ClueLine(ore),
                rgb = rgb,
            }, function()
                if S and S.overlay and savedPos then
                    S.overlay:SpawnBagFly(savedPos, ore, sp.glowRgb, 0, true)
                end
                refreshMineButtons()
            end)
        elseif S.overlay and savedPos then
            S.overlay:SpawnBagFly(savedPos, ore, sp.glowRgb or rgb, 0, true)
            local lbl = sp.kind == "gold" and "金矿" or "银矿"
            S.overlay:SpawnFloat(savedPos, string.format("%s +%s", lbl, MetalData.FormatWeight(addedG)), rgb, 0.96)
        end
        return
    end

    if sp.kind == "artifact" and sp.findDef then
        local def = sp.findDef
        local curioItem = {
            kind = "curio",
            curioId = def.id,
            shapeId = "s1x1",
            name = def.name,
            effectShort = def.effectShort or "",
            sprite = def.sprite,
            glow = def.glow or sp.glowRgb,
        }
        Pack.InitRoughShape(curioItem)
        local cols, rows = Config.BackpackGrid(Store.state)
        Store.state.haul = Store.state.haul or {}
        Pack.EnsurePacked(Store.state.haul, cols, rows)
        if not Pack.TryAdd(Store.state.haul, cols, rows, curioItem, Config.HasAbility(Store.state, "backpack")) then
            triggerFullBagBanner(curioItem)
            return
        end
        local savedPos = sp.pos
        sp.taken = true
        disposeMineItem(sp)
        S.artifactsFound = (S.artifactsFound or 0) + 1
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        S.floorCollected = (S.floorCollected or 0) + 1
        S.recentItem = curioItem
        S.recentItemT = 0.85
        local sh = curShaft()
        local spKey = sp.key or sp.idx
        if sh and spKey then
            pushUniqueKey(sh.takenSpecs, spKey)
        end
        Store.RecordMineralCodex("fossil:" .. tostring(def.id), def.price or 2000)
        recordTripItem(MineSummaryModal.BuildThumbEntry({ kind = "curio", icon = def.sprite, label = def.name, estVal = def.price or 600 }), def.price or 600, 1, 0, 0)
        markShaftDirty(true)
        refreshMineButtons()

        Audio.Play("reveal", 0.95)
        Audio.Play("sparkle", 0.90)
        Audio.Play("stamp", 0.75)
        if savedPos then S.lampTarget = savedPos end
        openReveal({
            tier = 3,
            stars = 6,
            maxStars = MineData.STAR_MAX or 10,
            ribbon = "发现奇物",
            image = def.sprite,
            name = def.name,
            note = def.effectShort or "",
            rgb = def.glow or sp.glowRgb or { 255, 206, 86 },
        }, function()
            if S and S.overlay and savedPos then
                S.overlay:SpawnBagFly(savedPos, curioItem, def.glow or sp.glowRgb, 0)
            end
            refreshMineButtons()
        end)
    elseif sp.kind == "fossil" and sp.fossilItem then
        local item = {}
        for k, v in pairs(sp.fossilItem) do item[k] = v end
        Pack.InitRoughShape(item)
        local cols, rows = Config.BackpackGrid(Store.state)
        Store.state.haul = Store.state.haul or {}
        Pack.EnsurePacked(Store.state.haul, cols, rows)
        if not Pack.TryAdd(Store.state.haul, cols, rows, item, Config.HasAbility(Store.state, "backpack")) then
            triggerFullBagBanner(item)
            return
        end
        local savedPos = sp.pos
        sp.taken = true
        disposeMineItem(sp)
        S.artifactsFound = (S.artifactsFound or 0) + 1
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        S.floorCollected = (S.floorCollected or 0) + 1
        S.recentItem = item
        S.recentItemT = 0.85
        local sh = curShaft()
        local spKey = sp.key or sp.idx
        if sh and spKey then
            pushUniqueKey(sh.takenSpecs, spKey)
        end
        Store.RecordMineralCodex("fossil:" .. tostring(item.fossilId or "amber_fossil"), item.sellVal or 0)
        recordTripItem(MineSummaryModal.BuildThumbEntry({ kind = "fossil", icon = item.sprite, label = item.name, estVal = item.sellVal or 20000 }), item.sellVal or 20000, 1, 0, 0)
        markShaftDirty(true)
        refreshMineButtons()

        Audio.Play("reveal", 0.96)
        Audio.Play("sparkle", 0.92)
        Audio.Play("stamp", 0.80)
        if savedPos then S.lampTarget = savedPos end
        openReveal({
            tier = 3,
            stars = min(MineData.STAR_MAX or 10, 4 + (item.rarity or 3)),
            maxStars = MineData.STAR_MAX or 10,
            ribbon = "发掘古化石",
            image = item.sprite,
            name = item.name or "远古化石",
            note = string.format("%s · 估%s", item.gradeLabel or "完整", Kit.FmtMoney(item.sellVal or 0, "元")),
            rgb = item.glow or sp.glowRgb or { 242, 186, 92 },
        }, function()
            if S and S.overlay and savedPos then
                S.overlay:SpawnBagFly(savedPos, item, item.glow or sp.glowRgb, 0)
            end
            refreshMineButtons()
        end)
    else
        sp.taken = true
        disposeMineItem(sp)
    end
    if not S.hintWarn then S.hintMain = "" end
    refreshMineButtons()
end

local function flushTripToWarehouse()
    if not S then return 0, 0, 0, 0 end
    if (S.hauledThisTrip or 0) > 0 then
        Store.state.trips = (Store.state.trips or 0) + 1
        Store.state.stats.mined = (Store.state.stats.mined or 0) + S.hauledThisTrip
        S.hauledThisTrip = 0
    end
    local movedStones, overflow, movedOres, movedCurios = Store.DepositHaulToWarehouse()
    Store.Flush()
    return movedStones, overflow, movedOres, movedCurios
end

local function finishToWorkshop(fromCollapse)
    if not S or S.summaryOpened then return end
    S.summaryOpened = true
    local movedStones, overflow, movedOres, movedCurios = flushTripToWarehouse()
    local ores = movedOres or 0
    local stones = movedStones or 0
    local curios = movedCurios or 0
    local totalM = round1((S and S.totalDepthM) or 0)
    local gain = round1(max(0, totalM - ((S and S.enterDepthM) or 0)))
    local ts = (S and S.tripStats) or {}
    if (overflow or 0) > 0 then
        Kit.ShowToast(string.format("仓库已满(%d)，余料留矿囊", Store.WarehouseCap()), true)
    end
    Audio.Play("reveal", 0.78)
    MineSummaryModal.Open({
        collapsed = (fromCollapse == true),
        totalM = totalM,
        gainM = gain,
        stratumName = (S and S.stratum and S.stratum.name) or "浅表岩壁",
        strikes = ts.strikes or S.floorHits or 0,
        stoneCnt = ts.stoneCnt or (stones + curios),
        oreG = (ts.goldG or 0) + (ts.silverG or 0),
        estValue = ts.estValue or 0,
        thumbs = ts.thumbs or {},
        onConfirm = function()
            App.Goto("workshop", { modal = "warehouse" })
        end,
    })
end

---@param wPos Vector3
---@param wNorm Vector3
local function spotHardness(wPos, wNorm)
    if not S or not S.field then return 2, 0 end
    local matId = S.field:MaterialAt(wPos.x, wPos.y, wPos.z, wNorm.x, wNorm.y, wNorm.z)
    local depth = wPos.z - MinePreload.SurfZ(wPos.x, wPos.y)
    if matId == 1 or matId == 4 or matId == 6 then
        return 3, matId
    elseif matId == 5 then
        return 2, matId
    elseif depth < 0.34 then
        return 1, matId
    end
    return 2, matId
end

---@param wPos Vector3
---@param wNorm Vector3
---@param forceCrit boolean|nil
local function strikeAt(wPos, wNorm, forceCrit)
    if S.collapsing or S.overlay:IsTransitioning() or MineSummaryModal.IsOpen() then return nil end
    if S.stamina <= 0 then
        S.hintMain = "镐力已尽"
        S.hintWarn = true
        return nil
    end

    S.lastStrikeAt = S.t or 0
    if S.tripStats then
        S.tripStats.strikes = (S.tripStats.strikes or 0) + 1
    end
    S.stamina = S.stamina - 1
    S.floorHits = S.floorHits + 1
    local sh = curShaft()
    if sh then
        sh.totalStrikes = (sh.totalStrikes or 0) + 1
    end

    local isCrit = (forceCrit ~= nil) and forceCrit or (math.random() < 0.18)
    local hardness, matId = spotHardness(wPos, wNorm)
    local power = isCrit and 2.0 or 1.0
    local deltaDmg = power / hardness
    local core = wPos - wNorm * 0.14 + Vector3(0, 0, 0.08)
    local prevDmg = S.field:SampleDamage(core.x, core.y, core.z, 0.42)
    local didBreak = (prevDmg + deltaDmg) >= 0.96

    S.lampTarget = wPos
    spawnPickSwing(wPos, wNorm, isCrit, didBreak)
    if not didBreak then
        local seedUsed = (S.carveSeed % 89)
        S.field:DamagePoly(core.x, core.y, core.z, wNorm.x, wNorm.y, wNorm.z, 0.74, deltaDmg, seedUsed)
        S.field:CarvePoly(core.x, core.y, core.z, wNorm.x, wNorm.y, wNorm.z, 0.18, 0.28, seedUsed + 17, windowBackProtect, 3, true)
        S.carveSeed = S.carveSeed + 1
        S.field:RebuildDirty(4)
        recordShaftOp({ 1, q100(core.x), q100(core.y), q100(core.z), q100(wNorm.x), q100(wNorm.y), q100(wNorm.z), q100(deltaDmg), seedUsed })

        Audio.Play("tink", isCrit and 0.98 or 0.90)
        S.shake = isCrit and 0.09 or 0.06
        S.debris:Burst(wPos + wNorm * 0.1, isCrit and 8 or 5, { speed = 2.4, up = 2.0, dir = wNorm })
        S.dust:Emit(wPos + wNorm * 0.15, 6, { speed = 0.7, up = 0.2, life = 1.2, dir = wNorm })
        if isCrit and S.overlay then
            S.overlay:SpawnFloat(wPos, "脆裂!", C.gold, 0.90)
        end
    else
        local radius = isCrit and 0.90 or (0.64 + math.random() * 0.10)
        local strength = isCrit and 1.65 or 1.32
        local c = wPos - wNorm * 0.18 + Vector3(0, 0, 0.14)
        local seedUsed = (S.carveSeed % 89)
        local removed = S.field:CarvePoly(c.x, c.y, c.z, wNorm.x, wNorm.y, wNorm.z, radius, strength, seedUsed, windowBackProtect, 4 + (seedUsed % 2), false)
        S.carveSeed = S.carveSeed + 1
        S.field:RebuildDirty(4)
        recordShaftOp({ 2, q100(c.x), q100(c.y), q100(c.z), q100(wNorm.x), q100(wNorm.y), q100(wNorm.z), q100(radius), q100(strength), seedUsed })
        updateDepthFromWorld(wPos.x, wPos.y, c.z + radius * 0.42)

        Audio.Play((isCrit or matId == 1 or matId == 4) and "crack" or "pick")
        S.shake = isCrit and 0.13 or 0.09
        if isCrit then
            S.zoomKick = 0
            if S.sparks then
                S.sparks:Emit(wPos + wNorm * 0.06, 6, { speed = 2.6, up = 0.4, life = 0.28, dir = wNorm })
            end
        end
        S.debris:Burst(wPos + wNorm * 0.1, (isCrit and 13 or 7) + min(8, floor(removed * 0.6)), { speed = isCrit and 3.4 or 2.7, up = 2.5, dir = wNorm })
        S.dust:Emit(wPos + wNorm * 0.15, isCrit and 15 or 9, { speed = 0.9, up = 0.25, life = 1.5, dir = wNorm })
    end

    for _, pk in ipairs(S.pockets or {}) do
        if not pk.breached then
            local dist = (wPos - pk.pos):Length()
            if didBreak and dist <= pk.r + 0.62 and pocketFrontSolidSteps(pk) <= 1 then
                breachPocket(pk, false)
            elseif dist <= pk.r + 0.92 then
                Audio.Play("rock_hollow_echo", 0.92)
                if not pk.echoed then
                    pk.echoed = true
                    if S.overlay then
                        S.overlay:SpawnFloat(wPos, "内似空洞!", { 196, 232, 255, 255 }, 0.96)
                    end
                end
            end
        end
    end

    local hitMetalOrGem = false
    for _, nd in ipairs(S.nodules) do
        local pk = nd.pocketId and pocketById(nd.pocketId) or nil
        if not nd.taken and ((not pk) or pk.breached) and (wPos - nd.pos):Length() < nd.r + 0.52 then
            hitMetalOrGem = true
            break
        end
    end
    if not hitMetalOrGem then
        for _, sp in ipairs(S.specials) do
            local pk = sp.pocketId and pocketById(sp.pocketId) or nil
            if not sp.taken and ((not pk) or pk.breached) and (wPos - sp.pos):Length() < sp.r + 0.52 then
                hitMetalOrGem = true
                break
            end
        end
    end
    if hitMetalOrGem then
        if didBreak then Audio.Play("tink", 0.86) end
        if S.sparks then
            S.sparks:Emit(wPos + wNorm * 0.06, 5, { speed = 2.5, up = 0.35, life = 0.26, dir = wNorm })
        end
    elseif matId == 1 or matId == 4 then
        if S.sparks then
            S.sparks:Emit(wPos + wNorm * 0.06, 4, { speed = 2.1, up = 0.30, life = 0.22, dir = wNorm })
        end
    end

    refreshExposures(false, wPos)

    local drain = S.stratum.stabDrain or 0
    if drain > 0 then
        S.stability = max(0, S.stability - drain * (isCrit and 1.35 or 1.0))
        if S.stability <= 0 then
            S.collapsing = true
            S.collapseTimer = 0.95
            S.shake = 0.30
            Audio.Play("crumble", 0.95)
            S.debris:Burst(Vector3(0, 1.8, -0.5 + (S.camFocusZ or 0)), 26, { speed = 3.2, up = 1.0 })
            S.dust:Emit(Vector3(0, 0.5, -0.5 + (S.camFocusZ or 0)), 24, { speed = 1.4, up = 0.2, life = 2.0 })
            S.overlay:TriggerBanner("撤", "岩层塌方 · 安全脱身", "所获珍料已送入仓库", { 0.94, 0.46, 0.36 }, true)
            refreshMineButtons()
            return { broke = didBreak, hardness = hardness, matId = matId, prevDmg = prevDmg }
        end
    end

    if S.stamina <= 0 then
        S.hintMain = "镐力已尽"
        S.hintWarn = true
    elseif drain > 0 and S.stability <= 25 then
        S.hintMain = "岩壁将塌"
        S.hintWarn = true
    else
        S.hintMain = ""
        S.hintWarn = false
    end
    markShaftDirty(didBreak or (S.floorHits % 4 == 0))
    refreshMineButtons()
    return { broke = didBreak, hardness = hardness, matId = matId, prevDmg = prevDmg }
end

buildFloor = function(_)
    if not S then return end
    if S.field then S.field:Destroy(); S.field = nil end
    if S.floorRoot then S.floorRoot:Remove(); S.floorRoot = nil end

    local sh = Store.EnsureMineShaft(S.districtId)
    local prof = MineData.DepthProfile(sh.totalM or 0)
    local rareBonus = Config.MineRareBonus(Store.state) + (prof and prof.rareBonus or 0)
    local curOpsSig = MinePreload.ShaftOpsSig(sh)
    local job = MinePreload.TakeFloor(1, S.root, rareBonus, S.districtId, {
        seed = sh.seed,
        windowZ = sh.windowZ or 0,
        ops = sh.ops,
        opsSig = curOpsSig,
    })
    S.job = job
    S.floor = 1
    S.windowCells = sh.windowCells or 0
    S.windowZ = sh.windowZ or 0
    S.totalDepthM = sh.totalM or 0
    S.dayStartM = sh.dayStartM or 0
    S.stratum = MineData.GetStratum(sh.totalM or 0, S.districtId)
    S.stability = 100
    S.floorHits = 0
    S.floorCollected = 0
    S.crackFound = false
    S.collapsing = false
    S.collapseTimer = 0
    S.floorRoot = job and job.floorRoot
    S.field = job and job.field
    S.nodules = (job and job.nodules) or {}
    S.specials = (job and job.specials) or {}
    S.veins = (job and job.veins) or {}
    S.pockets = (job and job.pockets) or {}
    S.outcrops = (job and job.outcrops) or {}

    if job and (job.replayedSig or "") == curOpsSig then
        S.savedReachZ = job.savedReachZ or (S.windowZ or 0)
        S.carveSeed = (#(sh.ops or {}) % 89) + 1
    else
        S.savedReachZ = replayShaftOps(sh) or (S.windowZ or 0)
    end
    S.deepestReachZ = max(sh.deepestReachZ or 0, S.savedReachZ or 0, S.windowZ or 0)
    local frameZ = max(S.windowZ or 0, (S.deepestReachZ or 0) - 0.55)

    local breachedMap = {}
    for _, pid in ipairs(sh.breached or {}) do breachedMap[pid] = true; breachedMap[tostring(pid)] = true end
    for _, pk in ipairs(S.pockets or {}) do
        if breachedMap[pk.key or pk.id] or breachedMap[pk.id] then
            pk.breached = true
            if pk.liningNode then pk.liningNode:SetDeepEnabled(true) end
            if pk.shellGlow then pk.shellGlow:SetEnabled(false) end
            for _, it in ipairs(pk.items or {}) do
                if not it.taken then
                    it.found = true
                    it.exp = 1.0
                    if it.node then it.node:SetDeepEnabled(true) end
                end
            end
        end
    end

    local takenNodMap = {}
    for _, k in ipairs(sh.takenNods or {}) do takenNodMap[k] = true; takenNodMap[tostring(k)] = true end
    for _, nd in ipairs(S.nodules or {}) do
        if (nd.key and takenNodMap[nd.key]) or (nd.idx and takenNodMap[nd.idx]) then
            nd.taken = true
            disposeMineItem(nd)
        end
    end

    local takenSpecMap = {}
    for _, k in ipairs(sh.takenSpecs or {}) do takenSpecMap[k] = true; takenSpecMap[tostring(k)] = true end
    for _, sp in ipairs(S.specials or {}) do
        if (sp.key and takenSpecMap[sp.key]) or (sp.idx and takenSpecMap[sp.idx]) then
            sp.taken = true
            disposeMineItem(sp)
        end
    end

    local st = S.stratum
    local lamp = S.lampCfg or Config.MineHeadlamp(Store.state)
    Gfx.SetBgColor(st.bgColor[1], st.bgColor[2], st.bgColor[3])
    if Gfx.zone then
        local amb = 0.30 * lamp.ambientMul
        Gfx.zone.ambientColor = Color(amb * 0.96, amb * 1.00, amb * 1.08)
    end
    if Gfx.keyNode then
        Gfx.keyNode.position = Vector3(3.8, 5.2, -6.5 + frameZ)
        Gfx.keyNode:LookAt(Vector3(0, -0.3, frameZ))
    end
    if Gfx.keyLight then
        Gfx.keyLight.color = Color(1.0, 0.95, 0.86)
        Gfx.keyLight.brightness = lamp.keyI * 2.15
    end
    if Gfx.rimNode and Gfx.rimLight then
        Gfx.rimNode.position = Vector3(-4.0, -3.5, -4.2 + frameZ)
        Gfx.rimNode:LookAt(Vector3(0, 0, frameZ))
        Gfx.rimLight.brightness = lamp.rimI * 1.15
        local rc = (st and st.rimColor) or { 0.68, 0.82, 1.0 }
        Gfx.rimLight.color = Color(0.68 * 0.5 + rc[1] * 0.5, 0.82 * 0.5 + rc[2] * 0.5, 1.0 * 0.5 + rc[3] * 0.5)
    end
    if S.headLight then
        S.headLight.color = Color(1.0, 0.95, 0.88)
        S.headLight.brightness = lamp.brightness * 1.65
        S.headLight.fov = lamp.fov + 14
        S.headLight.range = 32
    end

    refreshExposures(true)
    S.guideNodule = nil
    if Config.HasAbility(Store.state, "license") and (Store.state.minerGuideDay or 0) ~= (Store.state.day or 1) then
        local bestNd, bestTier = nil, -1
        for _, nd in ipairs(S.nodules or {}) do
            if not nd.taken and not nd.inPocket then
                local t = (nd.meta and nd.meta.tier or 0) + (nd.rough and nd.rough.rare and 2 or 0) + (nd.rough and nd.rough.phenom and 2 or 0)
                if t > bestTier then
                    bestTier = t
                    bestNd = nd
                end
            end
        end
        if bestNd then
            S.guideNodule = bestNd
            Store.state.minerGuideDay = Store.state.day or 1
            Store.MarkDirty()
            Kit.ShowToast("老矿工指路 · 已标出深处名贵矿点")
        end
    end
    S.hintMain = (#(sh.ops or {}) > 0) and "点选坑洞或矿壁继续开凿" or "点选矿壁直接开凿"
    S.hintWarn = false
    refreshMineButtons()
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function()
            flushTripToWarehouse()
            App.Goto("home", {})
        end,
    }

    zoomOutBtn = Kit.Btn {
        id = "mineZoomBtn",
        text = "放大",
        variant = "secondary",
        width = 72,
        height = 34,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = function()
            if not S then return end
            setZoomIdx(((S.zoomIdx or 1) % #ZOOM_LEVELS) + 1, false)
        end,
    }
    zoomOutWrap = UI.Panel {
        position = "absolute",
        right = 14,
        top = 126,
        visible = true,
        pointerEvents = "box-none",
        children = { zoomOutBtn },
    }

    bagBtn = Kit.Btn {
        text = "矿囊 0/16",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = function()
            Backpack.Open({
                mode = "mine",
                onChanged = refreshMineButtons,
            })
        end,
    }

    doneBtn = Kit.Btn {
        text = "收工入仓",
        variant = "primary",
        flexGrow = 1.2,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 13,
        disabled = true,
        onClick = function()
            finishToWorkshop(false)
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local zf = S.camZoomFrac or 0
            local frameZ = S.camFocusZ or (S.windowZ or 0)
            local depthFrac = min(1.0, max(0.0, (frameZ - (S.windowZ or 0)) / 2.2))

            -- 1. 右上角自然岩壁聚光灯微弱斜照光柱
            if S.rig and S.rig.spotCornerPos and nvgLinearGradient then
                local sx, sy = Kit.WorldToCanvas(S.rig.spotCornerPos + Vector3(0, 0, frameZ), w, h)
                if sx and sy and sx > -40 and sx < w + 80 and sy > -40 and sy < h * 0.72 then
                    local panFade = max(0.0, 1.0 - max(abs(S.panX or 0), abs(S.panY or 0)) * 0.35)
                    local bA = floor(52 * panFade)
                    if bA > 3 then
                        local ex1, ey1 = sx - w * 0.52, sy + h * 0.42
                        local ex2, ey2 = sx - w * 0.14, sy + h * 0.50
                        local pntS = nvgLinearGradient(vg, sx, sy, sx - w * 0.34, sy + h * 0.44, nvgRGBA(255, 240, 200, bA), nvgRGBA(255, 240, 200, 0))
                        nvgBeginPath(vg)
                        nvgMoveTo(vg, sx - 6, sy - 4)
                        nvgLineTo(vg, sx + 8, sy + 6)
                        nvgLineTo(vg, ex2, ey2)
                        nvgLineTo(vg, ex1, ey1)
                        nvgClosePath(vg)
                        nvgFillPaint(vg, pntS)
                        nvgFill(vg)
                    end
                    local lensG = nvgRadialGradient(vg, sx, sy, 2, 16, nvgRGBA(255, 244, 210, 185), nvgRGBA(255, 236, 186, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, sx, sy, 16)
                    nvgFillPaint(vg, lensG)
                    nvgFill(vg)
                end
            end

            -- 2. 轻量化柔焦暗角（保证整体洞壁明朗可读）
            if nvgRadialGradient and nvgFillPaint then
                local lx, ly = w * 0.5, h * 0.48
                if S.lampNow then
                    local sx, sy = Kit.WorldToCanvas(S.lampNow, w, h)
                    if sx and sy then
                        lx = w * 0.5 + (sx - w * 0.5) * (0.25 * zf)
                        ly = h * 0.48 + (sy - h * 0.48) * (0.25 * zf)
                    end
                end
                local rInner = min(w, h) * 0.52
                local rOuter = max(w, h) * 0.92
                local edgeA = floor(42 + zf * 18 + depthFrac * 18)
                local pnt = nvgRadialGradient(vg, lx, ly, rInner, rOuter, nvgRGBA(0, 0, 0, 0), nvgRGBA(6, 7, 9, edgeA))
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, h)
                nvgFillPaint(vg, pnt)
                nvgFill(vg)
            end

            -- 3. 放大手绘黄铜煤油灯（锚定左上斜撑下挂钩）
            if S.rig and S.rig.lanternHookPos then
                local hx, hy = Kit.WorldToCanvas(S.rig.lanternHookPos + Vector3(0, 0, frameZ), w, h)
                if hx and hy and hx > -90 and hx < w + 90 and hy > -90 and hy < h + 90 then
                    local hImg, iw, ih = Draw.GetImage(vg, LANTERN_ART.path)
                    local lh = min(w, h) * 0.265 * (1.0 + zf * 0.44)
                    local lw = (iw and ih and ih > 0) and (lh * iw / ih) or (lh * 0.692)
                    local ang = sin(S.t * 0.90) * 0.018 + (S.shake or 0) * 0.16 * sin(S.t * 24)
                    local fx = hx - sin(ang) * lh * 0.62
                    local fy = hy + cos(ang) * lh * 0.62
                    if nvgRadialGradient then
                        local gl = nvgRadialGradient(vg, fx, fy, lh * 0.08, lh * 0.95, nvgRGBA(255, 206, 108, 92), nvgRGBA(255, 180, 72, 0))
                        nvgBeginPath(vg)
                        nvgCircle(vg, fx, fy, lh * 0.95)
                        nvgFillPaint(vg, gl)
                        nvgFill(vg)
                    end
                    if hImg and hImg > 0 and nvgImagePattern then
                        nvgSave(vg)
                        nvgTranslate(vg, hx, hy)
                        nvgRotate(vg, ang)
                        local pntL = nvgImagePattern(vg, -lw * 0.5, 0, lw, lh, 0, hImg, 1.0)
                        nvgBeginPath(vg)
                        nvgRect(vg, -lw * 0.5, 0, lw, lh)
                        nvgFillPaint(vg, pntL)
                        nvgFill(vg)
                        nvgRestore(vg)
                    end
                end
            end

            -- 4. 顶部深度与体力牌匾
            local pw = min(w - 28, 266)
            Draw.PlaqueBox(vg, w * 0.5 - pw * 0.5, 54, pw, 66, 10)
            local distTitle = (S.district and S.district.name) or "深渊矿洞"
            local titleStr = string.format("%s · %.1f米", distTitle, S.totalDepthM or 0)
            local hasStab = (S.stratum and (S.stratum.stabDrain or 0) > 0)
            if hasStab then
                Draw.TextFit(vg, w * 0.5 - pw * 0.5 + 14, 70, titleStr, pw - 92, 13, C.paper, "l", "m", "serif", "bold", 0.6)
                local stabCol = S.stability <= 30 and C.danger or (S.stability <= 60 and C.warn or C.jade)
                Draw.Text(vg, w * 0.5 + pw * 0.5 - 14, 70, string.format("稳固%d%%", floor(S.stability)), 11.5, stabCol, "r", "m", "sans", "bold")
            else
                Draw.TextFit(vg, w * 0.5, 70, titleStr, pw - 24, 13, C.paper, "c", "m", "serif", "bold", 0.8)
            end

            local bw = pw - 42
            local bx = (w - bw) * 0.5
            local frac = max(0, min(1, S.stamina / max(1, S.maxStamina)))
            Draw.RoundRect(vg, bx, 84, bw, 10, 5, nvgRGBA(18, 14, 12, 220), nvgRGBA(201, 166, 107, 90), 1)
            if frac > 0.01 then
                Draw.RoundRect(vg, bx + 1, 85, max(6, (bw - 2) * frac), 8, 4, Theme.Nvg(frac < 0.25 and C.danger or (S.stamina > S.maxStamina and C.jade or C.gold), 230))
            end

            local oreParts = {}
            if (S.goldOreG or 0) > 0 then
                oreParts[#oreParts + 1] = "金矿" .. MetalData.FormatWeight(S.goldOreG)
            end
            if (S.silverOreG or 0) > 0 then
                oreParts[#oreParts + 1] = "银矿" .. MetalData.FormatWeight(S.silverOreG)
            end
            if S.goldEarned > 0 then
                oreParts[#oreParts + 1] = string.format("金+%d", floor(S.goldEarned))
            end
            local dayGain = max(0, (S.totalDepthM or 0) - (S.dayStartM or 0))
            if #oreParts > 0 then
                Draw.Text(vg, bx, 106, string.format("体力 %d/%d", floor(S.stamina), floor(S.maxStamina)), 11.5, C.text2, "l", "m", "sans", "bold")
                Draw.TextFit(vg, bx + bw, 106, table.concat(oreParts, " "), bw * 0.56, 11, C.gold, "r", "m", "sans", "bold", 0.5)
            elseif dayGain >= 0.1 then
                Draw.Text(vg, bx, 106, string.format("体力 %d/%d", floor(S.stamina), floor(S.maxStamina)), 11.5, C.text2, "l", "m", "sans", "bold")
                Draw.Text(vg, bx + bw, 106, string.format("今日+%.1f米", dayGain), 10.5, C.gold, "r", "m", "sans", "bold")
            else
                Draw.Text(vg, w * 0.5, 106, string.format("体力 %d/%d · %s", floor(S.stamina), floor(S.maxStamina), (S.stratum and S.stratum.name) or "浅表岩壁"), 11, C.text2, "c", "m", "sans", "bold")
            end

            if S.hintMain and S.hintMain ~= "" then
                local hw = min(w - 64, max(136, Draw.MeasureWidth(vg, S.hintMain, 12, "serif", "normal") + 32))
                local hy = h - 100
                Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", w * 0.5 - hw * 0.5, hy - 15, hw, 30, HINT_SLICE, 0.94)
                Draw.TextFit(vg, w * 0.5, hy, S.hintMain, hw - 20, 12, S.hintWarn and C.warn or C.paper, "c", "m", "serif", "normal", 0.5)
            end

            if S.overlay then
                S.overlay:Draw(vg, w, h, {
                    bagTarget = { x = w * 0.26, y = h - 43 },
                    diveTarget = { x = w * 0.5, y = h - 43 },
                    specials = S.specials,
                    crackFound = S.crackFound,
                    hideTags = false,
                })
            end
            if S.guideNodule and not S.guideNodule.taken and S.guideNodule.pos then
                local gx, gy = Kit.WorldToCanvas(S.guideNodule.pos, w, h)
                if gx and gy then
                    local pulse = 13 + sin(S.t * 4.5) * 2.5
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, gx, gy - pulse)
                    nvgLineTo(vg, gx + pulse, gy)
                    nvgLineTo(vg, gx, gy + pulse)
                    nvgLineTo(vg, gx - pulse, gy)
                    nvgClosePath(vg)
                    nvgStrokeColor(vg, nvgRGBA(246, 212, 128, 235))
                    nvgStrokeWidth(vg, 1.8)
                    nvgStroke(vg)
                    Draw.RoundRect(vg, gx - 34, gy - pulse - 20, 68, 16, 4, nvgRGBA(22, 18, 14, 220), nvgRGBA(246, 212, 128, 190), 0.9)
                    Draw.Text(vg, gx, gy - pulse - 12, "老矿工指路", 9.5, C.gold, "c", "m", "serif", "bold")
                end
            end
        end,
        onDown = function(x, y, w, h)
            if not S then return end
            if S.reveal and S.reveal:IsActive() then return end
            S.downP = { x = x, y = y }
            S.dragLastP = { x = x, y = y }
            S.dragMoved = false
            if S.field and w and h then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local hit = ray and S.field:Raycast(ray, 25) or nil
                if hit and hit.worldPos then S.lampTarget = hit.worldPos end
            end
        end,
        onMove = function(x, y)
            if not S or not S.downP or not S.dragLastP then return end
            if S.reveal and S.reveal:IsActive() then return end
            if (S.zoomIdx or 1) > 1 then
                local cfg = ZOOM_LEVELS[S.zoomIdx] or ZOOM_LEVELS[2]
                local ps = cfg.panScale or 0.72
                local dx = x - S.dragLastP.x
                local dy = y - S.dragLastP.y
                S.dragLastP = { x = x, y = y }
                local totalDist = sqrt((x - S.downP.x) ^ 2 + (y - S.downP.y) ^ 2)
                if totalDist > 12 then
                    S.dragMoved = true
                end
                if S.dragMoved then
                    local depthFrac = min(1.0, max(0.0, (S.camFocusZ or 0) / 2.2))
                    local step = 0.0068 * (1.0 - depthFrac * 0.22)
                    S.panTargetX = max(-1.05 * ps, min(1.05 * ps, (S.panTargetX or 0) - dx * step))
                    S.panTargetY = max(-1.60 * ps, min(1.35 * ps, (S.panTargetY or 0) + dy * step))
                end
            end
        end,
        onUp = function(x, y, w, h)
            if not S or not S.downP or S.collapsing or S.overlay:IsTransitioning() then return end
            if S.reveal and S.reveal:IsActive() then S.downP = nil; S.dragLastP = nil; S.dragMoved = false; return end
            local dist = sqrt((x - S.downP.x) ^ 2 + (y - S.downP.y) ^ 2)
            local wasDrag = S.dragMoved
            S.downP = nil
            S.dragLastP = nil
            S.dragMoved = false
            if wasDrag and (S.zoomIdx or 1) > 1 then
                syncPanFocus(true)
            end
            if wasDrag or dist > 18 then return end
            local ray = Kit.ScreenToRay(x, y, w, h)
            if not ray then return end

            local hitW = S.field and S.field:Raycast(ray, 25) or nil
            if hitW and hitW.worldPos then
                S.lampTarget = hitW.worldPos
            end

            local bestPick, bestType, bestFrontDist, bestCamDist = nil, nil, 1e9, 1e9
            local function checkTarget(item, kind, expMin)
                if not item.taken and item.exp >= expMin then
                    local oc = item.pos - ray.origin
                    local proj = oc:DotProduct(ray.direction)
                    if proj > 0 then
                        local closest = ray.origin + ray.direction * proj
                        local mul = (kind == "special") and 1.48 or 1.30
                        if (closest - item.pos):Length() <= item.r * mul then
                            local fDist = max(0, proj - item.r * 0.95)
                            if fDist < bestFrontDist then
                                bestPick, bestType, bestFrontDist, bestCamDist = item, kind, fDist, proj
                            end
                        end
                    end
                end
            end
            for _, sp in ipairs(S.specials) do checkTarget(sp, "special", 0.25) end
            for _, nd in ipairs(S.nodules) do checkTarget(nd, "nodule", 0.25) end

            if bestPick and (not hitW or bestFrontDist <= hitW.dist + 0.45) then
                if bestPick.exp < requiredExposure(bestPick, bestType) then
                    Audio.Play("tink", 0.78)
                    if S.overlay then
                        S.overlay:SpawnFloat(bestPick.pos, "先凿开周围岩石", C.gold, 0.98)
                    end
                    return
                end
                if bestType == "special" then
                    collectSpecial(bestPick)
                else
                    collectNodule(bestPick)
                end
                return
            end

            -- 2D 屏幕容错兜底：已露出的奇遇与矿瘤在投影中心 38px 内或击中其标签框即可点收
            local fbPick, fbType, fbPxDist = nil, nil, 38.0
            local function checkScreenFallback(item, kind)
                if not item.taken and item.found then
                    local sx, sy = Kit.WorldToCanvas(item.pos, w, h)
                    if sx and sy then
                        local dPx = sqrt((sx - x) ^ 2 + (sy - y) ^ 2)
                        local hitTag = (kind == "special") and (abs(x - sx) <= 36 and y >= sy + 6 and y <= sy + 38)
                        local effDist = hitTag and min(dPx, 12.0) or dPx
                        if (dPx <= 38.0 or hitTag) and effDist <= fbPxDist then
                            fbPick, fbType, fbPxDist = item, kind, effDist
                        end
                    end
                end
            end
            for _, sp in ipairs(S.specials) do checkScreenFallback(sp, "special") end
            for _, nd in ipairs(S.nodules) do checkScreenFallback(nd, "nodule") end
            if fbPick then
                if fbPick.exp < requiredExposure(fbPick, fbType) then
                    Audio.Play("tink", 0.78)
                    if S.overlay then
                        S.overlay:SpawnFloat(fbPick.pos, "先凿开周围岩石", C.gold, 0.98)
                    end
                    return
                end
                if fbType == "special" then
                    collectSpecial(fbPick)
                else
                    collectNodule(fbPick)
                end
                return
            end

            if hitW then
                if ((S.t or 0) - (S.lastStrikeAt or -9)) < STRIKE_MIN_INTERVAL then
                    S.pendingStrike = { sx = x, sy = y, w = w, h = h }
                    return
                end
                strikeAt(hitW.worldPos, hitW.worldNormal)
            end
        end,
    }

    revealCanvas = Kit.Canvas {
        id = "mineRevealCanvas",
        zIndex = 120,
        visible = false,
        onDraw = function(vg, x, y, w, h)
            if S and S.reveal and S.reveal:IsActive() then
                S.reveal:Draw(vg, x, y, w, h)
            end
        end,
        onDown = function()
            if S then S.revealDown = true end
        end,
        onUp = function()
            if S and S.revealDown then
                S.revealDown = false
                if S.reveal and S.reveal:IsActive() then
                    S.reveal:Tap()
                    syncRevealVisible()
                end
            end
        end,
    }
    revealVis = false

    mineCanvas = canvas
    page = UI.Panel {
        id = "minePage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            zoomOutWrap,
            UI.Panel {
                position = "absolute",
                left = 16,
                right = 16,
                bottom = 24,
                flexDirection = "row",
                gap = 8,
                children = { bagBtn, doneBtn },
            },
            revealCanvas,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local districtId = "local_pit"
    Store.state.activeDistrict = districtId
    MinePreload.SetDistrict(districtId)
    -- 单次开采证进矿即核销，每次下矿均需重新办证
    if Store.ConsumeMinePermit then
        Store.ConsumeMinePermit()
    end

    Gfx.Set3DActive(true)
    -- 残留石料先尽量收入工坊仓库；若仓库已满则保留溢出部分，不清丢玩家原石
    local _, enterOverflow = Store.DepositHaulToWarehouse()
    if (enterOverflow or 0) > 0 then
        local cols, rows = Config.BackpackGrid(Store.state)
        Pack.EnsurePacked(Store.state.haul, cols, rows)
        Kit.ShowToast(string.format("仓库已满(%d)，余石留矿囊", Store.WarehouseCap()), true)
    else
        Store.state.haul = {}
    end

    local sh = Store.EnsureMineShaft(districtId)
    local enterDepthM = sh.totalM or 0
    local rig = MinePreload.GetRig()
    if rig and rig.root then
        rig.root:SetDeepEnabled(true)
        rig.Reset()
    end

    local root = Gfx.scene:CreateChild("MineStage")
    local maxStam = Config.MineStamina(Store.state)
    local lampCfg = Config.MineHeadlamp(Store.state)

    S = {
        root = root,
        rig = rig,
        districtId = districtId,
        district = MineData.GetDistrict(districtId),
        floorRoot = nil,
        job = nil,
        carveSeed = 1,
        floor = 1,
        windowCells = sh.windowCells or 0,
        windowZ = sh.windowZ or 0,
        deepestReachZ = sh.deepestReachZ or (sh.windowZ or 0),
        totalDepthM = enterDepthM,
        enterDepthM = enterDepthM,
        dayStartM = sh.dayStartM or enterDepthM,
        stratum = MineData.GetStratum(sh.totalM or 0, districtId),
        lampCfg = lampCfg,
        stability = 100,
        floorHits = 0,
        floorCollected = 0,
        crackFound = false,
        geodesOpened = 0,
        artifactsFound = 0,
        goldEarned = 0,
        goldOreEarned = 0,
        silverOreEarned = 0,
        goldOreG = 0,
        silverOreG = 0,
        lastStrikeAt = -9,
        pendingStrike = nil,
        summaryOpened = false,
        tripStats = { strikes = 0, stoneCnt = 0, goldG = 0, silverG = 0, estValue = 0, thumbs = {} },
        depthZone = 1,
        zoomIdx = 1,
        camMode = "overview",
        camZoomFrac = 0.0,
        camZBase = ZOOM_LEVELS[1].z,
        camPanScale = ZOOM_LEVELS[1].panScale,
        camDepthMul = ZOOM_LEVELS[1].depthMul,
        panX = 0,
        panY = 0,
        panTargetX = 0,
        panTargetY = 0,
        dragMoved = false,
        dragLastP = nil,
        savedReachZ = sh.windowZ or 0,
        camFocusZ = sh.windowZ or 0,
        camTargetZ = sh.windowZ or 0,
        lastSamplePanX = 0,
        lastSamplePanY = 0,
        lastCamSampleT = -9,
        collapsing = false,
        collapseTimer = 0,
        stamina = maxStam,
        maxStamina = maxStam,
        hauledThisTrip = 0,
        nodules = {},
        specials = {},
        shake = 0,
        hitstop = 0,
        zoomKick = 0,
        t = 0,
        lampTarget = Vector3(0, 0, (sh.windowZ or 0) - 0.5),
        lampNow = Vector3(0, 0.3, (sh.windowZ or 0) - 0.5),
        hintMain = "",
        hintWarn = false,
        overlay = MineFx.NewOverlay(),
        reveal = LootReveal.New(),
        revealVisible = false,
        revealDown = false,
        headNode = rig and rig.headNode,
        headLight = rig and rig.headLight,
        lantern = rig and rig.lantern,
        debris = rig and rig.debris,
        dust = rig and rig.dust,
        sparks = rig and rig.sparks,
        gemSparks = rig and rig.gemSparks,
        motes = rig and rig.motes,
        lightFx = rig and rig.lightFx,
        pickaxe = rig and rig.pickaxe,
    }

    Gfx.SetBloom(0.06, 1.95, 2.2)
    if Gfx.zone then
        local amb = 0.30 * lampCfg.ambientMul
        Gfx.zone.ambientColor = Color(amb * 0.96, amb * 1.00, amb * 1.08)
        Gfx.zone.fogStart = 18
        Gfx.zone.fogEnd = 38
    end
    buildFloor(1)
    local initFocusZ = max(S.windowZ or 0, (S.deepestReachZ or 0) - 0.55)
    setZoomIdx(1, true)
    applyDepthWithDeadband(initFocusZ, true)
    S.camFocusZ = S.camTargetZ
    local fZ = S.camFocusZ or 0
    if S.rig and S.rig.frameRoot then
        S.rig.frameRoot.position = Vector3(0, 0, fZ)
    end
    if Gfx.cameraNode and Gfx.camera then
        Gfx.cameraNode.position = Vector3(0, 0.02, ZOOM_LEVELS[1].z + fZ)
        Gfx.cameraNode:LookAt(Vector3(0, -0.06, fZ))
        Gfx.camera.fov = 48.0
    end
    if Gfx.keyNode then
        Gfx.keyNode.position = Vector3(3.8, 5.2, -6.5 + fZ)
        Gfx.keyNode:LookAt(Vector3(0, -0.3, fZ))
    end
    if Gfx.keyLight then
        Gfx.keyLight.color = Color(1.0, 0.95, 0.86)
        Gfx.keyLight.brightness = lampCfg.keyI * 2.15
    end
    if Gfx.rimNode and Gfx.rimLight then
        Gfx.rimNode.position = Vector3(-4.0, -3.5, -4.2 + fZ)
        Gfx.rimNode:LookAt(Vector3(0, 0, fZ))
        Gfx.rimLight.brightness = lampCfg.rimI * 1.15
        Gfx.rimLight.color = Color(0.68, 0.82, 1.0)
    end

    if S.headNode then
        S.headNode.position = Vector3(2.4, 3.0, -5.8 + fZ)
        S.headNode:LookAt(Vector3(-0.2, -0.2, 0.2 + fZ))
    end
    if S.headLight then
        S.headLight.color = Color(1.0, 0.95, 0.88)
        S.headLight.brightness = lampCfg.brightness * 1.65
        S.headLight.range = 32
        S.headLight.fov = lampCfg.fov + 14
    end

    if #(sh.ops or {}) > 0 or (sh.totalM or 0) > 0.2 then
        Kit.ShowToast(string.format("续挖深洞 · 已掘%.1f米", sh.totalM or 0))
    end
    syncRevealVisible()
    Audio.Loop("cave", 0.25)
    Kit.SetToastY(134)
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if Backpack.IsOpen() or MineSummaryModal.IsOpen() then
        if S.overlay then S.overlay:Update(dt) end
        return
    end
    if S.reveal and S.reveal:IsActive() then
        S.reveal:Update(dt)
        syncRevealVisible()
    end
    if S.field and #(S.field.dirtyList or {}) > 0 then
        S.field:RebuildDirty(4)
    end
    if S.hitstop > 0 then
        S.hitstop = max(0, S.hitstop - dt)
        if S.overlay then S.overlay:Update(dt) end
        if S.lightFx then S.lightFx:Update(dt) end
        S.gemSparks:Update(dt)
        return
    end

    S.t = S.t + dt
    if S.pendingStrike and (S.t - (S.lastStrikeAt or -9)) >= STRIKE_MIN_INTERVAL and not S.collapsing and not (S.reveal and S.reveal:IsActive()) and not S.overlay:IsTransitioning() then
        local ps = S.pendingStrike
        S.pendingStrike = nil
        local ray = Kit.ScreenToRay(ps.sx, ps.sy, ps.w, ps.h)
        local hitW = (ray and S.field) and S.field:Raycast(ray, 28) or nil
        if hitW then
            strikeAt(hitW.worldPos, hitW.worldNormal)
        end
    end
    if S.pickaxe then
        S.pickaxe:Update(dt)
    end
    if (S.recentItemT or 0) > 0 then
        S.recentItemT = max(0, S.recentItemT - dt)
        if S.recentItemT <= 0 then S.recentItem = nil end
    end
    if S.overlay then S.overlay:Update(dt) end
    if S.lightFx then S.lightFx:Update(dt) end

    if S.collapsing then
        S.collapseTimer = S.collapseTimer - dt
        if S.collapseTimer <= 0 then
            S.collapsing = false
            finishToWorkshop(true)
            return
        end
    end

    if S.lantern then
        S.lantern.brightness = 5.2 + sin(S.t * 10) * 0.22 + (math.random() - 0.5) * 0.22
    end

    local camZRate = 2.2
    local baseFocus = S.camFocusZ or (S.windowZ or 0)
    S.camFocusZ = baseFocus + ((S.camTargetZ or baseFocus) - baseFocus) * (1 - math.exp(-dt * camZRate))
    local frameZ = S.camFocusZ or (S.windowZ or 0)

    if S.motes then
        if math.random() < dt * 3.0 then
            S.motes:Emit(Vector3((math.random() - 0.5) * 3.2, (math.random() - 0.5) * 4.2, frameZ - 1.8 - math.random() * 2.5), 1, { speed = 0.06, up = 0.03, life = 3.8 })
        end
        S.motes:Update(dt)
    end

    S.zoomKick = 0
    local cfgZ = ZOOM_LEVELS[S.zoomIdx or 1] or ZOOM_LEVELS[1]
    local zoomAlpha = 1 - math.exp(-dt * 4.8)
    S.camZBase = (S.camZBase or ZOOM_LEVELS[1].z) + (cfgZ.z - (S.camZBase or ZOOM_LEVELS[1].z)) * zoomAlpha
    S.camPanScale = (S.camPanScale or 0) + (cfgZ.panScale - (S.camPanScale or 0)) * zoomAlpha
    S.camDepthMul = 1.0
    local zf = max(0, min(1, ((S.camZBase or -10.8) - (-10.8)) / 5.0))
    S.camZoomFrac = zf
    local panAlpha = 1 - math.exp(-dt * 7.5)
    S.panX = (S.panX or 0) + ((S.panTargetX or 0) - (S.panX or 0)) * panAlpha
    S.panY = (S.panY or 0) + ((S.panTargetY or 0) - (S.panY or 0)) * panAlpha
    local depthFrac = min(1.0, max(0.0, (frameZ - (S.windowZ or 0)) / 2.2))
    if Gfx.zone and S.lampCfg then
        local depthDim = 1.0 - depthFrac * 0.14
        local amb = 0.30 * S.lampCfg.ambientMul * depthDim
        Gfx.zone.ambientColor = Color(amb * 0.96, amb * 1.00, amb * 1.08)
    end
    local zCam = (S.camZBase or ZOOM_LEVELS[1].z) + frameZ
    local px = S.panX or 0
    local py = S.panY or 0
    if S.rig and S.rig.frameRoot then
        S.rig.frameRoot.position = Vector3(0, 0, frameZ)
    end
    if Gfx.keyNode then
        Gfx.keyNode.position = Vector3(3.8, 5.2, -6.5 + frameZ)
        Gfx.keyNode:LookAt(Vector3(0, -0.3, frameZ))
    end
    if Gfx.rimNode then
        Gfx.rimNode.position = Vector3(-4.0, -3.5, -4.2 + frameZ)
        Gfx.rimNode:LookAt(Vector3(0, 0, frameZ))
    end
    if S.headNode then
        local hx = 2.4 + (px * 0.45 - 0.6) * zf
        local hy = 3.0 + (py * 0.45 - 0.4) * zf
        local hz = (-5.8 + frameZ) + (zCam + 0.65 - (-5.8 + frameZ)) * zf
        S.headNode.position = Vector3(hx, hy, hz)
        S.lampNow = S.lampNow:Lerp(S.lampTarget, 1 - math.exp(-dt * 2.2))
        local lk = Vector3(-0.2, -0.2, 0.2 + frameZ):Lerp(S.lampNow, 0.35 + 0.65 * zf)
        S.headNode:LookAt(lk)
    end
    if S.headLight and S.lampCfg then
        S.headLight.brightness = S.lampCfg.brightness * (1.65 + depthFrac * 0.18)
        S.headLight.fov = S.lampCfg.fov + (1.0 - zf) * 14
    end
    if S.shake > 0 then
        S.shake = max(0, S.shake - dt * 1.4)
        local k = S.shake * 0.14
        Gfx.cameraNode.position = Vector3(px + sin(S.t * 80) * k * 0.3, py + 0.02 + cos(S.t * 72) * k * 0.3, zCam)
    else
        Gfx.cameraNode.position = Vector3(px, py + 0.02, zCam)
    end
    Gfx.cameraNode:LookAt(Vector3(px * 0.96, py * 0.96 - 0.06, frameZ))
    if math.random() < dt * 0.10 then Audio.Play("drip", 0.35) end
    if S.debris then S.debris:Update(dt) end
    if S.dust then S.dust:Update(dt) end
    if S.sparks then S.sparks:Update(dt) end
    if S.gemSparks then S.gemSparks:Update(dt) end
end

function M.Exit()
    Kit.SetToastY(126)
    Audio.Loop("cave", 0)
    if Backpack.IsOpen() then Backpack.Close() end
    flushTripToWarehouse()
    if Gfx.keyNode then
        Gfx.keyNode.position = Vector3(-4.0, 7.0, -5.0)
        Gfx.keyNode:LookAt(Vector3(0, 0, 0))
    end
    if Gfx.keyLight then
        Gfx.keyLight.brightness = 1.6
        Gfx.keyLight.color = Color(1.0, 0.94, 0.86)
    end
    if Gfx.rimNode then
        Gfx.rimNode.position = Vector3(6.0, 3.0, 5.0)
        Gfx.rimNode:LookAt(Vector3(0, 0, 0))
    end
    if Gfx.rimLight then
        Gfx.rimLight.brightness = 0.85
        Gfx.rimLight.color = Color(0.80, 0.86, 1.0)
    end
    Gfx.SetBloom(0.42, 1.25, 3.8)
    if S then
        if S.reveal then S.reveal:Clear() end
        if S.rig then
            S.rig.Reset()
            if S.rig.root then S.rig.root:SetDeepEnabled(false) end
        end
        if S.field then S.field:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
    syncRevealVisible()
    MinePreload.Invalidate()
    MinePreload.SyncShaft()
end

function M.GetState()
    return S
end

function M.DebugStrike(wPos, wNorm, forceCrit)
    if S and wPos then return strikeAt(wPos, wNorm or Vector3(0, 0, -1), forceCrit) end
    return nil
end

function M.DebugCollectSpecial(sp)
    if S and sp then collectSpecial(sp) end
end

function M.DebugCollectNodule(nd)
    if S and nd then collectNodule(nd) end
end

function M.DebugTapReveal()
    if S and S.reveal then
        local r = S.reveal:Tap()
        syncRevealVisible()
        return r
    end
    return nil
end

function M.DebugDive(free)
    descendNextFloor(free)
end

function M.DebugSetPickaxeFrac(u)
    if S and S.pickaxe then
        S.pickaxe:SetFrac(u)
    end
end

function M.DebugPickaxeInfo()
    if S and S.pickaxe then
        return S.pickaxe:GetDebugInfo()
    end
    return nil
end

function M.DebugPanTo(px, py)
    if not S then return end
    S.panTargetX = max(-1.05, min(1.05, px or 0))
    S.panTargetY = max(-1.65, min(1.40, py or 0))
    syncPanFocus(true)
end

function M.OnWheel(delta)
    if not S or Backpack.IsOpen() or (S.reveal and S.reveal:IsActive()) then return end
    local d = tonumber(delta) or 0
    if d == 0 then return end
    local cur = S.zoomIdx or 1
    local nxt = (d > 0) and min(#ZOOM_LEVELS, cur + 1) or max(1, cur - 1)
    if nxt ~= cur then
        setZoomIdx(nxt, false)
    end
end

function M.DebugCycleZoom()
    if not S then return end
    setZoomIdx(((S.zoomIdx or 1) % #ZOOM_LEVELS) + 1, false)
end

function M.DebugSetZoom(idx, px, py, focusZ)
    if not S then return end
    setZoomIdx(idx, true)
    local cfg = ZOOM_LEVELS[S.zoomIdx] or ZOOM_LEVELS[1]
    if S.zoomIdx > 1 then
        local ps = cfg.panScale or 1.0
        S.panTargetX = max(-1.05 * ps, min(1.05 * ps, px or 0))
        S.panTargetY = max(-1.60 * ps, min(1.35 * ps, py or 0))
        S.panX = S.panTargetX
        S.panY = S.panTargetY
    end
    if focusZ ~= nil then
        applyDepthWithDeadband(focusZ, true)
        S.camFocusZ = S.camTargetZ
    elseif S.zoomIdx > 1 and S.field then
        local tz = sampleFocusZ(S.panTargetX, S.panTargetY)
        applyDepthWithDeadband(tz, true)
        S.camFocusZ = S.camTargetZ
    end
    local frameZ = S.camFocusZ or (S.windowZ or 0)
    if S.rig and S.rig.frameRoot then
        S.rig.frameRoot.position = Vector3(0, 0, frameZ)
    end
    if Gfx.cameraNode then
        local zCam = (S.camZBase or cfg.z) + frameZ
        Gfx.cameraNode.position = Vector3(S.panX or 0, (S.panY or 0) + 0.02, zCam)
        Gfx.cameraNode:LookAt(Vector3((S.panX or 0) * 0.96, (S.panY or 0) * 0.96 - 0.06, frameZ))
    end
end

function M.DebugSetCamMode(mode, px, py, focusZ)
    if not S then return end
    M.DebugSetZoom((mode == "mining") and 2 or 1, px, py, focusZ)
end

function M.DebugSyncCameraPos()
    if not S or not Gfx.cameraNode then return end
    local cfg = ZOOM_LEVELS[S.zoomIdx or 1] or ZOOM_LEVELS[1]
    local frameZ = S.camFocusZ or (S.windowZ or 0)
    if S.rig and S.rig.frameRoot then
        S.rig.frameRoot.position = Vector3(0, 0, frameZ)
    end
    local zCam = (S.camZBase or cfg.z) + frameZ
    Gfx.cameraNode.position = Vector3(S.panX or 0, (S.panY or 0) + 0.02, zCam)
    Gfx.cameraNode:LookAt(Vector3((S.panX or 0) * 0.96, (S.panY or 0) * 0.96 - 0.06, frameZ))
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        doneBtn = doneBtn,
        advanceBtn = nil,
        revealVisible = revealVis,
        openSummary = finishToWorkshop,
        canvas = mineCanvas,
    }
end

return M
