-- 跑一段玩法流程脚本：lua tests/flows/run.lua <流程名> [参数]
local name = arg[1] or "carve"
local H = dofile("tests/harness.lua")
local boot = { carve = "jadecarve", multi = "multiset", halo = "setting" }
H.boot({ "-stage=" .. (boot[name] or name) })
H.run(0.5)
local fn = dofile("tests/flows/" .. name .. ".lua")
fn(H, arg[2])
H.rawPrint("stage now:", H.App.curName)
H.report()
