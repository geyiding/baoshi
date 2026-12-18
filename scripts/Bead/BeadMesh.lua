-- 自由手串 3D 网格与多材质渲染器：6+1 种程序化珠/隔片 + 1~4 圈螺旋编绳 + 迷你挂件挂载
local Gfx = require("Core/Gfx")
local BeadData = require("Data/BeadData")
local Species = require("Data/Species")

local M = {}

local sin, cos, sqrt, abs, max, min, PI =
    math.sin, math.cos, math.sqrt, math.abs, math.max, math.min, math.pi

-- 轮廓沿 Y 轴对称（绳孔方向沿局部 Y 轴，构建时把 Y 轴对齐到手串切线 tan）
local function buildLatheGeometry(profile, segs, flatShaded, radialModFn)
    local np = #profile
    local nr, ny = {}, {}
    for i = 1, np do
        local a = profile[max(1, i - 1)]
        local b = profile[min(np, i + 1)]
        local dr = b[1] - a[1]
        local dy = b[2] - a[2]
        local l = sqrt(dr * dr + dy * dy)
        if l < 1e-8 then l = 1.0 end
        nr[i] = dy / l
        ny[i] = -dr / l
    end

    local gridPos, gridNor = {}, {}
    for i = 1, np do
        gridPos[i], gridNor[i] = {}, {}
        local rBase, y = profile[i][1], profile[i][2]
        for k = 0, segs do
            local a = k / segs * PI * 2.0
            local mod = radialModFn and radialModFn(i, k, segs, a, rBase, y) or 1.0
            local r = rBase * mod
            local ca, sa = cos(a), sin(a)
            local px, py, pz = r * ca, y, r * sa
            local nx, ny0, nz = nr[i] * ca, ny[i], nr[i] * sa
            local nl = sqrt(nx * nx + ny0 * ny0 + nz * nz)
            if nl < 1e-8 then nl = 1.0 end
            gridPos[i][k] = { px, py, pz }
            gridNor[i][k] = { nx / nl, ny0 / nl, nz / nl }
        end
    end

    local pos, nor = {}, {}
    local function pushTri(a, b, c, na, nb, nc)
        local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
        local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
        local cx = uy * vz - uz * vy
        local cy = uz * vx - ux * vz
        local cz = ux * vy - uy * vx
        local area2 = cx * cx + cy * cy + cz * cz
        if area2 < 1e-14 then return end
        local avgNx = na[1] + nb[1] + nc[1]
        local avgNy = na[2] + nb[2] + nc[2]
        local avgNz = na[3] + nb[3] + nc[3]
        local flip = (cx * avgNx + cy * avgNy + cz * avgNz) < 0
        if flip then
            b, c = c, b
            nb, nc = nc, nb
            cx, cy, cz = -cx, -cy, -cz
        end
        if flatShaded then
            local il = 1.0 / sqrt(area2)
            local fn = { cx * il, cy * il, cz * il }
            na, nb, nc = fn, fn, fn
        end
        pos[#pos + 1] = a; pos[#pos + 1] = b; pos[#pos + 1] = c
        nor[#nor + 1] = na; nor[#nor + 1] = nb; nor[#nor + 1] = nc
    end

    for i = 1, np - 1 do
        for k = 0, segs - 1 do
            local p00, p01 = gridPos[i][k], gridPos[i][k + 1]
            local p10, p11 = gridPos[i + 1][k], gridPos[i + 1][k + 1]
            local n00, n01 = gridNor[i][k], gridNor[i][k + 1]
            local n10, n11 = gridNor[i + 1][k], gridNor[i + 1][k + 1]
            pushTri(p00, p01, p10, n00, n01, n10)
            pushTri(p10, p01, p11, n10, n01, n11)
        end
    end
    return { pos = pos, nor = nor }
end

local shapeMeshCache = {}

-- 交错三角刻面珠（相邻纬环错开半格，每个刻面独立法线→转动时逐面闪烁）
local function buildStaggeredFacetGeometry(profile, segs)
    local np = #profile
    local grid = {}
    for i = 1, np do
        grid[i] = {}
        local r, y = profile[i][1], profile[i][2]
        local off = ((i % 2) == 0) and 0.5 or 0.0
        for k = 0, segs do
            local a = (k + off) / segs * PI * 2.0
            grid[i][k] = { r * cos(a), y, r * sin(a) }
        end
    end
    local pos, nor = {}, {}
    local function pushTri(a, b, c)
        local ux, uy, uz = b[1] - a[1], b[2] - a[2], b[3] - a[3]
        local vx, vy, vz = c[1] - a[1], c[2] - a[2], c[3] - a[3]
        local cx = uy * vz - uz * vy
        local cy = uz * vx - ux * vz
        local cz = ux * vy - uy * vx
        local l2 = cx * cx + cy * cy + cz * cz
        if l2 < 1e-14 then return end
        local mx = (a[1] + b[1] + c[1]) / 3
        local my = (a[2] + b[2] + c[2]) / 3
        local mz = (a[3] + b[3] + c[3]) / 3
        if cx * mx + cy * my + cz * mz < 0 then
            b, c = c, b
            cx, cy, cz = -cx, -cy, -cz
        end
        local il = 1.0 / sqrt(l2)
        local fn = { cx * il, cy * il, cz * il }
        pos[#pos + 1] = a; pos[#pos + 1] = b; pos[#pos + 1] = c
        nor[#nor + 1] = fn; nor[#nor + 1] = fn; nor[#nor + 1] = fn
    end
    for i = 1, np - 1 do
        local even = (i % 2) == 1
        for k = 0, segs - 1 do
            local a0, a1 = grid[i][k], grid[i][k + 1]
            local b0, b1 = grid[i + 1][k], grid[i + 1][k + 1]
            if even then
                pushTri(a0, a1, b0)
                pushTri(b0, a1, b1)
            else
                pushTri(a0, b1, b0)
                pushTri(a0, a1, b1)
            end
        end
    end
    return { pos = pos, nor = nor }
end

local function getShapeMesh(shapeId)
    if shapeMeshCache[shapeId] then return shapeMeshCache[shapeId] end
    local mesh
    if shapeId == "barrel" then
        local prof = { { 0.16, -0.58 } }
        for i = 0, 16 do
            local t = i / 16
            local y = -0.58 + t * 1.16
            local r = 0.36 + 0.10 * sin(t * PI)
            prof[#prof + 1] = { r, y }
        end
        prof[#prof + 1] = { 0.16, 0.58 }
        mesh = buildLatheGeometry(prof, 28, false)
    elseif shapeId == "abacus" then
        local prof = {}
        for i = 0, 16 do
            local a = -PI * 0.5 + (i / 16) * PI
            prof[#prof + 1] = { max(0.14, cos(a) * 0.52), sin(a) * 0.32 }
        end
        mesh = buildLatheGeometry(prof, 28, false)
    elseif shapeId == "faceted" then
        local prof = {}
        for i = 0, 8 do
            local a = -PI * 0.5 + (i / 8) * PI
            prof[#prof + 1] = { max(0.13, cos(a) * 0.50), sin(a) * 0.47 }
        end
        mesh = buildStaggeredFacetGeometry(prof, 14)
    elseif shapeId == "disc" then
        local prof = {
            { 0.14, -0.17 }, { 0.42, -0.17 }, { 0.46, -0.10 },
            { 0.46, 0.10 }, { 0.42, 0.17 }, { 0.14, 0.17 },
        }
        mesh = buildLatheGeometry(prof, 24, false)
    elseif shapeId == "lotus" then
        local prof = {
            { 0.16, -0.22 }, { 0.38, -0.22 }, { 0.52, -0.06 },
            { 0.54, 0.06 }, { 0.38, 0.22 }, { 0.16, 0.22 },
        }
        mesh = buildLatheGeometry(prof, 20, false, function(i, _, _, a)
            if i == 3 or i == 4 then
                return 0.88 + 0.18 * abs(sin(a * 4.0))
            end
            return 1.0
        end)
    elseif shapeId == "guru" then
        local prof = {}
        for i = 0, 16 do
            local a = -PI * 0.5 + (i / 16) * PI
            prof[#prof + 1] = { max(0.16, cos(a) * 0.56), sin(a) * 0.56 }
        end
        mesh = buildLatheGeometry(prof, 28, false)
    else
        -- round
        local prof = {}
        for i = 0, 22 do
            local a = -PI * 0.5 + (i / 22) * PI
            prof[#prof + 1] = { max(0.12, cos(a) * 0.49), sin(a) * 0.49 }
        end
        mesh = buildLatheGeometry(prof, 36, false)
    end
    shapeMeshCache[shapeId] = mesh
    return mesh
end

local function uploadMeshToGeom(cg, mesh, scaleVec)
    cg:Clear()
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local sx = scaleVec and scaleVec.x or 1.0
    local sy = scaleVec and scaleVec.y or 1.0
    local sz = scaleVec and scaleVec.z or 1.0
    local v = Vector3(0, 0, 0)
    local n = Vector3(0, 1, 0)
    for i = 1, #mesh.pos do
        local p = mesh.pos[i]
        local no = mesh.nor[i]
        v.x, v.y, v.z = p[1] * sx, p[2] * sy, p[3] * sz
        n.x, n.y, n.z = no[1], no[2], no[3]
        cg:DefineVertex(v)
        cg:DefineNormal(n)
    end
    cg:Commit()
end

local function buildCordTubeGeometry(cg, pts, radius, radialSegs)
    if not pts or #pts < 2 then return end
    radialSegs = radialSegs or 6
    local nPts = #pts
    local rings = {}
    local normRings = {}
    for i = 1, nPts do
        local prev = pts[max(1, i - 1)]
        local nextP = pts[min(nPts, i + 1)]
        local tx = nextP[1] - prev[1]
        local ty = nextP[2] - prev[2]
        local tz = nextP[3] - prev[3]
        local tl = sqrt(tx * tx + ty * ty + tz * tz)
        if tl < 1e-6 then tl = 1.0 end
        tx, ty, tz = tx / tl, ty / tl, tz / tl

        -- up 优先 Y，叉积得到径向基
        local upx, upy, upz = 0, 1, 0
        if abs(tx * upx + ty * upy + tz * upz) > 0.92 then
            upx, upy, upz = 1, 0, 0
        end
        local bx = ty * upz - tz * upy
        local by = tz * upx - tx * upz
        local bz = tx * upy - ty * upx
        local bl = sqrt(bx * bx + by * by + bz * bz)
        if bl < 1e-6 then bl = 1.0 end
        bx, by, bz = bx / bl, by / bl, bz / bl

        local nx = by * tz - bz * ty
        local ny = bz * tx - bx * tz
        local nz = bx * ty - by * tx

        local braid = 1.0 + 0.08 * sin(i * 1.45)
        local rp = radius * braid
        local ring, nring = {}, {}
        for k = 0, radialSegs do
            local a = k / radialSegs * PI * 2.0 + i * 0.25
            local ca, sa = cos(a), sin(a)
            local ux = bx * ca + nx * sa
            local uy = by * ca + ny * sa
            local uz = bz * ca + nz * sa
            ring[k] = { pts[i][1] + ux * rp, pts[i][2] + uy * rp, pts[i][3] + uz * rp }
            nring[k] = { ux, uy, uz }
        end
        rings[i] = ring
        normRings[i] = nring
    end

    cg:Clear()
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local va, vb, vc = Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, 0)
    local na, nb, nc = Vector3(0, 1, 0), Vector3(0, 1, 0), Vector3(0, 1, 0)

    local function emitTri(p1, p2, p3, n1, n2, n3)
        local ux, uy, uz = p2[1] - p1[1], p2[2] - p1[2], p2[3] - p1[3]
        local vx, vy, vz = p3[1] - p1[1], p3[2] - p1[2], p3[3] - p1[3]
        local cx = uy * vz - uz * vy
        local cy = uz * vx - ux * vz
        local cz = ux * vy - uy * vx
        if cx * (n1[1] + n2[1] + n3[1]) + cy * (n1[2] + n2[2] + n3[2]) + cz * (n1[3] + n2[3] + n3[3]) < 0 then
            p2, p3 = p3, p2
            n2, n3 = n3, n2
        end
        va.x, va.y, va.z = p1[1], p1[2], p1[3]; na.x, na.y, na.z = n1[1], n1[2], n1[3]
        vb.x, vb.y, vb.z = p2[1], p2[2], p2[3]; nb.x, nb.y, nb.z = n2[1], n2[2], n2[3]
        vc.x, vc.y, vc.z = p3[1], p3[2], p3[3]; nc.x, nc.y, nc.z = n3[1], n3[2], n3[3]
        cg:DefineVertex(va); cg:DefineNormal(na)
        cg:DefineVertex(vb); cg:DefineNormal(nb)
        cg:DefineVertex(vc); cg:DefineNormal(nc)
    end

    for i = 1, nPts - 1 do
        local r0, r1 = rings[i], rings[i + 1]
        local n0, n1 = normRings[i], normRings[i + 1]
        for k = 0, radialSegs - 1 do
            emitTri(r0[k], r0[k + 1], r1[k], n0[k], n0[k + 1], n1[k])
            emitTri(r1[k], r0[k + 1], r1[k + 1], n1[k], n0[k + 1], n1[k + 1])
        end
    end
    cg:Commit()
end

local BEAD_SHADER = "Shaders/BLGL/Bead.shader"

local function createBeadShaderMat(cfg, beadMats, opts)
    local m = Material:new()
    if m.SetSurfaceShader and m:SetSurfaceShader(BEAD_SHADER) then
        if _G.CULL_CCW then m:SetCullMode(CULL_CCW) end
        local envTex = Gfx.EnvAtlas("color")
        if envTex then m:SetSurfaceTexture("env_atlas", envTex) end
        local bc = cfg.base or { 0.14, 0.72, 0.38 }
        local dc = cfg.deep or bc
        m:SetShaderParameter("u_base_color", Variant(Vector4(bc[1], bc[2], bc[3], cfg.mode or 3.0)))
        m:SetShaderParameter("u_deep_color", Variant(Vector4(dc[1], dc[2], dc[3], cfg.trans or 0.0)))
        m:SetShaderParameter("u_spec_params", Variant(Vector4(cfg.rough or 0.08, cfg.f0 or 0.075, cfg.coat or 0.85, opts.envI or 1.95)))
        m:SetShaderParameter("u_light_params", Variant(Vector4(opts.light or 1.0, opts.cabinet or 0.0, cfg.fire or 0.0, cfg.seed or 7.0)))
        m:SetShaderParameter("u_env_log", Variant(Vector2(-14.0, 24.0)))
        beadMats[#beadMats + 1] = {
            mat = m,
            cab = opts.cabinet or 0.0,
            fire = cfg.fire or 0.0,
            seed = cfg.seed or 7.0,
        }
        return m
    end
    return Gfx.MatPBR(cfg.base or { 0.8, 0.8, 0.8 }, cfg.rough or 0.14, 0.04)
end

local function makeBeadMaterial(item, metalMats, beadMats, sharedMats, opts, seedIdx)
    local key = BeadData.StackKey(item)
    if sharedMats[key] then return sharedMats[key] end

    local mt = item.matType or "organic"
    local mat
    if mt == "metal" or mt == "spacer" or mt == "guru" then
        local mKey = item.metal or "gold"
        local md = Species.METALS[mKey] or Species.METALS.gold
        mat = Gfx.MatMetal(md.color or md.col or { 1.0, 0.77, 0.36 }, 0.10, { envI = opts.envI or 1.95, light = opts.light or 1.0, cabinet = opts.cabinet or 0.0 })
        metalMats[#metalMats + 1] = mat
    elseif mt == "jade" then
        local rgb = BeadData.BeadColorRgb(item)
        local z = tonumber(item.zhong) or 0.60
        local rich = { min(1.0, rgb[1] * 0.86), min(1.0, rgb[2] * 0.94), min(1.0, rgb[3] * 0.86) }
        local deep = { rich[1] * 0.36, rich[2] * 0.44, rich[3] * 0.38 }
        mat = createBeadShaderMat({
            mode = 0.0,
            base = rich,
            deep = deep,
            trans = 0.36 + z * 0.56,
            rough = 0.03 + (1.0 - z) * 0.07,
            f0 = 0.075,
            coat = 0.92,
            seed = (tonumber(seedIdx) or 7) * 1.37,
        }, beadMats, opts)
    elseif mt == "gem" then
        local rgb = BeadData.BeadColorRgb(item)
        local deep = { rgb[1] * 0.48, rgb[2] * 0.42, rgb[3] * 0.46 }
        local sp = item.species or "ruby"
        local fire = (sp == "diamond" or sp == "demantoid") and 0.95 or 0.48
        local faceted = (item.shape == "faceted")
        mat = createBeadShaderMat({
            mode = faceted and 1.0 or 4.0,
            base = rgb,
            deep = deep,
            trans = 0.92,
            rough = faceted and 0.018 or 0.03,
            f0 = (sp == "diamond") and 0.17 or 0.085,
            coat = 1.0,
            fire = fire,
            seed = (tonumber(seedIdx) or 11) * 1.91,
        }, beadMats, opts)
    else
        local oid = item.organicId
        local org = oid and BeadData.ORGANICS[oid] or nil
        local rgb = (org and org.rgb) or BeadData.BeadColorRgb(item)
        if oid == "pearl_akoya" then
            mat = createBeadShaderMat({
                mode = 2.0,
                base = rgb,
                deep = { 0.82, 0.76, 0.70 },
                trans = 0.25,
                rough = 0.11,
                f0 = 0.08,
                coat = 0.72,
            }, beadMats, opts)
        elseif oid == "crystal_white" then
            mat = createBeadShaderMat({
                mode = 1.0,
                base = rgb,
                deep = { 0.72, 0.84, 0.96 },
                trans = 0.96,
                rough = 0.02,
                f0 = 0.105,
                coat = 1.0,
                fire = 0.72,
            }, beadMats, opts)
        elseif oid == "amber_honey" then
            mat = createBeadShaderMat({
                mode = 3.0,
                base = rgb,
                deep = { 0.48, 0.20, 0.02 },
                trans = 0.84,
                rough = 0.055,
                f0 = 0.075,
                coat = 0.90,
            }, beadMats, opts)
        elseif oid == "turquoise" then
            mat = createBeadShaderMat({
                mode = 3.0,
                base = rgb,
                deep = { 0.06, 0.36, 0.38 },
                trans = 0.14,
                rough = 0.085,
                f0 = 0.07,
                coat = 0.82,
            }, beadMats, opts)
        elseif oid == "obsidian" then
            mat = createBeadShaderMat({
                mode = 3.0,
                base = rgb,
                deep = { 0.02, 0.02, 0.03 },
                trans = 0.02,
                rough = 0.03,
                f0 = 0.10,
                coat = 1.0,
            }, beadMats, opts)
        else
            mat = createBeadShaderMat({
                mode = 3.0,
                base = rgb,
                deep = { rgb[1] * 0.52, rgb[2] * 0.52, rgb[3] * 0.52 },
                trans = 0.04,
                rough = (org and org.rough) or 0.28,
                f0 = 0.05,
                coat = 0.32,
            }, beadMats, opts)
        end
    end
    sharedMats[key] = mat
    return mat
end

function M.Build(parent, spec, opts)
    opts = opts or {}
    spec = spec or {}
    local items = spec.items or {}
    local root = (parent or Gfx.scene):CreateChild("BraceletDIYNode")
    local layout = BeadData.ComputeLayout(items, spec.wristMM)
    local cordDef = BeadData.CordDef(spec.cordId)

    local metalMats = {}
    local beadMats = {}
    local sharedMats = {}
    local charmHandles = {}
    local haloNodes = {}

    -- 1. 编绳管线 + 收口结球
    local cordNode = root:CreateChild("BraceletCord")
    local cordCg = cordNode:CreateComponent("CustomGeometry")
    local isGoldCord = (cordDef.id == "gold_braid")
    buildCordTubeGeometry(cordCg, layout.cordPts, cordDef.radius or 0.036, isGoldCord and 10 or 8)
    local cordMat
    if isGoldCord then
        -- 金丝编绳走真金属着色，和金隔片/三通同一金色质感
        local gc = (Species.METALS.gold and Species.METALS.gold.color) or { 1.0, 0.77, 0.36 }
        cordMat = Gfx.MatMetal(gc, 0.20, { envI = opts.envI or 1.95, light = opts.light or 1.0, cabinet = opts.cabinet or 0.0 })
        metalMats[#metalMats + 1] = cordMat
    elseif (cordDef.alpha or 1.0) < 0.95 then
        cordMat = Gfx.MatAlpha(cordDef.rgb or { 0.9, 0.9, 0.9 }, cordDef.alpha, 0.35)
    else
        local cc = cordDef.rgb or { 0.78, 0.14, 0.12 }
        cordMat = createBeadShaderMat({
            mode = 3.0,
            base = cc,
            deep = { cc[1] * 0.58, cc[2] * 0.58, cc[3] * 0.58 },
            trans = 0.04,
            rough = 0.42,
            f0 = 0.04,
            coat = 0.12,
        }, beadMats, opts)
    end
    cordCg:SetMaterial(cordMat)

    -- 绳结双结耳（仅非透明隐线绘制）
    if (cordDef.alpha or 1.0) >= 0.95 and layout.cordPts and #layout.cordPts >= 4 then
        local pt0 = layout.cordPts[1]
        local knotR = (cordDef.radius or 0.04) * 1.45
        local knotMesh = getShapeMesh("barrel")
        local kn = cordNode:CreateChild("CordKnot")
        kn.position = Vector3(pt0[1], pt0[2], pt0[3])
        kn.rotation = Quaternion(90, 0, 0)
        local kcg = kn:CreateComponent("CustomGeometry")
        uploadMeshToGeom(kcg, knotMesh, Vector3(knotR * 1.9, knotR * 2.2, knotR * 1.9))
        kcg:SetMaterial(cordMat)
    end

    -- 2. 逐颗放置 3D 珠体、隔片、三通与迷你挂件
    local mmScale = 0.042
    for _, pl in ipairs(layout.placements) do
        local item = pl.item
        local bn = root:CreateChild("Bead_" .. tostring(pl.idx))
        bn.position = Vector3(pl.pos[1], pl.pos[2], pl.pos[3])

        local tVec = Vector3(pl.tan[1], pl.tan[2], pl.tan[3]):Normalized()
        local q = Quaternion()
        q:FromRotationTo(Vector3(0, 1, 0), tVec)
        bn.rotation = q

        if item.type == "charm" and item.pieceSpec then
            -- 挂扣环 + 缩小悬挂载入原有成件3D模型（禁用杂线，正面向相机）
            local goldCol = (Species.METALS.gold and Species.METALS.gold.color) or { 1.0, 0.77, 0.36 }
            local bailMat = Gfx.MatMetal(goldCol, 0.12, { envI = opts.envI or 1.95, light = opts.light or 1.0, cabinet = opts.cabinet or 0.0 })
            metalMats[#metalMats + 1] = bailMat
            local bail = bn:CreateChild("BailRing")
            local bCg = bail:CreateComponent("CustomGeometry")
            uploadMeshToGeom(bCg, getShapeMesh("disc"), Vector3(0.32, 0.38, 0.32))
            bCg:SetMaterial(bailMat)

            local Piece = require("Stages/Piece")
            local charmHolder = root:CreateChild("CharmHolder_" .. tostring(pl.idx))
            charmHolder.position = Vector3(
                pl.pos[1] + pl.out[1] * 0.36,
                pl.pos[2] - 0.02,
                pl.pos[3] + pl.out[3] * 0.36
            )
            local inDir = Vector3(-(pl.out[1] or 0), 0, -(pl.out[3] or 1))
            if inDir:LengthSquared() < 1e-6 then
                inDir = Vector3(0, 0, -1)
            else
                inDir = inDir:Normalized()
            end
            local qYaw = Quaternion()
            if inDir.z < -0.999 then
                qYaw = Quaternion(180, Vector3.UP)
            else
                qYaw:FromRotationTo(Vector3(0, 0, 1), inDir)
            end
            charmHolder.rotation = qYaw * Quaternion(90, Vector3.RIGHT)
            local ch = Piece.Build(charmHolder, item.pieceSpec, { steps = 12, bounces = 2, envI = opts.envI, noCord = true })
            if ch and ch.node then
                ch.node.scale = Vector3(0.22, 0.22, 0.22)
            end
            charmHandles[#charmHandles + 1] = ch
        else
            local shpId = item.shape or "round"
            local shp = BeadData.ShapeDef(shpId)
            local mm = tonumber(item.mm) or shp.mm or 8.5
            local dWorld = mm * mmScale
            local cg = bn:CreateComponent("CustomGeometry")
            uploadMeshToGeom(cg, getShapeMesh(shpId), Vector3(dWorld, dWorld, dWorld))
            local bMat = makeBeadMaterial(item, metalMats, beadMats, sharedMats, opts, pl.idx)
            cg:SetMaterial(bMat)

            if shpId == "guru" then
                local tower = bn:CreateChild("GuruTower")
                tower.position = Vector3(0, 0, dWorld * 0.45)
                tower.rotation = Quaternion(90, 0, 0)
                local tCg = tower:CreateComponent("CustomGeometry")
                uploadMeshToGeom(tCg, getShapeMesh("barrel"), Vector3(dWorld * 0.52, dWorld * 0.58, dWorld * 0.52))
                tCg:SetMaterial(bMat)
            end

            if opts.selectedIdx == pl.idx then
                -- 选中描边：始终正对相机的金色圆环（不再侧向成一条细线）
                local hi = root:CreateChild("SelHalo")
                hi.position = bn.position
                local hCg = hi:CreateComponent("CustomGeometry")
                uploadMeshToGeom(hCg, getShapeMesh("disc"), Vector3(dWorld * 1.24, dWorld * 0.05, dWorld * 1.24))
                hCg:SetMaterial(Gfx.MatUnlit({ 0.98, 0.84, 0.36 }))
                haloNodes[#haloNodes + 1] = hi
            end
        end
    end

    local handle = {
        node = root,
        layout = layout,
    }
    function handle:SetLight(v)
        for _, m in ipairs(metalMats) do
            m:SetShaderParameter("u_params", Variant(Vector4(0.12, opts.envI or 1.95, v or 1.0, opts.cabinet or 0.0)))
        end
        for _, rec in ipairs(beadMats) do
            rec.mat:SetShaderParameter("u_light_params", Variant(Vector4(v or 1.0, rec.cab, rec.fire, rec.seed)))
        end
        for _, ch in ipairs(charmHandles) do
            if ch and ch.SetLight then ch:SetLight(v) end
        end
    end
    function handle:Update()
        local camN = Gfx.cameraNode
        if camN then
            local cp = camN.worldPosition
            for _, hn in ipairs(haloNodes) do
                if hn and hn.worldPosition then
                    local dir = cp - hn.worldPosition
                    if dir:LengthSquared() > 1e-6 then
                        local q = Quaternion()
                        q:FromRotationTo(Vector3(0, 1, 0), dir:Normalized())
                        hn:SetWorldRotation(q)
                    end
                end
            end
        end
        for _, ch in ipairs(charmHandles) do
            if ch and ch.Update then ch:Update() end
        end
    end
    function handle:Destroy()
        for _, ch in ipairs(charmHandles) do
            if ch and ch.Destroy then ch:Destroy() end
        end
        if self.node then
            self.node:Remove()
            self.node = nil
        end
    end
    return handle
end

return M
