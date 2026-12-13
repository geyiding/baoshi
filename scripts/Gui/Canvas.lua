-- 逻辑画布适配：竖屏撑满按 390 缩放；横屏/平板居中并留黑边
local M = {}

M.BASE_W, M.BASE_H = 390, 844

local scale = 1.0
local offsetX = 0.0
local canvasW = 390.0
local canvasH = 844.0

function M.Update()
    local w, h = graphics:GetWidth(), graphics:GetHeight()
    if w <= 0 or h <= 0 then return end
    if h >= w then
        scale = w / M.BASE_W
        canvasW = M.BASE_W
        canvasH = h / scale
        offsetX = 0
    else
        scale = h / M.BASE_H
        canvasW = M.BASE_W
        canvasH = M.BASE_H
        offsetX = (w / scale - M.BASE_W) * 0.5
    end
end

function M.Scale()
    M.Update()
    return scale
end

M.Update()

function M.OffsetX() return offsetX end
function M.Width() return canvasW end
function M.Height() return canvasH end
function M.ScaleFactor() return scale end

function M.Rect()
    local s = scale
    return math.floor(offsetX * s + 0.5), 0, math.floor(canvasW * s + 0.5), math.floor(canvasH * s + 0.5)
end

function M.Bars()
    local right = math.max(0, graphics:GetWidth() / scale - offsetX - canvasW)
    return offsetX, right
end

return M
