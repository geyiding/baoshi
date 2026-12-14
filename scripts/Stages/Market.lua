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

local TAB_NAMES = { "客人委托", "夜市拍卖" }

---@type table|nil
local page, orderTabBtn, aucTabBtn, aucDot, pickMask
---@type table|nil
local dockOrdIdxLbl, dockSubLbl, dockPrimaryBtn, dockSecondaryBtn, dockNextBtn
---@type table|nil
local orderDock, auctionDock, aucBuyBtn, aucSellBtn, aucSkipBtn, aucLogLbl
---@type table[]
local pickRows = {}

local st = {
    tab = 1,
    ordIdx = 1,
    lastAucLogs = {},
    onPick = nil,
}

local refreshAll

local function orderPieceSpec(ord)
    if not ord then return nil end
    if ord.kind == "jade" then
        local sk = ord.stone or "jade"
        local defHue = sk == "tianhuang" and "juhuang" or (sk == "jixue" and "dahong" or (sk == "hetian" and "yangzhi" or "green"))
        return {
            kind = "jade",
            stone = sk,
            product = ord.product or "buckle",
            hue = defHue,
            zhong = 0.78,
            green = 0.80,
            grade = ord.minGrade or 2,
        }
    else
        return {
            kind = "gem",
            species = ord.species or "amethyst",
            cut = ord.cut or "round",
            mount = ord.mount or "ring",
            metal = ord.metal or "gold",
            sat = 1.0,
            grade = ord.minGrade or 2,
        }
    end
end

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
    local orders = Store.state.orders or {}
    local ord = orders[st.ordIdx]
    if not ord then return end
    local cands = Economy.FindMatchingPieces(ord)
    if #cands == 1 then
        local ok, rew, fg = Economy.DeliverOrder(st.ordIdx, cands[1].id)
        if ok then
            Audio.Play("coin")
            refreshAll()
            Kit.ShowToast(string.format("成交 +%d金 +%d声望", rew, fg))
        end
    elseif #cands > 1 then
        openPiecePicker(cands, function(p)
            local ok, rew, fg = Economy.DeliverOrder(st.ordIdx, p.id)
            if ok then
                Audio.Play("coin")
                refreshAll()
                Kit.ShowToast(string.format("成交 +%d金 +%d声望", rew, fg))
            end
        end)
    end
end

local function refreshOrderDock()
    Economy.EnsureDaily()
    local orders = Store.state.orders or {}
    local count = max(1, #orders)
    st.ordIdx = max(1, min(count, st.ordIdx or 1))
    local ord = orders[st.ordIdx]
    if not ord then return end
    dockOrdIdxLbl:SetText(string.format("来客 %d/%d · %s", st.ordIdx, count, ord.title))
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

refreshAll = function()
    if not page then return end
    if orderTabBtn then orderTabBtn:SetStyle({ borderColor = st.tab == 1 and C.gold or C.line2 }) end
    if aucTabBtn then aucTabBtn:SetStyle({ borderColor = st.tab == 2 and C.gold or C.line2 }) end
    if aucDot then aucDot:SetVisible(Economy.IsAuctionDay()) end
    if orderDock then orderDock:SetVisible(st.tab == 1) end
    if auctionDock then auctionDock:SetVisible(st.tab == 2) end
    refreshOrderDock()
    refreshAuctionDock()
    Kit.RefreshChrome()
end

local function switchTab(idx)
    st.tab = (idx == 2) and 2 or 1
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
            local d = Economy.AdvanceDay()
            Audio.Play("click")
            refreshAll()
            Kit.ShowToast(string.format("来到第 %d 天", d))
        end,
    }

    -- 客人委托桌面底座
    dockOrdIdxLbl = UI.Label { text = "来客 1/3", fontSize = 13.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, whiteSpace = "nowrap", flexShrink = 1 }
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
        onClick = function()
            local n = max(1, #(Store.state.orders or {}))
            st.ordIdx = (st.ordIdx % n) + 1
            refreshAll()
        end,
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
                        onClick = function()
                            local n = max(1, #(Store.state.orders or {}))
                            st.ordIdx = ((st.ordIdx - 2) % n) + 1
                            refreshAll()
                        end,
                    },
                    dockOrdIdxLbl,
                    Kit.Btn {
                        text = "›", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4,
                        onClick = function()
                            local n = max(1, #(Store.state.orders or {}))
                            st.ordIdx = (st.ordIdx % n) + 1
                            refreshAll()
                        end,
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

            if st.tab == 1 then
                local orders = Store.state.orders or {}
                local ord = orders[st.ordIdx]
                if ord then
                    local prof = CLIENT_PROFILES[ord.client]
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

                    -- 质感仿古宣纸委托卡：置于右上平静护墙板区，完全不挡客人脸部与桌面
                    local bw = hasPortrait and max(168, w - floor(w * 0.47) - 12) or min(312, w - 36)
                    local bh = 86
                    local bx = hasPortrait and (w - bw - 12) or floor((w - bw) * 0.5)
                    local by = floor(max(124, deskRearY - pH * 0.94))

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
                    local roleTag = prof and prof.role or "主顾"
                    Draw.TextFit(vg, bx + 14, by + 23, ord.client .. " · " .. roleTag, bw - 28, 11.5, { 156, 34, 42, 255 }, "l", "m", "serif", "bold")
                    Draw.TextFit(vg, bx + 14, by + 46, "求制：" .. ord.title, bw - 28, 13.5, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
                    Draw.TextFit(vg, bx + 14, by + 67, string.format("赏金 %d 金 · +%d 声望", ord.reward or 0, ord.fame or 10), bw - 28, 11, { 118, 86, 46, 255 }, "l", "m", "serif", "bold")

                    -- 红绒桌正中陈列客人所求款式 2D 实物
                    local spec = orderPieceSpec(ord)
                    if spec then
                        local sw = nvgRadialGradient and nvgRadialGradient(vg, w * 0.5, deskY + 26, 6, 42, nvgRGBA(0, 0, 0, 125), nvgRGBA(0, 0, 0, 0))
                        if sw then
                            nvgBeginPath(vg)
                            nvgEllipse(vg, w * 0.5, deskY + 26, 38, 12)
                            nvgFillPaint(vg, sw)
                            nvgFill(vg)
                        end
                        PieceIcon2D.Draw(vg, spec, w * 0.5, deskY - 6, 86, 86)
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

    page = UI.Panel {
        id = "marketPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "auto",
        children = {
            parlorCanvas,
            topbar,
            UI.Panel {
                position = "absolute", left = 12, right = 12, top = 56,
                flexDirection = "row", alignItems = "center", gap = 6,
                pointerEvents = "box-none",
                children = { orderTabBtn, aucWrap, dayBtn },
            },
            UI.Panel {
                position = "absolute", left = 12, right = 12, bottom = 14,
                pointerEvents = "box-none",
                children = { orderDock, auctionDock },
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
    st.ordIdx = tonumber(data.ordIdx) or 1
    switchTab(tonumber(data.tab) == 2 and 2 or 1)
end

function M.Update(_)
end

function M.Exit()
    if pickMask then pickMask:SetVisible(false) end
end

return M
