-- 揭晓鉴定仪式：由暗转明 -> 朱砂印章落款 -> 宣纸证书 -> 收入展柜或直接售出（支持多件揭晓）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Economy = require("Core/Economy")
local Achievements = require("Core/Achievements")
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
local page, topbar, sellBtn, collectBtn, carveNowBtn, vipBtn, nameBtn, lightBtn, toolTopBar, actionRow, prevPieceBtn, nextPieceBtn, navRow
---@type table|nil
local nameMask, nameInput

local LIGHT_MODES = {
    { label = "暖光", bg = { 0.043, 0.035, 0.031 }, keyCol = { 1.0, 0.95, 0.86 }, keyMul = 1.00, rimMul = 1.00, pieceLight = 1.00 },
    { label = "冷光", bg = { 0.028, 0.036, 0.048 }, keyCol = { 0.86, 0.94, 1.00 }, keyMul = 1.12, rimMul = 1.15, pieceLight = 1.08 },
    { label = "暗室", bg = { 0.010, 0.010, 0.014 }, keyCol = { 1.0, 0.88, 0.68 }, keyMul = 0.62, rimMul = 1.35, pieceLight = 0.82 },
}

local function applyLightMode()
    if not S then return end
    local lm = LIGHT_MODES[S.lightIdx or 1] or LIGHT_MODES[1]
    Gfx.SetBgColor(lm.bg[1], lm.bg[2], lm.bg[3])
    if Gfx.keyLight then Gfx.keyLight.color = Color(lm.keyCol[1], lm.keyCol[2], lm.keyCol[3]) end
    if lightBtn then lightBtn:SetText(lm.label) end
end

local function splitQuote(txt, maxChars)
    if not txt or txt == "" then return {} end
    local chars = {}
    for _, cp in utf8.codes(txt) do
        chars[#chars + 1] = utf8.char(cp)
    end
    local lines, i, total = {}, 1, #chars
    while i <= total and #lines < 2 do
        local j = min(total, i + maxChars - 1)
        if j < total and j + 1 == total and string.find("。！？，；：", chars[total], 1, true) then
            j = total
        elseif j < total and string.find("。！？，；：", chars[j + 1], 1, true) then
            j = j + 1
        end
        lines[#lines + 1] = table.concat(chars, "", i, j)
        i = j + 1
    end
    return lines
end

local function refreshCollectLabel()
    if not S or not collectBtn then return end
    local dispCnt, semiCnt = 0, 0
    for _, p in ipairs(S.pieces or {}) do
        if Store.IsInVault(p) then
            if Store.CanDisplayInCabinet(p) then
                dispCnt = dispCnt + 1
            else
                semiCnt = semiCnt + 1
            end
        end
    end
    if dispCnt == 0 and semiCnt > 0 then
        collectBtn:SetText("存入库存")
        return
    elseif dispCnt == 0 then
        collectBtn:SetText("查看展柜")
        return
    end
    local cap = Config.CabinetCapacity(Store.state)
    local free = max(0, cap - Store.CabinetCount())
    if free <= 0 then
        collectBtn:SetText("去库存")
    elseif dispCnt > 1 then
        collectBtn:SetText("全部上架")
    else
        collectBtn:SetText("上架展柜")
    end
end

local function refreshPieceButtons()
    if not S or not S.piece then return end
    local p = S.piece
    local canCarve = Store.CanCarvePiece(p)
    local isTop = (p.grade or 0) >= 3 or p.unique == true or p.phenomName ~= nil
    local multi = #(S.pieces or {}) > 1
    if carveNowBtn then carveNowBtn:SetVisible(canCarve) end
    if vipBtn then vipBtn:SetVisible(isTop and not canCarve) end
    if nameBtn then
        nameBtn:SetVisible(isTop)
    end
    if toolTopBar then
        toolTopBar:SetStyle({ top = multi and 100 or 56 })
    end
    refreshCollectLabel()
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
    refreshPieceButtons()
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function()
            if S and S.isReal and not S.resolved then
                local anyVault = false
                for _, p in ipairs(S.pieces or {}) do
                    if Store.IsInVault(p) then
                        anyVault = true
                        break
                    end
                end
                Kit.ShowToast(anyVault and "已自动存入库存" or "已放回展柜")
            end
            App.Goto("home", {})
        end,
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
        text = "上架展柜",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 13,
        onClick = function()
            if not S or not S.pieces or #S.pieces == 0 or S.resolved then return end
            local dispList, semiList = {}, {}
            for _, p in ipairs(S.pieces) do
                if Store.IsInVault(p) then
                    if Store.CanDisplayInCabinet(p) then
                        dispList[#dispList + 1] = p
                    else
                        semiList[#semiList + 1] = p
                    end
                end
            end
            if #dispList == 0 then
                S.resolved = true
                Audio.Play("pop")
                if #semiList > 0 then
                    Kit.ShowToast("素面无事牌已存入库存，精雕后可上架")
                    App.Goto("cabinet", { tab = 2 })
                else
                    App.Goto("cabinet", { tab = 1 })
                end
                return
            end
            local moved = 0
            for _, p in ipairs(dispList) do
                local ok = Store.MoveToCabinet(p.id)
                if ok then moved = moved + 1 end
            end
            local leftDisp = #dispList - moved
            S.resolved = true
            Audio.Play("pop")
            if moved == 0 then
                Kit.ShowToast(#semiList > 0 and "已自动存入库存（含半成品）" or "展柜已满，已自动存入库存")
                App.Goto("cabinet", { tab = 2 })
            elseif leftDisp > 0 or #semiList > 0 then
                if leftDisp > 0 then
                    Kit.ShowToast(string.format("已上架%d件，余%d件存库存", moved, leftDisp + #semiList))
                else
                    Kit.ShowToast(string.format("已上架%d件 · 半成品%d件存库存", moved, #semiList))
                end
                App.Goto("cabinet", { tab = 1 })
            else
                Kit.ShowToast(moved > 1 and string.format("%d件均已上架展柜", moved) or "已上架展柜")
                App.Goto("cabinet", { tab = 1 })
            end
        end,
    }

    carveNowBtn = Kit.Btn {
        text = "去精雕",
        variant = "jade",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 13,
        visible = false,
        onClick = function()
            if not S or not S.piece or not Store.CanCarvePiece(S.piece) or S.resolved then return end
            S.resolved = true
            App.Goto("jadecarve", { sourcePiece = S.piece, returnStage = "cabinet", returnData = { tab = 2 } })
        end,
    }

    vipBtn = Kit.Btn {
        text = "包厢抢拍",
        variant = "jade",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 13,
        visible = false,
        onClick = function()
            if not S or not S.piece or S.resolved then return end
            S.resolved = true
            if #(S.pieces or {}) > 1 then
                Kit.ShowToast(string.format("其余%d件已存库存", #S.pieces - 1))
            end
            App.Goto("market", { vipPiece = S.piece })
        end,
    }

    sellBtn = Kit.Btn {
        text = "售出",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 13,
        onClick = function()
            if not S or not S.pieces or #S.pieces == 0 or S.resolved then return end
            if Store.state and Store.state.tutorialDone ~= true and Economy.HasDeliverableOrder() then
                Kit.ShowToast("引导中：请先上架并交付首单", true)
                return
            end
            S.resolved = true
            local price = floor(S.totalPrice or 0)
            Store.state.stats.sold = (Store.state.stats.sold or 0) + #S.pieces
            for _, p in ipairs(S.pieces) do
                Store.RemovePiece(p.id)
                Economy.RecordPieceSold(p, floor(p.price or 0), "直接售出")
            end
            Economy.AddMoney(price, "鉴宝直售")
            Store.MarkDirty()
            Store.Flush()
            Audio.Play("coin")
            Kit.RefreshChrome()
            Kit.ShowToast("售得 " .. Kit.FmtMoney(price, true))
            App.Goto("home", {})
        end,
    }

    nameBtn = Kit.Btn {
        text = "题名入谱",
        variant = "gold",
        width = 84,
        height = 32,
        paddingHorizontal = 4,
        fontSize = 12,
        visible = false,
        onClick = function()
            if not S or not S.piece or not nameMask then return end
            if nameInput then nameInput:SetText(S.piece.name or "") end
            nameMask:SetVisible(true)
        end,
    }

    lightBtn = Kit.Btn {
        text = "暖光",
        variant = "secondary",
        width = 64,
        height = 32,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = function()
            if not S then return end
            S.lightIdx = ((S.lightIdx or 1) % #LIGHT_MODES) + 1
            Audio.Play("click", 0.65)
            applyLightMode()
        end,
    }

    toolTopBar = UI.Panel {
        position = "absolute",
        left = 16,
        right = 16,
        top = 56,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        pointerEvents = "box-none",
        children = { lightBtn, nameBtn },
    }

    local function applyCustomName(txt)
        if not S or not S.piece then return end
        local clean = (txt or ""):gsub("^%s+", ""):gsub("%s+$", "")
        if clean ~= "" then
            S.piece.name = clean
            if S.cert then S.cert.title = clean end
        end
        Economy.RecordPieceSold(S.piece, floor(S.piece.price or 0), "神料定名")
        Store.Flush()
        if nameMask then nameMask:SetVisible(false) end
        Audio.Play("stamp")
        Kit.ShowToast("已题名：" .. (S.piece.name or ""))
    end

    nameInput = UI.TextField {
        width = "100%", height = 40, placeholder = "输入孤品雅名",
        fontSize = 14, textColor = C.paper,
        backgroundColor = { 16, 12, 10, 240 }, borderColor = C.line2, borderWidth = 1, borderRadius = 8,
    }
    local nameSealCanvas = Kit.Canvas {
        position = "relative", width = "100%", height = 82, pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            if not S or not S.cert then return end
            Draw.Seal(vg, cw * 0.5, ch * 0.5, 48, S.cert.seal or "孤", 240)
        end,
    }
    nameMask = UI.Panel {
        id = "revealNameMask",
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 180 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 65, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 396, padding = 20, gap = 10,
                children = {
                    UI.Label { text = "为孤品神料题名", fontSize = 16, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    nameSealCanvas,
                    nameInput,
                    UI.Panel {
                        width = "100%", flexDirection = "row", gap = 6,
                        children = {
                            Kit.Btn { text = "翠影凝霜", variant = "secondary", flexGrow = 1, height = 34, fontSize = 11.5, onClick = function() if nameInput then nameInput:SetText("翠影凝霜") end end },
                            Kit.Btn { text = "龙脉天成", variant = "secondary", flexGrow = 1, height = 34, fontSize = 11.5, onClick = function() if nameInput then nameInput:SetText("龙脉天成") end end },
                            Kit.Btn { text = "星河惊鸿", variant = "secondary", flexGrow = 1, height = 34, fontSize = 11.5, onClick = function() if nameInput then nameInput:SetText("星河惊鸿") end end },
                        },
                    },
                    UI.Panel {
                        width = "100%", flexDirection = "row", gap = 8,
                        children = {
                            Kit.Btn { text = "取消", variant = "secondary", flexGrow = 1, onClick = function() nameMask:SetVisible(false) end },
                            Kit.Btn { text = "落款定名", variant = "gold", flexGrow = 1, onClick = function() applyCustomName(nameInput and nameInput:GetText()) end },
                        },
                    },
                },
            },
        },
    }

    actionRow = UI.Panel {
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 24,
        flexDirection = "row",
        gap = 8,
        visible = false,
        children = { collectBtn, carveNowBtn, vipBtn, sellBtn },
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
            Draw.Text(vg, cx + 18, cy + 52, "估价 " .. Kit.FmtMoney(cert.price, true), 14, C.cinnabar, "l", "m", "sans", "bold")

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

            local lines = splitQuote(cert.quote, 22)
            for i, ln in ipairs(lines) do
                Draw.TextFit(vg, cx + 18, cy + 144 + (i - 1) * 20, ln, cw - 36, 12.5, { 68, 52, 38, 255 }, "l", "m", "serif")
            end

            local cap = Config.CabinetCapacity(Store.state)
            local curN = Store.CabinetCount()
            local footLine
            if Store.CanCarvePiece(S.piece) then
                footLine = "半成品 · 已存库存，精雕后可上架"
            elseif cert.originName then
                local cost = floor(cert.costPaid or 0)
                if cost > 0 then
                    local mult = math.floor((cert.price / cost) * 10 + 0.5) / 10
                    footLine = string.format("%s · 本%s→%s元(%.1f倍)", cert.originName, Kit.FmtMoney(cost), Kit.FmtMoney(cert.price), mult)
                else
                    footLine = string.format("%s · 亲挖直出 · 展柜 %d/%d", cert.originName, curN, cap)
                end
            else
                footLine = string.format("已自动存库 · 展柜 %d/%d · 拖动鉴赏", curN, cap)
            end
            Draw.TextFit(vg, cx + 18, cy + ch - 20, footLine, cw - 36, 11, { 120, 100, 82, 255 }, "l", "m", "serif")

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
        children = { canvas, topbar, navRow, toolTopBar, actionRow, nameMask },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local pieces = data.pieces
    local outcomes = data.outcomes or {}
    local isReal = (data.piece ~= nil) or (type(pieces) == "table" and #pieces > 0)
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
                price = 68000,
                mount = "ring",
                metal = "gold",
                prongs = 4,
                name = "鸽血红宝石金戒",
            }
        end
        pieces = { single }
        outcomes = { data.outcome }
    end

    if isReal then
        for _, p in ipairs(pieces) do
            if not (p.id and Store.FindPiece(p.id)) then
                Store.AddPiece(p, { toVault = true })
            end
            Achievements.CheckPieceCrafted(p)
        end
    end

    local root = Gfx.scene:CreateChild("RevealStage")
    Bench.Setup(root, { cam = { 0, 1.55, -9.8 }, look = { 0, -0.32, 0 }, fov = 38, floor = "leather", floorY = -1.32 })

    local holder = root:CreateChild("RevealTurn")
    holder.position = Vector3(0, 0.02, 0)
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
        Economy.AddFame(fg, "成件鉴宝")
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
        turn = Bench.Turn.new(holder, { mode = "turntable", yaw = data.qaYaw or 0, pitch = data.qaPitch or -10, auto = 0.0, minP = -95, maxP = 95 }),
        t = 0.0,
        stamped = false,
        buttonsShown = false,
        resolved = false,
        isReal = isReal,
        lightIdx = 1,
    }

    applyLightMode()

    local multi = #pieces > 1
    if navRow then navRow:SetVisible(multi) end
    if nameMask then nameMask:SetVisible(false) end
    sellBtn:SetText(multi and "全部售出" or "直接售出")
    refreshPieceButtons()
    actionRow:SetVisible(false)
    Audio.Play("reveal")
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.t = S.t + dt
    local lk = min(1, S.t / 0.72)
    local ease = 1 - (1 - lk) * (1 - lk)
    local lm = LIGHT_MODES[S.lightIdx or 1] or LIGHT_MODES[1]
    if S.handle then
        S.handle:SetLight((0.08 + 0.92 * ease) * lm.pieceLight)
        S.handle:Update()
    end
    if Gfx.keyLight then Gfx.keyLight.brightness = (0.25 + 1.45 * ease) * lm.keyMul end
    if Gfx.rimLight then Gfx.rimLight.brightness = (0.15 + 0.80 * ease) * lm.rimMul end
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
    if Gfx.keyLight then Gfx.keyLight.color = Color(1.0, 1.0, 1.0) end
    if nameMask then nameMask:SetVisible(false) end
    if S then
        if S.handle then S.handle:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        actionRow = actionRow,
        collectBtn = collectBtn,
        carveNowBtn = carveNowBtn,
        vipBtn = vipBtn,
        sellBtn = sellBtn,
        lightBtn = lightBtn,
        nameBtn = nameBtn,
        toolTopBar = toolTopBar,
    }
end

return M
