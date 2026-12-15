-- 应用路由：环节注册、平滑切幕与当前加工会话
local Task = require("Core/Task")
local Audio = require("Core/Audio")

local M = {}

M.session = nil
M.stages = {}
M.cur = nil
M.curName = nil
M.fade = 0
M.w, M.h = 390, 844
M.busy = false

---@type fun(name:string)|nil
M.onEnter = nil

function M.Register(name, stage)
    M.stages[name] = stage
    stage.name = name
end

M.errCount = 0

local function logErr(tag, err)
    M.errCount = M.errCount + 1
    if M.errCount <= 5 or M.errCount % 60 == 0 then
        print(string.format("[App:%s] error (#%d): %s", tag, M.errCount, tostring(err)))
    end
end

local function enter(name, data)
    local st = M.stages[name]
    if not st then
        print("[App] unknown stage: " .. tostring(name))
        return
    end
    M.cur, M.curName = st, name
    if M.onEnter then pcall(M.onEnter, name) end
    if st.page then st.page:SetVisible(true) end
    local ok, err = pcall(st.Enter, data or {})
    if not ok then logErr("Enter:" .. tostring(name), err) end
end

local function leave()
    local st = M.cur
    local prevName = M.curName
    if not st then return end
    Task.Cancel(prevName)
    Audio.StopLoops()
    if st.Exit then
        local ok, err = pcall(st.Exit)
        if not ok then logErr("Exit:" .. tostring(prevName), err) end
    end
    if st.page then st.page:SetVisible(false) end
    M.cur, M.curName = nil, nil
end

function M.Goto(name, data, instant)
    if M.busy then return end
    if instant or not M.cur then
        leave()
        enter(name, data)
        return
    end
    M.busy = true
    Task.Run("_router", function()
        Task.Tween(0.10, function(k) M.fade = k end)
        local ok, err = pcall(function()
            leave()
            enter(name, data)
        end)
        if not ok then logErr("Goto:" .. tostring(name), err) end
        Task.Frame()
        M.busy = false
        Task.Tween(0.14, function(k) M.fade = 1 - k end)
    end)
end

function M.Update(dt)
    if M.cur and M.cur.Update then
        local ok, err = pcall(M.cur.Update, dt)
        if not ok then
            logErr("Update:" .. tostring(M.curName), err)
        end
    end
end

function M.SetSize(w, h)
    if w > 0 and h > 0 and (math.abs(w - M.w) > 0.5 or math.abs(h - M.h) > 0.5) then
        M.w, M.h = w, h
        if M.cur and M.cur.Resize then
            M.cur.Resize()
        end
    end
end

return M
