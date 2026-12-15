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
local JadeField = require("Core/JadeField")
local Economy = require("Core/Economy")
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
local page, nextBtn, altBtn, undoBtn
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
        btn:SetVisible(not S.sliced)
    end
    toolBtns.torch:SetText(string.format("打灯(%d)", S.torchLeft))
    toolBtns.torch:SetDisabled(S.torchLeft <= 0 or S.sliced)
    toolBtns.window:SetDisabled(S.sliced)
    toolBtns.saw:SetDisabled(S.sliced)

    if S.sliced then
        local costRef = max(600, S.rough.costPaid or S.rough.ask or 1200)
        local hasPartner = S.rough.partner ~= nil
        local showAlt = hasPartner or S.fromAuction or (S.bestVal or 0) >= costRef * 2.0
        if altBtn then
            altBtn:SetVisible(showAlt)
            altBtn:SetText(hasPartner and "合股分红" or "现场卖料")
            altBtn:SetDisabled(S.cutting or S.soldOut)
        end
        nextBtn:SetVisible(true)
        nextBtn:SetText(hasPartner and "买断取料" or "去取料")
        nextBtn:SetDisabled(S.cutting or S.soldOut)
    elseif S.windowOffer then
        if altBtn then
            altBtn:SetVisible(true)
            altBtn:SetText("卖半明料")
            altBtn:SetDisabled(S.cutting)
        end
        nextBtn:SetVisible(false)
    else
        if altBtn then altBtn:SetVisible(false) end
        nextBtn:SetVisible(true)
        nextBtn:SetText("去取料")
        nextBtn:SetDisabled(true)
    end
    if undoBtn then
        local canUndo = S.sliced and not S.cutting and not S.soldOut and Config.HasAbility(Store.state, "saw") and not S.undoUsed and S.undoField ~= nil
        undoBtn:SetVisible(canUndo)
    end
end

local function undoLastCut()
    if not S or not S.sliced or S.cutting or S.soldOut or S.undoUsed or not S.undoField then return end
    Audio.Play("whoosh", 0.7)
    if S.halfANode then S.halfANode:Remove(); S.halfANode = nil end
    if S.halfBNode then S.halfBNode:Remove(); S.halfBNode = nil end
    if S.halfA then S.halfA:Destroy(); S.halfA = nil end
    if S.halfB then S.halfB:Destroy(); S.halfB = nil end
    S.field = S.undoField
    S.undoField = nil
    S.undoUsed = true
    S.sliced = false
    S.cut = nil
    S.bests = nil
    S.bestVal = nil
    S.verdict = nil
    S.buyoutCost = nil
    if S.undoSpinQ and S.spin then
        S.spin.rotation = S.undoSpinQ
        S.turn:SetQuaternion(S.undoSpinQ)
    end
    Boulder.AttachBoulder(S.field, S.spin, S.boulderMat)
    S.hintMain = "已回刀复原 · 可重新划线一刀切"
    Kit.ShowToast("油青玉锯回刀 · 仅此一次机会")
    refreshToolButtons()
end

---@type string[]
local WINDOW_BUYERS = { "南市玉器行", "城东藏家", "茶馆古玩客", "街口银楼" }

local function buildWindowOffer(winG)
    if not S or S.windowOffer then return end
    local r = S.rough
    local buyer = WINDOW_BUYERS[1]
    for _, nm in ipairs(WINDOW_BUYERS) do
        if nm ~= r.partner then buyer = nm; break end
    end
    local idx = ((r.seed or 1) % #WINDOW_BUYERS) + 1
    local cand = WINDOW_BUYERS[idx]
    if cand and cand ~= r.partner then buyer = cand end

    local baseRef = max(900, floor(r.costPaid or r.ask or 1400))
    local phBonus = r.phenom and 0.30 or 0
    local qWin = (r.zhong or 0.5) * 0.55 + (winG or 0.4) * 0.45 + phBonus
    local offer = floor(baseRef * (0.95 + qWin * 2.15) / 50) * 50
    local zw = JadeData.ZhongWord(r.zhong, r.stone)
    local cw = JadeData.ColorWord(r.hue, winG or 0.4, r.stone)
    S.windowOffer = {
        buyer = buyer,
        offer = offer,
        winG = winG,
        desc = zw .. " · " .. cw,
    }
    Audio.Play("sparkle", 0.9)
    refreshToolButtons()
end

local function sampleWindowCarve(lp)
    if not S or S.sliced or not lp then return end
    local gr = JadeField.JadeAt(lp.x, lp.y, lp.z, S.rough.J)
    S.windowCarves = (S.windowCarves or 0) + 1
    S.windowGreenSum = (S.windowGreenSum or 0) + gr
    S.windowGreenMax = max(S.windowGreenMax or 0, gr)
    if not S.windowOpened and S.windowCarves >= 5 then
        S.windowOpened = true
        local avgG = S.windowGreenSum / max(1, S.windowCarves)
        local winG = max(S.windowGreenMax * 0.65, avgG)
        buildWindowOffer(winG)
    end
end

local function finishQuickSale(grossGold, soldVia)
    if not S or S.soldOut then return end
    S.soldOut = true
    local r = S.rough
    local isCo = r.partner ~= nil
    local netGold = isCo and floor(grossGold * 0.5) or floor(grossGold)
    local costRef = max(1, floor(r.costPaid or r.ask or 1200))
    local mult = netGold / costRef

    Economy.AddMoney(netGold, soldVia or "开石直售")
    local fameGain = max(6, floor(mult * 5))
    Economy.AddFame(fameGain, soldVia or "开石直售")
    Store.state.stats.sold = (Store.state.stats.sold or 0) + 1

    if Economy.RecordChronicle and (netGold >= 2400 or mult >= 2.5 or r.phenom) then
        Economy.RecordChronicle({
            id = "stone_" .. tostring(r.id or Store.NewId()),
            name = (r.phenom and (JadeData.StoneName(r.stone) .. "明料")) or (JadeData.StoneName(r.stone) .. "玉料"),
            origin = r.originName or "老坑场口",
            phenomName = r.phenom,
            cost = floor(r.costPaid or 0),
            price = netGold,
            multiple = mult,
            day = Store.state.day or 1,
            soldVia = soldVia,
            pieceSpec = {
                kind = "jade", stone = r.stone or "jade", product = "buckle",
                hue = r.hue or "green", zhong = r.zhong or 0.7, green = 0.72, grade = 3,
            },
        }, true)
    end
    Store.MarkDirty()
    Store.Flush()
    Audio.Play("coin")
    Audio.Play("stamp")
    Kit.RefreshChrome()
    Kit.ShowToast(string.format("%s +%d金", isCo and "合股分红" or soldVia, netGold))
    App.Goto(S.fromAuction and "public_auction" or "workshop", {})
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
    S.windowOffer = nil
    S.rubbing = false
    S.torching = false
    S.turning = false
    S.down = nil
    if Config.HasAbility(Store.state, "saw") and not S.undoUsed then
        if S.undoField then S.undoField:Destroy() end
        S.undoField = S.field:Clone()
        S.undoSpinQ = Quaternion(S.spin.rotation)
    end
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
        local ask = max(600, S.rough.costPaid or S.rough.ask or 1200)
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
        S.buyoutCost = S.rough.partner and floor(bestVal * 0.36) or 0
        S.sliced = true
        S.cutting = false
        S.hintMain = string.format("%s · 最高可取 %d 金", verdict, floor(bestVal + 0.5))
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

    altBtn = Kit.Btn {
        text = "卖半明料",
        variant = "gold",
        width = 86,
        height = 44,
        paddingHorizontal = 4,
        fontSize = 12,
        visible = false,
        onClick = function()
            if not S or S.cutting or S.soldOut then return end
            if not S.sliced and S.windowOffer then
                finishQuickSale(S.windowOffer.offer, "转手半明料")
            elseif S.sliced then
                local v = floor((S.bestVal or 1000) * 0.85)
                finishQuickSale(v, S.rough.partner and "合股分红" or "公盘抢收")
            end
        end,
    }

    undoBtn = Kit.Btn {
        text = "回刀",
        variant = "secondary",
        width = 64,
        height = 44,
        paddingHorizontal = 4,
        fontSize = 12.5,
        visible = false,
        onClick = undoLastCut,
    }

    nextBtn = Kit.Btn {
        text = "去取料",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 4,
        fontSize = 13,
        disabled = true,
        onClick = function()
            if not S or not S.sliced or S.soldOut then return end
            if S.rough.partner then
                local buyout = S.buyoutCost or floor((S.bestVal or 1000) * 0.36)
                if not Economy.SpendMoney(buyout, "买断合股毛料") then
                    Kit.ShowToast(string.format("买断需 %d 金，金币不足", buyout), true)
                    return
                end
                S.rough.costPaid = (S.rough.costPaid or 0) + buyout
                S.rough.partner = nil
                Store.MarkDirty()
                Kit.RefreshChrome()
                Audio.Play("coin")
            end
            local fb = S.halfB
            if S.halfA then S.halfA:Destroy(); S.halfA = nil end
            if S.undoField then S.undoField:Destroy(); S.undoField = nil end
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
                Draw.PlaqueBox(vg, 26, h - 196, w - 52, 56, 10)
                Draw.TextFit(vg, w * 0.5, h - 178, string.format("%s · %s · %s", S.verdict or "", zw, cw), w - 72, 15, C.gold, "c", "m", "serif", "bold", 0.8)
                local subStr = S.rough.partner
                    and string.format("成品预估 %d金 · 买断伙伴需 %d金", floor((S.bestVal or 0) + 0.5), floor(S.buyoutCost or 0))
                    or string.format("成品预估最高 %d 金", floor((S.bestVal or 0) + 0.5))
                Draw.TextFit(vg, w * 0.5, h - 154, subStr, w - 72, 12, C.paper, "c", "m", "sans", "bold")
            elseif S.windowOffer then
                local wo = S.windowOffer
                Draw.PaperCard(vg, 22, h - 208, w - 44, 58, 10)
                Draw.TextFit(vg, 38, h - 190, "擦窗见料 · " .. wo.desc, w - 76, 12.5, { 48, 32, 20, 255 }, "l", "m", "serif", "bold")
                local actTip = S.rough.partner
                    and string.format("%s半明料出价 %d金(五五分成)", wo.buyer, wo.offer)
                    or string.format("%s出价 %d金 · 可转手或再切一刀", wo.buyer, wo.offer)
                Draw.TextFit(vg, 38, h - 166, actTip, w - 76, 12, { 156, 34, 42, 255 }, "l", "m", "serif", "bold")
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
                    local rem = S.field:Carve(lp.x, lp.y, lp.z, 0.18, 0.85, S.carveSeed)
                    S.carveSeed = S.carveSeed + 1
                    S.field:RebuildDirty(10)
                    if rem > 0 then sampleWindowCarve(lp) end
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
                        sampleWindowCarve(lp)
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
                children = { bWin, bTorch, bSaw, undoBtn, altBtn, nextBtn },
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
        windowCarves = 0,
        windowGreenSum = 0,
        windowGreenMax = 0,
        windowOpened = false,
        windowOffer = nil,
        fromAuction = data.fromAuction == true,
        soldOut = false,
        sliced = false,
        cutting = false,
        undoUsed = false,
        undoField = nil,
        undoSpinQ = nil,
        hintMain = "在石皮上摩擦开窗，或切石见真章",
    }
    if data.qaWindowOffer then
        buildWindowOffer(tonumber(data.qaWindowOffer) or 0.72)
    end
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
        if S.undoField then S.undoField:Destroy() end
        if S.halfA then S.halfA:Destroy() end
        if S.halfB then S.halfB:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.dust then S.dust:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M