-- 微镶台全流程：选金 → 补包 → 间色排石（红宝 / 钻石）→ 压珠两圈 → 鉴定
-- 用法：lua tests/flows/run.lua multi [停在 choose|pave|bead|reveal]
-- 也可作 capture.lua 的脚本参数（环境变量 MULTI_STOP 指定停在哪一步）
return function(H, stopAt)
    stopAt = stopAt or os.getenv("MULTI_STOP") or "reveal"
    local UI = require("urhox-libs/UI")
    local T = UI._test
    local Kit = require("Gui/Kit")
    local Store = require("Core/Store")
    local MultiData = require("Data/MultiData")
    local Mod = require("Stages/MultiSet")
    local E = H.E

    local function stageS()
        for i = 1, 60 do
            local n, v = debug.getupvalue(Mod.Update, i)
            if not n then break end
            if n == "S" then return v end
        end
    end
    local function clickPrefix(pfx)
        local hit
        T.walk(UI._root, function(w)
            if not hit and w.__name == "BaoSkinButton" and type(w.text) == "string" and w.text:sub(1, #pfx) == pfx and T.shown(w) then hit = w end
        end)
        if not hit then error("no visible button starting with '" .. pfx .. "'", 2) end
        if hit.disabled then error("button '" .. hit.text .. "' disabled", 2) end
        hit.props.onClick(hit, { x = 0, y = 0 })
        return hit
    end
    local function canvasXY(wp)
        local cv = T.canvas()
        local l = cv:GetAbsoluteLayout()
        local sx, sy = Kit.WorldToCanvas(wp, l.w, l.h)
        return l.x + sx, l.y + sy
    end
    local function tapSeat(S, i)
        local x, y = canvasXY(S.pave:SeatWorld(i))
        T.down(x, y); H.frame(); T.up(x, y); H.frame()
    end

    H.waitStage("multiset", 5)
    Store.state.money = 60000
    Store.state.melee = { ruby = 6 }
    T.click("铂金"); H.run(0.1)
    T.click("18K金"); H.run(0.1)
    H.check(H.drawnContains("一圈 36 节 · 每节一颗 2.4 mm 配石"), "choose hint")
    if stopAt == "choose" then return end

    clickPrefix("开始排石")
    H.run(0.2)
    local S = stageS()
    H.check(S and S.phase == "pave", "pave phase")
    -- 补两包钻石、一包红宝
    clickPrefix("钻石"); clickPrefix("补一包"); clickPrefix("补一包")
    clickPrefix("红宝"); clickPrefix("补一包")
    H.check(MultiData.Count(Store.state, "diamond") == 24 and MultiData.Count(Store.state, "ruby") == 18, "packs bought")
    -- 间色：奇数红宝，偶数钻石（点石座）
    for i = 1, S.pave.n, 2 do tapSeat(S, i) end
    clickPrefix("钻石")
    for i = 2, S.pave.n, 2 do tapSeat(S, i) end
    H.run(0.4)
    H.clearTexts(); H.run(0.05)
    H.rawPrint("pave:", S.pave:FilledCount() .. "/" .. S.pave.n, S.ev and S.ev.word)
    H.check(S.pave:FilledCount() == S.pave.n, "all seats filled by taps")
    H.check(S.ev and S.ev.word == "间色成章", "alternating pattern recognised")
    -- 换一座再换回（点同色取下）
    tapSeat(S, 2)
    H.check(S.pave:Get(2) == nil, "tap same species removes")
    tapSeat(S, 2)
    if stopAt == "pave" then return end

    local money0 = Store.state.money
    clickPrefix("压珠固石")
    H.run(0.1)
    H.check(S.phase == "bead", "bead phase")
    H.check(money0 - Store.state.money == 520, "gold metal charged at bead start")
    H.check(MultiData.Count(Store.state, "diamond") == 24 - 18 and MultiData.Count(Store.state, "ruby") == 0, "melee consumed")
    -- 沿一圈慢慢划（每座 6 帧 ≈ 每秒 10 座），两圈左右压完
    local laps = 0
    while S.phase == "bead" and laps < 4 do
        local x0, y0 = canvasXY(S.pave:SeatWorld(1))
        T.down(x0, y0)
        for i = 1, S.pave.n do
            local a = S.pave:SeatWorld(i)
            local b = S.pave:SeatWorld((i % S.pave.n) + 1)
            for k = 1, 6 do
                if S.phase ~= "bead" then break end
                local x, y = canvasXY(a:Lerp(b, k / 6))
                T.move(x, y)
                H.frame()
            end
        end
        T.up()
        H.frame()
        laps = laps + 1
        if stopAt == "bead" and laps == 1 then
            H.clearTexts(); H.run(0.05)
            return
        end
    end
    H.rawPrint("bead laps:", laps, "craft", string.format("%.2f", S.ctl:Craft()))
    H.waitStage("reveal", 6)
    H.run(1.0)
    H.check(H.drawnContains("配石") and H.drawnContains("镶工"), "reveal shows multi facts")
    H.rawPrint("reveal stage ok")
end
