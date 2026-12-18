-- 下矿撤离结算弹窗：展示总深度、本趟掘进、凿击与 4x2 纯图战利品网格
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Pack = require("Core/Pack")
local MineData = require("Data/MineData")

local M = {}
local C = Theme.C

local floor = math.floor
local ceil = math.ceil
local max = math.max
local min = math.min
local sin = math.sin
local cos = math.cos
local PI = math.pi

local PAGE_SIZE = 8

local overlay = nil
local fxCanvas = nil
local cardPanel = nil
local titleLbl, depthHeroLbl, subHeroLbl = nil, nil, nil
local statValLbls, statSubLbls = {}, {}
local haulCanvas, pagerRow, prevBtn, pageLbl, nextBtn = nil, nil, nil, nil, nil
local detailRow, selNameLbl, emptyLbl, estValLbl = nil, nil, nil, nil
local confirmBtn = nil

local state = {
    open = false,
    t = 0,
    collapsed = false,
    totalM = 0,
    gainM = 0,
    stratumName = "浅表岩壁",
    strikes = 0,
    stoneCnt = 0,
    oreG = 0,
    estValue = 0,
    thumbs = {},
    page = 1,
    selIdx = 1,
    gridRect = nil,
    onConfirm = nil,
}

local function strokeSeg(vg, x1, y1, x2, y2, col, width)
    nvgBeginPath(vg)
    nvgMoveTo(vg, x1, y1)
    nvgLineTo(vg, x2, y2)
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, width)
    nvgStroke(vg)
end

local function drawThumbItem(vg, cx, cy, sz, it)
    if not it then return end
    local spr = it.sprite
    if type(spr) == "string" and spr ~= "" then
        Draw.ImageBox(vg, spr, cx, cy, sz, sz, 0, 1.0, nil, 1.02)
        return
    end
    Draw.ImageBox(vg, Pack.CrystalSprite(it.species), cx, cy, sz, sz, 0, 1.0, nil, 1.02)
end

local function refreshUI()
    if not overlay then return end
    if titleLbl then
        titleLbl:SetText(state.collapsed and "塌方紧急撤离" or "本趟采掘结算")
        titleLbl:SetStyle({ fontColor = state.collapsed and C.warn or C.gold })
    end
    if depthHeroLbl then
        depthHeroLbl:SetText(string.format("%.1f 米", state.totalM or 0))
    end
    if subHeroLbl then
        subHeroLbl:SetText(string.format("本趟掘进 +%.1f米 · %s", state.gainM or 0, state.stratumName or "浅表岩壁"))
    end
    if statValLbls[1] then statValLbls[1]:SetText(string.format("%d次", floor(state.strikes or 0))) end
    if statValLbls[2] then statValLbls[2]:SetText(string.format("%d件", floor(state.stoneCnt or 0))) end
    if statValLbls[3] then statValLbls[3]:SetText(string.format("%dg", floor(state.oreG or 0))) end

    local thumbs = state.thumbs or {}
    local n = #thumbs
    local hasHaul = (n > 0) or ((state.oreG or 0) > 0)
    local totalPages = max(1, ceil(n / PAGE_SIZE))
    state.page = max(1, min(totalPages, state.page or 1))
    if n == 0 then
        state.selIdx = 0
    else
        state.selIdx = max(1, min(n, state.selIdx or 1))
    end
    local showPager = (totalPages > 1)

    if haulCanvas then
        haulCanvas:SetVisible(hasHaul)
        haulCanvas:SetStyle({ height = hasHaul and 126 or 0 })
    end
    if pagerRow then
        pagerRow:SetVisible(showPager)
        pagerRow:SetStyle({ height = showPager and 26 or 0, marginTop = showPager and 4 or 0 })
    end
    if pageLbl then
        pageLbl:SetText(string.format("%d / %d", floor(state.page), floor(totalPages)))
    end
    if prevBtn then prevBtn:SetDisabled(state.page <= 1) end
    if nextBtn then nextBtn:SetDisabled(state.page >= totalPages) end

    if detailRow then
        detailRow:SetVisible(hasHaul)
        detailRow:SetStyle({ height = hasHaul and 22 or 0, marginTop = hasHaul and 6 or 0 })
    end
    if selNameLbl then
        local sel = (state.selIdx >= 1 and thumbs[state.selIdx]) or nil
        if sel then
            local ev = floor(tonumber(sel.estVal) or 0)
            local nm = sel.label or "矿产珍料"
            selNameLbl:SetText((ev > 0) and string.format("%s · 估%s", nm, Kit.FmtMoney(ev, "元")) or nm)
        else
            selNameLbl:SetText("点选格子查看")
        end
    end
    if emptyLbl then
        emptyLbl:SetVisible(not hasHaul)
        emptyLbl:SetStyle({ height = hasHaul and 0 or 26 })
    end
    if estValLbl then
        estValLbl:SetText(string.format("估价 %s元", Kit.FmtMoney(floor(state.estValue or 0))))
    end
    if cardPanel then
        local targetH = hasHaul and (showPager and 440 or 410) or 292
        cardPanel:SetStyle({ height = targetH })
    end
end

local function confirmAndClose()
    if not state.open then return end
    local cb = state.onConfirm
    M.Close()
    if cb then pcall(cb) end
end

function M.EnsureBuilt()
    if overlay then return overlay end

    titleLbl = UI.Label {
        text = "本趟采掘结算",
        width = "100%",
        height = 26,
        fontSize = 17,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    depthHeroLbl = UI.Label {
        text = "0.0 米",
        width = "100%",
        height = 38,
        fontSize = 26,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.paper,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    subHeroLbl = UI.Label {
        text = "本趟掘进 +0.0米 · 浅表岩壁",
        width = "100%",
        height = 18,
        fontSize = 11.5,
        fontColor = C.jade,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    local heroBox = UI.Panel {
        width = "100%",
        height = 90,
        flexShrink = 0,
        alignItems = "center",
        gap = 2,
        paddingVertical = 2,
        children = { titleLbl, depthHeroLbl, subHeroLbl },
    }

    local statDefs = { "凿击", "珍料", "散矿" }
    local statCards = {}
    for i = 1, 3 do
        statValLbls[i] = UI.Label {
            text = "0",
            width = "100%",
            height = 24,
            fontSize = 15,
            fontFamily = "serif",
            fontWeight = "bold",
            fontColor = C.gold,
            textAlign = "center",
            whiteSpace = "nowrap",
        }
        statSubLbls[i] = UI.Label {
            text = statDefs[i],
            width = "100%",
            height = 16,
            fontSize = 10.5,
            fontColor = C.text2,
            textAlign = "center",
            whiteSpace = "nowrap",
        }
        statCards[i] = Kit.SkinPanel {
            skin = "card",
            flexGrow = 1,
            flexBasis = 0,
            height = 52,
            padding = 4,
            alignItems = "center",
            justifyContent = "center",
            children = { statValLbls[i], statSubLbls[i] },
        }
    end
    local statsRow = UI.Panel {
        width = "100%",
        height = 54,
        flexShrink = 0,
        flexDirection = "row",
        gap = 8,
        children = statCards,
    }

    emptyLbl = UI.Label {
        text = "本趟未获珍料 · 换脉再掘",
        width = "100%",
        height = 26,
        fontSize = 12,
        fontColor = C.text2,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    haulCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 126,
        flexShrink = 0,
        onDraw = function(vg, _, _, cw, ch)
            local thumbs = state.thumbs or {}
            if #thumbs <= 0 then return end
            local cols, rows = 4, 2
            local tileSize = min(floor((cw - 6) / cols), floor((ch - 4) / rows))
            tileSize = max(44, min(60, tileSize))
            local gw, gh = tileSize * cols, tileSize * rows
            local x0 = floor((cw - gw) * 0.5)
            local y0 = floor((ch - gh) * 0.5)
            state.gridRect = { x0 = x0, y0 = y0, cs = tileSize, cols = cols, rows = rows }

            Draw.RoundRect(vg, x0, y0, gw, gh, 4, nvgRGBA(13, 19, 17, 238))
            local startIdx = ((state.page or 1) - 1) * PAGE_SIZE
            for slot = 0, PAGE_SIZE - 1 do
                local idx = startIdx + slot + 1
                local it = thumbs[idx]
                local gx = slot % cols
                local gy = floor(slot / cols)
                local cx = x0 + gx * tileSize
                local cy = y0 + gy * tileSize
                local isSel = (it ~= nil and idx == state.selIdx)
                if it then
                    nvgBeginPath(vg)
                    nvgRect(vg, cx, cy, tileSize, tileSize)
                    nvgFillColor(vg, isSel and nvgRGBA(44, 52, 38, 232) or nvgRGBA(22, 32, 28, 224))
                    nvgFill(vg)
                    local rgb = it.glowRgb
                    if rgb and nvgRadialGradient and nvgFillPaint then
                        local gr = floor(min(255, (rgb[1] or 0.5) * 255))
                        local gg = floor(min(255, (rgb[2] or 0.7) * 255))
                        local gb = floor(min(255, (rgb[3] or 0.6) * 255))
                        local gp = nvgRadialGradient(vg, cx + tileSize * 0.5, cy + tileSize * 0.5, 2, tileSize * 0.42, nvgRGBA(gr, gg, gb, 92), nvgRGBA(gr, gg, gb, 0))
                        nvgBeginPath(vg)
                        nvgCircle(vg, cx + tileSize * 0.5, cy + tileSize * 0.5, tileSize * 0.42)
                        nvgFillPaint(vg, gp)
                        nvgFill(vg)
                    end
                    drawThumbItem(vg, cx + tileSize * 0.5, cy + tileSize * 0.5, tileSize - 10, it)
                    if it.badge and it.badge ~= "" then
                        local bw = floor(max(18, min(tileSize - 6, Draw.MeasureWidth(vg, it.badge, 9.0, "sans", "normal") + 6)))
                        local bx = cx + tileSize - bw - 3
                        local by = cy + tileSize - 15
                        Draw.RoundRect(vg, bx, by, bw, 12, 3, nvgRGBA(12, 18, 16, 224))
                        Draw.Text(vg, bx + bw * 0.5, by + 6, it.badge, 9.0, C.gold, "c", "m", "sans", "normal")
                    end
                end
            end

            local lineCol = nvgRGBA(223, 193, 134, 72)
            for i = 1, cols - 1 do
                strokeSeg(vg, x0 + i * tileSize + 0.5, y0, x0 + i * tileSize + 0.5, y0 + gh, lineCol, 1.0)
            end
            strokeSeg(vg, x0, y0 + tileSize + 0.5, x0 + gw, y0 + tileSize + 0.5, lineCol, 1.0)
            Draw.RoundRect(vg, x0, y0, gw, gh, 4, nil, nvgRGBA(223, 193, 134, 155), 1.2)

            local selSlot = (state.selIdx or 0) - startIdx - 1
            if state.selIdx and state.selIdx >= 1 and thumbs[state.selIdx] and selSlot >= 0 and selSlot < PAGE_SIZE then
                local sgx, sgy = selSlot % cols, floor(selSlot / cols)
                Draw.RoundRect(vg, x0 + sgx * tileSize + 1, y0 + sgy * tileSize + 1, tileSize - 2, tileSize - 2, 2, nil, nvgRGBA(223, 193, 134, 245), 1.8)
            end
        end,
        onUp = function(x, y)
            local gr = state.gridRect
            if not gr then return end
            local gx = floor((x - gr.x0) / gr.cs)
            local gy = floor((y - gr.y0) / gr.cs)
            if gx >= 0 and gx < gr.cols and gy >= 0 and gy < gr.rows then
                local idx = ((state.page or 1) - 1) * PAGE_SIZE + gy * gr.cols + gx + 1
                local thumbs = state.thumbs or {}
                if thumbs[idx] then
                    state.selIdx = idx
                    refreshUI()
                end
            end
        end,
    }

    prevBtn = Kit.Btn {
        text = "上页", variant = "secondary", width = 64, height = 24, fontSize = 11, paddingHorizontal = 2,
        onClick = function()
            state.page = max(1, (state.page or 1) - 1)
            state.selIdx = (state.page - 1) * PAGE_SIZE + 1
            refreshUI()
        end,
    }
    pageLbl = UI.Label {
        text = "1 / 1",
        fontSize = 11,
        fontFamily = "sans",
        fontWeight = "bold",
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }
    nextBtn = Kit.Btn {
        text = "下页", variant = "secondary", width = 64, height = 24, fontSize = 11, paddingHorizontal = 2,
        onClick = function()
            local totalPages = max(1, ceil(#(state.thumbs or {}) / PAGE_SIZE))
            state.page = min(totalPages, (state.page or 1) + 1)
            state.selIdx = (state.page - 1) * PAGE_SIZE + 1
            refreshUI()
        end,
    }
    pagerRow = UI.Panel {
        width = "100%",
        height = 26,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        paddingHorizontal = 6,
        visible = false,
        children = { prevBtn, pageLbl, nextBtn },
    }

    selNameLbl = UI.Label {
        text = "",
        flexGrow = 1,
        flexShrink = 1,
        height = 20,
        fontSize = 11,
        fontColor = C.paper2,
        whiteSpace = "nowrap",
    }
    estValLbl = UI.Label {
        text = "估价 0元",
        height = 20,
        fontSize = 11.5,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        textAlign = "right",
        whiteSpace = "nowrap",
    }
    detailRow = UI.Panel {
        width = "100%",
        height = 22,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        gap = 8,
        paddingHorizontal = 4,
        children = { selNameLbl, estValLbl },
    }

    local haulBox = UI.Panel {
        width = "100%",
        flexShrink = 0,
        alignItems = "center",
        justifyContent = "center",
        children = { haulCanvas, pagerRow, detailRow, emptyLbl },
    }

    confirmBtn = Kit.Btn {
        id = "mineSummaryConfirmBtn",
        text = "收入工坊",
        variant = "gold",
        width = "100%",
        height = 42,
        flexShrink = 0,
        fontSize = 14,
        onClick = confirmAndClose,
    }

    fxCanvas = Kit.Canvas {
        position = "absolute",
        left = 8,
        right = 8,
        top = 8,
        bottom = 8,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            if not state.open then return end
            local t = state.t or 0
            local cx, cy = cw * 0.5, ch * 0.22
            local rad = max(cw, ch) * 0.72
            local beamCount = 10
            for i = 1, beamCount do
                local a0 = (i / beamCount) * PI * 2 + t * 0.24
                local halfW = 0.08
                nvgBeginPath(vg)
                nvgMoveTo(vg, cx, cy)
                nvgLineTo(vg, cx + cos(a0 - halfW) * rad, cy + sin(a0 - halfW) * rad)
                nvgLineTo(vg, cx + cos(a0 + halfW) * rad, cy + sin(a0 + halfW) * rad)
                nvgClosePath(vg)
                local pulse = 14 + floor(8 * sin(t * 2.4 + i))
                nvgFillColor(vg, nvgRGBA(232, 198, 118, pulse))
                nvgFill(vg)
            end
            for i = 1, 8 do
                local phase = t * (0.9 + (i % 3) * 0.35) + i * 1.15
                local px = cx + cos(phase * 0.7 + i) * (cw * 0.36)
                local py = cy + sin(phase * 0.9 + i * 0.6) * (ch * 0.16)
                local alpha = floor(95 + 75 * (0.5 + 0.5 * sin(phase * 2.2)))
                nvgBeginPath(vg)
                nvgCircle(vg, px, py, 2.2 + (i % 2))
                nvgFillColor(vg, nvgRGBA(246, 224, 152, alpha))
                nvgFill(vg)
            end
        end,
    }

    cardPanel = Kit.SkinPanel {
        skin = "modal",
        width = "92%",
        maxWidth = 388,
        height = 410,
        padding = 14,
        gap = 8,
        pointerEvents = "auto",
        justifyContent = "space-between",
        children = { fxCanvas, heroBox, statsRow, haulBox, confirmBtn },
    }

    local backdrop = UI.Panel {
        position = "absolute",
        left = 0,
        right = 0,
        top = 0,
        bottom = 0,
        backgroundColor = { 8, 12, 10, 178 },
        pointerEvents = "auto",
        onClick = function() end,
    }

    overlay = UI.Panel {
        id = "mineSummaryOverlay",
        position = "absolute",
        left = 0,
        right = 0,
        top = 0,
        bottom = 0,
        zIndex = 96,
        visible = false,
        justifyContent = "center",
        alignItems = "center",
        pointerEvents = "auto",
        children = { backdrop, cardPanel },
    }
    return overlay
end

function M.Open(opts)
    M.EnsureBuilt()
    opts = opts or {}
    state.open = true
    state.t = 0
    state.collapsed = opts.collapsed == true
    state.totalM = tonumber(opts.totalM) or 0
    state.gainM = max(0, tonumber(opts.gainM) or 0)
    state.stratumName = opts.stratumName or (MineData.GetStratum(state.totalM) and MineData.GetStratum(state.totalM).name) or "浅表岩壁"
    state.strikes = floor(tonumber(opts.strikes) or 0)
    state.stoneCnt = floor(tonumber(opts.stoneCnt) or 0)
    state.oreG = floor(tonumber(opts.oreG) or 0)
    state.estValue = floor(tonumber(opts.estValue) or 0)
    state.thumbs = type(opts.thumbs) == "table" and opts.thumbs or {}
    state.page = 1
    state.selIdx = (#state.thumbs > 0) and 1 or 0
    state.onConfirm = opts.onConfirm
    refreshUI()
    if overlay then overlay:SetVisible(true) end
end

function M.Close()
    state.open = false
    state.onConfirm = nil
    if overlay then overlay:SetVisible(false) end
end

function M.IsOpen()
    return state.open == true
end

function M.Update(dt)
    if not state.open then return end
    state.t = (state.t or 0) + (tonumber(dt) or 0)
end

function M.BuildThumbEntry(item)
    if type(item) ~= "table" then return nil end
    if item.kind == "rough" and item.rough then
        local r = item.rough
        Pack.InitRoughShape(r)
        local hasWin = (r.form == "window" or r.form == "bright" or (type(r.preWindows) == "table" and #r.preWindows > 0))
        local b = r.preStripped and "晶" or (hasWin and "窗" or nil)
        return {
            kind = "rough",
            species = r.species,
            sprite = Pack.RoughSprite(r),
            glowRgb = Pack.RoughGlowRgb(r),
            label = Pack.DisplayLabel(r),
            estVal = tonumber(item.estVal) or tonumber(r.ask) or 0,
            badge = b,
        }
    elseif item.kind == "ore" then
        local ot = (item.oreType == "silver") and "silver" or "gold"
        local wg = floor(tonumber(item.weightG) or 0)
        return {
            kind = "ore",
            oreType = ot,
            weightG = wg,
            sprite = (ot == "silver") and "Textures/Metal/ore_silver.png" or "Textures/Metal/ore_gold.png",
            glowRgb = (ot == "silver") and { 0.80, 0.84, 0.90 } or { 0.95, 0.80, 0.28 },
            label = (ot == "silver") and "原生银矿" or "原生金矿",
            estVal = tonumber(item.estVal) or 0,
            badge = (wg > 0) and (tostring(wg) .. "g") or nil,
        }
    elseif item.kind == "curio" or item.kind == "fossil" then
        return {
            kind = item.kind,
            sprite = item.icon,
            glowRgb = (item.kind == "fossil") and { 0.94, 0.74, 0.34 } or { 0.42, 0.92, 0.68 },
            label = item.label or ((item.kind == "fossil") and "远古化石" or "天然奇物"),
            estVal = tonumber(item.estVal) or 0,
            badge = (item.kind == "fossil") and "化" or "奇",
        }
    end
    return nil
end

function M._GetQa()
    return {
        state = state,
        overlay = overlay,
        titleLbl = titleLbl,
        depthHeroLbl = depthHeroLbl,
        subHeroLbl = subHeroLbl,
        selNameLbl = selNameLbl,
        estValLbl = estValLbl,
        confirmBtn = confirmBtn,
        confirm = confirmAndClose,
    }
end

return M
