-- 3D 场景与材质工具：单场景、主相机、Zone（Studio.xml 立方体反射）、主副灯与摄影棚图集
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

local ENV_FACES = {
    "Textures/Env/Studio_PosX.png",
    "Textures/Env/Studio_NegX.png",
    "Textures/Env/Studio_PosY.png",
    "Textures/Env/Studio_NegY.png",
    "Textures/Env/Studio_PosZ.png",
    "Textures/Env/Studio_NegZ.png",
}

local function loadEnvCubemap()
    if _G.TextureCube and _G.TextureCube.new then
        local tex = TextureCube:new()
        if tex.SetSRGB then tex:SetSRGB(true) end
        for i = 1, #ENV_FACES do
            local img = cache:GetResource("Image", ENV_FACES[i])
            if not img then return nil end
            tex:SetData(i - 1, img, false)
        end
        return tex
    end
    return nil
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
    end
    if _G.TONEMAP_MODE_ACES ~= nil then z.tonemapMode = TONEMAP_MODE_ACES end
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
    kl.castShadows = true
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

function M.MatPBR(c, rough, metal)
    local m = Material:new()
    m:SetTechnique(0, M.Tech(TECH.pbr))
    m:SetShaderParameter("MatDiffColor", Variant(col(c)))
    m:SetShaderParameter("Metallic", Variant(metal or 0))
    m:SetShaderParameter("Roughness", Variant(rough or 0.6))
    return m
end

function M.MatMetal(c, rough)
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
function M.MakeContactShadow(parent, radius, opacity)
    opacity = opacity or 0.6
    if not shadowTex then
        local N = 128
        local img = M.NewImage(N, N)
        local c = Color(0, 0, 0, 0)
        for y = 0, N - 1 do
            local dy = (y + 0.5) / N * 2 - 1
            for x = 0, N - 1 do
                local dx = (x + 0.5) / N * 2 - 1
                local r = min(1, sqrt(dx * dx + dy * dy))
                local a
                if r < 0.35 then
                    a = 0.9 - (r / 0.35) * 0.35
                elseif r < 0.7 then
                    a = 0.55 - ((r - 0.35) / 0.35) * 0.40
                else
                    a = 0.15 * max(0, 1 - (r - 0.7) / 0.3)
                end
                c.a = a * opacity
                img:SetPixel(x, y, c)
            end
        end
        shadowTex = M.ImageToTexture(img, nil, false, false)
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
    cg:SetMaterial(M.MatUnlitTex(shadowTex, true))
    return n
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
