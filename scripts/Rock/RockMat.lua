-- 岩石材质封装：主 PBR 岩石（微凹凸+潮湿反光+云母闪光）与强光透视半透灰壳
local M = {}

local ROCK_SHADER = "Shaders/BLGL/Rock.shader"
local GHOST_SHADER = "Shaders/BLGL/RockGhost.shader"

function M.Create(opts)
    opts = opts or {}
    local mat = Material:new()
    if not mat:SetSurfaceShader(ROCK_SHADER) then
        print("[RockMat] failed to load " .. ROCK_SHADER)
    end
    if _G.CULL_CCW then mat:SetCullMode(CULL_CCW) end
    mat:SetShaderParameter("u_scale", Variant(opts.scale or 5.5))
    mat:SetShaderParameter("u_bump", Variant(opts.bump or 0.28))
    mat:SetShaderParameter("u_roughness", Variant(opts.rough or 0.86))
    mat:SetShaderParameter("u_wet_darken", Variant(opts.wetDarken or 0.54))
    mat:SetShaderParameter("u_sparkle", Variant(opts.sparkle or 0.35))

    local ghost = Material:new()
    if not ghost:SetSurfaceShader(GHOST_SHADER) then
        print("[RockMat] failed to load " .. GHOST_SHADER)
    end
    if _G.CULL_CCW then ghost:SetCullMode(CULL_CCW) end
    ghost:SetShaderParameter("u_alpha", Variant(opts.ghostAlpha or 0.22))

    return { opaque = mat, ghost = ghost }
end

return M
