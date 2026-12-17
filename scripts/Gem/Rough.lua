-- 原石（毛料）：挖出来时只看得见外皮，品种、晶体大小、颜色、净度都藏在里面
local JadeField = require("Core/JadeField")
local Species = require("Data/Species")

local M = {}

local floor = math.floor

-- 矿脉产出权重（越稀有越少）
local WEIGHTS = {
    { "amethyst", 26 },
    { "aquamarine", 20 },
    { "emerald", 13 },
    { "ruby", 11 },
    { "sapphire", 11 },
    { "demantoid", 8 },
    { "diamond", 11 },
}

-- 外皮颜色：按围岩类型
M.RIND = {
    geode = { 0.42, 0.38, 0.34 },
    pegmatite = { 0.56, 0.52, 0.47 },
    schist = { 0.33, 0.33, 0.30 },
    marble = { 0.62, 0.60, 0.56 },
    serpentine = { 0.30, 0.34, 0.28 },
    kimberlite = { 0.26, 0.28, 0.27 },
}

-- 原石内部基质颜色
M.MATRIX = {
    geode = { 0.50, 0.46, 0.42 },
    pegmatite = { 0.72, 0.66, 0.58 },
    schist = { 0.36, 0.38, 0.34 },
    marble = { 0.80, 0.78, 0.74 },
    serpentine = { 0.32, 0.42, 0.32 },
    kimberlite = { 0.22, 0.26, 0.26 },
}

local function toBase36(n)
    local chars = "0123456789abcdefghijklmnopqrstuvwxyz"
    n = floor(n)
    if n == 0 then return "0" end
    local neg = n < 0
    if neg then n = -n end
    local t = {}
    while n > 0 do
        local r = (n % 36) + 1
        t[#t + 1] = chars:sub(r, r)
        n = floor(n / 36)
    end
    local s = table.concat(t):reverse()
    return neg and ("-" .. s) or s
end

function M.MakeRough(seed, opts)
    opts = opts or {}
    local r = JadeField.Rng(seed)
    local species = opts.force
    if not species then
        local tot = 0
        for _, w in ipairs(WEIGHTS) do tot = tot + w[2] end
        local x = r() * tot
        for _, w in ipairs(WEIGHTS) do
            x = x - w[2]
            if x <= 0 then
                species = w[1]
                break
            end
        end
    end
    local sp = Species.SPECIES[species]
    local sat = species == "diamond" and ((r() ^ 1.6) * 0.55) or (0.28 + (r() ^ 1.5) * 0.92)
    local clarity = (r() ^ 1.10) * (species == "emerald" and 0.98 or 0.88)
    return {
        id = "r" .. toBase36(seed),
        seed = seed,
        species = species,
        habit = sp.habit,
        matrix = sp.matrix,
        size = 0.48 + r() * 0.44,
        lump = 1.0 + r() * 0.35,
        sat = sat,
        clarity = clarity,
        rare = r() < 0.015 and "galaxy" or nil,
    }
end

function M.RindColor(rough)
    return M.RIND[rough.matrix] or { 0.45, 0.42, 0.38 }
end

function M.BuildCrystalPlanes(rough)
    local Pack = require("Core/Pack")
    local Cuts = require("Data/Cuts")
    local Poly = require("Gem/Poly")
    local Judge = require("Core/Judge")
    local V = Poly.V3
    Pack.InitRoughShape(rough)
    local sh = Pack.Shape3D(rough.shapeId)
    local r = Judge.Rng(((rough.seed or 7) * 13 + 1) & 0xFFFFFFFF)
    local planes = Cuts.NaturalRough(rough.habit, rough.shapeId, r)
    local sc = (rough.size or 1.0) * 0.72 * (sh.cryScale or 1.0)
    local scaled = {}
    for _, p in ipairs(planes) do
        scaled[#scaled + 1] = { n = p.n, d = p.d * sc, polish = 0.14, tier = p.tier }
    end
    local rot = Poly.Mat4Euler((r() - 0.5) * 0.44, r() * 6.28, (r() - 0.5) * 0.44)
    local rotated = Poly.TransformPlanes(scaled, rot)
    local bx = sh.notch and -0.14 or 0.0
    local by = sh.notch and -0.14 or 0.0
    local off = Poly.Mat4Translation(bx + (r() - 0.5) * 0.14, by + (r() - 0.5) * 0.12, (r() - 0.5) * 0.14)
    local res = Poly.TransformPlanes(rotated, off)
    local check = Poly.BuildPolytope(res)
    if #check.faces < 6 or Poly.VolumeOf(check) < 0.05 then
        return scaled
    end
    return res
end

function M.CrystalInfo(planes)
    local Poly = require("Gem/Poly")
    local V = Poly.V3
    local max, sqrt = math.max, math.sqrt
    local poly = Poly.BuildPolytope(planes)
    local vs = Poly.VerticesOf(poly)
    local cx, cy, cz = 0, 0, 0
    for _, v in ipairs(vs) do cx, cy, cz = cx + v.x, cy + v.y, cz + v.z end
    local inv = 1 / max(1, #vs)
    local center = V(cx * inv, cy * inv, cz * inv)
    local ext = 0.0
    for _, v in ipairs(vs) do ext = max(ext, sqrt(v.x * v.x + v.y * v.y + v.z * v.z)) end

    local samples = {}
    for _, f in ipairs(poly.faces) do
        local n = planes[f.pid].n
        local fx, fy, fz = 0, 0, 0
        for _, v in ipairs(f.verts) do fx, fy, fz = fx + v.x, fy + v.y, fz + v.z end
        local fc = V(fx / #f.verts, fy / #f.verts, fz / #f.verts)
        samples[#samples + 1] = { p = fc, n = n }
        for k = 1, #f.verts, 2 do
            local v = f.verts[k]
            samples[#samples + 1] = { p = V(v.x * 0.75 + fc.x * 0.25, v.y * 0.75 + fc.y * 0.25, v.z * 0.75 + fc.z * 0.25), n = n }
        end
    end
    return { poly = poly, vs = vs, c = center, ext = ext, samples = samples, vol = Poly.VolumeOf(poly) }
end

function M.Build3DWrap(parent, rough)
    local Pack = require("Core/Pack")
    local Field = require("Rock/Field")
    local RockMat = require("Rock/RockMat")
    local Gem = require("Gem/Gem")
    local Poly = require("Gem/Poly")
    local Judge = require("Core/Judge")
    local V = Poly.V3
    local max, min, sqrt = math.max, math.min, math.sqrt

    local planes = M.BuildCrystalPlanes(rough)
    local info = M.CrystalInfo(planes)
    local rockMat = RockMat.Create({ scale = 6.5, bump = 0.28, rough = 0.86, sparkle = 0.45 })

    Pack.InitRoughShape(rough)
    local sh = Pack.Shape3D(rough.shapeId)
    local N, cell = 28, 0.112
    local half = (N - 1) * cell * 0.5
    local f = Field.new(N, N, N, cell, -half, -half, -half)
    local maxAx = max(sh.ax, sh.ay, sh.az)
    local baseR = min(1.06 + ((rough.lump or 1.0) - 1.0) * 0.42, (half - 0.14) / maxAx)
    local ax, ay, az = sh.ax * baseR, sh.ay * baseR, sh.az * baseR
    local seedMod = (rough.seed or 7) % 113
    f:Fill(function(x, y, z)
        local ex, ey, ez = x / ax, y / ay, z / az
        local ell = sqrt(ex * ex + ey * ey + ez * ez)
        local L = max(1e-6, sqrt(x * x + y * y + z * z))
        local dx, dy, dz = x / L, y / L, z / L
        local n1 = Field.Fbm(dx * 1.6, dy * 1.6, dz * 1.6, 3, seedMod)
        local n2 = Field.Fbm(dx * 5, dy * 5, dz * 5, 2, seedMod + 3)
        local dShell = 1.0 - ell + 0.15 * n1 + 0.04 * n2
        if sh.notch then
            dShell = dShell - Pack.CornerNotch(ex, ey) * 1.50
        end
        if y < -ay * 0.68 then
            dShell = min(dShell, (y + ay * 0.68) * 1.8)
        end
        local dc = -Poly.InsideDepth(planes, V(x, y, z))
        if dc >= 0.035 and dc < 0.16 then
            dShell = max(dShell, (0.16 - dc) * 1.5)
        end
        local d = dShell * 3.8
        if dc < 0.035 then d = min(d, (dc - 0.035) * 8.0) end
        local m = (dShell < 0.11) and 0 or 1
        if dc < 0.15 and m == 1 then m = 2 end
        return d, m, 0.12
    end)

    local rc = M.RIND[rough.matrix] or { 0.45, 0.40, 0.36 }
    local mc = M.MATRIX[rough.matrix] or { 0.60, 0.54, 0.48 }
    local sp = Species.SPECIES[rough.species] or Species.SPECIES.sapphire
    local tc = sp.rough or { 0.5, 0.5, 0.5 }
    local s71 = (rough.seed or 7) % 71
    f:Attach(parent, rockMat.opaque, function(x, y, z, mid)
        local nv = 0.82 + 0.30 * Field.VNoise(x * 7, y * 7, z * 7, s71)
        local c = mid == 0 and rc or mc
        if mid == 2 then
            c = { mc[1] * 0.5 + tc[1] * 0.5, mc[2] * 0.5 + tc[2] * 0.5, mc[3] * 0.5 + tc[3] * 0.5 }
        end
        local k = mid == 0 and (nv * 0.72) or nv
        return c[1] * k, c[2] * k, c[3] * k
    end, function() return 0.12 end, 0.55)

    local gem = Gem.new(parent, {
        species = rough.species,
        sat = rough.sat,
        clarity = rough.clarity,
        cloud = 0.22,
        seed = rough.seed,
        planes = planes,
        phenom = rough.phenom or rough.rare,
        isRough = true,
        tint = Judge.EffectiveTint(rough.species, rough.phenom or rough.rare),
    })
    gem:SetClarity(rough.clarity, rough.seed, info.ext)
    if rough.rare == "galaxy" then gem:SetGalaxy(rough.seed, info.ext) end
    return {
        planes = planes,
        info = info,
        rockMat = rockMat,
        field = f,
        gem = gem,
    }
end

return M
