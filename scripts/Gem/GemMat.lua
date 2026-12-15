-- 宝石 BLGL 材质封装（assets/Shaders/BLGL/Gem.shader）
-- 把平面数据与包体数据打包成 192×6 RGBA8 贴图（16-bit 定点编码 [-4, 4]）
local Gfx = require("Core/Gfx")

local M = {}

local floor, max, min = math.floor, math.max, math.min

M.MAX_PLANES = 192
M.MAX_INCL = 16
local SHADER_PATH = "Shaders/BLGL/Gem.shader"

local function encode16(v)
    local q = floor(max(0.0, min(65535.0, (v + 4.0) * (65535.0 / 8.0) + 0.5)))
    local hi = (q >> 8) & 255
    local lo = q & 255
    return hi / 255.0, lo / 255.0
end

local function clamp01(v)
    return max(0.0, min(1.0, v))
end

function M.Create()
    local mat = Material:new()
    local ok = mat:SetSurfaceShader(SHADER_PATH)
    if not ok then
        print("[GemMat] failed to load " .. SHADER_PATH)
    end
    if _G.CULL_CCW then mat:SetCullMode(CULL_CCW) end

    local img = Gfx.NewImage(M.MAX_PLANES, 6)
    local c = Color(0, 0, 0, 1)
    for y = 0, 5 do
        for x = 0, M.MAX_PLANES - 1 do
            img:SetPixel(x, y, c)
        end
    end

    local planeTex = Texture2D:new()
    if planeTex.SetSRGB then planeTex:SetSRGB(false) end
    if planeTex.SetNumLevels then planeTex:SetNumLevels(1) end
    if planeTex.SetFilterMode and _G.FILTER_NEAREST then planeTex:SetFilterMode(FILTER_NEAREST) end
    if planeTex.SetAddressMode and _G.COORD_U and _G.COORD_V and _G.ADDRESS_CLAMP then
        planeTex:SetAddressMode(COORD_U, ADDRESS_CLAMP)
        planeTex:SetAddressMode(COORD_V, ADDRESS_CLAMP)
    end
    planeTex:SetData(img, false)

    mat:SetSurfaceTexture("plane_tex", planeTex)
    local envTex = Gfx.EnvAtlas("contrast")
    if envTex then mat:SetSurfaceTexture("env_atlas", envTex) end

    local inst = {
        mat = mat,
        img = img,
        tex = planeTex,
        numPlanes = 0,
        numIncl = 0,
        envI = 1.0,
        light = 1.0,
        frostLod = 5.5,
        cloud = 0.0,
        edge = 0.0,
        seed = 0.37,
        maxBounces = 6,
        outputMode = 0,
    }
    M.SyncParams(inst)
    return inst
end

function M.SyncParams(inst)
    local m = inst.mat
    m:SetShaderParameter("u_params", Variant(Vector4(inst.numPlanes, inst.numIncl, inst.envI, inst.light)))
    m:SetShaderParameter("u_params2", Variant(Vector4(inst.frostLod, inst.cloud, inst.edge, inst.seed)))
    m:SetShaderParameter("u_params3", Variant(Vector4(inst.maxBounces, inst.outputMode, -14.0, 24.0)))
    m:SetShaderParameter("u_phenom", Variant(Vector4(0.0, 0.0, 0.0, 0.0)))
    m:SetShaderParameter("u_lab", Variant(Vector4(0.0, 0.0, 0.0, 0.0)))
end

function M.SetEnvKind(inst, isContrast)
    local envTex = Gfx.EnvAtlas(isContrast and "contrast" or "color")
    if envTex then inst.mat:SetSurfaceTexture("env_atlas", envTex) end
end

function M.UploadPlanes(inst, planes, polish, highlight)
    local img = inst.img
    local count = min(M.MAX_PLANES, #planes)
    local cHi, cLo, cInfo = Color(0, 0, 0, 1), Color(0, 0, 0, 1), Color(1, 0, 0, 1)
    for i = 1, count do
        local p = planes[i]
        local x = i - 1
        cHi.r, cLo.r = encode16(p.n.x)
        cHi.g, cLo.g = encode16(p.n.y)
        cHi.b, cLo.b = encode16(p.n.z)
        cHi.a, cLo.a = encode16(p.d)
        img:SetPixel(x, 0, cHi)
        img:SetPixel(x, 1, cLo)

        cInfo.r = clamp01(polish[i] ~= nil and polish[i] or 1.0)
        cInfo.g = clamp01(highlight[i] or 0.0)
        cInfo.b = 0.0
        cInfo.a = 1.0
        img:SetPixel(x, 2, cInfo)
    end
    inst.numPlanes = count
    inst.tex:SetData(img, false)
    M.SyncParams(inst)
end

function M.UploadInclusions(inst, spheres, colors, count)
    local img = inst.img
    local n = min(M.MAX_INCL, count or 0)
    local cHi, cLo, cCol = Color(0, 0, 0, 1), Color(0, 0, 0, 1), Color(1, 1, 1, 0.5)
    for i = 1, n do
        local s = spheres[i]
        local col = colors[i]
        local x = i - 1
        cHi.r, cLo.r = encode16(s[1])
        cHi.g, cLo.g = encode16(s[2])
        cHi.b, cLo.b = encode16(s[3])
        cHi.a, cLo.a = encode16(s[4])
        img:SetPixel(x, 3, cHi)
        img:SetPixel(x, 4, cLo)

        cCol.r = clamp01(col[1])
        cCol.g = clamp01(col[2])
        cCol.b = clamp01(col[3])
        cCol.a = clamp01((col[4] + 2.0) * 0.25)
        img:SetPixel(x, 5, cCol)
    end
    inst.numIncl = n
    inst.tex:SetData(img, false)
    M.SyncParams(inst)
end

return M
