local H = dofile("tests/harness.lua")
local stage = arg[1] or "home"
H.boot({ "-stage=" .. stage })
H.run(tonumber(arg[2] or "2"))
H.rawPrint("stage now:", H.App.curName)
H.report()
