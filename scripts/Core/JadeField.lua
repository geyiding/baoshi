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

-- J: { seed, scale, thr, vein, warp, cotton }
-- 返回 green (0..1), cotton (0..1)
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
    local c = M.Jfbm(x * 9.0 + wx * 0.5, y * 9.0 + wy * 0.5, z * 9.0 + wz * 0.5, 3, (s + 13) & MASK32) * 0.5 + 0.5
    local cotton = smoothstep(0.4, 0.64, c) * J.cotton
    return green, cotton
end

return M
