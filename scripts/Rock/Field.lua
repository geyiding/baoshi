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
local Field = {}
Field.__index = Field

local floor, ceil, min, max, sqrt, abs =
    math.floor, math.ceil, math.min, math.max, math.sqrt, math.abs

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
    }, Field)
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

function Field:markBoxDirty(i0, i1, j0, j1, k0, k1)
    local cx0 = max(0, floor((i0 - 1) / CHUNK))
    local cx1 = min(self.ncx - 1, floor((i1 + 1) / CHUNK))
    local cy0 = max(0, floor((j0 - 1) / CHUNK))
    local cy1 = min(self.ncy - 1, floor((j1 + 1) / CHUNK))
    local cz0 = max(0, floor((k0 - 1) / CHUNK))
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
    local r = radius / self.cell
    local ci = (lx - self.ox) / self.cell
    local cj = (ly - self.oy) / self.cell
    local ck = (lz - self.oz) / self.cell
    local i0 = max(1, floor(ci - r - 1))
    local i1 = min(self.nx - 2, ceil(ci + r + 1))
    local j0 = max(1, floor(cj - r - 1))
    local j1 = min(self.ny - 2, ceil(cj + r + 1))
    local k0 = max(1, floor(ck - r - 1))
    local k1 = min(self.nz - 2, ceil(ck + r + 1))
    local removed = 0.0
    local d = self.d
    local denom = max(0.6, r * 0.35)
    for k = k0, k1 do
        local pz = self.oz + k * self.cell
        local dz = k - ck
        for j = j0, j1 do
            local py = self.oy + j * self.cell
            local dy = j - cj
            for i = i0, i1 do
                local dx = i - ci
                local dist = sqrt(dx * dx + dy * dy + dz * dz)
                local nz = Field.VNoise(i * 0.55, j * 0.55, k * 0.55, seed) * 0.35 * r
                local f = (r + nz - dist) / denom
                if f > 0 then
                    local px = self.ox + i * self.cell
                    local id = 1 + i + self.nx * (j + self.ny * k)
                    local before = d[id]
                    if before > -0.8 then
                        local prot = protectFn and protectFn(px, py, pz, id)
                        if prot ~= true then
                            local after = min(before, before - min(1.0, f) * strength * 1.6)
                            if type(prot) == "number" and after < prot then
                                after = prot
                            end
                            if after < before then
                                if before > 0 then
                                    removed = removed + min(before, before - after)
                                end
                                d[id] = after
                            end
                        end
                    end
                end
            end
        end
    end
    if removed > 0 then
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
    local cr, cgCol, cb, calpha, cwet = {}, {}, {}, {}, {}
    local vCount = 0

    ---@type number[]
    local cv = { 0, 0, 0, 0, 0, 0, 0, 0 }
    local eps = cell * 0.7
    local aoStr = self.ao or 0.7
    local colorFn = self.colorFn
    local wetFn = self.wetFn
    local alphaFn = self.alphaFn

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

                    vCount = vCount + 1
                    local lkey = 1 + (i - iMin) + strideX * ((j - jMin) + strideY * (k - kMin))
                    vid[lkey] = vCount
                    vx[vCount], vy[vCount], vz[vCount] = px, py, pz
                    nrmx[vCount], nrmy[vCount], nrmz[vCount] = nnx, nny, nnz
                    cr[vCount], cgCol[vCount], cb[vCount] = r * shade, g * shade, b * shade
                    calpha[vCount] = av
                    cwet[vCount] = wv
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
    local function pushQuad(a, b, c, e)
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
        if cpx * nx_ + cpy * ny_ + cpz * nz_ >= 0 then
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
                local s0 = d[1 + i + nx * (j + ny * k)] > 0
                if i < nx - 1 then
                    local s1 = d[1 + (i + 1) + nx * (j + ny * k)] > 0
                    if s0 ~= s1 then
                        pushQuad(getVid(i, j - 1, k - 1), getVid(i, j, k - 1), getVid(i, j, k), getVid(i, j - 1, k))
                    end
                end
                if j < ny - 1 then
                    local s1 = d[1 + i + nx * ((j + 1) + ny * k)] > 0
                    if s0 ~= s1 then
                        pushQuad(getVid(i - 1, j, k - 1), getVid(i - 1, j, k), getVid(i, j, k), getVid(i, j, k - 1))
                    end
                end
                if k < nz - 1 then
                    local s1 = d[1 + i + nx * (j + ny * (k + 1))] > 0
                    if s0 ~= s1 then
                        pushQuad(getVid(i - 1, j - 1, k), getVid(i, j - 1, k), getVid(i, j, k), getVid(i - 1, j, k))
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
    for t = 1, #triIdx do
        local vi = triIdx[t]
        cg:DefineVertex(Vector3(vx[vi], vy[vi], vz[vi]))
        cg:DefineNormal(Vector3(nrmx[vi], nrmy[vi], nrmz[vi]))
        cg:DefineColor(Color(cr[vi], cgCol[vi], cb[vi], calpha[vi] or 1.0))
        cg:DefineTexCoord(Vector2(cwet[vi], 0.0))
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
    local sd, sm, sw = self.d, self.m, self.wet
    local fd, fm, fw = f.d, f.m, f.wet
    for i = 1, #sd do
        fd[i] = sd[i]
        fm[i] = sm[i]
        fw[i] = sw[i]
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
