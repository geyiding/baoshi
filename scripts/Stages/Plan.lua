-- 设计切工：计算 4 种切工在原石晶体内的最大可容缩放与摆放姿态，金色线框透视预览
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Gem = require("Gem/Gem")
local Cuts = require("Data/Cuts")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local Rough = require("Gem/Rough")
local Judge = require("Core/Judge")
local Economy = require("Core/Economy")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local PI, max = math.pi, math.max

---@type table|nil
local S = nil
---@type table|nil
local page
---@type table<string, table>
local cutBtns = {}

local function fitCut(cut, xtal, seed)
    local cvs = Poly.VerticesOf(Poly.BuildPolytope(cut.planes))
    local xvs = Poly.VerticesOf(Poly.BuildPolytope(xtal))
    local cx, cy, cz = 0, 0, 0
    for _, v in ipairs(xvs) do cx, cy, cz = cx + v.x, cy + v.y, cz + v.z end
    local inv = 1 / max(1, #xvs)
    local c0 = V(cx * inv, cy * inv, cz * inv)

    local rots = {}
    local axes = {
        { 0, 0, 0 }, { PI * 0.5, 0, 0 }, { -PI * 0.5, 0, 0 },
        { PI, 0, 0 }, { 0, 0, PI * 0.5 }, { 0, 0, -PI * 0.5 },
    }
    for _, a in ipairs(axes) do
        for k = 0, 3 do
            rots[#rots + 1] = Poly.Mat4Euler(a[1], k * PI * 0.25, a[3])
        end
    end
    local r = Judge.Rng(seed)
    for _ = 1, 24 do
        rots[#rots + 1] = Poly.Mat4Euler(r() * 6.28, r() * 6.28, r() * 6.28)
    end

    local best = { s = 0, R = rots[1], c = c0 }
    local tmp = {}
    local function tryFit(R, c)
        for i = 1, #cvs do tmp[i] = Poly.TransformPoint(R, cvs[i]) end
        local s = Poly.MaxScaleInside(tmp, xtal, c)
        if s > best.s then
            best = { s = s, R = R, c = c }
        end
    end

    for _, R in ipairs(rots) do tryFit(R, c0) end
    for i = 1, 36 do
        local k = 1 - (i - 1) / 36
        local jr = Poly.Mat4Euler((r() - 0.5) * 0.3 * k, (r() - 0.5) * 0.3 * k, (r() - 0.5) * 0.3 * k)
        local R2 = Poly.Mat4Mul(best.R, jr)
        local c2 = V(best.c.x + (r() - 0.5) * 0.12 * k, best.c.y + (r() - 0.5) * 0.12 * k, best.c.z + (r() - 0.5) * 0.12 * k)
        tryFit(R2, c2)
    end
    best.s = best.s * 0.985
    return best
end

local CUTS_NOTE = {
    round = "圆钻明亮 · 火彩最足",
    oval = "椭圆明亮 · 显台面显大",
    emerald = "祖母绿阶梯 · 保重显深色",
    princess = "公主方 · 四角利落闪耀",
}

local CUT_ORDER = { "round", "oval", "emerald", "princess" }

local function selectCut(id)
    if not S then return end
    S.cutId = id
    for k, btn in pairs(cutBtns) do
        btn:SetStyle({ borderColor = k == id and C.gold or C.line2 })
    end
    local f = S.fits[id]
    if S.ghostNode then S.ghostNode:Remove() end
    local m = Poly.Mat4Mul(Poly.Mat4Translation(f.c.x, f.c.y, f.c.z), Poly.Mat4Mul(f.R, Poly.Mat4Scale(f.s)))
    local planes = Poly.TransformPlanes(f.cut.planes, m)
    local poly = Poly.BuildPolytope(planes)

    local gn = S.spin:CreateChild("GhostWire")
    local cg = gn:CreateComponent("CustomGeometry")
    Poly.FillWireGeometry(cg, poly)
    local wmat = Material:new()
    if wmat:SetSurfaceShader("Shaders/BLGL/WireGhost.shader") then
        wmat:SetShaderParameter("u_color", Variant(Vector4(0.98, 0.82, 0.48, 0.92)))
        cg:SetMaterial(wmat)
    else
        cg:SetMaterial(Gfx.MatUnlit({ 0.95, 0.80, 0.48 }))
    end
    S.ghostNode = gn

    local sp = Species.SPECIES[S.sess.rough.species]
    local mInfo = f.mInfo or Config.CutMasteryInfo(Store.state, id)
    local spec = Cuts.CUT_SPECS[id] or Cuts.CUT_SPECS.round
    S.infoCt = string.format("%.2fct", f.ct)
    S.infoYield = string.format("%d%%", math.floor(f.yield * 100 + 0.5))
    S.infoRisk = mInfo.riskText or "稳妥"
    S.infoRiskWarn = mInfo.riskPct > 18
    S.infoVal = string.format("~%d金", f.estVal or 0)
    if f.order then
        S.noteLine = string.format("委托指定 · %s · 赏%d金", f.order.title, f.order.reward or 0)
    else
        S.noteLine = (spec and spec.tag) or (CUTS_NOTE[id] or sp.note)
    end
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() App.Goto("workshop", {}) end,
    }

    cutBtns = {}
    local row = {}
    for _, id in ipairs(CUT_ORDER) do
        local b = Kit.Btn {
            text = Cuts.CUTS[id].name,
            variant = "secondary",
            flexGrow = 1,
            height = 46,
            paddingHorizontal = 4,
            fontSize = 13,
            onClick = function() selectCut(id) end,
        }
        cutBtns[id] = b
        row[#row + 1] = b
    end

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 5, 2)
            local sp = Species.SPECIES[S.sess.rough.species]
            Draw.Text(vg, w * 0.5, 82, string.format("%s · 原晶 %.2fct", sp.name, S.sess.roughCt or 0), 13, C.text2, "c", "m", "serif", "bold", 1)

            -- 四项切工权衡指标（估重 / 保重 / 工艺风险 / 预估身价）
            local cardY = h - 210
            Draw.PlaqueBox(vg, 14, cardY, w - 28, 58, 10)
            local colW = (w - 28) / 4
            local vals = {
                { S.infoCt or "--", "估重", C.gold },
                { S.infoYield or "--", "保重率", C.paper },
                { S.infoRisk or "--", "工艺风险", S.infoRiskWarn and C.warn or C.jade },
                { S.infoVal or "--", "预估身价", C.gold },
            }
            for i, v in ipairs(vals) do
                local cx = 14 + colW * (i - 0.5)
                Draw.TextFit(vg, cx, cardY + 21, v[1], colW - 8, 13.5, v[3], "c", "m", "sans", "bold")
                Draw.Text(vg, cx, cardY + 41, v[2], 10.5, C.text2, "c", "m", "serif")
            end
            Draw.TextFit(vg, w * 0.5, h - 137, S.noteLine or "", w - 34, 12, C.text2, "c", "m", "serif")
        end,
        onDown = function(x, y)
            if not S then return end
            S.downP = { x = x, y = y }
            S.turn:Start()
        end,
        onMove = function(x, y)
            if not S or not S.downP then return end
            S.turn:Move(x - S.downP.x, y - S.downP.y)
            S.downP = { x = x, y = y }
        end,
        onUp = function()
            if S then S.downP = nil; S.turn:End() end
        end,
    }

    page = UI.Panel {
        id = "planPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute",
                left = 14,
                right = 14,
                bottom = 76,
                flexDirection = "row",
                gap = 6,
                pointerEvents = "box-none",
                children = row,
            },
            UI.Panel {
                position = "absolute",
                left = 20,
                right = 20,
                bottom = 22,
                flexDirection = "row",
                children = {
                    Kit.Btn {
                        text = "开始刻面",
                        variant = "primary",
                        flexGrow = 1,
                        onClick = function()
                            if not S then return end
                            local f = S.fits[S.cutId]
                            S.sess.cutId = S.cutId
                            S.sess.fit = {
                                R = f.R,
                                c = { f.c.x, f.c.y, f.c.z },
                                s = f.s,
                                ct = f.ct,
                                yield = f.yield,
                            }
                            App.Goto("facet", {})
                        end,
                    },
                },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    if not App.session or not App.session.xtal then
        local rough = Rough.MakeRough(4242, { force = (data and data.species) or "sapphire" })
        local r = Judge.Rng((rough.seed * 13 + 1) & 0xFFFFFFFF)
        local planes = Cuts.CrystalHabit(rough.habit, r)
        local scaled = {}
        for _, p in ipairs(planes) do scaled[#scaled + 1] = { n = p.n, d = p.d * rough.size * 0.8, tier = p.tier } end
        scaled = Poly.TransformPlanes(scaled, Poly.Mat4Euler(0.4, 0.3, 0.2))
        local xtalVol = Poly.VolumeOf(Poly.BuildPolytope(scaled))
        local xtal = {}
        for _, p in ipairs(scaled) do xtal[#xtal + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d, tier = p.tier } end
        App.session = {
            rough = rough, crackInside = false, xtal = xtal, xtalVol = xtalVol,
            roughCt = xtalVol * (Config.ROUGH_MM ^ 3) * 1e-3 * Species.SPECIES[rough.species].density / 0.2,
        }
    end

    local sess = App.session
    local xtal = {}
    for _, p in ipairs(sess.xtal) do
        xtal[#xtal + 1] = { n = V(p.n[1], p.n[2], p.n[3]), d = p.d, tier = p.tier, polish = 0.65 }
    end

    local root = Gfx.scene:CreateChild("PlanStage")
    Bench.Setup(root, { cam = { 0, 1.4, -6.4 }, look = { 0, 0.2, 0 }, fov = 38, floorY = -1.0, shadowR = 1.25 })

    local spin = root:CreateChild("PlanSpin")
    spin.position = Vector3(0, 0.35, 0)

    local rough = sess.rough
    local gem = Gem.new(spin, { species = rough.species, sat = rough.sat, clarity = rough.clarity, seed = rough.seed, planes = xtal })
    local vs = Poly.VerticesOf(Poly.BuildPolytope(xtal))
    local ext = 0.0
    for _, v in ipairs(vs) do ext = max(ext, math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)) end
    gem:SetClarity(rough.clarity, rough.seed, ext)
    if rough.rare == "galaxy" then gem:SetGalaxy(rough.seed, ext) end
    if sess.crack then
        gem:AddCrack(V(sess.crack.n[1], sess.crack.n[2], sess.crack.n[3]), V(sess.crack.c[1], sess.crack.c[2], sess.crack.c[3]), sess.crack.r)
    end
    gem:SetLight(0.75)

    local fits = {}
    local sp = Species.SPECIES[rough.species]
    local bestId, bestVal = "round", -1
    for _, id in ipairs(CUT_ORDER) do
        local cut = Cuts.NormalizeCut(Cuts.CUTS[id].make())
        local f = fitCut(cut, xtal, (rough.seed + #id * 31) & 0xFFFFFFFF)
        local vol = Poly.VolumeOf(Poly.BuildPolytope(cut.planes)) * (f.s ^ 3)
        f.cut = cut
        f.yield = vol / max(1e-6, sess.xtalVol)
        f.ct = vol * (Config.ROUGH_MM ^ 3) * 1e-3 * sp.density / 0.2
        f.estVal = Judge.EstimatePlanValue(rough, id, f.ct, sess.crackInside)
        f.mInfo = Config.CutMasteryInfo(Store.state, id)
        f.order = Economy.FindOrderForCut(rough.species, id)
        fits[id] = f
        local rankScore = f.estVal + (f.order and 800 or 0)
        if rankScore > bestVal then bestVal = rankScore; bestId = id end
    end

    for _, id in ipairs(CUT_ORDER) do
        local tag = fits[id].order and "·委" or (id == bestId and "*" or "")
        cutBtns[id]:SetText(Cuts.CUTS[id].name .. tag)
    end

    S = {
        root = root,
        sess = sess,
        spin = spin,
        gem = gem,
        fits = fits,
        turn = Bench.Turn.new(spin, { mode = "trackball", yaw = 0, pitch = -14, auto = 0.0 }),
    }
    selectCut(bestId)
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.turn:Update(dt)
    S.gem:Update()
end

function M.Exit()
    if S then
        if S.gem then S.gem:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
