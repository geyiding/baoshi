-- 排石 / 压珠交互（光环镶与网球手链共用）
-- 排石：点空座落下当前配石，点已镶座换成当前配石；「一键铺满」按库存把空座补齐
-- 压珠：手指沿着一圈石座来回划，经过哪座就给哪座起珠；每座压到 1 即牢（再划只吃三成力），压过 1.45 算压过头
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Audio = require("Core/Audio")
local Task = require("Core/Task")
local Store = require("Core/Store")
local MultiData = require("Data/MultiData")

---@class PaveCtl
---@field pave any
---@field group string
---@field sparks any
---@field center string|nil
---@field sel string
---@field phase string
---@field drops table
---@field pts any
---@field pitch number
local M = {}
M.__index = M

local C = Theme.C
local sqrt, min, max, floor = math.sqrt, math.min, math.max, math.floor

-- pave: Multi.CreatePave 的返回；opts: { group = Task 组名, sparks = Fx.Puffs, center = 主石种类 }
---@param pave any
---@param opts? table
---@return PaveCtl
function M.new(pave, opts)
    opts = opts or {}
    return setmetatable({
        pave = pave,
        group = opts.group or "pave",
        sparks = opts.sparks,
        center = opts.center,
        sel = opts.sel or "diamond",
        phase = "pave",
        drops = {},
        pts = nil,
        pitch = 24,
    }, M)
end

function M:Used(sp)
    local c = 0
    for i = 1, self.pave.n do
        if self.pave.seats[i] == sp then c = c + 1 end
    end
    return c
end

function M:Avail(sp)
    return MultiData.Count(Store.state, sp) - self:Used(sp)
end

function M:AllFilled()
    return self.pave:FilledCount() >= self.pave.n
end

local function dropIn(self, i, delay)
    local g = self.pave.gems[i]
    if not g then return end
    local p0 = self.pave:SeatLocal(i)
    local h = self.pave.seatR * 5.0
    g.node.position = Vector3(p0.x, p0.y + h, p0.z)
    local pave = self.pave
    Task.Run(self.group, function()
        if delay and delay > 0 then Task.Sleep(delay) end
        Task.Tween(0.2, function(k)
            local gg = pave.gems[i]
            if gg and gg.node then gg.node.position = Vector3(p0.x, p0.y + h * (1 - k) * (1 - k), p0.z) end
        end)
        local gg = pave.gems[i]
        if gg and gg.node then gg.node.position = p0 end
    end)
end

-- 返回 true 表示点中了座位
function M:TapSeat(x, y, w, h)
    if self.phase ~= "pave" then return false end
    local idx, d, pitch = self.pave:PickSeat(x, y, w, h, Kit)
    if not idx or d > max(22, pitch * 0.75) then return false end
    local cur = self.pave:Get(idx)
    if cur == self.sel then
        self.pave:Set(idx, nil)
        Audio.Play("click", 0.6)
        return true
    end
    if self:Avail(self.sel) <= 0 then
        Kit.ShowToast(string.format("%s配石不够了 · 先补一包", MultiData.SHORT[self.sel] or ""), true)
        return true
    end
    self.pave:Set(idx, self.sel)
    dropIn(self, idx, 0)
    Audio.Play("drop", 0.55)
    return true
end

function M:FillAll()
    if self.phase ~= "pave" then return 0 end
    local avail = self:Avail(self.sel)
    local k = 0
    for i = 1, self.pave.n do
        if not self.pave:Get(i) and avail > 0 then
            self.pave:Set(i, self.sel)
            dropIn(self, i, k * 0.025)
            avail = avail - 1
            k = k + 1
        end
    end
    if k > 0 then Audio.Play("drop", 0.6) end
    if not self:AllFilled() then
        Kit.ShowToast(string.format("%s配石不够铺满 · 还差 %d 座", MultiData.SHORT[self.sel] or "", self.pave.n - self.pave:FilledCount()), true)
    end
    return k
end

function M:ClearAll()
    for i = 1, self.pave.n do self.pave:Set(i, nil) end
end

-- 开始压珠：从库存扣掉配石
function M:BeginBead()
    if not self:AllFilled() then return false end
    local counts = MultiData.CountsOf(self.pave.seats, self.pave.n)
    if not MultiData.Take(Store.state, counts) then
        Kit.ShowToast("配石库存不足", true)
        return false
    end
    Store.MarkDirty()
    self.phase = "bead"
    self.pave:SetAllBeads(0)
    return true
end

function M:BeadDone()
    for i = 1, self.pave.n do
        if (self.pave.prog[i] or 0) < 1.0 then return false end
    end
    return true
end

function M:BeadCount()
    local c = 0
    for i = 1, self.pave.n do
        if (self.pave.prog[i] or 0) >= 1.0 then c = c + 1 end
    end
    return c
end

-- 一段拖动（canvas 像素），按屏幕座距细分取样，免得快划时跳座
-- 透视下近处石座在屏幕上更疏，每座按自己的屏幕座距计进度，绕圈压得才匀
function M:BeadStroke(x0, y0, x1, y1, w, h, dt)
    if self.phase ~= "bead" then return false end
    local dx, dy = x1 - x0, y1 - y0
    local L = sqrt(dx * dx + dy * dy)
    if L < 0.5 then return false end
    local pave = self.pave
    local n = pave.n
    local _, _, _, pts = pave:PickSeat(-1e4, -1e4, w, h, Kit)
    local function localPitch(i)
        local a, b
        if pave.double then
            local ni = pave.nInner
            if i <= ni then
                a, b = pts[((i - 2) % ni) + 1], pts[(i % ni) + 1]
            else
                local j = i - ni
                a, b = pts[ni + ((j - 2) % ni) + 1], pts[ni + (j % ni) + 1]
            end
        else
            a, b = pts[((i - 2) % n) + 1], pts[(i % n) + 1]
        end
        if not a or not b then return 24 end
        return max(8, sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) * 0.5)
    end
    local function nearest(px, py)
        local best, bd = nil, 1e9
        for i = 1, n do
            local p = pts[i]
            if p then
                local d = (p[1] - px) ^ 2 + (p[2] - py) ^ 2
                if d < bd then best, bd = i, d end
            end
        end
        return best, sqrt(bd)
    end
    local i1 = nearest(x1, y1)
    local pitchHere = i1 and localPitch(i1) or 24
    -- 划得太快会打滑：每秒超过 12 个座距只算一半
    local speed = L / max(1e-3, dt or 0.016) / pitchHere
    local slip = speed > 12 and 0.5 or 1.0
    local steps = max(1, floor(L / (pitchHere * 0.33)) + 1)
    local seg = L / steps
    local hit = false
    for s = 1, steps do
        local t = s / steps
        local idx, d = nearest(x0 + dx * t, y0 + dy * t)
        if idx then
            local pi = localPitch(idx)
            if d < pi * 0.9 then
                -- 已压牢的座再划只吃三成力：绕圈补漏不伤石，原地反复搓才会压过头
                local cur = pave.prog[idx] or 0
                local inc = seg / pi * 0.6 * slip
                if cur >= 1.0 then inc = inc * 0.3 end
                pave:SetBead(idx, cur + inc)
                hit = true
                if self.sparks and math.random() < 0.25 then
                    self.sparks:Emit(pave:SeatWorld(idx), 2, { speed = 0.6, up = 0.4, life = 0.3 })
                end
            end
        end
    end
    return hit, slip < 1.0
end

function M:Craft()
    return MultiData.Craft(self.pave.prog, self.pave.n)
end

function M:Evaluate()
    return MultiData.Evaluate(self.pave.seats, self.pave.n, self.center)
end

-- 画座位提示：排石时空座画虚圈；压珠时画进度弧（金 = 未牢，绿 = 牢，红 = 压过头）
function M:Draw(vg, w, h)
    local pave = self.pave
    local _, _, pitch, pts = pave:PickSeat(-1e4, -1e4, w, h, Kit)
    local r = max(5, min(14, pitch * 0.42))
    for i = 1, pave.n do
        local p = pts[i]
        if p then
            if self.phase == "pave" then
                if not pave:Get(i) then
                    nvgBeginPath(vg)
                    nvgCircle(vg, p[1], p[2], r)
                    nvgStrokeColor(vg, Theme.Nvg(C.gold, 150))
                    nvgStrokeWidth(vg, 1.2)
                    nvgStroke(vg)
                end
            elseif self.phase == "bead" then
                local pr = pave.prog[i] or 0
                local col = pr > 1.45 and C.danger or (pr >= 1.0 and C.jade or C.gold)
                nvgBeginPath(vg)
                nvgArc(vg, p[1], p[2], r + 2, -math.pi * 0.5, -math.pi * 0.5 + math.pi * 2 * min(1, pr), NVG_CW or 2)
                nvgStrokeColor(vg, Theme.Nvg(col, pr >= 1.0 and 220 or 170))
                nvgStrokeWidth(vg, 2.0)
                nvgStroke(vg)
            end
        end
    end
end

return M
