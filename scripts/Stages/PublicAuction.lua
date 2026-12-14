-- 原石公盘大厅（纯 2D 高定舞台）：6 档场口原石 -> 多角度强光压灯鉴皮 -> 暗标竞料 / 邀客合股 -> 现场切石或入仓
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local PublicAuction = require("Core/PublicAuction")
local Pack = require("Core/Pack")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min = math.floor, math.max, math.min

local ANGLE_KEYS = { "front", "side", "back" }
local ANGLE_NAMES = { front = "正面", side = "侧面", back = "背面" }
local TIER_LABELS = { "底价", "+20%", "+45%" }

---@type table|nil
local S = nil
---@type table|nil
local page, lotMetaLbl, lampBtn, coInvestBtn, bidBtn, resMask
---@type table|nil
local resTitleLbl, resSubLbl, resRivalLbl, resCutBtn, resKeepBtn, resCloseBtn
---@type table<integer, table>
local tierBtns = {}

local refreshUI

local function currentLot(sess)
    local idx = max(1, min(#(sess.lots or {}), S and S.lotIdx or 1))
    return sess.lots[idx], idx
end

local function computeBidAmounts(lot)
    local tierMults = { 1.0, 1.20, 1.45 }
    local mult = tierMults[(S and S.tierIdx) or 1] or 1.0
    local bid = max(100, floor((lot.reserve or 1000) * mult / 50) * 50)
    local isCo = (S and S.useCoInvest and lot.coInvest) and true or false
    local pay = isCo and max(50, floor(bid * 0.5 / 10) * 10) or bid
    return bid, pay, isCo
end

local function triggerLamp()
    if not S then return end
    local ok, res, spent = PublicAuction.InspectAngle(S.lotIdx, S.angle)
    if not ok then
        Kit.ShowToast(type(res) == "string" and res or "压灯次数不足", true)
        return
    end
    S.beamT = 1.0
    Audio.Play("whoosh", 0.75)
    if res.hasCrack then
        Audio.Play("crack", 0.45)
    elseif (res.glowPower or 0) >= 0.72 then
        Audio.Play("sparkle", 0.75)
    end
    if spent then
        Kit.ShowToast(string.format("%s：%s", ANGLE_NAMES[S.angle] or "照皮", res.tag or "已查皮"))
    end
    refreshUI()
end

local function openResultModal(res)
    if not S or not resMask then return end
    S.lastResult = res
    local lot = res.lot
    if res.won then
        resTitleLbl:SetText(res.isPartner and "合股中标" or "暗标中标")
        local pTxt = res.isPartner
            and string.format("出价 %d金 · 自付 %d金", floor(res.playerBid), floor(res.playerPay))
            or string.format("成交 %d金 · %s", floor(res.playerPay), lot.originName)
        resSubLbl:SetText(pTxt)
        resCutBtn:SetVisible(true)
        resKeepBtn:SetVisible(true)
        resCloseBtn:SetVisible(false)
    else
        resTitleLbl:SetText("惜败未中标")
        resSubLbl:SetText(string.format("我方 %d金 · 最高 %d金", floor(res.playerBid), floor(res.topRival or 0)))
        resCutBtn:SetVisible(false)
        resKeepBtn:SetVisible(false)
        resCloseBtn:SetVisible(true)
    end

    local SHORT_DEALER = {
        ["南市玉器行"] = "南市",
        ["城东藏家"] = "城东",
        ["沈氏婚庆"] = "沈氏",
        ["茶馆古玩客"] = "茶馆",
    }
    local rParts = {}
    for _, rv in ipairs(res.rivals or {}) do
        rParts[#rParts + 1] = string.format("%s%d", SHORT_DEALER[rv.who] or rv.who, floor(rv.bid))
    end
    resRivalLbl:SetText(table.concat(rParts, " · "))
    resMask:SetVisible(true)
end

local function submitCurrentBid()
    if not S then return end
    local ok, res = PublicAuction.SubmitBid(S.lotIdx, S.tierIdx, S.useCoInvest)
    if not ok then
        Kit.ShowToast(type(res) == "string" and res or "竞价失败", true)
        return
    end
    if res.won then
        Audio.Play("stamp")
        Audio.Play("coin")
    else
        Audio.Play("drop", 0.7)
    end
    Kit.RefreshChrome()
    refreshUI()
    openResultModal(res)
end

refreshUI = function()
    if not S or not page then return end
    local sess = PublicAuction.EnsureSession()
    local lot = currentLot(sess)
    if not lot then return end
    if not lot.coInvest then S.useCoInvest = false end

    local bid, pay, isCo = computeBidAmounts(lot)
    local coNote = lot.coInvest and " · 可合股" or ""
    if lot.sold then
        lotMetaLbl:SetText(string.format("%s · %s", lot.title, lot.wonByPlayer and "已拍得" or "已成交"))
    else
        lotMetaLbl:SetText(string.format("%s · 实付 %d金%s", lot.title, pay, coNote))
    end

    for i = 1, 3 do
        local b = tierBtns[i]
        if b then
            b:SetStyle({ borderColor = (S.tierIdx == i) and C.gold or C.line2 })
            b:SetDisabled(lot.sold == true)
        end
    end

    lampBtn:SetText(string.format("压灯(%d)", floor(sess.lampsLeft or 0)))
    local curAng = lot.angles and lot.angles[S.angle]
    lampBtn:SetDisabled((sess.lampsLeft or 0) <= 0 and not (curAng and curAng.seen))

    if lot.coInvest then
        coInvestBtn:SetDisabled(lot.sold == true)
        coInvestBtn:SetText(isCo and "合股50%" or "独资暗标")
        coInvestBtn:SetStyle({ borderColor = isCo and C.gold or C.line2 })
    else
        coInvestBtn:SetDisabled(true)
        coInvestBtn:SetText("仅限独资")
        coInvestBtn:SetStyle({ borderColor = C.line2 })
    end

    if lot.sold then
        bidBtn:SetText(lot.wonByPlayer and "已中标" or "已落槌")
        bidBtn:SetDisabled(true)
    else
        bidBtn:SetText("投暗标")
        bidBtn:SetDisabled((Store.state.money or 0) < pay)
    end
    Kit.RefreshChrome()
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function() App.Goto("home", {}) end,
    }

    local guestTabBtn = Kit.Btn {
        text = "前厅来客",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 36,
        fontSize = 12.5,
        onClick = function() App.Goto("market", { tab = 1 }) end,
    }
    local pubTabBtn = Kit.Btn {
        text = "原石公盘",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 36,
        fontSize = 12.5,
        borderColor = C.gold,
        onClick = function() refreshUI() end,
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
            S.lotIdx = 1
            S.angle = "front"
            S.tierIdx = 1
            S.useCoInvest = false
            Audio.Play("click")
            refreshUI()
            if (delivered or 0) > 0 then
                Kit.ShowToast(string.format("第%d天 · 矿队送%d石", d, delivered))
            else
                Kit.ShowToast(string.format("第 %d 天公盘开场", d))
            end
        end,
    }

    -- 底部操作底座
    lotMetaLbl = UI.Label {
        text = "帕敢明窗料",
        fontSize = 12.5,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }

    tierBtns = {}
    for i = 1, 3 do
        tierBtns[i] = Kit.Btn {
            text = TIER_LABELS[i],
            variant = "secondary",
            flexGrow = 0.85,
            flexBasis = 0,
            height = 38,
            paddingHorizontal = 2,
            fontSize = 12,
            onClick = function()
                if not S then return end
                S.tierIdx = i
                Audio.Play("click", 0.65)
                refreshUI()
            end,
        }
    end

    lampBtn = Kit.Btn {
        text = "压灯(6)",
        variant = "jade",
        flexGrow = 1.25,
        flexBasis = 0,
        height = 38,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = triggerLamp,
    }

    coInvestBtn = Kit.Btn {
        text = "独资暗标",
        variant = "secondary",
        flexGrow = 1.0,
        flexBasis = 0,
        height = 42,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = function()
            if not S then return end
            local sess = PublicAuction.EnsureSession()
            local lot = currentLot(sess)
            if not lot or not lot.coInvest then return end
            S.useCoInvest = not S.useCoInvest
            Audio.Play("click", 0.7)
            refreshUI()
        end,
    }

    bidBtn = Kit.Btn {
        text = "投暗标",
        variant = "gold",
        flexGrow = 1.25,
        flexBasis = 0,
        height = 42,
        paddingHorizontal = 6,
        fontSize = 13.5,
        onClick = submitCurrentBid,
    }

    -- 暗标开标结果弹窗
    resTitleLbl = UI.Label { text = "暗标中标", fontSize = 17, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center", whiteSpace = "nowrap" }
    resSubLbl = UI.Label { text = "成交", fontSize = 13, fontColor = C.paper, alignSelf = "center", whiteSpace = "nowrap" }
    resRivalLbl = UI.Label { text = "", fontSize = 11.5, fontColor = C.text2, alignSelf = "center", whiteSpace = "nowrap" }

    local resPreviewCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 84,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local res = S and S.lastResult
            local lot = res and res.lot
            if not lot or not lot.rough then return end
            local spr = Pack.RoughSprite(lot.rough)
            if nvgRadialGradient then
                local col = res.won and nvgRGBA(223, 193, 134, 92) or nvgRGBA(120, 120, 120, 52)
                local pnt = nvgRadialGradient(vg, cw * 0.5, ch * 0.5, 6, 44, col, nvgRGBA(0, 0, 0, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, cw * 0.5, ch * 0.5, 44)
                nvgFillPaint(vg, pnt)
                nvgFill(vg)
            end
            Draw.ImageBox(vg, spr, cw * 0.5, ch * 0.5, 76, 76, 0, 1.0)
            Draw.Seal(vg, cw * 0.5 + 54, ch * 0.5 - 12, 30, res.won and "得" or "失")
        end,
    }

    resCutBtn = Kit.Btn {
        text = "现场切石",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13,
        onClick = function()
            local lot = S and S.lastResult and S.lastResult.lot
            resMask:SetVisible(false)
            if not lot or not lot.rough then return end
            if lot.rough.kind == "jade" then
                App.Goto("jadecut", { rough = lot.rough, fromAuction = true })
            else
                App.Goto("strip", { rough = lot.rough })
            end
        end,
    }
    resKeepBtn = Kit.Btn {
        text = "收入仓库",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13,
        onClick = function()
            local lot = S and S.lastResult and S.lastResult.lot
            resMask:SetVisible(false)
            if lot and lot.rough then
                Store.AddWarehouseRough(lot.rough)
                Store.Flush()
                Audio.Play("pop")
                Kit.ShowToast("已搬入工坊仓库")
            end
        end,
    }
    resCloseBtn = Kit.Btn {
        text = "继续看料",
        variant = "secondary",
        width = "100%",
        height = 42,
        fontSize = 13,
        visible = false,
        onClick = function() resMask:SetVisible(false) end,
    }

    resMask = UI.Panel {
        id = "pubAucResultMask",
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 180 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 396, padding = 20, gap = 10,
                children = {
                    resTitleLbl,
                    resPreviewCanvas,
                    resSubLbl,
                    resRivalLbl,
                    UI.Panel {
                        width = "100%", flexDirection = "row", gap = 8,
                        children = { resCutBtn, resKeepBtn, resCloseBtn },
                    },
                },
            },
        },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local sess = PublicAuction.EnsureSession()
            local ox, oy, dw, dh = Draw.ImageCover(vg, "Textures/Scenes/public_auction_bg.png", 0, 0, w, h, 0.5)

            local topGrad = nvgLinearGradient(vg, 0, 0, 0, 130, nvgRGBA(8, 6, 5, 215), nvgRGBA(8, 6, 5, 0))
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, 130)
            nvgFillPaint(vg, topGrad)
            nvgFill(vg)

            -- 上方 6 格纯图公盘选料条（格内 0 行描述，仅左上角 #N 编号）
            local stripY = 98
            local gap = 5
            local padX = 12
            local tileW = floor((w - padX * 2 - gap * 5) / 6)
            local tileH = min(60, max(50, tileW))
            local lots = sess.lots or {}
            local lotRects = {}

            for i = 1, 6 do
                local lot = lots[i]
                local tx = padX + (i - 1) * (tileW + gap)
                local ty = stripY
                local isSel = (i == S.lotIdx)
                lotRects[i] = { x = tx, y = ty, w = tileW, h = tileH, idx = i }

                local tex = isSel and "Textures/UI/btn_ink_active.png" or "Textures/UI/card_jade_item.png"
                local spec = isSel and { dstX = 12, dstY = 12, srcX = 40, srcY = 36 } or { dstX = 10, dstY = 10, srcX = 24, srcY = 24 }
                Draw.NineSlice(vg, tex, tx, ty, tileW, tileH, spec, lot and lot.sold and 0.52 or 0.98)
                if lot and lot.rough then
                    Draw.ImageBox(vg, Pack.RoughSprite(lot.rough), tx + tileW * 0.5, ty + tileH * 0.52, tileW * 0.78, tileH * 0.76, 0, lot.sold and 0.45 or 1.0)
                    Draw.Text(vg, tx + 5, ty + 9, "#" .. tostring(i), 9, isSel and C.gold or C.text2, "l", "m", "sans", "bold")
                    if i == 6 then
                        Draw.Text(vg, tx + tileW - 4, ty + 9, "王", 8.5, C.gold, "r", "m", "serif", "bold")
                    end
                    if lot.sold then
                        Draw.Text(vg, tx + tileW * 0.5, ty + tileH - 9, lot.wonByPlayer and "得" or "落", 9.5, lot.wonByPlayer and C.jade or C.text3, "c", "m", "serif", "bold")
                    end
                end
            end
            S.lotRects = lotRects

            -- 英雄舞台：绒布验料台上居中毛料原石 + 多角度压灯透照
            local lot = currentLot(sess)
            if not lot then return end
            local dockH = 148
            local dockY = h - 12 - dockH
            local deskCy = min(dockY - 94, max(stripY + tileH + 104, oy + dh * 0.61))
            local heroSz = min(194, max(146, floor(w * 0.46)))
            local cx = floor(w * 0.48)
            S.stoneRect = { x = cx - heroSz * 0.45, y = deskCy - heroSz * 0.45, w = heroSz * 0.90, h = heroSz * 0.90 }

            if nvgRadialGradient then
                local sh = nvgRadialGradient(vg, cx, deskCy + heroSz * 0.34, 8, heroSz * 0.44, nvgRGBA(0, 0, 0, 145), nvgRGBA(0, 0, 0, 0))
                nvgBeginPath(vg)
                nvgEllipse(vg, cx, deskCy + heroSz * 0.34, heroSz * 0.44, heroSz * 0.14)
                nvgFillPaint(vg, sh)
                nvgFill(vg)
            end

            local ang = lot.angles and lot.angles[S.angle] or {}
            local tint = (S.angle == "back") and nvgRGBA(205, 200, 196, 255) or nil
            local bw = (S.angle == "side") and heroSz * 0.88 or heroSz
            local rot = (S.angle == "back") and 2 or 0
            Draw.ImageBox(vg, Pack.RoughSprite(lot.rough), cx, deskCy, bw, heroSz, rot, lot.sold and 0.65 or 1.0, tint)

            -- 压灯透照光束与皮下表现
            if ang.seen then
                local gp = ang.glowPower or 0.3
                local rgb = ang.glowRgb or { 0.3, 0.9, 0.5 }
                local r8, g8, b8 = floor(rgb[1] * 255), floor(rgb[2] * 255), floor(rgb[3] * 255)
                local hitX = cx + ((S.angle == "side") and -18 or 14)
                local hitY = deskCy + 6
                local beamA = 0.25 + (S.beamT or 0) * 0.55

                -- 强光手电束（右侧来光）
                nvgBeginPath(vg)
                nvgMoveTo(vg, min(w - 18, cx + heroSz * 0.72), deskCy + 26)
                nvgLineTo(vg, hitX - 8, hitY - 24)
                nvgLineTo(vg, hitX - 8, hitY + 24)
                nvgClosePath(vg)
                if nvgLinearGradient then
                    nvgFillPaint(vg, nvgLinearGradient(vg, min(w - 18, cx + heroSz * 0.72), deskCy + 26, hitX - 8, hitY, nvgRGBA(255, 246, 205, floor(150 * beamA)), nvgRGBA(255, 246, 205, 0)))
                    nvgFill(vg)
                end

                -- 玉肉透光晕
                if nvgRadialGradient then
                    local gr = heroSz * (0.16 + gp * 0.26)
                    local pnt = nvgRadialGradient(vg, hitX, hitY, 3, gr, nvgRGBA(r8, g8, b8, floor(195 * max(0.35, gp))), nvgRGBA(r8, g8, b8, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, hitX, hitY, gr)
                    nvgFillPaint(vg, pnt)
                    nvgFill(vg)

                    local core = nvgRadialGradient(vg, hitX, hitY, 1, 18, nvgRGBA(255, 252, 238, floor(185 * max(0.4, gp))), nvgRGBA(r8, g8, b8, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, hitX, hitY, 18)
                    nvgFillPaint(vg, core)
                    nvgFill(vg)
                end

                -- 暗裂显影纹
                if ang.hasCrack then
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, hitX - 28, hitY - 26)
                    nvgLineTo(vg, hitX - 6, hitY - 4)
                    nvgLineTo(vg, hitX + 4, hitY + 12)
                    nvgLineTo(vg, hitX + 26, hitY + 34)
                    nvgStrokeColor(vg, nvgRGBA(24, 10, 10, 235))
                    nvgStrokeWidth(vg, 3.2)
                    nvgStroke(vg)
                    nvgStrokeColor(vg, nvgRGBA(218, 72, 62, 180))
                    nvgStrokeWidth(vg, 1.4)
                    nvgStroke(vg)
                end
            end

            -- 右侧三角度切换牌（正面 / 侧面 / 背面）
            local angleRects = {}
            local pillW, pillH = 54, 30
            local pillX = w - 12 - pillW
            local pillStartY = floor(deskCy - 46)
            for idx, key in ipairs(ANGLE_KEYS) do
                local py = pillStartY + (idx - 1) * (pillH + 8)
                local active = (S.angle == key)
                local seen = lot.angles and lot.angles[key] and lot.angles[key].seen
                angleRects[key] = { x = pillX, y = py, w = pillW, h = pillH }
                local tex = active and "Textures/UI/btn_ink_active.png" or "Textures/UI/card_jade_item.png"
                local spec = active and { dstX = 10, dstY = 10, srcX = 40, srcY = 36 } or { dstX = 10, dstY = 10, srcX = 24, srcY = 24 }
                Draw.NineSlice(vg, tex, pillX, py, pillW, pillH, spec, 0.98)
                Draw.Text(vg, pillX + pillW * 0.5, py + pillH * 0.5, ANGLE_NAMES[key], 11.5, active and C.gold or C.paper, "c", "m", "serif", "bold")
                if seen then
                    nvgBeginPath(vg)
                    nvgCircle(vg, pillX + pillW - 6, py + 6, 3.2)
                    nvgFillColor(vg, Theme.Nvg(lot.angles[key].hasCrack and C.danger or C.jade, 255))
                    nvgFill(vg)
                end
            end
            S.angleRects = angleRects

            -- 桌前宣纸场口牌
            local tagW, tagH = 138, 50
            local tagX, tagY = 16, min(dockY - tagH - 10, floor(deskCy + heroSz * 0.28))
            Draw.PaperCard(vg, tagX, tagY, tagW, tagH, 8)
            Draw.TextFit(vg, tagX + 12, tagY + 17, lot.originName or "老坑原石", tagW - 22, 11.5, { 40, 26, 18, 255 }, "l", "m", "serif", "bold")
            local clueText = ang.seen and (ang.tag or "已鉴皮") or "未压灯鉴皮"
            local clueCol = (ang.seen and ang.hasCrack) and { 166, 36, 42, 255 }
                or ((ang.seen and (ang.glowPower or 0) >= 0.72) and { 26, 116, 76, 255 } or { 112, 86, 56, 255 })
            Draw.TextFit(vg, tagX + 12, tagY + 35, clueText, tagW - 22, 11, clueCol, "l", "m", "serif", "bold")

            -- 底部底座九宫格描底
            Draw.RoundRect(vg, 14, dockY + 3, w - 28, dockH - 2, 10, nvgRGBA(0, 0, 0, 115))
            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 12, dockY, w - 24, dockH, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)
        end,
        onUp = function(x, y)
            if not S then return end
            for _, lr in ipairs(S.lotRects or {}) do
                if x >= lr.x and x <= lr.x + lr.w and y >= lr.y and y <= lr.y + lr.h then
                    S.lotIdx = lr.idx
                    S.angle = "front"
                    Audio.Play("click", 0.7)
                    refreshUI()
                    return
                end
            end
            for key, ar in pairs(S.angleRects or {}) do
                if x >= ar.x and x <= ar.x + ar.w and y >= ar.y and y <= ar.y + ar.h then
                    S.angle = key
                    Audio.Play("click", 0.65)
                    refreshUI()
                    return
                end
            end
            local sr = S.stoneRect
            if sr and x >= sr.x and x <= sr.x + sr.w and y >= sr.y and y <= sr.y + sr.h then
                triggerLamp()
            end
        end,
    }

    local dockPanel = UI.Panel {
        position = "absolute",
        left = 12, right = 12, bottom = 12,
        height = 148,
        paddingHorizontal = 14, paddingVertical = 12, gap = 7,
        justifyContent = "center",
        pointerEvents = "box-none",
        children = {
            lotMetaLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 6,
                children = { tierBtns[1], tierBtns[2], tierBtns[3], lampBtn },
            },
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 8,
                children = { coInvestBtn, bidBtn },
            },
        },
    }

    page = UI.Panel {
        id = "publicAuctionPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "auto",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute", left = 12, right = 12, top = 56,
                flexDirection = "row", alignItems = "center", gap = 6,
                pointerEvents = "box-none",
                children = { guestTabBtn, pubTabBtn, dayBtn },
            },
            dockPanel,
            resMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.024, 0.018, 0.015)
    if resMask then resMask:SetVisible(false) end
    local sess = PublicAuction.EnsureSession()
    S = {
        lotIdx = tonumber(data.lotIdx) or 1,
        angle = data.angle or "front",
        tierIdx = 1,
        useCoInvest = false,
        beamT = 0,
        lotRects = {},
        angleRects = {},
        stoneRect = nil,
        lastResult = nil,
    }
    if data.qaInspect then
        PublicAuction.InspectAngle(S.lotIdx, S.angle)
        S.beamT = 1.0
    end
    if data.qaResult then
        local lot = sess.lots[S.lotIdx]
        if lot then
            openResultModal({
                won = true,
                playerBid = lot.reserve,
                playerPay = lot.coInvest and floor(lot.reserve * 0.5) or lot.reserve,
                isPartner = lot.coInvest == true,
                partner = lot.partner,
                rivals = { { who = "南市玉器行", bid = lot.reserve - 100 }, { who = "城东藏家", bid = lot.reserve - 200 } },
                lot = lot,
            })
        end
    end
    refreshUI()
end

function M.Update(dt)
    if S and (S.beamT or 0) > 0 then
        S.beamT = max(0, S.beamT - dt * 1.4)
    end
end

function M.Exit()
    if resMask then resMask:SetVisible(false) end
    S = nil
end

return M
