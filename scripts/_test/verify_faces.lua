-- 逐面检查 Image 加载后的实际尺寸/通道数/格式，定位哪一面与其他不一致
function Start()
    local ok, err = pcall(function()
        local faces = { "PosX", "NegX", "PosY", "NegY", "PosZ", "NegZ" }
        for i, f in ipairs(faces) do
            local path = "Textures/Env/Studio_" .. f .. ".png"
            local img = cache:GetResource("Image", path)
            if not img then
                log:Write(LOG_ERROR, "[verify] " .. f .. " IMAGE NIL")
            else
                log:Write(LOG_INFO, string.format("[verify] face%d %-5s w=%s h=%s comps=%s",
                    i - 1, f, tostring(img.width), tostring(img.height), tostring(img.components)))
            end
        end
        -- 再看 cubemap 加载
        local tex = cache:GetResource("TextureCube", "Textures/Env/Studio.xml")
        log:Write(LOG_INFO, "[verify] cubemap=" .. tostring(tex))
    end)
    if not ok then
        log:Write(LOG_ERROR, "[verify] crashed: " .. tostring(err))
    end
    engine:Exit()
end
