-- 工坊原石仓库（方案二翡翠玉润镶金风 · 3x3 纯图单线分页网格 · 支持带皮毛料与已剥皮副晶直切）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Pack = require("Core/Pack")
local VaultCatalog = require("Core/VaultCatalog")
local Species = require("Data/Species")
local RoughAppraiseModal = require("Gui/RoughAppraiseModal")
local Audio = require("Core/Audio")

local M = {}
local C = Theme.C

local floor, max, min, ceil, sqrt = math.floor, math.max, math.min, math.ceil, math.sqrt

local overlay = nil
local titleLbl, capLbl, detailLbl, clueLbl, pageLbl
local prevBtn, nextBtn, dropBtn, openBtn, pubBtn, tabRow
local tabBtns = {}

local TABS = {
    { key = "all",    label = "全部" },
    { key = "jade",   label = "玉石" },
    { key = "gem",    label = "彩宝" },
    { key = "fossil", label = "化石" },
}

local state = {
    open = false,
    page = 1,
    selIdx = 1,
    tab = "all",
    sellMode = false,
    bgDown = nil,
    gridRect = nil,
    filterKind = nil,
    titleText = nil,
    primaryLabel = nil,
    onOpenStone = nil,
    onPublicCut = nil,
    onChanged = nil,
}

local function matchEntry(it)
    if type(it) ~= "table" then return false end
    local cat = Pack.CategoryOf(it)
    if state.filterKind then
        if state.filterKind == "gem" then
            return (cat == "gem" or cat == "crystal")
        end
        return (it.kind == state.filterKind and not it.preStripped)
    end
    local tb = state.tab or "all"
    if tb == "jade" then
        return cat == "jade"
    elseif tb == "gem" then
        return (cat == "gem" or cat == "crystal")
    elseif tb == "fossil" or tb == "ore" then
        return (cat == "fossil" or cat == "ore" or cat == "curio")
    end
    return true
end

local function visibleEntries()
    local raw = Store.state.warehouse or {}
    local out = {}
    for i, it in ipairs(raw) do
        if matchEntry(it) then
            out[#out + 1] = { realIdx = i, item = it }
        end
    end
    return out
end

local function notifyChanged()
    if state.onChanged then pcall(state.onChanged) end
end

local function closeModal()
    state.open = false
    if overlay then overlay:SetVisible(false) end
end

local function itemLabel(it)
    if not it then return "仓库空空" end
    Pack.InitRoughShape(it)
    local cat = Pack.CategoryOf(it)
    if cat == "crystal" then
        return string.format("%s · %.2fct", Pack.DisplayLabel(it), tonumber(it.roughCt) or 0)
    elseif cat == "ore" then
        return string.format("%s · %s", Pack.DisplayLabel(it), Pack.FormatWeight(Pack.OreWeightG(it)))
    elseif cat == "fossil" then
        local sv = floor(tonumber(it.sellVal) or 0)
        return (sv > 0) and string.format("%s · 估%s", Pack.DisplayLabel(it), Kit.FmtMoney(sv, "元")) or Pack.DisplayLabel(it)
    end
    local estV = floor(tonumber(it.ask) or tonumber(it.costPaid) or 0)
    if estV > 0 then
        return string.format("%s · 估%s", Pack.DisplayLabel(it), Kit.FmtMoney(estV, "元"))
    end
    return string.format("%s · %d格", Pack.DisplayLabel(it), floor(Pack.CellCount(it.shapeId)))
end

local function itemSubLine(it)
    if not it then return "" end
    local cat = Pack.CategoryOf(it)
    if cat == "crystal" or cat == "ore" or cat == "fossil" or cat == "curio" then
        return Pack.ClueLine(it)
    end
    return string.format("%s · %d格", Pack.ClueLine(it), floor(Pack.CellCount(it.shapeId)))
end

local function refreshUI()
    if not overlay then return end
    if tabRow then
        tabRow:SetVisible(state.filterKind == nil)
    end
    for _, tb in ipairs(TABS) do
        local btn = tabBtns[tb.key]
        if btn then
            btn:SetActive((state.tab or "all") == tb.key, "gold", false)
        end
    end

    local entries = visibleEntries()
    local n = #entries
    local cap = Store.WarehouseCap()
    local totalPages = max(1, ceil(n / 9))
    state.page = max(1, min(totalPages, state.page or 1))
    if n == 0 then
        state.selIdx = 0
    else
        state.selIdx = max(1, min(n, state.selIdx or 1))
    end

    titleLbl:SetText(state.titleText or "原石仓库")
    if state.filterKind then
        capLbl:SetText(string.format("%d 块", floor(n)))
        capLbl:SetStyle({ fontColor = C.jade })
    elseif (state.tab or "all") ~= "all" then
        capLbl:SetText(string.format("%d 块", floor(n)))
        capLbl:SetStyle({ fontColor = C.jade })
    else
        capLbl:SetText(string.format("%d/%d", floor(n), floor(cap)))
        capLbl:SetStyle({ fontColor = (n >= cap) and C.danger or C.jade })
    end
    pageLbl:SetText(string.format("%d / %d", floor(state.page), floor(totalPages)))
    prevBtn:SetDisabled(state.page <= 1)
    nextBtn:SetDisabled(state.page >= totalPages)

    local selEntry = (state.selIdx >= 1 and entries[state.selIdx]) or nil
    local sel = selEntry and selEntry.item or nil
    detailLbl:SetText(itemLabel(sel))
    if clueLbl then
        if not sel then
            clueLbl:SetText("")
        else
            clueLbl:SetText(itemSubLine(sel))
            local hasWin = (sel.form == "window" or sel.form == "bright" or (type(sel.preWindows) == "table" and #sel.preWindows > 0))
            clueLbl:SetStyle({ fontColor = (hasWin and C.jade) or ((sel.kind == "ore" or sel.kind == "fossil") and C.gold or C.text2) })
        end
    end

    local isSellOnly = (state.sellMode == true)
    local isCurio = (sel ~= nil and sel.kind == "curio")
    local isFossil = (sel ~= nil and sel.kind == "fossil")
    local showPub = (not isSellOnly) and sel ~= nil and sel.kind == "jade" and not sel.preStripped and state.onPublicCut ~= nil
    if dropBtn then
        dropBtn:SetVisible(not isSellOnly and not isFossil)
        dropBtn:SetText("玉市卖")
        dropBtn:SetDisabled(sel == nil or isCurio)
    end
    openBtn:SetDisabled(sel == nil or (not isSellOnly and isCurio))
    if pubBtn then pubBtn:SetVisible(showPub) end
    if isSellOnly or isFossil then
        openBtn:SetStyle({ flexGrow = 1.4 })
        openBtn:SetText("相石交易")
    elseif showPub then
        dropBtn:SetStyle({ flexGrow = 0.78 })
        openBtn:SetStyle({ flexGrow = 0.80 })
        openBtn:SetText("私切")
    else
        dropBtn:SetStyle({ flexGrow = 0.80 })
        openBtn:SetStyle({ flexGrow = 1.20 })
        openBtn:SetText(state.primaryLabel or ((sel and sel.kind == "ore") and "去提纯" or ((sel and sel.preStripped) and "设计切工" or "开石加工")))
    end
end

local function drawPreStrippedCrystal(vg, cx, cy, sz, it)
    local glow = Pack.RoughGlowRgb(it)
    if glow and nvgRadialGradient and nvgFillPaint then
        local r8 = floor(min(255, (glow[1] or 0.5) * 255))
        local g8 = floor(min(255, (glow[2] or 0.7) * 255))
        local b8 = floor(min(255, (glow[3] or 0.9) * 255))
        local pnt = nvgRadialGradient(vg, cx, cy, 3, sz * 0.56, nvgRGBA(r8, g8, b8, 108), nvgRGBA(r8, g8, b8, 0))
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, sz * 0.56)
        nvgFillPaint(vg, pnt)
        nvgFill(vg)
    end
    Draw.ImageBox(vg, Pack.CrystalSprite(it and it.species), cx, cy, sz, sz, 0, 1.0, nil, 1.02)
end

local function strokeSeg(vg, x1, y1, x2, y2, col, width)
    nvgBeginPath(vg)
    nvgMoveTo(vg, x1, y1)
    nvgLineTo(vg, x2, y2)
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, width)
    nvgStroke(vg)
end

local function removeRoughByItem(target)
    local wh = Store.state and Store.state.warehouse
    if type(wh) ~= "table" or not target then return end
    for i = #wh, 1, -1 do
        local it = wh[i]
        if it == target or (target.id and it and it.id == target.id) then
            table.remove(wh, i)
            break
        end
    end
    Store.DepositHaulToWarehouse()
    Store.MarkDirty()
end

local function takeSelected(cb)
    local entries = visibleEntries()
    local selEntry = entries[state.selIdx]
    if not selEntry then return end
    local item = selEntry.item
    table.remove(Store.state.warehouse, selEntry.realIdx)
    Store.DepositHaulToWarehouse()
    Store.MarkDirty()
    closeModal()
    notifyChanged()
    if cb then cb(item) end
end

local function openAppraiseModal()
    local entries = visibleEntries()
    local selEntry = entries[state.selIdx]
    if not selEntry or not selEntry.item then return end
    local item = selEntry.item
    if item.kind == "curio" then
        Kit.ShowToast("奇物仅作镇店，不可出售", true)
        return
    end
    Audio.Play("click", 0.65)
    RoughAppraiseModal.Open({
        rough = item,
        onSelfOpen = function(r)
            removeRoughByItem(r)
            closeModal()
            notifyChanged()
            if state.onOpenStone then state.onOpenStone(r) end
        end,
        onSold = function()
            refreshUI()
            notifyChanged()
        end,
        onChanged = function()
            refreshUI()
            notifyChanged()
        end,
    })
end

local function goMarketSell()
    local entries = visibleEntries()
    local sel = entries[state.selIdx] and entries[state.selIdx].item
    local btab = (sel and sel.kind == "fossil") and "fossil" or "rough"
    closeModal()
    require("App").Goto("market_hub", { view = "buyback_shop", buybackTab = btab })
end

local function openSelected()
    local entries = visibleEntries()
    local sel = entries[state.selIdx] and entries[state.selIdx].item
    if state.sellMode or (sel and sel.kind == "fossil") then
        openAppraiseModal()
        return
    end
    takeSelected(state.onOpenStone)
end

local function onSecondaryAction()
    if state.sellMode then
        openAppraiseModal()
        return
    end
    goMarketSell()
end

local function pubSelected()
    takeSelected(state.onPublicCut)
end

function M.EnsureBuilt()
    if overlay then return overlay end

    titleLbl = UI.Label {
        text = "原石仓库",
        fontSize = 15,
        fontFamily = Theme.Family("原石仓库", "serif"),
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    capLbl = UI.Label {
        text = "0 块",
        fontSize = 13,
        fontFamily = Theme.Family("0 块", "sans"),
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
        onClick = closeModal,
    }

    tabBtns = {}
    local tabChildren = {}
    for _, tb in ipairs(TABS) do
        local b = Kit.Btn {
            text = tb.label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 32,
            fontSize = 12,
            paddingHorizontal = 4,
            onClick = function()
                state.tab = tb.key
                state.page = 1
                state.selIdx = 1
                Audio.Play("click", 0.55)
                refreshUI()
            end,
        }
        tabBtns[tb.key] = b
        tabChildren[#tabChildren + 1] = b
    end
    tabRow = UI.Panel {
        width = "100%",
        height = 34,
        flexShrink = 0,
        flexDirection = "row",
        gap = 6,
        children = tabChildren,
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

    prevBtn = Kit.Btn {
        text = "上页",
        variant = "secondary",
        width = 70,
        height = 32,
        fontSize = 12,
        onClick = function()
            state.page = max(1, (state.page or 1) - 1)
            local base = (state.page - 1) * 9 + 1
            state.selIdx = base
            refreshUI()
        end,
    }
    pageLbl = UI.Label {
        text = "1 / 1",
        fontSize = 12.5,
        fontFamily = "sans",
        fontWeight = "bold",
        fontColor = C.text2,
    }
    nextBtn = Kit.Btn {
        text = "下页",
        variant = "secondary",
        width = 70,
        height = 32,
        fontSize = 12,
        onClick = function()
            local totalPages = max(1, ceil(#visibleEntries() / 9))
            state.page = min(totalPages, (state.page or 1) + 1)
            state.selIdx = (state.page - 1) * 9 + 1
            refreshUI()
        end,
    }

    detailLbl = UI.Label {
        text = "仓库空空",
        fontSize = 12,
        height = 19,
        fontFamily = Theme.Family("仓库空空", "serif"),
        fontWeight = "bold",
        fontColor = C.paper,
        whiteSpace = "nowrap",
    }
    clueLbl = UI.Label {
        text = "",
        fontSize = 10.5,
        height = 16,
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }
    dropBtn = Kit.Btn {
        text = "玉市卖",
        variant = "secondary",
        flexGrow = 0.80,
        flexBasis = 0,
        height = 36,
        fontSize = 12,
        paddingHorizontal = 2,
        onClick = onSecondaryAction,
    }
    openBtn = Kit.Btn {
        text = "开石加工",
        variant = "gold",
        flexGrow = 1.25,
        flexBasis = 0,
        height = 36,
        fontSize = 12,
        paddingHorizontal = 2,
        onClick = openSelected,
    }
    pubBtn = Kit.Btn {
        text = "公切",
        variant = "jade",
        flexGrow = 0.85,
        flexBasis = 0,
        height = 36,
        fontSize = 12,
        paddingHorizontal = 2,
        visible = false,
        onClick = pubSelected,
    }

    local pageRow = UI.Panel {
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 112,
        height = 34,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        pointerEvents = "box-none",
        children = { prevBtn, pageLbl, nextBtn },
    }

    local dockControls = UI.Panel {
        position = "absolute",
        left = 104,
        right = 10,
        bottom = 8,
        height = 88,
        justifyContent = "space-between",
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = "100%",
                height = 42,
                overflow = "hidden",
                justifyContent = "center",
                gap = 4,
                children = { detailLbl, clueLbl },
            },
            UI.Panel {
                width = "100%",
                height = 36,
                flexDirection = "row",
                alignItems = "center",
                gap = 6,
                children = { dropBtn, openBtn, pubBtn },
            },
        },
    }

    local mainBody = UI.Panel {
        width = "100%",
        height = 424,
        flexShrink = 0,
        position = "relative",
        pointerEvents = "auto",
        children = {
            Kit.Canvas {
                onDraw = function(vg, _, _, w, h)
                    local entries = visibleEntries()
                    local dockH = 104
                    local gapY = 10
                    local gridBoxH = h - dockH - gapY
                    local dockY = gridBoxH + gapY

                    local availH = gridBoxH - 46
                    local cs = min(floor((w - 20) / 3), floor((availH - 8) / 3))
                    cs = max(62, min(100, cs))
                    local gw, gh = cs * 3, cs * 3
                    local x0 = floor((w - gw) * 0.5)
                    local y0 = floor((availH - gh) * 0.5) + 4
                    state.gridRect = { x0 = x0, y0 = y0, cs = cs }

                    Draw.RoundRect(vg, x0, y0, gw, gh, 4, nvgRGBA(13, 19, 17, 238))
                    local startIdx = ((state.page or 1) - 1) * 9

                    for slot = 0, 8 do
                        local idx = startIdx + slot + 1
                        local it = entries[idx] and entries[idx].item or nil
                        local gx = slot % 3
                        local gy = floor(slot / 3)
                        local cx = x0 + gx * cs
                        local cy = y0 + gy * cs
                        local isSel = (it ~= nil and idx == state.selIdx)
                        if it then
                            nvgBeginPath(vg)
                            nvgRect(vg, cx, cy, cs, cs)
                            nvgFillColor(vg, isSel and nvgRGBA(42, 48, 36, 232) or nvgRGBA(24, 34, 30, 224))
                            nvgFill(vg)
                            local glow = Pack.RoughGlowRgb(it)
                            if glow and nvgRadialGradient then
                                local gr = floor(min(255, glow[1] * 255))
                                local gg = floor(min(255, glow[2] * 255))
                                local gb = floor(min(255, glow[3] * 255))
                                local gp = nvgRadialGradient(vg, cx + cs * 0.5, cy + cs * 0.5, 2, cs * 0.42, nvgRGBA(gr, gg, gb, 92), nvgRGBA(gr, gg, gb, 0))
                                nvgBeginPath(vg)
                                nvgCircle(vg, cx + cs * 0.5, cy + cs * 0.5, cs * 0.42)
                                nvgFillPaint(vg, gp)
                                nvgFill(vg)
                            end
                            if it.preStripped then
                                drawPreStrippedCrystal(vg, cx + cs * 0.5, cy + cs * 0.5, cs * 0.86, it)
                            else
                                Pack.InitRoughShape(it)
                                Draw.ImageBox(vg, it.sprite, cx + cs * 0.5, cy + cs * 0.5, cs - 12, cs - 12, 0, 1.0, nil, 1.02)
                            end
                            -- 左上角纯图大类菱形角标（严格 0 文字）
                            local cc = Pack.CATEGORY_COLOR[Pack.CategoryOf(it)] or Pack.CATEGORY_COLOR.gem
                            local mx, my, mr = cx + 9.5, cy + 9.5, 4.2
                            nvgBeginPath(vg)
                            nvgMoveTo(vg, mx, my - mr)
                            nvgLineTo(vg, mx + mr, my)
                            nvgLineTo(vg, mx, my + mr)
                            nvgLineTo(vg, mx - mr, my)
                            nvgClosePath(vg)
                            nvgFillColor(vg, nvgRGBA(cc[1], cc[2], cc[3], cc[4] or 240))
                            nvgFill(vg)
                            -- 右上角状态圆点（绿点=已开窗）
                            local hasWin = (it.form == "window" or it.form == "bright" or (type(it.preWindows) == "table" and #it.preWindows > 0))
                            if hasWin then
                                nvgBeginPath(vg)
                                nvgCircle(vg, cx + cs - 9.5, cy + 9.5, 3.2)
                                nvgFillColor(vg, nvgRGBA(92, 224, 148, 235))
                                nvgFill(vg)
                            end
                        end
                    end

                    -- 严格单线共享分隔线
                    local lineCol = nvgRGBA(223, 193, 134, 72)
                    for i = 1, 2 do
                        strokeSeg(vg, x0 + i * cs + 0.5, y0, x0 + i * cs + 0.5, y0 + gh, lineCol, 1.0)
                        strokeSeg(vg, x0, y0 + i * cs + 0.5, x0 + gw, y0 + i * cs + 0.5, lineCol, 1.0)
                    end
                    Draw.RoundRect(vg, x0, y0, gw, gh, 4, nil, nvgRGBA(223, 193, 134, 155), 1.2)

                    -- 选中槽金边高亮
                    local selSlot = state.selIdx - startIdx - 1
                    if state.selIdx >= 1 and entries[state.selIdx] and selSlot >= 0 and selSlot < 9 then
                        local sgx, sgy = selSlot % 3, floor(selSlot / 3)
                        Draw.RoundRect(vg, x0 + sgx * cs + 1, y0 + sgy * cs + 1, cs - 2, cs - 2, 2, nil, nvgRGBA(223, 193, 134, 245), 1.8)
                    end

                    -- 底部详情与操控底板
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", 0, dockY, w, dockH, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.99)
                    local sx, sy, sw, sh = 8, dockY + 8, 88, dockH - 16
                    Draw.RoundRect(vg, sx, sy, sw, sh, 8, nvgRGBA(14, 20, 18, 236), nvgRGBA(223, 193, 134, 120), 1.1)
                    local sel = entries[state.selIdx] and entries[state.selIdx].item or nil
                    if sel then
                        if sel.preStripped then
                            drawPreStrippedCrystal(vg, sx + sw * 0.5, sy + sh * 0.5, 62, sel)
                        else
                            Pack.InitRoughShape(sel)
                            Draw.ImageBox(vg, sel.sprite, sx + sw * 0.5, sy + sh * 0.5, 58, 58, 0, 1.0, nil, 1.02)
                        end
                    end
                end,
                onUp = function(x, y)
                    local gr = state.gridRect
                    if not gr then return end
                    local gx = floor((x - gr.x0) / gr.cs)
                    local gy = floor((y - gr.y0) / gr.cs)
                    if gx >= 0 and gx < 3 and gy >= 0 and gy < 3 then
                        local idx = ((state.page or 1) - 1) * 9 + gy * 3 + gx + 1
                        local entries = visibleEntries()
                        if entries[idx] then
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
                closeModal()
            end
        end,
    }

    overlay = UI.Panel {
        id = "warehouseOverlay",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 122 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 80,
        pointerEvents = "auto",
        children = {
            backdrop,
            Kit.SkinPanel {
                skin = "modal",
                width = "94%",
                maxWidth = 414,
                padding = 12,
                gap = 6,
                pointerEvents = "auto",
                children = { headerBar, tabRow, mainBody },
            },
        },
    }
    return overlay
end

function M.Open(opts)
    opts = opts or {}
    M.EnsureBuilt()
    state.open = true
    state.page = 1
    state.selIdx = 1
    state.tab = opts.tab or "all"
    state.sellMode = opts.sellMode == true
    state.filterKind = opts.filterKind
    state.titleText = opts.titleText
    state.primaryLabel = opts.primaryLabel
    state.onOpenStone = opts.onOpenStone
    state.onPublicCut = opts.onPublicCut
    state.onChanged = opts.onChanged
    if Store.state and Store.state.tutorialDone ~= true then
        local list = visibleEntries()
        local pickI = nil
        for i, ent in ipairs(list) do
            if ent.item and ent.item.tutorialRough == true then
                pickI = i
                break
            elseif not pickI and ent.item and ent.item.kind == "jade" then
                pickI = i
            end
        end
        if pickI then
            state.selIdx = pickI
            state.page = floor((pickI - 1) / 9) + 1
        end
    end
    refreshUI()
    overlay:SetVisible(true)
end

function M.Close()
    closeModal()
end

function M.IsOpen()
    return state.open == true
end

function M._GetTutorialInfo()
    local entries = visibleEntries()
    local selEnt = (state.selIdx >= 1 and entries[state.selIdx]) or nil
    return {
        open = state.open == true,
        sel = selEnt and selEnt.item or nil,
        openBtn = openBtn,
        mainBody = mainBody,
        gridRect = state.gridRect,
        entries = entries,
        page = state.page,
    }
end

function M._GetQa()
    return {
        getState = function() return state end,
        setTab = function(t)
            state.tab = t or "all"
            state.page = 1
            state.selIdx = 1
            refreshUI()
        end,
        selectIdx = function(idx)
            state.selIdx = idx or 1
            refreshUI()
        end,
        visibleCount = function()
            return #visibleEntries()
        end,
        clickAppraiseSell = openAppraiseModal,
        clickOpen = openSelected,
        tabBtns = tabBtns,
    }
end

return M
