-- 光环镶全流程（起版镶嵌）：选光环 → 落石 → 压爪 → 排配石（一键铺满钻石）→ 沿光环压珠 → 鉴定
-- 用法：lua tests/flows/run.lua halo [停在 choose|pave|bead|reveal]
-- 也可作 capture.lua 的脚本参数（环境变量 HALO_STOP 指定停在哪一步）
return function(H, stopAt)
    stopAt = stopAt or os.getenv("HALO_STOP") or "reveal"
    local UI = require("urhox-libs/UI")
    local T = UI._test
    local Kit = require("Gui/Kit")
    local Store = require("Core/Store")
    local MultiData = require("Data/MultiData")
    local Mod = require("Stages/Setting")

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

    H.waitStage("setting", 5)
    Store.state.money = 60000
    local S = stageS()
    local base = MultiData.Count(Store.state, "diamond")
    H.check(MultiData.Total(Store.state) > 0, "byproduct melee granted on enter")
    Store.state.melee.diamond = base + 4
    clickPrefix("光环镶")
    H.run(0.2)
    H.check(S.pave ~= nil, "halo preview built")
    H.rawPrint("halo seats:", S.pave.n, string.format("R=%.2fmm seat=%.2fmm", S.pave.R, S.pave.seatR))
    T.click("铂金"); H.run(0.1)
    if stopAt == "choose" then return end

    clickPrefix("落石入托")
    H.run(1.0)
    -- 压爪：点画布
    local cv = T.canvas()
    local l = cv:GetAbsoluteLayout()
    for _ = 1, 8 do
        if S.phase ~= "prong" then break end
        T.down(l.x + l.w * 0.5, l.y + l.h * 0.45); H.frame()
        T.up(l.x + l.w * 0.5, l.y + l.h * 0.45)
        H.run(0.3)
    end
    H.run(0.6)
    H.check(S.phase == "pave", "pave phase after prongs")
    -- 钻石不够一圈：先铺满看提示，再补一包重铺
    clickPrefix("钻石")
    clickPrefix("一键铺满")
    H.run(0.3)
    if S.pave:FilledCount() < S.pave.n then
        clickPrefix("补一包")
        clickPrefix("一键铺满")
        H.run(0.3)
    end
    H.clearTexts(); H.run(0.05)
    H.check(S.pave:FilledCount() == S.pave.n, "halo filled")
    H.rawPrint("pave:", S.hintMain)
    if stopAt == "pave" then return end

    T.click("压珠固石")
    H.run(0.1)
    H.check(S.phase == "bead", "bead phase")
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
    H.rawPrint("bead laps:", laps, "craft", string.format("%.2f", S.paveCtl:Craft()))
    H.waitStage("reveal", 6)
    H.run(1.0)
    H.check(H.drawnContains("配石") and H.drawnContains("镶工"), "reveal shows halo facts")
    H.rawPrint("reveal stage ok")
end
