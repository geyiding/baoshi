-- 相石与卖料弹窗：无框大料透检 + 行家双报价收购 + 售出后开底揭晓（定高零跳变）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local RoughTrade = require("Core/RoughTrade")
local Audio = require("Core/Audio")

local M = {}
local C = Theme.C

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local overlay = nil
local modalCard = nil
local headerTitleLbl, closeBtn
local appraiseBody, revealBody
local nameLbl, familyLbl, colorLbl, physLbl
local midBtn, backBtn, selfBtn
local buyerCards = {}
local revTitleLbl, revDealLbl, revTruthLbl, revSummaryLbl, revOkBtn

local state = {
    open = false,
    mode = "appraise", -- "appraise" | "reveal"
    rough = nil,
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

local function refreshUI()
    if not overlay then return end
    local isRev = (state.mode == "reveal" and state.saleRes ~= nil)
    appraiseBody:SetVisible(not isRev)
    revealBody:SetVisible(isRev)

    if isRev then
        local res = state.saleRes
        headerTitleLbl:SetText("出手成交 · 开底")
        local col = (res.verdict == "win") and C.jade or ((res.verdict == "miss") and C.danger or C.gold)
        revTitleLbl:SetText(res.badge)
        revTitleLbl:SetStyle({ fontColor = col })
        revDealLbl:SetText(string.format("%s 实付 %s 元", res.buyer.client, Kit.FmtMoney(res.soldPrice)))
        revTruthLbl:SetText(string.format("开底真相：%s（约 %s 元）", res.trueName, Kit.FmtMoney(res.trueVal)))
        revSummaryLbl:SetText(res.summary or "")
        return
    end

    headerTitleLbl:SetText("相石与卖料")
    local r = state.rough
    if not r then return end
    local info = RoughTrade.AppraiseInfo(r)
    local offers = RoughTrade.BuildBuyerOffers(r)
    state.info = info
    state.offers = offers

    nameLbl:SetText(info.label)
    familyLbl:SetText(info.family)
    colorLbl:SetText(info.colorHint)
    colorLbl:SetStyle({ fontColor = info.appraised and C.jade or C.gold })
    physLbl:SetText(info.physHint)

    if not info.appraised then
        midBtn:SetText(string.format("透检 %s元", Kit.FmtMoney(info.appraiseCost)))
        midBtn:SetDisabled((Store.state.money or 0) < (info.appraiseCost or 0))
        midBtn:SetVisualState("gold", { 24, 28, 24, 255 }, ((Store.state.money or 0) >= (info.appraiseCost or 0)) and 1.0 or 0.52)
    elseif not r.haggled and info.tierTag == "潜力上佳" then
        midBtn:SetText("亮证议价")
        midBtn:SetDisabled(false)
        midBtn:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
    else
        midBtn:SetText("已透检 · " .. info.tierTag)
        midBtn:SetDisabled(true)
        midBtn:SetVisualState("ink", { 196, 206, 198, 220 }, 0.72)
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

    local openTxt = "自己开石"
    if info.cat == "ore" then
        openTxt = "去提纯"
    elseif info.cat == "crystal" then
        openTxt = "设计切工"
    end
    selfBtn:SetText(openTxt)
end

local function onMidClick()
    local r = state.rough
    if not r then return end
    if not r.appraised and Pack.CategoryOf(r) ~= "crystal" then
        local ok, res = RoughTrade.ExecuteAppraise(r)
        if not ok then
            Kit.ShowToast(res or "资金不足", true)
            refreshUI()
            return
        end
        Audio.Play("sparkle", 0.75)
        Kit.RefreshChrome()
        Kit.ShowToast("透检完成")
        if state.onChanged then pcall(state.onChanged) end
        refreshUI()
    elseif r.appraised and not r.haggled then
        local raised = RoughTrade.ExecuteHaggle(r)
        Audio.Play(raised and "pop" or "click", 0.75)
        Kit.ShowToast(raised and "买家见料看好，抬价成交" or "买家维持原报价")
        refreshUI()
    end
end

local function onSellClick(idx)
    local r = state.rough
    if not r then return end
    local ok, res = RoughTrade.ExecuteSale(r, idx)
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
    local r = state.rough
    if not r then return end
    local cb = state.onSelfOpen
    closeModal()
    if cb then cb(r) end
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
        width = 122,
        height = 122,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local r = state.rough
            if not r then return end
            drawRoughHero(vg, cw * 0.5, ch * 0.5, 114, r, Pack.RoughGlowRgb(r), Pack.RoughSprite(r))
        end,
    }
    nameLbl = UI.Label {
        text = "彩宝·片岩料",
        fontSize = 15.5,
        height = 23,
        fontFamily = "serif",
        fontWeight = "normal",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    familyLbl = UI.Label {
        text = "片岩 · 祖母绿系",
        fontSize = 12.5,
        height = 20,
        fontColor = C.paper,
        whiteSpace = "nowrap",
    }
    colorLbl = UI.Label {
        text = "强光微露 · 待透检",
        fontSize = 12.5,
        height = 20,
        fontColor = C.jade,
        whiteSpace = "nowrap",
    }
    physLbl = UI.Label {
        text = "硬度韧度未明 · 慎敲",
        fontSize = 12,
        height = 19,
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }

    local heroRow = UI.Panel {
        width = "100%",
        height = 128,
        flexShrink = 0,
        flexDirection = "row",
        alignItems = "center",
        gap = 10,
        paddingHorizontal = 4,
        children = {
            heroImgCanvas,
            UI.Panel {
                flexGrow = 1,
                flexShrink = 1,
                justifyContent = "center",
                gap = 4,
                children = { nameLbl, familyLbl, colorLbl, physLbl },
            },
        },
    }

    midBtn = Kit.Btn {
        text = "透检 120元",
        variant = "gold",
        width = 188,
        height = 38,
        fontSize = 13,
        paddingHorizontal = 10,
        alignSelf = "center",
        onClick = onMidClick,
    }
    local midRow = UI.Panel {
        width = "100%",
        height = 40,
        flexShrink = 0,
        alignItems = "center",
        justifyContent = "center",
        children = { midBtn },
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
            text = "带皮看缘分",
            fontSize = 11.5,
            height = 19,
            fontColor = { 82, 66, 48, 255 },
            textAlign = "center",
            whiteSpace = "nowrap",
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
            padding = 10,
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
        fontSize = 13,
        onClick = closeModal,
    }
    selfBtn = Kit.Btn {
        text = "自己开石",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 40,
        fontSize = 13,
        onClick = onSelfOpenClick,
    }
    local bottomRow = UI.Panel {
        width = 336,
        maxWidth = "100%",
        height = 42,
        flexShrink = 0,
        alignSelf = "center",
        flexDirection = "row",
        gap = 12,
        children = { backBtn, selfBtn },
    }

    appraiseBody = UI.Panel {
        width = "100%",
        flexGrow = 1,
        justifyContent = "space-between",
        paddingTop = 4,
        children = { heroRow, midRow, offerRow, bottomRow },
    }

    local revHeroCanvas = Kit.Canvas {
        position = "relative",
        width = 160,
        height = 160,
        flexShrink = 0,
        alignSelf = "center",
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local res = state.saleRes
            if not res then return end
            drawRoughHero(vg, cw * 0.5, ch * 0.5, 134, state.rough, res.glowRgb, res.sprite)
        end,
    }
    revTitleLbl = UI.Label {
        text = "慧眼止损",
        fontSize = 20,
        height = 30,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    revDealLbl = UI.Label {
        text = "成交 1000 元",
        fontSize = 14,
        height = 22,
        fontColor = C.paper,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    revTruthLbl = UI.Label {
        text = "开底真相",
        fontSize = 13,
        height = 21,
        fontColor = C.text2,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    revSummaryLbl = UI.Label {
        text = "",
        fontSize = 12.5,
        height = 20,
        fontColor = C.jade,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    revOkBtn = Kit.Btn {
        text = "收下离开",
        variant = "gold",
        width = 188,
        height = 42,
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
        paddingVertical = 14,
        visible = false,
        children = {
            revHeroCanvas,
            UI.Panel {
                width = "100%",
                alignItems = "center",
                gap = 6,
                children = { revTitleLbl, revDealLbl, revTruthLbl, revSummaryLbl },
            },
            revOkBtn,
        },
    }

    modalCard = Kit.SkinPanel {
        skin = "modal",
        width = "92%",
        maxWidth = 430,
        height = 516,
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
    state.rough = opts.rough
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
        clickAppraise = onMidClick,
        clickHaggle = onMidClick,
        clickSell = function(idx) onSellClick(idx or 1) end,
        clickSelfOpen = onSelfOpenClick,
        clickClose = closeModal,
    }
end

return M
