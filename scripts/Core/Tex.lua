-- 程序化贴图缓存：木纹、皮革、丝绒、磨盘、柔光点、戒圈内刻章
local Gfx = require("Core/Gfx")

local M = {}

local floor, min, max, sin, cos, sqrt, abs, PI =
    math.floor, math.min, math.max, math.sin, math.cos, math.sqrt, math.abs, math.pi

local cacheTex = {}

local function parseHex(hex)
    local n = tonumber(hex:sub(2), 16) or 0
    return ((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255
end

local function hash2(x, y, s)
    local h = (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7FFFFFFF
    h = ((h ~ (h >> 13)) * 1274126177) & 0x7FFFFFFF
    h = h ~ (h >> 16)
    return (h % 10000) / 10000.0
end

local function makeWrapTex(img, srgb)
    local tex = Gfx.ImageToTexture(img, nil, srgb, false)
    if tex.SetAddressMode and _G.COORD_U and _G.COORD_V and _G.ADDRESS_WRAP then
        tex:SetAddressMode(COORD_U, ADDRESS_WRAP)
        tex:SetAddressMode(COORD_V, ADDRESS_WRAP)
    end
    return tex
end

function M.Wood(hexBase)
    hexBase = hexBase or "#3a2617"
    local key = "wood:" .. hexBase
    if cacheTex[key] then return cacheTex[key] end
    local r0, g0, b0 = parseHex(hexBase)
    local N = 256
    local img = Gfx.NewImage(N, N)
    local c = Color(0, 0, 0, 1)
    for y = 0, N - 1 do
        for x = 0, N - 1 do
            local u, v = x / N, y / N
            local grain = sin(v * 48 + sin(u * 6.283 + v * 4) * 2.2) * 0.5 + 0.5
            local fine = hash2(x, floor(y / 2), 7) * 0.14 - 0.07
            local k = 0.78 + grain * 0.28 + fine
            c.r, c.g, c.b, c.a = min(1, r0 * k), min(1, g0 * k), min(1, b0 * k), 1
            img:SetPixel(x, y, c)
        end
    end
    cacheTex[key] = makeWrapTex(img, true)
    return cacheTex[key]
end

function M.Leather(hexBase)
    hexBase = hexBase or "#22160f"
    local key = "leather:" .. hexBase
    if cacheTex[key] then return cacheTex[key] end
    local r0, g0, b0 = parseHex(hexBase)
    local N = 256
    local img = Gfx.NewImage(N, N)
    local c = Color(0, 0, 0, 1)
    for y = 0, N - 1 do
        for x = 0, N - 1 do
            local cx = (x * 0.22) % 1.0 - 0.5
            local cy = (y * 0.22) % 1.0 - 0.5
            local cell = sqrt(cx * cx + cy * cy)
            local pebble = max(0, 1 - cell * 1.8) * 0.16
            local n = hash2(x, y, 19) * 0.08 - 0.04
            local rad = sqrt((x / N - 0.5) ^ 2 + (y / N - 0.5) ^ 2)
            local vig = max(0.75, 1.0 - rad * 0.35)
            local k = (0.86 + pebble + n) * vig
            c.r, c.g, c.b, c.a = min(1, r0 * k), min(1, g0 * k), min(1, b0 * k), 1
            img:SetPixel(x, y, c)
        end
    end
    cacheTex[key] = makeWrapTex(img, true)
    return cacheTex[key]
end

function M.Velvet(hexBase)
    hexBase = hexBase or "#160a0d"
    local key = "velvet:" .. hexBase
    if cacheTex[key] then return cacheTex[key] end
    local r0, g0, b0 = parseHex(hexBase)
    local N = 128
    local img = Gfx.NewImage(N, N)
    local c = Color(0, 0, 0, 1)
    for y = 0, N - 1 do
        for x = 0, N - 1 do
            local n = hash2(x, y, 31) * 0.14 - 0.07
            local k = 0.96 + n
            c.r, c.g, c.b, c.a = max(0, min(1, r0 * k)), max(0, min(1, g0 * k)), max(0, min(1, b0 * k)), 1
            img:SetPixel(x, y, c)
        end
    end
    cacheTex[key] = makeWrapTex(img, true)
    return cacheTex[key]
end

function M.Lap(kind)
    kind = kind or "steel"
    local key = "lap:" .. kind
    if cacheTex[key] then return cacheTex[key] end
    local base = kind == "copper" and { 0.58, 0.36, 0.24 } or { 0.38, 0.40, 0.44 }
    local N = 512
    local half = N * 0.5
    local img = Gfx.NewImage(N, N)
    local c = Color(0, 0, 0, 1)
    for y = 0, N - 1 do
        local dy = y - half
        for x = 0, N - 1 do
            local dx = x - half
            local r = sqrt(dx * dx + dy * dy)
            local ang = math.atan(dy, dx)
            if r < 14 then
                c.r, c.g, c.b = 0.12, 0.12, 0.14
            else
                local ring = sin(r * 1.45) * 0.06 + (hash2(floor(r * 0.8), 0, 5) - 0.5) * 0.09
                local grit = (hash2(x, y, 47) - 0.5) * 0.08
                -- 不对称径向刷痕（转动时清晰可见）
                local mark = sin(ang * 3 + r * 0.015) * 0.05 + sin(ang * 7 - 0.8) * 0.03
                local notch = (r > 95 and r < 110 and abs(sin(ang * 2)) > 0.96) and -0.14 or 0
                local k = 1.0 + ring + grit + mark + notch
                c.r = max(0.05, min(1, base[1] * k))
                c.g = max(0.05, min(1, base[2] * k))
                c.b = max(0.05, min(1, base[3] * k))
            end
            c.a = 1
            img:SetPixel(x, y, c)
        end
    end
    cacheTex[key] = makeWrapTex(img, true)
    return cacheTex[key]
end

function M.Dot()
    if cacheTex.dot then return cacheTex.dot end
    local N = 64
    local half = N * 0.5
    local img = Gfx.NewImage(N, N)
    local c = Color(1, 1, 1, 0)
    for y = 0, N - 1 do
        local dy = (y + 0.5 - half) / half
        for x = 0, N - 1 do
            local dx = (x + 0.5 - half) / half
            local r = min(1, sqrt(dx * dx + dy * dy))
            local a = (1 - r) * (1 - r)
            c.a = a
            img:SetPixel(x, y, c)
        end
    end
    cacheTex.dot = Gfx.ImageToTexture(img, nil, false, false)
    return cacheTex.dot
end

function M.StarFlare()
    if cacheTex.starFlare then return cacheTex.starFlare end
    local N = 128
    local half = N * 0.5
    local img = Gfx.NewImage(N, N)
    local c = Color(1, 1, 1, 0)
    local exp, invSqrt2 = math.exp, 0.70710678
    for y = 0, N - 1 do
        local dy = (y + 0.5 - half) / half
        for x = 0, N - 1 do
            local dx = (x + 0.5 - half) / half
            local r2 = dx * dx + dy * dy
            local r = sqrt(r2)
            if r >= 1.0 then
                c.a = 0
            else
                local core = exp(-r2 * 22.0)
                local crossH = exp(-abs(dy) * 26.0) * exp(-abs(dx) * 3.4)
                local crossV = exp(-abs(dx) * 26.0) * exp(-abs(dy) * 3.4)
                local u1 = (dx + dy) * invSqrt2
                local v1 = (dx - dy) * invSqrt2
                local diag = 0.35 * (exp(-abs(u1) * 24.0) * exp(-abs(v1) * 6.5) + exp(-abs(v1) * 24.0) * exp(-abs(u1) * 6.5))
                local halo = 0.28 * exp(-r2 * 4.2)
                local edge = (1.0 - r) ^ 1.4
                local a = min(1.0, (core + crossH + crossV + diag + halo) * edge)
                c.a = a
            end
            img:SetPixel(x, y, c)
        end
    end
    cacheTex.starFlare = Gfx.ImageToTexture(img, nil, false, false)
    return cacheTex.starFlare
end

function M.GlowRing()
    if cacheTex.glowRing then return cacheTex.glowRing end
    local N = 128
    local half = N * 0.5
    local img = Gfx.NewImage(N, N)
    local c = Color(1, 1, 1, 0)
    local exp = math.exp
    for y = 0, N - 1 do
        local dy = (y + 0.5 - half) / half
        for x = 0, N - 1 do
            local dx = (x + 0.5 - half) / half
            local r = sqrt(dx * dx + dy * dy)
            if r >= 1.0 then
                c.a = 0
            else
                local dRing = (r - 0.58) / 0.16
                local ring = exp(-dRing * dRing) * 0.65 + exp(-r * r * 5.0) * 0.22
                local edge = (1.0 - r) ^ 1.2
                c.a = min(1.0, ring * edge)
            end
            img:SetPixel(x, y, c)
        end
    end
    cacheTex.glowRing = Gfx.ImageToTexture(img, nil, false, false)
    return cacheTex.glowRing
end

return M
