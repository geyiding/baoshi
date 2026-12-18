-- 翡翠切石（擦窗 / 打灯 / 线锯切片）：外皮线索研判 -> 开窗打灯 -> 一刀定输赢
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local NumberFont = require("Gui/NumberFont")
local WordArt = require("Gui/WordArt")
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
local CutHelper = require("Jade/CutHelper")
local Tex = require("Core/Tex")
local Poly = require("Gem/Poly")
local JadeField = require("Core/JadeField")
local Economy = require("Core/Economy")
local Bench = require("Stages/Bench")
local PublicCut = require("Stages/PublicCut")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local min, max, floor, abs, sin, cos, sqrt, PI =
    math.min, math.max, math.floor, math.abs, math.sin, math.cos, math.sqrt, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, nextBtn, storeBtn, altBtn, undoBtn, brushRow, brushSlider, halfSwitchRow, halfBtnB, halfBtnA
---@type table<string, table>
local toolBtns = {}

local DEFAULT_BRUSH_T = 0.44
local BRUSH_R_MIN, BRUSH_R_MAX = 0.11, 0.36
local BRUSH_STR_MIN, BRUSH_STR_MAX = 0.82, 1.02
local BRUSH_DEPTH_MIN, BRUSH_DEPTH_MAX = 0.38, 0.46
local BRUSH_DUST_MIN, BRUSH_DUST_MAX = 2, 7
local SLIDER_W, SLIDER_H, SLIDER_PAD_X = 268, 40, 44
local RUB_HOLD_INTERVAL = 0.095
local POP_COOLDOWN = 0.28
local POP_MIN_DELTA = 20
local POP_DUR = 1.45
local POP_DUR_MYTHIC = 2.05
local POP_DUR_DROP_BIG = 1.65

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

local function isOfferBlocked()
    return S ~= nil and S.pub ~= nil and S.pub.activeOffer ~= nil
end

local function isInputBlocked()
    return isOfferBlocked() or (S ~= nil and S.viewSwitching == true)
end

local function returnDest()
    if not S then return "workshop" end
    if S.fromAuction then return "public_auction" end
    if S.fromMarket then return "market_hub" end
    return "workshop"
end

local function returnLabel()
    if not S then return "工坊" end
    return S.publicMode and (S.fromAuction and "公盘" or (S.fromMarket and "坊市" or "工坊")) or "工坊"
end

local function toolHint(id)
    if id == "torch" then return "按住石面打灯看水头" end
    if id == "saw" then return "点击切石 · 自动最优切开" end
    return "按住直接擦窗 · 拖空白旋转"
end

local function overviewHint()
    return "点选工具或原石 · 进入3D解石"
end

local setTorch
local applyPublicView
local switchPublicView
local setStudioCamLevel
local switchActiveHalf

local function quatAlignOut(outNorm, target)
    local dot = outNorm:DotProduct(target)
    if dot < -0.9995 then
        local ax = math.abs(outNorm.y) < 0.9 and Vector3.UP or Vector3.RIGHT
        local perp = outNorm:CrossProduct(ax):Normalized()
        return Quaternion(180, perp)
    end
    local q = Quaternion()
    q:FromRotationTo(outNorm, target)
    return q
end

local function getBrush()
    local t = max(0, min(1, (S and S.brushT) or DEFAULT_BRUSH_T))
    return {
        t = t,
        radius = BRUSH_R_MIN + t * (BRUSH_R_MAX - BRUSH_R_MIN),
        strength = BRUSH_STR_MIN + t * (BRUSH_STR_MAX - BRUSH_STR_MIN),
        maxDepth = BRUSH_DEPTH_MIN + t * (BRUSH_DEPTH_MAX - BRUSH_DEPTH_MIN),
        dust = floor(BRUSH_DUST_MIN + t * (BRUSH_DUST_MAX - BRUSH_DUST_MIN) + 0.5),
    }
end

local function makeRubProtectFn(field, maxDepth)
    local origD = field and field.origD
    if not origD then return nil end
    local cap = maxDepth or 0.68
    return function(_, _, _, id)
        local od = id and origD[id]
        if od == nil then return false end
        return od - cap
    end
end

local function isBrushBarVisible()
    if not S or S.sliced then return false end
    if S.tool ~= "window" then return false end
    if S.publicMode and S.viewMode ~= "closeup" then return false end
    return true
end

local function clearBrushState()
    if not S then return end
    S.rubbing = false
    S.brushDragging = false
    S.rubStalled = false
    S.rubScreenX = nil
    S.rubScreenY = nil
    S.rubLastX = nil
    S.rubLastY = nil
    S.rubLastLp = nil
    S.rubLastWp = nil
    S.rubLastSampleLp = nil
    S.rubHoldTimer = 0
    Audio.Loop("rub", 0)
end

local function calcBrushScreenRadius(worldPos, radius3D, w, h)
    local sc = (S and S.spin) and S.spin.scale.x or 1.0
    local fallback = max(12, min(72, radius3D * sc * 78))
    if not Gfx.cameraNode or not Gfx.camera or not worldPos or not w or w <= 0 then
        return fallback
    end
    local x0, y0 = Kit.WorldToCanvas(worldPos, w, h)
    local x1, y1 = Kit.WorldToCanvas(worldPos + Gfx.cameraNode.worldRight * (radius3D * sc), w, h)
    if not x0 or not x1 then return fallback end
    local r = sqrt((x1 - x0) * (x1 - x0) + (y1 - y0) * (y1 - y0))
    return max(10, min(115, r))
end

local function refreshToolButtons()
    if not S then return end
    local blocked = isInputBlocked()
    local showToolActive = (not S.publicMode) or (S.viewMode == "closeup")
    for k, btn in pairs(toolBtns) do
        btn:SetActive(showToolActive and S.tool == k, "jade")
        btn:SetVisible(not S.sliced)
    end
    toolBtns.torch:SetText("打灯")
    toolBtns.torch:SetDisabled(S.sliced or blocked)
    toolBtns.window:SetDisabled(S.sliced or blocked)
    toolBtns.saw:SetDisabled(S.sliced or blocked)
    if brushRow then
        local vis = isBrushBarVisible()
        brushRow:SetVisible(vis)
        if not vis then
            S.brushDragging = false
        end
    end

    if S.sliced then
        local hasPartner = S.rough.partner ~= nil
        local isScrap = (S.bestVal or 0) <= 0
        local showAlt = isScrap or hasPartner or S.fromAuction or S.publicMode
        local showStore = (not isScrap) and (not S.soldOut)
        if storeBtn then
            storeBtn:SetVisible(showStore)
            storeBtn:SetDisabled(S.cutting or S.soldOut or blocked)
        end
        if altBtn then
            altBtn:SetVisible(showAlt)
            altBtn:SetText(hasPartner and "分红" or (S.publicMode and "出手" or (isScrap and "回收" or "抢收")))
            altBtn:SetDisabled(S.cutting or S.soldOut or blocked)
        end
        nextBtn:SetVisible(true)
        nextBtn:SetText(hasPartner and "买断取料" or (showAlt and "取料" or "去取料"))
        nextBtn:SetDisabled(S.cutting or S.soldOut or blocked)
    else
        if storeBtn then storeBtn:SetVisible(false) end
        if altBtn then altBtn:SetVisible(false) end
        local canSellWindowed = (not S.publicMode) and (not S.soldOut) and (
            (#(S.carvedWindows or {}) > 0) or (S.rough and S.rough.playerWindowed == true)
        )
        nextBtn:SetVisible(true)
        if canSellWindowed then
            nextBtn:SetText("留窗去卖")
            nextBtn:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
            nextBtn:SetDisabled(blocked or S.cutting)
        else
            nextBtn:SetText("去取料")
            nextBtn:SetVisualState("primary", C.paper, 1.0)
            nextBtn:SetDisabled(true)
        end
    end
    if undoBtn then
        undoBtn:SetVisible(false)
    end
    if halfSwitchRow and halfBtnB and halfBtnA then
        halfSwitchRow:SetVisible(false)
    end
end

local function triggerPublicOffer(offer)
    if not S or not S.pub or not offer then return end
    clearBrushState()
    S.torching = false
    S.turning = false
    S.down = nil
    S.cutLine = nil
    setTorch(false)
    Audio.Play("sparkle", 0.9)
    PublicCut.ShowOffer(S.pub, S.rough, offer)
    refreshToolButtons()
end

local function clearPricePops()
    if not S then return end
    S.pricePops = {}
    S.popPending = nil
    S.popCooldown = 0
    S.jackpotFlash = 0
end

local TIER_RANK = { good = 1, drop = 1, drop_big = 2, mythic = 3 }

local function spawnPricePop(delta, reason, lp, artKey, tier)
    if not S or not lp then return end
    delta = floor((delta or 0) + 0.5)
    if abs(delta) < POP_MIN_DELTA then return end
    tier = tier or (delta > 0 and "good" or "drop")
    local lpCopy = Vector3(lp.x, lp.y, lp.z)
    local dur = (tier == "mythic" and POP_DUR_MYTHIC)
        or (tier == "drop_big" and POP_DUR_DROP_BIG)
        or POP_DUR
    local newHalfTop = (tier == "mythic" and 46)
        or (tier == "drop_big" and 30)
        or 18

    S.pricePops = S.pricePops or {}
    for i = #S.pricePops, 1, -1 do
        local p = S.pricePops[i]
        if (p.age or 0) < 0.85 and ((p.lp and (p.lp - lpCopy):Length() < 0.72) or i >= #S.pricePops - 1) then
            local pHalfBot = (p.tier == "mythic" and 44)
                or (p.tier == "drop_big" and 34)
                or 18
            p.extraRise = (p.extraRise or 0) + pHalfBot + newHalfTop + 8
        end
    end
    S.pricePops[#S.pricePops + 1] = {
        delta = delta,
        reason = reason or "",
        artKey = artKey,
        tier = tier,
        lp = lpCopy,
        age = 0,
        dur = dur,
        extraRise = 0,
    }
    while #S.pricePops > 6 do
        table.remove(S.pricePops, 1)
    end

    if tier == "mythic" then
        S.jackpotFlash = 0.36
        S.jackpotColor = (artKey == "dahongpao" or artKey == "shizihong") and { 255, 118, 86 }
            or ((artKey == "diwanglan") and { 110, 178, 255 })
            or ((artKey == "ziluolan") and { 212, 146, 255 })
            or { 255, 224, 132 }
        if S.sparks and S.spin then
            S.sparks:Emit(S.spin:LocalToWorld(lpCopy), 18, { speed = 2.6, up = 0.9, life = 0.65 })
        end
        Audio.Play("reveal", 0.92)
        Audio.Play("sparkle", 0.78)
    elseif tier == "drop_big" then
        Audio.Play("crack", 0.72)
    elseif delta >= 150 then
        Audio.Play("coin", 0.36)
    end
end

local function flushPricePop()
    if not S or not S.popPending then return end
    local p = S.popPending
    S.popPending = nil
    if abs(p.delta or 0) >= POP_MIN_DELTA then
        spawnPricePop(p.delta, p.reason, p.lp, p.artKey, p.tier)
    end
end

local function queuePricePop(ev, lp)
    if not S or not ev or not ev.delta or ev.delta == 0 or not lp then return end
    local evTier = ev.tier or (ev.delta > 0 and "good" or "drop")
    local pend = S.popPending
    if pend and ((pend.delta > 0 and ev.delta < 0) or (pend.delta < 0 and ev.delta > 0)) then
        flushPricePop()
        pend = nil
    end
    if ev.urgent then
        local totalDelta = ev.delta
        if pend and ((pend.delta > 0 and ev.delta > 0) or (pend.delta < 0 and ev.delta < 0)) then
            totalDelta = totalDelta + pend.delta
            S.popPending = nil
        else
            flushPricePop()
        end
        spawnPricePop(totalDelta, ev.reason, lp, ev.artKey, evTier)
        S.popCooldown = POP_COOLDOWN
        return
    end
    if (S.popCooldown or 0) <= 0 and not pend and abs(ev.delta) >= POP_MIN_DELTA then
        spawnPricePop(ev.delta, ev.reason, lp, ev.artKey, evTier)
        S.popCooldown = POP_COOLDOWN
        return
    end
    if not pend then
        S.popPending = {
            delta = ev.delta,
            reason = ev.reason,
            artKey = ev.artKey,
            tier = evTier,
            lp = Vector3(lp.x, lp.y, lp.z),
            maxAbs = abs(ev.delta),
            rank = TIER_RANK[evTier] or 1,
        }
    else
        pend.delta = pend.delta + ev.delta
        pend.lp = Vector3(lp.x, lp.y, lp.z)
        local r = TIER_RANK[evTier] or 1
        if r > (pend.rank or 1) or (r == (pend.rank or 1) and abs(ev.delta) >= (pend.maxAbs or 0)) then
            pend.reason = ev.reason
            pend.artKey = ev.artKey
            pend.tier = evTier
            pend.rank = r
            pend.maxAbs = abs(ev.delta)
        end
    end
end

local function sampleWindowCarve(lp)
    if not S or S.sliced or not lp then return end
    local prevWinN = #(S.carvedWindows or {})
    local gr, cot, dirt, moss = JadeField.JadeAt(lp.x, lp.y, lp.z, S.rough.J)
    CutHelper.AddCarvedWindow(S.carvedWindows, lp, getBrush().radius, gr)
    if prevWinN == 0 and #(S.carvedWindows or {}) > 0 then
        refreshToolButtons()
    end
    local nearCrack, cr, ci = JadeData.AnyCrackNear(S.rough, lp.x, lp.y, lp.z, 0.22)
    if nearCrack and ci then
        JadeData.RecordFoundCrack(S.rough, lp, ci, cr and cr.kind == "major", S.field)
    end
    local effCot = max(cot or 0, (dirt or 0) * 0.9, (moss or 0) * 0.75)
    if S.pub then
        local offer, priceEv = PublicCut.OnSample(S.pub, S.rough, lp, gr, effCot, nearCrack, S.publicMode == true)
        if priceEv then
            queuePricePop(priceEv, lp)
        end
        if S.publicMode and offer then
            flushPricePop()
            triggerPublicOffer(offer)
        end
        return
    end
end

local function rubStampAt(hit, strengthScale, emitDust, deferRebuild)
    if not S or S.sliced or not S.field or not hit then return 0 end
    local br = getBrush()
    local lp = hit.localPos
    local strength = br.strength * (strengthScale or 1.0)
    local rem = S.field:Carve(lp.x, lp.y, lp.z, br.radius, strength, S.carveSeed, S.rubProtectFn)
    S.carveSeed = (S.carveSeed or 1) + 1
    S.rubLastLp = lp
    S.rubLastWp = hit.worldPos
    if rem > 0 then
        if not deferRebuild then
            S.field:RebuildDirty(4)
            sampleWindowCarve(lp)
        end
        if not S then return rem end
        if S.sliced then
            clearBrushState()
            return rem
        end
        if emitDust ~= false and S.dust and math.random() < 0.55 then
            S.dust:Emit(hit.worldPos, br.dust, { speed = 0.85, up = 0.22, life = 0.78 })
        end
    end
    return rem
end

local function setBrushSize(tVal, showPreview)
    if not S then return end
    local t = max(0, min(1, tonumber(tVal) or DEFAULT_BRUSH_T))
    if S.brushT == nil or abs(t - S.brushT) > 1e-4 or not S.rubProtectFn then
        S.brushT = t
        S.rubProtectFn = S.field and makeRubProtectFn(S.field, getBrush().maxDepth) or nil
    end
    if showPreview ~= false then
        S.brushPreviewTimer = 0.85
    end
end

local function setBrushSizeFromX(x, w)
    local usable = max(1, (w or SLIDER_W) - SLIDER_PAD_X * 2)
    local t = max(0, min(1, (x - SLIDER_PAD_X) / usable))
    setBrushSize(t, true)
end

local function finishQuickSale(grossGold, soldVia)
    if not S or S.soldOut then return end
    S.soldOut = true
    if S.autoStashedSlabId then
        Store.RemoveJadeSlab(S.autoStashedSlabId)
        S.autoStashedSlabId = nil
    end
    local r = S.rough
    local isCo = r.partner ~= nil
    local netGold = isCo and floor(grossGold * 0.5) or floor(grossGold)
    local costRef = max(1, floor(r.costPaid or r.ask or 2500))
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
    Kit.ShowToast(string.format("%s +%s元", isCo and "合股分红" or soldVia, Kit.FmtMoney(netGold)))
    App.Goto(returnDest(), {})
end

setTorch = function(on, lp)
    if not S then return end
    if on and lp then
        S.boulderMat:SetShaderParameter("u_torch", Variant(Vector4(lp.x, lp.y, lp.z, 1.0)))
        if S.rough and S.rough.kind == "jade" then
            local tr = JadeData.TorchReading(S.rough, lp)
            S.lastTorchRead = tr
            S.lastTorchTimer = 2.6
            if tr.hasCrack and tr.crackIndex then
                JadeData.RecordFoundCrack(S.rough, lp, tr.crackIndex, tr.isMajorCrack, S.field)
            end
        end
        if Gfx.keyLight then Gfx.keyLight.brightness = 0.16 end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.08 end
        if S.backdrop and (not S.publicMode or S.viewMode == "overview") then
            PublicCut.SetBackdropDim(S.backdrop, 0.30)
        end
    else
        S.boulderMat:SetShaderParameter("u_torch", Variant(Vector4(0, 0, 0, 0)))
        if Gfx.keyLight then Gfx.keyLight.brightness = 1.65 end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.90 end
        if S.backdrop then PublicCut.SetBackdropDim(S.backdrop, 1.0) end
    end
end

setStudioCamLevel = function(level, instant)
    if not S or not Gfx.cameraNode or not Gfx.camera then return end
    if S.publicMode and S.viewMode ~= "closeup" then return end
    Task.Cancel("jadecut_cam")
    local spinY = (S.spin and S.spin.position.y) or 0.05
    local targetPos = level and Vector3(0, spinY, -5.8) or Vector3(0, 1.0, -5.6)
    local targetLook = level and Vector3(0, spinY, 0) or Vector3(0, -0.05, 0)
    local targetFov = level and 36.0 or 38.0
    if instant then
        Gfx.cameraNode.position = targetPos
        Gfx.cameraNode:LookAt(targetLook)
        Gfx.camera.fov = targetFov
        S.camLevel = level == true
        return
    end
    local p0 = Vector3(Gfx.cameraNode.position.x, Gfx.cameraNode.position.y, Gfx.cameraNode.position.z)
    local l0 = (S.camLevel and Vector3(0, spinY, 0)) or Vector3(0, -0.05, 0)
    local f0 = Gfx.camera.fov or 38.0
    S.camLevel = level == true
    Task.Run("jadecut_cam", function()
        Task.Tween(0.24, function(k)
            if not S or not Gfx.cameraNode or not Gfx.camera then return end
            Gfx.cameraNode.position = p0:Lerp(targetPos, k)
            Gfx.cameraNode:LookAt(l0:Lerp(targetLook, k))
            Gfx.camera.fov = f0 + (targetFov - f0) * k
        end)
    end)
end

switchActiveHalf = function(halfKey)
    if not S or not S.sliced or S.cutting then return end
    halfKey = (halfKey == "A") and "A" or "B"
    S.activeHalf = halfKey
    if S.halfANode then S.halfANode:SetDeepEnabled(halfKey == "A") end
    if S.halfBNode then S.halfBNode:SetDeepEnabled(halfKey == "B") end
    local cutUse = (halfKey == "A") and S.cutA or S.cut
    if S.spin and cutUse and S.turn then
        local localOut = Vector3(-cutUse.n.x, -cutUse.n.y, -cutUse.n.z)
        local q0 = Quaternion(S.spin.rotation)
        local alignQ = quatAlignOut((q0 * localOut):Normalized(), Vector3(0, 0, -1))
        local targetQ = (alignQ * q0):Normalized()
        S.turn.auto = 0
        Task.Cancel("jadecut_half")
        Task.Run("jadecut_half", function()
            Task.Tween(0.28, function(k)
                if not S or not S.spin or not S.turn then return end
                local q = q0:Slerp(targetQ, k)
                S.spin.rotation = q
                S.turn:SetQuaternion(q)
            end)
        end)
    end
    refreshToolButtons()
end

applyPublicView = function(mode, afterTool)
    if not S or not S.publicMode then return end
    mode = (mode == "closeup") and "closeup" or "overview"
    S.viewMode = mode
    if afterTool then S.tool = afterTool end
    setTorch(false)
    Task.Cancel("jadecut_cam")

    if mode == "closeup" then
        if S.bench then S.bench:SetFloorVisible(true) end
        if S.backdrop and S.backdrop.node then S.backdrop.node:SetEnabled(false) end
        if S.pubShadows then
            if S.pubShadows.aoNode then S.pubShadows.aoNode:SetEnabled(false) end
            if S.pubShadows.castNode then S.pubShadows.castNode:SetEnabled(false) end
        end
        Gfx.SetBgColor(0.028, 0.035, 0.039)
        if Gfx.zone then
            Gfx.zone.ambientColor = Color(0.08, 0.07, 0.065)
            Gfx.zone.fogStart = 5.5
            Gfx.zone.fogEnd = 13.5
        end
        local sc = S.closeupSc or 1.0
        S.spin.scale = Vector3(sc, sc, sc)
        S.spin.position = Vector3(0, -0.06, 0)
        setStudioCamLevel(S.tool == "saw" or S.sliced == true, true)
        PublicCut.ConfigureStudioMat(S.boulderMat)
        if S.sparks then S.sparks.size = 0.14 end
        if S.dust then
            S.dust.size = 0.24
            S.dust.color = Gfx.Col({ 0.75, 0.74, 0.70 })
        end
        if topbar and topbar.backBtn then topbar.backBtn:SetText("回桌台") end
        if not S.sliced then S.hintMain = toolHint(S.tool) end
    else
        if S.bench then S.bench:SetFloorVisible(false) end
        if S.backdrop and S.backdrop.node then S.backdrop.node:SetEnabled(true) end
        if S.pubShadows then
            S.pubShadows.lastTableY = nil
            if S.pubShadows.aoNode then S.pubShadows.aoNode:SetEnabled(true) end
            if S.pubShadows.castNode then S.pubShadows.castNode:SetEnabled(true) end
        end
        Gfx.SetBgColor(0.04, 0.035, 0.03)
        if Gfx.zone then
            Gfx.zone.ambientColor = Color(0.08, 0.07, 0.065)
            Gfx.zone.fogStart = 60.0
            Gfx.zone.fogEnd = 120.0
        end
        if Gfx.cameraNode and Gfx.camera then
            Gfx.cameraNode.position = Vector3(0, 2.46, -6.77)
            Gfx.cameraNode:LookAt(Vector3(0, 0.0, 0))
            Gfx.camera.fov = 38.0
        end
        if S.backdrop then PublicCut.SyncBackdropPose(S.backdrop) end
        local sc = S.overviewSc or 0.46
        S.spin.scale = Vector3(sc, sc, sc)
        if S.field then
            S.hullPts = PublicCut.SampleFieldHull(S.field)
        end
        local tableY = S.backdrop and PublicCut.TableWorldY(S.backdrop) or -0.61
        PublicCut.ConfigureBoulderMat(S.boulderMat, tableY)
        if S.pubShadows then
            PublicCut.SyncBoulderOnTable(S.backdrop, S.spin, S.hullPts, S.pubShadows, S.boulderMat, false, false, 0, true)
        end
        if S.sparks then S.sparks.size = 0.09 end
        if S.dust then
            S.dust.size = 0.14
            S.dust.color = Gfx.Col({ 0.72, 0.68, 0.60 })
        end
        if topbar and topbar.backBtn then topbar.backBtn:SetText(returnLabel()) end
        if not S.sliced then S.hintMain = overviewHint() end
    end
    refreshToolButtons()
end

switchPublicView = function(targetMode, instant, afterTool, onDone)
    if not S or not S.publicMode then return end
    targetMode = (targetMode == "closeup") and "closeup" or "overview"
    if S.viewMode == targetMode and not S.viewSwitching then
        if afterTool and not S.sliced then
            S.tool = afterTool
            S.hintMain = (targetMode == "closeup") and toolHint(afterTool) or overviewHint()
            refreshToolButtons()
        end
        if onDone then onDone() end
        return
    end
    Task.Cancel("jadecut_view")
    clearBrushState()
    clearPricePops()
    S.torching = false
    S.turning = false
    S.cutLine = nil
    S.down = nil
    setTorch(false)
    if instant then
        S.viewFade = 0
        S.viewSwitching = false
        applyPublicView(targetMode, afterTool)
        if onDone then onDone() end
        return
    end
    S.viewSwitching = true
    refreshToolButtons()
    Task.Run("jadecut_view", function()
        Task.Tween(0.08, function(k)
            if S then S.viewFade = k end
        end)
        if not S then return end
        applyPublicView(targetMode, afterTool)
        Task.Tween(0.10, function(k)
            if S then S.viewFade = 1.0 - k end
        end)
        if S then
            S.viewFade = 0
            S.viewSwitching = false
            refreshToolButtons()
            if onDone then onDone() end
        end
    end)
end

local function performSawCutPlane(n, d, cutTag)
    if not S or S.sliced or S.cutting or not S.field then return end
    n = Vector3(n.x or n[1] or 0, n.y or n[2] or 1, n.z or n[3] or 0).normalized
    d = max(-0.32, min(0.32, tonumber(d) or 0))
    if (n:DotProduct(Vector3(0, 0, 0)) - d) < 0 then
        -- 令 halfB (sd > 0) 保留较厚一侧
        n = -n
        d = -d
    end

    S.cutting = true
    S.cutLine = nil
    S.lastTorchRead = nil
    S.lastTorchTimer = 0
    clearBrushState()
    clearPricePops()
    S.torching = false
    S.turning = false
    S.down = nil
    setTorch(false)
    S.turn:End()
    S.turn.auto = 0
    S.cutTag = cutTag or S.cutTag or "满面稳切"
    S.hintMain = "按「" .. S.cutTag .. "」下锯..."
    refreshToolButtons()
    setStudioCamLevel(true, false)
    Audio.Loop("saw", 0.52)

    local dur = 0.78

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
        Task.Tween(0.16, function() end)
        if not S or not S.sawNode then
            Audio.Loop("saw", 0)
            return
        end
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
        JadeMat.SetBoulderCoreReveal(S.boulderMat, S.rough, true)
        S.halfANode = Boulder.AttachBoulder(fieldA, S.spin, S.boulderMat)
        S.halfBNode = Boulder.AttachBoulder(fieldB, S.spin, S.boulderMat)
        if S.publicMode then
            S.hullPts = PublicCut.SampleFieldHull(fieldB)
        end

        -- 把 halfB 的切面（外法线为 -n）缓缓撬开并正对相机，同时保留 halfA 供切半预览与双半取料
        ---@type Quaternion
        local qCur = Quaternion(S.spin.rotation)
        ---@type Vector3
        local worldOut = (qCur * (-n)):Normalized()
        local alignQ = quatAlignOut(worldOut, Vector3(0, 0, -1))
        ---@type Quaternion
        local targetSpinQ = (alignQ * qCur):Normalized()
        setStudioCamLevel(true, false)

        Task.Tween(0.55, function(k)
            if not S then return end
            if S.halfANode then
                S.halfANode.position = Vector3(-n.x * k * 1.15, -n.y * k * 1.15 + k * 0.25, -n.z * k * 1.15)
            end
            S.spin.rotation = qCur:Slerp(targetSpinQ, k)
        end)
        if not S then return end
        if S.halfANode then
            S.halfANode.position = Vector3(0, 0, 0)
            S.halfANode:SetDeepEnabled(false)
        end

        -- 同步 Turn 控制器，避免 Update 覆盖对准旋转
        S.turn:SetQuaternion(targetSpinQ)
        S.turn.auto = 0

        S.cut = { n = cutN, d = d }
        S.cutA = { n = V(-cutN.x, -cutN.y, -cutN.z), d = -d }
        S.bests = Pick.BestPlacements(S.rough, fieldB, S.cut)
        S.bestsA = Pick.BestPlacements(S.rough, fieldA, S.cutA)
        local bestB, bestA = 0, 0
        for _, v in pairs(S.bests) do
            if v.e and v.e.value > bestB then bestB = v.e.value end
        end
        for _, v in pairs(S.bestsA) do
            if v.e and v.e.value > bestA then bestA = v.e.value end
        end

        local keepKey = (bestB > 0 or bestA <= 0) and "B" or "A"
        local otherKey = (keepKey == "B") and "A" or "B"
        local bestOther = (otherKey == "A") and bestA or bestB
        S.activeHalf = keepKey
        if keepKey == "A" then
            if S.halfBNode then S.halfBNode:SetDeepEnabled(false) end
            if S.halfANode then S.halfANode:SetDeepEnabled(true) end
            if S.spin and S.cutA and S.turn then
                local q0 = Quaternion(S.spin.rotation)
                local outA = (q0 * Vector3(-S.cutA.n.x, -S.cutA.n.y, -S.cutA.n.z)):Normalized()
                local qA = (quatAlignOut(outA, Vector3(0, 0, -1)) * q0):Normalized()
                S.spin.rotation = qA
                S.turn:SetQuaternion(qA)
            end
            if S.publicMode and fieldA then
                S.hullPts = PublicCut.SampleFieldHull(fieldA)
            end
        end

        local bestVal = bestA + bestB
        local ask = max(250, S.rough.costPaid or S.rough.ask or 2500)
        local verdict = "平局收手"
        if bestVal <= 0 then
            verdict = "满裂切垮"
        elseif bestVal >= ask * 2.0 then
            verdict = "大涨！"
            Audio.Play("sparkle")
        elseif bestVal >= ask * 1.10 then
            verdict = "切涨了"
            Audio.Play("meet")
        elseif bestVal < ask * 0.80 then
            verdict = "切垮了"
        end
        local shift = JadeData.CoreShiftInfo(S.rough)
        S.coreShift = shift
        if shift and shift.kind == "inward" then
            Audio.Play("sparkle")
        elseif shift and shift.kind == "downgrade" and bestVal < ask * 1.10 then
            Audio.Play("drop", 0.75)
        end
        S.verdict = verdict
        S.bestB = bestB
        S.bestA = bestA
        S.savedB = false
        S.savedA = false
        S.autoStashedSlabId = nil
        S.topBanner = nil
        if bestOther > 0 then
            if not (S.rough and S.rough.partner) then
                local otherBests = (otherKey == "A") and S.bestsA or S.bests
                local otherOpts = (otherKey == "A") and { usedB = true, usedA = false } or { usedB = false, usedA = true }
                otherOpts.fitVals = Pick.ExtractFitVals(otherBests)
                local stashed, stashErr = Store.AddJadeSlab(S.rough, S.cut, bestOther, otherOpts)
                if stashed then
                    if otherKey == "A" then
                        S.savedA = true
                        if S.halfA then S.halfA:Destroy(); S.halfA = nil end
                        if S.halfANode then S.halfANode:Remove(); S.halfANode = nil end
                    else
                        S.savedB = true
                        if S.halfB then S.halfB:Destroy(); S.halfB = nil end
                        if S.halfBNode then S.halfBNode:Remove(); S.halfBNode = nil end
                    end
                    S.autoStashedSlabId = stashed.id
                    if Store.slabBestsCache then
                        Store.slabBestsCache[stashed.id] = otherBests
                    end
                    Store.Flush()
                    S.topBanner = { text = "另一片切料已自动存入半料仓库", timer = 4.6, dur = 4.6, warn = false }
                else
                    S.topBanner = { text = (stashErr or "半料仓库已满") .. "，请清理后再存", timer = 4.6, dur = 4.6, warn = true }
                end
            else
                S.topBanner = { text = "买断后另一片将自动存入半料仓库", timer = 4.6, dur = 4.6, warn = false }
            end
        end
        S.bestVal = bestVal
        S.buyoutCost = S.rough.partner and floor(bestVal * 0.36) or 0
        S.sliced = true
        S.cutting = false
        if bestVal <= 0 then
            S.hintMain = "满裂切垮 · 可碎料回收"
        elseif shift and shift.label then
            S.hintMain = string.format("%s·%s·最高%s元", verdict, shift.label, Kit.FmtMoney(bestVal))
        else
            S.hintMain = string.format("%s · 最高可取 %s 元", verdict, Kit.FmtMoney(bestVal))
        end
        if S.pub then
            local postOffer = PublicCut.OnSliced(S.pub, S.rough, bestVal, S.publicMode == true)
            if S.publicMode and postOffer then triggerPublicOffer(postOffer) end
        end
        refreshToolButtons()
    end)
end

local function performOptimalCut()
    if not S or S.sliced or S.cutting or not S.field then return end
    local plan = CutHelper.ChooseOptimalCut(S.rough, S.field, S.carvedWindows, S.usedCutPlanes)
    S.usedCutPlanes = S.usedCutPlanes or {}
    S.usedCutPlanes[#S.usedCutPlanes + 1] = { n = plan.n, d = plan.d }
    performSawCutPlane(plan.n, plan.d, plan.tag)
end

local function saveSlicedSlab(silent)
    if not S or not S.sliced or S.soldOut or S.slabSaved then return false, 0 end
    if (S.bestVal or 0) <= 0 or not S.cut then return false, 0 end
    if S.rough and S.rough.partner then
        if silent then return false, 0 end
        local buyout = S.buyoutCost or floor((S.bestVal or 1000) * 0.36)
        if not Economy.SpendMoney(buyout, "买断合股毛料") then
            Kit.ShowToast(string.format("买断需 %s 元，资金不足", Kit.FmtMoney(buyout)), true)
            return false, 0
        end
        S.rough.costPaid = (S.rough.costPaid or 0) + buyout
        S.rough.partner = nil
        Kit.RefreshChrome()
        Audio.Play("coin")
    end
    local first = (S.activeHalf == "A") and "A" or "B"
    local second = (first == "A") and "B" or "A"
    local savedCount, lastErr = 0, nil
    for _, key in ipairs({ first, second }) do
        local isA = (key == "A")
        local val = isA and (S.bestA or 0) or (S.bestB or 0)
        local already = isA and S.savedA or S.savedB
        if val > 0 and not already then
            local halfBests = isA and S.bestsA or S.bests
            local opts = isA and { usedB = true, usedA = false } or { usedB = false, usedA = true }
            opts.fitVals = Pick.ExtractFitVals(halfBests)
            local slab, err = Store.AddJadeSlab(S.rough, S.cut, val, opts)
            if slab then
                savedCount = savedCount + 1
                if isA then S.savedA = true else S.savedB = true end
                if Store.slabBestsCache and halfBests then
                    Store.slabBestsCache[slab.id] = halfBests
                end
            else
                lastErr = err
            end
        end
    end
    if savedCount > 0 then
        Store.Flush()
    elseif not silent then
        Kit.ShowToast(lastErr or "切料库已满", true)
    end
    S.slabSaved = (S.savedB or (S.bestB or 0) <= 0) and (S.savedA or (S.bestA or 0) <= 0)
    return savedCount > 0, savedCount
end

local function returnUncutRoughToWarehouse()
    if not S or not S.rough or S.sliced or S.soldOut or S.roughReturned then return false end
    local r = S.rough
    if type(S.carvedWindows) == "table" and #S.carvedWindows > 0 then
        r.preWindows = type(r.preWindows) == "table" and r.preWindows or {}
        for _, cw in ipairs(S.carvedWindows) do
            local dup = false
            for _, pw in ipairs(r.preWindows) do
                local dx = (cw.x or 0) - (pw.x or 0)
                local dy = (cw.y or 0) - (pw.y or 0)
                local dz = (cw.z or 0) - (pw.z or 0)
                if dx * dx + dy * dy + dz * dz < 0.04 then
                    pw.r = max(pw.r or 0.18, cw.r or 0.18)
                    dup = true
                    break
                end
            end
            if not dup then
                r.preWindows[#r.preWindows + 1] = {
                    x = cw.x or 0, y = cw.y or 0, z = cw.z or -0.8,
                    r = cw.r or 0.20,
                }
            end
        end
        while #r.preWindows > 12 do
            table.remove(r.preWindows, 1)
        end
        if #r.preWindows > 0 then
            r.form = "window"
            r.playerWindowed = true
        end
    end
    Store.ReturnWarehouseRough(r)
    S.roughReturned = true
    return true
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function()
            if isInputBlocked() or (S and S.cutting) then return end
            if S and S.publicMode and S.viewMode == "closeup" then
                switchPublicView("overview", false)
            else
                if S and not S.sliced and not S.soldOut then
                    if returnUncutRoughToWarehouse() then
                        if S.rough and S.rough.playerWindowed == true then
                            Kit.ShowToast("已留存擦窗并退回仓库，可去坊市「收购」钓鱼售出")
                        else
                            Kit.ShowToast("原石已退回原石仓库")
                        end
                    end
                elseif S and S.sliced and not S.soldOut and not S.slabSaved and (S.bestVal or 0) > 0 then
                    if S.rough and S.rough.partner then
                        Kit.ShowToast("合股料请先选择分红或买断", true)
                        return
                    end
                    if saveSlicedSlab(true) then
                        Kit.ShowToast("切料已自动暂存")
                    end
                end
                App.Goto(returnDest(), {})
            end
        end,
    }

    local function toolBtn(id, label, onTap)
        local b = Kit.Btn {
            text = label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            flexShrink = 1,
            height = 44,
            fontSize = 13,
            paddingHorizontal = 4,
            onClick = function()
                if not S or S.sliced or S.cutting or isInputBlocked() then return end
                if S.publicMode and S.viewMode == "overview" then
                    switchPublicView("closeup", false, id)
                else
                    S.tool = id
                    if onTap then onTap() end
                    refreshToolButtons()
                end
            end,
        }
        toolBtns[id] = b
        return b
    end

    local bWin = toolBtn("window", "擦窗", function()
        S.hintMain = toolHint("window")
        setStudioCamLevel(false, false)
    end)
    local bTorch = toolBtn("torch", "打灯", function()
        S.hintMain = toolHint("torch")
        setStudioCamLevel(false, false)
    end)
    local bSaw = Kit.Btn {
        text = "切石",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        flexShrink = 1,
        height = 44,
        fontSize = 13,
        paddingHorizontal = 4,
        onClick = function()
            if not S or S.sliced or S.cutting or isInputBlocked() then return end
            if S.publicMode and S.viewMode == "overview" then
                switchPublicView("closeup", false, "window", performOptimalCut)
            else
                setStudioCamLevel(true, false)
                performOptimalCut()
            end
        end,
    }
    toolBtns.saw = bSaw

    halfBtnB = Kit.Btn {
        text = "片料甲",
        variant = "secondary",
        width = 96,
        height = 32,
        fontSize = 12,
        onClick = function() switchActiveHalf("B") end,
    }
    halfBtnA = Kit.Btn {
        text = "片料乙",
        variant = "secondary",
        width = 96,
        height = 32,
        fontSize = 12,
        onClick = function() switchActiveHalf("A") end,
    }
    halfSwitchRow = UI.Panel {
        position = "absolute",
        left = 0,
        right = 0,
        top = 156,
        flexDirection = "row",
        justifyContent = "center",
        gap = 10,
        visible = false,
        pointerEvents = "box-none",
        children = { halfBtnB, halfBtnA },
    }

    brushSlider = Kit.Canvas {
        id = "brushSliderBar",
        position = "relative",
        width = SLIDER_W,
        height = SLIDER_H,
        pointerEvents = "auto",
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local disabled = S.sliced or S.cutting or isInputBlocked()
            local aMul = disabled and 0.48 or 1.0
            local t = max(0, min(1, S.brushT or DEFAULT_BRUSH_T))
            local cy = h * 0.5

            Draw.RoundRect(vg, 2, 5, w - 4, h - 6, 8, nvgRGBA(0, 0, 0, floor(96 * aMul)))
            Draw.NineSlice(vg, "Textures/UI/btn_ink.png", 0, 3, w, h - 6, { dstX = 12, dstY = 10, srcX = 28, srcY = 26 }, 0.96 * aMul)

            -- 左右端点尺寸圆环图标（小环 -> 大环，无需文字）
            nvgBeginPath(vg)
            nvgCircle(vg, 22, cy, 4.0)
            nvgFillColor(vg, nvgRGBA(14, 20, 18, floor(190 * aMul)))
            nvgFill(vg)
            nvgStrokeColor(vg, Theme.Nvg(C.gold, floor(210 * aMul)))
            nvgStrokeWidth(vg, 1.5)
            nvgStroke(vg)

            nvgBeginPath(vg)
            nvgCircle(vg, w - 22, cy, 8.2)
            nvgFillColor(vg, nvgRGBA(14, 20, 18, floor(190 * aMul)))
            nvgFill(vg)
            nvgStrokeColor(vg, Theme.Nvg(C.gold, floor(225 * aMul)))
            nvgStrokeWidth(vg, 1.6)
            nvgStroke(vg)

            -- 刻度线 + 凹槽轨道 + 翡翠流金渐变填充
            local tx = SLIDER_PAD_X
            local tw = max(1, w - SLIDER_PAD_X * 2)
            for i = 0, 4 do
                local px = tx + (i / 4) * tw
                local tickA = floor((i == 2 and 125 or 78) * aMul)
                nvgBeginPath(vg)
                nvgMoveTo(vg, px, cy - 9.0)
                nvgLineTo(vg, px, cy - 5.5)
                nvgMoveTo(vg, px, cy + 5.5)
                nvgLineTo(vg, px, cy + 9.0)
                nvgStrokeColor(vg, nvgRGBA(223, 193, 134, tickA))
                nvgStrokeWidth(vg, 1.0)
                nvgStroke(vg)
            end

            Draw.RoundRect(vg, tx, cy - 3, tw, 6, 3, nvgRGBA(10, 14, 13, floor(242 * aMul)), nvgRGBA(223, 193, 134, floor(98 * aMul)), 1.0)
            local fw = t * tw
            if fw > 1.5 then
                nvgBeginPath(vg)
                nvgRoundedRect(vg, tx + 0.5, cy - 2.5, max(5, fw - 1), 5, 2.5)
                if nvgLinearGradient then
                    nvgFillPaint(vg, nvgLinearGradient(vg, tx, cy, tx + tw, cy,
                        nvgRGBA(46, 158, 106, floor(245 * aMul)),
                        nvgRGBA(223, 193, 134, floor(250 * aMul))))
                else
                    nvgFillColor(vg, nvgRGBA(66, 196, 138, floor(240 * aMul)))
                end
                nvgFill(vg)
            end

            -- 黄铜镶玉滑钮
            local kx = tx + t * tw
            if S.brushDragging and not disabled then
                nvgBeginPath(vg)
                nvgCircle(vg, kx, cy, 14.5)
                nvgFillColor(vg, nvgRGBA(223, 193, 134, 72))
                nvgFill(vg)
            end
            nvgBeginPath(vg)
            nvgCircle(vg, kx, cy + 1.5, 10.2)
            nvgFillColor(vg, nvgRGBA(0, 0, 0, floor(158 * aMul)))
            nvgFill(vg)

            nvgBeginPath(vg)
            nvgCircle(vg, kx, cy, 9.2)
            if nvgLinearGradient then
                nvgFillPaint(vg, nvgLinearGradient(vg, kx, cy - 9.2, kx, cy + 9.2,
                    nvgRGBA(244, 224, 170, floor(255 * aMul)),
                    nvgRGBA(176, 138, 72, floor(255 * aMul))))
            else
                nvgFillColor(vg, Theme.Nvg(C.gold, floor(255 * aMul)))
            end
            nvgFill(vg)
            nvgStrokeColor(vg, nvgRGBA(24, 32, 29, floor(240 * aMul)))
            nvgStrokeWidth(vg, 1.2)
            nvgStroke(vg)

            nvgBeginPath(vg)
            nvgCircle(vg, kx, cy, 4.4)
            if nvgLinearGradient then
                nvgFillPaint(vg, nvgLinearGradient(vg, kx, cy - 4.4, kx, cy + 4.4,
                    nvgRGBA(148, 246, 198, floor(255 * aMul)),
                    nvgRGBA(38, 150, 98, floor(255 * aMul))))
            else
                nvgFillColor(vg, Theme.Nvg(C.jade, floor(255 * aMul)))
            end
            nvgFill(vg)

            nvgBeginPath(vg)
            nvgCircle(vg, kx - 1.5, cy - 1.5, 1.3)
            nvgFillColor(vg, nvgRGBA(255, 252, 244, floor(220 * aMul)))
            nvgFill(vg)
        end,
        onDown = function(x, _, w)
            if not S or S.sliced or S.cutting or isInputBlocked() or not isBrushBarVisible() then return end
            S.brushDragging = true
            if S.turn then S.turn.auto = 0 end
            setBrushSizeFromX(x, w)
        end,
        onMove = function(x, _, w)
            if not S or not S.brushDragging or isInputBlocked() or not isBrushBarVisible() then return end
            setBrushSizeFromX(x, w)
        end,
        onUp = function()
            if S and S.brushDragging then
                S.brushDragging = false
                S.brushPreviewTimer = 0.55
                Audio.Play("click", 0.35)
            end
        end,
    }
    brushSlider.props.onPointerCancel = function()
        if S then S.brushDragging = false end
    end

    brushRow = UI.Panel {
        id = "brushSizeRow",
        position = "absolute",
        left = 0,
        right = 0,
        bottom = 73,
        height = SLIDER_H,
        flexDirection = "row",
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        pointerEvents = "box-none",
        children = { brushSlider },
    }

    altBtn = Kit.Btn {
        text = "出手",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        flexShrink = 1,
        height = 44,
        paddingHorizontal = 4,
        fontSize = 12,
        visible = false,
        onClick = function()
            if not S or S.cutting or S.soldOut or isInputBlocked() then return end
            if S.sliced then
                local askRef = max(250, S.rough.costPaid or S.rough.ask or 1000)
                local scrapVal = max(80, Config.RoundPrice(askRef * 0.08))
                local isScrap = (S.bestVal or 0) <= 0
                local v = max(scrapVal, floor((S.bestVal or 0) * 0.85))
                finishQuickSale(v, S.rough.partner and "合股分红" or (S.publicMode and "当场出手" or (isScrap and "碎料回收" or "当场出手")))
            end
        end,
    }

    undoBtn = Kit.Btn {
        text = "回刀",
        variant = "secondary",
        width = 56,
        height = 44,
        paddingHorizontal = 2,
        fontSize = 12,
        visible = false,
        onClick = function() end,
    }

    storeBtn = Kit.Btn {
        text = "存切料",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        flexShrink = 1,
        height = 44,
        paddingHorizontal = 2,
        fontSize = 12,
        visible = false,
        onClick = function()
            if not S or not S.sliced or S.soldOut or isInputBlocked() then return end
            local ok, nSaved = saveSlicedSlab(false)
            if ok then
                Audio.Play("pop", 0.75)
                Kit.ShowToast(nSaved > 1 and string.format("已存 %d 片切料，可去精工台加工", nSaved) or "已存切料，可去精工台加工")
                App.Goto(returnDest(), {})
            end
        end,
    }

    nextBtn = Kit.Btn {
        text = "去取料",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        flexShrink = 1,
        height = 44,
        paddingHorizontal = 4,
        fontSize = 13,
        disabledTextColor = { 196, 186, 170, 224 },
        disabled = true,
        onClick = function()
            if not S or S.soldOut or isInputBlocked() then return end
            if not S.sliced then
                local canSellWindowed = (not S.publicMode) and (
                    (#(S.carvedWindows or {}) > 0) or (S.rough and S.rough.playerWindowed == true)
                )
                if not canSellWindowed then return end
                if returnUncutRoughToWarehouse() then
                    Kit.ShowToast("已留存擦窗印记，前往坊市收购售出")
                end
                App.Goto("market_hub", { view = "buyback_shop", buybackTab = "rough" })
                return
            end
            if S.rough.partner then
                local buyout = S.buyoutCost or floor((S.bestVal or 1000) * 0.36)
                if not Economy.SpendMoney(buyout, "买断合股毛料") then
                    Kit.ShowToast(string.format("买断需 %s 元，资金不足", Kit.FmtMoney(buyout)), true)
                    return
                end
                S.rough.costPaid = (S.rough.costPaid or 0) + buyout
                S.rough.partner = nil
                Store.MarkDirty()
                Kit.RefreshChrome()
                Audio.Play("coin")
            end
            local curKey = (S.activeHalf == "A") and "A" or "B"
            local otherKey = (curKey == "B") and "A" or "B"
            local bestCur = (curKey == "A") and (S.bestA or 0) or (S.bestB or 0)
            local bestOther = (otherKey == "A") and (S.bestA or 0) or (S.bestB or 0)
            if bestCur <= 0 and bestOther > 0 then
                curKey, otherKey = otherKey, curKey
                bestCur, bestOther = bestOther, bestCur
                Kit.ShowToast("当前半片满裂，已切至可用那片")
            end
            if bestOther > 0 then
                local already = (otherKey == "A") and S.savedA or S.savedB
                if not already then
                    local otherBests = (otherKey == "A") and S.bestsA or S.bests
                    local opts = (otherKey == "A") and { usedB = true, usedA = false } or { usedB = false, usedA = true }
                    opts.fitVals = Pick.ExtractFitVals(otherBests)
                    local stashed = Store.AddJadeSlab(S.rough, S.cut, bestOther, opts)
                    if stashed then
                        if otherKey == "A" then S.savedA = true else S.savedB = true end
                        if Store.slabBestsCache and otherBests then
                            Store.slabBestsCache[stashed.id] = otherBests
                        end
                        Store.Flush()
                        Kit.ShowToast("另一片切料已自动存库")
                    end
                end
            end
            local curField = (curKey == "A") and S.halfA or S.halfB
            local otherField = (curKey == "A") and S.halfB or S.halfA
            local curBests = (curKey == "A") and S.bestsA or S.bests
            if otherField then otherField:Destroy() end
            if S.undoField then S.undoField:Destroy(); S.undoField = nil end
            S.halfA = nil
            S.halfB = nil
            S.slabSaved = true
            App.Goto("jadeplan", {
                rough = S.rough,
                halfKey = curKey,
                field = curField,
                cut = S.cut,
                bests = curBests,
                preferKind = (S.rough and (S.rough.tutorialRough or (Store.state and Store.state.tutorialDone ~= true))) and "buckle" or nil,
            })
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            if S.pub then
                PublicCut.DrawHud(vg, w, h, S.pub, S.rough, (not S.publicMode) or (S.viewMode == "closeup"), S.publicMode == true)
            end
            Draw.StepDots(vg, w * 0.5, 62, 3, 1)
            local rind = JadeData.RINDS[S.rough.rind] or JadeData.RINDS.huangsha
            local sName = JadeData.StoneName(S.rough.stone)
            local clue = S.rough.songhua and "带色花" or (S.rough.mang and "见皮脉" or "皮紧无明示")
            local hdrText = S.publicMode
                and string.format("公开解石 · %s (%s)", sName, rind.name)
                or string.format("%s开石 · %s (%s)", sName, rind.name, clue)
            local hdrY = 80
            if S.publicMode then
                Draw.TextFit(vg, w * 0.5, hdrY + 1.2, hdrText, w - 40, 13, { 6, 5, 4, 215 }, "c", "m", "serif", "bold", 0.5)
                Draw.TextFit(vg, w * 0.5, hdrY, hdrText, w - 40, 13, C.paper, "c", "m", "serif", "bold", 0.5)
            else
                Draw.TextFit(vg, w * 0.5, hdrY, hdrText, w - 40, 13, C.text2, "c", "m", "serif", "bold", 0.5)
            end

            if S.sliced then
                local zw = JadeData.ZhongWord(S.rough.zhong, S.rough.stone)
                local cg = 0.5
                for _, v in pairs(S.bests or {}) do
                    if v.e and v.e.green then cg = v.e.green; break end
                end
                local cw = JadeData.ColorWord(S.rough.hue, cg, S.rough.stone)
                local shift = S.coreShift
                local hasShift = shift and (shift.kind == "inward" or shift.kind == "downgrade") and shift.label
                local plY = S.publicMode and (h - 148) or (h - 196)
                Draw.PlaqueBox(vg, 26, plY, w - 52, 56, 10)
                local topStr = hasShift
                    and string.format("%s · %s · %s", S.verdict or "", shift.label, zw)
                    or string.format("%s · %s · %s", S.verdict or "", zw, cw)
                Draw.TextFit(vg, w * 0.5, plY + 18, topStr, w - 72, 15, C.gold, "c", "m", "serif", "bold", 0.8)
                local tagPre = (S.cutTag and S.cutTag ~= "") and (S.cutTag .. " · ") or ""
                local subStr
                if (S.bestVal or 0) <= 0 then
                    subStr = tagPre .. "主裂纵横 · 碎料回收"
                elseif S.rough.partner then
                    subStr = string.format("%s估%s · 买断%s", tagPre, Kit.FmtMoney(S.bestVal or 0), Kit.FmtMoney(S.buyoutCost or 0))
                elseif S.autoStashedSlabId and not S.publicMode then
                    local curBest = (S.activeHalf == "A") and (S.bestA or 0) or (S.bestB or 0)
                    subStr = string.format("%s本片估 %s · 另一片已存库", tagPre, Kit.FmtMoney(curBest, true))
                elseif hasShift then
                    subStr = string.format("%s%s→%s · 估%s元", tagPre, shift.surfWord or "", zw, Kit.FmtMoney(S.bestVal or 0))
                else
                    subStr = tagPre .. "最高可取 " .. Kit.FmtMoney(S.bestVal or 0, true)
                end
                Draw.TextFit(vg, w * 0.5, plY + 42, subStr, w - 72, 12, C.paper, "c", "m", "sans", "normal")
            elseif S.publicMode then
                if S.hintMain and S.hintMain ~= "" then
                    local hintY = isBrushBarVisible() and (h - 126) or (h - 88)
                    Draw.TextFit(vg, w * 0.5, hintY + 1.2, S.hintMain, w - 32, 13.5, { 6, 5, 4, 220 }, "c", "m", "serif", "normal", 0.6)
                    Draw.TextFit(vg, w * 0.5, hintY, S.hintMain, w - 32, 13.5, C.paper, "c", "m", "serif", "normal", 0.6)
                end
            else
                local hintY = isBrushBarVisible() and (h - 126) or (h - 150)
                Draw.Hint(vg, w * 0.5, hintY, S.hintMain, nil, false, 1.0)
            end

            -- 已打灯显影裂痕与实时水头读数卡
            if not S.sliced and not S.cutting and S.rough and S.rough.kind == "jade" then
                CutHelper.DrawCrackMarks(vg, S.rough, S.spin, w, h, S.field)
            end
            if not S.sliced and S.lastTorchRead and (S.torching or (S.lastTorchTimer or 0) > 0) then
                local tr = S.lastTorchRead
                local TONE_COLS = {
                    bad  = { 168, 38, 38, 255 },
                    warn = { 156, 98, 24, 255 },
                    mid  = { 116, 86, 38, 255 },
                    good = { 32, 114, 68, 255 },
                    top  = { 176, 114, 14, 255 },
                }
                local cCol = TONE_COLS[tr.verdictTone]
                    or (tr.hasCrack and { 168, 38, 38, 255 }
                    or (tr.blocked and { 152, 104, 34, 255 } or { 38, 108, 68, 255 }))
                local tx, ty = 12, 156
                Draw.PaperCard(vg, tx, ty, 212, 44, 8)
                Draw.TextFit(vg, tx + 10, ty + 14, string.format("打灯 · %s · %s", tr.water, tr.tone), 194, 10.5, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
                Draw.TextFit(vg, tx + 10, ty + 31, tr.crack or "透光顺畅", 194, 10.5, cCol, "l", "m", "serif", "bold")
            end

            if S.topBanner and (S.topBanner.timer or 0) > 0 then
                local tb = S.topBanner
                local dur = tb.dur or 4.6
                local elapsed = dur - tb.timer
                local a = min(1.0, elapsed / 0.22, tb.timer / 0.65)
                if a > 0.02 then
                    local bw = min(332, floor(w - 28))
                    local bx = floor((w - bw) * 0.5)
                    local by = 156
                    local bh = 32
                    local bgCol = tb.warn and nvgRGBA(68, 42, 18, floor(236 * a)) or nvgRGBA(14, 48, 38, floor(236 * a))
                    Draw.RoundRect(vg, bx, by, bw, bh, 9, bgCol, nvgRGBA(223, 193, 134, floor(225 * a)), 1.2)
                    local dotX = bx + 16
                    nvgBeginPath(vg)
                    nvgCircle(vg, dotX, by + bh * 0.5, 4.0)
                    nvgFillColor(vg, tb.warn and nvgRGBA(240, 178, 84, floor(245 * a)) or nvgRGBA(102, 224, 158, floor(245 * a)))
                    nvgFill(vg)
                    Draw.TextFit(vg, w * 0.5 + 4, by + bh * 0.5, tb.text, bw - 34, 12.5, { 252, 242, 214, floor(255 * a) }, "c", "m", "serif", "bold")
                end
            end
            if S.rubbing and S.rubLastWp and not S.sliced then
                local rx, ry = Kit.WorldToCanvas(S.rubLastWp, w, h)
                if rx and ry then
                    local rPx = calcBrushScreenRadius(S.rubLastWp, getBrush().radius, w, h)
                    nvgBeginPath(vg)
                    nvgCircle(vg, rx, ry, rPx)
                    nvgFillColor(vg, nvgRGBA(246, 224, 158, 26))
                    nvgFill(vg)
                    nvgStrokeColor(vg, nvgRGBA(12, 10, 8, 170))
                    nvgStrokeWidth(vg, 3.6)
                    nvgStroke(vg)
                    nvgBeginPath(vg)
                    nvgCircle(vg, rx, ry, rPx)
                    nvgStrokeColor(vg, Theme.Nvg(C.gold, 225))
                    nvgStrokeWidth(vg, 1.8)
                    nvgStroke(vg)
                end
            elseif (S.brushPreviewTimer or 0) > 0 and isBrushBarVisible() and S.spin then
                local alphaK = min(1.0, (S.brushPreviewTimer or 0) / 0.25)
                local centerWp = S.spin.worldPosition
                local rx, ry = Kit.WorldToCanvas(centerWp, w, h)
                if rx and ry then
                    local rPx = calcBrushScreenRadius(centerWp, getBrush().radius, w, h)
                    nvgBeginPath(vg)
                    nvgCircle(vg, rx, ry, rPx)
                    nvgFillColor(vg, nvgRGBA(246, 224, 158, floor(24 * alphaK)))
                    nvgFill(vg)
                    nvgStrokeColor(vg, nvgRGBA(12, 10, 8, floor(165 * alphaK)))
                    nvgStrokeWidth(vg, 3.4)
                    nvgStroke(vg)
                    nvgBeginPath(vg)
                    nvgCircle(vg, rx, ry, rPx)
                    nvgStrokeColor(vg, Theme.Nvg(C.gold, floor(220 * alphaK)))
                    nvgStrokeWidth(vg, 1.8)
                    nvgStroke(vg)
                end
            end

            -- 擦窗至臻表现屏闪金晕 + 落点分级艺术字与技能艺术数字飘字
            if (S.jackpotFlash or 0) > 0.005 and nvgRadialGradient then
                local fc = S.jackpotColor or { 255, 224, 132 }
                local fk = min(1.0, (S.jackpotFlash or 0) / 0.36)
                local glow = nvgRadialGradient(vg, w * 0.5, h * 0.48, min(w, h) * 0.24, max(w, h) * 0.68,
                    nvgRGBA(fc[1], fc[2], fc[3], 0),
                    nvgRGBA(fc[1], fc[2], fc[3], floor(82 * fk)))
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, h)
                nvgFillPaint(vg, glow)
                nvgFill(vg)
            end

            if S.pricePops and #S.pricePops > 0 then
                for pass = 1, 2 do
                    for _, pop in ipairs(S.pricePops) do
                        local isMythic = (pop.tier == "mythic")
                        if (pass == 1 and not isMythic) or (pass == 2 and isMythic) then
                            local dur = pop.dur or POP_DUR
                            local u = min(1, max(0, (pop.age or 0) / dur))
                            local fadeIn = isMythic and 0.06 or 0.08
                            local fadeOutStart = isMythic and 0.74 or 0.68
                            local alpha = (u < fadeIn) and (u / fadeIn)
                                or ((u > fadeOutStart) and (1 - (u - fadeOutStart) / (1 - fadeOutStart)) or 1.0)
                            if alpha > 0.02 then
                                local px, py
                                if S.spin and pop.lp then
                                    local wp = S.spin:LocalToWorld(pop.lp)
                                    px, py = Kit.WorldToCanvas(wp, w, h)
                                end
                                if not (px and py) then
                                    px = pop.lastX or (w * 0.5)
                                    py = pop.lastY or (h * 0.45)
                                else
                                    pop.lastX = px
                                    pop.lastY = py
                                end

                                local isUp = (pop.delta or 0) > 0
                                local isDropBig = (pop.tier == "drop_big")
                                local age = pop.age or 0
                                local rise = (isMythic and 28 or 44) * (1 - (1 - u) * (1 - u)) + (pop.extraRise or 0)

                                if isMythic then
                                    local sc
                                    if u < 0.08 then
                                        sc = 2.15 - 1.25 * (u / 0.08)
                                    elseif u < 0.16 then
                                        sc = 0.90 + 0.18 * ((u - 0.08) / 0.08)
                                    elseif u < 0.24 then
                                        sc = 1.08 - 0.08 * ((u - 0.16) / 0.08)
                                    else
                                        sc = 1.00
                                    end
                                    local sx = max(132, min(w - 132, px))
                                    local sy = max(212, min(h - 186, py - 34 - rise))
                                    local fc = (pop.artKey == "dahongpao" or pop.artKey == "shizihong") and { 255, 118, 86 }
                                        or ((pop.artKey == "diwanglan") and { 110, 178, 255 })
                                        or ((pop.artKey == "ziluolan") and { 212, 146, 255 })
                                        or { 255, 224, 132 }

                                    nvgSave(vg)
                                    nvgTranslate(vg, sx, sy)
                                    nvgScale(vg, sc, sc)

                                    if nvgRadialGradient then
                                        local aura = nvgRadialGradient(vg, 0, 2, 18, 128,
                                            nvgRGBA(14, 10, 8, floor(172 * alpha)),
                                            nvgRGBA(fc[1], fc[2], fc[3], 0))
                                        nvgBeginPath(vg)
                                        nvgCircle(vg, 0, 2, 128)
                                        nvgFillPaint(vg, aura)
                                        nvgFill(vg)
                                    end
                                    if u < 0.36 then
                                        local ru = u / 0.36
                                        local rWave = 28 + ru * 92
                                        nvgBeginPath(vg)
                                        nvgCircle(vg, 0, 0, rWave)
                                        nvgStrokeColor(vg, nvgRGBA(fc[1], fc[2], fc[3], floor(165 * (1 - ru) * alpha)))
                                        nvgStrokeWidth(vg, 3.2 * (1 - ru * 0.6))
                                        nvgStroke(vg)
                                    end
                                    for ri = 0, 11 do
                                        local a = ri * (PI / 6) + age * 0.45
                                        nvgBeginPath(vg)
                                        nvgMoveTo(vg, cos(a) * 26, sin(a) * 26)
                                        nvgLineTo(vg, cos(a) * 96, sin(a) * 96)
                                        nvgStrokeColor(vg, nvgRGBA(fc[1], fc[2], fc[3], floor(28 * alpha)))
                                        nvgStrokeWidth(vg, (ri % 2 == 0) and 2.8 or 1.4)
                                        nvgStroke(vg)
                                    end

                                    if not WordArt.Draw(vg, pop.artKey, 0, -20, 240, 74, alpha) then
                                        Draw.Text(vg, 0, -20, pop.reason or "", 28, C.gold, "c", "m", "serif", "bold", 0, floor(255 * alpha))
                                    end
                                    local numStr = NumberFont.Format(pop.delta, { sign = true, prefix = "[icon]", suffix = "!" })
                                    NumberFont.Draw(vg, "crit", numStr, 0, 28, 32, { align = "center", valign = "middle", alpha = alpha })
                                    nvgRestore(vg)
                                elseif isDropBig then
                                    local shake = sin(age * 46) * 3.5 * max(0, 1 - age * 3.2)
                                    local sc = (u < 0.12) and (1.28 - 0.28 * (u / 0.12)) or 1.0
                                    local sx = max(106, min(w - 106, px)) + shake
                                    local sy = max(188, min(h - 166, py - 26 - rise))
                                    local numStr = NumberFont.Format(pop.delta, { sign = true })
                                    local useTint = (type(nvgImagePatternTinted) == "function")
                                    local numStyle = useTint and "normal" or "poison"
                                    local numTint = useTint and { 255, 118, 108 } or nil
                                    local nw = NumberFont.Measure(numStyle, numStr, 26)
                                    local unitStr = "元"
                                    local jw = Draw.MeasureWidth(vg, unitStr, 17, "serif", "bold")
                                    local jGap = 2
                                    local botW = nw + jGap + jw

                                    nvgSave(vg)
                                    nvgTranslate(vg, sx, sy)
                                    nvgScale(vg, sc, sc)
                                    if nvgRadialGradient then
                                        local halo = nvgRadialGradient(vg, 0, 2, 12, 92,
                                            nvgRGBA(18, 8, 8, floor(168 * alpha)),
                                            nvgRGBA(140, 28, 24, 0))
                                        nvgBeginPath(vg)
                                        nvgCircle(vg, 0, 2, 92)
                                        nvgFillPaint(vg, halo)
                                        nvgFill(vg)
                                    end
                                    if not WordArt.Draw(vg, pop.artKey, 0, -13, 178, 48, alpha) then
                                        Draw.Text(vg, 0, -13, pop.reason or "", 20, { 255, 124, 112, 255 }, "c", "m", "serif", "bold", 0, floor(255 * alpha))
                                    end
                                    NumberFont.Draw(vg, numStyle, numStr, -botW * 0.5, 20, 26, { align = "left", valign = "middle", alpha = alpha, tint = numTint })
                                    Draw.Text(vg, -botW * 0.5 + nw + jGap + jw * 0.5, 20, "元", 17, nvgRGBA(255, 134, 120, floor(255 * alpha)), "c", "m", "serif", "bold")
                                    nvgRestore(vg)
                                else
                                    local shake = (not isUp) and (sin(age * 40) * 2.2 * max(0, 1 - age * 4.0)) or 0
                                    local sc = (u < 0.12) and (1.16 - 0.16 * (u / 0.12)) or 1.0
                                    local artMaxH = isUp and 36 or 34
                                    local aw = WordArt.Measure(vg, pop.artKey, 128, artMaxH)
                                    if aw <= 0 then
                                        aw = Draw.MeasureWidth(vg, pop.reason or "", 14, "serif", "bold")
                                    end
                                    local numStr = NumberFont.Format(pop.delta, { sign = true })
                                    local useTint = (not isUp) and (type(nvgImagePatternTinted) == "function")
                                    local numStyle = isUp and "heal" or (useTint and "normal" or "poison")
                                    local numTint = useTint and { 255, 122, 112 } or nil
                                    local numH = isUp and 24 or 22
                                    local nw = NumberFont.Measure(numStyle, numStr, numH)
                                    local jinH = isUp and 17 or 15
                                    local jw = Draw.MeasureWidth(vg, "元", jinH, "serif", "bold")
                                    local gap = 5
                                    local jGap = 2
                                    local totalW = aw + gap + nw + jGap + jw

                                    local sx = max(totalW * 0.5 + 14, min(w - totalW * 0.5 - 14, px)) + shake
                                    local sy = max(168, min(h - 142, py - 28 - rise))

                                    nvgSave(vg)
                                    nvgTranslate(vg, sx, sy)
                                    nvgScale(vg, sc, sc)
                                    if nvgRadialGradient then
                                        nvgSave(vg)
                                        nvgScale(vg, max(1.2, (totalW + 44) / 72), 0.72)
                                        local aura = nvgRadialGradient(vg, 0, 0, 8, 38,
                                            nvgRGBA(10, 14, 12, floor(142 * alpha)),
                                            nvgRGBA(10, 14, 12, 0))
                                        nvgBeginPath(vg)
                                        nvgCircle(vg, 0, 0, 38)
                                        nvgFillPaint(vg, aura)
                                        nvgFill(vg)
                                        nvgRestore(vg)
                                    end

                                    local leftX = -totalW * 0.5
                                    if not WordArt.Draw(vg, pop.artKey, leftX + aw * 0.5, 0, 128, artMaxH, alpha) then
                                        Draw.Text(vg, leftX + aw * 0.5, 0, pop.reason or "", 14, C.paper, "c", "m", "serif", "bold", 0, floor(255 * alpha))
                                    end
                                    NumberFont.Draw(vg, numStyle, numStr, leftX + aw + gap, 0, numH, { align = "left", valign = "middle", alpha = alpha, tint = numTint })
                                    local uCol = isUp and nvgRGBA(136, 244, 178, floor(255 * alpha)) or nvgRGBA(255, 138, 124, floor(255 * alpha))
                                    Draw.Text(vg, leftX + aw + gap + nw + jGap + jw * 0.5, 0, "元", jinH, uCol, "c", "m", "serif", "bold")
                                    nvgRestore(vg)
                                end
                            end
                        end
                    end
                end
            end

            if S.viewFade and S.viewFade > 0.005 then
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, h)
                nvgFillColor(vg, nvgRGBA(8, 10, 9, floor(255 * min(1.0, S.viewFade))))
                nvgFill(vg)
            end
        end,
        onDown = function(x, y, w, h)
            if not S or S.cutting or isInputBlocked() then return end
            S.down = { x = x, y = y, lastX = x, lastY = y }
            if S.publicMode and S.viewMode == "overview" then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local targetField = S.sliced and S.halfB or S.field
                local hit = ray and targetField and targetField:Raycast(ray, 20) or nil
                S.down.hitBoulder = (hit ~= nil)
                S.turning = true
                S.turn:Start()
                return
            end
            if not S.sliced and S.tool == "torch" then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local hit = ray and S.field and S.field:Raycast(ray, 20) or nil
                if hit then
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
                    S.rubCanvasW = w
                    S.rubCanvasH = h
                    S.rubScreenX = x
                    S.rubScreenY = y
                    S.rubLastX = x
                    S.rubLastY = y
                    S.rubHoldTimer = 0
                    S.rubStalled = false
                    S.rubLastSampleLp = hit.localPos and Vector3(hit.localPos.x, hit.localPos.y, hit.localPos.z) or nil
                    S.brushPreviewTimer = 0
                    S.turn.auto = 0
                    rubStampAt(hit, 1.0, true, false)
                    if S and S.rubbing then
                        Audio.Loop("rub", 0.42)
                    end
                    return
                end
            end
            S.turning = true
            S.turn:Start()
        end,
        onMove = function(x, y, w, h)
            if not S or not S.down or S.cutting or isInputBlocked() then return end
            if S.torching and S.field then
                local ray = Kit.ScreenToRay(x, y, w, h)
                local hit = ray and S.field:Raycast(ray, 20) or nil
                if hit then setTorch(true, hit.localPos) end
                return
            end
            if S.rubbing and S.field then
                S.rubCanvasW = w
                S.rubCanvasH = h
                S.rubScreenX = x
                S.rubScreenY = y
                return
            end
            if S.turning then
                S.turn:Move(x - S.down.lastX, y - S.down.lastY)
                S.down.lastX = x
                S.down.lastY = y
            end
        end,
        onUp = function(x, y, w, h)
            if not S or isInputBlocked() then return end
            local wasDown = S.down
            if S.torching then
                setTorch(false)
                S.torching = false
            end
            if S.rubbing then
                flushPricePop()
                clearBrushState()
            end
            if S.turning then
                S.turn:End()
                S.turning = false
            end
            S.down = nil
            if S.publicMode and S.viewMode == "overview" and wasDown and wasDown.hitBoulder and not S.cutting then
                local dx, dy = x - wasDown.x, y - wasDown.y
                if sqrt(dx * dx + dy * dy) < 12 then
                    switchPublicView("closeup", false, S.sliced and nil or (S.tool or "window"))
                end
            end
        end,
    }

    local offerMask = PublicCut.EnsureModal {
        onDeal = function(price, via)
            finishQuickSale(price, via)
        end,
        onClosed = function()
            refreshToolButtons()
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
            halfSwitchRow,
            brushRow,
            UI.Panel {
                position = "absolute",
                left = 12,
                right = 12,
                bottom = 24,
                flexDirection = "row",
                gap = 6,
                pointerEvents = "box-none",
                children = { bWin, bTorch, bSaw, undoBtn, altBtn, storeBtn, nextBtn },
            },
            offerMask,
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

    Task.Cancel("jadecut_view")
    PublicCut.HideModal()
    local publicMode = data.publicMode == true
    local fromAuction = data.fromAuction == true
    local fromMarket = data.fromMarket == true
    local fromWorkshop = data.fromWorkshop == true

    local root = Gfx.scene:CreateChild("JadeCutStage")
    local spin = root:CreateChild("BoulderSpin")
    local field = Boulder.BuildBoulderField(rough)
    local bMat = JadeMat.BoulderMaterial(rough)

    local bench = nil
    local backdrop = nil
    local pub = nil
    local hullPts = nil
    local pubShadows = nil
    local overviewSc = 0.46
    local closeupSc = 1.0
    local pub = PublicCut.CreateSession(rough)
    if publicMode then
        bench = Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, 1.0, -5.6 }, look = { 0, -0.05, 0 }, fov = 38, floor = "wood", floorY = -1.32 })
        if Gfx.cameraNode and Gfx.camera then
            Gfx.cameraNode.position = Vector3(0, 2.46, -6.77)
            Gfx.cameraNode:LookAt(Vector3(0, 0.0, 0))
            Gfx.camera.fov = 38.0
        end
        backdrop = PublicCut.AttachBackdrop(root, Gfx.cameraNode, Gfx.camera)
        local r0 = field.R0 or 0.95
        overviewSc = min(0.48, 0.46 / max(0.4, r0))
        closeupSc = min(1.0, 1.00 / max(0.5, r0))
        hullPts = PublicCut.SampleFieldHull(field)
        pubShadows = PublicCut.AttachTableShadow(root)
    else
        bench = Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, 1.0, -5.6 }, look = { 0, -0.05, 0 }, fov = 38, floor = "wood", floorY = -1.32 })
        spin.position = Vector3(0, 0.05, 0)
    end
    Boulder.AttachBoulder(field, spin, bMat)

    local turn = Bench.Turn.new(spin, { mode = "trackball", yaw = 22, pitch = -14, auto = 0 })
    local sawNode = makeSawDisc(root)
    local sparks = Fx.Puffs.new(root, { max = 48, size = publicMode and 0.09 or 0.14, color = { 1.0, 0.78, 0.44 }, additive = true, opacity = 0.95, drag = 2.0, gravity = 3.0 })
    local dust = Fx.Puffs.new(root, { max = 48, size = publicMode and 0.14 or 0.24, color = publicMode and { 0.72, 0.68, 0.60 } or { 0.75, 0.74, 0.70 }, opacity = 0.38, drag = 1.6, gravity = 0.4 })

    S = {
        root = root,
        spin = spin,
        rough = rough,
        field = field,
        boulderMat = bMat,
        bench = bench,
        turn = turn,
        sawNode = sawNode,
        sparks = sparks,
        dust = dust,
        tool = "window",
        brushT = max(0, min(1, tonumber(data.qaBrushT) or DEFAULT_BRUSH_T)),
        brushDragging = false,
        rubProtectFn = nil,
        brushPreviewTimer = data.qaBrushPreview and 0.75 or 0,
        rubHoldTimer = 0,
        pricePops = {},
        popPending = nil,
        popCooldown = 0,
        jackpotFlash = 0,
        jackpotColor = nil,
        torchLeft = 3,
        carveSeed = 1,
        windowCarves = 0,
        windowGreenSum = 0,
        windowGreenMax = 0,
        windowCotSum = 0,
        windowCrackHits = 0,
        windowOpened = false,
        windowOffer = nil,
        publicMode = publicMode,
        viewMode = "overview",
        viewFade = 0,
        viewSwitching = false,
        overviewSc = overviewSc,
        closeupSc = closeupSc,
        backdrop = backdrop,
        pub = pub,
        hullPts = hullPts,
        pubShadows = pubShadows,
        fromAuction = fromAuction,
        fromMarket = fromMarket,
        fromWorkshop = fromWorkshop,
        soldOut = false,
        sliced = false,
        cutting = false,
        undoUsed = false,
        undoField = nil,
        undoSpinQ = nil,
        carvedWindows = {},
        usedCutPlanes = {},
        cutTag = nil,
        coreShift = nil,
        lastTorchRead = nil,
        lastTorchTimer = 0,
        hintMain = publicMode and overviewHint() or toolHint("window"),
    }
    S.rubProtectFn = makeRubProtectFn(S.field, getBrush().maxDepth)
    if publicMode then
        local initMode = (data.qaPublicCloseup == true) and "closeup" or "overview"
        applyPublicView(initMode, data.qaPublicTool)
    elseif topbar and topbar.backBtn then
        topbar.backBtn:SetText(returnLabel())
    end
    if publicMode and pub and data.qaRevealPct then
        PublicCut.SeedQaReveal(pub, rough, tonumber(data.qaRevealPct) or 0.35)
    end
    if publicMode and pub and data.qaPublicOffer then
        if not data.qaRevealPct then
            PublicCut.SeedQaReveal(pub, rough, 0.55)
        end
        local o = PublicCut.BuildOffer(pub, rough, max(1, min(3, floor(tonumber(data.qaPublicOffer) or 2))))
        if o then triggerPublicOffer(o) end
    end
    refreshToolButtons()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if S.publicMode and S.viewMode == "overview" and S.backdrop then
        PublicCut.UpdateBackdrop(S.backdrop)
    end
    if S.pub then PublicCut.Tick(S.pub, dt) end
    if (S.lastTorchTimer or 0) > 0 and not S.torching then
        S.lastTorchTimer = max(0, S.lastTorchTimer - dt)
    end
    if S.topBanner and (S.topBanner.timer or 0) > 0 then
        S.topBanner.timer = max(0, S.topBanner.timer - dt)
        if S.topBanner.timer <= 0 then
            S.topBanner = nil
        end
    end
    if S.brushDragging and (isInputBlocked() or not isBrushBarVisible()) then
        S.brushDragging = false
    end
    if S.brushDragging then
        S.brushPreviewTimer = max(S.brushPreviewTimer or 0, 0.75)
    elseif S.brushPreviewTimer and S.brushPreviewTimer > 0 then
        S.brushPreviewTimer = max(0, S.brushPreviewTimer - dt)
    end
    if (S.popCooldown or 0) > 0 then
        S.popCooldown = max(0, S.popCooldown - dt)
        if S.popCooldown <= 0 and S.popPending then
            flushPricePop()
        end
    end
    if (S.jackpotFlash or 0) > 0 then
        S.jackpotFlash = max(0, S.jackpotFlash - dt)
    end
    if S.pricePops then
        for i = #S.pricePops, 1, -1 do
            local pop = S.pricePops[i]
            pop.age = (pop.age or 0) + dt
            if pop.age >= (pop.dur or POP_DUR) then
                table.remove(S.pricePops, i)
            end
        end
    end
    if S.rubbing and S.field and S.rubScreenX and S.rubScreenY and not S.sliced and not isInputBlocked() then
        local cw = S.rubCanvasW or graphics:GetWidth()
        local ch = S.rubCanvasH or graphics:GetHeight()
        local sx, sy = S.rubScreenX, S.rubScreenY
        local lx, ly = S.rubLastX or sx, S.rubLastY or sy
        local dx, dy = sx - lx, sy - ly
        local dist = sqrt(dx * dx + dy * dy)
        local frameRem, lastHitLp = 0, nil
        if dist >= 4 then
            S.rubStalled = false
            local stepPx = max(14, min(28, getBrush().radius * 68))
            local steps = max(1, min(3, floor(dist / stepPx + 0.5)))
            for i = 1, steps do
                if not S or not S.rubbing or not S.field then break end
                local t = i / steps
                local ray = Kit.ScreenToRay(lx + dx * t, ly + dy * t, cw, ch)
                local hit = ray and S.field:Raycast(ray, 20) or nil
                if hit then
                    local rem = rubStampAt(hit, 0.78, i == steps, true)
                    frameRem = frameRem + rem
                    lastHitLp = hit.localPos
                elseif i == steps then
                    S.rubLastLp = nil
                    S.rubLastWp = nil
                end
            end
            if S and S.rubbing then
                S.rubLastX = sx
                S.rubLastY = sy
                S.rubHoldTimer = 0
            end
        elseif not S.rubStalled then
            S.rubHoldTimer = (S.rubHoldTimer or 0) + dt
            if S.rubHoldTimer >= RUB_HOLD_INTERVAL then
                S.rubHoldTimer = 0
                local ray = Kit.ScreenToRay(sx, sy, cw, ch)
                local hit = ray and S.field:Raycast(ray, 20) or nil
                if hit then
                    local rem = rubStampAt(hit, 0.68, true, true)
                    if rem <= 0.002 then
                        S.rubStalled = true
                    else
                        frameRem = rem
                        lastHitLp = hit.localPos
                    end
                else
                    S.rubLastLp = nil
                    S.rubLastWp = nil
                end
            end
        end
        if frameRem > 0 and lastHitLp and S and S.rubbing then
            local prevLp = S.rubLastSampleLp
            if not prevLp or (lastHitLp - prevLp):Length() >= 0.06 then
                sampleWindowCarve(lastHitLp)
                if S then
                    S.rubLastSampleLp = Vector3(lastHitLp.x, lastHitLp.y, lastHitLp.z)
                end
            end
        end
    end
    if S and S.field and S.field.dirtyList and #S.field.dirtyList > 0 then
        S.field:RebuildDirty(S.rubbing and 3 or 6)
    end
    if S.turn and not S.cutting then S.turn:Update(dt) end
    if S.publicMode and S.viewMode == "overview" and S.pubShadows then
        PublicCut.SyncBoulderOnTable(S.backdrop, S.spin, S.hullPts, S.pubShadows, S.boulderMat, S.turning or S.cutting, S.torching, dt, false)
    end
    if S.sparks then S.sparks:Update(dt) end
    if S.dust then S.dust:Update(dt) end
end

function M.Exit()
    Task.Cancel("jadecut_view")
    Task.Cancel("jadecut_cam")
    Task.Cancel("jadecut_half")
    PublicCut.HideModal()
    Audio.Loop("saw", 0)
    clearBrushState()
    clearPricePops()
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

function M._GetStateForQa()
    return S
end

function M._GetQa()
    return {
        S = S,
        PublicCut = PublicCut,
        topbar = topbar,
        sawBtn = toolBtns and toolBtns.saw,
        SetPublicView = switchPublicView,
        SetBrushSize = setBrushSize,
        RubStamp = rubStampAt,
        BrushSlider = brushSlider,
        FlushPricePop = flushPricePop,
        SpawnPricePop = spawnPricePop,
        nextBtn = nextBtn,
        storeBtn = storeBtn,
        altBtn = altBtn,
        CutOptimal = performOptimalCut,
        SaveSlab = saveSlicedSlab,
        SetTorch = setTorch,
        PerformCut = function(n, d, tag)
            if n and d ~= nil then return performSawCutPlane(n, d, tag) end
            return performOptimalCut()
        end,
        SwitchHalf = switchActiveHalf,
        SetCamLevel = setStudioCamLevel,
        halfSwitchRow = halfSwitchRow,
        FinishQuickSale = finishQuickSale,
    }
end

return M