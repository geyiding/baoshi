-- 翡翠成型与水抛：自动磨轮去棱读条衔接盘擦抛光起莹（零繁琐手工控温）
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
local Tex = require("Core/Tex")
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local Judge = require("Core/Judge")
local Poly = require("Gem/Poly")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, abs, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.abs, math.sqrt, math.pi

local AUTO_GRIND_DUR = 2.4

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, finishBtn, flipBtn, actionRow

local function makeGrindWheel(parent)
    local n = parent:CreateChild("GrindWheel")
    local cg = n:CreateComponent("CustomGeometry")
    local segs, r = 36, 0.44
    local hy = 0.05
    local mat = Gfx.MatTex(Tex.Lap("steel"), 0.24, 0.72, { 0.86, 0.91, 0.96 })
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local up = Vector3(0, 1, 0)
    local down = Vector3(0, -1, 0)
    for i = 0, segs - 1 do
        local a0 = (i / segs) * PI * 2
        local a1 = ((i + 1) / segs) * PI * 2
        local c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
        -- 顶面
        cg:DefineVertex(Vector3(0, hy, 0)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(Vector3(c1 * r, hy, s1 * r)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + c1 * 0.45, 0.5 + s1 * 0.45))
        cg:DefineVertex(Vector3(c0 * r, hy, s0 * r)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + c0 * 0.45, 0.5 + s0 * 0.45))
        -- 底面
        cg:DefineVertex(Vector3(0, -hy, 0)); cg:DefineNormal(down); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(Vector3(c0 * r, -hy, s0 * r)); cg:DefineNormal(down); cg:DefineTexCoord(Vector2(0.5 + c0 * 0.45, 0.5 + s0 * 0.45))
        cg:DefineVertex(Vector3(c1 * r, -hy, s1 * r)); cg:DefineNormal(down); cg:DefineTexCoord(Vector2(0.5 + c1 * 0.45, 0.5 + s1 * 0.45))
        -- 侧缘倒角壁
        local n0, n1 = Vector3(c0, 0, s0), Vector3(c1, 0, s1)
        cg:DefineVertex(Vector3(c0 * r, -hy, s0 * r)); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 0))
        cg:DefineVertex(Vector3(c0 * r, hy, s0 * r)); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 1))
        cg:DefineVertex(Vector3(c1 * r, hy, s1 * r)); cg:DefineNormal(n1); cg:DefineTexCoord(Vector2((i + 1) / segs, 1))
        cg:DefineVertex(Vector3(c0 * r, -hy, s0 * r)); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 0))
        cg:DefineVertex(Vector3(c1 * r, hy, s1 * r)); cg:DefineNormal(n1); cg:DefineTexCoord(Vector2((i + 1) / segs, 1))
        cg:DefineVertex(Vector3(c1 * r, -hy, s1 * r)); cg:DefineNormal(n1); cg:DefineTexCoord(Vector2((i + 1) / segs, 0))
    end
    cg:Commit()
    cg:SetMaterial(mat)

    -- 中央金属轴毂
    local hub = n:CreateChild("WheelHub")
    local hcg = hub:CreateComponent("CustomGeometry")
    local hr, hhy = 0.12, 0.07
    local hubMat = Gfx.MatMetal({ 0.82, 0.85, 0.90 }, 0.18)
    hcg:SetNumGeometries(1)
    hcg:BeginGeometry(0, TRIANGLE_LIST)
    for i = 0, 19 do
        local a0 = (i / 20) * PI * 2
        local a1 = ((i + 1) / 20) * PI * 2
        local c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
        hcg:DefineVertex(Vector3(0, hhy, 0)); hcg:DefineNormal(up)
        hcg:DefineVertex(Vector3(c1 * hr, hhy, s1 * hr)); hcg:DefineNormal(up)
        hcg:DefineVertex(Vector3(c0 * hr, hhy, s0 * hr)); hcg:DefineNormal(up)
        local n0, n1 = Vector3(c0, 0, s0), Vector3(c1, 0, s1)
        hcg:DefineVertex(Vector3(c0 * hr, -hhy, s0 * hr)); hcg:DefineNormal(n0)
        hcg:DefineVertex(Vector3(c0 * hr, hhy, s0 * hr)); hcg:DefineNormal(n0)
        hcg:DefineVertex(Vector3(c1 * hr, hhy, s1 * hr)); hcg:DefineNormal(n1)
        hcg:DefineVertex(Vector3(c0 * hr, -hhy, s0 * hr)); hcg:DefineNormal(n0)
        hcg:DefineVertex(Vector3(c1 * hr, hhy, s1 * hr)); hcg:DefineNormal(n1)
        hcg:DefineVertex(Vector3(c1 * hr, -hhy, s1 * hr)); hcg:DefineNormal(n1)
    end
    hcg:Commit()
    hcg:SetMaterial(hubMat)

    n.position = Vector3(0.76, 0.62, -0.22)
    n.rotation = Quaternion(28, 0, -25)
    return n
end

local function sdRoundBox2(px, py, bx, by, r)
    local qx = abs(px) - bx + r
    local qy = abs(py) - by + r
    local mx, my = max(qx, 0), max(qy, 0)
    return sqrt(mx * mx + my * my) + min(max(qx, qy), 0) - r
end

local function sdRoundBox3(px, py, pz, bx, by, bz, r)
    local qx = abs(px) - bx + r
    local qy = abs(py) - by + r
    local qz = abs(pz) - bz + r
    local mx, my, mz = max(qx, 0), max(qy, 0), max(qz, 0)
    return sqrt(mx * mx + my * my + mz * mz) + min(max(qx, max(qy, qz)), 0) - r
end

local function jadeSDF(px, py, pz, kind)
    if kind == "bangle" then
        local qx = sqrt(px * px + pz * pz) - 1.0
        return sqrt(qx * qx + py * py) - 0.17
    elseif kind == "buckle" then
        return sdRoundBox2(sqrt(px * px + pz * pz) - 0.66, py, 0.34, 0.15, 0.13)
    elseif kind == "plaque" then
        return sdRoundBox3(px, py, pz, 0.62, 0.16, 0.92, 0.08)
    elseif kind == "seal" then
        return sdRoundBox3(px, py, pz, 0.46, 0.36, 0.86, 0.05)
    else
        local rx, ry, rz = 1.0, 0.5, 0.75
        local kx, ky, kz = px / rx, py / ry, pz / rz
        local k0 = sqrt(kx * kx + ky * ky + kz * kz)
        local k1x, k1y, k1z = px / (rx * rx), py / (ry * ry), pz / (rz * rz)
        local k1 = sqrt(k1x * k1x + k1y * k1y + k1z * k1z)
        local e = k0 * (k0 - 1.0) / max(k1, 1e-4)
        return max(e, -py - 0.02)
    end
end

-- 精确 SDF 射线步进命中检测：绝不吞掉周边空白区与中孔的旋转手势
local function rayHitJadeSDF(x, y, w, h)
    if not S or not S.jp or not S.jp.node then return nil end
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray then return nil end
    ---@type Vector3
    local o = S.jp.node:WorldToLocal(ray.origin)
    ---@type Vector3
    local p1 = S.jp.node:WorldToLocal(ray.origin + ray.direction)
    ---@type Vector3
    local d = (p1 - o).normalized

    local Rb = S.kind == "bangle" and 1.24 or (S.kind == "plaque" and 1.16 or 1.08)
    local b = o:DotProduct(d)
    local c = o:DotProduct(o) - Rb * Rb
    local disc = b * b - c
    if disc < 0 then return nil end
    local sdisc = sqrt(disc)
    local t0 = max(0.01, -b - sdisc)
    local t1 = -b + sdisc
    if t1 <= t0 then return nil end

    local t = t0
    for _ = 1, 24 do
        local px, py, pz = o.x + d.x * t, o.y + d.y * t, o.z + d.z * t
        local sd = jadeSDF(px, py, pz, S.kind)
        if sd <= 0.045 then
            local len = max(1e-4, sqrt(px * px + py * py + pz * pz))
            return Vector3(px / len, py / len, pz / len)
        end
        t = t + max(0.03, sd * 0.8)
        if t > t1 then break end
    end
    return nil
end

local function goReveal()
    if not S or S.finishing then return end
    S.finishing = true
    S.rubbing = false
    S.turning = false
    S.down = nil
    Audio.Loop("rub", 0)
    finishBtn:SetDisabled(true)
    if flipBtn then flipBtn:SetDisabled(true) end

    local pol = max(0.5, S.jp:Polish())
    local r = S.rough
    local pieceRecords, outcomes = {}, {}
    for _, p in ipairs(S.prePieces or {}) do pieceRecords[#pieceRecords + 1] = p end
    for _, o in ipairs(S.preOutcomes or {}) do outcomes[#outcomes + 1] = o end
    for _, it in ipairs(S.items) do
        local ev = it.eval or { green = 0.74, cotton = r.J.cotton, dirt = 0, moss = 0, cracked = false, crackCount = 0 }
        local metalId = nil
        local cCnt = ev.crackCount or (ev.cracked and 1 or 0)
        local majC = ev.majorCracks or 0
        local minC = ev.minorCracks or 0
        local outcome = Judge.JudgeJade({
            stone = r.stone or "jade",
            zhong = r.zhong,
            hue = r.hue,
            green = ev.green,
            cotton = ev.cotton,
            dirt = ev.dirt or 0,
            moss = ev.moss or 0,
            cracked = ev.cracked or (cCnt > 0),
            crackCount = cCnt,
            majorCracks = majC,
            minorCracks = minC,
            phenom = r.phenom,
            polish = pol,
            shape = 1.0,
            product = it.kind,
            metal = metalId,
            relicMul = r.relicMul,
        })
        local finalPrice = floor(outcome.value * Config.SaleMultiplier(Store.state) + 0.5)
        outcome.value = finalPrice
        local baseName = JadeData.JadeName({ stone = r.stone or "jade", hue = r.hue, zhong = r.zhong, green = ev.green, product = it.kind, metal = metalId })
        local phName = outcome.phenomName
        local recName = phName and not baseName:find(phName, 1, true) and (phName .. baseName) or baseName
        local rec = {
            id = Store.NewId(),
            kind = "jade",
            stone = r.stone or "jade",
            product = it.kind,
            hue = r.hue,
            zhong = r.zhong,
            green = ev.green,
            cotton = ev.cotton,
            dirt = ev.dirt or 0,
            moss = ev.moss or 0,
            cracked = ev.cracked or (cCnt > 0),
            crackCount = cCnt,
            majorCracks = majC,
            minorCracks = minC,
            crack = r.crack,
            cracks = r.cracks,
            metal = nil,
            phenom = r.phenom,
            phenomName = phName,
            originId = r.originId,
            originName = r.originName,
            costPaid = r.costPaid,
            partner = r.partner,
            relicMul = r.relicMul,
            relicTag = r.relicTag,
            polish = pol,
            shape = 1.0,
            seed = r.seed,
            J = r.J,
            toRough = it.M,
            grade = outcome.grade,
            score = outcome.q,
            price = finalPrice,
            unique = outcome.unique,
            name = recName,
        }
        pieceRecords[#pieceRecords + 1] = rec
        outcomes[#outcomes + 1] = outcome
        Store.state.stats.jadeCut = (Store.state.stats.jadeCut or 0) + 1
        if outcome.unique then Store.state.stats.unique = (Store.state.stats.unique or 0) + 1 end
    end
    Store.MarkDirty()
    App.Goto("reveal", {
        piece = pieceRecords[1],
        outcome = outcomes[1],
        pieces = pieceRecords,
        outcomes = outcomes,
    })
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() App.Goto("workshop", {}) end,
    }

    flipBtn = Kit.Btn {
        text = "翻面",
        variant = "secondary",
        width = 86,
        height = 46,
        paddingHorizontal = 6,
        onClick = function()
            if not S or S.finishing or not S.turn then return end
            local q0 = S.turn.q
            local camU = Gfx.cameraNode and Gfx.cameraNode.worldUp or Vector3.UP
            local q1 = (Quaternion(180, camU) * q0):Normalized()
            Audio.Play("whoosh", 0.55)
            Task.Run("jadeflip", function()
                Task.Tween(0.32, function(k)
                    if S and S.turn then
                        S.turn:SetQuaternion(q0:Slerp(q1, k))
                    end
                end)
            end)
        end,
    }

    finishBtn = Kit.Btn {
        text = "抛光至少50%可鉴定",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        onClick = function()
            if not S then return end
            if S.jp:Polish() >= 0.50 then
                goReveal()
            end
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 3, 3)
            local info = JadeData.PRODUCTS[S.kind]
            if S.phase == "shape" then
                local title = #S.items > 1
                    and string.format("%s等%d件 · 磨轮自动成型", info.name, #S.items)
                    or string.format("%s · 磨轮自动成型", info.name)
                Draw.Text(vg, w * 0.5, 82, title, 13, C.text2, "c", "m", "serif", "bold", 1)

                local cardY = h - 96
                local bw = w - 68
                local bx = 34
                local doneFrac = max(0.0, min(1.0, 1.0 - (S.blank or 0.0)))
                Draw.Text(vg, bx, cardY + 4, string.format("磨轮成型 %d%%", floor(doneFrac * 100 + 0.5)), 12.5, C.paper, "l", "m", "sans", "bold")
                Draw.Text(vg, bx + bw, cardY + 4, "正在自动去棱修型…", 11.5, C.text2, "r", "m", "serif")
                Draw.RoundRect(vg, bx, cardY + 20, bw, 12, 6, nvgRGBA(18, 14, 12, 230), nvgRGBA(201, 166, 107, 95), 1)
                if doneFrac > 0.01 then
                    Draw.RoundRect(vg, bx + 1, cardY + 21, max(6, (bw - 2) * doneFrac), 10, 5, Theme.Nvg(C.jade, 230))
                end
                return
            end

            local title = #S.items > 1
                and string.format("%s等%d件 · 水抛起莹", info.name, #S.items)
                or string.format("%s · 水抛起莹", info.name)
            Draw.Text(vg, w * 0.5, 82, title, 13, C.text2, "c", "m", "serif", "bold", 1)

            local cardY = h - 134
            local bw = w - 68
            local bx = 34
            local pol = S.jp:Polish()
            Draw.Text(vg, bx, cardY + 4, string.format("水抛度 %d%%", floor(pol * 100 + 0.5)), 12.5, C.paper, "l", "m", "sans", "bold")
            Draw.Text(vg, bx + bw, cardY + 4, pol >= 0.50 and "可鉴定或继续盘透" or "拖玉身抛光，拖空白自由转", 11.5, C.text2, "r", "m", "serif")
            Draw.RoundRect(vg, bx, cardY + 20, bw, 12, 6, nvgRGBA(18, 14, 12, 230), nvgRGBA(201, 166, 107, 95), 1)
            if pol > 0.01 then
                Draw.RoundRect(vg, bx + 1, cardY + 21, max(6, (bw - 2) * pol), 10, 5, Theme.Nvg(pol >= 0.85 and C.jade or C.gold, 225))
            end
        end,
        onDown = function(x, y, w, h)
            if not S or S.finishing or S.phase ~= "polish" then return end
            S.down = { x = x, y = y, lastX = x, lastY = y }
            local hit = rayHitJadeSDF(x, y, w, h)
            if hit then
                S.rubbing = true
                S.jp:RubDir(hit, 0.25, 0.16)
                Audio.Loop("rub", 0.42)
            else
                S.turning = true
                S.turn:Start()
            end
        end,
        onMove = function(x, y, w, h)
            if not S or not S.down or S.finishing or S.phase ~= "polish" then return end
            if S.rubbing then
                local hit = rayHitJadeSDF(x, y, w, h)
                if hit then
                    local changed = S.jp:RubDir(hit, 0.24, 0.16)
                    if changed > 0 and S.sparks and math.random() < 0.35 then
                        S.sparks:Emit(S.jp.node:LocalToWorld(hit * 0.9), 2, { speed = 0.7, up = 0.2, life = 0.45 })
                    end
                    local pol = S.jp:Polish()
                    if not S.polReady and pol >= 0.50 then
                        S.polReady = true
                        finishBtn:SetDisabled(false)
                        finishBtn:SetText(#S.items > 1 and string.format("鉴定 (%d件)", #S.items) or "送去鉴定")
                        Audio.Play("meet")
                    end
                    if pol >= 0.965 and not S.polMaxToast then
                        S.polMaxToast = true
                        Kit.ShowToast("抛光透亮，起莹起胶")
                        Audio.Play("sparkle")
                        goReveal()
                    end
                end
            elseif S.turning then
                S.turn:Move(x - S.down.lastX, y - S.down.lastY)
                S.down.lastX = x
                S.down.lastY = y
            end
        end,
        onUp = function()
            if not S then return end
            S.rubbing = false
            Audio.Loop("rub", 0)
            if S.turning then
                S.turn:End()
                S.turning = false
            end
            S.down = nil
        end,
    }

    actionRow = UI.Panel {
        position = "absolute",
        left = 18,
        right = 18,
        bottom = 24,
        flexDirection = "row",
        gap = 8,
        pointerEvents = "box-none",
        children = { flipBtn, finishBtn },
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
            actionRow,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local rough = data.rough or JadeData.MakeJadeRough(421, { zhong = 0.78, hue = "green", colorAmt = 0.72 })
    local items = data.items
    if not items or #items == 0 then
        local kind = data.kind or "buckle"
        local matM = data.M or Poly.MatIdentity()
        local ev = data.eval or { green = 0.74, cotton = rough.J.cotton, cracked = false, value = 600 }
        items = { { kind = kind, M = matM, eval = ev } }
    end

    -- 选最高估价一件作为成型/手抛主件展示
    local hero = items[1]
    for _, it in ipairs(items) do
        if (it.eval and it.eval.value or 0) > (hero.eval and hero.eval.value or 0) then
            hero = it
        end
    end

    local startPhase = (data.qaPhase == "polish") and "polish" or "shape"
    local startBlank = (startPhase == "shape") and 1.0 or 0.0

    local root = Gfx.scene:CreateChild("JadeShapeStage")
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, 1.15, -6.2 }, look = { 0, 0.05, 0 }, fov = 38, floor = "wood", floorY = -1.32 })

    local spin = root:CreateChild("JadeShapeSpin")
    spin.position = Vector3(0, 0.14, 0)
    local jp = JadeMat.CreatePiece(spin, rough, { kind = hero.kind, toRough = hero.M, polish = 0.0, blank = startBlank, steps = 20 })
    jp.node.scale = Vector3(0.92, 0.92, 0.92)

    local wheel = makeGrindWheel(root)
    wheel:SetDeepEnabled(startPhase == "shape")

    local turn = Bench.Turn.new(spin, { mode = "trackball", yaw = 0, pitch = -26, auto = 0.0 })
    local sparks = Fx.Puffs.new(root, { max = 48, size = 0.14, color = { 0.86, 0.96, 1.0 }, additive = true, opacity = 0.9, drag = 2.0, gravity = 1.5 })

    S = {
        root = root,
        spin = spin,
        jp = jp,
        wheel = wheel,
        turn = turn,
        sparks = sparks,
        rough = rough,
        kind = hero.kind,
        M = hero.M,
        eval = hero.eval,
        items = items,
        prePieces = data.prePieces or {},
        preOutcomes = data.preOutcomes or {},
        phase = startPhase,
        blank = startBlank,
        grindT = 0.0,
        wheelRot = 0.0,
        polReady = false,
        polMaxToast = false,
        finishing = false,
    }
    if startPhase == "shape" then
        if actionRow then actionRow:SetVisible(false) end
        Audio.Loop("grind", 0.36)
    else
        if actionRow then actionRow:SetVisible(true) end
        if flipBtn then flipBtn:SetDisabled(false) end
        finishBtn:SetText("抛光至少50%可鉴定")
        finishBtn:SetDisabled(true)
    end
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if S.phase == "shape" then
        S.wheelRot = (S.wheelRot + dt * 900.0) % 360.0
        if S.wheel then S.wheel.rotation = Quaternion(28, S.wheelRot, -25) end
        S.grindT = S.grindT + dt
        local frac = min(1.0, S.grindT / AUTO_GRIND_DUR)
        S.blank = 1.0 - frac
        S.jp:SetBlank(S.blank)
        if S.sparks and math.random() < 0.55 then
            S.sparks:Emit(Vector3(0.22, 0.24, -0.16), 2, { speed = 1.8, up = 0.5, life = 0.32 })
        end
        if frac >= 1.0 then
            S.phase = "polish"
            S.blank = 0.0
            S.jp:SetBlank(0.0)
            S.rubbing = false
            S.turning = false
            S.down = nil
            if S.turn then S.turn.auto = 0.0 end
            Audio.Loop("grind", 0)
            Audio.Loop("rub", 0)
            Audio.Play("meet")
            if S.wheel then S.wheel:SetDeepEnabled(false) end
            if actionRow then actionRow:SetVisible(true) end
            if flipBtn then flipBtn:SetDisabled(false) end
            finishBtn:SetText("抛光至少50%可鉴定")
            finishBtn:SetDisabled(true)
        end
    end
    if S.turn then S.turn:Update(dt) end
    if S.jp then S.jp:Update() end
    if S.sparks then S.sparks:Update(dt) end
end

function M.Exit()
    Task.Cancel("jadeflip")
    Audio.Loop("grind", 0)
    Audio.Loop("rub", 0)
    if actionRow then actionRow:SetVisible(false) end
    if S then
        if S.jp then S.jp:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        finishBtn = finishBtn,
        actionRow = actionRow,
    }
end

return M
