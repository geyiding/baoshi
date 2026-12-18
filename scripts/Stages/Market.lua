-- 经营前厅（纯 2D 第一人称接待桌）：客人委托 / 逢七夜市拍卖
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local PieceDetailModal = require("Gui/PieceDetailModal")
local OwnedPicker = require("Gui/OwnedPicker")
local CelebrateOverlay = require("Gui/CelebrateOverlay")
local CertData = require("Data/CertData")
local VaultCatalog = require("Core/VaultCatalog")
local Pack = require("Core/Pack")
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
    ["周家二小姐"] = { id = "noble_miss", role = "名门千金", portrait = "Textures/Clients/embroidery_lady.png" },
    ["外滩洋行"] = { id = "foreign_firm", role = "洋行买办", portrait = "Textures/Clients/eastern_collector.png" },
}

---@type table|nil
local page, topbar, tabRow, tabGuestBtn, tabAucBtn, activeOrdBtn, reserveMask, activeOrdersMask, ordEmptyLbl, confirmMask
---@type table|nil
local cfmTitleLbl, cfmBodyLbl, cfmCancelBtn, cfmOkBtn, confirmOkCb
---@type table|nil
local dockOrdIdxLbl, dockSubLbl, dockPrimaryBtn, dockAcceptBtn, dockDeclineBtn
---@type table|nil
local dockBuyIdxLbl, dockBuySubLbl, buyAcceptBtn, buySmallBtn, buyBigBtn, buyPitchBtn, buyWalkNextBtn, pitchCancelBtn, buyDismissBtn
---@type table|nil
local sellerDock, dockSellIdxLbl, dockSellSubLbl, sellLabBtn, sellBuyBtn, sellRefuseBtn
---@type table[]
local pitchBtns, ordCardRows = {}, {}
---@type table|nil
local vipDock, vipTitleLbl, vipSubLbl, vipLampBtn, vipPushBtn, vipHammerBtn
---@type table|nil
local aucBidDock, aucBidTitleLbl, aucBidSubLbl, aucFollowBtn, aucRaiseBtn, aucFoldBtn
---@type table|nil
local orderDock, buyerDock, auctionDock, aucNavRow, aucLotTitleLbl, aucBuyBtn, aucSellBtn, aucSkipBtn, aucLogLbl
---@type table|nil
local resvSubLbl
---@type table[]
local pickRows, resvBtns = {}, {}

local st = {
    tab = 1,
    vip = nil,
    aucLotIdx = 1,
    aucBid = nil,
    consignPiece = nil,
    lastAucLogs = {},
    onPick = nil,
    pickingPitch = false,
    pitchOpts = nil,
    deskHit = nil,
    tap = nil,
}

local refreshAll

local function openConfirm(title, body, cancelTxt, okTxt, onOk)
    if not confirmMask then return end
    confirmOkCb = onOk
    cfmTitleLbl:SetText(title or "确认")
    cfmBodyLbl:SetText(body or "")
    cfmCancelBtn:SetText(cancelTxt or "取消")
    cfmOkBtn:SetText(okTxt or "确认")
    confirmMask:SetVisible(true)
end

local function confirmAndDeliver(ord, piece, doDeliver)
    if not ord or not piece or not doDeliver then return end
    local est = Economy.EstimateOrderPayout(ord, piece)
    if est.isLoss then
        openConfirm(
            "亏本交付",
            string.format("估价%s元，实得%s元\n差额-%s元，仍要交付？", Kit.FmtMoney(piece.price or 0), Kit.FmtMoney(est.payout), Kit.FmtMoney(-est.diff)),
            "留着自卖",
            "确认交付",
            doDeliver
        )
    else
        doDeliver()
    end
end

local function openPiecePicker(candidates, onPick, ordForPayout)
    if not candidates or #candidates == 0 then
        Kit.ShowToast("暂无可交付藏品", true)
        return
    end
    local items = {}
    for _, p in ipairs(candidates) do
        local sub
        if ordForPayout then
            local est = Economy.EstimateOrderPayout(ordForPayout, p)
            local spec = VaultCatalog.PieceSpecLine(p)
            sub = (spec ~= "" and (spec .. " · ") or "") .. string.format("交单得%s%s", Kit.FmtMoney(est.payout), est.isLoss and "(亏)" or "")
        else
            sub = VaultCatalog.PieceSpecLine(p)
        end
        items[#items + 1] = {
            key = p.id,
            label = p.name or "藏品",
            meta = VaultCatalog.PieceMetaLine(p),
            sub = sub,
            piece = p,
            badge = type(p.cert) == "table" and (p.cert.authentic == false and "处理" or "带证") or nil,
        }
    end
    OwnedPicker.Open({
        title = ordForPayout and "选择交付藏品" or "选择寄拍藏品",
        items = items,
        confirmText = ordForPayout and "选定交付" or "选定寄拍",
        emptyText = "暂无可用藏品",
        onSelect = function(it)
            if it and it.piece and onPick then
                onPick(it.piece)
            end
        end,
    })
end

local function deliverCurrentOrder()
    local g = Economy.GetCurrentParlorGuest()
    if not g or g.guestType ~= "commission" then return end
    local ord, qIdx = g.order, g.queueIdx
    local cands = Economy.FindMatchingPieces(ord)
    local function onDelivered(rew, fg, early, certed, deliveredPiece, est)
        Audio.Play("coin")
        refreshAll()
        local tagTxt = Economy.FormatOrderPayoutTag(est)
        CelebrateOverlay.PlayOrderPayout({
            payout = rew,
            fame = fg,
            piece = deliveredPiece,
            ribbon = "委托成交",
            title = ord.title or "定制委托",
            tag = tagTxt,
        })
        if certed then
            Kit.ShowToast(string.format("%s = +%s元", tagTxt, Kit.FmtMoney(rew)))
        elseif early and est and (est.earlyAmt or 0) > 0 then
            Kit.ShowToast(string.format("约赏%s + 提前奖%s = +%s元", Kit.FmtMoney(est.basePay), Kit.FmtMoney(est.earlyAmt), Kit.FmtMoney(rew)))
        else
            Kit.ShowToast(string.format("成交 +%s元 +%d声望", Kit.FmtMoney(rew), fg))
        end
    end
    if #cands == 1 then
        local targetPiece = cands[1]
        confirmAndDeliver(ord, targetPiece, function()
            local ok, rew, fg, early, certed, est = Economy.DeliverParlorOrder(qIdx, targetPiece.id)
            if ok then onDelivered(rew, fg, early, certed, targetPiece, est) end
        end)
    elseif #cands > 1 then
        openPiecePicker(cands, function(p)
            confirmAndDeliver(ord, p, function()
                local ok, rew, fg, early, certed, est = Economy.DeliverParlorOrder(qIdx, p.id)
                if ok then onDelivered(rew, fg, early, certed, p, est) end
            end)
        end, ord)
    end
end

local function acceptCurrentOrder()
    local g = Economy.GetCurrentParlorGuest()
    if not g or g.guestType ~= "commission" then return end
    local ok, res = Economy.AcceptParlorOrder(g.queueIdx)
    if not ok then
        Kit.ShowToast(type(res) == "string" and res or "暂不能接单", true)
        return
    end
    Audio.Play("stamp")
    Kit.ShowToast(string.format("已接委托！限%d天内交", res.span or 5))
    refreshAll()
end

local function declineCurrentOrder()
    local g = Economy.GetCurrentParlorGuest()
    if not g or g.guestType ~= "commission" then return end
    local ok = Economy.DeclineParlorOrder(g.queueIdx)
    if ok then
        Audio.Play("drop", 0.65)
        Kit.ShowToast("已婉拒来客")
        refreshAll()
    end
end

local function runHaggle(action, pointId)
    local g = Economy.GetCurrentParlorGuest()
    if not g or g.guestType ~= "buyer" then return end
    local soldPiece = g.piece
    local ok, outcome, info = Economy.HaggleAction(g.buyer.id, action, pointId)
    if not ok then
        Kit.ShowToast(type(outcome) == "string" and outcome or "操作无效", true)
        return
    end
    st.pickingPitch = false
    st.pitchOpts = nil
    if outcome == "sold" then
        Audio.Play("coin")
        Audio.Play("stamp")
        local dealP = floor(info.price or 0)
        if dealP >= 5000 then
            CelebrateOverlay.PlayOrderPayout({
                payout = dealP,
                fame = floor(info.fame or 0),
                piece = soldPiece,
                ribbon = "豪客成交",
                title = (soldPiece and soldPiece.name) or "前厅珍品",
                tag = "前厅议价",
            })
        end
        Kit.ShowToast(string.format("成交 +%s元 +%d声望", Kit.FmtMoney(dealP), floor(info.fame or 0)))
    elseif outcome == "walked" then
        Audio.Play("drop", 0.7)
        Kit.ShowToast("客人拂袖离席，藏品留柜", true)
    elseif outcome == "fake_caught" then
        Audio.Play("drop", 0.7)
        Kit.ShowToast(string.format("处理货被识破！声望-%d", floor((info and info.fameLoss) or 15)), true)
    elseif outcome == "pitched" then
        if info and info.fit == "hit" then
            Audio.Play("sparkle")
            Kit.ShowToast("正中下怀！「" .. (info.pointLabel or "卖点") .. "」加成×1.5")
        elseif info and info.fit == "miss" then
            Audio.Play("drop", 0.65)
            Kit.ShowToast("客人不吃这套 · 耐心-1", true)
        else
            Audio.Play("sparkle")
        end
    else
        Audio.Play("click")
    end
    refreshAll()
end

local function urgencyLabel(ord)
    if ord and ord.urgencyLabel and ord.urgencyLabel ~= "" then return ord.urgencyLabel end
    local cfg = Economy.ORDER_URGENCIES and Economy.ORDER_URGENCIES[(ord and ord.urgency) or "normal"]
    return (cfg and cfg.label) or "常规"
end

local UTF8_BREAK_AFTER = {
    ["，"] = true, ["。"] = true, ["！"] = true, ["？"] = true, ["、"] = true,
    ["；"] = true, ["："] = true, [","] = true, ["."] = true, ["!"] = true,
    ["?"] = true, [" "] = true,
}

local UTF8_NO_START = {
    ["，"] = true, ["。"] = true, ["！"] = true, ["？"] = true, ["、"] = true,
    ["；"] = true, ["："] = true, ["」"] = true, ["』"] = true, ["）"] = true,
    ["》"] = true, [","] = true, ["."] = true, ["!"] = true, ["?"] = true,
}

local function wrapLines(vg, text, maxW, size, family, weight, maxLines)
    maxLines = maxLines or 2
    if not text or text == "" then return {} end
    local chars = {}
    for _, cp in utf8.codes(text) do
        chars[#chars + 1] = utf8.char(cp)
    end
    local n = #chars
    if n == 0 then return {} end
    local lines, idx = {}, 1
    while idx <= n do
        if #lines + 1 >= maxLines then
            lines[#lines + 1] = table.concat(chars, "", idx, n)
            break
        end
        local j, cur = idx, ""
        while j <= n do
            local nxt = cur .. chars[j]
            if cur ~= "" and Draw.MeasureWidth(vg, nxt, size, family, weight) > maxW then
                break
            end
            cur = nxt
            j = j + 1
        end
        if j > n then
            lines[#lines + 1] = cur
            break
        end
        local cut = j - 1
        local minLook = idx + floor((j - idx) * 0.35)
        for p = j - 1, minLook, -1 do
            if UTF8_BREAK_AFTER[chars[p]] then
                cut = p
                break
            end
        end
        if cut < n and UTF8_NO_START[chars[cut + 1]] and cut > idx then
            cut = cut - 1
        end
        lines[#lines + 1] = table.concat(chars, "", idx, cut)
        idx = cut + 1
    end
    return lines
end

local ORDER_CARD_SLICE = { dstX = 12, dstY = 12, srcX = 18, srcY = 18 }

local TabBtnCls = UI.Button:Extend("ParlorUnderlineTab")
function TabBtnCls:Init(props)
    props = props or {}
    self._active = props._active == true
    self._dot = props._dot == true
    props._active = nil
    props._dot = nil
    UI.Button.Init(self, props)
end

function TabBtnCls:SetActive(active, _, showDot)
    self._active = (active == true)
    self._dot = (showDot == true)
    self.props.textColor = self._active and { 248, 238, 214, 255 } or { 190, 178, 156, 208 }
end

function TabBtnCls:RenderFullBackground(nvg, _)
    local x, y, w, h = self:GetAbsoluteRect()
    if w <= 0 or h <= 0 then return end
    if self._active then
        nvgBeginPath(nvg)
        nvgRect(nvg, x + 8, y + h - 2, max(12, w - 16), 2)
        nvgFillColor(nvg, nvgRGBA(223, 193, 134, 245))
        nvgFill(nvg)
    end
    if self._dot then
        nvgBeginPath(nvg)
        nvgCircle(nvg, x + w - 9, y + 8, 3)
        nvgFillColor(nvg, nvgRGBA(223, 193, 134, 240))
        nvgFill(nvg)
    end
end

local function makeUnderlineTab(props)
    local userClick = props.onClick
    return TabBtnCls:new {
        id = props.id,
        text = props.text or "",
        width = props.width,
        height = props.height or 34,
        flexGrow = props.flexGrow,
        flexBasis = props.flexBasis,
        flexShrink = props.flexShrink,
        paddingHorizontal = props.paddingHorizontal or 2,
        fontSize = props.fontSize or 12,
        fontFamily = Theme.Family(props.text or "", "serif"),
        fontWeight = "normal",
        whiteSpace = "nowrap",
        pressedScale = 0.98,
        borderWidth = 0,
        textColor = { 190, 178, 156, 208 },
        onClick = function(self, ev)
            Audio.Play("click", 0.65)
            if userClick then userClick(self, ev) end
        end,
    }
end

local function quietQuoteHeight(lines, hasSub)
    local nL = max(1, #(lines or {}))
    return 10 + 20 + 6 + nL * 20 + (hasSub and 22 or 0) + 10
end

local function drawQuietQuote(vg, opts)
    local x, y, w = opts.x, opts.y, opts.w
    local lines = opts.lines or {}
    local nL = max(1, #lines)
    local pMax = opts.patienceMax or 0
    local hasSub = (opts.subText and opts.subText ~= "") or (pMax > 0)
    local bh = quietQuoteHeight(lines, hasSub)

    Draw.RoundRect(vg, x + 2, y + 3, w - 4, bh - 2, 6, nvgRGBA(0, 0, 0, 108))
    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", x, y, w, bh, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.95)

    local padX, padTop = 11, 10
    local ix, iy, iw = x + padX, y + padTop, max(80, w - padX * 2)
    local nameY = iy + 10
    local trait = opts.traitName or ""
    local tagW = (trait ~= "") and max(46, floor(Draw.MeasureWidth(vg, trait, 9.5, "serif", "normal") + 10)) or 0
    local tagGap = (tagW > 0) and 6 or 0
    local maxNameW = iw - tagW - tagGap
    Draw.TextFit(vg, ix, nameY, opts.name or "", maxNameW, 14.5, { 248, 238, 214, 255 }, "l", "m", "serif", "normal", 0, 255, 11.0)
    if tagW > 0 then
        local drawnW = min(maxNameW, Draw.MeasureWidth(vg, opts.name or "", 14.5, "serif", "normal"))
        local tx = floor(ix + drawnW + tagGap)
        local ty = floor(nameY - 9)
        nvgBeginPath(vg)
        nvgRect(vg, tx, ty, tagW, 18)
        nvgFillColor(vg, nvgRGBA(16, 28, 24, 185))
        nvgFill(vg)
        nvgStrokeColor(vg, nvgRGBA(208, 178, 126, 150))
        nvgStrokeWidth(vg, 0.8)
        nvgStroke(vg)
        Draw.TextFit(vg, tx + tagW * 0.5, nameY, trait, tagW - 6, 9.5, { 226, 208, 174, 245 }, "c", "m", "serif", "normal")
    end

    local qSz = (nL >= 2) and 12.0 or 12.5
    local lineStep = 20
    local firstY = iy + 34
    local barTop = firstY - 7
    local barH = max(14, nL * lineStep - 4)
    nvgBeginPath(vg)
    nvgRect(vg, ix, barTop, 2, barH)
    nvgFillColor(vg, nvgRGBA(224, 192, 130, 230))
    nvgFill(vg)
    for i = 1, nL do
        Draw.TextFit(vg, ix + 9, firstY + (i - 1) * lineStep, lines[i] or "", iw - 10, qSz, { 246, 238, 224, 248 }, "l", "m", "serif", "normal", 0, 255, 10.0)
    end

    local subY = firstY + nL * lineStep + 5
    local pipBlockW = (pMax > 0) and (pMax * 11 + 6) or 0
    if opts.subText and opts.subText ~= "" then
        Draw.TextFit(vg, ix + 9, subY, opts.subText, iw - 10 - pipBlockW, 11.5, opts.subColor or { 232, 200, 138, 248 }, "l", "m", "sans", "normal")
    end
    if pMax > 0 then
        local curP = opts.patienceCur or 0
        local pipSz, pipGap = 7, 4
        local startX = ix + iw - 1 - pMax * pipSz - (pMax - 1) * pipGap
        for pi = 1, pMax do
            local px0 = startX + (pi - 1) * (pipSz + pipGap)
            nvgBeginPath(vg)
            nvgRect(vg, px0, floor(subY - pipSz * 0.5), pipSz, pipSz)
            nvgFillColor(vg, (pi <= curP) and nvgRGBA(224, 190, 124, 242) or nvgRGBA(224, 190, 124, 52))
            nvgFill(vg)
            nvgStrokeColor(vg, nvgRGBA(224, 190, 124, 135))
            nvgStrokeWidth(vg, 0.7)
            nvgStroke(vg)
        end
    end
end

local function drawOrderStamp(vg, cx, cy, sz, topTxt, botTxt, col, angle)
    nvgSave(vg)
    nvgTranslate(vg, cx, cy)
    if angle and angle ~= 0 then nvgRotate(vg, angle) end
    local hs = sz * 0.5
    nvgBeginPath(vg)
    nvgRect(vg, -hs, -hs, sz, sz)
    nvgFillColor(vg, nvgRGBA(col[1], col[2], col[3], 14))
    nvgFill(vg)
    nvgStrokeColor(vg, nvgRGBA(col[1], col[2], col[3], 218))
    nvgStrokeWidth(vg, 1.3)
    nvgStroke(vg)
    nvgBeginPath(vg)
    nvgRect(vg, -hs + 2.4, -hs + 2.4, sz - 4.8, sz - 4.8)
    nvgStrokeColor(vg, nvgRGBA(col[1], col[2], col[3], 92))
    nvgStrokeWidth(vg, 0.6)
    nvgStroke(vg)
    Draw.TextFit(vg, 0, -6.5, topTxt or "", sz - 6, 9, col, "c", "m", "serif", "normal")
    Draw.TextFit(vg, 0, 7.5, botTxt or "", sz - 6, 8.5, col, "c", "m", "sans", "normal")
    nvgRestore(vg)
end

local function refreshActiveOrdersModal()
    local orders = Store.state.orders or {}
    local n = #orders
    if ordEmptyLbl then ordEmptyLbl:SetVisible(n == 0) end
    for i = 1, 4 do
        local row = ordCardRows[i]
        local ord = orders[i]
        if row then
            if ord then
                local rem = Economy.OrderDaysLeft(ord)
                local remStr = rem <= 0 and "今日截止" or string.format("剩%d天", rem)
                local matches = Economy.FindMatchingPieces(ord)
                local urg = urgencyLabel(ord)
                local spec = Economy.OrderSpecSummary(ord)
                row.ordIdx = i
                row.title:SetText(string.format("[%s] %s", urg, spec.itemName or ord.title or "委托"))
                row.sub:SetText(string.format("赏%s · %s · %s", Kit.FmtMoney(ord.reward or 0), remStr, spec.shortLine or spec.specLine or ""))
                if #matches > 0 then
                    row.btn:SetText(string.format("交付(%d)", #matches))
                    row.btn:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
                else
                    row.btn:SetText("去工坊")
                    row.btn:SetVisualState("jade", { 246, 252, 244, 255 }, 1.0)
                end
                row.root:SetVisible(true)
            else
                row.ordIdx = nil
                row.root:SetVisible(false)
            end
        end
    end
end

local function refreshGuestDocks()
    Economy.EnsureDaily()
    local actN = #(Store.state.orders or {})
    if activeOrdBtn then
        activeOrdBtn:SetText(string.format("已接(%d)", actN))
        local canDeliv = Economy.HasDeliverableOrder()
        activeOrdBtn:SetActive(false, nil, canDeliv)
    end
    if activeOrdersMask and activeOrdersMask:IsVisible() then
        refreshActiveOrdersModal()
    end

    local g, curPos, total = Economy.GetCurrentParlorGuest()
    if not g then
        st.deskHit = nil
        if orderDock then orderDock:SetVisible(false) end
        if buyerDock then buyerDock:SetVisible(false) end
        if sellerDock then sellerDock:SetVisible(false) end
        return
    end

    local inGuestTab = (st.tab == 1)
    if g.guestType == "commission" then
        st.deskHit = nil
        if orderDock then orderDock:SetVisible(inGuestTab) end
        if buyerDock then buyerDock:SetVisible(false) end
        if sellerDock then sellerDock:SetVisible(false) end
        local ord = g.order
        local matches = Economy.FindMatchingPieces(ord)
        if dockSubLbl then dockSubLbl:SetVisible(false) end
        if #matches > 0 then
            dockOrdIdxLbl:SetText(string.format("来客 %d/%d · 现有 %d 件可交", curPos, total, #matches))
            dockOrdIdxLbl:SetStyle({ fontColor = { 216, 198, 164, 240 } })
            dockPrimaryBtn:SetText(string.format("交付(%d)", #matches))
            dockPrimaryBtn:SetVisualState("gold", { 28, 22, 16, 255 }, 1.0)
            dockPrimaryBtn:SetVisible(true)
            if dockAcceptBtn then
                dockAcceptBtn:SetText("先接单")
                dockAcceptBtn:SetVisualState("ink", { 228, 222, 208, 255 }, 1.0)
            end
            if dockDeclineBtn then dockDeclineBtn:SetVisible(true) end
        else
            dockOrdIdxLbl:SetText(string.format("来客 %d/%d · 请核对桌面委托单", curPos, total))
            dockOrdIdxLbl:SetStyle({ fontColor = { 204, 188, 158, 225 } })
            dockPrimaryBtn:SetVisible(false)
            if dockAcceptBtn then
                dockAcceptBtn:SetText("接下委托")
                dockAcceptBtn:SetVisualState("gold", { 28, 22, 16, 255 }, 1.0)
            end
            if dockDeclineBtn then dockDeclineBtn:SetVisible(true) end
        end
    elseif g.guestType == "seller" then
        if orderDock then orderDock:SetVisible(false) end
        if buyerDock then buyerDock:SetVisible(false) end
        if sellerDock then sellerDock:SetVisible(inGuestTab) end
        local sl, p = g.seller, g.piece
        local verified = (p and (p.labVerified == true or (type(p.treat) == "table" and p.treat.known)))
        dockSellIdxLbl:SetText(string.format("来客 %d/%d · %s", curPos, total, p.name or "待检货"))
        local appV = floor(sl.apparentPrice or p.apparentPrice or p.price or 0)
        if verified then
            dockSellSubLbl:SetText(string.format("已验估 %s元 · 卖家开价 %s元", Kit.FmtMoney(floor(p.price or appV)), Kit.FmtMoney(sl.ask or 0)))
        else
            dockSellSubLbl:SetText(string.format("外观估 %s元(未验真) · 开价 %s元", Kit.FmtMoney(appV), Kit.FmtMoney(sl.ask or 0)))
        end
        sellBuyBtn:SetText("收 " .. Kit.FmtMoney(sl.ask or 0, "元"))
    else
        if orderDock then orderDock:SetVisible(false) end
        if sellerDock then sellerDock:SetVisible(false) end
        if buyerDock then buyerDock:SetVisible(inGuestTab) end
        local b, p = g.buyer, g.piece
        local certTag = CertData.IsAuthentic(p) and " [证]" or ""
        dockBuyIdxLbl:SetText(string.format("来客 %d/%d · %s%s", curPos, total, p.name or "展柜藏品", certTag))
        local baseV = max(1, floor(b.baseVal or p.price or 400))
        local offerV = floor(b.offer or baseV)
        local pct = floor((offerV - baseV) / baseV * 100 + 0.5)
        local pctTag = pct >= 0 and ("+" .. tostring(pct) .. "%") or (tostring(pct) .. "%")
        if b.state == "walked" then
            st.pickingPitch = false
            dockBuySubLbl:SetText("来客已离席 · 藏品留于展柜")
            if buyDismissBtn then buyDismissBtn:SetVisible(false) end
            buyAcceptBtn:SetVisible(false)
            buySmallBtn:SetVisible(false)
            buyBigBtn:SetVisible(false)
            buyPitchBtn:SetVisible(false)
            for i = 1, 3 do if pitchBtns[i] then pitchBtns[i]:SetVisible(false) end end
            if pitchCancelBtn then pitchCancelBtn:SetVisible(false) end
            buyWalkNextBtn:SetVisible(true)
        elseif st.pickingPitch and not b.pitched and st.pitchOpts and #st.pitchOpts > 0 then
            dockBuySubLbl:SetText("择一工艺卖点游说客人（看清性格喜好）")
            if buyDismissBtn then buyDismissBtn:SetVisible(true) end
            buyAcceptBtn:SetVisible(false)
            buySmallBtn:SetVisible(false)
            buyBigBtn:SetVisible(false)
            buyPitchBtn:SetVisible(false)
            buyWalkNextBtn:SetVisible(false)
            for i = 1, 3 do
                local opt = st.pitchOpts[i]
                local pb = pitchBtns[i]
                if pb then
                    if opt then
                        pb:SetText(opt.label)
                        pb:SetVisible(true)
                    else
                        pb:SetVisible(false)
                    end
                end
            end
            if pitchCancelBtn then pitchCancelBtn:SetVisible(true) end
        else
            st.pickingPitch = false
            if CertData.IsUnverified(p) then
                dockBuySubLbl:SetText(string.format("外观估 %s元(未验真) · 出价 %s元 (%s)", Kit.FmtMoney(baseV), Kit.FmtMoney(offerV), pctTag))
            else
                dockBuySubLbl:SetText(string.format("估价 %s元 · 出价 %s元 (%s)", Kit.FmtMoney(baseV), Kit.FmtMoney(offerV), pctTag))
            end
            if buyDismissBtn then buyDismissBtn:SetVisible(true) end
            buyAcceptBtn:SetVisible(true)
            buySmallBtn:SetVisible(true)
            buyBigBtn:SetVisible(true)
            buyPitchBtn:SetVisible(true)
            buyPitchBtn:SetText(b.pitched and "已亮艺" or "亮艺")
            buyPitchBtn:SetDisabled(b.pitched and true or false)
            for i = 1, 3 do if pitchBtns[i] then pitchBtns[i]:SetVisible(false) end end
            if pitchCancelBtn then pitchCancelBtn:SetVisible(false) end
            buyWalkNextBtn:SetVisible(false)
        end
    end
end

local function stepAuctionLot(delta)
    local auc = Economy.EnsureAuction()
    local n = (auc and auc.lots) and #auc.lots or 1
    if n < 1 then n = 1 end
    st.aucLotIdx = (((st.aucLotIdx or 1) - 1 + delta) % n) + 1
    refreshAll()
end

local function openReservePicker(piece)
    st.consignPiece = piece
    local base = max(200, floor(piece.price or 400))
    if resvSubLbl then
        resvSubLbl:SetText(string.format("%s · 估价 %s元 · 成交抽佣8%%", piece.name or "藏品", Kit.FmtMoney(base)))
    end
    for i, rCfg in ipairs(Economy.CONSIGN_RESERVES) do
        local b = resvBtns[i]
        if b then
            if (rCfg.mul or 0) <= 0 then
                b:SetText("无保留价（必成交）")
            else
                local rp = floor(base * rCfg.mul / 10) * 10
                b:SetText(string.format("%s（%s元 · 流拍退柜扣3%%）", rCfg.label, Kit.FmtMoney(rp)))
            end
        end
    end
    if reserveMask then reserveMask:SetVisible(true) end
end

local function submitConsignWithReserve(tierIdx)
    local p = st.consignPiece
    st.consignPiece = nil
    if reserveMask then reserveMask:SetVisible(false) end
    if not p then return end
    local ok, res = Economy.ConsignAuction(p.id, tierIdx)
    if ok and type(res) == "table" then
        st.lastAucLogs = {}
        for _, lg in ipairs(res.logs or {}) do
            st.lastAucLogs[#st.lastAucLogs + 1] = string.format("%s%d", lg.who, lg.price)
        end
        if res.passed then
            Audio.Play("drop", 0.7)
            refreshAll()
            Kit.ShowToast(string.format("流拍退柜（最高%s < %s）扣%s元", Kit.FmtMoney(res.topBid or 0), Kit.FmtMoney(res.reservePrice or 0), Kit.FmtMoney(res.fee or 0)), true)
        else
            Audio.Play("gavel")
            Audio.Play("coin")
            refreshAll()
            CelebrateOverlay.PlayOrderPayout({
                payout = res.netIncome or res.finalPrice or 0,
                fame = res.fame or 0,
                piece = p,
                ribbon = "拍场落槌",
                title = p.name or "夜市拍品",
                tag = string.format("成交%s·佣%s", Kit.FmtMoney(res.finalPrice or 0), Kit.FmtMoney(res.commission or 0)),
            })
            Kit.ShowToast(string.format("成交%s元 佣%s 实得+%s元", Kit.FmtMoney(res.finalPrice or 0), Kit.FmtMoney(res.commission or 0), Kit.FmtMoney(res.netIncome or 0)))
        end
    else
        Kit.ShowToast(type(res) == "string" and res or "无法送拍", true)
    end
end

local function runAucBidAction(action)
    if not st.aucBid then return end
    local ok, outcome, info = Economy.AuctionBidAction(st.aucBid, action)
    if not ok then
        Kit.ShowToast(type(outcome) == "string" and outcome or "出价失败", true)
        return
    end
    if outcome == "rival_bid" then
        Audio.Play("meet")
    elseif outcome == "won" then
        Audio.Play("gavel")
        Audio.Play("coin")
        local lot = info and info.lot
        local kindTxt = (lot and lot.lotType == "piece") and "已收入展柜" or "已入工坊仓库"
        Kit.ShowToast(string.format("落槌拍得！-%s元 · %s", Kit.FmtMoney(info and info.price or 0), kindTxt))
        st.aucBid = nil
    elseif outcome == "folded" then
        Audio.Play("drop", 0.7)
        Kit.ShowToast("已放弃此件拍品", true)
        st.aucBid = nil
    end
    refreshAll()
end

local function refreshAuctionBidDock()
    local bid = st.aucBid
    if not bid then
        if aucBidDock then aucBidDock:SetVisible(false) end
        return
    end
    if orderDock then orderDock:SetVisible(false) end
    if buyerDock then buyerDock:SetVisible(false) end
    if auctionDock then auctionDock:SetVisible(false) end
    if vipDock then vipDock:SetVisible(false) end
    if aucBidDock then aucBidDock:SetVisible(true) end

    local lot = bid.lot or {}
    local step = max(50, bid.step or 100)
    local cur = floor(bid.currentBid or lot.startPrice or 1000)
    local ld = (bid.leadIdx and bid.leadIdx > 0 and bid.bidders) and bid.bidders[bid.leadIdx] or nil
    local leadTxt = bid.playerLeading and "我方领衔" or (ld and (ld.client .. "领衔") or "起拍")
    aucBidTitleLbl:SetText(string.format("图录竞拍 #%d · %s", bid.lotIdx or 1, lot.title or "拍品"))
    aucBidSubLbl:SetText(string.format("现价 %s元 · %s · 估价 %s元", Kit.FmtMoney(cur), leadTxt, Kit.FmtMoney(lot.estPrice or cur)))

    local followAmt = cur + step
    local raiseAmt = cur + step * 2
    aucFollowBtn:SetText("跟 +" .. Kit.FmtMoney(step))
    aucFollowBtn:SetDisabled((Store.state.money or 0) < followAmt)
    aucRaiseBtn:SetText("加档 +" .. Kit.FmtMoney(step * 2))
    aucRaiseBtn:SetDisabled((Store.state.money or 0) < raiseAmt)
end

local function refreshAuctionDock()
    if st.tab ~= 2 or st.aucBid ~= nil or st.vip ~= nil then
        if auctionDock then auctionDock:SetVisible(false) end
        return
    end
    if orderDock then orderDock:SetVisible(false) end
    if buyerDock then buyerDock:SetVisible(false) end
    if auctionDock then auctionDock:SetVisible(true) end

    local isDay = Economy.IsAuctionDay()
    local isCat = Economy.IsCatalogDay()
    local auc = Economy.EnsureAuction()
    local lots = auc.lots or {}
    st.aucLotIdx = max(1, min(max(1, #lots), st.aucLotIdx or 1))
    ---@type table|nil
    local lot = lots[st.aucLotIdx]

    if isCat and lot then
        if aucNavRow then aucNavRow:SetVisible(true) end
        local certTag = lot.hasCert and "有证" or "无证"
        local soldTag = lot.bought and (lot.soldTo == "player" and " · 已拍得" or " · 已成交") or ""
        aucLotTitleLbl:SetText(string.format("拍品 %d/%d · %s (%s)%s", st.aucLotIdx, #lots, lot.title or "拍品", certTag, soldTag))
        if #st.lastAucLogs > 0 and isDay then
            aucLogLbl:SetText("上件喊价：" .. table.concat(st.lastAucLogs, " → "))
        else
            aucLogLbl:SetText(string.format("%s · 起拍 %s元 · 估价 %s元", lot.certLine or "", Kit.FmtMoney(lot.startPrice or 0), Kit.FmtMoney(lot.estPrice or 0)))
        end
        aucLogLbl:SetVisible(true)
    else
        if aucNavRow then aucNavRow:SetVisible(false) end
        local rem = Economy.DaysToAuction()
        aucLogLbl:SetText(string.format("距夜市图录还剩 %d 天", max(0, rem - 1)))
        aucLogLbl:SetVisible(true)
    end

    if isDay and lot then
        aucBuyBtn:SetText(lot.bought and (lot.soldTo == "player" and "已拍得" or "已流转") or string.format("举牌 %s元+", Kit.FmtMoney(lot.startPrice or 0)))
        aucBuyBtn:SetDisabled(lot.bought == true or (Store.state.money or 0) < (lot.startPrice or 0))
        aucBuyBtn:SetVisible(true)
        aucSellBtn:SetVisible(true)
        aucSkipBtn:SetVisible(false)
    else
        aucBuyBtn:SetVisible(false)
        aucSellBtn:SetVisible(false)
        aucSkipBtn:SetText(isCat and "迎明早开拍" or "歇业待拍")
        aucSkipBtn:SetVisible(true)
    end
end

local function runVipAction(action)
    if not st.vip then return end
    local vipPiece = st.vip.piece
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
        Audio.Play("gavel")
        Audio.Play("coin")
        local p = info and info.price or 0
        local f = info and info.fame or 0
        Kit.RefreshChrome()
        CelebrateOverlay.PlayOrderPayout({
            payout = p,
            fame = f,
            piece = vipPiece,
            ribbon = "落槌成交",
            title = (vipPiece and vipPiece.name) or "包厢珍藏",
            tag = "贵宾抢拍",
            tier = (p >= 1000000) and 4 or 3,
        })
        Kit.ShowToast(string.format("落槌成交 +%s元 +%d声望", Kit.FmtMoney(p), floor(f)))
        st.vip = nil
        App.Goto("cabinet", { tab = 3 })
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
    vipSubLbl:SetText(string.format("现价 %s元 (+%d%%) · %s领衔", Kit.FmtMoney(cur), pct, ld and ld.client or ""))
    vipLampBtn:SetText(vip.usedLamp and "已压灯" or "压灯显宝")
    vipLampBtn:SetDisabled(vip.usedLamp == true or vip.closed == true)
    vipPushBtn:SetDisabled((vip.round or 1) >= (vip.maxRounds or 3) or vip.closed == true)
    vipHammerBtn:SetDisabled(vip.closed == true)
end

refreshAll = function()
    if not page then return end
    if tabRow then tabRow:SetVisible(st.vip == nil and st.aucBid == nil) end
    if tabGuestBtn then
        tabGuestBtn:SetActive(st.tab == 1, "gold")
    end
    if tabAucBtn then
        local aucLbl = Economy.IsAuctionDay() and "夜市拍卖" or (Economy.IsCatalogDay() and "夜市图录" or string.format("夜市(%d天)", Economy.DaysToAuction()))
        tabAucBtn:SetText(aucLbl)
        tabAucBtn:SetActive(st.tab == 2, "gold")
    end
    if st.vip then
        if aucBidDock then aucBidDock:SetVisible(false) end
        if sellerDock then sellerDock:SetVisible(false) end
        refreshVipDock()
        Kit.RefreshChrome()
        return
    end
    if vipDock then vipDock:SetVisible(false) end
    if st.aucBid then
        if sellerDock then sellerDock:SetVisible(false) end
        refreshAuctionBidDock()
        Kit.RefreshChrome()
        return
    end
    if aucBidDock then aucBidDock:SetVisible(false) end
    if st.tab == 2 then
        if sellerDock then sellerDock:SetVisible(false) end
        refreshAuctionDock()
    else
        if auctionDock then auctionDock:SetVisible(false) end
        refreshGuestDocks()
    end
    Kit.RefreshChrome()
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function() App.Goto("home", {}) end,
    }

    -- 客人委托桌面底座（单向顺序接待，不可任意跳过）
    dockOrdIdxLbl = UI.Label { text = "来客 1/3", fontSize = 11.5, fontFamily = "serif", fontWeight = "normal", fontColor = { 204, 188, 158, 232 }, whiteSpace = "nowrap", flexShrink = 1 }
    dockSubLbl = UI.Label { text = "", fontSize = 12, fontColor = C.paper, whiteSpace = "nowrap", visible = false }
    dockPrimaryBtn = Kit.Btn {
        text = "交付",
        variant = "gold",
        flexGrow = 1.08,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        paddingHorizontal = 4,
        onClick = deliverCurrentOrder,
    }
    dockAcceptBtn = Kit.Btn {
        text = "接下委托",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        paddingHorizontal = 4,
        onClick = acceptCurrentOrder,
    }
    dockDeclineBtn = Kit.Btn {
        text = "婉拒",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        fontSize = 12.5,
        paddingHorizontal = 4,
        onClick = declineCurrentOrder,
    }

    orderDock = UI.Panel {
        width = "100%", height = 80, paddingHorizontal = 6, paddingVertical = 4, gap = 10,
        justifyContent = "center",
        children = {
            UI.Panel {
                width = "100%", flexDirection = "row", justifyContent = "center", alignItems = "center",
                children = { dockOrdIdxLbl },
            },
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 10,
                children = { dockDeclineBtn, dockAcceptBtn, dockPrimaryBtn },
            },
        },
    }

    -- 现货看货议价桌面底座
    dockBuyIdxLbl = UI.Label { text = "来客 1/2", fontSize = 12.5, fontFamily = "serif", fontWeight = "normal", fontColor = C.gold, whiteSpace = "nowrap", flexShrink = 1 }
    dockBuySubLbl = UI.Label { text = "出价", fontSize = 12, fontColor = C.paper, whiteSpace = "nowrap" }
    buyDismissBtn = Kit.Btn {
        text = "请回", variant = "secondary", width = 52, height = 30, paddingHorizontal = 4, fontSize = 11.5,
        onClick = function()
            local g = Economy.GetCurrentParlorGuest()
            if not g or g.guestType ~= "buyer" then return end
            Economy.DismissBuyer(g.buyer.id)
            Audio.Play("drop", 0.6)
            Kit.ShowToast("已请回客人")
            refreshAll()
        end,
    }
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
        onClick = function()
            local g = Economy.GetCurrentParlorGuest()
            if not g or g.guestType ~= "buyer" or g.buyer.pitched then return end
            st.pitchOpts = Economy.PitchPoints(g.piece)
            st.pickingPitch = true
            Audio.Play("click")
            refreshAll()
        end,
    }
    pitchBtns = {}
    for i = 1, 3 do
        pitchBtns[i] = Kit.Btn {
            text = "卖点", variant = "jade", flexGrow = 1.1, flexBasis = 0, height = 44, paddingHorizontal = 2, fontSize = 11.5, visible = false,
            onClick = function()
                local opt = st.pitchOpts and st.pitchOpts[i]
                if opt then runHaggle("pitch", opt.id) end
            end,
        }
    end
    pitchCancelBtn = Kit.Btn {
        text = "返回", variant = "secondary", flexGrow = 0.72, flexBasis = 0, height = 44, paddingHorizontal = 2, fontSize = 11.5, visible = false,
        onClick = function()
            st.pickingPitch = false
            st.pitchOpts = nil
            Audio.Play("click")
            refreshAll()
        end,
    }
    buyWalkNextBtn = Kit.Btn {
        text = "下一位", variant = "secondary", width = "100%", height = 44, fontSize = 13, visible = false,
        onClick = function()
            local g = Economy.GetCurrentParlorGuest()
            if g and g.guestType == "buyer" then
                Economy.FinishWalkedBuyer(g.buyer.id)
            end
            refreshAll()
        end,
    }

    buyerDock = UI.Panel {
        width = "100%", height = 122, paddingHorizontal = 8, paddingVertical = 6, gap = 6,
        justifyContent = "center", visible = false,
        children = {
            UI.Panel {
                width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 6,
                children = {
                    dockBuyIdxLbl,
                    buyDismissBtn,
                },
            },
            dockBuySubLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 5,
                children = { buyAcceptBtn, buySmallBtn, buyBigBtn, buyPitchBtn, pitchBtns[1], pitchBtns[2], pitchBtns[3], pitchCancelBtn, buyWalkNextBtn },
            },
        },
    }

    -- 卖货客桌面底座（鉴伪 / 直收 / 请回）
    dockSellIdxLbl = UI.Label { text = "来客 1/2", fontSize = 12.5, fontFamily = "serif", fontWeight = "normal", fontColor = C.gold, whiteSpace = "nowrap", flexShrink = 1 }
    dockSellSubLbl = UI.Label { text = "开价", fontSize = 12, fontColor = C.paper, whiteSpace = "nowrap" }
    sellLabBtn = Kit.Btn {
        text = "验货检查", variant = "gold", flexGrow = 1.15, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function()
            local g = Economy.GetCurrentParlorGuest()
            if not g or g.guestType ~= "seller" then return end
            App.Goto("lab", { sellerId = g.seller.id })
        end,
    }
    sellBuyBtn = Kit.Btn {
        text = "直接收", variant = "primary", flexGrow = 1.05, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function()
            local g = Economy.GetCurrentParlorGuest()
            if not g or g.guestType ~= "seller" then return end
            local ok, res, _, inVault = Economy.BuyFromSeller(g.seller.id)
            if not ok then
                Kit.ShowToast(tostring(res), true)
                return
            end
            Audio.Play("coin")
            Kit.ShowToast(inVault and ("展柜满，已入库存：" .. (res.name or "")) or ("收货入柜：" .. (res.name or "")))
            refreshAll()
        end,
    }
    sellRefuseBtn = Kit.Btn {
        text = "请回", variant = "secondary", flexGrow = 0.75, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function()
            local g = Economy.GetCurrentParlorGuest()
            if not g or g.guestType ~= "seller" then return end
            local ok, bonus = Economy.RefuseSeller(g.seller.id)
            if ok then
                Audio.Play("drop", 0.65)
                if bonus and bonus > 0 then
                    Kit.ShowToast(string.format("慧眼拒伪！声望 +%d", bonus))
                else
                    Kit.ShowToast("已请回")
                end
            end
            refreshAll()
        end,
    }
    sellerDock = UI.Panel {
        width = "100%", height = 112, paddingHorizontal = 8, paddingVertical = 6, gap = 6,
        justifyContent = "center", visible = false,
        children = {
            UI.Panel {
                width = "100%", flexDirection = "row", justifyContent = "center", alignItems = "center",
                children = { dockSellIdxLbl },
            },
            dockSellSubLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 6,
                children = { sellLabBtn, sellBuyBtn, sellRefuseBtn },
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

    -- 夜市多方举牌竞拍桌面底座
    aucBidTitleLbl = UI.Label { text = "图录竞拍", fontSize = 12.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, whiteSpace = "nowrap", flexShrink = 1 }
    aucBidSubLbl = UI.Label { text = "现价", fontSize = 12, fontColor = C.paper, whiteSpace = "nowrap" }
    aucFollowBtn = Kit.Btn {
        text = "跟 +100", variant = "gold", flexGrow = 1.05, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runAucBidAction("follow") end,
    }
    aucRaiseBtn = Kit.Btn {
        text = "加档 +200", variant = "primary", flexGrow = 1.15, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runAucBidAction("raise") end,
    }
    aucFoldBtn = Kit.Btn {
        text = "放弃", variant = "secondary", flexGrow = 0.78, flexBasis = 0, height = 44, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function() runAucBidAction("fold") end,
    }
    aucBidDock = UI.Panel {
        width = "100%", height = 138, padding = 14, gap = 6,
        justifyContent = "center", visible = false,
        children = {
            aucBidTitleLbl,
            aucBidSubLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 6,
                children = { aucFollowBtn, aucRaiseBtn, aucFoldBtn },
            },
        },
    }

    -- 夜市图录浏览与送拍桌面底座
    aucLotTitleLbl = UI.Label { text = "拍品 1/3", fontSize = 12.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, whiteSpace = "nowrap", flexShrink = 1 }
    aucNavRow = UI.Panel {
        width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 6,
        children = {
            Kit.Btn { text = "‹", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4, onClick = function() Audio.Play("click", 0.65); stepAuctionLot(-1) end },
            aucLotTitleLbl,
            Kit.Btn { text = "›", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4, onClick = function() Audio.Play("click", 0.65); stepAuctionLot(1) end },
        },
    }
    aucLogLbl = UI.Label { text = "", height = 20, fontSize = 11.5, fontColor = C.paper, whiteSpace = "nowrap", visible = false }
    aucBuyBtn = Kit.Btn {
        text = "举牌竞拍",
        variant = "gold",
        flexGrow = 1.1,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        paddingHorizontal = 4,
        onClick = function()
            local ok, res = Economy.StartAuctionLotBid(st.aucLotIdx)
            if ok then
                st.aucBid = res
                Audio.Play("meet")
                refreshAll()
            else
                Kit.ShowToast(type(res) == "string" and res or "无法起拍", true)
            end
        end,
    }
    aucSellBtn = Kit.Btn {
        text = "选件寄拍",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        paddingHorizontal = 4,
        onClick = function()
            local cands = {}
            for _, p in ipairs(Store.state.pieces or {}) do
                if not p.master then cands[#cands + 1] = p end
            end
            openPiecePicker(cands, function(p)
                openReservePicker(p)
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
            openConfirm(
                "歇业待拍",
                string.format("跳过%d天直达夜市开拍\n未接来客将离开，确定？", rem),
                "取消",
                "确认跳天",
                function()
                    for _ = 1, rem do Economy.AdvanceDay() end
                    st.aucLotIdx = 1
                    Audio.Play("whoosh")
                    refreshAll()
                    Kit.ShowToast(string.format("第 %d 天夜市拍卖开场", Store.state.day or 7))
                end
            )
        end,
    }

    auctionDock = UI.Panel {
        width = "100%", height = 138, padding = 14, gap = 6,
        justifyContent = "center", visible = false,
        children = {
            aucNavRow,
            aucLogLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 8,
                children = { aucBuyBtn, aucSellBtn, aucSkipBtn },
            },
        },
    }

    -- 寄拍保留价选择弹窗
    resvSubLbl = UI.Label { text = "设置保留价", fontSize = 12, fontColor = C.text2, alignSelf = "center", whiteSpace = "nowrap" }
    resvBtns = {}
    for i = 1, 3 do
        resvBtns[i] = Kit.Btn {
            text = "无保留价",
            variant = i == 2 and "gold" or (i == 3 and "primary" or "secondary"),
            width = "100%",
            height = 42,
            fontSize = 12.5,
            onClick = function() submitConsignWithReserve(i) end,
        }
    end
    reserveMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 8, 10, 9, 122 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 62, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 390, padding = 18, gap = 8,
                children = {
                    UI.Label { text = "设置寄拍保留价", fontSize = 16, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    resvSubLbl,
                    resvBtns[1], resvBtns[2], resvBtns[3],
                    Kit.Btn { text = "取消", variant = "secondary", width = "100%", onClick = function() st.consignPiece = nil; reserveMask:SetVisible(false) end },
                },
            },
        },
    }

    -- 已接委托档案弹窗（最多 4 笔，违约到期自动结算）
    ordEmptyLbl = UI.Label {
        text = "暂未接下委托",
        width = "100%",
        height = 96,
        fontSize = 13,
        fontColor = C.text2,
        textAlign = "center",
    }
    ordCardRows = {}
    local ordCards = {}
    for i = 1, 4 do
        local row = { ordIdx = nil }
        local t = UI.Label { text = "委托", fontSize = 11.5, fontFamily = "serif", fontWeight = "normal", fontColor = C.gold, whiteSpace = "nowrap", maxLines = 1 }
        local sub = UI.Label { text = "规格", fontSize = 10, fontColor = C.text2, whiteSpace = "nowrap", maxLines = 1 }
        local b = Kit.Btn {
            text = "去工坊",
            variant = "jade",
            width = 64,
            height = 38,
            paddingHorizontal = 2,
            fontSize = 11.5,
            onClick = function()
                if not row.ordIdx then return end
                local targetIdx = row.ordIdx
                local ord = Store.state.orders and Store.state.orders[targetIdx]
                if not ord then return end
                local cands = Economy.FindMatchingPieces(ord)
                local function finishDeliver(p)
                    confirmAndDeliver(ord, p, function()
                        local ok, rew, fg, early, certed, est = Economy.DeliverOrder(targetIdx, p.id)
                        if ok then
                            Audio.Play("coin")
                            local tagTxt = Economy.FormatOrderPayoutTag(est)
                            CelebrateOverlay.PlayOrderPayout({
                                payout = rew,
                                fame = fg,
                                piece = p,
                                ribbon = "委托成交",
                                title = ord.title or "定制委托",
                                tag = tagTxt,
                            })
                            if certed then
                                Kit.ShowToast(string.format("%s = +%s元", tagTxt, Kit.FmtMoney(rew)))
                            elseif early and est and (est.earlyAmt or 0) > 0 then
                                Kit.ShowToast(string.format("约赏%s + 提前奖%s = +%s元", Kit.FmtMoney(est.basePay), Kit.FmtMoney(est.earlyAmt), Kit.FmtMoney(rew)))
                            else
                                Kit.ShowToast(string.format("成交 +%s元 +%d声望", Kit.FmtMoney(rew), fg))
                            end
                            refreshAll()
                        end
                    end)
                end
                if #cands == 1 then
                    finishDeliver(cands[1])
                elseif #cands > 1 then
                    activeOrdersMask:SetVisible(false)
                    openPiecePicker(cands, finishDeliver, ord)
                else
                    activeOrdersMask:SetVisible(false)
                    App.Goto("crafthub", { focusOrder = ord, returnStage = "market", returnData = { tab = 1 } })
                end
            end,
        }
        local declineBtn = Kit.Btn {
            text = "解约",
            variant = "secondary",
            width = 46,
            height = 38,
            paddingHorizontal = 2,
            fontSize = 11.5,
            onClick = function()
                if not row.ordIdx then return end
                local targetIdx = row.ordIdx
                local ord = Store.state.orders and Store.state.orders[targetIdx]
                if not ord then return end
                openConfirm(
                    "确认解约",
                    string.format("主动解约扣%s元\n声望-%d，确定放弃？", Kit.FmtMoney(ord.penalty or 0), ord.famePenalty or 2),
                    "暂不解约",
                    "确认解约",
                    function()
                        local ok, _, pen, fPen = Economy.DeclineOrder(targetIdx)
                        if ok then
                            Audio.Play("drop", 0.7)
                            refreshAll()
                            Kit.ShowToast(string.format("已解约 -%s元 -%d声望", Kit.FmtMoney(pen or 0), fPen or 2), true)
                        end
                    end
                )
            end,
        }
        row.title, row.sub, row.btn, row.declineBtn = t, sub, b, declineBtn
        row.root = Kit.SkinPanel {
            skin = "card",
            width = "100%",
            height = 72,
            padding = 8,
            visible = false,
            flexDirection = "row",
            alignItems = "center",
            gap = 6,
            children = {
                UI.Panel { flexGrow = 1, flexShrink = 1, gap = 3, children = { t, sub } },
                UI.Panel { flexDirection = "row", gap = 4, flexShrink = 0, children = { declineBtn, b } },
            },
        }
        ordCardRows[i] = row
        ordCards[i] = row.root
    end
    activeOrdersMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 8, 10, 9, 122 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 65, pointerEvents = "auto",
        onClick = function() activeOrdersMask:SetVisible(false) end,
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "92%", maxWidth = 404, padding = 16, gap = 8,
                pointerEvents = "auto",
                onClick = function() end,
                children = {
                    UI.Label { text = "已接委托", fontSize = 16, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    ordEmptyLbl,
                    ordCards[1], ordCards[2], ordCards[3], ordCards[4],
                    Kit.Btn { text = "关闭", variant = "secondary", width = "100%", height = 42, onClick = function() activeOrdersMask:SetVisible(false) end },
                },
            },
        },
    }

    cfmTitleLbl = UI.Label { text = "确认", fontSize = 16, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center", whiteSpace = "nowrap" }
    cfmBodyLbl = UI.Label { text = "", width = "100%", minHeight = 40, fontSize = 13, fontColor = C.paper, whiteSpace = "normal", textAlign = "center" }
    cfmCancelBtn = Kit.Btn {
        text = "取消", variant = "gold", flexGrow = 1, flexBasis = 0, height = 42, fontSize = 13,
        onClick = function() confirmOkCb = nil; confirmMask:SetVisible(false) end,
    }
    cfmOkBtn = Kit.Btn {
        text = "确认", variant = "danger", flexGrow = 1, flexBasis = 0, height = 42, fontSize = 13,
        onClick = function()
            local cb = confirmOkCb
            confirmOkCb = nil
            confirmMask:SetVisible(false)
            if cb then cb() end
        end,
    }
    confirmMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 8, 10, 9, 122 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 70, pointerEvents = "auto",
        onClick = function() confirmOkCb = nil; confirmMask:SetVisible(false) end,
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 390, padding = 18, gap = 10,
                pointerEvents = "auto",
                onClick = function() end,
                children = {
                    cfmTitleLbl,
                    cfmBodyLbl,
                    UI.Panel { width = "100%", flexDirection = "row", gap = 8, children = { cfmCancelBtn, cfmOkBtn } },
                },
            },
        },
    }

    local parlorCanvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            st.deskHit = nil
            st.lastSlip = nil
            st.lastQuote = nil
            local ox, oy, dw, dh = Draw.ImageCover(vg, "Textures/Scenes/parlor_desk_bg.png", 0, 0, w, h, 0.5)

            local rank = Economy.GetRank(Store.state.fame)
            if not st.vip and not st.aucBid then
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, 52)
                nvgFillColor(vg, nvgRGBA(14, 10, 8, 220))
                nvgFill(vg)
                nvgBeginPath(vg)
                nvgRect(vg, 0, 52, w, 38)
                nvgFillColor(vg, nvgRGBA(14, 10, 8, 168))
                nvgFill(vg)
                nvgBeginPath(vg)
                nvgMoveTo(vg, 0, 52); nvgLineTo(vg, w, 52)
                nvgMoveTo(vg, 0, 90); nvgLineTo(vg, w, 90)
                nvgStrokeColor(vg, nvgRGBA(223, 193, 134, 62))
                nvgStrokeWidth(vg, 0.8)
                nvgStroke(vg)
                local fadeG = nvgLinearGradient(vg, 0, 90, 0, 148, nvgRGBA(14, 10, 8, 128), nvgRGBA(14, 10, 8, 0))
                nvgBeginPath(vg)
                nvgRect(vg, 0, 90, w, 58)
                nvgFillPaint(vg, fadeG)
                nvgFill(vg)
                local hdr = string.format("第 %d 天 · %s", Store.state.day or 1, rank.name)
                Draw.TextFit(vg, w * 0.5, 105, hdr, w - 32, 10.5, { 204, 188, 160, 210 }, "c", "m", "serif", "normal", 0.5)
            else
                local topGrad = nvgLinearGradient(vg, 0, 0, 0, 128, nvgRGBA(8, 6, 5, 210), nvgRGBA(8, 6, 5, 0))
                nvgBeginPath(vg)
                nvgRect(vg, 0, 0, w, 128)
                nvgFillPaint(vg, topGrad)
                nvgFill(vg)
                local hdr = string.format("前厅接待 · 第 %d 天 · %s", Store.state.day or 1, rank.name)
                Draw.TextFit(vg, w * 0.5, 74, hdr, w - 32, 13, C.gold, "c", "m", "serif", "normal", 0.5)
            end

            -- 柜台木沿顶线 & 红绒桌台面中心
            local deskRearY = oy + dh * 0.600
            local deskY = min(oy + dh * 0.658, h - 190)

            -- 下方操作区：来客接待去重框改用沉木暗绒渐变底；拍场/夜市保持墨玉镶金底坞
            local isGuestView = (st.tab == 1 and not st.vip and not st.aucBid)
            local curGuest = isGuestView and Economy.GetCurrentParlorGuest() or nil
            local dockH = 138
            if isGuestView then
                if curGuest and curGuest.guestType == "commission" then
                    dockH = 80
                elseif curGuest and curGuest.guestType == "seller" then
                    dockH = 112
                elseif curGuest and curGuest.guestType == "buyer" then
                    dockH = 122
                else
                    dockH = 0
                end
            end
            local dockY = h - 14 - dockH
            if isGuestView then
                local vigTop = max(0, (curGuest and curGuest.guestType == "commission") and (dockY - 260) or (dockY - 56))
                local vigG = nvgLinearGradient(vg, 0, vigTop, 0, h, nvgRGBA(14, 10, 8, 0), nvgRGBA(14, 10, 8, 228))
                nvgBeginPath(vg)
                nvgRect(vg, 0, vigTop, w, h - vigTop)
                nvgFillPaint(vg, vigG)
                nvgFill(vg)
                if curGuest then
                    nvgBeginPath(vg)
                    nvgRect(vg, 0, dockY - 2, w, h - dockY + 2)
                    nvgFillColor(vg, nvgRGBA(14, 10, 8, 218))
                    nvgFill(vg)
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, 0, dockY - 2)
                    nvgLineTo(vg, w, dockY - 2)
                    nvgStrokeColor(vg, nvgRGBA(223, 193, 134, 48))
                    nvgStrokeWidth(vg, 0.8)
                    nvgStroke(vg)
                end
            else
                Draw.RoundRect(vg, 14, dockY + 3, w - 28, dockH - 2, 10, nvgRGBA(0, 0, 0, 115))
                Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 12, dockY, w - 24, dockH, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)
            end

            if st.vip or st.aucBid then
                local bidSess = st.vip or st.aucBid
                local isVip = (st.vip ~= nil)
                local bidders = bidSess.bidders or {}
                local posFracs = { 0.19, 0.50, 0.81 }
                for i, bd in ipairs(bidders) do
                    local prof = CLIENT_PROFILES[bd.client]
                    local isLead = (i == (bidSess.leadIdx or 1)) and not bidSess.playerLeading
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
                    local chipW = floor((w - 36) / 3)
                    local chipX = floor(w * (posFracs[i] or 0.5) - chipW * 0.5)
                    local chipY = floor(deskRearY - 30)
                    local cTex = isLead and "Textures/UI/btn_ink_active.png" or "Textures/UI/card_jade_item.png"
                    local cSpec = isLead and { dstX = 10, dstY = 10, srcX = 40, srcY = 36 } or { dstX = 10, dstY = 10, srcX = 24, srcY = 24 }
                    Draw.NineSlice(vg, cTex, chipX, chipY, chipW, 28, cSpec, bd.dropped and 0.55 or 0.96)
                    local bStr = bd.dropped and "弃权" or ((bd.bid and bd.bid > 0) and Kit.FmtMoney(bd.bid, "元") or "观望")
                    Draw.TextFit(vg, chipX + chipW * 0.5, chipY + 14, bStr, chipW - 10, 11, isLead and C.gold or C.paper, "c", "m", "sans", "bold")
                end

                local ld = (bidSess.leadIdx and bidSess.leadIdx > 0) and bidders[bidSess.leadIdx] or nil
                if ld then
                    local qw = min(310, w - 36)
                    local qh = 56
                    local qx = floor((w - qw) * 0.5)
                    local qy = 122
                    Draw.PaperCard(vg, qx, qy, qw, qh, 8)
                    Draw.TextFit(vg, qx + 14, qy + 18, string.format("%s · %s（%s元）", ld.client, ld.tag, Kit.FmtMoney(ld.bid or 0)), qw - 28, 12, { 156, 34, 42, 255 }, "l", "m", "serif", "bold")
                    Draw.TextFit(vg, qx + 14, qy + 39, ld.quote or "", qw - 28, 12, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
                end

                if nvgRadialGradient then
                    local glow = isVip and (bidSess.usedLamp and 64 or 46) or 52
                    local ga = isVip and (bidSess.usedLamp and 135 or 72) or 92
                    local gp = nvgRadialGradient(vg, w * 0.5, deskY - 6, 6, glow, nvgRGBA(246, 210, 128, ga), nvgRGBA(246, 210, 128, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, w * 0.5, deskY - 6, glow)
                    nvgFillPaint(vg, gp)
                    nvgFill(vg)
                end
                if isVip then
                    PieceIcon2D.Draw(vg, bidSess.piece, w * 0.5, deskY - 6, 92, 92)
                else
                    local lot = bidSess.lot or {}
                    if lot.lotType == "piece" and lot.piece then
                        PieceIcon2D.Draw(vg, lot.piece, w * 0.5, deskY - 6, 90, 90)
                    elseif lot.rough then
                        Draw.ImageBox(vg, Pack.RoughSprite(lot.rough), w * 0.5, deskY - 6, 82, 82, 0, 1.0)
                    end
                end
            elseif st.tab == 1 then
                local g = Economy.GetCurrentParlorGuest()
                if g then
                    local clientName = (g.guestType == "buyer" and g.buyer.client) or (g.guestType == "seller" and g.seller.client) or g.order.client
                    local prof = CLIENT_PROFILES[clientName]
                    local pHandle, iw, ih = 0, 0, 0
                    if prof and prof.portrait then
                        pHandle, iw, ih = Draw.GetImage(vg, prof.portrait)
                    end
                    local hasPortrait = (pHandle and pHandle > 0 and iw > 16 and ih > 16)
                    local isComm = (g.guestType == "commission")
                    local isBuyer = (g.guestType == "buyer")
                    local isSeller = (g.guestType == "seller")
                    local slipW = min(w - 36, 354)
                    local slipH = (h >= 780) and 228 or 212
                    local slipX = floor((w - slipW) * 0.5)
                    local slipY = floor(dockY - 14 - slipH)
                    local anchorY = isComm and (slipY + 2) or deskRearY

                    local pH = isComm and min(228, max(196, floor((slipY - 122) * 0.80))) or min(222, max(180, floor(deskRearY - 140)))
                    if hasPortrait then
                        local pW = pH * iw / ih
                        local px = floor(max(pW * 0.44 + 2, w * 0.255))
                        if nvgRadialGradient then
                            local ag = nvgRadialGradient(vg, px, anchorY - pH * 0.52, 12, pH * 0.62, nvgRGBA(226, 184, 118, 42), nvgRGBA(226, 184, 118, 0))
                            nvgBeginPath(vg)
                            nvgCircle(vg, px, anchorY - pH * 0.52, pH * 0.62)
                            nvgFillPaint(vg, ag)
                            nvgFill(vg)
                        end
                        nvgSave(vg)
                        if nvgIntersectScissor then
                            nvgIntersectScissor(vg, 0, 0, w, anchorY)
                        end
                        Draw.ImageBox(vg, prof.portrait, px, anchorY - pH * 0.5 + 4, pW, pH, 0, 1.0)
                        nvgRestore(vg)
                    end

                    -- 右侧翡翠镶金对话气泡（自适应框高并防遮底部委托单/桌沿）
                    local qx = hasPortrait and 178 or 24
                    local qw = hasPortrait and max(172, w - qx - 14) or (w - 48)
                    local qBaseY = isComm and floor(max(122, slipY - pH * 0.68)) or floor(max(122, deskRearY - pH * 0.78))

                    if isSeller then
                        ---@type table
                        local sl = g.seller
                        ---@type table
                        local tr = Economy.GetGuestTrait(sl)
                        local lines = wrapLines(vg, Economy.SellerSpeakLine(sl), qw - 34, 12.0, "serif", "normal", 2)
                        local qy = max(116, min(qBaseY, anchorY - quietQuoteHeight(lines, true) - 8))
                        st.lastQuote = { x = qx, y = qy, w = qw, lines = lines }
                        drawQuietQuote(vg, {
                            x = qx, y = qy, w = qw,
                            name = clientName, traitName = tr.name, lines = lines,
                            subText = "开价 " .. Kit.FmtMoney(sl.ask or 0, true),
                            subColor = { 232, 198, 136, 248 },
                        })

                        local sw = nvgRadialGradient and nvgRadialGradient(vg, w * 0.5, deskY + 26, 6, 44, nvgRGBA(0, 0, 0, 130), nvgRGBA(0, 0, 0, 0))
                        if sw then
                            nvgBeginPath(vg)
                            nvgEllipse(vg, w * 0.5, deskY + 26, 40, 12)
                            nvgFillPaint(vg, sw)
                            nvgFill(vg)
                        end
                        if nvgRadialGradient then
                            local hg = nvgRadialGradient(vg, w * 0.5, deskY - 6, 8, 56, nvgRGBA(228, 194, 124, 72), nvgRGBA(228, 194, 124, 0))
                            nvgBeginPath(vg)
                            nvgCircle(vg, w * 0.5, deskY - 6, 56)
                            nvgFillPaint(vg, hg)
                            nvgFill(vg)
                        end
                        PieceIcon2D.Draw(vg, g.piece, w * 0.5, deskY - 6, 86, 86)
                        Draw.TextFit(vg, w * 0.5, deskY + 42, "点按详览", 72, 10, C.gold, "c", "m", "serif", "normal", 0, 215)
                        st.deskHit = { x = w * 0.5, y = deskY - 4, r = 56, guest = g }
                    elseif isComm then
                        ---@type table
                        local ord = g.order
                        ---@type table
                        local tr = Economy.GetGuestTrait(ord)
                        local lines = wrapLines(vg, Economy.OrderSpeakLine(ord), qw - 34, 12.0, "serif", "normal", 2)
                        local qy = max(116, min(qBaseY, anchorY - quietQuoteHeight(lines, false) - 8))
                        st.lastQuote = { x = qx, y = qy, w = qw, lines = lines }
                        drawQuietQuote(vg, {
                            x = qx, y = qy, w = qw,
                            name = clientName, traitName = tr.name, lines = lines,
                        })

                        -- 方案 A 素宣雅帖：单张洁净宣纸 + 2×2 古金细线规格表 + 朱砂小印 + 清晰赏金区
                        local spec = Economy.OrderSpecSummary(ord)
                        local matches = Economy.FindMatchingPieces(ord)
                        if nvgBoxGradient then
                            local sg = nvgBoxGradient(vg, slipX + 2, slipY + 6, slipW - 4, slipH - 2, 4, 22, nvgRGBA(0, 0, 0, 125), nvgRGBA(0, 0, 0, 0))
                            nvgBeginPath(vg)
                            nvgRect(vg, slipX - 18, slipY - 12, slipW + 36, slipH + 34)
                            nvgFillPaint(vg, sg)
                            nvgFill(vg)
                        else
                            Draw.RoundRect(vg, slipX + 3, slipY + 4, slipW - 6, slipH - 2, 6, nvgRGBA(0, 0, 0, 95))
                        end
                        Draw.NineSlice(vg, "Textures/UI/card_order_ivory.png", slipX, slipY, slipW, slipH, ORDER_CARD_SLICE, 1.0)

                        local innerX = slipX + 20
                        local innerW = slipW - 40
                        local hdrY = slipY + 35
                        local urg = ord.urgency or "normal"
                        local stampCol = (urg == "rush") and { 168, 46, 42 } or ((urg == "urgent") and { 162, 88, 34 } or { 126, 106, 78 })
                        local stampAng = (urg == "rush") and 0.08 or ((urg == "urgent") and 0.055 or 0)
                        local stampCx, stampCy, stampSz = slipX + slipW - 38, hdrY, 36
                        drawOrderStamp(vg, stampCx, stampCy, stampSz, urgencyLabel(ord), string.format("·%d天", ord.span or 5), stampCol, stampAng)

                        local nameX = innerX
                        if ord.custom then
                            nvgBeginPath(vg)
                            nvgRect(vg, innerX, hdrY - 10, 34, 20)
                            nvgFillColor(vg, nvgRGBA(218, 198, 160, 28))
                            nvgFill(vg)
                            nvgStrokeColor(vg, nvgRGBA(172, 148, 108, 175))
                            nvgStrokeWidth(vg, 0.85)
                            nvgStroke(vg)
                            Draw.Text(vg, innerX + 17, hdrY, "定制", 9.5, { 104, 86, 58, 255 }, "c", "m", "sans", "normal")
                            nameX = innerX + 42
                        end
                        local maxNameW = (stampCx - stampSz * 0.5 - 10) - nameX
                        Draw.TextFit(vg, nameX, hdrY, spec.itemName, maxNameW, 16.5, { 28, 22, 18, 255 }, "l", "m", "serif", "normal", 0.4)

                        local tblTop = slipY + 60
                        local tblBot = slipY + slipH - 44
                        local tblH = tblBot - tblTop
                        nvgBeginPath(vg)
                        nvgMoveTo(vg, innerX, tblTop); nvgLineTo(vg, innerX + innerW, tblTop)
                        nvgMoveTo(vg, innerX, tblBot); nvgLineTo(vg, innerX + innerW, tblBot)
                        nvgStrokeColor(vg, nvgRGBA(186, 162, 118, 130))
                        nvgStrokeWidth(vg, 0.85)
                        nvgStroke(vg)

                        local cells = {}
                        for _, sp in ipairs(spec.specs or {}) do
                            cells[#cells + 1] = sp
                        end
                        if #cells == 3 then
                            cells[#cells + 1] = { "工期", string.format("%d天内", ord.span or 5) }
                        end
                        if #cells >= 4 then
                            local rowH = tblH * 0.5
                            local colW = innerW * 0.5
                            nvgBeginPath(vg)
                            nvgMoveTo(vg, innerX, tblTop + rowH); nvgLineTo(vg, innerX + innerW, tblTop + rowH)
                            nvgMoveTo(vg, innerX + colW, tblTop); nvgLineTo(vg, innerX + colW, tblBot)
                            nvgStrokeColor(vg, nvgRGBA(186, 162, 118, 110))
                            nvgStrokeWidth(vg, 0.8)
                            nvgStroke(vg)
                            for ci = 1, 4 do
                                local r = (ci <= 2) and 0 or 1
                                local c = (ci - 1) % 2
                                local cx0 = innerX + (c + 0.5) * colW
                                local cy0 = tblTop + (r + 0.5) * rowH
                                Draw.Text(vg, cx0, cy0 - 10, cells[ci][1], 10, { 122, 108, 86, 255 }, "c", "m", "sans", "normal")
                                Draw.TextFit(vg, cx0, cy0 + 11, cells[ci][2], colW - 18, 13.5, { 28, 22, 18, 255 }, "c", "m", "serif", "normal")
                            end
                        else
                            local nC = max(1, #cells)
                            local colW = innerW / nC
                            if nC > 1 then
                                nvgBeginPath(vg)
                                for ci = 1, nC - 1 do
                                    nvgMoveTo(vg, innerX + ci * colW, tblTop)
                                    nvgLineTo(vg, innerX + ci * colW, tblBot)
                                end
                                nvgStrokeColor(vg, nvgRGBA(186, 162, 118, 110))
                                nvgStrokeWidth(vg, 0.8)
                                nvgStroke(vg)
                            end
                            local cy0 = tblTop + tblH * 0.5
                            for ci = 1, #cells do
                                local cx0 = innerX + (ci - 0.5) * colW
                                Draw.Text(vg, cx0, cy0 - 10, cells[ci][1], 10, { 122, 108, 86, 255 }, "c", "m", "sans", "normal")
                                Draw.TextFit(vg, cx0, cy0 + 11, cells[ci][2], colW - 16, 13.5, { 28, 22, 18, 255 }, "c", "m", "serif", "normal")
                            end
                        end

                        local footY = slipY + slipH - 22
                        Draw.Text(vg, innerX, footY, "赏金", 10.5, { 122, 108, 86, 255 }, "l", "m", "sans", "normal")
                        local lblW = Draw.MeasureWidth(vg, "赏金", 10.5, "sans", "normal")
                        local lblRight = innerX + lblW

                        local hasMatch = (#matches > 0)
                        local rightStr = hasMatch and "现货可交" or string.format("违约 -%s元", Kit.FmtMoney(ord.penalty or 0))
                        local rightSz = hasMatch and 11 or 10.5
                        local rightCol = hasMatch and { 42, 92, 68, 255 } or { 136, 86, 70, 255 }
                        local rightW = Draw.MeasureWidth(vg, rightStr, rightSz, "sans", "normal")
                        local rightLeft = innerX + innerW - rightW
                        Draw.Text(vg, innerX + innerW, footY, rightStr, rightSz, rightCol, "r", "m", "sans", "normal")

                        local rewStr = Kit.FmtMoney(ord.reward or 0, "元")
                        local fameStr = ((ord.fame or 0) > 0) and string.format("+%d声望", floor(ord.fame)) or ""
                        local rewSz, fameSz = 15.5, 10.5
                        local pairGap = (fameStr ~= "") and 8 or 0
                        local midMin = lblRight + 14
                        local midMax = rightLeft - 14
                        local midAvail = max(48, midMax - midMin)
                        local rw = Draw.MeasureWidth(vg, rewStr, rewSz, "sans", "normal")
                        local fw = (fameStr ~= "") and Draw.MeasureWidth(vg, fameStr, fameSz, "sans", "normal") or 0
                        if rw + pairGap + fw > midAvail then
                            local sc = midAvail / max(1, rw + pairGap + fw)
                            rewSz = max(12.0, floor(rewSz * sc * 10) * 0.1)
                            fameSz = max(9.5, floor(fameSz * sc * 10) * 0.1)
                            pairGap = (fameStr ~= "") and 5 or 0
                            rw = Draw.MeasureWidth(vg, rewStr, rewSz, "sans", "normal")
                            fw = (fameStr ~= "") and Draw.MeasureWidth(vg, fameStr, fameSz, "sans", "normal") or 0
                        end
                        local totMid = rw + pairGap + fw
                        local rewX = floor(midMin + max(0, (midAvail - totMid) * 0.5))
                        Draw.Text(vg, rewX, footY, rewStr, rewSz, { 168, 72, 42, 255 }, "l", "m", "sans", "normal")
                        if fameStr ~= "" then
                            Draw.Text(vg, rewX + rw + pairGap, footY + 0.5, fameStr, fameSz, { 58, 48, 38, 255 }, "l", "m", "sans", "normal")
                        end
                        st.lastSlip = {
                            x = slipX, y = slipY, w = slipW, h = slipH,
                            dockY = dockY, deskRearY = deskRearY, cellCount = #cells,
                            lblRight = lblRight, rewX = rewX, midRight = rewX + totMid, rightLeft = rightLeft,
                        }
                        st.deskHit = nil
                    else
                        ---@type table
                        local b = g.buyer
                        ---@type table
                        local tr = Economy.BUYER_TRAITS[b.trait] or Economy.BUYER_TRAITS.easygoing
                        local lines = wrapLines(vg, b.moodLine or tr.lines.intro, qw - 34, 12.0, "serif", "normal", 2)
                        local qy = max(116, min(qBaseY, anchorY - quietQuoteHeight(lines, true) - 8))
                        st.lastQuote = { x = qx, y = qy, w = qw, lines = lines }
                        drawQuietQuote(vg, {
                            x = qx, y = qy, w = qw,
                            name = clientName, traitName = tr.name, lines = lines,
                            subText = "出价 " .. Kit.FmtMoney(b.offer or 0, true),
                            subColor = { 232, 198, 136, 248 },
                            patienceCur = max(0, min(b.maxPatience or 3, b.patience or 0)),
                            patienceMax = max(1, b.maxPatience or 3),
                        })

                        -- 桌面中央真实陈列该客人看中的展柜成品（可点详览）
                        local sw = nvgRadialGradient and nvgRadialGradient(vg, w * 0.5, deskY + 26, 6, 44, nvgRGBA(0, 0, 0, 130), nvgRGBA(0, 0, 0, 0))
                        if sw then
                            nvgBeginPath(vg)
                            nvgEllipse(vg, w * 0.5, deskY + 26, 40, 12)
                            nvgFillPaint(vg, sw)
                            nvgFill(vg)
                        end
                        if nvgRadialGradient then
                            local hg = nvgRadialGradient(vg, w * 0.5, deskY - 6, 8, 56, nvgRGBA(228, 194, 124, 72), nvgRGBA(228, 194, 124, 0))
                            nvgBeginPath(vg)
                            nvgCircle(vg, w * 0.5, deskY - 6, 56)
                            nvgFillPaint(vg, hg)
                            nvgFill(vg)
                        end
                        PieceIcon2D.Draw(vg, g.piece, w * 0.5, deskY - 6, 86, 86)
                        Draw.TextFit(vg, w * 0.5, deskY + 42, "点按详览", 72, 10, C.gold, "c", "m", "serif", "normal", 0, 215)
                        st.deskHit = { x = w * 0.5, y = deskY - 4, r = 56, guest = g }
                    end
                else
                    st.deskHit = nil
                    local ew = min(286, w - 40)
                    local eh = 66
                    local ex = floor((w - ew) * 0.5)
                    local ey = floor(max(134, deskY - 140))
                    Draw.RoundRect(vg, ex + 3, ey + 4, ew - 6, eh - 4, 8, nvgRGBA(0, 0, 0, 115))
                    Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", ex, ey, ew, eh, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.96)
                    Draw.TextFit(vg, w * 0.5, ey + 24, "今日来客已毕", ew - 24, 14, C.gold, "c", "m", "serif", "bold")
                    Draw.TextFit(vg, w * 0.5, ey + 46, "回大厅点「进入下一天」迎新客", ew - 24, 11.5, C.text2, "c", "m", "serif")
                end
            else
                st.deskHit = nil
                -- 夜市图录与拍品展示视图
                local isCat = Economy.IsCatalogDay()
                local isDay = Economy.IsAuctionDay()
                local pw = min(308, w - 36)
                local ph = isCat and 84 or 78
                local px = floor((w - pw) * 0.5)
                local py = floor(max(122, deskY - 172))

                if isCat then
                    local auc = Economy.EnsureAuction()
                    local lots = auc.lots or {}
                    local lot = lots[st.aucLotIdx] or lots[1]
                    if lot then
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

                        Draw.RoundRect(vg, px + 3, py + 4, pw - 6, ph - 4, 8, nvgRGBA(0, 0, 0, 115))
                        Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", px, py, pw, ph, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)

                        local dayBadge = isDay and "今日开拍" or "明日预展"
                        Draw.RoundRect(vg, px + pw - 68, py + 11, 56, 18, 4, nvgRGBA(196, 146, 48, 42), nvgRGBA(218, 178, 92, 185), 0.9)
                        Draw.TextFit(vg, px + pw - 40, py + 20, dayBadge, 50, 9.5, C.gold, "c", "m", "serif", "bold")
                        Draw.TextFit(vg, px + 14, py + 20, string.format("#%d %s", st.aucLotIdx, lot.title or "拍品"), pw - 90, 14, C.gold, "l", "m", "serif", "bold")
                        Draw.TextFit(vg, px + 14, py + 44, string.format("起拍 %s元 · 估价 %s元", Kit.FmtMoney(lot.startPrice or 0), Kit.FmtMoney(lot.estPrice or 0)), pw - 28, 12, C.paper, "l", "m", "sans", "bold")
                        Draw.TextFit(vg, px + 14, py + 66, lot.certLine or "", pw - 28, 11, lot.hasCert and C.jade or C.warn, "l", "m", "serif", "bold")

                        if nvgRadialGradient then
                            local gp = nvgRadialGradient(vg, w * 0.5, deskY - 4, 8, 56, nvgRGBA(235, 195, 118, 95), nvgRGBA(235, 195, 118, 0))
                            nvgBeginPath(vg)
                            nvgCircle(vg, w * 0.5, deskY - 4, 56)
                            nvgFillPaint(vg, gp)
                            nvgFill(vg)
                        end
                        if lot.lotType == "piece" and lot.piece then
                            PieceIcon2D.Draw(vg, lot.piece, w * 0.5, deskY - 4, 88, 88)
                        elseif lot.rough then
                            Draw.ImageBox(vg, Pack.RoughSprite(lot.rough), w * 0.5, deskY - 4, 82, 82, 0, lot.bought and 0.45 or 1.0)
                        end
                    end
                else
                    Draw.RoundRect(vg, px + 3, py + 4, pw - 6, ph - 4, 8, nvgRGBA(0, 0, 0, 115))
                    Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", px, py, pw, ph, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)
                    local rem = Economy.DaysToAuction()
                    Draw.TextFit(vg, w * 0.5, py + 25, "拍卖会尚未开场", pw - 28, 15, C.gold, "c", "m", "serif", "bold")
                    Draw.TextFit(vg, w * 0.5, py + 53, string.format("逢7日开拍(第6日出图录) · 剩 %d 天", rem), pw - 24, 12, C.text2, "c", "m", "serif")
                end
            end
        end,
        onDown = function(x, y)
            st.tap = { x = x, y = y }
        end,
        onUp = function(x, y)
            local tp = st.tap
            st.tap = nil
            if not tp or math.sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 18 then return end
            local hit = st.deskHit
            if not hit or not hit.guest or not hit.guest.piece then return end
            if math.abs(x - hit.x) <= hit.r and math.abs(y - hit.y) <= hit.r then
                Audio.Play("click")
                local g = hit.guest
                local p = g.piece
                if g.guestType == "seller" then
                    local hideTruth = not (p.labVerified == true or (type(p.treat) == "table" and p.treat.known))
                    PieceDetailModal.Open(p, {
                        hideTruth = hideTruth,
                        contextTag = "来客待检",
                        onLab = function()
                            App.Goto("lab", { sellerId = g.seller.id })
                        end,
                    })
                else
                    PieceDetailModal.Open(p, {
                        hideTruth = false,
                        contextTag = string.format("展柜第%d位", math.floor(tonumber(p.slot) or 1)),
                    })
                end
            end
        end,
    }

    tabGuestBtn = makeUnderlineTab {
        text = "前厅来客",
        flexGrow = 1.15,
        flexBasis = 0,
        height = 34,
        paddingHorizontal = 2,
        fontSize = 12,
        onClick = function()
            if st.vip or st.aucBid then return end
            st.tab = 1
            st.aucBid = nil
            refreshAll()
        end,
    }
    tabAucBtn = makeUnderlineTab {
        text = "夜市拍卖",
        flexGrow = 1.15,
        flexBasis = 0,
        height = 34,
        paddingHorizontal = 2,
        fontSize = 12,
        onClick = function()
            if st.vip or st.aucBid then return end
            st.tab = 2
            st.pickingPitch = false
            st.pitchOpts = nil
            refreshAll()
        end,
    }
    activeOrdBtn = makeUnderlineTab {
        text = "已接(0)",
        flexGrow = 0.95,
        flexBasis = 0,
        height = 34,
        paddingHorizontal = 2,
        fontSize = 12,
        onClick = function()
            refreshActiveOrdersModal()
            if activeOrdersMask then activeOrdersMask:SetVisible(true) end
        end,
    }

    tabRow = UI.Panel {
        position = "absolute", left = 10, right = 10, top = 54, height = 34,
        flexDirection = "row", alignItems = "center", gap = 2,
        pointerEvents = "box-none",
        children = { tabGuestBtn, tabAucBtn, activeOrdBtn },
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
                children = { orderDock, buyerDock, sellerDock, auctionDock, aucBidDock, vipDock },
            },
            reserveMask,
            activeOrdersMask,
            confirmMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    st.pickingPitch = false
    st.pitchOpts = nil
    st.aucBid = nil
    st.consignPiece = nil
    st.deskHit = nil
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.032, 0.024, 0.020)
    OwnedPicker.Close()
    if reserveMask then reserveMask:SetVisible(false) end
    if activeOrdersMask then activeOrdersMask:SetVisible(false) end
    if confirmMask then confirmMask:SetVisible(false) end
    confirmOkCb = nil
    Economy.EnsureDaily()
    if data.vipPiece then
        st.vip = Economy.StartVipBidding(data.vipPiece)
        st.tab = 1
        refreshAll()
        return
    end
    st.vip = nil
    st.aucLotIdx = tonumber(data.lotIdx) or 1
    st.tab = tonumber(data.tab) or 1
    refreshAll()
end

function M.Update(_)
end

function M.Exit()
    st.vip = nil
    st.aucBid = nil
    st.consignPiece = nil
    st.pickingPitch = false
    st.pitchOpts = nil
    st.deskHit = nil
    OwnedPicker.Close()
    if reserveMask then reserveMask:SetVisible(false) end
    if activeOrdersMask then activeOrdersMask:SetVisible(false) end
    if confirmMask then confirmMask:SetVisible(false) end
    confirmOkCb = nil
end

function M.OpenActiveOrders()
    refreshActiveOrdersModal()
    if activeOrdersMask then activeOrdersMask:SetVisible(true) end
end

function M.GetDeskHit()
    return st.deskHit
end

function M._GetQa()
    return {
        st = st,
        topbar = topbar,
        tabGuestBtn = tabGuestBtn,
        activeOrdBtn = activeOrdBtn,
        dockAcceptBtn = dockAcceptBtn,
        dockPrimaryBtn = dockPrimaryBtn,
        ordCardRows = ordCardRows,
        cfmOkBtn = cfmOkBtn,
        openConfirm = openConfirm,
        confirmMask = confirmMask,
        activeOrdersMask = activeOrdersMask,
        deliverCurrentOrder = deliverCurrentOrder,
        refreshActiveOrdersModal = refreshActiveOrdersModal,
        openPiecePicker = openPiecePicker,
        refreshAll = refreshAll,
    }
end

return M
