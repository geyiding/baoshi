-- 翡翠雕件网格与材质：浮雕高度场（顶面分块按需重建）+ 外形距离场（枕形圆边）+ JadeCarve.shader
-- 坐标同 CarveData：x 左右、z 上下（+z 挂绳端）、y 厚度（+y 雕刻正面）；网格比料坯四周多留 GM 余边
local Gfx = require("Core/Gfx")
local JadeData = require("Data/JadeData")
local JadeField = require("Core/JadeField")
local JadeMat = require("Jade/JadeMat")
local CarveData = require("Data/CarveData")
local Poly = require("Gem/Poly")

local M = {}

local sqrt, abs, min, max, floor, ceil = math.sqrt, math.abs, math.min, math.max, math.floor, math.ceil

local HX, HY, HZ = CarveData.HX, CarveData.HY, CarveData.HZ
local TOP = CarveData.TOP
local GM = 0.05
local GX, GZ = HX + GM, HZ + GM
local RIM = 0.11
local K0 = 0.55               -- 外形边上的侧壁高度比例（顶 K0·h、底 -K0·HY，中间竖直侧壁）
local SLAB_R = 0.12
local SHADER = "Shaders/BLGL/JadeCarve.shader"
local POL_W, POL_H = 24, 32

M.RIM = RIM
M.GX, M.GZ = GX, GZ

local RES = {
    hi = { nx = 60, nz = 80, tw = 15, th = 20 },
    lo = { nx = 30, nz = 40, tw = 30, th = 40 },
}

M.TOOLS = {
    rough = { name = "大磨头", radius = 0.22, dRate = 2.6, hRate = 1.65, tapD = 0.42, tapH = 0.16 },
    fine = { name = "细磨头", radius = 0.13, dRate = 2.4, hRate = 1.55, tapD = 0.36, tapH = 0.16 },
}

function M.SlabD(x, z)
    local qx, qz = abs(x) - HX + SLAB_R, abs(z) - HZ + SLAB_R
    local mx, mz = max(qx, 0.0), max(qz, 0.0)
    return sqrt(mx * mx + mz * mz) + min(max(qx, qz), 0.0) - SLAB_R
end

local function toMatrix4(m)
    return Matrix4(
        m[1], m[5], m[9], m[13],
        m[2], m[6], m[10], m[14],
        m[3], m[7], m[11], m[15],
        m[4], m[8], m[12], m[16]
    )
end

--- 翻面：绕 z 轴转 180°（局部 x、y 取反）后再映射到毛料
function M.FlipMatrix(toRough, flip)
    toRough = toRough or Poly.MatIdentity()
    if not flip then return toRough end
    return Poly.MatMul(toRough, Poly.MatScale(-1, -1, 1))
end

-- 圆边系数：离外形边界向内 s 处的厚度比例（侧壁 K0 起，抛物线圆过渡到满厚）及其导数
local function rimK(s)
    local u = s / RIM
    if u >= 1.0 then return 1.0, 0.0 end
    if u < 0.0 then u = 0.0 end
    local k = 1.0 - u
    return K0 + (1.0 - K0) * (1.0 - k * k), (1.0 - K0) * 2.0 * k / RIM
end

-- ---------------------------------------------------------------------------
-- 雕件对象
-- ---------------------------------------------------------------------------
---@class CarveShapePt
---@field gx number
---@field gz number
---@field keep boolean
---@field K number|nil
---@field Kd number|nil

---@class CarveTopPt
---@field y number
---@field nx number
---@field ny number
---@field nz number

---@class Carving
---@field rough table
---@field design string
---@field place table
---@field nx integer
---@field nz integer
---@field vw integer
---@field NV integer
---@field dx number
---@field dz number
---@field tw integer
---@field th integer
---@field ntx integer
---@field ntz integer
---@field nTiles integer
---@field light number
---@field heat number
---@field node Node
---@field geom CustomGeometry
---@field X number[]
---@field Z number[]
---@field D number[]
---@field H number[]
---@field T number[]
---@field RG integer[]
---@field slab number[]
---@field shape table<integer, CarveShapePt>
---@field top table<integer, CarveTopPt>
---@field cellOK boolean[]
---@field dirtyTiles table<integer, boolean>
---@field texDirty boolean
---@field geomDirty boolean
---@field mapImg Image
---@field mapTex Texture2D
---@field polImg Image
---@field polTex Texture2D
---@field polGrid number[]
---@field mat Material
---@field mm number
---@field steps integer
---@field sigma number
---@field crackR number
---@field toRough number[]
local Carving = {}
Carving.__index = Carving
M.Carving = Carving

local function encY(y)
    return max(0.0, min(1.0, (y + HY) / (2.0 * HY)))
end

---@param parent Node
---@param rough table
---@param opts table { design, place, toRough, polish, ideal, res, steps }
---@return Carving
function M.CreateCarving(parent, rough, opts)
    opts = opts or {}
    local rs = RES[opts.res or "hi"] or RES.hi
    local self = setmetatable({}, Carving)
    self.rough = rough
    self.design = opts.design or "leaf"
    self.place = opts.place or CarveData.DefaultPlace()
    self.nx, self.nz = rs.nx, rs.nz
    self.vw = rs.nx + 1
    self.NV = (rs.nx + 1) * (rs.nz + 1)
    self.dx = 2.0 * GX / rs.nx
    self.dz = 2.0 * GZ / rs.nz
    self.tw, self.th = rs.tw, rs.th
    self.ntx = ceil(rs.nx / rs.tw)
    self.ntz = ceil(rs.nz / rs.th)
    self.nTiles = self.ntx * self.ntz
    self.light = 1.0
    self.heat = 0.0

    self.node = (parent or Gfx.scene):CreateChild(opts.name or "JadeCarving")
    self.geom = self.node:CreateComponent("CustomGeometry")
    self.geom:SetNumGeometries(self.nTiles + 1)

    -- 网格点坐标
    self.X, self.Z = {}, {}
    for j = 0, self.nz do
        for i = 0, self.nx do
            local k = j * self.vw + i + 1
            self.X[k] = -GX + i * self.dx
            self.Z[k] = -GZ + j * self.dz
        end
    end

    self.D, self.H, self.T, self.RG = {}, {}, {}, {}
    self.TD = {}
    self.slab = {}
    for k = 1, self.NV do
        self.slab[k] = M.SlabD(self.X[k], self.Z[k])
        self.D[k] = self.slab[k]
        self.TD[k] = self.slab[k]
        self.H[k] = TOP
        self.T[k] = TOP
        self.RG[k] = 0
    end
    self.shape = {}
    self.top = {}
    self.dirtyTiles = {}
    self.bfsVis = {}
    self.bfsQ = {}
    self.bfsGen = 0
    self.guideMode = 0.0
    self.interactive = false
    self.initWasteCount = 0
    self.initReliefNeed = 0.0
    self.texDirty = true
    self.geomDirty = false
    self.shapeDirty = false

    -- 材质
    local mat = Material:new()
    if not mat:SetSurfaceShader(SHADER) then
        print("[CarveMesh] failed to load " .. SHADER)
    end
    if _G.CULL_CCW then mat:SetCullMode(CULL_CCW) end
    local envTex = Gfx.EnvAtlas("color")
    if envTex then mat:SetSurfaceTexture("env_atlas", envTex) end

    self.mapImg = Gfx.NewImage(self.vw, self.nz + 1)
    self.mapTex = Texture2D:new()
    if self.mapTex.SetSRGB then self.mapTex:SetSRGB(false) end
    if self.mapTex.SetNumLevels then self.mapTex:SetNumLevels(1) end
    if self.mapTex.SetFilterMode and _G.FILTER_BILINEAR then self.mapTex:SetFilterMode(FILTER_BILINEAR) end
    if self.mapTex.SetAddressMode and _G.COORD_U and _G.COORD_V and _G.ADDRESS_CLAMP then
        self.mapTex:SetAddressMode(COORD_U, ADDRESS_CLAMP)
        self.mapTex:SetAddressMode(COORD_V, ADDRESS_CLAMP)
    end
    self.polImg = Gfx.NewImage(POL_W, POL_H)
    self.polTex = Texture2D:new()
    if self.polTex.SetSRGB then self.polTex:SetSRGB(false) end
    if self.polTex.SetNumLevels then self.polTex:SetNumLevels(1) end
    if self.polTex.SetFilterMode and _G.FILTER_BILINEAR then self.polTex:SetFilterMode(FILTER_BILINEAR) end
    if self.polTex.SetAddressMode and _G.COORD_U and _G.COORD_V and _G.ADDRESS_CLAMP then
        self.polTex:SetAddressMode(COORD_U, ADDRESS_CLAMP)
        self.polTex:SetAddressMode(COORD_V, ADDRESS_CLAMP)
    end
    self.polGrid = {}
    for i = 1, POL_W * POL_H do self.polGrid[i] = 0.0 end
    self.mat = mat

    local H = JadeData.HUES[rough.hue] or JadeData.HUES.green
    local bc = JadeData.BodyColor(rough.zhong or 0.6, rough.stone)
    local cracks = JadeData.CracksOf(rough)
    local cr = cracks[1]
    self.mm = CarveData.MM
    self.steps = opts.steps or 20
    self.sigma = JadeData.SigmaMM(rough.zhong or 0.6)
    self.crackR = cr and cr.r or 0.0
    self:SetToRough(opts.toRough or Poly.MatIdentity())
    mat:SetShaderParameter("u_j", Variant(Vector4(rough.J.scale, rough.J.thr, rough.J.vein, rough.J.warp)))
    mat:SetShaderParameter("u_j2", Variant(Vector4(rough.J.cotton, rough.zhong or 0.6, rough.J.seed, 0.0)))
    mat:SetShaderParameter("u_params", Variant(Vector4(self.mm, 1.15, 1.0, 0.0)))
    mat:SetShaderParameter("u_params2", Variant(Vector4(self.sigma, self.steps, 0.0, self.crackR)))
    mat:SetShaderParameter("u_env_log", Variant(Vector2(-14.0, 24.0)))
    mat:SetShaderParameter("u_hue", Variant(Vector3(H.col[1], H.col[2], H.col[3])))
    mat:SetShaderParameter("u_hue_deep", Variant(Vector3(H.deep[1], H.deep[2], H.deep[3])))
    mat:SetShaderParameter("u_body", Variant(Vector3(bc[1], bc[2], bc[3])))
    JadeMat.ApplyFlawUniforms(mat, rough)
    mat:SetShaderParameter("u_carve", Variant(Vector4(GX, GZ, self.vw, self.nz + 1)))
    self:_uploadCarve2()

    if opts.ideal then
        self:SetDesign(self.design, self.place, true)
    else
        self:_rebuildShape()
    end
    self:SetPolish(opts.polish or 0.0)
    self:UploadMap()
    mat:SetSurfaceTexture("carve_map", self.mapTex)
    mat:SetSurfaceTexture("pol_map", self.polTex)
    self.geom:SetMaterial(mat)
    return self
end

function Carving:_uploadCarve2()
    self.mat:SetShaderParameter("u_carve2", Variant(Vector4(HY, RIM, self.heat, self.guideMode or 0.0)))
end

function Carving:SetToRough(m)
    self.toRough = m
    self.mat:SetShaderParameter("u_to_rough", Variant(toMatrix4(m)))
end

function Carving:SetHeat(v)
    self.heat = max(0.0, min(1.0, v))
    self:_uploadCarve2()
end

function Carving:SetGuideMode(v)
    self.guideMode = (v and v > 0.5) and 1.0 or 0.0
    self:_uploadCarve2()
end

--- 定稿题材：外形 = 题材 ∩ 料坯，写入目标高度与俏色分区；ideal 时顶面直接取目标（成品展示）
function Carving:SetDesign(id, place, ideal)
    self.design = id
    self.place = place or CarveData.DefaultPlace()
    self.TD = self.TD or {}
    for k = 1, self.NV do
        local d, T, region = CarveData.EvalAt(id, self.place, self.X[k], self.Z[k])
        self.D[k] = max(d, self.slab[k])
        self.TD[k] = self.D[k]
        self.T[k] = T
        self.RG[k] = region
        if ideal then self.H[k] = T end
    end
    self.interactive = false
    self.guideMode = 0.0
    self:_uploadCarve2()
    self.texDirty = true
    self:_rebuildShape()
    if self.mapTex then self:UploadMap() end
end

--- 回到整块料坯（构思阶段）
function Carving:SetSlab()
    self.TD = self.TD or {}
    for k = 1, self.NV do
        self.D[k] = self.slab[k]
        self.TD[k] = self.slab[k]
        self.H[k] = TOP
    end
    self.interactive = false
    self.guideMode = 0.0
    self:_uploadCarve2()
    self.texDirty = true
    self:_rebuildShape()
    if self.mapTex then self:UploadMap() end
end

--- 进入交互式电磨雕刻：整块实心料坯开雕，靠玩家点按/拖移剥落废料并显出浮雕
function Carving:BeginInteractiveCarve(id, place)
    self.design = id
    self.place = place or CarveData.DefaultPlace()
    self.TD = self.TD or {}
    local wc, rneed = 0, 0.0
    for k = 1, self.NV do
        local d, T, region = CarveData.EvalAt(id, self.place, self.X[k], self.Z[k])
        local td = max(d, self.slab[k])
        self.TD[k] = td
        self.D[k] = (td >= 0.0) and max(self.slab[k], -0.18) or self.slab[k]
        self.T[k] = (td < 0.0) and T or max(CarveData.FLOOR, 0.04)
        self.H[k] = TOP
        self.RG[k] = region
        if self.slab[k] < 0.0 and td >= 0.0 then
            wc = wc + 1
        elseif td < -0.01 then
            rneed = rneed + max(0.005, TOP - self.T[k])
        end
    end
    self.initWasteCount = max(1, wc)
    self.initReliefNeed = max(0.01, rneed)
    self.interactive = true
    self.heat = 0.0
    self.guideMode = 1.0
    self.texDirty = true
    self.shapeDirty = false
    self:_uploadCarve2()
    self:_rebuildShape()
    if self.mapTex then self:UploadMap() end
end

-- 外形相关的顶点属性：是否在形内、圆边系数与距离场梯度
function Carving:_computeShape()
    local vw, nx, nz = self.vw, self.nx, self.nz
    local D = self.D
    local sh = self.shape
    for j = 0, nz do
        for i = 0, nx do
            local k = j * vw + i + 1
            local kl = (i > 0) and k - 1 or k
            local kr = (i < nx) and k + 1 or k
            local kd = (j > 0) and k - vw or k
            local ku = (j < nz) and k + vw or k
            local gx = (D[kr] - D[kl]) / (((i < nx) and 1 or 0) + ((i > 0) and 1 or 0)) / self.dx
            local gz = (D[ku] - D[kd]) / (((j < nz) and 1 or 0) + ((j > 0) and 1 or 0)) / self.dz
            local e = sh[k]
            if not e then
                e = {}
                sh[k] = e
            end
            e.gx, e.gz = gx, gz
            e.keep = D[k] < 0.0
            if e.keep then
                e.K, e.Kd = rimK(-D[k])
            end
        end
    end
    -- 单元是否输出：至少一角在形内（跨边界的单元按 Marching Squares 裁到边界上）
    self.cellOK = self.cellOK or {}
    for j = 0, nz - 1 do
        for i = 0, nx - 1 do
            local a = j * vw + i + 1
            local b, c, dd = a + 1, a + vw + 1, a + vw
            self.cellOK[j * nx + i + 1] = D[a] < 0.0 or D[b] < 0.0 or D[c] < 0.0 or D[dd] < 0.0
        end
    end
end

function Carving:_computeShapeRect(i0, i1, j0, j1)
    local vw, nx, nz = self.vw, self.nx, self.nz
    local D, sh = self.D, self.shape
    i0, i1 = max(0, i0), min(nx, i1)
    j0, j1 = max(0, j0), min(nz, j1)
    for j = j0, j1 do
        for i = i0, i1 do
            local k = j * vw + i + 1
            local kl = (i > 0) and k - 1 or k
            local kr = (i < nx) and k + 1 or k
            local kd = (j > 0) and k - vw or k
            local ku = (j < nz) and k + vw or k
            local gx = (D[kr] - D[kl]) / (((i < nx) and 1 or 0) + ((i > 0) and 1 or 0)) / self.dx
            local gz = (D[ku] - D[kd]) / (((j < nz) and 1 or 0) + ((j > 0) and 1 or 0)) / self.dz
            local e = sh[k]
            if not e then
                e = {}
                sh[k] = e
            end
            e.gx, e.gz = gx, gz
            e.keep = D[k] < 0.0
            if e.keep then
                e.K, e.Kd = rimK(-D[k])
            end
        end
    end
    local ci0, ci1 = max(0, i0 - 1), min(nx - 1, i1)
    local cj0, cj1 = max(0, j0 - 1), min(nz - 1, j1)
    for j = cj0, cj1 do
        for i = ci0, ci1 do
            local a = j * vw + i + 1
            local b, c, dd = a + 1, a + vw + 1, a + vw
            self.cellOK[j * nx + i + 1] = D[a] < 0.0 or D[b] < 0.0 or D[c] < 0.0 or D[dd] < 0.0
        end
    end
end

function Carving:_relaxRimAround(ci0, ci1, cj0, cj1)
    local nx, nz, vw = self.nx, self.nz, self.vw
    local D, TD = self.D, self.TD
    local r0, r1 = max(0, ci0 - 5), min(nx, ci1 + 5)
    local s0, s1 = max(0, cj0 - 5), min(nz, cj1 + 5)
    for j = s0, s1 do
        for i = r0, r1 do
            local k = j * vw + i + 1
            if TD[k] < 0.0 and D[k] < TD[k] then
                local exposed = false
                for dj = -2, 2 do
                    local jj = j + dj
                    if jj >= 0 and jj <= nz then
                        for di = -2, 2 do
                            local ii = i + di
                            if ii >= 0 and ii <= nx and D[jj * vw + ii + 1] >= 0.0 then
                                exposed = true
                                break
                            end
                        end
                    end
                    if exposed then break end
                end
                if exposed then
                    D[k] = TD[k]
                end
            end
        end
    end
end

-- 顶面顶点（依赖外形与高度）
function Carving:_computeTop(i0, i1, j0, j1)
    local vw, nx, nz = self.vw, self.nx, self.nz
    local H, sh, top = self.H, self.shape, self.top
    i0, i1 = max(0, i0), min(nx, i1)
    j0, j1 = max(0, j0), min(nz, j1)
    for j = j0, j1 do
        for i = i0, i1 do
            local k = j * vw + i + 1
            local e = sh[k]
            local t = top[k]
            if not t then
                t = {}
                top[k] = t
            end
            if e.keep then
                local kl = (i > 0) and k - 1 or k
                local kr = (i < nx) and k + 1 or k
                local kd = (j > 0) and k - vw or k
                local ku = (j < nz) and k + vw or k
                local hx = (H[kr] - H[kl]) / (((i < nx) and 1 or 0) + ((i > 0) and 1 or 0)) / self.dx
                local hz = (H[ku] - H[kd]) / (((j < nz) and 1 or 0) + ((j > 0) and 1 or 0)) / self.dz
                local h = H[k]
                t.y = h * e.K
                local fx = hx * e.K - h * e.Kd * e.gx
                local fz = hz * e.K - h * e.Kd * e.gz
                local l = sqrt(fx * fx + 1.0 + fz * fz)
                t.nx, t.ny, t.nz = -fx / l, 1.0 / l, -fz / l
            end
        end
    end
end

local vA, vB, vC = nil, nil, nil
local nA, nB, nC = nil, nil, nil
local function ensureVecs()
    if not vA then
        vA, vB, vC = Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, 0)
        nA, nB, nC = Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0)
    end
end

-- 输出一个三角形，按平均法线校正绕序（UrhoX：(v1-v0)×(v2-v0)·n ≥ 0 为正面）
local function emit(geom, ax, ay, az, anx, any, anz, bx, by, bz, bnx, bny, bnz, cx, cy, cz, cnx, cny, cnz)
    local ux, uy, uz = bx - ax, by - ay, bz - az
    local wx, wy, wz = cx - ax, cy - ay, cz - az
    local px = uy * wz - uz * wy
    local py = uz * wx - ux * wz
    local pz = ux * wy - uy * wx
    if px * px + py * py + pz * pz < 1e-14 then return end
    vA.x, vA.y, vA.z = ax, ay, az; nA.x, nA.y, nA.z = anx, any, anz
    if px * (anx + bnx + cnx) + py * (any + bny + cny) + pz * (anz + bnz + cnz) >= 0 then
        vB.x, vB.y, vB.z = bx, by, bz; nB.x, nB.y, nB.z = bnx, bny, bnz
        vC.x, vC.y, vC.z = cx, cy, cz; nC.x, nC.y, nC.z = cnx, cny, cnz
    else
        vB.x, vB.y, vB.z = cx, cy, cz; nB.x, nB.y, nB.z = cnx, cny, cnz
        vC.x, vC.y, vC.z = bx, by, bz; nC.x, nC.y, nC.z = bnx, bny, bnz
    end
    geom:DefineVertex(vA); geom:DefineNormal(nA)
    geom:DefineVertex(vB); geom:DefineNormal(nB)
    geom:DefineVertex(vC); geom:DefineNormal(nC)
end

-- 单元多边形缓冲（Marching Squares：形内角点 + 跨界边上的零点）
local PX, PY, PZ, QX, QY, QZ = {}, {}, {}, {}, {}, {}
local CR, CGX, CGZ, CH = {}, {}, {}, {}
local _, KD0 = rimK(0.0)

function Carving:_pushCorner(n, k, bottom)
    local e = self.shape[k]
    CR[n] = false
    PX[n], PZ[n] = self.X[k], self.Z[k]
    if bottom then
        PY[n] = -HY * e.K
        local fx, fz = HY * e.Kd * e.gx, HY * e.Kd * e.gz
        local l = sqrt(fx * fx + 1.0 + fz * fz)
        QX[n], QY[n], QZ[n] = fx / l, -1.0 / l, fz / l
    else
        local t = self.top[k]
        PY[n] = t.y
        QX[n], QY[n], QZ[n] = t.nx, t.ny, t.nz
    end
end

function Carving:_pushCross(n, k1, k2, bottom)
    local D, X, Z, sh = self.D, self.X, self.Z, self.shape
    local d1, d2 = D[k1], D[k2]
    local t = d1 / (d1 - d2)
    PX[n] = X[k1] + (X[k2] - X[k1]) * t
    PZ[n] = Z[k1] + (Z[k2] - Z[k1]) * t
    local e1, e2 = sh[k1], sh[k2]
    local gx = e1.gx + (e2.gx - e1.gx) * t
    local gz = e1.gz + (e2.gz - e1.gz) * t
    CR[n], CGX[n], CGZ[n] = true, gx, gz
    local s
    if bottom then
        PY[n] = -HY * K0
        s = HY * KD0
        local fx, fz = s * gx, s * gz
        local l = sqrt(fx * fx + 1.0 + fz * fz)
        QX[n], QY[n], QZ[n] = fx / l, -1.0 / l, fz / l
    else
        local h = self.H[k1] + (self.H[k2] - self.H[k1]) * t
        CH[n] = h
        PY[n] = h * K0
        s = max(0.0, h) * KD0
        local fx, fz = s * gx, s * gz
        local l = sqrt(fx * fx + 1.0 + fz * fz)
        QX[n], QY[n], QZ[n] = fx / l, 1.0 / l, fz / l
    end
end

-- 组装单元 a→b→c→d 的形内多边形并扇形三角化
function Carving:_emitCell(geom, a, b, c, d, bottom)
    local D = self.D
    local n = 0
    local ia, ib, ic, id = D[a] < 0.0, D[b] < 0.0, D[c] < 0.0, D[d] < 0.0
    if ia then n = n + 1; self:_pushCorner(n, a, bottom) end
    if ia ~= ib then n = n + 1; self:_pushCross(n, ia and a or b, ia and b or a, bottom) end
    if ib then n = n + 1; self:_pushCorner(n, b, bottom) end
    if ib ~= ic then n = n + 1; self:_pushCross(n, ib and b or c, ib and c or b, bottom) end
    if ic then n = n + 1; self:_pushCorner(n, c, bottom) end
    if ic ~= id then n = n + 1; self:_pushCross(n, ic and c or d, ic and d or c, bottom) end
    if id then n = n + 1; self:_pushCorner(n, d, bottom) end
    if id ~= ia then n = n + 1; self:_pushCross(n, id and d or a, id and a or d, bottom) end
    for m = 2, n - 1 do
        emit(geom,
            PX[1], PY[1], PZ[1], QX[1], QY[1], QZ[1],
            PX[m], PY[m], PZ[m], QX[m], QY[m], QZ[m],
            PX[m + 1], PY[m + 1], PZ[m + 1], QX[m + 1], QY[m + 1], QZ[m + 1])
    end
    if bottom then return end
    -- 侧壁：多边形里相邻两个零点之间就是一段外形边，立一片竖直侧壁（随顶面一起重建）
    local yb = -HY * K0
    for m = 1, n do
        local m2 = (m % n) + 1
        if CR[m] and CR[m2] then
            local l1 = sqrt(CGX[m] * CGX[m] + CGZ[m] * CGZ[m])
            local l2 = sqrt(CGX[m2] * CGX[m2] + CGZ[m2] * CGZ[m2])
            if l1 < 1e-6 then l1 = 1.0 end
            if l2 < 1e-6 then l2 = 1.0 end
            local n1x, n1z = CGX[m] / l1, CGZ[m] / l1
            local n2x, n2z = CGX[m2] / l2, CGZ[m2] / l2
            emit(geom,
                PX[m], PY[m], PZ[m], n1x, 0.0, n1z,
                PX[m2], PY[m2], PZ[m2], n2x, 0.0, n2z,
                PX[m2], yb, PZ[m2], n2x, 0.0, n2z)
            emit(geom,
                PX[m], PY[m], PZ[m], n1x, 0.0, n1z,
                PX[m2], yb, PZ[m2], n2x, 0.0, n2z,
                PX[m], yb, PZ[m], n1x, 0.0, n1z)
        end
    end
end

function Carving:_buildTile(t)
    ensureVecs()
    local geom = self.geom
    local tx = t % self.ntx
    local tz = floor(t / self.ntx)
    local i0, i1 = tx * self.tw, min(self.nx, (tx + 1) * self.tw) - 1
    local j0, j1 = tz * self.th, min(self.nz, (tz + 1) * self.th) - 1
    local vw, nx = self.vw, self.nx
    local ok = self.cellOK
    geom:BeginGeometry(t, TRIANGLE_LIST)
    for j = j0, j1 do
        for i = i0, i1 do
            if ok[j * nx + i + 1] then
                local a = j * vw + i + 1
                self:_emitCell(geom, a, a + 1, a + vw + 1, a + vw, false)
            end
        end
    end
end

function Carving:_buildBottom()
    ensureVecs()
    local geom = self.geom
    local vw, nx, nz = self.vw, self.nx, self.nz
    local ok = self.cellOK
    geom:BeginGeometry(self.nTiles, TRIANGLE_LIST)
    for j = 0, nz - 1 do
        for i = 0, nx - 1 do
            if ok[j * nx + i + 1] then
                local a = j * vw + i + 1
                self:_emitCell(geom, a, a + 1, a + vw + 1, a + vw, true)
            end
        end
    end
end

function Carving:_rebuildShape()
    self:_computeShape()
    self:_computeTop(0, self.nx, 0, self.nz)
    for t = 0, self.nTiles - 1 do self:_buildTile(t) end
    self:_buildBottom()
    self.dirtyTiles = {}
    self.geom:Commit()
    self.geom:SetMaterial(self.mat)
    self.texDirty = true
end

function Carving:_markDirty(i0, i1, j0, j1)
    local ti0 = max(0, floor((i0 - 1) / self.tw))
    local ti1 = min(self.ntx - 1, floor(i1 / self.tw))
    local tj0 = max(0, floor((j0 - 1) / self.th))
    local tj1 = min(self.ntz - 1, floor(j1 / self.th))
    for tj = tj0, tj1 do
        for ti = ti0, ti1 do
            self.dirtyTiles[tj * self.ntx + ti] = true
        end
    end
    self.geomDirty = true
end

--- 把脏块网格与距离场贴图提交到 GPU（调用方节流，约 12 次/秒；切出外轮廓时同步更新底面）
function Carving:Flush()
    if self.geomDirty then
        for t in pairs(self.dirtyTiles) do self:_buildTile(t) end
        self.dirtyTiles = {}
        self.geomDirty = false
        if self.shapeDirty then
            self.shapeDirty = false
            self:_buildBottom()
        end
        self.geom:Commit()
        self.geom:SetMaterial(self.mat)
    end
    if self.texDirty then self:UploadMap() end
end

function Carving:UploadMap()
    local c = Color(0, 0, 0, 1)
    local vw = self.vw
    local TD = self.TD
    for j = 0, self.nz do
        for i = 0, self.nx do
            local k = j * vw + i + 1
            c.r = max(0.0, min(1.0, self.D[k] * 2.0 + 0.5))
            c.g = encY(self.H[k])
            c.b = encY(self.T[k])
            c.a = max(0.0, min(1.0, ((TD and TD[k]) or self.D[k]) * 2.0 + 0.5))
            self.mapImg:SetPixel(i, j, c)
        end
    end
    self.mapTex:SetData(self.mapImg, false)
    self.texDirty = false
end

--- 局部点 -> 最近网格点下标
function Carving:VertexAt(x, z)
    local i = floor((x + GX) / self.dx + 0.5)
    local j = floor((z + GZ) / self.dz + 0.5)
    if i < 0 or i > self.nx or j < 0 or j > self.nz then return nil end
    return j * self.vw + i + 1, i, j
end

--- 题材最高处（挂绳钻孔位置，取形内略靠里一点）
function Carving:TopPoint()
    local bx, bz = 0.0, -1e9
    for k = 1, self.NV do
        if self.D[k] < -0.045 and self.Z[k] > bz then
            bx, bz = self.X[k], self.Z[k]
        end
    end
    if bz < -1e8 then return 0.0, HZ * 0.8 end
    return bx, bz
end

function Carving:InsideAt(x, z)
    local k = self:VertexAt(x, z)
    return k ~= nil and self.D[k] < 0.0
end

local function chipHash(i, j)
    return (((i * 73856093) ~ (j * 19349663)) & 255) / 255.0
end

--- 交互式电磨开雕：形外余料啃出不规则崩茬并后退外形距离场，形内护止到目标浮雕深度不伤玉肉
function Carving:ChipAt(x, z, toolId, dt, isTap)
    local tool = M.TOOLS[toolId] or M.TOOLS.rough
    local R = tool.radius
    local i0 = max(0, floor((x - R + GX) / self.dx))
    local i1 = min(self.nx, ceil((x + R + GX) / self.dx))
    local j0 = max(0, floor((z - R + GZ) / self.dz))
    local j1 = min(self.nz, ceil((z + R + GZ) / self.dz))
    local chippedWaste, reliefRemoved = 0, 0.0
    local touchedShape, touchedH = false, false
    local wi0, wi1, wj0, wj1 = self.nx, 0, self.nz, 0
    local vw = self.vw
    local H, T, D, TD, X, Z = self.H, self.T, self.D, self.TD, self.X, self.Z
    for j = j0, j1 do
        for i = i0, i1 do
            local k = j * vw + i + 1
            local ddx, ddz = X[k] - x, Z[k] - z
            local r2 = (ddx * ddx + ddz * ddz) / (R * R)
            if r2 < 1.0 then
                if TD[k] >= 0.0 then
                    local rEff = r2 + (chipHash(i, j) - 0.5) * 0.28
                    if rEff < 1.0 and D[k] < 0.0 then
                        local goalD = max(0.018, TD[k])
                        local fall = max(0.0, 1.0 - max(0.0, rEff))
                        local stepD = isTap and (tool.tapD * (1.05 - r2 * 0.55))
                            or (tool.dRate * dt * (fall ^ 0.65 + 0.18))
                        local nd = min(goalD, D[k] + stepD)
                        if nd > D[k] then
                            if D[k] < 0.0 and nd >= 0.0 then
                                chippedWaste = chippedWaste + 1
                                if i < wi0 then wi0 = i end
                                if i > wi1 then wi1 = i end
                                if j < wj0 then wj0 = j end
                                if j > wj1 then wj1 = j end
                            end
                            D[k] = nd
                            touchedShape = true
                        end
                    end
                elseif D[k] < 0.02 and H[k] > T[k] then
                    local f = 1.0 - r2
                    f = f * f
                    local stepH = isTap and (tool.tapH * (0.45 + 0.55 * (1.0 - r2)))
                        or (tool.hRate * dt * (0.35 + 0.65 * f))
                    local nh = max(T[k], H[k] - stepH)
                    if nh < H[k] then
                        reliefRemoved = reliefRemoved + (H[k] - nh)
                        H[k] = nh
                        touchedH = true
                    end
                end
            end
        end
    end
    local ui0, ui1, uj0, uj1 = i0 - 1, i1 + 1, j0 - 1, j1 + 1
    if chippedWaste > 0 then
        self:_relaxRimAround(wi0, wi1, wj0, wj1)
        ui0 = min(ui0, wi0 - 6)
        ui1 = max(ui1, wi1 + 6)
        uj0 = min(uj0, wj0 - 6)
        uj1 = max(uj1, wj1 + 6)
    end
    if touchedShape then
        self:_computeShapeRect(ui0, ui1, uj0, uj1)
        self.shapeDirty = true
    end
    if touchedShape or touchedH then
        self:_computeTop(ui0, ui1, uj0, uj1)
        self:_markDirty(ui0, ui1, uj0, uj1)
        self.texDirty = true
    end
    return chippedWaste, reliefRemoved
end

--- 检测并整块崩落与主玉体脱离连接的孤立废料岛
function Carving:DetachIslands()
    if not self.interactive then return {} end
    local nx, nz, vw, NV = self.nx, self.nz, self.vw, self.NV
    local D, TD, X, Z = self.D, self.TD, self.X, self.Z
    local gen = (self.bfsGen or 0) + 1
    self.bfsGen = gen
    local vis, q = self.bfsVis, self.bfsQ
    local head, tail = 1, 0
    for k = 1, NV do
        if TD[k] < 0.0 and D[k] < 0.0 then
            vis[k] = gen
            tail = tail + 1
            q[tail] = k
        end
    end
    while head <= tail do
        local cur = q[head]
        head = head + 1
        local idx0 = cur - 1
        local i = idx0 % vw
        local j = floor(idx0 / vw)
        if i > 0 then
            local nb = cur - 1
            if D[nb] < 0.0 and vis[nb] ~= gen then vis[nb] = gen; tail = tail + 1; q[tail] = nb end
        end
        if i < nx then
            local nb = cur + 1
            if D[nb] < 0.0 and vis[nb] ~= gen then vis[nb] = gen; tail = tail + 1; q[tail] = nb end
        end
        if j > 0 then
            local nb = cur - vw
            if D[nb] < 0.0 and vis[nb] ~= gen then vis[nb] = gen; tail = tail + 1; q[tail] = nb end
        end
        if j < nz then
            local nb = cur + vw
            if D[nb] < 0.0 and vis[nb] ~= gen then vis[nb] = gen; tail = tail + 1; q[tail] = nb end
        end
    end

    local islands = {}
    local bi0, bi1, bj0, bj1 = nx, 0, nz, 0
    for k = 1, NV do
        if D[k] < 0.0 and TD[k] >= 0.0 and vis[k] ~= gen then
            vis[k] = gen
            q[1] = k
            local ih, it = 1, 1
            local sx, sz = 0.0, 0.0
            while ih <= it do
                local cur = q[ih]
                ih = ih + 1
                sx = sx + X[cur]
                sz = sz + Z[cur]
                local idx0 = cur - 1
                local ci = idx0 % vw
                local cj = floor(idx0 / vw)
                if ci < bi0 then bi0 = ci end
                if ci > bi1 then bi1 = ci end
                if cj < bj0 then bj0 = cj end
                if cj > bj1 then bj1 = cj end
                D[cur] = max(0.018, TD[cur])
                if ci > 0 then
                    local nb = cur - 1
                    if D[nb] < 0.0 and TD[nb] >= 0.0 and vis[nb] ~= gen then vis[nb] = gen; it = it + 1; q[it] = nb end
                end
                if ci < nx then
                    local nb = cur + 1
                    if D[nb] < 0.0 and TD[nb] >= 0.0 and vis[nb] ~= gen then vis[nb] = gen; it = it + 1; q[it] = nb end
                end
                if cj > 0 then
                    local nb = cur - vw
                    if D[nb] < 0.0 and TD[nb] >= 0.0 and vis[nb] ~= gen then vis[nb] = gen; it = it + 1; q[it] = nb end
                end
                if cj < nz then
                    local nb = cur + vw
                    if D[nb] < 0.0 and TD[nb] >= 0.0 and vis[nb] ~= gen then vis[nb] = gen; it = it + 1; q[it] = nb end
                end
            end
            islands[#islands + 1] = { cx = sx / it, cz = sz / it, count = it }
        end
    end
    if #islands > 0 then
        self:_relaxRimAround(bi0, bi1, bj0, bj1)
        local ui0, ui1, uj0, uj1 = bi0 - 6, bi1 + 6, bj0 - 6, bj1 + 6
        self:_computeShapeRect(ui0, ui1, uj0, uj1)
        self:_computeTop(ui0, ui1, uj0, uj1)
        self:_markDirty(ui0, ui1, uj0, uj1)
        self.shapeDirty = true
        self.texDirty = true
    end
    return islands
end

--- 完工收边：去除极微残角并切回纯玉雕面，准备抛光
function Carving:SnapFinish(keepPartialRelief)
    self.interactive = false
    self.heat = 0.0
    self.guideMode = 0.0
    self:_uploadCarve2()
    local TD, D, H, T = self.TD, self.D, self.H, self.T
    for k = 1, self.NV do
        D[k] = TD[k]
        if keepPartialRelief and TD[k] < 0.0 then
            H[k] = H[k] * 0.25 + T[k] * 0.75
        else
            H[k] = T[k]
        end
    end
    self:_rebuildShape()
    if self.mapTex then self:UploadMap() end
end

--- 寻找下一个推荐下刀点（优先外围余料右上侧，余料清净后转向浮雕高点）
function Carving:FindHintPoint()
    local bestK, bestScore = nil, -1e9
    local D, TD, X, Z, H, T = self.D, self.TD, self.X, self.Z, self.H, self.T
    for k = 1, self.NV do
        if TD[k] >= 0.0 and D[k] < 0.0 then
            local x, z = X[k], Z[k]
            local inFrame = (x <= 0.44 and z <= 0.66) and 0.8 or 0.0
            local sc = x * 0.65 + z * 0.85 + inFrame
            if sc > bestScore then bestScore, bestK = sc, k end
        end
    end
    if bestK then
        return X[bestK], Z[bestK], true
    end
    bestScore = -1e9
    for k = 1, self.NV do
        if TD[k] < -0.01 then
            local rem = H[k] - T[k]
            if rem > 0.008 and rem > bestScore then
                bestScore, bestK = rem, k
            end
        end
    end
    if bestK then
        return X[bestK], Z[bestK], false
    end
    return 0.0, 0.0, false
end

function Carving:CarveAt(x, z, toolId, dt)
    return self:ChipAt(x, z, toolId, dt, false)
end

--- 雕刻进度与雕工（外围废料剥落 + 浮雕层次完成度）
function Carving:Stats()
    if self.interactive then
        local wasteLeft, rem = 0, 0.0
        local H, T, D, TD, slab = self.H, self.T, self.D, self.TD, self.slab
        for k = 1, self.NV do
            if slab[k] < 0.0 and TD[k] >= 0.0 then
                if D[k] < 0.0 then wasteLeft = wasteLeft + 1 end
            elseif TD[k] < -0.01 then
                local h = H[k]
                local t = T[k]
                if h > t then rem = rem + (h - t) end
            end
        end
        local wasteFrac = max(0.0, min(1.0, 1.0 - wasteLeft / max(1, self.initWasteCount or 1)))
        local reliefFrac = max(0.0, min(1.0, 1.0 - rem / max(0.01, self.initReliefNeed or 0.01)))
        local progress = max(0.0, min(1.0, 0.55 * wasteFrac + 0.45 * reliefFrac))
        local q = max(0.68, min(1.0, 0.68 + 0.32 * max(0.0, (progress - 0.50) / 0.46)))
        return {
            progress = progress,
            carveQ = q,
            wasteFrac = wasteFrac,
            reliefFrac = reliefFrac,
            roughDone = wasteFrac,
            over = 0.0,
        }
    end
    local need, rem = 0.0, 0.0
    local H, T, D = self.H, self.T, self.D
    for k = 1, self.NV do
        if D[k] < -0.01 then
            local t = T[k]
            need = need + max(0.005, TOP - t)
            local h = H[k]
            if h > t then rem = rem + (h - t) end
        end
    end
    if need <= 0 then return { progress = 1.0, carveQ = 1.0, roughDone = 1.0, over = 0.0 } end
    local progress = max(0.0, min(1.0, 1.0 - rem / need))
    return {
        progress = progress,
        carveQ = max(0.68, min(1.0, 0.68 + 0.32 * progress)),
        wasteFrac = progress,
        reliefFrac = progress,
        roughDone = progress,
        over = 0.0,
    }
end

-- ---------------------------------------------------------------------------
-- 抛光（平面投影 24×32 抛光度贴图）
-- ---------------------------------------------------------------------------
function Carving:UploadPolTex()
    local c = Color(0, 0, 0, 1)
    for row = 0, POL_H - 1 do
        for col = 0, POL_W - 1 do
            local v = self.polGrid[row * POL_W + col + 1]
            c.r, c.g, c.b, c.a = v, v, v, 1.0
            self.polImg:SetPixel(col, row, c)
        end
    end
    self.polTex:SetData(self.polImg, false)
end

function Carving:SetPolish(v)
    v = max(0.0, min(1.0, v))
    for i = 1, POL_W * POL_H do self.polGrid[i] = v end
    self:UploadPolTex()
end

local function polCellCenter(col, row)
    return -GX + (col + 0.5) / POL_W * 2.0 * GX, -GZ + (row + 0.5) / POL_H * 2.0 * GZ
end

function Carving:RubAt(x, z, amt, radius)
    radius = radius or 0.16
    local changed = 0
    for row = 0, POL_H - 1 do
        for col = 0, POL_W - 1 do
            local cx, cz = polCellCenter(col, row)
            local dd = sqrt((cx - x) ^ 2 + (cz - z) ^ 2)
            if dd <= radius then
                local idx = row * POL_W + col + 1
                local nv = min(1.0, self.polGrid[idx] + amt * (1.0 - dd / radius))
                if nv > self.polGrid[idx] then
                    self.polGrid[idx] = nv
                    changed = changed + 1
                end
            end
        end
    end
    if changed > 0 then self:UploadPolTex() end
    return changed
end

function Carving:Polish()
    local s, n = 0.0, 0
    for row = 0, POL_H - 1 do
        for col = 0, POL_W - 1 do
            local cx, cz = polCellCenter(col, row)
            if self:InsideAt(cx, cz) then
                s = s + self.polGrid[row * POL_W + col + 1]
                n = n + 1
            end
        end
    end
    return n > 0 and (s / n) or 0.0
end

-- ---------------------------------------------------------------------------
-- 显示参数
-- ---------------------------------------------------------------------------
function Carving:SetLight(v)
    self.light = v
    self.mat:SetShaderParameter("u_params", Variant(Vector4(self.mm, 1.15, self.light, 0.0)))
end

function Carving:SetSteps(steps)
    self.steps = steps
    self.mat:SetShaderParameter("u_params2", Variant(Vector4(self.sigma, steps, 0.0, self.crackR)))
end

function Carving:Update(cameraNode)
    cameraNode = cameraNode or Gfx.cameraNode
    if not cameraNode or not self.node then return end
    local camObj = self.node:WorldToLocal(cameraNode.worldPosition)
    self.mat:SetShaderParameter("u_cam_obj", Variant(camObj))
    Gfx.WriteNodeRotParams(self.mat, self.node)
end

function Carving:Destroy()
    if self.node then self.node:Remove() end
    self.node = nil
end

-- ---------------------------------------------------------------------------
-- 俏色取色：在料坯局部两层（浮雕中层 / 地子层）预采样绿与棉，双线性取值
-- ---------------------------------------------------------------------------
local GN_X, GN_Z = 21, 29
local LAYERS = { 0.11, 0.01 }

function M.ColorSampler(rough, toRough)
    local gGrid, cGrid = {}, {}
    local V = Poly.V3
    for j = 0, GN_Z - 1 do
        for i = 0, GN_X - 1 do
            local x = -HX + i / (GN_X - 1) * 2.0 * HX
            local z = -HZ + j / (GN_Z - 1) * 2.0 * HZ
            local g, c = 0.0, 0.0
            for _, y in ipairs(LAYERS) do
                local q = Poly.ApplyMat4(V(x, y, z), toRough)
                local gr, ct = JadeField.JadeAt(q.x, q.y, q.z, rough.J)
                g = g + gr
                c = c + ct
            end
            gGrid[j * GN_X + i + 1] = g / #LAYERS
            cGrid[j * GN_X + i + 1] = c / #LAYERS
        end
    end
    local function lookup(grid, x, z)
        local fx = (x + HX) / (2.0 * HX) * (GN_X - 1)
        local fz = (z + HZ) / (2.0 * HZ) * (GN_Z - 1)
        fx = max(0.0, min(GN_X - 1.001, fx))
        fz = max(0.0, min(GN_Z - 1.001, fz))
        local i, j = floor(fx), floor(fz)
        local u, v = fx - i, fz - j
        local k = j * GN_X + i + 1
        local a, b = grid[k], grid[k + 1]
        local c, d = grid[k + GN_X], grid[k + GN_X + 1]
        return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v
    end
    return function(x, z) return lookup(gGrid, x, z) end,
        function(x, z) return lookup(cGrid, x, z) end
end

return M
