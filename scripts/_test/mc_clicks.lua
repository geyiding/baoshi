-- 蒙特卡洛：真实体素场上模拟"这里敲敲那里敲敲"，量出 点击/米
local Field = require("Rock/Field")

local GRID_NX, GRID_NY, GRID_NZ = 26, 36, 26
local CELL, OX, OY, OZ = 0.23, -2.875, -4.025, -1.40
local BEDROCK_Z = 3.72
local min, max, floor, abs, sin = math.min, math.max, math.floor, math.abs, math.sin

local function ridge(x, y, s)
    return 1.0 - abs(Field.Fbm(x, y, 0.5, 3, s)) * 2.0
end
local function surfZ(x, y)
    local z = -0.54 * Field.Fbm(x * 0.24, y * 0.24, 0.5, 3, 3)
    z = z - 0.34 * ridge(x * 0.55, y * 0.55, 5)
    local layer = y * 0.65 + 0.88 * Field.Fbm(x * 0.26, y * 0.26, 1.5, 2, 7)
    local f = layer - floor(layer)
    z = z - (0.30 * (f ^ 3) - 0.13)
    z = z - 0.10 * Field.Fbm(x * 1.4, y * 1.4, 2.5, 2, 9)
    local side = max(0, min(1, (abs(x) - 1.35) / 1.4)) ^ 1.5
    local top = max(0, min(1, (y - 2.35) / 1.4)) ^ 1.5
    z = z - 1.05 * side - 0.85 * top
    return max(-1.00, min(0.95, z))
end

local function newField(seed)
    local f = Field.new(GRID_NX, GRID_NY, GRID_NZ, CELL, OX, OY, OZ)
    for k = 0, GRID_NZ - 1 do
        local z = OZ + k * CELL
        f:FillSlice(k, function(x, y, zz)
            local sz = surfZ(x, y)
            local d = (zz - sz) * 2.0 + 0.24 * Field.Fbm(x * 0.85, y * 0.85, zz * 0.85, 2, seed)
            if y < -3.05 then d = min(d, (-3.05 - y) * 2.0 + (zz - (sz - 0.8))) end
            if zz >= 3.68 then d = max(d, 2.5) end
            local mv = 0
            if zz > sz - 0.34 then
                local v = Field.VNoise(x * 0.45 + 3.1, y * 0.45, zz * 0.45, seed + 5)
                if sin((y * 0.85 - x * 0.42) * 2.1 + v * 1.8) > 0.42 then mv = 2 end
            end
            if mv == 0 then mv = 5 end
            return d, mv, 0.0
        end)
    end
    return f
end

-- 沿 +z 找当前真实表面（射线打到的位置）
local function hitZ(f, x, y, zFrom)
    local k0 = max(1, min(GRID_NZ - 2, floor((zFrom - OZ) / CELL + 0.5)))
    for k = k0, GRID_NZ - 2 do
        local pz = OZ + k * CELL
        local i = max(1, min(GRID_NX - 2, floor((x - OX) / CELL + 0.5)))
        local j = max(1, min(GRID_NY - 2, floor((y - OY) / CELL + 0.5)))
        local id = 1 + i + GRID_NX * (j + GRID_NY * k)
        if (f.d[id] or -1) > 0.0 then return pz end
    end
    return nil
end

local function hardnessAt(f, x, y, z, sz0)
    local i = max(1, min(GRID_NX - 2, floor((x - OX) / CELL + 0.5)))
    local j = max(1, min(GRID_NY - 2, floor((y - OY) / CELL + 0.5)))
    local k = max(1, min(GRID_NZ - 2, floor((z - OZ) / CELL + 0.5)))
    local id = 1 + i + GRID_NX * (j + GRID_NY * k)
    local matId = f.m[id] or 0
    local depth = z - sz0
    if matId == 1 or matId == 4 or matId == 6 then return 3 end
    if matId == 5 then return 2 end
    if depth < 0.34 then return 1 end
    return 2
end

-- strategy: "random"(均匀散敲) | "walk"(游走, σ 局部) | "drill"(集中最深坑)
local function run(seed, strategy, clicks)
    local f = newField(seed)
    local rs = 12345 + seed * 977
    local function rnd()
        rs = (rs * 1103515245 + 12345) & 0x7FFFFFFF
        return rs / 0x7FFFFFFF
    end
    local slabM, surf0 = 0.0, {}
    local marks = {0.5, 1, 2, 3, 5, 8}
    local hitAt, cur = {}, 1
    local px, py = 0, 0
    for i = 1, clicks do
        local x, y
        if strategy == "random" then
            x = (rnd() * 2 - 1) * 1.30
            y = -2.6 + rnd() * 4.0
        elseif strategy == "walk" then
            local sig = 0.55
            x = max(-1.30, min(1.30, px + (rnd() * 2 - 1) * sig))
            y = max(-2.6, min(1.4, py + (rnd() * 2 - 1) * sig))
        else
            local bestZ, bx, by = -9, px, py
            for gx = -5, 5 do for gy = -4, 4 do
                local tx = bx and (gx * 0.26) or 0
                tx = gx * 0.26
                local ty = -2.6 + (gy + 4) * 0.26
                local h = hitZ(f, tx, ty, surfZ(tx, ty))
                if h and h > bestZ then bestZ, bx, by = h, tx, ty end
            end end
            x, y = bx, by
        end
        px, py = x, y
        local sz0 = surf0[x .. "_" .. y] or surfZ(x, y)
        surf0[x .. "_" .. y] = sz0
        local z = hitZ(f, x, y, sz0 - 0.3)
        if z then
            if z >= BEDROCK_Z - 0.06 then
                slabM = 10.0
            else
                local isCrit = rnd() < 0.18
                local h = hardnessAt(f, x, y, z, sz0)
                local dmg = (isCrit and 2.0 or 1.0) / h
                local cz = z + 0.22
                local prev = f:SampleDamage(x, y, cz, 0.42)
                if (prev + dmg) >= 0.96 then
                    local radius = isCrit and 0.90 or (0.64 + rnd() * 0.10)
                    local strength = isCrit and 1.65 or 1.32
                    f:CarvePoly(x, y, z + 0.32, 0, 0, -1, radius, strength, floor(rnd() * 89), function(_, _, pz) return pz >= BEDROCK_Z end, 4 + (floor(rnd()*2)), false)
                    local reach = min(3.75, z + 0.32 + radius * 0.42)
                    local dM = max(0, reach - sz0) * 3.0
                    if dM > slabM then slabM = dM end
                else
                    f:DamagePoly(x, y, cz, 0, 0, -1, 0.74, dmg, floor(rnd() * 89))
                    f:CarvePoly(x, y, cz, 0, 0, -1, 0.18, 0.28, floor(rnd() * 89), function(_, _, pz) return pz >= BEDROCK_Z end, 3, true)
                end
            end
        end
        while cur <= #marks and slabM >= marks[cur] do hitAt[marks[cur]] = i; cur = cur + 1 end
    end
    return slabM, hitAt
end

function Start()
    local trials = 12
    local N = 90
    log:Write(LOG_INFO, "[sim] strategy | 40镐后深度 | 到1m | 到2m | 到3m 中位数(点击数)")
    for _, st in ipairs({"random", "walk", "drill"}) do
        local depth40, d1, d2, d3 = {}, {}, {}, {}
        for t = 1, trials do
            local sl, ha = run(t, st, N)
            depth40[#depth40 + 1] = select(1, run(t, st, 40))
            d1[t] = ha[1] or 999; d2[t] = ha[2] or 999; d3[t] = ha[3] or 999
        end
        local function med(a)
            local b = {}
            for i = 1, #a do b[i] = a[i] end
            table.sort(b)
            return b[math.ceil(#b / 2)]
        end
        log:Write(LOG_INFO, string.format("[sim] %-6s | %.2fm | %s | %s | %s", st, med(depth40),
            med(d1), med(d2), med(d3)))
    end
    engine:Exit()
end
