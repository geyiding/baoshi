-- 原石公盘大厅（真 3D 物理鉴石台）：360°手转审皮 + 贴皮实时压灯（吃光水头/隔裂阻光/宝石透视）+ 暗标合股竞拍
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
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local TIER_LABELS = { "底价", "+20%", "+45%" }
local GRAND_R2_LABELS = { "+10%", "+25%", "+40%" }

---@type table|nil
local S = nil
---@type table|nil
local page, lotMetaLbl, originNoteLbl, tierRow, rotToolBtn, torchToolBtn, appraiseBtn, coInvestBtn, bidBtn, resMask
---@type table|nil
local resTitleLbl, resSubLbl, resCutBtn, resKeepBtn, resCloseBtn
---@type table<integer, table>
local tierBtns, resRivalLbls = {}, {}

local refreshUI
local loadLot3D

local function isMarketMode()
    return S and S.mode == "market"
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
    return PublicAuction.GetLampLeft(S.lotIdx)
end

local function drainLamp(dt)
    if isMarketMode() then return PublicAuction.DrainMarketLamp(dt) end
    return PublicAuction.DrainLamp(dt, S.lotIdx)
end

local function computeBidAmounts(lot)
    local isR2 = (lot and lot.round1Done and not lot.sold and lot.round1) and true or false
    if isR2 then
        local extraMults = { 1.10, 1.25, 1.40 }
        local mult = extraMults[(S and S.tierIdx) or 1] or 1.10
        local bid = max(100, Config.RoundPrice((lot.round1.floorBid or lot.reserve or 4000) * mult))
        local isCo = (lot.round1.isPartner == true)
        local pay = isCo and max(50, Config.RoundPrice(bid * 0.5)) or bid
        return bid, pay, isCo, true
    end
    local tierMults = { 1.0, 1.20, 1.45 }
    local mult = tierMults[(S and S.tierIdx) or 1] or 1.0
    local bid = max(100, Config.RoundPrice((lot.reserve or 1000) * mult))
    local isCo = (S and S.useCoInvest and lot.coInvest) and true or false
    local pay = isCo and max(50, Config.RoundPrice(bid * 0.5)) or bid
    return bid, pay, isCo, false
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
        if Gfx.keyLight then Gfx.keyLight.brightness = 1.65 end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.90 end
        return
    end

    S.torching = true
    if sx and sy then
        S.torchScreen = { x = sx, y = sy }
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
        Kit.ShowToast("金币不足", true)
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

local function openResultModal(res)
    if not S or not resMask then return end
    setTorch(false)
    S.lastResult = res
    local lot = res.lot
    if res.advanced then
        local fin = res.finalist or {}
        resTitleLbl:SetText("晋级次轮暗标")
        resSubLbl:SetText(string.format("对阵 %s · 起步 %s金", fin.who or "同行", Kit.FmtMoney(res.floorBid or 0)))
        resCutBtn:SetVisible(false)
        resKeepBtn:SetVisible(false)
        resCloseBtn:SetText("进入次轮决胜")
        resCloseBtn:SetVisible(true)
    elseif res.won then
        resTitleLbl:SetText(res.isPartner and "合股中标" or "暗标中标")
        local pTxt = res.isPartner
            and string.format("出价 %s金 · 自付 %s金", Kit.FmtMoney(res.playerBid), Kit.FmtMoney(res.playerPay))
            or string.format("成交 %s金 · %s", Kit.FmtMoney(res.playerPay), lot.originName)
        resSubLbl:SetText(pTxt)
        resCutBtn:SetVisible(true)
        resKeepBtn:SetVisible(true)
        resCloseBtn:SetVisible(false)
    else
        resTitleLbl:SetText(res.round == 1 and "首轮止步" or "惜败未中标")
        resSubLbl:SetText(string.format("我方 %s金 · 最高 %s金", Kit.FmtMoney(res.playerBid), Kit.FmtMoney(res.topRival or 0)))
        resCutBtn:SetVisible(false)
        resKeepBtn:SetVisible(false)
        resCloseBtn:SetText("继续看料")
        resCloseBtn:SetVisible(true)
    end

    local rivals = res.rivals or {}
    for i = 1, 3 do
        local lbl = resRivalLbls[i]
        local rv = rivals[i]
        if lbl then
            if rv then
                local tagStr = rv.trait and ("(" .. rv.trait .. ")") or ""
                lbl:SetText(string.format("%s%s · %s金", rv.who or "同行", tagStr, Kit.FmtMoney(rv.bid or 0)))
                lbl:SetVisible(true)
            else
                lbl:SetVisible(false)
            end
        end
    end
    resMask:SetVisible(true)
end

local function submitCurrentBid()
    if not S then return end
    local sess = PublicAuction.EnsureSession()
    local lot = currentLot(sess)
    local ok, res
    if lot and lot.round1Done and not lot.sold then
        ok, res = PublicAuction.SubmitGrandFinal(S.lotIdx, S.tierIdx)
    else
        ok, res = PublicAuction.SubmitBid(S.lotIdx, S.tierIdx, S.useCoInvest)
    end
    if not ok then
        Kit.ShowToast(type(res) == "string" and res or "竞价失败", true)
        return
    end
    if res.advanced then
        Audio.Play("meet")
    elseif res.won then
        Audio.Play("stamp")
        Audio.Play("coin")
    else
        Audio.Play("drop", 0.7)
    end
    Kit.RefreshChrome()
    refreshUI()
    openResultModal(res)
end

refreshUI = function()
    if not S or not page then return end
    local sess = PublicAuction.EnsureSession()
    local lot = currentLot(sess)
    if not lot then return end
    if not lot.coInvest then S.useCoInvest = false end

    if rotToolBtn then
        rotToolBtn:SetStyle({ borderColor = (S.tool == "rotate") and C.gold or C.line2 })
    end
    if torchToolBtn then
        torchToolBtn:SetStyle({ borderColor = (S.tool == "torch") and C.gold or C.line2 })
    end
    S._lastLampTxt = nil
    refreshTorchBtnLabel()

    if isMarketMode() then
        local r = lot.rough
        local cost = floor(r.ask or 0)
        local orig = r.originId and JadeData.OriginDef(r.originId)
        lotMetaLbl:SetText(cost <= 0 and (lot.title .. " · 免费领") or string.format("%s · %s金", lot.title, Kit.FmtMoney(cost)))
        if tierRow then tierRow:SetVisible(false) end
        if originNoteLbl then
            originNoteLbl:SetVisible(true)
            originNoteLbl:SetText((orig and orig.note) or "天然原石 · 压灯察色")
        end
        if appraiseBtn then appraiseBtn:SetVisible(false) end
        coInvestBtn:SetDisabled(lot.sold == true)
        coInvestBtn:SetText(lot.sold and "已购入" or (cost <= 0 and "免费领料" or "收入仓库"))
        coInvestBtn:SetStyle({ borderColor = C.line2 })
        bidBtn:SetDisabled(lot.sold == true)
        bidBtn:SetText(lot.sold and "已购入" or (cost <= 0 and "免费解石" or "购石解石"))
        Kit.RefreshChrome()
        return
    end

    if tierRow then tierRow:SetVisible(true) end
    if originNoteLbl then originNoteLbl:SetVisible(false) end
    if appraiseBtn then appraiseBtn:SetVisible(true) end

    local _, pay, isCo, isR2 = computeBidAmounts(lot)
    local coNote = lot.coInvest and " · 可合股" or ""
    if lot.sold then
        lotMetaLbl:SetText(string.format("%s · %s", lot.title, lot.wonByPlayer and "已拍得" or "已成交"))
    elseif isR2 then
        local fin = lot.round1 and lot.round1.finalist
        lotMetaLbl:SetText(string.format("标王次轮 · 对阵%s · 实付 %s金", fin and (fin.short or fin.who) or "同行", Kit.FmtMoney(pay)))
    else
        lotMetaLbl:SetText(string.format("%s · 实付 %s金%s", lot.title, Kit.FmtMoney(pay), coNote))
    end

    for i = 1, 3 do
        local b = tierBtns[i]
        if b then
            b:SetText(isR2 and GRAND_R2_LABELS[i] or TIER_LABELS[i])
            b:SetStyle({ borderColor = (S.tierIdx == i) and C.gold or C.line2 })
            b:SetDisabled(lot.sold == true)
        end
    end

    if appraiseBtn then
        local appLeft = sess.appraisalsLeft or 0
        local appCost = PublicAuction.AppraiseCost(lot)
        local seenCnt = (lot.appraisals and #lot.appraisals) or 0
        if seenCnt >= 3 then
            appraiseBtn:SetText("已看透")
            appraiseBtn:SetDisabled(true)
        else
            appraiseBtn:SetText(string.format("掌眼%s(%d)", Kit.FmtMoney(appCost), appLeft))
            appraiseBtn:SetDisabled(lot.sold == true or appLeft <= 0 or (Store.state.money or 0) < appCost)
        end
    end

    if isR2 then
        coInvestBtn:SetDisabled(true)
        coInvestBtn:SetText(isCo and "次轮合股" or "次轮独资")
        coInvestBtn:SetStyle({ borderColor = isCo and C.gold or C.line2 })
    elseif lot.coInvest then
        coInvestBtn:SetDisabled(lot.sold == true)
        coInvestBtn:SetText(isCo and "合股50%" or "独资暗标")
        coInvestBtn:SetStyle({ borderColor = isCo and C.gold or C.line2 })
    else
        coInvestBtn:SetDisabled(true)
        coInvestBtn:SetText("仅限独资")
        coInvestBtn:SetStyle({ borderColor = C.line2 })
    end

    if lot.sold then
        bidBtn:SetText(lot.wonByPlayer and "已中标" or "已落槌")
        bidBtn:SetDisabled(true)
    elseif isR2 then
        bidBtn:SetText("暗标决胜")
        bidBtn:SetDisabled((Store.state.money or 0) < pay)
    else
        bidBtn:SetText("投暗标")
        bidBtn:SetDisabled((Store.state.money or 0) < pay)
    end
    Kit.RefreshChrome()
end

local function raycastStoneAt(x, y, w, h)
    if not S or not S.field then return nil end
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray then return nil end
    return S.field:Raycast(ray, 24)
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "市场",
        onBack = function()
            if isMarketMode() then
                App.Goto("market_hub", { view = "rough_market" })
            else
                App.Goto("market_hub", {})
            end
        end,
    }

    local dayBtn = Kit.Btn {
        text = "明日", variant = "secondary", width = 72, height = 34, fontSize = 12.5, paddingHorizontal = 6,
        onClick = function()
            local d, delivered = Economy.AdvanceDay()
            S.tierIdx = 1; S.useCoInvest = false
            loadLot3D(1); Audio.Play("click"); refreshUI()
            Kit.ShowToast((delivered or 0) > 0 and string.format("第%d天 · 矿队送%d石", d, delivered) or string.format("第 %d 天开场", d))
        end,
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
            Audio.Play("click", 0.7); refreshUI()
        end,
    }
    appraiseBtn = Kit.Btn {
        text = "掌眼 300(2)", variant = "gold", flexGrow = 1.25, flexBasis = 0, height = 36, paddingHorizontal = 4, fontSize = 11.5,
        onClick = function()
            if not S then return end
            local ok, res = PublicAuction.Appraise(S.lotIdx)
            if ok and type(res) == "table" then
                Audio.Play("sparkle"); refreshUI()
                Kit.ShowToast(string.format("%s（剩%d次）", res.text or "掌眼完成", res.left or 0))
            else
                Kit.ShowToast(type(res) == "string" and res or "无法掌眼", true)
            end
        end,
    }

    -- 底部操作底座
    lotMetaLbl = UI.Label { text = "帕敢明窗料", fontSize = 12.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, whiteSpace = "nowrap" }
    originNoteLbl = UI.Label { text = "天然原石 · 压灯察色", fontSize = 11.5, fontColor = C.text2, whiteSpace = "nowrap", visible = false }

    tierBtns = {}
    for i = 1, 3 do
        tierBtns[i] = Kit.Btn {
            text = TIER_LABELS[i], variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 4, fontSize = 12.5,
            onClick = function() if S then S.tierIdx = i; Audio.Play("click", 0.65); refreshUI() end end,
        }
    end

    coInvestBtn = Kit.Btn {
        text = "独资暗标", variant = "secondary", flexGrow = 1.0, flexBasis = 0, height = 40, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function()
            if not S then return end
            if isMarketMode() then buyMarketStone(false); return end
            local lot = currentLot(PublicAuction.EnsureSession())
            if not lot or not lot.coInvest then return end
            S.useCoInvest = not S.useCoInvest; Audio.Play("click", 0.7); refreshUI()
        end,
    }

    bidBtn = Kit.Btn {
        text = "投暗标", variant = "gold", flexGrow = 1.25, flexBasis = 0, height = 40, paddingHorizontal = 6, fontSize = 13.5,
        onClick = function() if isMarketMode() then buyMarketStone(true) else submitCurrentBid() end end,
    }

    -- 暗标开标结果弹窗
    resTitleLbl = UI.Label { text = "暗标中标", fontSize = 17, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center", whiteSpace = "nowrap" }
    resSubLbl = UI.Label { text = "成交", fontSize = 13, fontColor = C.paper, alignSelf = "center", whiteSpace = "nowrap" }
    resRivalLbls = {}
    for i = 1, 3 do
        resRivalLbls[i] = UI.Label { text = "", fontSize = 11.5, fontColor = C.text2, alignSelf = "center", whiteSpace = "nowrap", visible = false }
    end

    local resPreviewCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 84,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local res = S and S.lastResult
            local lot = res and res.lot
            if not lot or not lot.rough then return end
            local spr = Pack.RoughSprite(lot.rough)
            if nvgRadialGradient then
                local col = res.won and nvgRGBA(223, 193, 134, 92) or nvgRGBA(120, 120, 120, 52)
                local pnt = nvgRadialGradient(vg, cw * 0.5, ch * 0.5, 6, 44, col, nvgRGBA(0, 0, 0, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, cw * 0.5, ch * 0.5, 44)
                nvgFillPaint(vg, pnt)
                nvgFill(vg)
            end
            Draw.ImageBox(vg, spr, cw * 0.5, ch * 0.5, 76, 76, 0, 1.0)
            Draw.Seal(vg, cw * 0.5 + 54, ch * 0.5 - 12, 30, res.won and "得" or "失")
        end,
    }

    resCutBtn = Kit.Btn {
        text = "现场切石",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13,
        onClick = function()
            local lot = S and S.lastResult and S.lastResult.lot
            resMask:SetVisible(false)
            if not lot or not lot.rough then return end
            if lot.rough.kind == "jade" then
                App.Goto("jadecut", { rough = lot.rough, fromAuction = true, publicMode = true })
            else
                App.Goto("strip", { rough = lot.rough })
            end
        end,
    }
    resKeepBtn = Kit.Btn {
        text = "收入仓库",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13,
        onClick = function()
            local lot = S and S.lastResult and S.lastResult.lot
            if lot and lot.rough then
                local okAdded = Store.AddWarehouseRough(lot.rough)
                if not okAdded then
                    Kit.ShowToast("原石仓库已满，请直切或清理", true)
                    return
                end
                resMask:SetVisible(false)
                Store.Flush()
                Audio.Play("pop")
                Kit.ShowToast("已搬入工坊仓库")
            else
                resMask:SetVisible(false)
            end
        end,
    }
    resCloseBtn = Kit.Btn {
        text = "继续看料",
        variant = "secondary",
        width = "100%",
        height = 42,
        fontSize = 13,
        visible = false,
        onClick = function() resMask:SetVisible(false) end,
    }

    resMask = UI.Panel {
        id = "pubAucResultMask",
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 180 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 396, padding = 20, gap = 10,
                children = {
                    resTitleLbl,
                    resPreviewCanvas,
                    resSubLbl,
                    resRivalLbls[1], resRivalLbls[2], resRivalLbls[3],
                    UI.Panel {
                        width = "100%", flexDirection = "row", gap = 8,
                        children = { resCutBtn, resKeepBtn, resCloseBtn },
                    },
                },
            },
        },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local sess = PublicAuction.EnsureSession()

            -- 顶部微暗渐变衬托标题与选料条（3D 舞台完全透出）
            if nvgLinearGradient then
                local topGrad = nvgLinearGradient(vg, 0, 0, 0, 175, nvgRGBA(10, 8, 7, 215), nvgRGBA(10, 8, 7, 0))
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, 175)
                nvgFillPaint(vg, topGrad)
                nvgFill(vg)
            end

            local hdrTxt = isMarketMode() and "毛料早市 · 压灯相石" or string.format("第 %d 天原石公盘 · 竞拍购料", sess.day or 1)
            Draw.TextFit(vg, 14, 71, hdrTxt, w - 104, 13, C.gold, "l", "m", "serif", "bold", 0.5)

            -- 上方纯图选料条（早市 3 格居中，公盘 6 格）
            local items = currentItems(sess)
            local nTiles = #items
            local stripY = 98
            local mkt = isMarketMode()
            local gap = mkt and 10 or 5
            local padX = 12
            local tileW = mkt and 62 or floor((w - padX * 2 - gap * 5) / 6)
            local tileH = mkt and 54 or min(56, max(48, tileW))
            local startX = mkt and floor((w - (tileW * max(1, nTiles) + gap * max(0, nTiles - 1))) * 0.5) or padX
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
                    Draw.Text(vg, tx + 5, ty + 9, "#" .. tostring(i), 9, isSel and C.gold or C.text2, "l", "m", "sans", "bold")
                    if not mkt and i == 6 then
                        Draw.Text(vg, tx + tileW - 4, ty + 9, "王", 8.5, C.gold, "r", "m", "serif", "bold")
                    end
                    if lot.sold then
                        local mark = mkt and "购" or (lot.wonByPlayer and "得" or "落")
                        Draw.Text(vg, tx + tileW * 0.5, ty + tileH - 9, mark, 9.5, lot.wonByPlayer and C.jade or C.text3, "c", "m", "serif", "bold")
                    end
                end
            end
            S.lotRects = lotRects

            -- 左上轻量化场口与行风牌 + 掌眼/压灯读数笺（不含任何剧透）
            local lot = currentLot(sess)
            if lot then
                local tagX, tagY = 12, stripY + tileH + 8
                local tagW, tagH = 148, 44
                local fTxt = (lot.rough and lot.rough.kind == "jade")
                    and ((lot.originName or "老坑") .. " · " .. JadeData.FormLabel(lot.rough.form))
                    or (lot.originName or "老坑原石")
                Draw.PaperCard(vg, tagX, tagY, tagW, tagH, 8)
                Draw.TextFit(vg, tagX + 10, tagY + 15, fTxt, tagW - 18, 11.5, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
                Draw.TextFit(vg, tagX + 10, tagY + 32, lot.buzz or "场内竞标", tagW - 18, 10.5, { 116, 78, 42, 255 }, "l", "m", "serif", "bold")
                local ay = tagY + tagH + 6
                if not mkt and lot.appraisals and #lot.appraisals > 0 then
                    local ah = 8 + #lot.appraisals * 19
                    Draw.PaperCard(vg, tagX, ay, 184, ah, 8)
                    for i, ap in ipairs(lot.appraisals) do
                        Draw.TextFit(vg, tagX + 10, ay + 13 + (i - 1) * 19, ap.text or "", 166, 10.5, { 46, 88, 62, 255 }, "l", "m", "serif", "bold")
                    end
                    ay = ay + ah + 6
                end
                if S.lastTorchRead and (S.torching or (S.lastTorchTimer or 0) > 0) then
                    local tr = S.lastTorchRead
                    local cCol = tr.hasCrack and { 168, 38, 38, 255 }
                        or (tr.blocked and { 152, 104, 34, 255 } or { 38, 108, 68, 255 })
                    Draw.PaperCard(vg, tagX, ay, 192, 44, 8)
                    Draw.TextFit(vg, tagX + 10, ay + 14, string.format("压灯 · %s · %s", tr.water, tr.tone), 174, 10.5, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
                    Draw.TextFit(vg, tagX + 10, ay + 31, tr.crack or "透光顺畅", 174, 10.5, cCol, "l", "m", "serif", "bold")
                end
            end

            -- 已打灯显影裂痕与压灯接触光圈准星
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
            local barY = h - 208
            local lampLeft, lampMax = getLampInfo()
            local ratio = max(0, min(1, (lampLeft or 0) / max(0.1, lampMax or 14)))
            Draw.RoundRect(vg, barX, barY, barW, barH, 2, nvgRGBA(12, 16, 14, 210), nvgRGBA(96, 86, 62, 160), 0.8)
            if ratio > 0.01 then
                local fillCol = ratio > 0.25 and Theme.Nvg(C.jade, 245) or Theme.Nvg(C.danger, 245)
                Draw.RoundRect(vg, barX, barY, max(4, barW * ratio), barH, 2, fillCol)
            end

            -- 底部底座九宫格描底
            local dockH = 144
            local dockY = h - 12 - dockH
            Draw.RoundRect(vg, 14, dockY + 3, w - 28, dockH - 2, 10, nvgRGBA(0, 0, 0, 115))
            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 12, dockY, w - 24, dockH, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)
        end,
        onDown = function(x, y, w, h)
            if not S then return end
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
            if not S or not S.down or S.tappedLot then return end
            local dx = x - S.down.lastX
            local dy = y - S.down.lastY
            if math.abs(x - S.down.x) > 4 or math.abs(y - S.down.y) > 4 then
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

    local toolRow = UI.Panel {
        position = "absolute",
        bottom = 164,
        left = 0,
        width = "100%",
        alignItems = "center",
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = 336,
                flexDirection = "row",
                gap = 6,
                pointerEvents = "box-none",
                children = { rotToolBtn, torchToolBtn, appraiseBtn },
            },
        },
    }

    tierRow = UI.Panel {
        width = "100%", flexDirection = "row", gap = 6,
        children = { tierBtns[1], tierBtns[2], tierBtns[3] },
    }

    local dockPanel = UI.Panel {
        position = "absolute",
        left = 12, right = 12, bottom = 12,
        height = 144,
        paddingHorizontal = 14, paddingVertical = 10, gap = 6,
        justifyContent = "center",
        pointerEvents = "box-none",
        children = {
            lotMetaLbl,
            originNoteLbl,
            tierRow,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 8,
                children = { coInvestBtn, bidBtn },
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
            UI.Panel {
                position = "absolute", right = 12, top = 54,
                flexDirection = "row", alignItems = "center",
                pointerEvents = "box-none",
                children = { dayBtn },
            },
            toolRow,
            dockPanel,
            resMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    if resMask then resMask:SetVisible(false) end
    local sess = PublicAuction.EnsureSession()

    local root = Gfx.scene:CreateChild("PublicAuctionStage")
    Bench.Setup(root, { bg = { 0.025, 0.020, 0.017 }, cam = { 0, 1.04, -6.55 }, look = { 0, -0.06, 0 }, fov = 38, floor = "wood", floorY = -1.32, shadowR = 1.48 })
    local spin = root:CreateChild("AuctionSpin")
    spin.position = Vector3(0, 0.10, 0)
    local turn = Bench.Turn.new(spin, { mode = "trackball", yaw = data.qaYaw or 18, pitch = data.qaPitch or -12, auto = 0 })

    S = {
        root = root,
        spin = spin,
        turn = turn,
        mode = (data.mode == "market") and "market" or "auction",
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
        tierIdx = 1,
        useCoInvest = false,
        lotRects = {},
        lastResult = nil,
        qaHoldTorch = data.qaTorchRay == true,
    }

    loadLot3D(S.lotIdx, data.qaYaw, data.qaPitch)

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

    if data.qaResult then
        local lot = sess.lots[S.lotIdx]
        if lot then
            openResultModal({
                won = true,
                playerBid = lot.reserve,
                playerPay = lot.coInvest and floor(lot.reserve * 0.5) or lot.reserve,
                isPartner = lot.coInvest == true,
                partner = lot.partner,
                rivals = { { who = "南市玉器行", bid = floor(lot.reserve * 0.92) }, { who = "城东藏家", bid = floor(lot.reserve * 0.85) } },
                lot = lot,
            })
        end
    end
    refreshUI()
end

function M.Update(dt)
    if not S then return end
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
    S = nil
end

function M.DebugState()
    return S
end

function M._GetQa()
    return {
        S = S,
        buyMarketStone = buyMarketStone,
        refreshUI = refreshUI,
        loadLot3D = loadLot3D,
        setTorch = setTorch,
    }
end

return M
