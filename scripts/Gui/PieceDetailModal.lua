-- 共享「藏品详情 + 权威鉴定证书」弹窗：无框主图 + 防伪证书对照 + 全屏放大检视
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local CertData = require("Data/CertData")
local Judge = require("Core/Judge")
local Audio = require("Core/Audio")
local Store = require("Core/Store")

local M = {}
local C = Theme.C

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

local mask, modalCard, zoomMask
local confirmMask, confirmTitleLbl, confirmItemLbl, confirmFeeLbl, confirmRiskLbl, confirmBalLbl, confirmOkBtn
local confirmCb = nil
local actionCertBtn, actionZoomBtn, actionLabBtn, actionCloseBtn
local certHitArea = nil

local curPiece = nil
local curOpts = {}

local function priceSummary(piece, hideTruth)
    if not piece then return "" end
    if piece.master then return "恩师赠藏" end
    local unverified = hideTruth or CertData.IsUnverified(piece)
    local v = unverified and (piece.apparentPrice or piece.price or 0) or (piece.price or 0)
    if not unverified and CertData.IsAuthentic(piece) then
        local pct = floor((CertData.ValMul(piece) - 1.0) * 100 + 0.5)
        local tag = (piece.cert.tier == "origin") and "大证" or "带证"
        return string.format("估价 %s（%s+%d%%）", Kit.FmtMoney(v, true), tag, pct)
    end
    if unverified then
        return "外观估 " .. Kit.FmtMoney(v, true) .. "（未验真）"
    end
    return "估价 " .. Kit.FmtMoney(v, true)
end

local function refreshButtons()
    if not mask or not curPiece then return end
    local p = curPiece
    local opts = curOpts or {}
    local cert = type(p.cert) == "table" and p.cert or nil
    local hasCert = (cert ~= nil)

    if actionCertBtn then
        if opts.onCertify and not p.master then
            if not hasCert then
                actionCertBtn:SetText("去鉴证")
                actionCertBtn:SetVisualState("jade", { 246, 252, 244, 255 }, 1.0)
                actionCertBtn:SetVisible(true)
            elseif cert.authentic == true and cert.tier == "std" and CertData.CanIssueOrigin(p) then
                actionCertBtn:SetText("升大证")
                actionCertBtn:SetVisualState("jade", { 246, 252, 244, 255 }, 1.0)
                actionCertBtn:SetVisible(true)
            else
                actionCertBtn:SetVisible(false)
            end
        else
            actionCertBtn:SetVisible(false)
        end
    end

    if actionZoomBtn then
        actionZoomBtn:SetVisible(hasCert)
    end

    if actionLabBtn then
        actionLabBtn:SetVisible(opts.onLab ~= nil and not p.master and p.kind ~= "metal")
    end
end

local function drawHeroStage(vg, w, h)
    local p = curPiece
    if not p then return end
    local opts = curOpts or {}
    local cx = w * 0.5
    local iconY = 58

    -- 柔和径向聚光与接触阴影（无框通透展示）
    if nvgRadialGradient then
        local gp = nvgRadialGradient(vg, cx, iconY + 4, 8, 72, nvgRGBA(232, 198, 128, 76), nvgRGBA(232, 198, 128, 0))
        nvgBeginPath(vg)
        nvgCircle(vg, cx, iconY + 4, 72)
        nvgFillPaint(vg, gp)
        nvgFill(vg)

        local sw = nvgRadialGradient(vg, cx, iconY + 44, 4, 40, nvgRGBA(0, 0, 0, 145), nvgRGBA(0, 0, 0, 0))
        nvgBeginPath(vg)
        nvgEllipse(vg, cx, iconY + 44, 38, 11)
        nvgFillPaint(vg, sw)
        nvgFill(vg)
    end

    PieceIcon2D.Draw(vg, p, cx, iconY, 108, 108)

    if opts.contextTag and opts.contextTag ~= "" then
        local tw = min(92, Draw.MeasureWidth(vg, opts.contextTag, 10.5, "serif", "bold") + 16)
        Draw.RoundRect(vg, 4, 4, tw, 20, 10, nvgRGBA(18, 28, 24, 210), nvgRGBA(223, 193, 134, 140), 0.9)
        Draw.TextFit(vg, 4 + tw * 0.5, 14, opts.contextTag, tw - 8, 10.5, C.gold, "c", "m", "serif", "bold")
    end

    -- 品名 + 品质方印 + 估价
    local title = p.name or "珍藏饰品"
    local gInfo = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
    local sealChar = p.unique and "孤" or gInfo.seal
    local titleW = min(w - 36, Draw.MeasureWidth(vg, title, 16, "serif", "bold"))
    Draw.TextFit(vg, cx - 12, 132, title, w - 44, 16, C.gold, "c", "m", "serif", "bold")
    Draw.Seal(vg, min(w - 16, cx + titleW * 0.5 + 4), 132, 18, sealChar, 240)

    Draw.TextFit(vg, cx, 158, priceSummary(p, opts.hideTruth), w - 24, 12.5, C.paper, "c", "m", "serif", "bold")
end

local function drawFullCertificate(vg, w, h, p, isZoom, hideTruth)
    local cert = type(p.cert) == "table" and p.cert or nil
    if not cert then
        local isUnv = hideTruth or CertData.IsUnverified(p)
        -- 默认无证书状态：素雅宣纸基础档案卡
        Draw.NineSlice(vg, "Textures/UI/card_paper_ivory.png", 0, 0, w, h, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.98)
        Draw.TextFit(vg, 14, 20, "未出具权威证书", w * 0.55, 13.5, { 112, 82, 50, 255 }, "l", "m", "serif", "bold")
        local badgeTxt = isUnv and "未验真" or "未送检"
        local bw = 54
        Draw.RoundRect(vg, w - bw - 12, 11, bw, 18, 4, nvgRGBA(118, 96, 68, 35), nvgRGBA(118, 96, 68, 150), 0.8)
        Draw.TextFit(vg, w - bw * 0.5 - 12, 20, badgeTxt, bw - 6, 10, { 112, 82, 50, 255 }, "c", "m", "serif", "bold")

        nvgBeginPath(vg)
        nvgMoveTo(vg, 12, 34); nvgLineTo(vg, w - 12, 34)
        nvgStrokeColor(vg, nvgRGBA(168, 142, 98, 140))
        nvgStrokeWidth(vg, 1)
        nvgStroke(vg)

        local rows = CertData.SpecRows(p, isUnv)
        local colW = floor((w - 28) * 0.5)
        for i = 1, min(6, #rows) do
            local r = rows[i]
            local col = (i - 1) % 2
            local row = floor((i - 1) / 2)
            local rx = 14 + col * colW
            local ry = 54 + row * 40
            Draw.TextFit(vg, rx, ry, r[1], colW - 8, 10.5, { 126, 102, 76, 255 }, "l", "m", "serif")
            Draw.TextFit(vg, rx, ry + 16, r[2], colW - 8, 12.5, { 34, 24, 18, 255 }, "l", "m", "serif", "bold")
        end

        nvgBeginPath(vg)
        nvgMoveTo(vg, 12, h - 30); nvgLineTo(vg, w - 12, h - 30)
        nvgStrokeColor(vg, nvgRGBA(168, 142, 98, 120))
        nvgStrokeWidth(vg, 0.9)
        nvgStroke(vg)
        local footHint = p.master and "恩师珍藏 · 无需再检"
            or (hideTruth and "真伪未明 · 可先手电自检或收费检查"
            or (CertData.IsUnverified(p) and "尚未验真 · 估价仅为外观参考，可去坊市鉴证"
            or "未出证 · 可自行前往坊市鉴证中心"))
        Draw.TextFit(vg, w * 0.5, h - 15, footHint, w - 24, 11, { 126, 72, 46, 255 }, "c", "m", "serif", "bold")
        return false
    end

    -- 权威鉴定证书 / 名矿产地证书 / 非天然处理报告
    local tierCfg = CertData.TIERS[cert.tier] or CertData.TIERS.std
    local bgPath = (cert.authentic and tierCfg.bg) or "Textures/UI/cert_bg_std.png"
    Draw.NineSlice(vg, bgPath, 0, 0, w, h, { dstX = 24, dstY = 24, srcX = 96, srcY = 96 }, 1.0)

    local padX = isZoom and 26 or 20
    local headY = isZoom and 32 or 28
    Draw.ImageBox(vg, "Textures/UI/cert_emblem.png", padX + 10, headY, 20, 20, 0, 1.0)
    local titleCol = cert.authentic and { 26, 56, 42, 255 } or { 163, 36, 42, 255 }
    local titleFs = isZoom and (w < 330 and 13.5 or 14.5) or 13.5
    local codeFs = isZoom and (w < 330 and 9.0 or 10.0) or 9.0
    Draw.TextFit(vg, padX + 26, headY, cert.title or "权威鉴定证书", w * (isZoom and 0.44 or 0.48), titleFs, titleCol, "l", "m", "serif", "bold")
    Draw.TextFit(vg, w - padX, headY, "NO." .. (cert.code or "BJ-001"), w * 0.38, codeFs, { 92, 74, 52, 255 }, "r", "m", "sans", "bold")

    -- 左栏：档案缩略图 + 朱砂印 + 防伪金印 + 真伪角标
    local leftW = floor((w - padX * 2) * (isZoom and 0.31 or 0.30))
    local imgBoxW = leftW
    local imgBoxH = isZoom and 112 or 76
    local imgX = padX
    local imgY = headY + (isZoom and 22 or 16)
    Draw.RoundRect(vg, imgX, imgY, imgBoxW, imgBoxH, 5, nvgRGBA(24, 30, 28, 245), nvgRGBA(198, 166, 98, 190), 1.0)
    PieceIcon2D.Draw(vg, p, imgX + imgBoxW * 0.5, imgY + imgBoxH * 0.5, min(imgBoxW, imgBoxH) * 0.84, min(imgBoxW, imgBoxH) * 0.84)

    local sealY = imgY + imgBoxH + (isZoom and 24 or 19)
    local sealSz = isZoom and 32 or 26
    local gap = 4
    if cert.authentic then
        Draw.ImageBox(vg, "Textures/UI/cert_seal_red.png", imgX + imgBoxW * 0.5 - (sealSz * 0.5 + gap * 0.5), sealY, sealSz, sealSz, 0, 0.94)
        Draw.ImageBox(vg, "Textures/UI/cert_seal_gold.png", imgX + imgBoxW * 0.5 + (sealSz * 0.5 + gap * 0.5), sealY, sealSz, sealSz, 0, 1.0)
    else
        Draw.ImageBox(vg, "Textures/UI/cert_seal_red.png", imgX + imgBoxW * 0.5, sealY, sealSz, sealSz, 0, 0.94)
    end
    local bCol = cert.authentic and nvgRGBA(36, 134, 88, 235) or nvgRGBA(176, 42, 46, 235)
    local bY = sealY + sealSz * 0.5 + (isZoom and 14 or 11)
    local bW = min(56, imgBoxW)
    Draw.RoundRect(vg, imgX + (imgBoxW - bW) * 0.5, bY - 9, bW, 18, 9, bCol)
    Draw.TextFit(vg, imgX + imgBoxW * 0.5, bY, cert.badge or "天然", bW - 8, 10, { 255, 250, 240, 255 }, "c", "m", "serif", "bold")

    -- 右栏：标准键值表格
    local rows, extra = CertData.SpecRows(p, false)
    local allRows = {}
    for _, r in ipairs(rows) do allRows[#allRows + 1] = r end
    if isZoom then
        for _, r in ipairs(extra) do allRows[#allRows + 1] = r end
    end
    local rx = padX + leftW + 10
    local rw = w - rx - padX
    local footY = h - (isZoom and 32 or 29)
    local topListY = imgY + (isZoom and 4 or 2)
    local availListH = (footY - (isZoom and 12 or 10)) - topListY
    local stepY = floor(availListH / max(1, #allRows))
    local fSize = isZoom and 12 or 11
    local valOff = isZoom and 54 or 48
    for i, r in ipairs(allRows) do
        local ry = topListY + (i - 1) * stepY + floor(stepY * 0.45)
        Draw.TextFit(vg, rx, ry, r[1] .. "：", valOff, fSize, { 98, 82, 62, 255 }, "l", "m", "serif")
        local vCol = (i == #rows and not cert.authentic) and { 166, 36, 42, 255 } or { 28, 22, 16, 255 }
        Draw.TextFit(vg, rx + valOff, ry, r[2], rw - valOff, fSize, vCol, "l", "m", "serif", "bold")
        if i < #allRows then
            nvgBeginPath(vg)
            nvgMoveTo(vg, rx, ry + floor(stepY * 0.52))
            nvgLineTo(vg, rx + rw, ry + floor(stepY * 0.52))
            nvgStrokeColor(vg, nvgRGBA(186, 162, 112, 85))
            nvgStrokeWidth(vg, 0.7)
            nvgStroke(vg)
        end
    end

    -- 底部签发信息
    local agencyTxt = isZoom and string.format("%s · 第%d日签发", cert.agency or "宝匠鉴证", floor(cert.issuedDay or 1))
        or string.format("第%d日签发", floor(cert.issuedDay or 1))
    Draw.TextFit(vg, padX, footY, agencyTxt, w * 0.62, isZoom and 10.5 or 9.5, { 104, 86, 62, 255 }, "l", "m", "serif")
    if not isZoom then
        Draw.TextFit(vg, w - padX, footY, "点此放大", 72, 9.5, { 42, 118, 82, 255 }, "r", "m", "serif", "bold")
    end
    return true
end

function M.EnsureBuilt()
    if mask then return mask end

    local titleLbl = UI.Label {
        text = "藏品详情",
        fontSize = 17,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    local closeIconBtn = Kit.Btn {
        text = "×",
        variant = "secondary",
        width = 32,
        height = 30,
        paddingHorizontal = 2,
        fontSize = 15,
        onClick = function() M.Close() end,
    }
    local headerRow = UI.Panel {
        width = "100%",
        height = 32,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        children = {
            UI.Panel { width = 32, height = 30 },
            titleLbl,
            closeIconBtn,
        },
    }

    local heroCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 172,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            drawHeroStage(vg, cw, ch)
        end,
    }

    local certTap = nil
    local certCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 228,
        pointerEvents = "auto",
        onDraw = function(vg, _, _, cw, ch)
            if not curPiece then return end
            local hasCert = drawFullCertificate(vg, cw, ch, curPiece, false, curOpts and curOpts.hideTruth)
            certHitArea = hasCert and { w = cw, h = ch } or nil
        end,
        onDown = function(x, y)
            certTap = { x = x, y = y }
        end,
        onUp = function(x, y)
            local tp = certTap
            certTap = nil
            if not tp or sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end
            if certHitArea and curPiece and type(curPiece.cert) == "table" then
                Audio.Play("click")
                M.OpenZoom(curPiece)
            end
        end,
    }

    actionCertBtn = Kit.Btn {
        text = "去鉴证",
        variant = "jade",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        paddingHorizontal = 4,
        fontSize = 13,
        visible = false,
        onClick = function()
            local cb = curOpts and curOpts.onCertify
            local p = curPiece
            M.Close()
            if cb and p then cb(p) end
        end,
    }
    actionLabBtn = Kit.Btn {
        text = "验货检查",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        paddingHorizontal = 4,
        fontSize = 13,
        visible = false,
        onClick = function()
            local cb = curOpts and curOpts.onLab
            local p = curPiece
            M.Close()
            if cb and p then cb(p) end
        end,
    }
    actionZoomBtn = Kit.Btn {
        text = "查看证书",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        paddingHorizontal = 4,
        fontSize = 13,
        visible = false,
        onClick = function()
            if curPiece and type(curPiece.cert) == "table" then
                M.OpenZoom(curPiece)
            end
        end,
    }
    actionCloseBtn = Kit.Btn {
        text = "关闭",
        variant = "secondary",
        flexGrow = 0.85,
        flexBasis = 0,
        height = 42,
        paddingHorizontal = 4,
        fontSize = 13,
        onClick = function() M.Close() end,
    }

    local btnRow = UI.Panel {
        width = "100%",
        height = 42,
        flexDirection = "row",
        gap = 6,
        children = { actionCertBtn, actionLabBtn, actionZoomBtn, actionCloseBtn },
    }

    modalCard = Kit.SkinPanel {
        skin = "modal",
        width = "92%",
        maxWidth = 408,
        padding = 14,
        gap = 8,
        pointerEvents = "auto",
        onClick = function() end,
        children = { headerRow, heroCanvas, certCanvas, btnRow },
    }

    mask = UI.Panel {
        id = "pieceDetailMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 0, 0, 0, 192 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 80,
        pointerEvents = "auto",
        onClick = function() M.Close() end,
        children = { modalCard },
    }

    -- 全屏证书放大检视浮层（含完整 10 项参数）
    local zoomCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 332,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            if not curPiece or type(curPiece.cert) ~= "table" then return end
            drawFullCertificate(vg, cw, ch, curPiece, true, false)
        end,
    }
    local zoomCard = Kit.SkinPanel {
        skin = "modal",
        width = "94%",
        maxWidth = 420,
        padding = 14,
        gap = 10,
        pointerEvents = "auto",
        onClick = function() end,
        children = {
            zoomCanvas,
            Kit.Btn {
                text = "收起证书",
                variant = "secondary",
                width = "100%",
                height = 42,
                fontSize = 13,
                onClick = function() M.CloseZoom() end,
            },
        },
    }
    zoomMask = UI.Panel {
        id = "certZoomMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 0, 0, 0, 214 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 90,
        pointerEvents = "auto",
        onClick = function() M.CloseZoom() end,
        children = { zoomCard },
    }

    confirmTitleLbl = UI.Label {
        text = "确认出证缴费",
        fontSize = 16,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        alignSelf = "center",
        whiteSpace = "nowrap",
    }
    confirmItemLbl = UI.Label {
        text = "藏品 · 常规鉴证",
        fontSize = 13,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.paper,
        alignSelf = "center",
        whiteSpace = "nowrap",
    }
    confirmFeeLbl = UI.Label {
        text = "鉴证费：0 元",
        fontSize = 14,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        alignSelf = "center",
        whiteSpace = "nowrap",
    }
    confirmRiskLbl = UI.Label {
        text = "风险提示：若检出处理货将大幅贬值",
        width = "100%",
        fontSize = 12,
        fontFamily = "sans",
        fontColor = { 248, 122, 102, 255 },
        whiteSpace = "normal",
        textAlign = "center",
        alignSelf = "center",
    }
    confirmBalLbl = UI.Label {
        text = "余额：0 → 0 元",
        fontSize = 11.5,
        fontColor = C.text2,
        alignSelf = "center",
        whiteSpace = "nowrap",
    }
    confirmOkBtn = Kit.Btn {
        text = "确认缴费",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13,
        onClick = function()
            local cb = confirmCb
            M.CloseConfirm()
            if cb then cb() end
        end,
    }
    local confirmCancelBtn = Kit.Btn {
        text = "取消",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13,
        onClick = function() M.CloseConfirm() end,
    }
    local confirmCard = Kit.SkinPanel {
        skin = "modal",
        width = "88%",
        maxWidth = 360,
        padding = 18,
        gap = 10,
        pointerEvents = "auto",
        onClick = function() end,
        children = {
            confirmTitleLbl,
            confirmItemLbl,
            confirmFeeLbl,
            confirmRiskLbl,
            confirmBalLbl,
            UI.Panel {
                width = "100%",
                flexDirection = "row",
                gap = 8,
                marginTop = 4,
                children = { confirmCancelBtn, confirmOkBtn },
            },
        },
    }
    confirmMask = UI.Panel {
        id = "certConfirmMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 0, 0, 0, 196 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 95,
        pointerEvents = "auto",
        onClick = function() M.CloseConfirm() end,
        children = { confirmCard },
    }

    return UI.Panel {
        id = "pieceDetailOverlayRoot",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        pointerEvents = "box-none",
        zIndex = 80,
        children = { mask, zoomMask, confirmMask },
    }
end

function M.Open(piece, opts)
    if not piece then return end
    if not mask then M.EnsureBuilt() end
    curPiece = piece
    curOpts = opts or {}
    refreshButtons()
    if zoomMask then zoomMask:SetVisible(false) end
    if mask then mask:SetVisible(true) end
end

function M.Close()
    if zoomMask then zoomMask:SetVisible(false) end
    if confirmMask then confirmMask:SetVisible(false) end
    confirmCb = nil
    if mask then mask:SetVisible(false) end
    curPiece = nil
    curOpts = {}
end

function M.OpenCertConfirm(piece, tier, onConfirm)
    if not piece then return end
    if not mask then M.EnsureBuilt() end
    local req = (tier == "origin") and "origin" or "std"
    local isUpgrade = (req == "origin" and type(piece.cert) == "table" and piece.cert.authentic == true and piece.cert.tier == "std")
    local tierName = isUpgrade and "升产地大证" or ((CertData.TIERS[req] and CertData.TIERS[req].name) or "常规鉴证")
    local fee = CertData.Fee(piece, req)
    local bal = floor((Store.state and Store.state.money) or 0)
    local after = bal - fee
    confirmTitleLbl:SetText(isUpgrade and "确认升大证缴费" or "鉴定风险与缴费确认")
    confirmItemLbl:SetText(string.format("%s · %s", piece.name or "藏品", tierName))
    confirmFeeLbl:SetText("鉴证费：" .. Kit.FmtMoney(fee, true))
    confirmFeeLbl:SetStyle({ fontColor = after >= 0 and C.gold or C.warn })
    if confirmRiskLbl then
        confirmRiskLbl:SetText(isUpgrade and "已验天然正品 · 升大证认产地增值" or "风险提示：若检出仿品/处理货，\n将标注结论并大幅贬值！")
        confirmRiskLbl:SetStyle({ fontColor = isUpgrade and { 126, 224, 174, 255 } or { 248, 122, 102, 255 } })
    end
    confirmBalLbl:SetText(after >= 0 and string.format("余额：%s → %s 元", Kit.FmtMoney(bal), Kit.FmtMoney(after)) or ("余额不足（现有 " .. Kit.FmtMoney(bal, true) .. "）"))
    confirmBalLbl:SetStyle({ fontColor = after >= 0 and C.text2 or C.warn })
    confirmOkBtn:SetDisabled(after < 0)
    confirmCb = onConfirm
    if confirmMask then confirmMask:SetVisible(true) end
end

function M.OpenLabSendConfirm(piece, fee, onConfirm)
    if not piece then return end
    if not mask then M.EnsureBuilt() end
    fee = floor(tonumber(fee) or 0)
    local bal = floor((Store.state and Store.state.money) or 0)
    local after = bal - fee
    confirmTitleLbl:SetText("外检风险与缴费确认")
    confirmItemLbl:SetText(string.format("%s · 权威机构外检", piece.name or "待检货品"))
    confirmFeeLbl:SetText("外检费：" .. Kit.FmtMoney(fee, true))
    confirmFeeLbl:SetStyle({ fontColor = after >= 0 and C.gold or C.warn })
    if confirmRiskLbl then
        confirmRiskLbl:SetText("风险提示：若查出处理货，\n将定性并大幅贬值！")
        confirmRiskLbl:SetStyle({ fontColor = { 248, 122, 102, 255 } })
    end
    confirmBalLbl:SetText(after >= 0 and string.format("余额：%s → %s 元", Kit.FmtMoney(bal), Kit.FmtMoney(after)) or ("余额不足（现有 " .. Kit.FmtMoney(bal, true) .. "）"))
    confirmBalLbl:SetStyle({ fontColor = after >= 0 and C.text2 or C.warn })
    confirmOkBtn:SetDisabled(after < 0)
    confirmCb = onConfirm
    if confirmMask then confirmMask:SetVisible(true) end
end

function M.CloseConfirm()
    if confirmMask then confirmMask:SetVisible(false) end
    confirmCb = nil
end

function M.IsConfirmOpen()
    return confirmMask ~= nil and confirmMask:IsVisible() == true
end

function M.OpenZoom(piece)
    if piece then curPiece = piece end
    if not curPiece or type(curPiece.cert) ~= "table" then return end
    if zoomMask then zoomMask:SetVisible(true) end
end

function M.CloseZoom()
    if zoomMask then zoomMask:SetVisible(false) end
end

function M.IsOpen()
    return mask ~= nil and mask:IsVisible() == true
end

return M
