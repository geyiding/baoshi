-- 翡翠自动最优解切割与表面显影裂痕绘制辅助
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local JadeData = require("Data/JadeData")
local Gfx = require("Core/Gfx")

local M = {}

local floor, abs, max, min, sqrt = math.floor, math.abs, math.max, math.min, math.sqrt

local function normalize3(x, y, z)
    local l = sqrt(x * x + y * y + z * z)
    if l < 1e-6 then return 0, 1, 0 end
    return x / l, y / l, z / l
end

local function clamp(x, lo, hi)
    return max(lo, min(hi, x))
end

local function faceBasis(nx, ny, nz)
    local ax, ay, az = 0, 1, 0
    if abs(ny) > 0.85 then
        ax, ay, az = 1, 0, 0
    end
    local ux, uy, uz = normalize3(
        ay * nz - az * ny,
        az * nx - ax * nz,
        ax * ny - ay * nx
    )
    local vx, vy, vz = normalize3(
        ny * uz - nz * uy,
        nz * ux - nx * uz,
        nx * uy - ny * ux
    )
    return ux, uy, uz, vx, vy, vz
end

local function isSamePlane(a, b)
    local dot = a.n[1] * b.n[1] + a.n[2] * b.n[2] + a.n[3] * b.n[3]
    if abs(dot) <= 0.97 then return false end
    local sgn = dot >= 0 and 1 or -1
    return abs(a.d - b.d * sgn) < 0.10
end

local function isExcludedPlane(cand, excludePlanes)
    if type(excludePlanes) ~= "table" then return false end
    for _, ex in ipairs(excludePlanes) do
        local en = ex.n
        local enx, eny, enz = en.x or en[1] or 0, en.y or en[2] or 1, en.z or en[3] or 0
        if isSamePlane(cand, { n = { enx, eny, enz }, d = ex.d or 0 }) then
            return true
        end
    end
    return false
end

function M.AddCarvedWindow(list, lp, radius, green)
    if type(list) ~= "table" or not lp then return end
    local px, py, pz = lp.x or 0, lp.y or 0, lp.z or 0
    local rVal = tonumber(radius) or 0.18
    local gVal = tonumber(green) or 0
    for _, w in ipairs(list) do
        local dx, dy, dz = px - w.x, py - w.y, pz - w.z
        if sqrt(dx * dx + dy * dy + dz * dz) < 0.24 then
            w.x = w.x * 0.7 + px * 0.3
            w.y = w.y * 0.7 + py * 0.3
            w.z = w.z * 0.7 + pz * 0.3
            w.r = max(w.r or 0.18, rVal)
            w.green = max(w.green or 0, gVal)
            return
        end
    end
    list[#list + 1] = { x = px, y = py, z = pz, r = rVal, green = gVal }
    while #list > 8 do
        table.remove(list, 1)
    end
end

function M.ChooseOptimalCut(rough, field, carvedWindows, excludePlanes)
    local foundSet = {}
    if rough and type(rough.foundCracks) == "table" then
        for _, ci in ipairs(rough.foundCracks) do
            foundSet[ci] = true
        end
    end
    local knownCracks = {}
    for ci, cr in ipairs(JadeData.CracksOf(rough)) do
        if foundSet[ci] then
            knownCracks[#knownCracks + 1] = cr
        end
    end

    local knownWindows = {}
    if rough and type(rough.preWindows) == "table" then
        for _, pw in ipairs(rough.preWindows) do
            knownWindows[#knownWindows + 1] = {
                x = pw.x or 0, y = pw.y or 0, z = pw.z or -0.8,
                r = pw.r or 0.22, green = rough.colorAmt or 0.4,
            }
        end
    end
    if type(carvedWindows) == "table" then
        for _, cw in ipairs(carvedWindows) do
            knownWindows[#knownWindows + 1] = cw
        end
    end

    local rawCands = {}
    local function pushCand(nx, ny, nz, d, snapCrack)
        local ux, uy, uz = normalize3(nx, ny, nz)
        local cand = { n = { ux, uy, uz }, d = clamp(d or 0, -0.28, 0.28), snapCrack = snapCrack }
        for _, ex in ipairs(rawCands) do
            if isSamePlane(cand, ex) then
                if snapCrack and not ex.snapCrack then ex.snapCrack = snapCrack end
                return
            end
        end
        rawCands[#rawCands + 1] = cand
    end

    for _, cr in ipairs(knownCracks) do
        pushCand(cr.n[1], cr.n[2], cr.n[3], cr.d, cr)
        if abs(cr.d or 0) > 0.28 then
            pushCand(cr.n[1], cr.n[2], cr.n[3], 0.0, nil)
        end
    end

    for _, pw in ipairs(knownWindows) do
        local wx, wy, wz = normalize3(pw.x or 0, pw.y or 0, pw.z or -1)
        pushCand(wx, wy, wz, -0.06, nil)
        pushCand(wx, wy, wz, -0.18, nil)
        local px, py, pz = faceBasis(wx, wy, wz)
        local pd = (px * (pw.x or 0) + py * (pw.y or 0) + pz * (pw.z or 0))
        local shift = (pw.r or 0.22) + 0.14
        pushCand(px, py, pz, (pd >= 0) and (pd - shift) or (pd + shift), nil)
    end

    local presets = {
        { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 },
        { 1, 1, 0 }, { 1, -1, 0 }, { 1, 0, 1 }, { 1, 0, -1 }, { 0, 1, 1 },
    }
    for _, v in ipairs(presets) do
        pushCand(v[1], v[2], v[3], 0.0, nil)
    end

    local filtered = {}
    for _, cand in ipairs(rawCands) do
        if not isExcludedPlane(cand, excludePlanes) then
            filtered[#filtered + 1] = cand
        end
    end
    local cands = (#filtered > 0) and filtered or rawCands

    local depthFn = field and field.depthFn
    local r0 = (field and field.R0) or 0.9
    local step = r0 * 0.28

    local bestPlan, bestScore = nil, -1e9
    local fallbackPlan, fallbackIn = nil, -1

    for _, cand in ipairs(cands) do
        local nx, ny, nz = cand.n[1], cand.n[2], cand.n[3]
        local d = cand.d
        local inCnt, coreCnt = 0, 0
        if depthFn then
            local ux, uy, uz, vx, vy, vz = faceBasis(nx, ny, nz)
            local cx, cy, cz = nx * d, ny * d, nz * d
            for i = -3, 3 do
                local ui = i * step
                for j = -3, 3 do
                    local vj = j * step
                    local dep = depthFn(cx + ux * ui + vx * vj, cy + uy * ui + vy * vj, cz + uz * ui + vz * vj)
                    if dep >= 0.055 then
                        inCnt = inCnt + 1
                        if dep >= 0.22 then
                            coreCnt = coreCnt + 1
                        end
                    end
                end
            end
        else
            inCnt, coreCnt = 24, 14
        end

        local areaScore = inCnt * 1.0 + coreCnt * 0.6
        local crackScore, followedCrack = 0.0, false
        local bestSnap = cand.snapCrack
        for _, cr in ipairs(knownCracks) do
            local w = (cr.kind == "major") and 1.0 or 0.45
            local dot = nx * cr.n[1] + ny * cr.n[2] + nz * cr.n[3]
            local align = abs(dot)
            local dAlign = (dot >= 0) and (cr.d or 0) or -(cr.d or 0)
            if align >= 0.94 and abs(d - dAlign) <= 0.09 then
                crackScore = crackScore + 38.0 * w
                followedCrack = true
                if (not bestSnap) or (cr.kind == "major" and bestSnap.kind ~= "major") then
                    bestSnap = cr
                end
            elseif align >= 0.88 then
                crackScore = crackScore + 16.0 * w
                followedCrack = true
            else
                crackScore = crackScore - (1.0 - align) * 28.0 * w
            end
        end

        local winScore, avoidedWin = 0.0, false
        for _, pw in ipairs(knownWindows) do
            local ww = 0.6 + min(1.0, (pw.green or 0.3) * 1.4)
            local pDot = nx * (pw.x or 0) + ny * (pw.y or 0) + nz * (pw.z or 0)
            local dist = abs(pDot - d)
            local safeR = (pw.r or 0.22) + 0.10
            if dist >= safeR then
                winScore = winScore + 10.0 * ww
                avoidedWin = true
            else
                winScore = winScore - (1.0 - dist / safeR) * 18.0 * ww
            end
        end

        local score = areaScore + crackScore + winScore
        if inCnt > fallbackIn then
            fallbackIn = inCnt
            fallbackPlan = {
                nx = nx, ny = ny, nz = nz, d = d, score = score,
                followedCrack = followedCrack, avoidedWin = avoidedWin, snapCr = bestSnap,
            }
        end
        if inCnt >= 8 and score > bestScore then
            bestScore = score
            bestPlan = {
                nx = nx, ny = ny, nz = nz, d = d, score = score,
                followedCrack = followedCrack, avoidedWin = avoidedWin, snapCr = bestSnap,
            }
        end
    end

    local win = bestPlan or fallbackPlan or {
        nx = 0, ny = 1, nz = 0, d = 0, score = 0, followedCrack = false, avoidedWin = false,
    }
    local nx, ny, nz, d = win.nx, win.ny, win.nz, win.d

    if win.snapCr then
        local sc = win.snapCr
        local dot = nx * sc.n[1] + ny * sc.n[2] + nz * sc.n[3]
        if dot < 0 then
            nx, ny, nz = -sc.n[1], -sc.n[2], -sc.n[3]
        else
            nx, ny, nz = sc.n[1], sc.n[2], sc.n[3]
        end
        local dAlign = (nx * sc.n[1] + ny * sc.n[2] + nz * sc.n[3] >= 0) and (sc.d or 0) or -(sc.d or 0)
        if dAlign <= 0 then
            d = min(0.28, dAlign + 0.052)
        else
            nx, ny, nz = -nx, -ny, -nz
            dAlign = -dAlign
            d = min(0.28, dAlign + 0.052)
        end
    elseif d > 0 then
        nx, ny, nz, d = -nx, -ny, -nz, -d
    end

    local tag
    if win.followedCrack and win.avoidedWin then
        tag = "顺裂避窗"
    elseif win.followedCrack then
        tag = "顺裂解开"
    elseif win.avoidedWin then
        tag = "避窗探底"
    else
        tag = "满面稳切"
    end

    return {
        n = Vector3(nx, ny, nz),
        d = d,
        tag = tag,
        score = win.score,
        followedCrack = win.followedCrack,
        avoidedWin = win.avoidedWin,
    }
end

local function snapLocalToLiveSurface(field, x, y, z)
    if not (field and field.Sample) then
        return x, y, z, true, 0.0
    end
    local len = sqrt(x * x + y * y + z * z)
    if len < 0.05 then
        return x, y, z, false, 1.0
    end
    local dx, dy, dz = x / len, y / len, z / len
    local baseR = max(len, 0.80)
    local lo, hi = baseR * 0.30, baseR * 1.18
    if field:Sample(dx * lo, dy * lo, dz * lo) <= 0 then
        return x, y, z, false, 0.0
    end
    if field:Sample(dx * hi, dy * hi, dz * hi) > 0 then
        return x, y, z, false, 0.0
    end
    for _ = 1, 7 do
        local mid = (lo + hi) * 0.5
        if field:Sample(dx * mid, dy * mid, dz * mid) > 0 then
            lo = mid
        else
            hi = mid
        end
    end
    local sr = (lo + hi) * 0.5
    local sx, sy, sz = dx * sr, dy * sr, dz * sr
    local origD = (field.SampleOrig and (field:SampleOrig(sx, sy, sz) * 0.25)) or 0.0
    return sx, sy, sz, true, origD
end

function M.DrawCrackMarks(vg, rough, node, w, h, field)
    if not vg or not rough or type(rough.foundCrackMarks) ~= "table" or #rough.foundCrackMarks == 0 then
        return
    end
    if not node or not Gfx.cameraNode then return end

    local nodePos = node.worldPosition
    local camPos = Gfx.cameraNode.worldPosition
    local cracks = JadeData.CracksOf(rough)
    local groups = {}

    for _, m in ipairs(rough.foundCrackMarks) do
        local lx, ly, lz, onSurf, origD = snapLocalToLiveSurface(field, m.x or 0, m.y or 0, m.z or 0)
        -- 已擦开露肉区域由 JadeBoulder.shader 直接渲染真实内部裂纹，不再叠画2D悬空红线
        if onSurf and origD < 0.045 then
            local lp = Vector3(lx, ly, lz)
            local wp = node:LocalToWorld(lp)
            local outDir = (wp - nodePos):Normalized()
            local toCam = (camPos - wp):Normalized()
            local vis = outDir:DotProduct(toCam)
            if vis >= 0.28 then
                local sx, sy = Kit.WorldToCanvas(wp, w, h)
                if sx and sy then
                    local ci = m.ci or 1
                    groups[ci] = groups[ci] or {}
                    local g = groups[ci]
                    g[#g + 1] = {
                        x = lp.x, y = lp.y, z = lp.z,
                        sx = sx, sy = sy,
                        outDir = outDir,
                        major = m.major == true,
                        fade = min(1.0, (vis - 0.28) / 0.24),
                        linked = false,
                    }
                end
            end
        end
    end

    local function drawStroke(x0, y0, x1, y1, fade, major, alphaScale)
        local widthScale = major and 1.0 or 0.68
        local aMul = alphaScale or 1.0
        if nvgLineCap and NVG_ROUND then
            nvgLineCap(vg, NVG_ROUND)
        end
        nvgBeginPath(vg)
        nvgMoveTo(vg, x0, y0)
        nvgLineTo(vg, x1, y1)
        nvgStrokeColor(vg, nvgRGBA(168, 28, 28, floor(34 * fade * aMul)))
        nvgStrokeWidth(vg, 4.4 * widthScale)
        nvgStroke(vg)

        nvgBeginPath(vg)
        nvgMoveTo(vg, x0, y0)
        nvgLineTo(vg, x1, y1)
        nvgStrokeColor(vg, nvgRGBA(232, 68, 60, floor(138 * fade * aMul)))
        nvgStrokeWidth(vg, 1.5 * widthScale)
        nvgStroke(vg)
    end

    local function canLinkPts(a, b)
        local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
        if sqrt(dx * dx + dy * dy + dz * dz) > 0.26 then
            return false
        end
        if field then
            local _, _, _, midOk, midOrig = snapLocalToLiveSurface(field, (a.x + b.x) * 0.5, (a.y + b.y) * 0.5, (a.z + b.z) * 0.5)
            if not midOk or midOrig >= 0.045 then
                return false
            end
        end
        return true
    end

    for ci, pts in pairs(groups) do
        local cr = cracks[ci]
        local crN = cr and cr.n or { 0, 1, 0 }
        local ux, uy, uz, vx, vy, vz = faceBasis(crN[1], crN[2], crN[3])
        for _, p in ipairs(pts) do
            local pu = p.x * ux + p.y * uy + p.z * uz
            local pv = p.x * vx + p.y * vy + p.z * vz
            p.ang = math.atan(pv, pu)
        end
        table.sort(pts, function(a, b) return a.ang < b.ang end)

        for i = 1, #pts - 1 do
            local a, b = pts[i], pts[i + 1]
            if canLinkPts(a, b) then
                a.linked = true
                b.linked = true
                drawStroke(a.sx, a.sy, b.sx, b.sy, min(a.fade, b.fade), a.major or b.major, 1.0)
            end
        end
        if #pts >= 4 then
            local a, b = pts[#pts], pts[1]
            local angGap = (2 * math.pi) - (a.ang - b.ang)
            if angGap <= 1.0 and canLinkPts(a, b) then
                a.linked = true
                b.linked = true
                drawStroke(a.sx, a.sy, b.sx, b.sy, min(a.fade, b.fade), a.major or b.major, 1.0)
            end
        end
        for _, p in ipairs(pts) do
            if not p.linked then
                local crV = Vector3(crN[1], crN[2], crN[3])
                local pV = Vector3(p.x, p.y, p.z)
                local tanLoc = crV:CrossProduct(pV)
                if tanLoc:Length() < 0.08 then
                    tanLoc = pV:CrossProduct(Vector3(0, 1, 0))
                    if tanLoc:Length() < 0.08 then
                        tanLoc = pV:CrossProduct(Vector3(1, 0, 0))
                    end
                end
                tanLoc = tanLoc:Normalized()
                local ax, ay, az, aOk, aOrig = snapLocalToLiveSurface(field, p.x - tanLoc.x * 0.026, p.y - tanLoc.y * 0.026, p.z - tanLoc.z * 0.026)
                local bx, by, bz, bOk, bOrig = snapLocalToLiveSurface(field, p.x + tanLoc.x * 0.026, p.y + tanLoc.y * 0.026, p.z + tanLoc.z * 0.026)
                if aOk and bOk and aOrig < 0.045 and bOrig < 0.045 then
                    local wx0, wy0 = Kit.WorldToCanvas(node:LocalToWorld(Vector3(ax, ay, az)), w, h)
                    local wx1, wy1 = Kit.WorldToCanvas(node:LocalToWorld(Vector3(bx, by, bz)), w, h)
                    if wx0 and wx1 then
                        drawStroke(wx0, wy0, wx1, wy1, p.fade, p.major, 0.88)
                    end
                end
                nvgBeginPath(vg)
                nvgCircle(vg, p.sx, p.sy, p.major and 2.8 or 2.2)
                nvgFillColor(vg, nvgRGBA(232, 68, 60, floor(68 * p.fade)))
                nvgFill(vg)
            end
        end
    end
end

return M
