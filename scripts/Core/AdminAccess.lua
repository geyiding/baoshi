-- 隐藏管理员鉴权（Fail-Closed）：仅白名单 TapTap UID 或本地 -admin-preview=true 可见
local M = {}

local ADMIN_USER_IDS = {
    ["366429660"] = true,
    ["51273782"] = true,
    ["1790338816"] = true,
    ["675344608"] = true,
}

local function validId(value)
    if type(value) ~= "string" and type(value) ~= "number" then return nil end
    if type(value) == "number" and (value ~= value or value <= 0 or math.floor(value) ~= value) then
        return nil
    end
    local id = type(value) == "number" and string.format("%d", value) or tostring(value)
    if not id:match("^[1-9]%d*$") then return nil end
    return id
end

local function hasLocalPreviewFlag()
    local ok, args = pcall(function()
        return type(GetArguments) == "function" and GetArguments() or nil
    end)
    if not ok or type(args) ~= "table" then return false end
    for _, arg in ipairs(args) do
        if arg == "-admin-preview=true" then
            return true
        end
    end
    return false
end

function M.GetCurrentUserId()
    local okFn, getter = pcall(function() return GetUserId end)
    if okFn and type(getter) == "function" then
        local ok, value = pcall(getter)
        return ok and validId(value) or nil
    end
    local okCloud, cloud = pcall(function() return clientCloud end)
    if okCloud and cloud ~= nil then
        local ok, value = pcall(function() return cloud.userId end)
        return ok and validId(value) or nil
    end
    local okComm, comm = pcall(function() return common end)
    if okComm and type(comm) == "table" and type(comm.get_user_id) == "function" then
        local ok, value = pcall(comm.get_user_id)
        return ok and validId(value) or nil
    end
    return nil
end

function M.IsAdmin()
    local uid = M.GetCurrentUserId()
    if uid ~= nil then
        return ADMIN_USER_IDS[uid] == true
    end
    return hasLocalPreviewFlag()
end

return M
