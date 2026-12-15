-- 雕件全流程脚本：构思（换题材 / 拖摆位 / 翻面）→ 开坯 → 粗雕 + 精雕扫面 → 抛光 → 鉴定
-- 用法：lua tests/flows/run.lua carve [停在 design|carve|polish|reveal]
-- 也可作 capture.lua 的脚本参数（环境变量 CARVE_STOP 指定停在哪一步）
return function(H, stopAt)
    stopAt = stopAt or os.getenv("CARVE_STOP") or "reveal"
    local UI = require("urhox-libs/UI")
    local T = UI._test
    local Kit = require("Gui/Kit")
    local CarveData = require("Data/CarveData")

    local E = H.E
    local function findNode(n, name)
        if n.name == name then return n end
        for _, c in ipairs(n:GetChildren()) do
            local f = findNode(c, name)
            if f then return f end
        end
        return nil
    end
    local function canvasXY(lx, ly, lz)
        local cv = T.canvas()
        local l = cv:GetAbsoluteLayout()
        local node = findNode(H.Gfx.scene, "Carving")
        H.check(node ~= nil, "carving node exists")
        local wp = node:LocalToWorld(Vector3(lx, ly, lz))
        local sx, sy = Kit.WorldToCanvas(wp, l.w, l.h)
        return l.x + sx, l.y + sy
    end
    local function textMatch(pat)
        for _, t in ipairs(E.drawnTexts) do
            local m = t:match(pat)
            if m then return m end
        end
        return nil
    end

    H.waitStage("jadecarve", 5)
    H.check(H.drawnContains("估价"), "design card shows estimate")
    -- 换几个题材，最后用葫芦（双色俏色）
    T.click("年年有余"); H.run(0.1)
    T.click("福禄葫芦"); H.run(0.1)
    T.click("镜像"); H.run(0.1)
    T.click("旋转"); H.run(0.1)
    -- 拖动摆位
    local x0, y0 = canvasXY(0, CarveData.TOP, 0)
    T.down(x0, y0)
    for i = 1, 12 do
        T.move(x0 + i * 2, y0 - i * 1.5)
        H.frame()
    end
    T.up()
    H.run(0.2)
    T.click("翻面"); H.run(0.6)
    H.clearTexts(); H.run(0.05)
    H.rawPrint("design:", textMatch("^(%S+)$") and "" or "", "est", textMatch("^(%d+)金$"))
    if stopAt == "design" then return end

    T.click("定稿开坯")
    H.run(2.0)
    H.check(T.button("粗雕") ~= nil, "carve tools visible")

    local function sweep(stepX, stepZ, secsPerRow, ly)
        local z = -0.9
        while z <= 0.9 do
            local xs, ys = canvasXY(-0.75, ly, z)
            T.down(xs, ys)
            local n = math.floor(secsPerRow * 60)
            for i = 0, n do
                local x = -0.75 + 1.5 * (i / n)
                local sx, sy = canvasXY(x, ly, z)
                T.move(sx, sy)
                H.frame()
            end
            T.up()
            H.frame()
            z = z + stepZ
        end
    end
    -- 粗雕两遍
    sweep(0, 0.12, 0.9, 0.12)
    sweep(0, 0.12, 0.9, 0.12)
    H.clearTexts(); H.run(0.05)
    H.rawPrint("after rough:", textMatch("^(雕刻 %d+%%)$"), textMatch("^(雕工 %d+%%)$"))
    T.click("精雕")
    sweep(0, 0.06, 1.2, 0.08)
    sweep(0, 0.06, 1.2, 0.08)
    H.clearTexts(); H.run(0.05)
    local inPolish = T.button("送去鉴定") ~= nil and T.button("粗雕") == nil
    H.rawPrint("after fine:", textMatch("^(雕刻 %d+%%)$") or (inPolish and "已自动进抛光" or "?"),
        textMatch("^(雕工 %d+%%)$"))
    if stopAt == "carve" then return end

    if T.button("完工") and not T.button("完工").disabled then T.click("完工") end
    H.run(0.3)
    -- 抛光
    local z = -0.9
    while z <= 0.9 and findNode(H.Gfx.scene, "Carving") do
        local xs, ys = canvasXY(-0.7, 0.1, z)
        T.down(xs, ys)
        for i = 0, 30 do
            if not findNode(H.Gfx.scene, "Carving") then break end
            local sx, sy = canvasXY(-0.7 + 1.4 * i / 30, 0.1, z)
            T.move(sx, sy)
            H.frame()
        end
        T.up()
        H.frame()
        z = z + 0.16
    end
    H.clearTexts(); H.run(0.05)
    H.rawPrint("polish:", textMatch("^(抛光 %d+%%)$") or (findNode(H.Gfx.scene, "Carving") and "?" or "已自动送鉴定"))
    if stopAt == "polish" then return end
    if findNode(H.Gfx.scene, "Carving") and T.button("送去鉴定") then T.click("送去鉴定") end
    H.waitStage("reveal", 6)
    H.run(4.0)
    H.check(H.drawnContains("俏色") or H.drawnContains("雕工"), "reveal shows carving facts")
    H.rawPrint("reveal stage ok")
end
