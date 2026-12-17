-- 地下矿洞极简网格矿囊（Excel 单线共享格 · 无标题计数 · 宣纸详情带 · 1kg 碎矿叠放 · 零旋转按钮）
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
local dropBtn, actBtn, cancelBtn

local state = {
    open = false,
    mode = "cabinet", -- "mine" | "overflow" | "choose" | "cabinet" | "prep"
    pending = nil,
    selTarget = nil,
    detailText = "矿囊空空",
    clueText = "",
    clueColor = { 96, 84, 68, 255 },
    drag = nil,
    bgDown = nil,
    gridRect = nil,
    pendRect = nil,
    prev3d = nil,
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
        if sel.kind == "ore" then
            state.detailText = string.format("%s%s · %s", tag, Pack.DisplayLabel(sel), Pack.FormatWeight(Pack.OreWeightG(sel)))
        elseif sel.kind == "curio" then
            state.detailText = tag .. Pack.DisplayLabel(sel)
        else
            local stk = Pack.ItemCount(sel)
            local stkTxt = stk > 1 and (" ×" .. floor(stk)) or ""
            state.detailText = string.format("%s%s · %d格%s", tag, Pack.DisplayLabel(sel), floor(cnt), stkTxt)
        end
        state.clueText = Pack.ClueLine(sel)
        state.clueColor = { 96, 84, 68, 255 }
    else
        state.detailText = "矿囊空空"
        state.clueText = "敲击矿脉凿开周围岩石拾取"
        state.clueColor = { 122, 110, 92, 255 }
    end

    local hasGridSel = (state.selTarget ~= nil and state.selTarget ~= "pending")
    local hasPending = (state.mode == "overflow" and state.pending ~= nil)
    dropBtn:SetDisabled(not hasGridSel)

    if state.mode == "overflow" then
        actBtn:SetVisible(true)
        actBtn:SetText("装入")
        local canFit = hasPending and (Pack.FindSpot(haul, cols, rows, state.pending, 0) ~= nil)
        actBtn:SetDisabled(not canFit)
        cancelBtn:SetText("放弃")
        cancelBtn:SetActive(false, "ink", false)
    elseif state.mode == "mine" or state.mode == "prep" then
        actBtn:SetDisabled(true)
        actBtn:SetVisible(false)
        cancelBtn:SetText(state.mode == "prep" and "收起" or "继续")
        cancelBtn:SetActive(true, "jade", false)
    elseif state.mode == "choose" then
        actBtn:SetVisible(true)
        local actDisabled = (not hasGridSel) or (state.selTarget and state.selTarget.kind == "curio")
        actBtn:SetText((hasGridSel and state.selTarget.kind == "ore") and "去提纯" or "开石")
        actBtn:SetDisabled(actDisabled)
        cancelBtn:SetText("回展柜")
        cancelBtn:SetActive(false, "ink", false)
    else
        actBtn:SetVisible(true)
        local actDisabled = (not hasGridSel) or (state.selTarget and state.selTarget.kind == "curio")
        actBtn:SetText((hasGridSel and state.selTarget.kind == "ore") and "去提纯" or "开石")
        actBtn:SetDisabled(actDisabled)
        cancelBtn:SetText("收起")
        cancelBtn:SetActive(false, "ink", false)
    end
end

local function tryFinishOverflow(item, gx, gy)
    local haul = Store.state.haul or {}
    Store.state.haul = haul
    local cols, rows = gridDims()
    if Pack.CanPlace(haul, cols, rows, item, gx, gy, 0) then
        item.gx = gx
        item.gy = gy
        item.rot = 0
        haul[#haul + 1] = item
        Store.MarkDirty()
        Audio.Play("pop", 0.9)
        local cb = state.onPlaced
        closeModal()
        notifyChanged()
        if cb then cb(item) end
        return true
    end
    return false
end

local function dropSelected()
    local sel = state.selTarget
    if not sel or sel == "pending" then return end
    local haul = Store.state.haul or {}
    for idx, it in ipairs(haul) do
        if it == sel then
            if type(it.stack) == "table" and #it.stack > 0 then
                table.remove(it.stack)
                if #it.stack == 0 then it.stack = nil end
            else
                table.remove(haul, idx)
                if state.mode == "overflow" and state.pending then
                    state.selTarget = "pending"
                else
                    state.selTarget = haul[min(idx, #haul)]
                end
            end
            Store.MarkDirty()
            Audio.Play("drop", 0.7)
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
        local gx, gy = Pack.FindSpot(haul, cols, rows, pend, 0)
        if gx ~= nil then
            tryFinishOverflow(pend, gx, gy)
        else
            Kit.ShowToast("先丢弃或腾出空位", true)
        end
        return
    end
    local sel = state.selTarget
    if not sel or sel == "pending" or sel.kind == "curio" then return end
    for idx, it in ipairs(haul) do
        if it == sel then
            local target = it
            if type(it.stack) == "table" and #it.stack > 0 then
                target = table.remove(it.stack)
                if #it.stack == 0 then it.stack = nil end
            else
                table.remove(haul, idx)
            end
            Store.MarkDirty()
            local cb = state.onOpenStone
            closeModal()
            notifyChanged()
            if cb then cb(target) end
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

-- 绘制占格底色层与主图（Excel 单线共享分隔，不穿线、零格内多余字）
local function drawItemFill(vg, x0, y0, cs, item, gx, gy, isSelected)
    local cells = Pack.RotateCells(item.shapeId, 0)
    local has = {}
    for _, c in ipairs(cells) do
        local cx, cy = c[1], c[2]
        has[cx] = has[cx] or {}
        has[cx][cy] = true
    end
    local function occupied(cx, cy)
        return has[cx] and has[cx][cy] == true
    end
    local fillCol = isSelected and nvgRGBA(46, 56, 42, 255) or nvgRGBA(22, 34, 31, 255)
    for _, c in ipairs(cells) do
        local cx, cy = c[1], c[2]
        local rx = x0 + (gx + cx) * cs
        local ry = y0 + (gy + cy) * cs
        local rw = occupied(cx + 1, cy) and (cs + 1.0) or cs
        local rh = occupied(cx, cy + 1) and (cs + 1.0) or cs
        nvgBeginPath(vg)
        nvgRect(vg, rx, ry, rw, rh)
        nvgFillColor(vg, fillCol)
        nvgFill(vg)
    end
end

local function drawItemSprite(vg, x0, y0, cs, item, gx, gy)
    local _, bw, bh = Pack.RotateCells(item.shapeId, 0)
    local bx = x0 + (gx + bw * 0.5) * cs
    local by = y0 + (gy + bh * 0.5) * cs
    local drawn = Draw.ImageBox(vg, item.sprite, bx, by, bw * cs - 8, bh * cs - 8, 0, 1.0, nil, 1.04)
    if not drawn then
        Draw.RoundRect(vg, bx - cs * 0.28, by - cs * 0.28, cs * 0.56, cs * 0.56, 6, Theme.Nvg(C.gold, 200))
    end
    if item.kind == "ore" then
        local wTxt = Pack.FormatWeight(Pack.OreWeightG(item))
        local bw0 = max(24, min(cs - 6, floor(Draw.MeasureWidth(vg, wTxt, 9.5, "sans", "normal") + 8)))
        local rx = x0 + (gx + bw) * cs - bw0 - 3
        local ry = y0 + (gy + bh) * cs - 16
        Draw.RoundRect(vg, rx, ry, bw0, 13, 3, nvgRGBA(12, 18, 16, 224))
        local tCol = (item.oreType == "silver") and { 216, 232, 248, 255 } or C.gold
        Draw.Text(vg, rx + bw0 * 0.5, ry + 6.5, wTxt, 9.5, tCol, "c", "m", "sans", "normal")
    else
        local stk = Pack.ItemCount(item)
        if stk > 1 then
            local rx = x0 + (gx + bw) * cs - 22
            local ry = y0 + (gy + bh) * cs - 16
            Draw.RoundRect(vg, rx, ry, 20, 13, 3, nvgRGBA(12, 18, 16, 224))
            Draw.Text(vg, rx + 10, ry + 6.5, "×" .. tostring(stk), 9.5, C.gold, "c", "m", "sans", "normal")
        end
    end
end

local function drawSelectedOutline(vg, x0, y0, cs, item, gx, gy)
    local cells = Pack.RotateCells(item.shapeId, 0)
    local has = {}
    for _, c in ipairs(cells) do
        local cx, cy = c[1], c[2]
        has[cx] = has[cx] or {}
        has[cx][cy] = true
    end
    local function occupied(cx, cy)
        return has[cx] and has[cx][cy] == true
    end
    local function trace(col, strokeW)
        for _, c in ipairs(cells) do
            local cx, cy = c[1], c[2]
            local px = x0 + (gx + cx) * cs + 0.5
            local py = y0 + (gy + cy) * cs + 0.5
            local sz = cs - 1.0
            if not occupied(cx, cy - 1) then strokeSeg(vg, px, py, px + sz, py, col, strokeW) end
            if not occupied(cx, cy + 1) then strokeSeg(vg, px, py + sz, px + sz, py + sz, col, strokeW) end
            if not occupied(cx - 1, cy) then strokeSeg(vg, px, py, px, py + sz, col, strokeW) end
            if not occupied(cx + 1, cy) then strokeSeg(vg, px + sz, py, px + sz, py + sz, col, strokeW) end
        end
    end
    trace(nvgRGBA(223, 193, 134, 48), 4.0)
    trace(nvgRGBA(223, 193, 134, 245), 1.8)
end

local function makeActionBtn(text, variant, onClick, flexGrow, width)
    local kv = (variant == "gold" or variant == "jade") and variant or "secondary"
    return Kit.Btn {
        text = text,
        variant = kv,
        width = width and max(62, width) or nil,
        flexGrow = flexGrow,
        flexBasis = flexGrow and 0 or nil,
        height = 36,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = onClick,
    }
end

function M.EnsureBuilt()
    if overlay then return overlay end

    local closeBtn = Kit.Btn {
        text = "×",
        variant = "secondary",
        width = 32,
        height = 32,
        fontSize = 15,
        paddingHorizontal = 0,
        onClick = handleDismiss,
    }

    dropBtn = makeActionBtn("丢弃", "secondary", dropSelected, 1)
    actBtn = makeActionBtn("装入", "gold", doPrimaryAction, 1)
    cancelBtn = makeActionBtn("继续", "jade", handleDismiss, 1)

    local pad = 12
    local dockH = 104
    local dockControls = UI.Panel {
        position = "absolute",
        left = pad + 88,
        right = pad + 12,
        bottom = pad + 10,
        height = 36,
        flexDirection = "row",
        alignItems = "center",
        gap = 8,
        pointerEvents = "box-none",
        children = { dropBtn, actBtn, cancelBtn },
    }

    local mainBody = UI.Panel {
        width = "100%",
        height = 468,
        flexShrink = 0,
        position = "relative",
        pointerEvents = "auto",
        children = {
            Kit.Canvas {
                onDraw = function(vg, _, _, w, h)
                    local haul = Store.state.haul or {}
                    local cols, rows = gridDims()
                    Pack.EnsurePacked(haul, cols, rows)

                    local dockY = h - pad - dockH
                    local gridAreaW = w - pad * 2
                    local gridAreaH = dockY - pad - 10

                    -- 1. 外层极简翡翠镶金匣体
                    Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 0, 0, w, h, { dstX = 16, dstY = 16, srcX = 46, srcY = 46 }, 0.99)
                    local cs = min(floor(gridAreaW / cols), floor(gridAreaH / rows))
                    cs = max(38, min(86, cs))
                    local gw = cs * cols
                    local gh = cs * rows
                    local x0 = floor((w - gw) * 0.5)
                    local y0 = floor(pad + (gridAreaH - gh) * 0.5)
                    state.gridRect = { x0 = x0, y0 = y0, cs = cs, cols = cols, rows = rows }

                    local isDragging = (state.drag ~= nil and state.drag.moved == true)
                    -- Excel 极简纯平底面（无独立小格边距/圆角）
                    nvgBeginPath(vg)
                    nvgRect(vg, x0, y0, gw, gh)
                    nvgFillColor(vg, nvgRGBA(16, 26, 24, 246))
                    nvgFill(vg)

                    local owner = {}
                    for gx = 0, cols - 1 do owner[gx] = {} end
                    for _, it in ipairs(haul) do
                        if it.gx ~= nil and it.gy ~= nil and not (isDragging and state.drag.item == it) then
                            local cells = Pack.RotateCells(it.shapeId, 0)
                            for _, c in ipairs(cells) do
                                local px, py = it.gx + c[1], it.gy + c[2]
                                if px >= 0 and px < cols and py >= 0 and py < rows then
                                    owner[px][py] = it
                                end
                            end
                        end
                    end

                    -- 2. 占格底色层
                    for _, it in ipairs(haul) do
                        if it.gx ~= nil and it.gy ~= nil and not (isDragging and state.drag.item == it) then
                            drawItemFill(vg, x0, y0, cs, it, it.gx, it.gy, it == state.selTarget)
                        end
                    end

                    -- 3. Excel 严格单线共享分隔：两格中间严格仅 1 条 1px 细金线，大块内部不穿线
                    local lineCol = nvgRGBA(223, 193, 134, 68)
                    for gx = 1, cols - 1 do
                        local lx = x0 + gx * cs + 0.5
                        for gy = 0, rows - 1 do
                            local a, b = owner[gx - 1][gy], owner[gx][gy]
                            if a == nil or a ~= b then
                                strokeSeg(vg, lx, y0 + gy * cs, lx, y0 + (gy + 1) * cs, lineCol, 1.0)
                            end
                        end
                    end
                    for gy = 1, rows - 1 do
                        local ly = y0 + gy * cs + 0.5
                        for gx = 0, cols - 1 do
                            local a, b = owner[gx][gy - 1], owner[gx][gy]
                            if a == nil or a ~= b then
                                strokeSeg(vg, x0 + gx * cs, ly, x0 + (gx + 1) * cs, ly, lineCol, 1.0)
                            end
                        end
                    end

                    -- 网格单细外框（仅四条直线）
                    local borderCol = nvgRGBA(223, 193, 134, 130)
                    strokeSeg(vg, x0, y0 + 0.5, x0 + gw, y0 + 0.5, borderCol, 1.1)
                    strokeSeg(vg, x0, y0 + gh - 0.5, x0 + gw, y0 + gh - 0.5, borderCol, 1.1)
                    strokeSeg(vg, x0 + 0.5, y0, x0 + 0.5, y0 + gh, borderCol, 1.1)
                    strokeSeg(vg, x0 + gw - 0.5, y0, x0 + gw - 0.5, y0 + gh, borderCol, 1.1)

                    -- 4. 格内大图标层
                    for _, it in ipairs(haul) do
                        if it.gx ~= nil and it.gy ~= nil and not (isDragging and state.drag.item == it) then
                            drawItemSprite(vg, x0, y0, cs, it, it.gx, it.gy)
                        end
                    end

                    -- 5. 选中高亮轮廓
                    for _, it in ipairs(haul) do
                        if it == state.selTarget and it.gx ~= nil and it.gy ~= nil and not (isDragging and state.drag.item == it) then
                            drawSelectedOutline(vg, x0, y0, cs, it, it.gx, it.gy)
                        end
                    end

                    -- 6. 无缝嵌入宣纸详情底条（左侧无框大图，右侧文字与双按钮）
                    Draw.NineSlice(vg, "Textures/UI/card_order_ivory.png", pad, dockY, w - pad * 2, dockH, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 1.0)
                    local pItem = nil
                    if state.mode == "overflow" and state.pending then
                        pItem = state.pending
                        state.pendRect = { x = pad + 8, y = dockY + 8, w = 72, h = dockH - 16 }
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
                        Draw.ImageBox(vg, pItem.sprite, pad + 44, dockY + dockH * 0.5, 68, 68, 0, 1.0, nil, 1.04)
                    end
                    local textX = pad + 88
                    local textMaxW = max(80, w - pad - 12 - textX)
                    Draw.TextFit(vg, textX, dockY + 20, state.detailText or "矿囊空空", textMaxW, 13.5, C.ink, "l", "m", "serif", "normal", 0.62)
                    Draw.TextFit(vg, textX, dockY + 39, state.clueText or "", textMaxW, 11, state.clueColor or { 96, 84, 68, 255 }, "l", "m", "sans", "normal", 0.68)

                    -- 7. 拖拽实时预览
                    local dg = state.drag
                    if dg and dg.moved then
                        if dg.previewGx ~= nil and dg.previewGy ~= nil then
                            local cells = Pack.RotateCells(dg.item.shapeId, 0)
                            local fc = dg.valid and nvgRGBA(66, 196, 138, 125) or nvgRGBA(196, 62, 52, 135)
                            for _, c in ipairs(cells) do
                                local px = x0 + (dg.previewGx + c[1]) * cs + 1
                                local py = y0 + (dg.previewGy + c[2]) * cs + 1
                                if dg.previewGx + c[1] >= 0 and dg.previewGx + c[1] < cols and dg.previewGy + c[2] >= 0 and dg.previewGy + c[2] < rows then
                                    Draw.RoundRect(vg, px, py, cs - 2, cs - 2, 2, fc)
                                end
                            end
                        end
                        local _, bw, bh = Pack.RotateCells(dg.item.shapeId, 0)
                        Draw.ImageBox(vg, dg.item.sprite, dg.ptrX, dg.ptrY - 12, bw * cs * 0.92, bh * cs * 0.92, 0, 0.92)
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
                            Audio.Play("click", 0.45)
                            state.drag = {
                                isPending = false,
                                item = hit,
                                origGx = hit.gx,
                                origGy = hit.gy,
                                previewGx = hit.gx,
                                previewGy = hit.gy,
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
                            if tryFinishOverflow(pend, gx, gy) then
                                return
                            end
                            local _, bw, bh = Pack.RotateCells(pend.shapeId, 0)
                            local tx = max(0, min(cols - bw, gx))
                            local ty = max(0, min(rows - bh, gy))
                            tryFinishOverflow(pend, tx, ty)
                        end
                    end
                end,
                onMove = function(x, y)
                    local dg = state.drag
                    local gr = state.gridRect
                    if not dg or not gr then return end
                    dg.ptrX, dg.ptrY = x, y
                    if not dg.moved then
                        if sqrt((x - dg.startX) ^ 2 + (y - dg.startY) ^ 2) < 14 then
                            return
                        end
                        dg.moved = true
                    end
                    local _, bw, bh = Pack.RotateCells(dg.item.shapeId, 0)
                    local gx = floor((x - gr.x0) / gr.cs - (dg.grabOx or (bw * 0.5 - 0.5)) + 0.5)
                    local gy = floor((y - gr.y0 - 12) / gr.cs - (dg.grabOy or (bh * 0.5 - 0.5)) + 0.5)
                    dg.previewGx = gx
                    dg.previewGy = gy
                    local haul = Store.state.haul or {}
                    local target = (gx >= 0 and gx < gr.cols and gy >= 0 and gy < gr.rows) and Pack.ItemAtCell(haul, gx, gy) or nil
                    if (not dg.isPending)
                        and dg.item.kind == "ore" and dg.item.shapeId == "s1x1"
                        and target and target ~= dg.item and target.kind == "ore" and target.shapeId == "s1x1"
                        and target.oreType == dg.item.oreType
                        and Pack.OreWeightG(target) < Pack.ORE_STACK_MAX_G
                        and Pack.OreWeightG(dg.item) <= Pack.ORE_STACK_MAX_G
                    then
                        dg.valid = true
                        dg.mergeTarget = target
                    else
                        dg.mergeTarget = nil
                        dg.valid = Pack.CanPlace(haul, gr.cols, gr.rows, dg.item, gx, gy, 0, dg.isPending and nil or dg.item)
                    end
                end,
                onUp = function()
                    local dg = state.drag
                    state.drag = nil
                    if not dg or not dg.moved then return end
                    local gr = state.gridRect
                    if not gr then return end
                    if dg.isPending then
                        if dg.previewGx ~= nil and dg.valid then
                            tryFinishOverflow(dg.item, dg.previewGx, dg.previewGy)
                        end
                    elseif dg.mergeTarget and dg.valid then
                        local haul = Store.state.haul or {}
                        local src, dst = dg.item, dg.mergeTarget
                        local srcG = Pack.OreWeightG(src)
                        local dstG = Pack.OreWeightG(dst)
                        local addG = min(srcG, Pack.ORE_STACK_MAX_G - dstG)
                        if addG > 0 then
                            local newG = dstG + addG
                            dst.purity = floor((((tonumber(dst.purity) or 0.5) * dstG + (tonumber(src.purity) or 0.5) * addG) / newG) * 100 + 0.5) / 100
                            dst.weightG = newG
                            dst.mass = floor(newG / 10 + 0.5) / 100
                            local rem = srcG - addG
                            if rem <= 0 then
                                for idx, it in ipairs(haul) do
                                    if it == src then table.remove(haul, idx); break end
                                end
                                state.selTarget = dst
                            else
                                src.weightG = rem
                                src.mass = floor(rem / 10 + 0.5) / 100
                            end
                            Store.MarkDirty()
                            Audio.Play("click", 0.65)
                            refreshSelectionUI()
                            notifyChanged()
                        end
                    else
                        if dg.previewGx ~= nil and dg.valid then
                            dg.item.gx = dg.previewGx
                            dg.item.gy = dg.previewGy
                            dg.item.rot = 0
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

    local backdrop = Kit.Canvas {
        onDown = function(x, y)
            state.bgDown = { x = x, y = y }
        end,
        onUp = function(x, y)
            local bd = state.bgDown
            state.bgDown = nil
            if bd and sqrt((x - bd.x) ^ 2 + (y - bd.y) ^ 2) <= 16 then
                handleDismiss()
            end
        end,
    }

    overlay = UI.Panel {
        id = "backpackOverlay",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 6, 9, 8, 226 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 80,
        pointerEvents = "auto",
        children = {
            backdrop,
            UI.Panel {
                width = "90%",
                maxWidth = 376,
                gap = 6,
                pointerEvents = "box-none",
                children = {
                    UI.Panel {
                        width = "100%",
                        flexDirection = "row",
                        justifyContent = "flex-end",
                        pointerEvents = "box-none",
                        children = { closeBtn },
                    },
                    mainBody,
                },
            },
        },
    }
    return overlay
end

function M.Open(opts)
    opts = opts or {}
    M.EnsureBuilt()
    local mode = opts.mode or "cabinet"
    if mode ~= "mine" and mode ~= "overflow" then
        if state.prev3d == nil then
            state.prev3d = Gfx.Is3DActive()
        end
        Gfx.Set3DActive(false)
    else
        state.prev3d = nil
    end
    state.open = true
    state.mode = mode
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
    Audio.Play("bag_rustle", 0.72)
    overlay:SetVisible(true)
end

function M.Close()
    closeModal()
end

function M.IsOpen()
    return state.open
end

function M.GetDebugInfo()
    return {
        open = state.open,
        hasHeader = false,
        hasRotate = false,
        gridRect = state.gridRect,
        count = #(Store.state.haul or {}),
    }
end

return M
