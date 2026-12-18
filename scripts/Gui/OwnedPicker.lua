-- 通用仅已有项网格选择弹窗（3×2 严格纯图方格 + 0 跳变分页 + 底部左图右文详情坞 + 统一下拉触发器）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local Audio = require("Core/Audio")

local M = {}
local C = Theme.C

local floor, max, min, ceil, sqrt = math.floor, math.max, math.min, math.ceil, math.sqrt
local PER_PAGE = 6

local overlay = nil
local titleLbl, countLbl, pageLbl, detailTitleLbl, detailMetaLbl, detailSubLbl
local prevBtn, nextBtn, footerBtn, confirmBtn

local state = {
    open = false,
    title = "选择材料",
    items = {},
    page = 1,
    selIdx = 0,
    confirmText = "选用",
    emptyText = "暂无可用材料",
    footerAction = nil,
    onSelect = nil,
    gridRect = nil,
    dockRect = nil,
    bgDown = nil,
}

local function closePicker()
    state.open = false
    if overlay then overlay:SetVisible(false) end
end

local function refreshUI()
    if not overlay then return end
    local items = state.items or {}
    local n = #items
    local totalPages = max(1, ceil(n / PER_PAGE))
    state.page = max(1, min(totalPages, state.page or 1))
    if n == 0 then
        state.selIdx = 0
    else
        state.selIdx = max(1, min(n, state.selIdx or 1))
    end

    titleLbl:SetText(state.title or "选择材料")
    countLbl:SetText(n > 0 and string.format("%d项", n) or "0项")
    countLbl:SetStyle({ fontColor = (n > 0) and C.jade or C.text2 })
    pageLbl:SetText(string.format("%d / %d", state.page, totalPages))
    prevBtn:SetDisabled(state.page <= 1)
    nextBtn:SetDisabled(state.page >= totalPages)

    local sel = (state.selIdx >= 1 and items[state.selIdx]) or nil
    if sel then
        detailTitleLbl:SetText(sel.label or "")
        if detailMetaLbl then
            local mTxt = (type(sel.meta) == "string" and sel.meta ~= "") and sel.meta or nil
            if mTxt then
                detailMetaLbl:SetText(mTxt)
                detailMetaLbl:SetVisible(true)
                detailMetaLbl:SetStyle({ height = 18 })
            else
                detailMetaLbl:SetText("")
                detailMetaLbl:SetVisible(false)
                detailMetaLbl:SetStyle({ height = 0 })
            end
        end
        detailSubLbl:SetText(sel.sub or "")
    else
        detailTitleLbl:SetText(state.emptyText or "暂无可用")
        if detailMetaLbl then
            detailMetaLbl:SetText("")
            detailMetaLbl:SetVisible(false)
            detailMetaLbl:SetStyle({ height = 0 })
        end
        detailSubLbl:SetText(state.footerAction and "可点左下前往补齐" or "")
    end

    confirmBtn:SetText(state.confirmText or "选用")
    confirmBtn:SetDisabled(sel == nil or sel.disabled == true)

    local hasFooter = (type(state.footerAction) == "table" and state.footerAction.text ~= nil)
    if footerBtn then
        footerBtn:SetVisible(hasFooter)
        if hasFooter then
            footerBtn:SetText(state.footerAction.text)
            footerBtn:SetStyle({ flexGrow = (n == 0) and 1.0 or 0.9 })
            confirmBtn:SetStyle({ flexGrow = 1.1 })
        else
            confirmBtn:SetStyle({ flexGrow = 1.0 })
        end
    end
end

local function drawCellVisual(vg, it, cx, cy, sz, isSel)
    if not it then return end
    if type(it.draw) == "function" then
        it.draw(vg, cx, cy, sz, isSel)
    elseif type(it.piece) == "table" then
        PieceIcon2D.Draw(vg, it.piece, cx, cy, sz, sz, { locked = (it.disabled == true) })
    elseif type(it.icon) == "string" and it.icon ~= "" then
        Draw.ImageBox(vg, it.icon, cx, cy, sz, sz, 0, it.alpha or 1.0, it.tint, 1.02)
    end
end

local function strokeLine(vg, x1, y1, x2, y2, col, width)
    nvgBeginPath(vg)
    nvgMoveTo(vg, x1, y1)
    nvgLineTo(vg, x2, y2)
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, width)
    nvgStroke(vg)
end

local function strokeRectSharp(vg, x, y, w, h, col, width)
    nvgBeginPath(vg)
    nvgRect(vg, x, y, w, h)
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, width)
    nvgStroke(vg)
end

function M.EnsureBuilt()
    if overlay then return overlay end

    titleLbl = UI.Label {
        text = "选择材料",
        fontSize = 15,
        fontFamily = "serif",
        fontWeight = "normal",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    countLbl = UI.Label {
        text = "0项",
        fontSize = 12,
        fontFamily = "sans",
        fontWeight = "normal",
        fontColor = C.jade,
        whiteSpace = "nowrap",
    }
    local closeBtn = Kit.Btn {
        text = "×",
        variant = "secondary",
        width = 32,
        height = 30,
        fontSize = 15,
        paddingHorizontal = 2,
        onClick = closePicker,
    }

    local headerBar = Kit.SkinPanel {
        skin = "card",
        width = "100%",
        height = 42,
        flexShrink = 0,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        paddingHorizontal = 12,
        children = {
            UI.Panel {
                flexDirection = "row",
                alignItems = "center",
                gap = 8,
                children = { titleLbl, countLbl },
            },
            closeBtn,
        },
    }

    prevBtn = Kit.Btn {
        text = "上页",
        variant = "secondary",
        width = 70,
        height = 30,
        fontSize = 12,
        onClick = function()
            state.page = max(1, (state.page or 1) - 1)
            state.selIdx = (state.page - 1) * PER_PAGE + 1
            refreshUI()
        end,
    }
    pageLbl = UI.Label {
        text = "1 / 1",
        fontSize = 12,
        fontFamily = "sans",
        fontWeight = "normal",
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }
    nextBtn = Kit.Btn {
        text = "下页",
        variant = "secondary",
        width = 70,
        height = 30,
        fontSize = 12,
        onClick = function()
            local totalPages = max(1, ceil(#(state.items or {}) / PER_PAGE))
            state.page = min(totalPages, (state.page or 1) + 1)
            state.selIdx = (state.page - 1) * PER_PAGE + 1
            refreshUI()
        end,
    }

    local pageRow = UI.Panel {
        position = "absolute",
        left = 16,
        right = 16,
        top = 224,
        height = 32,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        pointerEvents = "box-none",
        children = { prevBtn, pageLbl, nextBtn },
    }

    detailTitleLbl = UI.Label {
        text = "",
        width = "100%",
        height = 23,
        fontSize = 14,
        fontFamily = "serif",
        fontWeight = "normal",
        fontColor = C.paper,
        whiteSpace = "nowrap",
        flexShrink = 1,
    }
    detailMetaLbl = UI.Label {
        text = "",
        width = "100%",
        height = 18,
        fontSize = 11,
        fontFamily = "sans",
        fontWeight = "normal",
        fontColor = C.jade,
        whiteSpace = "nowrap",
        flexShrink = 1,
    }
    detailSubLbl = UI.Label {
        text = "",
        width = "100%",
        height = 19,
        fontSize = 11,
        fontFamily = "sans",
        fontWeight = "normal",
        fontColor = C.text2,
        whiteSpace = "nowrap",
        flexShrink = 1,
    }

    footerBtn = Kit.Btn {
        text = "去采买",
        variant = "secondary",
        flexGrow = 0.9,
        flexBasis = 0,
        height = 36,
        fontSize = 12,
        paddingHorizontal = 4,
        visible = false,
        onClick = function()
            local fa = state.footerAction
            closePicker()
            if fa and type(fa.onClick) == "function" then
                fa.onClick()
            end
        end,
    }
    confirmBtn = Kit.Btn {
        text = "选用",
        variant = "gold",
        flexGrow = 1.1,
        flexBasis = 0,
        height = 36,
        fontSize = 12.5,
        paddingHorizontal = 4,
        onClick = function()
            local items = state.items or {}
            local sel = (state.selIdx >= 1 and items[state.selIdx]) or nil
            if not sel or sel.disabled then return end
            local cb = state.onSelect
            closePicker()
            if cb then cb(sel) end
        end,
    }

    local dockControls = UI.Panel {
        position = "absolute",
        left = 106,
        right = 12,
        top = 290,
        height = 104,
        justifyContent = "space-between",
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = "100%",
                height = 62,
                overflow = "hidden",
                justifyContent = "center",
                gap = 0,
                children = { detailTitleLbl, detailMetaLbl, detailSubLbl },
            },
            UI.Panel {
                width = "100%",
                height = 36,
                flexDirection = "row",
                alignItems = "center",
                gap = 6,
                children = { footerBtn, confirmBtn },
            },
        },
    }

    local mainBody = UI.Panel {
        width = "100%",
        height = 404,
        flexShrink = 0,
        position = "relative",
        pointerEvents = "auto",
        children = {
            Kit.Canvas {
                onDraw = function(vg, _, _, w, h)
                    local gridH = 272
                    local dockY = 282
                    local dockH = 122
                    state.dockRect = { x = 0, y = dockY, w = w, h = dockH }

                    Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 0, 0, w, gridH, { dstX = 20, dstY = 20, srcX = 46, srcY = 46 }, 0.99)

                    local cs = min(floor((w - 36) / 3), floor((gridH - 64) / 2))
                    cs = max(68, min(94, cs))
                    local gw, gh = cs * 3, cs * 2
                    local x0 = floor((w - gw) * 0.5)
                    local y0 = 18
                    state.gridRect = { x0 = x0, y0 = y0, cs = cs, gw = gw, gh = gh }

                    nvgBeginPath(vg)
                    nvgRect(vg, x0, y0, gw, gh)
                    nvgFillColor(vg, nvgRGBA(13, 19, 17, 238))
                    nvgFill(vg)

                    local items = state.items or {}
                    local startIdx = ((state.page or 1) - 1) * PER_PAGE
                    for slot = 0, PER_PAGE - 1 do
                        local idx = startIdx + slot + 1
                        local it = items[idx]
                        local gx = slot % 3
                        local gy = floor(slot / 3)
                        local cx = x0 + gx * cs
                        local cy = y0 + gy * cs
                        local isSel = (it ~= nil and idx == state.selIdx)

                        nvgBeginPath(vg)
                        nvgRect(vg, cx, cy, cs, cs)
                        nvgFillColor(vg, isSel and nvgRGBA(44, 52, 38, 236) or (it and nvgRGBA(24, 34, 30, 224) or nvgRGBA(14, 20, 18, 180)))
                        nvgFill(vg)

                        if it then
                            drawCellVisual(vg, it, cx + cs * 0.5, cy + cs * 0.5, cs * 0.84, isSel)
                            if it.isCurrent or it.dotCol then
                                local dc = it.dotCol or { 223, 193, 134 }
                                nvgBeginPath(vg)
                                nvgCircle(vg, cx + cs - 10, cy + 10, 3.5)
                                nvgFillColor(vg, nvgRGBA(dc[1], dc[2], dc[3], 240))
                                nvgFill(vg)
                            end
                        end
                    end

                    local lineCol = nvgRGBA(223, 193, 134, 72)
                    for i = 1, 2 do
                        strokeLine(vg, x0 + i * cs + 0.5, y0, x0 + i * cs + 0.5, y0 + gh, lineCol, 1.0)
                    end
                    strokeLine(vg, x0, y0 + cs + 0.5, x0 + gw, y0 + cs + 0.5, lineCol, 1.0)
                    strokeRectSharp(vg, x0 + 0.5, y0 + 0.5, gw - 1, gh - 1, nvgRGBA(223, 193, 134, 155), 1.2)

                    if #items == 0 then
                        Draw.TextFit(vg, x0 + gw * 0.5, y0 + gh * 0.5, state.emptyText or "暂无可用", gw - 24, 13, C.text2, "c", "m", "serif", "normal")
                    else
                        local selSlot = (state.selIdx or 0) - startIdx - 1
                        if selSlot >= 0 and selSlot < PER_PAGE then
                            local sgx, sgy = selSlot % 3, floor(selSlot / 3)
                            strokeRectSharp(vg, x0 + sgx * cs + 1, y0 + sgy * cs + 1, cs - 2, cs - 2, nvgRGBA(223, 193, 134, 245), 1.8)
                        end
                    end

                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", 0, dockY, w, dockH, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.99)
                    local sx, sy, sw, sh = 10, dockY + 9, 88, dockH - 18
                    local sel = (state.selIdx >= 1 and items[state.selIdx]) or nil
                    if nvgRadialGradient then
                        local glow = nvgRadialGradient(vg, sx + sw * 0.5, sy + sh * 0.5, 6, sw * 0.55,
                            nvgRGBA(223, 193, 134, sel and 54 or 20), nvgRGBA(223, 193, 134, 0))
                        nvgBeginPath(vg)
                        nvgCircle(vg, sx + sw * 0.5, sy + sh * 0.5, sw * 0.55)
                        nvgFillPaint(vg, glow)
                        nvgFill(vg)
                    end
                    if sel then
                        drawCellVisual(vg, sel, sx + sw * 0.5, sy + sh * 0.5, 72, true)
                    end
                end,
                onUp = function(x, y)
                    local gr = state.gridRect
                    if not gr then return end
                    local gx = floor((x - gr.x0) / gr.cs)
                    local gy = floor((y - gr.y0) / gr.cs)
                    if gx >= 0 and gx < 3 and gy >= 0 and gy < 2 then
                        local idx = ((state.page or 1) - 1) * PER_PAGE + gy * 3 + gx + 1
                        local items = state.items or {}
                        if items[idx] then
                            state.selIdx = idx
                            Audio.Play("click", 0.55)
                            refreshUI()
                        end
                    end
                end,
            },
            pageRow,
            dockControls,
        },
    }

    local backdrop = Kit.Canvas {
        onDown = function(x, y)
            state.bgDown = { x = x, y = y }
        end,
        onUp = function(x, y)
            local bd = state.bgDown
            state.bgDown = nil
            if bd and sqrt((x - bd.x) ^ 2 + (y - bd.y) ^ 2) <= 16 then
                closePicker()
            end
        end,
    }

    overlay = UI.Panel {
        id = "ownedPickerOverlay",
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
        children = {
            backdrop,
            UI.Panel {
                width = "94%",
                maxWidth = 406,
                gap = 8,
                pointerEvents = "auto",
                children = { headerBar, mainBody },
            },
        },
    }
    return overlay
end

function M.Open(opts)
    opts = opts or {}
    M.EnsureBuilt()
    local items = opts.items or {}
    state.open = true
    state.title = opts.title or "选择材料"
    state.items = items
    state.confirmText = opts.confirmText or "选用"
    state.emptyText = opts.emptyText or "暂无可用材料"
    state.footerAction = opts.footerAction
    state.onSelect = opts.onSelect

    local selIdx = (#items > 0) and 1 or 0
    if opts.selectedKey ~= nil and #items > 0 then
        for i, it in ipairs(items) do
            if it.key == opts.selectedKey then
                selIdx = i
                break
            end
        end
    end
    state.selIdx = selIdx
    state.page = (selIdx > 0) and (floor((selIdx - 1) / PER_PAGE) + 1) or 1

    refreshUI()
    overlay:SetVisible(true)
end

function M.Close()
    closePicker()
end

function M.IsOpen()
    return state.open == true
end

function M.MakeTrigger(opts)
    opts = opts or {}
    local info = {
        label = opts.label or "选择",
        value = opts.value or "",
        dotCol = opts.dotCol,
        warn = opts.warn == true,
        disabled = opts.disabled == true,
    }
    local btn = Kit.Btn {
        id = opts.id,
        text = "",
        variant = opts.variant or "secondary",
        width = "100%",
        height = opts.height or 52,
        paddingHorizontal = 4,
        disabled = opts.disabled,
        onClick = opts.onClick,
    }
    local ov = Kit.Canvas {
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local a = info.disabled and 0.45 or 1.0
            Draw.TextFit(vg, cw * 0.5, ch * 0.31, info.label, cw - 14, 10.5, { C.gold[1], C.gold[2], C.gold[3], floor(220 * a) }, "c", "m", "serif", "normal")

            local valTxt = info.value or ""
            local valCol = info.warn and C.warn or C.paper
            local arrowW = 10
            local dotW = info.dotCol and 11 or 0
            local maxTxtW = max(16, cw - 20 - arrowW - dotW)
            local txtW = min(maxTxtW, Draw.MeasureWidth(vg, valTxt, 12, "serif", "normal"))
            local totW = dotW + txtW + arrowW
            local x0 = floor((cw - totW) * 0.5)
            local vy = floor(ch * 0.68)

            if info.dotCol then
                nvgBeginPath(vg)
                nvgCircle(vg, x0 + 3.5, vy, 3.5)
                nvgFillColor(vg, nvgRGBA(info.dotCol[1], info.dotCol[2], info.dotCol[3], floor(250 * a)))
                nvgFill(vg)
            end
            Draw.TextFit(vg, x0 + dotW, vy, valTxt, maxTxtW, 12, { valCol[1], valCol[2], valCol[3], floor(252 * a) }, "l", "m", "serif", "normal")

            local ax = x0 + dotW + txtW + 5
            nvgBeginPath(vg)
            nvgMoveTo(vg, ax, vy - 2)
            nvgLineTo(vg, ax + 6, vy - 2)
            nvgLineTo(vg, ax + 3, vy + 3)
            nvgClosePath(vg)
            nvgFillColor(vg, Theme.Nvg(C.gold, floor(215 * a)))
            nvgFill(vg)
        end,
    }
    local wrap = UI.Panel {
        flexGrow = opts.flexGrow,
        flexBasis = opts.flexBasis,
        width = opts.width,
        height = opts.height or 52,
        position = "relative",
        children = { btn, ov },
    }
    function wrap:SetValue(valText, extra)
        info.value = valText or ""
        if extra then
            if extra.label ~= nil then info.label = extra.label end
            if extra.dotCol ~= nil then info.dotCol = (extra.dotCol == false) and nil or extra.dotCol end
            if extra.warn ~= nil then info.warn = (extra.warn == true) end
        end
    end
    function wrap:SetDisabled(d)
        info.disabled = (d == true)
        btn:SetDisabled(d)
    end
    function wrap:Click()
        if not info.disabled and opts.onClick then
            opts.onClick()
        end
    end
    return wrap
end

function M._GetQa()
    return {
        state = state,
        overlay = overlay,
        titleLbl = titleLbl,
        countLbl = countLbl,
        pageLbl = pageLbl,
        detailTitleLbl = detailTitleLbl,
        detailSubLbl = detailSubLbl,
        prevBtn = prevBtn,
        nextBtn = nextBtn,
        footerBtn = footerBtn,
        confirmBtn = confirmBtn,
        selectIndex = function(i)
            local items = state.items or {}
            if i >= 1 and i <= #items then
                state.selIdx = i
                state.page = floor((i - 1) / PER_PAGE) + 1
                refreshUI()
                return true
            end
            return false
        end,
        getGridMeta = function() return state.gridRect end,
        getDockRect = function() return state.dockRect end,
    }
end

return M
