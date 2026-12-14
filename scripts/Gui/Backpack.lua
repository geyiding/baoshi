-- 极简地下矿洞网格矿囊（大网格占绝对主导 · 全未解带皮毛料 · 拖放整理与满包取舍）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Gfx = require("Core/Gfx")
local Store = require("Core/Store")
local Config = require("Config")
local Pack = require("Core/Pack")
local Audio = require("Core/Audio")

local M = {}
local C = Theme.C

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local overlay = nil
local titleLbl, capLbl, detailLbl
local rotBtn, dropBtn, actBtn, cancelBtn

local state = {
    open = false,
    mode = "cabinet", -- "mine" | "overflow" | "choose" | "cabinet"
    pending = nil,
    selTarget = nil,  -- "pending" | table (item in haul)
    drag = nil,       -- { isPending, item, origGx, origGy, origRot, previewGx, previewGy, previewRot, valid, ptrX, ptrY }
    gridRect = nil,   -- { x0, y0, cs, cols, rows }
    pendRect = nil,   -- { x, y, w, h }
    onPlaced = nil,
    onReject = nil,
    onOpenStone = nil,
    onCabinet = nil,
    onChanged = nil,
}

local function gridDims()
    return Config.BackpackGrid(Store.state)
end

local function closeModal()
    state.open = false
    state.drag = nil
    state.pending = nil
    state.selTarget = nil
    if overlay then overlay:SetVisible(false) end
    if state.prev3d ~= nil then
        Gfx.Set3DActive(state.prev3d)
        state.prev3d = nil
    end
end

local function handleDismiss()
    if state.mode == "overflow" then
        local cb = state.onReject
        closeModal()
        if cb then cb() end
    elseif state.mode == "choose" then
        local cb = state.onCabinet
        closeModal()
        if cb then cb() end
    else
        closeModal()
    end
end

local function notifyChanged()
    if state.onChanged then pcall(state.onChanged) end
end

local function refreshSelectionUI()
    if not overlay then return end
    local haul = Store.state.haul or {}
    local cols, rows = gridDims()
    Pack.EnsurePacked(haul, cols, rows)
    local used = Pack.UsedCells(haul)
    local total = cols * rows

    if state.mode == "overflow" and state.pending then
        Pack.InitRoughShape(state.pending)
        titleLbl:SetText("矿囊将满")
        capLbl:SetText(string.format("%d/%d", used, total))
        capLbl:SetStyle({ fontColor = { 224, 184, 110, 255 } })
    else
        titleLbl:SetText("矿囊")
        capLbl:SetText(string.format("%d/%d", used, total))
        capLbl:SetStyle({ fontColor = { 164, 174, 184, 255 } })
    end

    local sel = state.selTarget == "pending" and state.pending or state.selTarget
    if state.mode == "overflow" and state.pending and not sel then
        sel = state.pending
        state.selTarget = "pending"
    elseif not sel and #haul > 0 then
        sel = haul[1]
        state.selTarget = sel
    end

    if sel then
        Pack.InitRoughShape(sel)
        local cnt = Pack.CellCount(sel.shapeId)
        local tag = (sel == state.pending) and "新料 · " or ""
        detailLbl:SetText(string.format("%s%s · %d格", tag, Pack.DisplayLabel(sel), cnt))
    else
        detailLbl:SetText("矿囊空空")
    end

    local hasGridSel = (state.selTarget ~= nil and state.selTarget ~= "pending")
    local hasPending = (state.mode == "overflow" and state.pending ~= nil)
    rotBtn:SetDisabled(sel == nil)
    dropBtn:SetDisabled(not hasGridSel)

    if state.mode == "overflow" then
        actBtn:SetVisible(true)
        actBtn:SetText("装入")
        local canFit = hasPending and (Pack.FindSpot(haul, cols, rows, state.pending, state.pending.rot or 0) ~= nil)
        actBtn:SetDisabled(not canFit)
        cancelBtn:SetText("放弃")
    elseif state.mode == "mine" then
        actBtn:SetDisabled(true)
        actBtn:SetVisible(false)
        cancelBtn:SetText("继续")
    elseif state.mode == "choose" then
        actBtn:SetVisible(true)
        actBtn:SetText("开石")
        actBtn:SetDisabled(not hasGridSel)
        cancelBtn:SetText("回展柜")
    else
        actBtn:SetVisible(true)
        actBtn:SetText("开石")
        actBtn:SetDisabled(not hasGridSel)
        cancelBtn:SetText("收起")
    end
end

local function tryFinishOverflow(item, gx, gy, rot)
    local haul = Store.state.haul or {}
    Store.state.haul = haul
    local cols, rows = gridDims()
    if Pack.CanPlace(haul, cols, rows, item, gx, gy, rot) then
        item.gx = gx
        item.gy = gy
        item.rot = rot
        haul[#haul + 1] = item
        Store.MarkDirty()
        Audio.Play("pop", 0.9)
        Kit.ShowToast("已收入矿囊")
        local cb = state.onPlaced
        closeModal()
        notifyChanged()
        if cb then cb(item) end
        return true
    end
    return false
end

local function tryRotateSelected()
    ---@type any
    local sel = state.selTarget == "pending" and state.pending or state.selTarget
    if not sel then return end
    Pack.InitRoughShape(sel)
    local curRot = floor(tonumber(sel.rot) or 0) % 4
    local nextRot = (curRot + 1) % 4
    if sel == state.pending then
        sel.rot = nextRot
        Audio.Play("click", 0.6)
        refreshSelectionUI()
        return
    end

    local haul = Store.state.haul or {}
    local cols, rows = gridDims()
    local offsets = {
        { 0, 0 }, { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 },
        { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 }, { -2, 0 }, { 0, -2 },
    }
    for step = 0, 2 do
        local tryRot = (nextRot + step) % 4
        if tryRot ~= curRot then
            for _, off in ipairs(offsets) do
                local nx = (sel.gx or 0) + off[1]
                local ny = (sel.gy or 0) + off[2]
                if Pack.CanPlace(haul, cols, rows, sel, nx, ny, tryRot, sel) then
                    sel.gx, sel.gy, sel.rot = nx, ny, tryRot
                    Store.MarkDirty()
                    Audio.Play("click", 0.65)
                    refreshSelectionUI()
                    notifyChanged()
                    return
                end
            end
        end
    end
    Kit.ShowToast("周围空间不够旋转", true)
end

local function dropSelected()
    local sel = state.selTarget
    if not sel or sel == "pending" then return end
    local haul = Store.state.haul or {}
    for idx, it in ipairs(haul) do
        if it == sel then
            table.remove(haul, idx)
            Store.MarkDirty()
            Audio.Play("drop", 0.7)
            if state.mode == "overflow" and state.pending then
                state.selTarget = "pending"
            else
                state.selTarget = haul[min(idx, #haul)]
            end
            refreshSelectionUI()
            notifyChanged()
            return
        end
    end
end

local function doPrimaryAction()
    local haul = Store.state.haul or {}
    local cols, rows = gridDims()
    if state.mode == "overflow" then
        local pend = state.pending
        if not pend then return end
        local gx, gy, rot = Pack.FindSpot(haul, cols, rows, pend, pend.rot or 0)
        if gx ~= nil then
            tryFinishOverflow(pend, gx, gy, rot)
        else
            Kit.ShowToast("先丢弃或腾出空位", true)
        end
        return
    end
    local sel = state.selTarget
    if not sel or sel == "pending" then return end
    for idx, it in ipairs(haul) do
        if it == sel then
            table.remove(haul, idx)
            Store.MarkDirty()
            local cb = state.onOpenStone
            closeModal()
            notifyChanged()
            if cb then cb(it) end
            return
        end
    end
end

local function strokeSeg(vg, x1, y1, x2, y2, col, width)
    nvgBeginPath(vg)
    nvgMoveTo(vg, x1, y1)
    nvgLineTo(vg, x2, y2)
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, width)
    nvgStroke(vg)
end

-- 绘制多格统一外框（消除内部格线切割，保持选中高亮连续完整）
local function drawUnifiedItem(vg, x0, y0, cs, item, gx, gy, rot, isSelected)
    local cells, bw, bh = Pack.RotateCells(item.shapeId, rot or 0)
    local gap = 3
    local half = gap * 0.5
    local sz = cs - gap
    local has = {}
    for _, c in ipairs(cells) do
        local cx, cy = c[1], c[2]
        has[cx] = has[cx] or {}
        has[cx][cy] = true
    end
    local function occupied(cx, cy)
        return has[cx] and has[cx][cy] == true
    end

    local fillCol = isSelected and nvgRGBA(48, 44, 34, 240) or nvgRGBA(33, 38, 44, 238)
    nvgBeginPath(vg)
    for _, c in ipairs(cells) do
        local cx, cy = c[1], c[2]
        local px = x0 + (gx + cx) * cs + half
        local py = y0 + (gy + cy) * cs + half
        nvgRect(vg, px, py, sz, sz)
        if occupied(cx + 1, cy) then
            nvgRect(vg, px + sz, py, gap, sz)
        end
        if occupied(cx, cy + 1) then
            nvgRect(vg, px, py + sz, sz, gap)
        end
        if occupied(cx + 1, cy) and occupied(cx, cy + 1) and occupied(cx + 1, cy + 1) then
            nvgRect(vg, px + sz, py + sz, gap, gap)
        end
    end
    nvgFillColor(vg, fillCol)
    nvgFill(vg)

    -- 仅沿真实外边界描边（跳过内部邻接边）
    local function traceBoundary(col, strokeW)
        for _, c in ipairs(cells) do
            local cx, cy = c[1], c[2]
            local px = x0 + (gx + cx) * cs + half
            local py = y0 + (gy + cy) * cs + half
            if not occupied(cx, cy - 1) then
                local rx = px + sz + ((occupied(cx + 1, cy) and not occupied(cx + 1, cy - 1)) and gap or 0)
                strokeSeg(vg, px, py, rx, py, col, strokeW)
            end
            if not occupied(cx, cy + 1) then
                local rx = px + sz + ((occupied(cx + 1, cy) and not occupied(cx + 1, cy + 1)) and gap or 0)
                strokeSeg(vg, px, py + sz, rx, py + sz, col, strokeW)
            end
            if not occupied(cx - 1, cy) then
                local by = py + sz + ((occupied(cx, cy + 1) and not occupied(cx - 1, cy + 1)) and gap or 0)
                strokeSeg(vg, px, py, px, by, col, strokeW)
            end
            if not occupied(cx + 1, cy) then
                local by = py + sz + ((occupied(cx, cy + 1) and not occupied(cx + 1, cy + 1)) and gap or 0)
                strokeSeg(vg, px + sz, py, px + sz, by, col, strokeW)
            end
        end
    end

    if isSelected then
        traceBoundary(nvgRGBA(224, 184, 110, 46), 4.5)
        traceBoundary(nvgRGBA(224, 184, 110, 248), 1.7)
    else
        traceBoundary(nvgRGBA(122, 132, 142, 165), 1.1)
    end

    local bx = x0 + (gx + bw * 0.5) * cs
    local by = y0 + (gy + bh * 0.5) * cs
    local drawn = Draw.ImageBox(vg, item.sprite, bx, by, bw * cs - 6, bh * cs - 6, rot or 0, 1.0, nil, 1.04)
    if not drawn then
        Draw.RoundRect(vg, bx - cs * 0.28, by - cs * 0.28, cs * 0.56, cs * 0.56, 6, Theme.Nvg(C.gold, 200))
    end
end

local function makeSlateBtn(text, variant, onClick, flexGrow, width)
    local isPrimary = (variant == "gold")
    local isQuiet = (variant == "quiet")
    local bg = isPrimary and { 212, 168, 94, 248 }
        or (isQuiet and { 0, 0, 0, 0 } or { 36, 42, 48, 245 })
    local bgH = isPrimary and { 228, 184, 108, 255 }
        or (isQuiet and { 42, 48, 56, 120 } or { 48, 56, 64, 255 })
    local bgP = isPrimary and { 184, 142, 76, 255 }
        or (isQuiet and { 32, 38, 44, 160 } or { 28, 33, 38, 255 })
    local bc = isPrimary and { 236, 204, 144, 210 }
        or (isQuiet and { 0, 0, 0, 0 } or { 112, 122, 132, 105 })
    local tc = isPrimary and { 22, 18, 12, 255 }
        or (isQuiet and { 174, 182, 190, 255 } or { 226, 224, 218, 255 })
    return UI.Button {
        text = text,
        width = width,
        flexGrow = flexGrow,
        flexBasis = flexGrow and 0 or nil,
        height = 34,
        paddingHorizontal = isQuiet and 4 or 3,
        fontSize = isPrimary and 12.5 or 12,
        fontFamily = Theme.Family(text, "sans"),
        fontWeight = isPrimary and "bold" or "normal",
        whiteSpace = "nowrap",
        borderRadius = 7,
        borderWidth = isQuiet and 0 or 1,
        borderColor = bc,
        backgroundColor = bg,
        hoverBackgroundColor = bgH,
        pressedBackgroundColor = bgP,
        disabledBackgroundColor = { 28, 32, 36, 185 },
        disabledTextColor = { 96, 104, 112, 200 },
        textColor = tc,
        onClick = function()
            Audio.Play("click")
            if onClick then onClick() end
        end,
    }
end

function M.EnsureBuilt()
    if overlay then return overlay end

    titleLbl = UI.Label {
        text = "矿囊",
        fontSize = 15,
        fontFamily = Theme.Family("矿囊", "sans"),
        fontWeight = "bold",
        fontColor = { 236, 232, 224, 255 },
        whiteSpace = "nowrap",
    }
    capLbl = UI.Label {
        text = "0/16",
        fontSize = 13.5,
        fontFamily = Theme.Family("0/16", "sans"),
        fontColor = { 164, 174, 184, 255 },
        whiteSpace = "nowrap",
    }
    local closeBtn = UI.Button {
        text = "×",
        width = 28,
        height = 28,
        borderRadius = 14,
        borderWidth = 1,
        borderColor = { 118, 128, 138, 95 },
        backgroundColor = { 34, 40, 46, 240 },
        hoverBackgroundColor = { 50, 58, 66, 250 },
        pressedBackgroundColor = { 26, 30, 35, 250 },
        textColor = { 206, 212, 218, 255 },
        fontSize = 15,
        paddingHorizontal = 0,
        onClick = function()
            Audio.Play("click")
            handleDismiss()
        end,
    }

    local headerBar = UI.Panel {
        width = "100%",
        height = 40,
        flexShrink = 0,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        paddingHorizontal = 12,
        backgroundColor = { 22, 26, 30, 244 },
        borderRadius = 9,
        borderWidth = 1,
        borderColor = { 120, 130, 140, 82 },
        children = {
            UI.Panel {
                flexDirection = "row",
                alignItems = "center",
                gap = 8,
                children = { titleLbl, capLbl },
            },
            closeBtn,
        },
    }

    detailLbl = UI.Label {
        text = "矿囊空空",
        fontSize = 13,
        fontFamily = Theme.Family("矿囊空空", "sans"),
        fontWeight = "bold",
        fontColor = { 234, 230, 222, 255 },
        whiteSpace = "nowrap",
    }

    rotBtn = makeSlateBtn("旋转", "slate", tryRotateSelected, 1)
    dropBtn = makeSlateBtn("丢弃", "slate", dropSelected, 1)
    actBtn = makeSlateBtn("装入", "gold", doPrimaryAction, 1.05)
    cancelBtn = makeSlateBtn("放弃", "quiet", handleDismiss, nil, 54)

    local dockControls = UI.Panel {
        position = "absolute",
        left = 104,
        right = 10,
        bottom = 8,
        height = 76,
        justifyContent = "space-between",
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = "100%",
                height = 28,
                overflow = "hidden",
                justifyContent = "center",
                children = { detailLbl },
            },
            UI.Panel {
                width = "100%",
                height = 36,
                flexDirection = "row",
                alignItems = "center",
                gap = 5,
                children = { rotBtn, dropBtn, actBtn, cancelBtn },
            },
        },
    }

    local mainBody = UI.Panel {
        width = "100%",
        height = 442,
        flexShrink = 0,
        position = "relative",
        pointerEvents = "auto",
        children = {
            Kit.Canvas {
                onDraw = function(vg, _, _, w, h)
                    local haul = Store.state.haul or {}
                    local cols, rows = gridDims()
                    Pack.EnsurePacked(haul, cols, rows)

                    local dockH = 92
                    local gapY = 10
                    local gridBoxH = h - dockH - gapY
                    local dockY = gridBoxH + gapY

                    -- 1. 主体大网格区（占 ~70% 版面）
                    Draw.RoundRect(vg, 0, 0, w, gridBoxH, 10, nvgRGBA(18, 22, 26, 244), nvgRGBA(120, 130, 140, 82), 1)
                    local cs = min(floor((w - 18) / cols), floor((gridBoxH - 18) / rows))
                    cs = max(36, min(80, cs))
                    local gw = cs * cols
                    local gh = cs * rows
                    local x0 = floor((w - gw) * 0.5)
                    local y0 = floor((gridBoxH - gh) * 0.5)
                    state.gridRect = { x0 = x0, y0 = y0, cs = cs, cols = cols, rows = rows }

                    for gy = 0, rows - 1 do
                        for gx = 0, cols - 1 do
                            local cx = x0 + gx * cs + 1.5
                            local cy = y0 + gy * cs + 1.5
                            Draw.RoundRect(vg, cx, cy, cs - 3, cs - 3, 4, nvgRGBA(24, 29, 34, 236), nvgRGBA(74, 82, 90, 92), 1)
                        end
                    end

                    -- 未选中先画，选中的后画以保证金边不被压住
                    for _, it in ipairs(haul) do
                        if it.gx ~= nil and it.gy ~= nil and it ~= state.selTarget and not (state.drag and state.drag.item == it) then
                            drawUnifiedItem(vg, x0, y0, cs, it, it.gx, it.gy, it.rot or 0, false)
                        end
                    end
                    for _, it in ipairs(haul) do
                        if it.gx ~= nil and it.gy ~= nil and it == state.selTarget and not (state.drag and state.drag.item == it) then
                            drawUnifiedItem(vg, x0, y0, cs, it, it.gx, it.gy, it.rot or 0, true)
                        end
                    end

                    -- 2. 底部紧凑控制栏（左图位 + 点阵，右标题与单排按钮由 dockControls 承载）
                    Draw.RoundRect(vg, 0, dockY, w, dockH, 10, nvgRGBA(22, 26, 30, 244), nvgRGBA(120, 130, 140, 82), 1)
                    local sx, sy, sw, sh = 8, dockY + 8, 88, dockH - 16
                    local pSel = (state.selTarget == "pending")
                    Draw.RoundRect(
                        vg, sx, sy, sw, sh, 8,
                        nvgRGBA(28, 33, 38, 240),
                        pSel and nvgRGBA(224, 184, 110, 235) or nvgRGBA(92, 102, 112, 95),
                        pSel and 1.5 or 1.0
                    )

                    local pItem = nil
                    if state.mode == "overflow" and state.pending then
                        pItem = state.pending
                        state.pendRect = { x = sx, y = sy, w = sw, h = sh }
                    else
                        state.pendRect = nil
                        if type(state.selTarget) == "table" then
                            pItem = state.selTarget
                        elseif #haul > 0 then
                            pItem = haul[1]
                        end
                    end

                    if pItem then
                        Pack.InitRoughShape(pItem)
                        Draw.ImageBox(vg, pItem.sprite, sx + 32, sy + sh * 0.5, 52, 60, pItem.rot or 0, 1.0, nil, 1.02)
                        local cells, bw, bh = Pack.RotateCells(pItem.shapeId, pItem.rot or 0)
                        local step = min(7, floor(22 / max(1, bw)), floor(34 / max(1, bh)))
                        local dotR = max(1.7, step * 0.34)
                        local mx0 = sx + 71 - (bw * step) * 0.5
                        local my0 = sy + (sh - bh * step) * 0.5
                        for _, c in ipairs(cells) do
                            nvgBeginPath(vg)
                            nvgCircle(vg, mx0 + (c[1] + 0.5) * step, my0 + (c[2] + 0.5) * step, dotR)
                            nvgFillColor(vg, nvgRGBA(218, 178, 108, 225))
                            nvgFill(vg)
                        end
                    end

                    -- 3. 拖拽实时落位预览与随手跟图
                    local dg = state.drag
                    if dg then
                        if dg.previewGx ~= nil and dg.previewGy ~= nil then
                            local cells = Pack.RotateCells(dg.item.shapeId, dg.previewRot or 0)
                            local fc = dg.valid and nvgRGBA(64, 152, 92, 138) or nvgRGBA(175, 54, 48, 148)
                            local sc = dg.valid and nvgRGBA(130, 232, 160, 230) or nvgRGBA(240, 110, 100, 230)
                            for _, c in ipairs(cells) do
                                local px = x0 + (dg.previewGx + c[1]) * cs + 2
                                local py = y0 + (dg.previewGy + c[2]) * cs + 2
                                if dg.previewGx + c[1] >= 0 and dg.previewGx + c[1] < cols and dg.previewGy + c[2] >= 0 and dg.previewGy + c[2] < rows then
                                    Draw.RoundRect(vg, px, py, cs - 4, cs - 4, 4, fc, sc, 1.5)
                                end
                            end
                        end
                        local _, bw, bh = Pack.RotateCells(dg.item.shapeId, dg.previewRot or 0)
                        Draw.ImageBox(vg, dg.item.sprite, dg.ptrX, dg.ptrY - 12, bw * cs * 0.92, bh * cs * 0.92, dg.previewRot or 0, 0.92)
                    end
                end,
                onDown = function(x, y)
                    local gr = state.gridRect
                    if not gr then return end
                    local haul = Store.state.haul or {}
                    local cols, rows = gr.cols, gr.rows

                    local pr = state.pendRect
                    if pr and x >= pr.x and x <= pr.x + pr.w and y >= pr.y and y <= pr.y + pr.h and state.pending then
                        state.selTarget = "pending"
                        state.drag = {
                            isPending = true,
                            item = state.pending,
                            origRot = state.pending.rot or 0,
                            previewRot = state.pending.rot or 0,
                            ptrX = x,
                            ptrY = y,
                            startX = x,
                            startY = y,
                            moved = false,
                        }
                        refreshSelectionUI()
                        return
                    end

                    local gx = floor((x - gr.x0) / gr.cs)
                    local gy = floor((y - gr.y0) / gr.cs)
                    if gx >= 0 and gx < cols and gy >= 0 and gy < rows then
                        local hit = Pack.ItemAtCell(haul, gx, gy)
                        if hit then
                            state.selTarget = hit
                            state.drag = {
                                isPending = false,
                                item = hit,
                                origGx = hit.gx,
                                origGy = hit.gy,
                                origRot = hit.rot or 0,
                                previewGx = hit.gx,
                                previewGy = hit.gy,
                                previewRot = hit.rot or 0,
                                valid = true,
                                ptrX = x,
                                ptrY = y,
                                startX = x,
                                startY = y,
                                grabOx = gx - hit.gx,
                                grabOy = gy - hit.gy,
                                moved = false,
                            }
                            refreshSelectionUI()
                        elseif state.mode == "overflow" and state.pending then
                            local pend = state.pending
                            if tryFinishOverflow(pend, gx, gy, pend.rot or 0) then
                                return
                            end
                            local _, bw, bh = Pack.RotateCells(pend.shapeId, pend.rot or 0)
                            local tx = max(0, min(cols - bw, gx))
                            local ty = max(0, min(rows - bh, gy))
                            tryFinishOverflow(pend, tx, ty, pend.rot or 0)
                        end
                    end
                end,
                onMove = function(x, y)
                    local dg = state.drag
                    local gr = state.gridRect
                    if not dg or not gr then return end
                    dg.ptrX, dg.ptrY = x, y
                    if sqrt((x - dg.startX) ^ 2 + (y - dg.startY) ^ 2) > 6 then
                        dg.moved = true
                    end
                    local _, bw, bh = Pack.RotateCells(dg.item.shapeId, dg.previewRot or 0)
                    local gx = floor((x - gr.x0) / gr.cs - (dg.grabOx or (bw * 0.5 - 0.5)) + 0.5)
                    local gy = floor((y - gr.y0 - 12) / gr.cs - (dg.grabOy or (bh * 0.5 - 0.5)) + 0.5)
                    dg.previewGx = gx
                    dg.previewGy = gy
                    local haul = Store.state.haul or {}
                    dg.valid = Pack.CanPlace(haul, gr.cols, gr.rows, dg.item, gx, gy, dg.previewRot, dg.isPending and nil or dg.item)
                end,
                onUp = function()
                    local dg = state.drag
                    state.drag = nil
                    if not dg or not dg.moved then return end
                    local gr = state.gridRect
                    if not gr then return end
                    if dg.isPending then
                        if dg.previewGx ~= nil and dg.valid then
                            tryFinishOverflow(dg.item, dg.previewGx, dg.previewGy, dg.previewRot)
                        end
                    else
                        if dg.previewGx ~= nil and dg.valid then
                            dg.item.gx = dg.previewGx
                            dg.item.gy = dg.previewGy
                            dg.item.rot = dg.previewRot
                            Store.MarkDirty()
                            Audio.Play("click", 0.6)
                            refreshSelectionUI()
                            notifyChanged()
                        end
                    end
                end,
            },
            dockControls,
        },
    }

    overlay = UI.Panel {
        id = "backpackOverlay",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 6, 8, 10, 224 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 80,
        pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "94%",
                maxWidth = 410,
                gap = 8,
                children = { headerBar, mainBody },
            },
        },
    }
    return overlay
end

function M.Open(opts)
    opts = opts or {}
    M.EnsureBuilt()
    if state.prev3d == nil then
        state.prev3d = Gfx.Is3DActive()
    end
    Gfx.Set3DActive(false)
    state.open = true
    state.mode = opts.mode or "cabinet"
    state.pending = opts.pending
    state.onPlaced = opts.onPlaced
    state.onReject = opts.onReject
    state.onOpenStone = opts.onOpenStone
    state.onCabinet = opts.onCabinet
    state.onChanged = opts.onChanged

    local cols, rows = gridDims()
    Pack.EnsurePacked(Store.state.haul or {}, cols, rows)
    if state.mode == "overflow" and state.pending then
        state.selTarget = "pending"
    else
        local haul = Store.state.haul or {}
        state.selTarget = haul[1]
    end
    refreshSelectionUI()
    overlay:SetVisible(true)
end

function M.Close()
    closeModal()
end

function M.IsOpen()
    return state.open
end

return M
