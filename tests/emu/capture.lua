-- 开发用：在测试桩里启动游戏进入指定环节，推进若干秒后把 3D 场景导出成 JSON（tests/emu/render.js 渲染）。
-- 用法（仓库根目录）：lua tests/emu/capture.lua <输出.json> <环节> [秒数=2] [宽=390] [高=844] [脚本.lua]
-- 脚本.lua（可选）：dofile 后得到 function(H)，在导出前对环节做操作（点按钮、模拟拖拽等）
local out = arg[1] or "scene.json"
local stage = arg[2] or "home"
local sec = tonumber(arg[3] or "2")
local W, Hh = tonumber(arg[4] or "390"), tonumber(arg[5] or "844")
local script = arg[6]
local E = require("tests.stub.engine")
package.loaded["stub/engine"] = E
E.capture = true
E.screenW, E.screenH = W, Hh
local H = dofile("tests/harness.lua")
H.boot({ "-stage=" .. stage })
H.run(sec)
if script and script ~= "" then
    local fn = dofile(script)
    fn(H)
end
local Dump = require("stub/dump")
local n = Dump.Dump(out, H.Gfx.camera)
H.rawPrint("dumped", out, "images", n, "stage", H.App.curName)
H.report()
