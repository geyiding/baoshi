-- 宝石 3D 对象：平面集合 -> CustomGeometry 网格 + Gem.shader 材质参数
local Poly = require("Gem/Poly")
local GemMat = require("Gem/GemMat")
local Species = require("Data/Species")
local Judge = require("Core/Judge")
local Gfx = require("Core/Gfx")

---@class Gem
---@field node Node
---@field geom CustomGeometry
---@field gm table
---@field planes table[]
---@field polish number[]
---@field highlight number[]
---@field poly table|nil
---@field species string
local Gem = {}
Gem.__index = Gem

local log, max, min, floor = math.log, math.max, math.min, math.floor

function Gem.new(parent, opts)
    opts = opts or {}
    local gm = GemMat.Create()
    local node = (parent or Gfx.scene):CreateChild(opts.name or "Gem")
    local geom = node:CreateComponent("CustomGeometry")
    geom:SetMaterial(gm.mat)
    ---@type Gem
    local self = setmetatable({
        node = node,
        geom = geom,
        gm = gm,
        planes = {},
        polish = {},
        highlight = {},
        poly = nil,
        species = "amethyst",
        _dirty = true,
        _lq = nil,
        _lp = nil,
        _lc = nil,
    }, Gem)

    self:SetLook(opts)
    if opts.planes then
        self:SetPlanes(opts.planes)
    end
    return self
end

function Gem:SetLook(opts)
    opts = opts or {}
    local species = opts.species or "amethyst"
    local sat = opts.sat ~= nil and opts.sat or 1.0
    local clarity = opts.clarity ~= nil and opts.clarity or 0.2
    local seed = opts.seed or 1
    local cloud = opts.cloud or 0.0

    self.species = species
    local sp = Species.SPECIES[species]
    local m = self.gm.mat
    local dsp = sp.disp * Species.DISP_BOOST
    m:SetShaderParameter("u_ior", Variant(Vector3(sp.ior - dsp * 0.5, sp.ior, sp.ior + dsp * 0.5)))

    local t = opts.tint or sp.tint
    local k = max(0.05, sat) * 0.9
    m:SetShaderParameter("u_sigma", Variant(Vector3(-log(t[1]) * k, -log(t[2]) * k, -log(t[3]) * k)))

    self.gm.cloud = cloud
    self.gm.envI = sp.envI or 1.0
    self.gm.seed = (seed % 1000) / 1000.0
    GemMat.SetEnvKind(self.gm, sp.contrast == true)
    GemMat.SyncParams(self.gm)
    self:SetClarity(clarity, seed)
    self:SetPhenom(opts.phenom, opts.cut, opts.isRough)
end

function Gem:SetPhenom(phenom, cutKey, isRough)
    local mode, str = 0.0, 0.0
    if phenom == "star" then
        mode = 1.0
        str = isRough and 0.42 or ((cutKey == "cabochon") and 1.0 or 0.0)
    elseif phenom == "catseye" then
        mode = 2.0
        str = isRough and 0.42 or ((cutKey == "cabochon") and 1.0 or 0.0)
    elseif phenom == "trapiche" then
        mode = 3.0
        str = isRough and 0.70 or 1.0
    elseif phenom and Judge.PHENOMENA and Judge.PHENOMENA[phenom] and Judge.PHENOMENA[phenom].tint then
        -- 所有“成色类”异象（鸽血红/矢车菊/帕拉伊巴/各色彩钻/玻利维亚高品等）统一走浓色荧光表现
        mode = 4.0
        str = isRough and 0.55 or 0.85
    end
    self.gm.mat:SetShaderParameter("u_phenom", Variant(Vector4(mode, str, 0.0, 0.0)))
end

function Gem:SetLab(uvOn, pulse, treatMode, loupeZoom)
    if self.gm and self.gm.mat then
        self.gm.mat:SetShaderParameter("u_lab", Variant(Vector4(uvOn or 0.0, pulse or 0.0, treatMode or 0.0, loupeZoom or 0.0)))
    end
end

function Gem:SetClarity(clarity, seed, scale)
    seed = seed or 1
    scale = scale or 1.0
    local r = Judge.Rng((seed * 7919 + 13) & 0xFFFFFFFF)
    local n = min(GemMat.MAX_INCL, floor(clarity * 9.0 + (clarity > 0.05 and 1 or 0) + 0.5))
    local spheres, cols = {}, {}
    for i = 1, n do
        local rad = (0.018 + r() * 0.05 * (0.4 + clarity)) * scale
        spheres[i] = {
            (r() - 0.5) * 0.9 * scale,
            (r() - 0.6) * 0.5 * scale,
            (r() - 0.5) * 0.9 * scale,
            rad,
        }
        local dark = r() < 0.7
        if dark then
            cols[i] = { 0.05, 0.04, 0.03, 0.85 }
        else
            cols[i] = { 0.9, 0.88, 0.82, 0.4 }
        end
    end
    GemMat.UploadInclusions(self.gm, spheres, cols, n)

    if clarity > 0.45 then
        local nx, ny, nz = r() - 0.5, r() - 0.5, r() - 0.5
        local len = math.sqrt(nx * nx + ny * ny + nz * nz)
        if len < 1e-6 then nx, ny, nz, len = 0, 1, 0, 1 end
        nx, ny, nz = nx / len, ny / len, nz / len
        local cx = (r() - 0.5) * 0.6 * scale
        local cy = (r() - 0.5) * 0.3 * scale
        local cz = (r() - 0.5) * 0.6 * scale
        local d = nx * cx + ny * cy + nz * cz
        self.gm.mat:SetShaderParameter("u_feather", Variant(Vector4(nx, ny, nz, d)))
        self.gm.mat:SetShaderParameter("u_feather_c", Variant(Vector4(cx, cy, cz, (0.25 + clarity * 0.35) * scale)))
    else
        self.gm.mat:SetShaderParameter("u_feather_c", Variant(Vector4(0, 0, 0, 0)))
    end
end

function Gem:SetGalaxy(seed, scale)
    seed = seed or 1
    scale = scale or 1.0
    local r = Judge.Rng((seed * 31 + 5) & 0xFFFFFFFF)
    local ax, ay, az = r() - 0.5, (r() - 0.5) * 0.4, r() - 0.5
    local len = math.sqrt(ax * ax + ay * ay + az * az)
    if len < 1e-6 then ax, ay, az, len = 1, 0, 0, 1 end
    ax, ay, az = ax / len, ay / len, az / len

    local spheres, cols = {}, {}
    local maxI = GemMat.MAX_INCL
    for i = 1, maxI do
        local t = ((i - 1) / (maxI - 1) - 0.5) * 1.1
        local px = ax * t * scale + (r() - 0.5) * 0.25 * scale
        local py = ay * t * scale + (r() - 0.5) * 0.20 * scale
        local pz = az * t * scale + (r() - 0.5) * 0.25 * scale
        spheres[i] = { px, py, pz, (0.01 + r() * 0.018) * scale }
        cols[i] = { 1.0, 0.8 + r() * 0.15, 0.45 + r() * 0.2, -(0.8 + r() * 0.8) }
    end
    GemMat.UploadInclusions(self.gm, spheres, cols, maxI)
end

function Gem:AddCrack(n, c, radius)
    local d = n.x * c.x + n.y * c.y + n.z * c.z
    self.gm.mat:SetShaderParameter("u_feather", Variant(Vector4(n.x, n.y, n.z, d)))
    self.gm.mat:SetShaderParameter("u_feather_c", Variant(Vector4(c.x, c.y, c.z, radius)))
end

function Gem:SetPlanes(planes, keepPolish)
    local old = self.planes
    local sliced = {}
    local n = min(GemMat.MAX_PLANES, #planes)
    for i = 1, n do sliced[i] = planes[i] end
    self.planes = sliced

    if not keepPolish or #self.polish ~= n then
        local pol, hi = {}, {}
        for i = 1, n do
            if keepPolish and old[i] and self.polish[i] ~= nil then
                pol[i] = self.polish[i]
            else
                pol[i] = sliced[i].polish ~= nil and sliced[i].polish or 1.0
            end
            hi[i] = 0.0
        end
        self.polish = pol
        self.highlight = hi
    end

    self.poly = Poly.BuildPolytope(self.planes)
    Poly.FillCustomGeometry(self.geom, self.poly)
    self.geom:SetMaterial(self.gm.mat)
    self:UploadPlanes()
    self._dirty = true
    return self.poly
end

function Gem:UploadPlanes()
    GemMat.UploadPlanes(self.gm, self.planes, self.polish, self.highlight)
    self._dirty = true
end

function Gem:SetPolishAll(v)
    for i = 1, #self.planes do self.polish[i] = v end
    self:UploadPlanes()
end

function Gem:SetTierPolish(tier, v)
    for i, p in ipairs(self.planes) do
        if p.tier == tier then self.polish[i] = v end
    end
    self:UploadPlanes()
end

function Gem:SetHighlight(fn)
    for i, p in ipairs(self.planes) do
        self.highlight[i] = fn(p, i)
    end
    self:UploadPlanes()
end

function Gem:SetMaxBounces(bounces)
    self.gm.maxBounces = bounces
    GemMat.SyncParams(self.gm)
end

function Gem:SetLight(v)
    self.gm.light = v
    GemMat.SyncParams(self.gm)
end

function Gem:SetEdge(strength, col)
    self.gm.edge = strength or 0.0
    if col then
        self.gm.mat:SetShaderParameter("u_edge_col", Variant(Vector4(col[1], col[2], col[3], 1.0)))
    end
    GemMat.SyncParams(self.gm)
end

function Gem:SetGlow(r, g, b)
    self.gm.mat:SetShaderParameter("u_glow", Variant(Vector4(r or 0, g or 0, b or 0, 0)))
end

function Gem:Volume()
    return self.poly and Poly.VolumeOf(self.poly) or 0.0
end

function Gem:Update(cameraNode, force)
    cameraNode = cameraNode or Gfx.cameraNode
    if not cameraNode or not self.node then return end
    local rot = self.node.worldRotation
    local pos = self.node.worldPosition
    local cpos = cameraNode.worldPosition
    if not self._dirty and not force and self._lq and self._lp and self._lc then
        local dr = math.abs(rot.w - self._lq.w) + math.abs(rot.x - self._lq.x) + math.abs(rot.y - self._lq.y) + math.abs(rot.z - self._lq.z)
        local dp = math.abs(pos.x - self._lp.x) + math.abs(pos.y - self._lp.y) + math.abs(pos.z - self._lp.z)
        local dc = math.abs(cpos.x - self._lc.x) + math.abs(cpos.y - self._lc.y) + math.abs(cpos.z - self._lc.z)
        if dr < 1e-5 and dp < 1e-5 and dc < 1e-5 then
            return
        end
    end
    self._dirty = false
    self._lq = Quaternion(rot.w, rot.x, rot.y, rot.z)
    self._lp = Vector3(pos.x, pos.y, pos.z)
    self._lc = Vector3(cpos.x, cpos.y, cpos.z)
    local camObj = self.node:WorldToLocal(cpos)
    self.gm.mat:SetShaderParameter("u_cam_obj", Variant(camObj))
    Gfx.WriteNodeRotParams(self.gm.mat, self.node)
end

function Gem:Raycast(ray, maxDist)
    if not self.node or #self.planes == 0 then return nil end
    maxDist = maxDist or 30.0
    local o = self.node:WorldToLocal(ray.origin)
    local p1 = self.node:WorldToLocal(ray.origin + ray.direction)
    local d = p1 - o
    local dLen = d:Length()
    if dLen < 1e-6 then return nil end
    local dx, dy, dz = d.x / dLen, d.y / dLen, d.z / dLen

    local t0, t1 = 0.0, maxDist * dLen
    local hitIdx = nil
    for i, pl in ipairs(self.planes) do
        local n = pl.n
        local num = pl.d - (n.x * o.x + n.y * o.y + n.z * o.z)
        local den = n.x * dx + n.y * dy + n.z * dz
        if math.abs(den) < 1e-7 then
            if num < 0 then return nil end
        elseif den < 0 then
            local t = num / den
            if t > t0 then
                t0 = t
                hitIdx = i
            end
        else
            local t = num / den
            if t < t1 then t1 = t end
        end
        if t0 > t1 then return nil end
    end
    if not hitIdx or t1 <= 0 then return nil end
    local lPos = Vector3(o.x + dx * t0, o.y + dy * t0, o.z + dz * t0)
    return {
        hit = true,
        planeIdx = hitIdx,
        dist = t0 / dLen,
        localPos = lPos,
        worldPos = self.node:LocalToWorld(lPos),
        localNormal = self.planes[hitIdx].n,
    }
end

function Gem:Destroy()
    if self.node then self.node:Remove() end
    self.node = nil
end

return Gem
