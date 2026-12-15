-- 冒烟测试公共部分：装桩、启动游戏、逐帧推进、按环节等待。
-- 用法（仓库根目录）：lua tests/smoke_xxx.lua
package.path = "tests/?.lua;scripts/?.lua;" .. package.path

local E = require("stub/engine")
local UI = require("stub/ui")
package.loaded["urhox-libs/UI"] = UI

local H = { E = E, UI = UI, T = UI._test, t = 0, frames = 0, errors = {} }

-- 游戏里 pcall 后 print 的错误都收集起来，测试结束统一判失败
local rawPrint = print
H.quiet = os.getenv("QUIET") == "1"
print = function(...)
    local parts = {}
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring(select(i, ...)) end
    local line = table.concat(parts, " ")
    if line:find("error", 1, true) and (line:find("^%[App") or line:find("^%[Main") or line:find("^%[")) then
        H.errors[#H.errors + 1] = line
    end
    if not H.quiet then rawPrint(line) end
end
H.rawPrint = rawPrint

local evData = { TimeStep = { GetFloat = function() return H.dt end } }
H.dt = 1 / 60

function H.boot(args)
    H.args = args or {}
    GetArguments = function() return H.args end
    dofile("scripts/main.lua")
    Start()
    H.App = require("App")
    H.Store = require("Core/Store")
    H.Gfx = require("Core/Gfx")
    H.Task = require("Core/Task")
    H.T.render()
    return H
end

function H.frame(dt)
    H.dt = dt or (1 / 60)
    HandleUpdate("Update", evData)
    H.T.render()
    H.t = H.t + H.dt
    H.frames = H.frames + 1
end

function H.run(sec, dt)
    dt = dt or (1 / 60)
    local n = math.max(1, math.floor(sec / dt + 0.5))
    for _ = 1, n do H.frame(dt) end
end

function H.runUntil(pred, maxSec, what)
    local t = 0
    while not pred() do
        H.frame()
        t = t + 1 / 60
        if t > (maxSec or 10) then error("timeout waiting for " .. (what or "condition"), 2) end
    end
    return t
end

function H.waitStage(name, maxSec)
    H.runUntil(function() return H.App.curName == name and not H.App.busy and H.App.fade < 0.01 end, maxSec or 5, "stage " .. name)
    H.run(0.1)
end

function H.check(cond, msg) if not cond then error("CHECK FAILED: " .. msg, 2) end end

function H.drawnContains(s)
    for _, t in ipairs(E.drawnTexts) do if t:find(s, 1, true) then return true end end
    return false
end
function H.clearTexts() E.drawnTexts = {} end

function H.report()
    local ks = {}
    for k, n in pairs(E.unknown) do ks[#ks + 1] = k end
    table.sort(ks)
    if #ks > 0 then rawPrint("unknown engine members: " .. table.concat(ks, ", ")) end
    ks = {}
    for k in pairs(UI._warn) do ks[#ks + 1] = k end
    table.sort(ks)
    if os.getenv("UIWARN") == "1" then for _, k in ipairs(ks) do rawPrint("ui warn: " .. k) end end
    if #H.errors > 0 then
        rawPrint("GAME ERRORS:")
        for _, e in ipairs(H.errors) do rawPrint("  " .. e) end
        os.exit(1)
    end
    rawPrint("OK, no game errors")
end

return H
