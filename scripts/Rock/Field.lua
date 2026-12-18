-- 体素密度场 + 分块 8^3 Surface Nets 网格化 + 射线步进
local Gfx = require("Core/Gfx")

---@class VoxelField
---@field nx integer
---@field ny integer
---@field nz integer
---@field cell number
---@field ox number
---@field oy number
---@field oz number
---@field d number[]
---@field m integer[]
---@field wet number[]
---@field ncx integer
---@field ncy integer
---@field ncz integer
---@field node Node|nil
---@field mat Material|nil
---@field chunks table
---@field dirtyList integer[]
---@field dirtySet table<integer, boolean>
---@field colorFn function|nil
---@field wetFn function|nil
---@field alphaFn function|nil
---@field ao number
---@field R0 number|nil
---@field depthFn function|nil
---@field flatBlend number
---@field dmg number[]|nil
local Field = {}
Field.__index = Field

local floor, ceil, min, max, sqrt, abs, sin, cos, PI =
    math.floor, math.ceil, math.min, math.max, math.sqrt, math.abs, math.sin, math.cos, math.pi

local CHUNK = 8

-- 3D 值噪声（无外部依赖，匹配 web-demo/src/rock/field.js）
local function hash3(i, j, k, s)
    local h = (i * 374761393 + j * 668265263 + k * 2147483647 + s * 1442695041) & 0xFFFFFFFF
    if h >= 0x80000000 then h = h - 0x100000000 end
    local x = (h ~ (h >> 13))
    h = (x * 1274126177) & 0xFFFFFFFF
    if h >= 0x80000000 then h = h - 0x100000000 end
    h = (h ~ (h >> 16)) & 0xFFFFFFFF
    return h / 4294967296.0
end

local function fade(t) return t * t * (3.0 - 2.0 * t) end
local function lerp(a, b, t) return a + (b - a) * t end

function Field.VNoise(x, y, z, s)
    s = s or 0
    local i, j, k = floor(x), floor(y), floor(z)
    local fx, fy, fz = fade(x - i), fade(y - j), fade(z - k)
    local l00 = lerp(hash3(i, j, k, s), hash3(i + 1, j, k, s), fx)
    local l10 = lerp(hash3(i, j + 1, k, s), hash3(i + 1, j + 1, k, s), fx)
    local l01 = lerp(hash3(i, j, k + 1, s), hash3(i + 1, j, k + 1, s), fx)
    local l11 = lerp(hash3(i, j + 1, k + 1, s), hash3(i + 1, j + 1, k + 1, s), fx)
    return lerp(lerp(l00, l10, fy), lerp(l01, l11, fy), fz) * 2.0 - 1.0
end

function Field.Fbm(x, y, z, oct, s)
    oct = oct or 4
    s = s or 0
    local a, f, v = 0.5, 1.0, 0.0
    for o = 0, oct - 1 do
        v = v + a * Field.VNoise(x * f, y * f, z * f, s + o * 17)
        a = a * 0.5
        f = f * 2.03
    end
    return v
end

function Field.new(nx, ny, nz, cell, ox, oy, oz)
    ox = ox or -((nx - 1) * cell * 0.5)
    oy = oy or -((ny - 1) * cell * 0.5)
    oz = oz or -((nz - 1) * cell * 0.5)
    local total = nx * ny * nz
    local d, m, wet = {}, {}, {}
    for i = 1, total do
        d[i] = -1.0
        m[i] = 0
        wet[i] = 0.0
    end
    local ncx = ceil((nx - 2) / CHUNK)
    local ncy = ceil((ny - 2) / CHUNK)
    local ncz = ceil((nz - 2) / CHUNK)
    return setmetatable({
        nx = nx, ny = ny, nz = nz, cell = cell,
        ox = ox, oy = oy, oz = oz,
        d = d, m = m, wet = wet,
        ncx = ncx, ncy = ncy, ncz = ncz,
        node = nil,
        mat = nil,
        chunks = {},
        dirtyList = {},
        dirtySet = {},
        colorFn = nil,
        wetFn = nil,
        alphaFn = nil,
        ao = 0.72,
        R0 = nil,
        depthFn = nil,
        flatBlend = 0.0,
        dmg = nil,
    }, Field)
end

function Field:EnableDamage()
    if self.dmg then return self.dmg end
    local total = self.nx * self.ny * self.nz
    local dmg = {}
    for i = 1, total do dmg[i] = 0.0 end
    self.dmg = dmg
    return dmg
end

function Field:SampleDamage(lx, ly, lz, radius)
    local dmg = self.dmg
    if not dmg then return 0.0 end
    radius = radius or 0.42
    local cell = self.cell
    local r = radius / cell
    local ci = (lx - self.ox) / cell
    local cj = (ly - self.oy) / cell
    local ck = (lz - self.oz) / cell
    local i0 = max(1, floor(ci - r - 1))
    local i1 = min(self.nx - 2, ceil(ci + r + 1))
    local j0 = max(1, floor(cj - r - 1))
    local j1 = min(self.ny - 2, ceil(cj + r + 1))
    local k0 = max(1, floor(ck - r - 1))
    local k1 = min(self.nz - 2, ceil(ck + r + 1))
    local d = self.d
    local maxDmg = 0.0
    local inner = radius * 0.65
    local denom = max(1e-4, radius * 0.35)
    for k = k0, k1 do
        local dz = (k - ck) * cell
        for j = j0, j1 do
            local dy = (j - cj) * cell
            for i = i0, i1 do
                local id = 1 + i + self.nx * (j + self.ny * k)
                if d[id] > -0.25 then
                    local dx = (i - ci) * cell
                    local dist = sqrt(dx * dx + dy * dy + dz * dz)
                    if dist <= radius then
                        local w = (dist <= inner) and 1.0 or (0.5 + 0.5 * (radius - dist) / denom)
                        local v = (dmg[id] or 0.0) * w
                        if v > maxDmg then maxDmg = v end
                    end
                end
            end
        end
    end
    return maxDmg
end

function Field:MaterialAt(lx, ly, lz, nx_, ny_, nz_)
    local cell = self.cell
    local ix, iy, iz = -(nx_ or 0.0), -(ny_ or 0.0), -(nz_ or -1.0)
    local il = sqrt(ix * ix + iy * iy + iz * iz)
    if il > 1e-6 then
        ix, iy, iz = ix / il, iy / il, iz / il
    else
        ix, iy, iz = 0.0, 0.0, 1.0
    end
    local function sampleIdx(step)
        local px = lx + ix * step
        local py = ly + iy * step
        local pz = lz + iz * step
        local i = max(1, min(self.nx - 2, floor((px - self.ox) / cell + 0.5)))
        local j = max(1, min(self.ny - 2, floor((py - self.oy) / cell + 0.5)))
        local k = max(1, min(self.nz - 2, floor((pz - self.oz) / cell + 0.5)))
        return 1 + i + self.nx * (j + self.ny * k)
    end
    local steps = { 0.30, 0.65, 1.15, 1.65 }
    local id = sampleIdx(cell * steps[1])
    for s = 1, 4 do
        local cand = sampleIdx(cell * steps[s])
        id = cand
        if (self.d[cand] or -1.0) > 0.0 then
            break
        end
    end
    return self.m[id] or 0
end

-- 0-based i,j,k -> 1-based array index
function Field:Idx(i, j, k)
    return 1 + i + self.nx * (j + self.ny * k)
end

function Field:Pos(i, j, k)
    return self.ox + i * self.cell, self.oy + j * self.cell, self.oz + k * self.cell
end

function Field:FillSlice(k, fn)
    local nx, ny, nz = self.nx, self.ny, self.nz
    if k < 0 or k >= nz then return end
    local d, m, wet = self.d, self.m, self.wet
    local z = self.oz + k * self.cell
    local kBoundary = (k == 0 or k == nz - 1)
    for j = 0, ny - 1 do
        local y = self.oy + j * self.cell
        local jBoundary = kBoundary or (j == 0 or j == ny - 1)
        for i = 0, nx - 1 do
            local id = 1 + i + nx * (j + ny * k)
            if jBoundary or i == 0 or i == nx - 1 then
                d[id] = -1.0
                m[id] = 0
            else
                local x = self.ox + i * self.cell
                local dv, mv, wv = fn(x, y, z, i, j, k)
                d[id] = dv
                m[id] = mv or 0
                wet[id] = wv or 0.0
            end
        end
    end
end

function Field:Fill(fn)
    for k = 0, self.nz - 1 do
        self:FillSlice(k, fn)
    end
end

function Field:Sample(x, y, z)
    local fx = (x - self.ox) / self.cell
    local fy = (y - self.oy) / self.cell
    local fz = (z - self.oz) / self.cell
    local nx, ny, nz = self.nx, self.ny, self.nz
    if fx < 0 or fy < 0 or fz < 0 or fx >= nx - 1 or fy >= ny - 1 or fz >= nz - 1 then
        return -1.0
    end
    local i, j, k = floor(fx), floor(fy), floor(fz)
    local tx, ty, tz = fx - i, fy - j, fz - k
    local D = self.d
    local base = 1 + i + nx * (j + ny * k)
    local sx = 1
    local sy = nx
    local sz = nx * ny
    local a00 = lerp(D[base], D[base + sx], tx)
    local a10 = lerp(D[base + sy], D[base + sx + sy], tx)
    local a01 = lerp(D[base + sz], D[base + sx + sz], tx)
    local a11 = lerp(D[base + sy + sz], D[base + sx + sy + sz], tx)
    return lerp(lerp(a00, a10, ty), lerp(a01, a11, ty), tz)
end

function Field:SampleOrig(x, y, z)
    local D = self.origD or self.d
    local fx = (x - self.ox) / self.cell
    local fy = (y - self.oy) / self.cell
    local fz = (z - self.oz) / self.cell
    local nx, ny, nz = self.nx, self.ny, self.nz
    if fx < 0 or fy < 0 or fz < 0 or fx >= nx - 1 or fy >= ny - 1 or fz >= nz - 1 then
        return -1.0
    end
    local i, j, k = floor(fx), floor(fy), floor(fz)
    local tx, ty, tz = fx - i, fy - j, fz - k
    local base = 1 + i + nx * (j + ny * k)
    local sx = 1
    local sy = nx
    local sz = nx * ny
    local a00 = lerp(D[base], D[base + sx], tx)
    local a10 = lerp(D[base + sy], D[base + sx + sy], tx)
    local a01 = lerp(D[base + sz], D[base + sx + sz], tx)
    local a11 = lerp(D[base + sy + sz], D[base + sx + sy + sz], tx)
    return lerp(lerp(a00, a10, ty), lerp(a01, a11, ty), tz)
end

function Field:MarkAllDirty()
    for cz = 0, self.ncz - 1 do
        for cy = 0, self.ncy - 1 do
            for cx = 0, self.ncx - 1 do
                local cid = 1 + cx + self.ncx * (cy + self.ncy * cz)
                if not self.dirtySet[cid] then
                    self.dirtySet[cid] = true
                    self.dirtyList[#self.dirtyList + 1] = cid
                end
            end
        end
    end
end

--- 沿 +Z 滑动窗口步进（shiftCells 需为 CHUNK 整数倍），保留已有坑洞并无缝填充深层岩石
function Field:ShiftZ(shiftCells, fillFn)
    shiftCells = floor(tonumber(shiftCells) or 0)
    if shiftCells <= 0 or shiftCells >= self.nz - 2 then return false end
    local nx, ny, nz = self.nx, self.ny, self.nz
    local ncx, ncy, ncz = self.ncx, self.ncy, self.ncz
    local shiftChunks = floor(shiftCells / CHUNK)

    local d, m, wet, dmg = self.d, self.m, self.wet, self.dmg
    local cell = self.cell
    local newOz = self.oz + shiftCells * cell
    local keepEnd = nz - 2 - shiftCells
    for k = 0, keepEnd do
        if k == 0 then
            for j = 0, ny - 1 do
                for i = 0, nx - 1 do
                    local id = 1 + i + nx * (j + ny * k)
                    d[id] = -1.0
                    m[id] = 0
                    wet[id] = 0.0
                    if dmg then dmg[id] = 0 end
                end
            end
        elseif k == 1 then
            local zk = newOz + cell
            for j = 0, ny - 1 do
                local yj = self.oy + j * cell
                for i = 0, nx - 1 do
                    local xi = self.ox + i * cell
                    local id = 1 + i + nx * (j + ny * k)
                    d[id] = -0.55 - 0.35 * Field.VNoise(xi * 1.1, yj * 1.1, zk * 1.1, 73)
                    m[id] = 0
                    wet[id] = 0.0
                    if dmg then dmg[id] = 0 end
                end
            end
        else
            local srcK = k + shiftCells
            for j = 0, ny - 1 do
                for i = 0, nx - 1 do
                    local dstId = 1 + i + nx * (j + ny * k)
                    local srcId = 1 + i + nx * (j + ny * srcK)
                    d[dstId] = d[srcId]
                    m[dstId] = m[srcId]
                    wet[dstId] = wet[srcId]
                    if dmg then dmg[dstId] = dmg[srcId] end
                end
            end
        end
    end

    self.oz = newOz

    for k = nz - 1 - shiftCells, nz - 1 do
        self:FillSlice(k, fillFn)
        if dmg then
            for j = 0, ny - 1 do
                for i = 0, nx - 1 do
                    dmg[1 + i + nx * (j + ny * k)] = 0
                end
            end
        end
    end

    if self.chunks and next(self.chunks) and shiftChunks > 0 and shiftChunks < ncz then
        local oldDirty = self.dirtySet or {}
        self.dirtySet = {}
        self.dirtyList = {}

        for cy = 0, ncy - 1 do
            for cx = 0, ncx - 1 do
                local recycled = {}
                for r = 0, shiftChunks - 1 do
                    local cid = 1 + cx + ncx * (cy + ncy * r)
                    recycled[r + 1] = self.chunks[cid]
                end
                for cz = shiftChunks, ncz - 1 do
                    local oldCid = 1 + cx + ncx * (cy + ncy * cz)
                    local newCz = cz - shiftChunks
                    local newCid = 1 + cx + ncx * (cy + ncy * newCz)
                    local ch = self.chunks[oldCid]
                    self.chunks[newCid] = ch
                    if ch then
                        ch.cz = newCz
                        if oldDirty[oldCid] then
                            self.dirtySet[newCid] = true
                            self.dirtyList[#self.dirtyList + 1] = newCid
                        end
                    end
                end
                for r = 0, shiftChunks - 1 do
                    local newCz = ncz - shiftChunks + r
                    local newCid = 1 + cx + ncx * (cy + ncy * newCz)
                    local ch = recycled[r + 1]
                    self.chunks[newCid] = ch
                    if ch then
                        ch.cz = newCz
                        if ch.cg then
                            ch.cg:Clear()
                            ch.cg:Commit()
                        end
                    end
                end
            end
        end

        local function markCz(cz)
            if cz < 0 or cz >= ncz then return end
            for cy = 0, ncy - 1 do
                for cx = 0, ncx - 1 do
                    local cid = 1 + cx + ncx * (cy + ncy * cz)
                    if not self.dirtySet[cid] then
                        self.dirtySet[cid] = true
                        self.dirtyList[#self.dirtyList + 1] = cid
                    end
                end
            end
        end
        markCz(0)
        markCz(max(0, ncz - shiftChunks - 1))
        for r = ncz - shiftChunks, ncz - 1 do markCz(r) end
    else
        self:MarkAllDirty()
    end
    return true
end

function Field:markBoxDirty(i0, i1, j0, j1, k0, k1)
    local cx0 = max(0, floor((i0 - 3) / CHUNK))
    local cx1 = min(self.ncx - 1, floor((i1 + 1) / CHUNK))
    local cy0 = max(0, floor((j0 - 3) / CHUNK))
    local cy1 = min(self.ncy - 1, floor((j1 + 1) / CHUNK))
    local cz0 = max(0, floor((k0 - 3) / CHUNK))
    local cz1 = min(self.ncz - 1, floor((k1 + 1) / CHUNK))
    for cz = cz0, cz1 do
        for cy = cy0, cy1 do
            for cx = cx0, cx1 do
                local cid = 1 + cx + self.ncx * (cy + self.ncy * cz)
                if not self.dirtySet[cid] then
                    self.dirtySet[cid] = true
                    self.dirtyList[#self.dirtyList + 1] = cid
                end
            end
        end
    end
end

function Field:Carve(lx, ly, lz, radius, strength, seed, protectFn)
    strength = strength or 1.0
    seed = seed or 0
    local cell = self.cell
    local r = radius / cell
    local ci = (lx - self.ox) / cell
    local cj = (ly - self.oy) / cell
    local ck = (lz - self.oz) / cell
    local nx, ny = self.nx, self.ny
    local ox = self.ox
    local i0 = max(1, floor(ci - r - 1))
    local i1 = min(nx - 2, ceil(ci + r + 1))
    local j0 = max(1, floor(cj - r - 1))
    local j1 = min(ny - 2, ceil(cj + r + 1))
    local k0 = max(1, floor(ck - r - 1))
    local k1 = min(self.nz - 2, ceil(ck + r + 1))
    local maxR = r * 1.36
    local maxR2 = maxR * maxR
    local removed = 0.0
    local d = self.d
    local denom = max(0.6, r * 0.35)
    local strScale = strength * 1.6
    local mi0, mi1, mj0, mj1, mk0, mk1 = i1, i0, j1, j0, k1, k0
    local vnoise = Field.VNoise
    for k = k0, k1 do
        local pz = self.oz + k * cell
        local dz = k - ck
        local dz2 = dz * dz
        if dz2 < maxR2 then
            local kOff = ny * k
            for j = j0, j1 do
                local py = self.oy + j * cell
                local dy = j - cj
                local dyz2 = dy * dy + dz2
                if dyz2 < maxR2 then
                    local rowBase = 1 + nx * (j + kOff)
                    for i = i0, i1 do
                        local dx = i - ci
                        local d2 = dx * dx + dyz2
                        if d2 < maxR2 then
                            local id = rowBase + i
                            local before = d[id]
                            if before > -0.8 then
                                local prot = protectFn and protectFn(ox + i * cell, py, pz, id)
                                if prot ~= true and (type(prot) ~= "number" or before > prot + 1e-4) then
                                    local dist = sqrt(d2)
                                    local nz = vnoise(i * 0.55, j * 0.55, k * 0.55, seed) * 0.35 * r
                                    local f = (r + nz - dist) / denom
                                    if f > 0 then
                                        local fClamped = f < 1.0 and f or 1.0
                                        local after = before - fClamped * strScale
                                        if type(prot) == "number" and after < prot then
                                            after = prot
                                        end
                                        if after < before then
                                            if before > 0 then
                                                removed = removed + min(before, before - after)
                                            end
                                            d[id] = after
                                            if i < mi0 then mi0 = i end
                                            if i > mi1 then mi1 = i end
                                            if j < mj0 then mj0 = j end
                                            if j > mj1 then mj1 = j end
                                            if k < mk0 then mk0 = k end
                                            if k > mk1 then mk1 = k end
                                        end
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if mi0 <= mi1 then
        self:markBoxDirty(mi0, mi1, mj0, mj1, mk0, mk1)
    end
    return removed
end

local function makeCleavagePlanes(nx_, ny_, nz_, radius, seed, count)
    count = count or 4
    local ix, iy, iz = -(nx_ or 0.0), -(ny_ or 0.0), -(nz_ or -1.0)
    local il = sqrt(ix * ix + iy * iy + iz * iz)
    if il > 1e-6 then
        ix, iy, iz = ix / il, iy / il, iz / il
    else
        ix, iy, iz = 0.0, 0.0, 1.0
    end
    local ux, uy, uz = 0.0, 1.0, 0.0
    if abs(iy) >= 0.9 then ux, uy, uz = 1.0, 0.0, 0.0 end
    local tx = uy * iz - uz * iy
    local ty = uz * ix - ux * iz
    local tz = ux * iy - uy * ix
    local tl = sqrt(tx * tx + ty * ty + tz * tz)
    if tl > 1e-6 then
        tx, ty, tz = tx / tl, ty / tl, tz / tl
    else
        tx, ty, tz = 1.0, 0.0, 0.0
    end
    local bx = iy * tz - iz * ty
    local by = iz * tx - ix * tz
    local bz = ix * ty - iy * tx
    local bl = sqrt(bx * bx + by * by + bz * bz)
    if bl > 1e-6 then
        bx, by, bz = bx / bl, by / bl, bz / bl
    end

    local function prng(k)
        return hash3(seed or 0, k * 13 + 7, count, 101)
    end

    local planes = {}
    local baseAng = prng(0) * PI * 2.0
    for c = 1, count do
        local ang = baseAng + ((c - 1) / count) * PI * 2.0 + (prng(c * 3 + 1) - 0.5) * 0.56
        local ca, sa = cos(ang), sin(ang)
        local tilt = -0.22 + 0.44 * prng(c * 3 + 2)
        local px = ca * tx + sa * bx + tilt * ix
        local py = ca * ty + sa * by + tilt * iy
        local pz = ca * tz + sa * bz + tilt * iz
        local pl = sqrt(px * px + py * py + pz * pz)
        if pl > 1e-6 then px, py, pz = px / pl, py / pl, pz / pl end
        planes[#planes + 1] = {
            px = px, py = py, pz = pz,
            dist = radius * (0.68 + 0.34 * prng(c * 3 + 3)),
        }
    end
    local bt1 = -0.22 + 0.44 * prng(41)
    local bt2 = -0.22 + 0.44 * prng(42)
    local bpx, bpy, bpz = ix + bt1 * tx + bt2 * bx, iy + bt1 * ty + bt2 * by, iz + bt1 * tz + bt2 * bz
    local bpl = sqrt(bpx * bpx + bpy * bpy + bpz * bpz)
    if bpl > 1e-6 then bpx, bpy, bpz = bpx / bpl, bpy / bpl, bpz / bpl end
    planes[#planes + 1] = {
        px = bpx, py = bpy, pz = bpz,
        dist = radius * (0.62 + 0.24 * prng(43)),
    }
    planes[#planes + 1] = {
        px = -ix, py = -iy, pz = -iz,
        dist = radius * 1.35,
    }
    return planes
end

function Field:DamagePoly(lx, ly, lz, nx_, ny_, nz_, radius, deltaDmg, seed)
    local dmg = self:EnableDamage()
    local cell = self.cell
    local r = radius / cell
    local ci = (lx - self.ox) / cell
    local cj = (ly - self.oy) / cell
    local ck = (lz - self.oz) / cell
    local i0 = max(1, floor(ci - r - 2))
    local i1 = min(self.nx - 2, ceil(ci + r + 2))
    local j0 = max(1, floor(cj - r - 2))
    local j1 = min(self.ny - 2, ceil(cj + r + 2))
    local k0 = max(1, floor(ck - r - 2))
    local k1 = min(self.nz - 2, ceil(ck + r + 2))
    local d = self.d
    local s31 = (seed or 0) + 31
    local denom = max(0.08, radius * 0.48)
    local changed = false
    for k = k0, k1 do
        local dz = (k - ck) * cell
        for j = j0, j1 do
            local dy = (j - cj) * cell
            for i = i0, i1 do
                local id = 1 + i + self.nx * (j + self.ny * k)
                if d[id] > -0.35 then
                    local dx = (i - ci) * cell
                    local dist = sqrt(dx * dx + dy * dy + dz * dz)
                    dist = dist + 0.18 * radius * Field.VNoise(i * 0.65, j * 0.65, k * 0.65, s31)
                    if dist < radius then
                        local fall = min(1.0, (radius - dist) / denom)
                        local ov = dmg[id] or 0.0
                        local nv = min(0.92, ov + deltaDmg * fall)
                        if nv > ov + 1e-4 then
                            dmg[id] = nv
                            changed = true
                        end
                    end
                end
            end
        end
    end
    if changed then
        self:markBoxDirty(i0, i1, j0, j1, k0, k1)
    end
    return changed
end

function Field:CarvePoly(lx, ly, lz, nx_, ny_, nz_, radius, strength, seed, protectFn, planeCount, preserveDmg)
    strength = strength or 1.0
    seed = seed or 0
    local planes = makeCleavagePlanes(nx_, ny_, nz_, radius, seed, planeCount or (4 + (seed % 2)))
    local pCount = #planes
    local cell = self.cell
    local margin = (radius * 1.30 + cell) / cell
    local ci = (lx - self.ox) / cell
    local cj = (ly - self.oy) / cell
    local ck = (lz - self.oz) / cell
    local i0 = max(1, floor(ci - margin))
    local i1 = min(self.nx - 2, ceil(ci + margin))
    local j0 = max(1, floor(cj - margin))
    local j1 = min(self.ny - 2, ceil(cj + margin))
    local k0 = max(1, floor(ck - margin))
    local k1 = min(self.nz - 2, ceil(ck + margin))

    local removed = 0.0
    local dmgChanged = false
    local d = self.d
    local dmg = self.dmg
    local denom = max(0.08, cell * 0.62)
    local rimCut = cell * 0.85
    local jitterAmp = cell * 0.16

    for k = k0, k1 do
        local pz = self.oz + k * cell
        for j = j0, j1 do
            local py = self.oy + j * cell
            for i = i0, i1 do
                local px = self.ox + i * cell
                local jx = px + Field.VNoise(i * 0.72, j * 0.72, k * 0.72, seed) * jitterAmp - lx
                local jy = py + Field.VNoise(i * 0.72, j * 0.72, k * 0.72, seed + 11) * jitterAmp - ly
                local jz = pz + Field.VNoise(i * 0.72, j * 0.72, k * 0.72, seed + 23) * jitterAmp - lz

                local sd = -1e9
                for p = 1, pCount do
                    local pl = planes[p]
                    local pv = pl.px * jx + pl.py * jy + pl.pz * jz - pl.dist
                    if pv > sd then sd = pv end
                end

                local id = 1 + i + self.nx * (j + self.ny * k)
                if sd < 0.0 then
                    local before = d[id]
                    if before > -0.8 then
                        local prot = protectFn and protectFn(px, py, pz, id)
                        if prot ~= true then
                            local f = min(1.0, (-sd) / denom)
                            local after = min(before, before - f * strength * 2.1)
                            if type(prot) == "number" and after < prot then
                                after = prot
                            end
                            if after < before then
                                if before > 0.0 then
                                    removed = removed + min(before, before - after)
                                end
                                d[id] = after
                            end
                            if dmg and (not preserveDmg) and after <= 0.08 and (dmg[id] or 0.0) ~= 0.0 then
                                dmg[id] = 0.0
                                dmgChanged = true
                            end
                        end
                    end
                elseif dmg and (not preserveDmg) and sd < rimCut and d[id] > 0.0 then
                    if dmg[id] ~= 0.14 then
                        dmg[id] = 0.14
                        dmgChanged = true
                    end
                end
            end
        end
    end
    if removed > 0.0 or dmgChanged then
        self:markBoxDirty(i0, i1, j0, j1, k0, k1)
    end
    return removed
end

function Field:CarveAllOutside(protectFn)
    local d = self.d
    for k = 1, self.nz - 2 do
        local z = self.oz + k * self.cell
        for j = 1, self.ny - 2 do
            local y = self.oy + j * self.cell
            for i = 1, self.nx - 2 do
                local x = self.ox + i * self.cell
                if not (protectFn and protectFn(x, y, z)) then
                    local id = 1 + i + self.nx * (j + self.ny * k)
                    if -0.6 < d[id] then d[id] = -0.6 end
                end
            end
        end
    end
    self:MarkAllDirty()
end

-- Surface Nets 分块构建
---@type integer[][]
local CORNERS = {
    { 0, 0, 0 }, { 1, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 },
    { 0, 0, 1 }, { 1, 0, 1 }, { 0, 1, 1 }, { 1, 1, 1 },
}
---@type integer[][]
local EDGES = {
    { 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 },
    { 1, 3 }, { 2, 4 }, { 5, 7 }, { 6, 8 },
    { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 },
}

local function buildChunk(self, cx, cy, cz, cg)
    local nx, ny, nz = self.nx, self.ny, self.nz
    local d, m, wetField = self.d, self.m, self.wet
    local cell = self.cell
    local iMin = max(0, cx * CHUNK)
    local iMax = min(nx - 2, (cx + 1) * CHUNK + 1)
    local jMin = max(0, cy * CHUNK)
    local jMax = min(ny - 2, (cy + 1) * CHUNK + 1)
    local kMin = max(0, cz * CHUNK)
    local kMax = min(nz - 2, (cz + 1) * CHUNK + 1)

    local strideX = iMax - iMin + 1
    local strideY = jMax - jMin + 1
    local vid = {}
    local vx, vy, vz = {}, {}, {}
    local nrmx, nrmy, nrmz = {}, {}, {}
    local cr, cgCol, cb, calpha, cwet, cdmg = {}, {}, {}, {}, {}, {}
    local vCount = 0

    ---@type number[]
    local cv = { 0, 0, 0, 0, 0, 0, 0, 0 }
    local eps = cell * 0.7
    local aoStr = self.ao or 0.7
    local colorFn = self.colorFn
    local wetFn = self.wetFn
    local alphaFn = self.alphaFn
    local dmgField = self.dmg

    for k = kMin, kMax do
        for j = jMin, jMax do
            for i = iMin, iMax do
                local mask = 0
                local bestIdx = 1
                local bestVal = -1e9
                for c = 1, 8 do
                    local off = CORNERS[c]
                    local val = d[1 + (i + off[1]) + nx * ((j + off[2]) + ny * (k + off[3]))]
                    cv[c] = val
                    if val > 0 then mask = mask | (1 << (c - 1)) end
                    if val > bestVal then bestVal = val; bestIdx = c end
                end
                if mask ~= 0 and mask ~= 255 then
                    local sx, sy, sz, cnt = 0.0, 0.0, 0.0, 0
                    for _, ed in ipairs(EDGES) do
                        local e1 = ed[1] or 1
                        local e2 = ed[2] or 2
                        local va = cv[e1] or 0.0
                        local vb = cv[e2] or 0.0
                        if (va > 0) ~= (vb > 0) then
                            local t = va / (va - vb)
                            local oa = CORNERS[e1]
                            local ob = CORNERS[e2]
                            sx = sx + oa[1] + (ob[1] - oa[1]) * t
                            sy = sy + oa[2] + (ob[2] - oa[2]) * t
                            sz = sz + oa[3] + (ob[3] - oa[3]) * t
                            cnt = cnt + 1
                        end
                    end
                    local px = self.ox + (i + sx / cnt) * cell
                    local py = self.oy + (j + sy / cnt) * cell
                    local pz = self.oz + (k + sz / cnt) * cell

                    local gx = self:Sample(px + eps, py, pz) - self:Sample(px - eps, py, pz)
                    local gy = self:Sample(px, py + eps, pz) - self:Sample(px, py - eps, pz)
                    local gz = self:Sample(px, py, pz + eps) - self:Sample(px, py, pz - eps)
                    local gLen = sqrt(gx * gx + gy * gy + gz * gz)
                    local nnx, nny, nnz = 0, 0, -1
                    if gLen > 1e-6 then
                        nnx, nny, nnz = -gx / gLen, -gy / gLen, -gz / gLen
                    end

                    -- 简易 3 点体素 AO（快且对比足）
                    local shade = 1.0
                    if aoStr > 0 then
                        local o1 = max(0.0, min(1.0, self:Sample(px + nnx * cell * 1.1, py + nny * cell * 1.1, pz + nnz * cell * 1.1) * 1.5 + 0.5))
                        local o2 = max(0.0, min(1.0, self:Sample(px + nnx * cell * 2.2, py + nny * cell * 2.2, pz + nnz * cell * 2.2) * 1.5 + 0.5))
                        local o3 = max(0.0, min(1.0, self:Sample(px + nnx * cell * 0.8, py + (nny + 0.6) * cell * 0.8, pz + nnz * cell * 0.8) * 1.5 + 0.5))
                        local occ = o1 * 0.45 + o2 * 0.30 + o3 * 0.25
                        shade = 1.0 - aoStr * min(1.0, occ * 1.45)
                        if (self.flatBlend or 0.0) > 0.001 and shade < 0.32 then
                            shade = 0.32
                        end
                    end

                    local bo = CORNERS[bestIdx]
                    local bid = 1 + (i + bo[1]) + nx * ((j + bo[2]) + ny * (k + bo[3]))
                    local mid = m[bid]
                    local r, g, b = 0.35, 0.30, 0.26
                    if colorFn then
                        r, g, b = colorFn(px, py, pz, mid)
                    end
                    local wv = wetFn and wetFn(px, py, pz, mid) or wetField[bid] or 0.0
                    local av = alphaFn and alphaFn(px, py, pz, mid) or 1.0
                    local dv = 0.0
                    if dmgField then
                        for c = 1, 8 do
                            if cv[c] > -0.15 then
                                local off = CORNERS[c]
                                local cid2 = 1 + (i + off[1]) + nx * ((j + off[2]) + ny * (k + off[3]))
                                local dVal = dmgField[cid2] or 0.0
                                if dVal > dv then dv = dVal end
                            end
                        end
                    end

                    vCount = vCount + 1
                    local lkey = 1 + (i - iMin) + strideX * ((j - jMin) + strideY * (k - kMin))
                    vid[lkey] = vCount
                    vx[vCount], vy[vCount], vz[vCount] = px, py, pz
                    nrmx[vCount], nrmy[vCount], nrmz[vCount] = nnx, nny, nnz
                    cr[vCount], cgCol[vCount], cb[vCount] = r * shade, g * shade, b * shade
                    calpha[vCount] = av
                    cwet[vCount] = wv
                    cdmg[vCount] = dv
                end
            end
        end
    end

    if vCount == 0 then
        cg:Clear()
        cg:Commit()
        return
    end

    local function getVid(ii, jj, kk)
        if ii < iMin or ii > iMax or jj < jMin or jj > jMax or kk < kMin or kk > kMax then return nil end
        return vid[1 + (ii - iMin) + strideX * ((jj - jMin) + strideY * (kk - kMin))]
    end

    local triIdx = {}
    local altDiag = (self.flatBlend or 0.0) > 0.001
    local function pushQuad(a, b, c, e, flipDiag)
        if not a or not b or not c or not e then return end
        local ax, ay, az = vx[a], vy[a], vz[a]
        local ux, uy, uz = vx[b] - ax, vy[b] - ay, vz[b] - az
        local wx, wy, wz = vx[c] - ax, vy[c] - ay, vz[c] - az
        local cpx = uy * wz - uz * wy
        local cpy = uz * wx - ux * wz
        local cpz = ux * wy - uy * wx
        local nx_ = nrmx[a] + nrmx[c]
        local ny_ = nrmy[a] + nrmy[c]
        local nz_ = nrmz[a] + nrmz[c]
        local front = (cpx * nx_ + cpy * ny_ + cpz * nz_) >= 0
        if altDiag and flipDiag then
            if front then
                triIdx[#triIdx + 1] = a; triIdx[#triIdx + 1] = b; triIdx[#triIdx + 1] = e
                triIdx[#triIdx + 1] = b; triIdx[#triIdx + 1] = c; triIdx[#triIdx + 1] = e
            else
                triIdx[#triIdx + 1] = a; triIdx[#triIdx + 1] = e; triIdx[#triIdx + 1] = b
                triIdx[#triIdx + 1] = b; triIdx[#triIdx + 1] = e; triIdx[#triIdx + 1] = c
            end
        elseif front then
            triIdx[#triIdx + 1] = a; triIdx[#triIdx + 1] = b; triIdx[#triIdx + 1] = c
            triIdx[#triIdx + 1] = a; triIdx[#triIdx + 1] = c; triIdx[#triIdx + 1] = e
        else
            triIdx[#triIdx + 1] = a; triIdx[#triIdx + 1] = c; triIdx[#triIdx + 1] = b
            triIdx[#triIdx + 1] = a; triIdx[#triIdx + 1] = e; triIdx[#triIdx + 1] = c
        end
    end

    local ei0 = max(1, cx * CHUNK + 1)
    local ei1 = min(nx - 2, (cx + 1) * CHUNK)
    local ej0 = max(1, cy * CHUNK + 1)
    local ej1 = min(ny - 2, (cy + 1) * CHUNK)
    local ek0 = max(1, cz * CHUNK + 1)
    local ek1 = min(nz - 2, (cz + 1) * CHUNK)

    for k = ek0, ek1 do
        for j = ej0, ej1 do
            for i = ei0, ei1 do
                local fd = ((i + j + k) & 1) == 1
                local s0 = d[1 + i + nx * (j + ny * k)] > 0
                if i < nx - 1 then
                    local s1 = d[1 + (i + 1) + nx * (j + ny * k)] > 0
                    if s0 ~= s1 then
                        pushQuad(getVid(i, j - 1, k - 1), getVid(i, j, k - 1), getVid(i, j, k), getVid(i, j - 1, k), fd)
                    end
                end
                if j < ny - 1 then
                    local s1 = d[1 + i + nx * ((j + 1) + ny * k)] > 0
                    if s0 ~= s1 then
                        pushQuad(getVid(i - 1, j, k - 1), getVid(i - 1, j, k), getVid(i, j, k), getVid(i, j, k - 1), fd)
                    end
                end
                if k < nz - 1 then
                    local s1 = d[1 + i + nx * (j + ny * (k + 1))] > 0
                    if s0 ~= s1 then
                        pushQuad(getVid(i - 1, j - 1, k), getVid(i, j - 1, k), getVid(i, j, k), getVid(i - 1, j, k), fd)
                    end
                end
            end
        end
    end

    if #triIdx == 0 then
        cg:Clear()
        cg:Commit()
        return
    end

    cg:Clear()
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local fb = self.flatBlend or 0.0
    if fb > 0.001 then
        local minArea2 = cell * cell * 0.14
        for t = 1, #triIdx, 3 do
            local i1, i2, i3 = triIdx[t], triIdx[t + 1], triIdx[t + 2]
            if i1 and i2 and i3 then
                local e1x, e1y, e1z = vx[i2] - vx[i1], vy[i2] - vy[i1], vz[i2] - vz[i1]
                local e2x, e2y, e2z = vx[i3] - vx[i1], vy[i3] - vy[i1], vz[i3] - vz[i1]
                local fnx = e1y * e2z - e1z * e2y
                local fny = e1z * e2x - e1x * e2z
                local fnz = e1x * e2y - e1y * e2x
                local fl = sqrt(fnx * fnx + fny * fny + fnz * fnz)
                local localFb = fb
                if fl <= minArea2 then
                    fnx, fny, fnz = nrmx[i1], nrmy[i1], nrmz[i1]
                    localFb = 0.0
                else
                    fnx, fny, fnz = fnx / fl, fny / fl, fnz / fl
                    local anx = nrmx[i1] + nrmx[i2] + nrmx[i3]
                    local any = nrmy[i1] + nrmy[i2] + nrmy[i3]
                    local anz = nrmz[i1] + nrmz[i2] + nrmz[i3]
                    local al = sqrt(anx * anx + any * any + anz * anz)
                    if al > 1e-8 then
                        local cosA = (fnx * anx + fny * any + fnz * anz) / al
                        if cosA < 0.0 then
                            fnx, fny, fnz = -fnx, -fny, -fnz
                            cosA = -cosA
                        end
                        if cosA < 0.35 then
                            localFb = fb * (cosA / 0.35)
                        end
                    end
                end
                local invLocalFb = 1.0 - localFb
                for tv = 0, 2 do
                    local vi = triIdx[t + tv]
                    local nxv = nrmx[vi] * invLocalFb + fnx * localFb
                    local nyv = nrmy[vi] * invLocalFb + fny * localFb
                    local nzv = nrmz[vi] * invLocalFb + fnz * localFb
                    local nl = sqrt(nxv * nxv + nyv * nyv + nzv * nzv)
                    if nl > 1e-8 then nxv, nyv, nzv = nxv / nl, nyv / nl, nzv / nl end
                    cg:DefineVertex(Vector3(vx[vi], vy[vi], vz[vi]))
                    cg:DefineNormal(Vector3(nxv, nyv, nzv))
                    cg:DefineColor(Color(cr[vi], cgCol[vi], cb[vi], calpha[vi] or 1.0))
                    cg:DefineTexCoord(Vector2(cwet[vi], cdmg[vi] or 0.0))
                end
            end
        end
    else
        for t = 1, #triIdx do
            local vi = triIdx[t]
            cg:DefineVertex(Vector3(vx[vi], vy[vi], vz[vi]))
            cg:DefineNormal(Vector3(nrmx[vi], nrmy[vi], nrmz[vi]))
            cg:DefineColor(Color(cr[vi], cgCol[vi], cb[vi], calpha[vi] or 1.0))
            cg:DefineTexCoord(Vector2(cwet[vi], cdmg[vi] or 0.0))
        end
    end
    cg:Commit()
    if self.mat then cg:SetMaterial(self.mat) end
end

function Field:AttachDeferred(parentNode, mat, colorFn, wetFn, ao, alphaFn, castShadows)
    self.mat = mat
    self.colorFn = colorFn
    self.wetFn = wetFn
    self.alphaFn = alphaFn
    if ao ~= nil then self.ao = ao end
    self.node = (parentNode or Gfx.scene):CreateChild("VoxelRock")
    self.chunks = {}
    for cz = 0, self.ncz - 1 do
        for cy = 0, self.ncy - 1 do
            for cx = 0, self.ncx - 1 do
                local cid = 1 + cx + self.ncx * (cy + self.ncy * cz)
                local cn = self.node:CreateChild("C" .. cid)
                local cg = cn:CreateComponent("CustomGeometry")
                if castShadows then cg.castShadows = true end
                self.chunks[cid] = { cx = cx, cy = cy, cz = cz, node = cn, cg = cg }
            end
        end
    end
    self:MarkAllDirty()
    return self.node
end

function Field:Attach(parentNode, mat, colorFn, wetFn, ao, alphaFn, castShadows)
    self:AttachDeferred(parentNode, mat, colorFn, wetFn, ao, alphaFn, castShadows)
    self:RebuildDirty(9999)
    return self.node
end

function Field:RebuildDirty(maxChunks)
    if #self.dirtyList == 0 then return 0 end
    maxChunks = maxChunks or 4
    local n = 0
    while n < maxChunks and #self.dirtyList > 0 do
        local cid = table.remove(self.dirtyList, 1)
        self.dirtySet[cid] = nil
        local ch = self.chunks[cid]
        if ch then
            buildChunk(self, ch.cx, ch.cy, ch.cz, ch.cg)
        end
        n = n + 1
    end
    return n
end

function Field:SetMaterial(mat)
    self.mat = mat
    for _, ch in pairs(self.chunks) do
        ch.cg:SetMaterial(mat)
    end
end

-- 射线步进求交（世界射线 -> 局部格子 AABB 求交 -> 二分细化）
function Field:Raycast(ray, maxDist)
    if not self.node then return nil end
    maxDist = maxDist or 30.0
    local o = self.node:WorldToLocal(ray.origin)
    local p1 = self.node:WorldToLocal(ray.origin + ray.direction)
    local d = p1 - o
    local dLen = d:Length()
    if dLen < 1e-6 then return nil end
    local dx, dy, dz = d.x / dLen, d.y / dLen, d.z / dLen

    local minX, maxX = self.ox, self.ox + (self.nx - 1) * self.cell
    local minY, maxY = self.oy, self.oy + (self.ny - 1) * self.cell
    local minZ, maxZ = self.oz, self.oz + (self.nz - 1) * self.cell

    local t0, t1 = 0.0, maxDist * dLen
    local function clipAxis(ro, rd, lo, hi)
        if abs(rd) < 1e-7 then
            return ro >= lo and ro <= hi
        end
        local a = (lo - ro) / rd
        local b = (hi - ro) / rd
        if a > b then a, b = b, a end
        if a > t0 then t0 = a end
        if b < t1 then t1 = b end
        return t0 <= t1
    end

    if not clipAxis(o.x, dx, minX, maxX) then return nil end
    if not clipAxis(o.y, dy, minY, maxY) then return nil end
    if not clipAxis(o.z, dz, minZ, maxZ) then return nil end

    local step = self.cell * 0.4
    local t = max(0.0, t0)
    local prevT = t
    while t <= t1 do
        local px, py, pz = o.x + dx * t, o.y + dy * t, o.z + dz * t
        if self:Sample(px, py, pz) > 0 then
            -- 5 次二分细化
            local a, b = prevT, t
            for _ = 1, 5 do
                local mid = (a + b) * 0.5
                if self:Sample(o.x + dx * mid, o.y + dy * mid, o.z + dz * mid) > 0 then
                    b = mid
                else
                    a = mid
                end
            end
            local th = (a + b) * 0.5
            local hx, hy, hz = o.x + dx * th, o.y + dy * th, o.z + dz * th
            local e = self.cell * 0.7
            local gx = self:Sample(hx + e, hy, hz) - self:Sample(hx - e, hy, hz)
            local gy = self:Sample(hx, hy + e, hz) - self:Sample(hx, hy - e, hz)
            local gz = self:Sample(hx, hy, hz + e) - self:Sample(hx, hy, hz - e)
            local gl = sqrt(gx * gx + gy * gy + gz * gz)
            local lNorm = gl > 1e-6 and Vector3(-gx / gl, -gy / gl, -gz / gl) or Vector3(0, 0, -1)
            local lPos = Vector3(hx, hy, hz)
            local wPos = self.node:LocalToWorld(lPos)
            local wNorm = (self.node.worldRotation * lNorm).normalized
            return {
                hit = true,
                dist = th / dLen,
                localPos = lPos,
                localNormal = lNorm,
                worldPos = wPos,
                worldNormal = wNorm,
            }
        end
        prevT = t
        t = t + step
    end
    return nil
end

function Field:Clone()
    local f = Field.new(self.nx, self.ny, self.nz, self.cell, self.ox, self.oy, self.oz)
    f.ao = self.ao
    f.R0 = self.R0
    f.depthFn = self.depthFn
    f.origD = self.origD
    f.flatBlend = self.flatBlend
    local sd, sm, sw = self.d, self.m, self.wet
    local fd, fm, fw = f.d, f.m, f.wet
    for i = 1, #sd do
        fd[i] = sd[i]
        fm[i] = sm[i]
        fw[i] = sw[i]
    end
    if self.dmg then
        local sdmg = self.dmg
        local fdmg = {}
        for i = 1, #sdmg do
            fdmg[i] = sdmg[i]
        end
        f.dmg = fdmg
    end
    return f
end

function Field:ClipPlane(nx, ny, nz, dd, keepNeg)
    local d = self.d
    local ox, oy, oz, cell = self.ox, self.oy, self.oz, self.cell
    local xN, yN, zN = self.nx, self.ny, self.nz
    for k = 1, zN - 2 do
        local z = oz + k * cell
        for j = 1, yN - 2 do
            local y = oy + j * cell
            for i = 1, xN - 2 do
                local x = ox + i * cell
                local sd = nx * x + ny * y + nz * z - dd
                local planeD = keepNeg and -sd or sd
                local id = 1 + i + xN * (j + yN * k)
                if planeD * 4.0 < d[id] then
                    d[id] = planeD * 4.0
                end
            end
        end
    end
    self:MarkAllDirty()
end

function Field:Destroy()
    if self.node then self.node:Remove() end
    self.node = nil
    self.chunks = {}
end

return Field
