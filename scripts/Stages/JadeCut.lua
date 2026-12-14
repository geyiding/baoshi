-- 翡翠切石（擦窗 / 打灯 / 线锯切片）：外皮线索研判 -> 开窗打灯 -> 一刀定输赢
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
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local Boulder = require("Jade/Boulder")
local Pick = require("Jade/Pick")
local Tex = require("Core/Tex")
local Poly = require("Gem/Poly")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local min, max, floor, sin, cos, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.sqrt, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, nextBtn
---@type table<string, table>
local toolBtns = {}

local function makeSawDisc(parent)
    local n = parent:CreateChild("SawBlade")
    local cg = n:CreateComponent("CustomGeometry")
    local segs, r = 40, 1.55
    local mat = Gfx.MatTex(Tex.Lap("steel"), 0.28, 0.85, { 0.85, 0.88, 0.92 })
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local up, dn = Vector3(0, 1, 0), Vector3(0, -1, 0)
    for i = 0, segs - 1 do
        local a0 = (i / segs) * PI * 2
        local a1 = ((i + 1) / segs) * PI * 2
        local x0, z0 = cos(a0) * r, sin(a0) * r
        local x1, z1 = cos(a1) * r, sin(a1) * r
        cg:DefineVertex(Vector3(0, 0.015, 0)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(Vector3(x1, 0.015, z1)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + cos(a1) * 0.45, 0.5 + sin(a1) * 0.45))
        cg:DefineVertex(Vector3(x0, 0.015, z0)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + cos(a0) * 0.45, 0.5 + sin(a0) * 0.45))

        cg:DefineVertex(Vector3(0, -0.015, 0)); cg:DefineNormal(dn); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(Vector3(x0, -0.015, z0)); cg:DefineNormal(dn); cg:DefineTexCoord(Vector2(0.5 + cos(a0) * 0.45, 0.5 + sin(a0) * 0.45))
        cg:DefineVertex(Vector3(x1, -0.015, z1)); cg:DefineNormal(dn); cg:DefineTexCoord(Vector2(0.5 + cos(a1) * 0.45, 0.5 + sin(a1) * 0.45))
    end
    cg:Commit()
    cg:SetMaterial(mat)
    n:SetEnabled(false)
    return n
end

local function refreshToolButtons()
    if not S then return end
    for k, btn in pairs(toolBtns) do
        btn:SetStyle({ borderColor = S.tool == k and C.gold or C.line2 })
    end
    toolBtns.torch:SetText(string.format("打灯(%d)", S.torchLeft))
    toolBtns.torch:SetDisabled(S.torchLeft <= 0 or S.sliced)
    toolBtns.window:SetDisabled(S.sliced)
    toolBtns.saw:SetDisabled(S.sliced)
end

local function setTorch(on, lp)
    if not S then return end
    if on and lp then
        S.boulderMat:SetShaderParameter("u_torch", Variant(Vector4(lp.x, lp.y, lp.z, 1.0)))
        if Gfx.keyLight then Gfx.keyLight.brightness = 0.16 end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.08 end
    else
        S.boulderMat:SetShaderParameter("u_torch", Variant(Vector4(0, 0, 0, 0)))
        if Gfx.keyLight then Gfx.keyLight.brightness = 1.65 end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.90 end
    end
end

local function raycastPlaneCenter(x, y, w, h)
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray or not S then return nil end
    local center = S.spin.worldPosition
    local camFwd = Gfx.cameraNode.worldDirection
    local denom = ray.direction:DotProduct(camFwd)
    if math.abs(denom) < 1e-4 then return nil end
    local t = (center - ray.origin):DotProduct(camFwd) / denom
    return ray.origin + ray.direction * t
end

local function performSawCut(x0, y0, x1, y1, w, h)
    if not S or S.sliced or S.cutting then return end
    local wp0 = raycastPlaneCenter(x0, y0, w, h)
    local wp1 = raycastPlaneCenter(x1, y1, w, h)
    if not wp0 or not wp1 then return end

    ---@type Vector3
    local lp0 = S.spin:WorldToLocal(wp0)
    ---@type Vector3
    local lp1 = S.spin:WorldToLocal(wp1)
    ---@type Vector3
    local dirL = (lp1 - lp0)
    if dirL:Length() < 0.15 then return end

    local camFwdW = Gfx.cameraNode.worldDirection
    ---@type Vector3
    local pOrigin = S.spin:WorldToLocal(Vector3(0, 0, 0))
    ---@type Vector3
    local pFwd = S.spin:WorldToLocal(camFwdW)
    ---@type Vector3
    local camFwdL = (pFwd - pOrigin).normalized
    ---@type Vector3
    local n = dirL:CrossProduct(camFwdL).normalized
    if n:Length() < 0.2 then n = Vector3(0, 1, 0) end

    local mid = (lp0 + lp1) * 0.5
    -- 限幅切面距离，确保切到毛料主体
    local d = max(-0.32, min(0.32, n:DotProduct(mid)))
    if (n:DotProduct(Vector3(0, 0, 0)) - d) < 0 then
        -- 令 halfB (sd > 0) 保留较厚一侧
        n = -n
        d = -d
    end

    S.cutting = true
    S.cutLine = nil
    S.rubbing = false
    S.torching = false
    S.turning = false
    S.down = nil
    Audio.Loop("rub", 0)
    setTorch(false)
    S.turn:End()
    S.turn.auto = 0
    S.hintMain = "钢锯下切中..."
    Audio.Loop("saw", 0.52)

    local sawLv = Config.UpgradeLevel(Store.state, "saw")
    local dur = max(0.55, 1.15 - sawLv * 0.25)

    local cutN = V(n.x, n.y, n.z)
    local sawPlanePos = Vector3(n.x * d, n.y * d, n.z * d)
    local uVec = Vector3(1, 0, 0)
    if math.abs(n.x) > 0.8 then uVec = Vector3(0, 1, 0) end
    local tAxis = n:CrossProduct(uVec).normalized
    local bAxis = tAxis:CrossProduct(n).normalized

    S.sawNode.parent = S.spin
    S.sawNode:SetEnabled(true)
    local rotQ = Quaternion()
    rotQ:FromRotationTo(Vector3(0, 1, 0), n)

    Task.Run("jadecut", function()
        Task.Tween(dur, function(k)
            if not S or not S.sawNode then return end
            local sweep = (k - 0.5) * 2.2
            local pos = sawPlanePos + tAxis * sweep + bAxis * (0.65 * (1 - math.sin(k * PI) * 0.6))
            S.sawNode.position = pos
            S.sawNode.rotation = rotQ * Quaternion(0, k * 1440, 0)
            if S.sparks and math.random() < 0.65 then
                local wp = S.spin:LocalToWorld(pos - bAxis * 0.45)
                S.sparks:Emit(wp, 3, { speed = 2.4, up = 0.6, life = 0.35 })
            end
        end)
        Audio.Loop("saw", 0)
        if not S or not S.field then return end

        S.sawNode:SetEnabled(false)
        S.sawNode.parent = S.root
        Audio.Play("crack")

        local fieldA = S.field:Clone()
        local fieldB = S.field:Clone()
        fieldA:ClipPlane(n.x, n.y, n.z, d, true)
        fieldB:ClipPlane(n.x, n.y, n.z, d, false)

        S.field:Destroy()
        S.field = nil
        S.halfA = fieldA
        S.halfB = fieldB
        S.halfANode = Boulder.AttachBoulder(fieldA, S.spin, S.boulderMat)
        S.halfBNode = Boulder.AttachBoulder(fieldB, S.spin, S.boulderMat)

        -- 把 halfB 的切面（外法线为 -n）缓缓撬开并转向相机
        ---@type Quaternion
        local qCur = S.spin.rotation
        ---@type Vector3
        local worldOut = qCur * (-n)
        local alignQ = Quaternion()
        alignQ:FromRotationTo(worldOut, Vector3(0, 0, -1))
        ---@type Quaternion
        local targetSpinQ = alignQ * qCur

        Task.Tween(0.55, function(k)
            if not S then return end
            if S.halfANode then
                S.halfANode.position = Vector3(-n.x * k * 1.15, -n.y * k * 1.15 + k * 0.25, -n.z * k * 1.15)
            end
            S.spin.rotation = qCur:Slerp(targetSpinQ, k)
        end)
        if not S then return end
        if S.halfANode then S.halfANode:SetEnabled(false) end

        -- 同步 Turn 控制器，避免 Update 覆盖对准旋转
        S.turn:SetQuaternion(targetSpinQ)
        S.turn.auto = 0

        S.cut = { n = cutN, d = d }
        S.bests = Pick.BestPlacements(S.rough, fieldB, S.cut)
        local bestVal = 0
        for _, v in pairs(S.bests) do
            if v.e and v.e.value > bestVal then bestVal = v.e.value end
        end
        local ask = S.rough.ask or 1200
        local verdict = "平局收手"
        if bestVal >= ask * 2.2 then
            verdict = "大涨！"
            Audio.Play("sparkle")
        elseif bestVal >= ask * 1.15 then
            verdict = "切涨了"
            Audio.Play("meet")
        elseif bestVal < ask * 0.7 then
            verdict = "切垮了"
        end
        S.verdict = verdict
        S.bestVal = bestVal
        S.sliced = true
        S.cutting = false
        S.hintMain = string.format("%s · 最高可取 %d 金", verdict, floor(bestVal + 0.5))
        nextBtn:SetDisabled(false)
        refreshToolButtons()
    end)
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() App.Goto("workshop", {}) end,
    }

    local function toolBtn(id, label, onTap)
        local b = Kit.Btn {
            text = label,
            variant = "secondary",
            flexGrow = 1,
            height = 44,
            fontSize = 13,
            paddingHorizontal = 4,
            onClick = function()
                if not S or S.sliced or S.cutting then return end
                S.tool = id
                if onTap then onTap() end
                refreshToolButtons()
            end,
        }
        toolBtns[id] = b
        return b
    end

    local bWin = toolBtn("window", "擦窗", function() S.hintMain = "在石皮上摩擦开窗" end)
    local bTorch = toolBtn("torch", "打灯(3)", function() S.hintMain = "按住石面打灯看水头" end)
    local bSaw = toolBtn("saw", "切石", function() S.hintMain = "划过原石一刀切开" end)

    nextBtn = Kit.Btn {
        text = "去取料",
        variant = "primary",
        width = 112,
        height = 44,
        disabled = true,
        onClick = function()
            if not S or not S.sliced then return end
            local fb = S.halfB
            if S.halfA then S.halfA:Destroy(); S.halfA = nil end
            S.halfB = nil
            App.Goto("jadeplan", {
                rough = S.rough,
                fieldB = fb,
                cut = S.cut,
                bests = S.bests,
            })
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 3, 1)
            local rind = JadeData.RINDS[S.rough.rind] or JadeData.RINDS.huangsha
            local sName = JadeData.StoneName(S.rough.stone)
            local clue = S.rough.songhua and "带色花" or (S.rough.mang and "见皮脉" or "皮紧无明示")
            Draw.TextFit(vg, w * 0.5, 84, string.format("%s开石 · %s (%s)", sName, rind.name, clue), w - 40, 13, C.text2, "c", "m", "serif", "bold", 0.5)

            if S.sliced then
                local zw = JadeData.ZhongWord(S.rough.zhong, S.rough.stone)
                local cg = 0.5
                for _, v in pairs(S.bests or {}) do
                    if v.e and v.e.green then cg = v.e.green; break end
                end
                local cw = JadeData.ColorWord(S.rough.hue, cg, S.rough.stone)
                Draw.PlaqueBox(vg, 26, h - 196, w - 52, 54, 10)
                Draw.TextFit(vg, w * 0.5, h - 178, string.format("%s · %s · %s", S.verdict or "", zw, cw), w - 72, 15, C.gold, "c", "m", "serif", "bold", 0.8)
                Draw.Text(vg, w * 0.5, h - 156, string.format("成品预估最高 %d 金", floor((S.bestVal or 0) + 0.5)), 12, C.paper, "c", "m", "sans", "bold")
            else
                Draw.Hint(vg, w * 0.5, h - 150, S.hintMain, nil, false, 1.0)
            end

            -- 切石划线预览
            if S.cutLine then
                local cl = S.cutLine
                nvgBeginPath(vg)
                nvgMoveTo(vg, cl.x0, cl.y0)
                nvgLineTo(vg, cl.x1, cl.y1)
                nvgStrokeColor(vg, Theme.Nvg(C.cinnabar2, 235))
                nvgStrokeWidth(vg, 3.0)
                nvgStroke(vg)

                nvgBeginPath(vg)
                nvgCircle(vg, cl.x0, cl.y0, 5)
                nvgCircle(vg, cl.x1, cl.y1, 5)
                nvgFillColor(vg, Theme.Nvg(C.gold, 240))
                nvgFill(vg)
            end
        end,
        onDown = function(x, y, w, h)
            if not S or S.cutting then return end
            S.down = { x = x, y = y, lastX = x, lastY = y }
            if not S.sliced and S.tool == "saw" then
                S.cutLine = { x0 = x, y0 = y, x1 = x, y1 = y }
                return
            end
            if not S.sliced and S.tool == "torch" then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local hit = ray and S.field and S.field:Raycast(ray, 20) or nil
                if hit and S.torchLeft > 0 then
                    S.torchLeft = S.torchLeft - 1
                    S.torching = true
                    S.turn.auto = 0
                    setTorch(true, hit.localPos)
                    Audio.Play("whoosh", 0.65)
                    refreshToolButtons()
                    return
                end
            end
            if not S.sliced and S.tool == "window" then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local hit = ray and S.field and S.field:Raycast(ray, 20) or nil
                if hit then
                    S.rubbing = true
                    S.turn.auto = 0
                    local lp = hit.localPos
                    S.field:Carve(lp.x, lp.y, lp.z, 0.18, 0.85, S.carveSeed)
                    S.carveSeed = S.carveSeed + 1
                    S.field:RebuildDirty(10)
                    Audio.Loop("rub", 0.42)
                    return
                end
            end
            S.turning = true
            S.turn:Start()
        end,
        onMove = function(x, y, w, h)
            if not S or not S.down or S.cutting then return end
            if S.cutLine then
                S.cutLine.x1 = x
                S.cutLine.y1 = y
                return
            end
            if S.torching and S.field then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local hit = ray and S.field:Raycast(ray, 20) or nil
                if hit then setTorch(true, hit.localPos) end
                return
            end
            if S.rubbing and S.field then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local hit = ray and S.field:Raycast(ray, 20) or nil
                if hit then
                    local lp = hit.localPos
                    local rem = S.field:Carve(lp.x, lp.y, lp.z, 0.18, 0.72, S.carveSeed)
                    if rem > 0 then
                        S.carveSeed = S.carveSeed + 1
                        S.field:RebuildDirty(10)
                        if S.dust and math.random() < 0.4 then
                            S.dust:Emit(hit.worldPos, 3, { speed = 0.8, up = 0.2, life = 0.8 })
                        end
                    end
                end
                return
            end
            if S.turning then
                S.turn:Move(x - S.down.lastX, y - S.down.lastY)
                S.down.lastX = x
                S.down.lastY = y
            end
        end,
        onUp = function(x, y, w, h)
            if not S then return end
            if S.cutLine then
                local dx, dy = x - S.cutLine.x0, y - S.cutLine.y0
                local cl = S.cutLine
                S.cutLine = nil
                if sqrt(dx * dx + dy * dy) >= 48 then
                    performSawCut(cl.x0, cl.y0, x, y, w, h)
                else
                    S.hintMain = "划动幅度大些，一刀切穿"
                end
            end
            if S.torching then
                setTorch(false)
                S.torching = false
            end
            if S.rubbing then
                Audio.Loop("rub", 0)
                S.rubbing = false
            end
            if S.turning then
                S.turn:End()
                S.turning = false
            end
            S.down = nil
        end,
    }

    page = UI.Panel {
        id = "jadeCutPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute",
                left = 12,
                right = 12,
                bottom = 24,
                flexDirection = "row",
                gap = 6,
                pointerEvents = "box-none",
                children = { bWin, bTorch, bSaw, nextBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local rough = data.rough
    if not rough then
        rough = JadeData.MakeJadeRough(421, { zhong = 0.78, hue = "green", colorAmt = 0.72 })
        rough.songhua = true
        rough.mang = true
    end

    local root = Gfx.scene:CreateChild("JadeCutStage")
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, 1.0, -5.6 }, look = { 0, -0.05, 0 }, fov = 38, floor = "wood", floorY = -1.32 })

    local spin = root:CreateChild("BoulderSpin")
    spin.position = Vector3(0, 0.05, 0)
    local field = Boulder.BuildBoulderField(rough)
    local bMat = JadeMat.BoulderMaterial(rough)
    Boulder.AttachBoulder(field, spin, bMat)

    local turn = Bench.Turn.new(spin, { mode = "trackball", yaw = 22, pitch = -14, auto = 0 })
    local sawNode = makeSawDisc(root)
    local sparks = Fx.Puffs.new(root, { max = 48, size = 0.14, color = { 1.0, 0.78, 0.44 }, additive = true, opacity = 0.95, drag = 2.0, gravity = 3.0 })
    local dust = Fx.Puffs.new(root, { max = 48, size = 0.24, color = { 0.75, 0.74, 0.70 }, opacity = 0.38, drag = 1.6, gravity = 0.4 })

    S = {
        root = root,
        spin = spin,
        rough = rough,
        field = field,
        boulderMat = bMat,
        turn = turn,
        sawNode = sawNode,
        sparks = sparks,
        dust = dust,
        tool = "window",
        torchLeft = 3,
        carveSeed = 1,
        sliced = false,
        cutting = false,
        hintMain = "在石皮上摩擦开窗，或切石见真章",
    }
    nextBtn:SetDisabled(true)
    refreshToolButtons()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if S.turn and not S.cutting then S.turn:Update(dt) end
    if S.sparks then S.sparks:Update(dt) end
    if S.dust then S.dust:Update(dt) end
end

function M.Exit()
    Audio.Loop("saw", 0)
    Audio.Loop("rub", 0)
    setTorch(false)
    if S then
        if S.field then S.field:Destroy() end
        if S.halfA then S.halfA:Destroy() end
        if S.halfB then S.halfB:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.dust then S.dust:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M