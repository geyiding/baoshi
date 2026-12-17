-- 锻造台专用 3D 道具组：零翻面铸铁砧与锻锤 + 原石级斜置敞口雕刻石墨模 + 抛物线倾倒坩埚与流动熔金
local Gfx = require("Core/Gfx")
local Species = require("Data/Species")

local M = {}

local sin, cos, sqrt, abs, max, min, floor, atan, PI =
    math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.floor, math.atan, math.pi

local FORGE_MOLD_SHADER = "Shaders/BLGL/ForgeMold.shader"
local MOLTEN_GOLD_SHADER = "Shaders/BLGL/MoltenGold.shader"

local function cross(ax, ay, az, bx, by, bz)
    return ay * bz - az * by, az * bx - ax * bz, ax * by - ay * bx
end

local function norm(x, y, z)
    local l = sqrt(x * x + y * y + z * z)
    if l < 1e-7 then return 0, 1, 0 end
    return x / l, y / l, z / l
end

local function clamp(v, lo, hi)
    return max(lo, min(hi, v))
end

local function smin(a, b, k)
    k = k or 0.06
    local h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * k * 0.25
end

local function sdSegment(px, pz, ax, az, bx, bz, r)
    local pax, paz = px - ax, pz - az
    local bax, baz = bx - ax, bz - az
    local d2 = bax * bax + baz * baz
    local h = (d2 > 1e-7) and clamp((pax * bax + paz * baz) / d2, 0.0, 1.0) or 0.0
    local dx, dz = pax - bax * h, paz - baz * h
    return sqrt(dx * dx + dz * dz) - r
end

local function emitTri(cg, p0, n0, p1, n1, p2, n2, c0, uv0, c1, uv1, c2, uv2)
    local cx, cy, cz = cross(p1.x - p0.x, p1.y - p0.y, p1.z - p0.z, p2.x - p0.x, p2.y - p0.y, p2.z - p0.z)
    local flip = (cx * n0.x + cy * n0.y + cz * n0.z) < 0
    if not flip then
        cg:DefineVertex(p0); cg:DefineNormal(n0)
        if c0 then cg:DefineColor(c0) end
        if uv0 then cg:DefineTexCoord(uv0) end
        cg:DefineVertex(p1); cg:DefineNormal(n1)
        if c1 then cg:DefineColor(c1) end
        if uv1 then cg:DefineTexCoord(uv1) end
        cg:DefineVertex(p2); cg:DefineNormal(n2)
        if c2 then cg:DefineColor(c2) end
        if uv2 then cg:DefineTexCoord(uv2) end
    else
        cg:DefineVertex(p0); cg:DefineNormal(n0)
        if c0 then cg:DefineColor(c0) end
        if uv0 then cg:DefineTexCoord(uv0) end
        cg:DefineVertex(p2); cg:DefineNormal(n2)
        if c2 then cg:DefineColor(c2) end
        if uv2 then cg:DefineTexCoord(uv2) end
        cg:DefineVertex(p1); cg:DefineNormal(n1)
        if c1 then cg:DefineColor(c1) end
        if uv1 then cg:DefineTexCoord(uv1) end
    end
end

-- 严格外向法线校验的斜方体（以盒心 (cx,cy,cz) 保证外向法线永不里外翻面）
local function appendBevelBox(cg, wTop, dTop, wBot, dBot, h, cx, cy, cz, rxDeg, ryDeg, rzDeg, col, uv)
    local q = Quaternion(rxDeg or 0, ryDeg or 0, rzDeg or 0)
    local off = Vector3(cx or 0, cy or 0, cz or 0)
    local ht, hb = h * 0.5, -h * 0.5
    local raw = {
        Vector3(-wBot, hb, -dBot),
        Vector3(wBot, hb, -dBot),
        Vector3(wBot, hb, dBot),
        Vector3(-wBot, hb, dBot),
        Vector3(-wTop, ht, -dTop),
        Vector3(wTop, ht, -dTop),
        Vector3(wTop, ht, dTop),
        Vector3(-wTop, ht, dTop),
    }
    local pts = {}
    for i = 1, 8 do
        pts[i] = off + (q * raw[i])
    end
    local quads = {
        { 5, 6, 7, 8 }, { 4, 3, 2, 1 },
        { 1, 2, 6, 5 }, { 2, 3, 7, 6 },
        { 3, 4, 8, 7 }, { 4, 1, 5, 8 },
    }
    for _, qIdx in ipairs(quads) do
        local a, b, c, d = pts[qIdx[1]], pts[qIdx[2]], pts[qIdx[3]], pts[qIdx[4]]
        local mid = (a + b + c + d) * 0.25
        local od = mid - off
        local cpx, cpy, cpz = cross(b.x - a.x, b.y - a.y, b.z - a.z, c.x - a.x, c.y - a.y, c.z - a.z)
        local nx, ny, nz = norm(cpx, cpy, cpz)
        if nx * od.x + ny * od.y + nz * od.z < 0 then
            nx, ny, nz = -nx, -ny, -nz
        end
        local n = Vector3(nx, ny, nz)
        emitTri(cg, a, n, b, n, c, n, col, uv, col, uv, col, uv)
        emitTri(cg, a, n, c, n, d, n, col, uv, col, uv, col, uv)
    end
end

local function appendLathe(cg, profile, segs, cx, cy, cz, rxDeg, ryDeg, rzDeg, col, uv)
    local q = Quaternion(rxDeg or 0, ryDeg or 0, rzDeg or 0)
    local off = Vector3(cx or 0, cy or 0, cz or 0)
    local np = #profile
    local nr, ny = {}, {}
    for i = 1, np do
        local a = profile[max(1, i - 1)]
        local b = profile[min(np, i + 1)]
        local dr, dy = b[1] - a[1], b[2] - a[2]
        local l = sqrt(dr * dr + dy * dy)
        if l < 1e-7 then l = 1.0 end
        nr[i], ny[i] = dy / l, -dr / l
    end
    local gp, gn = {}, {}
    for i = 1, np do
        gp[i], gn[i] = {}, {}
        local r, y = profile[i][1], profile[i][2]
        for k = 0, segs do
            local a = (k / segs) * PI * 2
            local ca, sa = cos(a), sin(a)
            local p = Vector3(r * ca, y, r * sa)
            local nx, ny0, nz = norm(nr[i] * ca, ny[i], nr[i] * sa)
            gp[i][k] = off + (q * p)
            gn[i][k] = q * Vector3(nx, ny0, nz)
        end
    end
    for i = 1, np - 1 do
        for k = 0, segs - 1 do
            emitTri(cg, gp[i][k], gn[i][k], gp[i][k + 1], gn[i][k + 1], gp[i + 1][k], gn[i + 1][k], col, uv, col, uv, col, uv)
            emitTri(cg, gp[i + 1][k], gn[i + 1][k], gp[i][k + 1], gn[i][k + 1], gp[i + 1][k + 1], gn[i + 1][k + 1], col, uv, col, uv, col, uv)
        end
    end
end

local function appendTubeSegment(cg, p0, p1, r0, r1, segs, col, uv0, uv1)
    local axis = p1 - p0
    local len = axis:Length()
    if len < 1e-5 then return end
    local tang = axis / len
    local ref = abs(tang.y) < 0.9 and Vector3(0, 1, 0) or Vector3(1, 0, 0)
    local uAx = tang:CrossProduct(ref):Normalized()
    local vAx = tang:CrossProduct(uAx):Normalized()
    local ring0, ring1, norms = {}, {}, {}
    for k = 0, segs do
        local a = (k / segs) * PI * 2
        local ca, sa = cos(a), sin(a)
        local n = (uAx * ca + vAx * sa):Normalized()
        ring0[k] = p0 + n * r0
        ring1[k] = p1 + n * r1
        norms[k] = n
    end
    for k = 0, segs - 1 do
        emitTri(cg, ring0[k], norms[k], ring1[k], norms[k], ring0[k + 1], norms[k + 1], col, uv0, col, uv1, col, uv0)
        emitTri(cg, ring0[k + 1], norms[k + 1], ring1[k], norms[k], ring1[k + 1], norms[k + 1], col, uv0, col, uv1, col, uv1)
    end
end

local function makeStoneMat(opts)
    opts = opts or {}
    local m = Material:new()
    if m.SetSurfaceShader and m:SetSurfaceShader(FORGE_MOLD_SHADER) then
        if _G.CULL_CCW then m:SetCullMode(CULL_CCW) end
        m:SetShaderParameter("u_scale", Variant(opts.scale or 7.5))
        m:SetShaderParameter("u_bump", Variant(opts.bump or 0.24))
        m:SetShaderParameter("u_roughness", Variant(opts.rough or 0.78))
        m:SetShaderParameter("u_metallic", Variant(opts.metallic or 0.10))
        m:SetShaderParameter("u_sparkle", Variant(opts.sparkle or 0.42))
        m:SetShaderParameter("u_heat", Variant(Vector4(0, 0, 0, 0)))
        local gc = opts.glowCol or { 1.0, 0.42, 0.06 }
        m:SetShaderParameter("u_glow_color", Variant(Vector4(gc[1], gc[2], gc[3], 1.0)))
        return m
    end
    return Gfx.MatPBR({ 0.22, 0.22, 0.24 }, opts.rough or 0.76, opts.metallic or 0.10)
end

local function makeMoltenMat(metalKey, isStream)
    local mDef = Species.METALS[metalKey or "gold"] or Species.METALS.gold
    local c = mDef.color or { 1.0, 0.76, 0.28 }
    local m = Material:new()
    if m.SetSurfaceShader and m:SetSurfaceShader(MOLTEN_GOLD_SHADER) then
        if _G.CULL_CCW then m:SetCullMode(CULL_CCW) end
        m:SetShaderParameter("u_base_color", Variant(Vector4(c[1], c[2], c[3], 1.0)))
        m:SetShaderParameter("u_molten", Variant(Vector4(0.0, 0.0, 1.0, isStream and 1.0 or 0.0)))
        return m
    end
    return Gfx.MatMetal(c, 0.12, { envI = 2.0 })
end

-- 1. 古法铸铁大砧：零翻面几何 + 微麻点锻铁材质，工作顶面精确对齐 y = -0.38
function M.CreateAnvil(parent)
    local root = (parent or Gfx.scene):CreateChild("ForgeAnvil")
    local mat = makeStoneMat({ scale = 11.5, bump = 0.16, rough = 0.48, metallic = 0.68, sparkle = 0.18 })
    local col = Color(0.24, 0.25, 0.28, 1.0)
    local uv = Vector2(0, 0)
    local cg = root:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)

    appendBevelBox(cg, 1.38, 0.72, 1.54, 0.84, 0.28, 0, -1.31, 0, 0, 0, 0, col, uv)
    appendBevelBox(cg, 1.10, 0.56, 0.86, 0.44, 0.46, 0, -0.94, 0, 0, 0, 0, col, uv)
    appendBevelBox(cg, 1.22, 0.58, 1.06, 0.52, 0.33, -0.06, -0.545, 0, 0, 0, 0, col, uv)
    appendBevelBox(cg, 0.42, 0.46, 0.36, 0.42, 0.26, -1.36, -0.51, 0, 0, 0, 0, col, uv)
    appendLathe(cg, {
        { 0.002, 0.0 },
        { 0.34, 0.0 },
        { 0.25, 0.44 },
        { 0.14, 0.88 },
        { 0.045, 1.18 },
        { 0.002, 1.22 },
    }, 20, 1.06, -0.53, 0, 0, 0, -90, col, uv)

    cg:Commit()
    cg:SetMaterial(mat)

    local h = { node = root, mat = mat }
    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end
    return h
end

-- 2. 铁匠锻锤：零翻面双面钢锤头 + 胡桃木柄 + 黄铜箍
function M.CreateHammer(parent)
    local root = (parent or Gfx.scene):CreateChild("ForgeHammerPivot")
    local handleMat = Gfx.MatPBR({ 0.34, 0.19, 0.10 }, 0.64, 0.0)
    local brassMat = Gfx.MatMetal({ 0.84, 0.68, 0.30 }, 0.26, { envI = 1.6 })
    local headMat = Gfx.MatMetal({ 0.40, 0.42, 0.46 }, 0.28, { envI = 1.45 })

    local arm = root:CreateChild("HammerArm")
    local hNode = arm:CreateChild("HammerHandle")
    local hcg = hNode:CreateComponent("CustomGeometry")
    hcg:SetNumGeometries(1)
    hcg:BeginGeometry(0, TRIANGLE_LIST)
    appendTubeSegment(hcg, Vector3(0.08, 0, 0), Vector3(-0.98, 0, 0), 0.068, 0.056, 12)
    hcg:Commit()
    hcg:SetMaterial(handleMat)

    local cNode = arm:CreateChild("HammerCollar")
    local ccg = cNode:CreateComponent("CustomGeometry")
    ccg:SetNumGeometries(1)
    ccg:BeginGeometry(0, TRIANGLE_LIST)
    appendTubeSegment(ccg, Vector3(-0.78, 0, 0), Vector3(-0.92, 0, 0), 0.072, 0.074, 12)
    ccg:Commit()
    ccg:SetMaterial(brassMat)

    local hdNode = arm:CreateChild("HammerHead")
    local hdcg = hdNode:CreateComponent("CustomGeometry")
    hdcg:SetNumGeometries(1)
    hdcg:BeginGeometry(0, TRIANGLE_LIST)
    appendBevelBox(hdcg, 0.18, 0.18, 0.18, 0.18, 0.42, -0.98, 0.02, 0)
    appendLathe(hdcg, {
        { 0.002, -0.27 },
        { 0.16, -0.27 },
        { 0.18, -0.18 },
        { 0.002, -0.18 },
    }, 16, -0.98, 0, 0)
    appendLathe(hdcg, {
        { 0.002, 0.22 },
        { 0.17, 0.22 },
        { 0.12, 0.30 },
        { 0.002, 0.34 },
    }, 16, -0.98, 0, 0)
    hdcg:Commit()
    hdcg:SetMaterial(headMat)

    local idlePos = Vector3(1.18, 0.56, -0.24)
    local idlePitch = -24.0
    root.position = idlePos
    root.rotation = Quaternion(8, -14, idlePitch)

    local h = {
        node = root,
        arm = arm,
        idlePos = idlePos,
        targetPos = idlePos,
        striking = false,
        t = 0.0,
    }

    function h:Strike(hitPos)
        self.striking = true
        self.t = 0.0
        local hp = hitPos or Vector3(0, -0.18, -0.02)
        self.targetPos = Vector3(hp.x + 0.98, hp.y + 0.27, hp.z)
    end

    function h:SetVisible(vis)
        if self.node then self.node:SetDeepEnabled(vis == true) end
    end

    function h:Update(dt)
        if not self.node then return end
        if self.striking then
            self.t = self.t + dt
            local p = self.t / 0.20
            if p >= 1.0 then
                self.striking = false
                self.node.position = self.idlePos
                self.node.rotation = Quaternion(8, -14, idlePitch)
            elseif p < 0.34 then
                local k = (p / 0.34) ^ 2
                self.node.position = self.idlePos:Lerp(self.targetPos, k)
                self.node.rotation = Quaternion(8 * (1 - k), -14 * (1 - k), idlePitch + (0.0 - idlePitch) * k)
            else
                local k = 1 - (1 - (p - 0.34) / 0.66) ^ 2
                self.node.position = self.targetPos:Lerp(self.idlePos, k)
                self.node.rotation = Quaternion(8 * k, -14 * k, 0.0 + (idlePitch - 0.0) * k)
            end
        else
            local bob = sin((os.clock() or 0) * 2.4) * 0.025
            self.node.position = Vector3(self.idlePos.x, self.idlePos.y + bob, self.idlePos.z)
        end
    end

    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end

    return h
end

-- 4 款首饰真实 2D SDF 型腔（+z 顶部为圆形浇口杯与引流主道）
local function cavitySDF(x, z, prod)
    local dBasin = sqrt(x * x + (z - 0.84) ^ 2) - 0.19
    local d = dBasin
    if prod == "bangle" then
        local dChan = sdSegment(x, z, 0, 0.84, 0, 0.44, 0.068)
        local cx, cz = x, z + 0.10
        local dRing = abs(sqrt(cx * cx + cz * cz) - 0.56) - 0.115
        local dSeat = sqrt(x * x + (z + 0.66) ^ 2) - 0.145
        d = smin(d, dChan, 0.05)
        d = smin(d, dRing, 0.05)
        d = smin(d, dSeat, 0.05)
    elseif prod == "band" then
        local dChan = sdSegment(x, z, 0, 0.84, 0, 0.40, 0.064)
        local cx, cz = x, z + 0.10
        local r = sqrt(cx * cx + cz * cz)
        local ang = atan(cz, cx)
        local notch = 1.0 - abs(sin(ang * 4.0)) ^ 0.52
        local dRing = abs(r - 0.50) - (0.084 + 0.015 * notch)
        local dHead = sqrt(x * x + (z + 0.60) ^ 2) - 0.13
        d = smin(d, dChan, 0.05)
        d = smin(d, dRing, 0.04)
        d = smin(d, dHead, 0.04)
    elseif prod == "lock" then
        local dChan = sdSegment(x, z, 0, 0.84, 0, 0.34, 0.072)
        local lx, lz = x / 0.52, (z + 0.10) / 0.35
        local dBody = (sqrt(lx * lx + lz * lz) - 1.0) * 0.28
        local dShL = sqrt((x + 0.35) ^ 2 + (z - 0.08) ^ 2) - 0.18
        local dShR = sqrt((x - 0.35) ^ 2 + (z - 0.08) ^ 2) - 0.18
        local dLoop = abs(sqrt(x * x + (z - 0.32) ^ 2) - 0.14) - 0.042
        local dB1 = sdSegment(x, z, -0.26, -0.38, -0.26, -0.58, 0.062)
        local dB2 = sdSegment(x, z, 0.00, -0.40, 0.00, -0.62, 0.066)
        local dB3 = sdSegment(x, z, 0.26, -0.38, 0.26, -0.58, 0.062)
        d = smin(d, dChan, 0.05)
        d = smin(d, dBody, 0.06)
        d = smin(d, dShL, 0.05)
        d = smin(d, dShR, 0.05)
        d = smin(d, dLoop, 0.03)
        d = min(d, dB1, dB2, dB3)
    else
        local dStem = sdSegment(x, z, 0, 0.84, 0, 0.48, 0.062)
        local dArmL = sdSegment(x, z, 0, 0.48, -0.38, 0.24, 0.050)
        local dArmR = sdSegment(x, z, 0, 0.48, 0.38, 0.24, 0.050)
        d = smin(d, dStem, 0.04)
        d = smin(d, dArmL, 0.04)
        d = smin(d, dArmR, 0.04)
        for _, sx in ipairs({ -0.38, 0.38 }) do
            local dMed = sqrt((x - sx) ^ 2 + (z - 0.04) ^ 2) - 0.175
            d = smin(d, dMed, 0.04)
            for _, dx in ipairs({ -0.11, 0.0, 0.11 }) do
                local lenZ = (dx == 0) and -0.48 or -0.38
                local dTas = sdSegment(x, z, sx + dx, -0.10, sx + dx, lenZ, 0.036)
                d = smin(d, dTas, 0.025)
            end
        end
    end
    return d
end

local function flowTime(x, z)
    local dist = sqrt(x * x + (z - 0.84) ^ 2)
    return clamp((dist - 0.12) / 1.56, 0.0, 1.0)
end

-- 3. 原石级斜置敞口雕刻石墨模 + 黄铜夹具 + 流动熔金型腔 + 抛物线金液流
function M.CreateMoldRig(parent, metalKey, prodKey)
    local root = (parent or Gfx.scene):CreateChild("ForgeMoldRig")
    local prod = prodKey or "bangle"
    local mKey = metalKey or "gold"
    local mDef = Species.METALS[mKey] or Species.METALS.gold
    local cMet = mDef.color or { 1.0, 0.76, 0.28 }

    local moldMat = makeStoneMat({
        scale = 7.5,
        bump = 0.24,
        rough = 0.78,
        metallic = 0.10,
        sparkle = 0.42,
        glowCol = { min(1.0, cMet[1] * 1.1), min(0.8, cMet[2] * 0.65), min(0.4, cMet[3] * 0.35) },
    })
    local moltenMat = makeMoltenMat(mKey, false)
    local streamMat = makeMoltenMat(mKey, true)
    local brassMat = Gfx.MatMetal({ 0.84, 0.68, 0.30 }, 0.26, { envI = 1.6 })
    local crucibleMat = makeStoneMat({ scale = 9.0, bump = 0.20, rough = 0.66, metallic = 0.18, sparkle = 0.28 })

    local moldNode = root:CreateChild("CarvedGraphiteMold")
    moldNode.position = Vector3(0, -0.34, 0.05)
    moldNode.rotation = Quaternion(-50, 0, 0)

    -- A. 高密度 54×54 雕刻顶面高度场 + 4 实体侧壁 + 底面
    local W, D = 2.04, 2.16
    local hw, hd = W * 0.5, D * 0.5
    local yTop, yBot = 0.20, -0.22
    local N = 64
    local bevel, lip = 0.09, 0.065

    local pts, cols, uvs, sds, fls = {}, {}, {}, {}, {}
    for ix = 0, N do
        pts[ix], cols[ix], uvs[ix], sds[ix], fls[ix] = {}, {}, {}, {}, {}
        local x = -hw + (ix / N) * W
        local ex = max(0.0, abs(x) - (hw - bevel)) / bevel
        for iz = 0, N do
            local z = -hd + (iz / N) * D
            local ez = max(0.0, abs(z) - (hd - bevel)) / bevel
            local edgeDrop = 0.068 * min(1.0, ex * ex + ez * ez)
            local sd = cavitySDF(x, z, prod)
            local c01 = clamp((lip - sd) / (lip * 2.0), 0.0, 1.0)
            local cav = c01 * c01 * (3.0 - 2.0 * c01)
            local fl = flowTime(x, z)
            local y = yTop - edgeDrop - 0.18 * cav
            local col
            if cav > 0.65 then
                col = Color(0.11, 0.11, 0.13, 1.0)
            elseif cav > 0.15 then
                col = Color(0.40, 0.41, 0.43, 1.0)
            else
                col = Color(0.29, 0.30, 0.32, 1.0)
            end
            pts[ix][iz] = Vector3(x, y, z)
            cols[ix][iz] = col
            uvs[ix][iz] = Vector2(cav, fl)
            sds[ix][iz] = sd
            fls[ix][iz] = fl
        end
    end

    local norms = {}
    local dxStep, dzStep = W / N, D / N
    for ix = 0, N do
        norms[ix] = {}
        local ix0, ix1 = max(0, ix - 1), min(N, ix + 1)
        local spanX = max(1e-4, (ix1 - ix0) * dxStep)
        for iz = 0, N do
            local iz0, iz1 = max(0, iz - 1), min(N, iz + 1)
            local spanZ = max(1e-4, (iz1 - iz0) * dzStep)
            local dhdx = (pts[ix1][iz].y - pts[ix0][iz].y) / spanX
            local dhdz = (pts[ix][iz1].y - pts[ix][iz0].y) / spanZ
            norms[ix][iz] = Vector3(norm(-dhdx, 1.0, -dhdz))
        end
    end

    local mCg = moldNode:CreateComponent("CustomGeometry")
    mCg:SetNumGeometries(1)
    mCg:BeginGeometry(0, TRIANGLE_LIST)

    for ix = 0, N - 1 do
        for iz = 0, N - 1 do
            emitTri(mCg,
                pts[ix][iz], norms[ix][iz],
                pts[ix + 1][iz], norms[ix + 1][iz],
                pts[ix][iz + 1], norms[ix][iz + 1],
                cols[ix][iz], uvs[ix][iz], cols[ix + 1][iz], uvs[ix + 1][iz], cols[ix][iz + 1], uvs[ix][iz + 1]
            )
            emitTri(mCg,
                pts[ix][iz + 1], norms[ix][iz + 1],
                pts[ix + 1][iz], norms[ix + 1][iz],
                pts[ix + 1][iz + 1], norms[ix + 1][iz + 1],
                cols[ix][iz + 1], uvs[ix][iz + 1], cols[ix + 1][iz], uvs[ix + 1][iz], cols[ix + 1][iz + 1], uvs[ix + 1][iz + 1]
            )
        end
    end

    -- 4 条侧壁逐格缝合至底面 + 封底
    local sideCol = Color(0.24, 0.25, 0.27, 1.0)
    local sideUv = Vector2(0, 0)
    local nFront, nBack, nLeft, nRight, nBot = Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, -1, 0)
    for ix = 0, N - 1 do
        local a0, a1 = pts[ix][0], pts[ix + 1][0]
        local b0, b1 = Vector3(a0.x, yBot, a0.z), Vector3(a1.x, yBot, a1.z)
        emitTri(mCg, a0, nFront, b0, nFront, a1, nFront, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)
        emitTri(mCg, a1, nFront, b0, nFront, b1, nFront, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)

        local c0, c1 = pts[ix][N], pts[ix + 1][N]
        local d0, d1 = Vector3(c0.x, yBot, c0.z), Vector3(c1.x, yBot, c1.z)
        emitTri(mCg, c0, nBack, c1, nBack, d0, nBack, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)
        emitTri(mCg, c1, nBack, d1, nBack, d0, nBack, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)
    end
    for iz = 0, N - 1 do
        local l0, l1 = pts[0][iz], pts[0][iz + 1]
        local lb0, lb1 = Vector3(l0.x, yBot, l0.z), Vector3(l1.x, yBot, l1.z)
        emitTri(mCg, l0, nLeft, l1, nLeft, lb0, nLeft, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)
        emitTri(mCg, l1, nLeft, lb1, nLeft, lb0, nLeft, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)

        local r0, r1 = pts[N][iz], pts[N][iz + 1]
        local rb0, rb1 = Vector3(r0.x, yBot, r0.z), Vector3(r1.x, yBot, r1.z)
        emitTri(mCg, r0, nRight, rb0, nRight, r1, nRight, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)
        emitTri(mCg, r1, nRight, rb0, nRight, rb1, nRight, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)
    end
    local bl, br, flc, fr = Vector3(-hw, yBot, hd), Vector3(hw, yBot, hd), Vector3(-hw, yBot, -hd), Vector3(hw, yBot, -hd)
    emitTri(mCg, flc, nBot, bl, nBot, fr, nBot, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)
    emitTri(mCg, fr, nBot, bl, nBot, br, nBot, sideCol, sideUv, sideCol, sideUv, sideCol, sideUv)

    mCg:Commit()
    mCg:SetMaterial(moldMat)

    -- B. 古法黄铜定位铆钉与左右锁扣
    local trimNode = moldNode:CreateChild("MoldBrassHardware")
    local tCg = trimNode:CreateComponent("CustomGeometry")
    tCg:SetNumGeometries(1)
    tCg:BeginGeometry(0, TRIANGLE_LIST)
    local rxOff, rzOff = hw - 0.16, hd - 0.16
    for _, px in ipairs({ -rxOff, rxOff }) do
        for _, pz in ipairs({ -rzOff, rzOff }) do
            appendLathe(tCg, {
                { 0.002, yTop - 0.01 },
                { 0.095, yTop - 0.01 },
                { 0.095, yTop + 0.045 },
                { 0.060, yTop + 0.068 },
                { 0.002, yTop + 0.072 },
            }, 14, px, 0, pz)
        end
    end
    local lugProf = {
        { 0.002, -0.22 },
        { 0.052, -0.22 },
        { 0.068, -0.19 },
        { 0.068, -0.12 },
        { 0.088, -0.10 },
        { 0.088,  0.10 },
        { 0.068,  0.12 },
        { 0.068,  0.19 },
        { 0.052,  0.22 },
        { 0.002,  0.22 },
    }
    appendLathe(tCg, lugProf, 14, -hw - 0.045, 0.02, 0.02, 90, 0, 0)
    appendLathe(tCg, lugProf, 14,  hw + 0.045, 0.02, 0.02, 90, 0, 0)
    tCg:Commit()
    tCg:SetMaterial(brassMat)

    -- C. 预缓存凹腔单元（用于沿流道实时注满熔金）
    local cavCells = {}
    for ix = 0, N - 1 do
        for iz = 0, N - 1 do
            local sdMid = 0.25 * (sds[ix][iz] + sds[ix + 1][iz] + sds[ix][iz + 1] + sds[ix + 1][iz + 1])
            if sdMid < 0.025 then
                local fMin = min(fls[ix][iz], fls[ix + 1][iz], fls[ix][iz + 1], fls[ix + 1][iz + 1])
                cavCells[#cavCells + 1] = {
                    p00 = pts[ix][iz], p10 = pts[ix + 1][iz], p01 = pts[ix][iz + 1], p11 = pts[ix + 1][iz + 1],
                    fl00 = fls[ix][iz], fl10 = fls[ix + 1][iz], fl01 = fls[ix][iz + 1], fl11 = fls[ix + 1][iz + 1],
                    sd00 = sds[ix][iz], sd10 = sds[ix + 1][iz], sd01 = sds[ix][iz + 1], sd11 = sds[ix + 1][iz + 1],
                    flow = fMin,
                }
            end
        end
    end

    local fillNode = moldNode:CreateChild("MoltenFill")
    local fillCg = fillNode:CreateComponent("CustomGeometry")
    fillCg:SetNumGeometries(1)
    fillNode:SetEnabled(false)

    -- D. 倾倒石墨坩埚 + 黄铜箍 + 内部发光熔金池（根据实际浇口世界位置精确校准）
    local basinPos = moldNode.position + (moldNode.rotation * Vector3(0, 0.14, 0.84))
    local crucNode = root:CreateChild("PourCrucible")
    crucNode.position = Vector3(basinPos.x + 0.84, basinPos.y + 0.66, basinPos.z - 0.10)
    crucNode.scale = Vector3(0.78, 0.78, 0.78)
    local crucCol = Color(0.28, 0.28, 0.30, 1.0)
    local crucUv = Vector2(0, 0)
    local cCg = crucNode:CreateComponent("CustomGeometry")
    cCg:SetNumGeometries(1)
    cCg:BeginGeometry(0, TRIANGLE_LIST)
    appendLathe(cCg, {
        { 0.002, -0.44 },
        { 0.34, -0.44 },
        { 0.41, -0.36 },
        { 0.57, 0.28 },
        { 0.61, 0.36 },
        { 0.46, 0.36 },
        { 0.36, -0.20 },
        { 0.002, -0.22 },
    }, 24, 0, 0, 0, 0, 0, 0, crucCol, crucUv)
    appendBevelBox(cCg, 0.24, 0.11, 0.18, 0.09, 0.08, -0.60, 0.31, 0, 0, 0, 12, crucCol, crucUv)
    cCg:Commit()
    cCg:SetMaterial(crucibleMat)

    local bandInPot = crucNode:CreateChild("CrucibleBrassBand")
    local bCg = bandInPot:CreateComponent("CustomGeometry")
    bCg:SetNumGeometries(1)
    bCg:BeginGeometry(0, TRIANGLE_LIST)
    appendLathe(bCg, { { 0.49, 0.02 }, { 0.53, 0.02 }, { 0.56, 0.13 }, { 0.52, 0.13 } }, 24, 0, 0, 0)
    bCg:Commit()
    bCg:SetMaterial(brassMat)

    local poolInPot = crucNode:CreateChild("CrucibleMolten")
    local pCg = poolInPot:CreateComponent("CustomGeometry")
    pCg:SetNumGeometries(1)
    pCg:BeginGeometry(0, TRIANGLE_LIST)
    appendLathe(pCg, { { 0.002, 0.14 }, { 0.45, 0.14 }, { 0.45, 0.17 }, { 0.002, 0.17 } }, 20, 0, 0, 0, 0, 0, 0, Color(1, 1, 1, 1), Vector2(0, 0))
    pCg:Commit()
    pCg:SetMaterial(moltenMat)

    -- E. 16 段二次贝塞尔抛物线熔金流柱
    local streamNode = root:CreateChild("PourStream")
    local stCg = streamNode:CreateComponent("CustomGeometry")
    stCg:SetNumGeometries(1)
    streamNode:SetEnabled(false)

    local baseCrucPos = Vector3(crucNode.position.x, crucNode.position.y, crucNode.position.z)
    local baseMoldPos = Vector3(moldNode.position.x, moldNode.position.y, moldNode.position.z)
    local h = {
        node = root,
        moldNode = moldNode,
        moldMat = moldMat,
        moltenMat = moltenMat,
        streamMat = streamMat,
        fillNode = fillNode,
        fillCg = fillCg,
        cavCells = cavCells,
        crucible = crucNode,
        streamNode = streamNode,
        streamCg = stCg,
        basinPos = basinPos,
        baseCrucPos = baseCrucPos,
        baseMoldPos = baseMoldPos,
        tilt = 0,
        lastFill = -1,
        fillProg = 0,
        cool = 0,
        lastTime = 0,
    }

    function h:GetFunnelPos()
        return Vector3(self.basinPos.x, self.basinPos.y + 0.02, self.basinPos.z)
    end

    function h:GetSpoutPos()
        local lp = self.crucible.rotation * Vector3(-0.76 * 0.78, 0.30 * 0.78, 0)
        return self.crucible.position + lp
    end

    function h:SetTilt(t)
        self.tilt = clamp(t or 0, 0, 1)
        self.crucible.rotation = Quaternion(0, 0, 52.0 * self.tilt)
    end

    function h:SetPouring(on, pulse)
        if not self.streamNode then return end
        if not on then
            self.streamNode:SetEnabled(false)
            return
        end
        self.streamNode:SetEnabled(true)
        local p0 = self:GetSpoutPos()
        local p2 = Vector3(self.basinPos.x, self.basinPos.y - 0.05, self.basinPos.z)
        local p1 = Vector3(self.basinPos.x + (p0.x - self.basinPos.x) * 0.25, p0.y - 0.03, (p0.z + p2.z) * 0.5)

        local segs = 16
        local ptsArc, rads, uvsArc = {}, {}, {}
        local ph = pulse or 0
        for s = 0, segs do
            local t = s / segs
            local omt = 1.0 - t
            local p = p0 * (omt * omt) + p1 * (2.0 * omt * t) + p2 * (t * t)
            ptsArc[s] = p
            rads[s] = (0.052 - 0.020 * t) * (1.0 + 0.07 * sin(ph - s * 0.75))
            uvsArc[s] = Vector2(0.5, t)
        end

        self.streamCg:BeginGeometry(0, TRIANGLE_LIST)
        local nS = 10
        local rings, norms = {}, {}
        for s = 0, segs do
            local pa = ptsArc[max(0, s - 1)]
            local pb = ptsArc[min(segs, s + 1)]
            local tang = (pb - pa):Normalized()
            local ref = abs(tang.y) < 0.9 and Vector3(0, 1, 0) or Vector3(1, 0, 0)
            local uAx = tang:CrossProduct(ref):Normalized()
            local vAx = tang:CrossProduct(uAx):Normalized()
            rings[s], norms[s] = {}, {}
            for k = 0, nS do
                local a = (k / nS) * PI * 2
                local n = (uAx * cos(a) + vAx * sin(a)):Normalized()
                rings[s][k] = ptsArc[s] + n * rads[s]
                norms[s][k] = n
            end
        end
        local col = Color(1, 1, 1, 1)
        for s = 0, segs - 1 do
            for k = 0, nS - 1 do
                emitTri(self.streamCg,
                    rings[s][k], norms[s][k], rings[s + 1][k], norms[s + 1][k], rings[s][k + 1], norms[s][k + 1],
                    col, uvsArc[s], col, uvsArc[s + 1], col, uvsArc[s]
                )
                emitTri(self.streamCg,
                    rings[s][k + 1], norms[s][k + 1], rings[s + 1][k], norms[s + 1][k], rings[s + 1][k + 1], norms[s + 1][k + 1],
                    col, uvsArc[s], col, uvsArc[s + 1], col, uvsArc[s + 1]
                )
            end
        end
        self.streamCg:Commit()
        self.streamCg:SetMaterial(self.streamMat)
    end

    function h:SetFill(t)
        t = clamp(t or 0, 0, 1)
        self.fillProg = t
        local heatGlow = (1.0 - self.cool) * 1.15
        self.moldMat:SetShaderParameter("u_heat", Variant(Vector4(t, heatGlow, 0, 0)))
        self.moltenMat:SetShaderParameter("u_molten", Variant(Vector4(t, self.lastTime, 1.0 - self.cool * 0.78, 0.0)))

        if t <= 0.01 then
            self.fillNode:SetEnabled(false)
            self.lastFill = 0
            return
        end
        if abs(t - self.lastFill) < 0.012 and self.lastFill > 0 then
            return
        end
        self.lastFill = t
        self.fillNode:SetEnabled(true)

        local yBase = 0.055 + 0.125 * t
        local up = Vector3(0, 1, 0)
        local col = Color(1, 1, 1, 1)
        local function cornerY(fl, sd)
            local front = clamp((fl - (t - 0.045)) / 0.085, 0.0, 1.0)
            local edge = max(0.0, sd / 0.025)
            return yBase - 0.165 * (front * front) - 0.045 * min(1.0, edge * edge)
        end
        self.fillCg:BeginGeometry(0, TRIANGLE_LIST)
        local count = 0
        for _, cell in ipairs(self.cavCells) do
            if cell.flow <= t + 0.045 then
                local q00 = Vector3(cell.p00.x, cornerY(cell.fl00, cell.sd00), cell.p00.z)
                local q10 = Vector3(cell.p10.x, cornerY(cell.fl10, cell.sd10), cell.p10.z)
                local q01 = Vector3(cell.p01.x, cornerY(cell.fl01, cell.sd01), cell.p01.z)
                local q11 = Vector3(cell.p11.x, cornerY(cell.fl11, cell.sd11), cell.p11.z)
                local u00 = Vector2(1.0, cell.fl00)
                local u10 = Vector2(1.0, cell.fl10)
                local u01 = Vector2(1.0, cell.fl01)
                local u11 = Vector2(1.0, cell.fl11)
                emitTri(self.fillCg, q00, up, q10, up, q01, up, col, u00, col, u10, col, u01)
                emitTri(self.fillCg, q01, up, q10, up, q11, up, col, u01, col, u10, col, u11)
                count = count + 1
            end
        end
        self.fillCg:Commit()
        self.fillCg:SetMaterial(self.moltenMat)
        if count == 0 then self.fillNode:SetEnabled(false) end
    end

    function h:UpdateAnim(tm)
        self.lastTime = tm or self.lastTime
        local heatVal = 1.0 - self.cool * 0.78
        self.moltenMat:SetShaderParameter("u_molten", Variant(Vector4(self.fillProg, self.lastTime, heatVal, 0.0)))
        self.streamMat:SetShaderParameter("u_molten", Variant(Vector4(self.fillProg, self.lastTime, heatVal, 1.0)))
    end

    function h:SetCool(k)
        self.cool = clamp(k or 0, 0, 1)
        local heatGlow = (1.0 - self.cool) * 1.15
        self.moldMat:SetShaderParameter("u_heat", Variant(Vector4(self.fillProg, heatGlow, 0, 0)))
        self:UpdateAnim(self.lastTime)
    end

    function h:SetDemold(t)
        t = clamp(t or 0, 0, 1)
        self.moldNode.position = Vector3(self.baseMoldPos.x, self.baseMoldPos.y - 1.55 * t, self.baseMoldPos.z + 1.10 * t)
        self.moldNode.rotation = Quaternion(-50 - 30 * t, 0, 0)
        self.crucible.position = Vector3(self.baseCrucPos.x, self.baseCrucPos.y + 1.9 * t, self.baseCrucPos.z)
        if t > 0.05 then self.streamNode:SetEnabled(false) end
    end
    h.SetSplit = h.SetDemold

    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end

    return h
end

local function appendRoughBoulder(cg, rx, ry, rz, segU, segV, seed, cx, cy, cz, col, uv)
    local off = Vector3(cx or 0, cy or 0, cz or 0)
    local sd = seed or 17
    local function disp(nx, ny, nz)
        local b = 0.14 * sin(nx * 5.2 + sd * 0.7) * cos(ny * 4.8 - sd * 0.4)
                + 0.09 * sin(nz * 7.1 + nx * 3.9 + sd * 1.3)
                + 0.06 * cos(ny * 8.6 - nz * 6.3 + sd * 0.9)
        return 1.0 + b
    end
    local pts, nrms = {}, {}
    for iv = 0, segV do
        pts[iv], nrms[iv] = {}, {}
        local v = iv / segV
        local phi = v * PI
        local sp, cp = sin(phi), cos(phi)
        for iu = 0, segU do
            local u = iu / segU
            local th = u * PI * 2
            local nx, ny, nz = sp * cos(th), cp, sp * sin(th)
            local d = disp(nx, ny, nz)
            pts[iv][iu] = off + Vector3(nx * rx * d, ny * ry * d, nz * rz * d)
            local ux, uy, uz = norm(nx / max(0.05, rx), ny / max(0.05, ry), nz / max(0.05, rz))
            nrms[iv][iu] = Vector3(ux, uy, uz)
        end
    end
    for iv = 0, segV - 1 do
        for iu = 0, segU - 1 do
            local p00, p10 = pts[iv][iu], pts[iv][iu + 1]
            local p01, p11 = pts[iv + 1][iu], pts[iv + 1][iu + 1]
            local n00, n10 = nrms[iv][iu], nrms[iv][iu + 1]
            local n01, n11 = nrms[iv + 1][iu], nrms[iv + 1][iu + 1]
            if iv > 0 then
                emitTri(cg, p00, n00, p10, n10, p01, n01, col, uv, col, uv, col, uv)
            end
            if iv < segV - 1 then
                emitTri(cg, p01, n01, p10, n10, p11, n11, col, uv, col, uv, col, uv)
            end
        end
    end
end

-- 4. 坊市精炼金铺 / 工坊合金 3D 验纯炉台（雕刻石炉座 + 石墨坩埚 + 流动熔池 + 浮动矿渣 + 悬停待炼原矿 + 凉锭石台）
function M.CreateRefineryRig(parent, metalKey)
    local root = (parent or Gfx.scene):CreateChild("RefineryRig")
    local mKey = metalKey or "gold"
    local mDef = Species.METALS[mKey] or Species.METALS.gold
    local cMet = mDef.color or { 1.0, 0.76, 0.28 }

    local furnaceX, furnaceZ = -0.34, 0.0
    local slabX, slabZ = 0.88, -0.10

    local hearthMat = makeStoneMat({ scale = 7.2, bump = 0.22, rough = 0.82, metallic = 0.08, sparkle = 0.34 })
    local crucMat = makeStoneMat({ scale = 8.8, bump = 0.22, rough = 0.68, metallic = 0.16, sparkle = 0.32, glowCol = { 1.0, 0.42, 0.06 } })
    local brassMat = Gfx.MatMetal({ 0.84, 0.68, 0.30 }, 0.26, { envI = 1.6 })
    local moltenMat = makeMoltenMat(mKey, false)
    local emberMat = makeMoltenMat("gold", false)
    emberMat:SetShaderParameter("u_base_color", Variant(Vector4(1.0, 0.42, 0.08, 1.0)))
    emberMat:SetShaderParameter("u_molten", Variant(Vector4(1.0, 0.0, 0.45, 0.0)))

    local ingotMat = Gfx.MatMetal(cMet, 0.12, { envI = 2.1 })
    local oreRockMat = makeStoneMat({ scale = 11.0, bump = 0.28, rough = 0.86, metallic = 0.05, sparkle = 0.38 })
    local oreCoreMat = Gfx.MatMetal(cMet, 0.18, { envI = 2.0 })

    -- A. 深石炉座与右置凉锭石台
    local baseNode = root:CreateChild("AssayHearthBase")
    local hCg = baseNode:CreateComponent("CustomGeometry")
    hCg:SetNumGeometries(1)
    hCg:BeginGeometry(0, TRIANGLE_LIST)
    local stoneCol = Color(0.26, 0.26, 0.28, 1.0)
    local uv0 = Vector2(0, 0)
    appendLathe(hCg, {
        { 0.002, -0.84 },
        { 0.84,  -0.84 },
        { 0.80,  -0.70 },
        { 0.68,  -0.64 },
        { 0.56,  -0.64 },
        { 0.52,  -0.70 },
        { 0.002, -0.70 },
    }, 24, furnaceX, 0, furnaceZ, 0, 0, 0, stoneCol, uv0)
    appendBevelBox(hCg, 0.44, 0.40, 0.48, 0.44, 0.16, slabX, -0.76, slabZ, 0, -14, 0, stoneCol, uv0)
    hCg:Commit()
    hCg:SetMaterial(hearthMat)

    -- 炉膛炭火圈
    local emberNode = root:CreateChild("HearthEmbers")
    local eCg = emberNode:CreateComponent("CustomGeometry")
    eCg:SetNumGeometries(1)
    eCg:BeginGeometry(0, TRIANGLE_LIST)
    appendLathe(eCg, {
        { 0.002, -0.69 },
        { 0.55,  -0.69 },
        { 0.55,  -0.67 },
        { 0.002, -0.67 },
    }, 20, furnaceX, 0, furnaceZ, 0, 0, 0, Color(1, 1, 1, 1), Vector2(0, 0.8))
    eCg:Commit()
    eCg:SetMaterial(emberMat)

    -- B. 石墨验纯坩埚 + 黄铜箍与双耳
    local crucNode = root:CreateChild("RefineryCrucible")
    crucNode.position = Vector3(furnaceX, -0.18, furnaceZ)
    local crucCol = Color(0.28, 0.28, 0.30, 1.0)
    local cCg = crucNode:CreateComponent("CustomGeometry")
    cCg:SetNumGeometries(1)
    cCg:BeginGeometry(0, TRIANGLE_LIST)
    appendLathe(cCg, {
        { 0.002, -0.50 },
        { 0.38,  -0.50 },
        { 0.46,  -0.40 },
        { 0.64,   0.32 },
        { 0.68,   0.40 },
        { 0.52,   0.40 },
        { 0.40,  -0.24 },
        { 0.002, -0.26 },
    }, 28, 0, 0, 0, 0, 0, 0, crucCol, uv0)
    cCg:Commit()
    cCg:SetMaterial(crucMat)

    local trimNode = crucNode:CreateChild("RefineryBrassTrim")
    local tCg = trimNode:CreateComponent("CustomGeometry")
    tCg:SetNumGeometries(1)
    tCg:BeginGeometry(0, TRIANGLE_LIST)
    appendLathe(tCg, { { 0.54, 0.02 }, { 0.59, 0.02 }, { 0.62, 0.14 }, { 0.57, 0.14 } }, 28, 0, 0, 0)
    local handleProf = {
        { 0.002, -0.12 },
        { 0.048, -0.12 },
        { 0.068, -0.07 },
        { 0.068,  0.07 },
        { 0.048,  0.12 },
        { 0.002,  0.12 },
    }
    appendLathe(tCg, handleProf, 12, -0.60, 0.08, 0, 90, 0, 0)
    appendLathe(tCg, handleProf, 12,  0.60, 0.08, 0, 90, 0, 0)
    tCg:Commit()
    tCg:SetMaterial(brassMat)

    -- C. 坩埚内对流熔金池
    local poolNode = crucNode:CreateChild("RefineryMoltenPool")
    local pCg = poolNode:CreateComponent("CustomGeometry")
    pCg:SetNumGeometries(1)
    pCg:BeginGeometry(0, TRIANGLE_LIST)
    appendLathe(pCg, {
        { 0.002, 0.14 },
        { 0.50,  0.14 },
        { 0.50,  0.18 },
        { 0.002, 0.18 },
    }, 24, 0, 0, 0, 0, 0, 0, Color(1, 1, 1, 1), Vector2(1, 0.5))
    pCg:Commit()
    pCg:SetMaterial(moltenMat)

    -- D. 浮动黑灰矿渣（高纯烧尽，贫矿残留较多）
    local slagNode = crucNode:CreateChild("RefinerySlag")
    slagNode.position = Vector3(0, 0.19, 0)
    local sCg = slagNode:CreateComponent("CustomGeometry")
    sCg:SetNumGeometries(1)
    sCg:BeginGeometry(0, TRIANGLE_LIST)
    appendRoughBoulder(sCg, 0.16, 0.045, 0.12, 10, 7, 11, -0.18, 0, 0.08, stoneCol, uv0)
    appendRoughBoulder(sCg, 0.14, 0.042, 0.13, 10, 7, 29, 0.16, 0.008, -0.10, stoneCol, uv0)
    appendRoughBoulder(sCg, 0.11, 0.038, 0.10, 10, 7, 47, 0.02, 0, 0.21, stoneCol, uv0)
    sCg:Commit()
    sCg:SetMaterial(oreRockMat)
    slagNode:SetEnabled(false)

    -- E. 悬停待投炉原矿块（有机凹凸围岩母石 + 4处自然裸露金属矿脉）
    local oreBaseY = 0.66
    local oreNode = root:CreateChild("PendingOreLump")
    oreNode.position = Vector3(furnaceX, oreBaseY, furnaceZ)
    oreNode.rotation = Quaternion(12, -20, 6)
    local orCg = oreNode:CreateComponent("CustomGeometry")
    orCg:SetNumGeometries(1)
    orCg:BeginGeometry(0, TRIANGLE_LIST)
    appendRoughBoulder(orCg, 0.29, 0.24, 0.27, 16, 12, 19, 0, 0, 0, stoneCol, uv0)
    orCg:Commit()
    orCg:SetMaterial(oreRockMat)

    local oreCore = oreNode:CreateChild("PendingOreMetalCore")
    local ocCg = oreCore:CreateComponent("CustomGeometry")
    ocCg:SetNumGeometries(1)
    ocCg:BeginGeometry(0, TRIANGLE_LIST)
    local whiteCol = Color(1, 1, 1, 1)
    appendRoughBoulder(ocCg, 0.13, 0.12, 0.12, 12, 9, 31,  0.10,  0.09, -0.15, whiteCol, uv0)
    appendRoughBoulder(ocCg, 0.10, 0.09, 0.10, 12, 9, 53, -0.13,  0.04, -0.13, whiteCol, uv0)
    appendRoughBoulder(ocCg, 0.11, 0.08, 0.10, 12, 9, 71,  0.03, -0.09, -0.16, whiteCol, uv0)
    appendRoughBoulder(ocCg, 0.10, 0.09, 0.09, 12, 9, 89,  0.15, -0.04,  0.06, whiteCol, uv0)
    ocCg:Commit()
    ocCg:SetMaterial(oreCoreMat)

    -- F. 凉锭台最多 3 枚出炉金银锭
    local ingots = {}
    local ingotOffsets = {
        { -0.16, -0.60, -0.04, -14 },
        {  0.14, -0.60, -0.06, -22 },
        { -0.02, -0.45,  0.02,  -6 },
    }
    for i = 1, 3 do
        local io = ingotOffsets[i]
        local inNode = root:CreateChild("CastIngot_" .. i)
        inNode.position = Vector3(slabX + io[1], io[2], slabZ + io[3])
        inNode.rotation = Quaternion(0, io[4], 0)
        local iCg = inNode:CreateComponent("CustomGeometry")
        iCg:SetNumGeometries(1)
        iCg:BeginGeometry(0, TRIANGLE_LIST)
        appendBevelBox(iCg, 0.11, 0.24, 0.15, 0.30, 0.14, 0, 0, 0)
        iCg:Commit()
        iCg:SetMaterial(ingotMat)
        inNode:SetEnabled(false)
        ingots[i] = inNode
    end

    local h = {
        node = root,
        crucNode = crucNode,
        crucMat = crucMat,
        moltenMat = moltenMat,
        emberMat = emberMat,
        ingotMat = ingotMat,
        oreNode = oreNode,
        oreCoreMat = oreCoreMat,
        slagNode = slagNode,
        ingots = ingots,
        metal = mKey,
        heat = 0.28,
        slagT = 0.0,
        lastTime = 0,
        oreBaseY = oreBaseY,
        furnaceX = furnaceX,
        furnaceZ = furnaceZ,
    }

    function h:SetMetal(mk)
        self.metal = mk or "gold"
        local md = Species.METALS[self.metal] or Species.METALS.gold
        local c = md.color or { 1.0, 0.76, 0.28 }
        self.ingotMat:SetShaderParameter("u_metal_color", Variant(Vector4(c[1], c[2], c[3], 1.0)))
        self.moltenMat:SetShaderParameter("u_base_color", Variant(Vector4(c[1], c[2], c[3], 1.0)))
    end

    function h:SetOrePreview(visible, oreType, shapeId)
        local show = visible and true or false
        self.oreNode:SetEnabled(show)
        if not show then return end
        local ot = (oreType == "silver") and "silver" or "gold"
        local md = Species.METALS[ot] or Species.METALS.gold
        local c = md.color or { 1.0, 0.78, 0.32 }
        self.oreCoreMat:SetShaderParameter("u_metal_color", Variant(Vector4(c[1], c[2], c[3], 1.0)))
        local sc = (shapeId == "s2x2") and 1.15 or 0.76
        self.oreNode.scale = Vector3(sc, sc, sc)
        self.oreNode.position = Vector3(self.furnaceX, self.oreBaseY, self.furnaceZ)
        self.oreNode.rotation = Quaternion(12, -20, 6)
    end

    function h:SetDropProgress(t)
        t = clamp(t or 0, 0, 1)
        if t >= 0.99 then
            self.oreNode:SetEnabled(false)
            return
        end
        self.oreNode:SetEnabled(true)
        local ease = t * t
        local curY = self.oreBaseY + (-0.06 - self.oreBaseY) * ease
        self.oreNode.position = Vector3(self.furnaceX, curY, self.furnaceZ)
        self.oreNode.rotation = Quaternion(ease * 120, ease * 180, 0)
    end

    function h:SetSlag(t)
        self.slagT = clamp(t or 0, 0, 1)
        if self.slagT <= 0.04 then
            self.slagNode:SetEnabled(false)
            return
        end
        self.slagNode:SetEnabled(true)
        local sc = 0.35 + 0.65 * self.slagT
        self.slagNode.scale = Vector3(sc, sc, sc)
    end

    function h:SetHeat(t)
        self.heat = clamp(t or 0, 0, 1)
        self.crucMat:SetShaderParameter("u_heat", Variant(Vector4(0.85, self.heat * 0.95, 0, 0)))
        self.emberMat:SetShaderParameter("u_molten", Variant(Vector4(1.0, self.lastTime, 0.25 + self.heat * 0.75, 0.0)))
        self:UpdateAnim(self.lastTime)
    end

    function h:SetIngotVisible(vis, sc, count)
        local show = vis and true or false
        local n = max(1, min(3, floor(tonumber(count) or 1)))
        sc = tonumber(sc) or 1.0
        for i = 1, 3 do
            local node = self.ingots[i]
            if node then
                node:SetEnabled(show and i <= n)
                if show and i <= n then
                    node.scale = Vector3(sc, sc, sc)
                end
            end
        end
    end

    function h:UpdateAnim(tm)
        self.lastTime = tm or self.lastTime
        self.moltenMat:SetShaderParameter("u_molten", Variant(Vector4(0.85, self.lastTime, 0.35 + self.heat * 0.65, 0.0)))
        self.emberMat:SetShaderParameter("u_molten", Variant(Vector4(1.0, self.lastTime * 0.6, 0.25 + self.heat * 0.75, 0.0)))
        if self.slagNode and self.slagNode:IsEnabled() and self.heat > 0.60 then
            self.slagNode.rotation = Quaternion(0, self.lastTime * 14, 0)
        end
    end

    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end

    h:SetHeat(0.28)
    return h
end

-- 5. 备料台 1..3 枚冷铸金银锭堆（底面贴合 y=0，冷金属真色）
function M.CreateIngotStack(parent, metalKey, count)
    local mKey = metalKey or "gold"
    local mDef = Species.METALS[mKey] or Species.METALS.gold
    local n = max(1, min(3, floor(tonumber(count) or 1)))
    local root = (parent or Gfx.scene):CreateChild("IngotStack_" .. mKey)
    local mat = Gfx.MatMetal(mDef.color, 0.14, { envI = 2.05 })
    mat:SetShaderParameter("u_forge", Variant(Vector4(0.0, 0.0, 0.0, 0.0)))
    local cg = root:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)

    local bh = 0.24
    local slots
    if n == 1 then
        slots = { { 0.0, bh * 0.5, 0.0, -18 } }
    elseif n == 2 then
        slots = {
            { -0.34, bh * 0.5,  0.04, -12 },
            {  0.34, bh * 0.5, -0.04,  14 },
        }
    else
        slots = {
            { -0.34, bh * 0.5,  0.04, -8 },
            {  0.34, bh * 0.5, -0.04,  8 },
            {  0.00, bh * 1.5,  0.00, -14 },
        }
    end
    for _, sl in ipairs(slots) do
        appendBevelBox(cg, 0.21, 0.50, 0.30, 0.64, bh, sl[1], sl[2], sl[3], 0, sl[4], 0)
    end
    cg:Commit()
    cg:SetMaterial(mat)

    local h = { node = root, mat = mat }
    function h:SetHeat(ht)
        self.mat:SetShaderParameter("u_forge", Variant(Vector4(clamp(ht or 0, 0, 1.2), 0.0, 0.0, 0.0)))
    end
    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end
    return h
end

-- 6. 钢制手镯/戒圈芯棒（垂直放置绕制手镯 / 水平前倾绕制戒指）
function M.CreateMandrel(parent, opts)
    opts = opts or {}
    local vertical = (opts.vertical == true)
    local root = (parent or Gfx.scene):CreateChild("SteelMandrel")
    local mat = makeStoneMat({ scale = 12.0, bump = 0.06, rough = 0.32, metallic = 0.85, sparkle = 0.14 })
    local cg = root:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local col = Color(0.56, 0.58, 0.62, 1.0)
    local uv = Vector2(0, 0)
    if vertical then
        appendLathe(cg, {
            { 0.002, -0.78 },
            { 0.88,  -0.78 },
            { 0.80,  -0.52 },
            { 0.66,   0.00 },
            { 0.56,   0.68 },
            { 0.50,   0.82 },
            { 0.002,  0.84 },
        }, 28, 0, 0, 0, 0, 0, 0, col, uv)
    else
        appendLathe(cg, {
            { 0.002, -0.78 },
            { 0.84,  -0.78 },
            { 0.74,  -0.38 },
            { 0.64,   0.00 },
            { 0.54,   0.72 },
            { 0.46,   0.88 },
            { 0.002,  0.90 },
        }, 28, 0, 0, 0, 90, 0, 0, col, uv)
    end
    cg:Commit()
    cg:SetMaterial(mat)

    local h = { node = root, mat = mat }
    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end
    return h
end

-- 7. 宝石匠精密微型焊枪（平时隐藏，退火/点焊瞬间现身喷射青金蓝焰）
function M.CreateTorch(parent)
    local root = (parent or Gfx.scene):CreateChild("JewelerTorch")
    local brassMat = Gfx.MatMetal({ 0.84, 0.68, 0.30 }, 0.24, { envI = 1.7 })
    local gripMat = Gfx.MatPBR({ 0.24, 0.14, 0.09 }, 0.62, 0.0)
    local flameMat = Gfx.MatPBR({ 0.38, 0.86, 1.0 }, 0.2, 0.0)
    flameMat:SetShaderParameter("MatEmissiveColor", Variant(Color(0.55, 1.35, 1.85)))

    local bodyNode = root:CreateChild("TorchBody")
    local bcg = bodyNode:CreateComponent("CustomGeometry")
    bcg:SetNumGeometries(1)
    bcg:BeginGeometry(0, TRIANGLE_LIST)
    appendTubeSegment(bcg, Vector3(0.45, 0.20, -0.25), Vector3(0.88, 0.42, -0.46), 0.042, 0.058, 12)
    bcg:Commit()
    bcg:SetMaterial(gripMat)

    local nozNode = root:CreateChild("TorchNozzle")
    local ncg = nozNode:CreateComponent("CustomGeometry")
    ncg:SetNumGeometries(1)
    ncg:BeginGeometry(0, TRIANGLE_LIST)
    appendTubeSegment(ncg, Vector3(0.14, 0.06, -0.08), Vector3(0.45, 0.20, -0.25), 0.022, 0.036, 12)
    ncg:Commit()
    ncg:SetMaterial(brassMat)

    local flameNode = root:CreateChild("TorchFlame")
    local fcg = flameNode:CreateComponent("CustomGeometry")
    fcg:SetNumGeometries(1)
    fcg:BeginGeometry(0, TRIANGLE_LIST)
    appendTubeSegment(fcg, Vector3(0.0, 0.0, 0.0), Vector3(0.14, 0.06, -0.08), 0.004, 0.034, 10)
    fcg:Commit()
    fcg:SetMaterial(flameMat)

    root:SetDeepEnabled(false)
    local h = { node = root, timer = 0.0 }
    function h:Burst(worldPos, dur)
        if not self.node then return end
        self.node.position = worldPos or Vector3(0, 0, -0.1)
        self.timer = dur or 0.35
        self.node:SetDeepEnabled(true)
    end
    function h:Update(dt)
        if not self.node or self.timer <= 0 then return end
        self.timer = self.timer - dt
        if self.timer <= 0 then
            self.node:SetDeepEnabled(false)
        end
    end
    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end
    return h
end

-- 8. 备料阶段迷你石墨阴模预览块（旁置金银锭旁，不直接提前展示成品）
function M.CreateMoldPreviewSlab(parent, prodKey, unlocked)
    local root = (parent or Gfx.scene):CreateChild("MoldPreview_" .. (prodKey or "band"))
    local prod = prodKey or "bangle"
    local mat = makeStoneMat({
        scale = 8.5,
        bump = 0.22,
        rough = unlocked and 0.72 or 0.86,
        metallic = unlocked and 0.16 or 0.08,
        sparkle = unlocked and 0.45 or 0.18,
    })
    local W, D, N = 1.24, 1.32, 36
    local hw, hd = W * 0.5, D * 0.5
    local yTop, yBot = 0.22, 0.0
    local pts, cols, uvs = {}, {}, {}
    local colRim = unlocked and Color(0.36, 0.35, 0.32, 1.0) or Color(0.24, 0.24, 0.26, 1.0)
    local colCav = Color(0.11, 0.11, 0.13, 1.0)
    for ix = 0, N do
        pts[ix], cols[ix], uvs[ix] = {}, {}, {}
        local x = -hw + (ix / N) * W
        for iz = 0, N do
            local z = -hd + (iz / N) * D
            local sd = cavitySDF(x * 1.48, z * 1.48, prod)
            local c01 = clamp((0.08 - sd) / 0.16, 0.0, 1.0)
            local cav = c01 * c01 * (3.0 - 2.0 * c01)
            pts[ix][iz] = Vector3(x, yTop - 0.12 * cav, z)
            cols[ix][iz] = (cav > 0.45) and colCav or colRim
            uvs[ix][iz] = Vector2(cav, 0)
        end
    end
    local cg = root:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local nUp = Vector3(0, 1, 0)
    for ix = 0, N - 1 do
        for iz = 0, N - 1 do
            emitTri(cg, pts[ix][iz], nUp, pts[ix + 1][iz], nUp, pts[ix][iz + 1], nUp, cols[ix][iz], uvs[ix][iz], cols[ix + 1][iz], uvs[ix + 1][iz], cols[ix][iz + 1], uvs[ix][iz + 1])
            emitTri(cg, pts[ix][iz + 1], nUp, pts[ix + 1][iz], nUp, pts[ix + 1][iz + 1], nUp, cols[ix][iz + 1], uvs[ix][iz + 1], cols[ix + 1][iz], uvs[ix + 1][iz], cols[ix + 1][iz + 1], uvs[ix + 1][iz + 1])
        end
    end
    local sideUv = Vector2(0, 0)
    local nF, nB, nL, nR = Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)
    for i = 0, N - 1 do
        local a0, a1 = pts[i][0], pts[i + 1][0]
        emitTri(cg, a0, nF, Vector3(a0.x, yBot, a0.z), nF, a1, nF, colRim, sideUv, colRim, sideUv, colRim, sideUv)
        emitTri(cg, a1, nF, Vector3(a0.x, yBot, a0.z), nF, Vector3(a1.x, yBot, a1.z), nF, colRim, sideUv, colRim, sideUv, colRim, sideUv)
        local c0, c1 = pts[i][N], pts[i + 1][N]
        emitTri(cg, c0, nB, c1, nB, Vector3(c0.x, yBot, c0.z), nB, colRim, sideUv, colRim, sideUv, colRim, sideUv)
        emitTri(cg, c1, nB, Vector3(c1.x, yBot, c1.z), nB, Vector3(c0.x, yBot, c0.z), nB, colRim, sideUv, colRim, sideUv, colRim, sideUv)
        local l0, l1 = pts[0][i], pts[0][i + 1]
        emitTri(cg, l0, nL, l1, nL, Vector3(l0.x, yBot, l0.z), nL, colRim, sideUv, colRim, sideUv, colRim, sideUv)
        emitTri(cg, l1, nL, Vector3(l1.x, yBot, l1.z), nL, Vector3(l0.x, yBot, l0.z), nL, colRim, sideUv, colRim, sideUv, colRim, sideUv)
        local r0, r1 = pts[N][i], pts[N][i + 1]
        emitTri(cg, r0, nR, Vector3(r0.x, yBot, r0.z), nR, r1, nR, colRim, sideUv, colRim, sideUv, colRim, sideUv)
        emitTri(cg, r1, nR, Vector3(r0.x, yBot, r0.z), nR, Vector3(r1.x, yBot, r1.z), nR, colRim, sideUv, colRim, sideUv, colRim, sideUv)
    end
    cg:Commit()
    cg:SetMaterial(mat)

    local h = { node = root, mat = mat }
    function h:Destroy()
        if self.node then self.node:Remove(); self.node = nil end
    end
    return h
end

return M
