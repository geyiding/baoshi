-- 展柜主页：真实 3D 藏品轮览 + 证书查验 + 开张命名 + 下矿/经营/品相核心枢纽
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local Config = require("Config")
local Gfx = require("Core/Gfx")
local Judge = require("Core/Judge")
local Bench = require("Stages/Bench")
local Piece = require("Stages/Piece")
local App = require("App")

local M = {}
local C = Theme.C

---@type table|nil
local S = nil
---@type table|nil
local page, processBtn, prevBtn, nextBtn, haulMask, certMask, nameMask, nameInput
---@type table|nil
local certTitleLbl, certSubLbl, certQuoteLbl, certSellBtn, certDeliverBtn, shopTitleLbl, marketDot
---@type table[]
local certFactLabels = {}
---@type table[]
local haulGrid = {}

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

local function showCurrentPiece()
    if not S then return end
    if S.handle then S.handle:Destroy(); S.handle = nil end
    if S.pieceNode then S.pieceNode:Remove(); S.pieceNode = nil end

    local ps = Store.state.pieces or {}
    if #ps == 0 then S.idx = 0; S.curPiece = nil; return end
    if S.idx < 1 then S.idx = #ps end
    if S.idx > #ps then S.idx = 1 end

    local p = ps[S.idx]
    S.curPiece = p
    S.pieceNode = S.root:CreateChild("CabinetItem")
    S.turn = Bench.Turn.new(S.pieceNode, { yaw = -24, pitch = -18, auto = 18.0, minP = -45, maxP = 45 })
    S.pieceNode.position = (p.kind == "jade" or p.mount == "pendant") and Vector3(0, 0.25, 0) or Vector3(0, -0.05, 0)
    S.handle = Piece.Build(S.pieceNode, p, { bounces = 3, steps = 14 })
end

local function openHaulChooser()
    local haul = Store.state.haul or {}
    if #haul == 0 then Kit.ShowToast("矿篓暂无原石，先下矿吧"); return end
    for i = 1, 4 do
        local slot = haulGrid[i]
        local r = haul[i]
        if slot then
            if r then
                local isJade = r.kind == "jade"
                slot.btn:SetText(isJade and "翡翠原石" or "宝石毛料")
                slot.btn:SetDisabled(false)
                slot.btn:SetVisible(true)
            else
                slot.btn:SetVisible(false)
            end
        end
    end
    haulMask:SetVisible(true)
end

local function openCertModal()
    if not S or not S.curPiece then Kit.ShowToast("展柜空空如也"); return end
    local p = S.curPiece
    local info = Piece.CertInfo(p)
    if not info then return end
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
    if p.master then
        certSellBtn:SetText("恩师赠藏")
        certSellBtn:SetDisabled(true)
    else
        certSellBtn:SetText(string.format("售出 +%d金", info.price))
        certSellBtn:SetDisabled(false)
    end
    local ordIdx = Economy.FindMatchingOrderForPiece(p)
    if ordIdx then
        certDeliverBtn:SetVisible(true)
        certDeliverBtn:SetText("交委托")
        S.matchOrderIdx = ordIdx
    else
        certDeliverBtn:SetVisible(false)
        S.matchOrderIdx = nil
    end
    certMask:SetVisible(true)
end

function M.Build()
    local topbar = Kit.Topbar { titleText = Store.ShopName() .. "珠宝", titleId = "cabinetShopTitle" }
    shopTitleLbl = UI.FindById("cabinetShopTitle")

    prevBtn = Kit.Btn {
        text = "‹",
        variant = "secondary",
        width = 40,
        height = 44,
        paddingHorizontal = 4,
        onClick = function()
            if not S then return end
            S.idx = S.idx - 1
            showCurrentPiece()
        end,
    }
    nextBtn = Kit.Btn {
        text = "›",
        variant = "secondary",
        width = 40,
        height = 44,
        paddingHorizontal = 4,
        onClick = function()
            if not S then return end
            S.idx = S.idx + 1
            showCurrentPiece()
        end,
    }

    processBtn = Kit.Btn {
        text = "开石",
        variant = "gold",
        height = 38,
        paddingHorizontal = 18,
        visible = false,
        onClick = openHaulChooser,
    }

    local mineBtn = Kit.Btn {
        text = "下矿",
        variant = "primary",
        flexGrow = 1.1,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 6,
        onClick = function() App.Goto("mine", {}) end,
    }

    marketDot = UI.Panel {
        width = 8,
        height = 8,
        borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute",
        right = 4,
        top = 4,
        visible = false,
        pointerEvents = "none",
    }

    local marketBtn = Kit.Btn {
        text = "经营",
        variant = "gold",
        width = "100%",
        height = 44,
        paddingHorizontal = 6,
        onClick = function() App.Goto("market", { tab = 1 }) end,
    }
    local marketWrap = UI.Panel {
        flexGrow = 1.1,
        flexBasis = 0,
        position = "relative",
        overflow = "visible",
        children = { marketBtn, marketDot },
    }

    local certBtn = Kit.Btn {
        text = "证书",
        variant = "secondary",
        flexGrow = 0.95,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 6,
        onClick = openCertModal,
    }

    local compareBtn = Kit.Btn {
        text = "品相",
        variant = "secondary",
        flexGrow = 0.95,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 6,
        onClick = function()
            local sp = (S and S.curPiece and S.curPiece.kind == "jade") and "jade" or (S and S.curPiece and S.curPiece.species) or "sapphire"
            App.Goto("compare", { species = sp })
        end,
    }

    -- 开石选择框
    haulGrid = {}
    local slotBtns = {}
    for i = 1, 4 do
        local btn = Kit.Btn {
            text = "原石",
            variant = "gold",
            width = "46%",
            height = 46,
            onClick = function()
                local r = Store.state.haul and Store.state.haul[i]
                if not r then return end
                table.remove(Store.state.haul, i)
                Store.MarkDirty()
                haulMask:SetVisible(false)
                refreshHaulAndBadges()
                if r.kind == "jade" then
                    App.Goto("jadecut", { rough = r })
                else
                    App.Goto("strip", { rough = r })
                end
            end,
        }
        haulGrid[i] = { btn = btn }
        slotBtns[#slotBtns + 1] = btn
    end

    haulMask = UI.Panel {
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 175 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 50, pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "88%", maxWidth = 360, padding = 18, gap = 12,
                backgroundColor = { 24, 19, 16, 248 },
                borderRadius = 14, borderWidth = 1, borderColor = C.line2,
                children = {
                    UI.Label { text = "挑一块开石", fontSize = 17, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    UI.Label { text = "外皮只说三分话，剥开见真章", fontSize = 12, fontColor = C.text2, alignSelf = "center" },
                    UI.Panel { width = "100%", flexDirection = "row", flexWrap = "wrap", gap = 10, justifyContent = "center", children = slotBtns },
                    Kit.Btn { text = "先放着", variant = "secondary", width = "100%", onClick = function() haulMask:SetVisible(false) end },
                },
            },
        },
    }

    -- 证书弹窗
    certTitleLbl = UI.Label { text = "藏品", fontSize = 18, fontFamily = "serif", fontWeight = "bold", fontColor = { 28, 20, 14, 255 } }
    certSubLbl = UI.Label { text = "估价", fontSize = 13, fontColor = { 163, 38, 46, 255 }, fontWeight = "bold" }
    certQuoteLbl = UI.Label { text = "", fontSize = 12.5, fontColor = { 68, 52, 38, 255 }, whiteSpace = "wrap" }
    certFactLabels = {}
    local factCols = {}
    for i = 1, 4 do
        local vLbl = UI.Label { text = "-", fontSize = 12, fontColor = { 28, 20, 14, 255 }, fontWeight = "bold" }
        local kLbl = UI.Label { text = "-", fontSize = 10.5, fontColor = { 112, 92, 74, 255 } }
        certFactLabels[i] = { k = kLbl, v = vLbl }
        factCols[i] = UI.Panel { flexGrow = 1, alignItems = "center", gap = 2, children = { vLbl, kLbl } }
    end

    certSellBtn = Kit.Btn {
        text = "售出",
        variant = "primary",
        flexGrow = 1,
        onClick = function()
            if not S or not S.curPiece or S.curPiece.master then return end
            local p = S.curPiece
            local price = math.floor(p.price or 0)
            Store.RemovePiece(p.id)
            Store.state.money = Store.state.money + price
            Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
            Store.MarkDirty()
            Store.Flush()
            Audio.Play("coin")
            certMask:SetVisible(false)
            showCurrentPiece()
            refreshHaulAndBadges()
            Kit.RefreshChrome()
            Kit.ShowToast(string.format("售得 %d 金", price))
        end,
    }

    certDeliverBtn = Kit.Btn {
        text = "交委托",
        variant = "gold",
        flexGrow = 1,
        visible = false,
        onClick = function()
            if not S or not S.curPiece or not S.matchOrderIdx then return end
            local ok, a, b = Economy.DeliverOrder(S.matchOrderIdx, S.curPiece.id)
            if ok then
                Audio.Play("coin")
                certMask:SetVisible(false)
                showCurrentPiece()
                refreshHaulAndBadges()
                Kit.RefreshChrome()
                Kit.ShowToast(string.format("交货 +%d金 +%d声望", a, b))
            end
        end,
    }

    certMask = UI.Panel {
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 175 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 55, pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "88%", maxWidth = 360, padding = 18, gap = 10,
                backgroundColor = { 242, 234, 218, 252 },
                borderRadius = 14, borderWidth = 1.5, borderColor = { 168, 134, 82, 200 },
                children = {
                    certTitleLbl,
                    certSubLbl,
                    UI.Panel { width = "100%", flexDirection = "row", paddingVertical = 6, children = factCols },
                    certQuoteLbl,
                    UI.Panel { width = "100%", flexDirection = "row", gap = 8, marginTop = 4, children = { certSellBtn, certDeliverBtn } },
                    Kit.Btn { text = "收起证书", variant = "secondary", width = "100%", onClick = function() certMask:SetVisible(false) end },
                },
            },
        },
    }

    -- 初次开张命名弹窗
    nameInput = UI.TextField {
        width = "100%", height = 40, placeholder = "宝匠（最多4字）",
        fontSize = 14, textColor = C.paper,
        backgroundColor = { 16, 12, 10, 240 }, borderColor = C.line2, borderWidth = 1, borderRadius = 8,
    }
    nameMask = UI.Panel {
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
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
            local rank = Economy.GetRank(Store.state.fame)
            local cap = Config.CabinetCapacity(Store.state)
            local curN = #(Store.state.pieces or {})
            Draw.Text(vg, w * 0.5, 68, string.format("第 %d 天 · %s · 展位 %d/%d", Store.state.day or 1, rank.name, curN, cap), 12, C.text2, "c", "m", "serif", "bold", 0.5)

            if not S.curPiece then
                Draw.Text(vg, w * 0.5, h * 0.45, "展柜空着，下矿淘几块原石吧", 14, C.text3, "c", "m", "serif")
                return
            end
            local p = S.curPiece
            local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
            Draw.TextFit(vg, w * 0.5, 108, p.name or "馆藏", w - 96, 22, C.paper, "c", "m", "serif", "bold", 1.5)
            local sub = p.kind == "jade"
                and string.format("%s · %d 金", p.master and "恩师赠藏" or "翡翠成件", math.floor(p.price or 0))
                or string.format("%.2fct · %d 金", p.carat or 1.0, math.floor(p.price or 0))
            Draw.TextFit(vg, w * 0.5, 134, sub, w - 96, 12.5, C.text2, "c", "m", "serif", "normal", 0.5)
            Draw.Seal(vg, w - 34, 118, 28, p.unique and "孤" or g.seal)

            if curN > 0 then
                Draw.Text(vg, w * 0.5, h - 134, string.format("展品 %d / %d · 拖动鉴赏", S.idx, curN), 11.5, C.text3, "c", "m", "serif", "normal", 0.5)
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
        id = "cabinetPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel { position = "absolute", left = 10, top = "44%", pointerEvents = "box-none", children = { prevBtn } },
            UI.Panel { position = "absolute", right = 10, top = "44%", pointerEvents = "box-none", children = { nextBtn } },
            UI.Panel {
                position = "absolute", left = 0, right = 0, bottom = 78,
                alignItems = "center", pointerEvents = "box-none",
                children = { processBtn },
            },
            UI.Panel {
                position = "absolute", left = 12, right = 12, bottom = 22,
                flexDirection = "row", alignItems = "center", gap = 6,
                pointerEvents = "box-none",
                children = { mineBtn, marketWrap, certBtn, compareBtn },
            },
            haulMask,
            certMask,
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
    S = { root = root, idx = data.idx or 1 }
    Bench.Setup(root, { cam = { 0, 1.5, -7.8 }, look = { 0, 0.1, 0 }, fov = 38, floor = "leather", floorY = -1.35 })

    local ped = root:CreateChild("Pedestal")
    ped.position = Vector3(0, -1.24, 0)
    local cg = ped:CreateComponent("CustomGeometry")
    local segs, R, H = 36, 1.25, 0.22
    local mat = Gfx.MatPBR({ 0.11, 0.06, 0.07 }, 0.85, 0.05)
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local up = Vector3(0, 1, 0)
    for i = 0, segs - 1 do
        local a0 = (i / segs) * math.pi * 2
        local a1 = ((i + 1) / segs) * math.pi * 2
        local x0, z0 = math.cos(a0) * R, math.sin(a0) * R
        local x1, z1 = math.cos(a1) * R, math.sin(a1) * R
        cg:DefineVertex(Vector3(0, H * 0.5, 0)); cg:DefineNormal(up)
        cg:DefineVertex(Vector3(x1, H * 0.5, z1)); cg:DefineNormal(up)
        cg:DefineVertex(Vector3(x0, H * 0.5, z0)); cg:DefineNormal(up)
        local n0 = Vector3(x0, 0, z0).normalized
        cg:DefineVertex(Vector3(x0, -H * 0.5, z0)); cg:DefineNormal(n0)
        cg:DefineVertex(Vector3(x1, H * 0.5, z1)); cg:DefineNormal(n0)
        cg:DefineVertex(Vector3(x0, H * 0.5, z0)); cg:DefineNormal(n0)
        cg:DefineVertex(Vector3(x0, -H * 0.5, z0)); cg:DefineNormal(n0)
        cg:DefineVertex(Vector3(x1, -H * 0.5, z1)); cg:DefineNormal(n0)
        cg:DefineVertex(Vector3(x1, H * 0.5, z1)); cg:DefineNormal(n0)
    end
    cg:Commit()
    cg:SetMaterial(mat)

    if shopTitleLbl then shopTitleLbl:SetText(Store.ShopName() .. "珠宝") end
    showCurrentPiece()
    refreshHaulAndBadges()
    Kit.RefreshChrome()

    if not data.qaBoot and (not Store.state.shopName or Store.state.shopName == "") then
        nameMask:SetVisible(true)
    end
end

function M.Update(dt)
    if not S then return end
    if S.turn then S.turn:Update(dt) end
    if S.handle then S.handle:Update() end
end

function M.Exit()
    if S then
        if S.handle then S.handle:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M