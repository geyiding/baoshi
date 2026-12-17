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
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, abs, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.abs, math.sqrt, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, doneBtn, bagBtn, revealCanvas
local revealVis = false

local EXTRA_FIND_SPRITES = {
    gold_spacer    = { path = "Textures/Cabinet/multi_beads.png" },
    baroque_pearl  = { path = "Textures/Cabinet/cut_oval.png",    tint = { 248, 240, 226, 255 } },
    filigree_crown = { path = "Textures/Cabinet/pendant_frame.png", tint = { 252, 214, 128, 255 } },
    meteor_clasp   = { path = "Textures/Cabinet/gem_brooch.png",  tint = { 196, 218, 246, 255 } },
    amber_fossil   = { path = "Textures/Rough/tianhuang_2x2.png", tint = { 252, 186, 86, 255 } },
    water_crystal  = { path = "Textures/Compare/aquamarine.png" },
}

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

local BEDROCK_Z = 3.72
local function bedrockProtect(_, _, pz)
    return pz >= BEDROCK_Z
end

local function computeExposure(pos, rad)
    local camPos = (Gfx.cameraNode and Gfx.cameraNode.worldPosition) or Vector3(0, 0.1, -9.2)
    local rOff = rad * 0.50
    local rays = {
        { 0, 0, 0.40 },
        { rOff, 0, 0.15 },
        { -rOff, 0, 0.15 },
        { 0, rOff, 0.15 },
        { 0, -rOff, 0.15 },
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

local function collectNodule(nd)
    if not S or nd.taken then return end
    local cols, rows = Config.BackpackGrid(Store.state)
    Store.state.haul = Store.state.haul or {}
    Pack.EnsurePacked(Store.state.haul, cols, rows)

    local function finishTake()
        nd.taken = true
        local savedPos = nd.pos
        disposeMineItem(nd)
        Pack.InitRoughShape(nd.rough)
        local meta = nd.meta or MineData.ClassifyRough(nd.rough)
        local rgb = meta.glowRgb or MineData.RoughGlowRgb(nd.rough) or { 1.0, 0.80, 0.44 }
        local cells = Pack.CellCount(nd.rough.shapeId)
        local isTop = (nd.rough.phenom ~= nil) or (nd.rough.rare ~= nil) or (meta.tier >= 2 and (
            (nd.rough.kind == "jade" and (tonumber(nd.rough.zhong) or 0) >= 0.86)
            or nd.rough.species == "diamond"
            or nd.rough.species == "demantoid"
            or nd.rough.shapeId == "s2x3"
        ))
        local rTier, stars
        if isTop then
            rTier, stars = 4, 5
        elseif meta.tier >= 2 then
            rTier, stars = 3, 4
        elseif meta.tier == 1 then
            rTier, stars = 2, 3
        else
            rTier, stars = 1, (cells >= 4 and 2 or 1)
        end

        if rTier >= 4 then
            Audio.Play("reveal", 0.95)
            Audio.Play("stamp", 0.72)
            Audio.Play("sparkle", 0.90)
        elseif rTier == 3 then
            Audio.Play("reveal", 0.90)
            Audio.Play("sparkle", 0.80)
        elseif rTier == 2 then
            Audio.Play("reveal", 0.76)
            Audio.Play("sparkle", 0.65)
        else
            Audio.Play("pop", 0.92)
            Audio.Play("sparkle", 0.50)
        end

        if savedPos then S.lampTarget = savedPos end
        S.recentItem = nd.rough
        S.recentItemT = 0.85
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        S.floorCollected = (S.floorCollected or 0) + 1
        Store.MarkDirty()
        refreshMineButtons()

        openReveal({
            tier = rTier,
            stars = stars,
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

local function updateDepthFromWorld(wx, wy, reachZ)
    if not S then return end
    local depthRaw = max(0, min(3.75, reachZ) - MinePreload.SurfZ(wx, wy))
    local depthM = depthRaw * 3.0
    if depthM > (S.maxDepthM or 0) then
        S.maxDepthM = depthM
    end
    if depthRaw >= 2.45 and (S.depthZone or 1) < 3 then
        S.depthZone = 3
        Audio.Play("reveal")
        Kit.ShowToast("掘入深层玄岩老脉")
    elseif depthRaw >= 1.25 and (S.depthZone or 1) < 2 then
        S.depthZone = 2
        Audio.Play("sparkle")
        Kit.ShowToast("掘入中层石英脉")
    end
    local targetZ = min(2.35, max(0, reachZ - 0.55))
    S.camTargetZ = targetZ
end

local function breachPocket(pk, silent)
    if not S or not pk or pk.breached then return end
    pk.breached = true
    if S.field then
        S.field:CarvePoly(pk.pos.x, pk.pos.y, pk.pos.z - pk.rz * 0.72, 0, 0, -1, pk.r * 0.86, 1.85, (S.carveSeed % 89), bedrockProtect, 5, false)
        S.carveSeed = S.carveSeed + 1
        S.field:RebuildDirty(24)
    end
    if pk.liningNode then pk.liningNode:SetDeepEnabled(true) end
    if pk.shellGlow then pk.shellGlow:SetEnabled(false) end

    S.geodesOpened = (S.geodesOpened or 0) + 1
    if Store.state.stats then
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
        S.zoomKick = 0.28
        S.shake = 0.22
        if S.debris then S.debris:Burst(pk.pos, 18, { speed = 3.2, up = 2.2 }) end
        if S.dust then S.dust:Emit(pk.pos, 16, { speed = 1.0, up = 0.25, life = 1.6 }) end
        if S.sparks then S.sparks:Emit(pk.pos, 8, { speed = 2.6, up = 0.6, life = 0.32 }) end
        if S.overlay then
            S.overlay:TriggerBanner("洞", "发现空心晶洞", string.format("内藏矿料×%d", #(pk.items or {})), nil, false)
        end
    end
    updateDepthFromWorld(pk.pos.x, pk.pos.y, pk.pos.z)
    Store.MarkDirty()
end

local function refreshExposures(silent)
    if not S then return end
    for _, pk in ipairs(S.pockets or {}) do
        if not pk.breached then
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
                if nd.node then nd.node:SetDeepEnabled(true) end
            else
                nd.exp = 0.0
                nd.found = false
                if nd.node then nd.node:SetDeepEnabled(false) end
            end
        else
            nd.exp = computeExposure(nd.pos, nd.r)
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
                if sp.node then sp.node:SetDeepEnabled(true) end
            else
                sp.exp = 0.0
                sp.found = false
                if sp.node then sp.node:SetDeepEnabled(false) end
            end
        else
            sp.exp = computeExposure(sp.pos, sp.r)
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
            (sp.pos.z >= 2.2) and 3 or ((sp.pos.z >= 1.2) and 2 or 1)
        )
        local cols, rows = Config.BackpackGrid(Store.state)
        Store.state.haul = Store.state.haul or {}
        Pack.EnsurePacked(Store.state.haul, cols, rows)
        if not Pack.TryAdd(Store.state.haul, cols, rows, ore, Config.HasAbility(Store.state, "backpack")) then
            triggerFullBagBanner(ore)
            return
        end
        local savedPos = sp.pos
        sp.taken = true
        disposeMineItem(sp)
        Pack.InitRoughShape(ore)
        local isBig = (ore.shapeId == "s2x2") or ((tonumber(ore.purity) or 0) >= 0.75)
        local rTier = isBig and 3 or 2
        local stars = isBig and 3 or 2
        local rgb = (sp.kind == "gold") and { 255, 206, 78 } or { 196, 222, 250 }
        Audio.Play("coin", sp.kind == "gold" and 0.95 or 0.92)
        Audio.Play("sparkle", 0.75)
        if savedPos then S.lampTarget = savedPos end
        S.recentItem = ore
        S.recentItemT = 0.85
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        S.floorCollected = (S.floorCollected or 0) + 1
        if sp.kind == "gold" then
            S.goldOreEarned = (S.goldOreEarned or 0) + 1
        else
            S.silverOreEarned = (S.silverOreEarned or 0) + 1
        end
        if not S.hintWarn then S.hintMain = "" end
        Store.MarkDirty()
        refreshMineButtons()

        openReveal({
            tier = rTier,
            stars = stars,
            ribbon = (sp.kind == "gold") and "获得金矿" or "获得银矿",
            image = ore.sprite,
            name = Pack.DisplayLabel(ore),
            note = Pack.ClueLine(ore),
            rgb = rgb,
        }, function()
            if S and S.overlay and savedPos then
                S.overlay:SpawnBagFly(savedPos, ore, sp.glowRgb, 0)
            end
            refreshMineButtons()
        end)
        return
    end
    local savedPos = sp.pos
    sp.taken = true
    disposeMineItem(sp)

    if sp.kind == "artifact" and sp.findDef then
        local def = sp.findDef
        if def.cat == "curio" then
            Store.AddCurio(def.id, 1)
        else
            Store.AddAccessory(def.id, 1)
        end
        S.artifactsFound = (S.artifactsFound or 0) + 1
        Store.Flush()
        local isCurio = (def.cat == "curio")
        Audio.Play("reveal", 0.95)
        Audio.Play("sparkle", 0.90)
        if isCurio then Audio.Play("stamp", 0.75) end
        if savedPos then S.lampTarget = savedPos end
        local spInfo = EXTRA_FIND_SPRITES[def.id]
        openReveal({
            tier = isCurio and 4 or 3,
            stars = isCurio and 5 or 4,
            ribbon = isCurio and "镇店奇物" or "获得辅料",
            image = spInfo and spInfo.path or nil,
            tint = spInfo and spInfo.tint or nil,
            name = def.name,
            note = def.effectShort or "",
            rgb = def.glow or sp.glowRgb or { 255, 206, 86 },
        }, function()
            refreshMineButtons()
        end)
    end
    if not S.hintWarn then S.hintMain = "" end
    refreshMineButtons()
end

local function flushTripToWarehouse()
    if not S then return 0, 0, 0 end
    if (S.hauledThisTrip or 0) > 0 then
        Store.state.trips = (Store.state.trips or 0) + 1
        Store.state.stats.mined = (Store.state.stats.mined or 0) + S.hauledThisTrip
        S.hauledThisTrip = 0
    end
    local movedStones, overflow, movedOres = Store.DepositHaulToWarehouse()
    Store.Flush()
    return movedStones, overflow, movedOres
end

local function finishToWorkshop()
    local movedStones, overflow, movedOres = flushTripToWarehouse()
    if (overflow or 0) > 0 then
        Kit.ShowToast(string.format("仓库已满(%d)，余料留矿囊", Store.WarehouseCap()), true)
    elseif (movedOres or 0) > 0 and (movedStones or 0) > 0 then
        Kit.ShowToast(string.format("入仓%d石 · %d矿待提纯", movedStones, movedOres))
    elseif (movedOres or 0) > 0 then
        Kit.ShowToast(string.format("%d矿已收，去坊市提纯", movedOres))
    end
    App.Goto("workshop", { modal = "warehouse" })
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
    if S.collapsing or S.overlay:IsTransitioning() then return nil end
    if S.stamina <= 0 then
        S.hintMain = "镐力已尽"
        S.hintWarn = true
        return nil
    end
    if wPos.z >= BEDROCK_Z - 0.06 then
        Audio.Play("tink")
        if S.sparks then
            S.sparks:Emit(wPos + wNorm * 0.06, 6, { speed = 2.4, up = 0.35, life = 0.28, dir = wNorm })
        end
        if S.overlay and (S.t - (S.lastBedrockFloatT or -9)) >= 0.65 then
            S.lastBedrockFloatT = S.t
            S.overlay:SpawnFloat(wPos, "触及基岩", C.text2, 0.92)
        end
        return nil
    end

    S.stamina = S.stamina - 1
    S.floorHits = S.floorHits + 1

    local isCrit = (forceCrit ~= nil) and forceCrit or (math.random() < 0.18)
    local hardness, matId = spotHardness(wPos, wNorm)
    local power = isCrit and 2.0 or 1.0
    local deltaDmg = power / hardness
    local core = wPos - wNorm * 0.14 + Vector3(0, 0, 0.08)
    local prevDmg = S.field:SampleDamage(core.x, core.y, core.z, 0.42)
    local didBreak = (prevDmg + deltaDmg) >= 0.96

    S.lampTarget = wPos
    if not didBreak then
        S.field:DamagePoly(core.x, core.y, core.z, wNorm.x, wNorm.y, wNorm.z, 0.74, deltaDmg, (S.carveSeed % 89))
        S.field:CarvePoly(core.x, core.y, core.z, wNorm.x, wNorm.y, wNorm.z, 0.18, 0.28, (S.carveSeed % 89) + 17, bedrockProtect, 3, true)
        S.carveSeed = S.carveSeed + 1
        S.field:RebuildDirty(18)

        Audio.Play("rock_thud_hard", 0.92)
        if matId == 1 or matId == 4 or matId == 5 then
            Audio.Play("tink", 0.72)
        end
        S.shake = isCrit and 0.14 or 0.08
        S.debris:Burst(wPos + wNorm * 0.1, isCrit and 8 or 5, { speed = 2.4, up = 2.0, dir = wNorm })
        S.dust:Emit(wPos + wNorm * 0.15, 6, { speed = 0.7, up = 0.2, life = 1.2, dir = wNorm })
        if isCrit and S.overlay then
            S.overlay:SpawnFloat(wPos, "脆裂!", C.gold, 0.90)
        end
    else
        local radius = isCrit and 0.90 or (0.64 + math.random() * 0.10)
        local strength = isCrit and 1.65 or 1.32
        local c = wPos - wNorm * 0.18 + Vector3(0, 0, 0.14)
        local removed = S.field:CarvePoly(c.x, c.y, c.z, wNorm.x, wNorm.y, wNorm.z, radius, strength, (S.carveSeed % 89), bedrockProtect, 4 + (S.carveSeed % 2), false)
        S.carveSeed = S.carveSeed + 1
        S.field:RebuildDirty(24)
        updateDepthFromWorld(wPos.x, wPos.y, c.z + radius * 0.42)

        Audio.Play((isCrit or matId == 1 or matId == 4) and "crack" or "pick")
        S.shake = isCrit and 0.22 or 0.13
        if isCrit then
            S.zoomKick = 0.20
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
        Audio.Play("tink")
        if S.sparks then
            S.sparks:Emit(wPos + wNorm * 0.06, 5, { speed = 2.5, up = 0.35, life = 0.26, dir = wNorm })
        end
    elseif matId == 1 or matId == 4 then
        if S.sparks then
            S.sparks:Emit(wPos + wNorm * 0.06, 4, { speed = 2.1, up = 0.30, life = 0.22, dir = wNorm })
        end
    end

    refreshExposures(false)

    local drain = S.stratum.stabDrain or 0
    if drain > 0 then
        S.stability = max(0, S.stability - drain * (isCrit and 1.35 or 1.0))
        if S.stability <= 0 then
            S.collapsing = true
            S.collapseTimer = 0.95
            S.shake = 0.45
            Audio.Play("crumble", 0.95)
            S.debris:Burst(Vector3(0, 1.8, -0.5), 26, { speed = 3.2, up = 1.0 })
            S.dust:Emit(Vector3(0, 0.5, -0.5), 24, { speed = 1.4, up = 0.2, life = 2.0 })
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
    refreshMineButtons()
    return { broke = didBreak, hardness = hardness, matId = matId, prevDmg = prevDmg }
end

buildFloor = function(floorNum)
    if not S then return end
    if S.field then S.field:Destroy(); S.field = nil end
    if S.floorRoot then S.floorRoot:Remove(); S.floorRoot = nil end

    local rareBonus = Config.MineRareBonus(Store.state)
    local job = MinePreload.TakeFloor(floorNum, S.root, rareBonus, S.districtId)
    S.floor = floorNum
    S.stratum = (job and job.stratum) or MineData.GetStratum(floorNum, S.districtId)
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

    local st = S.stratum
    local lamp = S.lampCfg or Config.MineHeadlamp(Store.state)
    Gfx.SetBgColor(st.bgColor[1], st.bgColor[2], st.bgColor[3])
    if Gfx.zone then
        local amb = 0.115 * lamp.ambientMul
        Gfx.zone.ambientColor = Color(amb, amb * 0.99, amb * 0.98)
    end
    if Gfx.keyLight then Gfx.keyLight.brightness = lamp.keyI * 0.55 end
    if Gfx.rimLight then
        Gfx.rimLight.brightness = lamp.rimI * 0.35
        Gfx.rimLight.color = Color(st.rimColor[1], st.rimColor[2], st.rimColor[3])
    end
    if S.headLight then
        S.headLight.color = Color(st.lampColor[1], st.lampColor[2], st.lampColor[3])
        S.headLight.brightness = lamp.brightness * 1.05
        S.headLight.fov = lamp.fov
        S.headLight.range = lamp.range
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
            Kit.ShowToast("老矿工指路 · 已标出本层名贵矿点")
        end
    end
    S.hintMain = "顺着岩面矿脉敲击"
    S.hintWarn = false
    refreshMineButtons()
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function()
            flushTripToWarehouse()
            App.Goto("home", {})
        end,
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
        onClick = finishToWorkshop,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            if nvgRadialGradient and nvgFillPaint then
                local depthFrac = min(1.0, max(0.0, (S.camFocusZ or 0) / 2.2))
                local lampLv = (S.lampCfg and S.lampCfg.lv) or 0
                local lx, ly = w * 0.5, h * 0.48
                if S.lampNow then
                    local sx, sy = Kit.WorldToCanvas(S.lampNow, w, h)
                    if sx and sy then
                        lx = w * 0.5 + (sx - w * 0.5) * 0.32
                        ly = h * 0.48 + (sy - h * 0.48) * 0.32
                    end
                end
                local rInner = min(w, h) * (0.34 + lampLv * 0.035 - depthFrac * 0.05)
                local rOuter = max(w, h) * (0.74 + lampLv * 0.03)
                local edgeA = floor(min(182, 124 + depthFrac * (48 - lampLv * 10)))
                local pnt = nvgRadialGradient(vg, lx, ly, rInner, rOuter, nvgRGBA(0, 0, 0, 0), nvgRGBA(4, 3, 3, edgeA))
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, h)
                nvgFillPaint(vg, pnt)
                nvgFill(vg)
            end

            local pw = min(w - 28, 266)
            Draw.PlaqueBox(vg, w * 0.5 - pw * 0.5, 54, pw, 66, 10)
            local zoneNames = { "浅层", "中层", "深脉" }
            local titleStr = (S.maxDepthM and S.maxDepthM >= 0.3)
                and string.format("深岩老坑 · %s %.1f米", zoneNames[S.depthZone or 1] or "浅层", S.maxDepthM)
                or "深岩老坑 · 采石矿壁"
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
            if (S.goldOreEarned or 0) > 0 then
                oreParts[#oreParts + 1] = string.format("金矿+%d", floor(S.goldOreEarned))
            end
            if (S.silverOreEarned or 0) > 0 then
                oreParts[#oreParts + 1] = string.format("银矿+%d", floor(S.silverOreEarned))
            end
            if S.goldEarned > 0 then
                oreParts[#oreParts + 1] = string.format("金+%d", floor(S.goldEarned))
            end
            if #oreParts > 0 then
                Draw.Text(vg, bx, 106, string.format("体力 %d/%d", floor(S.stamina), floor(S.maxStamina)), 11.5, C.text2, "l", "m", "sans", "bold")
                Draw.Text(vg, bx + bw, 106, table.concat(oreParts, " "), 11, C.gold, "r", "m", "sans", "bold")
            else
                Draw.Text(vg, w * 0.5, 106, string.format("体力 %d / %d", floor(S.stamina), floor(S.maxStamina)), 11.5, C.text2, "c", "m", "sans", "bold")
            end

            if S.hintMain and S.hintMain ~= "" then
                Draw.Hint(vg, w * 0.5, h - 146, S.hintMain, nil, S.hintWarn, 1.0)
            end

            -- 方案二翡翠玉润迷你矿囊缩略图（单线分割）
            local cols, rows = Config.BackpackGrid(Store.state)
            local haul = Store.state.haul or {}
            local cs = min(9, floor(46 / rows))
            local gw, gh = cols * cs, rows * cs
            local gx0 = floor(w * 0.5 - gw * 0.5)
            local gy0 = h - 78 - gh - 6
            S.miniBagRect = { x = gx0 - 6, y = gy0 - 4, w = gw + 12, h = gh + 8 }
            Draw.RoundRect(vg, gx0 - 5, gy0 - 4, gw + 10, gh + 8, 6, nvgRGBA(16, 22, 20, 232), nvgRGBA(223, 193, 134, 150), 1.1)
            for r = 0, rows - 1 do
                for c = 0, cols - 1 do
                    local it = Pack.ItemAtCell(haul, c, r)
                    local occ = it ~= nil
                    local isRecent = occ and S.recentItem ~= nil and it == S.recentItem and (S.recentItemT or 0) > 0
                    local cellCol = isRecent and nvgRGBA(255, 242, 185, 255) or (occ and Theme.Nvg(C.gold, 225) or nvgRGBA(32, 42, 38, 195))
                    Draw.RoundRect(
                        vg,
                        gx0 + c * cs + 1,
                        gy0 + r * cs + 1,
                        cs - 2,
                        cs - 2,
                        1.5,
                        cellCol
                    )
                end
            end

            if S.overlay then
                S.overlay:Draw(vg, w, h, {
                    bagTarget = { x = 60, y = h - 43 },
                    diveTarget = { x = w * 0.5, y = h - 43 },
                    miniBagRect = S.miniBagRect,
                    specials = S.specials,
                    crackFound = S.crackFound,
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
            if S.field and w and h then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local hit = ray and S.field:Raycast(ray, 25) or nil
                if hit and hit.worldPos then S.lampTarget = hit.worldPos end
            end
        end,
        onUp = function(x, y, w, h)
            if not S or not S.downP or S.collapsing or S.overlay:IsTransitioning() then return end
            if S.reveal and S.reveal:IsActive() then S.downP = nil; return end
            local dist = sqrt((x - S.downP.x) ^ 2 + (y - S.downP.y) ^ 2)
            S.downP = nil
            if dist > 18 then return end
            local mr = S.miniBagRect
            if mr and x >= mr.x and x <= mr.x + mr.w and y >= mr.y and y <= mr.y + mr.h then
                Backpack.Open({ mode = "mine", onChanged = refreshMineButtons })
                return
            end
            local ray = Kit.ScreenToRay(x, y, w, h)
            if not ray then return end

            local hitW = S.field and S.field:Raycast(ray, 25) or nil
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
                if fbType == "special" then
                    collectSpecial(fbPick)
                else
                    collectNodule(fbPick)
                end
                return
            end

            if hitW then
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

    page = UI.Panel {
        id = "minePage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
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

function M.Enter(_)
    local districtId = "local_pit"
    Store.state.activeDistrict = districtId
    MinePreload.SetDistrict(districtId)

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
        carveSeed = 1,
        floor = 1,
        stratum = MineData.GetStratum(1, districtId),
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
        maxDepthM = 0,
        depthZone = 1,
        camFocusZ = 0,
        camTargetZ = 0,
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
        lampTarget = Vector3(0, 0, -0.5),
        lampNow = Vector3(0, 0.3, -0.5),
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
    }

    Gfx.SetBloom(0.06, 1.95, 2.2)
    if Gfx.zone then
        local amb = 0.115 * lampCfg.ambientMul
        Gfx.zone.ambientColor = Color(amb, amb * 0.99, amb * 0.98)
        Gfx.zone.fogStart = 12
        Gfx.zone.fogEnd = 28
    end
    if Gfx.cameraNode and Gfx.camera then
        Gfx.cameraNode.position = Vector3(0, 0.1, -9.2)
        Gfx.cameraNode:LookAt(Vector3(0, -0.1, 0))
        Gfx.camera.fov = 48.0
    end
    if Gfx.keyLight then Gfx.keyLight.brightness = lampCfg.keyI * 0.55 end
    if Gfx.rimNode and Gfx.rimLight then
        Gfx.rimNode.position = Vector3(-3.0, -2.0, -5.0)
        Gfx.rimNode:LookAt(Vector3(0, 0, 0))
        Gfx.rimLight.brightness = lampCfg.rimI * 0.35
    end

    if S.headNode then
        S.headNode.position = Vector3(1.8, 2.6, -8.5)
        S.headNode:LookAt(S.lampNow)
    end
    if S.headLight then
        S.headLight.color = Color(1.0, 0.95, 0.88)
        S.headLight.brightness = lampCfg.brightness * 1.05
        S.headLight.range = lampCfg.range
        S.headLight.fov = lampCfg.fov
    end

    buildFloor(1)
    syncRevealVisible()
    Audio.Loop("cave", 0.25)
    Kit.SetToastY(194)
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if Backpack.IsOpen() then
        if S.overlay then S.overlay:Update(dt) end
        return
    end
    if S.reveal and S.reveal:IsActive() then
        S.reveal:Update(dt)
        syncRevealVisible()
    end
    if S.hitstop > 0 then
        S.hitstop = max(0, S.hitstop - dt)
        if S.overlay then S.overlay:Update(dt) end
        if S.lightFx then S.lightFx:Update(dt) end
        S.gemSparks:Update(dt)
        return
    end

    S.t = S.t + dt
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
            finishToWorkshop()
            return
        end
    end

    if S.lantern then
        S.lantern.brightness = 2.2 + sin(S.t * 11) * 0.18 + (math.random() - 0.5) * 0.20
    end

    if S.motes then
        if math.random() < dt * 3.0 then
            S.motes:Emit(Vector3((math.random() - 0.5) * 3.2, (math.random() - 0.5) * 4.2, -1.8 - math.random() * 2.5), 1, { speed = 0.06, up = 0.03, life = 3.8 })
        end
        S.motes:Update(dt)
    end

    S.camFocusZ = (S.camFocusZ or 0) + ((S.camTargetZ or 0) - (S.camFocusZ or 0)) * (1 - math.exp(-dt * 3.2))
    S.zoomKick = max(0, S.zoomKick - dt * 1.6)
    local depthFrac = min(1.0, max(0.0, (S.camFocusZ or 0) / 2.2))
    local lampLv = (S.lampCfg and S.lampCfg.lv) or 0
    if Gfx.zone and S.lampCfg then
        local depthDim = 1.0 - depthFrac * (0.28 - lampLv * 0.07)
        local amb = 0.115 * S.lampCfg.ambientMul * depthDim
        Gfx.zone.ambientColor = Color(amb, amb * 0.99, amb * 0.98)
    end
    local zCam = -9.2 + (S.camFocusZ or 0) * 0.92 + S.zoomKick * 0.52
    if S.headNode then
        S.headNode.position = Vector3(1.8, 2.6, zCam + 0.65)
        S.lampNow = S.lampNow:Lerp(S.lampTarget, 1 - math.exp(-dt * 4))
        S.headNode:LookAt(S.lampNow)
    end
    if S.headLight and S.lampCfg then
        S.headLight.brightness = S.lampCfg.brightness * (1.05 + depthFrac * 0.28)
    end
    if S.shake > 0 then
        S.shake = max(0, S.shake - dt)
        local k = S.shake * 0.35
        Gfx.cameraNode.position = Vector3(sin(S.t * 80) * k * 0.3, 0.1 + cos(S.t * 72) * k * 0.3, zCam)
    else
        Gfx.cameraNode.position = Vector3(sin(S.t * 0.35) * 0.04, 0.1 + sin(S.t * 0.22) * 0.03, zCam)
    end
    Gfx.cameraNode:LookAt(Vector3(0, -0.1, (S.camFocusZ or 0) * 0.45))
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
    if Gfx.keyLight then Gfx.keyLight.brightness = 1.6 end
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
    MinePreload.EnsureAhead(1)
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

return M
