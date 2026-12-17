-- 翡翠原石（砾石体素场）：外皮风化壳 v_col.a=0，擦窗/切面露肉 v_col.a=1
local Field = require("Rock/Field")
local Pack = require("Core/Pack")
local JadeField = require("Core/JadeField")
local JadeData = require("Data/JadeData")

local M = {}

local sqrt, max, min, abs, sin, cos = math.sqrt, math.max, math.min, math.abs, math.sin, math.cos

local function makeDepthFn(rough)
    Pack.InitRoughShape(rough)
    local sh = Pack.Shape3D(rough.shapeId)
    local maxAx = max(sh.ax, sh.ay, sh.az)
    local sc = min(0.92 + ((rough.lump or 1.0) - 1.0) * 0.42, 1.22 / maxAx)
    local ax, ay, az = sh.ax * sc, sh.ay * sc, sh.az * sc
    local s = (rough.seed or 7) % 97

    local function depthFn(x, y, z)
        local ex, ey, ez = x / ax, y / ay, z / az
        local ell = sqrt(ex * ex + ey * ey + ez * ez)
        if ell > 1.24 then
            return 1.0 - ell
        end
        local n1 = Field.Fbm(x * 1.5, y * 1.5, z * 1.5, 3, s)
        local n2 = Field.VNoise(x * 4.0, y * 4.0, z * 4.0, s + 19)
        local d = 1.0 - ell + 0.13 * n1 + 0.04 * n2
        if sh.notch then
            d = d - Pack.CornerNotch(ex, ey) * 1.55
        end
        return d
    end
    return depthFn, maxAx * sc
end

function M.BuildBoulderField(rough)
    local N = 32
    local cell = 0.088
    local f = Field.new(N, N, N, cell)
    local depthFn, r0 = makeDepthFn(rough)

    f:Fill(function(x, y, z)
        return depthFn(x, y, z) * 4.0, 0, 0
    end)
    local origD = {}
    for idx = 1, #f.d do
        origD[idx] = f.d[idx]
    end
    f.origD = origD
    if type(rough.preWindows) == "table" then
        local function preWinProtect(_, _, _, id)
            local od = id and origD[id]
            return od ~= nil and (od - 0.42) or false
        end
        for i, w in ipairs(rough.preWindows) do
            f:Carve(w.x or 0, w.y or 0, w.z or -0.8, w.r or 0.24, 0.92, ((rough.seed or 7) + i * 17) % 97, preWinProtect)
        end
    end
    f.R0 = r0
    f.depthFn = depthFn
    return f
end

function M.AttachBoulder(field, parentNode, mat)
    local depthFn = field.depthFn
    local useOrig = (field.origD ~= nil and field.SampleOrig ~= nil)
    local lastX, lastY, lastZ, lastD = nil, nil, nil, 0.0
    local function sampleDepth(x, y, z)
        if x == lastX and y == lastY and z == lastZ then
            return lastD
        end
        local d
        if useOrig then
            d = field:SampleOrig(x, y, z) * 0.25
        elseif depthFn then
            d = depthFn(x, y, z)
        else
            d = 0.0
        end
        lastX, lastY, lastZ, lastD = x, y, z, d
        return d
    end
    return field:Attach(
        parentNode,
        mat,
        function() return 1.0, 1.0, 1.0 end,
        function(x, y, z)
            if not useOrig and not depthFn then return 0.5 end
            return max(0.0, min(1.0, sampleDepth(x, y, z)))
        end,
        0.55,
        function(x, y, z)
            if not useOrig and not depthFn then return 0.0 end
            return max(0.0, min(1.0, (sampleDepth(x, y, z) - 0.018) / 0.042))
        end
    )
end

-- 商家挑表现最好且避开大裂的位置开窗（确保窗口落在真实表面上）
function M.PickBestWindow(rough, radius, frontOnly)
    radius = radius or 0.22
    frontOnly = (frontOnly ~= false)
    if not rough or not rough.J then
        return { x = 0.06, y = 0.10, z = -0.80, r = radius }
    end
    local depthFn, r0 = makeDepthFn(rough)
    local hiBound = max(1.15, r0 * 1.18)
    local sdOff = ((rough.seed or 7) % 360) * 0.01745329
    local golden = 2.39996323
    local best, bestScore = nil, -1e9
    local nCand = 20
    local i = 0
    local tries = 0
    while i < nCand and tries < 64 do
        tries = tries + 1
        local t = (tries - 0.5) / 48.0
        local dy = 1.0 - 2.0 * t
        local rad = sqrt(max(0.0, 1.0 - dy * dy))
        local ang = tries * golden + sdOff
        local dx = cos(ang) * rad
        local dz = sin(ang) * rad
        if (not frontOnly) or (dz <= -0.35) then
            i = i + 1
            local lo, hi = 0.25, hiBound
            for _ = 1, 6 do
                local mid = (lo + hi) * 0.5
                if depthFn(dx * mid, dy * mid, dz * mid) >= 0 then
                    lo = mid
                else
                    hi = mid
                end
            end
            local rSurf = (lo + hi) * 0.5
            local sx, sy, sz = dx * rSurf, dy * rSurf, dz * rSurf
            local rIn = max(0.15, rSurf - 0.08)
            local gr, cot, dirt, moss = JadeField.JadeAt(dx * rIn, dy * rIn, dz * rIn, rough.J)
            local nearC, cr = JadeData.AnyCrackNear(rough, sx, sy, sz, 0.30)
            local crackPen = 0.0
            if nearC then
                crackPen = (cr and cr.kind == "major") and -2.5 or -0.9
            end
            local score = (gr or 0) * 2.2
                - (cot or 0) * 0.7
                - (dirt or 0) * 0.9
                - (moss or 0) * 0.7
                + crackPen
                + (-dz) * 0.28
                - abs(dy) * 0.16
            if score > bestScore then
                bestScore = score
                best = { x = sx, y = sy, z = sz, r = radius }
            end
        end
    end
    return best or { x = 0.06, y = 0.10, z = -0.80, r = radius }
end

return M