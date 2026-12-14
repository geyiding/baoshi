-- 经营前厅（纯 2D 第一人称接待桌）：客人委托 / 逢七夜市拍卖
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Judge = require("Core/Judge")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min = math.floor, math.max, math.min

-- 6 家主顾角色立绘配置（原生透明半身像）
local CLIENT_PROFILES = {
    ["街口银楼"] = { id = "silver_merchant", role = "银楼掌柜", portrait = "Textures/Clients/silver_merchant.png" },
    ["南市玉器行"] = { id = "jade_boss", role = "玉器行东", portrait = "Textures/Clients/jade_boss.png" },
    ["林家绣楼"] = { id = "embroidery_lady", role = "绣楼东家", portrait = "Textures/Clients/embroidery_lady.png" },
    ["沈氏婚庆"] = { id = "noble_madam", role = "大宅贵妇", portrait = "Textures/Clients/noble_madam.png" },
    ["茶馆古玩客"] = { id = "tea_scholar", role = "古玩雅士", portrait = "Textures/Clients/tea_scholar.png" },
    ["城东藏家"] = { id = "eastern_collector", role = "名流藏家", portrait = "Textures/Clients/eastern_collector.png" },
}

local TAB_NAMES = { "前厅来客", "原石公盘" }

---@type table|nil
local page, tabRow, orderTabBtn, aucTabBtn, aucDot, pickMask
---@type table|nil
local dockOrdIdxLbl, dockSubLbl, dockPrimaryBtn, dockSecondaryBtn, dockNextBtn
---@type table|nil
local dockBuyIdxLbl, dockBuySubLbl, buyAcceptBtn, buySmallBtn, buyBigBtn, buyPitchBtn, buyWalkNextBtn
---@type table|nil
local vipDock, vipTitleLbl, vipSubLbl, vipLampBtn, vipPushBtn, vipHammerBtn
---@type table|nil
local orderDock, buyerDock, auctionDock, aucBuyBtn, aucSellBtn, aucSkipBtn, aucLogLbl
---@type table[]
local pickRows = {}

local st = {
    tab = 1,
    guestIdx = 1,
    vip = nil,
    lastAucLogs = {},
    onPick = nil,
}

local refreshAll

local function openPiecePicker(candidates, onPick)
    st.onPick = onPick
    for i = 1, 6 do
        local row = pickRows[i]
        local p = candidates[i]
        if row then
            if p then
                local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
                row.btn:SetText(string.format("%s · %s · %d金", p.name or "藏品", g.name, floor(p.price or 0)))
                row.btn:SetVisible(true)
                row.piece = p
            else
                row.btn:SetVisible(false)
                row.piece = nil
            end
        end
    end
    if #candidates == 0 then
        Kit.ShowToast("展柜暂无可交付藏品", true)
        return
    end
    pickMask:SetVisible(true)
end

local function deliverCurrentOrder()
    local guests = Economy.GetParlorGuests()
    local g = guests[st.guestIdx]
    if not g or g.guestType ~= "commission" then return end
    local ord, ordIdx = g.order, g.orderIdx
    local cands = Economy.FindMatchingPieces(ord)
    if #cands == 1 then
        local ok, rew, fg = Economy.DeliverOrder(ordIdx, cands[1].id)
        if ok then
            Audio.Play("coin")
            refreshAll()
            Kit.ShowToast(string.format("成交 +%d金 +%d声望", rew, fg))
        end
    elseif #cands > 1 then
        openPiecePicker(cands, function(p)
            local ok, rew, fg = Economy.DeliverOrder(ordIdx, p.id)
            if ok then
                Audio.Play("coin")
                refreshAll()
                Kit.ShowToast(string.format("成交 +%d金 +%d声望", rew, fg))
            end
        end)
    end
end

local function runHaggle(action)
    local guests = Economy.GetParlorGuests()
    local g = guests[st.guestIdx]
    if not g or g.guestType ~= "buyer" then return end
    local ok, outcome, info = Economy.HaggleAction(g.buyer.id, action)
    if not ok then
        Kit.ShowToast(type(outcome) == "string" and outcome or "操作无效", true)
        return
    end
    if outcome == "sold" then
        Audio.Play("coin")
        Audio.Play("stamp")
        Kit.ShowToast(string.format("成交 +%d金 +%d声望", floor(info.price or 0), floor(info.fame or 0)))
    elseif outcome == "walked" then
        Audio.Play("drop", 0.7)
        Kit.ShowToast("客人拂袖离席，藏品留柜", true)
    elseif outcome == "pitched" then
        Audio.Play("sparkle")
    else
        Audio.Play("click")
    end
    refreshAll()
end

local function stepGuest(delta)
    local guests = Economy.GetParlorGuests()
    local n = max(1, #guests)
    st.guestIdx = ((st.guestIdx - 1 + delta) % n) + 1
    refreshAll()
end

local function refreshGuestDocks()
    Economy.EnsureDaily()
    local guests = Economy.GetParlorGuests()
    local count = max(1, #guests)
    st.guestIdx = max(1, min(count, st.guestIdx or 1))
    local g = guests[st.guestIdx]
    if not g then
        if orderDock then orderDock:SetVisible(false) end
        if buyerDock then buyerDock:SetVisible(false) end
        return
    end

    local inGuestTab = (st.tab == 1)
    if g.guestType == "commission" then
        if orderDock then orderDock:SetVisible(inGuestTab) end
        if buyerDock then buyerDock:SetVisible(false) end
        local ord = g.order
        dockOrdIdxLbl:SetText(string.format("定制 %d/%d · %s", st.guestIdx, count, ord.title))
        local matches = Economy.FindMatchingPieces(ord)
        local matchStr = #matches > 0 and string.format("可交 %d 件", #matches) or "暂无成件"
        dockSubLbl:SetText(string.format("赏金 %d金 · +%d声望 · %s", ord.reward or 0, ord.fame or 10, matchStr))

        if #matches > 0 then
            dockPrimaryBtn:SetText(string.format("交付(%d)", #matches))
            dockPrimaryBtn:SetVisible(true)
            dockSecondaryBtn:SetVisible(false)
            dockNextBtn:SetVisible(true)
        else
            dockPrimaryBtn:SetVisible(false)
            dockSecondaryBtn:SetVisible(true)
            dockNextBtn:SetVisible(true)
        end
    else
        if orderDock then orderDock:SetVisible(false) end
        if buyerDock then buyerDock:SetVisible(inGuestTab) end
        local b, p = g.buyer, g.piece
        dockBuyIdxLbl:SetText(string.format("看货 %d/%d · %s", st.guestIdx, count, p.name or "展柜藏品"))
        local baseV = max(1, floor(b.baseVal or p.price or 400))
        local offerV = floor(b.offer or baseV)
        local pct = floor((offerV - baseV) / baseV * 100 + 0.5)
        local pctTag = pct >= 0 and ("+" .. tostring(pct) .. "%") or (tostring(pct) .. "%")
        if b.state == "walked" then
            dockBuySubLbl:SetText("来客已离席 · 藏品留于展柜")
            buyAcceptBtn:SetVisible(false)
            buySmallBtn:SetVisible(false)
            buyBigBtn:SetVisible(false)
            buyPitchBtn:SetVisible(false)
            buyWalkNextBtn:SetVisible(true)
        else
            dockBuySubLbl:SetText(string.format("估价 %d金 · 出价 %d金 (%s)", baseV, offerV, pctTag))
            buyAcceptBtn:SetVisible(true)
            buySmallBtn:SetVisible(true)
            buyBigBtn:SetVisible(true)
            buyPitchBtn:SetVisible(true)
            buyPitchBtn:SetText(b.pitched and "已亮艺" or "亮艺")
            buyPitchBtn:SetDisabled(b.pitched and true or false)
            buyWalkNextBtn:SetVisible(false)
        end
    end
end

local function refreshAuctionDock()
    local isDay = Economy.IsAuctionDay()
    if isDay then
        local auc = Economy.EnsureAuction()
        local cost = auc.lot and floor(auc.lot.price or 2400) or 2400
        aucBuyBtn:SetText(auc.bought and "已拍得" or string.format("拍下 %d金", cost))
        aucBuyBtn:SetDisabled(auc.bought or (Store.state.money or 0) < cost)
        aucBuyBtn:SetVisible(true)
        aucSellBtn:SetVisible(true)
        aucSkipBtn:SetVisible(false)
    else
        aucBuyBtn:SetVisible(false)
        aucSellBtn:SetVisible(false)
        aucSkipBtn:SetVisible(true)
    end
    if #st.lastAucLogs > 0 then
        aucLogLbl:SetText(table.concat(st.lastAucLogs, "  ->  "))
        aucLogLbl:SetVisible(true)
    else
        aucLogLbl:SetVisible(false)
    end
end

local function runVipAction(action)
    if not st.vip then return end
    local ok, outcome, info = Economy.VipBidAction(st.vip, action)
    if not ok then
        Kit.ShowToast(type(outcome) == "string" and outcome or "操作无效", true)
        return
    end
    if outcome == "lamped" then
        Audio.Play("sparkle")
        Audio.Play("whoosh", 0.7)
    elseif outcome == "pushed" then
        Audio.Play("meet")
    elseif outcome == "sold" then
        Audio.Play("stamp")
        Audio.Play("coin")
        local p = info and info.price or 0
        local f = info and info.fame or 0
        Kit.RefreshChrome()
        Kit.ShowToast(string.format("落槌成交 +%d金 +%d声望", floor(p), floor(f)))
        st.vip = nil
        App.Goto("cabinet", { tab = 2 })
        return
    end
    refreshAll()
end

local function refreshVipDock()
    local vip = st.vip
    if not vip then
        if vipDock then vipDock:SetVisible(false) end
        return
    end
    if orderDock then orderDock:SetVisible(false) end
    if buyerDock then buyerDock:SetVisible(false) end
    if auctionDock then auctionDock:SetVisible(false) end
    if vipDock then vipDock:SetVisible(true) end

    local p = vip.piece or {}
    local base = max(1, floor(vip.basePrice or 1000))
    local cur = floor(vip.currentBid or base)
    local pct = floor((cur - base) / base * 100 + 0.5)
    local ld = vip.bidders and vip.bidders[vip.leadIdx or 1]
    vipTitleLbl:SetText(string.format("包厢抢拍 · 第%d/%d轮 · %s", vip.round or 1, vip.maxRounds or 3, p.name or "珍宝"))
    vipSubLbl:SetText(string.format("现价 %d金 (+%d%%) · %s领衔", cur, pct, ld and ld.client or ""))
    vipLampBtn:SetText(vip.usedLamp and "已压灯" or "压灯显宝")
    vipLampBtn:SetDisabled(vip.usedLamp == true or vip.closed == true)
    vipPushBtn:SetDisabled((vip.round or 1) >= (vip.maxRounds or 3) or vip.closed == true)
    vipHammerBtn:SetDisabled(vip.closed == true)
end

refreshAll = function()
    if not page then return end
    if tabRow then tabRow:SetVisible(st.vip == nil) end
    if st.vip then
        refreshVipDock()
        Kit.RefreshChrome()
        return
    end
    if vipDock then vipDock:SetVisible(false) end
    if orderTabBtn then orderTabBtn:SetStyle({ borderColor = st.tab == 1 and C.gold or C.line2 }) end
    if aucTabBtn then aucTabBtn:SetStyle({ borderColor = st.tab == 2 and C.gold or C.line2 }) end
    if aucDot then aucDot:SetVisible(Economy.IsAuctionDay()) end
    if auctionDock then auctionDock:SetVisible(st.tab == 2) end
    refreshGuestDocks()
    refreshAuctionDock()
    Kit.RefreshChrome()
end

local function switchTab(idx)
    if idx == 2 then
        App.Goto("public_auction", {})
        return
    end
    st.tab = 1
    refreshAll()
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function() App.Goto("home", {}) end,
    }

    orderTabBtn = Kit.Btn {
        text = TAB_NAMES[1],
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 36,
        fontSize = 12.5,
        onClick = function() switchTab(1) end,
    }
    aucDot = UI.Panel {
        width = 8, height = 8, borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute", right = 4, top = 4,
        visible = false, pointerEvents = "none",
    }
    aucTabBtn = Kit.Btn {
        text = TAB_NAMES[2],
        variant = "secondary",
        width = "100%",
        height = 36,
        fontSize = 12.5,
        onClick = function() switchTab(2) end,
    }
    local aucWrap = UI.Panel {
        flexGrow = 1, flexBasis = 0, position = "relative", overflow = "visible",
        children = { aucTabBtn, aucDot },
    }
    local dayBtn = Kit.Btn {
        text = "明日",
        variant = "secondary",
        width = 72,
        height = 36,
        fontSize = 12.5,
        paddingHorizontal = 6,
        onClick = function()
            local d, delivered = Economy.AdvanceDay()
            Audio.Play("click")
            refreshAll()
            if (delivered or 0) > 0 then
                Kit.ShowToast(string.format("第%d天 · 矿队送%d石", d, delivered))
            else
                Kit.ShowToast(string.format("来到第 %d 天", d))
            end
        end,
    }

    -- 客人委托桌面底座
    dockOrdIdxLbl = UI.Label { text = "定制 1/3", fontSize = 12.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, whiteSpace = "nowrap", flexShrink = 1 }
    dockSubLbl = UI.Label { text = "赏金", fontSize = 12, fontColor = C.paper, whiteSpace = "nowrap" }
    dockPrimaryBtn = Kit.Btn {
        text = "交付成件",
        variant = "gold",
        flexGrow = 1.2,
        flexBasis = 0,
        height = 44,
        fontSize = 13.5,
        onClick = deliverCurrentOrder,
    }
    dockSecondaryBtn = Kit.Btn {
        text = "去工坊",
        variant = "jade",
        flexGrow = 1.2,
        flexBasis = 0,
        height = 44,
        fontSize = 13.5,
        visible = false,
        onClick = function() App.Goto("workshop", {}) end,
    }
    dockNextBtn = Kit.Btn {
        text = "下一位",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        onClick = function() stepGuest(1) end,
    }

    orderDock = UI.Panel {
        width = "100%", height = 138, padding = 14, gap = 6,
        justifyContent = "center",
        children = {
            UI.Panel {
                width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 6,
                children = {
                    Kit.Btn {
                        text = "‹", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4,
                        onClick = function() stepGuest(-1) end,
                    },
                    dockOrdIdxLbl,
                    Kit.Btn {
                        text = "›", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4,
                        onClick = function() stepGuest(1) end,
                    },
                },
            },
            dockSubLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 8,
                children = { dockPrimaryBtn, dockSecondaryBtn, dockNextBtn },
            },
        },
    }

    -- 现货看货议价桌面底座
    dockBuyIdxLbl = UI.Label { text = "看货 1/2", fontSize = 12.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, whiteSpace = "nowrap", flexShrink = 1 }
    dockBuySubLbl = UI.Label { text = "出价", fontSize = 12, fontColor = C.paper, whiteSpace = "nowrap" }
    buyAcceptBtn = Kit.Btn {
        text = "成交", variant = "gold", flexGrow = 1.05, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runHaggle("accept") end,
    }
    buySmallBtn = Kit.Btn {
        text = "小抬", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runHaggle("small") end,
    }
    buyBigBtn = Kit.Btn {
        text = "狠抬", variant = "primary", flexGrow = 1, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runHaggle("big") end,
    }
    buyPitchBtn = Kit.Btn {
        text = "亮艺", variant = "jade", flexGrow = 1, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runHaggle("pitch") end,
    }
    buyWalkNextBtn = Kit.Btn {
        text = "下一位", variant = "secondary", width = "100%", height = 44, fontSize = 13, visible = false,
        onClick = function() stepGuest(1) end,
    }

    buyerDock = UI.Panel {
        width = "100%", height = 138, padding = 14, gap = 6,
        justifyContent = "center", visible = false,
        children = {
            UI.Panel {
                width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 6,
                children = {
                    Kit.Btn {
                        text = "‹", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4,
                        onClick = function() stepGuest(-1) end,
                    },
                    dockBuyIdxLbl,
                    Kit.Btn {
                        text = "›", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4,
                        onClick = function() stepGuest(1) end,
                    },
                },
            },
            dockBuySubLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 5,
                children = { buyAcceptBtn, buySmallBtn, buyBigBtn, buyPitchBtn, buyWalkNextBtn },
            },
        },
    }

    -- 贵宾包厢多客抢拍桌面底座
    vipTitleLbl = UI.Label { text = "包厢抢拍", fontSize = 12.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, whiteSpace = "nowrap", flexShrink = 1 }
    vipSubLbl = UI.Label { text = "最高出价", fontSize = 12, fontColor = C.paper, whiteSpace = "nowrap" }
    vipLampBtn = Kit.Btn {
        text = "压灯显宝", variant = "jade", flexGrow = 1, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runVipAction("lamp") end,
    }
    vipPushBtn = Kit.Btn {
        text = "借势抬价", variant = "gold", flexGrow = 1, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runVipAction("push") end,
    }
    vipHammerBtn = Kit.Btn {
        text = "落槌成交", variant = "primary", flexGrow = 1, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runVipAction("hammer") end,
    }
    vipDock = UI.Panel {
        width = "100%", height = 138, padding = 14, gap = 6,
        justifyContent = "center", visible = false,
        children = {
            vipTitleLbl,
            vipSubLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 6,
                children = { vipLampBtn, vipPushBtn, vipHammerBtn },
            },
        },
    }

    -- 夜市拍卖桌面底座
    aucLogLbl = UI.Label { text = "", height = 20, fontSize = 11.5, fontColor = C.gold, whiteSpace = "nowrap", visible = false }
    aucBuyBtn = Kit.Btn {
        text = "拍下珍料",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        onClick = function()
            local ok, res = Economy.BuyAuctionLot()
            if ok then
                Audio.Play("coin")
                refreshAll()
                Kit.ShowToast("已拍得珍稀原石入篓")
            else
                Kit.ShowToast(res or "拍买失败", true)
            end
        end,
    }
    aucSellBtn = Kit.Btn {
        text = "选件送拍",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        onClick = function()
            local cands = {}
            for _, p in ipairs(Store.state.pieces or {}) do
                if not p.master then cands[#cands + 1] = p end
            end
            openPiecePicker(cands, function(p)
                local ok, res = Economy.ConsignAuction(p.id)
                if ok and type(res) == "table" then
                    st.lastAucLogs = {}
                    for _, lg in ipairs(res.logs or {}) do
                        st.lastAucLogs[#st.lastAucLogs + 1] = string.format("%s %d金", lg.who, lg.price)
                    end
                    Audio.Play("stamp")
                    Audio.Play("coin")
                    refreshAll()
                    Kit.ShowToast(string.format("落槌 +%d金 +%d声望", res.finalPrice, res.fame))
                else
                    Kit.ShowToast(type(res) == "string" and res or "无法送拍", true)
                end
            end)
        end,
    }
    aucSkipBtn = Kit.Btn {
        text = "歇业待拍",
        variant = "secondary",
        width = "100%",
        height = 44,
        fontSize = 13.5,
        onClick = function()
            local rem = max(1, Economy.DaysToAuction())
            for _ = 1, rem do Economy.AdvanceDay() end
            Audio.Play("whoosh")
            refreshAll()
            Kit.ShowToast(string.format("第 %d 天夜市拍卖开场", Store.state.day or 7))
        end,
    }

    auctionDock = UI.Panel {
        width = "100%", height = 138, padding = 14, gap = 8,
        justifyContent = "center", visible = false,
        children = {
            aucLogLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 8,
                children = { aucBuyBtn, aucSellBtn, aucSkipBtn },
            },
        },
    }

    -- 选件交付/送拍弹窗
    pickRows = {}
    local pickBtnList = {}
    for i = 1, 6 do
        local row = {}
        local b = Kit.Btn {
            text = "藏品",
            variant = "secondary",
            width = "100%",
            height = 40,
            fontSize = 12,
            onClick = function()
                pickMask:SetVisible(false)
                if st.onPick and row.piece then st.onPick(row.piece) end
            end,
        }
        row.btn = b
        pickRows[i] = row
        pickBtnList[i] = b
    end
    pickMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 175 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 390, padding = 20, gap = 8,
                children = {
                    UI.Label { text = "选择展柜成件", fontSize = 16, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    pickBtnList[1], pickBtnList[2], pickBtnList[3], pickBtnList[4], pickBtnList[5], pickBtnList[6],
                    Kit.Btn { text = "取消", variant = "secondary", width = "100%", onClick = function() pickMask:SetVisible(false) end },
                },
            },
        },
    }

    local parlorCanvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            local ox, oy, dw, dh = Draw.ImageCover(vg, "Textures/Scenes/parlor_desk_bg.png", 0, 0, w, h, 0.5)

            local topGrad = nvgLinearGradient(vg, 0, 0, 0, 128, nvgRGBA(8, 6, 5, 210), nvgRGBA(8, 6, 5, 0))
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, 128)
            nvgFillPaint(vg, topGrad)
            nvgFill(vg)

            local rank = Economy.GetRank(Store.state.fame)
            Draw.TextFit(vg, w * 0.5, 108, string.format("前厅接待 · 第 %d 天 · %s", Store.state.day or 1, rank.name), w - 32, 12, C.gold, "c", "m", "serif", "bold", 0.5)

            -- 柜台木沿顶线 & 红绒桌台面中心
            local deskRearY = oy + dh * 0.600
            local deskY = min(oy + dh * 0.658, h - 190)

            -- 下方操作底座方案二墨玉镶金框（替换旧版红木框）
            local dockH = 138
            local dockY = h - 14 - dockH
            Draw.RoundRect(vg, 14, dockY + 3, w - 28, dockH - 2, 10, nvgRGBA(0, 0, 0, 115))
            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 12, dockY, w - 24, dockH, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)

            if st.vip then
                local vip = st.vip
                local bidders = vip.bidders or {}
                local posFracs = { 0.19, 0.50, 0.81 }
                for i, bd in ipairs(bidders) do
                    local prof = CLIENT_PROFILES[bd.client]
                    local isLead = (i == (vip.leadIdx or 1))
                    if prof and prof.portrait then
                        local pH0, iw0, ih0 = Draw.GetImage(vg, prof.portrait)
                        if pH0 and pH0 > 0 and iw0 > 16 and ih0 > 16 then
                            local baseH = min(dh * 0.28, w * 0.42, max(136, deskRearY - 140))
                            local drawH = isLead and (baseH * 1.07) or (baseH * 0.96)
                            local drawW = drawH * iw0 / ih0
                            local px = floor(w * (posFracs[i] or 0.5))
                            if isLead and nvgRadialGradient then
                                local gp = nvgRadialGradient(vg, px, deskRearY - drawH * 0.45, 8, drawH * 0.55, nvgRGBA(235, 198, 118, 95), nvgRGBA(235, 198, 118, 0))
                                nvgBeginPath(vg)
                                nvgCircle(vg, px, deskRearY - drawH * 0.45, drawH * 0.55)
                                nvgFillPaint(vg, gp)
                                nvgFill(vg)
                            end
                            nvgSave(vg)
                            if nvgIntersectScissor then
                                nvgIntersectScissor(vg, 0, 0, w, deskRearY)
                            end
                            local al = bd.dropped and 0.40 or (isLead and 1.0 or 0.82)
                            Draw.ImageBox(vg, prof.portrait, px, deskRearY - drawH * 0.5 + 8, drawW, drawH, 0, al)
                            nvgRestore(vg)
                        end
                    end
                    -- 各位买家出价角标
                    local chipW = floor((w - 36) / 3)
                    local chipX = floor(w * (posFracs[i] or 0.5) - chipW * 0.5)
                    local chipY = floor(deskRearY - 30)
                    local cTex = isLead and "Textures/UI/btn_ink_active.png" or "Textures/UI/card_jade_item.png"
                    local cSpec = isLead and { dstX = 10, dstY = 10, srcX = 40, srcY = 36 } or { dstX = 10, dstY = 10, srcX = 24, srcY = 24 }
                    Draw.NineSlice(vg, cTex, chipX, chipY, chipW, 28, cSpec, bd.dropped and 0.55 or 0.96)
                    local bStr = bd.dropped and "离席" or string.format("%d金", floor(bd.bid or 0))
                    Draw.TextFit(vg, chipX + chipW * 0.5, chipY + 14, bStr, chipW - 10, 11, isLead and C.gold or C.paper, "c", "m", "sans", "bold")
                end

                -- 领衔买家宣纸报价卡
                local ld = bidders[vip.leadIdx or 1]
                if ld then
                    local qw = min(310, w - 36)
                    local qh = 56
                    local qx = floor((w - qw) * 0.5)
                    local qy = 122
                    Draw.PaperCard(vg, qx, qy, qw, qh, 8)
                    Draw.TextFit(vg, qx + 14, qy + 18, string.format("%s · %s（领衔 %d金）", ld.client, ld.tag, floor(ld.bid or 0)), qw - 28, 12, { 156, 34, 42, 255 }, "l", "m", "serif", "bold")
                    Draw.TextFit(vg, qx + 14, qy + 39, ld.quote or "", qw - 28, 12, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
                end

                -- 桌面中心陈列神料成品
                if nvgRadialGradient then
                    local rad = vip.usedLamp and 64 or 46
                    local ga = vip.usedLamp and 135 or 72
                    local gp = nvgRadialGradient(vg, w * 0.5, deskY - 6, 6, rad, nvgRGBA(246, 210, 128, ga), nvgRGBA(246, 210, 128, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, w * 0.5, deskY - 6, rad)
                    nvgFillPaint(vg, gp)
                    nvgFill(vg)
                end
                PieceIcon2D.Draw(vg, vip.piece, w * 0.5, deskY - 6, 92, 92)
            elseif st.tab == 1 then
                local guests = Economy.GetParlorGuests()
                local g = guests[st.guestIdx]
                if g then
                    local clientName = g.guestType == "buyer" and g.buyer.client or g.order.client
                    local prof = CLIENT_PROFILES[clientName]
                    local pHandle, iw, ih = 0, 0, 0
                    if prof and prof.portrait then
                        pHandle, iw, ih = Draw.GetImage(vg, prof.portrait)
                    end
                    local hasPortrait = (pHandle and pHandle > 0 and iw > 16 and ih > 16)
                    local pH = min(dh * 0.35, w * 0.54, max(168, deskRearY - 122))
                    if hasPortrait then
                        local pW = pH * iw / ih
                        local px = floor(max(pW * 0.48 + 4, min(w * 0.28, ox + dw * 0.26)))
                        nvgSave(vg)
                        if nvgIntersectScissor then
                            nvgIntersectScissor(vg, 0, 0, w, deskRearY)
                        end
                        Draw.ImageBox(vg, prof.portrait, px, deskRearY - pH * 0.5 + 7, pW, pH, 0, 1.0)
                        nvgRestore(vg)
                    end

                    -- 右上宣纸对话卡
                    local isBuyer = (g.guestType == "buyer")
                    local bw = hasPortrait and max(170, w - floor(w * 0.47) - 12) or min(312, w - 36)
                    local bh = isBuyer and 98 or 86
                    local bx = hasPortrait and (w - bw - 12) or floor((w - bw) * 0.5)
                    local by = floor(max(122, deskRearY - pH * 0.94))

                    if hasPortrait then
                        local pinX = floor(bx - 16)
                        local pinY = floor(by + bh * 0.52)
                        nvgSave(vg)
                        if nvgLineCap and NVG_ROUND then nvgLineCap(vg, NVG_ROUND) end
                        nvgBeginPath(vg)
                        nvgMoveTo(vg, bx + 4, pinY)
                        nvgLineTo(vg, pinX, pinY)
                        nvgStrokeColor(vg, nvgRGBA(10, 14, 12, 185))
                        nvgStrokeWidth(vg, 2.6)
                        nvgStroke(vg)
                        nvgBeginPath(vg)
                        nvgMoveTo(vg, bx + 4, pinY)
                        nvgLineTo(vg, pinX, pinY)
                        nvgStrokeColor(vg, nvgRGBA(226, 200, 144, 232))
                        nvgStrokeWidth(vg, 1.3)
                        nvgStroke(vg)
                        nvgRestore(vg)
                        Draw.ImageBox(vg, "Textures/UI/pin_jade_gold.png", pinX, pinY, 16, 16, 0, 1.0)
                    end

                    Draw.RoundRect(vg, bx + 3, by + 4, bw - 6, bh - 4, 8, nvgRGBA(0, 0, 0, 115))
                    Draw.NineSlice(vg, "Textures/UI/card_paper_ivory.png", bx, by, bw, bh, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 1.0)
                    if not isBuyer then
                        ---@type table
                        local ord = g.order
                        Draw.RoundRect(vg, bx + bw - 58, by + 13, 46, 18, 4, nvgRGBA(156, 34, 42, 22), nvgRGBA(156, 34, 42, 140), 0.9)
                        Draw.TextFit(vg, bx + bw - 35, by + 22, "定制委托", 42, 9.5, { 156, 34, 42, 255 }, "c", "m", "serif", "bold")
                        Draw.TextFit(vg, bx + 14, by + 23, clientName, bw - 78, 12, { 156, 34, 42, 255 }, "l", "m", "serif", "bold")
                        Draw.TextFit(vg, bx + 14, by + 46, "求制：" .. ord.title, bw - 28, 13.5, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
                        Draw.TextFit(vg, bx + 14, by + 67, string.format("赏金 %d 金 · +%d 声望", ord.reward or 0, ord.fame or 10), bw - 28, 11, { 118, 86, 46, 255 }, "l", "m", "serif", "bold")
                        -- 定制委托桌面留白，不陈列预设成品图
                    else
                        ---@type table
                        local b = g.buyer
                        ---@type table
                        local tr = Economy.BUYER_TRAITS[b.trait] or Economy.BUYER_TRAITS.easygoing
                        local tc = tr.col
                        local badgeW = 54
                        Draw.RoundRect(vg, bx + bw - badgeW - 12, by + 13, badgeW, 18, 4, nvgRGBA(tc[1], tc[2], tc[3], 235))
                        Draw.TextFit(vg, bx + bw - badgeW * 0.5 - 12, by + 22, tr.name, badgeW - 6, 9.5, { 255, 250, 240, 255 }, "c", "m", "serif", "bold")
                        Draw.TextFit(vg, bx + 14, by + 22, clientName, bw - badgeW - 32, 12, { 126, 46, 36, 255 }, "l", "m", "serif", "bold")
                        Draw.TextFit(vg, bx + 14, by + 48, b.moodLine or tr.lines.intro, bw - 26, 12.5, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
                        Draw.TextFit(vg, bx + 14, by + 75, string.format("出价 %d 金", floor(b.offer or 0)), bw - 82, 12.5, { 156, 34, 42, 255 }, "l", "m", "serif", "bold")

                        -- 耐心条（右上角点格）
                        local maxP = max(1, b.maxPatience or 3)
                        local curP = max(0, min(maxP, b.patience or 0))
                        local pipW, pipGap = 9, 3
                        local startPx = bx + bw - 14 - maxP * pipW - (maxP - 1) * pipGap
                        for pi = 1, maxP do
                            local px0 = startPx + (pi - 1) * (pipW + pipGap)
                            local filled = pi <= curP
                            Draw.RoundRect(vg, px0, by + 71, pipW, 8, 2, filled and nvgRGBA(52, 158, 118, 235) or nvgRGBA(168, 150, 125, 80), nvgRGBA(118, 86, 46, 120), 0.8)
                        end

                        -- 桌面中央真实陈列该客人看中的展柜成品
                        local sw = nvgRadialGradient and nvgRadialGradient(vg, w * 0.5, deskY + 26, 6, 42, nvgRGBA(0, 0, 0, 125), nvgRGBA(0, 0, 0, 0))
                        if sw then
                            nvgBeginPath(vg)
                            nvgEllipse(vg, w * 0.5, deskY + 26, 38, 12)
                            nvgFillPaint(vg, sw)
                            nvgFill(vg)
                        end
                        PieceIcon2D.Draw(vg, g.piece, w * 0.5, deskY - 6, 86, 86)
                    end
                end
            else
                -- 夜市拍卖视图（质感红木金边拍牌 + 细金指引线）
                local isDay = Economy.IsAuctionDay()
                local pw = min(296, w - 40)
                local ph = 78
                local px = floor((w - pw) * 0.5)
                local py = floor(max(134, deskY - 168))

                if isDay then
                    local tx, ty = w * 0.5, deskY - 4
                    nvgSave(vg)
                    if nvgLineCap and NVG_ROUND then nvgLineCap(vg, NVG_ROUND) end
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, w * 0.5, py + ph - 2)
                    nvgLineTo(vg, tx, ty - 42)
                    nvgStrokeColor(vg, nvgRGBA(10, 14, 12, 185))
                    nvgStrokeWidth(vg, 2.6)
                    nvgStroke(vg)
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, w * 0.5, py + ph - 2)
                    nvgLineTo(vg, tx, ty - 42)
                    nvgStrokeColor(vg, nvgRGBA(226, 200, 144, 232))
                    nvgStrokeWidth(vg, 1.3)
                    nvgStroke(vg)
                    nvgRestore(vg)
                    Draw.ImageBox(vg, "Textures/UI/pin_jade_gold.png", tx, ty - 42, 16, 16, 0, 1.0)
                end

                Draw.RoundRect(vg, px + 3, py + 4, pw - 6, ph - 4, 8, nvgRGBA(0, 0, 0, 115))
                Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", px, py, pw, ph, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)
                if isDay then
                    local auc = Economy.EnsureAuction()
                    local cost = auc.lot and floor(auc.lot.price or 2400) or 2400
                    Draw.TextFit(vg, w * 0.5, py + 24, auc.lot and auc.lot.title or "稀罕拍品", pw - 28, 15, C.gold, "c", "m", "serif", "bold")
                    Draw.TextFit(vg, w * 0.5, py + 52, string.format("夜市一口价 %d 金", cost), pw - 28, 12.5, C.paper, "c", "m", "serif")

                    local tex = (auc.lot and auc.lot.kind == "jade") and "Textures/Compare/jade.png" or "Textures/Compare/sapphire.png"
                    if nvgRadialGradient then
                        local gp = nvgRadialGradient(vg, w * 0.5, deskY - 4, 8, 56, nvgRGBA(235, 195, 118, 95), nvgRGBA(235, 195, 118, 0))
                        nvgBeginPath(vg)
                        nvgCircle(vg, w * 0.5, deskY - 4, 56)
                        nvgFillPaint(vg, gp)
                        nvgFill(vg)
                    end
                    Draw.ImageBox(vg, tex, w * 0.5, deskY - 4, 78, 78, 0, 1.0)
                else
                    local rem = Economy.DaysToAuction()
                    Draw.TextFit(vg, w * 0.5, py + 25, "拍卖会尚未开场", pw - 28, 15, C.gold, "c", "m", "serif", "bold")
                    Draw.TextFit(vg, w * 0.5, py + 53, string.format("每周日开拍 · 距开拍剩 %d 天", rem), pw - 24, 12, C.text2, "c", "m", "serif")
                end
            end
        end,
    }

    tabRow = UI.Panel {
        position = "absolute", left = 12, right = 12, top = 56,
        flexDirection = "row", alignItems = "center", gap = 6,
        pointerEvents = "box-none",
        children = { orderTabBtn, aucWrap, dayBtn },
    }

    page = UI.Panel {
        id = "marketPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "auto",
        children = {
            parlorCanvas,
            topbar,
            tabRow,
            UI.Panel {
                position = "absolute", left = 12, right = 12, bottom = 14,
                pointerEvents = "box-none",
                children = { orderDock, buyerDock, auctionDock, vipDock },
            },
            pickMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.032, 0.024, 0.020)
    pickMask:SetVisible(false)
    Economy.EnsureDaily()
    if data.vipPiece then
        st.vip = Economy.StartVipBidding(data.vipPiece)
        st.tab = 1
        refreshAll()
        return
    end
    st.vip = nil
    st.guestIdx = tonumber(data.guestIdx or data.ordIdx) or 1
    st.tab = 1
    refreshAll()
end

function M.Update(_)
end

function M.Exit()
    st.vip = nil
    if pickMask then pickMask:SetVisible(false) end
end

return M
