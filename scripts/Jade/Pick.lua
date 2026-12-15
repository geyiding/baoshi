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
    elseif kind == "plaque" then
        for ix = -3, 3 do
            for iz = -4, 4 do
                for _, y in ipairs({ -0.10, 0.0, 0.10 }) do
                    P[#P + 1] = V(ix / 3.0 * 0.56, y, iz / 4.0 * 0.85)
                end
            end
        end
    elseif kind == "carving" then
        for ix = -3, 3 do
            for iz = -4, 4 do
                for _, y in ipairs({ -0.12, 0.0, 0.12 }) do
                    P[#P + 1] = V(ix / 3.0 * 0.62, y, iz / 4.0 * 0.86)
                end
            end
        end
    elseif kind == "seal" then
        for ix = -2, 2 do
            for iz = -3, 3 do
                for _, y in ipairs({ -0.26, 0.0, 0.26 }) do
                    P[#P + 1] = V(ix / 2.0 * 0.42, y, iz / 3.0 * 0.80)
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
    elseif kind == "plaque" or kind == "seal" or kind == "carving" then
        local bx = kind == "plaque" and 0.62 or (kind == "carving" and 0.70 or 0.46)
        local bz = kind == "plaque" and 0.92 or (kind == "carving" and 0.95 or 0.86)
        local cr = kind == "plaque" and 0.09 or (kind == "carving" and 0.12 or 0.05)
        local L = {}
        local corners = {
            { bx - cr, bz - cr, 0 },
            { -(bx - cr), bz - cr, PI * 0.5 },
            { -(bx - cr), -(bz - cr), PI },
            { bx - cr, -(bz - cr), PI * 1.5 },
        }
        for _, c in ipairs(corners) do
            for i = 0, 8 do
                local a = c[3] + (i / 8.0) * (PI * 0.5)
                L[#L + 1] = { c[1] + cos(a) * cr, c[2] + sin(a) * cr }
            end
        end
        loops[1] = L
    else
        loops[1] = circ(1.0, 0.75)
    end
    return loops
end

M.HALF_T = { bangle = 0.18, buckle = 0.16, cabochon = 0.0, plaque = 0.16, seal = 0.36, carving = 0.18 }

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
        stone = rough.stone or "jade",
        zhong = rough.zhong,
        hue = rough.hue,
        green = green,
        cotton = st.cotton,
        cracked = cracked,
        phenom = rough.phenom,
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
    local list = JadeData.ProductsForStone(rough.stone)
    for _, k in ipairs(list) do
        out[k] = M.BestPlacement(rough, fieldB, cut, k)
    end
    return out
end

function M.Footprint(kind)
    local mm = (JadeData.PRODUCTS[kind] and JadeData.PRODUCTS[kind].mm) or 40
    local s = mm / M.JADE_UNIT_MM
    if kind == "bangle" then
        return { rOut = 1.17 * s, rIn = 0.83 * s }
    elseif kind == "buckle" then
        return { rOut = 1.0 * s, rIn = 0.0 }
    elseif kind == "plaque" then
        return { rOut = 1.10 * s, rIn = 0.0 }
    elseif kind == "seal" then
        return { rOut = 0.96 * s, rIn = 0.0 }
    elseif kind == "carving" then
        return { rOut = 1.12 * s, rIn = 0.0 }
    else
        return { rOut = 0.94 * s, rIn = 0.0 }
    end
end

--- 判断切面上两件取料位置是否不重叠（支持手镯中心“取镯出芯”嵌套）
function M.CanCoexist(itemA, itemB, cutN)
    local u, v = M.FaceBasis(cutN)
    local dx = itemA.f.x - itemB.f.x
    local dy = itemA.f.y - itemB.f.y
    local dz = itemA.f.z - itemB.f.z
    local du = dx * u.x + dy * u.y + dz * u.z
    local dv = dx * v.x + dy * v.y + dz * v.z
    local dist = sqrt(du * du + dv * dv)
    local fpA = M.Footprint(itemA.kind)
    local fpB = M.Footprint(itemB.kind)
    if dist >= (fpA.rOut + fpB.rOut + 0.015) then
        return true
    end
    if itemA.kind == "bangle" and itemB.kind ~= "bangle" and fpA.rIn > fpB.rOut then
        return (dist + fpB.rOut) <= (fpA.rIn - 0.02)
    end
    if itemB.kind == "bangle" and itemA.kind ~= "bangle" and fpB.rIn > fpA.rOut then
        return (dist + fpA.rOut) <= (fpB.rIn - 0.02)
    end
    return false
end

--- 在切面及已有手镯空心处寻找指定形制的最佳非重叠空位
function M.FindFreeSpot(rough, fieldB, cut, kind, existingItems)
    local n, d = cut.n, cut.d
    local u, v = M.FaceBasis(n)
    local c0 = Poly.Scale3(n, d)
    local best = nil

    local function testPos(f)
        local cand = { kind = kind, f = f }
        for _, it in ipairs(existingItems or {}) do
            if not M.CanCoexist(cand, it, n) then return end
        end
        local mat = M.PickMatrix(kind, n, f)
        local e = M.EvalPick(rough, fieldB, kind, mat, true)
        if e.fit <= 0.985 then return end
        local score = e.value + e.fit * 10.0
        if not best or score > best.score then
            best = { score = score, f = f, e = e, M = mat }
        end
    end

    -- 优先尝试手镯空心“取镯出芯”
    if kind ~= "bangle" then
        for _, it in ipairs(existingItems or {}) do
            if it.kind == "bangle" then
                testPos(V(it.f.x, it.f.y, it.f.z))
            end
        end
    end

    local R = fieldB.R0 or 0.9
    for i = -4, 4 do
        for j = -4, 4 do
            local f = Poly.Add3(
                Poly.Add3(c0, Poly.Scale3(u, (i / 4.0) * R * 0.82)),
                Poly.Scale3(v, (j / 4.0) * R * 0.82)
            )
            testPos(f)
        end
    end

    if best then
        best.M = M.PickMatrix(kind, n, best.f)
        best.e = M.EvalPick(rough, fieldB, kind, best.M, false)
    end
    return best
end

return M
