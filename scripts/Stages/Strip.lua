-- 剥离围岩（开石）：体素包壳包裹真实宝石晶体，小锤(快/风险)/尖针(稳)/强光灯(透视)
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Audio = require("Core/Audio")
local Task = require("Core/Task")
local Gfx = require("Core/Gfx")
local Fx = require("Core/Fx")
local Field = require("Rock/Field")
local RockMat = require("Rock/RockMat")
local Rough = require("Gem/Rough")
local Gem = require("Gem/Gem")
local GemMat = require("Gem/GemMat")
local Cuts = require("Data/Cuts")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local Judge = require("Core/Judge")
local Pack = require("Core/Pack")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local min, max, floor, sin, sqrt = math.min, math.max, math.floor, math.sin, math.sqrt

---@type table|nil
local S = nil
---@type table|nil
local page, takeBtn, nextBtn
---@type table<string, table>
local toolBtns = {}

local function makeCrystal(rough)
    Pack.InitRoughShape(rough)
    local sh = Pack.Shape3D(rough.shapeId)
    local r = Judge.Rng((rough.seed * 13 + 1) & 0xFFFFFFFF)
    local planes = Cuts.NaturalRough(rough.habit, rough.shapeId, r)
    local sc = (rough.size or 1.0) * 0.72 * (sh.cryScale or 1.0)
    local scaled = {}
    for _, p in ipairs(planes) do
        scaled[#scaled + 1] = { n = p.n, d = p.d * sc, polish = 0.14, tier = p.tier }
    end
    local rot = Poly.Mat4Euler((r() - 0.5) * 0.44, r() * 6.28, (r() - 0.5) * 0.44)
    local rotated = Poly.TransformPlanes(scaled, rot)
    local bx = sh.notch and -0.14 or 0.0
    local by = sh.notch and -0.14 or 0.0
    local off = Poly.Mat4Translation(bx + (r() - 0.5) * 0.14, by + (r() - 0.5) * 0.12, (r() - 0.5) * 0.14)
    local res = Poly.TransformPlanes(rotated, off)
    local check = Poly.BuildPolytope(res)
    if #check.faces < 6 or Poly.VolumeOf(check) < 0.05 then
        return scaled
    end
    return res
end

local function crystalInfo(planes)
    local poly = Poly.BuildPolytope(planes)
    local vs = Poly.VerticesOf(poly)
    local cx, cy, cz = 0, 0, 0
    for _, v in ipairs(vs) do cx, cy, cz = cx + v.x, cy + v.y, cz + v.z end
    local inv = 1 / max(1, #vs)
    local center = V(cx * inv, cy * inv, cz * inv)
    local ext = 0.0
    for _, v in ipairs(vs) do ext = max(ext, sqrt(v.x * v.x + v.y * v.y + v.z * v.z)) end

    local samples = {}
    for _, f in ipairs(poly.faces) do
        local n = planes[f.pid].n
        local fx, fy, fz = 0, 0, 0
        for _, v in ipairs(f.verts) do fx, fy, fz = fx + v.x, fy + v.y, fz + v.z end
        local fc = V(fx / #f.verts, fy / #f.verts, fz / #f.verts)
        samples[#samples + 1] = { p = fc, n = n }
        for k = 1, #f.verts, 2 do
            local v = f.verts[k]
            samples[#samples + 1] = { p = V(v.x * 0.75 + fc.x * 0.25, v.y * 0.75 + fc.y * 0.25, v.z * 0.75 + fc.z * 0.25), n = n }
        end
    end
    return { poly = poly, vs = vs, c = center, ext = ext, samples = samples, vol = Poly.VolumeOf(poly) }
end

local function countSolidVoxels(field)
    if not field or not field.d then return 999 end
    local d = field.d
    local cnt = 0
    for i = 1, #d do
        if d[i] > 0 then
            cnt = cnt + 1
            if cnt > 16 then return cnt end
        end
    end
    return cnt
end

local function calcExposure()
    local samples = S.info and S.info.samples or {}
    if #samples == 0 or countSolidVoxels(S.field) <= 16 then
        S.exp = 1.0
    else
        local open = 0
        for _, sm in ipairs(samples) do
            local qx = sm.p.x + sm.n.x * 0.11
            local qy = sm.p.y + sm.n.y * 0.11
            local qz = sm.p.z + sm.n.z * 0.11
            if S.field:Sample(qx, qy, qz) <= 0 then open = open + 1 end
        end
        S.exp = open / #samples
    end
    if S.exp >= 0.40 and (S.rough.phenom == "star" or S.rough.phenom == "catseye") and not S.opticalHinted then
        S.opticalHinted = true
        S.hintSub = "见定向丝绢 · 宜选素面"
    end
    if S.exp >= 0.80 and not S.ready then
        S.ready = true
        takeBtn:SetDisabled(false)
        S.hintMain = "晶体露出过半，可取出"
        Audio.Play("sparkle")
    end
end

local function updateToolButtons()
    for k, btn in pairs(toolBtns) do
        local active = (S.tool == k)
        btn:SetStyle({ borderColor = active and C.gold or C.line2 })
    end
    toolBtns.light:SetText(string.format("透光(%d)", S.lightUses))
    toolBtns.light:SetDisabled(S.lightUses <= 0)
end

local function setLight(on)
    if on == S.lightOn then return end
    S.lightOn = on
    S.field:SetMaterial(on and S.rockMat.ghost or S.rockMat.opaque)
    local t = Species.SPECIES[S.rough.species].tint
    if on then
        S.gem:SetGlow(t[1] * 0.55, t[2] * 0.55, t[3] * 0.55)
        S.lightUses = max(0, S.lightUses - 1)
        updateToolButtons()
        Audio.Play("whoosh")
    else
        S.gem:SetGlow(0, 0, 0)
    end
end

local function hitRockOrGem(x, y, w, h)
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray then return nil end
    local hr = S.field:Raycast(ray, 25)
    local hg = S.gem:Raycast(ray, 25)
    if hg and (not hr or hg.dist < hr.dist) then
        return { gem = true, hit = hg }
    end
    if hr then
        return { rock = true, hit = hr }
    end
    return nil
end

local function protectFn(x, y, z)
    return Poly.InsideDepth(S.planes, V(x, y, z)) > -0.035
end

---@param hr table
local function hammerAt(hr)
    ---@type any
    local lp = hr.localPos - hr.localNormal * 0.10
    local radius = 0.34
    S.field:Carve(lp.x, lp.y, lp.z, radius, 1.0, (S.n % 97), protectFn)
    S.n = S.n + 1
    S.field:RebuildDirty(16)
    Audio.Play("chisel")
    S.shake = 0.10
    local mx = Rough.MATRIX[S.rough.matrix] or { 0.5, 0.45, 0.4 }
    S.debris:Burst(hr.worldPos + hr.worldNormal * 0.05, 8, { speed = 1.9, up = 1.7, dir = hr.worldNormal, scale = 0.7 })
    S.dust:Emit(hr.worldPos, 8, { speed = 0.6, up = 0.2, life = 1.4, dir = hr.worldNormal })

    local depth = Poly.InsideDepth(S.planes, lp) + radius * 0.72
    if depth > 0.02 then
        local tough = Species.SPECIES[S.rough.species].tough
        local chipScale = Config.StripChipScale(Store.state)
        local risk = max(0, min(1, depth / 0.28)) * (1.15 - tough) * chipScale
        local roll = math.random()
        if not S.sess.crackInside and roll < risk * 0.5 then
            local dv = V(lp.x - S.info.c.x, lp.y - S.info.c.y, lp.z - S.info.c.z)
            local rv = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
            local nx = dv.y * rv.z - dv.z * rv.y
            local ny = dv.z * rv.x - dv.x * rv.z
            local nz = dv.x * rv.y - dv.y * rv.x
            local l = max(1e-6, sqrt(nx * nx + ny * ny + nz * nz))
            local nrm = V(nx / l, ny / l, nz / l)
            local at = V(S.info.c.x * 0.45 + lp.x * 0.55, S.info.c.y * 0.45 + lp.y * 0.55, S.info.c.z * 0.45 + lp.z * 0.55)
            local rr = 0.16 + risk * 0.28
            S.gem:AddCrack(nrm, at, rr)
            S.sess.crackInside = true
            S.sess.crackSevere = risk > 0.55
            S.sess.crack = { n = { nrm.x, nrm.y, nrm.z }, c = { at.x, at.y, at.z }, r = rr }
            Audio.Play("crack")
            S.shake = 0.26
            Kit.ShowToast("震出石纹了", true)
        elseif roll < risk * 0.9 and #S.info.vs > 0 then
            local ux, uy, uz = lp.x - S.info.c.x, lp.y - S.info.c.y, lp.z - S.info.c.z
            local ul = max(1e-6, sqrt(ux * ux + uy * uy + uz * uz))
            local u = V(ux / ul, uy / ul, uz / ul)
            local sup = -1e9
            for _, v in ipairs(S.info.vs) do
                local d = u.x * v.x + u.y * v.y + u.z * v.z
                if d > sup then sup = d end
            end
            local cutD = sup - min(0.14, depth * 0.45 + 0.025)
            local before = S.info.vol
            local minVol = (S.origVol or before) * 0.38
            local candPlanes = {}
            for _, p in ipairs(S.planes) do candPlanes[#candPlanes + 1] = p end
            candPlanes[#candPlanes + 1] = { n = u, d = cutD, tier = "chip", polish = 0.2 }
            local candPoly = Poly.BuildPolytope(candPlanes)
            local candVol = Poly.VolumeOf(candPoly)
            if #candPoly.faces >= 6 and candVol >= minVol then
                S.planes = candPlanes
                S.gem:SetPlanes(S.planes)
                S.info = crystalInfo(S.planes)
                S.sess.chipLoss = (S.sess.chipLoss or 0) + (1 - S.info.vol / max(1e-6, before))
                Audio.Play("tink")
                S.sparks:Emit(hr.worldPos, 12, { speed = 2.6, up = 0.4, life = 0.45, dir = hr.worldNormal })
                Kit.ShowToast("崩掉一角", true)
            else
                Audio.Play("tink")
                Kit.ShowToast("险些崩角，换尖针稳妥", true)
            end
        end
    end
    calcExposure()
end

---@param hr table
local function burrAt(hr)
    ---@type any
    local lp = hr.localPos - hr.localNormal * 0.05
    S.field:Carve(lp.x, lp.y, lp.z, 0.18, 0.48, (S.n % 97), protectFn)
    S.n = S.n + 1
    S.dust:Emit(hr.worldPos, 3, { speed = 0.8, up = 0.2, life = 1.0, dir = hr.worldNormal })
end

local function takeOut()
    if S.taking then return end
    S.taking = true
    takeBtn:SetDisabled(true)
    Audio.Play("crumble")
    S.field:CarveAllOutside(protectFn)
    S.field:RebuildDirty(999)
    S.field.node:SetEnabled(false)
    S.debris:Burst(Vector3(0, 0.2, 0), 18, { speed = 2.4, up = 2.2, scale = 1.0 })
    S.dust:Emit(Vector3(0, 0.2, 0), 18, { speed = 1.0, up = 0.3, life = 1.8 })
    S.gem:SetPolishAll(0.22)
    S.gem.gm.cloud = 0.22
    GemMat.SyncParams(S.gem.gm)

    local sp = Species.SPECIES[S.rough.species]
    local xtal = {}
    for _, p in ipairs(S.planes) do
        xtal[#xtal + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d, tier = p.tier }
    end
    S.sess.xtal = xtal
    S.sess.xtalVol = S.info.vol
    local mm = Config.ROUGH_MM
    local ct = S.info.vol * (mm ^ 3) * 1e-3 * sp.density / 0.2
    S.sess.roughCt = ct

    Audio.Play("reveal")
    S.revealed = true
    S.hintMain = string.format("%s · 原晶 %.2fct", sp.name, ct)
    S.hintSub = sp.note
    takeBtn:SetVisible(false)
    nextBtn:SetVisible(true)
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() App.Goto("workshop", {}) end,
    }

    toolBtns = {
        hammer = Kit.Btn {
            text = "小锤",
            variant = "secondary",
            flexGrow = 1,
            height = 44,
            onClick = function()
                if not S then return end
                S.tool = "hammer"
                updateToolButtons()
                S.hintMain = "点石头下凿 · 拖动转石头"
            end,
        },
        burr = Kit.Btn {
            text = "尖针",
            variant = "secondary",
            flexGrow = 1,
            height = 44,
            onClick = function()
                if not S then return end
                S.tool = "burr"
                updateToolButtons()
                S.hintMain = "在石头上滑动精细打磨"
            end,
        },
        light = Kit.Btn {
            text = "透光(3)",
            variant = "gold",
            flexGrow = 1,
            height = 44,
            onClick = function()
                if not S or S.lightUses <= 0 then return end
                S.tool = "light"
                updateToolButtons()
                S.hintMain = "按住石头透视内部晶体"
            end,
        },
    }

    takeBtn = Kit.Btn {
        text = "取出晶体",
        variant = "primary",
        flexGrow = 1,
        disabled = true,
        onClick = takeOut,
    }

    nextBtn = Kit.Btn {
        text = "设计切工",
        variant = "primary",
        flexGrow = 1,
        visible = false,
        onClick = function()
            App.Goto("plan", {})
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 5, 1)
            Draw.Text(vg, w * 0.5, 82, "开石剥皮 · 晶体露出", 13, C.text2, "c", "m", "serif", "bold", 1)

            local bw = 200
            local bx = (w - bw) * 0.5
            local frac = max(0, min(1, S.exp))
            Draw.RoundRect(vg, bx, 96, bw, 9, 4.5, nvgRGBA(18, 14, 12, 220), nvgRGBA(201, 166, 107, 90), 1)
            if frac > 0.01 then
                Draw.RoundRect(vg, bx + 1, 97, max(6, (bw - 2) * frac), 7, 3.5, Theme.Nvg(frac >= 0.80 and C.jade or C.gold, 230))
            end
            Draw.Text(vg, w * 0.5, 114, string.format("%d%%", floor(frac * 100)), 11, C.text2, "c", "m", "sans", "bold")

            Draw.Hint(vg, w * 0.5, h - 156, S.hintMain, S.hintSub, false, 1.0)
        end,
        onDown = function(x, y, w, h)
            if not S then return end
            S.downP = { x = x, y = y }
            S.lastP = { x = x, y = y }
            S.moved = 0
            local hit = hitRockOrGem(x, y, w, h)
            if S.taking then
                S.mode = "turn"
                S.turn:Start()
            elseif S.tool == "light" and S.lightUses > 0 and hit then
                S.mode = "light"
                setLight(true)
            elseif S.tool == "burr" and hit and hit.rock then
                S.mode = "burr"
                Audio.Loop("grind", 0.40)
            else
                S.mode = hit and "tap" or "turn"
                if S.mode == "turn" then S.turn:Start() end
            end
        end,
        onMove = function(x, y, w, h)
            if not S or not S.downP then return end
            local dx, dy = x - S.lastP.x, y - S.lastP.y
            S.moved = S.moved + sqrt(dx * dx + dy * dy)
            S.lastP = { x = x, y = y }
            if S.mode == "tap" and S.moved > 10 then
                S.mode = "turn"
                S.turn:Start()
            end
            if S.mode == "turn" then
                S.turn:Move(dx, dy)
            elseif S.mode == "burr" then
                local hit = hitRockOrGem(x, y, w, h)
                if hit and hit.rock then burrAt(hit.hit) end
            end
        end,
        onUp = function(x, y, w, h)
            if not S or not S.downP then return end
            if S.mode == "tap" then
                local hit = hitRockOrGem(x, y, w, h)
                if hit and hit.rock then hammerAt(hit.hit)
                elseif hit and hit.gem then Audio.Play("tink"); Kit.ShowToast("小心，别敲晶体", true) end
            elseif S.mode == "turn" then
                S.turn:End()
            elseif S.mode == "burr" then
                Audio.Loop("grind", 0)
                S.field:RebuildDirty(64)
                calcExposure()
            elseif S.mode == "light" then
                setLight(false)
                if S.lightUses <= 0 then
                    S.tool = "hammer"
                    updateToolButtons()
                end
            end
            S.downP = nil
            S.mode = nil
        end,
    }

    local zoomBtns = UI.Panel {
        position = "absolute",
        right = 14,
        bottom = 188,
        gap = 6,
        pointerEvents = "box-none",
        children = {
            Kit.Btn {
                text = "放大",
                variant = "secondary",
                width = 48,
                height = 34,
                paddingHorizontal = 4,
                fontSize = 11.5,
                onClick = function()
                    if not S then return end
                    S.targetZoom = max(0.55, (S.targetZoom or 0.92) - 0.16)
                end,
            },
            Kit.Btn {
                text = "缩小",
                variant = "secondary",
                width = 48,
                height = 34,
                paddingHorizontal = 4,
                fontSize = 11.5,
                onClick = function()
                    if not S then return end
                    S.targetZoom = min(1.25, (S.targetZoom or 0.92) + 0.16)
                end,
            },
            Kit.Btn {
                text = "复位",
                variant = "secondary",
                width = 48,
                height = 34,
                paddingHorizontal = 4,
                fontSize = 11.5,
                onClick = function()
                    if not S then return end
                    S.targetZoom = 0.92
                end,
            },
        },
    }

    page = UI.Panel {
        id = "stripPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            zoomBtns,
            UI.Panel {
                position = "absolute",
                left = 18,
                right = 18,
                bottom = 78,
                flexDirection = "row",
                gap = 8,
                pointerEvents = "box-none",
                children = { toolBtns.hammer, toolBtns.burr, toolBtns.light },
            },
            UI.Panel {
                position = "absolute",
                left = 20,
                right = 20,
                bottom = 24,
                flexDirection = "row",
                children = { takeBtn, nextBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    local rough = data and data.rough
    if not rough then
        rough = Rough.MakeRough(((os.time() % 80000) + 17), { force = data and data.species or nil })
    end
    App.session = { rough = rough, crackInside = false, crackSevere = false, chipLoss = 0 }

    local root = Gfx.scene:CreateChild("StripStage")
    Bench.Setup(root, { cam = { 0, 1.4 * 0.92, -7.8 * 0.92 }, look = { 0, 0.12, 0 }, fov = 40, floorY = -1.55, shadowR = 1.65 })

    local planes = makeCrystal(rough)
    local info = crystalInfo(planes)
    local rockMat = RockMat.Create({ scale = 6.5, bump = 0.28, rough = 0.86, sparkle = 0.45 })

    S = {
        root = root,
        rough = rough,
        sess = App.session,
        planes = planes,
        info = info,
        origVol = info.vol,
        rockMat = rockMat,
        n = 1,
        tool = "hammer",
        lightUses = 3,
        lightOn = false,
        exp = 0,
        shake = 0,
        zoom = 0.92,
        targetZoom = 0.92,
        t = 0,
        ready = false,
        taking = false,
        hintMain = "点石头下凿 · 拖动转石头",
        hintSub = "先用透光看看晶体藏在哪",
    }

    local spin = root:CreateChild("SpinHolder")
    spin.position = Vector3(0, 0.15, 0)
    S.spin = spin
    S.turn = Bench.Turn.new(spin, { mode = "trackball", yaw = 28, pitch = -14, auto = 0 })

    -- 体素包裹外壳（28×28×28，按矿石占格比例塑形）
    Pack.InitRoughShape(rough)
    local sh = Pack.Shape3D(rough.shapeId)
    local N, cell = 28, 0.112
    local half = (N - 1) * cell * 0.5
    local f = Field.new(N, N, N, cell, -half, -half, -half)
    local maxAx = max(sh.ax, sh.ay, sh.az)
    local baseR = min(1.06 + ((rough.lump or 1.0) - 1.0) * 0.42, (half - 0.14) / maxAx)
    local ax, ay, az = sh.ax * baseR, sh.ay * baseR, sh.az * baseR
    local seedMod = rough.seed % 113
    f:Fill(function(x, y, z)
        local ex, ey, ez = x / ax, y / ay, z / az
        local ell = sqrt(ex * ex + ey * ey + ez * ez)
        local L = max(1e-6, sqrt(x * x + y * y + z * z))
        local dx, dy, dz = x / L, y / L, z / L
        local n1 = Field.Fbm(dx * 1.6, dy * 1.6, dz * 1.6, 3, seedMod)
        local n2 = Field.Fbm(dx * 5, dy * 5, dz * 5, 2, seedMod + 3)
        local dShell = 1.0 - ell + 0.15 * n1 + 0.04 * n2
        if sh.notch then
            dShell = dShell - Pack.CornerNotch(ex, ey) * 1.50
        end
        if y < -ay * 0.68 then
            dShell = min(dShell, (y + ay * 0.68) * 1.8)
        end
        local dc = -Poly.InsideDepth(planes, V(x, y, z))
        if dc >= 0.035 and dc < 0.16 then
            dShell = max(dShell, (0.16 - dc) * 1.5)
        end
        local d = dShell * 3.8
        if dc < 0.035 then d = min(d, (dc - 0.035) * 8.0) end
        local m = (dShell < 0.11) and 0 or 1
        if dc < 0.15 and m == 1 then m = 2 end
        return d, m, 0.12
    end)

    local rc = Rough.RIND[rough.matrix] or { 0.45, 0.40, 0.36 }
    local mc = Rough.MATRIX[rough.matrix] or { 0.60, 0.54, 0.48 }
    local tc = Species.SPECIES[rough.species].rough or { 0.5, 0.5, 0.5 }
    local s71 = rough.seed % 71
    f:Attach(spin, rockMat.opaque, function(x, y, z, mid)
        local nv = 0.82 + 0.30 * Field.VNoise(x * 7, y * 7, z * 7, s71)
        local c = mid == 0 and rc or mc
        if mid == 2 then
            c = { mc[1] * 0.5 + tc[1] * 0.5, mc[2] * 0.5 + tc[2] * 0.5, mc[3] * 0.5 + tc[3] * 0.5 }
        end
        local k = mid == 0 and (nv * 0.72) or nv
        return c[1] * k, c[2] * k, c[3] * k
    end, function() return 0.12 end, 0.55)
    S.field = f

    local gem = Gem.new(spin, {
        species = rough.species,
        sat = rough.sat,
        clarity = rough.clarity,
        cloud = 0.22,
        seed = rough.seed,
        planes = planes,
        tint = Judge.EffectiveTint(rough.species, rough.phenom or rough.rare),
    })
    gem:SetClarity(rough.clarity, rough.seed, info.ext)
    if rough.rare == "galaxy" then gem:SetGalaxy(rough.seed, info.ext) end
    S.gem = gem

    S.debris = Fx.Debris.new(root, { max = 48, size = 0.048, floorY = -1.53 })
    S.dust = Fx.Puffs.new(root, { max = 96, size = 0.42, color = { 0.68, 0.60, 0.52 }, opacity = 0.32, drag = 1.6 })
    S.sparks = Fx.Puffs.new(root, { max = 40, size = 0.12, color = { 1.0, 0.80, 0.55 }, additive = true, opacity = 0.95, drag = 2.4, gravity = 3.0 })

    takeBtn:SetDisabled(true)
    takeBtn:SetVisible(true)
    nextBtn:SetVisible(false)
    updateToolButtons()
    calcExposure()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.t = S.t + dt
    if Gfx.cameraNode and S.targetZoom then
        local z = S.zoom + (S.targetZoom - S.zoom) * min(1, dt * 8.0)
        S.zoom = z
        Gfx.cameraNode.position = Vector3(0, 1.4 * z, -7.8 * z)
        Gfx.cameraNode:LookAt(Vector3(0, 0.12, 0))
    end
    S.turn:Update(dt)
    if S.field then
        local rebuilt = S.field:RebuildDirty(3)
        if rebuilt > 0 then calcExposure() end
    end
    if S.shake > 0 then
        S.shake = max(0, S.shake - dt)
        S.spin.position = Vector3(sin(S.t * 80) * S.shake * 0.12, 0.15, 0)
    else
        S.spin.position = Vector3(0, 0.15, 0)
    end
    S.gem:Update()
    S.debris:Update(dt)
    S.dust:Update(dt)
    S.sparks:Update(dt)
end

function M.Exit()
    Audio.Loop("grind", 0)
    if S then
        if S.gem then S.gem:Destroy() end
        if S.field then S.field:Destroy() end
        if S.debris then S.debris:Destroy() end
        if S.dust then S.dust:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
