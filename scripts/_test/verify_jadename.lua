-- 验证 JadeName 在三种成品下的调用（复现 goReveal 的实际参数结构）
local JadeData = require("Data/JadeData")

local function check(kind, hue, zhong, green, metal)
    local rec = { hue = hue, zhong = zhong, green = green, product = kind, metal = metal }
    local ok, name = pcall(JadeData.JadeName, rec)
    if not ok then
        log:Write(LOG_ERROR, "[verify] FAIL kind=" .. tostring(kind) .. " err=" .. tostring(name))
        return false
    end
    log:Write(LOG_INFO, string.format("[verify] OK kind=%s -> %q", kind, name))
    return true
end

function Start()
    local ok, err = pcall(function()
        local pass = true
        -- 三种成品 × 有/无 metal
        pass = check("bangle", "green", 0.9, 0.8, nil) and pass
        pass = check("buckle", "green", 0.5, 0.3, nil) and pass
        pass = check("cabochon", "green", 0.7, 0.5, "gold") and pass
        pass = check("cabochon", "green", 0.7, 0.5, nil) and pass
        pass = check("buckle", "none", 0.4, 0.0, nil) and pass
        pass = check("bangle", "lavender", 0.95, 0.6, nil) and pass
        -- 走一遍完整 rough 流程，确保真实数据下不再 nil
        local rough = JadeData.MakeJadeRough(421, { zhong = 0.78, hue = "green", colorAmt = 0.72 })
        for _, kind in ipairs({ "bangle", "buckle", "cabochon" }) do
            local okName, name = pcall(JadeData.JadeName, {
                hue = rough.hue, zhong = rough.zhong, green = 0.74,
                product = kind, metal = (kind == "cabochon") and "gold" or nil,
            })
            if not okName then
                log:Write(LOG_ERROR, "[verify] FAIL rough flow kind=" .. kind .. " err=" .. tostring(name))
                pass = false
            else
                log:Write(LOG_INFO, string.format("[verify] OK rough flow kind=%s -> %q", kind, name))
            end
        end
        if pass then
            log:Write(LOG_INFO, "[verify] ALL PASS")
        else
            log:Write(LOG_ERROR, "[verify] SOME FAILED")
        end
    end)
    if not ok then
        log:Write(LOG_ERROR, "[verify] crashed: " .. tostring(err))
    end
    engine:Exit()
end
