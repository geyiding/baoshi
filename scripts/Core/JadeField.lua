-- 翡翠三维料性场：与 web-demo/src/jade/jadeNoise.js 逐位一致（32 位无符号整数哈希）
-- 坐标：毛料空间，1 单位 = 50 mm

local M = {}

local floor, abs, max, min = math.floor, math.abs, math.max, math.min

local OFF = 4096
local MASK32 = 0xFFFFFFFF

function M.Imul32(a, b)
    -- Lua 5.4: split into 16-bit halves to match JS Math.imul(a, b) >>> 0 without 64-bit overflow
    local ua = a & MASK32
    local ub = b & MASK32
    local alo = ua & 0xFFFF
    local ahi = (ua >> 16) & 0xFFFF
    local blo = ub & 0xFFFF
    local bhi = (ub >> 16) & 0xFFFF
    return ((alo * blo) + (((alo * bhi + ahi * blo) & 0xFFFF) << 16)) & MASK32
end

function M.Rng(seed)
    local s = (seed or 0) & MASK32
    if s == 0 then s = 1 end
    return function()
        s = (s ~ ((s << 13) & MASK32)) & MASK32
        s = (s ~ (s >> 17)) & MASK32
        s = (s ~ ((s << 5) & MASK32)) & MASK32
        return s / 4294967296.0
    end
end

local imul32 = M.Imul32

local function jh(x, y, z, s)
    local h = (imul32(x, 73856093) ~ imul32(y, 19349663) ~ imul32(z, 83492791) ~ imul32(s, 2654435761)) & MASK32
    h = (h ~ (h >> 13)) & MASK32
    h = imul32(h, 1274126177)
    h = (h ~ (h >> 16)) & MASK32
    return h / 4294967295.0
end

local function sm(t)
    return t * t * (3.0 - 2.0 * t)
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

function M.Jn(x, y, z, s)
    local fx, fy, fz = floor(x), floor(y), floor(z)
    local ix, iy, iz = fx + OFF, fy + OFF, fz + OFF
    local u, v, w = sm(x - fx), sm(y - fy), sm(z - fz)
    local a0 = lerp(jh(ix, iy, iz, s), jh(ix + 1, iy, iz, s), u)
    local a1 = lerp(jh(ix, iy + 1, iz, s), jh(ix + 1, iy + 1, iz, s), u)
    local b0 = lerp(jh(ix, iy, iz + 1, s), jh(ix + 1, iy, iz + 1, s), u)
    local b1 = lerp(jh(ix, iy + 1, iz + 1, s), jh(ix + 1, iy + 1, iz + 1, s), u)
    local r = lerp(lerp(a0, a1, v), lerp(b0, b1, v), w)
    return r * 2.0 - 1.0
end

function M.Jfbm(x, y, z, oct, s)
    local a, v = 0.5, 0.0
    for o = 0, oct - 1 do
        v = v + a * M.Jn(x, y, z, (s + o * 17) & MASK32)
        x = x * 2.03
        y = y * 2.03
        z = z * 2.03
        a = a * 0.5
    end
    return v
end

local function smoothstep(a, b, x)
    local t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)
end

-- J: { seed, scale, thr, vein, warp, cotton, dirt, moss }
-- 内部辅助：按真实走势扰动计算裂隙有向距离（与 GLSL crackSD 逐位对应）
function M.CrackSD(x, y, z, cr, seed)
    local s = ((seed or 0) + 67) & MASK32
    local wig = M.Jfbm(x * 3.2 + 4.1, y * 3.2 - 2.7, z * 3.2 + 1.9, 2, s) * 0.045
    return cr.n[1] * x + cr.n[2] * y + cr.n[3] * z - cr.d + wig
end

-- 返回 green (0..1), cotton (0..1), dirt (0..1), moss (0..1)
function M.JadeAt(x, y, z, J)
    local s = (J.seed or 0) & MASK32
    local wx = M.Jfbm(x * 0.6 + 11.0, y * 0.6 + 11.0, z * 0.6 + 11.0, 2, (s + 1) & MASK32)
    local wy = M.Jfbm(x * 0.6 + 23.0, y * 0.6 + 23.0, z * 0.6 + 23.0, 2, (s + 2) & MASK32)
    local wz = M.Jfbm(x * 0.6 + 37.0, y * 0.6 + 37.0, z * 0.6 + 37.0, 2, (s + 3) & MASK32)
    local qx = x * J.scale + wx * J.warp
    local qy = y * J.scale + wy * J.warp
    local qz = z * J.scale + wz * J.warp
    local g = M.Jfbm(qx, qy, qz, 4, (s + 5) & MASK32) * 0.5 + 0.5
    local green = smoothstep(J.thr, J.thr + 0.16, g)
    local vv = max(0.0, 1.0 - abs(M.Jfbm(qx * 1.9 + 7.0, qy * 1.9 + 7.0, qz * 1.9 + 7.0, 3, (s + 9) & MASK32)))
    green = max(green, (vv ^ 10) * J.vein)

    -- 团棉 + 丝棉非均匀结块
    local clump = smoothstep(0.32, 0.68, M.Jfbm(x * 2.3 + wx * 0.8 + 5.2, y * 2.3 + wy * 0.8, z * 2.3 + wz * 0.8 - 3.1, 3, (s + 11) & MASK32) * 0.5 + 0.5)
    local wisp = smoothstep(0.36, 0.68, M.Jfbm(x * 7.8 + wx * 0.5, y * 7.8 + wy * 0.5, z * 7.8 + wz * 0.5, 3, (s + 13) & MASK32) * 0.5 + 0.5)
    local cotton = min(1.0, (clump * 0.72 + wisp * 0.58) * (0.45 + 0.75 * clump) * (J.cotton or 0.0))

    local dirt = 0.0
    local dAmt = J.dirt or 0.0
    if dAmt > 0.001 then
        local dZone = smoothstep(0.38, 0.68, M.Jfbm(x * 2.7 - 8.3, y * 2.7 + 4.1, z * 2.7 + 2.9, 2, (s + 29) & MASK32) * 0.5 + 0.5)
        local dSpeck = smoothstep(0.62, 0.78, M.Jn(x * 16.5 + wx * 0.6, y * 16.5 + wy * 0.6, z * 16.5 + wz * 0.6, (s + 31) & MASK32) * 0.5 + 0.5)
        dirt = min(1.0, dSpeck * (0.25 + 0.95 * dZone) * dAmt)
    end

    local moss = 0.0
    local mAmt = J.moss or 0.0
    if mAmt > 0.001 then
        local mx = (x * 0.8 + y * 0.6) * 4.2 + wx * 1.85 - 3.7
        local my = (-x * 0.6 + y * 0.8) * 4.2 + wy * 1.85 + 6.4
        local mz = (z * 0.86 + x * 0.51) * 4.2 + wz * 1.85 + 1.9
        local mN = M.Jfbm(mx, my, mz, 3, (s + 43) & MASK32) * 0.5 + 0.5
        local mDet = M.Jn(mx * 2.7 + 2.3, my * 2.7 - 5.1, mz * 2.7 + 3.4, (s + 47) & MASK32) * 0.10
        moss = smoothstep(0.54, 0.84, mN + mDet) * mAmt
    end

    return green, cotton, dirt, moss
end

return M
