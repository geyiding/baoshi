-- 全局配色与字体家族：暖黑摄影棚 + 宣纸 + 黄铜 + 朱砂印
local UI = require("urhox-libs/UI")

local M = {}

M.C = {
    bg = { 11, 9, 8, 255 },
    bgJade = { 7, 9, 10, 255 },
    panel = { 24, 19, 16, 240 },
    panel2 = { 36, 28, 23, 244 },
    paper = { 241, 233, 219, 255 },
    paper2 = { 229, 219, 199, 255 },
    ink = { 42, 33, 27, 255 },
    text = { 244, 236, 222, 255 },
    text2 = { 192, 178, 156, 255 },
    text3 = { 140, 126, 108, 255 },
    gold = { 201, 166, 107, 255 },
    goldDim = { 201, 166, 107, 110 },
    jade = { 62, 178, 124, 255 },
    cinnabar = { 163, 38, 46, 255 },
    cinnabar2 = { 194, 56, 48, 255 },
    warn = { 238, 148, 126, 255 },
    danger = { 216, 68, 62, 255 },
    line = { 235, 225, 207, 38 },
    line2 = { 201, 166, 107, 110 },
}

M.FONTS = {
    { family = "sans", weights = { normal = "Fonts/MiSans-Regular.ttf", bold = "Fonts/MiSans-Bold.ttf" } },
    { family = "serif", weights = { normal = "Fonts/BSSerif-Regular.ttf", bold = "Fonts/BSSerif-SemiBold.ttf" } },
    { family = "brush", weights = { normal = "Fonts/BSBrush.ttf" } },
}

local ok1, SerifChars = pcall(require, "Gui/SerifChars")
local ok2, BrushChars = pcall(require, "Gui/BrushChars")
local serifSet = ok1 and SerifChars or nil
local brushSet = ok2 and BrushChars or nil

local function has(set, s)
    if not set then return false end
    for _, c in utf8.codes(s or "") do
        if c > 127 and not set[c] then return false end
    end
    return true
end

function M.SerifHas(s)
    return has(serifSet, s)
end

function M.Family(s, prefer)
    prefer = prefer or "serif"
    if prefer == "sans" then return "sans" end
    if prefer == "brush" then
        if has(brushSet, s) then return "brush" end
        prefer = "serif"
    end
    if has(serifSet, s) then return prefer end
    return "sans"
end

function M.Nvg(c, a)
    c = c or M.C.text
    return nvgRGBA(c[1], c[2], c[3], a or c[4] or 255)
end

function M.Font(vg, family, weight, size)
    nvgFontFace(vg, UI.Theme.FontFace(family or "serif", weight or "normal"))
    nvgFontSize(vg, UI.Theme.FontSize(size))
end

return M
