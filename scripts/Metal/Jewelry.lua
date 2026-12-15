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

-- 追加沿点列扫掠的圆管到当前打开的 CustomGeometry
local function appendSweepTube(cg, pts, radius, segS)
    segS = segS or 7
    local K = #pts
    if K < 2 then return end
    ---@type Vector3[][]
    local rings = {}
    ---@type Vector3[][]
    local norms = {}
    local prevN = Vector3(1, 0, 0)
    for k = 1, K do
        local a = pts[max(1, k - 1)]
        local b = pts[min(K, k + 1)]
        local tx, ty, tz = norm(b.x - a.x, b.y - a.y, b.z - a.z)
        local tang = Vector3(tx, ty, tz)
        local ax, ay, az
        if k == 1 then
            local ref = abs(tang.y) < 0.9 and Vector3(0, 1, 0) or Vector3(1, 0, 0)
            ax, ay, az = cross(tang.x, tang.y, tang.z, ref.x, ref.y, ref.z)
            ax, ay, az = norm(ax, ay, az)
        else
            local d = tang.x * prevN.x + tang.y * prevN.y + tang.z * prevN.z
            ax, ay, az = norm(prevN.x - tang.x * d, prevN.y - tang.y * d, prevN.z - tang.z * d)
        end
        prevN = Vector3(ax, ay, az)
        local bx, by, bz = cross(tang.x, tang.y, tang.z, ax, ay, az)
        bx, by, bz = norm(bx, by, bz)
        local p = pts[k]
        rings[k], norms[k] = {}, {}
        for j = 0, segS do
            local ang = (j / segS) * PI * 2
            local ca, sa = cos(ang), sin(ang)
            local nx, ny, nz = ax * ca + bx * sa, ay * ca + by * sa, az * ca + bz * sa
            rings[k][j] = Vector3(p.x + nx * radius, p.y + ny * radius, p.z + nz * radius)
            norms[k][j] = Vector3(nx, ny, nz)
        end
    end
    for k = 1, K - 1 do
        for j = 0, segS - 1 do
            local v00, n00 = rings[k][j], norms[k][j]
            local v10, n10 = rings[k + 1][j], norms[k + 1][j]
            local v01, n01 = rings[k][j + 1], norms[k][j + 1]
            local v11, n11 = rings[k + 1][j + 1], norms[k + 1][j + 1]
            local cpx, cpy, cpz = cross(v10.x - v00.x, v10.y - v00.y, v10.z - v00.z, v01.x - v00.x, v01.y - v00.y, v01.z - v00.z)
            if cpx * n00.x + cpy * n00.y + cpz * n00.z >= 0 then
                cg:DefineVertex(v00); cg:DefineNormal(n00); cg:DefineVertex(v10); cg:DefineNormal(n10); cg:DefineVertex(v01); cg:DefineNormal(n01)
                cg:DefineVertex(v01); cg:DefineNormal(n01); cg:DefineVertex(v10); cg:DefineNormal(n10); cg:DefineVertex(v11); cg:DefineNormal(n11)
            else
                cg:DefineVertex(v00); cg:DefineNormal(n00); cg:DefineVertex(v01); cg:DefineNormal(n01); cg:DefineVertex(v10); cg:DefineNormal(n10)
                cg:DefineVertex(v01); cg:DefineNormal(n01); cg:DefineVertex(v11); cg:DefineNormal(n11); cg:DefineVertex(v10); cg:DefineNormal(n10)
            end
        end
    end
end

local function appendSphere(cg, c, r, segU, segV)
    ---@type Vector3[][]
    local P = {}
    ---@type Vector3[][]
    local N = {}
    for j = 0, segV do
        local th = (j / segV) * PI
        local st, ct = sin(th), cos(th)
        P[j], N[j] = {}, {}
        for i = 0, segU do
            local ph = (i / segU) * PI * 2
            local n = Vector3(st * cos(ph), ct, st * sin(ph))
            N[j][i] = n
            P[j][i] = c + n * r
        end
    end
    for j = 0, segV - 1 do
        for i = 0, segU - 1 do
            if j > 0 then
                cg:DefineVertex(P[j][i]); cg:DefineNormal(N[j][i])
                cg:DefineVertex(P[j + 1][i]); cg:DefineNormal(N[j + 1][i])
                cg:DefineVertex(P[j][i + 1]); cg:DefineNormal(N[j][i + 1])
            end
            if j < segV - 1 then
                cg:DefineVertex(P[j][i + 1]); cg:DefineNormal(N[j][i + 1])
                cg:DefineVertex(P[j + 1][i]); cg:DefineNormal(N[j + 1][i])
                cg:DefineVertex(P[j + 1][i + 1]); cg:DefineNormal(N[j + 1][i + 1])
            end
        end
    end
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

    local kind = opts.kind or "ring"
    local craft = opts.craft or "plain"
    if kind == "ring" then
        local rIn, thick, width = 8.6, 1.7, 2.3
        local bandNode = root:CreateChild("Band")
        local bandCg = bandNode:CreateComponent("CustomGeometry")
        if craft == "twist" then
            -- 扭绳工艺：内圈略收细，表面绕两股交织麻花金绳
            fillBand(bandCg, rIn, thick * 0.72, width * 0.78, 40, 4, mat)
            local twNode = root:CreateChild("TwistRope")
            local tcg = twNode:CreateComponent("CustomGeometry")
            tcg:SetNumGeometries(1)
            tcg:BeginGeometry(0, TRIANGLE_LIST)
            local rMid = rIn + thick * 0.78
            for strand = 0, 1 do
                local pts = {}
                local seg = 72
                for s = 0, seg do
                    local a = (s / seg) * PI * 2
                    local ph = a * 12.0 + strand * PI
                    local topFade = 1.0 - 0.35 * (max(0, sin(a)) ^ 4)
                    local rr = rMid + cos(ph) * 0.42 * topFade
                    local zz = sin(ph) * 0.56 * topFade
                    pts[#pts + 1] = Vector3(rr * cos(a), rr * sin(a), zz)
                end
                appendSweepTube(tcg, pts, 0.34, 7)
            end
            tcg:Commit()
            tcg:SetMaterial(mat)
        else
            fillBand(bandCg, rIn, thick, width, 40, 4, mat)
        end

        local seatY = rIn + thick + pavD * 0.82 + 0.4
        head.position = Vector3(0, seatY, 0)

        local rG = M.GirdleRadiusAt(planes, 0) * S
        local b1 = head:CreateChild("Basket1")
        b1.position = Vector3(0, -pavD * 0.22, 0)
        fillTorus(b1:CreateComponent("CustomGeometry"), rG * 0.92, pr * 0.52, 32, 8, mat)

        local b2 = head:CreateChild("Basket2")
        b2.position = Vector3(0, -pavD * 0.68, 0)
        fillTorus(b2:CreateComponent("CustomGeometry"), rG * 0.48, pr * 0.46, 24, 8, mat)

        if craft == "filigree" or opts.accessory == "filigree_crown" then
            -- 花丝托肩 + 米粒金珠（若装入天挖「掐丝金花托」，额外环绕 8 瓣皇冠花托）
            local fNode = root:CreateChild("FiligreeWork")
            local fcg = fNode:CreateComponent("CustomGeometry")
            fcg:SetNumGeometries(1)
            fcg:BeginGeometry(0, TRIANGLE_LIST)
            for _, side in ipairs({ -1, 1 }) do
                for _, zOff in ipairs({ -0.68, 0.68 }) do
                    local pts = {}
                    for k = 0, 10 do
                        local t = k / 10
                        local ang = PI * (0.5 - side * (0.14 + t * 0.46))
                        local lift = (1.0 - t) * 1.4
                        local rr = rIn + thick + lift
                        pts[#pts + 1] = Vector3(rr * cos(ang), rr * sin(ang), zOff * (1.2 - 0.3 * t))
                    end
                    appendSweepTube(fcg, pts, 0.24, 6)
                end
                for k = 1, 6 do
                    local ang = PI * (0.5 - side * (0.18 + k * 0.08))
                    local rr = rIn + thick + 0.14
                    appendSphere(fcg, Vector3(rr * cos(ang), rr * sin(ang), width * 0.46), 0.24, 6, 4)
                    appendSphere(fcg, Vector3(rr * cos(ang), rr * sin(ang), -width * 0.46), 0.24, 6, 4)
                end
            end
            if opts.accessory == "filigree_crown" then
                local crR = rG * 1.24
                for i = 0, 7 do
                    local a0 = (i / 8) * PI * 2
                    local a1 = ((i + 0.5) / 8) * PI * 2
                    local a2 = ((i + 1) / 8) * PI * 2
                    appendSweepTube(fcg, {
                        Vector3(crR * 0.86 * cos(a0), seatY - pavD * 0.35, crR * 0.86 * sin(a0)),
                        Vector3(crR * 1.12 * cos(a1), seatY - pavD * 0.05, crR * 1.12 * sin(a1)),
                        Vector3(crR * 0.86 * cos(a2), seatY - pavD * 0.35, crR * 0.86 * sin(a2)),
                    }, pr * 0.42, 6)
                    appendSphere(fcg, Vector3(crR * 1.12 * cos(a1), seatY - pavD * 0.04, crR * 1.12 * sin(a1)), pr * 0.45, 6, 4)
                end
            end
            fcg:Commit()
            fcg:SetMaterial(mat)
        end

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
        -- 吊坠 / 耳饰 / 胸针：台面朝向 -Z（正对玩家相机）
        head.rotation = Quaternion(-90, 0, 0)
        local rG = M.GirdleRadiusAt(planes, 0) * S
        local b1 = head:CreateChild("Basket1")
        b1.position = Vector3(0, -pavD * 0.28, 0)
        fillTorus(b1:CreateComponent("CustomGeometry"), rG * 0.90, pr * 0.52, 32, 8, mat)

        local b2 = head:CreateChild("Basket2")
        b2.position = Vector3(0, -pavD * 0.70, 0)
        fillTorus(b2:CreateComponent("CustomGeometry"), rG * 0.46, pr * 0.46, 24, 8, mat)

        if craft ~= "plain" or opts.accessory == "filigree_crown" then
            local cNode = root:CreateChild("HeadCraft")
            local ccg = cNode:CreateComponent("CustomGeometry")
            ccg:SetNumGeometries(1)
            ccg:BeginGeometry(0, TRIANGLE_LIST)
            local rr = max(rG * 1.18, (opts.haloOuter or rG) * 1.04)
            if craft == "twist" then
                local pts = {}
                for k = 0, 48 do
                    local a = (k / 48) * PI * 2
                    local rTw = rr + cos(a * 10) * 0.22
                    pts[#pts + 1] = Vector3(rTw * cos(a), rTw * sin(a), 0.35 + sin(a * 10) * 0.16)
                end
                appendSweepTube(ccg, pts, pr * 0.48, 6)
            else
                local petals = (opts.accessory == "filigree_crown") and 10 or 8
                for i = 0, petals - 1 do
                    local a0 = (i / petals) * PI * 2
                    local a1 = ((i + 0.5) / petals) * PI * 2
                    local a2 = ((i + 1) / petals) * PI * 2
                    appendSweepTube(ccg, {
                        Vector3(rr * 0.88 * cos(a0), rr * 0.88 * sin(a0), 0.45),
                        Vector3(rr * 1.24 * cos(a1), rr * 1.24 * sin(a1), 0.25),
                        Vector3(rr * 0.88 * cos(a2), rr * 0.88 * sin(a2), 0.45),
                    }, pr * 0.38, 6)
                    appendSphere(ccg, Vector3(rr * 1.24 * cos(a1), rr * 1.24 * sin(a1), 0.25), pr * 0.38, 6, 4)
                end
            end
            ccg:Commit()
            ccg:SetMaterial(mat)
        end

        for i = 0, nProngs - 1 do
            local phi = offs + (i / nProngs) * PI * 2
            local rg = M.GirdleRadiusAt(planes, phi) * S
            local ux, uz = cos(phi), sin(phi)
            local base = Vector3(ux * rg * 0.45, -pavD * 0.70, uz * rg * 0.45)
            local girdle = Vector3(ux * (rg + pr * 0.52), 0, uz * (rg + pr * 0.52))
            prongs[#prongs + 1] = makeProngObj(head, mat, base, girdle, phi, crownH, pr * 0.9, pr)
        end

        local rTop = M.GirdleRadiusAt(planes, -PI * 0.5) * S
        if opts.haloOuter then rTop = max(rTop, opts.haloOuter - 0.6) end

        if kind == "earrings" then
            -- 耳饰：垂坠水滴框 + 3D 弯钩耳针（侧转可见耳钩弧度与耳堵）
            local earNode = root:CreateChild("EarHook")
            local ecg = earNode:CreateComponent("CustomGeometry")
            ecg:SetNumGeometries(1)
            ecg:BeginGeometry(0, TRIANGLE_LIST)
            -- 下方水滴金框
            local dropPts = {}
            for k = 0, 32 do
                local a = (k / 32) * PI * 2
                local wDrop = (rTop + 1.4) * (0.95 - 0.15 * sin(a))
                local hDrop = (rTop + 2.2) * (1.15 - 0.22 * sin(a))
                dropPts[#dropPts + 1] = Vector3(cos(a) * wDrop * 0.95, sin(a) * hDrop * 0.95 - 0.4, 0.38)
            end
            appendSweepTube(ecg, dropPts, pr * 0.52, 7)
            -- 顶部连接小环 + 牧羊弯钩耳针
            appendTorus(ecg, 0.72, 0.22, 18, 6, 0, rTop + 2.5, 0.35, 90, 0, 0)
            local hookPts = {}
            for k = 0, 18 do
                local t = k / 18
                local ang = PI * (0.95 - t * 1.35)
                local hy = rTop + 5.6 + sin(ang) * 2.8
                local hz = 2.6 + cos(ang) * 2.4
                hookPts[#hookPts + 1] = Vector3(0, hy, hz)
            end
            appendSweepTube(ecg, hookPts, 0.24, 6)
            appendSphere(ecg, hookPts[#hookPts], 0.38, 6, 5)
            ecg:Commit()
            ecg:SetMaterial(mat)
        elseif kind == "brooch" then
            -- 胸针：八芒太阳花盘托架 + 背面水平别针与卡扣
            local brNode = root:CreateChild("BroochFrame")
            local bcg = brNode:CreateComponent("CustomGeometry")
            bcg:SetNumGeometries(1)
            bcg:BeginGeometry(0, TRIANGLE_LIST)
            local rayR = rTop + 3.2
            appendTorus(bcg, rTop + 1.3, 0.34, 32, 7, 0, 0, 0.55, 90, 0, 0)
            for k = 0, 7 do
                local a = (k / 8) * PI * 2
                local aNext = ((k + 1) / 8) * PI * 2
                local aMid = (a + aNext) * 0.5
                appendSweepTube(bcg, {
                    Vector3((rTop + 1.1) * cos(a), (rTop + 1.1) * sin(a), 0.55),
                    Vector3(rayR * cos(aMid), rayR * sin(aMid), 0.72),
                    Vector3((rTop + 1.1) * cos(aNext), (rTop + 1.1) * sin(aNext), 0.55),
                }, 0.28, 6)
                appendSphere(bcg, Vector3(rayR * cos(aMid), rayR * sin(aMid), 0.72), 0.42, 7, 5)
            end
            -- 背面别针与铰链卡扣（+Z 面，旋转 360° 可见）
            local pinZ = pavD + 0.85
            local pinW = rayR * 0.85
            appendSphere(bcg, Vector3(-pinW, 0, pinZ - 0.15), 0.44, 7, 5)
            appendSphere(bcg, Vector3(pinW, 0, pinZ - 0.15), 0.46, 7, 5)
            appendSweepTube(bcg, { Vector3(-pinW, 0, pinZ), Vector3(pinW + 0.8, 0, pinZ) }, 0.20, 6)
            bcg:Commit()
            bcg:SetMaterial(mat)
        else
            -- 吊坠：瓜子扣 + 极简悬链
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
