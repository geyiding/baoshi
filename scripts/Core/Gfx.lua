-- 3D 场景与材质工具：单场景、主相机、Zone（纯内存立方体反射 + Neutral 色调映射 + UE Bloom）、主副灯与摄影棚图集
local M = {}

local min, max, sqrt = math.min, math.max, math.sqrt

---@type Scene|nil
M.scene = nil
---@type Camera|nil
M.camera = nil
---@type Node|nil
M.cameraNode = nil
---@type Zone|nil
M.zone = nil
---@type Light|nil
M.keyLight = nil
---@type Light|nil
M.rimLight = nil
---@type Node|nil
M.keyNode = nil
---@type Node|nil
M.rimNode = nil
---@type Viewport|nil
M.viewport = nil

local techCache = {}
function M.Tech(path)
    local t = techCache[path]
    if t == nil then
        t = cache:GetResource("Technique", path) or false
        techCache[path] = t
        if not t then print("[Gfx] technique missing: " .. path) end
    end
    return t or nil
end

local TECH = {
    pbr = "Techniques/PBR/PBRNoTexture.xml",
    pbrAlpha = "Techniques/PBR/PBRNoTextureAlpha.xml",
    pbrTex = "Techniques/PBR/PBRDiff.xml",
    unlit = "Techniques/NoTextureUnlit.xml",
    unlitTex = "Techniques/DiffUnlit.xml",
    unlitTexAlpha = "Techniques/DiffUnlitAlpha.xml",
}
M.TECH = TECH

local function col(c, a)
    if type(c) == "string" then
        local n = tonumber(c:sub(2), 16) or 0
        return Color(((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255, a or 1)
    end
    return Color(c[1], c[2], c[3], a or c[4] or 1)
end
M.Col = col

local envAtlases = {}
function M.EnvAtlas(kind)
    local name = kind == "color" and "Textures/Env/StudioColorAtlas.png" or "Textures/Env/StudioContrastAtlas.png"
    if not envAtlases[name] then
        local tex = cache:GetResource("Texture2D", name)
        if tex then
            if tex.SetSRGB then tex:SetSRGB(false) end
            if tex.SetAddressMode and _G.COORD_U and _G.COORD_V and _G.ADDRESS_WRAP and _G.ADDRESS_CLAMP then
                tex:SetAddressMode(COORD_U, ADDRESS_WRAP)
                tex:SetAddressMode(COORD_V, ADDRESS_CLAMP)
            end
        end
        envAtlases[name] = tex
        if not tex then print("[Gfx] missing env atlas: " .. name) end
    end
    return envAtlases[name]
end

local FACE_DIRS = {
    [0] = { { 0, 0, -1 }, { 0, -1, 0 }, { 1, 0, 0 } },
    [1] = { { 0, 0, 1 }, { 0, -1, 0 }, { -1, 0, 0 } },
    [2] = { { 1, 0, 0 }, { 0, 0, 1 }, { 0, 1, 0 } },
    [3] = { { 1, 0, 0 }, { 0, 0, -1 }, { 0, -1, 0 } },
    [4] = { { 1, 0, 0 }, { 0, -1, 0 }, { 0, 0, 1 } },
    [5] = { { -1, 0, 0 }, { 0, -1, 0 }, { 0, 0, -1 } },
}

local function loadEnvCubemap()
    if not (_G.TextureCube and _G.TextureCube.new and _G.Image) then return nil end
    local sz = 16
    local tex = TextureCube:new()
    if tex.SetSRGB then tex:SetSRGB(true) end
    local pxCol = Color(0, 0, 0, 1)
    for face = 0, 5 do
        local axes = FACE_DIRS[face]
        local right, up, fwd = axes[1], axes[2], axes[3]
        local img = Image()
        img:SetSize(sz, sz, 4)
        for y = 0, sz - 1 do
            for x = 0, sz - 1 do
                local uu = (x + 0.5) / sz * 2 - 1
                local vv = (y + 0.5) / sz * 2 - 1
                local dx = fwd[1] + uu * right[1] + vv * up[1]
                local dy = fwd[2] + uu * right[2] + vv * up[2]
                local dz = fwd[3] + uu * right[3] + vv * up[3]
                local inv = 1 / max(1e-6, sqrt(dx * dx + dy * dy + dz * dz))
                dx, dy, dz = dx * inv, dy * inv, dz * inv
                -- 顶暖柔光箱 + 左右灯带 + 暗丝绒底部（纯内存生成，零磁盘文件依赖）
                local topBox = max(0, dy) ^ 2
                local sideRim = max(0, 1 - math.abs(dy)) ^ 2 * max(0, math.abs(dx) - 0.35)
                local backWarm = max(0, -dz) ^ 3 * max(0, dy + 0.25)
                local ground = dy < 0 and 0.18 or 1.0
                local r = (0.08 + 0.92 * topBox + 0.35 * sideRim + 0.45 * backWarm) * ground
                local g = (0.075 + 0.86 * topBox + 0.36 * sideRim + 0.36 * backWarm) * ground
                local b = (0.08 + 0.78 * topBox + 0.44 * sideRim + 0.24 * backWarm) * ground
                pxCol.r, pxCol.g, pxCol.b, pxCol.a = min(1, r), min(1, g), min(1, b), 1
                img:SetPixel(x, y, pxCol)
            end
        end
        tex:SetData(face, img, false)
    end
    return tex
end

function M.Init(opts)
    opts = opts or {}
    local scene = Scene()
    scene:CreateComponent("Octree")
    M.scene = scene

    local zn = scene:CreateChild("Zone")
    local z = zn:CreateComponent("Zone")
    z.boundingBox = BoundingBox(Vector3(-100, -100, -100), Vector3(100, 100, 100))
    z.ambientColor = Color(0.06, 0.05, 0.045)
    z.fogColor = Color(0.03, 0.025, 0.025)
    z.fogStart = 40.0
    z.fogEnd = 120.0
    local studioCube = loadEnvCubemap()
    if studioCube then
        z.zoneTexture = studioCube
        z.envSpecTexture = studioCube
        z.envTextureSpecIntensity = 1.35
    end
    if _G.TONEMAP_MODE_NEUTRAL ~= nil then
        z.tonemapMode = TONEMAP_MODE_NEUTRAL
    elseif _G.TONEMAP_MODE_ACES ~= nil then
        z.tonemapMode = TONEMAP_MODE_ACES
    end
    z.tonemapExposure = 0.25
    if _G.BLOOM_MODE_UE ~= nil then
        z.bloomMode = BLOOM_MODE_UE
        z.bloomUEThreshold = 1.25
        z.bloomUEIntensity = 0.42
        z.bloomUESizeScale = 3.8
    end
    if _G.AMBIENT_COLOR ~= nil then z.ambientSource = AMBIENT_COLOR end
    M.zone = z

    -- 暖色主灯（略偏左上方，对照 web-demo 摄影棚）
    local kn = scene:CreateChild("KeyLight")
    kn.position = Vector3(-4.0, 7.0, -5.0)
    kn:LookAt(Vector3(0, 0, 0))
    local kl = kn:CreateComponent("Light")
    kl.lightType = LIGHT_DIRECTIONAL
    kl.color = Color(1.0, 0.94, 0.86)
    kl.brightness = 1.6
    kl.castShadows = false
    M.keyNode, M.keyLight = kn, kl

    -- 冷色轮廓辅光
    local rn = scene:CreateChild("RimLight")
    rn.position = Vector3(6.0, 3.0, 5.0)
    rn:LookAt(Vector3(0, 0, 0))
    local rl = rn:CreateComponent("Light")
    rl.lightType = LIGHT_DIRECTIONAL
    rl.color = Color(0.80, 0.86, 1.0)
    rl.brightness = 0.85
    M.rimNode, M.rimLight = rn, rl

    -- 主相机（UrhoX +Z 为朝前远离相机，相机放在 -Z 看向原点）
    local cn = scene:CreateChild("MainCamera")
    cn.position = Vector3(0, 0.8, -5.2)
    cn:LookAt(Vector3(0, 0, 0))
    local cam = cn:CreateComponent("Camera")
    cam.fov = opts.fov or 38.0
    cam.nearClip = 0.1
    cam.farClip = 120.0
    M.cameraNode, M.camera = cn, cam

    local vp = Viewport:new(scene, cam)
    renderer:SetViewport(0, vp)
    M.viewport = vp
    return scene, cam, vp
end

function M.SetBgColor(r, g, b)
    if M.zone then
        M.zone.fogColor = Color(r, g, b)
        M.zone.ambientColor = Color(r * 1.4, g * 1.4, b * 1.4)
    end
    if renderer and renderer.defaultZone then
        renderer.defaultZone.fogColor = Color(r, g, b)
    end
end

M._3dActive = true
M._bloomIntensity = 0.42

function M.SetBloom(intensity, threshold, sizeScale)
    if intensity ~= nil then M._bloomIntensity = intensity end
    if not M.zone or _G.BLOOM_MODE_UE == nil then return end
    if not M._3dActive then return end
    M.zone.bloomMode = BLOOM_MODE_UE
    if intensity ~= nil then M.zone.bloomUEIntensity = intensity end
    if threshold ~= nil then M.zone.bloomUEThreshold = threshold end
    if sizeScale ~= nil then M.zone.bloomUESizeScale = sizeScale end
end

local INFRA_NAMES = { Zone = true, MainCamera = true, KeyLight = true, RimLight = true, Audio = true, MinePreloadHolder = true, MineRigHolder = true, ShaderWarmupHolder = true }

function M.Set3DActive(active)
    local en = (active ~= false)
    M._3dActive = en
    if M.keyLight then M.keyLight.enabled = en end
    if M.rimLight then M.rimLight.enabled = en end
    if M.zone then
        if _G.BLOOM_MODE_UE ~= nil then M.zone.bloomMode = BLOOM_MODE_UE end
        M.zone.bloomUEIntensity = en and (M._bloomIntensity or 0.42) or 0.0
    end
    if M.scene then
        local kids = M.scene:GetChildren()
        if kids then
            for i = 1, #kids do
                local n = kids[i]
                if n and not INFRA_NAMES[n.name] then
                    n:SetDeepEnabled(en)
                end
            end
        end
    end
end

function M.Is3DActive()
    return M._3dActive ~= false
end

function M.ViewNorm()
    local sw, sh = graphics:GetWidth(), graphics:GetHeight()
    if M.viewport and sw > 0 and sh > 0 then
        local r = M.viewport:GetRect()
        if r and r.right > r.left and r.bottom > r.top then
            return r.left / sw, r.top / sh, (r.right - r.left) / sw, (r.bottom - r.top) / sh
        end
    end
    return 0, 0, 1, 1
end

function M.MatPBR(c, rough, metal)
    local m = Material:new()
    m:SetTechnique(0, M.Tech(TECH.pbr))
    m:SetShaderParameter("MatDiffColor", Variant(col(c)))
    m:SetShaderParameter("Metallic", Variant(metal or 0))
    m:SetShaderParameter("Roughness", Variant(rough or 0.6))
    return m
end

local METAL_SHADER = "Shaders/BLGL/Metal.shader"
function M.MatMetal(c, rough, opts)
    opts = opts or {}
    local m = Material:new()
    if m.SetSurfaceShader and m:SetSurfaceShader(METAL_SHADER) then
        if _G.CULL_CCW then m:SetCullMode(CULL_CCW) end
        local envTex = M.EnvAtlas("color")
        if envTex then m:SetSurfaceTexture("env_atlas", envTex) end
        local cc = col(c)
        m:SetShaderParameter("u_metal_color", Variant(Vector4(cc.r, cc.g, cc.b, 1.0)))
        m:SetShaderParameter("u_params", Variant(Vector4(rough or 0.14, opts.envI or 1.85, opts.light or 1.0, opts.cabinet or 0.0)))
        m:SetShaderParameter("u_env_log", Variant(Vector2(-14.0, 24.0)))
        if opts.keyDir then m:SetShaderParameter("u_key_dir", Variant(opts.keyDir)) end
        if opts.rimDir then m:SetShaderParameter("u_rim_dir", Variant(opts.rimDir)) end
        return m
    end
    return M.MatPBR(c, rough or 0.14, 0.96)
end

function M.MatAlpha(c, a, rough)
    local m = Material:new()
    m:SetTechnique(0, M.Tech(TECH.pbrAlpha))
    m:SetShaderParameter("MatDiffColor", Variant(col(c, a)))
    m:SetShaderParameter("Metallic", Variant(0))
    m:SetShaderParameter("Roughness", Variant(rough or 0.9))
    return m
end

function M.MatTex(tex, rough, metal, tint)
    local m = Material:new()
    m:SetTechnique(0, M.Tech(TECH.pbrTex))
    if tex then m:SetTexture(TU_DIFFUSE, tex) end
    m:SetShaderParameter("Metallic", Variant(metal or 0))
    m:SetShaderParameter("Roughness", Variant(rough or 0.6))
    m:SetShaderParameter("MatDiffColor", Variant(col(tint or { 1, 1, 1 })))
    return m
end

function M.MatUnlit(c)
    local m = Material:new()
    m:SetTechnique(0, M.Tech(TECH.unlit))
    m:SetShaderParameter("MatDiffColor", Variant(col(c)))
    return m
end

function M.MatUnlitTex(tex, alpha)
    local m = Material:new()
    m:SetTechnique(0, M.Tech(alpha and TECH.unlitTexAlpha or TECH.unlitTex))
    if tex then m:SetTexture(TU_DIFFUSE, tex) end
    return m
end

function M.NewImage(w, h)
    local img = Image:new()
    img:SetSize(w, h, 4)
    return img
end

function M.ImageToTexture(img, tex, srgb, nearest)
    tex = tex or Texture2D:new()
    if tex.SetSRGB then tex:SetSRGB(srgb == true) end
    if tex.SetNumLevels then tex:SetNumLevels(1) end
    if nearest and tex.SetFilterMode and _G.FILTER_NEAREST then
        tex:SetFilterMode(FILTER_NEAREST)
    elseif tex.SetFilterMode and _G.FILTER_BILINEAR then
        tex:SetFilterMode(FILTER_BILINEAR)
    end
    tex:SetData(img, false)
    return tex
end

local shadowTex = nil
function M.MakeContactShadow(parent, radius, opacity, color)
    opacity = opacity or 0.6
    if not shadowTex then
        local N = 128
        local img = M.NewImage(N, N)
        local c = Color(1, 1, 1, 0)
        for y = 0, N - 1 do
            local dy = (y + 0.5) / N * 2 - 1
            for x = 0, N - 1 do
                local dx = (x + 0.5) / N * 2 - 1
                local r = min(1, sqrt(dx * dx + dy * dy))
                local t = min(1.0, r / 0.96)
                local s = t * t * (3.0 - 2.0 * t)
                local a = (1.0 - s) ^ 1.35
                c.r, c.g, c.b, c.a = 1.0, 1.0, 1.0, a
                img:SetPixel(x, y, c)
            end
        end
        shadowTex = M.ImageToTexture(img, nil, false, false)
        if shadowTex and shadowTex.SetAddressMode and _G.COORD_U and _G.COORD_V and _G.ADDRESS_CLAMP then
            shadowTex:SetAddressMode(COORD_U, ADDRESS_CLAMP)
            shadowTex:SetAddressMode(COORD_V, ADDRESS_CLAMP)
        end
    end
    local n = parent:CreateChild("ContactShadow")
    n.scale = Vector3(radius * 2, 1, radius * 2)
    local cg = n:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local pts = {
        { -0.5, 0, -0.5, 0, 0 },
        { -0.5, 0, 0.5, 0, 1 },
        { 0.5, 0, 0.5, 1, 1 },
        { 0.5, 0, -0.5, 1, 0 },
    }
    local idx = { 1, 2, 3, 1, 3, 4 }
    for _, i in ipairs(idx) do
        local p = pts[i]
        cg:DefineVertex(Vector3(p[1], p[2], p[3]))
        cg:DefineNormal(Vector3(0, 1, 0))
        cg:DefineTexCoord(Vector2(p[4], p[5]))
    end
    cg:Commit()
    local mat = M.MatUnlitTex(shadowTex, true)
    local cr, cgCol, cb = 0.0, 0.0, 0.0
    if type(color) == "table" then
        cr, cgCol, cb = color[1] or 0.0, color[2] or 0.0, color[3] or 0.0
    end
    mat:SetShaderParameter("MatDiffColor", Variant(Color(cr, cgCol, cb, opacity)))
    cg:SetMaterial(mat)
    return n, mat
end

--- 提取节点旋转的三个世界轴（供着色器转置或直乘）
function M.WriteNodeRotParams(mat, node)
    local rot = node.worldRotation
    local rx = rot * Vector3(1, 0, 0)
    local ry = rot * Vector3(0, 1, 0)
    local rz = rot * Vector3(0, 0, 1)
    mat:SetShaderParameter("u_rot_x", Variant(rx))
    mat:SetShaderParameter("u_rot_y", Variant(ry))
    mat:SetShaderParameter("u_rot_z", Variant(rz))
end

return M
