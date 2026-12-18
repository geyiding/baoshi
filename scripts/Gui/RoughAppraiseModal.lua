-- 相石与卖料弹窗：自然打灯外相初判 + 行家双报价收购 + 当场解石切开揭晓（定高零跳变）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local VaultCatalog = require("Core/VaultCatalog")
local Store = require("Core/Store")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local RoughTrade = require("Core/RoughTrade")
local Audio = require("Core/Audio")

local M = {}
local C = Theme.C

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local overlay = nil
local modalCard = nil
local headerTitleLbl, closeBtn
local appraiseBody, revealBody
local nameLbl, familyLbl, colorLbl, physLbl, inspectNoteLbl
local backBtn, refreshBuyersBtn, selfBtn
local buyerCards = {}
local revTitleLbl, revMoodBadgeLbl, revMoodLineLbl, revDealLbl, revTruthLbl, revSummaryLbl, revOkBtn

local state = {
    open = false,
    mode = "appraise", -- "appraise" | "reveal"
    rough = nil,
    asset = nil,
    info = nil,
    offers = {},
    saleRes = nil,
    bgDown = nil,
    onSelfOpen = nil,
    onSold = nil,
    onChanged = nil,
}

local function closeModal()
    state.open = false
    if overlay then overlay:SetVisible(false) end
end

local function drawCrystalThumb(vg, cx, cy, sz, it)
    local sp = Species.SPECIES[(it and it.species) or "ruby"]
    local tint = (sp and sp.tint) or { 0.85, 0.25, 0.35 }
    local r8 = floor(min(255, tint[1] * 255))
    local g8 = floor(min(255, tint[2] * 255))
    local b8 = floor(min(255, tint[3] * 255))
    local r = sz * 0.34
    nvgBeginPath(vg)
    nvgMoveTo(vg, cx, cy - r * 1.15)
    nvgLineTo(vg, cx + r * 0.88, cy - r * 0.32)
    nvgLineTo(vg, cx + r * 0.62, cy + r * 0.92)
    nvgLineTo(vg, cx - r * 0.72, cy + r * 0.98)
    nvgLineTo(vg, cx - r * 0.92, cy - r * 0.24)
    nvgClosePath(vg)
    nvgFillColor(vg, nvgRGBA(floor(r8 * 0.72), floor(g8 * 0.72), floor(b8 * 0.72), 235))
    nvgFill(vg)
    nvgStrokeColor(vg, nvgRGBA(min(255, r8 + 70), min(255, g8 + 70), min(255, b8 + 70), 220))
    nvgStrokeWidth(vg, 1.4)
    nvgStroke(vg)
end

local function drawRoughHero(vg, cx, cy, sz, rough, glowRgb, spritePath)
    if nvgRadialGradient then
        local rgb = glowRgb or { 0.78, 0.82, 0.64 }
        local r8 = floor(min(255, rgb[1] * 255))
        local g8 = floor(min(255, rgb[2] * 255))
        local b8 = floor(min(255, rgb[3] * 255))
        local gp = nvgRadialGradient(vg, cx, cy, 8, sz * 0.62, nvgRGBA(r8, g8, b8, 128), nvgRGBA(r8, g8, b8, 0))
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, sz * 0.62)
        nvgFillPaint(vg, gp)
        nvgFill(vg)

        local sw = nvgRadialGradient(vg, cx, cy + sz * 0.42, 4, sz * 0.40, nvgRGBA(0, 0, 0, 145), nvgRGBA(0, 0, 0, 0))
        nvgBeginPath(vg)
        nvgEllipse(vg, cx, cy + sz * 0.42, sz * 0.36, sz * 0.11)
        nvgFillPaint(vg, sw)
        nvgFill(vg)
    end
    if rough and rough.preStripped then
        drawCrystalThumb(vg, cx, cy, sz * 0.88, rough)
    elseif spritePath and spritePath ~= "" then
        Draw.ImageBox(vg, spritePath, cx, cy, sz, sz, 0, 1.0, nil, 1.02)
    end
end

local function drawCutStoneVisual(vg, cx, cy, sz, res)
    local spec = res and res.cutSpec
    if not spec then
        drawRoughHero(vg, cx, cy, sz * 0.92, state.rough, res and res.glowRgb, res and res.sprite)
        return
    end
    if spec.cat == "jade" then
        local hDef = JadeData.HUES and JadeData.HUES[spec.hue or "green"]
        local baseRgb = (hDef and hDef.col) or { 0.24, 0.72, 0.46 }
        local z = tonumber(spec.zhong) or 0.40
        local c = tonumber(spec.colorAmt) or 0.30
        local r8 = floor(min(255, (0.58 * (1 - c) + baseRgb[1] * (0.42 + 0.58 * c)) * (0.55 + 0.45 * z) * 255))
        local g8 = floor(min(255, (0.62 * (1 - c) + baseRgb[2] * (0.42 + 0.58 * c)) * (0.55 + 0.45 * z) * 255))
        local b8 = floor(min(255, (0.58 * (1 - c) + baseRgb[3] * (0.42 + 0.58 * c)) * (0.55 + 0.45 * z) * 255))
        local rx, ry = sz * 0.40, sz * 0.30
        if nvgRadialGradient then
            local gl = nvgRadialGradient(vg, cx, cy, 4, sz * 0.56, nvgRGBA(r8, g8, b8, floor(50 + z * 110)), nvgRGBA(r8, g8, b8, 0))
            nvgBeginPath(vg)
            nvgCircle(vg, cx, cy, sz * 0.56)
            nvgFillPaint(vg, gl)
            nvgFill(vg)
        end
        -- 切面外皮包边 + 真实内肉截面
        nvgBeginPath(vg)
        nvgEllipse(vg, cx, cy, rx + 5, ry + 5)
        nvgFillColor(vg, nvgRGBA(68, 60, 48, 240))
        nvgFill(vg)
        nvgBeginPath(vg)
        nvgEllipse(vg, cx, cy, rx, ry)
        if nvgRadialGradient then
            local hiR = min(255, r8 + floor(42 + z * 55))
            local hiG = min(255, g8 + floor(42 + z * 55))
            local hiB = min(255, b8 + floor(42 + z * 55))
            local p = nvgRadialGradient(vg, cx - rx * 0.25, cy - ry * 0.25, 2, rx * 1.15,
                nvgRGBA(hiR, hiG, hiB, 250), nvgRGBA(floor(r8 * 0.56), floor(g8 * 0.56), floor(b8 * 0.56), 252))
            nvgFillPaint(vg, p)
        else
            nvgFillColor(vg, nvgRGBA(r8, g8, b8, 250))
        end
        nvgFill(vg)
        -- 棉絮絮团
        if (spec.cotton or 0) >= 0.20 then
            local ca = floor(min(170, spec.cotton * 230))
            nvgBeginPath(vg)
            nvgCircle(vg, cx - rx * 0.28, cy + ry * 0.14, rx * 0.20)
            nvgCircle(vg, cx + rx * 0.24, cy - ry * 0.18, rx * 0.15)
            nvgFillColor(vg, nvgRGBA(232, 236, 230, ca))
            nvgFill(vg)
        end
        -- 切开内裂纹
        local crN = spec.cracks or 0
        if crN >= 1 then
            nvgBeginPath(vg)
            nvgMoveTo(vg, cx - rx * 0.65, cy - ry * 0.22)
            nvgLineTo(vg, cx - rx * 0.10, cy + ry * 0.08)
            nvgLineTo(vg, cx + rx * 0.58, cy + ry * 0.34)
            if crN >= 2 then
                nvgMoveTo(vg, cx + rx * 0.18, cy - ry * 0.72)
                nvgLineTo(vg, cx - rx * 0.04, cy + ry * 0.52)
            end
            nvgStrokeColor(vg, nvgRGBA(28, 22, 18, 220))
            nvgStrokeWidth(vg, 1.8)
            nvgStroke(vg)
        end
        nvgBeginPath(vg)
        nvgEllipse(vg, cx, cy, rx, ry)
        nvgStrokeColor(vg, nvgRGBA(224, 212, 184, 150))
        nvgStrokeWidth(vg, 1.2)
        nvgStroke(vg)
        return
    elseif spec.cat == "gem" or spec.cat == "crystal" then
        local sp = Species.SPECIES[spec.species or "amethyst"]
        local t = (sp and sp.tint) or { 0.75, 0.55, 0.90 }
        local r8, g8, b8 = floor(min(255, t[1] * 255)), floor(min(255, t[2] * 255)), floor(min(255, t[3] * 255))
        if nvgRadialGradient then
            local gl = nvgRadialGradient(vg, cx, cy, 4, sz * 0.54, nvgRGBA(r8, g8, b8, 125), nvgRGBA(r8, g8, b8, 0))
            nvgBeginPath(vg)
            nvgCircle(vg, cx, cy, sz * 0.54)
            nvgFillPaint(vg, gl)
            nvgFill(vg)
        end
        PieceIcon2D.Draw(vg, {
            kind = "gem",
            species = spec.species or "amethyst",
            cut = "oval",
            sat = spec.sat or 0.72,
            clarity = spec.clarity or 0.25,
            phenom = spec.phenom,
            cracked = spec.crackInside == true,
        }, cx, cy, sz * 0.84, sz * 0.84)
        return
    elseif spec.cat == "ore" then
        local spr = (spec.oreType == "silver") and "Textures/Metal/ingot_silver.png" or "Textures/Metal/ingot_gold.png"
        Draw.ImageBox(vg, spr, cx, cy, sz * 0.82, sz * 0.82, 0, 1.0)
        return
    end
    drawRoughHero(vg, cx, cy, sz * 0.92, state.rough, res and res.glowRgb, res and res.sprite)
end

local function refreshUI()
    if not overlay then return end
    local isRev = (state.mode == "reveal" and state.saleRes ~= nil)
    appraiseBody:SetVisible(not isRev)
    revealBody:SetVisible(isRev)

    if isRev then
        local res = state.saleRes
        local isRoughCut = (res.isRoughCut ~= false and res.cutSpec ~= nil)
        headerTitleLbl:SetText(isRoughCut and "当场解石 · 揭晓" or "坊市收购 · 成交")
        local col = (res.verdict == "big_win" or res.verdict == "win") and C.jade
            or ((res.verdict == "miss" or res.verdict == "slight_miss") and C.danger or C.gold)
        revTitleLbl:SetText(res.badge or "稳妥落袋")
        revTitleLbl:SetStyle({ fontColor = col })
        if revMoodBadgeLbl then
            local mCol = (res.verdict == "big_win" or res.verdict == "win") and C.warn
                or ((res.verdict == "miss" or res.verdict == "slight_miss") and C.jade or C.gold)
            revMoodBadgeLbl:SetText(res.npcMoodTag or "点头称善")
            revMoodBadgeLbl:SetStyle({ fontColor = mCol })
        end
        if revMoodLineLbl then
            revMoodLineLbl:SetText(res.npcMoodLine or "")
        end
        if isRoughCut then
            revDealLbl:SetText(string.format("%s实付 %s元 · 切出 %s元", res.buyer.client, Kit.FmtMoney(res.soldPrice), Kit.FmtMoney(res.trueVal)))
            revTruthLbl:SetText(string.format("开底：%s（%s）", res.trueName, res.cutNote or ""))
        else
            revDealLbl:SetText(string.format("%s收购 %s元 · 市参考 %s元", res.buyer.client, Kit.FmtMoney(res.soldPrice), Kit.FmtMoney(res.trueVal)))
            revTruthLbl:SetText(string.format("%s（%s）", res.trueName or "货品", res.cutNote or ""))
        end
        revSummaryLbl:SetText(res.summary or "")
        revSummaryLbl:SetStyle({ fontColor = col })
        return
    end

    local asset = state.asset
    local r = state.rough
    if not asset and not r then return end
    local activeAsset = asset or { kind = "rough", rough = r }
    local isRoughMode = (activeAsset.kind == "rough" and activeAsset.rough ~= nil)
    headerTitleLbl:SetText(isRoughMode and "相石与收购" or "坊市收购 · 询价")
    local info = isRoughMode and RoughTrade.InspectInfo(activeAsset.rough) or RoughTrade.AssetBaseValue(activeAsset)
    local offers = RoughTrade.BuildAssetOffers(activeAsset)
    if not info then return end
    state.info = info
    state.offers = offers

    nameLbl:SetText(info.label)
    familyLbl:SetText(info.family)
    colorLbl:SetText(info.colorHint)
    colorLbl:SetStyle({ fontColor = (info.hasWin or not isRoughMode) and C.jade or C.gold })
    physLbl:SetText(info.physHint)
    if inspectNoteLbl then
        local noteTxt = "两位买家已出价，当场现金结算"
        if isRoughMode then
            noteTxt = (info.cat == "fossil")
                and "古生物化石整件交易，选定买家当场现结"
                or "打灯估价完成，售出当场切开揭晓"
        end
        inspectNoteLbl:SetText(noteTxt)
    end

    for i = 1, 2 do
        local c = buyerCards[i]
        local of = offers[i]
        if c and of then
            c.offer = of
            c.nameLbl:SetText(of.client)
            c.roleLbl:SetText(of.role)
            c.lineLbl:SetText(of.line)
            c.priceLbl:SetText(Kit.FmtMoney(of.price, "元"))
        end
    end

    if backBtn then
        backBtn:SetText(state.asset and "返回列表" or "返回仓库")
    end
    if refreshBuyersBtn then
        local canFree = RoughTrade.CanFreeRefreshBuyback()
        refreshBuyersBtn:SetText(canFree and "免费换客" or "今日已换")
        refreshBuyersBtn:SetVisualState(canFree and "primary" or "secondary", canFree and C.paper or C.text2, canFree and 1.0 or 0.72)
        refreshBuyersBtn:SetDisabled(not canFree)
    end
    if isRoughMode then
        if info.cat == "fossil" then
            selfBtn:SetVisible(false)
        else
            local openTxt = "自己开石"
            if info.cat == "ore" then
                openTxt = "去提纯"
            elseif info.cat == "crystal" then
                openTxt = "设计切工"
            end
            selfBtn:SetText(openTxt)
            selfBtn:SetVisible(true)
        end
    elseif state.onSelfOpen then
        selfBtn:SetText(activeAsset.kind == "slab" and "去取料" or (activeAsset.kind == "loose_gem" and "去镶嵌" or "去加工"))
        selfBtn:SetVisible(true)
    else
        selfBtn:SetVisible(false)
    end
end

local function onSellClick(idx)
    local activeAsset = state.asset or (state.rough and { kind = "rough", rough = state.rough } or nil)
    if not activeAsset then return end
    local ok, res = RoughTrade.ExecuteAssetSale(activeAsset, idx)
    if not ok then
        Kit.ShowToast(res or "出售失败", true)
        return
    end
    Audio.Play("coin", 0.85)
    Kit.RefreshChrome()
    state.saleRes = res
    state.mode = "reveal"
    refreshUI()
    if state.onSold then pcall(state.onSold, res) end
    if state.onChanged then pcall(state.onChanged) end
end

local function onSelfOpenClick()
    local target = state.rough or state.asset
    if not target then return end
    local cb = state.onSelfOpen
    closeModal()
    if cb then cb(target) end
end

local function onRefreshBuyersClick()
    if state.mode == "reveal" then return end
    if not RoughTrade.UseFreeRefreshBuyback() then
        Kit.ShowToast("今日免费换客已用完，明日自动换新")
        return
    end
    Audio.Play("click", 0.72)
    Kit.ShowToast("已换来两位新买家")
    refreshUI()
    if state.onChanged then pcall(state.onChanged) end
end

function M.EnsureBuilt()
    if overlay then return overlay end

    headerTitleLbl = UI.Label {
        text = "相石与卖料",
        fontSize = 18,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        height = 28,
        whiteSpace = "nowrap",
    }
    closeBtn = Kit.Btn {
        text = "×",
        variant = "secondary",
        width = 32,
        height = 30,
        fontSize = 15,
        paddingHorizontal = 2,
        onClick = closeModal,
    }
    local headerBar = UI.Panel {
        width = "100%",
        height = 34,
        flexShrink = 0,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        paddingHorizontal = 4,
        children = { headerTitleLbl, closeBtn },
    }

    local heroImgCanvas = Kit.Canvas {
        position = "relative",
        width = 108,
        height = 108,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            if state.asset and state.asset.thumb and not (state.asset.kind == "rough" and state.asset.rough) then
                VaultCatalog.DrawItemThumb(vg, state.asset.thumb, cw * 0.5, ch * 0.5, 96)
                return
            end
            local r = state.rough or (state.asset and state.asset.rough)
            if not r then return end
            drawRoughHero(vg, cw * 0.5, ch * 0.5, 102, r, Pack.RoughGlowRgb(r), Pack.RoughSprite(r))
        end,
    }
    nameLbl = UI.Label {
        text = "彩宝·片岩料",
        fontSize = 15,
        height = 22,
        fontFamily = "serif",
        fontWeight = "normal",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    familyLbl = UI.Label {
        text = "片岩 · 祖母绿系",
        width = "100%",
        fontSize = 11.5,
        minHeight = 18,
        fontColor = C.paper,
        whiteSpace = "normal",
    }
    colorLbl = UI.Label {
        text = "皮相打灯：表皮紧实",
        width = "100%",
        fontSize = 11.5,
        minHeight = 18,
        fontColor = C.jade,
        whiteSpace = "normal",
    }
    physLbl = UI.Label {
        text = "皮面无明裂 · 内部切后方知",
        width = "100%",
        fontSize = 11,
        minHeight = 18,
        fontColor = C.text2,
        whiteSpace = "normal",
    }

    local heroRow = UI.Panel {
        width = "100%",
        minHeight = 116,
        flexShrink = 0,
        flexDirection = "row",
        alignItems = "center",
        gap = 8,
        paddingHorizontal = 4,
        children = {
            heroImgCanvas,
            UI.Panel {
                flexGrow = 1,
                flexShrink = 1,
                justifyContent = "center",
                gap = 3,
                children = { nameLbl, familyLbl, colorLbl, physLbl },
            },
        },
    }

    inspectNoteLbl = UI.Label {
        text = "两位行家已按皮相打灯估价，售出后当场切开揭晓",
        width = "100%",
        height = 20,
        fontSize = 11.5,
        fontColor = C.text2,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    buyerCards = {}
    for i = 1, 2 do
        local c = { offer = nil }
        local av = Kit.Canvas {
            position = "relative",
            width = 44,
            height = 44,
            flexShrink = 0,
            pointerEvents = "none",
            onDraw = function(vg, _, _, cw, ch)
                if not c.offer or not c.offer.portrait then return end
                Draw.ImageBox(vg, c.offer.portrait, cw * 0.5, ch * 0.5, 42, 42, 0, 1.0)
            end,
        }
        c.nameLbl = UI.Label {
            text = "南市玉器行",
            fontSize = 13,
            height = 20,
            fontFamily = "serif",
            fontWeight = "normal",
            fontColor = { 42, 34, 24, 255 },
            whiteSpace = "nowrap",
        }
        c.roleLbl = UI.Label {
            text = "行东",
            fontSize = 11,
            height = 18,
            fontColor = { 108, 92, 74, 255 },
            whiteSpace = "nowrap",
        }
        c.lineLbl = UI.Label {
            text = "带瑕看缘分",
            width = "100%",
            fontSize = 10.5,
            minHeight = 28,
            fontColor = { 82, 66, 48, 255 },
            textAlign = "center",
            whiteSpace = "normal",
        }
        c.priceLbl = UI.Label {
            text = "980 元",
            fontSize = 18,
            height = 26,
            fontFamily = "sans",
            fontWeight = "bold",
            fontColor = { 156, 98, 18, 255 },
            textAlign = "center",
            whiteSpace = "nowrap",
        }
        c.btn = Kit.Btn {
            text = "卖给他",
            variant = "jade",
            width = 122,
            height = 35,
            fontSize = 12.5,
            paddingHorizontal = 8,
            alignSelf = "center",
            onClick = function() onSellClick(i) end,
        }
        c.root = Kit.SkinPanel {
            skin = "paper",
            flexGrow = 1,
            flexBasis = 0,
            height = 192,
            padding = 9,
            justifyContent = "space-between",
            alignItems = "center",
            children = {
                UI.Panel {
                    width = "100%",
                    height = 46,
                    flexDirection = "row",
                    alignItems = "center",
                    gap = 6,
                    children = {
                        av,
                        UI.Panel {
                            flexGrow = 1,
                            flexShrink = 1,
                            justifyContent = "center",
                            children = { c.nameLbl, c.roleLbl },
                        },
                    },
                },
                c.lineLbl,
                c.priceLbl,
                c.btn,
            },
        }
        buyerCards[i] = c
    end

    local offerRow = UI.Panel {
        width = "100%",
        height = 192,
        flexShrink = 0,
        flexDirection = "row",
        gap = 10,
        children = { buyerCards[1].root, buyerCards[2].root },
    }

    backBtn = Kit.Btn {
        text = "返回仓库",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 40,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = closeModal,
    }
    refreshBuyersBtn = Kit.Btn {
        text = "免费换客",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 40,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = onRefreshBuyersClick,
    }
    selfBtn = Kit.Btn {
        text = "自己开石",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 40,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = onSelfOpenClick,
    }
    local bottomRow = UI.Panel {
        width = 336,
        maxWidth = "100%",
        height = 42,
        flexShrink = 0,
        alignSelf = "center",
        flexDirection = "row",
        gap = 8,
        children = { backBtn, refreshBuyersBtn, selfBtn },
    }

    appraiseBody = UI.Panel {
        width = "100%",
        flexGrow = 1,
        justifyContent = "space-between",
        paddingTop = 2,
        children = { heroRow, inspectNoteLbl, offerRow, bottomRow },
    }

    local revCutCanvas = Kit.Canvas {
        position = "relative",
        width = 114,
        height = 132,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local res = state.saleRes
            if not res then return end
            Draw.RoundRect(vg, 1, 1, cw - 2, ch - 2, 10, nvgRGBA(12, 18, 16, 224), nvgRGBA(176, 148, 98, 160), 1.0)
            if res.isRoughCut == false and res.thumb then
                VaultCatalog.DrawItemThumb(vg, res.thumb, cw * 0.5, ch * 0.5, 92)
            else
                drawCutStoneVisual(vg, cw * 0.5, ch * 0.5, 96, res)
            end
        end,
    }
    local revNpcCanvas = Kit.Canvas {
        position = "relative",
        width = 46,
        height = 46,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local res = state.saleRes
            local b = res and res.buyer
            if not b or not b.portrait then return end
            Draw.ImageBox(vg, b.portrait, cw * 0.5, ch * 0.5, 44, 44, 0, 1.0)
        end,
    }
    revMoodBadgeLbl = UI.Label {
        text = "捶胸顿足",
        fontSize = 14.5,
        height = 22,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    revMoodLineLbl = UI.Label {
        text = "",
        width = "100%",
        minHeight = 32,
        fontSize = 11,
        fontColor = { 48, 36, 24, 255 },
        whiteSpace = "normal",
    }
    local revNpcCard = Kit.SkinPanel {
        skin = "paper",
        flexGrow = 1,
        flexBasis = 0,
        height = 132,
        padding = 9,
        justifyContent = "center",
        gap = 5,
        children = {
            UI.Panel {
                width = "100%",
                height = 46,
                flexDirection = "row",
                alignItems = "center",
                gap = 8,
                children = {
                    revNpcCanvas,
                    UI.Panel {
                        flexGrow = 1,
                        flexShrink = 1,
                        justifyContent = "center",
                        gap = 2,
                        children = {
                            UI.Label { text = "买家反应", height = 16, fontSize = 10, fontColor = { 108, 92, 74, 255 }, whiteSpace = "nowrap" },
                            revMoodBadgeLbl,
                        },
                    },
                },
            },
            revMoodLineLbl,
        },
    }

    revTitleLbl = UI.Label {
        text = "慧眼止损",
        width = "100%",
        height = 26,
        fontSize = 17,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    revDealLbl = UI.Label {
        text = "成交 1000 元",
        width = "100%",
        height = 20,
        fontSize = 12.5,
        fontColor = C.paper,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    revTruthLbl = UI.Label {
        text = "开底真相",
        width = "100%",
        minHeight = 19,
        fontSize = 11.5,
        fontColor = C.text2,
        textAlign = "center",
        whiteSpace = "normal",
    }
    revSummaryLbl = UI.Label {
        text = "",
        width = "100%",
        height = 20,
        fontSize = 12.5,
        fontColor = C.jade,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    revOkBtn = Kit.Btn {
        text = "收下离开",
        variant = "gold",
        width = 188,
        height = 40,
        fontSize = 13.5,
        paddingHorizontal = 12,
        alignSelf = "center",
        onClick = closeModal,
    }
    revealBody = UI.Panel {
        width = "100%",
        flexGrow = 1,
        justifyContent = "space-between",
        alignItems = "center",
        paddingVertical = 4,
        visible = false,
        children = {
            UI.Panel {
                width = "100%",
                height = 134,
                flexDirection = "row",
                alignItems = "center",
                gap = 10,
                children = { revCutCanvas, revNpcCard },
            },
            Kit.SkinPanel {
                skin = "card",
                width = "100%",
                padding = 9,
                alignItems = "center",
                gap = 3,
                children = { revTitleLbl, revDealLbl, revTruthLbl, revSummaryLbl },
            },
            UI.Panel {
                width = "100%",
                alignItems = "center",
                children = { revOkBtn },
            },
        },
    }

    modalCard = Kit.SkinPanel {
        skin = "modal",
        width = "92%",
        maxWidth = 430,
        height = 472,
        padding = 14,
        gap = 8,
        pointerEvents = "auto",
        children = { headerBar, appraiseBody, revealBody },
    }

    local backdrop = Kit.Canvas {
        onDown = function(x, y)
            state.bgDown = { x = x, y = y }
        end,
        onUp = function(x, y)
            local bd = state.bgDown
            state.bgDown = nil
            if bd and sqrt((x - bd.x) ^ 2 + (y - bd.y) ^ 2) <= 16 then
                closeModal()
            end
        end,
    }

    overlay = UI.Panel {
        id = "roughAppraiseOverlay",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 122 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 90,
        pointerEvents = "auto",
        children = { backdrop, modalCard },
    }
    return overlay
end

function M.Open(opts)
    opts = opts or {}
    M.EnsureBuilt()
    state.open = true
    state.mode = "appraise"
    state.asset = opts.asset
    state.rough = opts.rough or (opts.asset and opts.asset.rough) or nil
    state.saleRes = nil
    state.onSelfOpen = opts.onSelfOpen
    state.onSold = opts.onSold
    state.onChanged = opts.onChanged
    refreshUI()
    overlay:SetVisible(true)
end

function M.Close()
    closeModal()
end

function M.IsOpen()
    return state.open == true
end

function M._GetQa()
    return {
        getState = function() return state end,
        revTitleLbl = revTitleLbl,
        revMoodLbl = revMoodBadgeLbl,
        clickSell = function(idx) onSellClick(idx or 1) end,
        clickRefreshBuyers = onRefreshBuyersClick,
        clickSelfOpen = onSelfOpenClick,
        clickClose = closeModal,
    }
end

return M
