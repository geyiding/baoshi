-- 协程任务调度：支持延时、缓动、条件等待，切换环节时整组取消
local M = {}

local list = {}

local function resume(e, dt)
    local ok, err = coroutine.resume(e.co, dt)
    if not ok then
        print("[Task] error in '" .. tostring(e.group) .. "': " .. tostring(err))
        print(debug.traceback(e.co))
    end
    return coroutine.status(e.co) ~= "dead"
end

---@param group string
---@param fn function
function M.Run(group, fn)
    local e = { co = coroutine.create(fn), group = group, dead = false }
    if resume(e, 0) then
        list[#list + 1] = e
    end
end

function M.Update(dt)
    local i = 1
    while i <= #list do
        local e = list[i]
        if e.dead or not resume(e, dt) then
            table.remove(list, i)
        else
            i = i + 1
        end
    end
end

function M.Cancel(group)
    for _, e in ipairs(list) do
        if e.group == group then
            e.dead = true
        end
    end
end

function M.Count()
    return #list
end

function M.Frame()
    return coroutine.yield()
end

function M.Sleep(sec)
    local t = 0
    while t < sec do
        t = t + coroutine.yield()
    end
end

function M.Tween(dur, fn, ease)
    local t = 0
    fn(ease and ease(0) or 0)
    while t < dur do
        t = t + coroutine.yield()
        local k = math.min(1, dur > 0 and (t / dur) or 1)
        fn(ease and ease(k) or k)
    end
    fn(ease and ease(1) or 1)
end

function M.WaitUntil(pred)
    while not pred() do
        coroutine.yield()
    end
end

return M
