-- 下矿撤离结算弹窗：展示总深度、本趟掘进、凿击与战利品预览
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Pack = require("Core/Pack")
local MineData = require("Data/MineData")

local M = {}
local C = Theme.C

local floor = math.floor
local max = math.max
local min = math.min
local sin = math.sin
local cos = math.cos
local PI = math.pi

local overlay = nil
local fxCanvas = nil
local titleLbl, depthHeroLbl, subHeroLbl = nil, nil, nil
local statValLbls, statSubLbls = {}, {}
local haulCanvas, emptyLbl, estValLbl = nil, nil, nil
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
    onConfirm = nil,
}

local function drawThumbItem(vg, cx, cy, sz, it)
    if not it then return end
    local spr = it.sprite
    if type(spr) == "string" and spr ~= "" then
        Draw.ImageBox(vg, spr, cx, cy, sz, sz, 0, 1.0, nil, 1.02)
        return
    end
    local rgb = it.glowRgb or { 0.35, 0.85, 0.58 }
    local r8 = floor(min(255, (rgb[1] or 0.4) * 255))
    local g8 = floor(min(255, (rgb[2] or 0.8) * 255))
    local b8 = floor(min(255, (rgb[3] or 0.6) * 255))
    local rad = sz * 0.36
    nvgBeginPath(vg)
    nvgMoveTo(vg, cx, cy - rad * 1.08)
    nvgLineTo(vg, cx + rad * 0.90, cy - rad * 0.28)
    nvgLineTo(vg, cx + rad * 0.64, cy + rad * 0.90)
    nvgLineTo(vg, cx - rad * 0.68, cy + rad * 0.94)
    nvgLineTo(vg, cx - rad * 0.92, cy - rad * 0.22)
    nvgClosePath(vg)
    nvgFillColor(vg, nvgRGBA(r8, g8, b8, 230))
    nvgFill(vg)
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

    local hasHaul = (#(state.thumbs or {}) > 0) or ((state.oreG or 0) > 0)
    if haulCanvas then
        haulCanvas:SetVisible(hasHaul)
        haulCanvas:SetStyle({ height = hasHaul and 48 or 0 })
    end
    if emptyLbl then
        emptyLbl:SetVisible(not hasHaul)
        emptyLbl:SetStyle({ height = hasHaul and 0 or 22 })
    end
    if estValLbl then
        estValLbl:SetVisible(hasHaul)
        estValLbl:SetStyle({ height = hasHaul and 20 or 0 })
        if hasHaul then
            estValLbl:SetText(string.format("本趟估价 %s元", Kit.FmtMoney(floor(state.estValue or 0))))
        end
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
        height = 28,
        fontSize = 18,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    depthHeroLbl = UI.Label {
        text = "0.0 米",
        width = "100%",
        height = 42,
        fontSize = 28,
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
        fontSize = 12,
        fontColor = C.jade,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    local heroBox = UI.Panel {
        width = "100%",
        alignItems = "center",
        gap = 2,
        paddingVertical = 4,
        children = { titleLbl, depthHeroLbl, subHeroLbl },
    }

    local statDefs = { "凿击", "珍料", "散矿" }
    local statCards = {}
    for i = 1, 3 do
        statValLbls[i] = UI.Label {
            text = "0",
            width = "100%",
            height = 26,
            fontSize = 16,
            fontFamily = "serif",
            fontWeight = "bold",
            fontColor = C.gold,
            textAlign = "center",
            whiteSpace = "nowrap",
        }
        statSubLbls[i] = UI.Label {
            text = statDefs[i],
            width = "100%",
            height = 18,
            fontSize = 11,
            fontColor = C.text2,
            textAlign = "center",
            whiteSpace = "nowrap",
        }
        statCards[i] = Kit.SkinPanel {
            skin = "card",
            flexGrow = 1,
            flexBasis = 0,
            height = 58,
            padding = 6,
            alignItems = "center",
            justifyContent = "center",
            children = { statValLbls[i], statSubLbls[i] },
        }
    end
    local statsRow = UI.Panel {
        width = "100%",
        height = 60,
        flexDirection = "row",
        gap = 8,
        children = statCards,
    }

    emptyLbl = UI.Label {
        text = "本趟未获珍料 · 换脉再掘",
        width = "100%",
        height = 22,
        fontSize = 12,
        fontColor = C.text2,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    haulCanvas = Kit.Canvas {
        width = "100%",
        height = 48,
        onDraw = function(vg, _, _, cw, ch)
            local thumbs = state.thumbs or {}
            local n = min(4, #thumbs)
            if n <= 0 then return end
            local slotSz = 42
            local gap = 10
            local totalW = n * slotSz + (n - 1) * gap
            local startX = cw * 0.5 - totalW * 0.5 + slotSz * 0.5
            local cy = ch * 0.5
            for i = 1, n do
                local cx = startX + (i - 1) * (slotSz + gap)
                if nvgRadialGradient and nvgFillPaint then
                    local pnt = nvgRadialGradient(vg, cx, cy, 4, slotSz * 0.62, nvgRGBA(223, 193, 134, 62), nvgRGBA(223, 193, 134, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, cx, cy, slotSz * 0.62)
                    nvgFillPaint(vg, pnt)
                    nvgFill(vg)
                else
                    nvgBeginPath(vg)
                    nvgCircle(vg, cx, cy, slotSz * 0.52)
                    nvgFillColor(vg, nvgRGBA(223, 193, 134, 34))
                    nvgFill(vg)
                end
                drawThumbItem(vg, cx, cy, slotSz - 4, thumbs[i])
            end
        end,
    }

    estValLbl = UI.Label {
        text = "本趟估价 0元",
        width = "100%",
        height = 18,
        fontSize = 12,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        textAlign = "center",
        whiteSpace = "nowrap",
    }

    local haulBox = Kit.SkinPanel {
        skin = "card",
        width = "100%",
        height = 84,
        padding = 8,
        alignItems = "center",
        justifyContent = "center",
        gap = 2,
        children = { haulCanvas, emptyLbl, estValLbl },
    }

    confirmBtn = Kit.Btn {
        id = "mineSummaryConfirmBtn",
        text = "收入工坊",
        variant = "gold",
        width = "100%",
        height = 42,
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
            local cx, cy = cw * 0.5, ch * 0.24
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

    local card = Kit.SkinPanel {
        skin = "modal",
        width = "90%",
        maxWidth = 396,
        height = 358,
        padding = 16,
        gap = 10,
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
        children = { backdrop, card },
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
        return {
            sprite = Pack.RoughSprite(r),
            glowRgb = Pack.RoughGlowRgb(r),
        }
    elseif item.kind == "ore" then
        local ot = item.oreType or "gold"
        return {
            sprite = (ot == "silver") and "Textures/Metal/ingot_silver.png" or "Textures/Metal/ingot_gold.png",
            glowRgb = (ot == "silver") and { 0.80, 0.84, 0.90 } or { 0.95, 0.80, 0.28 },
        }
    elseif item.kind == "curio" or item.kind == "fossil" then
        return {
            sprite = item.icon,
            glowRgb = (item.kind == "fossil") and { 0.94, 0.74, 0.34 } or { 0.42, 0.92, 0.68 },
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
        estValLbl = estValLbl,
        confirmBtn = confirmBtn,
        confirm = confirmAndClose,
    }
end

return M
