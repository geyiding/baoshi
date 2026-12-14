-- 揭晓鉴定仪式：由暗转明 -> 朱砂印章落款 -> 宣纸证书 -> 收入展柜或直接售出（支持多件揭晓）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Bench = require("Stages/Bench")
local Piece = require("Stages/Piece")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor = math.min, math.max, math.floor

---@type table|nil
local S = nil
---@type table|nil
local page, sellBtn, collectBtn, actionRow, prevPieceBtn, nextPieceBtn, navRow

local function splitQuote(txt, maxChars)
    if not txt or txt == "" then return {} end
    local lines, buf, cnt = {}, {}, 0
    for _, cp in utf8.codes(txt) do
        buf[#buf + 1] = utf8.char(cp)
        cnt = cnt + 1
        if cnt >= maxChars then
            lines[#lines + 1] = table.concat(buf)
            buf, cnt = {}, 0
            if #lines >= 2 then break end
        end
    end
    if cnt > 0 and #lines < 2 then
        lines[#lines + 1] = table.concat(buf)
    end
    return lines
end

local function showPieceIndex(idx)
    if not S or #S.pieces == 0 then return end
    idx = ((idx - 1) % #S.pieces) + 1
    S.curIdx = idx
    S.piece = S.pieces[idx]
    S.cert = S.certs[idx]
    if S.handle then S.handle:Destroy(); S.handle = nil end
    if S.holder then
        S.handle = Piece.Build(S.holder, S.piece, { bounces = 5, steps = 20 })
        S.handle:SetLight(1.0)
    end
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "展柜",
        onBack = function() App.Goto("cabinet", {}) end,
    }

    prevPieceBtn = Kit.Btn {
        text = "‹ 上一件",
        variant = "secondary",
        width = 86,
        height = 36,
        paddingHorizontal = 6,
        fontSize = 12,
        onClick = function()
            if S then showPieceIndex((S.curIdx or 1) - 1) end
        end,
    }
    nextPieceBtn = Kit.Btn {
        text = "下一件 ›",
        variant = "secondary",
        width = 86,
        height = 36,
        paddingHorizontal = 6,
        fontSize = 12,
        onClick = function()
            if S then showPieceIndex((S.curIdx or 1) + 1) end
        end,
    }
    navRow = UI.Panel {
        position = "absolute",
        left = 16,
        right = 16,
        top = 58,
        flexDirection = "row",
        justifyContent = "space-between",
        visible = false,
        pointerEvents = "box-none",
        children = { prevPieceBtn, nextPieceBtn },
    }

    collectBtn = Kit.Btn {
        text = "收入展柜",
        variant = "gold",
        flexGrow = 1,
        height = 46,
        onClick = function()
            if not S or not S.pieces or #S.pieces == 0 then return end
            local cap = Config.CabinetCapacity(Store.state)
            local free = cap - #(Store.state.pieces or {})
            if free <= 0 then
                Kit.ShowToast("展柜已满，先升级或售出", true)
                return
            end
            local added = 0
            for _, p in ipairs(S.pieces) do
                if #(Store.state.pieces or {}) < cap then
                    Store.AddPiece(p)
                    added = added + 1
                end
            end
            Audio.Play("pop")
            if added < #S.pieces then
                Kit.ShowToast(string.format("展柜仅剩 %d 格，已收入 %d 件", free, added), true)
            else
                Kit.ShowToast(#S.pieces > 1 and string.format("%d 件均已收入展柜", added) or "已收入展柜")
            end
            App.Goto("cabinet", { idx = 1 })
        end,
    }

    sellBtn = Kit.Btn {
        text = "售出",
        variant = "primary",
        flexGrow = 1,
        height = 46,
        onClick = function()
            if not S or not S.pieces or #S.pieces == 0 then return end
            local price = floor(S.totalPrice or 0)
            Store.state.money = Store.state.money + price
            Store.state.stats.sold = (Store.state.stats.sold or 0) + #S.pieces
            Store.MarkDirty()
            Store.Flush()
            Audio.Play("coin")
            Kit.RefreshChrome()
            Kit.ShowToast(string.format("售得 %d 金", price))
            App.Goto("cabinet", {})
        end,
    }

    actionRow = UI.Panel {
        position = "absolute",
        left = 16,
        right = 16,
        bottom = 24,
        flexDirection = "row",
        gap = 10,
        visible = false,
        children = { collectBtn, sellBtn },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.cert then return end
            local cert = S.cert
            if #S.pieces > 1 then
                Draw.Text(vg, w * 0.5, 76, string.format("一料%d件 · 第 %d / %d 件", #S.pieces, S.curIdx or 1, #S.pieces), 12.5, C.gold, "c", "m", "serif", "bold")
            elseif cert.unique then
                local ua = min(1, max(0, (S.t - 0.35) * 3.0))
                if ua > 0.02 then
                    Draw.RoundRect(vg, w * 0.5 - 64, 58, 128, 24, 12, nvgRGBA(168, 128, 66, floor(225 * ua)), nvgRGBA(240, 212, 152, floor(220 * ua)), 1)
                    Draw.Text(vg, w * 0.5, 70, "世上只此一件", 12, C.bg, "c", "m", "serif", "bold", 1, floor(255 * ua))
                end
            end

            -- 宣纸证书卡片（下半屏，让上方 3D 成品完整露出）
            local cardK = min(1, max(0, (S.t - 0.15) * 2.5))
            if cardK <= 0.01 then return end
            local cw = w - 28
            local ch = 224
            local cx = 14
            local cy = h - 84 - ch + (1 - cardK) * 32
            Draw.PaperCard(vg, cx, cy, cw, ch, 12)

            Draw.TextFit(vg, cx + 18, cy + 28, cert.title, cw - 92, 20, C.ink, "l", "m", "serif", "bold", 1.2)
            Draw.Text(vg, cx + 18, cy + 52, string.format("估价 %d 金", cert.price), 14, C.cinnabar, "l", "m", "sans", "bold")

            -- 四栏参数
            local colW = (cw - 24) / 4
            local fy = cy + 84
            for i, f in ipairs(cert.facts) do
                local fx = cx + 12 + colW * (i - 0.5)
                Draw.TextFit(vg, fx, fy, f[2], colW - 6, 12.5, C.ink, "c", "m", "serif", "bold")
                Draw.Text(vg, fx, fy + 18, f[1], 10.5, { 112, 92, 74, 255 }, "c", "m", "serif")
            end

            -- 评语分割线 + 1-2行短评
            nvgBeginPath(vg)
            nvgMoveTo(vg, cx + 16, cy + 122)
            nvgLineTo(vg, cx + cw - 16, cy + 122)
            nvgStrokeColor(vg, nvgRGBA(168, 134, 82, 110))
            nvgStrokeWidth(vg, 1)
            nvgStroke(vg)

            local lines = splitQuote(cert.quote, 20)
            for i, ln in ipairs(lines) do
                Draw.TextFit(vg, cx + 18, cy + 144 + (i - 1) * 20, ln, cw - 36, 12.5, { 68, 52, 38, 255 }, "l", "m", "serif")
            end

            local cap = Config.CabinetCapacity(Store.state)
            local curN = #(Store.state.pieces or {})
            Draw.Text(vg, cx + 18, cy + ch - 20, string.format("展柜 %d / %d · 可拖动鉴赏", curN, cap), 11, { 120, 100, 82, 255 }, "l", "m", "serif")

            -- 朱砂印章落款
            if S.t >= 0.42 then
                local sk = min(1, (S.t - 0.42) * 5.0)
                local sz = 42 + (1 - sk) * 14
                Draw.Seal(vg, cx + cw - 38, cy + 38, sz, cert.seal, floor(240 * sk))
            end
        end,
        onDown = function(x, y)
            if not S or not S.turn then return end
            S.drag = { x = x, y = y }
            S.turn:Start()
        end,
        onMove = function(x, y)
            if not S or not S.drag or not S.turn then return end
            S.turn:Move(x - S.drag.x, y - S.drag.y)
            S.drag = { x = x, y = y }
        end,
        onUp = function()
            if S and S.turn then S.turn:End() end
            if S then S.drag = nil end
        end,
    }

    page = UI.Panel {
        id = "revealPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = { canvas, topbar, navRow, actionRow },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local pieces = data.pieces
    local outcomes = data.outcomes or {}
    if not pieces or #pieces == 0 then
        local single = data.piece
        if not single then
            single = {
                id = Store.NewId(),
                kind = "gem",
                species = "ruby",
                cut = "round",
                sat = 1.05,
                clarity = 0.03,
                cloud = 0.0,
                seed = 707,
                carat = 2.18,
                polish = 0.98,
                tierErr = { crown = 0.004, pavilion = 0.003, girdle = 0.002 },
                score = 0.94,
                grade = 4,
                price = 6200,
                mount = "ring",
                metal = "gold",
                prongs = 4,
                name = "鸽血红宝石金戒",
            }
        end
        pieces = { single }
        outcomes = { data.outcome }
    end

    local root = Gfx.scene:CreateChild("RevealStage")
    Bench.Setup(root, { cam = { 0, 1.65, -9.2 }, look = { 0, -0.45, 0 }, fov = 38, floor = "leather", floorY = -1.15 })

    local holder = root:CreateChild("RevealTurn")
    holder.position = Vector3(0, 0.30, 0)
    local handle = Piece.Build(holder, pieces[1], { bounces = 5, steps = 20 })
    handle:SetLight(0.05)

    local certs = {}
    local totalPrice, fg = 0, 0
    for i, p in ipairs(pieces) do
        certs[i] = Piece.CertInfo(p, outcomes[i])
        totalPrice = totalPrice + floor(p.price or 0)
        Economy.RecordCodex(p)
        if (p.grade or 0) >= 4 then fg = fg + 18
        elseif (p.grade or 0) == 3 then fg = fg + 8
        elseif (p.grade or 0) == 2 then fg = fg + 3 end
        if p.unique then fg = fg + 25 end
    end
    if fg > 0 then
        Store.state.fame = (Store.state.fame or 0) + fg
        Store.MarkDirty()
    end
    Store.Flush()

    S = {
        root = root,
        holder = holder,
        pieces = pieces,
        certs = certs,
        curIdx = 1,
        piece = pieces[1],
        handle = handle,
        cert = certs[1],
        totalPrice = totalPrice,
        turn = Bench.Turn.new(holder, { mode = "turntable", yaw = -24, pitch = -16, auto = 20.0, minP = -95, maxP = 95 }),
        t = 0.0,
        stamped = false,
        buttonsShown = false,
    }

    local multi = #pieces > 1
    if navRow then navRow:SetVisible(multi) end
    collectBtn:SetText(multi and string.format("全收入柜(%d)", #pieces) or "收入展柜")
    sellBtn:SetText(string.format("%s+%d金", multi and "全售出" or "售出 ", floor(totalPrice)))
    actionRow:SetVisible(false)
    Audio.Play("reveal")
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.t = S.t + dt
    local lk = min(1, S.t / 0.72)
    local ease = 1 - (1 - lk) * (1 - lk)
    if S.handle then
        S.handle:SetLight(0.08 + 0.92 * ease)
        S.handle:Update()
    end
    if Gfx.keyLight then Gfx.keyLight.brightness = 0.25 + 1.45 * ease end
    if Gfx.rimLight then Gfx.rimLight.brightness = 0.15 + 0.80 * ease end
    if Gfx.cameraNode then
        local c0 = Vector3(0, 1.65, -9.2)
        local c1 = Vector3(0, 1.35, -7.2)
        Gfx.cameraNode.position = c0:Lerp(c1, ease)
        Gfx.cameraNode:LookAt(Vector3(0, -0.45, 0))
    end
    if not S.stamped and S.t >= 0.44 then
        S.stamped = true
        Audio.Play("stamp")
        if S.cert and S.cert.unique then Audio.Play("sparkle") end
    end
    if not S.buttonsShown and S.t >= 0.52 then
        S.buttonsShown = true
        actionRow:SetVisible(true)
    end
    if S.turn then S.turn:Update(dt) end
end

function M.Exit()
    if S then
        if S.handle then S.handle:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
