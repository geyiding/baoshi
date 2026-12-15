-- 金属首饰生成（戒指 / 吊坠 + 可活动弯压镶爪 + 戒圈内壁店号刻纹）
local Gfx = require("Core/Gfx")
local Species = require("Data/Species")

local M = {}

local min, max, sin, cos, sqrt, abs, PI =
    math.min, math.max, math.sin, math.cos, math.sqrt, math.abs, math.pi

local function cross(ax, ay, az, bx, by, bz)
    return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
end

local function norm(x, y, z)
    local l = sqrt(x * x + y * y + z * z)
    if l < 1e-7 then return 0, 1, 0 end
    return x / l, y / l, z / l
end

-- 腰棱在方位角 phi 的半径
function M.GirdleRadiusAt(planes, phi, y)
    y = y or 0
    local ux, uz = cos(phi), sin(phi)
    local r = 1e9
    for _, p in ipairs(planes) do
        local k = p.n.x * ux + p.n.z * uz
        if k > 1e-4 then
            r = min(r, (p.d - p.n.y * y) / k)
        end
    end
    return r < 1e8 and r or 1.0
end

-- 生成圆角矩形戒圈（中心 0,0,0）
local function fillBand(cg, rIn, thick, width, segU, segP, mat)
    local prof = {}
    local rr = min(thick, width) * 0.40
    local corners = {
        { rIn + thick - rr, width * 0.5 - rr, 0 },
        { rIn + rr, width * 0.5 - rr, PI * 0.5 },
        { rIn + rr, -width * 0.5 + rr, PI },
        { rIn + thick - rr, -width * 0.5 + rr, PI * 1.5 },
    }
    for _, c in ipairs(corners) do
        for i = 0, segP do
            local a = c[3] + (i / segP) * (PI * 0.5)
            prof[#prof + 1] = { c[1] + cos(a) * rr, c[2] + sin(a) * rr }
        end
    end
    local P = #prof
    ---@type Vector3[][]
    local ringVerts = {}
    ---@type Vector3[][]
    local ringNorms = {}
    for s = 0, segU do
        local t = (s / segU) * PI * 2
        local ct, st = cos(t), sin(t)
        local top = max(0, st) ^ 6
        local bulge = 1 + 0.34 * top
        local zBulge = 1 + 0.24 * top
        local midR = rIn + thick * 0.5 * bulge
        ringVerts[s] = {}
        ringNorms[s] = {}
        for i = 1, P do
            local r = rIn + (prof[i][1] - rIn) * bulge
            local z = prof[i][2] * zBulge
            local px, py, pz = r * ct, r * st, z
            local nx, ny, nz = norm(px - midR * ct, py - midR * st, pz)
            ringVerts[s][i] = Vector3(px, py, pz)
            ringNorms[s][i] = Vector3(nx, ny, nz)
        end
    end

    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for s = 0, segU - 1 do
        for i = 1, P do
            local inext = (i % P) + 1
            local v00, n00 = ringVerts[s][i], ringNorms[s][i]
            local v01, n01 = ringVerts[s][inext], ringNorms[s][inext]
            local v10, n10 = ringVerts[s + 1][i], ringNorms[s + 1][i]
            local v11, n11 = ringVerts[s + 1][inext], ringNorms[s + 1][inext]
            -- 确保正面朝向 n00
            local ux, uy, uz = v10.x - v00.x, v10.y - v00.y, v10.z - v00.z
            local wx, wy, wz = v01.x - v00.x, v01.y - v00.y, v01.z - v00.z
            local cpx, cpy, cpz = cross(ux, uy, uz, wx, wy, wz)
            local flip = (cpx * n00.x + cpy * n00.y + cpz * n00.z) < 0
            if not flip then
                cg:DefineVertex(v00); cg:DefineNormal(n00)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v11); cg:DefineNormal(n11)
            else
                cg:DefineVertex(v00); cg:DefineNormal(n00)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v11); cg:DefineNormal(n11)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
            end
        end
    end
    cg:Commit()
    cg:SetMaterial(mat)
end

-- 生成圆环体顶点并追加进现有 CustomGeometry（支持合并吊坠链环 DrawCall）
local function appendTorus(cg, majorR, minorR, segU, segV, cx, cy, cz, rxDeg, ryDeg, rzDeg)
    local q = Quaternion(rxDeg or 0, ryDeg or 0, rzDeg or 0)
    local off = Vector3(cx or 0, cy or 0, cz or 0)
    ---@type Vector3[][]
    local verts = {}
    ---@type Vector3[][]
    local norms = {}
    for i = 0, segU do
        local u = (i / segU) * PI * 2
        local cu, su = cos(u), sin(u)
        verts[i], norms[i] = {}, {}
        for j = 0, segV do
            local v = (j / segV) * PI * 2
            local cv, sv = cos(v), sin(v)
            local r = majorR + minorR * cv
            local lp = Vector3(r * cu, minorR * sv, r * su)
            local ln = Vector3(cv * cu, sv, cv * su)
            verts[i][j] = off + (q * lp)
            norms[i][j] = q * ln
        end
    end
    for i = 0, segU - 1 do
        for j = 0, segV - 1 do
            local v00, n00 = verts[i][j], norms[i][j]
            local v10, n10 = verts[i + 1][j], norms[i + 1][j]
            local v01, n01 = verts[i][j + 1], norms[i][j + 1]
            local v11, n11 = verts[i + 1][j + 1], norms[i + 1][j + 1]
            local cpx, cpy, cpz = cross(v10.x - v00.x, v10.y - v00.y, v10.z - v00.z, v01.x - v00.x, v01.y - v00.y, v01.z - v00.z)
            if cpx * n00.x + cpy * n00.y + cpz * n00.z >= 0 then
                cg:DefineVertex(v00); cg:DefineNormal(n00)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v11); cg:DefineNormal(n11)
            else
                cg:DefineVertex(v00); cg:DefineNormal(n00)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v11); cg:DefineNormal(n11)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
            end
        end
    end
end

-- 生成圆环体（下托圈 / 瓜子扣）
local function fillTorus(cg, majorR, minorR, segU, segV, mat)
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    appendTorus(cg, majorR, minorR, segU, segV, 0, 0, 0, 0, 0, 0)
    cg:Commit()
    cg:SetMaterial(mat)
end

-- 生成单根分段管状爪（随着 bend 0->1 动态更新）
---@param cg CustomGeometry
---@param pts Vector3[]
---@param radius number
---@param mat Material
local function buildProngMesh(cg, pts, radius, mat)
    local segS = 8
    ---@type Vector3[][]
    local rings = {}
    ---@type Vector3[][]
    local norms = {}
    local K = #pts
    local prevN = Vector3(1, 0, 0)
    for k = 1, K do
        local pa = pts[k]
        local dVec ---@type Vector3
        if k == 1 then
            local a1, a2 = pts[1], pts[2]
            dVec = (a2 or Vector3.UP) - (a1 or Vector3.ZERO)
        elseif k == K then
            local a1, a2 = pts[K - 1], pts[K]
            dVec = (a2 or Vector3.UP) - (a1 or Vector3.ZERO)
        else
            local a1, a2 = pts[k - 1], pts[k + 1]
            dVec = (a2 or Vector3.UP) - (a1 or Vector3.ZERO)
        end
        local tx, ty, tz = norm(dVec.x, dVec.y, dVec.z)
        local tang = Vector3(tx, ty, tz)
        local p = pa or Vector3.ZERO
        local ax, ay, az
        if k == 1 then
            local ref = abs(tang.y) < 0.9 and Vector3(0, 1, 0) or Vector3(1, 0, 0)
            ax, ay, az = cross(tang.x, tang.y, tang.z, ref.x, ref.y, ref.z)
            ax, ay, az = norm(ax, ay, az)
        else
            -- 平行传输防止扭曲
            local d = tang.x * prevN.x + tang.y * prevN.y + tang.z * prevN.z
            ax, ay, az = norm(prevN.x - tang.x * d, prevN.y - tang.y * d, prevN.z - tang.z * d)
        end
        prevN = Vector3(ax, ay, az)
        local bx, by, bz = cross(tang.x, tang.y, tang.z, ax, ay, az)
        bx, by, bz = norm(bx, by, bz)
        local rad = k == K and radius * 0.85 or radius
        rings[k], norms[k] = {}, {}
        for j = 0, segS do
            local a = (j / segS) * PI * 2
            local ca, sa = cos(a), sin(a)
            local nx = ax * ca + bx * sa
            local ny = ay * ca + by * sa
            local nz = az * ca + bz * sa
            rings[k][j] = Vector3(p.x + nx * rad, p.y + ny * rad, p.z + nz * rad)
            norms[k][j] = Vector3(nx, ny, nz)
        end
    end

    cg:Clear()
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for k = 1, K - 1 do
        for j = 0, segS - 1 do
            local v00, n00 = rings[k][j], norms[k][j]
            local v10, n10 = rings[k + 1][j], norms[k + 1][j]
            local v01, n01 = rings[k][j + 1], norms[k][j + 1]
            local v11, n11 = rings[k + 1][j + 1], norms[k + 1][j + 1]
            local cpx, cpy, cpz = cross(v10.x - v00.x, v10.y - v00.y, v10.z - v00.z, v01.x - v00.x, v01.y - v00.y, v01.z - v00.z)
            if cpx * n00.x + cpy * n00.y + cpz * n00.z >= 0 then
                cg:DefineVertex(v00); cg:DefineNormal(n00)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v11); cg:DefineNormal(n11)
            else
                cg:DefineVertex(v00); cg:DefineNormal(n00)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v11); cg:DefineNormal(n11)
                cg:DefineVertex(v10); cg:DefineNormal(n10)
            end
        end
    end
    -- 顶部半球盖帽
    local tipP = pts[K] or Vector3.ZERO
    local tipPrev = pts[K - 1] or Vector3.ZERO
    ---@type Vector3
    local tipRaw = tipP - tipPrev
    local tdx, tdy, tdz = norm(tipRaw.x, tipRaw.y, tipRaw.z)
    local tipDir = Vector3(tdx, tdy, tdz)
    local tipApex = Vector3(tipP.x + tipDir.x * radius * 0.9, tipP.y + tipDir.y * radius * 0.9, tipP.z + tipDir.z * radius * 0.9)
    for j = 0, segS - 1 do
        local v0, n0 = rings[K][j], norms[K][j]
        local v1, n1 = rings[K][j + 1], norms[K][j + 1]
        local cpx, cpy, cpz = cross(v1.x - v0.x, v1.y - v0.y, v1.z - v0.z, tipApex.x - v0.x, tipApex.y - v0.y, tipApex.z - v0.z)
        if cpx * tipDir.x + cpy * tipDir.y + cpz * tipDir.z >= 0 then
            cg:DefineVertex(v0); cg:DefineNormal(n0)
            cg:DefineVertex(v1); cg:DefineNormal(n1)
            cg:DefineVertex(tipApex); cg:DefineNormal(tipDir)
        else
            cg:DefineVertex(v0); cg:DefineNormal(n0)
            cg:DefineVertex(tipApex); cg:DefineNormal(tipDir)
            cg:DefineVertex(v1); cg:DefineNormal(n1)
        end
    end
    cg:Commit()
    cg:SetMaterial(mat)
end

local function makeProngObj(headNode, mat, base, girdle, phi, gemTopY, crownInset, pr)
    local node = headNode:CreateChild("Prong")
    local cg = node:CreateComponent("CustomGeometry")
    cg:SetDynamic(true)
    local u = Vector3(cos(phi), 0, sin(phi))
    local tipOpen = girdle + Vector3(u.x * pr * 0.4, (gemTopY - girdle.y) + pr * 2.4, u.z * pr * 0.4)
    local tipClosed = Vector3(girdle.x - u.x * crownInset, gemTopY - (gemTopY - girdle.y) * 0.52, girdle.z - u.z * crownInset)

    local pObj = {
        node = node,
        cg = cg,
        t = 0.0,
        tipOpen = tipOpen,
        tipClosed = tipClosed,
        SetT = function(self, t)
            self.t = max(0.0, min(1.0, t))
            local tip = tipOpen:Lerp(tipClosed, self.t)
            local mid = base:Lerp(girdle, 0.55) + u * (pr * 0.55)
            local knee = girdle + Vector3(u.x * (pr * 0.25 * self.t), pr * (1.2 * (1 - self.t) + 0.85 * self.t), u.z * (pr * 0.25 * self.t))
            buildProngMesh(self.cg, { base, mid, girdle, knee, tip }, pr, mat)
        end,
        WorldTip = function(self)
            local cur = tipOpen:Lerp(tipClosed, self.t)
            return headNode:LocalToWorld(cur)
        end,
    }
    pObj:SetT(0.0)
    return pObj
end

function M.Create(parent, opts)
    opts = opts or {}
    local mDef = Species.METALS[opts.metal or "gold"] or Species.METALS.gold
    local envI = opts.envI or 1.45
    local cab = opts.cabinet or 0.0
    local lightV = opts.light or 1.0
    local mat = Gfx.MatMetal(mDef.color, mDef.rough, { envI = envI, cabinet = cab, light = lightV })

    local planes = opts.planes
    local S = opts.gemScaleMM or 1.0
    local topY = 0.35
    for _, p in ipairs(planes) do
        if p.n.y > 0.999 then topY = p.d end
    end
    local culet = 1e9
    for _, p in ipairs(planes) do
        local k = -p.n.y
        if k > 1e-4 then culet = min(culet, p.d / k) end
    end
    if culet > 1e8 then culet = 0.55 end

    local crownH = topY * S
    local pavD = culet * S
    local pr = max(0.36, S * 0.13)

    local root = (parent or Gfx.scene):CreateChild("Jewelry")
    local head = root:CreateChild("Head")
    local seatNode = head:CreateChild("GemSeat")
    local prongs = {}
    local nProngs = opts.prongs or 4
    local offs = PI * 0.25

    if (opts.kind or "ring") == "ring" then
        local rIn, thick, width = 8.6, 1.7, 2.3
        local bandNode = root:CreateChild("Band")
        local bandCg = bandNode:CreateComponent("CustomGeometry")
        fillBand(bandCg, rIn, thick, width, 40, 4, mat)

        local seatY = rIn + thick + pavD * 0.82 + 0.4
        head.position = Vector3(0, seatY, 0)

        local rG = M.GirdleRadiusAt(planes, 0) * S
        local b1 = head:CreateChild("Basket1")
        b1.position = Vector3(0, -pavD * 0.22, 0)
        fillTorus(b1:CreateComponent("CustomGeometry"), rG * 0.92, pr * 0.52, 32, 8, mat)

        local b2 = head:CreateChild("Basket2")
        b2.position = Vector3(0, -pavD * 0.68, 0)
        fillTorus(b2:CreateComponent("CustomGeometry"), rG * 0.48, pr * 0.46, 24, 8, mat)

        for i = 0, nProngs - 1 do
            local phi = offs + (i / nProngs) * PI * 2
            local rg = M.GirdleRadiusAt(planes, phi) * S
            local ux, uz = cos(phi), sin(phi)
            local bx = ux * rg * 0.25
            local bz = max(-width * 0.4, min(width * 0.4, uz * rg * 0.5))
            local by = -seatY + rIn + thick * 0.6
            local base = Vector3(bx, by, bz)
            local girdle = Vector3(ux * (rg + pr * 0.52), 0, uz * (rg + pr * 0.52))
            prongs[#prongs + 1] = makeProngObj(head, mat, base, girdle, phi, crownH, pr * 0.9, pr)
        end
    else
        -- 吊坠：台面朝向 -Z（正对玩家相机）
        head.rotation = Quaternion(-90, 0, 0)
        local rG = M.GirdleRadiusAt(planes, 0) * S
        local b1 = head:CreateChild("Basket1")
        b1.position = Vector3(0, -pavD * 0.28, 0)
        fillTorus(b1:CreateComponent("CustomGeometry"), rG * 0.90, pr * 0.52, 32, 8, mat)

        local b2 = head:CreateChild("Basket2")
        b2.position = Vector3(0, -pavD * 0.70, 0)
        fillTorus(b2:CreateComponent("CustomGeometry"), rG * 0.46, pr * 0.46, 24, 8, mat)

        for i = 0, nProngs - 1 do
            local phi = offs + (i / nProngs) * PI * 2
            local rg = M.GirdleRadiusAt(planes, phi) * S
            local ux, uz = cos(phi), sin(phi)
            local base = Vector3(ux * rg * 0.45, -pavD * 0.70, uz * rg * 0.45)
            local girdle = Vector3(ux * (rg + pr * 0.52), 0, uz * (rg + pr * 0.52))
            prongs[#prongs + 1] = makeProngObj(head, mat, base, girdle, phi, crownH, pr * 0.9, pr)
        end

        -- 瓜子扣 + 极简悬链
        local rTop = M.GirdleRadiusAt(planes, -PI * 0.5) * S
        -- 光环吊坠：瓜子扣让到光环外沿之上
        if opts.haloOuter then rTop = max(rTop, opts.haloOuter - 0.6) end
        local bail = root:CreateChild("Bail")
        bail.position = Vector3(0, rTop + 2.2, 0.2)
        bail.rotation = Quaternion(0, 0, 90)
        fillTorus(bail:CreateComponent("CustomGeometry"), 1.45, 0.38, 24, 8, mat)

        local jump = root:CreateChild("JumpRing")
        jump.position = Vector3(0, rTop + 0.9, 0.2)
        jump.rotation = Quaternion(90, 0, 0)
        fillTorus(jump:CreateComponent("CustomGeometry"), 0.72, 0.24, 20, 6, mat)

        if not opts.hideChain then
            local chainNode = root:CreateChild("ChainBatch")
            local ccg = chainNode:CreateComponent("CustomGeometry")
            ccg:SetNumGeometries(1)
            ccg:BeginGeometry(0, TRIANGLE_LIST)
            for _, side in ipairs({ -1, 1 }) do
                for i = 1, 22 do
                    local t = i / 22.0
                    local lx = side * sin(t * PI * 0.5) * 14.0
                    local ly = rTop + 3.2 + t * 38.0 - sin(t * PI) * 3.0
                    local lz = 0.2 + t * 4.5
                    appendTorus(ccg, 0.50, 0.14, 10, 5, lx, ly, lz, (i % 2) * 90, 0, side * -35)
                end
            end
            ccg:Commit()
            ccg:SetMaterial(mat)
        end
    end

    return {
        root = root,
        head = head,
        seatNode = seatNode,
        prongs = prongs,
        mat = mat,
        crownH = crownH,
        pavD = pavD,
        SetProngs = function(_, t)
            for _, p in ipairs(prongs) do p:SetT(t) end
        end,
        SetLight = function(_, v)
            lightV = v or 1.0
            mat:SetShaderParameter("u_params", Variant(Vector4(mDef.rough, envI, lightV, cab)))
        end,
        Destroy = function(_)
            if root then root:Remove() end
        end,
    }
end

return M
