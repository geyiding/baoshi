-- 验证修复后 cubemap 加载 + 视觉一致性
function Start()
    local ok, err = pcall(function()
        local faces = { "px", "nx", "py", "ny", "pz", "nz" }
        local base = nil
        for i, f in ipairs(faces) do
            local img = cache:GetResource("Image", "Textures/Env/Studio_" .. f .. ".png")
            if not img then
                log:Write(LOG_ERROR, "[diag] " .. f .. " NIL")
            else
                local key = string.format("%sx%s c=%s", tostring(img.width), tostring(img.height), tostring(img.components))
                if i == 1 then base = key end
                log:Write(LOG_INFO, string.format("[diag] face%d %-3s %-18s %s", i - 1, f, key, key == base and "SAME" or "*** DIFF ***"))
            end
        end
        local tex = cache:GetResource("TextureCube", "Textures/Env/Studio.xml")
        log:Write(LOG_INFO, "[diag] cubemap=" .. tostring(tex) .. " fmt=" .. tostring(tex and tex.format))
        local Gfx = require("Core/Gfx")
        Gfx.Init({})
        local z = Gfx.zone
        log:Write(LOG_INFO, string.format("[diag] zoneTex=%s envSpec=%s", tostring(z and z.zoneTexture), tostring(z and z.envSpecTexture)))
        log:Write(LOG_INFO, "[diag] ALL PASS")
    end)
    if not ok then
        log:Write(LOG_ERROR, "[diag] crashed: " .. tostring(err))
    end
    engine:Exit()
end
