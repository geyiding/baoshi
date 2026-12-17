-- 岩石材质封装：主 PBR 岩石（微凹凸+潮湿反光+云母闪光）与强光透视半透灰壳
local M = {}

local ROCK_SHADER = "Shaders/BLGL/Rock.shader"
local GHOST_SHADER = "Shaders/BLGL/RockGhost.shader"

local matCache = {}

function M.Create(opts)
    opts = opts or {}
    local scale = opts.scale or 5.5
    local bump = opts.bump or 0.28
    local rough = opts.rough or 0.86
    local wetDarken = opts.wetDarken or 0.54
    local sparkle = opts.sparkle or 0.35
    local ghostAlpha = opts.ghostAlpha or 0.22
    local hardRock = opts.hardRock or 0.0
    local strata = opts.strata or 0.0
    local crease = opts.crease or 0.0
    local crack = opts.crack or 0.0
    local key = string.format("%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f|%.2f",
        scale, bump, rough, wetDarken, sparkle, ghostAlpha, hardRock, strata, crease, crack)
    if matCache[key] then return matCache[key] end

    local mat = Material:new()
    if not mat:SetSurfaceShader(ROCK_SHADER) then
        print("[RockMat] failed to load " .. ROCK_SHADER)
    end
    if _G.CULL_CCW then mat:SetCullMode(CULL_CCW) end
    mat:SetShaderParameter("u_scale", Variant(scale))
    mat:SetShaderParameter("u_bump", Variant(bump))
    mat:SetShaderParameter("u_roughness", Variant(rough))
    mat:SetShaderParameter("u_wet_darken", Variant(wetDarken))
    mat:SetShaderParameter("u_sparkle", Variant(sparkle))
    mat:SetShaderParameter("u_hard_rock", Variant(hardRock))
    mat:SetShaderParameter("u_strata_strength", Variant(strata))
    mat:SetShaderParameter("u_crease_strength", Variant(crease))
    mat:SetShaderParameter("u_crack_strength", Variant(crack))

    local ghost = Material:new()
    if not ghost:SetSurfaceShader(GHOST_SHADER) then
        print("[RockMat] failed to load " .. GHOST_SHADER)
    end
    if _G.CULL_CCW then ghost:SetCullMode(CULL_CCW) end
    ghost:SetShaderParameter("u_alpha", Variant(ghostAlpha))

    matCache[key] = { opaque = mat, ghost = ghost }
    return matCache[key]
end

return M
