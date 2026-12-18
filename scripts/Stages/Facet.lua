-- 刻面研磨：八角磨盘旋转 + 铜沾棒夹具逐层推进 + 交棱甜区手感
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Audio = require("Core/Audio")
local Task = require("Core/Task")
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")
local Fx = require("Core/Fx")
local Gem = require("Gem/Gem")
local Cuts = require("Data/Cuts")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local Rough = require("Gem/Rough")
local Judge = require("Core/Judge")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local min, max, abs, sin, cos, exp, PI =
    math.min, math.max, math.abs, math.sin, math.cos, math.exp, math.pi

local LAP_Y = -0.55
local BASE_SWEET = 0.012
local FINE = 0.06
local GS = 0.42

---@type table|nil
local S = nil
---@type table|nil
local page, nextBtn

function M.DebugSession(species, cutId)
    species = species or "sapphire"
    cutId = cutId or "round"
    local rough = Rough.MakeRough(4242, { force = species })
    rough.clarity = 0.08
    rough.sat = 1.0
    local r = Judge.Rng((rough.seed * 13 + 1) & 0xFFFFFFFF)
    local planes = Cuts.CrystalHabit(rough.habit, r)
    local scaled = {}
    for _, p in ipairs(planes) do scaled[#scaled + 1] = { n = p.n, d = p.d * rough.size * 0.8, tier = p.tier } end
    scaled = Poly.TransformPlanes(scaled, Poly.Mat4Euler(0.4, 0.3, 0.2))
    local poly = Poly.BuildPolytope(scaled)
    local xtalVol = Poly.VolumeOf(poly)
    local vs = Poly.VerticesOf(poly)
    local cx, cy, cz = 0, 0, 0
    for _, v in ipairs(vs) do cx, cy, cz = cx + v.x, cy + v.y, cz + v.z end
    local center = V(cx / #vs, cy / #vs, cz / #vs)

    local cut = Cuts.NormalizeCut(Cuts.CUTS[cutId].make())
    local cvs = Poly.VerticesOf(Poly.BuildPolytope(cut.planes))
    local s = 1e9
    for _, p in ipairs(scaled) do
        local room = p.d - (p.n.x * center.x + p.n.y * center.y + p.n.z * center.z)
        for _, v in ipairs(cvs) do
            local k = p.n.x * v.x + p.n.y * v.y + p.n.z * v.z
            if k > 1e-9 then s = min(s, room / k) end
        end
    end
    s = s * 0.97
    local xtal = {}
    for _, p in ipairs(scaled) do xtal[#xtal + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d, tier = p.tier } end
    return {
        rough = rough, crackInside = false, chipLoss = 0, xtalVol = xtalVol, roughCt = 2.0,
        xtal = xtal,
        cutId = cutId,
        fit = { R = Poly.Mat4Identity(), c = { center.x, center.y, center.z }, s = s, ct = 1.0 },
    }
end

function M.AutoFacet(sess, errScale)
    errScale = errScale or 0.01
    local f = sess.fit
    local M4 = Poly.Mat4Mul(Poly.Mat4Translation(f.c[1], f.c[2], f.c[3]), Poly.Mat4Mul(f.R, Poly.Mat4Scale(f.s)))
    local Minv = Poly.Mat4Inverse(M4)
    local xtal = {}
    for _, p in ipairs(sess.xtal) do xtal[#xtal + 1] = { n = V(p.n[1], p.n[2], p.n[3]), d = p.d, tier = "xtal" } end
    local base = Poly.TransformPlanes(xtal, Minv)
    local cut = Cuts.NormalizeCut(Cuts.CUTS[sess.cutId].make())
    local tierErr = {}
    for _, t in ipairs(cut.tiers) do tierErr[t] = (math.random() - 0.4) * errScale * 2 end
    local planes = {}
    for _, p in ipairs(base) do planes[#planes + 1] = p end
    for _, p in ipairs(cut.planes) do
        planes[#planes + 1] = { n = p.n, d = p.d + (tierErr[p.tier] or 0), tier = p.tier }
    end
    local vol = Poly.VolumeOf(Poly.BuildPolytope(planes))
    local mm = f.s * Config.ROUGH_MM
    local out = {}
    for _, p in ipairs(planes) do out[#out + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d, tier = p.tier } end
    return {
        planes = out,
        tierErr = tierErr,
        vol = vol,
        mmPerUnit = mm,
        carat = vol * (mm ^ 3) * 1e-3 * Species.SPECIES[sess.rough.species].density / 0.2 * (tonumber(sess.rough.caratMul) or 1.0),
    }
end

local function isCrown(t)
    return t == "table" or t:sub(1, 5) == "crown" or t == "star" or t:sub(1, 4) == "dome"
end

local function sweetWidth()
    local cutId = (S and S.sess and S.sess.cutId) or "round"
    return BASE_SWEET * Config.CutMasteryInfo(Store.state, cutId).sweetScale
end

local function gaugeV(off)
    local o0 = max(FINE + 0.01, S.off0 or 0.2)
    if off >= FINE then
        return 0.6 * (1 - (off - FINE) / (o0 - FINE))
    end
    return max(0.6, min(1.0, 0.6 + 0.4 * (FINE - off) / 0.09))
end

local function rebuildGem()
    local planes = {}
    for _, p in ipairs(S.base) do planes[#planes + 1] = p end
    local cur = S.tiers[S.ti]
    if cur then
        for _, p in ipairs(S.tierPlanes[cur]) do
            planes[#planes + 1] = { n = p.n, d = p.d + S.off, tier = p.tier, cur = true }
        end
    end
    S.planes = planes
    S.gem:SetPlanes(planes, false)
    for i, p in ipairs(planes) do
        S.gem.polish[i] = (p.tier == "xtal" or p.tier == "chip") and 0.50 or 0.24
        S.gem.highlight[i] = p.cur and 1.0 or 0.0
    end
    S.gem:UploadPlanes()
end

local function startTier()
    local t = S.tiers[S.ti]
    local poly = Poly.BuildPolytope(S.base)
    local vs = Poly.VerticesOf(poly)
    local off0 = 0.0
    for _, p in ipairs(S.tierPlanes[t]) do
        local sup = -1e9
        for _, v in ipairs(vs) do
            local d = p.n.x * v.x + p.n.y * v.y + p.n.z * v.z
            if d > sup then sup = d end
        end
        off0 = max(off0, sup - p.d)
    end
    S.off0 = max(0.02, off0 + 0.004)
    S.off = S.off0
    S.k = 1
    S.kT = 0
    S.grinding = false
    Audio.Loop("lap", 0)
    S.met = false
    S.overWarned = false
    rebuildGem()
    nextBtn:SetDisabled(true)
    nextBtn:SetText(S.ti == #S.tiers and "完成刻面" or "下一层")
    S.hintMain = "按住研磨 · 到绿区松手"
    S.hintWarn = false
end

local function finishFacet()
    if not S then return end
    S.busy = true
    S.grinding = false
    S.k = 1
    S.kT = 0
    Audio.Loop("lap", 0)
    nextBtn:SetDisabled(true)
    rebuildGem()
    local sess = S.sess
    local poly = Poly.BuildPolytope(S.base)
    local vol = Poly.VolumeOf(poly)
    local sp = Species.SPECIES[sess.rough.species]
    local outPlanes = {}
    for _, p in ipairs(S.base) do
        outPlanes[#outPlanes + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d, tier = p.tier }
    end
    local errSum, errCnt = 0, 0
    for _, e in pairs(S.tierErr) do
        errSum = errSum + abs(e)
        errCnt = errCnt + 1
    end
    local avgErr = errCnt > 0 and (errSum / errCnt) or 0
    local cutId = sess.cutId or "round"
    local mInfo = Config.CutMasteryInfo(Store.state, cutId)
    local craftFlaw = false
    if avgErr > 0.024 and mInfo.riskPct > 0 then
        craftFlaw = math.random(100) <= mInfo.riskPct
    end
    sess.craftFlaw = craftFlaw
    local newLv, leveledUp = Store.AddMastery(cutId, 1)

    sess.facet = {
        planes = outPlanes,
        tierErr = S.tierErr,
        vol = vol,
        mmPerUnit = S.mmPerUnit,
        carat = vol * (S.mmPerUnit ^ 3) * 1e-3 * sp.density / 0.2 * (tonumber(sess.rough.caratMul) or 1.0),
    }
    if craftFlaw then
        S.hintMain = "技艺尚浅带出微崩 · 抛光可掩"
    elseif leveledUp then
        S.hintMain = string.format("%s熟练升至 Lv.%d", Cuts.CUTS[cutId].name, newLv)
    else
        S.hintMain = "刻面全部交棱完成"
    end
    Audio.Play("meet")
    Task.Run("facet", function()
        Task.Sleep(0.45)
        if not S then return end
        App.Goto("polish", {})
    end)
end

local function nextTier()
    if not S or S.busy then return end
    S.busy = true
    -- 换层瞬间立刻停止研磨并归零序号，避免过场期间跨层取面越界
    if S.grinding then
        S.grinding = false
        Audio.Loop("lap", 0)
    end
    nextBtn:SetDisabled(true)
    local t = S.tiers[S.ti]
    S.tierErr[t] = S.off
    for _, p in ipairs(S.tierPlanes[t]) do
        S.base[#S.base + 1] = { n = p.n, d = p.d + S.off, tier = p.tier }
    end
    local wasPav = not isCrown(t)
    S.ti = S.ti + 1
    S.k = 1
    S.kT = 0
    if S.ti > #S.tiers then
        finishFacet()
        return
    end
    local nt = S.tiers[S.ti]
    if wasPav and isCrown(nt) then
        S.caption = "转胶 · 翻面磨冠部"
        Audio.Play("whoosh")
        Task.Run("facet", function()
            Task.Sleep(0.95)
            if not S then return end
            S.caption = nil
            startTier()
            S.busy = false
        end)
    else
        startTier()
        S.busy = false
    end
end

local function facetPose(n)
    -- 把刻面法线转到正下方 -Y 对准磨盘
    local nv = Vector3(n.x, n.y, n.z).normalized
    return Quaternion(nv, Vector3(0, -1, 0))
end

---@param node Node
---@param a Vector3
---@param b Vector3
---@param rad number
local function setRod(node, a, b, rad)
    local v = b - a
    local L = v:Length()
    if L < 1e-5 then return end
    node.position = (a + b) * 0.5
    node.rotation = Quaternion(Vector3(0, 1, 0), v * (1.0 / L))
    node.scale = Vector3(rad, L, rad)
end

local function makeCylinderNode(parent, segs, mat, topR, botR)
    local node = parent:CreateChild("Cyl")
    local cg = node:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local h = 0.5
    local up, dn = Vector3(0, 1, 0), Vector3(0, -1, 0)
    for i = 0, segs - 1 do
        local a0 = (i / segs) * PI * 2
        local a1 = ((i + 1) / segs) * PI * 2
        local c0, s0 = cos(a0), sin(a0)
        local c1, s1 = cos(a1), sin(a1)
        local t0 = Vector3(c0 * topR, h, s0 * topR)
        local t1 = Vector3(c1 * topR, h, s1 * topR)
        local b0 = Vector3(c0 * botR, -h, s0 * botR)
        local b1 = Vector3(c1 * botR, -h, s1 * botR)
        local n0 = Vector3(c0, 0, s0)
        -- 顶面
        cg:DefineVertex(Vector3(0, h, 0)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(t1); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + c1 * 0.5, 0.5 + s1 * 0.5))
        cg:DefineVertex(t0); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + c0 * 0.5, 0.5 + s0 * 0.5))
        -- 底面
        cg:DefineVertex(Vector3(0, -h, 0)); cg:DefineNormal(dn); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(b0); cg:DefineNormal(dn); cg:DefineTexCoord(Vector2(0.5 + c0 * 0.5, 0.5 + s0 * 0.5))
        cg:DefineVertex(b1); cg:DefineNormal(dn); cg:DefineTexCoord(Vector2(0.5 + c1 * 0.5, 0.5 + s1 * 0.5))
        -- 侧面
        cg:DefineVertex(b0); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 1))
        cg:DefineVertex(t1); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2((i + 1) / segs, 0))
        cg:DefineVertex(t0); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 0))
        cg:DefineVertex(b0); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 1))
        cg:DefineVertex(b1); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2((i + 1) / segs, 1))
        cg:DefineVertex(t1); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2((i + 1) / segs, 0))
    end
    cg:Commit()
    cg:SetMaterial(mat)
    return node
end

local function placeArm()
    if not S or not S.dop then return end
    local t = S.tiers[min(S.ti, #S.tiers)]
    local localAxis = Vector3(0, isCrown(t) and -1 or 1, 0)
    local axis = (S.gemPivot.worldRotation * localAxis).normalized
    local pos = S.gemPivot.position
    local a = pos + axis * (0.72 * GS)
    local b = pos + axis * 4.8
    setRod(S.dop, a, b, 1.0)
    setRod(S.dopCap, pos + axis * (0.42 * GS), a + axis * 0.06, 1.0)
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() App.Goto("workshop", {}) end,
    }

    nextBtn = Kit.Btn {
        text = "下一层",
        variant = "primary",
        flexGrow = 1,
        disabled = true,
        onClick = nextTier,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 5, 3)

            local t = S.tiers[min(S.ti, #S.tiers)]
            local n = #(S.tierPlanes[t] or {})
            local tName = Cuts.TIER_NAMES[t] or t
            Draw.Text(vg, w * 0.5, 80, string.format("第 %d / %d 层 · %s × %d", min(S.ti, #S.tiers), #S.tiers, tName, n), 13, C.text2, "c", "m", "serif", "bold", 1)

            -- 交棱进度尺
            local gw = min(260, w - 60)
            local gx = (w - gw) * 0.5
            local sw = sweetWidth()
            local sLo = gaugeV(sw)
            local sHi = gaugeV(-sw)
            local v = gaugeV(S.off)
            Draw.GaugeBar(vg, gx, 102, gw, 12, v, sLo, sHi)

            local mm = S.off * S.mmPerUnit
            local lab = S.off > sw and string.format("差 %.2f mm", mm) or (S.off < -sw and string.format("过 %.2f mm", -mm) or "完美交棱")
            Draw.Text(vg, w * 0.5, 125, lab, 12, abs(S.off) <= sw and C.jade or (S.off < -sw and C.danger or C.gold), "c", "m", "sans", "bold")

            if S.caption then
                Draw.PaperCard(vg, w * 0.5 - 105, h * 0.44 - 26, 210, 52, 10)
                Draw.Text(vg, w * 0.5, h * 0.44, S.caption, 15, C.ink, "c", "m", "serif", "bold", 1.5)
            end

            Draw.Hint(vg, w * 0.5, h - 102, S.hintMain, nil, S.hintWarn, 1.0)
        end,
        onDown = function()
            if not S or S.busy then return end
            S.grinding = true
            Audio.Loop("lap", 0.55)
        end,
        onUp = function()
            if not S or not S.grinding then return end
            S.grinding = false
            Audio.Loop("lap", 0)
            local sw = sweetWidth()
            if abs(S.off) <= sw and not S.busy then
                local expectedTi = S.ti
                Kit.ShowToast("交棱 · 刚刚好")
                Task.Run("facet", function()
                    Task.Sleep(0.45)
                    if S and S.ti == expectedTi and not S.grinding and not S.busy then nextTier() end
                end)
            elseif S.off < -sw then
                S.hintMain = "磨过了 · 进入下一层"
                S.hintWarn = true
            elseif S.off < FINE then
                S.hintMain = "快到了 · 轻点按"
                S.hintWarn = false
            end
        end,
    }

    page = UI.Panel {
        id = "facetPage",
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
                bottom = 24,
                flexDirection = "row",
                children = { nextBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    if not App.session or not App.session.fit then
        App.session = M.DebugSession((data and data.species) or "sapphire", (data and data.cutId) or "round")
    end
    local sess = App.session
    local root = Gfx.scene:CreateChild("FacetStage")
    Bench.Setup(root, { cam = { -1.25, 2.8, -8.8 }, look = { 0.15, -0.25, 0 }, fov = 40, floorY = LAP_Y - 0.85, shadowR = 3.2, keyPos = { 2.5, 6.8, -3.5 }, keyI = 1.75 })

    local f = sess.fit
    local M4 = Poly.Mat4Mul(Poly.Mat4Translation(f.c[1], f.c[2], f.c[3]), Poly.Mat4Mul(f.R, Poly.Mat4Scale(f.s)))
    local Minv = Poly.Mat4Inverse(M4)
    local xtal = {}
    for _, p in ipairs(sess.xtal) do
        xtal[#xtal + 1] = { n = V(p.n[1], p.n[2], p.n[3]), d = p.d, tier = p.tier == "chip" and "chip" or "xtal" }
    end
    local base = Poly.TransformPlanes(xtal, Minv)
    local cut = Cuts.NormalizeCut(Cuts.CUTS[sess.cutId].make())
    local tierPlanes = {}
    for _, t in ipairs(cut.tiers) do
        local lst = {}
        for _, p in ipairs(cut.planes) do
            if p.tier == t then lst[#lst + 1] = p end
        end
        tierPlanes[t] = lst
    end

    local gemPivot = root:CreateChild("GemPivot")
    gemPivot.scale = Vector3(GS, GS, GS)
    local rough = sess.rough
    local gem = Gem.new(gemPivot, {
        species = rough.species,
        sat = rough.sat,
        clarity = rough.clarity,
        seed = rough.seed,
        planes = base,
        phenom = rough.phenom or rough.rare,
        cut = sess.cutId,
        isRough = false,
        tint = Judge.EffectiveTint(rough.species, rough.phenom or rough.rare),
    })
    gem:SetClarity(rough.clarity, rough.seed, 1.0)
    if rough.rare == "galaxy" then gem:SetGalaxy(rough.seed, 1.0) end
    if sess.crack then
        local nrm = Poly.TransformNormal(Minv, V(sess.crack.n[1], sess.crack.n[2], sess.crack.n[3]))
        local pos = Poly.TransformPoint(Minv, V(sess.crack.c[1], sess.crack.c[2], sess.crack.c[3]))
        gem:AddCrack(nrm, pos, sess.crack.r / f.s)
        sess.crackLocal = { n = { nrm.x, nrm.y, nrm.z }, c = { pos.x, pos.y, pos.z }, r = sess.crack.r / f.s }
    end
    gem:SetEdge(0.42)

    -- 钢磨盘与防溅盘
    local lapMat = Gfx.MatTex(Tex.Lap("steel"), 0.30, 0.72)
    local lapNode = makeCylinderNode(root, 48, lapMat, 2.55, 2.55)
    lapNode.position = Vector3(0.95, LAP_Y - 0.05, 0.35)
    lapNode.scale = Vector3(1, 0.1, 1)

    local panMat = Gfx.MatPBR({ 0.09, 0.13, 0.11 }, 0.45, 0.35)
    local panNode = makeCylinderNode(root, 40, panMat, 3.05, 2.90)
    panNode.position = Vector3(0.95, LAP_Y - 0.14, 0.35)
    panNode.scale = Vector3(1, 0.16, 1)

    -- 铜沾棒与粘蜡头
    local brassMat = Gfx.MatMetal({ 0.78, 0.65, 0.42 }, 0.25)
    local waxMat = Gfx.MatPBR({ 0.24, 0.10, 0.06 }, 0.6, 0.0)
    local dop = makeCylinderNode(root, 12, brassMat, 0.045, 0.045)
    local dopCap = makeCylinderNode(root, 14, waxMat, 0.055, 0.105)

    S = {
        root = root,
        sess = sess,
        base = base,
        mmPerUnit = f.s * Config.ROUGH_MM,
        cut = cut,
        tiers = cut.tiers,
        tierPlanes = tierPlanes,
        tierErr = {},
        ti = 1,
        off = 0,
        off0 = 0.2,
        k = 1,
        kT = 0,
        spin = 0,
        grinding = false,
        busy = false,
        gemPivot = gemPivot,
        gem = gem,
        lapNode = lapNode,
        dop = dop,
        dopCap = dopCap,
        slurry = Fx.Puffs.new(root, { max = 90, size = 0.11, color = { 0.75, 0.77, 0.80 }, opacity = 0.55, drag = 1.2, gravity = 3.2 }),
        spark = Fx.Puffs.new(root, { max = 36, size = 0.20, color = { 1.0, 0.94, 0.82 }, additive = true, opacity = 1.0, drag = 1.2 }),
        t = 0,
        hintMain = "按住研磨 · 到绿区松手",
        hintWarn = false,
    }

    startTier()
    local firstN = S.tierPlanes[S.tiers[1]][1].n
    S.gemPivot.rotation = facetPose(firstN)
    placeArm()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.t = S.t + dt
    local tier = S.tiers[min(S.ti, #S.tiers)]
    local tp = S.tierPlanes[tier]
    if not tp or #tp == 0 then return end

    S.spin = S.spin + dt * (S.grinding and 320 or 160)
    S.lapNode.rotation = Quaternion(0, S.spin, 0)

    local sw = sweetWidth()
    if S.grinding and S.ti <= #S.tiers and not S.busy then
        local speed = max(0.032, min(0.65, S.off * 1.25))
        local prev = S.off
        S.off = S.off - speed * dt
        rebuildGem()
        if prev > sw and S.off <= sw then
            Audio.Play("meet")
            S.met = true
            local p = S.gemPivot.position
            S.spark:Emit(Vector3(p.x, LAP_Y + 0.05, p.z), 12, { speed = 1.5, up = 1.0, life = 0.55 })
            S.hintMain = "交棱了 · 快松手！"
            S.hintWarn = false
        end
        if prev >= -sw and S.off < -sw and not S.overWarned then
            S.overWarned = true
            Audio.Play("over")
            S.hintMain = "磨过了！"
            S.hintWarn = true
        end
        if S.off < FINE then nextBtn:SetDisabled(false) end
        local p = S.gemPivot.position
        S.slurry:Emit(Vector3(p.x, LAP_Y + 0.03, p.z), 2, { speed = 2.1, up = 0.7, life = 0.65, dir = Vector3(0.4, 0.1, -0.8) })
    end

    S.kT = S.kT + dt
    local per = S.grinding and 0.28 or 1.15
    if S.kT > per then
        S.kT = 0
        S.k = (S.k % #tp) + 1
    end
    if S.k < 1 or S.k > #tp then S.k = 1 end
    local p = tp[S.k]
    if not p then return end
    local target = facetPose(p.n)
    S.gemPivot.rotation = S.gemPivot.rotation:Slerp(target, 1 - exp(-dt * (S.grinding and 14 or 5)))

    local dNow = p.d + S.off
    local nW = S.gemPivot.rotation * Vector3(p.n.x, p.n.y, p.n.z)
    local contact = max(0.05, -nW.y) * dNow * GS
    local lift = S.grinding and 0.0 or 0.24
    local curPos = S.gemPivot.position
    local ny = curPos.y + ((LAP_Y + contact + lift) - curPos.y) * (1 - exp(-dt * 10))
    local nx = S.grinding and sin(S.t * 45) * 0.005 or 0
    S.gemPivot.position = Vector3(nx, ny, 0)

    placeArm()
    S.gem:Update()
    S.slurry:Update(dt)
    S.spark:Update(dt)
end

function M.Exit()
    Audio.Loop("lap", 0)
    if S then
        if S.gem then S.gem:Destroy() end
        if S.slurry then S.slurry:Destroy() end
        if S.spark then S.spark:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
