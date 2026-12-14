-- 验证环境立方体贴图加载（复现 Gfx.loadEnvCubemap 的实际路径）
function Start()
    local ok, err = pcall(function()
        local tex = cache:GetResource("TextureCube", "Textures/Env/Studio.xml")
        if not tex then
            log:Write(LOG_ERROR, "[verify] cubemap load FAILED (nil)")
        else
            log:Write(LOG_INFO, string.format("[verify] cubemap loaded OK  name=%s size=%s fmt=%s",
                tostring(tex.name), tostring(tex.size), tostring(tex.format)))
            if tex.GetImage then
                for f = 0, 5 do
                    local okImg, img = pcall(tex.GetImage, tex, f)
                    log:Write(LOG_INFO, string.format("[verify]   face %d ok=%s img=%s", f, tostring(okImg), tostring(img)))
                end
            end
        end
    end)
    if not ok then
        log:Write(LOG_ERROR, "[verify] crashed: " .. tostring(err))
    end
    engine:Exit()
end
