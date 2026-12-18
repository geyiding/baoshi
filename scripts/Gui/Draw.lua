-- NanoVG 绘制助手：排版文字、铭牌卡片、宣纸证书卡、朱砂印章、进度点、交棱条
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")

local M = {}
local C = Theme.C
local min, max, floor = math.min, math.max, math.floor

local HAS_SPACING = nvgTextLetterSpacing ~= nil

function M.EstWidth(s, size)
    local w = 0
    for _, c in utf8.codes(s or "") do
        w = w + ((c > 255) and size or size * 0.55)
    end
    return w
end

function M.MeasureWidth(vg, s, size, family, weight, spacing)
    if not s or s == "" then return 0 end
    local fam = Theme.Family(s, family)
    Theme.Font(vg, fam, weight, size)
    if HAS_SPACING then nvgTextLetterSpacing(vg, spacing or 0) end
    local adv
    if nvgTextBounds then
        local ok, res = pcall(function() return nvgTextBounds(vg, 0, 0, s) end)
        if ok and type(res) == "number" and res > 0 then
            adv = res
        end
    end
    if HAS_SPACING and spacing then nvgTextLetterSpacing(vg, 0) end
    return adv or M.EstWidth(s, UI.Theme.FontSize(size))
end

function M.Text(vg, x, y, s, size, color, align, valign, family, weight, spacing, alpha)
    if not s or s == "" then return end
    local fam = Theme.Family(s, family)
    Theme.Font(vg, fam, weight, size)
    local a = (align == "c" and NVG_ALIGN_CENTER) or (align == "r" and NVG_ALIGN_RIGHT) or NVG_ALIGN_LEFT
    local v = (valign == "t" and NVG_ALIGN_TOP) or (valign == "b" and NVG_ALIGN_BOTTOM) or NVG_ALIGN_MIDDLE
    nvgTextAlign(vg, a + v)
    if HAS_SPACING then nvgTextLetterSpacing(vg, spacing or 0) end
    nvgFillColor(vg, Theme.Nvg(color or C.text, alpha))
    nvgText(vg, x, y, s)
    if HAS_SPACING and spacing then nvgTextLetterSpacing(vg, 0) end
end

function M.TextFit(vg, x, y, s, maxW, size, color, align, valign, family, weight, spacing, alpha, minSize)
    if not s or s == "" then return end
    local useSize = size
    if maxW and maxW > 0 then
        local w = M.MeasureWidth(vg, s, size, family, weight, spacing)
        if w > maxW then
            useSize = max(minSize or 10.0, floor(size * (maxW / w) * 10) * 0.1)
        end
    end
    M.Text(vg, x, y, s, useSize, color, align, valign, family, weight, spacing, alpha)
end

function M.Hint(vg, cx, y, main, small, warn, alpha)
    alpha = alpha or 1
    if main and main ~= "" then
        M.TextFit(vg, cx, y, main, 340, 17, warn and C.warn or C.text, "c", "m", "serif", "bold", 1, floor(255 * alpha))
    end
    if small and small ~= "" then
        M.TextFit(vg, cx, y + 22, small, 340, 12.5, warn and { 230, 160, 140, 255 } or C.text2, "c", "m", "serif", "normal", 0.5, floor(255 * alpha))
    end
end

function M.RoundRect(vg, x, y, w, h, r, fillCol, strokeCol, strokeW)
    nvgBeginPath(vg)
    nvgRoundedRect(vg, x, y, w, h, r or 8)
    if fillCol then
        nvgFillColor(vg, fillCol)
        nvgFill(vg)
    end
    if strokeCol then
        nvgStrokeColor(vg, strokeCol)
        nvgStrokeWidth(vg, strokeW or 1)
        nvgStroke(vg)
    end
end

local function drawPlainPlaque(vg, x, y, w, h, rad)
    rad = rad or 10
    nvgBeginPath(vg)
    nvgRoundedRect(vg, x, y + 2, w, h, rad)
    nvgFillColor(vg, nvgRGBA(0, 0, 0, 110))
    nvgFill(vg)

    nvgBeginPath(vg)
    nvgRoundedRect(vg, x, y, w, h, rad)
    nvgFillPaint(vg, nvgLinearGradient(vg, x, y, x, y + h, nvgRGBA(24, 34, 31, 242), nvgRGBA(16, 22, 20, 246)))
    nvgFill(vg)
    nvgStrokeColor(vg, nvgRGBA(223, 193, 134, 115))
    nvgStrokeWidth(vg, 1)
    nvgStroke(vg)
end

function M.PlaqueBox(vg, x, y, w, h, _)
    M.RoundRect(vg, x + 2, y + 3, w - 4, h - 2, 8, nvgRGBA(0, 0, 0, 105))
    M.NineSlice(vg, "Textures/UI/card_jade_item.png", x, y, w, h, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.98)
end

function M.PaperCard(vg, x, y, w, h, _)
    M.RoundRect(vg, x + 2, y + 3, w - 4, h - 2, 8, nvgRGBA(0, 0, 0, 115))
    M.NineSlice(vg, "Textures/UI/card_paper_ivory.png", x, y, w, h, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 1.0)
end

function M.Seal(vg, cx, cy, sz, char, borderAlpha)
    local hs = sz * 0.5
    nvgBeginPath(vg)
    nvgRoundedRect(vg, cx - hs, cy - hs, sz, sz, 4)
    nvgFillColor(vg, nvgRGBA(163, 38, 46, borderAlpha or 235))
    nvgFill(vg)
    nvgStrokeColor(vg, nvgRGBA(230, 190, 130, borderAlpha or 200))
    nvgStrokeWidth(vg, 1)
    nvgStroke(vg)
    M.Text(vg, cx, cy + 1, char or "良", sz * 0.62, C.paper, "c", "m", "brush", "normal", 0, borderAlpha or 255)
end

function M.StepDots(vg, cx, y, total, cur)
    local gap = 14
    local x0 = cx - ((total - 1) * gap) * 0.5
    for i = 1, total do
        local x = x0 + (i - 1) * gap
        local active = (i == cur)
        local done = (i < cur)
        nvgBeginPath(vg)
        nvgCircle(vg, x, y, active and 4 or 2.8)
        if active then
            nvgFillColor(vg, Theme.Nvg(C.gold, 255))
        elseif done then
            nvgFillColor(vg, Theme.Nvg(C.gold, 150))
        else
            nvgFillColor(vg, nvgRGBA(235, 225, 207, 108))
        end
        nvgFill(vg)
    end
end

function M.GaugeBar(vg, x, y, w, h, val, sweetLo, sweetHi)
    val = max(0, min(1, val))
    M.RoundRect(vg, x, y, w, h, h * 0.5, nvgRGBA(16, 22, 20, 238), nvgRGBA(223, 193, 134, 155), 1.2)
    -- 交棱甜区高亮
    local sx = x + sweetLo * w
    local sw = max(6, (sweetHi - sweetLo) * w)
    nvgBeginPath(vg)
    nvgRoundedRect(vg, sx, y + 1.5, sw, h - 3, 3)
    nvgFillColor(vg, nvgRGBA(66, 196, 138, 95))
    nvgFill(vg)

    -- 翡翠渐变填充条
    local fw = max(0, val * w)
    if fw > 3 then
        local fillW = max(6, fw - 2)
        nvgBeginPath(vg)
        nvgRoundedRect(vg, x + 1, y + 1.5, fillW, h - 3, (h - 3) * 0.5)
        local inSweet = (val >= sweetLo and val <= sweetHi)
        local over = (val > sweetHi)
        if over then
            nvgFillPaint(vg, nvgLinearGradient(vg, x, y, x + fillW, y, nvgRGBA(186, 54, 48, 240), nvgRGBA(232, 92, 76, 245)))
        elseif inSweet then
            nvgFillPaint(vg, nvgLinearGradient(vg, x, y, x + fillW, y, nvgRGBA(42, 152, 102, 240), nvgRGBA(106, 230, 168, 250)))
        else
            nvgFillPaint(vg, nvgLinearGradient(vg, x, y, x + fillW, y, nvgRGBA(58, 156, 114, 225), nvgRGBA(136, 214, 174, 240)))
        end
        nvgFill(vg)
    end

    -- 指针（香槟金嵌亮玉滑标）
    local px = x + val * w
    nvgBeginPath(vg)
    nvgCircle(vg, px, y + h * 0.5, h * 0.58)
    nvgFillColor(vg, nvgRGBA(223, 193, 134, 255))
    nvgFill(vg)
    nvgBeginPath(vg)
    nvgCircle(vg, px, y + h * 0.5, h * 0.34)
    nvgFillColor(vg, Theme.Nvg(C.paper, 255))
    nvgFill(vg)
end

-- ---------------------------------------------------------------------------
-- NanoVG 图片加载与旋转绘制缓存
-- ---------------------------------------------------------------------------
local imgCache = {}

function M.GetImage(vg, path)
    if not vg or not path or path == "" then return 0, 0, 0 end
    local rec = imgCache[path]
    if rec then
        if not rec.ready and rec.handle > 0 and nvgImageSize then
            local ok, iw, ih = pcall(nvgImageSize, vg, rec.handle)
            if ok and iw and iw > 0 and ih and ih > 0 then
                rec.w, rec.h = iw, ih
                if iw > 16 and ih > 16 then
                    rec.ready = true
                end
            end
        end
        return rec.handle, rec.w, rec.h
    end
    local ok, handle = pcall(nvgCreateImage, vg, path, 0)
    if ok and handle and handle > 0 then
        local iw, ih = 0, 0
        if nvgImageSize then
            local okS, w0, h0 = pcall(nvgImageSize, vg, handle)
            if okS and w0 and w0 > 0 then iw, ih = w0, h0 end
        end
        imgCache[path] = { handle = handle, w = iw, h = ih, ready = (iw > 16 and ih > 16) }
        return handle, iw, ih
    end
    imgCache[path] = { handle = 0, w = 0, h = 0 }
    return 0, 0, 0
end

function M.ImageBox(vg, path, cx, cy, boxW, boxH, rot90, alpha, tint, maxStretch)
    local h, iw, ih = M.GetImage(vg, path)
    if not h or h <= 0 or not nvgImagePattern then return false end
    rot90 = (floor(tonumber(rot90) or 0) % 4 + 4) % 4
    local swap = (rot90 % 2) == 1
    local availW = swap and boxH or boxW
    local availH = swap and boxW or boxH
    local dw, dh = availW, availH
    if iw > 0 and ih > 0 then
        local sc = min(availW / iw, availH / ih)
        dw, dh = iw * sc, ih * sc
        if maxStretch and maxStretch > 1.0 then
            dw = min(availW, dw * maxStretch)
            dh = min(availH, dh * maxStretch)
        end
    end

    nvgSave(vg)
    nvgTranslate(vg, cx, cy)
    if rot90 ~= 0 then
        nvgRotate(vg, rot90 * (math.pi * 0.5))
    end
    local pnt
    if tint and nvgImagePatternTinted then
        pnt = nvgImagePatternTinted(vg, -dw * 0.5, -dh * 0.5, dw, dh, 0, h, tint)
    else
        pnt = nvgImagePattern(vg, -dw * 0.5, -dh * 0.5, dw, dh, 0, h, alpha or 1.0)
    end
    nvgBeginPath(vg)
    nvgRect(vg, -dw * 0.5, -dh * 0.5, dw, dh)
    nvgFillPaint(vg, pnt)
    nvgFill(vg)
    nvgRestore(vg)
    return true
end

function M.ImageCover(vg, path, x, y, w, h, alignY, alpha)
    local handle, iw, ih = M.GetImage(vg, path)
    if not handle or handle <= 0 or not nvgImagePattern then return x, y, w, h, false end
    local tw, th = (iw > 0 and iw or 720), (ih > 0 and ih or 1280)
    local sc = max(w / tw, h / th)
    local dw, dh = tw * sc, th * sc
    local ox = x + (w - dw) * 0.5
    local oy = y + (h - dh) * (alignY or 0.5)

    nvgSave(vg)
    if nvgIntersectScissor then
        nvgIntersectScissor(vg, x, y, w, h)
    end
    local pnt = nvgImagePattern(vg, ox, oy, dw, dh, 0, handle, alpha or 1.0)
    nvgBeginPath(vg)
    nvgRect(vg, x, y, w, h)
    nvgFillPaint(vg, pnt)
    nvgFill(vg)
    nvgRestore(vg)
    return ox, oy, dw, dh, true
end

local function drawSlicePatch(vg, handle, tw, th, sx0, sy0, sx1, sy1, dx, dy, dw, dh, stretchX, stretchY, alpha)
    if dw <= 0 or dh <= 0 then return end
    if stretchX and (sx1 - sx0) > 2 then sx0 = sx0 + 0.5; sx1 = sx1 - 0.5 end
    if stretchY and (sy1 - sy0) > 2 then sy0 = sy0 + 0.5; sy1 = sy1 - 0.5 end
    local sw, sh = max(1, sx1 - sx0), max(1, sy1 - sy0)
    local scx, scy = dw / sw, dh / sh
    local pnt = nvgImagePattern(vg, dx - sx0 * scx, dy - sy0 * scy, tw * scx, th * scy, 0, handle, alpha)
    nvgBeginPath(vg)
    nvgRect(vg, dx, dy, dw, dh)
    nvgFillPaint(vg, pnt)
    nvgFill(vg)
end

-- 无缝九宫格贴图框（关闭接缝抗锯齿 + 由内向外 + 拉伸轴 UV 内缩 0.5px + 非对称切边支持）
function M.NineSlice(vg, path, x, y, w, h, spec, alpha)
    local handle, iw, ih = M.GetImage(vg, path)
    if not handle or handle <= 0 or iw <= 16 or ih <= 16 or not nvgImagePattern then
        drawPlainPlaque(vg, x, y, w, h, 8)
        return false
    end
    spec = type(spec) == "table" and spec or { dstX = tonumber(spec) or 16, dstY = tonumber(spec) or 16 }
    local sxL = tonumber(spec.srcL) or tonumber(spec.srcX) or tonumber(spec.dstX) or 28
    local sxR = tonumber(spec.srcR) or tonumber(spec.srcX) or tonumber(spec.dstX) or 28
    local syT = tonumber(spec.srcT) or tonumber(spec.srcY) or tonumber(spec.dstY) or 28
    local syB = tonumber(spec.srcB) or tonumber(spec.srcY) or tonumber(spec.dstY) or 28
    if sxL + sxR >= iw - 2 then
        local sc = (iw - 2) / max(1, sxL + sxR)
        sxL, sxR = sxL * sc, sxR * sc
    end
    if syT + syB >= ih - 2 then
        local sc = (ih - 2) / max(1, syT + syB)
        syT, syB = syT * sc, syB * sc
    end

    local dxL = tonumber(spec.dstL) or tonumber(spec.dstX) or 16
    local dxR = tonumber(spec.dstR) or tonumber(spec.dstX) or 16
    local dyT = tonumber(spec.dstT) or tonumber(spec.dstY) or 16
    local dyB = tonumber(spec.dstB) or tonumber(spec.dstY) or 16
    if dxL + dxR > w * 0.88 then
        local sc = (w * 0.88) / max(1, dxL + dxR)
        dxL, dxR = dxL * sc, dxR * sc
    end
    if dyT + dyB > h * 0.88 then
        local sc = (h * 0.88) / max(1, dyT + dyB)
        dyT, dyB = dyT * sc, dyB * sc
    end
    dxL, dxR, dyT, dyB = floor(dxL), floor(dxR), floor(dyT), floor(dyB)

    local a = alpha or 1.0
    local cx, cy, cw, ch = x + dxL, y + dyT, max(0, w - dxL - dxR), max(0, h - dyT - dyB)

    nvgSave(vg)
    if nvgShapeAntiAlias then nvgShapeAntiAlias(vg, 0) end
    -- 由内向外绘制：中心 -> 四边 -> 四角
    drawSlicePatch(vg, handle, iw, ih, sxL, syT, iw - sxR, ih - syB, cx, cy, cw, ch, true, true, a)
    drawSlicePatch(vg, handle, iw, ih, 0, syT, sxL, ih - syB, x, cy, dxL, ch, false, true, a)
    drawSlicePatch(vg, handle, iw, ih, iw - sxR, syT, iw, ih - syB, x + w - dxR, cy, dxR, ch, false, true, a)
    drawSlicePatch(vg, handle, iw, ih, sxL, 0, iw - sxR, syT, cx, y, cw, dyT, true, false, a)
    drawSlicePatch(vg, handle, iw, ih, sxL, ih - syB, iw - sxR, ih, cx, y + h - dyB, cw, dyB, true, false, a)
    drawSlicePatch(vg, handle, iw, ih, 0, 0, sxL, syT, x, y, dxL, dyT, false, false, a)
    drawSlicePatch(vg, handle, iw, ih, iw - sxR, 0, iw, syT, x + w - dxR, y, dxR, dyT, false, false, a)
    drawSlicePatch(vg, handle, iw, ih, 0, ih - syB, sxL, ih, x, y + h - dyB, dxL, dyB, false, false, a)
    drawSlicePatch(vg, handle, iw, ih, iw - sxR, ih - syB, iw, ih, x + w - dxR, y + h - dyB, dxR, dyB, false, false, a)
    nvgRestore(vg)

    if type(path) == "string" and (path:find("panel_jade_modal", 1, true) or path:find("card_jade_item", 1, true)) then
        local isModal = path:find("panel_jade_modal", 1, true) ~= nil
        local ins = isModal and 9 or 6
        local gx, gy = x + ins, y + ins
        local gw, gh = max(0, w - ins * 2), max(0, h - ins * 2)
        if gw > 12 and gh > 12 then
            local aTop = floor((isModal and 56 or 46) * a + 0.5)
            local aBot = floor((isModal and 34 or 28) * a + 0.5)
            local aRad = floor((isModal and 48 or 38) * a + 0.5)
            local aLine = floor((isModal and 44 or 36) * a + 0.5)
            nvgSave(vg)
            if nvgLinearGradient then
                local lg = nvgLinearGradient(vg, gx, gy, gx, gy + gh,
                    nvgRGBA(48, 108, 96, aTop),
                    nvgRGBA(12, 26, 26, aBot))
                nvgBeginPath(vg)
                nvgRoundedRect(vg, gx, gy, gw, gh, isModal and 6 or 4)
                nvgFillPaint(vg, lg)
                nvgFill(vg)
            end
            if nvgRadialGradient then
                local rx, ry = gx + gw * 0.5, gy + gh * 0.14
                local rr = max(gw * 0.65, gh * 0.55)
                local rg = nvgRadialGradient(vg, rx, ry, 8, rr,
                    nvgRGBA(74, 168, 138, aRad),
                    nvgRGBA(34, 88, 76, 0))
                nvgBeginPath(vg)
                nvgRoundedRect(vg, gx, gy, gw, gh, isModal and 6 or 4)
                nvgFillPaint(vg, rg)
                nvgFill(vg)
            end
            if gw > dxL + dxR + 8 then
                nvgBeginPath(vg)
                nvgRect(vg, x + dxL, gy + 1, gw - max(0, (dxL + dxR) - ins * 2), 1.5)
                nvgFillColor(vg, nvgRGBA(122, 214, 184, aLine))
                nvgFill(vg)
            end
            nvgRestore(vg)
        end
    end
    return true
end

-- 细金折线指引 + 方案二墨玉香槟金铭牌（让开画面主体，放至低干扰区）
function M.CalloutPlaque(vg, opts)
    local px, py, pw, ph = floor(opts.x), floor(opts.y), floor(opts.w), floor(opts.h)
    local tx, ty = opts.tx, opts.ty
    local bx, by = opts.bx, opts.by

    if tx and ty then
        local cx, cy = px + pw * 0.5, py + ph * 0.5
        local refX, refY = bx or tx, by or ty
        local dx, dy = refX - cx, refY - cy
        local ax, ay = cx, cy
        if math.abs(dx) / max(1, pw) > math.abs(dy) / max(1, ph) then
            ax = (dx >= 0) and (px + pw - 4) or (px + 4)
            ay = cy
        else
            ax = cx
            ay = (dy >= 0) and (py + ph - 4) or (py + 4)
        end

        nvgSave(vg)
        if nvgLineCap and NVG_ROUND then nvgLineCap(vg, NVG_ROUND) end
        if nvgLineJoin and NVG_ROUND then nvgLineJoin(vg, NVG_ROUND) end
        local function strokeGuide(col, lw)
            nvgBeginPath(vg)
            nvgMoveTo(vg, ax, ay)
            if bx and by then nvgLineTo(vg, bx, by) end
            nvgLineTo(vg, tx, ty)
            nvgStrokeColor(vg, col)
            nvgStrokeWidth(vg, lw)
            nvgStroke(vg)
        end
        strokeGuide(nvgRGBA(10, 14, 12, 195), 2.8)
        strokeGuide(nvgRGBA(226, 200, 144, 236), 1.35)
        nvgRestore(vg)

        if nvgRadialGradient then
            local gp = nvgRadialGradient(vg, tx, ty, 2, 16, nvgRGBA(88, 214, 152, 130), nvgRGBA(88, 214, 152, 0))
            nvgBeginPath(vg)
            nvgCircle(vg, tx, ty, 16)
            nvgFillPaint(vg, gp)
            nvgFill(vg)
        end
        if not M.ImageBox(vg, "Textures/UI/pin_jade_gold.png", tx, ty, 18, 18, 0, 1.0) then
            nvgBeginPath(vg)
            nvgCircle(vg, tx, ty, 4)
            nvgFillColor(vg, Theme.Nvg(C.jade, 255))
            nvgFill(vg)
        end
    end

    M.RoundRect(vg, px + 3, py + 4, pw - 6, ph - 4, 8, nvgRGBA(0, 0, 0, 115))
    M.NineSlice(vg, "Textures/UI/card_jade_item.png", px, py, pw, ph, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 1.0)
    M.TextFit(vg, px + pw * 0.5, py + ph * 0.36, opts.title or "", pw - 24, 13, C.gold, "c", "m", "serif", "bold")
    M.TextFit(vg, px + pw * 0.5, py + ph * 0.70, opts.sub or "", pw - 24, 10, C.paper2, "c", "m", "serif", "normal")

    if opts.showDot then
        nvgBeginPath(vg)
        nvgCircle(vg, px + pw - 7, py + 7, 4.5)
        nvgFillColor(vg, Theme.Nvg(opts.dotColor or C.danger, 255))
        nvgFill(vg)
    end
    return { x = px, y = py, w = pw, h = ph }
end

return M
