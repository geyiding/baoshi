-- 翡翠取料纯计算：成品摆放矩阵、成品体积采样、最佳位置
local Poly = require("Gem/Poly")
local JadeData = require("Data/JadeData")
local Judge = require("Core/Judge")

local M = {}

local sin, cos, abs, min, sqrt, PI = math.sin, math.cos, math.abs, math.min, math.sqrt, math.pi
local V = Poly.V3

M.JADE_UNIT_MM = 50.0

local LOCAL_PTS = {}

function M.LocalPts(kind)
    if LOCAL_PTS[kind] then return LOCAL_PTS[kind] end
    local P = {}
    if kind == "bangle" then
        local offsets = { { 0, 0 }, { 0.1, 0 }, { -0.1, 0 }, { 0, 0.1 }, { 0, -0.1 } }
        for i = 0, 39 do
            local a = i / 40.0 * PI * 2.0
            local ca, sa = cos(a), sin(a)
            for _, off in ipairs(offsets) do
                P[#P + 1] = V(ca * (1.0 + off[1]), off[2], sa * (1.0 + off[1]))
            end
        end
    elseif kind == "buckle" then
        for i = 0, 27 do
            local a = i / 28.0 * PI * 2.0
            local ca, sa = cos(a), sin(a)
            for _, r in ipairs({ 0.38, 0.62, 0.9 }) do
                for _, dy in ipairs({ -0.08, 0.08 }) do
                    P[#P + 1] = V(ca * r, dy, sa * r)
                end
            end
        end
    else
        for i = -4, 4 do
            for k = -4, 4 do
                for _, y in ipairs({ 0.05, 0.22, 0.38 }) do
                    local x = i / 4.4
                    local z = k / 4.4 * 0.75
                    if (x * x) + (y / 0.5) ^ 2 + (z / 0.75) ^ 2 < 0.95 then
                        P[#P + 1] = V(x, y, z)
                    end
                end
            end
        end
    end
    LOCAL_PTS[kind] = P
    return P
end

function M.Outline(kind)
    local loops = {}
    local function circ(r, sz)
        sz = sz or 1.0
        local L = {}
        for i = 0, 96 do
            local a = i / 96.0 * PI * 2.0
            L[#L + 1] = { cos(a) * r, sin(a) * r * sz }
        end
        return L
    end
    if kind == "bangle" then
        loops[1] = circ(1.17)
        loops[2] = circ(0.83)
    elseif kind == "buckle" then
        loops[1] = circ(1.0)
        loops[2] = circ(0.32)
    else
        loops[1] = circ(1.0, 0.75)
    end
    return loops
end

M.HALF_T = { bangle = 0.18, buckle = 0.16, cabochon = 0.0 }

function M.FaceBasis(n)
    local t1 = abs(n.x) > 0.8 and V(0, 1, 0) or V(1, 0, 0)
    local d = Poly.Dot3(t1, n)
    local u = Poly.Norm3(Poly.Sub3(t1, Poly.Scale3(n, d)))
    return u, Poly.Cross3(u, n)
end

-- 面上一点 f（毛料坐标）-> 成品局部 -> 毛料 4x4 矩阵
function M.PickMatrix(kind, n, f, rotA)
    rotA = rotA or 0.0
    local mm = JadeData.PRODUCTS[kind].mm
    local s = mm / M.JADE_UNIT_MM
    local u, v = M.FaceBasis(n)
    if rotA ~= 0.0 then
        local c, sn = cos(rotA), sin(rotA)
        local u2 = Poly.Add3(Poly.Scale3(u, c), Poly.Scale3(v, sn))
        local v2 = Poly.Add3(Poly.Scale3(v, c), Poly.Scale3(u, -sn))
        u, v = u2, v2
    end
    local c = Poly.Add3(f, Poly.Scale3(n, (M.HALF_T[kind] + 0.03) * s))
    local T = Poly.MatTranslation(c.x, c.y, c.z)
    local R = Poly.MatBasis(u, n, v)
    local S = Poly.MatScale(s, s, s)
    return Poly.MatMul(Poly.MatMul(T, R), S)
end

function M.EvalPick(rough, fieldB, kind, mat, fast)
    local P = M.LocalPts(kind)
    local pts = {}
    local inside = 0
    local cr = rough.crack
    local crPos, crNeg = 0, 0
    local stride = fast and 2 or 1
    local sampledPts = 0
    for idx = 1, #P do
        local p = P[idx]
        local q = Poly.ApplyMat4(p, mat)
        if fieldB:Sample(q.x, q.y, q.z) > 0.04 then
            inside = inside + 1
        end
        if (idx - 1) % stride == 0 then
            sampledPts = sampledPts + 1
            pts[sampledPts] = { q.x, q.y, q.z }
        end
        if cr then
            local cx, cy, cz = cr.n[1] * cr.d, cr.n[2] * cr.d, cr.n[3] * cr.d
            local dx, dy, dz = q.x - cx, q.y - cy, q.z - cz
            if sqrt(dx * dx + dy * dy + dz * dz) < cr.r then
                local sd = cr.n[1] * q.x + cr.n[2] * q.y + cr.n[3] * q.z - cr.d
                if sd > 0 then crPos = crPos + 1 else crNeg = crNeg + 1 end
            end
        end
    end
    local fit = inside / #P
    if fast and fit <= 0.985 then
        return { fit = fit, green = 0, cotton = rough.J.cotton, cracked = (crPos > 0 and crNeg > 0), value = 0, words = {} }
    end
    local st = JadeData.SampleStats(rough, pts)
    local green = min(1.0, st.green * 0.55 + st.gmax * 0.45)
    local cracked = (crPos > 0 and crNeg > 0)
    local j = Judge.JudgeJade({
        zhong = rough.zhong,
        hue = rough.hue,
        green = green,
        cotton = st.cotton,
        cracked = cracked,
        polish = 1.0,
        shape = 1.0,
        product = kind,
    })
    return {
        fit = fit,
        green = green,
        cotton = st.cotton,
        cracked = cracked,
        value = fit > 0.985 and j.value or 0,
        words = j.words,
    }
end

function M.BestPlacement(rough, fieldB, cut, kind)
    local n, d = cut.n, cut.d
    local u, v = M.FaceBasis(n)
    local c0 = Poly.Scale3(n, d)
    local best = { value = -1 }
    local R = fieldB.R0 or 0.9
    for i = -4, 4 do
        for j = -4, 4 do
            local f = Poly.Add3(
                Poly.Add3(c0, Poly.Scale3(u, (i / 4.0) * R * 0.8)),
                Poly.Scale3(v, (j / 4.0) * R * 0.8)
            )
            local mat = M.PickMatrix(kind, n, f)
            local e = M.EvalPick(rough, fieldB, kind, mat, true)
            local score = e.value + e.fit * 10.0
            if score > best.value then
                best = { value = score, f = f, e = e }
            end
        end
    end
    if best.f then
        local fullE = M.EvalPick(rough, fieldB, kind, M.PickMatrix(kind, n, best.f), false)
        best.e = fullE
        best.value = fullE.value + fullE.fit * 10.0
    end
    return best
end

function M.BestPlacements(rough, fieldB, cut)
    local out = {}
    for k in pairs(JadeData.PRODUCTS) do
        out[k] = M.BestPlacement(rough, fieldB, cut, k)
    end
    return out
end

return M
