-- 翡翠取料纯计算：成品摆放矩阵、成品体积采样、最佳位置
local Poly = require("Gem/Poly")
local JadeField = require("Core/JadeField")
local JadeData = require("Data/JadeData")
local Judge = require("Core/Judge")

local M = {}

local sin, cos, abs, min, max, sqrt, PI = math.sin, math.cos, math.abs, math.min, math.max, math.sqrt, math.pi
local V = Poly.V3

M.JADE_UNIT_MM = 50.0

local LOCAL_PTS = {}

function M.LocalPts(kind)
    if LOCAL_PTS[kind] then return LOCAL_PTS[kind] end
    local P = {}
    if kind == "bangle" then
        local offsets = { { 0, 0 }, { 0.15, 0 }, { -0.15, 0 }, { 0, 0.15 }, { 0, -0.15 } }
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
            for _, r in ipairs({ 0.36, 0.68, 0.98 }) do
                for _, dy in ipairs({ -0.08, 0.08 }) do
                    P[#P + 1] = V(ca * r, dy, sa * r)
                end
            end
        end
    elseif kind == "plaque" then
        for ix = -3, 3 do
            for iz = -4, 4 do
                for _, y in ipairs({ -0.10, 0.0, 0.10 }) do
                    P[#P + 1] = V(ix / 3.0 * 0.60, y, iz / 4.0 * 0.89)
                end
            end
        end
    elseif kind == "carving" then
        for ix = -3, 3 do
            for iz = -4, 4 do
                for _, y in ipairs({ -0.12, 0.0, 0.12 }) do
                    P[#P + 1] = V(ix / 3.0 * 0.68, y, iz / 4.0 * 0.92)
                end
            end
        end
    elseif kind == "seal" then
        for ix = -2, 2 do
            for iz = -3, 3 do
                for _, y in ipairs({ -0.26, 0.0, 0.26 }) do
                    P[#P + 1] = V(ix / 2.0 * 0.45, y, iz / 3.0 * 0.84)
                end
            end
        end
    else
        for i = 0, 15 do
            local a = (i / 16.0) * PI * 2.0
            P[#P + 1] = V(cos(a) * 0.96, 0.02, sin(a) * 0.75 * 0.96)
        end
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

local OUTLINE_CACHE = {}

function M.Outline(kind)
    if OUTLINE_CACHE[kind] then return OUTLINE_CACHE[kind] end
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
    OUTLINE_CACHE[kind] = loops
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

local FLESH_MIN = 0.055

function M.EvalPick(rough, fieldB, kind, mat, fast)
    local P = M.LocalPts(kind)
    local mm = (JadeData.PRODUCTS[kind] and JadeData.PRODUCTS[kind].mm) or 40
    local s = mm / M.JADE_UNIT_MM
    local invS = s > 1e-6 and (1.0 / s) or 1.0
    local ux, uy, uz = mat[1] * invS, mat[2] * invS, mat[3] * invS
    local nx, ny, nz = mat[5] * invS, mat[6] * invS, mat[7] * invS
    local vx, vy, vz = mat[9] * invS, mat[10] * invS, mat[11] * invS
    local offN = ((M.HALF_T[kind] or 0.16) + 0.03) * s
    local fx0, fy0, fz0 = mat[13] - nx * offN, mat[14] - ny * offN, mat[15] - nz * offN

    local depthFn = fieldB.depthFn
    local cracks = JadeData.CracksOf(rough)
    local cSeed = rough and rough.J and rough.J.seed or 0
    local crPos, crNeg = {}, {}
    for ci = 1, #cracks do
        crPos[ci] = 0
        crNeg[ci] = 0
    end
    local function markCrackPt(qx, qy, qz)
        for ci = 1, #cracks do
            local cr = cracks[ci]
            local cx, cy, cz = cr.n[1] * cr.d, cr.n[2] * cr.d, cr.n[3] * cr.d
            local dx, dy, dz = qx - cx, qy - cy, qz - cz
            if sqrt(dx * dx + dy * dy + dz * dz) < cr.r then
                local sd = JadeField.CrackSD(qx, qy, qz, cr, cSeed)
                if sd > 0 then crPos[ci] = crPos[ci] + 1 else crNeg[ci] = crNeg[ci] + 1 end
            end
        end
    end

    -- 1. 轮廓边缘全周贴肉校验（杜绝金圈半悬空或压进黄沙皮壳）
    local loops = M.Outline(kind)
    local perimTot, perimIn = 0, 0
    local perimStride = fast and 4 or 2
    local backMul = (kind == "bangle" or kind == "buckle") and 1.15 or 1.80
    local backDepth = (M.HALF_T[kind] or 0.0) * backMul * s + 0.02
    local checkBack = (kind ~= "cabochon") and backDepth > 0.03
    for _, L in ipairs(loops) do
        for idx = 1, #L, perimStride do
            local pt = L[idx]
            local lx = fx0 + ux * (pt[1] * s) + vx * (pt[2] * s)
            local ly = fy0 + uy * (pt[1] * s) + vy * (pt[2] * s)
            local lz = fz0 + uz * (pt[1] * s) + vz * (pt[2] * s)
            perimTot = perimTot + 1
            local faceOk = (not depthFn or depthFn(lx, ly, lz) >= FLESH_MIN)
                and (fieldB:Sample(lx + nx * 0.03, ly + ny * 0.03, lz + nz * 0.03) > 0.02)
            local backOk = (not checkBack)
                or (fieldB:Sample(lx + nx * backDepth, ly + ny * backDepth, lz + nz * backDepth) > 0.02)
            if faceOk and backOk then
                perimIn = perimIn + 1
            end
            markCrackPt(lx + nx * 0.03, ly + ny * 0.03, lz + nz * 0.03)
        end
    end

    -- 2. 成品内部体积与料性/裂隙采样
    local pts = {}
    local inside = 0
    local stride = fast and 2 or 1
    local sampledPts = 0
    for idx = 1, #P do
        local p = P[idx]
        local q = Poly.ApplyMat4(p, mat)
        if fieldB:Sample(q.x, q.y, q.z) > 0.02 and (not depthFn or depthFn(q.x, q.y, q.z) >= 0.045) then
            inside = inside + 1
        end
        if (idx - 1) % stride == 0 then
            sampledPts = sampledPts + 1
            pts[sampledPts] = { q.x, q.y, q.z }
        end
        markCrackPt(q.x, q.y, q.z)
    end

    local majorCracks, minorCracks = 0, 0
    for ci = 1, #cracks do
        if crPos[ci] > 0 and crNeg[ci] > 0 then
            if cracks[ci].kind == "major" then
                majorCracks = majorCracks + 1
            else
                minorCracks = minorCracks + 1
            end
        end
    end
    local crackCount = majorCracks + minorCracks
    local crackBlocked = (majorCracks > 0) or (minorCracks > 0 and kind ~= "carving" and kind ~= "seal")
    local perimFit = perimIn / max(1, perimTot)
    local volFit = inside / max(1, #P)
    local outOfBounds = (perimIn < perimTot) or (volFit < 0.99)
    local invalid = outOfBounds or crackBlocked
    local fit = outOfBounds and min(0.98, min(perimFit, volFit)) or 1.0

    if fast and invalid then
        return {
            fit = fit,
            outOfBounds = outOfBounds,
            crackBlocked = crackBlocked,
            green = 0,
            cotton = rough.J.cotton,
            dirt = rough.J.dirt or 0,
            moss = rough.J.moss or 0,
            cracked = crackCount > 0,
            crackCount = crackCount,
            majorCracks = majorCracks,
            minorCracks = minorCracks,
            value = 0,
            words = {},
        }
    end
    local st = JadeData.SampleStats(rough, pts)
    local green = min(1.0, st.green * 0.72 + st.gmax * 0.28)
    local cracked = crackCount > 0
    local j = Judge.JudgeJade({
        stone = rough.stone or "jade",
        zhong = rough.zhong,
        hue = rough.hue,
        green = green,
        cotton = st.cotton,
        dirt = st.dirt or 0,
        moss = st.moss or 0,
        cracked = cracked,
        crackCount = crackCount,
        majorCracks = majorCracks,
        minorCracks = minorCracks,
        phenom = rough.phenom,
        polish = 1.0,
        shape = 1.0,
        product = kind,
    })
    return {
        fit = fit,
        outOfBounds = outOfBounds,
        crackBlocked = crackBlocked,
        green = green,
        cotton = st.cotton,
        dirt = st.dirt or 0,
        moss = st.moss or 0,
        cracked = cracked,
        crackCount = crackCount,
        majorCracks = majorCracks,
        minorCracks = minorCracks,
        value = (not invalid) and j.value or 0,
        words = j.words,
    }
end

function M.BestPlacement(rough, fieldB, cut, kind)
    local n, d = cut.n, cut.d
    local u, v = M.FaceBasis(n)
    local c0 = Poly.Scale3(n, d)
    local best = { value = -1e9 }
    local R = fieldB.R0 or 0.9
    for i = -6, 6 do
        for j = -6, 6 do
            local f = Poly.Add3(
                Poly.Add3(c0, Poly.Scale3(u, (i / 6.0) * R * 0.85)),
                Poly.Scale3(v, (j / 6.0) * R * 0.85)
            )
            local mat = M.PickMatrix(kind, n, f)
            local e = M.EvalPick(rough, fieldB, kind, mat, true)
            local score = (not e.outOfBounds and not e.crackBlocked and e.value > 0)
                and (e.value + 1000.0)
                or (e.fit * 10.0 - (e.crackBlocked and 5.0 or 0.0))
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
        if e.outOfBounds or e.crackBlocked or e.fit <= 0.985 then return end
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
    for i = -5, 5 do
        for j = -5, 5 do
            local f = Poly.Add3(
                Poly.Add3(c0, Poly.Scale3(u, (i / 5.0) * R * 0.85)),
                Poly.Scale3(v, (j / 5.0) * R * 0.85)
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
