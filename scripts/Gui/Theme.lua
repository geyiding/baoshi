-- 全局配色与字体家族：暖黑摄影棚 + 宣纸 + 黄铜 + 朱砂印
local UI = require("urhox-libs/UI")

local M = {}

M.C = {
    bg = { 10, 12, 11, 255 },
    bgJade = { 7, 10, 10, 255 },
    panel = { 21, 29, 27, 244 },
    panel2 = { 28, 38, 35, 246 },
    paper = { 244, 237, 222, 255 },
    paper2 = { 232, 222, 202, 255 },
    ink = { 34, 32, 28, 255 },
    text = { 244, 238, 225, 255 },
    text2 = { 196, 186, 166, 255 },
    text3 = { 142, 134, 118, 255 },
    gold = { 223, 193, 134, 255 },
    goldDim = { 223, 193, 134, 115 },
    jade = { 66, 196, 138, 255 },
    cinnabar = { 166, 42, 46, 255 },
    cinnabar2 = { 196, 62, 52, 255 },
    warn = { 238, 148, 126, 255 },
    danger = { 216, 68, 62, 255 },
    line = { 223, 193, 134, 46 },
    line2 = { 223, 193, 134, 130 },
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
