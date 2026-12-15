-- 多石镶嵌 3D：光环（Halo）金框 / 网球手链链节 + 配石（单翻小圆钻）+ 压珠起钉
-- 坐标：父节点局部毫米单位，环形排布在 XZ 平面，配石台面朝 +Y
local Gfx = require("Core/Gfx")
local Gem = require("Gem/Gem")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local Judge = require("Core/Judge")
local Jewelry = require("Metal/Jewelry")
local MultiData = require("Data/MultiData")

local M = {}

local sin, cos, tan, sqrt, rad, abs, min, max, floor, PI =
    math.sin, math.cos, math.tan, math.sqrt, math.rad, math.abs, math.min, math.max, math.floor, math.pi

-- ---------------------------------------------------------------------------
-- 单翻小圆钻（16 腰 + 8 冠 + 8 亭 + 台面，R = 1，腰棱居中 y = 0）
-- ---------------------------------------------------------------------------
local singlePlanes, singlePoly = nil, nil
function M.SingleCutPlanes()
    if singlePlanes then return singlePlanes, singlePoly end
    local V = Poly.V3
    local R, g = 1.0, 0.03
    local b, gm = rad(34.5), rad(40.8)
    local yt = g + (R - 0.56) * tan(b)
    local pl = {}
    for i = 0, 15 do
        local phi = (i + 0.5) / 16 * PI * 2
        pl[#pl + 1] = { n = V(cos(phi), 0, sin(phi)), d = R, tier = "girdle" }
    end
    local dP = sin(gm) * R + cos(gm) * g
    local dC = sin(b) * R + cos(b) * g
    for k = 0, 7 do
        local phi = rad(k * 45)
        pl[#pl + 1] = { n = V(sin(gm) * cos(phi), -cos(gm), sin(gm) * sin(phi)), d = dP, tier = "pav_main" }
    end
    pl[#pl + 1] = { n = V(0, 1, 0), d = yt, tier = "table" }
    for k = 0, 7 do
        local phi = rad(k * 45 + 22.5)
        pl[#pl + 1] = { n = V(sin(b) * cos(phi), cos(b), sin(b) * sin(phi)), d = dC, tier = "crown_main" }
    end
    singlePlanes = pl
    singlePoly = Poly.BuildPolytope(pl)
    return singlePlanes, singlePoly
end

-- 配石：复用缓存的多面体，免得每颗都重算
local function newMelee(parent, sp, seed, bounces)
    local planes, poly = M.SingleCutPlanes()
    local def = Species.SPECIES[sp] or Species.SPECIES.diamond
    local gem = Gem.new(parent, {
        name = "Melee",
        species = sp,
        sat = 1.0,
        clarity = 0.04,
        seed = seed,
        cut = "round",
        isRough = false,
        tint = Judge.EffectiveTint and Judge.EffectiveTint(sp, nil) or def.tint,
    })
    local pol, hi = {}, {}
    for i = 1, #planes do pol[i] = 1.0; hi[i] = 0.0 end
    gem.planes, gem.polish, gem.highlight, gem.poly = planes, pol, hi, poly
    Poly.FillCustomGeometry(gem.geom, poly)
    gem.geom:SetMaterial(gem.gm.mat)
    gem:UploadPlanes()
    gem:SetMaxBounces(bounces or 3)
    return gem
end

-- ---------------------------------------------------------------------------
-- 几何小件
-- ---------------------------------------------------------------------------
local function emit(cg, p0, n0, p1, n1, p2, n2)
    local ux, uy, uz = p1.x - p0.x, p1.y - p0.y, p1.z - p0.z
    local wx, wy, wz = p2.x - p0.x, p2.y - p0.y, p2.z - p0.z
    local cx, cy, cz = uy * wz - uz * wy, uz * wx - ux * wz, ux * wy - uy * wx
    local sx, sy, sz = n0.x + n1.x + n2.x, n0.y + n1.y + n2.y, n0.z + n1.z + n2.z
    if cx * sx + cy * sy + cz * sz >= 0 then
        cg:DefineVertex(p0); cg:DefineNormal(n0)
        cg:DefineVertex(p1); cg:DefineNormal(n1)
        cg:DefineVertex(p2); cg:DefineNormal(n2)
    else
        cg:DefineVertex(p0); cg:DefineNormal(n0)
        cg:DefineVertex(p2); cg:DefineNormal(n2)
        cg:DefineVertex(p1); cg:DefineNormal(n1)
    end
end

local function quad(cg, a, b, c, d, n)
    emit(cg, a, n, b, n, c, n)
    emit(cg, a, n, c, n, d, n)
end

-- XZ 平面圆环（高度 y）
local function addTorusXZ(cg, R, r, y, segU, segV)
    local P, N = {}, {}
    for i = 0, segU do
        local u = i / segU * PI * 2
        local cu, su = cos(u), sin(u)
        P[i], N[i] = {}, {}
        for j = 0, segV do
            local v = j / segV * PI * 2
            local cv, sv = cos(v), sin(v)
            local rr = R + r * cv
            P[i][j] = Vector3(rr * cu, y + r * sv, rr * su)
            N[i][j] = Vector3(cv * cu, sv, cv * su)
        end
    end
    for i = 0, segU - 1 do
        for j = 0, segV - 1 do
            emit(cg, P[i][j], N[i][j], P[i + 1][j], N[i + 1][j], P[i][j + 1], N[i][j + 1])
            emit(cg, P[i][j + 1], N[i][j + 1], P[i + 1][j], N[i + 1][j], P[i + 1][j + 1], N[i + 1][j + 1])
        end
    end
end

-- 两点间圆管（含两端半球近似：端面收口）
---@param cg CustomGeometry
---@param a Vector3
---@param b Vector3
---@param r number
---@param seg? integer
local function addTube(cg, a, b, r, seg)
    seg = seg or 8
    local d = b - a
    local L = d:Length()
    if L < 1e-6 then return end
    local t = d / L
    local ref = abs(t.y) < 0.9 and Vector3(0, 1, 0) or Vector3(1, 0, 0)
    local u = t:CrossProduct(ref):Normalized()
    local v = t:CrossProduct(u):Normalized()
    local ra, rb, nn = {}, {}, {}
    for j = 0, seg do
        local ang = j / seg * PI * 2
        local n = u * cos(ang) + v * sin(ang)
        nn[j] = n
        ra[j] = a + n * r
        rb[j] = b + n * r
    end
    for j = 0, seg - 1 do
        emit(cg, ra[j], nn[j], rb[j], nn[j], ra[j + 1], nn[j + 1])
        emit(cg, ra[j + 1], nn[j + 1], rb[j], nn[j], rb[j + 1], nn[j + 1])
    end
    local ta, tb = a - t * (r * 0.6), b + t * (r * 0.6)
    local nt, nb = -t, t
    for j = 0, seg - 1 do
        emit(cg, ra[j], nn[j], ra[j + 1], nn[j + 1], ta, nt)
        emit(cg, rb[j], nn[j], tb, nb, rb[j + 1], nn[j + 1])
    end
end

local function addSphere(cg, c, r, segU, segV)
    local P, N = {}, {}
    for j = 0, segV do
        local th = j / segV * PI
        local st, ct = sin(th), cos(th)
        P[j], N[j] = {}, {}
        for i = 0, segU do
            local ph = i / segU * PI * 2
            local n = Vector3(st * cos(ph), ct, st * sin(ph))
            N[j][i] = n
            P[j][i] = c + n * r
        end
    end
    for j = 0, segV - 1 do
        for i = 0, segU - 1 do
            if j > 0 then emit(cg, P[j][i], N[j][i], P[j + 1][i], N[j + 1][i], P[j][i + 1], N[j][i + 1]) end
            if j < segV - 1 then emit(cg, P[j][i + 1], N[j][i + 1], P[j + 1][i], N[j + 1][i], P[j + 1][i + 1], N[j + 1][i + 1]) end
        end
    end
end

-- ---------------------------------------------------------------------------
-- 光环规格：按主石腰围与镶爪留位，定出一圈配石的半径与颗数（4 的倍数，便于间色）
-- ---------------------------------------------------------------------------
function M.HaloLayout(planes, S, isDouble)
    local rg = 0
    for k = 0, 15 do
        rg = max(rg, Jewelry.GirdleRadiusAt(planes, k / 16 * PI * 2))
    end
    rg = rg * S
    local pr = max(0.36, S * 0.13)
    local seatR = max(0.55, min(1.0, rg * 0.2))
    local R = rg + pr * 1.55 + seatR * 1.1
    local nInner = max(12, floor(2 * PI * R / (2 * seatR * 1.12) / 4) * 4)
    local pitch = 2 * PI * R / nInner
    seatR = pitch * 0.5 / 1.1
    if isDouble then
        local R2 = R + seatR * 2.25
        return {
            R = R,
            R2 = R2,
            n = nInner * 2,
            nInner = nInner,
            seatR = seatR,
            outer = R2 + seatR * 1.45,
            double = true,
            rg = rg,
        }
    end
    return { R = R, n = nInner, seatR = seatR, outer = R + seatR * 1.45, rg = rg }
end

function M.StyleLayout(styleKey)
    local st = MultiData.StyleDef(styleKey)
    local R = st.n * st.pitchMM / (2 * PI)
    return { kind = st.key, R = R, n = st.n, seatR = st.stoneMM * 0.5, ovalZ = st.ovalZ or 1.0 }
end

function M.TennisLayout()
    return M.StyleLayout("tennis")
end

-- ---------------------------------------------------------------------------
-- 镶石环
-- opts: kind="halo"|"tennis", R, n, seatR, metal, y, posts={yBand=, halfW=}, seats={...}, prog={...},
--       envI, cabinet, light, bounces
-- ---------------------------------------------------------------------------
local Pave = {}
Pave.__index = Pave

function M.CreatePave(parent, opts)
    opts = opts or {}
    local mDef = Species.METALS[opts.metal or "gold"] or Species.METALS.gold
    local self = setmetatable({
        kind = opts.kind or "halo",
        R = opts.R or 5.0,
        R2 = opts.R2 or ((opts.R or 5.0) + (opts.seatR or 0.7) * 2.25),
        ovalZ = opts.ovalZ or 1.0,
        accessory = opts.accessory,
        double = opts.double == true,
        n = opts.n or 16,
        nInner = opts.nInner or floor((opts.n or 16) / 2),
        seatR = opts.seatR or 0.7,
        y = opts.y or 0.0,
        mDef = mDef,
        envI = opts.envI or 1.45,
        cabinet = opts.cabinet or 0.0,
        light = opts.light or 1.0,
        bounces = opts.bounces or 3,
        seats = {},
        gems = {},
        prog = {},
        _beadDirty = true,
    }, Pave)
    self.mat = Gfx.MatMetal(mDef.color, mDef.rough, { envI = self.envI, cabinet = self.cabinet, light = self.light })
    self.node = parent:CreateChild("Pave")
    self.node.position = Vector3(0, self.y, 0)
    self.frameNode = self.node:CreateChild("PaveFrame")
    self.beadNode = self.node:CreateChild("PaveBeads")
    self.beadCg = self.beadNode:CreateComponent("CustomGeometry")
    self.beadCg:SetDynamic(true)
    self:_buildFrame(opts.posts)
    for i = 1, self.n do
        self.prog[i] = (opts.prog and opts.prog[i]) or 0.0
        if opts.seats and opts.seats[i] then self:Set(i, opts.seats[i]) end
    end
    self:_flushBeads()
    return self
end

function Pave:Angle(i)
    if self.double then
        local ni = self.nInner
        if i <= ni then
            return (i - 0.5) / ni * PI * 2 + PI * 0.5
        else
            return (i - ni) / ni * PI * 2 + PI * 0.5
        end
    end
    return (i - 0.5) / self.n * PI * 2 + PI * 0.5
end

function Pave:SeatLocal(i)
    local a = self:Angle(i)
    local rad = (self.double and i > self.nInner) and self.R2 or self.R
    return Vector3(rad * cos(a), 0, rad * (self.ovalZ or 1.0) * sin(a))
end

function Pave:SeatWorld(i)
    return self.node:LocalToWorld(self:SeatLocal(i))
end

function Pave:CenterWorld()
    return self.node:LocalToWorld(Vector3(0, 0, 0))
end

function Pave:_buildFrame(posts)
    local cg = self.frameNode:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local R, s, n = self.R, self.seatR, self.n
    if self.kind == "halo" then
        if self.double then
            local ni, R2 = self.nInner, self.R2
            local segU = max(48, ni * 4)
            local rMid = (R + R2) * 0.5
            addTorusXZ(cg, R - s * 1.12, s * 0.24, -s * 0.06, segU, 8)
            addTorusXZ(cg, rMid, s * 0.22, -s * 0.06, segU, 8)
            addTorusXZ(cg, R2 + s * 1.12, s * 0.26, -s * 0.06, segU, 8)
            addTorusXZ(cg, R, s * 0.30, -s * 1.05, segU, 8)
            addTorusXZ(cg, R2, s * 0.32, -s * 1.05, segU, 8)
            for i = 1, ni do
                local a = self:Angle(i) + PI / ni
                local ca, sa = cos(a), sin(a)
                addTube(cg, Vector3((R - s * 1.12) * ca, -s * 0.30, (R - s * 1.12) * sa), Vector3(rMid * ca, -s * 0.30, rMid * sa), s * 0.15, 6)
                addTube(cg, Vector3(R * ca, -s * 0.30, R * sa), Vector3(R * ca, -s * 1.05, R * sa), s * 0.13, 6)
                local ao = self:Angle(ni + i) + PI / ni
                local co, so = cos(ao), sin(ao)
                addTube(cg, Vector3(rMid * co, -s * 0.30, rMid * so), Vector3((R2 + s * 1.12) * co, -s * 0.30, (R2 + s * 1.12) * so), s * 0.15, 6)
                addTube(cg, Vector3(R2 * co, -s * 0.30, R2 * so), Vector3(R2 * co, -s * 1.05, R2 * so), s * 0.13, 6)
            end
        else
            local segU = max(48, n * 4)
            addTorusXZ(cg, R - s * 1.12, s * 0.24, -s * 0.06, segU, 8)
            addTorusXZ(cg, R + s * 1.12, s * 0.26, -s * 0.06, segU, 8)
            addTorusXZ(cg, R, s * 0.34, -s * 1.05, segU, 8)
            -- 座间横梁：每个座缝一根，把内外两圈连成一格格石座
            for i = 1, n do
                local a = self:Angle(i) + PI / n
                local ca, sa = cos(a), sin(a)
                local p0 = Vector3((R - s * 1.12) * ca, -s * 0.30, (R - s * 1.12) * sa)
                local p1 = Vector3((R + s * 1.12) * ca, -s * 0.30, (R + s * 1.12) * sa)
                addTube(cg, p0, p1, s * 0.16, 6)
                addTube(cg, Vector3(R * ca, -s * 0.30, R * sa), Vector3(R * ca, -s * 1.05, R * sa), s * 0.14, 6)
            end
        end
        -- 戒指：四根花丝立柱把光环落到戒圈上
        if posts then
            for k = 0, 3 do
                local a = PI * 0.25 + k * PI * 0.5
                local ca, sa = cos(a), sin(a)
                local top = Vector3(R * ca, -s * 1.05, R * sa)
                local bot = Vector3(ca * 0.9, posts.yBand, max(-posts.halfW, min(posts.halfW, sa * 1.6)))
                local mid = (top + bot) * 0.5 + Vector3(ca * 0.6, 0, sa * 0.3)
                addTube(cg, top, mid, s * 0.30, 8)
                addTube(cg, mid, bot, s * 0.30, 8)
            end
        end
    elseif self.kind == "beads" then
        -- 古法手串：双股金丝串环 + 莲花珠托底座 + 辅料鎏金隔珠 / 南洋异形珠
        local oz = self.ovalZ or 1.0
        local segU = max(48, n * 4)
        for j = 0, segU - 1 do
            local a0 = (j / segU) * PI * 2
            local a1 = ((j + 1) / segU) * PI * 2
            local p0 = Vector3(R * cos(a0), -s * 0.10, R * oz * sin(a0))
            local p1 = Vector3(R * cos(a1), -s * 0.10, R * oz * sin(a1))
            addTube(cg, p0, p1, s * 0.20, 6)
        end
        for i = 1, n do
            local a = self:Angle(i)
            local c = self:SeatLocal(i)
            local tdir = Vector3(-sin(a), 0, oz * cos(a)):Normalized()
            addTube(cg, c - tdir * (s * 0.88), c - tdir * (s * 0.64), s * 0.42, 8)
            addTube(cg, c + tdir * (s * 0.64), c + tdir * (s * 0.88), s * 0.42, 8)
            addSphere(cg, Vector3(c.x, -s * 0.56, c.z), s * 0.46, 8, 5)
            -- 节间金属隔珠（鎏金隔珠加倍厚实花轮）
            local aMid = a + PI / n
            local pm = Vector3(R * cos(aMid), 0, R * oz * sin(aMid))
            local tm = Vector3(-sin(aMid), 0, oz * cos(aMid)):Normalized()
            if self.accessory == "gold_spacer" then
                addTube(cg, pm - tm * (s * 0.24), pm + tm * (s * 0.24), s * 0.54, 10)
                addSphere(cg, pm + Vector3(0, s * 0.42, 0), s * 0.16, 6, 4)
                addSphere(cg, pm + Vector3(0, -s * 0.42, 0), s * 0.16, 6, 4)
            else
                addSphere(cg, pm, s * 0.28, 7, 5)
            end
        end
        if self.accessory == "baroque_pearl" then
            local pearlNode = self.node:CreateChild("BaroquePearls")
            local pcg = pearlNode:CreateComponent("CustomGeometry")
            local pMat = Gfx.MatPBR({ 0.97, 0.94, 0.89 }, 0.14, 0.08)
            pcg:SetNumGeometries(1)
            pcg:BeginGeometry(0, TRIANGLE_LIST)
            for _, idx in ipairs({ 2, 6, 10, 14 }) do
                local aMid = self:Angle(idx) + PI / n
                local pm = Vector3(R * cos(aMid), 0.14 * s, R * oz * sin(aMid))
                addSphere(pcg, pm, s * 0.58, 10, 8)
            end
            pcg:Commit()
            pcg:SetMaterial(pMat)
        end
    else
        -- 网球手链 / 星轨颈链：方杯链节（四壁）+ 节间铰链 + 辅料星纹扣/隔珠
        local oz = self.ovalZ or 1.0
        local isChoker = (self.kind == "choker")
        local h0, h1 = -s * 0.95, -s * 0.02
        for i = 1, n do
            local a = self:Angle(i)
            ---@type Vector3
            local c = self:SeatLocal(i)
            local focusScale = isChoker and (1.0 + 0.18 * max(0, -sin(a))) or 1.0
            local w = s * 1.12 * focusScale
            local rdir = Vector3(cos(a), 0, sin(a)):Normalized()
            local tdir = Vector3(-sin(a), 0, cos(a) * oz):Normalized()
            local cs = {
                c + rdir * w + tdir * w, c - rdir * w + tdir * w,
                c - rdir * w - tdir * w, c + rdir * w - tdir * w,
            }
            for k = 1, 4 do
                ---@type Vector3
                local p = cs[k]
                ---@type Vector3
                local q = cs[(k % 4) + 1]
                local nk = ((p + q) * 0.5 - c):Normalized()
                local pa, pb = Vector3(p.x, h0, p.z), Vector3(q.x, h0, q.z)
                local qa, qb = Vector3(p.x, h1, p.z), Vector3(q.x, h1, q.z)
                quad(cg, pa, pb, qb, qa, nk)
                quad(cg, pa, qa, qb, pb, -nk)
                addTube(cg, qa, qb, s * 0.12, 5)
            end
            local cb = {}
            for k = 1, 4 do cb[k] = Vector3(cs[k].x, h0, cs[k].z) end
            quad(cg, cb[1], cb[2], cb[3], cb[4], Vector3(0, -1, 0))
            local a2 = self:Angle((i % n) + 1)
            local c2 = self:SeatLocal((i % n) + 1)
            local tdir2 = Vector3(-sin(a2), 0, cos(a2) * oz):Normalized()
            local w2 = s * 1.12 * (isChoker and (1.0 + 0.18 * max(0, -sin(a2))) or 1.0)
            local m1 = c + tdir * w
            local m2 = c2 - tdir2 * w2
            addTube(cg, Vector3(m1.x, h0 * 0.6, m1.z), Vector3(m2.x, h0 * 0.6, m2.z), s * (isChoker and 0.24 or 0.2), 6)
            if self.accessory == "gold_spacer" and (i % 4 == 0) then
                addSphere(cg, Vector3((m1.x + m2.x) * 0.5, h0 * 0.45, (m1.z + m2.z) * 0.5), s * 0.34, 7, 5)
            end
        end
        if isChoker then
            -- 星轨颈链底部锁骨吊环
            local claspPos = Vector3(0, h0 * 0.5, -R * oz - s * 1.3)
            addSphere(cg, claspPos, s * 0.55, 10, 6)
        end
        if self.accessory == "meteor_clasp" then
            local claspNode = self.node:CreateChild("MeteorClasp")
            local mcg = claspNode:CreateComponent("CustomGeometry")
            local mMat = Gfx.MatMetal({ 0.44, 0.52, 0.64 }, 0.18, { envI = self.envI, cabinet = self.cabinet, light = self.light })
            local cz = -R * oz - (isChoker and s * 1.35 or s * 1.45)
            mcg:SetNumGeometries(1)
            mcg:BeginGeometry(0, TRIANGLE_LIST)
            local cp = Vector3(0, 0, cz)
            addSphere(mcg, cp, s * 0.95, 12, 8)
            for k = 0, 5 do
                local ang = k / 6 * PI * 2
                addTube(mcg, cp, cp + Vector3(cos(ang) * s * 1.25, 0.18 * s, sin(ang) * s * 1.25), s * 0.18, 6)
            end
            mcg:Commit()
            mcg:SetMaterial(mMat)
        end
        if self.accessory == "baroque_pearl" and isChoker then
            local pearlNode = self.node:CreateChild("BaroquePearls")
            local pcg = pearlNode:CreateComponent("CustomGeometry")
            local pMat = Gfx.MatPBR({ 0.97, 0.94, 0.89 }, 0.14, 0.08)
            pcg:SetNumGeometries(1)
            pcg:BeginGeometry(0, TRIANGLE_LIST)
            addSphere(pcg, Vector3(0, -0.1 * s, -R * oz - s * 1.85), s * 1.05, 12, 8)
            pcg:Commit()
            pcg:SetMaterial(pMat)
        end
    end
    cg:Commit()
    cg:SetMaterial(self.mat)
    self.frameCg = cg
end

-- 压珠位置：光环是座缝两侧各一粒（相邻两座共用），手链是每节四角一粒
function Pave:_grains()
    local out = {}
    local R, s, n = self.R, self.seatR, self.n
    if self.kind == "halo" then
        if self.double then
            local ni, R2 = self.nInner, self.R2
            for i = 1, ni do
                local j = (i % ni) + 1
                local t = min(1.0, max(self.prog[i] or 0, self.prog[j] or 0))
                if t > 0.02 then
                    local a = self:Angle(i) + PI / ni
                    local ca, sa = cos(a), sin(a)
                    for _, rr in ipairs({ R - s * 0.86, R + s * 0.86 }) do
                        out[#out + 1] = { x = rr * ca, z = rr * sa, t = t }
                    end
                end
                local t2 = min(1.0, max(self.prog[ni + i] or 0, self.prog[ni + j] or 0))
                if t2 > 0.02 then
                    local a2 = self:Angle(ni + i) + PI / ni
                    local ca2, sa2 = cos(a2), sin(a2)
                    for _, rr in ipairs({ R2 - s * 0.86, R2 + s * 0.86 }) do
                        out[#out + 1] = { x = rr * ca2, z = rr * sa2, t = t2 }
                    end
                end
            end
        else
            for i = 1, n do
                local j = (i % n) + 1
                local t = min(1.0, max(self.prog[i] or 0, self.prog[j] or 0))
                if t > 0.02 then
                    local a = self:Angle(i) + PI / n
                    local ca, sa = cos(a), sin(a)
                    for _, rr in ipairs({ R - s * 0.86, R + s * 0.86 }) do
                        out[#out + 1] = { x = rr * ca, z = rr * sa, t = t }
                    end
                end
            end
        end
    elseif self.kind == "beads" then
        local oz = self.ovalZ or 1.0
        for i = 1, n do
            local t = min(1.0, self.prog[i] or 0)
            if t > 0.02 then
                local a = self:Angle(i)
                local c = self:SeatLocal(i)
                local tdir = Vector3(-sin(a), 0, cos(a) * oz):Normalized()
                for _, sg in ipairs({ -1, 1 }) do
                    local p = c + tdir * (s * 0.68 * sg)
                    out[#out + 1] = { x = p.x, z = p.z, t = t }
                end
            end
        end
    else
        local oz = self.ovalZ or 1.0
        for i = 1, n do
            local t = min(1.0, self.prog[i] or 0)
            if t > 0.02 then
                local a = self:Angle(i)
                local c = self:SeatLocal(i)
                local rdir = Vector3(cos(a), 0, sin(a)):Normalized()
                local tdir = Vector3(-sin(a), 0, cos(a) * oz):Normalized()
                for _, sg in ipairs({ { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } }) do
                    local p = c + rdir * (s * 0.84 * sg[1]) + tdir * (s * 0.84 * sg[2])
                    out[#out + 1] = { x = p.x, z = p.z, t = t }
                end
            end
        end
    end
    return out
end

function Pave:_flushBeads()
    self._beadDirty = false
    local cg = self.beadCg
    cg:Clear()
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local s = self.seatR
    local any = false
    for _, g in ipairs(self:_grains()) do
        local k = sqrt(g.t)
        addSphere(cg, Vector3(g.x, -s * 0.05 + s * 0.17 * g.t, g.z), s * (0.12 + 0.17 * k), 6, 4)
        any = true
    end
    if not any then
        -- 空几何也要有一个退化三角形，免得部分平台报空批次
        local z = Vector3(0, -s * 2, 0)
        cg:DefineVertex(z); cg:DefineNormal(Vector3(0, 1, 0))
        cg:DefineVertex(z); cg:DefineNormal(Vector3(0, 1, 0))
        cg:DefineVertex(z); cg:DefineNormal(Vector3(0, 1, 0))
    end
    cg:Commit()
    cg:SetMaterial(self.mat)
end

-- 放 / 换 / 取配石（sp = nil 取下）
function Pave:Set(i, sp)
    if self.seats[i] == sp then return end
    if self.gems[i] then
        self.gems[i]:Destroy()
        self.gems[i] = nil
    end
    self.seats[i] = sp
    if sp then
        local gem = newMelee(self.node, sp, i * 7 + 3, self.bounces)
        gem.node.position = self:SeatLocal(i)
        gem.node.rotation = Quaternion(0, (i * 37) % 45, 0)
        gem.node.scale = Vector3(self.seatR, self.seatR, self.seatR)
        gem:SetLight(self.light)
        self.gems[i] = gem
    end
end

function Pave:Get(i) return self.seats[i] end

function Pave:FilledCount()
    local c = 0
    for i = 1, self.n do if self.seats[i] then c = c + 1 end end
    return c
end

function Pave:SetBead(i, p)
    if (self.prog[i] or 0) ~= p then
        self.prog[i] = p
        self._beadDirty = true
    end
end

function Pave:SetAllBeads(p)
    for i = 1, self.n do self.prog[i] = p end
    self._beadDirty = true
end

function Pave:Update(cam)
    for i = 1, self.n do
        local g = self.gems[i]
        if g then g:Update(cam) end
    end
    if self._beadDirty then self:_flushBeads() end
end

function Pave:SetLight(v)
    self.light = v or 1.0
    self.mat:SetShaderParameter("u_params", Variant(Vector4(self.mDef.rough, self.envI, self.light, self.cabinet)))
    for i = 1, self.n do
        local g = self.gems[i]
        if g then g:SetLight(self.light) end
    end
end

function Pave:Destroy()
    for i = 1, self.n do
        if self.gems[i] then self.gems[i]:Destroy() end
    end
    self.gems = {}
    if self.node then self.node:Remove() end
    self.node = nil
end

-- 屏幕上离 (x, y) 最近的座位（canvas 像素）；返回 idx, 距离, 座位屏幕间距
function Pave:PickSeat(x, y, w, h, Kit)
    local best, bd = nil, 1e9
    local pts = {}
    for i = 1, self.n do
        local sx, sy = Kit.WorldToCanvas(self:SeatWorld(i), w, h)
        pts[i] = sx and { sx, sy } or nil
        if sx then
            local d = sqrt((sx - x) ^ 2 + (sy - y) ^ 2)
            if d < bd then best, bd = i, d end
        end
    end
    local pitch = 0
    if pts[1] and pts[2] then
        pitch = sqrt((pts[1][1] - pts[2][1]) ^ 2 + (pts[1][2] - pts[2][2]) ^ 2)
    end
    return best, bd, pitch, pts
end

return M
