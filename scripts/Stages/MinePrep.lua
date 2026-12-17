-- 矿口整备过渡页：下矿前查看体力、工具行装（预留后续养成位）与实时矿囊背包
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Pack = require("Core/Pack")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Economy = require("Core/Economy")
local MineData = require("Data/MineData")
local CanvasMetrics = require("Gui/Canvas")
local MinePreload = require("Stages/MinePreload")
local Backpack = require("Gui/Backpack")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min = math.floor, math.max, math.min

local CARD_SLICE = { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }
local MODAL_SLICE = { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }
local GOLD_PILL_SLICE = { dstX = 8, dstY = 6, srcX = 28, srcY = 26 }
local ACTIVE_ROW_SLICE = { dstX = 15, dstY = 13, srcX = 40, srcY = 36 }

---@type table|nil
local S = nil
---@type table|nil
local page, viewBagWrap, viewBagBtn, startBtnWrap, startBtn
---@type table|nil
local permitOverlay, permitCancelWrap, permitCancelBtn, permitBuyWrap, permitBuyBtn

local function activePermit()
    local st = Store.state
    local p = st and st.minePermit
    if type(p) == "table" and type(p.districtId) == "string" and MineData.DISTRICTS[p.districtId] then
        return p
    end
    return nil
end

local function syncSelectedDepth()
    if not S then return end
    local dId = S.selDistrict or "local_pit"
    local sh = Store.GetMineShaft and Store.GetMineShaft(dId) or nil
    S.totalDepthM = (sh and sh.totalM) or 0
    S.seam = (sh and sh.seam) or 0
end

local function refreshStartBtn()
    if not S or not startBtn then return end
    local permit = activePermit()
    if permit then
        if S.selDistrict ~= permit.districtId then
            S.selDistrict = permit.districtId
            Store.state.activeDistrict = permit.districtId
            MinePreload.SetDistrict(permit.districtId)
            syncSelectedDepth()
        end
        startBtn:SetText(((S.totalDepthM or 0) >= 0.3) and "继续下矿" or "开始下矿")
    else
        startBtn:SetText("办理开采证")
    end
end

local function buildToolCards(st)
    local lampLv = floor(Config.UpgradeLevel(st, "headlamp"))
    local permit = activePermit()
    local licBadge = "未办理"
    local licSkin = "gold"
    if permit then
        licBadge = MineData.GetDistrict(permit.districtId).short or "已办"
        licSkin = "jade"
    end
    return {
        {
            key = "pickaxe",
            name = "精铁矿镐",
            badge = "Lv.1",
            icon = "Textures/Mine/gear_pickaxe.png",
            msg = "矿镐精炼后续开放",
        },
        {
            key = "headlamp",
            name = "矿工头灯",
            badge = string.format("Lv.%d/3", lampLv),
            icon = "Textures/Mine/gear_headlamp.png",
            msg = "头灯改造后续开放",
        },
        {
            key = "license",
            name = "开采证",
            badge = licBadge,
            badgeSkin = licSkin,
            stamped = permit ~= nil,
            icon = "Textures/Mine/gear_license.png",
        },
    }
end

local function computeLayout(w, h)
    local compact = (h < 720)
    local panelX = 14
    local panelW = w - 28
    local hdrY = compact and 56 or 68
    local stamY = hdrY + (compact and 42 or 50)
    local stamH = compact and 52 or 58

    local slotSz = min(compact and 78 or 88, floor((panelW - 44) / 3))
    local toolsY = stamY + stamH + (compact and 18 or 24)
    local toolsH = slotSz + (compact and 58 or 64)

    local startH = 46
    local startW = min(w - 84, 232)
    local startX = floor((w - startW) * 0.5)
    local startY = h - (compact and 16 or 22) - startH

    local bagY = toolsY + toolsH + (compact and 18 or 24)
    local availBagH = max(196, startY - (compact and 12 or 18) - bagY)
    local bagH = min(compact and 246 or 304, availBagH)

    local viewBtnW, viewBtnH = 82, 32
    local viewBtnX = panelX + panelW - 14 - viewBtnW
    local viewBtnY = bagY + 21

    local mw = min(w - 20, 376)
    local mh = compact and 504 or 548
    local mx = floor((w - mw) * 0.5)
    local my = floor((h - mh) * 0.5)
    local hdrH = compact and 46 or 50
    local rowH = compact and 64 or 72
    local rowGap = compact and 6 or 7
    local rowsY = my + hdrH + 4
    local rowX = mx + 14
    local rowW = mw - 28
    local footY = my + mh - 86
    local btnY = my + mh - 54
    local btnH = 40
    local cancelW = 88
    local buyW = rowW - cancelW - 10

    return {
        w = w,
        h = h,
        compact = compact,
        panelX = panelX,
        panelW = panelW,
        hdrY = hdrY,
        stamY = stamY,
        stamH = stamH,
        slotSz = slotSz,
        toolsY = toolsY,
        toolsH = toolsH,
        bagY = bagY,
        bagH = bagH,
        startX = startX,
        startY = startY,
        startW = startW,
        startH = startH,
        viewBtnX = viewBtnX,
        viewBtnY = viewBtnY,
        viewBtnW = viewBtnW,
        viewBtnH = viewBtnH,
        mw = mw,
        mh = mh,
        mx = mx,
        my = my,
        hdrH = hdrH,
        rowH = rowH,
        rowGap = rowGap,
        rowsY = rowsY,
        rowX = rowX,
        rowW = rowW,
        footY = footY,
        btnY = btnY,
        btnH = btnH,
        cancelW = cancelW,
        buyW = buyW,
    }
end

local function syncLayout(w, h)
    if not S or w <= 0 or h <= 0 then return end
    if S.lastW == w and S.lastH == h and S.ly then return end
    S.lastW, S.lastH = w, h
    local ly = computeLayout(w, h)
    S.ly = ly
    if viewBagWrap then
        viewBagWrap:SetStyle({
            left = ly.viewBtnX,
            top = ly.viewBtnY,
            width = ly.viewBtnW,
            height = ly.viewBtnH,
        })
    end
    if startBtnWrap then
        startBtnWrap:SetStyle({
            left = ly.startX,
            top = ly.startY,
            width = ly.startW,
            height = ly.startH,
        })
    end
    if permitCancelWrap then
        permitCancelWrap:SetStyle({
            left = ly.rowX,
            top = ly.btnY,
            width = ly.cancelW,
            height = ly.btnH,
        })
    end
    if permitBuyWrap then
        permitBuyWrap:SetStyle({
            left = ly.rowX + ly.cancelW + 10,
            top = ly.btnY,
            width = ly.buyW,
            height = ly.btnH,
        })
    end
    UI.Layout()
end

local function drawSectionBanner(vg, cx, y, label)
    local pw, ph = 112, 24
    local px = floor(cx - pw * 0.5)
    local py = floor(y - ph * 0.5)
    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", px, py, pw, ph, CARD_SLICE, 0.98)
    Draw.TextFit(vg, cx, y + 0.5, label, pw - 18, 12, C.gold, "c", "m", "serif", "normal")
end

local function closePermitModal()
    if S then
        S.permitOpen = false
    end
    if permitOverlay then
        permitOverlay:SetVisible(false)
    end
end

local function refreshPermitModal()
    if not S or not permitBuyBtn then return end
    local st = Store.state
    local permit = activePermit()
    local dId = S.modalSel or S.selDistrict or "local_pit"
    local fee, isRescue = MineData.PermitFee(st, dId)
    local held = (permit ~= nil and permit.districtId == dId)
    local avail = (st and tonumber(st.money) or 0) + (permit and tonumber(permit.paid) or 0)
    local canAfford = held or isRescue or (avail >= fee)

    if held then
        permitBuyBtn:SetText("立即下矿")
        permitBuyBtn:SetActive(true, "gold", false)
        permitBuyBtn:SetDisabled(false)
    elseif isRescue then
        permitBuyBtn:SetText("领救助证")
        permitBuyBtn:SetActive(true, "gold", false)
        permitBuyBtn:SetDisabled(false)
    elseif not canAfford then
        permitBuyBtn:SetText("金币不足")
        permitBuyBtn:SetActive(false, "ink", true)
        permitBuyBtn:SetDisabled(true)
    elseif permit ~= nil then
        permitBuyBtn:SetText("换办此证")
        permitBuyBtn:SetActive(true, "gold", false)
        permitBuyBtn:SetDisabled(false)
    else
        permitBuyBtn:SetText("办理此证")
        permitBuyBtn:SetActive(true, "gold", false)
        permitBuyBtn:SetDisabled(false)
    end
end

local function openPermitModal()
    if not S then return end
    local permit = activePermit()
    S.modalSel = (permit and permit.districtId) or S.selDistrict or "local_pit"
    S.permitOpen = true
    S.lastW, S.lastH = 0, 0
    syncLayout(CanvasMetrics.Width(), CanvasMetrics.Height())
    refreshPermitModal()
    if permitOverlay then
        permitOverlay:SetVisible(true)
    end
    UI.Layout()
end

local function startDive()
    if not S then return end
    local permit = activePermit()
    if not permit then
        Audio.Play("click", 0.65)
        openPermitModal()
        return
    end
    Audio.Play("lantern_on", 0.80)
    App.Goto("mine", { districtId = permit.districtId, fromPrep = true })
end

local function confirmPermitAction()
    if not S then return false end
    local st = Store.state
    local dId = S.modalSel or S.selDistrict or "local_pit"
    local dist = MineData.GetDistrict(dId)
    local permit = activePermit()

    if permit and permit.districtId == dId then
        closePermitModal()
        startDive()
        return true
    end

    local fee, isRescue = MineData.PermitFee(st, dId)
    local oldPaid = (permit and tonumber(permit.paid)) or 0
    local avail = (st and tonumber(st.money) or 0) + oldPaid
    if not isRescue and avail < fee then
        Audio.Play("tink", 0.6)
        Kit.ShowToast("金币不足", true)
        return false
    end

    if permit and oldPaid > 0 then
        local oldDist = MineData.GetDistrict(permit.districtId)
        Economy.AddMoney(oldPaid, "退还旧开采证：" .. (oldDist and oldDist.name or permit.districtId))
    end

    if not isRescue and fee > 0 then
        local ok = Economy.SpendMoney(fee, "办理开采证：" .. dist.name)
        if not ok then
            Kit.ShowToast("金币不足", true)
            return false
        end
    end

    local curDay = max(1, floor(tonumber(st.day) or 1))
    local paidAmt = isRescue and 0 or fee
    st.minePermit = { districtId = dId, day = curDay, paid = paidAmt }
    st.activeDistrict = dId
    S.selDistrict = dId
    MinePreload.SetDistrict(dId)
    syncSelectedDepth()
    Store.MarkDirty()
    Store.Flush()

    Audio.Play("stamp", 0.85)
    closePermitModal()
    refreshStartBtn()
    Kit.RefreshChrome()
    Kit.ShowToast(isRescue and "已领老坑临时证" or string.format("已办%s开采证", dist.short or dist.name))
    return true
end

local function openBackpackPreview()
    Backpack.Open({
        mode = "prep",
        onChanged = function()
            Kit.RefreshChrome()
        end,
    })
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "返回",
        onBack = function()
            local dst = (S and S.returnStage) or "home"
            local rdata = (S and S.returnData) or {}
            App.Goto(dst, rdata)
        end,
    }

    viewBagBtn = Kit.Btn {
        id = "minePrepViewBagBtn",
        text = "查看矿囊",
        variant = "gold",
        width = "100%",
        height = "100%",
        paddingHorizontal = 4,
        fontSize = 11.5,
        onClick = openBackpackPreview,
    }
    viewBagWrap = UI.Panel {
        position = "absolute",
        left = 278,
        top = 362,
        width = 82,
        height = 32,
        zIndex = 10,
        pointerEvents = "box-none",
        children = { viewBagBtn },
    }

    startBtn = Kit.Btn {
        id = "minePrepStartBtn",
        text = "开始下矿",
        variant = "gold",
        width = "100%",
        height = "100%",
        fontSize = 14.5,
        onClick = startDive,
    }
    startBtnWrap = UI.Panel {
        position = "absolute",
        left = 79,
        top = 776,
        width = 232,
        height = 46,
        zIndex = 10,
        pointerEvents = "box-none",
        children = { startBtn },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            if S.lastW ~= w or S.lastH ~= h then
                syncLayout(w, h)
            end
            local ly = S.ly or computeLayout(w, h)
            local st = Store.state

            Draw.ImageCover(vg, "Textures/Scenes/mine_prep_bg.png", 0, 0, w, h, 0.45)

            local topGrad = nvgLinearGradient(vg, 0, 0, 0, 140, nvgRGBA(8, 6, 5, 195), nvgRGBA(8, 6, 5, 0))
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, 140)
            nvgFillPaint(vg, topGrad)
            nvgFill(vg)

            local botGrad = nvgLinearGradient(vg, 0, h - 120, 0, h, nvgRGBA(8, 6, 5, 0), nvgRGBA(8, 6, 5, 195))
            nvgBeginPath(vg)
            nvgRect(vg, 0, h - 120, w, 120)
            nvgFillPaint(vg, botGrad)
            nvgFill(vg)

            -- 标题区
            local dist = MineData.GetDistrict(S.selDistrict or "local_pit")
            Draw.TextFit(vg, w * 0.5, ly.hdrY + 12, "矿口整备", w - 40, 21, C.gold, "c", "m", "serif", "bold", 1.2)
            local depthSub = string.format("%s · 已掘 %.1f米 · 第%d段", dist.name, S.totalDepthM or 0, (S.seam or 0) + 1)
            Draw.TextFit(vg, w * 0.5, ly.hdrY + 34, depthSub, w - 40, 12, C.paper2, "c", "m", "serif", "normal", 0.6)

            -- 体力条面板
            local px, pw = ly.panelX, ly.panelW
            Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", px, ly.stamY, pw, ly.stamH, CARD_SLICE, 0.96)
            local maxStam = Config.MineStamina(st)
            local licLv = floor(Config.UpgradeLevel(st, "license"))
            Draw.TextFit(vg, px + 14, ly.stamY + 18, string.format("体力 %d / %d", maxStam, maxStam), pw - 110, 13, C.paper, "l", "m", "serif", "normal")

            local pillW, pillH = 68, 20
            local pillX, pillY = px + pw - 12 - pillW, ly.stamY + 8
            Draw.NineSlice(vg, "Textures/UI/btn_gold.png", pillX, pillY, pillW, pillH, GOLD_PILL_SLICE, 0.95)
            local statusTxt = (licLv >= 3) and "指路就绪" or (licLv > 0 and string.format("资质+%d", max(0, maxStam - Config.BASE_STAMINA)) or "状态饱满")
            Draw.TextFit(vg, pillX + pillW * 0.5, pillY + pillH * 0.5, statusTxt, pillW - 10, 10, { 24, 28, 24, 255 }, "c", "m", "serif", "normal")

            local barX, barY, barW, barH = px + 14, ly.stamY + ly.stamH - 17, pw - 28, 8
            nvgBeginPath(vg)
            nvgRoundedRect(vg, barX, barY, barW, barH, 4)
            nvgFillColor(vg, nvgRGBA(12, 16, 15, 225))
            nvgFill(vg)
            nvgBeginPath(vg)
            nvgRoundedRect(vg, barX + 1, barY + 1, barW - 2, barH - 2, 3)
            nvgFillPaint(vg, nvgLinearGradient(vg, barX, barY, barX + barW, barY, nvgRGBA(58, 174, 118, 245), nvgRGBA(242, 202, 98, 248)))
            nvgFill(vg)

            -- 工具行装（3 格占位，预留未来养成）
            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", px, ly.toolsY, pw, ly.toolsH, MODAL_SLICE, 0.96)
            drawSectionBanner(vg, w * 0.5, ly.toolsY + 2, "工具行装")

            local tools = buildToolCards(st)
            local gapT = min(14, max(8, floor((pw - ly.slotSz * 3 - 28) / 2)))
            local totW = ly.slotSz * 3 + gapT * 2
            local sx0 = floor((w - totW) * 0.5)
            local sy0 = ly.toolsY + (ly.compact and 25 or 28)
            S.toolRects = {}

            for i, tool in ipairs(tools) do
                local sx = sx0 + (i - 1) * (ly.slotSz + gapT)
                S.toolRects[i] = { x = sx, y = sy0, w = ly.slotSz, h = ly.slotSz + 22, key = tool.key, msg = tool.msg }
                Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", sx, sy0, ly.slotSz, ly.slotSz, CARD_SLICE, 0.98)
                Draw.ImageBox(vg, tool.icon, sx + ly.slotSz * 0.5, sy0 + ly.slotSz * 0.52, ly.slotSz * 0.78, ly.slotSz * 0.78, 0, 1.0)
                if tool.stamped then
                    Draw.ImageBox(vg, "Textures/UI/cert_seal_gold.png", sx + ly.slotSz - 12, sy0 + ly.slotSz - 12, 22, 22, 0, 0.96)
                end

                local bW, bH = 54, 17
                local bx, by = floor(sx + (ly.slotSz - bW) * 0.5), sy0 - 7
                local pillTex = "Textures/UI/card_jade_item.png"
                local pillTxtCol = C.paper
                if tool.badgeSkin == "gold" then
                    pillTex = "Textures/UI/btn_gold.png"
                    pillTxtCol = { 24, 28, 24, 255 }
                elseif tool.badgeSkin == "jade" then
                    pillTex = "Textures/UI/btn_jade.png"
                    pillTxtCol = { 246, 252, 244, 255 }
                end
                Draw.NineSlice(vg, pillTex, bx, by, bW, bH, GOLD_PILL_SLICE, 0.98)
                Draw.TextFit(vg, bx + bW * 0.5, by + bH * 0.5, tool.badge, bW - 8, 10, pillTxtCol, "c", "m", "sans", "normal")

                Draw.TextFit(vg, sx + ly.slotSz * 0.5, sy0 + ly.slotSz + 13, tool.name, ly.slotSz + 10, 11.5, C.paper, "c", "m", "serif", "normal")
            end

            -- 矿囊背包预览区
            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", px, ly.bagY, pw, ly.bagH, MODAL_SLICE, 0.96)
            drawSectionBanner(vg, w * 0.5, ly.bagY + 2, "矿囊背包")

            local cols, rows = Config.BackpackGrid(st)
            local haul = st.haul or {}
            Pack.EnsurePacked(haul, cols, rows)
            local used = Pack.UsedCells(haul)
            local total = cols * rows
            local whUsed = #(st.warehouse or {})
            local whCap = Store.WarehouseCap()
            local whFree = Store.WarehouseFree()

            local infoX, infoY = px + 14, ly.bagY + 18
            Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", infoX, infoY, 38, 38, CARD_SLICE, 0.98)
            Draw.ImageBox(vg, "Textures/Mine/gear_backpack.png", infoX + 19, infoY + 19, 30, 30, 0, 1.0)

            local bagTxtX = infoX + 46
            local bagTxtW = max(80, ly.viewBtnX - 8 - bagTxtX)
            Draw.TextFit(vg, bagTxtX, infoY + 11, "行囊矿篓", bagTxtW, 13, C.paper, "l", "m", "serif", "normal")
            local subCap = (whFree <= 0 and used > 0)
                and string.format("%d/%d格 · 仓库已满", floor(used), floor(total))
                or string.format("%d/%d格 · 仓%d/%d", floor(used), floor(total), floor(whUsed), floor(whCap))
            local subCol = (whFree <= 0 and used > 0) and C.gold or C.text2
            Draw.TextFit(vg, bagTxtX, infoY + 29, subCap, bagTxtW, 11, subCol, "l", "m", "sans", "normal")

            -- 动态网格预览（4x4 / 5x4 / 5x5）
            local gTop = infoY + 46
            local gAvailH = max(90, ly.bagY + ly.bagH - 12 - gTop)
            local gAvailW = pw - 32
            local cGap = (rows >= 5) and 4 or 5
            local cellSz = min(40, floor((gAvailH - cGap * (rows - 1)) / rows), floor((gAvailW - cGap * (cols - 1)) / cols))
            cellSz = max(20, cellSz)
            local gridW = cols * cellSz + (cols - 1) * cGap
            local gridH = rows * cellSz + (rows - 1) * cGap
            local gx0 = floor((w - gridW) * 0.5)
            local gy0 = floor(gTop + max(0, (gAvailH - gridH) * 0.5))

            for r = 0, rows - 1 do
                for c = 0, cols - 1 do
                    local cx = gx0 + c * (cellSz + cGap)
                    local cy = gy0 + r * (cellSz + cGap)
                    local it = Pack.ItemAtCell(haul, c, r)
                    nvgBeginPath(vg)
                    nvgRect(vg, cx, cy, cellSz, cellSz)
                    nvgFillColor(vg, it and nvgRGBA(58, 86, 74, 210) or nvgRGBA(24, 38, 34, 195))
                    nvgFill(vg)
                    nvgStrokeColor(vg, it and nvgRGBA(223, 193, 134, 185) or nvgRGBA(186, 162, 112, 74))
                    nvgStrokeWidth(vg, 1.0)
                    nvgStroke(vg)
                end
            end

            local drawn = {}
            for _, it in ipairs(haul) do
                if it.gx ~= nil and it.gy ~= nil and not drawn[it] then
                    drawn[it] = true
                    Pack.InitRoughShape(it)
                    local _, bw, bh = Pack.RotateCells(it.shapeId, it.rot or 0)
                    local pxI = gx0 + it.gx * (cellSz + cGap)
                    local pyI = gy0 + it.gy * (cellSz + cGap)
                    local pwI = bw * cellSz + (bw - 1) * cGap
                    local phI = bh * cellSz + (bh - 1) * cGap
                    if it.sprite then
                        Draw.ImageBox(vg, it.sprite, pxI + pwI * 0.5, pyI + phI * 0.5, pwI * 0.82, phI * 0.82, it.rot or 0, 0.96)
                    end
                end
            end

            local permit = activePermit()
            local tipTxt = permit
                and string.format("已持%s开采证 · 本次有效", MineData.GetDistrict(permit.districtId).short or "矿区")
                or "下矿需先办理矿区开采证"
            local tipCol = permit and C.jade or C.gold
            Draw.TextFit(vg, w * 0.5, ly.startY - 13, tipTxt, w - 36, 11, tipCol, "c", "m", "serif", "normal")
        end,
        onUp = function(x, y)
            if not S or S.permitOpen then return end
            for _, rc in ipairs(S.toolRects or {}) do
                if x >= rc.x and x <= rc.x + rc.w and y >= rc.y and y <= rc.y + rc.h then
                    Audio.Play("click", 0.65)
                    if rc.key == "license" then
                        openPermitModal()
                    else
                        Kit.ShowToast(rc.msg)
                    end
                    return
                end
            end
        end,
    }

    permitCancelBtn = Kit.Btn {
        id = "minePermitCancelBtn",
        text = "返回",
        variant = "secondary",
        width = "100%",
        height = "100%",
        paddingHorizontal = 4,
        fontSize = 13,
        onClick = closePermitModal,
    }
    permitCancelWrap = UI.Panel {
        position = "absolute",
        left = 24,
        top = 600,
        width = 88,
        height = 40,
        zIndex = 65,
        pointerEvents = "box-none",
        children = { permitCancelBtn },
    }

    permitBuyBtn = Kit.Btn {
        id = "minePermitBuyBtn",
        text = "办理此证",
        variant = "gold",
        width = "100%",
        height = "100%",
        paddingHorizontal = 8,
        fontSize = 13.5,
        onClick = confirmPermitAction,
    }
    permitBuyWrap = UI.Panel {
        position = "absolute",
        left = 122,
        top = 600,
        width = 240,
        height = 40,
        zIndex = 65,
        pointerEvents = "box-none",
        children = { permitBuyBtn },
    }

    local permitCanvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.permitOpen then return end
            local ly = S.ly or computeLayout(w, h)
            local st = Store.state
            local permit = activePermit()
            local modalSel = S.modalSel or S.selDistrict or "local_pit"

            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, h)
            nvgFillColor(vg, nvgRGBA(6, 8, 8, 204))
            nvgFill(vg)

            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", ly.mx, ly.my, ly.mw, ly.mh, MODAL_SLICE, 1.0)
            Draw.TextFit(vg, ly.mx + 18, ly.my + ly.hdrH * 0.5, "办理开采证", 140, 18, C.gold, "l", "m", "serif", "bold", 0.8)
            Draw.TextFit(vg, ly.mx + ly.mw - 18, ly.my + ly.hdrH * 0.5, string.format("余 %s金", Kit.FmtMoney(st and st.money or 0)), 140, 12, C.paper2, "r", "m", "sans", "normal")

            S.permitRowRects = {}
            local iconSz = ly.compact and 42 or 46
            local rightW = 84
            local midOff = 10 + iconSz + 10
            local midW = ly.rowW - midOff - rightW - 10
            local oldPaid = (permit and tonumber(permit.paid)) or 0
            local availMoney = (st and tonumber(st.money) or 0) + oldPaid

            for i, dId in ipairs(MineData.PERMIT_ORDER) do
                local d = MineData.GetDistrict(dId)
                local ry = ly.rowsY + (i - 1) * (ly.rowH + ly.rowGap)
                local rx, rw, rh = ly.rowX, ly.rowW, ly.rowH
                local isSel = (modalSel == dId)
                local held = (permit ~= nil and permit.districtId == dId)
                local fee, isRescue = MineData.PermitFee(st, dId)
                local canAfford = held or isRescue or (availMoney >= fee)

                S.permitRowRects[i] = { dId = dId, x = rx, y = ry, w = rw, h = rh }
                if isSel then
                    Draw.NineSlice(vg, "Textures/UI/btn_ink_active.png", rx, ry, rw, rh, ACTIVE_ROW_SLICE, 0.99)
                else
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", rx, ry, rw, rh, CARD_SLICE, 0.95)
                end

                local ix = rx + 10 + iconSz * 0.5
                local iy = ry + rh * 0.5
                if nvgRadialGradient and nvgFillPaint then
                    local gl = nvgRadialGradient(vg, ix, iy, 4, iconSz * 0.62, nvgRGBA(223, 193, 134, isSel and 48 or 24), nvgRGBA(0, 0, 0, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, ix, iy, iconSz * 0.62)
                    nvgFillPaint(vg, gl)
                    nvgFill(vg)
                end
                Draw.ImageBox(vg, d.icon, ix, iy, iconSz, iconSz, 0, 1.0)

                local mx0 = rx + midOff
                Draw.TextFit(vg, mx0, ry + rh * 0.25, d.name, midW - 40, 13.5, isSel and C.gold or C.paper, "l", "m", "serif", "normal")
                local rCol = (d.riskTag == "易塌") and C.warn or ((d.riskTag == "深岩") and C.gold or C.jade)
                Draw.TextFit(vg, mx0 + midW, ry + rh * 0.25, d.riskTag or "平稳", 36, 10, rCol, "r", "m", "sans", "normal")

                Draw.TextFit(vg, mx0, ry + rh * 0.53, d.oddsTag or "", midW, 10.5, C.paper2, "l", "m", "sans", "normal")
                local dSh = Store.GetMineShaft and Store.GetMineShaft(dId) or nil
                local dugM = (dSh and dSh.totalM) or 0
                Draw.TextFit(vg, mx0, ry + rh * 0.79, string.format("%s · 已掘%.1f米", d.bigTag or "", dugM), midW, 10, C.text2, "l", "m", "sans", "normal")

                local priceX = rx + rw - 10
                local priceStr = isRescue and "免费临证" or (Kit.FmtMoney(fee) .. "金")
                local pCol = (held or canAfford) and C.gold or C.danger
                Draw.TextFit(vg, priceX, ry + rh * 0.36, priceStr, rightW, 12.5, pCol, "r", "m", "sans", "normal")

                if held then
                    Draw.ImageBox(vg, "Textures/UI/cert_seal_gold.png", priceX - 46, ry + rh * 0.69, 14, 14, 0, 0.96)
                    Draw.TextFit(vg, priceX, ry + rh * 0.69, "已持有", 38, 10.5, C.jade, "r", "m", "sans", "normal")
                else
                    local sTxt = isRescue and "保底救助" or (canAfford and "单次有效" or "金币不足")
                    local sCol = isRescue and C.jade or (canAfford and C.text3 or C.warn)
                    Draw.TextFit(vg, priceX, ry + rh * 0.69, sTxt, rightW, 10.5, sCol, "r", "m", "sans", "normal")
                end
            end

            local selD = MineData.GetDistrict(modalSel)
            Draw.TextFit(vg, ly.mx + ly.mw * 0.5, ly.footY + 12, string.format("主产：%s · 进矿生效", selD.specialty or ""), ly.mw - 32, 11, C.paper2, "c", "m", "serif", "normal")
        end,
        onUp = function(x, y, w, h)
            if not S or not S.permitOpen then return end
            local ly = S.ly or computeLayout(w, h)
            for _, rc in ipairs(S.permitRowRects or {}) do
                if x >= rc.x and x <= rc.x + rc.w and y >= rc.y and y <= rc.y + rc.h then
                    S.modalSel = rc.dId
                    Audio.Play("click", 0.55)
                    refreshPermitModal()
                    return
                end
            end
            if x < ly.mx or x > ly.mx + ly.mw or y < ly.my or y > ly.my + ly.mh then
                closePermitModal()
            end
        end,
    }

    permitOverlay = UI.Panel {
        id = "minePermitOverlay",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        zIndex = 60,
        visible = false,
        pointerEvents = "auto",
        children = {
            permitCanvas,
            permitCancelWrap,
            permitBuyWrap,
        },
    }

    page = UI.Panel {
        id = "minePrepPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            viewBagWrap,
            startBtnWrap,
            permitOverlay,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Store.DepositHaulToWarehouse()
    local permit = activePermit()
    local dId = (permit and permit.districtId) or data.districtId or Store.state.activeDistrict or "local_pit"
    if not MineData.DISTRICTS[dId] then dId = "local_pit" end
    Store.state.activeDistrict = dId
    local sh = Store.EnsureMineShaft(dId)
    MinePreload.SetDistrict(dId)
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.022, 0.016, 0.014)
    local totalM = (sh and sh.totalM) or 0
    local seam = (sh and sh.seam) or 0
    S = {
        returnStage = data.returnStage or "home",
        returnData = data.returnData or {},
        selDistrict = dId,
        modalSel = dId,
        permitOpen = false,
        permitRowRects = {},
        totalDepthM = totalM,
        seam = seam,
        toolRects = {},
        lastW = 0,
        lastH = 0,
        ly = nil,
    }
    if permitOverlay then
        permitOverlay:SetVisible(false)
    end
    refreshStartBtn()
    syncLayout(CanvasMetrics.Width(), CanvasMetrics.Height())
    Kit.RefreshChrome()
end

function M.Resize()
    if S then
        S.lastW, S.lastH = 0, 0
        syncLayout(CanvasMetrics.Width(), CanvasMetrics.Height())
    end
end

function M.Update(_)
end

function M.Exit()
    if permitOverlay then
        permitOverlay:SetVisible(false)
    end
    S = nil
end

function M._GetQa()
    return {
        S = function() return S end,
        viewBagBtn = viewBagBtn,
        startBtn = startBtn,
        permitOverlay = permitOverlay,
        permitCancelBtn = permitCancelBtn,
        permitBuyBtn = permitBuyBtn,
        openPermit = openPermitModal,
        closePermit = closePermitModal,
        selectPermit = function(dId)
            if S and MineData.DISTRICTS[dId] then
                S.modalSel = dId
                refreshPermitModal()
                return true
            end
            return false
        end,
        buyPermit = confirmPermitAction,
        startDive = startDive,
        tapTool = function(idx)
            local rc = S and S.toolRects and S.toolRects[idx]
            if rc then
                Audio.Play("click", 0.65)
                if rc.key == "license" then
                    openPermitModal()
                else
                    Kit.ShowToast(rc.msg)
                end
            end
        end,
    }
end

return M
