-- 原石公盘大厅（实景摊位选石 -> 真 3D 打灯挑选 -> 明码付款后带回/公切）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Config = require("Config")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local PublicAuction = require("Core/PublicAuction")
local Pack = require("Core/Pack")
local JadeData = require("Data/JadeData")
local Boulder = require("Jade/Boulder")
local JadeMat = require("Jade/JadeMat")
local CutHelper = require("Jade/CutHelper")
local Rough = require("Gem/Rough")
local Species = require("Data/Species")
local Bench = require("Stages/Bench")
local PublicCut = require("Stages/PublicCut")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, ceil, max, min, abs, sin = math.floor, math.ceil, math.max, math.min, math.abs, math.sin

local STALL_BG_TEX = "Textures/Scenes/auction_stall_bg.png"
local INSPECT_BG_TEX = "Textures/Scenes/public_auction_bg.png"

-- 按 auction_stall_bg.png (756x1344) 标定的 6 块原石摆放锚点（后排木座 #6 -> 中排左右 #1/#5 -> 前排 #2/#3/#4）
local STALL_SLOTS = {
    [1] = { u = 0.265, v = 0.594, bw = 0.215, bh = 0.112 },
    [2] = { u = 0.225, v = 0.748, bw = 0.225, bh = 0.116 },
    [3] = { u = 0.500, v = 0.750, bw = 0.230, bh = 0.118 },
    [4] = { u = 0.775, v = 0.748, bw = 0.225, bh = 0.116 },
    [5] = { u = 0.735, v = 0.594, bw = 0.215, bh = 0.112 },
    [6] = { u = 0.500, v = 0.514, bw = 0.295, bh = 0.140, hero = true },
}
local STALL_DRAW_ORDER = { 6, 1, 5, 2, 3, 4 }

local DARK_RINDS = { heiwusha = true, baishipi = true, mo = true, hui = true }

local STALL_SPRITES = {
    grand    = "Textures/Rough/stall_grand_king.png",
    gem_lot  = "Textures/Rough/stall_gem_matrix.png",
    windowed = "Textures/Rough/stall_win_yellow.png",
    classic  = "Textures/Rough/stall_win_pale.png",
    rawBlack = "Textures/Rough/stall_raw_black.png",
    rawRus   = "Textures/Rough/stall_raw_russet.png",
}

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, topRightBar, dayBtn, helpBtn, toolRow, dockPanel
---@type table|nil
local lotMetaLbl, originNoteLbl, rotToolBtn, torchToolBtn, altActionBtn, mainActionBtn
---@type table|nil
local resMask, resTitleLbl, resSubLbl, resCutBtn, resKeepBtn
---@type table|nil
local guideMask

local refreshUI
local loadLot3D
local openBuyResultModal
local enterStallView
local enterInspectView

local function isMarketMode()
    return S and S.mode == "market"
end

local function isStallView()
    return S and S.mode == "auction" and S.view == "stall"
end

local function currentItems(sess)
    return isMarketMode() and PublicAuction.MarketItems() or ((sess and sess.lots) or {})
end

local function currentLot(sess)
    local items = currentItems(sess)
    if #items == 0 then return nil, 1 end
    local idx = max(1, min(#items, S and S.lotIdx or 1))
    return items[idx], idx
end

local function getLampInfo()
    if isMarketMode() then return PublicAuction.GetMarketLamp() end
    return PublicAuction.GetLampLeft(S and S.lotIdx or 1)
end

local function drainLamp(dt)
    if isMarketMode() then return PublicAuction.DrainMarketLamp(dt) end
    return PublicAuction.DrainLamp(dt, S and S.lotIdx or 1)
end

local function lotPrice(lot)
    if not lot then return 0 end
    if lot.rough and lot.isMarket then
        return floor(lot.rough.ask or lot.reserve or 0)
    end
    return floor(lot.price or lot.reserve or 0)
end

local function resolveStallSprites(lots)
    local map = {}
    local rawChoice = {}
    for i = 1, 6 do
        local lot = lots and lots[i]
        local arch = lot and lot.archetype
        if arch == "grand" or i == 6 then
            map[i] = STALL_SPRITES.grand
        elseif arch == "gem_lot" or (lot and lot.rough and lot.rough.kind ~= "jade") then
            map[i] = STALL_SPRITES.gem_lot
        elseif arch == "windowed" then
            map[i] = STALL_SPRITES.windowed
        elseif arch == "classic" then
            map[i] = STALL_SPRITES.classic
        else
            local rind = lot and lot.rough and lot.rough.rind
            local pick = DARK_RINDS[rind] and STALL_SPRITES.rawBlack or STALL_SPRITES.rawRus
            rawChoice[#rawChoice + 1] = i
            map[i] = pick
        end
    end
    if #rawChoice == 2 then
        local a, b = rawChoice[1], rawChoice[2]
        if map[a] == map[b] then
            map[b] = (map[a] == STALL_SPRITES.rawBlack) and STALL_SPRITES.rawRus or STALL_SPRITES.rawBlack
        end
    end
    -- 兜底防重：确保 6 格互不相同
    local used = {}
    local fallback = {
        STALL_SPRITES.windowed,
        STALL_SPRITES.rawBlack,
        STALL_SPRITES.rawRus,
        STALL_SPRITES.gem_lot,
        STALL_SPRITES.classic,
        STALL_SPRITES.grand,
    }
    for i = 1, 6 do
        local s = map[i]
        if not s or used[s] then
            for _, cand in ipairs(fallback) do
                if not used[cand] then s = cand; break end
            end
        end
        map[i] = s or STALL_SPRITES.windowed
        used[map[i]] = true
    end
    return map
end

local function stallSpriteForLot(lot, idx)
    if S and S.stallSprites and idx and S.stallSprites[idx] then
        return S.stallSprites[idx]
    end
    if lot then
        if lot.archetype == "grand" or idx == 6 then return STALL_SPRITES.grand end
        if lot.archetype == "gem_lot" or (lot.rough and lot.rough.kind ~= "jade") then return STALL_SPRITES.gem_lot end
        if lot.archetype == "windowed" then return STALL_SPRITES.windowed end
        if lot.archetype == "classic" then return STALL_SPRITES.classic end
        if DARK_RINDS[lot.rough and lot.rough.rind] then return STALL_SPRITES.rawBlack end
        return STALL_SPRITES.rawRus
    end
    return STALL_SPRITES.windowed
end

local function setTorch(on, lp, sx, sy)
    if not S then return end
    if not on then
        S.torching = false
        S.torchScreen = nil
        if S.boulderMat then
            S.boulderMat:SetShaderParameter("u_torch", Variant(Vector4(0, 0, 0, 0)))
        end
        if S.gem and S.field and S.rockMat then
            S.field:SetMaterial(S.rockMat.opaque)
            S.gem:SetGlow(0, 0, 0)
        end
        if S.backdrop then
            PublicCut.SetBackdropDim(S.backdrop, 0.56)
        end
        if Gfx.keyLight then Gfx.keyLight.brightness = 1.65 end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.90 end
        return
    end

    S.torching = true
    if sx and sy then
        S.torchScreen = { x = sx, y = sy }
    end
    if S.backdrop then
        PublicCut.SetBackdropDim(S.backdrop, 0.14)
    end
    if S.boulderMat and lp then
        S.boulderMat:SetShaderParameter("u_torch", Variant(Vector4(lp.x, lp.y, lp.z, 1.0)))
        if S.lotRough and S.lotRough.kind == "jade" then
            local tr = JadeData.TorchReading(S.lotRough, lp)
            S.lastTorchRead = tr
            S.lastTorchTimer = 2.8
            if tr.hasCrack and tr.crackIndex then
                local isNew = JadeData.RecordFoundCrack(S.lotRough, lp, tr.crackIndex, tr.isMajorCrack)
                if isNew then Store.MarkDirty() end
            end
        else
            S.lastTorchRead = nil
        end
        if Gfx.keyLight then Gfx.keyLight.brightness = 0.16 end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.08 end
    elseif S.gem and S.field and S.rockMat then
        S.field:SetMaterial(S.rockMat.ghost)
        local sp = Species.SPECIES[S.lotRough and S.lotRough.species or "sapphire"]
        local t = sp and sp.tint or { 0.45, 0.72, 1.0 }
        S.gem:SetGlow(t[1] * 0.65, t[2] * 0.65, t[3] * 0.65)
        if Gfx.keyLight then Gfx.keyLight.brightness = 0.24 end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.14 end
    end
end

local function clearLot3D()
    if not S then return end
    setTorch(false)
    if S.gem then S.gem:Destroy(); S.gem = nil end
    if S.field then S.field:Destroy(); S.field = nil end
    if S.lotNode then S.lotNode:Remove(); S.lotNode = nil end
    S.boulderMat = nil
    S.rockMat = nil
    S.lotRough = nil
end

loadLot3D = function(idx, yawOverride, pitchOverride)
    if not S or not S.spin then return end
    local sess = PublicAuction.EnsureSession()
    local items = currentItems(sess)
    local lot = items[idx]
    if not lot or not lot.rough then return end

    clearLot3D()
    S.lastTorchRead = nil
    S.lastTorchTimer = 0
    S.lotIdx = idx
    S.lotRough = lot.rough

    local y0 = yawOverride or 18
    local p0 = pitchOverride or -12
    local q0 = Quaternion(p0, Vector3.RIGHT) * Quaternion(y0, Vector3.UP)
    S.turn:SetQuaternion(q0)
    S.turn.auto = 0

    local lotNode = S.spin:CreateChild("AuctionLotNode")
    S.lotNode = lotNode

    if lot.rough.kind == "jade" then
        local field = Boulder.BuildBoulderField(lot.rough)
        local bMat = JadeMat.BoulderMaterial(lot.rough)
        Boulder.AttachBoulder(field, lotNode, bMat)
        S.field = field
        S.boulderMat = bMat
    else
        local wrap = Rough.Build3DWrap(lotNode, lot.rough)
        S.field = wrap.field
        S.rockMat = wrap.rockMat
        S.gem = wrap.gem
        S.gem:Update(Gfx.cameraNode, true)
    end
end

local function refreshTorchBtnLabel()
    if not S or not torchToolBtn then return end
    local left = getLampInfo()
    local sec = max(0, ceil(left or 0))
    local txt = string.format("压灯 %ds", sec)
    if S._lastLampTxt ~= txt then
        S._lastLampTxt = txt
        torchToolBtn:SetText(txt)
    end
    torchToolBtn:SetDisabled((left or 0) <= 0.01)
end

openBuyResultModal = function(lot, paidPrice)
    if not S or not resMask or not lot then return end
    setTorch(false)
    local price = floor(paidPrice or lotPrice(lot))
    S.pendingPurchase = { lot = lot, price = price }
    resTitleLbl:SetText("购石成功")
    resSubLbl:SetText(string.format("%s · 实付 %s元", lot.title or "原石", Kit.FmtMoney(price)))
    local isJade = (lot.rough and lot.rough.kind == "jade")
    resCutBtn:SetText(isJade and "当场公切" or "现场剥岩")
    resCutBtn:SetVisible(true)
    resKeepBtn:SetVisible(true)
    resMask:SetVisible(true)
end

local function dismissGuide()
    if Store.state then
        Store.state.seenAuctionGuide = true
        Store.MarkDirty()
    end
    if guideMask then guideMask:SetVisible(false) end
end

local function buyMarketStone(goCut)
    if not S or not isMarketMode() then return end
    local lot = currentLot(PublicAuction.EnsureSession())
    local r = lot and lot.rough
    if not r or r.bought then return end
    if not goCut and (Store.WarehouseFree() or 0) <= 0 then
        Kit.ShowToast("原石仓库已满，请先清理", true)
        return
    end
    local cost = floor(r.ask or 0)
    if cost > 0 and not Economy.SpendMoney(cost, "早市购石") then
        Kit.ShowToast("资金不足", true)
        return
    end
    r.bought = true
    r.costPaid = cost
    Store.MarkDirty()
    Audio.Play("coin")
    if goCut then
        Store.Flush()
        App.Goto("jadecut", { rough = r, fromMarket = true, publicMode = true })
    else
        Store.AddWarehouseRough(r)
        Store.Flush()
        Kit.RefreshChrome()
        Kit.ShowToast("已收入工坊仓库")
        refreshUI()
    end
end

local function buyCurrentLot()
    if not S or isMarketMode() then return end
    local sess = PublicAuction.EnsureSession()
    local lot = currentLot(sess)
    if not lot then return end
    if lot.sold then
        if not lot.disposed then
            openBuyResultModal(lot, lot.price or lot.reserve)
        else
            Kit.ShowToast("该原石已购入", false)
        end
        return
    end
    local ok, res = PublicAuction.BuyLot(S.lotIdx)
    if not ok then
        Kit.ShowToast(type(res) == "string" and res or "购买失败", true)
        return
    end
    Audio.Play("gavel")
    Audio.Play("coin")
    Kit.RefreshChrome()
    refreshUI()
    openBuyResultModal(res.lot, res.price)
end

enterStallView = function()
    if not S then return end
    setTorch(false)
    clearLot3D()
    S.view = "stall"
    S.pressedLot = nil
    S.tappedLot = nil
    if S.backdrop and S.backdrop.node then
        S.backdrop.node:SetDeepEnabled(false)
    end
    if S.shadowNode then
        S.shadowNode:SetEnabled(false)
    end
    if S.root then
        S.root:SetDeepEnabled(false)
    end
    Gfx.Set3DActive(false)
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText("玉市")
    end
    refreshUI()
end

enterInspectView = function(idx, yawOverride, pitchOverride)
    if not S then return end
    S.view = "inspect"
    S.pressedLot = nil
    S.tappedLot = nil
    S.tool = S.qaHoldTorch and "torch" or "rotate"
    Gfx.Set3DActive(true)
    if S.root then
        S.root:SetDeepEnabled(true)
    end
    if S.backdrop and S.backdrop.node then
        S.backdrop.node:SetDeepEnabled(true)
        PublicCut.SyncBackdropPose(S.backdrop)
        PublicCut.SetBackdropDim(S.backdrop, 0.56)
    end
    if S.shadowNode then
        S.shadowNode:SetEnabled(true)
    end
    loadLot3D(idx or S.lotIdx or 1, yawOverride, pitchOverride)
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText(isMarketMode() and "市场" or "回摊位")
    end
    refreshUI()
end

refreshUI = function()
    if not S or not page then return end
    local sess = PublicAuction.EnsureSession()
    local mkt = isMarketMode()
    local stall = isStallView()

    if topRightBar then
        topRightBar:SetVisible(mkt or stall)
    end
    if helpBtn then
        helpBtn:SetVisible(not mkt and stall)
    end
    if toolRow then
        toolRow:SetVisible(not stall)
    end
    if dockPanel then
        dockPanel:SetVisible(not stall)
    end

    if topbar and topbar.backBtn then
        if mkt then
            topbar.backBtn:SetText("市场")
        elseif stall then
            topbar.backBtn:SetText("玉市")
        else
            topbar.backBtn:SetText("回摊位")
        end
    end

    if stall then
        Kit.RefreshChrome()
        return
    end

    local lot = currentLot(sess)
    if not lot then return end

    if rotToolBtn then
        rotToolBtn:SetActive(S.tool == "rotate", "gold")
    end
    if torchToolBtn then
        torchToolBtn:SetActive(S.tool == "torch", "jade")
    end
    S._lastLampTxt = nil
    refreshTorchBtnLabel()

    if mkt then
        local r = lot.rough
        local cost = floor(r.ask or 0)
        local orig = r.originId and JadeData.OriginDef(r.originId)
        lotMetaLbl:SetText(cost <= 0 and (lot.title .. " · 免费领") or string.format("%s · %s元", lot.title, Kit.FmtMoney(cost)))
        originNoteLbl:SetText((orig and orig.note) or "天然原石 · 压灯察色")
        altActionBtn:SetDisabled(lot.sold == true)
        altActionBtn:SetText(lot.sold and "已购入" or (cost <= 0 and "免费领料" or "收入仓库"))
        mainActionBtn:SetDisabled(lot.sold == true)
        mainActionBtn:SetText(lot.sold and "已购入" or (cost <= 0 and "免费解石" or "购石解石"))
        Kit.RefreshChrome()
        return
    end

    local price = lotPrice(lot)
    if lot.sold then
        lotMetaLbl:SetText(string.format("%s · %s", lot.title or "原石", lot.disposed and "已购入" or "待取料"))
        originNoteLbl:SetText(lot.disposed and "该原石已完成入库或切石" or "已付款，请选带回家或当场公切")
        altActionBtn:SetDisabled(false)
        altActionBtn:SetText("换一块")
        mainActionBtn:SetDisabled(false)
        mainActionBtn:SetText(lot.disposed and "已购入" or "去取料")
    else
        lotMetaLbl:SetText(string.format("%s · %s元", lot.title or "原石", Kit.FmtMoney(price)))
        originNoteLbl:SetText("未付款仅限压灯挑石，禁切禁擦")
        altActionBtn:SetDisabled(false)
        altActionBtn:SetText("换一块")
        local canAfford = (Store.state.money or 0) >= price
        mainActionBtn:SetDisabled(not canAfford)
        mainActionBtn:SetText(canAfford and "付款购买" or "资金不足")
    end
    Kit.RefreshChrome()
end

local function raycastStoneAt(x, y, w, h)
    if not S or not S.field then return nil end
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray then return nil end
    return S.field:Raycast(ray, 24)
end

local function drawContactShadow(vg, cx, yBottom, rw)
    if not nvgRadialGradient then return end
    local rx1 = max(20, rw * 0.56)
    local ry1 = max(7, rw * 0.16)
    nvgSave(vg)
    nvgTranslate(vg, cx + 5, yBottom + 2)
    nvgScale(vg, rx1, ry1)
    local p1 = nvgRadialGradient(vg, 0, 0, 0.10, 1.0, nvgRGBA(12, 16, 12, 128), nvgRGBA(12, 16, 12, 0))
    nvgBeginPath(vg)
    nvgCircle(vg, 0, 0, 1.0)
    nvgFillPaint(vg, p1)
    nvgFill(vg)
    nvgRestore(vg)

    local rx2 = max(14, rw * 0.42)
    local ry2 = max(5, rw * 0.10)
    nvgSave(vg)
    nvgTranslate(vg, cx, yBottom + 1)
    nvgScale(vg, rx2, ry2)
    local p2 = nvgRadialGradient(vg, 0, 0, 0.15, 1.0, nvgRGBA(8, 12, 9, 192), nvgRGBA(8, 12, 9, 0))
    nvgBeginPath(vg)
    nvgCircle(vg, 0, 0, 1.0)
    nvgFillPaint(vg, p2)
    nvgFill(vg)
    nvgRestore(vg)
end

local function drawStallView(vg, w, h, sess)
    local ox, oy, dw, dh = Draw.ImageCover(vg, STALL_BG_TEX, 0, 0, w, h, 0.50, 1.0)

    if nvgLinearGradient then
        local topGrad = nvgLinearGradient(vg, 0, 0, 0, 114, nvgRGBA(8, 6, 5, 200), nvgRGBA(8, 6, 5, 0))
        nvgBeginPath(vg)
        nvgRect(vg, 0, 0, w, 114)
        nvgFillPaint(vg, topGrad)
        nvgFill(vg)
    end

    -- 顶部标题横条（右侧留出明日与?按钮位置）
    local hdrX, hdrY, hdrW, hdrH = 12, 54, w - 24, 38
    Draw.RoundRect(vg, hdrX + 2, hdrY + 3, hdrW - 4, hdrH - 2, 8, nvgRGBA(0, 0, 0, 105))
    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", hdrX, hdrY, hdrW, hdrH, { dstX = 12, dstY = 10, srcX = 24, srcY = 24 }, 0.94)
    local dayNum = sess.day or 1
    local titleStr = sess.isGrand and string.format("原石公盘 · 第%d天（标王日）", dayNum) or string.format("原石公盘 · 第%d天", dayNum)
    Draw.TextFit(vg, 24, hdrY + hdrH * 0.5, titleStr, hdrW - 126, 14, C.gold, "l", "m", "serif", "normal", 0.5)

    local lots = sess.lots or {}
    local hits = {}
    local tagRecords = {}

    for _, idx in ipairs(STALL_DRAW_ORDER) do
        local lot = lots[idx]
        local slot = STALL_SLOTS[idx]
        if lot and slot then
            local spr = stallSpriteForLot(lot, idx)
            local _, iw, ih = Draw.GetImage(vg, spr)
            local aspect = (iw and iw > 0 and ih and ih > 0) and (iw / ih) or 1.15
            local boxW = dw * slot.bw
            local boxH = dh * slot.bh
            local rw, rh
            if boxW / max(0.2, boxH) > aspect then
                rh = boxH
                rw = rh * aspect
            else
                rw = boxW
                rh = rw / max(0.2, aspect)
            end
            local cx = ox + dw * slot.u
            cx = max(rw * 0.5 + 10, min(w - rw * 0.5 - 10, cx))
            local vBottom = oy + dh * slot.v
            local cy = vBottom - rh * 0.45

            -- 标王呼吸暖金光晕与按压高亮
            if nvgRadialGradient and not lot.sold then
                if slot.hero then
                    local pulse = 0.5 + 0.5 * sin((S.pulseT or 0) * 2.4)
                    local ga = floor(40 + 26 * pulse)
                    local gr = max(rw, rh) * 0.68
                    local gp = nvgRadialGradient(vg, cx, cy, 8, gr, nvgRGBA(232, 198, 126, ga), nvgRGBA(232, 198, 126, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, cx, cy, gr)
                    nvgFillPaint(vg, gp)
                    nvgFill(vg)
                end
                if S.pressedLot == idx then
                    local gr = max(rw, rh) * 0.66
                    local gp = nvgRadialGradient(vg, cx, cy, 10, gr, nvgRGBA(246, 214, 138, 108), nvgRGBA(246, 214, 138, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, cx, cy, gr)
                    nvgFillPaint(vg, gp)
                    nvgFill(vg)
                end
            end

            drawContactShadow(vg, cx, vBottom, rw)

            local alpha = lot.sold and 0.62 or 1.0
            local tint = lot.sold and nvgRGBA(158, 162, 158, 162) or nvgRGBA(255, 248, 236, 255)
            Draw.ImageBox(vg, spr, cx, cy, rw, rh, 0, alpha, tint)

            if lot.sold then
                Draw.Seal(vg, cx + rw * 0.25, cy - rh * 0.16, 24, lot.disposed and "售" or "取", 225)
            end

            local price = lotPrice(lot)
            local tagW = (idx == 6) and 98 or 86
            local tagH = 21
            local tx = max(8, min(w - tagW - 8, floor(cx - tagW * 0.5)))
            local ty = floor(vBottom + 3)
            local txt, tCol
            if lot.sold and lot.disposed then
                txt = "已购入"
                tCol = { 112, 98, 86, 255 }
            elseif lot.sold then
                txt = "待取料"
                tCol = { 163, 38, 46, 255 }
            elseif idx == 6 then
                txt = "标王 " .. Kit.FmtMoney(price, "元")
                tCol = { 142, 34, 34, 255 }
            else
                txt = string.format("#%d %s", idx, Kit.FmtMoney(price, "元"))
                tCol = { 38, 26, 18, 255 }
            end
            Draw.RoundRect(vg, tx + 1, ty + 2, tagW - 2, tagH - 1, 5, nvgRGBA(0, 0, 0, 95))
            Draw.NineSlice(vg, "Textures/UI/card_paper_ivory.png", tx, ty, tagW, tagH, { dstX = 6, dstY = 5, srcX = 24, srcY = 24 }, lot.sold and 0.72 or 0.98)
            Draw.TextFit(vg, tx + tagW * 0.5, ty + tagH * 0.5, txt, tagW - 10, 10.5, tCol, "c", "m", "serif", "normal")

            tagRecords[idx] = { x = tx, y = ty, w = tagW, h = tagH }
            local hw = max(84, rw * 1.06)
            local topY = cy - rh * 0.52
            local botY = ty + tagH + 4
            hits[#hits + 1] = {
                idx = idx,
                x = max(4, cx - hw * 0.5),
                y = max(92, topY),
                w = hw,
                h = max(76, botY - max(92, topY)),
            }
        end
    end
    S.stallHits = hits
    S.stallTags = tagRecords

    -- 底部极简提示条
    local hintW = min(w - 64, 224)
    local hintH = 34
    local hintX = floor((w - hintW) * 0.5)
    local hintY = h - 48
    Draw.RoundRect(vg, hintX + 2, hintY + 3, hintW - 4, hintH - 2, 8, nvgRGBA(0, 0, 0, 115))
    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", hintX, hintY, hintW, hintH, { dstX = 12, dstY = 10, srcX = 24, srcY = 24 }, 0.94)
    Draw.TextFit(vg, w * 0.5, hintY + hintH * 0.5, "点选原石 · 压灯挑选", hintW - 20, 12.5, C.gold, "c", "m", "serif", "normal", 0.5)
end

local function drawInspectView(vg, w, h, sess)
    if nvgLinearGradient then
        local topGrad = nvgLinearGradient(vg, 0, 0, 0, 168, nvgRGBA(10, 8, 7, 210), nvgRGBA(10, 8, 7, 0))
        nvgBeginPath(vg)
        nvgRect(vg, 0, 0, w, 168)
        nvgFillPaint(vg, topGrad)
        nvgFill(vg)
    end

    local mkt = isMarketMode()
    local hdrTxt = mkt and "毛料早市 · 压灯相石" or string.format("原石相看 · #%d", S.lotIdx or 1)
    Draw.TextFit(vg, 14, 71, hdrTxt, w - 104, 13.5, C.gold, "l", "m", "serif", "normal", 0.5)

    local tagY = 98
    if mkt then
        local items = currentItems(sess)
        local nTiles = #items
        local stripY = 98
        local gap = 10
        local tileW, tileH = 62, 54
        local startX = floor((w - (tileW * max(1, nTiles) + gap * max(0, nTiles - 1))) * 0.5)
        local lotRects = {}
        for i = 1, nTiles do
            local lot = items[i]
            local tx = startX + (i - 1) * (tileW + gap)
            local ty = stripY
            local isSel = (i == S.lotIdx)
            lotRects[i] = { x = tx, y = ty, w = tileW, h = tileH, idx = i }

            local tex = isSel and "Textures/UI/btn_ink_active.png" or "Textures/UI/card_jade_item.png"
            local spec = isSel and { dstX = 12, dstY = 12, srcX = 40, srcY = 36 } or { dstX = 10, dstY = 10, srcX = 24, srcY = 24 }
            Draw.NineSlice(vg, tex, tx, ty, tileW, tileH, spec, lot and lot.sold and 0.52 or 0.98)
            if lot and lot.rough then
                Draw.ImageBox(vg, Pack.RoughSprite(lot.rough), tx + tileW * 0.5, ty + tileH * 0.52, tileW * 0.76, tileH * 0.74, 0, lot.sold and 0.45 or 1.0)
                Draw.Text(vg, tx + 5, ty + 9, "#" .. tostring(i), 9, isSel and C.gold or C.text2, "l", "m", "sans", "normal")
                if lot.sold then
                    Draw.Text(vg, tx + tileW * 0.5, ty + tileH - 9, "购", 9.5, C.jade, "c", "m", "serif", "normal")
                end
            end
        end
        S.lotRects = lotRects
        tagY = stripY + tileH + 8
    else
        S.lotRects = {}
    end

    local lot = currentLot(sess)
    if lot then
        local tagX, tagW, tagH = 12, 152, 44
        local fTxt = (lot.rough and lot.rough.kind == "jade")
            and ((lot.originName or "老坑") .. " · " .. JadeData.FormLabel(lot.rough.form))
            or (lot.originName or "老坑原石")
        Draw.PaperCard(vg, tagX, tagY, tagW, tagH, 8)
        Draw.TextFit(vg, tagX + 10, tagY + 15, fTxt, tagW - 18, 11.5, { 40, 26, 18, 255 }, "l", "m", "serif", "normal")
        Draw.TextFit(vg, tagX + 10, tagY + 32, lot.buzz or "场口好料", tagW - 18, 10.5, { 116, 78, 42, 255 }, "l", "m", "serif", "normal")

        if S.lastTorchRead and (S.torching or (S.lastTorchTimer or 0) > 0) then
            local tr = S.lastTorchRead
            local ay = tagY + tagH + 6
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
            Draw.PaperCard(vg, tagX, ay, 212, 44, 8)
            Draw.TextFit(vg, tagX + 10, ay + 14, string.format("压灯 · %s · %s", tr.water, tr.tone), 194, 10.5, { 40, 26, 18, 255 }, "l", "m", "serif", "normal")
            Draw.TextFit(vg, tagX + 10, ay + 31, tr.crack or "透光顺畅", 194, 10.5, cCol, "l", "m", "serif", "normal")
        end
    end

    if lot and lot.rough and lot.rough.kind == "jade" then
        CutHelper.DrawCrackMarks(vg, lot.rough, S.lotNode or S.spin, w, h)
    end
    if S.torching and S.torchScreen then
        local ts = S.torchScreen
        nvgBeginPath(vg)
        nvgCircle(vg, ts.x, ts.y, 14)
        nvgStrokeColor(vg, nvgRGBA(255, 244, 198, 210))
        nvgStrokeWidth(vg, 1.8)
        nvgStroke(vg)
        nvgBeginPath(vg)
        nvgCircle(vg, ts.x, ts.y, 2.5)
        nvgFillColor(vg, nvgRGBA(255, 250, 224, 240))
        nvgFill(vg)
    end

    -- 手电电量细条（工具栏正上方）
    local barW, barH = 224, 4
    local barX = floor((w - barW) * 0.5)
    local barY = h - 172
    local lampLeft, lampMax = getLampInfo()
    local ratio = max(0, min(1, (lampLeft or 0) / max(0.1, lampMax or 14)))
    Draw.RoundRect(vg, barX, barY, barW, barH, 2, nvgRGBA(12, 16, 14, 210), nvgRGBA(96, 86, 62, 160), 0.8)
    if ratio > 0.01 then
        local fillCol = ratio > 0.25 and Theme.Nvg(C.jade, 245) or Theme.Nvg(C.danger, 245)
        Draw.RoundRect(vg, barX, barY, max(4, barW * ratio), barH, 2, fillCol)
    end

    -- 底部操作底座九宫格描底
    local dockH = 108
    local dockY = h - 12 - dockH
    Draw.RoundRect(vg, 14, dockY + 3, w - 28, dockH - 2, 10, nvgRGBA(0, 0, 0, 115))
    Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 12, dockY, w - 24, dockH, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "玉市",
        onBack = function()
            if not S then App.Goto("market_hub", {}); return end
            if isMarketMode() then
                App.Goto("market_hub", { view = "district_jade" })
            elseif isStallView() then
                App.Goto("market_hub", { view = "district_jade" })
            else
                Audio.Play("click", 0.65)
                enterStallView()
            end
        end,
    }

    dayBtn = Kit.Btn {
        text = "明日", variant = "secondary", width = 62, height = 34, fontSize = 12.5, paddingHorizontal = 6,
        onClick = function()
            if not S then return end
            local d, delivered = Economy.AdvanceDay()
            S.lotIdx = 1
            if S.view == "inspect" then
                loadLot3D(1)
            else
                local sess = PublicAuction.EnsureSession()
                S.stallSprites = resolveStallSprites(sess.lots)
            end
            Audio.Play("click"); refreshUI()
            Kit.ShowToast((delivered or 0) > 0 and string.format("第%d天 · 矿队送%d石", d, delivered) or string.format("第 %d 天开场", d))
        end,
    }

    helpBtn = Kit.Btn {
        text = "?", variant = "secondary", width = 34, height = 34, fontSize = 13.5, paddingHorizontal = 4,
        onClick = function()
            if guideMask then
                Audio.Play("click", 0.7)
                guideMask:SetVisible(true)
            end
        end,
    }

    topRightBar = UI.Panel {
        position = "absolute",
        right = 18,
        top = 56,
        flexDirection = "row",
        alignItems = "center",
        gap = 6,
        pointerEvents = "box-none",
        children = { dayBtn, helpBtn },
    }

    rotToolBtn = Kit.Btn {
        text = "转石", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 36, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function()
            if not S then return end
            S.tool = "rotate"; setTorch(false); Audio.Play("click", 0.65); refreshUI()
        end,
    }
    torchToolBtn = Kit.Btn {
        text = "压灯 14s", variant = "jade", flexGrow = 1.05, flexBasis = 0, height = 36, paddingHorizontal = 4, fontSize = 12,
        onClick = function()
            if not S then return end
            if (getLampInfo() or 0) <= 0.01 then Kit.ShowToast("手电电量已尽", true); return end
            S.tool = (S.tool == "torch") and "rotate" or "torch"
            if S.tool ~= "torch" then setTorch(false) end
            Audio.Play(S.tool == "torch" and "lantern_on" or "click", 0.7); refreshUI()
        end,
    }

    -- 底部操作底座
    lotMetaLbl = UI.Label { text = "帕敢明窗料", fontSize = 13.5, height = 22, fontFamily = "serif", fontWeight = "normal", fontColor = C.gold, whiteSpace = "nowrap" }
    originNoteLbl = UI.Label { text = "未付款仅限压灯挑石，禁切禁擦", fontSize = 11.5, height = 19, fontColor = C.text2, whiteSpace = "nowrap" }

    altActionBtn = Kit.Btn {
        text = "换一块", variant = "secondary", flexGrow = 0.9, flexBasis = 0, height = 40, paddingHorizontal = 4, fontSize = 13,
        onClick = function()
            if not S then return end
            if isMarketMode() then
                buyMarketStone(false)
            else
                Audio.Play("click", 0.65)
                enterStallView()
            end
        end,
    }

    mainActionBtn = Kit.Btn {
        text = "付款购买", variant = "gold", flexGrow = 1.35, flexBasis = 0, height = 40, paddingHorizontal = 6, fontSize = 13.5,
        onClick = function()
            if not S then return end
            if isMarketMode() then
                buyMarketStone(true)
            else
                buyCurrentLot()
            end
        end,
    }

    -- 首次公盘规矩弹窗
    guideMask = UI.Panel {
        id = "pubAucGuideMask",
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 6, 8, 7, 178 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 62, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "88%", maxWidth = 400, padding = 20, gap = 10,
                children = {
                    UI.Label {
                        text = "公盘规矩", fontSize = 18, height = 28,
                        fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center", whiteSpace = "nowrap",
                    },
                    Kit.Canvas {
                        position = "relative", width = "100%", height = 120, pointerEvents = "none",
                        onDraw = function(vg, _, _, cw, ch)
                            if nvgRadialGradient then
                                local gp = nvgRadialGradient(vg, cw * 0.5, ch * 0.5, 8, 60, nvgRGBA(223, 193, 134, 84), nvgRGBA(0, 0, 0, 0))
                                nvgBeginPath(vg)
                                nvgCircle(vg, cw * 0.5, ch * 0.5, 60)
                                nvgFillPaint(vg, gp)
                                nvgFill(vg)
                            end
                            Draw.ImageBox(vg, STALL_SPRITES.grand, cw * 0.5, ch * 0.5, 114, 114, 0, 1.0)
                        end,
                    },
                    UI.Label { text = "1. 摊上六石明码标价，先挑后付", fontSize = 12.5, height = 21, fontColor = C.paper, whiteSpace = "nowrap" },
                    UI.Label { text = "2. 选石仅限转石压灯，禁切禁擦", fontSize = 12.5, height = 21, fontColor = C.paper, whiteSpace = "nowrap" },
                    UI.Label { text = "3. 付款后可选带回家或当场公切", fontSize = 12.5, height = 21, fontColor = C.paper, whiteSpace = "nowrap" },
                    Kit.Btn { text = "知道了", variant = "gold", width = "100%", height = 42, fontSize = 13.5, onClick = dismissGuide },
                },
            },
        },
    }

    -- 购石成功二选一弹窗（无关闭钮，防止付款后漏领）
    resTitleLbl = UI.Label { text = "购石成功", fontSize = 18, height = 28, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center", whiteSpace = "nowrap" }
    resSubLbl = UI.Label { text = "成交", fontSize = 13, height = 22, fontColor = C.paper, alignSelf = "center", whiteSpace = "nowrap" }

    local resPreviewCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 124,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local p = S and S.pendingPurchase
            local lot = p and p.lot
            if not lot or not lot.rough then return end
            local spr = stallSpriteForLot(lot, lot.idx)
            if nvgRadialGradient then
                local gp = nvgRadialGradient(vg, cw * 0.5, ch * 0.5, 8, 60, nvgRGBA(223, 193, 134, 96), nvgRGBA(0, 0, 0, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, cw * 0.5, ch * 0.5, 60)
                nvgFillPaint(vg, gp)
                nvgFill(vg)
            end
            Draw.ImageBox(vg, spr, cw * 0.5, ch * 0.5, 114, 114, 0, 1.0)
            Draw.Seal(vg, cw * 0.5 + 62, ch * 0.5 - 24, 30, "购")
        end,
    }

    resKeepBtn = Kit.Btn {
        text = "带回家",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13.5,
        onClick = function()
            local p = S and S.pendingPurchase
            local lot = p and p.lot
            if not lot or not lot.rough then resMask:SetVisible(false); return end
            if lot.disposed then resMask:SetVisible(false); return end
            local okAdded = Store.AddWarehouseRough(lot.rough)
            if not okAdded then
                Kit.ShowToast("原石仓库已满，请先公切", true)
                return
            end
            lot.disposed = true
            S.pendingPurchase = nil
            resMask:SetVisible(false)
            Store.MarkDirty()
            Store.Flush()
            Audio.Play("pop")
            Kit.ShowToast("已带回工坊仓库")
            enterStallView()
        end,
    }

    resCutBtn = Kit.Btn {
        text = "当场公切",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13.5,
        onClick = function()
            local p = S and S.pendingPurchase
            local lot = p and p.lot
            if not lot or not lot.rough then resMask:SetVisible(false); return end
            if lot.disposed then resMask:SetVisible(false); return end
            lot.disposed = true
            S.pendingPurchase = nil
            resMask:SetVisible(false)
            Store.MarkDirty()
            Store.Flush()
            if lot.rough.kind == "jade" then
                App.Goto("jadecut", { rough = lot.rough, fromAuction = true, publicMode = true })
            else
                App.Goto("strip", { rough = lot.rough })
            end
        end,
    }

    resMask = UI.Panel {
        id = "pubAucResultMask",
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 182 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "88%", maxWidth = 400, padding = 20, gap = 10,
                children = {
                    resTitleLbl,
                    resPreviewCanvas,
                    resSubLbl,
                    UI.Panel {
                        width = "100%", flexDirection = "row", gap = 10,
                        children = { resKeepBtn, resCutBtn },
                    },
                },
            },
        },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local sess = PublicAuction.EnsureSession()
            if isStallView() then
                drawStallView(vg, w, h, sess)
            else
                drawInspectView(vg, w, h, sess)
            end
        end,
        onDown = function(x, y, w, h)
            if not S then return end
            if isStallView() then
                S.down = { x = x, y = y, moved = false }
                S.pressedLot = nil
                local hits = S.stallHits or {}
                for i = #hits, 1, -1 do
                    local hr = hits[i]
                    if x >= hr.x and x <= hr.x + hr.w and y >= hr.y and y <= hr.y + hr.h then
                        S.pressedLot = hr.idx
                        return
                    end
                end
                return
            end

            S.down = { x = x, y = y, lastX = x, lastY = y, moved = false }
            for _, lr in ipairs(S.lotRects or {}) do
                if x >= lr.x and x <= lr.x + lr.w and y >= lr.y and y <= lr.y + lr.h then
                    S.tappedLot = lr.idx
                    return
                end
            end
            S.tappedLot = nil

            if S.tool == "torch" then
                local lampLeft = getLampInfo()
                if (lampLeft or 0) > 0.01 then
                    local hit = raycastStoneAt(x, y, w, h)
                    if hit then
                        setTorch(true, hit.localPos, x, y)
                        Audio.Play("whoosh", 0.55)
                        return
                    end
                end
            end

            S.turning = true
            S.turn:Start()
        end,
        onMove = function(x, y, w, h)
            if not S or not S.down then return end
            if isStallView() then
                if abs(x - S.down.x) > 12 or abs(y - S.down.y) > 12 then
                    S.down.moved = true
                    S.pressedLot = nil
                end
                return
            end

            if S.tappedLot then return end
            local dx = x - S.down.lastX
            local dy = y - S.down.lastY
            if abs(x - S.down.x) > 4 or abs(y - S.down.y) > 4 then
                S.down.moved = true
            end
            S.down.lastX = x
            S.down.lastY = y

            if S.torching then
                local lampLeft = getLampInfo()
                if (lampLeft or 0) <= 0.01 then
                    setTorch(false)
                    refreshTorchBtnLabel()
                    return
                end
                local hit = raycastStoneAt(x, y, w, h)
                if hit then
                    setTorch(true, hit.localPos, x, y)
                else
                    S.torchScreen = { x = x, y = y }
                end
                return
            end

            if S.turning then
                S.turn:Move(dx, dy)
            end
        end,
        onUp = function(x, y)
            if not S then return end
            if isStallView() then
                local tapIdx = S.pressedLot
                local moved = S.down and S.down.moved
                S.pressedLot = nil
                S.down = nil
                if not tapIdx or moved then return end
                for _, hr in ipairs(S.stallHits or {}) do
                    if hr.idx == tapIdx and x >= hr.x - 6 and x <= hr.x + hr.w + 6 and y >= hr.y - 6 and y <= hr.y + hr.h + 6 then
                        local sess = PublicAuction.EnsureSession()
                        local lot = sess.lots and sess.lots[tapIdx]
                        if not lot then return end
                        if lot.sold then
                            if not lot.disposed then
                                Audio.Play("click", 0.7)
                                openBuyResultModal(lot, lot.price or lot.reserve)
                            else
                                Kit.ShowToast("该原石已购入", false)
                            end
                            return
                        end
                        Audio.Play("click", 0.75)
                        enterInspectView(tapIdx)
                        return
                    end
                end
                return
            end

            if S.tappedLot then
                local tapIdx = S.tappedLot
                S.tappedLot = nil
                S.down = nil
                for _, lr in ipairs(S.lotRects or {}) do
                    if lr.idx == tapIdx and x >= lr.x and x <= lr.x + lr.w and y >= lr.y and y <= lr.y + lr.h then
                        if tapIdx ~= S.lotIdx then
                            loadLot3D(tapIdx)
                            Audio.Play("click", 0.7)
                            refreshUI()
                        end
                        return
                    end
                end
                return
            end
            if S.torching then
                setTorch(false)
            end
            if S.turning then
                S.turn:End()
                S.turning = false
            end
            S.down = nil
        end,
    }

    toolRow = UI.Panel {
        position = "absolute",
        bottom = 128,
        left = 0,
        width = "100%",
        alignItems = "center",
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = 256,
                flexDirection = "row",
                gap = 10,
                pointerEvents = "box-none",
                children = { rotToolBtn, torchToolBtn },
            },
        },
    }

    dockPanel = UI.Panel {
        position = "absolute",
        left = 12, right = 12, bottom = 12,
        height = 108,
        paddingHorizontal = 14, paddingVertical = 10, gap = 6,
        justifyContent = "center",
        pointerEvents = "box-none",
        children = {
            lotMetaLbl,
            originNoteLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 8,
                children = { altActionBtn, mainActionBtn },
            },
        },
    }

    page = UI.Panel {
        id = "publicAuctionPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            topRightBar,
            toolRow,
            dockPanel,
            guideMask,
            resMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    if resMask then resMask:SetVisible(false) end
    if guideMask then guideMask:SetVisible(false) end
    local sess = PublicAuction.EnsureSession()

    local root = Gfx.scene:CreateChild("PublicAuctionStage")
    Bench.Setup(root, {
        bg = { 0.025, 0.020, 0.017 },
        cam = { 0, 1.02, -6.45 },
        look = { 0, -0.02, 0 },
        fov = 38,
        floor = false,
        fogStart = 38,
        fogEnd = 78,
    })
    local backdrop = PublicCut.AttachBackdrop(root, Gfx.cameraNode, Gfx.camera, INSPECT_BG_TEX)
    local shadowNode = Gfx.MakeContactShadow(root, 1.32, 0.62)
    shadowNode.position = Vector3(0, -1.06, 0)

    local spin = root:CreateChild("AuctionSpin")
    spin.position = Vector3(0, -0.04, 0)
    local turn = Bench.Turn.new(spin, { mode = "trackball", yaw = data.qaYaw or 18, pitch = data.qaPitch or -12, auto = 0 })

    local mode = (data.mode == "market") and "market" or "auction"
    local initView = (mode == "market" or data.view == "inspect" or data.qaTorchRay) and "inspect" or "stall"

    S = {
        root = root,
        backdrop = backdrop,
        shadowNode = shadowNode,
        spin = spin,
        turn = turn,
        mode = mode,
        view = initView,
        lotNode = nil,
        field = nil,
        boulderMat = nil,
        rockMat = nil,
        gem = nil,
        lotRough = nil,
        lotIdx = tonumber(data.lotIdx) or 1,
        tool = data.qaTorchRay and "torch" or "rotate",
        torching = false,
        torchScreen = nil,
        lastTorchRead = nil,
        lastTorchTimer = 0,
        lotRects = {},
        stallSprites = resolveStallSprites(sess.lots),
        stallHits = {},
        stallTags = {},
        pressedLot = nil,
        pulseT = 0,
        pendingPurchase = nil,
        qaHoldTorch = data.qaTorchRay == true,
    }

    if initView == "inspect" then
        enterInspectView(S.lotIdx, data.qaYaw, data.qaPitch)
        if data.qaTorchRay then
            local sw, sh = App.w or 390, App.h or 844
            local cx = data.qaRayX or (sw * 0.5)
            local cy = data.qaRayY or (sh * 0.45)
            local hit = raycastStoneAt(cx, cy, sw, sh)
            if hit then
                setTorch(true, hit.localPos, cx, cy)
                S.qaHitOk = true
            end
        end
    else
        enterStallView()
    end

    local uncollected = nil
    if mode == "auction" then
        for _, lot in ipairs(sess.lots or {}) do
            if lot.sold and lot.wonByPlayer and not lot.disposed then
                uncollected = lot
                break
            end
        end
    end

    if uncollected then
        openBuyResultModal(uncollected, uncollected.price or uncollected.reserve)
    elseif data.qaResult then
        local lot = sess.lots and sess.lots[S.lotIdx]
        if lot then
            openBuyResultModal(lot, lot.price or lot.reserve)
        end
    elseif mode == "auction" and not Store.state.seenAuctionGuide and not data.skipGuide then
        if guideMask then guideMask:SetVisible(true) end
    end
    refreshUI()
end

function M.Update(dt)
    if not S then return end
    S.pulseT = (S.pulseT or 0) + (dt or 0)
    if S.view ~= "inspect" then return end
    if S.backdrop then PublicCut.UpdateBackdrop(S.backdrop) end
    if S.turn then S.turn:Update(dt) end
    if S.gem then S.gem:Update() end
    if S.torching then
        if not S.qaHoldTorch then
            local rem, ok = drainLamp(dt)
            refreshTorchBtnLabel()
            if not ok or rem <= 0.01 then
                setTorch(false)
                Kit.ShowToast("手电电量已尽", true)
            end
        end
    elseif (S.lastTorchTimer or 0) > 0 and not S.qaHoldTorch then
        S.lastTorchTimer = max(0, S.lastTorchTimer - dt)
    end
end

function M.Exit()
    setTorch(false)
    clearLot3D()
    if S and S.root then
        S.root:Remove()
    end
    if resMask then resMask:SetVisible(false) end
    if guideMask then guideMask:SetVisible(false) end
    S = nil
end

function M.DebugState()
    return S
end

function M._GetQa()
    return {
        S = S,
        Core = PublicAuction,
        Economy = Economy,
        guideMask = guideMask,
        resMask = resMask,
        topbar = topbar,
        enterStallView = enterStallView,
        enterInspectView = enterInspectView,
        buyCurrentLot = buyCurrentLot,
        buyMarketStone = buyMarketStone,
        openBuyResultModal = openBuyResultModal,
        dismissGuide = dismissGuide,
        refreshUI = refreshUI,
        loadLot3D = loadLot3D,
        setTorch = setTorch,
        resKeepBtn = resKeepBtn,
        resCutBtn = resCutBtn,
    }
end

return M
