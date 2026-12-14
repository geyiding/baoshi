-- 下矿采石：体素矿壁 + 木支护门框 + 矿灯晃影 + 5枚矿瘤/晶尖 + 凿壁震碎收集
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
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, abs, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.abs, math.sqrt, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, doneBtn, bagBtn

local function ridge(x, y, s)
    return 1.0 - abs(Field.Fbm(x, y, 0.5, 3, s)) * 2.0
end

local function surfZ(x, y)
    -- +Z 朝里（远离相机），-Z 朝相机；岩壁在 z >= surfZ 时为实心
    local z = -0.45 * Field.Fbm(x * 0.24, y * 0.24, 0.5, 3, 3)
    z = z - 0.24 * ridge(x * 0.55, y * 0.55, 5)
    local layer = y * 0.65 + 0.88 * Field.Fbm(x * 0.26, y * 0.26, 1.5, 2, 7)
    local f = layer - floor(layer)
    z = z - (0.28 * (f ^ 3) - 0.12)
    z = z - 0.10 * Field.Fbm(x * 1.4, y * 1.4, 2.5, 2, 9)
    -- 两侧与顶部向相机包拢，形成坑道纵深
    local side = max(0, min(1, (abs(x) - 1.35) / 1.4)) ^ 1.5
    local top = max(0, min(1, (y - 2.35) / 1.4)) ^ 1.5
    z = z - 1.05 * side - 0.85 * top
    return max(-1.30, min(0.90, z))
end

local WALL_COLORS = {
    [0] = { 0.27, 0.23, 0.20 },
    [1] = { 0.55, 0.52, 0.47 }, -- 石英脉
    [2] = { 0.39, 0.26, 0.17 }, -- 铁锈染
    [3] = { 0.14, 0.125, 0.12 }, -- 暗岩层
}

-- 生成简化多面体矿瘤（翡翠圆砾 / 宝石皮壳 + 露尖晶粒）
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
            local sx = dx * sh.ax * baseR * k
            local sy = dy * sh.ay * baseR * k
            local sz = dz * sh.az * baseR * k
            verts[i][j] = Vector3(sx, sy, sz)
        end
    end

    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local colC = isJade and Color(1.0, 1.0, 1.0, 0.0) or Color(col[1], col[2], col[3], 1.0)
    for i = 0, segV - 1 do
        for j = 0, segU - 1 do
            local p00 = verts[i][j]
            local p10 = verts[i + 1][j]
            local p01 = verts[i][j + 1]
            local p11 = verts[i + 1][j + 1]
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
    local haloMat = Gfx.MatAlpha(isJade and { 0.65, 0.88, 0.69 } or { 0.90, 0.79, 0.58 }, 0.0, 1.0)
    haloMat:SetShaderParameter("MatEmissiveColor", Variant(Color(0, 0, 0)))
    local halo = grp:CreateChild("Halo")
    halo.scale = Vector3(sh.ax * 0.49, sh.ay * 0.49, sh.az * 0.49)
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

    if isJade then
        local bm = JadeMat.BoulderMaterial(rough)
        cg:SetMaterial(bm)
    else
        local rm = RockMat.Create({ scale = 8.0, bump = 0.25, rough = 0.58, sparkle = 1.6 })
        cg:SetMaterial(rm.opaque)
        -- 嵌生在矿瘤外皮上的六方晶柱簇（局部 +Y 严格沿径向朝外生长）
        local sp = Species.SPECIES[rough.species]
        local tipMat = Gfx.MatPBR(sp.tint, 0.08, 0.06)
        tipMat:SetShaderParameter("MatEmissiveColor", Variant(Color(sp.tint[1] * 0.24, sp.tint[2] * 0.24, sp.tint[3] * 0.24)))
        local cnt = 3 + (rough.seed % 3)
        for k = 1, cnt do
            local tip = grp:CreateChild("Tip" .. k)
            local tx = sin(k * 2.4 + rough.seed) * 0.68
            local ty = cos(k * 1.7 + rough.seed * 0.13) * 0.58
            if sh.notch and tx > 0.1 and ty > 0.1 then
                tx = -tx
            end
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
                local e1 = b - a
                local e2 = c - a
                ---@type Vector3
                local n = e1:CrossProduct(e2)
                if n:LengthSquared() < 1e-12 then return end
                n = n.normalized
                local cen = (a + b + c) * (1.0 / 3.0)
                if n:DotProduct(cen - Vector3(0, bodyH * 0.35, 0)) < 0 then
                    a, b, c = a, c, b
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

local function computeExposure(nd)
    local open = 0
    local tot = 20
    local R = nd.r * 1.25
    for i = 1, tot do
        local a = (i / tot) * PI * 2 * 2.618
        local b = math.acos(1 - (i - 0.5) / tot)
        local dx, dy, dz = sin(b) * cos(a), sin(b) * sin(a), -abs(cos(b))
        if S.field:Sample(nd.pos.x + dx * R, nd.pos.y + dy * R, nd.pos.z + dz * R) <= 0 then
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
    local cols, rows = Config.BackpackGrid(Store.state)
    local haul = Store.state.haul or {}
    Pack.EnsurePacked(haul, cols, rows)
    local used = Pack.UsedCells(haul)
    local total = cols * rows
    if bagBtn then
        bagBtn:SetText(string.format("矿囊 %d/%d", used, total))
    end
    if doneBtn then
        doneBtn:SetDisabled(#haul == 0)
    end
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
        S.sparks:Emit(nd.pos, 16, { speed = 2.8, up = 0.6, life = 0.8 })
        S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
        Store.MarkDirty()
        refreshMineButtons()
        local used = Pack.UsedCells(Store.state.haul)
        Kit.ShowToast(string.format("收入%s (%d/%d)", Pack.DisplayLabel(nd.rough), used, cols * rows))
    end

    if Pack.TryAdd(Store.state.haul, cols, rows, nd.rough) then
        finishTake()
        return
    end

    Backpack.Open({
        mode = "overflow",
        pending = nd.rough,
        onPlaced = function()
            nd.taken = true
            nd.node:SetEnabled(false)
            S.sparks:Emit(nd.pos, 16, { speed = 2.8, up = 0.6, life = 0.8 })
            S.hauledThisTrip = (S.hauledThisTrip or 0) + 1
            refreshMineButtons()
        end,
        onReject = function()
            Kit.ShowToast("未收入，暂留岩壁")
        end,
        onChanged = refreshMineButtons,
    })
end

---@param wPos Vector3
---@param wNorm Vector3
local function strikeAt(wPos, wNorm)
    if S.stamina <= 0 then
        S.hintMain = "镐力耗尽，请收工开石"
        S.hintWarn = true
        return
    end
    S.stamina = S.stamina - 1
    local c = wPos - wNorm * 0.14
    local removed = S.field:Carve(c.x, c.y, c.z, 0.58 + math.random() * 0.12, 1.0, (S.carveSeed % 89))
    S.carveSeed = S.carveSeed + 1
    S.field:RebuildDirty(12)

    S.lampTarget = wPos
    Audio.Play("pick")
    S.shake = 0.12
    S.debris:Burst(wPos + wNorm * 0.1, 6 + min(8, floor(removed * 0.6)), { speed = 2.6, up = 2.4, dir = wNorm })
    S.dust:Emit(wPos + wNorm * 0.15, 10, { speed = 0.9, up = 0.25, life = 1.6, dir = wNorm })

    local near = false
    for _, nd in ipairs(S.nodules) do
        if not nd.taken and (wPos - nd.pos):Length() < nd.r + 0.45 then
            near = true
        end
    end
    if near then
        Audio.Play("tink")
        S.sparks:Emit(wPos, 12, { speed = 3.5, up = 0.4, life = 0.45, dir = wNorm })
    end

    for _, nd in ipairs(S.nodules) do
        if not nd.taken then
            nd.exp = computeExposure(nd)
            if not nd.found and nd.exp >= 0.34 then
                nd.found = true
                if nd.halo then nd.halo:SetEnabled(true) end
                Audio.Play("sparkle")
                Kit.ShowToast("露出矿瘤！点它收进矿篓")
            end
        end
    end

    if S.stamina == 0 then
        S.hintMain = #S.haul > 0 and "镐力已尽，点收工开石" or "再点露出的矿瘤收下"
        S.hintWarn = true
    elseif S.stamina <= 6 then
        S.hintMain = string.format("还余 %d 镐", S.stamina)
        S.hintWarn = true
    else
        S.hintMain = "点岩壁下镐 · 露出矿瘤点取"
        S.hintWarn = false
    end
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
        onCabinet = function() App.Goto("cabinet", {}) end,
        onChanged = refreshMineButtons,
    })
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "回店",
        onBack = function()
            flushTripStats()
            App.Goto("cabinet", {})
        end,
    }

    bagBtn = Kit.Btn {
        text = "矿囊 0/16",
        variant = "gold",
        width = 116,
        height = 46,
        paddingHorizontal = 6,
        fontSize = 12.5,
        onClick = function()
            Backpack.Open({
                mode = "mine",
                onChanged = refreshMineButtons,
            })
        end,
    }

    doneBtn = Kit.Btn {
        text = "收工开石",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        disabled = true,
        onClick = openChooseModal,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            -- 矿洞暗角氛围
            if nvgRadialGradient and nvgFillPaint then
                local pnt = nvgRadialGradient(vg, w * 0.5, h * 0.48, min(w, h) * 0.32, max(w, h) * 0.72, nvgRGBA(0, 0, 0, 0), nvgRGBA(4, 3, 3, 175))
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, h)
                nvgFillPaint(vg, pnt)
                nvgFill(vg)
            end
            -- 顶部标题与体力条（深色铭牌托底避免被木梁抢文字对比度）
            Draw.PlaqueBox(vg, w * 0.5 - 122, 54, 244, 62, 10)
            Draw.Text(vg, w * 0.5, 69, string.format("深岩矿洞 · 第 %d 趟", (Store.state.trips or 0) + 1), 13, C.paper, "c", "m", "serif", "bold", 1.5)
            local bw = 210
            local bx = (w - bw) * 0.5
            local frac = max(0, min(1, S.stamina / max(1, S.maxStamina)))
            Draw.RoundRect(vg, bx, 84, bw, 10, 5, nvgRGBA(18, 14, 12, 220), nvgRGBA(201, 166, 107, 90), 1)
            if frac > 0.01 then
                Draw.RoundRect(vg, bx + 1, 85, max(6, (bw - 2) * frac), 8, 4, Theme.Nvg(frac < 0.25 and C.danger or C.gold, 225))
            end
            Draw.Text(vg, w * 0.5, 104, string.format("体力 %d / %d", S.stamina, S.maxStamina), 11.5, C.text2, "c", "m", "sans", "bold")

            -- 提示文字
            Draw.Hint(vg, w * 0.5, h - 146, S.hintMain, nil, S.hintWarn, 1.0)

            -- 底部行囊实时缩略占格图（可点开整理）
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
        end,
        onDown = function(x, y)
            if not S then return end
            S.downP = { x = x, y = y }
        end,
        onUp = function(x, y, w, h)
            if not S or not S.downP then return end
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

            local hitW = S.field:Raycast(ray, 25)
            -- 检测是否点中已露出的矿瘤
            local bestN, bestND = nil, 1e9
            for _, nd in ipairs(S.nodules) do
                if not nd.taken and nd.exp >= 0.30 then
                    local oc = nd.pos - ray.origin
                    local proj = oc:DotProduct(ray.direction)
                    if proj > 0 then
                        local closest = ray.origin + ray.direction * proj
                        local d2 = (closest - nd.pos):Length()
                        if d2 <= nd.r * 1.35 and proj < bestND then
                            bestN = nd
                            bestND = proj
                        end
                    end
                end
            end
            if bestN and (not hitW or bestND <= hitW.dist + 0.15) then
                collectNodule(bestN)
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
                left = 20,
                right = 20,
                bottom = 26,
                flexDirection = "row",
                gap = 8,
                children = { bagBtn, doneBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter()
    local root = Gfx.scene:CreateChild("MineStage")
    local seed = (os.time() * 97 + math.random(1, 999)) % 99999
    local maxStam = Config.MineStamina(Store.state)
    local cols, rows = Config.BackpackGrid(Store.state)
    Store.state.haul = Store.state.haul or {}
    Pack.EnsurePacked(Store.state.haul, cols, rows)
    S = {
        root = root,
        seed = seed % 1000,
        carveSeed = 1,
        stamina = maxStam,
        maxStamina = maxStam,
        hauledThisTrip = 0,
        nodules = {},
        shake = 0,
        t = 0,
        lampTarget = Vector3(0, 0, -0.5),
        lampNow = Vector3(0, 0.3, -0.5),
        hintMain = "点岩壁下镐 · 露出矿瘤点取",
        hintWarn = false,
    }

    Gfx.SetBgColor(0.010, 0.008, 0.008)
    Gfx.SetBloom(0.45, 1.25, 4.0)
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
    -- 压低全局方向主光，把主照明交给矿工聚光头灯
    if Gfx.keyLight then Gfx.keyLight.brightness = 0.04 end
    if Gfx.rimNode and Gfx.rimLight then
        Gfx.rimNode.position = Vector3(-3.0, -2.0, -5.0)
        Gfx.rimNode:LookAt(Vector3(0, 0, 0))
        Gfx.rimLight.brightness = 0.28
        Gfx.rimLight.color = Color(0.38, 0.48, 0.64)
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

    -- 5 个埋藏矿瘤（确保第 1 颗靠中间且埋得较浅）
    local placed = {}
    local rareBonus = Config.MineRareBonus(Store.state)
    for i = 1, 5 do
        local pos, r
        for _ = 1, 36 do
            local x = i == 1 and (math.random() - 0.5) * 1.1 or (math.random() - 0.5) * 2.5
            local y = i == 1 and (-0.2 + math.random() * 1.0) or (-2.2 + math.random() * 4.4)
            r = 0.36 + math.random() * 0.11
            local depth = i == 1 and 0.02 or (0.14 + math.random() * 0.48)
            pos = Vector3(x, y, surfZ(x, y) + r + depth)
            local ok = true
            for _, q in ipairs(placed) do
                if (q.pos - pos):Length() <= q.r + r + 0.35 then ok = false; break end
            end
            if ok then
                placed[#placed + 1] = { pos = pos, r = r }
                break
            end
        end
    end
    for i, p in ipairs(placed) do
        local rs = ((seed * 31 + i * 7919) % 100000) + 1
        local rough
        if i == 2 or (i > 2 and (rs % 10) < (3 + rareBonus)) then
            rough = JadeData.MakeJadeRough(rs)
        else
            rough = Rough.MakeRough(rs)
        end
        Pack.InitRoughShape(rough)
        local nr = Pack.NoduleRadius(rough)
        S.nodules[#S.nodules + 1] = {
            pos = p.pos,
            r = nr,
            rough = rough,
            exp = 0,
            found = false,
            taken = false,
        }
    end

    -- 高精度岩壁密度场（32×44×18 ≈ 25,344 体素，分 8^3 块支持硬影雕刻）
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
        local mv = 0
        local v = Field.Fbm(x * 0.3 + 3.1, y * 0.3, z * 0.3, 3, S.seed + 5)
        if abs(v) < 0.018 then mv = 1
        elseif Field.Fbm(x * 0.5, y * 0.5, z * 0.5, 2, S.seed + 8) > 0.35 then mv = 2
        elseif sin(y * 1.1 + Field.Fbm(x * 0.3, y * 0.3, z * 0.3, 2, S.seed) * 3) > 0.88 then mv = 3
        end
        return d, mv, 0.82
    end)

    local wallMat = RockMat.Create({ scale = 3.4, bump = 0.52, rough = 0.78, wetDarken = 0.52, sparkle = 0.45 })
    field:Attach(root, wallMat.opaque, function(x, y, z, mid)
        local c = WALL_COLORS[mid] or WALL_COLORS[0]
        local k = 0.82 + 0.28 * Field.VNoise(x * 2.1, y * 2.1, z * 2.1, 4)
        local dark = y < -3.0 and 0.6 or 1.0
        return c[1] * k * dark, c[2] * k * dark, c[3] * k * dark
    end, function() return 0.85 end, 0.80, nil, false)
    S.field = field

    for _, nd in ipairs(S.nodules) do
        nd.node = buildNoduleMesh(root, nd)
        nd.exp = computeExposure(nd)
        if nd.exp >= 0.34 then
            nd.found = true
            if nd.halo then nd.halo:SetEnabled(true) end
        end
    end

    -- 矿洞木支架
    local woodMat = Gfx.MatTex(Tex.Wood("#3a2617"), 0.86, 0.0)
    makeBoxBeam(root, 0.42, 7.6, 0.44, Vector3(-1.85, -0.1, -1.65), -2.2, woodMat)
    makeBoxBeam(root, 0.42, 7.6, 0.44, Vector3(1.85, -0.1, -1.65), 2.2, woodMat)
    makeBoxBeam(root, 4.35, 0.46, 0.52, Vector3(0, 3.15, -1.65), -1.2, woodMat)

    -- 马灯（挂在左梁下的暖色 HDR 泛光灯笼 + 吊钩）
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
    local boxMdl = cache:GetResource("Model", "Models/Cylinder.mdl")
    if boxMdl then bm.model = boxMdl end
    local bulbMat = Gfx.MatUnlit({ 1.0, 0.56, 0.14 })
    bulbMat:SetShaderParameter("MatEmissiveColor", Variant(Color(5.5, 2.2, 0.35)))
    bm:SetMaterial(bulbMat)
    local brassMat = Gfx.MatMetal({ 0.48, 0.36, 0.22 }, 0.32)
    for _, dy in ipairs({ -0.10, 0.10 }) do
        local cap = ln:CreateChild("LanternCap")
        cap.position = Vector3(0, dy, 0)
        cap.scale = Vector3(0.16, 0.035, 0.16)
        local cm = cap:CreateComponent("StaticModel")
        if boxMdl then cm.model = boxMdl end
        cm:SetMaterial(brassMat)
    end
    local hook = ln:CreateChild("LanternHook")
    hook.position = Vector3(0, 0.58, 0)
    hook.scale = Vector3(0.025, 0.96, 0.025)
    local hm = hook:CreateComponent("StaticModel")
    if boxMdl then hm.model = boxMdl end
    hm:SetMaterial(brassMat)

    S.debris = Fx.Debris.new(root, { max = 40, size = 0.075, floorY = -3.1, color = { 0.48, 0.42, 0.37 } })
    S.dust = Fx.Puffs.new(root, { max = 80, size = 0.65, color = { 0.62, 0.56, 0.48 }, opacity = 0.32, drag = 1.4, gravity = -0.04 })
    S.sparks = Fx.Puffs.new(root, { max = 48, size = 0.16, color = { 1.0, 0.76, 0.46 }, additive = true, opacity = 0.95, drag = 2.4, gravity = 3.5 })
    S.motes = Fx.Puffs.new(root, { max = 28, size = 0.09, color = { 0.92, 0.79, 0.62 }, additive = true, opacity = 0.28, drag = 0.2, gravity = -0.01 })

    refreshMineButtons()
    Audio.Loop("cave", 0.25)
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.t = S.t + dt
    if S.headNode then
        S.lampNow = S.lampNow:Lerp(S.lampTarget, 1 - math.exp(-dt * 4))
        S.headNode:LookAt(S.lampNow)
    end
    if S.lantern then
        S.lantern.brightness = 4.0 + sin(S.t * 11) * 0.32 + (math.random() - 0.5) * 0.35
    end
    for _, nd in ipairs(S.nodules) do
        if not nd.taken and nd.found and nd.haloMat then
            local pulse = 0.16 + 0.12 * sin(S.t * 3.5 + nd.pos.x)
            nd.haloMat:SetShaderParameter("MatDiffColor", Variant(Color(0.90, 0.79, 0.58, pulse)))
            nd.haloMat:SetShaderParameter("MatEmissiveColor", Variant(Color(0.55 * pulse, 0.46 * pulse, 0.32 * pulse)))
        end
    end
    if S.motes then
        if math.random() < dt * 3.0 then
            S.motes:Emit(Vector3((math.random() - 0.5) * 3.2, (math.random() - 0.5) * 4.2, -1.8 - math.random() * 2.5), 1, { speed = 0.06, up = 0.03, life = 3.8 })
        end
        S.motes:Update(dt)
    end
    if S.shake > 0 then
        S.shake = max(0, S.shake - dt)
        local k = S.shake * 0.35
        Gfx.cameraNode.position = Vector3(sin(S.t * 80) * k * 0.3, 0.1 + cos(S.t * 72) * k * 0.3, -9.2)
    else
        Gfx.cameraNode.position = Vector3(sin(S.t * 0.35) * 0.04, 0.1 + sin(S.t * 0.22) * 0.03, -9.2)
    end
    Gfx.cameraNode:LookAt(Vector3(0, -0.1, 0))
    if math.random() < dt * 0.22 then Audio.Play("drip", 0.35) end
    S.debris:Update(dt)
    S.dust:Update(dt)
    S.sparks:Update(dt)
end

function M.Exit()
    Audio.Loop("cave", 0)
    if Gfx.keyLight then Gfx.keyLight.brightness = 1.6 end
    if Gfx.rimLight then
        Gfx.rimLight.brightness = 0.85
        Gfx.rimLight.color = Color(0.80, 0.86, 1.0)
    end
    Gfx.SetBloom(0.42, 1.25, 3.8)
    if S then
        if S.field then S.field:Destroy() end
        if S.debris then S.debris:Destroy() end
        if S.dust then S.dust:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.motes then S.motes:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
