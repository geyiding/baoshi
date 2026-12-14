-- 展柜主页：纯 2D 3×3 深红木黄铜丝绒展柜（零常驻 3D，放百件零卡顿） + 点格进入单件 3D 手转鉴赏
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local Config = require("Config")
local Gfx = require("Core/Gfx")
local Judge = require("Core/Judge")
local Backpack = require("Gui/Backpack")
local Bench = require("Stages/Bench")
local Piece = require("Stages/Piece")
local App = require("App")

local M = {}
local C = Theme.C

local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt

---@type table|nil
local S = nil
---@type table|nil
local page, processBtn, inspectPanel, nameMask, nameInput, shelfBar, shelfLbl
---@type table|nil
local certTitleLbl, certSubLbl, certQuoteLbl, certSellBtn, certDeliverBtn, shopTitleLbl, marketDot
---@type table[]
local certFactLabels = {}

local function refreshHaulAndBadges()
    local n = #(Store.state.haul or {})
    if processBtn then
        processBtn:SetText(string.format("开石 (%d)", n))
        processBtn:SetVisible(n > 0)
    end
    if marketDot then
        local showDot = Economy.HasDeliverableOrder() or Economy.IsAuctionDay()
        marketDot:SetVisible(showDot)
    end
end

local function normalizePieceSlots()
    local ps = Store.state.pieces or {}
    local used = {}
    for _, p in ipairs(ps) do
        if type(p.slot) == "number" and p.slot >= 1 and not used[p.slot] then
            used[p.slot] = true
        else
            p.slot = nil
        end
    end
    local nextFree = 1
    for _, p in ipairs(ps) do
        if not p.slot then
            while used[nextFree] do nextFree = nextFree + 1 end
            p.slot = nextFree
            used[nextFree] = true
        end
    end
end

local function rebuildCabinetSlots()
    if not S then return end
    normalizePieceSlots()
    local ps = Store.state.pieces or {}
    local cap = Config.CabinetCapacity(Store.state)
    local totalShelves = max(1, math.ceil(max(cap, #ps) / 9))
    S.shelfPage = max(1, min(totalShelves, S.shelfPage or 1))
    if shelfBar then shelfBar:SetVisible(totalShelves > 1 and not S.inspectPiece) end
    if shelfLbl then
        shelfLbl:SetText(string.format("第%d柜 · %d/%d", S.shelfPage, #ps, cap))
    end

    local firstSlot = (S.shelfPage - 1) * 9 + 1
    local lastSlot = firstSlot + 8
    local slotMap = {}
    for _, p in ipairs(ps) do
        local sl = p.slot or 1
        if sl >= firstSlot and sl <= lastSlot then
            slotMap[sl - firstSlot] = p
        end
    end
    S.slotMap = slotMap
end

local function setHome2DBackground()
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.024, 0.016, 0.014)
end

local function closeInspect()
    if not S then return end
    if S.inspectHandle then S.inspectHandle:Destroy(); S.inspectHandle = nil end
    if S.inspectRoot then S.inspectRoot:Remove(); S.inspectRoot = nil end
    S.inspectTurn = nil
    S.inspectPiece = nil
    S.matchOrderIdx = nil
    if inspectPanel then inspectPanel:SetVisible(false) end
    setHome2DBackground()
    rebuildCabinetSlots()
end

local function openInspect(piece)
    if not S or not piece then return end
    local info = Piece.CertInfo(piece)
    if not info then return end

    S.inspectPiece = piece
    if shelfBar then shelfBar:SetVisible(false) end

    if S.inspectHandle then S.inspectHandle:Destroy(); S.inspectHandle = nil end
    if S.inspectRoot then S.inspectRoot:Remove(); S.inspectRoot = nil end
    S.inspectRoot = S.root:CreateChild("InspectRoot")

    Bench.Setup(S.inspectRoot, { cam = { 0, 1.35, -7.8 }, look = { 0, -0.42, 0 }, fov = 36, floor = "leather", floorY = -1.22, shadowR = 1.1 })
    local itemNode = S.inspectRoot:CreateChild("InspectTurn")
    itemNode.position = (piece.kind == "jade" or piece.mount == "pendant") and Vector3(0, 0.34, 0) or Vector3(0, 0.08, 0)
    -- 取消自转：正面静止进入，玩家可自由拖转细赏
    S.inspectTurn = Bench.Turn.new(itemNode, { mode = "turntable", yaw = 0, pitch = -12, auto = 0.0, minP = -95, maxP = 95 })
    S.inspectHandle = Piece.Build(itemNode, piece, { bounces = 5, steps = 20 })

    certTitleLbl:SetText(info.title .. (info.unique and " · 孤品" or ""))
    certSubLbl:SetText(string.format("%s · 估价 %d 金", info.gradeName, info.price))
    for i = 1, 4 do
        local f = info.facts[i]
        if certFactLabels[i] and f then
            certFactLabels[i].k:SetText(f[1])
            certFactLabels[i].v:SetText(f[2])
        end
    end
    certQuoteLbl:SetText(info.quote)
    if piece.master then
        certSellBtn:SetText("恩师赠藏")
        certSellBtn:SetDisabled(true)
    else
        certSellBtn:SetText(string.format("售出 +%d金", info.price))
        certSellBtn:SetDisabled(false)
    end
    local ordIdx = Economy.FindMatchingOrderForPiece(piece)
    if ordIdx then
        certDeliverBtn:SetVisible(true)
        certDeliverBtn:SetText("交委托")
        S.matchOrderIdx = ordIdx
    else
        certDeliverBtn:SetVisible(false)
        S.matchOrderIdx = nil
    end
    inspectPanel:SetVisible(true)
end

local function openHaulChooser()
    local haul = Store.state.haul or {}
    if #haul == 0 then Kit.ShowToast("行囊暂无原石，先下矿吧"); return end
    Backpack.Open({
        mode = "cabinet",
        onOpenStone = function(r)
            if not r then return end
            if r.kind == "jade" then
                App.Goto("jadecut", { rough = r })
            else
                App.Goto("strip", { rough = r })
            end
        end,
        onChanged = refreshHaulAndBadges,
    })
end

function M.Build()
    local topbar = Kit.Topbar { titleText = Store.ShopName() .. "珠宝", titleId = "cabinetShopTitle" }
    shopTitleLbl = UI.FindById("cabinetShopTitle")

    processBtn = Kit.Btn {
        text = "开石",
        variant = "gold",
        height = 38,
        paddingHorizontal = 18,
        visible = false,
        onClick = openHaulChooser,
    }

    shelfLbl = UI.Label { text = "第1柜 · 3/9", fontSize = 11.5, fontFamily = Theme.Family("第1柜", "serif"), fontWeight = "bold", fontColor = C.gold }
    shelfBar = UI.Panel {
        position = "absolute", left = 0, right = 0, top = 56,
        flexDirection = "row", justifyContent = "center", alignItems = "center", gap = 10,
        visible = false, pointerEvents = "box-none",
        children = {
            Kit.Btn { text = "‹", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4, onClick = function()
                if not S then return end
                S.shelfPage = max(1, (S.shelfPage or 1) - 1)
                rebuildCabinetSlots()
            end },
            shelfLbl,
            Kit.Btn { text = "›", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4, onClick = function()
                if not S then return end
                local cap = Config.CabinetCapacity(Store.state)
                local totalShelves = max(1, math.ceil(max(cap, #(Store.state.pieces or {})) / 9))
                S.shelfPage = min(totalShelves, (S.shelfPage or 1) + 1)
                rebuildCabinetSlots()
            end },
        },
    }

    local codexBtn = Kit.Btn {
        text = "图鉴",
        variant = "secondary",
        flexGrow = 0.9,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = function() App.Goto("codex", {}) end,
    }

    local compareBtn = Kit.Btn {
        text = "品相",
        variant = "secondary",
        flexGrow = 0.9,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = function()
            local first = Store.state.pieces and Store.state.pieces[1]
            local sp = (first and first.kind == "jade") and "jade" or (first and first.species) or "sapphire"
            App.Goto("compare", { species = sp })
        end,
    }

    marketDot = UI.Panel {
        width = 8, height = 8, borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute", right = 4, top = 4,
        visible = false, pointerEvents = "none",
    }

    local marketBtn = Kit.Btn {
        text = "经营",
        variant = "gold",
        width = "100%",
        height = 44,
        paddingHorizontal = 4,
        fontSize = 13,
        onClick = function() App.Goto("market", { tab = 1 }) end,
    }
    local marketWrap = UI.Panel {
        flexGrow = 1.05, flexBasis = 0, position = "relative", overflow = "visible",
        children = { marketBtn, marketDot },
    }

    local mineBtn = Kit.Btn {
        text = "下矿",
        variant = "primary",
        flexGrow = 1.05,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 4,
        fontSize = 13,
        onClick = function() App.Goto("mine", {}) end,
    }

    -- 单件特写鉴赏宣纸证书（下半屏浮动卡，上方保持 3D 拖转区）
    certTitleLbl = UI.Label { text = "藏品", fontSize = 18, fontFamily = "serif", fontWeight = "bold", fontColor = { 28, 20, 14, 255 } }
    certSubLbl = UI.Label { text = "估价", fontSize = 13, fontColor = { 163, 38, 46, 255 }, fontWeight = "bold" }
    certQuoteLbl = UI.Label { text = "", width = "100%", fontSize = 11.5, fontColor = { 68, 52, 38, 255 }, whiteSpace = "wrap" }
    certFactLabels = {}
    local factCols = {}
    for i = 1, 4 do
        local vLbl = UI.Label { text = "-", fontSize = 12, fontColor = { 28, 20, 14, 255 }, fontWeight = "bold" }
        local kLbl = UI.Label { text = "-", fontSize = 10.5, fontColor = { 112, 92, 74, 255 } }
        certFactLabels[i] = { k = kLbl, v = vLbl }
        factCols[i] = UI.Panel { flexGrow = 1, alignItems = "center", gap = 2, children = { vLbl, kLbl } }
    end

    certSellBtn = Kit.Btn {
        text = "售出", variant = "primary", flexGrow = 1, flexBasis = 0, height = 42,
        onClick = function()
            if not S or not S.inspectPiece or S.inspectPiece.master then return end
            local p = S.inspectPiece
            local price = floor(p.price or 0)
            Store.RemovePiece(p.id)
            Store.state.money = Store.state.money + price
            Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
            Store.MarkDirty()
            Store.Flush()
            Audio.Play("coin")
            closeInspect()
            refreshHaulAndBadges()
            Kit.RefreshChrome()
            Kit.ShowToast(string.format("售得 %d 金", price))
        end,
    }

    certDeliverBtn = Kit.Btn {
        text = "交委托", variant = "gold", flexGrow = 1, flexBasis = 0, height = 42, visible = false,
        onClick = function()
            if not S or not S.inspectPiece or not S.matchOrderIdx then return end
            local ok, a, b = Economy.DeliverOrder(S.matchOrderIdx, S.inspectPiece.id)
            if ok then
                Audio.Play("coin")
                closeInspect()
                refreshHaulAndBadges()
                Kit.RefreshChrome()
                Kit.ShowToast(string.format("交货 +%d金 +%d声望", a, b))
            end
        end,
    }

    local putBackBtn = Kit.Btn {
        text = "放回", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 42,
        onClick = function()
            Audio.Play("click")
            closeInspect()
        end,
    }

    inspectPanel = UI.Panel {
        position = "absolute", left = 12, right = 12, bottom = 18,
        padding = 16, gap = 8,
        backgroundColor = { 242, 234, 218, 250 },
        borderRadius = 14, borderWidth = 1.5, borderColor = { 168, 134, 82, 210 },
        visible = false, zIndex = 45, pointerEvents = "auto",
        children = {
            certTitleLbl,
            certSubLbl,
            UI.Panel { width = "100%", flexDirection = "row", paddingVertical = 4, children = factCols },
            certQuoteLbl,
            UI.Panel { width = "100%", flexDirection = "row", gap = 8, marginTop = 4, children = { putBackBtn, certSellBtn, certDeliverBtn } },
        },
    }

    -- 初次开张命名弹窗
    nameInput = UI.TextField {
        width = "100%", height = 40, placeholder = "拾光（最多4字）",
        fontSize = 14, textColor = C.paper,
        backgroundColor = { 16, 12, 10, 240 }, borderColor = C.line2, borderWidth = 1, borderRadius = 8,
    }
    nameMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 185 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "86%", maxWidth = 360, padding = 18, gap = 12,
                backgroundColor = { 24, 19, 16, 248 },
                borderRadius = 14, borderWidth = 1.2, borderColor = C.gold,
                children = {
                    UI.Label { text = "给铺子起个号", fontSize = 17, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    UI.Label { text = "一盏灯、一把镊，小店今日开张", fontSize = 12, fontColor = C.text2, alignSelf = "center" },
                    nameInput,
                    UI.Panel {
                        width = "100%", flexDirection = "row", gap = 8,
                        children = {
                            Kit.Btn {
                                text = "暂用宝匠", variant = "secondary", flexGrow = 1,
                                onClick = function()
                                    Store.state.shopName = "宝匠"
                                    Store.MarkDirty()
                                    nameMask:SetVisible(false)
                                    if shopTitleLbl then shopTitleLbl:SetText("宝匠珠宝") end
                                end,
                            },
                            Kit.Btn {
                                text = "挂匾开张", variant = "primary", flexGrow = 1,
                                onClick = function()
                                    local txt = (nameInput and nameInput:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
                                    Store.state.shopName = (txt ~= "") and txt or "宝匠"
                                    Store.MarkDirty()
                                    Store.Flush()
                                    nameMask:SetVisible(false)
                                    if shopTitleLbl then shopTitleLbl:SetText(Store.ShopName() .. "珠宝") end
                                    Audio.Play("stamp")
                                end,
                            },
                        },
                    },
                },
            },
        },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            if S.inspectPiece then
                Draw.Text(vg, w * 0.5, 66, "拖动转看成色 · ±95°细赏", 12, C.text2, "c", "m", "serif")
                return
            end

            local rank = Economy.GetRank(Store.state.fame)
            local cap = Config.CabinetCapacity(Store.state)
            local curN = #(Store.state.pieces or {})
            local hasShelfNav = shelfBar and shelfBar.props and shelfBar.props.visible
            Draw.Text(vg, w * 0.5, 64, string.format("第 %d 天 · %s · 展位 %d/%d", Store.state.day or 1, rank.name, curN, cap), 12, C.text2, "c", "m", "serif", "bold", 0.5)

            local topY = hasShelfNav and 94 or 80
            local hasHaul = #(Store.state.haul or {}) > 0
            local botPad = hasHaul and 126 or 78
            local availH = max(240, h - topY - botPad)
            local availW = min(w - 18, 412)
            local cellW = floor(availW / 3)
            local cellH = min(floor(cellW * 1.16), floor(availH / 3))
            cellW = min(cellW, floor(cellH * 0.96))
            local gridW = cellW * 3
            local gridH = cellH * 3
            local x0 = floor((w - gridW) * 0.5)
            local y0 = topY + floor((availH - gridH) * 0.5)

            -- 红木外框底座
            Draw.RoundRect(vg, x0 - 4, y0 - 4, gridW + 8, gridH + 8, 8, nvgRGBA(28, 15, 9, 255), nvgRGBA(168, 134, 82, 135), 1.2)

            local boothImg = Draw.GetImage(vg, "Textures/Cabinet/booth_bg.png")
            local slotRects = {}
            local slotMap = S.slotMap or {}
            for idx0 = 0, 8 do
                local col = idx0 % 3
                local row = floor(idx0 / 3)
                local cx = x0 + col * cellW
                local cy = y0 + row * cellH

                if boothImg and boothImg > 0 and nvgImagePattern then
                    nvgBeginPath(vg)
                    nvgRect(vg, cx, cy, cellW, cellH)
                    nvgFillPaint(vg, nvgImagePattern(vg, cx, cy, cellW, cellH, 0, boothImg, 1.0))
                    nvgFill(vg)
                else
                    Draw.RoundRect(vg, cx + 1, cy + 1, cellW - 2, cellH - 2, 4, nvgRGBA(36, 12, 16, 250))
                end

                local p = slotMap[idx0]
                slotRects[idx0 + 1] = { x = cx, y = cy, w = cellW, h = cellH, piece = p }

                if p then
                    PieceIcon2D.Draw(vg, p, cx + cellW * 0.5, cy + cellH * 0.45, cellW * 0.72, cellH * 0.62)
                    local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
                    local badge = p.unique and "孤" or g.seal
                    local bCol = p.unique and { 248, 218, 144, 255 } or (p.grade >= 3 and { 234, 198, 128, 255 } or { 218, 188, 136, 255 })
                    local txt = badge .. " " .. (p.name or "藏品")
                    local ly = cy + cellH - 12
                    Draw.RoundRect(vg, cx + 4, ly - 8, cellW - 8, 16, 4, nvgRGBA(16, 8, 6, 175))
                    Draw.TextFit(vg, cx + cellW * 0.5, ly, txt, cellW - 12, 10, bCol, "c", "m", "serif", "bold")
                else
                    Draw.Text(vg, cx + cellW * 0.5, cy + cellH - 12, "空", 9.5, C.text3, "c", "m", "serif")
                end
            end
            S.slotRects = slotRects
        end,
        onDown = function(x, y)
            if not S then return end
            if S.inspectPiece and S.inspectTurn then
                S.drag = { x = x, y = y }
                S.inspectTurn:Start()
                return
            end
            S.tap = { x = x, y = y }
        end,
        onMove = function(x, y)
            if not S then return end
            if S.inspectPiece and S.drag and S.inspectTurn then
                S.inspectTurn:Move(x - S.drag.x, y - S.drag.y)
                S.drag = { x = x, y = y }
            end
        end,
        onUp = function(x, y)
            if not S then return end
            if S.inspectPiece then
                if S.inspectTurn then S.inspectTurn:End() end
                S.drag = nil
                return
            end
            local tp = S.tap
            S.tap = nil
            if not tp then return end
            if sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end

            for _, sr in ipairs(S.slotRects or {}) do
                if sr.piece and x >= sr.x and x <= sr.x + sr.w and y >= sr.y and y <= sr.y + sr.h then
                    Audio.Play("click", 0.7)
                    openInspect(sr.piece)
                    return
                end
            end
        end,
    }

    page = UI.Panel {
        id = "cabinetPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            shelfBar,
            UI.Panel {
                position = "absolute", left = 0, right = 0, bottom = 72,
                alignItems = "center", pointerEvents = "box-none",
                children = { processBtn },
            },
            UI.Panel {
                position = "absolute", left = 12, right = 12, bottom = 18,
                flexDirection = "row", alignItems = "center", gap = 6,
                pointerEvents = "box-none",
                children = { codexBtn, compareBtn, marketWrap, mineBtn },
            },
            inspectPanel,
            nameMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Economy.EnsureDaily()
    local root = Gfx.scene:CreateChild("CabinetStage")
    S = { root = root, slotMap = {}, slotRects = {}, shelfPage = 1 }

    setHome2DBackground()
    if shopTitleLbl then shopTitleLbl:SetText(Store.ShopName() .. "珠宝") end
    rebuildCabinetSlots()
    refreshHaulAndBadges()
    Kit.RefreshChrome()

    local needName = (not data.qaBoot) and (not Store.state.shopName or Store.state.shopName == "")
    if nameMask then nameMask:SetVisible(needName) end
    if inspectPanel then inspectPanel:SetVisible(false) end
    if data.qaBoot and data.qaInspectIdx and Store.state.pieces[data.qaInspectIdx] then
        openInspect(Store.state.pieces[data.qaInspectIdx])
    end
end

function M.Update(dt)
    if not S then return end
    if S.inspectPiece then
        if S.inspectTurn then S.inspectTurn:Update(dt) end
        if S.inspectHandle then S.inspectHandle:Update() end
    end
end

function M.Exit()
    if nameMask then nameMask:SetVisible(false) end
    if inspectPanel then inspectPanel:SetVisible(false) end
    if S then
        if S.inspectHandle then S.inspectHandle:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
