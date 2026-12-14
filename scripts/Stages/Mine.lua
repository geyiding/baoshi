-- 下矿采石：多层深潜 + 体素矿壁 + 3D光学爆宝 + 奇遇事件（狗头金/灯油补给/震岩火石/隐藏晶洞/深层暗道）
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
local RockMat = require("Rock/RockMat")
local Rough = require("Gem/Rough")
local Pack = require("Core/Pack")
local Backpack = require("Gui/Backpack")
local Species = require("Data/Species")
local JadeMat = require("Jade/JadeMat")
local MineData = require("Data/MineData")
local MineFx = require("Stages/MineFx")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, abs, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.abs, math.sqrt, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, doneBtn, bagBtn, diveBtn

local function ridge(x, y, s)
    return 1.0 - abs(Field.Fbm(x, y, 0.5, 3, s)) * 2.0
end

local function surfZ(x, y)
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

local function emitGemSparks(pos, n, rgb, opts)
    if not S or not S.gemSparks then return end
    rgb = rgb or { 1.0, 0.82, 0.42 }
    S.gemSparks.color = Color(min(1, rgb[1]), min(1, rgb[2]), min(1, rgb[3]), 1.0)
    S.gemSparks:Emit(pos, n, opts)
end

-- 生成简化多面体矿瘤（翡翠圆砾 / 宝石皮壳 + 露尖晶粒 + 珍品岩缝渗光）
local function buildNoduleMesh(parent, nd)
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
    local haloMat = Gfx.MatAlpha(haloRgb, 0.0, 1.0)
    haloMat:SetShaderParameter("MatEmissiveColor", Variant(Color(0, 0, 0)))
    local halo = grp:CreateChild("Halo")
    halo.scale = Vector3(sh.ax * 0.48, sh.ay * 0.48, sh.az * 0.48)
    local hcg = halo:CreateComponent("CustomGeometry")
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
    nd.halo = halo
    nd.haloMat = haloMat
    nd.haloRgb = haloRgb

    if nd.meta and nd.meta.tier >= 1 then
        nd.seep, nd.seepMat = MineFx.BuildSeepGlow(grp, Vector3(0, 0, 0), nd.r, nd.meta.glowRgb)
    end

    if isJade then
        cg:SetMaterial(JadeMat.BoulderMaterial(rough))
    else
        local rm = RockMat.Create({ scale = 8.0, bump = 0.25, rough = 0.58, sparkle = 1.6 })
        cg:SetMaterial(rm.opaque)
        local sp = Species.SPECIES[rough.species]
        local tipMat = Gfx.MatPBR(sp.tint, 0.05, 0.08)
        tipMat:SetShaderParameter("MatEmissiveColor", Variant(Color(sp.tint[1] * 0.16, sp.tint[2] * 0.16, sp.tint[3] * 0.16)))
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

local function computeExposure(pos, rad)
    local open = 0
    local tot = 20
    local R = rad * 1.25
    for i = 1, tot do
        local a = (i / tot) * PI * 2 * 2.618
        local b = math.acos(1 - (i - 0.5) / tot)
        local dx, dy, dz = sin(b) * cos(a), sin(b) * sin(a), -abs(cos(b))
        if S.field:Sample(pos.x + dx * R, pos.y + dy * R, pos.z + dz * R) <= 0 then
            open = open + 1
        end
    end
    return open / tot
end

local function openStoneProcess(r)
    if not r then return end
    if r.kind == "jade" then
        App.Goto("jadecut", { rough = r })
    else
        App.Goto("strip", { rough = r })
    end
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
        doneBtn:SetDisabled(#haul == 0)
    end
    if diveBtn then
        local nextFloor = S.floor + 1
        local canDive = S.crackFound or S.floorCollected >= 1 or S.floorHits >= 5
        local hasStam = S.crackFound or S.stamina >= 2
        diveBtn:SetText(S.crackFound and string.format("免费潜%d层", floor(nextFloor)) or string.format("下潜%d层", floor(nextFloor)))
        diveBtn:SetDisabled((not canDive) or (not hasStam) or S.collapsing or S.overlay:IsTransitioning())
    end
end

-- 顺序入囊队列（仅在溢出或放弃时提示，正常入囊不刷屏 Toast）
local function enqueueRoughs(list, idx, onAllDone)
    idx = idx or 1
    if not S or idx > #list then
        if onAllDone then onAllDone() end
        return
    end
    local rough = list[idx]
    local cols, rows = Config.BackpackGrid(Store.state)
    Store.state.haul = Store.state.haul or {}
    Pack.EnsurePacked(Store.state.haul, cols, rows)

    if Pack.TryAdd(Store.state.haul, cols, rows, rough) then
        Audio.Play("pop")
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        S.floorCollected = (S.floorCollected or 0) + 1
        Store.MarkDirty()
        refreshMineButtons()
        enqueueRoughs(list, idx + 1, onAllDone)
        return
    end

    Backpack.Open({
        mode = "overflow",
        pending = rough,
        onPlaced = function()
            if not S then return end
            S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
            S.floorCollected = (S.floorCollected or 0) + 1
            refreshMineButtons()
            enqueueRoughs(list, idx + 1, onAllDone)
        end,
        onReject = function()
            Kit.ShowToast("矿囊已满，放弃该石")
            enqueueRoughs(list, idx + 1, onAllDone)
        end,
        onChanged = refreshMineButtons,
    })
end

local function collectNodule(nd)
    if not S or nd.taken then return end
    local cols, rows = Config.BackpackGrid(Store.state)
    Store.state.haul = Store.state.haul or {}
    Pack.EnsurePacked(Store.state.haul, cols, rows)

    local function finishTake()
        nd.taken = true
        nd.node:SetEnabled(false)
        Audio.Play("pop")
        local rgb = nd.meta and nd.meta.glowRgb or { 1.0, 0.80, 0.44 }
        emitGemSparks(nd.pos, 16, rgb, { speed = 2.8, up = 0.6, life = 0.8 })
        if S.lightFx then S.lightFx:MiniGlint(nd.pos, rgb, 0.75) end
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        S.floorCollected = (S.floorCollected or 0) + 1
        Store.MarkDirty()
        refreshMineButtons()
    end

    if Pack.TryAdd(Store.state.haul, cols, rows, nd.rough) then
        finishTake()
        return
    end

    Backpack.Open({
        mode = "overflow",
        pending = nd.rough,
        onPlaced = function()
            if not S then return end
            nd.taken = true
            nd.node:SetEnabled(false)
            local rgb = nd.meta and nd.meta.glowRgb or { 1.0, 0.80, 0.44 }
            emitGemSparks(nd.pos, 16, rgb, { speed = 2.8, up = 0.6, life = 0.8 })
            if S.lightFx then S.lightFx:MiniGlint(nd.pos, rgb, 0.75) end
            S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
            S.floorCollected = (S.floorCollected or 0) + 1
            refreshMineButtons()
        end,
        onReject = function()
            Kit.ShowToast("未收入，暂留岩壁")
        end,
        onChanged = refreshMineButtons,
    })
end

local function refreshExposures(silent)
    if not S then return end
    for _, nd in ipairs(S.nodules) do
        if not nd.taken then
            nd.exp = computeExposure(nd.pos, nd.r)
            if nd.node then
                nd.node:SetEnabled(nd.starterPeek or nd.exp >= 0.04 or nd.found)
            end
            if nd.seep and nd.exp >= 0.06 and not nd.found then
                nd.seep:SetEnabled(true)
            end
            if not nd.found and nd.exp >= 0.32 then
                nd.found = true
                if nd.seep then nd.seep:SetEnabled(false) end
                if nd.halo then nd.halo:SetEnabled(true) end
                local meta = nd.meta or { tier = 0, glowRgb = { 0.90, 0.79, 0.58 } }
                if not silent then
                    if meta.tier >= 2 then
                        Audio.Play("reveal")
                        Audio.Play("stamp", 0.65)
                        S.hitstop = 0.12
                        S.zoomKick = 0.42
                        emitGemSparks(nd.pos, 24, meta.glowRgb, { speed = 3.2, up = 0.85, life = 0.9 })
                        if S.lightFx then S.lightFx:Burst(nd.pos, meta.glowRgb, true) end
                        S.overlay:TriggerBanner(meta.seal, meta.title, meta.sub, meta.glowRgb, true)
                    elseif meta.tier == 1 then
                        Audio.Play("reveal", 0.85)
                        emitGemSparks(nd.pos, 14, meta.glowRgb, { speed = 2.6, up = 0.6, life = 0.7 })
                        if S.lightFx then S.lightFx:Burst(nd.pos, meta.glowRgb, false) end
                    else
                        Audio.Play("sparkle")
                        if S.lightFx then S.lightFx:MiniGlint(nd.pos, meta.glowRgb, 0.72) end
                    end
                end
            end
        end
    end

    for _, sp in ipairs(S.specials) do
        if not sp.taken then
            sp.exp = computeExposure(sp.pos, sp.r)
            if sp.node then
                sp.node:SetEnabled(sp.exp >= 0.04 or sp.found)
            end
            if sp.seep and sp.exp >= 0.06 and not sp.found then
                sp.seep:SetEnabled(true)
            end
            if not sp.found and sp.exp >= 0.28 then
                sp.found = true
                if sp.seep then sp.seep:SetEnabled(false) end
                if sp.halo then sp.halo:SetEnabled(true) end
                if not silent then
                    if sp.kind == "geode" then
                        Audio.Play("reveal")
                        if S.lightFx then S.lightFx:Burst(sp.pos, sp.glowRgb, true) end
                    elseif sp.kind == "crack" then
                        S.crackFound = true
                        Audio.Play("sparkle")
                        if S.lightFx then S.lightFx:MiniGlint(sp.pos, sp.glowRgb, 0.85) end
                    else
                        Audio.Play("sparkle")
                        if S.lightFx then S.lightFx:MiniGlint(sp.pos, sp.glowRgb, 0.75) end
                    end
                elseif sp.kind == "crack" then
                    S.crackFound = true
                end
            end
        end
    end
end

local buildFloor

local function descendNextFloor(free)
    if not S or S.collapsing or S.overlay:IsTransitioning() then return end
    if not free then
        if S.stamina < 2 then
            S.hintMain = "体力不足"
            S.hintWarn = true
            return
        end
        S.stamina = S.stamina - 2
    end
    local nextFloor = S.floor + 1
    local nextSt = MineData.GetStratum(nextFloor)
    Audio.Play("whoosh", 0.85)
    Audio.Play("crumble", 0.5)
    S.overlay:StartDescent(nextFloor, nextSt.name, function()
        if not S then return end
        S.floor = nextFloor
        if Store.state.stats then
            Store.state.stats.deepestFloor = max(Store.state.stats.deepestFloor or 1, nextFloor)
            Store.MarkDirty()
        end
        buildFloor(nextFloor)
    end)
    refreshMineButtons()
end

local function collectSpecial(sp)
    if not S or sp.taken then return end
    sp.taken = true
    sp.node:SetEnabled(false)

    if sp.kind == "supply" then
        local cap = S.maxStamina + 8
        S.stamina = min(cap, S.stamina + 8)
        Audio.Play("sparkle", 0.95)
        emitGemSparks(sp.pos, 16, sp.glowRgb, { speed = 2.5, up = 0.7, life = 0.7 })
        if S.lightFx then S.lightFx:Burst(sp.pos, { 0.95, 0.72, 0.30 }, false) end
        S.overlay:SpawnFloat(sp.pos, "+8 体力", C.jade, 1.0)
        S.hintMain = ""
        S.hintWarn = false
    elseif sp.kind == "gold" then
        local amt = sp.goldAmt or 90
        Store.state.money = floor((Store.state.money or 0) + amt)
        S.goldEarned = (S.goldEarned or 0) + amt
        Store.MarkDirty()
        Kit.RefreshChrome()
        Audio.Play("coin", 0.95)
        emitGemSparks(sp.pos, 20, sp.glowRgb, { speed = 2.9, up = 0.8, life = 0.8 })
        if S.lightFx then S.lightFx:Burst(sp.pos, { 1.0, 0.82, 0.32 }, false) end
        S.overlay:SpawnFloat(sp.pos, string.format("+%d 金", floor(amt)), C.gold, 1.05)
    elseif sp.kind == "blast" then
        Audio.Play("crumble", 0.95)
        Audio.Play("crack", 0.85)
        S.shake = 0.28
        S.zoomKick = 0.36
        S.field:Carve(sp.pos.x, sp.pos.y, sp.pos.z - 0.1, 1.48, 1.25, (S.carveSeed % 89))
        S.carveSeed = S.carveSeed + 1
        S.field:RebuildDirty(18)
        S.debris:Burst(sp.pos, 24, { speed = 3.6, up = 2.8, dir = Vector3(0, 0, -1) })
        S.dust:Emit(sp.pos, 18, { speed = 1.6, up = 0.4, life = 1.8 })
        emitGemSparks(sp.pos, 24, sp.glowRgb, { speed = 3.6, up = 0.9, life = 0.85 })
        if S.lightFx then S.lightFx:Burst(sp.pos, { 1.0, 0.42, 0.16 }, true) end
        refreshExposures(false)
    elseif sp.kind == "geode" then
        Audio.Play("crack", 0.95)
        Audio.Play("reveal", 0.95)
        Audio.Play("coin", 0.85)
        S.hitstop = 0.14
        S.zoomKick = 0.50
        S.shake = 0.24
        S.geodesOpened = (S.geodesOpened or 0) + 1
        if Store.state.stats then
            Store.state.stats.geodes = (Store.state.stats.geodes or 0) + 1
        end
        S.field:Carve(sp.pos.x, sp.pos.y, sp.pos.z - 0.1, 1.15, 1.15, (S.carveSeed % 89))
        S.carveSeed = S.carveSeed + 1
        S.field:RebuildDirty(14)
        emitGemSparks(sp.pos, 32, sp.glowRgb, { speed = 3.8, up = 0.95, life = 0.95 })
        if S.lightFx then S.lightFx:Burst(sp.pos, sp.glowRgb, true) end

        local bonusGold = floor((S.stratum.goldMin + S.stratum.goldMax) * 0.75)
        Store.state.money = floor((Store.state.money or 0) + bonusGold)
        S.goldEarned = (S.goldEarned or 0) + bonusGold
        Store.MarkDirty()
        Kit.RefreshChrome()

        local rb = Config.MineRareBonus(Store.state)
        local gSeed = (os.time() * 43 + S.floor * 311 + S.geodesOpened * 197 + math.random(1, 999)) % 99999
        local r1 = MineData.MakeFloorRough(gSeed + 11, S.floor + 1, rb, { minTier = 1 })
        local r2 = MineData.MakeFloorRough(gSeed + 79, S.floor + 1, rb, { minTier = (S.floor >= 3 and 2 or 1) })
        S.overlay:TriggerBanner("爆", "晶洞爆宝", string.format("珍料×2 · +%d金", floor(bonusGold)), sp.glowRgb, true)
        S.overlay:SpawnFloat(sp.pos, string.format("+%d 金", floor(bonusGold)), C.gold, 1.1)
        refreshExposures(true)
        enqueueRoughs({ r1, r2 }, 1)
    elseif sp.kind == "crack" then
        descendNextFloor(true)
        return
    end
    refreshMineButtons()
end

local function flushTripStats()
    if not S then return end
    if (S.hauledThisTrip or 0) > 0 then
        Store.state.trips = (Store.state.trips or 0) + 1
        Store.state.stats.mined = (Store.state.stats.mined or 0) + S.hauledThisTrip
        S.hauledThisTrip = 0
        Store.MarkDirty()
        Store.Flush()
    end
end

local function openChooseModal()
    flushTripStats()
    Backpack.Open({
        mode = "choose",
        onOpenStone = openStoneProcess,
        onCabinet = function() App.Goto("home", {}) end,
        onChanged = refreshMineButtons,
    })
end

---@param wPos Vector3
---@param wNorm Vector3
local function strikeAt(wPos, wNorm)
    if S.collapsing or S.overlay:IsTransitioning() then return end
    if S.stamina <= 0 then
        S.hintMain = "镐力已尽"
        S.hintWarn = true
        return
    end

    S.stamina = S.stamina - 1
    S.floorHits = S.floorHits + 1

    local isCrit = math.random() < 0.15
    local radius = isCrit and 0.94 or (0.60 + math.random() * 0.12)
    local strength = isCrit and 1.25 or 1.0
    local c = wPos - wNorm * 0.14
    local removed = S.field:Carve(c.x, c.y, c.z, radius, strength, (S.carveSeed % 89))
    S.carveSeed = S.carveSeed + 1
    S.field:RebuildDirty(14)

    S.lampTarget = wPos
    Audio.Play(isCrit and "crack" or "pick")
    S.shake = isCrit and 0.22 or 0.12
    if isCrit then
        S.zoomKick = 0.22
        if S.lightFx then S.lightFx:Flash(wPos, { 1.0, 0.78, 0.40 }, 4.5, 3.6, 0.25) end
    end
    S.debris:Burst(wPos + wNorm * 0.1, (isCrit and 12 or 6) + min(8, floor(removed * 0.6)), { speed = isCrit and 3.3 or 2.6, up = 2.4, dir = wNorm })
    S.dust:Emit(wPos + wNorm * 0.15, isCrit and 16 or 10, { speed = 0.9, up = 0.25, life = 1.6, dir = wNorm })

    -- 靠近宝物只给金属回响 + 宝石星芒闪点，不飘廉价文字
    local nearRgb = nil
    for _, nd in ipairs(S.nodules) do
        if not nd.taken and (wPos - nd.pos):Length() < nd.r + 0.52 then
            nearRgb = nd.meta and nd.meta.glowRgb or { 1.0, 0.78, 0.44 }
            break
        end
    end
    if not nearRgb then
        for _, sp in ipairs(S.specials) do
            if not sp.taken and (wPos - sp.pos):Length() < sp.r + 0.52 then
                nearRgb = sp.glowRgb
                break
            end
        end
    end
    if nearRgb then
        Audio.Play("tink")
        emitGemSparks(wPos, 14, nearRgb, { speed = 3.4, up = 0.4, life = 0.48, dir = wNorm })
        if S.lightFx then S.lightFx:MiniGlint(wPos, nearRgb, 0.58) end
    end

    refreshExposures(false)

    -- 第 3 层起岩壁稳固度消耗，归零安全携宝撤离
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
            S.overlay:TriggerBanner("撤", "岩层塌方 · 安全脱身", "所获珍料已保入行囊", { 0.94, 0.46, 0.36 }, true)
            refreshMineButtons()
            return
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
end

buildFloor = function(floorNum)
    if not S then return end
    if S.field then S.field:Destroy(); S.field = nil end
    if S.floorRoot then S.floorRoot:Remove(); S.floorRoot = nil end

    S.floor = floorNum
    S.stratum = MineData.GetStratum(floorNum)
    S.stability = 100
    S.floorHits = 0
    S.floorCollected = 0
    S.crackFound = false
    S.collapsing = false
    S.collapseTimer = 0
    S.nodules = {}
    S.specials = {}
    S.floorRoot = S.root:CreateChild("Floor" .. tostring(floorNum))
    S.seed = (S.baseSeed + floorNum * 313) % 1000

    local st = S.stratum
    Gfx.SetBgColor(st.bgColor[1], st.bgColor[2], st.bgColor[3])
    if S.headLight then
        S.headLight.color = Color(st.lampColor[1], st.lampColor[2], st.lampColor[3])
    end
    if Gfx.rimLight then
        Gfx.rimLight.color = Color(st.rimColor[1], st.rimColor[2], st.rimColor[3])
    end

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
            local pos = Vector3(x, y, min(1.02, surfZ(x, y) + r + depth))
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
            local pos = Vector3(x, y, min(1.02, surfZ(x, y) + r + depthMin))
            placed[#placed + 1] = { pos = pos, r = r }
            return pos
        end
        return nil
    end

    local rareBonus = Config.MineRareBonus(Store.state)
    for i = 1, 5 do
        local r = 0.36 + math.random() * 0.11
        local pos
        if floorNum == 1 and i == 1 then
            pos = tryPlace(-0.55, 0.55, -0.2, 0.8, r, 0.02, 0.04, 0.35)
        else
            pos = tryPlace(-1.25, 1.25, -2.0, 2.0, r, 0.22, 0.56, 0.34)
        end
        if pos then
            local rs = ((S.baseSeed * 31 + floorNum * 1301 + i * 7919) % 99991) + 1
            local rough = MineData.MakeFloorRough(rs, floorNum, rareBonus)
            local nr = Pack.NoduleRadius(rough)
            local meta = MineData.ClassifyRough(rough)
            S.nodules[#S.nodules + 1] = {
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

    local function addSpecial(kind, rad, pos, extra)
        if not pos then return end
        local built
        local seedVal = (S.baseSeed + floorNum * 173 + #S.specials * 59)
        if kind == "supply" then
            built = MineFx.BuildSupplyFlask(S.floorRoot, pos, seedVal)
        elseif kind == "gold" then
            built = MineFx.BuildGoldNugget(S.floorRoot, pos, seedVal)
        elseif kind == "blast" then
            built = MineFx.BuildBlastCrystal(S.floorRoot, pos, seedVal)
        elseif kind == "geode" then
            built = MineFx.BuildGeodeCluster(S.floorRoot, pos, extra.glowRgb, seedVal)
        elseif kind == "crack" then
            built = MineFx.BuildDescentCrack(S.floorRoot, pos)
        end
        if not built then return end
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
            exp = 0,
            found = false,
            taken = false,
        }
        S.specials[#S.specials + 1] = sp
    end

    addSpecial("supply", 0.30, tryPlace(-1.2, 1.2, -1.6, 1.8, 0.30, 0.22, 0.42, 0.24, true), {})
    local goldCount = (floorNum >= 4 and math.random() < 0.5) and 2 or 1
    for gi = 1, goldCount do
        local gAmt = math.random(st.goldMin, st.goldMax)
        addSpecial("gold", 0.28, tryPlace(-1.25, 1.25, -1.9, 1.9, 0.28, 0.24, 0.46, 0.24, gi == 1), { goldAmt = gAmt })
    end
    local spawnGeode = math.random() < st.geodeChance or (floorNum >= 3 and not S.seenGeodeYet)
    if spawnGeode then
        S.seenGeodeYet = true
        local gPos = tryPlace(-1.05, 1.05, -1.3, 1.5, 0.44, 0.28, 0.54, 0.26, true)
        if gPos then
            local gSample = MineData.MakeFloorRough(S.baseSeed + floorNum * 991, floorNum + 1, rareBonus, { minTier = 2 })
            addSpecial("geode", 0.44, gPos, { glowRgb = MineData.RoughGlowRgb(gSample) })
        end
    end
    if math.random() < 0.45 then
        addSpecial("blast", 0.30, tryPlace(-1.15, 1.15, -1.5, 1.5, 0.30, 0.22, 0.40, 0.24, false), {})
    end
    local cX = (math.random() < 0.5 and -1 or 1) * (0.45 + math.random() * 0.65)
    addSpecial("crack", 0.36, tryPlace(cX - 0.35, cX + 0.35, -2.0, -0.7, 0.36, 0.20, 0.36, 0.22, true), {})

    local veinSources = {}
    for _, nd in ipairs(S.nodules) do
        if nd.meta and nd.meta.tier >= 1 then
            veinSources[#veinSources + 1] = { pos = nd.pos, r2 = (nd.r * 2.1) ^ 2 }
        end
    end
    for _, sp in ipairs(S.specials) do
        if sp.kind == "geode" or sp.kind == "gold" then
            veinSources[#veinSources + 1] = { pos = sp.pos, r2 = (sp.r * 2.0) ^ 2 }
        end
    end

    local field = Field.new(32, 44, 18, 0.19, -2.95, -4.08, -1.45)
    field:Fill(function(x, y, z)
        local d = (z - surfZ(x, y)) * 2.0 + 0.28 * Field.Fbm(x * 0.9, y * 0.9, z * 0.9, 3, S.seed)
        if y < -3.05 then
            d = min(d, (-3.05 - y) * 2.0 + (z - (surfZ(x, y) - 0.8)))
        end
        for _, nd in ipairs(S.nodules) do
            local dist = (Vector3(x, y, z) - nd.pos):Length()
            if dist < nd.r * 1.5 then
                d = min(d, (dist - nd.r * 1.02) * 3.0)
            end
        end
        for _, sp in ipairs(S.specials) do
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
            local v = Field.Fbm(x * 0.3 + 3.1, y * 0.3, z * 0.3, 3, S.seed + 5)
            if abs(v) < 0.018 then mv = 1
            elseif Field.Fbm(x * 0.5, y * 0.5, z * 0.5, 2, S.seed + 8) > 0.35 then mv = 2
            elseif sin(y * 1.1 + Field.Fbm(x * 0.3, y * 0.3, z * 0.3, 2, S.seed) * 3) > 0.88 then mv = 3
            end
        end
        return d, mv, 0.82
    end)

    local wallMat = RockMat.Create({ scale = 3.4, bump = 0.52, rough = 0.78, wetDarken = 0.52, sparkle = 0.55 })
    local wColors = st.wallColors
    field:Attach(S.floorRoot, wallMat.opaque, function(x, y, z, mid)
        local c = wColors[mid] or wColors[0]
        local k = 0.82 + 0.28 * Field.VNoise(x * 2.1, y * 2.1, z * 2.1, 4)
        local dark = y < -3.0 and 0.6 or 1.0
        return c[1] * k * dark, c[2] * k * dark, c[3] * k * dark
    end, function() return 0.85 end, 0.80, nil, false)
    S.field = field

    for _, nd in ipairs(S.nodules) do
        nd.node = buildNoduleMesh(S.floorRoot, nd)
    end
    refreshExposures(true)

    S.hintMain = ""
    S.hintWarn = false
    refreshMineButtons()
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function()
            flushTripStats()
            App.Goto("home", {})
        end,
    }

    bagBtn = Kit.Btn {
        text = "矿囊 0/16",
        variant = "gold",
        width = 92,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = function()
            Backpack.Open({
                mode = "mine",
                onChanged = refreshMineButtons,
            })
        end,
    }

    diveBtn = Kit.Btn {
        text = "下潜2层",
        variant = "jade",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 13,
        disabled = true,
        onClick = function()
            descendNextFloor(S and S.crackFound)
        end,
    }

    doneBtn = Kit.Btn {
        text = "收工开石",
        variant = "primary",
        width = 102,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 13,
        disabled = true,
        onClick = openChooseModal,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            if nvgRadialGradient and nvgFillPaint then
                local pnt = nvgRadialGradient(vg, w * 0.5, h * 0.48, min(w, h) * 0.32, max(w, h) * 0.72, nvgRGBA(0, 0, 0, 0), nvgRGBA(4, 3, 3, 175))
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, h)
                nvgFillPaint(vg, pnt)
                nvgFill(vg)
            end

            -- 顶部地层与体力铭牌
            local pw = min(w - 28, 266)
            Draw.PlaqueBox(vg, w * 0.5 - pw * 0.5, 54, pw, 66, 10)
            local stName = S.stratum and S.stratum.name or "浅岩砾层"
            local hasStab = (S.stratum and (S.stratum.stabDrain or 0) > 0)
            if hasStab then
                Draw.TextFit(vg, w * 0.5 - pw * 0.5 + 14, 70, string.format("第%d层 · %s", floor(S.floor), stName), pw - 92, 13, C.paper, "l", "m", "serif", "bold", 1.0)
                local stabCol = S.stability <= 30 and C.danger or (S.stability <= 60 and C.warn or C.jade)
                Draw.Text(vg, w * 0.5 + pw * 0.5 - 14, 70, string.format("稳固%d%%", floor(S.stability)), 11.5, stabCol, "r", "m", "sans", "bold")
            else
                Draw.TextFit(vg, w * 0.5, 70, string.format("第%d层 · %s", floor(S.floor), stName), pw - 24, 13, C.paper, "c", "m", "serif", "bold", 1.2)
            end

            local bw = pw - 42
            local bx = (w - bw) * 0.5
            local frac = max(0, min(1, S.stamina / max(1, S.maxStamina)))
            Draw.RoundRect(vg, bx, 84, bw, 10, 5, nvgRGBA(18, 14, 12, 220), nvgRGBA(201, 166, 107, 90), 1)
            if frac > 0.01 then
                Draw.RoundRect(vg, bx + 1, 85, max(6, (bw - 2) * frac), 8, 4, Theme.Nvg(frac < 0.25 and C.danger or (S.stamina > S.maxStamina and C.jade or C.gold), 230))
            end

            if S.goldEarned > 0 then
                Draw.Text(vg, bx, 106, string.format("体力 %d/%d", floor(S.stamina), floor(S.maxStamina)), 11.5, C.text2, "l", "m", "sans", "bold")
                Draw.Text(vg, bx + bw, 106, string.format("金 +%d", floor(S.goldEarned)), 11.5, C.gold, "r", "m", "sans", "bold")
            else
                Draw.Text(vg, w * 0.5, 106, string.format("体力 %d / %d", floor(S.stamina), floor(S.maxStamina)), 11.5, C.text2, "c", "m", "sans", "bold")
            end

            -- 仅在危急状态显示 4 字短警报，平时底部保持干净留白
            if S.hintMain and S.hintMain ~= "" then
                Draw.Hint(vg, w * 0.5, h - 146, S.hintMain, nil, S.hintWarn, 1.0)
            end

            local cols, rows = Config.BackpackGrid(Store.state)
            local haul = Store.state.haul or {}
            local cs = min(9, floor(46 / rows))
            local gw, gh = cols * cs, rows * cs
            local gx0 = floor(w * 0.5 - gw * 0.5)
            local gy0 = h - 78 - gh - 6
            S.miniBagRect = { x = gx0 - 6, y = gy0 - 4, w = gw + 12, h = gh + 8 }
            Draw.RoundRect(vg, gx0 - 5, gy0 - 4, gw + 10, gh + 8, 6, nvgRGBA(20, 15, 12, 215), nvgRGBA(168, 134, 86, 110), 1)
            for r = 0, rows - 1 do
                for c = 0, cols - 1 do
                    local occ = Pack.ItemAtCell(haul, c, r) ~= nil
                    Draw.RoundRect(
                        vg,
                        gx0 + c * cs + 1,
                        gy0 + r * cs + 1,
                        cs - 2,
                        cs - 2,
                        1.5,
                        occ and Theme.Nvg(C.gold, 220) or nvgRGBA(45, 36, 30, 180)
                    )
                end
            end

            if S.overlay then
                S.overlay:Draw(vg, w, h)
            end
        end,
        onDown = function(x, y)
            if not S then return end
            S.downP = { x = x, y = y }
        end,
        onUp = function(x, y, w, h)
            if not S or not S.downP or S.collapsing or S.overlay:IsTransitioning() then return end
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
            local bestPick, bestType, bestDist = nil, nil, 1e9
            local function checkTarget(item, kind, expMin)
                if not item.taken and item.exp >= expMin then
                    local oc = item.pos - ray.origin
                    local proj = oc:DotProduct(ray.direction)
                    if proj > 0 then
                        local closest = ray.origin + ray.direction * proj
                        if (closest - item.pos):Length() <= item.r * 1.42 and proj < bestDist then
                            bestPick, bestType, bestDist = item, kind, proj
                        end
                    end
                end
            end
            for _, sp in ipairs(S.specials) do checkTarget(sp, "special", 0.28) end
            for _, nd in ipairs(S.nodules) do checkTarget(nd, "nodule", 0.30) end

            if bestPick and (not hitW or bestDist <= hitW.dist + 0.18) then
                if bestType == "special" then
                    collectSpecial(bestPick)
                else
                    collectNodule(bestPick)
                end
                return
            end
            if hitW then
                strikeAt(hitW.worldPos, hitW.worldNormal)
            end
        end,
    }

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
                gap = 6,
                children = { bagBtn, diveBtn, doneBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter()
    local root = Gfx.scene:CreateChild("MineStage")
    local baseSeed = (os.time() * 97 + math.random(1, 999)) % 99999
    local maxStam = Config.MineStamina(Store.state)
    local cols, rows = Config.BackpackGrid(Store.state)
    Store.state.haul = Store.state.haul or {}
    Pack.EnsurePacked(Store.state.haul, cols, rows)

    S = {
        root = root,
        floorRoot = nil,
        baseSeed = baseSeed,
        seed = baseSeed % 1000,
        carveSeed = 1,
        floor = 1,
        stratum = MineData.GetStratum(1),
        stability = 100,
        floorHits = 0,
        floorCollected = 0,
        crackFound = false,
        seenGeodeYet = false,
        geodesOpened = 0,
        goldEarned = 0,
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
        glintTimer = 1.2,
        t = 0,
        lampTarget = Vector3(0, 0, -0.5),
        lampNow = Vector3(0, 0.3, -0.5),
        hintMain = "",
        hintWarn = false,
        overlay = MineFx.NewOverlay(),
        lightFx = MineFx.NewLightFx(root),
    }

    Gfx.SetBloom(0.45, 1.20, 4.0)
    if Gfx.zone then
        Gfx.zone.ambientColor = Color(0.032, 0.036, 0.046)
        Gfx.zone.fogStart = 10
        Gfx.zone.fogEnd = 24
    end
    if Gfx.cameraNode and Gfx.camera then
        Gfx.cameraNode.position = Vector3(0, 0.1, -9.2)
        Gfx.cameraNode:LookAt(Vector3(0, -0.1, 0))
        Gfx.camera.fov = 48.0
    end
    if Gfx.keyLight then Gfx.keyLight.brightness = 0.04 end
    if Gfx.rimNode and Gfx.rimLight then
        Gfx.rimNode.position = Vector3(-3.0, -2.0, -5.0)
        Gfx.rimNode:LookAt(Vector3(0, 0, 0))
        Gfx.rimLight.brightness = 0.30
    end

    local headNode = root:CreateChild("Headlamp")
    headNode.position = Vector3(2.4, 3.4, -8.5)
    headNode:LookAt(S.lampNow)
    local headLight = headNode:CreateComponent("Light")
    headLight.lightType = LIGHT_SPOT
    headLight.color = Color(1.0, 0.94, 0.84)
    headLight.brightness = 4.6
    headLight.range = 24.0
    headLight.fov = 44.0
    headLight.castShadows = false
    S.headNode = headNode
    S.headLight = headLight

    local woodMat = Gfx.MatTex(Tex.Wood("#3a2617"), 0.86, 0.0)
    makeBoxBeam(root, 0.42, 7.6, 0.44, Vector3(-1.85, -0.1, -1.65), -2.2, woodMat)
    makeBoxBeam(root, 0.42, 7.6, 0.44, Vector3(1.85, -0.1, -1.65), 2.2, woodMat)
    makeBoxBeam(root, 4.35, 0.46, 0.52, Vector3(0, 3.15, -1.65), -1.2, woodMat)

    local ln = root:CreateChild("Lantern")
    ln.position = Vector3(-1.24, 1.95, -1.95)
    local ll = ln:CreateComponent("Light")
    ll.lightType = LIGHT_POINT
    ll.color = Color(1.0, 0.68, 0.34)
    ll.brightness = 4.2
    ll.range = 9.5
    S.lantern = ll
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

    S.debris = Fx.Debris.new(root, { max = 44, size = 0.075, floorY = -3.1, color = { 0.48, 0.42, 0.37 } })
    S.dust = Fx.Puffs.new(root, { max = 80, size = 0.65, color = { 0.62, 0.56, 0.48 }, opacity = 0.32, drag = 1.4, gravity = -0.04 })
    S.sparks = Fx.Puffs.new(root, { max = 48, size = 0.16, color = { 1.0, 0.76, 0.46 }, additive = true, opacity = 0.95, drag = 2.4, gravity = 3.5 })
    S.gemSparks = Fx.Puffs.new(root, { max = 48, size = 0.20, color = { 1.0, 1.0, 1.0 }, additive = true, opacity = 0.98, drag = 2.1, gravity = 2.6 })
    S.motes = Fx.Puffs.new(root, { max = 28, size = 0.09, color = { 0.92, 0.79, 0.62 }, additive = true, opacity = 0.28, drag = 0.2, gravity = -0.01 })

    buildFloor(1)
    Audio.Loop("cave", 0.25)
    Kit.SetToastY(194)
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if S.hitstop > 0 then
        S.hitstop = max(0, S.hitstop - dt)
        if S.overlay then S.overlay:Update(dt) end
        if S.lightFx then S.lightFx:Update(dt) end
        S.gemSparks:Update(dt)
        return
    end

    S.t = S.t + dt
    if S.overlay then S.overlay:Update(dt) end
    if S.lightFx then S.lightFx:Update(dt) end

    if S.collapsing then
        S.collapseTimer = S.collapseTimer - dt
        if S.collapseTimer <= 0 then
            S.collapsing = false
            openChooseModal()
            return
        end
    end

    if S.headNode then
        S.lampNow = S.lampNow:Lerp(S.lampTarget, 1 - math.exp(-dt * 4))
        S.headNode:LookAt(S.lampNow)
    end
    if S.lantern then
        S.lantern.brightness = 4.0 + sin(S.t * 11) * 0.32 + (math.random() - 0.5) * 0.35
    end

    -- 已露出珍品/奇遇每隔 1.2~2.4s 触发一次极克制晶芒闪点
    S.glintTimer = (S.glintTimer or 1.5) - dt
    if S.glintTimer <= 0 then
        S.glintTimer = 1.2 + math.random() * 1.2
        local cands = {}
        for _, nd in ipairs(S.nodules) do
            if not nd.taken and nd.found and nd.meta and nd.meta.tier >= 1 then
                cands[#cands + 1] = { pos = nd.pos, rgb = nd.meta.glowRgb }
            end
        end
        for _, sp in ipairs(S.specials) do
            if not sp.taken and sp.found and (sp.kind == "gold" or sp.kind == "geode") then
                cands[#cands + 1] = { pos = sp.pos, rgb = sp.glowRgb }
            end
        end
        if #cands > 0 and S.lightFx then
            local pick = cands[math.random(1, #cands)]
            S.lightFx:MiniGlint(pick.pos, pick.rgb, 0.62)
        end
    end

    local function updateGlow(list)
        for _, it in ipairs(list) do
            if not it.taken then
                local rgb = it.haloRgb or it.glowRgb or { 0.90, 0.79, 0.58 }
                if it.found and it.haloMat then
                    local pulse = 0.14 + 0.10 * sin(S.t * 3.8 + it.pos.x)
                    it.haloMat:SetShaderParameter("MatDiffColor", Variant(Color(rgb[1], rgb[2], rgb[3], pulse)))
                    it.haloMat:SetShaderParameter("MatEmissiveColor", Variant(Color(rgb[1] * pulse * 0.55, rgb[2] * pulse * 0.55, rgb[3] * pulse * 0.55)))
                elseif not it.found and it.seep and it.seep:IsEnabled() and it.seepMat then
                    local sp = 0.08 + 0.08 * sin(S.t * 4.5 + it.pos.y)
                    local boost = 0.50 + min(1.0, (it.exp or 0) * 3.0) * 0.60
                    it.seepMat:SetShaderParameter("MatDiffColor", Variant(Color(rgb[1], rgb[2], rgb[3], sp * boost)))
                    it.seepMat:SetShaderParameter("MatEmissiveColor", Variant(Color(rgb[1] * sp * 0.85, rgb[2] * sp * 0.85, rgb[3] * sp * 0.85)))
                end
            end
        end
    end
    updateGlow(S.nodules)
    updateGlow(S.specials)

    if S.motes then
        if math.random() < dt * 3.0 then
            S.motes:Emit(Vector3((math.random() - 0.5) * 3.2, (math.random() - 0.5) * 4.2, -1.8 - math.random() * 2.5), 1, { speed = 0.06, up = 0.03, life = 3.8 })
        end
        S.motes:Update(dt)
    end

    S.zoomKick = max(0, S.zoomKick - dt * 1.6)
    local zCam = -9.2 + S.zoomKick * 0.52
    if S.shake > 0 then
        S.shake = max(0, S.shake - dt)
        local k = S.shake * 0.35
        Gfx.cameraNode.position = Vector3(sin(S.t * 80) * k * 0.3, 0.1 + cos(S.t * 72) * k * 0.3, zCam)
    else
        Gfx.cameraNode.position = Vector3(sin(S.t * 0.35) * 0.04, 0.1 + sin(S.t * 0.22) * 0.03, zCam)
    end
    Gfx.cameraNode:LookAt(Vector3(0, -0.1, 0))
    if math.random() < dt * 0.22 then Audio.Play("drip", 0.35) end
    S.debris:Update(dt)
    S.dust:Update(dt)
    S.sparks:Update(dt)
    S.gemSparks:Update(dt)
end

function M.Exit()
    Kit.SetToastY(98)
    Audio.Loop("cave", 0)
    if Gfx.keyLight then Gfx.keyLight.brightness = 1.6 end
    if Gfx.rimLight then
        Gfx.rimLight.brightness = 0.85
        Gfx.rimLight.color = Color(0.80, 0.86, 1.0)
    end
    Gfx.SetBloom(0.42, 1.25, 3.8)
    if S then
        if S.field then S.field:Destroy() end
        if S.lightFx then S.lightFx:Destroy() end
        if S.debris then S.debris:Destroy() end
        if S.dust then S.dust:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.gemSparks then S.gemSparks:Destroy() end
        if S.motes then S.motes:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M.GetState()
    return S
end

function M.DebugStrike(wPos, wNorm)
    if S and wPos then strikeAt(wPos, wNorm or Vector3(0, 0, -1)) end
end

function M.DebugCollectSpecial(sp)
    if S and sp then collectSpecial(sp) end
end

function M.DebugCollectNodule(nd)
    if S and nd then collectNodule(nd) end
end

function M.DebugDive(free)
    descendNextFloor(free)
end

return M
