-- 粒子与碎石特效池：Debris（低模碎石块）与 Puffs（公告板尘雾/火星/水花）
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")

local M = {}
local floor, min, max, sin, cos, sqrt, abs, PI =
    math.floor, math.min, math.max, math.sin, math.cos, math.sqrt, math.abs, math.pi

-- 8 面小碎石顶点（固定 1 个共享模板顶点列表）
local CHUNK_TRIS = {
    { { 0, 1, 0 }, { -0.8, 0.1, 0.7 }, { 0.8, 0.1, 0.7 } },
    { { 0, 1, 0 }, { 0.8, 0.1, 0.7 }, { 0.7, 0.1, -0.8 } },
    { { 0, 1, 0 }, { 0.7, 0.1, -0.8 }, { -0.7, 0.1, -0.8 } },
    { { 0, 1, 0 }, { -0.7, 0.1, -0.8 }, { -0.8, 0.1, 0.7 } },
    { { 0, -1, 0 }, { 0.8, 0.1, 0.7 }, { -0.8, 0.1, 0.7 } },
    { { 0, -1, 0 }, { 0.7, 0.1, -0.8 }, { 0.8, 0.1, 0.7 } },
    { { 0, -1, 0 }, { -0.7, 0.1, -0.8 }, { 0.7, 0.1, -0.8 } },
    { { 0, -1, 0 }, { -0.8, 0.1, 0.7 }, { -0.7, 0.1, -0.8 } },
}

local function fillChunkGeom(cg, radius, col, mat)
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for _, tri in ipairs(CHUNK_TRIS) do
        local a, b, c = tri[1], tri[2], tri[3]
        local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
        local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
        local nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        local L = sqrt(nx * nx + ny * ny + nz * nz)
        if L > 1e-6 then nx, ny, nz = nx / L, ny / L, nz / L end
        for _, p in ipairs(tri) do
            cg:DefineVertex(Vector3(p[1] * radius, p[2] * radius, p[3] * radius))
            cg:DefineNormal(Vector3(nx, ny, nz))
            cg:DefineColor(col)
        end
    end
    cg:Commit()
    cg:SetMaterial(mat)
end

-- ---------------- 碎石块池 ----------------
local Debris = {}
Debris.__index = Debris

function Debris.new(parent, opts)
    opts = opts or {}
    local maxN = opts.max or 42
    local radius = opts.size or 0.08
    local color = opts.color or { 0.45, 0.39, 0.34 }
    local mat = Gfx.MatPBR(color, 0.9, 0)
    local root = (parent or Gfx.scene):CreateChild("DebrisPool")
    local items = {}
    local col = Gfx.Col(color)
    for i = 1, maxN do
        local n = root:CreateChild("D" .. i)
        n:SetEnabled(false)
        local cg = n:CreateComponent("CustomGeometry")
        fillChunkGeom(cg, radius, col, mat)
        items[i] = {
            node = n,
            px = 0, py = 0, pz = 0,
            vx = 0, vy = 0, vz = 0,
            rx = 0, ry = 0, rz = 0,
            wx = 0, wy = 0, wz = 0,
            life = 0, sc = 1,
        }
    end
    return setmetatable({
        root = root,
        items = items,
        max = maxN,
        next = 1,
        floorY = opts.floorY or -4.0,
    }, Debris)
end

function Debris:Burst(at, n, opts)
    opts = opts or {}
    local speed = opts.speed or 2.8
    local up = opts.up or 2.0
    local scale = opts.scale or 1.0
    local spread = opts.spread or 1.0
    local dir = opts.dir
    for _ = 1, n do
        local it = self.items[self.next]
        self.next = (self.next % self.max) + 1
        it.px, it.py, it.pz = at.x, at.y, at.z
        local dx = (math.random() - 0.5) * 2 * spread
        local dy = math.random() * up
        local dz = (math.random() - 0.5) * 2 * spread
        local sp = speed * (0.45 + math.random() * 0.75)
        it.vx = (dir and dir.x * sp or 0) + dx * sp * 0.6
        it.vy = (dir and dir.y * sp or 0) + dy
        it.vz = (dir and dir.z * sp or 0) + dz * sp * 0.6
        it.rx, it.ry, it.rz = math.random() * 360, math.random() * 360, math.random() * 360
        it.wx = (math.random() - 0.5) * 540
        it.wy = (math.random() - 0.5) * 540
        it.wz = (math.random() - 0.5) * 540
        it.life = 1.6 + math.random() * 0.8
        it.sc = scale * (0.5 + math.random() * 0.7)
        it.node.position = Vector3(it.px, it.py, it.pz)
        it.node.scale = Vector3(it.sc, it.sc, it.sc)
        it.node:SetEnabled(true)
    end
end

function Debris:Update(dt)
    for i = 1, self.max do
        local it = self.items[i]
        if it.life > 0 then
            it.life = it.life - dt
            if it.life <= 0 then
                it.node:SetEnabled(false)
            else
                it.vy = it.vy - 9.8 * dt
                it.px = it.px + it.vx * dt
                it.py = it.py + it.vy * dt
                it.pz = it.pz + it.vz * dt
                if it.py < self.floorY then
                    it.py = self.floorY
                    it.vy = -it.vy * 0.3
                    it.vx = it.vx * 0.6
                    it.vz = it.vz * 0.6
                    it.wx, it.wy, it.wz = it.wx * 0.5, it.wy * 0.5, it.wz * 0.5
                end
                it.rx = it.rx + it.wx * dt
                it.ry = it.ry + it.wy * dt
                it.rz = it.rz + it.wz * dt
                local s = it.sc * min(1, it.life * 2.2)
                it.node.position = Vector3(it.px, it.py, it.pz)
                it.node.rotation = Quaternion(it.rx, it.ry, it.rz)
                it.node.scale = Vector3(s, s, s)
            end
        end
    end
end

function Debris:Reset()
    for i = 1, self.max do
        local it = self.items[i]
        it.life = 0
        if it.node then it.node:SetEnabled(false) end
    end
end

function Debris:Destroy()
    if self.root then self.root:Remove() end
    self.root = nil
end

-- ---------------- 公告板点粒子池（尘雾 / 火星 / 水花）----------------
local Puffs = {}
Puffs.__index = Puffs

function Puffs.new(parent, opts)
    opts = opts or {}
    local maxN = opts.max or 96
    local root = (parent or Gfx.scene):CreateChild("PuffsPool")
    local cg = root:CreateComponent("CustomGeometry")
    cg:SetDynamic(true)

    local tech = opts.additive and "Techniques/DiffAddAlpha.xml" or "Techniques/DiffUnlitAlpha.xml"
    local mat = Material:new()
    local loadedTech = Gfx.Tech(tech) or Gfx.Tech("Techniques/DiffUnlitAlpha.xml")
    if loadedTech then mat:SetTechnique(0, loadedTech) end
    mat:SetTexture(TU_DIFFUSE, Tex.Dot())
    local col = Gfx.Col(opts.color or { 0.72, 0.66, 0.58 })
    mat:SetShaderParameter("MatDiffColor", Variant(Color(col.r, col.g, col.b, opts.opacity or 0.5)))

    ---@type table[]
    local items = {}
    for i = 1, maxN do
        items[i] = { px = 0, py = 0, pz = 0, vx = 0, vy = 0, vz = 0, life = 0, maxLife = 1 }
    end

    return setmetatable({
        root = root,
        cg = cg,
        mat = mat,
        items = items,
        max = maxN,
        next = 1,
        size = opts.size or 0.35,
        gravity = opts.gravity or 0,
        drag = opts.drag or 1.4,
        opacity = opts.opacity or 0.5,
        color = col,
        dirty = false,
    }, Puffs)
end

function Puffs:Emit(at, n, opts)
    opts = opts or {}
    local speed = opts.speed or 1.0
    local up = opts.up or 0.3
    local life = opts.life or 1.0
    local spread = opts.spread or 1.0
    local dir = opts.dir
    for _ = 1, n do
        local it = self.items[self.next]
        self.next = (self.next % self.max) + 1
        it.px = at.x + (math.random() - 0.5) * 0.08
        it.py = at.y + (math.random() - 0.5) * 0.08
        it.pz = at.z + (math.random() - 0.5) * 0.08
        local s = speed * (0.35 + math.random() * 0.85)
        it.vx = (dir and dir.x * s or 0) + (math.random() - 0.5) * s * spread
        it.vy = (dir and dir.y * s or 0) + (math.random() - 0.25) * s * spread * 0.6 + up
        it.vz = (dir and dir.z * s or 0) + (math.random() - 0.5) * s * spread
        it.maxLife = life * (0.65 + math.random() * 0.7)
        it.life = it.maxLife
    end
    self.dirty = true
end

function Puffs:Update(dt, cameraNode)
    local k = math.exp(-self.drag * dt)
    local anyAlive = false
    ---@type any[]
    local items = self.items
    for i = 1, self.max do
        local it = items[i]
        if it.life > 0 then
            it.life = it.life - dt
            if it.life > 0 then
                anyAlive = true
                it.vx = it.vx * k
                it.vy = it.vy * k - self.gravity * dt
                it.vz = it.vz * k
                it.px = it.px + it.vx * dt
                it.py = it.py + it.vy * dt
                it.pz = it.pz + it.vz * dt
            end
        end
    end

    if not anyAlive and not self.dirty then
        return
    end

    local cn = cameraNode or Gfx.cameraNode
    local rx, ry, rz = 1, 0, 0
    local ux, uy, uz = 0, 1, 0
    if cn then
        local rVec = cn.worldRotation * Vector3(1, 0, 0)
        local uVec = cn.worldRotation * Vector3(0, 1, 0)
        rx, ry, rz = rVec.x, rVec.y, rVec.z
        ux, uy, uz = uVec.x, uVec.y, uVec.z
    end

    local cg = self.cg
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local count = 0
    local col = self.color
    local sz0 = self.size * 0.5
    for i = 1, self.max do
        local it = items[i]
        if it.life > 0 then
            count = count + 1
            local t = it.life / it.maxLife
            local a = max(0, min(1, t * 1.5)) * min(1, (1 - t) * 8) * self.opacity
            local sz = sz0 * (0.7 + 0.5 * (1 - t))
            local rdx, rdy, rdz = rx * sz, ry * sz, rz * sz
            local udx, udy, udz = ux * sz, uy * sz, uz * sz
            local c4 = Color(col.r, col.g, col.b, a)

            local p0 = Vector3(it.px - rdx - udx, it.py - rdy - udy, it.pz - rdz - udz)
            local p1 = Vector3(it.px + rdx - udx, it.py + rdy - udy, it.pz + rdz - udz)
            local p2 = Vector3(it.px + rdx + udx, it.py + rdy + udy, it.pz + rdz + udz)
            local p3 = Vector3(it.px - rdx + udx, it.py - rdy + udy, it.pz - rdz + udz)

            cg:DefineVertex(p0); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(0, 1))
            cg:DefineVertex(p1); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(1, 1))
            cg:DefineVertex(p2); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(1, 0))
            cg:DefineVertex(p0); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(0, 1))
            cg:DefineVertex(p2); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(1, 0))
            cg:DefineVertex(p3); cg:DefineColor(c4); cg:DefineTexCoord(Vector2(0, 0))
        end
    end
    cg:Commit()
    if count > 0 then cg:SetMaterial(self.mat) end
    self.dirty = anyAlive
end

function Puffs:Reset()
    for i = 1, self.max do
        self.items[i].life = 0
    end
    self.dirty = false
    if self.cg then
        self.cg:Clear()
        self.cg:Commit()
    end
end

function Puffs:Destroy()
    if self.root then self.root:Remove() end
    self.root = nil
end

M.Debris = Debris
M.Puffs = Puffs
return M
