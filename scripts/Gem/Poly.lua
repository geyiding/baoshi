-- 凸多面体：一颗宝石 = 若干平面围成的凸体（半空间交集）
-- 同一组平面同时驱动网格（CustomGeometry）、着色器（平面贴图）、判定（体积/克拉）

local M = {}

local sqrt, atan, abs, min, max = math.sqrt, math.atan, math.abs, math.min, math.max
local EPS = 1e-6

-- ---------------------------------------------------------------------------
-- 纯 Lua 向量与 4x4 仿射矩阵数学
-- ---------------------------------------------------------------------------
function M.V3(x, y, z)
    return { x = x or 0.0, y = y or 0.0, z = z or 0.0 }
end

function M.Clone3(v)
    return { x = v.x, y = v.y, z = v.z }
end

function M.Add3(a, b)
    return { x = a.x + b.x, y = a.y + b.y, z = a.z + b.z }
end

function M.Sub3(a, b)
    return { x = a.x - b.x, y = a.y - b.y, z = a.z - b.z }
end

function M.Scale3(v, s)
    return { x = v.x * s, y = v.y * s, z = v.z * s }
end

function M.Dot3(a, b)
    return a.x * b.x + a.y * b.y + a.z * b.z
end

function M.Cross3(a, b)
    return {
        x = a.y * b.z - a.z * b.y,
        y = a.z * b.x - a.x * b.z,
        z = a.x * b.y - a.y * b.x,
    }
end

function M.LenSq3(v)
    return v.x * v.x + v.y * v.y + v.z * v.z
end

function M.Len3(v)
    return sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
end

function M.Norm3(v)
    local l = sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
    if l < 1e-12 then return { x = 0.0, y = 0.0, z = 0.0 } end
    local inv = 1.0 / l
    return { x = v.x * inv, y = v.y * inv, z = v.z * inv }
end

function M.DistSq3(a, b)
    local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
    return dx * dx + dy * dy + dz * dz
end

function M.Lerp3(a, b, t)
    return {
        x = a.x + (b.x - a.x) * t,
        y = a.y + (b.y - a.y) * t,
        z = a.z + (b.z - a.z) * t,
    }
end

-- 列主序 4x4 矩阵（16 元数组，1-based）
function M.MatIdentity()
    return {
        1, 0, 0, 0,
        0, 1, 0, 0,
        0, 0, 1, 0,
        0, 0, 0, 1,
    }
end

function M.MatTranslation(tx, ty, tz)
    return {
        1, 0, 0, 0,
        0, 1, 0, 0,
        0, 0, 1, 0,
        tx, ty, tz, 1,
    }
end

function M.MatScale(sx, sy, sz)
    return {
        sx, 0, 0, 0,
        0, sy, 0, 0,
        0, 0, sz, 0,
        0, 0, 0, 1,
    }
end

function M.MatBasis(u, n, v)
    return {
        u.x, u.y, u.z, 0,
        n.x, n.y, n.z, 0,
        v.x, v.y, v.z, 0,
        0, 0, 0, 1,
    }
end

function M.MatMul(a, b)
    local r = {}
    for row = 0, 3 do
        local a1, a2, a3, a4 = a[1 + row], a[5 + row], a[9 + row], a[13 + row]
        for col = 0, 3 do
            local c = col * 4
            r[1 + row + c] = a1 * b[c + 1] + a2 * b[c + 2] + a3 * b[c + 3] + a4 * b[c + 4]
        end
    end
    return r
end

function M.ApplyMat4(p, m)
    local x, y, z = p.x, p.y, p.z
    local w = m[4] * x + m[8] * y + m[12] * z + m[16]
    local inv = w ~= 0 and (1.0 / w) or 1.0
    return {
        x = (m[1] * x + m[5] * y + m[9] * z + m[13]) * inv,
        y = (m[2] * x + m[6] * y + m[10] * z + m[14]) * inv,
        z = (m[3] * x + m[7] * y + m[11] * z + m[15]) * inv,
    }
end

-- 3x3 法线矩阵（左上 3x3 的逆转置）
function M.NormalMat3(m)
    local n11, n12, n13 = m[1], m[5], m[9]
    local n21, n22, n23 = m[2], m[6], m[10]
    local n31, n32, n33 = m[3], m[7], m[11]

    local t11 = n33 * n22 - n32 * n23
    local t12 = n32 * n13 - n33 * n12
    local t13 = n23 * n12 - n22 * n13
    local det = n11 * t11 + n21 * t12 + n31 * t13
    if abs(det) < 1e-12 then
        return { 1, 0, 0, 0, 1, 0, 0, 0, 1 }
    end
    local inv = 1.0 / det
    -- Inverse transposed = cofactor matrix / det (stored column-major)
    -- col1 = [t11, t12, t13], col2 = [C21, C22, C23], col3 = [C31, C32, C33]
    return {
        t11 * inv,
        t12 * inv,
        t13 * inv,
        (n31 * n23 - n33 * n21) * inv,
        (n33 * n11 - n31 * n13) * inv,
        (n21 * n13 - n23 * n11) * inv,
        (n32 * n21 - n31 * n22) * inv,
        (n31 * n12 - n32 * n11) * inv,
        (n22 * n11 - n21 * n12) * inv,
    }
end

function M.ApplyMat3(v, nm)
    return {
        x = nm[1] * v.x + nm[4] * v.y + nm[7] * v.z,
        y = nm[2] * v.x + nm[5] * v.y + nm[8] * v.z,
        z = nm[3] * v.x + nm[6] * v.y + nm[9] * v.z,
    }
end

M.Mat4Identity = M.MatIdentity
M.Mat4Translation = M.MatTranslation
M.Mat4Mul = M.MatMul

function M.Mat4Scale(sx, sy, sz)
    return M.MatScale(sx, sy or sx, sz or sx)
end

function M.Mat4Euler(rx, ry, rz)
    local cx, sx = math.cos(rx), math.sin(rx)
    local cy, sy = math.cos(ry), math.sin(ry)
    local cz, sz = math.cos(rz), math.sin(rz)
    local mx = { 1, 0, 0, 0, 0, cx, sx, 0, 0, -sx, cx, 0, 0, 0, 0, 1 }
    local my = { cy, 0, -sy, 0, 0, 1, 0, 0, sy, 0, cy, 0, 0, 0, 0, 1 }
    local mz = { cz, sz, 0, 0, -sz, cz, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
    return M.MatMul(mx, M.MatMul(my, mz))
end

function M.Mat4Inverse(m)
    -- 仿射矩阵（旋转/均匀缩放+平移）求逆：M = [R*s, t; 0, 1] -> [ (R*s)^-1, -(R*s)^-1 * t; 0, 1 ]
    local a00, a01, a02 = m[1], m[5], m[9]
    local a10, a11, a12 = m[2], m[6], m[10]
    local a20, a21, a22 = m[3], m[7], m[11]
    local b01 = a22 * a11 - a12 * a21
    local b11 = -a22 * a10 + a12 * a20
    local b21 = a21 * a10 - a11 * a20
    local det = a00 * b01 + a01 * b11 + a02 * b21
    if abs(det) < 1e-12 then return M.MatIdentity() end
    local id = 1.0 / det
    local r00 = b01 * id
    local r01 = (-a22 * a01 + a02 * a21) * id
    local r02 = (a12 * a01 - a02 * a11) * id
    local r10 = b11 * id
    local r11 = (a22 * a00 - a02 * a20) * id
    local r12 = (-a12 * a00 + a02 * a10) * id
    local r20 = b21 * id
    local r21 = (-a21 * a00 + a01 * a20) * id
    local r22 = (a11 * a00 - a01 * a10) * id
    local tx, ty, tz = m[13], m[14], m[15]
    return {
        r00, r10, r20, 0,
        r01, r11, r21, 0,
        r02, r12, r22, 0,
        -(r00 * tx + r01 * ty + r02 * tz),
        -(r10 * tx + r11 * ty + r12 * tz),
        -(r20 * tx + r21 * ty + r22 * tz),
        1,
    }
end

function M.TransformPoint(m, p)
    return M.ApplyMat4(p, m)
end

function M.TransformNormal(m, n)
    local nm = M.NormalMat3(m)
    return M.Norm3(M.ApplyMat3(n, nm))
end

function M.ApplyAxisAngle(v, axis, angle)
    local c = math.cos(angle)
    local s = math.sin(angle)
    local ax = M.Norm3(axis)
    local d = M.Dot3(ax, v)
    local cr = M.Cross3(ax, v)
    return {
        x = v.x * c + cr.x * s + ax.x * d * (1.0 - c),
        y = v.y * c + cr.y * s + ax.y * d * (1.0 - c),
        z = v.z * c + cr.z * s + ax.z * d * (1.0 - c),
    }
end

-- ---------------------------------------------------------------------------
-- 平面与凸多面体裁剪
-- ---------------------------------------------------------------------------
function M.Plane(n, d, tier, extra)
    local l = M.Len3(n)
    local nn = l > 0 and M.Scale3(n, 1.0 / l) or { x = 0, y = 1, z = 0 }
    local pl = { n = nn, d = d / (l > 0 and l or 1.0), tier = tier or "" }
    if extra then
        for k, val in pairs(extra) do pl[k] = val end
    end
    return pl
end

function M.PlaneFrom3(a, b, c, inside, tier)
    inside = inside or { x = 0, y = 0, z = 0 }
    local n = M.Norm3(M.Cross3(M.Sub3(b, a), M.Sub3(c, a)))
    local d = M.Dot3(n, a)
    if M.Dot3(n, inside) > d then
        n = M.Scale3(n, -1.0)
        d = -d
    end
    return { n = n, d = d, tier = tier or "" }
end

local function dedupe(pts)
    local out = {}
    for _, p in ipairs(pts) do
        local dup = false
        for _, q in ipairs(out) do
            if M.DistSq3(p, q) < 1e-10 then
                dup = true
                break
            end
        end
        if not dup then
            out[#out + 1] = p
        end
    end
    local n = #out
    if n > 3 then
        local r = {}
        for i = 1, n do
            local a = out[((i - 2) % n) + 1]
            local b = out[i]
            local c = out[(i % n) + 1]
            local cr = M.Cross3(M.Sub3(b, a), M.Sub3(c, b))
            if M.LenSq3(cr) > 1e-12 then
                r[#r + 1] = b
            end
        end
        if #r >= 3 then return r end
    end
    return out
end

local function clipFaces(faces, pl, pi)
    local out = {}
    local capPts = {}
    local pn, pd = pl.n, pl.d
    for _, f in ipairs(faces) do
        local vs = f.verts
        local nvs = #vs
        local res = {}
        for i = 1, nvs do
            local a = vs[i]
            local b = vs[(i % nvs) + 1]
            local da = M.Dot3(pn, a) - pd
            local db = M.Dot3(pn, b) - pd
            local ina = da <= EPS
            local inb = db <= EPS
            if ina then res[#res + 1] = a end
            if ina ~= inb then
                local t = da / (da - db)
                local p = M.Lerp3(a, b, t)
                res[#res + 1] = p
                capPts[#capPts + 1] = p
            elseif ina and abs(da) <= EPS then
                capPts[#capPts + 1] = a
            end
        end
        if #res >= 3 then
            out[#out + 1] = { pid = f.pid, verts = dedupe(res) }
        end
    end

    ---@type table[]
    local cap = dedupe(capPts)
    local ncap = #cap
    if ncap >= 3 then
        local c = { x = 0.0, y = 0.0, z = 0.0 }
        for _, p in ipairs(cap) do
            c.x = c.x + p.x
            c.y = c.y + p.y
            c.z = c.z + p.z
        end
        local inv = 1.0 / ncap
        c.x, c.y, c.z = c.x * inv, c.y * inv, c.z * inv
        local u = M.Norm3(M.Sub3(cap[1], c))
        local v = M.Norm3(M.Cross3(pn, u))
        local keyed = {}
        for i = 1, ncap do
            local d = M.Sub3(cap[i], c)
            local ang = atan(M.Dot3(v, d), M.Dot3(u, d))
            keyed[i] = { p = cap[i], a = ang }
        end
        table.sort(keyed, function(p, q) return p.a < q.a end)
        for i = 1, ncap do cap[i] = keyed[i].p end

        local nn = M.Cross3(M.Sub3(cap[2], cap[1]), M.Sub3(cap[3], cap[1]))
        if M.Dot3(nn, pn) < 0 then
            for i = 1, math.floor(ncap / 2) do
                cap[i], cap[ncap - i + 1] = cap[ncap - i + 1], cap[i]
            end
        end
        out[#out + 1] = { pid = pi, verts = cap }
    end
    return out
end

function M.BuildPolytope(planes, bound)
    local B = bound or 4.0
    local boxCoords = {
        { { -B, -B, -B }, { -B, -B, B }, { -B, B, B }, { -B, B, -B } },
        { { B, -B, -B }, { B, B, -B }, { B, B, B }, { B, -B, B } },
        { { -B, -B, -B }, { B, -B, -B }, { B, -B, B }, { -B, -B, B } },
        { { -B, B, -B }, { -B, B, B }, { B, B, B }, { B, B, -B } },
        { { -B, -B, -B }, { -B, B, -B }, { B, B, -B }, { B, -B, -B } },
        { { -B, -B, B }, { B, -B, B }, { B, B, B }, { -B, B, B } },
    }
    local faces = {}
    for fi, fc in ipairs(boxCoords) do
        local vs = {}
        for vi, p in ipairs(fc) do
            vs[vi] = { x = p[1], y = p[2], z = p[3] }
        end
        faces[fi] = { pid = 0, verts = vs }
    end
    for pi, pl in ipairs(planes) do
        faces = clipFaces(faces, pl, pi)
    end
    local filtered = {}
    for _, f in ipairs(faces) do
        if f.pid > 0 and #f.verts >= 3 then
            filtered[#filtered + 1] = f
        end
    end
    return { faces = filtered, planes = planes }
end

function M.VolumeOf(poly)
    local v = 0.0
    for _, f in ipairs(poly.faces) do
        local a = f.verts[1]
        for i = 2, #f.verts - 1 do
            v = v + M.Dot3(a, M.Cross3(f.verts[i], f.verts[i + 1])) / 6.0
        end
    end
    return abs(v)
end

function M.VerticesOf(poly)
    local out = {}
    for _, f in ipairs(poly.faces) do
        for _, p in ipairs(f.verts) do
            local dup = false
            for _, q in ipairs(out) do
                if M.DistSq3(p, q) < 1e-9 then
                    dup = true
                    break
                end
            end
            if not dup then
                out[#out + 1] = p
            end
        end
    end
    return out
end

function M.BoundsOf(poly)
    local minX, minY, minZ = math.huge, math.huge, math.huge
    local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
    for _, f in ipairs(poly.faces) do
        for _, p in ipairs(f.verts) do
            if p.x < minX then minX = p.x end
            if p.y < minY then minY = p.y end
            if p.z < minZ then minZ = p.z end
            if p.x > maxX then maxX = p.x end
            if p.y > maxY then maxY = p.y end
            if p.z > maxZ then maxZ = p.z end
        end
    end
    return {
        min = { x = minX, y = minY, z = minZ },
        max = { x = maxX, y = maxY, z = maxZ },
        center = { x = (minX + maxX) * 0.5, y = (minY + maxY) * 0.5, z = (minZ + maxZ) * 0.5 },
        size = { x = maxX - minX, y = maxY - minY, z = maxZ - minZ },
    }
end

function M.TransformPlanes(planes, m)
    local nm = M.NormalMat3(m)
    local out = {}
    for i, p in ipairs(planes) do
        local pt = M.ApplyMat4(M.Scale3(p.n, p.d), m)
        local n = M.Norm3(M.ApplyMat3(p.n, nm))
        local np = {}
        for k, val in pairs(p) do np[k] = val end
        np.n = n
        np.d = M.Dot3(n, pt)
        out[i] = np
    end
    return out
end

function M.MaxScaleInside(vs, bp, c)
    c = c or { x = 0, y = 0, z = 0 }
    local s = math.huge
    for _, p in ipairs(bp) do
        local room = p.d - M.Dot3(p.n, c)
        for _, v in ipairs(vs) do
            local k = M.Dot3(p.n, v)
            if k > 1e-9 then
                s = min(s, room / k)
            end
        end
    end
    return s
end

function M.InsideDepth(planes, p)
    local m = math.huge
    for _, pl in ipairs(planes) do
        m = min(m, pl.d - M.Dot3(pl.n, p))
    end
    return m
end

-- ---------------------------------------------------------------------------
-- UrhoX CustomGeometry 网格构建
-- ---------------------------------------------------------------------------
-- 在 UrhoX 左手系下 (v1-v0)×(v2-v0)·n > 0 等价于正面顺时针，与 clipFaces 一致，直接发射 (a, b, c)
-- UV.x = pid - 1 (0-based 平面索引), UV.y = m0 + m1*2 + m2*4 (边线掩码)
-- Color = (bary.x, bary.y, bary.z, 1)
function M.FillCustomGeometry(geom, poly)
    geom:Clear()
    geom:SetNumGeometries(1)
    geom:BeginGeometry(0, TRIANGLE_LIST)

    local vp = Vector3(0, 0, 0)
    local vn = Vector3(0, 1, 0)
    local vt = Vector2(0, 0)
    local cA = Color(1, 0, 0, 1)
    local cB = Color(0, 1, 0, 1)
    local cC = Color(0, 0, 1, 1)

    for _, f in ipairs(poly.faces) do
        local pl = poly.planes[f.pid]
        local n = pl.n
        vn.x, vn.y, vn.z = n.x, n.y, n.z
        local fid0 = f.pid - 1
        local vs = f.verts
        local nvs = #vs
        local a = vs[1]
        for i = 2, nvs - 1 do
            local b = vs[i]
            local c = vs[i + 1]
            local m0 = 1
            local m1 = (i == nvs - 1) and 1 or 0
            local m2 = (i == 2) and 1 or 0
            local maskCode = m0 + m1 * 2 + m2 * 4
            vt.x, vt.y = fid0, maskCode

            vp.x, vp.y, vp.z = a.x, a.y, a.z
            geom:DefineVertex(vp)
            geom:DefineNormal(vn)
            geom:DefineTexCoord(vt)
            geom:DefineColor(cA)

            vp.x, vp.y, vp.z = b.x, b.y, b.z
            geom:DefineVertex(vp)
            geom:DefineNormal(vn)
            geom:DefineTexCoord(vt)
            geom:DefineColor(cB)

            vp.x, vp.y, vp.z = c.x, c.y, c.z
            geom:DefineVertex(vp)
            geom:DefineNormal(vn)
            geom:DefineTexCoord(vt)
            geom:DefineColor(cC)
        end
    end
    geom:Commit()
end

function M.FillWireGeometry(geom, poly)
    geom:Clear()
    geom:SetNumGeometries(1)
    geom:BeginGeometry(0, LINE_LIST)

    local seen = {}
    local function keyOf(p)
        return math.floor(p.x * 10000 + 0.5) .. "," .. math.floor(p.y * 10000 + 0.5) .. "," .. math.floor(p.z * 10000 + 0.5)
    end

    local va, vb = Vector3(0, 0, 0), Vector3(0, 0, 0)
    for _, f in ipairs(poly.faces) do
        local vs = f.verts
        local nvs = #vs
        for i = 1, nvs do
            local a = vs[i]
            local b = vs[(i % nvs) + 1]
            local ka, kb = keyOf(a), keyOf(b)
            local k = ka < kb and (ka .. "|" .. kb) or (kb .. "|" .. ka)
            if not seen[k] then
                seen[k] = true
                va.x, va.y, va.z = a.x, a.y, a.z
                vb.x, vb.y, vb.z = b.x, b.y, b.z
                geom:DefineVertex(va)
                geom:DefineVertex(vb)
            end
        end
    end
    geom:Commit()
end

return M
