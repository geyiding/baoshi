-- 翡翠成品与毛料 3D 网格及 BLGL 材质封装（Jade.shader / JadeBoulder.shader）
local Gfx = require("Core/Gfx")
local JadeData = require("Data/JadeData")
local Poly = require("Gem/Poly")

local M = {}

local sin, cos, atan, acos, sqrt, abs, max, min, floor, PI =
    math.sin, math.cos, math.atan, math.acos, math.sqrt, math.abs, math.max, math.min, math.floor, math.pi

M.SHAPE_ID = { bangle = 0, buckle = 1, cabochon = 2, plaque = 3, seal = 4 }

-- ---------------------------------------------------------------------------
-- 成品车削/环面网格生成（带毛坯位置 bpos 用于 SetBlank 插值）
-- UrhoX 绕序：(v1-v0)×(v2-v0)·n > 0 为正面
-- ---------------------------------------------------------------------------
local function buildLatheMesh(profile, segs, scaleZ)
    scaleZ = scaleZ or 1.0
    local np = #profile
    local pos, nor = {}, {}

    -- 计算截面法线（2D 剖面 (r, y) 沿前进方向右手侧为外法线）
    local nr, ny = {}, {}
    for i = 1, np do
        local a = profile[max(1, i - 1)]
        local b = profile[min(np, i + 1)]
        local dr = b[1] - a[1]
        local dy = b[2] - a[2]
        local l = sqrt(dr * dr + dy * dy)
        if l < 1e-8 then l = 1.0 end
        -- 检查顺/逆时针：如果轮廓按 (底中心 -> 底边 -> 顶穹 -> 顶中心)，右侧 (-dy, dr) 为外法线
        nr[i] = dy / l
        ny[i] = -dr / l
    end

    -- 产生 (np-1)*segs*2 个三角形；用角度 k=0..segs
    local gridPos, gridNor = {}, {}
    for i = 1, np do
        gridPos[i], gridNor[i] = {}, {}
        local r, y = profile[i][1], profile[i][2]
        for k = 0, segs do
            local a = k / segs * PI * 2.0
            local ca, sa = cos(a), sin(a)
            local px, py, pz = r * ca, y, r * sa * scaleZ
            local nx, ny0, nz = nr[i] * ca, ny[i], nr[i] * sa / max(0.1, scaleZ)
            local nl = sqrt(nx * nx + ny0 * ny0 + nz * nz)
            if nl < 1e-8 then nl = 1.0 end
            gridPos[i][k] = { px, py, pz }
            gridNor[i][k] = { nx / nl, ny0 / nl, nz / nl }
        end
    end

    local tris = {}
    for i = 1, np - 1 do
        for k = 0, segs - 1 do
            local p00, p01 = gridPos[i][k], gridPos[i][k + 1]
            local p10, p11 = gridPos[i + 1][k], gridPos[i + 1][k + 1]
            local n00, n01 = gridNor[i][k], gridNor[i][k + 1]
            local n10, n11 = gridNor[i + 1][k], gridNor[i + 1][k + 1]
            -- 确保与法线同向：发射 (p00, p01, p10) 与 (p10, p01, p11)
            local function pushTri(a, b, c, na, nb, nc)
                local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
                local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
                local cx = uy * vz - uz * vy
                local cy = uz * vx - ux * vz
                local cz = ux * vy - uy * vx
                local avgNx = na[1] + nb[1] + nc[1]
                local avgNy = na[2] + nb[2] + nc[2]
                local avgNz = na[3] + nb[3] + nc[3]
                local area2 = cx * cx + cy * cy + cz * cz
                if area2 < 1e-16 then return end
                if cx * avgNx + cy * avgNy + cz * avgNz >= 0 then
                    tris[#tris + 1] = { a, b, c, na, nb, nc }
                else
                    tris[#tris + 1] = { a, c, b, na, nc, nb }
                end
            end
            pushTri(p00, p01, p10, n00, n01, n10)
            pushTri(p10, p01, p11, n10, n01, n11)
        end
    end

    for _, t in ipairs(tris) do
        for idx = 1, 3 do
            pos[#pos + 1] = t[idx]
            nor[#nor + 1] = t[idx + 3]
        end
    end
    return pos, nor
end

local function buildRoundedBoxMesh(hx, hy, hz, r, segs)
    local pos, nor = {}, {}
    local ibx, iby, ibz = max(0.01, hx - r), max(0.01, hy - r), max(0.01, hz - r)
    local function clampV(v, lim) return max(-lim, min(lim, v)) end
    local function mapPt(ux, uy, uz)
        local rx, ry, rz = ux * hx, uy * hy, uz * hz
        local cx, cy, cz = clampV(rx, ibx), clampV(ry, iby), clampV(rz, ibz)
        local dx, dy, dz = rx - cx, ry - cy, rz - cz
        local l = sqrt(dx * dx + dy * dy + dz * dz)
        if l < 1e-6 then
            local sx = abs(rx) / hx
            local sy = abs(ry) / hy
            local sz = abs(rz) / hz
            if sx >= sy and sx >= sz then
                dx, dy, dz = (rx >= 0 and 1 or -1), 0, 0
            elseif sy >= sz then
                dx, dy, dz = 0, (ry >= 0 and 1 or -1), 0
            else
                dx, dy, dz = 0, 0, (rz >= 0 and 1 or -1)
            end
            l = 1.0
        end
        local nx, ny, nz = dx / l, dy / l, dz / l
        return { cx + nx * r, cy + ny * r, cz + nz * r }, { nx, ny, nz }
    end

    local faces = {
        { { 1, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } },
        { { -1, 0, 0 }, { 0, 1, 0 }, { 0, 0, -1 } },
        { { 0, 1, 0 }, { 0, 0, 1 }, { 1, 0, 0 } },
        { { 0, -1, 0 }, { 0, 0, -1 }, { 1, 0, 0 } },
        { { 0, 0, 1 }, { 1, 0, 0 }, { 0, 1, 0 } },
        { { 0, 0, -1 }, { -1, 0, 0 }, { 0, 1, 0 } },
    }
    local function pushTri(a, b, c, na, nb, nc)
        local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
        local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
        local cpx = uy * vz - uz * vy
        local cpy = uz * vx - ux * vz
        local cpz = ux * vy - uy * vx
        local anx, any, anz = na[1] + nb[1] + nc[1], na[2] + nb[2] + nc[2], na[3] + nb[3] + nc[3]
        local flip = (cpx * anx + cpy * any + cpz * anz) < 0
        local list = flip and { a, c, b, na, nc, nb } or { a, b, c, na, nb, nc }
        for k = 1, 3 do
            pos[#pos + 1] = list[k]
            nor[#nor + 1] = list[k + 3]
        end
    end

    for _, f in ipairs(faces) do
        local nrm, uAx, vAx = f[1], f[2], f[3]
        local gp, gn = {}, {}
        for i = 0, segs do
            gp[i], gn[i] = {}, {}
            local u = (i / segs) * 2.0 - 1.0
            for j = 0, segs do
                local v = (j / segs) * 2.0 - 1.0
                local ux = nrm[1] + u * uAx[1] + v * vAx[1]
                local uy = nrm[2] + u * uAx[2] + v * vAx[2]
                local uz = nrm[3] + u * uAx[3] + v * vAx[3]
                gp[i][j], gn[i][j] = mapPt(ux, uy, uz)
            end
        end
        for i = 0, segs - 1 do
            for j = 0, segs - 1 do
                pushTri(gp[i][j], gp[i + 1][j], gp[i][j + 1], gn[i][j], gn[i + 1][j], gn[i][j + 1])
                pushTri(gp[i][j + 1], gp[i + 1][j], gp[i + 1][j + 1], gn[i][j + 1], gn[i + 1][j], gn[i + 1][j + 1])
            end
        end
    end
    return pos, nor
end

local function makeBlankPos(kind, p)
    local x, y, z = p[1], p[2], p[3]
    if kind == "bangle" then
        local rr = sqrt(x * x + z * z)
        if rr < 1e-6 then rr = 1.0 end
        local ox, oy = rr - 1.0, y
        local m = max(abs(ox), abs(oy))
        if m < 1e-6 then m = 1.0 end
        local nx = (ox / m) * 0.24
        local ny = (oy / m) * 0.24
        return { x / rr * (1.0 + nx), ny, z / rr * (1.0 + nx) }
    elseif kind == "buckle" then
        local rr = sqrt(x * x + z * z)
        if rr < 1e-6 then rr = 1.0 end
        local R = rr > 0.66 and 1.08 or 0.26
        local sy = (y >= 0) and 0.22 or -0.22
        return { x / rr * R, sy, z / rr * R }
    elseif kind == "plaque" then
        local k = max(0.05, max(abs(x) / 0.68, max(abs(y) / 0.22, abs(z) / 0.98)))
        return { x / k, y / k, z / k }
    elseif kind == "seal" then
        local k = max(0.05, max(abs(x) / 0.52, max(abs(y) / 0.42, abs(z) / 0.92)))
        return { x / k, y / k, z / k }
    else
        local k = max(abs(x) / 1.08, abs(z) / 0.84)
        if k < 1e-6 then k = 1.0 end
        local hr = sqrt(x * x + z * z) > 0.02 and 1.0 or 0.0
        local py = y > 0.0 and 0.56 or -0.04
        return { (x / k) * hr, py, (z / k) * hr }
    end
end

local function shapeData(kind)
    ---@type table[]
    local pos
    ---@type table[]
    local nor
    if kind == "plaque" then
        pos, nor = buildRoundedBoxMesh(0.62, 0.16, 0.92, 0.08, 10)
    elseif kind == "seal" then
        pos, nor = buildRoundedBoxMesh(0.46, 0.36, 0.86, 0.05, 10)
    else
        local profile, segs, scaleZ
        if kind == "bangle" then
            profile = {}
            local tubeSegs = 28
            for i = 0, tubeSegs do
                local a = i / tubeSegs * PI * 2.0
                profile[#profile + 1] = { 1.0 + cos(a) * 0.17, sin(a) * 0.17 }
            end
            segs = 64
            scaleZ = 1.0
        elseif kind == "buckle" then
            profile = {}
            local bx, by, r, cx = 0.34, 0.15, 0.13, 0.66
            local corners = {
                { cx + bx - r, -by + r, -PI * 0.5 },
                { cx + bx - r, by - r, 0.0 },
                { cx - bx + r, by - r, PI * 0.5 },
                { cx - bx + r, -by + r, PI },
            }
            for _, c in ipairs(corners) do
                for i = 0, 8 do
                    local a = c[3] + i / 8 * (PI * 0.5)
                    profile[#profile + 1] = { c[1] + cos(a) * r, c[2] + sin(a) * r }
                end
            end
            profile[#profile + 1] = { profile[1][1], profile[1][2] }
            segs = 56
            scaleZ = 1.0
        else
            profile = {
                { 0.0005, -0.02 },
                { 1.0, -0.02 },
            }
            for i = 0, 24 do
                local a = (i / 24) * PI * 0.5
                profile[#profile + 1] = { cos(a), sin(a) * 0.5 }
            end
            profile[#profile + 1] = { 0.0005, 0.5 }
            segs = 48
            scaleZ = 0.75
        end
        pos, nor = buildLatheMesh(profile, segs, scaleZ)
    end
    local bpos = {}
    for i = 1, #pos do
        bpos[i] = makeBlankPos(kind, pos[i])
    end
    return pos, bpos, nor
end

local cachedShapes = {}
local function getShapeMesh(kind)
    if not cachedShapes[kind] then
        local pos, bpos, nor = shapeData(kind)
        cachedShapes[kind] = { pos = pos, bpos = bpos, nor = nor }
    end
    return cachedShapes[kind]
end

local function fillJadeGeometry(geom, mesh, blank)
    blank = blank or 0.0
    geom:Clear()
    geom:SetNumGeometries(1)
    geom:BeginGeometry(0, TRIANGLE_LIST)

    local pos, bpos, nor = mesh.pos, mesh.bpos, mesh.nor
    local vp, vn = Vector3(0, 0, 0), Vector3(0, 1, 0)
    if blank <= 0.0001 then
        for i = 1, #pos do
            local p, n = pos[i], nor[i]
            vp.x, vp.y, vp.z = p[1], p[2], p[3]
            vn.x, vn.y, vn.z = n[1], n[2], n[3]
            geom:DefineVertex(vp)
            geom:DefineNormal(vn)
        end
    else
        local oneMinus = 1.0 - blank
        for i = 1, #pos do
            local p, bp, n = pos[i], bpos[i], nor[i]
            vp.x = p[1] * oneMinus + bp[1] * blank
            vp.y = p[2] * oneMinus + bp[2] * blank
            vp.z = p[3] * oneMinus + bp[3] * blank
            vn.x, vn.y, vn.z = n[1], n[2], n[3]
            geom:DefineVertex(vp)
            geom:DefineNormal(vn)
        end
    end
    geom:Commit()
end

-- ---------------------------------------------------------------------------
-- 翡翠成品对象（JadePiece）
-- ---------------------------------------------------------------------------
local JadePiece = {}
JadePiece.__index = JadePiece
M.JadePiece = JadePiece

local JADE_SHADER = "Shaders/BLGL/Jade.shader"

function M.ApplyFlawUniforms(mat, rough)
    if not mat or not rough then return end
    local cracks = JadeData.CracksOf(rough)
    local c1, c2, c3 = cracks[1], cracks[2], cracks[3]
    mat:SetShaderParameter("u_crack", Variant(c1 and Vector4(c1.n[1], c1.n[2], c1.n[3], c1.d) or Vector4(0, 1, 0, 99)))
    mat:SetShaderParameter("u_crack2", Variant(c2 and Vector4(c2.n[1], c2.n[2], c2.n[3], c2.d) or Vector4(0, 1, 0, 99)))
    mat:SetShaderParameter("u_crack3", Variant(c3 and Vector4(c3.n[1], c3.n[2], c3.n[3], c3.d) or Vector4(0, 1, 0, 99)))
    local J = rough.J or {}
    mat:SetShaderParameter("u_flaw", Variant(Vector4(J.dirt or 0.0, J.moss or 0.0, c2 and c2.r or 0.0, c3 and c3.r or 0.0)))
    local fc = JadeData.FlawColor(rough.stone)
    mat:SetShaderParameter("u_flaw_col", Variant(Vector3(fc[1], fc[2], fc[3])))
end

local function toMatrix4(m)
    -- m is 16-element column-major array; UrhoX Matrix4 constructor takes row-major 16 floats
    return Matrix4(
        m[1], m[5], m[9], m[13],
        m[2], m[6], m[10], m[14],
        m[3], m[7], m[11], m[15],
        m[4], m[8], m[12], m[16]
    )
end

function M.CreatePiece(parent, rough, opts)
    opts = opts or {}
    local kind = opts.kind or "bangle"
    local mm = opts.mm or JadeData.PRODUCTS[kind].mm
    local polish = opts.polish ~= nil and opts.polish or 0.0
    local steps = opts.steps or 22

    local self = setmetatable({}, JadePiece)
    self.kind = kind
    self.node = (parent or Gfx.scene):CreateChild(opts.name or ("Jade_" .. kind))
    self.geom = self.node:CreateComponent("CustomGeometry")
    self.mesh = getShapeMesh(kind)
    self.blank = opts.blank or 0.0
    fillJadeGeometry(self.geom, self.mesh, self.blank)

    local mat = Material:new()
    if not mat:SetSurfaceShader(JADE_SHADER) then
        print("[JadeMat] failed to load " .. JADE_SHADER)
    end
    if _G.CULL_CCW then mat:SetCullMode(CULL_CCW) end

    local envTex = Gfx.EnvAtlas("color")
    if envTex then mat:SetSurfaceTexture("env_atlas", envTex) end

    local polImg = Gfx.NewImage(32, 16)
    local polTex = Texture2D:new()
    if polTex.SetSRGB then polTex:SetSRGB(false) end
    if polTex.SetNumLevels then polTex:SetNumLevels(1) end
    if polTex.SetFilterMode and _G.FILTER_BILINEAR then polTex:SetFilterMode(FILTER_BILINEAR) end
    if polTex.SetAddressMode and _G.COORD_U and _G.COORD_V and _G.ADDRESS_WRAP and _G.ADDRESS_CLAMP then
        polTex:SetAddressMode(COORD_U, ADDRESS_WRAP)
        polTex:SetAddressMode(COORD_V, ADDRESS_CLAMP)
    end
    self.polImg = polImg
    self.polTex = polTex
    self.polGrid = {}
    self.used = {}

    for i = 1, 512 do self.used[i] = false end
    for _, p in ipairs(self.mesh.pos) do
        local x, y, z = p[1], p[2] + 1e-4, p[3]
        local l = sqrt(x * x + y * y + z * z)
        if l < 1e-6 then l = 1.0 end
        local vx, vy, vz = x / l, y / l, z / l
        local u = atan(vz, vx) / (PI * 2.0) + 0.5
        local w = acos(max(-1.0, min(1.0, vy))) / PI
        local row = min(15, floor(w * 16.0))
        local col = floor(u * 32.0) % 32
        self.used[row * 32 + col + 1] = true
    end

    self.mat = mat
    self:SetPolish(polish)
    mat:SetSurfaceTexture("pol_map", polTex)

    local H = JadeData.HUES[rough.hue] or JadeData.HUES.green
    local bc = JadeData.BodyColor(rough.zhong or 0.6, rough.stone)
    local cracks = JadeData.CracksOf(rough)
    local cr = cracks[1]
    local toRough = opts.toRough or Poly.MatIdentity()

    mat:SetShaderParameter("u_to_rough", Variant(toMatrix4(toRough)))
    mat:SetShaderParameter("u_j", Variant(Vector4(rough.J.scale, rough.J.thr, rough.J.vein, rough.J.warp)))
    mat:SetShaderParameter("u_j2", Variant(Vector4(rough.J.cotton, rough.zhong, rough.J.seed, M.SHAPE_ID[kind] or 1)))
    mat:SetShaderParameter("u_params", Variant(Vector4(mm, 1.15, 1.0, self.blank)))
    mat:SetShaderParameter("u_params2", Variant(Vector4(JadeData.SigmaMM(rough.zhong), steps, 0.0, cr and cr.r or 0.0)))
    mat:SetShaderParameter("u_env_log", Variant(Vector2(-14.0, 24.0)))
    mat:SetShaderParameter("u_hue", Variant(Vector3(H.col[1], H.col[2], H.col[3])))
    mat:SetShaderParameter("u_hue_deep", Variant(Vector3(H.deep[1], H.deep[2], H.deep[3])))
    mat:SetShaderParameter("u_body", Variant(Vector3(bc[1], bc[2], bc[3])))
    M.ApplyFlawUniforms(mat, rough)
    mat:SetShaderParameter("u_lab", Variant(Vector4(0, 0, 0, 0)))

    self.mm = mm
    self.steps = steps
    self.light = 1.0
    self.crackR = cr and cr.r or 0.0
    self.sigma = JadeData.SigmaMM(rough.zhong)

    self.geom:SetMaterial(mat)
    return self
end

function JadePiece:UploadPolTex()
    local c = Color(0, 0, 0, 1)
    for row = 0, 15 do
        for col = 0, 31 do
            local v = self.polGrid[row * 32 + col + 1]
            c.r, c.g, c.b, c.a = v, v, v, 1.0
            self.polImg:SetPixel(col, row, c)
        end
    end
    self.polTex:SetData(self.polImg, false)
end

function JadePiece:SetPolish(v)
    v = max(0.0, min(1.0, v))
    for i = 1, 512 do self.polGrid[i] = v end
    self:UploadPolTex()
end

function JadePiece:RubDir(dir, amt, radius)
    radius = radius or 0.12
    local u0 = atan(dir.z, dir.x) / (PI * 2.0) + 0.5
    local v0 = acos(max(-1.0, min(1.0, dir.y))) / PI
    local sinV = max(0.2, sin(v0 * PI))
    local changed = 0
    for j = 0, 15 do
        local dv = abs((j + 0.5) / 16.0 - v0)
        for i = 0, 31 do
            local du = abs((i + 0.5) / 32.0 - u0)
            du = min(du, 1.0 - du)
            local dist = sqrt((du * sinV * 2.0) ^ 2 + dv * dv)
            if dist <= radius then
                local idx = j * 32 + i + 1
                local nv = min(1.0, self.polGrid[idx] + amt * (1.0 - dist / radius))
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

function JadePiece:Polish()
    local s, n = 0.0, 0
    for i = 1, 512 do
        if self.used[i] then
            s = s + self.polGrid[i]
            n = n + 1
        end
    end
    return n > 0 and (s / n) or 0.0
end

function JadePiece:SetBlank(t)
    t = max(0.0, min(1.0, t))
    if abs(t - self.blank) < 0.002 then return end
    self.blank = t
    fillJadeGeometry(self.geom, self.mesh, t)
    self.geom:SetMaterial(self.mat)
    self.mat:SetShaderParameter("u_params", Variant(Vector4(self.mm, 1.15, self.light, self.blank)))
end

function JadePiece:SetSteps(steps)
    self.steps = steps
    self.mat:SetShaderParameter("u_params2", Variant(Vector4(self.sigma, steps, 0.0, self.crackR)))
end

function JadePiece:SetLight(v)
    self.light = v
    self.mat:SetShaderParameter("u_params", Variant(Vector4(self.mm, 1.15, self.light, self.blank)))
end

function JadePiece:SetLab(uvOn, pulse, treatMode, loupeZoom)
    if self.mat then
        self.mat:SetShaderParameter("u_lab", Variant(Vector4(uvOn or 0.0, pulse or 0.0, treatMode or 0.0, loupeZoom or 0.0)))
    end
end

function JadePiece:Update(cameraNode)
    cameraNode = cameraNode or Gfx.cameraNode
    if not cameraNode then return end
    local camObj = self.node:WorldToLocal(cameraNode.worldPosition)
    self.mat:SetShaderParameter("u_cam_obj", Variant(camObj))
    Gfx.WriteNodeRotParams(self.mat, self.node)
end

function JadePiece:Destroy()
    if self.node then self.node:Remove() end
    self.node = nil
end

-- ---------------------------------------------------------------------------
-- 翡翠毛料表面材质（皮壳 / 擦窗 / 切面 / 打灯）
-- ---------------------------------------------------------------------------
local BOULDER_SHADER = "Shaders/BLGL/JadeBoulder.shader"

function M.SetBoulderCoreReveal(mat, rough, revealed)
    if not mat then return end
    local zSurf = JadeData.SurfaceZhong(rough)
    local bcSurf = JadeData.BodyColor(zSurf, rough and rough.stone)
    mat:SetShaderParameter("u_body_surf", Variant(Vector3(bcSurf[1], bcSurf[2], bcSurf[3])))
    mat:SetShaderParameter("u_shell", Variant(Vector4(zSurf, revealed and 1.0 or 0.0, 0.0, 0.0)))
end

function M.BoulderMaterial(rough, opts)
    local mat = Material:new()
    if not mat:SetSurfaceShader(BOULDER_SHADER) then
        print("[JadeMat] failed to load " .. BOULDER_SHADER)
    end
    if _G.CULL_CCW then mat:SetCullMode(CULL_CCW) end

    local envTex = Gfx.EnvAtlas("color")
    if envTex then mat:SetSurfaceTexture("env_atlas", envTex) end

    local H = JadeData.HUES[rough.hue] or JadeData.HUES.green
    local bc = JadeData.BodyColor(rough.zhong or 0.6, rough.stone)
    local rindCol = (JadeData.RINDS[rough.rind] or JadeData.RINDS.huangsha).col
    local cracks = JadeData.CracksOf(rough)
    local cr = cracks[1]

    mat:SetShaderParameter("u_j", Variant(Vector4(rough.J.scale, rough.J.thr, rough.J.vein, rough.J.warp)))
    mat:SetShaderParameter("u_j2", Variant(Vector4(rough.J.cotton, rough.zhong, rough.J.seed, 0.0)))
    mat:SetShaderParameter("u_hue", Variant(Vector3(H.col[1], H.col[2], H.col[3])))
    mat:SetShaderParameter("u_hue_deep", Variant(Vector3(H.deep[1], H.deep[2], H.deep[3])))
    mat:SetShaderParameter("u_body", Variant(Vector3(bc[1], bc[2], bc[3])))
    M.SetBoulderCoreReveal(mat, rough, opts and opts.revealCore == true)
    mat:SetShaderParameter("u_torch", Variant(Vector4(0, 0, 0, 0)))
    mat:SetShaderParameter("u_flags", Variant(Vector4(rough.songhua and 1.0 or 0.0, rough.mang and 1.0 or 0.0, cr and cr.r or 0.0, 0.0)))
    mat:SetShaderParameter("u_mang_axis", Variant(Vector3(0.28, 0.94, 0.19)))
    mat:SetShaderParameter("u_rind", Variant(Vector3(rindCol[1], rindCol[2], rindCol[3])))
    M.ApplyFlawUniforms(mat, rough)
    mat:SetShaderParameter("u_lab", Variant(Vector4(0, 0, 0, 0)))
    mat:SetShaderParameter("u_env_log", Variant(Vector2(-14.0, 24.0)))
    return mat
end

return M
