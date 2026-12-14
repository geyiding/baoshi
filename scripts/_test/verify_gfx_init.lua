-- 验证 Gfx.Init 全流程（含 zone 贴图赋值），确认启动路径无 cubemap 报错
local Gfx = require("Core/Gfx")

function Start()
    local ok, err = pcall(function()
        Gfx.Init({})
        local z = Gfx.zone
        log:Write(LOG_INFO, string.format("[verify] Gfx.Init OK zone=%s zoneTexture=%s envSpecTexture=%s",
            tostring(z), tostring(z and z.zoneTexture), tostring(z and z.envSpecTexture)))
        if z and z.zoneTexture and z.envSpecTexture then
            log:Write(LOG_INFO, "[verify] ALL PASS")
        else
            log:Write(LOG_ERROR, "[verify] zone textures not assigned")
        end
    end)
    if not ok then
        log:Write(LOG_ERROR, "[verify] crashed: " .. tostring(err))
    end
    engine:Exit()
end
