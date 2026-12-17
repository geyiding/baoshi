-- 地下矿洞网格矿囊（方案二翡翠玉润镶金风 · 单线共享格 · 零黑屏切3D · 拖放整理）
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
local titleLbl, capLbl, detailLbl, clueLbl
local rotBtn, dropBtn, actBtn, cancelBtn

local state = {
    open = false,
    mode = "cabinet", -- "mine" | "overflow" | "choose" | "cabinet"
    pending = nil,
    selTarget = nil,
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
    local used = Pack.UsedCells(haul)
    local total = cols * rows

    if state.mode == "overflow" and state.pending then
        Pack.InitRoughShape(state.pending)
        titleLbl:SetText("矿囊将满")
        capLbl:SetText(string.format("%d/%d", floor(used), floor(total)))
        capLbl:SetStyle({ fontColor = C.gold })
    else
        titleLbl:SetText("矿囊")
        capLbl:SetText(string.format("%d/%d", floor(used), floor(total)))
        capLbl:SetStyle({ fontColor = C.jade })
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
        local stk = Pack.ItemCount(sel)
        local tag = (sel == state.pending) and "新料 · " or ""
        local stkTxt = stk > 1 and (" ×" .. floor(stk)) or ""
        detailLbl:SetText(string.format("%s%s · %d格%s", tag, Pack.DisplayLabel(sel), floor(cnt), stkTxt))
        if clueLbl then
            clueLbl:SetText(Pack.ClueLine(sel))
            clueLbl:SetStyle({ fontColor = (sel.kind == "ore") and C.gold or C.text2 })
        end
    else
        detailLbl:SetText("矿囊空空")
        if clueLbl then clueLbl:SetText("") end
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
    elseif state.mode == "mine" or state.mode == "prep" then
        actBtn:SetDisabled(true)
        actBtn:SetVisible(false)
        cancelBtn:SetText(state.mode == "prep" and "收起" or "继续")
    elseif state.mode == "choose" then
        actBtn:SetVisible(true)
        actBtn:SetText((hasGridSel and state.selTarget.kind == "ore") and "去提纯" or "开石")
        actBtn:SetDisabled(not hasGridSel)
        cancelBtn:SetText("回展柜")
    else
        actBtn:SetVisible(true)
        actBtn:SetText((hasGridSel and state.selTarget.kind == "ore") and "去提纯" or "开石")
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

-- 绘制占格底色与原石图标（拆分为底色层 + 图标层，保证单线网格不切穿原石轮廓且跨格无缝）
local function drawItemFill(vg, x0, y0, cs, item, gx, gy, rot, isSelected)
    local cells = Pack.RotateCells(item.shapeId, rot or 0)
    local has = {}
    for _, c in ipairs(cells) do
        local cx, cy = c[1], c[2]
        has[cx] = has[cx] or {}
        has[cx][cy] = true
    end
    local function occupied(cx, cy)
        return has[cx] and has[cx][cy] == true
    end
    local fillCol = isSelected and nvgRGBA(42, 48, 36, 255) or nvgRGBA(24, 34, 30, 255)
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

local function drawItemSprite(vg, x0, y0, cs, item, gx, gy, rot)
    local _, bw, bh = Pack.RotateCells(item.shapeId, rot or 0)
    local bx = x0 + (gx + bw * 0.5) * cs
    local by = y0 + (gy + bh * 0.5) * cs
    local drawn = Draw.ImageBox(vg, item.sprite, bx, by, bw * cs - 8, bh * cs - 8, rot or 0, 1.0, nil, 1.04)
    if not drawn then
        Draw.RoundRect(vg, bx - cs * 0.28, by - cs * 0.28, cs * 0.56, cs * 0.56, 6, Theme.Nvg(C.gold, 200))
    end
    local stk = Pack.ItemCount(item)
    if stk > 1 then
        local rx = x0 + (gx + bw) * cs - 22
        local ry = y0 + (gy + bh) * cs - 16
        Draw.RoundRect(vg, rx, ry, 20, 14, 4, nvgRGBA(16, 22, 20, 232), nvgRGBA(223, 193, 134, 210), 0.9)
        Draw.Text(vg, rx + 10, ry + 7, "×" .. tostring(stk), 9.5, C.gold, "c", "m", "sans", "bold")
    end
end

local function drawSelectedOutline(vg, x0, y0, cs, item, gx, gy, rot)
    local cells = Pack.RotateCells(item.shapeId, rot or 0)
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
    trace(nvgRGBA(223, 193, 134, 48), 4.2)
    trace(nvgRGBA(223, 193, 134, 245), 1.6)
end

local function makeActionBtn(text, variant, onClick, flexGrow, width)
    local kv = (variant == "gold") and "gold" or "secondary"
    return Kit.Btn {
        text = text,
        variant = kv,
        width = width and max(62, width) or nil,
        flexGrow = flexGrow,
        flexBasis = flexGrow and 0 or nil,
        height = 36,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = onClick,
    }
end

function M.EnsureBuilt()
    if overlay then return overlay end

    titleLbl = UI.Label {
        text = "矿囊",
        fontSize = 15,
        fontFamily = Theme.Family("矿囊", "serif"),
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    capLbl = UI.Label {
        text = "0/16",
        fontSize = 13.5,
        fontFamily = Theme.Family("0/16", "sans"),
        fontWeight = "bold",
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
        onClick = handleDismiss,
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
                children = { titleLbl, capLbl },
            },
            closeBtn,
        },
    }

    detailLbl = UI.Label {
        text = "矿囊空空",
        fontSize = 12.5,
        height = 21,
        fontFamily = Theme.Family("矿囊空空", "serif"),
        fontWeight = "bold",
        fontColor = C.paper,
        whiteSpace = "nowrap",
    }
    clueLbl = UI.Label {
        text = "",
        fontSize = 11,
        height = 19,
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }

    rotBtn = makeActionBtn("旋转", "secondary", tryRotateSelected, 1)
    dropBtn = makeActionBtn("丢弃", "secondary", dropSelected, 1)
    actBtn = makeActionBtn("装入", "gold", doPrimaryAction, 1.05)
    cancelBtn = makeActionBtn("放弃", "secondary", handleDismiss, nil, 54)

    local dockControls = UI.Panel {
        position = "absolute",
        left = 104,
        right = 10,
        bottom = 6,
        height = 84,
        justifyContent = "space-between",
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = "100%",
                height = 41,
                overflow = "hidden",
                justifyContent = "center",
                gap = 1,
                children = { detailLbl, clueLbl },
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

                    local dockH = 100
                    local gapY = 10
                    local gridBoxH = h - dockH - gapY
                    local dockY = gridBoxH + gapY

                    -- 1. 主体大网格区（方案二翡翠镶金面板 + 严格单线共享网格）
                    Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 0, 0, w, gridBoxH, { dstX = 20, dstY = 20, srcX = 46, srcY = 46 }, 0.99)
                    local cs = min(floor((w - 28) / cols), floor((gridBoxH - 28) / rows))
                    cs = max(36, min(78, cs))
                    local gw = cs * cols
                    local gh = cs * rows
                    local x0 = floor((w - gw) * 0.5)
                    local y0 = floor((gridBoxH - gh) * 0.5)
                    state.gridRect = { x0 = x0, y0 = y0, cs = cs, cols = cols, rows = rows }

                    local isDragging = (state.drag ~= nil and state.drag.moved == true)
                    -- 统一深玉墨底面 + 建立占格归属表
                    Draw.RoundRect(vg, x0, y0, gw, gh, 4, nvgRGBA(13, 19, 17, 238))
                    local owner = {}
                    for gx = 0, cols - 1 do owner[gx] = {} end
                    for _, it in ipairs(haul) do
                        if it.gx ~= nil and it.gy ~= nil and not (isDragging and state.drag.item == it) then
                            local cells = Pack.RotateCells(it.shapeId, it.rot or 0)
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
                            drawItemFill(vg, x0, y0, cs, it, it.gx, it.gy, it.rot or 0, it == state.selTarget)
                        end
                    end

                    -- 3. 严格单线共享分隔线：仅在相邻两格不属同一块原石时绘制 1 条 1px 金线
                    local lineCol = nvgRGBA(223, 193, 134, 70)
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
                    -- 网格单外框
                    Draw.RoundRect(vg, x0, y0, gw, gh, 4, nil, nvgRGBA(223, 193, 134, 155), 1.2)

                    -- 4. 原石图标层（浮于单线分隔之上，避免空位线切穿 sL3 等异形轮廓）
                    for _, it in ipairs(haul) do
                        if it.gx ~= nil and it.gy ~= nil and not (isDragging and state.drag.item == it) then
                            drawItemSprite(vg, x0, y0, cs, it, it.gx, it.gy, it.rot or 0)
                        end
                    end

                    -- 5. 选中原石精确金线轮廓（浮于最上层）
                    for _, it in ipairs(haul) do
                        if it == state.selTarget and it.gx ~= nil and it.gy ~= nil and not (isDragging and state.drag.item == it) then
                            drawSelectedOutline(vg, x0, y0, cs, it, it.gx, it.gy, it.rot or 0)
                        end
                    end

                    -- 2. 底部翡翠铭牌控制栏
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", 0, dockY, w, dockH, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.99)
                    local sx, sy, sw, sh = 8, dockY + 8, 88, dockH - 16
                    local pSel = (state.selTarget == "pending")
                    Draw.RoundRect(
                        vg, sx, sy, sw, sh, 8,
                        nvgRGBA(14, 20, 18, 236),
                        pSel and nvgRGBA(223, 193, 134, 235) or nvgRGBA(223, 193, 134, 85),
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
                            nvgFillColor(vg, Theme.Nvg(C.gold, 230))
                            nvgFill(vg)
                        end
                    end

                    -- 3. 拖拽实时落位预览（仅在明显拖动 >= 14px 后激活，单击选中不触发拖拽）
                    local dg = state.drag
                    if dg and dg.moved then
                        if dg.previewGx ~= nil and dg.previewGy ~= nil then
                            local cells = Pack.RotateCells(dg.item.shapeId, dg.previewRot or 0)
                            local fc = dg.valid and nvgRGBA(66, 196, 138, 125) or nvgRGBA(196, 62, 52, 135)
                            local sc = dg.valid and nvgRGBA(130, 232, 160, 230) or nvgRGBA(240, 110, 100, 230)
                            for _, c in ipairs(cells) do
                                local px = x0 + (dg.previewGx + c[1]) * cs + 1
                                local py = y0 + (dg.previewGy + c[2]) * cs + 1
                                if dg.previewGx + c[1] >= 0 and dg.previewGx + c[1] < cols and dg.previewGy + c[2] >= 0 and dg.previewGy + c[2] < rows then
                                    Draw.RoundRect(vg, px, py, cs - 2, cs - 2, 3, fc, sc, 1.2)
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
                            Audio.Play("click", 0.45)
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
                    if not dg.moved then
                        if sqrt((x - dg.startX) ^ 2 + (y - dg.startY) ^ 2) < 14 then
                            return
                        end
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
                width = "94%",
                maxWidth = 410,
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
    local mode = opts.mode or "cabinet"
    -- 矿洞内开背包不熄灭 3D 场景，避免返回时黑屏与暴露状态错乱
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

return M
