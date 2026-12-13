-- 翡翠：毛料生成、看皮线索、切面评估、品名与辅助参数
local JadeField = require("Core/JadeField")

local M = {}

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local function round(x)
    return floor(x + 0.5)
end

local function toBase36(n)
    local chars = "0123456789abcdefghijklmnopqrstuvwxyz"
    n = floor(n)
    if n == 0 then return "0" end
    local t = {}
    while n > 0 do
        local r = (n % 36) + 1
        t[#t + 1] = chars:sub(r, r)
        n = floor(n / 36)
    end
    return table.concat(t):reverse()
end

-- 色系：albedo（线性）；墨翠反光近黑、透光是绿
M.HUES = {
    green = { name = "绿", col = { 0.06, 0.55, 0.2 }, deep = { 0.015, 0.36, 0.09 } },
    lavender = { name = "紫罗兰", col = { 0.6, 0.48, 0.8 }, deep = { 0.45, 0.3, 0.7 } },
    yellow = { name = "黄翡", col = { 0.86, 0.58, 0.16 }, deep = { 0.7, 0.36, 0.06 } },
    black = { name = "墨翠", col = { 0.07, 0.1, 0.07 }, deep = { 0.03, 0.05, 0.03 } },
    none = { name = "无色", col = { 0.86, 0.9, 0.86 }, deep = { 0.8, 0.84, 0.8 } },
}

M.RINDS = {
    huangsha = { name = "黄沙皮", col = { 0.5, 0.42, 0.3 } },
    wusha = { name = "黑乌沙", col = { 0.11, 0.11, 0.1 } },
    baiyan = { name = "白盐沙", col = { 0.72, 0.69, 0.62 } },
    hongpi = { name = "红蜡皮", col = { 0.5, 0.25, 0.14 } },
}

M.PRODUCTS = {
    bangle = { name = "手镯", mm = 33.7, note = "最吃料 · 最值钱", mult = 3.0 },
    buckle = { name = "平安扣", mm = 20.0, note = "寓意好 · 好出手", mult = 1.6 },
    cabochon = { name = "蛋面", mm = 9.0, note = "只取最好的一小块", mult = 1.25 },
}

function M.ZhongWord(z)
    if z > 0.82 then return "玻璃种" end
    if z > 0.62 then return "冰种" end
    if z > 0.44 then return "糯冰种" end
    if z > 0.26 then return "糯种" end
    return "豆种"
end

function M.SigmaMM(z)
    return 0.04 + ((1.0 - z) ^ 2.2) * 0.72
end

function M.BodyColor(z)
    local t = z ^ 0.8
    return { 0.6 + 0.3 * t, 0.68 + 0.25 * t, 0.58 + 0.29 * t }
end

function M.MakeJadeRough(seed, force)
    force = force or {}
    local r = JadeField.Rng((JadeField.Imul32(seed + 17, 2654435761) ~ 0x5bd1e995) & 0xFFFFFFFF)
    for _ = 1, 5 do r() end
    local z = force.zhong ~= nil and force.zhong or min(0.97, r() ^ 1.5)
    local hr = r()
    local hue = force.hue
    if not hue then
        if hr < 0.58 then hue = "green"
        elseif hr < 0.72 then hue = "lavender"
        elseif hr < 0.82 then hue = "yellow"
        elseif hr < 0.87 then hue = "black"
        else hue = "none" end
    end
    local colorAmt = force.colorAmt ~= nil and force.colorAmt or (r() ^ 1.6)
    local J = {
        seed = (seed * 7 + 3) & 0xFFFFFFFF,
        scale = 1.3 + r() * 1.4,
        thr = 0.78 - colorAmt * 0.42,
        vein = 0.3 + r() * 0.6,
        warp = 0.6 + r() * 0.9,
        cotton = force.cotton ~= nil and force.cotton or min(1.0, (1.0 - z) * 0.9 * r() + 0.1),
    }
    local rk = r()
    local rind
    if z > 0.55 then
        rind = rk < 0.5 and "wusha" or (rk < 0.75 and "hongpi" or "huangsha")
    else
        rind = rk < 0.45 and "huangsha" or (rk < 0.8 and "baiyan" or "wusha")
    end
    local crack = nil
    if r() < 0.22 then
        local nx, ny, nz = r() - 0.5, r() - 0.5, r() - 0.5
        local cd = (r() - 0.5) * 0.6
        local cr = 0.5 + r() * 0.5
        local L = sqrt(nx * nx + ny * ny + nz * nz)
        if L == 0 then L = 1 end
        crack = { n = { nx / L, ny / L, nz / L }, d = cd, r = cr }
    end
    local lump = 1.0 + r() * 0.25
    local songhua = (colorAmt > 0.45 and hue ~= "none") and true or (r() < 0.15)
    local mang = z > 0.55 and (r() < 0.75) or (r() < 0.2)
    local ask = round((620 + (songhua and 1250 or 0) + (mang and 1000 or 0) + ((rind == "wusha" or rind == "hongpi") and 680 or 0)) * (0.8 + r() * 0.5) * lump / 10) * 10
    return {
        kind = "jade",
        id = "j" .. toBase36(seed),
        seed = seed,
        zhong = z,
        hue = hue,
        colorAmt = colorAmt,
        J = J,
        rind = rind,
        crack = crack,
        lump = lump,
        songhua = songhua,
        mang = mang,
        ask = ask,
    }
end

function M.SampleStats(rough, pts)
    local g, gmax, cot, n = 0.0, 0.0, 0.0, 0
    local vals = {}
    for _, p in ipairs(pts) do
        local gr, ct = JadeField.JadeAt(p[1], p[2], p[3], rough.J)
        g = g + gr
        if gr > gmax then gmax = gr end
        cot = cot + ct
        n = n + 1
        vals[n] = gr
    end
    local denom = max(1, n)
    g = g / denom
    cot = cot / denom
    local varr = 0.0
    for i = 1, n do
        local d = vals[i] - g
        varr = varr + d * d
    end
    return {
        green = g,
        gmax = gmax,
        cotton = cot,
        even = 1.0 - sqrt(varr / denom) * 2.0,
    }
end

function M.ColorWord(hue, green)
    if hue == "none" or green < 0.08 then return "白底" end
    if hue == "green" then
        if green > 0.68 then return "帝王绿" end
        if green > 0.42 then return "阳绿" end
        if green > 0.2 then return "飘绿" end
        return "飘花"
    end
    if hue == "lavender" then
        if green > 0.5 then return "浓紫罗兰" end
        if green > 0.2 then return "紫罗兰" end
        return "春带彩"
    end
    if hue == "yellow" then
        return green > 0.45 and "黄翡" or "飘黄"
    end
    return green > 0.4 and "墨翠" or "飘墨"
end

function M.JadeName(rec)
    local p = M.PRODUCTS[rec.product].name
    local w = M.ColorWord(rec.hue, rec.green)
    local suffix = (p == "蛋面") and (rec.metal and "戒" or "蛋面") or p
    return M.ZhongWord(rec.zhong) .. (w == "白底" and "" or w) .. suffix
end

return M
