-- 探测：用 graphics:GetFormat 取格式常量，验证运行时构建 cubemap
function Start()
    local ok, err = pcall(function()
        for _, n in ipairs({ "RGBA8", "RGB8", "RGBA", "RGB", "r8g8b8a8", "R8G8B8A8" }) do
            local okF, f = pcall(function() return graphics:GetFormat(n) end)
            if okF then
                log:Write(LOG_INFO, string.format("[probe] GetFormat(%s) -> %s", n, tostring(f)))
            end
        end
        local img = cache:GetResource("Image", "Textures/Env/Studio_PosX.png")
        log:Write(LOG_INFO, string.format("[probe] image comps=%s w=%s h=%s", tostring(img.components), tostring(img.width), tostring(img.height)))
        -- 用第一张图自带的格式做基准
        local fmt = graphics:GetFormat("RGB8") or graphics:GetFormat("RGBA8")
        log:Write(LOG_INFO, "[probe] using fmt=" .. tostring(fmt))
        local tex = TextureCube:new()
        local okSize, r1 = pcall(function() return tex:SetSize(256, fmt, TEXTURE_STATIC, 1) end)
        log:Write(LOG_INFO, "[probe] SetSize ok=" .. tostring(okSize) .. " ret=" .. tostring(r1))
        local faces = { "PosX", "NegX", "PosY", "NegY", "PosZ", "NegZ" }
        for i, f in ipairs(faces) do
            local im = cache:GetResource("Image", "Textures/Env/Studio_" .. f .. ".png")
            local okD, rd = pcall(function() return tex:SetData(i - 1, im, false) end)
            log:Write(LOG_INFO, string.format("[probe] SetData %s ok=%s ret=%s", f, tostring(okD), tostring(rd)))
        end
    end)
    if not ok then
        log:Write(LOG_ERROR, "[probe] crashed: " .. tostring(err))
    end
    engine:Exit()
end
