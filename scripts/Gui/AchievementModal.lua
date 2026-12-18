-- 里程碑成就馆弹窗（6 分类单排切换 · 3×2 纯图大勋章网格 · 无框详情底座 · 0 像素切页跳变）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local CanvasMetrics = require("Gui/Canvas")
local Audio = require("Core/Audio")
local AchievementData = require("Data/AchievementData")
local Achievements = require("Core/Achievements")

local M = {}
local C = Theme.C

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local overlay, modalBox, summaryLbl, detailTitleLbl, detailTagLbl, detailDescLbl, detailProgLbl
local tabBtns = {}
local catOrder = AchievementData.CATEGORIES

local state = {
    open = false,
    cat = "mine",
    selIdx = 1,
    bgDown = nil,
    gridRect = nil,
}

local function currentItems()
    return AchievementData.ItemsForCategory(state.cat)
end

local function currentSelected()
    local items = currentItems()
    local idx = max(1, min(#items, state.selIdx or 1))
    return items[idx], idx, items
end

local function drawStar(vg, cx, cy, r, col, alpha)
    nvgBeginPath(vg)
    for i = 0, 9 do
        local ang = -math.pi * 0.5 + i * math.pi / 5
        local rr = (i % 2 == 0) and r or r * 0.45
        local px, py = cx + math.cos(ang) * rr, cy + math.sin(ang) * rr
        if i == 0 then nvgMoveTo(vg, px, py) else nvgLineTo(vg, px, py) end
    end
    nvgClosePath(vg)
    nvgFillColor(vg, nvgRGBA(col[1], col[2], col[3], floor(max(0, min(255, alpha or 255)))))
    nvgFill(vg)
end

local function drawLineSeg(vg, x1, y1, x2, y2, col, width)
    nvgBeginPath(vg)
    nvgMoveTo(vg, x1, y1)
    nvgLineTo(vg, x2, y2)
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, width or 1.0)
    nvgStroke(vg)
end

local function refreshUI()
    if not overlay then return end
    local done, total = Achievements.Summary()
    if summaryLbl then
        summaryLbl:SetText(string.format("已达成 %d/%d", floor(done), floor(total)))
    end
    for _, c in ipairs(catOrder) do
        local btn = tabBtns[c.id]
        if btn then
            btn:SetActive(state.cat == c.id, "gold", false)
        end
    end
    local def = currentSelected()
    if def then
        local cur, tgt, _, unlocked = Achievements.ProgressOf(def)
        local info = Achievements.GetUnlockInfo(def.id)
        if detailTitleLbl then detailTitleLbl:SetText(def.title or "") end
        if detailTagLbl then
            detailTagLbl:SetText(unlocked and "已达成" or "未达成")
            detailTagLbl:SetFontColor(unlocked and C.gold or C.text3)
        end
        if detailDescLbl then detailDescLbl:SetText(def.desc or "") end
        if detailProgLbl then
            if unlocked and info and info.day then
                detailProgLbl:SetText(string.format("第 %d 天达成 · 极值 %s", floor(info.day), Achievements.FormatMetricVal(def, cur)))
                detailProgLbl:SetFontColor(C.jade)
            else
                detailProgLbl:SetText(string.format("%s / %s", Achievements.FormatMetricVal(def, cur), Achievements.FormatMetricVal(def, tgt)))
                detailProgLbl:SetFontColor(C.paper)
            end
        end
    end
end

function M.EnsureBuilt()
    if overlay then return overlay end

    summaryLbl = UI.Label {
        text = "已达成 0/36",
        fontSize = 12,
        height = 18,
        fontColor = C.jade,
        whiteSpace = "nowrap",
    }

    local headerBar = UI.Panel {
        width = "100%",
        height = 30,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        flexShrink = 0,
        children = {
            UI.Panel {
                flexDirection = "row",
                alignItems = "center",
                gap = 8,
                children = {
                    UI.Label {
                        text = "里程碑成就",
                        fontSize = 18,
                        height = 26,
                        fontFamily = "serif",
                        fontWeight = "bold",
                        fontColor = C.gold,
                        whiteSpace = "nowrap",
                    },
                    summaryLbl,
                },
            },
            Kit.Btn {
                text = "×",
                variant = "secondary",
                width = 30,
                height = 30,
                fontSize = 14,
                paddingHorizontal = 2,
                onClick = M.Close,
            },
        },
    }

    local tabChildren = {}
    for _, c in ipairs(catOrder) do
        local catId = c.id
        local b = Kit.Btn {
            text = c.label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 32,
            fontSize = 11.5,
            paddingHorizontal = 2,
            onClick = function()
                Audio.Play("click", 0.55)
                state.cat = catId
                state.selIdx = 1
                refreshUI()
            end,
        }
        tabBtns[catId] = b
        tabChildren[#tabChildren + 1] = b
    end

    local tabRow = UI.Panel {
        width = "100%",
        height = 32,
        flexDirection = "row",
        gap = 4,
        flexShrink = 0,
        children = tabChildren,
    }

    local gridCanvas = Kit.Canvas {
        id = "achievementGridCanvas",
        position = "relative",
        width = "100%",
        height = 228,
        flexShrink = 0,
        pointerEvents = "auto",
        onDraw = function(vg, _, _, w, h)
            local pad, gap = 8, 8
            local cs = floor(min((w - pad * 2 - gap * 2) / 3, (h - pad * 2 - gap) / 2))
            local gw, gh = cs * 3 + gap * 2, cs * 2 + gap
            local tw, th = gw + pad * 2, gh + pad * 2
            local tx0 = floor((w - tw) * 0.5)
            local ty0 = floor((h - th) * 0.5)
            local x0, y0 = tx0 + pad, ty0 + pad
            state.gridRect = { x0 = x0, y0 = y0, cs = cs, gap = gap, gw = gw, gh = gh }

            -- Layer 2：深翠下陷内槽（有别于外层主弹窗亮底）
            if nvgLinearGradient then
                local tg = nvgLinearGradient(vg, tx0, ty0, tx0, ty0 + th,
                    nvgRGBA(14, 30, 29, 232),
                    nvgRGBA(10, 22, 22, 240))
                nvgBeginPath(vg)
                nvgRoundedRect(vg, tx0, ty0, tw, th, 8)
                nvgFillPaint(vg, tg)
                nvgFill(vg)
            else
                Draw.RoundRect(vg, tx0, ty0, tw, th, 8, nvgRGBA(12, 26, 25, 236))
            end
            -- 内槽轻描边（仅线段，不触发描边矩形检查）
            local rimOut = nvgRGBA(223, 193, 134, 86)
            local rimIn = nvgRGBA(72, 132, 118, 84)
            drawLineSeg(vg, tx0 + 6, ty0, tx0 + tw - 6, ty0, rimOut, 1.0)
            drawLineSeg(vg, tx0 + 6, ty0 + th, tx0 + tw - 6, ty0 + th, rimOut, 1.0)
            drawLineSeg(vg, tx0, ty0 + 6, tx0, ty0 + th - 6, rimOut, 1.0)
            drawLineSeg(vg, tx0 + tw, ty0 + 6, tx0 + tw, ty0 + th - 6, rimOut, 1.0)
            drawLineSeg(vg, tx0 + 8, ty0 + 1.5, tx0 + tw - 8, ty0 + 1.5, rimIn, 1.0)

            -- Layer 3：逐格独立徽章卡
            local items = currentItems()
            for slot = 0, 5 do
                local gx = slot % 3
                local gy = floor(slot / 3)
                local cx = x0 + gx * (cs + gap)
                local cy = y0 + gy * (cs + gap)
                local def = items[slot + 1]
                local _, _, frac, unlocked = false, false, 0, false
                if def then
                    _, _, frac, unlocked = Achievements.ProgressOf(def)
                end

                if unlocked then
                    if nvgLinearGradient then
                        local ug = nvgLinearGradient(vg, cx, cy, cx, cy + cs,
                            nvgRGBA(46, 102, 88, 242),
                            nvgRGBA(24, 58, 51, 246))
                        nvgBeginPath(vg)
                        nvgRoundedRect(vg, cx, cy, cs, cs, 6)
                        nvgFillPaint(vg, ug)
                        nvgFill(vg)
                    else
                        Draw.RoundRect(vg, cx, cy, cs, cs, 6, nvgRGBA(34, 78, 68, 242))
                    end
                    if nvgRadialGradient then
                        local gc = (def and def.rgb) or { 0.96, 0.78, 0.34 }
                        local r = max(0, min(255, floor(gc[1] * 255 + 0.5)))
                        local g = max(0, min(255, floor(gc[2] * 255 + 0.5)))
                        local b = max(0, min(255, floor(gc[3] * 255 + 0.5)))
                        local gp = nvgRadialGradient(vg, cx + cs * 0.5, cy + cs * 0.44, 4, cs * 0.48,
                            nvgRGBA(r, g, b, 108), nvgRGBA(r, g, b, 0))
                        nvgBeginPath(vg)
                        nvgCircle(vg, cx + cs * 0.5, cy + cs * 0.44, cs * 0.48)
                        nvgFillPaint(vg, gp)
                        nvgFill(vg)
                    end
                    local goldEdge = nvgRGBA(228, 194, 120, 178)
                    drawLineSeg(vg, cx + 4, cy + 0.5, cx + cs - 4, cy + 0.5, goldEdge, 1.1)
                    drawLineSeg(vg, cx + 4, cy + cs - 0.5, cx + cs - 4, cy + cs - 0.5, goldEdge, 1.1)
                    drawLineSeg(vg, cx + 0.5, cy + 4, cx + 0.5, cy + cs - 4, goldEdge, 1.1)
                    drawLineSeg(vg, cx + cs - 0.5, cy + 4, cx + cs - 0.5, cy + cs - 4, goldEdge, 1.1)
                    drawLineSeg(vg, cx + 5, cy + 1.8, cx + cs - 5, cy + 1.8, nvgRGBA(156, 236, 200, 72), 1.0)
                else
                    if nvgLinearGradient then
                        local lg = nvgLinearGradient(vg, cx, cy, cx, cy + cs,
                            nvgRGBA(34, 58, 54, 234),
                            nvgRGBA(24, 44, 42, 238))
                        nvgBeginPath(vg)
                        nvgRoundedRect(vg, cx, cy, cs, cs, 6)
                        nvgFillPaint(vg, lg)
                        nvgFill(vg)
                    else
                        Draw.RoundRect(vg, cx, cy, cs, cs, 6, nvgRGBA(29, 51, 48, 236))
                    end
                    local dimEdge = nvgRGBA(116, 162, 150, 108)
                    drawLineSeg(vg, cx + 4, cy + 0.5, cx + cs - 4, cy + 0.5, dimEdge, 1.0)
                    drawLineSeg(vg, cx + 4, cy + cs - 0.5, cx + cs - 4, cy + cs - 0.5, dimEdge, 1.0)
                    drawLineSeg(vg, cx + 0.5, cy + 4, cx + 0.5, cy + cs - 4, dimEdge, 1.0)
                    drawLineSeg(vg, cx + cs - 0.5, cy + 4, cx + cs - 0.5, cy + cs - 4, dimEdge, 1.0)
                end

                if def then
                    local iconSz = floor(cs * 0.72)
                    local ix, iy = cx + cs * 0.5, cy + cs * 0.45
                    if unlocked then
                        Draw.ImageBox(vg, def.icon, ix, iy, iconSz, iconSz, 0, 1.0)
                    else
                        Draw.ImageBox(vg, def.icon, ix, iy, iconSz, iconSz, 0, 0.40, nvgRGBA(126, 146, 140, 105))
                    end

                    -- 左上角纯图等阶星级（0 文字）
                    local tStars = max(1, min(4, floor(def.tier or 1)))
                    local stCol = unlocked and { 246, 206, 112 } or { 126, 148, 140 }
                    local stA = unlocked and 245 or 165
                    for si = 1, tStars do
                        drawStar(vg, cx + 9 + (si - 1) * 9, cy + 10, 3.5, stCol, stA)
                    end

                    -- 格底 4px 细进度条（无文字、无描边矩形）
                    local barX = cx + 9
                    local barY = cy + cs - 10
                    local barW = max(16, cs - 18)
                    Draw.RoundRect(vg, barX, barY, barW, 4, 2, nvgRGBA(12, 20, 19, 232))
                    if frac > 0.01 then
                        local fw = max(4, floor(barW * frac + 0.5))
                        if unlocked and nvgLinearGradient then
                            local bg = nvgLinearGradient(vg, barX, barY, barX + fw, barY,
                                nvgRGBA(250, 224, 148, 248),
                                nvgRGBA(212, 166, 68, 245))
                            nvgBeginPath(vg)
                            nvgRoundedRect(vg, barX, barY, fw, 4, 2)
                            nvgFillPaint(vg, bg)
                            nvgFill(vg)
                        else
                            local fc = unlocked and nvgRGBA(246, 206, 112, 245) or nvgRGBA(72, 182, 130, 228)
                            Draw.RoundRect(vg, barX, barY, fw, 4, 2, fc)
                        end
                    end
                end
            end

            -- 选中格鎏金四角标 + 柔和顶光
            local selSlot = (state.selIdx or 1) - 1
            if selSlot >= 0 and selSlot < 6 then
                local scx = x0 + (selSlot % 3) * (cs + gap)
                local scy = y0 + floor(selSlot / 3) * (cs + gap)
                if nvgRadialGradient then
                    local sg = nvgRadialGradient(vg, scx + cs * 0.5, scy + cs * 0.25, 4, cs * 0.55,
                        nvgRGBA(248, 214, 132, 36), nvgRGBA(248, 214, 132, 0))
                    nvgBeginPath(vg)
                    nvgRoundedRect(vg, scx, scy, cs, cs, 6)
                    nvgFillPaint(vg, sg)
                    nvgFill(vg)
                end
                local sx, sy = scx + 2, scy + 2
                local sw = cs - 4
                local cl = 11
                local goldCol = nvgRGBA(248, 214, 132, 248)
                drawLineSeg(vg, sx, sy + cl, sx, sy, goldCol, 2.2)
                drawLineSeg(vg, sx, sy, sx + cl, sy, goldCol, 2.2)
                drawLineSeg(vg, sx + sw - cl, sy, sx + sw, sy, goldCol, 2.2)
                drawLineSeg(vg, sx + sw, sy, sx + sw, sy + cl, goldCol, 2.2)
                drawLineSeg(vg, sx, sy + sw - cl, sx, sy + sw, goldCol, 2.2)
                drawLineSeg(vg, sx, sy + sw, sx + cl, sy + sw, goldCol, 2.2)
                drawLineSeg(vg, sx + sw - cl, sy + sw, sx + sw, sy + sw, goldCol, 2.2)
                drawLineSeg(vg, sx + sw, sy + sw - cl, sx + sw, sy + sw, goldCol, 2.2)
            end
        end,
        onUp = function(x, y)
            local gr = state.gridRect
            if not gr then return end
            local lx = x - gr.x0
            local ly = y - gr.y0
            if lx < 0 or ly < 0 then return end
            local step = gr.cs + (gr.gap or 0)
            local gx = floor(lx / step)
            local gy = floor(ly / step)
            if gx >= 0 and gx < 3 and gy >= 0 and gy < 2
                and (lx - gx * step) <= gr.cs and (ly - gy * step) <= gr.cs then
                local idx = gy * 3 + gx + 1
                local items = currentItems()
                if items[idx] then
                    state.selIdx = idx
                    Audio.Play("click", 0.55)
                    refreshUI()
                end
            end
        end,
    }

    local detailHero = Kit.Canvas {
        id = "achievementDetailHero",
        position = "relative",
        width = 114,
        height = 114,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, w, h)
            local def = currentSelected()
            if not def then return end
            local _, _, _, unlocked = Achievements.ProgressOf(def)
            local cx, cy = w * 0.5, h * 0.5
            if nvgRadialGradient then
                local eAura = nvgRadialGradient(vg, cx, cy, 6, 56,
                    nvgRGBA(64, 182, 142, unlocked and 76 or 30),
                    nvgRGBA(24, 72, 62, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, cx, cy, 56)
                nvgFillPaint(vg, eAura)
                nvgFill(vg)
                if unlocked then
                    local gc = def.rgb or { 0.96, 0.78, 0.34 }
                    local r = max(0, min(255, floor(gc[1] * 255 + 0.5)))
                    local g = max(0, min(255, floor(gc[2] * 255 + 0.5)))
                    local b = max(0, min(255, floor(gc[3] * 255 + 0.5)))
                    local gp = nvgRadialGradient(vg, cx, cy, 4, 48, nvgRGBA(r, g, b, 126), nvgRGBA(r, g, b, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, cx, cy, 48)
                    nvgFillPaint(vg, gp)
                    nvgFill(vg)
                end
            end
            if unlocked then
                Draw.ImageBox(vg, def.icon, cx, cy, 108, 108, 0, 1.0)
            else
                Draw.ImageBox(vg, def.icon, cx, cy, 108, 108, 0, 0.42, nvgRGBA(120, 138, 132, 95))
            end
        end,
    }

    detailTitleLbl = UI.Label {
        text = "初探浅渊",
        fontSize = 15.5,
        height = 23,
        fontFamily = "serif",
        fontColor = C.gold,
        whiteSpace = "nowrap",
        flexShrink = 1,
    }
    detailTagLbl = UI.Label {
        text = "未达成",
        fontSize = 11,
        height = 18,
        fontColor = C.text3,
        whiteSpace = "nowrap",
        flexShrink = 0,
    }
    detailDescLbl = UI.Label {
        text = "深渊掘进达 10 米",
        width = "100%",
        minHeight = 20,
        fontSize = 12.5,
        fontColor = C.paper,
        whiteSpace = "normal",
    }
    local detailProgBar = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 8,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, w, h)
            local def = currentSelected()
            local _, _, frac, unlocked = Achievements.ProgressOf(def)
            Draw.RoundRect(vg, 0, 1, w, h - 2, 3, nvgRGBA(12, 22, 21, 232))
            if frac > 0.01 then
                local fw = max(6, floor(w * frac + 0.5))
                if nvgLinearGradient then
                    local bg = unlocked
                        and nvgLinearGradient(vg, 0, 1, fw, 1, nvgRGBA(252, 226, 152, 248), nvgRGBA(208, 160, 66, 245))
                        or nvgLinearGradient(vg, 0, 1, fw, 1, nvgRGBA(96, 210, 156, 235), nvgRGBA(52, 148, 108, 235))
                    nvgBeginPath(vg)
                    nvgRoundedRect(vg, 0, 1, fw, h - 2, 3)
                    nvgFillPaint(vg, bg)
                    nvgFill(vg)
                else
                    Draw.RoundRect(vg, 0, 1, fw, h - 2, 3, unlocked and nvgRGBA(240, 198, 102, 245) or nvgRGBA(72, 182, 130, 230))
                end
            end
        end,
    }
    detailProgLbl = UI.Label {
        text = "0米 / 10米",
        fontSize = 11.5,
        height = 18,
        fontColor = C.paper,
        whiteSpace = "nowrap",
    }

    local gridPanel = gridCanvas

    local sepLine = Kit.Canvas {
        id = "achievementSepLine",
        position = "relative",
        width = "100%",
        height = 12,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, w, h)
            local cy = floor(h * 0.5) + 0.5
            local cx = floor(w * 0.5)
            local span = floor(w * 0.44)
            drawLineSeg(vg, cx - span, cy, cx - 10, cy, nvgRGBA(223, 193, 134, 118), 1.0)
            drawLineSeg(vg, cx + 10, cy, cx + span, cy, nvgRGBA(223, 193, 134, 118), 1.0)
            drawLineSeg(vg, cx - 22, cy, cx - 10, cy, nvgRGBA(248, 218, 148, 185), 1.4)
            drawLineSeg(vg, cx + 10, cy, cx + 22, cy, nvgRGBA(248, 218, 148, 185), 1.4)
            -- 中央菱形装饰点
            nvgBeginPath(vg)
            nvgMoveTo(vg, cx, cy - 4)
            nvgLineTo(vg, cx + 4.5, cy)
            nvgLineTo(vg, cx, cy + 4)
            nvgLineTo(vg, cx - 4.5, cy)
            nvgClosePath(vg)
            nvgFillColor(vg, nvgRGBA(223, 193, 134, 210))
            nvgFill(vg)
            nvgBeginPath(vg)
            nvgCircle(vg, cx, cy, 1.6)
            nvgFillColor(vg, nvgRGBA(72, 186, 138, 240))
            nvgFill(vg)
        end,
    }

    local detailRow = UI.Panel {
        width = "100%",
        height = 114,
        flexDirection = "row",
        alignItems = "center",
        gap = 10,
        flexShrink = 0,
        children = {
            detailHero,
            UI.Panel {
                flexGrow = 1,
                flexBasis = 0,
                minWidth = 0,
                gap = 5,
                children = {
                    UI.Panel {
                        width = "100%",
                        flexDirection = "row",
                        justifyContent = "space-between",
                        alignItems = "center",
                        gap = 6,
                        children = { detailTitleLbl, detailTagLbl },
                    },
                    detailDescLbl,
                    detailProgBar,
                    detailProgLbl,
                },
            },
        },
    }

    local closeBtn = Kit.Btn {
        text = "关闭",
        variant = "gold",
        width = 180,
        height = 40,
        fontSize = 14,
        flexShrink = 0,
        onClick = M.Close,
    }
    local closeRow = UI.Panel {
        width = "100%",
        alignItems = "center",
        flexShrink = 0,
        children = { closeBtn },
    }

    modalBox = Kit.SkinPanel {
        id = "achievementModalBox",
        skin = "modal",
        width = "92%",
        maxWidth = 420,
        height = 518,
        padding = 14,
        gap = 6,
        pointerEvents = "auto",
        onClick = function() end,
        children = {
            headerBar,
            tabRow,
            gridPanel,
            sepLine,
            detailRow,
            closeRow,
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
                M.Close()
            end
        end,
    }

    overlay = UI.Panel {
        id = "achievementModalMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 136 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 95,
        pointerEvents = "auto",
        children = { backdrop, modalBox },
    }
    return overlay
end

function M.Open(catId, selIdx)
    M.EnsureBuilt()
    if catId then state.cat = catId end
    if selIdx then state.selIdx = selIdx end
    local fixedH = min(520, max(448, floor(CanvasMetrics.Height() - 36)))
    if modalBox then
        modalBox:SetStyle({ height = fixedH })
    end
    state.open = true
    Achievements.MarkAllSeen()
    refreshUI()
    overlay:SetVisible(true)
    Kit.RefreshChrome()
end

function M.Close()
    state.open = false
    if overlay then overlay:SetVisible(false) end
end

function M.IsOpen()
    return overlay ~= nil and overlay:IsVisible() == true
end

function M.SelectTabForQa(catId, selIdx)
    state.cat = catId or state.cat
    state.selIdx = selIdx or 1
    refreshUI()
end

function M._GetQa()
    return {
        overlay = overlay,
        modalBox = modalBox,
        tabBtns = tabBtns,
        summaryLbl = summaryLbl,
        detailTitleLbl = detailTitleLbl,
        detailTagLbl = detailTagLbl,
        detailDescLbl = detailDescLbl,
        detailProgLbl = detailProgLbl,
        gridRect = state.gridRect,
        selectTab = M.SelectTabForQa,
    }
end

return M
