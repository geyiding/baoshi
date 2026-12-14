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

function M.PlaqueBox(vg, x, y, w, h, rad)
    rad = rad or 10
    nvgBeginPath(vg)
    nvgRoundedRect(vg, x, y + 2, w, h, rad)
    nvgFillColor(vg, nvgRGBA(0, 0, 0, 110))
    nvgFill(vg)

    nvgBeginPath(vg)
    nvgRoundedRect(vg, x, y, w, h, rad)
    nvgFillPaint(vg, nvgLinearGradient(vg, x, y, x, y + h, nvgRGBA(36, 28, 22, 240), nvgRGBA(20, 15, 12, 245)))
    nvgFill(vg)
    nvgStrokeColor(vg, nvgRGBA(201, 166, 107, 95))
    nvgStrokeWidth(vg, 1)
    nvgStroke(vg)
end

function M.PaperCard(vg, x, y, w, h, rad)
    rad = rad or 10
    nvgBeginPath(vg)
    nvgRoundedRect(vg, x, y + 3, w, h, rad)
    nvgFillColor(vg, nvgRGBA(0, 0, 0, 125))
    nvgFill(vg)

    nvgBeginPath(vg)
    nvgRoundedRect(vg, x, y, w, h, rad)
    nvgFillPaint(vg, nvgLinearGradient(vg, x, y, x, y + h, nvgRGBA(243, 236, 222, 252), nvgRGBA(229, 219, 199, 252)))
    nvgFill(vg)
    nvgStrokeColor(vg, nvgRGBA(168, 134, 82, 165))
    nvgStrokeWidth(vg, 1.2)
    nvgStroke(vg)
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
            nvgFillColor(vg, nvgRGBA(235, 225, 207, 45))
        end
        nvgFill(vg)
    end
end

function M.GaugeBar(vg, x, y, w, h, val, sweetLo, sweetHi)
    val = max(0, min(1, val))
    M.RoundRect(vg, x, y, w, h, h * 0.5, nvgRGBA(18, 14, 12, 230), nvgRGBA(201, 166, 107, 90), 1)
    -- 交棱甜区高亮
    local sx = x + sweetLo * w
    local sw = max(6, (sweetHi - sweetLo) * w)
    nvgBeginPath(vg)
    nvgRoundedRect(vg, sx, y + 1, sw, h - 2, 3)
    nvgFillColor(vg, nvgRGBA(90, 195, 135, 115))
    nvgFill(vg)

    -- 当前进度条
    local fw = max(0, val * w)
    if fw > 2 then
        nvgBeginPath(vg)
        nvgRoundedRect(vg, x + 1, y + 1, max(4, fw - 2), h - 2, (h - 2) * 0.5)
        local inSweet = (val >= sweetLo and val <= sweetHi)
        local over = (val > sweetHi)
        local col = over and C.danger or (inSweet and C.jade or C.gold)
        nvgFillColor(vg, Theme.Nvg(col, 215))
        nvgFill(vg)
    end

    -- 指针
    local px = x + val * w
    nvgBeginPath(vg)
    nvgRoundedRect(vg, px - 2, y - 3, 4, h + 6, 2)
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

return M
