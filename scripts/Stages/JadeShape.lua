-- 翡翠成型与水抛：第一段控温磨去毛坯棱角，第二段盘擦抛光起莹起胶
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Fx = require("Core/Fx")
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local Judge = require("Core/Judge")
local Tex = require("Core/Tex")
local Poly = require("Gem/Poly")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.sqrt, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, finishBtn

local function makeGrindWheel(parent)
    local n = parent:CreateChild("GrindWheel")
    local cg = n:CreateComponent("CustomGeometry")
    local segs, r = 36, 0.42
    local mat = Gfx.MatTex(Tex.Lap("steel"), 0.25, 0.72, { 0.8, 0.85, 0.9 })
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local up = Vector3(0, 1, 0)
    for i = 0, segs - 1 do
        local a0 = (i / segs) * PI * 2
        local a1 = ((i + 1) / segs) * PI * 2
        cg:DefineVertex(Vector3(0, 0.08, 0)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(Vector3(cos(a1) * r, 0.08, sin(a1) * r)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + cos(a1) * 0.45, 0.5 + sin(a1) * 0.45))
        cg:DefineVertex(Vector3(cos(a0) * r, 0.08, sin(a0) * r)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + cos(a0) * 0.45, 0.5 + sin(a0) * 0.45))
    end
    cg:Commit()
    cg:SetMaterial(mat)
    n.position = Vector3(0.76, 0.62, -0.22)
    n.rotation = Quaternion(28, 0, -25)
    return n
end

local function rayHitSphere(x, y, w, h)
    if not S or not S.jp then return nil end
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray then return nil end
    ---@type Vector3
    local o = S.jp.node:WorldToLocal(ray.origin)
    ---@type Vector3
    local p1 = S.jp.node:WorldToLocal(ray.origin + ray.direction)
    ---@type Vector3
    local d = (p1 - o).normalized
    local R = 1.25
    local b = o:DotProduct(d)
    local c = o:DotProduct(o) - R * R
    local disc = b * b - c
    if disc < 0 then return nil end
    local t = -b - sqrt(disc)
    if t < 0 then t = -b + sqrt(disc) end
    if t < 0 then return nil end
    ---@type Vector3
    local hitVec = (o + d * t).normalized
    return hitVec
end

local function goReveal()
    if not S or S.finishing then return end
    S.finishing = true
    finishBtn:SetDisabled(true)
    local pol = max(0.5, S.jp:Polish())
    local r = S.rough
    local ev = S.eval
    local outcome = Judge.JudgeJade({
        zhong = r.zhong,
        hue = r.hue,
        green = ev.green,
        cotton = ev.cotton,
        cracked = ev.cracked or S.fireCracked,
        polish = pol,
        shape = S.shapeQ,
        product = S.kind,
        metal = (S.kind == "cabochon") and "gold" or nil,
    })
    local finalPrice = floor(outcome.value * Config.SaleMultiplier(Store.state) + 0.5)
    outcome.value = finalPrice

    local pieceRecord = {
        id = Store.NewId(),
        kind = "jade",
        product = S.kind,
        hue = r.hue,
        zhong = r.zhong,
        green = ev.green,
        cotton = ev.cotton,
        cracked = ev.cracked or S.fireCracked,
        polish = pol,
        shape = S.shapeQ,
        seed = r.seed,
        J = r.J,
        toRough = S.M,
        grade = outcome.grade,
        score = outcome.q,
        price = finalPrice,
        unique = outcome.unique,
        name = JadeData.JadeName({ hue = r.hue, zhong = r.zhong, green = ev.green, product = S.kind, metal = (S.kind == "cabochon") and "gold" or nil }),
    }

    Store.state.stats.jadeCut = (Store.state.stats.jadeCut or 0) + 1
    if outcome.unique then Store.state.stats.unique = (Store.state.stats.unique or 0) + 1 end
    Store.MarkDirty()
    App.Goto("reveal", { piece = pieceRecord, outcome = outcome })
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "展柜",
        onBack = function() App.Goto("cabinet", {}) end,
    }

    finishBtn = Kit.Btn {
        text = "长按石面磨坯成型",
        variant = "secondary",
        width = "100%",
        height = 46,
        onClick = function()
            if not S then return end
            if S.phase == "polish" and S.jp:Polish() >= 0.50 then
                goReveal()
            end
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 3, 3)
            local info = JadeData.PRODUCTS[S.kind]
            local phaseName = S.phase == "shape" and "成型去棱 · 长按磨制防过热" or "水抛增亮 · 来回盘擦起莹"
            Draw.Text(vg, w * 0.5, 82, string.format("%s · %s", info.name, phaseName), 13, C.text2, "c", "m", "serif", "bold", 1)

            local cardY = h - 166
            local bw = w - 68
            local bx = 34
            if S.phase == "shape" then
                local doneFrac = 1.0 - S.blank
                Draw.Text(vg, bx, cardY, string.format("成型 %d%%", floor(doneFrac * 100 + 0.5)), 12, C.paper, "l", "m", "sans", "bold")
                Draw.Text(vg, bx + bw, cardY, S.heat > 0.72 and "磨温偏高，松手散热" or "磨盘温控", 11.5, S.heat > 0.72 and C.warn or C.text2, "r", "m", "serif")
                Draw.RoundRect(vg, bx, cardY + 14, bw, 10, 5, nvgRGBA(18, 14, 12, 230), nvgRGBA(201, 166, 107, 90), 1)
                Draw.RoundRect(vg, bx + 1, cardY + 15, max(6, (bw - 2) * doneFrac), 8, 4, Theme.Nvg(C.jade, 225))

                -- 温度条
                Draw.RoundRect(vg, bx, cardY + 32, bw, 8, 4, nvgRGBA(18, 14, 12, 220))
                if S.heat > 0.02 then
                    local hc = S.heat > 0.75 and C.danger or C.warn
                    Draw.RoundRect(vg, bx + 1, cardY + 33, max(4, (bw - 2) * min(1, S.heat)), 6, 3, Theme.Nvg(hc, 230))
                end
            else
                local pol = S.jp:Polish()
                Draw.Text(vg, bx, cardY + 4, string.format("水抛度 %d%%", floor(pol * 100 + 0.5)), 12.5, C.paper, "l", "m", "sans", "bold")
                Draw.Text(vg, bx + bw, cardY + 4, pol >= 0.50 and "可鉴定或继续盘透" or "拖石身抛光，拖空白转动", 11.5, C.text2, "r", "m", "serif")
                Draw.RoundRect(vg, bx, cardY + 20, bw, 12, 6, nvgRGBA(18, 14, 12, 230), nvgRGBA(201, 166, 107, 95), 1)
                if pol > 0.01 then
                    Draw.RoundRect(vg, bx + 1, cardY + 21, max(6, (bw - 2) * pol), 10, 5, Theme.Nvg(pol >= 0.85 and C.jade or C.gold, 225))
                end
            end
        end,
        onDown = function(x, y, w, h)
            if not S then return end
            S.down = { x = x, y = y, lastX = x, lastY = y }
            if S.phase == "shape" then
                S.grinding = true
                Audio.Loop("grind", 0.45)
            else
                local hit = rayHitSphere(x, y, w, h)
                if hit then
                    S.rubbing = true
                    S.jp:RubDir(hit, 0.25, 0.16)
                    Audio.Loop("rub", 0.42)
                else
                    S.turning = true
                    S.turn:Start()
                end
            end
        end,
        onMove = function(x, y, w, h)
            if not S or not S.down then return end
            if S.phase == "polish" then
                if S.rubbing then
                    local hit = rayHitSphere(x, y, w, h)
                    if hit then
                        local changed = S.jp:RubDir(hit, 0.22, 0.16)
                        if changed > 0 and S.sparks and math.random() < 0.35 then
                            S.sparks:Emit(S.jp.node:LocalToWorld(hit * 0.9), 2, { speed = 0.7, up = 0.2, life = 0.45 })
                        end
                        if not S.polReady and S.jp:Polish() >= 0.50 then
                            S.polReady = true
                            finishBtn:SetDisabled(false)
                            finishBtn:SetText("送去鉴定")
                            Audio.Play("meet")
                        end
                        if S.jp:Polish() >= 0.965 and not S.polMaxToast then
                            S.polMaxToast = true
                            Kit.ShowToast("抛光透亮，起莹起胶")
                            Audio.Play("sparkle")
                        end
                    end
                elseif S.turning then
                    S.turn:Move(x - S.down.lastX, y - S.down.lastY)
                    S.down.lastX = x
                    S.down.lastY = y
                end
            end
        end,
        onUp = function()
            if not S then return end
            S.grinding = false
            S.rubbing = false
            Audio.Loop("grind", 0)
            Audio.Loop("rub", 0)
            if S.turning then
                S.turn:End()
                S.turning = false
            end
            S.down = nil
        end,
    }

    page = UI.Panel {
        id = "jadeShapePage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute",
                left = 18,
                right = 18,
                bottom = 24,
                pointerEvents = "box-none",
                children = { finishBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local rough = data.rough or JadeData.MakeJadeRough(421, { zhong = 0.78, hue = "green", colorAmt = 0.72 })
    local kind = data.kind or "buckle"
    local matM = data.M or Poly.MatIdentity()
    local ev = data.eval or { green = 0.74, cotton = rough.J.cotton, cracked = false }

    local root = Gfx.scene:CreateChild("JadeShapeStage")
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, 1.25, -6.5 }, look = { 0, 0.05, 0 }, fov = 38, floor = "wood", floorY = -1.32 })

    local spin = root:CreateChild("JadeShapeSpin")
    spin.position = Vector3(0, 0.14, 0)
    local jp = JadeMat.CreatePiece(spin, rough, { kind = kind, toRough = matM, polish = 0.0, blank = 1.0, steps = 20 })
    jp.node.scale = Vector3(0.88, 0.88, 0.88)

    local wheel = makeGrindWheel(root)
    local turn = Bench.Turn.new(spin, { yaw = 18, pitch = -28, auto = 22.0 })
    local sparks = Fx.Puffs.new(root, { max = 48, size = 0.14, color = { 0.86, 0.96, 1.0 }, additive = true, opacity = 0.9, drag = 2.0, gravity = 1.5 })

    S = {
        root = root,
        spin = spin,
        jp = jp,
        wheel = wheel,
        turn = turn,
        sparks = sparks,
        rough = rough,
        kind = kind,
        M = matM,
        eval = ev,
        phase = "shape",
        blank = 1.0,
        heat = 0.0,
        shapeQ = 1.0,
        fireCracked = false,
        wheelRot = 0,
        polReady = false,
        polMaxToast = false,
    }
    finishBtn:SetText("按住石面磨坯成型")
    finishBtn:SetDisabled(true)
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if S.phase == "shape" then
        S.wheelRot = S.wheelRot + dt * (S.grinding and 960 or 180)
        if S.wheel then S.wheel.rotation = Quaternion(28, S.wheelRot, -25) end
        if S.grinding then
            S.blank = max(0.0, S.blank - dt * 0.34)
            S.jp:SetBlank(S.blank)
            S.heat = min(1.0, S.heat + dt * 0.28)
            if S.sparks and math.random() < 0.55 then
                S.sparks:Emit(Vector3(0.15, 0.22, -0.15), 2, { speed = 1.8, up = 0.5, life = 0.3 })
            end
            if S.heat >= 1.0 then
                Audio.Play("crack")
                S.fireCracked = true
                S.shapeQ = max(0.45, S.shapeQ - 0.22)
                S.heat = 0.65
                S.grinding = false
                Audio.Loop("grind", 0)
                Kit.ShowToast("过热起火裂，轻点散热", true)
            end
            if S.blank <= 0.005 then
                S.blank = 0.0
                S.jp:SetBlank(0.0)
                S.phase = "polish"
                S.grinding = false
                S.rubbing = false
                S.turning = false
                S.down = nil
                S.heat = 0.0
                Audio.Loop("grind", 0)
                Audio.Loop("rub", 0)
                Audio.Play("meet")
                if S.wheel then S.wheel:SetEnabled(false) end
                S.turn.auto = 0
                finishBtn:SetText("抛光至少50%可鉴定")
                finishBtn:SetDisabled(true)
                Kit.ShowToast("成型完成，盘擦抛光")
            end
        else
            S.heat = max(0.0, S.heat - dt * 0.55)
        end
    end

    if S.turn then S.turn:Update(dt) end
    if S.jp then S.jp:Update() end
    if S.sparks then S.sparks:Update(dt) end
end

function M.Exit()
    Audio.Loop("grind", 0)
    Audio.Loop("rub", 0)
    if S then
        if S.jp then S.jp:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M