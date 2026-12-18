-- 全流程新手引导：状态驱动高亮聚光 + 跳动指引箭头 + 九宫格讲解卡（可随时跳过）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local CanvasMetrics = require("Gui/Canvas")
local Config = require("Config")
local Pack = require("Core/Pack")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local App = require("App")
local Modals = require("Gui/Modals")
local DevConsole = require("Gui/DevConsole")
local Warehouse = require("Gui/Warehouse")
local OwnedPicker = require("Gui/OwnedPicker")
local PieceDetailModal = require("Gui/PieceDetailModal")
local Backpack = require("Gui/Backpack")
local MineSummaryModal = require("Gui/MineSummaryModal")

local M = {}
local C = Theme.C

local floor, max, min, sin = math.floor, math.max, math.min, math.sin

local overlayRoot, overlayCanvas, skipWrap, skipBtn, doneMask, doneOkBtn
local activeStep = nil
local animT = 0
local qaMuted = false
local lastSkipVis, lastSkipX, lastSkipY = nil, nil, nil

local CARD_SLICE = { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }

local function safeMod(name)
    local ok, mod = pcall(require, name)
    return ok and mod or nil
end

local function isCelebrateBusy()
    local cel = safeMod("Gui/CelebrateOverlay")
    return cel ~= nil and type(cel.IsBusy) == "function" and cel.IsBusy() == true
end

local function isAchievementModalOpen()
    local achM = safeMod("Gui/AchievementModal")
    return achM ~= nil and type(achM.IsOpen) == "function" and achM.IsOpen() == true
end

local function safeQa(stageMod)
    if not stageMod or type(stageMod._GetQa) ~= "function" then return nil end
    local ok, res = pcall(stageMod._GetQa)
    return ok and res or nil
end

local function isWidgetShown(wgt)
    if not wgt then return false end
    if wgt.IsVisible then
        local ok, vis = pcall(function() return wgt:IsVisible() end)
        if ok and not vis then return false end
    elseif wgt.props and wgt.props.visible == false then
        return false
    end
    return true
end

local function widgetRect(wgt, absX, absY)
    if not isWidgetShown(wgt) or not wgt.GetAbsoluteLayout then return nil end
    local ok, l = pcall(function() return wgt:GetAbsoluteLayout() end)
    if not ok or not l or (l.w or 0) <= 2 or (l.h or 0) <= 2 then return nil end
    return {
        x = (l.x or 0) - (absX or 0),
        y = (l.y or 0) - (absY or 0),
        w = l.w,
        h = l.h,
    }
end

local function findTutorialOrder()
    local st = Store.state
    if not st then return nil end
    local tid = st.tutorialOrderId
    for idx, ord in ipairs(st.orders or {}) do
        if (tid and ord.id == tid) or ord.tutorial then
            return ord, idx
        end
    end
    return nil, nil
end

local function anyJadeInList(list)
    for _, r in ipairs(list or {}) do
        if type(r) == "table" and r.kind == "jade" then return true end
    end
    return false
end

local function backTargetStep(stepTag, title, body, icon, curQa, absX, absY, lightScrim)
    local btn = curQa and curQa.topbar and curQa.topbar.backBtn
    local rc = widgetRect(btn, absX, absY)
    if not rc then return nil end
    return {
        step = stepTag,
        title = title,
        body = body,
        icon = icon or "Textures/Clients/jade_boss.png",
        rect = rc,
        lightScrim = lightScrim == true,
    }
end

local function warehouseJadeCellRect(whInfo, absX, absY)
    if not whInfo or not whInfo.mainBody or not whInfo.gridRect then return nil end
    local mb = widgetRect(whInfo.mainBody, absX, absY)
    if not mb then return nil end
    local gr = whInfo.gridRect
    local startIdx = ((whInfo.page or 1) - 1) * 9
    for slot = 0, 8 do
        local ent = whInfo.entries and whInfo.entries[startIdx + slot + 1]
        local it = ent and ent.item
        if it and it.kind == "jade" then
            local gx = slot % 3
            local gy = floor(slot / 3)
            return {
                x = mb.x + gr.x0 + gx * gr.cs,
                y = mb.y + gr.y0 + gy * gr.cs,
                w = gr.cs,
                h = gr.cs,
            }
        end
    end
    return nil
end

local function resolveStep(w, h, absX, absY)
    local st = Store.state
    if qaMuted or not st or st.tutorialDone == true then return nil end
    if doneMask and isWidgetShown(doneMask) then return nil end
    if isCelebrateBusy() or isAchievementModalOpen() then return nil end
    if Modals.IsAnyOpen() or DevConsole.IsOpen() or OwnedPicker.IsOpen() or PieceDetailModal.IsOpen() or Backpack.IsOpen() or MineSummaryModal.IsOpen() then
        return nil
    end

    local curName = App.curName
    local curMod = App.cur
    if not curName or not curMod then return nil end
    local curQa = safeQa(curMod)

    if curName == "home" and curMod.IsModalOpen and curMod.IsModalOpen() then
        return nil
    end
    if curName == "mine" and curQa and curQa.revealVisible then
        return nil
    end

    local tutOrd = findTutorialOrder()
    local hasPiece = tutOrd ~= nil and (#Economy.FindMatchingPieces(tutOrd) > 0)
    local hasJadeHaul = anyJadeInList(st.haul)
    local hasJadeWh = anyJadeInList(st.warehouse)
    local hasJadeSlab = (#(st.jadeSlabs or {}) > 0)

    local JADE_ICO = "Textures/Cabinet/jade_buckle.png"
    local BOSS_ICO = "Textures/Clients/jade_boss.png"

    -- Phase 1：先接待首客接下定制单
    if not tutOrd and (st.stats and st.stats.sold or 0) == 0 then
        if curName == "home" then
            local rc = curMod.GetTutorialRect and curMod.GetTutorialRect("commission")
            if not rc then return nil end
            return { step = "1/7", title = "接下首单", body = "点「客人委托」接下首笔委托", icon = BOSS_ICO, rect = rc }
        elseif curName == "market" and curQa then
            if curQa.activeOrdersMask and isWidgetShown(curQa.activeOrdersMask) then return nil end
            if curQa.confirmMask and isWidgetShown(curQa.confirmMask) then return nil end
            if curQa.st and curQa.st.tab ~= 1 then
                local rc = widgetRect(curQa.tabGuestBtn, absX, absY)
                if rc then return { step = "1/7", title = "前厅来客", body = "切回前厅接待今日首位来客", icon = BOSS_ICO, rect = rc } end
            end
            local curGuest = Economy.GetCurrentParlorGuest()
            if curGuest and curGuest.guestType == "commission" then
                local rc = widgetRect(curQa.dockAcceptBtn, absX, absY)
                if rc then return { step = "1/7", title = "确认委托", body = "确认规格后，点「接下委托」", icon = BOSS_ICO, rect = rc, cardY = 104 } end
            end
            return nil
        end
        return nil
    end

    if not tutOrd then return nil end

    -- Phase 4：已有合格平安扣，上架并交付首单
    if hasPiece then
        if curName == "reveal" and curQa then
            if not isWidgetShown(curQa.actionRow) then return nil end
            local rc = widgetRect(curQa.collectBtn, absX, absY)
            if rc then return { step = "7/7", title = "成品出炉", body = "成品出炉，点「上架展柜」收好", icon = JADE_ICO, rect = rc, lightScrim = true } end
        elseif curName == "cabinet" then
            if curQa and isWidgetShown(curQa.certDeliverBtn) then
                local rc = widgetRect(curQa.certDeliverBtn, absX, absY)
                if rc then return { step = "7/7", title = "直接交单", body = "点「交委托」完成首单领赏", icon = JADE_ICO, rect = rc, cardTop = true, cardY = 96, noScrim = true } end
            end
            return backTargetStep("7/7", "回厅交单", "点「大厅」返回准备交单", JADE_ICO, curQa, absX, absY, true)
        elseif curName == "home" then
            local rc = curMod.GetTutorialRect and curMod.GetTutorialRect("commission")
            if not rc then return nil end
            return { step = "7/7", title = "交付首单", body = "成品齐备，点「客人委托」交单", icon = JADE_ICO, rect = rc }
        elseif curName == "market" and curQa then
            if curQa.confirmMask and isWidgetShown(curQa.confirmMask) then
                local rc = widgetRect(curQa.cfmOkBtn, absX, absY)
                if rc then return { step = "7/7", title = "确认交付", body = "点「确认交付」完成首单", icon = JADE_ICO, rect = rc } end
            elseif curQa.activeOrdersMask and isWidgetShown(curQa.activeOrdersMask) then
                for _, row in ipairs(curQa.ordCardRows or {}) do
                    if row.ordIdx and st.orders and st.orders[row.ordIdx] == tutOrd then
                        local rc = widgetRect(row.btn, absX, absY)
                        if rc then return { step = "7/7", title = "交付领赏", body = "点「交付」完成首个委托领赏", icon = JADE_ICO, rect = rc } end
                    end
                end
            else
                local rc = widgetRect(curQa.activeOrdBtn, absX, absY)
                if rc then return { step = "7/7", title = "打开委托", body = "点「已接」打开首笔委托交付", icon = JADE_ICO, rect = rc, lightScrim = true } end
            end
            return nil
        end
        return nil
    end

    -- Phase 2：前往矿洞挖出翡翠原石（不强催中途回坊，等体力耗尽或满包再引回）
    local inJadeCraft = (curName == "jadecut" or curName == "jadeplan" or curName == "jadeshape")
    if not hasJadeWh and not hasJadeSlab and not inJadeCraft then
        if curName == "market" then
            if curQa and curQa.activeOrdersMask and isWidgetShown(curQa.activeOrdersMask) then return nil end
            if Economy.GetCurrentParlorGuest() ~= nil then return nil end
            return backTargetStep("2/7", "回厅准备", "前厅已清空，点「大厅」下矿", JADE_ICO, curQa, absX, absY, true)
        elseif curName == "home" then
            local rc = curMod.GetTutorialRect and curMod.GetTutorialRect("nav_mine")
            if not rc then return nil end
            return { step = "2/7", title = "前往矿口", body = "点底栏「下矿」前往深渊矿洞", icon = JADE_ICO, rect = rc }
        elseif curName == "mine_prep" and curQa then
            if curQa.permitOverlay and isWidgetShown(curQa.permitOverlay) then
                local rc = widgetRect(curQa.permitBuyBtn, absX, absY)
                if rc then return { step = "3/7", title = "办证进矿", body = "确认办理单次证并进矿", icon = JADE_ICO, rect = rc } end
            else
                local rc = widgetRect(curQa.startBtn, absX, absY)
                if rc then return { step = "3/7", title = "办理入矿证", body = "点此办理单次入矿证", icon = JADE_ICO, rect = rc } end
            end
            return nil
        elseif curName == "mine" and curQa then
            local ms = curQa.S
            local stamina = (ms and tonumber(ms.stamina)) or 1
            local hits = (ms and tonumber(ms.floorHits)) or 0
            local haulList = st.haul or {}
            local cols, rows = Config.BackpackGrid(st)
            Pack.EnsurePacked(haulList, cols, rows)
            local bagFull = Pack.UsedCells(haulList) >= (cols * rows)

            if stamina <= 0 or bagFull then
                local rc = widgetRect(curQa.doneBtn, absX, absY)
                if rc then
                    local msg = bagFull and "矿囊已满，点「收工入仓」回坊" or "体力已尽，点「收工入仓」回坊"
                    return { step = "4/7", title = "收工入仓", body = msg, icon = JADE_ICO, rect = rc }
                end
            elseif hits == 0 and #haulList == 0 and stamina > 0 then
                return {
                    step = "4/7",
                    title = "自由开采",
                    body = "点任意岩壁开凿，尽兴后再收工",
                    icon = JADE_ICO,
                    rect = { x = floor(w * 0.5 - 56), y = floor(h * 0.44 - 56), w = 112, h = 112 },
                    noScrim = true,
                    cardTop = true,
                }
            end
            return nil
        end
        return nil
    end

    -- Phase 3：工坊选石切割、取料平安扣并抛光成型
    if curName == "home" then
        local rc = curMod.GetTutorialRect and curMod.GetTutorialRect("workshop")
        if not rc then return nil end
        return { step = "5/7", title = "前往工坊", body = "点「匠心工坊」切割原石", icon = JADE_ICO, rect = rc }
    elseif curName == "workshop" and curQa then
        if Warehouse.IsOpen() then
            local wi = Warehouse._GetTutorialInfo and Warehouse._GetTutorialInfo()
            if wi and wi.sel and wi.sel.kind == "jade" then
                local rc = widgetRect(wi.openBtn, absX, absY)
                if rc then return { step = "5/7", title = "私切开石", body = "点此选切刚挖到的翡翠", icon = JADE_ICO, rect = rc } end
            else
                local crc = warehouseJadeCellRect(wi, absX, absY)
                if crc then return { step = "5/7", title = "选翡翠料", body = "点选格中刚挖到的翡翠原石", icon = JADE_ICO, rect = crc } end
            end
            return nil
        elseif hasJadeWh then
            local rc = widgetRect(curQa.openBtn, absX, absY)
            if rc then return { step = "5/7", title = "打开原石仓", body = "点「下料」挑出翡翠原石", icon = JADE_ICO, rect = rc } end
        elseif hasJadeSlab then
            local rc = widgetRect(curQa.craftBtn, absX, absY)
            if rc then return { step = "5/7", title = "继续加工", body = "点「精加工」继续制成成品", icon = JADE_ICO, rect = rc } end
        end
    elseif curName == "jadecut" and curQa then
        if curQa.S and not curQa.S.sliced then
            if curQa.S.tool == "torch" or curQa.S.tool == "window" or curQa.S.rubbing == true or (#(curQa.S.carvedWindows or {}) > 0) then
                return nil
            end
            local rc = widgetRect(curQa.sawBtn, absX, absY)
            if rc then return { step = "6/7", title = "切开原石", body = "也可先打灯擦窗，或点「切石」", icon = JADE_ICO, rect = rc, lightScrim = true, cardTop = true } end
        elseif curQa.S and curQa.S.sliced then
            local rc = widgetRect(curQa.nextBtn, absX, absY)
            if rc then return { step = "6/7", title = "进入取料", body = "开料见翠，点「去取料」定型", icon = JADE_ICO, rect = rc, lightScrim = true } end
        end
    elseif curName == "jadeplan" and curQa and curQa.S then
        local hasBuckle = false
        for _, it in ipairs(curQa.S.items or {}) do
            if it.kind == "buckle" then hasBuckle = true; break end
        end
        if hasBuckle then
            local rc = widgetRect(curQa.goBtn, absX, absY)
            if rc then return { step = "6/7", title = "打磨成型", body = "平安扣就绪，点「去成型」抛光", icon = JADE_ICO, rect = rc, cardTop = true, cardY = 96, noScrim = true } end
        else
            for idx, k in ipairs(curQa.S.prodOrder or {}) do
                if k == "buckle" then
                    local rc = widgetRect(curQa.prodSlotBtns and curQa.prodSlotBtns[idx], absX, absY)
                    if rc then return { step = "6/7", title = "选平安扣", body = "点「平安扣」按首单形制取料", icon = JADE_ICO, rect = rc, cardTop = true, cardY = 96, noScrim = true } end
                    break
                end
            end
        end
    elseif curName == "jadeshape" and curQa then
        local fb = curQa.finishBtn
        if fb and fb.props and not fb.props.disabled then
            local rc = widgetRect(fb, absX, absY)
            if rc then return { step = "6/7", title = "完成定型", body = "玉光已现，点此定型出炉", icon = JADE_ICO, rect = rc, lightScrim = true } end
        elseif curQa.S and curQa.S.phase == "polish" and (curQa.S.polish or 0) < 0.04 then
            return {
                step = "6/7",
                title = "抛光成型",
                body = "按住玉石擦拭抛光，过半定型",
                icon = JADE_ICO,
                rect = { x = w * 0.5 - 64, y = h * 0.43 - 64, w = 128, h = 128 },
                lightScrim = true,
                cardTop = true,
            }
        end
    end
    return nil
end

local function computeCardGeom(w, h, step)
    local cw = min(336, w - 24)
    local ch = 84
    local cx = floor((w - cw) * 0.5)
    local r = step.rect
    local rCy = r.y + r.h * 0.5
    local cy
    if step.cardY ~= nil then
        cy = step.cardY
    elseif step.cardTop then
        cy = 68
    elseif rCy > h * 0.54 then
        cy = max(68, floor(r.y - ch - 34))
    else
        cy = min(h - 90 - ch, floor(r.y + r.h + 34))
    end
    -- 确保提示卡不遮住高亮目标矩形
    if cy < r.y + r.h + 10 and cy + ch > r.y - 10 then
        local above = floor(r.y - ch - 28)
        local below = floor(r.y + r.h + 28)
        if above >= 64 then
            cy = above
        elseif below + ch <= h - 18 then
            cy = below
        end
    end
    return cx, cy, cw, ch
end

local function wrapBodyLines(vg, text, maxW)
    if not text or text == "" then return {} end
    local chars = {}
    for _, cp in utf8.codes(text) do chars[#chars + 1] = utf8.char(cp) end
    local n = #chars
    if n == 0 then return {} end
    local lines, idx = {}, 1
    while idx <= n and #lines < 2 do
        if #lines == 1 then
            lines[2] = table.concat(chars, "", idx, n)
            break
        end
        local j, cur = idx, ""
        while j <= n do
            local nxt = cur .. chars[j]
            if cur ~= "" and Draw.MeasureWidth(vg, nxt, 12, "sans", "normal") > maxW then
                break
            end
            cur = nxt
            j = j + 1
        end
        if j > n then
            lines[1] = cur
            break
        end
        local cut = j - 1
        if cut < n and string.find("，。！？、」", chars[cut + 1], 1, true) and cut > idx then
            cut = cut - 1
        end
        lines[1] = table.concat(chars, "", idx, cut)
        idx = cut + 1
    end
    return lines
end

local function drawPointerArrow(vg, ax, ay, dirY, bob)
    local tipX, tipY = ax, ay + dirY * (-bob)
    local tailY = tipY - dirY * 22
    local headY = tipY - dirY * 10
    nvgSave(vg)
    nvgBeginPath(vg)
    nvgMoveTo(vg, tipX - 3, tailY)
    nvgLineTo(vg, tipX + 3, tailY)
    nvgLineTo(vg, tipX + 3, headY)
    nvgLineTo(vg, tipX + 9, headY)
    nvgLineTo(vg, tipX, tipY)
    nvgLineTo(vg, tipX - 9, headY)
    nvgLineTo(vg, tipX - 3, headY)
    nvgClosePath(vg)
    nvgFillColor(vg, Theme.Nvg(C.gold, 248))
    nvgFill(vg)
    nvgStrokeColor(vg, nvgRGBA(16, 12, 8, 235))
    nvgStrokeWidth(vg, 1.4)
    nvgStroke(vg)
    nvgRestore(vg)
end

local function syncSkipButton(vis, sx, sy)
    if not skipWrap then return end
    if lastSkipVis ~= vis then
        lastSkipVis = vis
        skipWrap:SetVisible(vis)
    end
    if vis and sx and sy and (lastSkipX ~= sx or lastSkipY ~= sy) then
        lastSkipX, lastSkipY = sx, sy
        skipWrap:SetStyle({ left = sx, top = sy })
        UI.Layout()
    end
end

function M.EnsureBuilt()
    if overlayRoot then return overlayRoot end

    skipBtn = Kit.Btn {
        text = "跳过引导",
        variant = "secondary",
        width = "100%",
        height = "100%",
        fontSize = 11,
        paddingHorizontal = 2,
        onClick = function()
            Audio.Play("click", 0.65)
            if Store.state then
                Store.state.tutorialDone = true
                Store.state.tutorialOrderId = nil
                Store.state._tutorialJustCompleted = nil
                Store.MarkDirty()
                Store.Flush()
            end
            activeStep = nil
            syncSkipButton(false)
            Kit.ShowToast("已跳过新手引导")
        end,
    }
    skipWrap = UI.Panel {
        id = "tutorialSkipWrap",
        position = "absolute",
        left = 0,
        top = 0,
        width = 76,
        height = 28,
        visible = false,
        zIndex = 5,
        pointerEvents = "auto",
        children = { skipBtn },
    }

    overlayCanvas = Kit.Canvas {
        id = "tutorialCanvas",
        pointerEvents = "none",
        onDraw = function(vg, _, _, w, h, absX, absY)
            local step = resolveStep(w, h, absX, absY)
            activeStep = step
            if not step or not step.rect then return end

            local r = step.rect
            local rx = max(2, floor(r.x - 4))
            local ry = max(2, floor(r.y - 4))
            local rw = min(w - rx - 2, floor(r.w + 8))
            local rh = min(h - ry - 2, floor(r.h + 8))
            local scrimA = step.lightScrim and 58 or 112

            -- 四片挖空暗幕，仅压暗目标外围且不拦截下层点击（noScrim 模式彻底透亮）
            if not step.noScrim then
                nvgBeginPath(vg)
                if ry > 0 then nvgRect(vg, 0, 0, w, ry) end
                if ry + rh < h then nvgRect(vg, 0, ry + rh, w, h - (ry + rh)) end
                if rx > 0 then nvgRect(vg, 0, ry, rx, rh) end
                if rx + rw < w then nvgRect(vg, rx + rw, ry, w - (rx + rw), rh) end
                nvgFillColor(vg, nvgRGBA(8, 10, 9, scrimA))
                nvgFill(vg)
            end

            -- 目标呼吸高亮角框与翡翠金钉
            local pulse = 0.5 + 0.5 * sin(animT * 5.2)
            local pad = floor(pulse * 2.5)
            local hx, hy, hw, hh = rx - pad, ry - pad, rw + pad * 2, rh + pad * 2
            local cl = min(14, floor(min(hw, hh) * 0.28))

            nvgSave(vg)
            if nvgLineCap and NVG_ROUND then nvgLineCap(vg, NVG_ROUND) end
            if nvgLineJoin and NVG_ROUND then nvgLineJoin(vg, NVG_ROUND) end
            nvgBeginPath(vg)
            nvgMoveTo(vg, hx, hy + cl); nvgLineTo(vg, hx, hy); nvgLineTo(vg, hx + cl, hy)
            nvgMoveTo(vg, hx + hw - cl, hy); nvgLineTo(vg, hx + hw, hy); nvgLineTo(vg, hx + hw, hy + cl)
            nvgMoveTo(vg, hx, hy + hh - cl); nvgLineTo(vg, hx, hy + hh); nvgLineTo(vg, hx + cl, hy + hh)
            nvgMoveTo(vg, hx + hw - cl, hy + hh); nvgLineTo(vg, hx + hw, hy + hh); nvgLineTo(vg, hx + hw, hy + hh - cl)
            nvgStrokeColor(vg, nvgRGBA(246, 212, 134, floor(205 + 50 * pulse)))
            nvgStrokeWidth(vg, 2.6)
            nvgStroke(vg)
            nvgRestore(vg)

            Draw.ImageBox(vg, "Textures/UI/pin_jade_gold.png", hx + 1, hy + 1, 11, 11, 0, 0.92)
            Draw.ImageBox(vg, "Textures/UI/pin_jade_gold.png", hx + hw - 1, hy + 1, 11, 11, 0, 0.92)

            -- 指向箭头
            local cx, cy, cw, ch = computeCardGeom(w, h, step)
            local bob = (0.5 + 0.5 * sin(animT * 6.0)) * 5.0
            local ax = max(18, min(w - 18, r.x + r.w * 0.5))
            if cy + ch * 0.5 < r.y + r.h * 0.5 then
                drawPointerArrow(vg, ax, ry - 4, 1, bob)
            else
                drawPointerArrow(vg, ax, ry + rh + 4, -1, bob)
            end

            -- 正式翡翠镶金九宫格讲解卡
            Draw.RoundRect(vg, cx + 3, cy + 4, cw - 6, ch - 4, 8, nvgRGBA(0, 0, 0, 128))
            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", cx, cy, cw, ch, CARD_SLICE, 0.98)

            local iconX, iconY = cx + 34, cy + ch * 0.5
            if nvgRadialGradient then
                local gp = nvgRadialGradient(vg, iconX, iconY, 4, 28, nvgRGBA(88, 214, 152, 72), nvgRGBA(88, 214, 152, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, iconX, iconY, 28)
                nvgFillPaint(vg, gp)
                nvgFill(vg)
            end
            Draw.ImageBox(vg, step.icon or "Textures/Clients/jade_boss.png", iconX, iconY, 48, 48, 0, 1.0)

            local textX = cx + 66
            local topW = cw - 66 - 92
            Draw.TextFit(vg, textX, cy + 20, "新手引导 · " .. (step.step or ""), topW, 10.5, C.jade, "l", "m", "serif", "bold")
            Draw.TextFit(vg, textX, cy + 38, step.title or "", topW, 14.5, C.gold, "l", "m", "serif", "bold")

            local lines = wrapBodyLines(vg, step.body or "", cw - 78)
            for li = 1, #lines do
                Draw.TextFit(vg, textX, cy + 57 + (li - 1) * 15, lines[li], cw - 78, 11.5, C.paper, "l", "m", "sans", "normal")
            end
        end,
    }

    local doneHero = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 104,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local cx, cy = cw * 0.5, ch * 0.5
            if nvgRadialGradient then
                local gp = nvgRadialGradient(vg, cx, cy, 8, 52, nvgRGBA(242, 198, 108, 108), nvgRGBA(242, 198, 108, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, cx, cy, 52)
                nvgFillPaint(vg, gp)
                nvgFill(vg)
            end
            Draw.ImageBox(vg, "Textures/Cabinet/jade_buckle.png", cx, cy, 88, 88, 0, 1.0)
        end,
    }
    doneOkBtn = Kit.Btn {
        text = "开始经营",
        variant = "gold",
        width = 200,
        height = 44,
        alignSelf = "center",
        fontSize = 14,
        onClick = function()
            Audio.Play("stamp")
            if doneMask then doneMask:SetVisible(false) end
        end,
    }
    doneMask = UI.Panel {
        id = "tutorialDoneMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 150 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 185,
        pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%",
                maxWidth = 390,
                padding = 20,
                gap = 10,
                children = {
                    doneHero,
                    UI.Label {
                        text = "出师大吉",
                        fontSize = 18,
                        fontFamily = "serif",
                        fontWeight = "bold",
                        fontColor = C.gold,
                        alignSelf = "center",
                        whiteSpace = "nowrap",
                    },
                    UI.Label {
                        text = "已完成采矿、开石与交单全流程",
                        width = "100%",
                        minHeight = 22,
                        fontSize = 12.5,
                        fontColor = C.paper,
                        whiteSpace = "normal",
                        textAlign = "center",
                    },
                    doneOkBtn,
                },
            },
        },
    }

    overlayRoot = UI.Panel {
        id = "tutorialOverlayRoot",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        zIndex = 180,
        pointerEvents = "box-none",
        children = {
            overlayCanvas,
            skipWrap,
            doneMask,
        },
    }
    return overlayRoot
end

function M.Update(dt)
    animT = animT + (dt or 0)
    local st = Store.state
    if st and st._tutorialJustCompleted == true then
        if isCelebrateBusy() then
            activeStep = nil
            syncSkipButton(false)
            return
        end
        st._tutorialJustCompleted = nil
        activeStep = nil
        syncSkipButton(false)
        if App.curName == "market" and App.cur then
            local mqa = safeQa(App.cur)
            if mqa and mqa.activeOrdersMask then mqa.activeOrdersMask:SetVisible(false) end
        end
        if not qaMuted and doneMask then
            Audio.Play("sparkle")
            doneMask:SetVisible(true)
        end
        return
    end
    local w, h = CanvasMetrics.Width(), CanvasMetrics.Height()
    local absX, absY = CanvasMetrics.OffsetX(), 0
    if overlayCanvas and overlayCanvas.GetAbsoluteLayout then
        local ok, l = pcall(function() return overlayCanvas:GetAbsoluteLayout() end)
        if ok and l and (l.w or 0) > 2 then
            w, h, absX, absY = l.w, l.h, l.x or 0, l.y or 0
        end
    end
    local step = resolveStep(w, h, absX, absY)
    activeStep = step
    if step and step.rect then
        local cx, cy, cw = computeCardGeom(w, h, step)
        syncSkipButton(true, floor(cx + cw - 86), floor(cy + 10))
    else
        syncSkipButton(false)
    end
end

function M.SetQaMuted(v)
    qaMuted = (v == true)
    if qaMuted then
        activeStep = nil
        syncSkipButton(false)
        if doneMask then doneMask:SetVisible(false) end
    end
end

function M.ResetRuntime()
    activeStep = nil
    syncSkipButton(false)
    if doneMask then doneMask:SetVisible(false) end
end

function M.ResolveForQa()
    local w, h = CanvasMetrics.Width(), CanvasMetrics.Height()
    local absX, absY = CanvasMetrics.OffsetX(), 0
    if overlayCanvas and overlayCanvas.GetAbsoluteLayout then
        local ok, l = pcall(function() return overlayCanvas:GetAbsoluteLayout() end)
        if ok and l and (l.w or 0) > 2 then
            w, h, absX, absY = l.w, l.h, l.x or 0, l.y or 0
        end
    end
    return resolveStep(w, h, absX, absY)
end

function M._GetQa()
    return {
        overlayRoot = overlayRoot,
        skipWrap = skipWrap,
        skipBtn = skipBtn,
        doneMask = doneMask,
        doneOkBtn = doneOkBtn,
        activeStep = activeStep,
        resolve = M.ResolveForQa,
        setQaMuted = M.SetQaMuted,
    }
end

return M
