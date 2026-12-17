-- 坊市精炼金铺：未知纯度矿石3D验纯提炼（投入坩埚 -> 火炼去渣 -> 成色揭晓 -> 积砂成锭）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local Task = require("Core/Task")
local Gfx = require("Core/Gfx")
local Fx = require("Core/Fx")
local Bench = require("Stages/Bench")
local Pack = require("Core/Pack")
local MetalData = require("Data/MetalData")
local ForgeProps = require("Metal/ForgeProps")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, ceil, sin = math.floor, math.max, math.min, math.ceil, math.sin

---@type table|nil
local S = nil
---@type table|nil
local page, selectDock, countLbl, pageLbl, prevBtn, nextBtn, detailLbl, clueLbl, sellBtn, refineBtn, smeltBanner
local resultMask, resTitleLbl, resYieldLbl, goForgeBtn, guideMask

local function strokeRectSegs(vg, x, y, w, h, col, sw)
    nvgBeginPath(vg)
    nvgMoveTo(vg, x, y)
    nvgLineTo(vg, x + w, y)
    nvgLineTo(vg, x + w, y + h)
    nvgLineTo(vg, x, y + h)
    nvgClosePath(vg)
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, sw)
    nvgStroke(vg)
end

local function pageItems()
    local list = (Store.state and Store.state.rawOres) or {}
    local total = #list
    local totalPages = max(1, ceil(total / 4))
    S.page = max(1, min(totalPages, S.page or 1))
    local startIdx = (S.page - 1) * 4
    return list, total, totalPages, startIdx
end

local function selectedOre()
    if not S then return nil end
    local list = (Store.state and Store.state.rawOres) or {}
    if #list == 0 then
        S.selIdx = 0
        return nil
    end
    S.selIdx = max(1, min(#list, S.selIdx or 1))
    return list[S.selIdx]
end

local function syncRigToSelection()
    if not S or not S.rig then return end
    if S.phase ~= "select" then return end
    local sel = selectedOre()
    if sel then
        S.rig:SetMetal(sel.oreType)
        S.rig:SetOrePreview(true, sel.oreType, sel.shapeId)
        S.rig:SetSlag(0.0)
        S.rig:SetIngotVisible(false, 1.0, 1)
        S.rig:SetHeat(0.28)
    else
        S.rig:SetMetal("gold")
        S.rig:SetOrePreview(false)
        S.rig:SetSlag(0.0)
        S.rig:SetIngotVisible(false, 1.0, 1)
        S.rig:SetHeat(0.20)
    end
end

local function refreshUI()
    if not S or not page then return end
    local list, total, totalPages = pageItems()
    local isSelect = (S.phase == "select")
    if selectDock then selectDock:SetVisible(isSelect) end
    if smeltBanner then smeltBanner:SetVisible(S.phase == "smelting") end
    if resultMask then resultMask:SetVisible(S.phase == "result") end

    if countLbl then
        countLbl:SetText(total > 0 and string.format("待炼 %d 块", total) or "暂无矿料")
    end
    if pageLbl then
        pageLbl:SetText(string.format("%d/%d", S.page, totalPages))
    end
    if prevBtn then prevBtn:SetDisabled(S.page <= 1) end
    if nextBtn then nextBtn:SetDisabled(S.page >= totalPages) end

    local sel = selectedOre()
    if sel then
        Pack.InitRoughShape(sel)
        local cells = Pack.CellCount(sel.shapeId)
        local kindWord = (sel.oreType == "silver") and "银" or "金"
        local sizeWord = (sel.shapeId == "s2x2") and ("厚" .. kindWord) or ("碎" .. kindWord)
        if detailLbl then
            detailLbl:SetText(string.format("%s · %s · %d格", Pack.DisplayLabel(sel), sizeWord, floor(cells)))
        end
        if clueLbl then
            clueLbl:SetText(Pack.ClueLine(sel))
            clueLbl:SetStyle({ fontColor = C.gold })
        end
        local price = MetalData.OreSellPrice(sel)
        local fee = MetalData.RefineFee(sel)
        if sellBtn then
            sellBtn:SetText("直卖 " .. Kit.FmtMoney(price, "金"))
            sellBtn:SetDisabled(false)
        end
        if refineBtn then
            refineBtn:SetText("提纯 " .. Kit.FmtMoney(fee, "金"))
            refineBtn:SetDisabled((Store.state.money or 0) < fee)
        end
    else
        if detailLbl then detailLbl:SetText("暂无待提纯矿料") end
        if clueLbl then
            clueLbl:SetText("下矿挖取金银矿后再来")
            clueLbl:SetStyle({ fontColor = C.text2 })
        end
        if sellBtn then
            sellBtn:SetText("直卖")
            sellBtn:SetDisabled(true)
        end
        if refineBtn then
            refineBtn:SetText("去下矿")
            refineBtn:SetDisabled(false)
        end
    end

    if S.phase == "result" and S.result then
        local res = S.result
        if resTitleLbl then
            resTitleLbl:SetText(res.ingotsGained > 0 and "火炼成锭" or "火炼验纯")
        end
        if resYieldLbl then
            local dustLabel = (res.oreType == "silver") and "精银" or "精金"
            if res.ingotsGained > 0 then
                resYieldLbl:SetText(string.format("%s +%d · 炼成 +%d 锭", dustLabel, res.yieldPts, res.ingotsGained))
            else
                local need = max(1, (MetalData.DUST_PER_INGOT or 100) - (res.remDust or 0))
                resYieldLbl:SetText(string.format("%s +%d · 再积%d凝锭", dustLabel, res.yieldPts, need))
            end
        end
        if goForgeBtn then
            goForgeBtn:SetVisible((res.ingotsGained or 0) > 0)
        end
    end

    syncRigToSelection()
    Kit.RefreshChrome()
end

local function dismissResult()
    if not S then return end
    S.phase = "select"
    S.result = nil
    selectedOre()
    refreshUI()
end

local function dismissGuide()
    if Store and Store.state then
        Store.state.seenRefineryGuide = true
        Store.MarkDirty()
    end
    if guideMask then guideMask:SetVisible(false) end
end

local function doDirectSell()
    if not S or S.phase ~= "select" then return end
    local sel = selectedOre()
    if not sel then return end
    local price = MetalData.OreSellPrice(sel)
    local removed = Store.RemoveRawOre(sel.id)
    if not removed then return end
    Economy.AddMoney(price, "直卖原矿")
    Store.Flush()
    Audio.Play("coin", 0.9)
    Kit.ShowToast("售出矿石 +" .. Kit.FmtMoney(price, "金"))
    refreshUI()
end

local function doStartRefine()
    if not S or S.phase ~= "select" then return end
    local sel = selectedOre()
    if not sel then
        App.Goto("mine_prep", { returnStage = "refinery" })
        return
    end
    local fee = MetalData.RefineFee(sel)
    if not Economy.SpendMoney(fee, "矿石提纯") then
        Kit.ShowToast("金币不足", true)
        return
    end
    local ore = Store.RemoveRawOre(sel.id)
    if not ore then return end

    local yieldPts = MetalData.RefineYieldPts(ore)
    local tierInfo = MetalData.OrePurityTier(ore.purity)
    local ingotsGained, remDust = Store.AddDust(ore.oreType, yieldPts)
    Store.Flush()

    S.phase = "smelting"
    S.scramblePct = 48
    S.result = {
        ore = ore,
        oreType = ore.oreType,
        veinName = ore.veinName or Pack.DisplayLabel(ore),
        purity = tonumber(ore.purity) or 0.5,
        tierInfo = tierInfo,
        yieldPts = yieldPts,
        ingotsGained = ingotsGained,
        remDust = remDust,
    }
    if S.rig then
        S.rig:SetMetal(ore.oreType)
        S.rig:SetOrePreview(true, ore.oreType, ore.shapeId)
        S.rig:SetIngotVisible(false, 1.0, 1)
        S.rig:SetSlag(0.0)
        S.rig:SetHeat(0.35)
    end
    Audio.Play("furnace_pour", 0.85)
    refreshUI()

    Task.Run("refinery", function()
        Task.Tween(0.26, function(k)
            if not S or not S.rig then return end
            S.rig:SetDropProgress(k)
            S.rig:SetHeat(0.35 + 0.30 * k)
        end)
        if not S then return end

        local slagEnd = max(0.06, 1.0 - (ore.purity or 0.5) * 0.92)
        Task.Tween(0.98, function(k)
            if not S or not S.rig then return end
            S.rig:SetHeat(0.65 + 0.35 * k)
            S.rig:SetSlag(slagEnd * min(1.0, k * 1.4))
            S.scramblePct = 18 + floor((sin(k * 26.0) * 0.5 + 0.5) * 78)
            if S.sparks and math.random() < 0.65 then
                S.sparks:Emit(Vector3(-0.34, 0.24, 0), 2, { speed = 2.4, up = 1.8, life = 0.55 })
            end
        end)
        if not S then return end

        Task.Sleep(0.12)
        if not S then return end

        local isHigh = tierInfo.tier >= 3
        Audio.Play(isHigh and "reveal" or "sparkle", 0.95)
        if ingotsGained > 0 then Audio.Play("coin", 0.9) end
        if S.sparks then
            S.sparks:Emit(Vector3(isHigh and 0.88 or -0.34, -0.35, -0.1), isHigh and 28 or 14, { speed = 3.0, up = 1.4, life = 0.75 })
        end
        if S.rig then
            S.rig:SetHeat(0.45)
            if ingotsGained > 0 then
                S.rig:SetIngotVisible(true, 1.0, min(3, ingotsGained))
            end
        end
        S.phase = "result"
        refreshUI()
    end)
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "匠街",
        onBack = function()
            if S and S.phase == "smelting" then return end
            App.Goto("market_hub", { view = "district_craft" })
        end,
    }

    local helpBtn = Kit.Btn {
        text = "?",
        variant = "secondary",
        width = 30,
        height = 30,
        paddingHorizontal = 2,
        fontSize = 13,
        onClick = function()
            if S and S.phase == "smelting" then return end
            if guideMask then guideMask:SetVisible(true) end
        end,
    }
    local helpWrap = UI.Panel {
        position = "absolute",
        right = 12,
        top = 67,
        width = 30,
        height = 30,
        pointerEvents = "auto",
        children = { helpBtn },
    }

    -- 1. 底部选矿与提纯控制台（4 纯图矿槽 · 0 格内文字 · 定高两行线索）
    countLbl = UI.Label { text = "待炼 0 块", fontSize = 12, height = 20, fontColor = C.gold, fontWeight = "bold", whiteSpace = "nowrap" }
    prevBtn = Kit.Btn {
        text = "上页", variant = "secondary", width = 56, height = 26, fontSize = 11, paddingHorizontal = 2,
        onClick = function()
            if not S then return end
            S.page = max(1, (S.page or 1) - 1)
            S.selIdx = (S.page - 1) * 4 + 1
            refreshUI()
        end,
    }
    pageLbl = UI.Label { text = "1/1", fontSize = 11.5, height = 19, fontColor = C.text2, whiteSpace = "nowrap" }
    nextBtn = Kit.Btn {
        text = "下页", variant = "secondary", width = 56, height = 26, fontSize = 11, paddingHorizontal = 2,
        onClick = function()
            if not S then return end
            local _, _, tp = pageItems()
            S.page = min(tp, (S.page or 1) + 1)
            S.selIdx = (S.page - 1) * 4 + 1
            refreshUI()
        end,
    }

    local slotRects = {}
    local slotCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 74,
        pointerEvents = "auto",
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local list, _, _, startIdx = pageItems()
            local gap = 8
            local cs = min(floor((w - gap * 3) / 4), h - 2)
            local totalW = cs * 4 + gap * 3
            local x0 = floor((w - totalW) * 0.5)
            local y0 = floor((h - cs) * 0.5)
            slotRects = { x0 = x0, y0 = y0, cs = cs, gap = gap }

            for slot = 0, 3 do
                local idx = startIdx + slot + 1
                local ore = list[idx]
                local sx = x0 + slot * (cs + gap)
                local sy = y0
                local isSel = (ore ~= nil and idx == S.selIdx)

                Draw.RoundRect(vg, sx, sy, cs, cs, 2, nvgRGBA(16, 22, 20, 232))
                if ore then
                    Pack.InitRoughShape(ore)
                    local imgSz = (ore.shapeId == "s2x2") and (cs * 0.84) or (cs * 0.62)
                    Draw.ImageBox(vg, ore.sprite, sx + cs * 0.5, sy + cs * 0.5, imgSz, imgSz, 0, 1.0)

                    -- 纯几何占格角标（0 文字，直观区分 1 格碎矿与 4 格厚矿）
                    local pipCol = (ore.oreType == "silver") and nvgRGBA(196, 214, 236, 230) or nvgRGBA(242, 198, 86, 235)
                    if ore.shapeId == "s2x2" then
                        local px, py, u = sx + cs - 14, sy + cs - 14, 5
                        for dx = 0, 1 do
                            for dy = 0, 1 do
                                nvgBeginPath(vg)
                                nvgRect(vg, px + dx * (u + 1), py + dy * (u + 1), u, u)
                                nvgFillColor(vg, pipCol)
                                nvgFill(vg)
                            end
                        end
                    else
                        nvgBeginPath(vg)
                        nvgRect(vg, sx + cs - 10, sy + cs - 10, 6, 6)
                        nvgFillColor(vg, pipCol)
                        nvgFill(vg)
                    end
                end
                local borderCol = isSel and nvgRGBA(223, 193, 134, 245) or nvgRGBA(223, 193, 134, 68)
                strokeRectSegs(vg, sx + 0.5, sy + 0.5, cs - 1, cs - 1, borderCol, isSel and 1.8 or 1.0)
            end
        end,
        onUp = function(x, y)
            if not S or S.phase ~= "select" or not slotRects.cs then return end
            local cs, gap = slotRects.cs, slotRects.gap
            if y < slotRects.y0 or y > slotRects.y0 + cs then return end
            for slot = 0, 3 do
                local sx = slotRects.x0 + slot * (cs + gap)
                if x >= sx and x <= sx + cs then
                    local list, _, _, startIdx = pageItems()
                    local idx = startIdx + slot + 1
                    if list[idx] then
                        S.selIdx = idx
                        Audio.Play("click", 0.6)
                        refreshUI()
                    end
                    return
                end
            end
        end,
    }

    detailLbl = UI.Label {
        text = "暂无待提纯矿料",
        fontSize = 13,
        height = 22,
        fontFamily = Theme.Family("暂无待提纯矿料", "serif"),
        fontWeight = "bold",
        fontColor = C.paper,
        whiteSpace = "nowrap",
    }
    clueLbl = UI.Label {
        text = "下矿挖取金银矿后再来",
        fontSize = 11,
        height = 19,
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }

    sellBtn = Kit.Btn {
        text = "直卖",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 40,
        fontSize = 12.5,
        onClick = doDirectSell,
    }
    refineBtn = Kit.Btn {
        text = "提纯",
        variant = "gold",
        flexGrow = 1.25,
        flexBasis = 0,
        height = 40,
        fontSize = 13,
        onClick = doStartRefine,
    }

    selectDock = Kit.SkinPanel {
        skin = "dock",
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 12,
        padding = 10,
        gap = 6,
        pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "100%", height = 28, flexDirection = "row", justifyContent = "space-between", alignItems = "center",
                children = {
                    countLbl,
                    UI.Panel { flexDirection = "row", alignItems = "center", gap = 6, children = { prevBtn, pageLbl, nextBtn } },
                },
            },
            slotCanvas,
            UI.Panel {
                width = "100%", height = 42, overflow = "hidden", justifyContent = "center", gap = 1,
                children = { detailLbl, clueLbl },
            },
            UI.Panel {
                width = "100%", height = 40, flexDirection = "row", gap = 8,
                children = { sellBtn, refineBtn },
            },
        },
    }

    -- 2. 火炼动画底部提示牌
    smeltBanner = Kit.SkinPanel {
        skin = "dock",
        position = "absolute",
        left = 24,
        right = 24,
        bottom = 26,
        height = 56,
        paddingHorizontal = 12,
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        children = {
            UI.Label {
                text = "烈火熔炼中 · 正在分离矿渣…",
                fontSize = 13.5,
                height = 22,
                fontFamily = "serif",
                fontWeight = "bold",
                fontColor = C.gold,
                whiteSpace = "nowrap",
            },
        },
    }

    -- 3. 验纯揭晓居中结算弹窗（无框大主图 + 大号纯度 + 精金/银砂进度条）
    resTitleLbl = UI.Label {
        text = "火炼验纯",
        fontSize = 17,
        height = 25,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        alignSelf = "center",
        whiteSpace = "nowrap",
    }
    resYieldLbl = UI.Label {
        text = "精金 +60",
        fontSize = 13,
        height = 22,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.paper,
        alignSelf = "center",
        whiteSpace = "nowrap",
    }
    goForgeBtn = Kit.Btn {
        text = "去锻造",
        variant = "secondary",
        width = 104,
        height = 40,
        fontSize = 13,
        visible = false,
        onClick = function()
            dismissResult()
            App.Goto("forge", { tab = "craft" })
        end,
    }
    local resCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 114,
        pointerEvents = "none",
        onDraw = function(vg, _, _, w, h)
            local res = S and S.result
            if not res then return end
            local isSilver = (res.oreType == "silver")
            local iconPath = (res.ingotsGained or 0) > 0
                and (isSilver and "Textures/Metal/ingot_silver.png" or "Textures/Metal/ingot_gold.png")
                or (isSilver and "Textures/Metal/ore_silver.png" or "Textures/Metal/ore_gold.png")
            Draw.ImageBox(vg, iconPath, 54, 42, 76, 76, 0, 1.0)

            local pct = floor((res.purity or 0.5) * 100 + 0.5)
            local tierInfo = res.tierInfo or MetalData.OrePurityTier(res.purity)
            local pctCol = tierInfo.tier >= 4 and { 255, 224, 128, 255 }
                or (tierInfo.tier >= 3 and C.gold
                or (tierInfo.tier >= 2 and C.paper or C.text2))
            Draw.Text(vg, 106, 26, string.format("%d%%", pct), 28, pctCol, "l", "m", "serif", "bold")
            Draw.Text(vg, 106, 54, string.format("%s · %s", res.veinName or "", tierInfo.name or ""), 12.5, C.text2, "l", "m", "serif", "bold")

            -- 红金印章方框（r=2 防圆角纯黑触发门禁）
            local sealCol = tierInfo.tier >= 3 and C.cinnabar or { 112, 92, 62, 255 }
            Draw.RoundRect(vg, w - 42, 14, 30, 30, 2, Theme.Nvg(sealCol, 225), nvgRGBA(246, 224, 168, 220), 1.0)
            Draw.Text(vg, w - 27, 29, tierInfo.seal or "常", 14, C.paper, "c", "m", "serif", "bold")

            -- 精金 / 精银凝锭进度条
            local per = MetalData.DUST_PER_INGOT or 100
            local rem = max(0, min(per, floor(res.remDust or 0)))
            local barX, barY, barW, barH = 14, 88, w - 28, 12
            nvgBeginPath(vg)
            nvgRoundedRect(vg, barX, barY, barW, barH, 6)
            nvgFillColor(vg, nvgRGBA(12, 18, 16, 232))
            nvgFill(vg)
            if rem > 0 then
                nvgBeginPath(vg)
                nvgRoundedRect(vg, barX + 1, barY + 1, max(6, (barW - 2) * (rem / per)), barH - 2, 5)
                nvgFillColor(vg, isSilver and nvgRGBA(206, 222, 240, 240) or nvgRGBA(246, 198, 74, 245))
                nvgFill(vg)
            end
            Draw.Text(vg, barX, barY - 11, isSilver and "精银蓄砂" or "精金蓄砂", 10.5, C.text2, "l", "m", "sans", "bold")
            Draw.Text(vg, barX + barW, barY - 11, string.format("%d / %d", rem, per), 10.5, C.gold, "r", "m", "sans", "bold")
        end,
    }

    resultMask = UI.Panel {
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = { 6, 8, 7, 158 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "88%",
                maxWidth = 380,
                padding = 16,
                gap = 10,
                children = {
                    resTitleLbl,
                    resCanvas,
                    resYieldLbl,
                    UI.Panel {
                        width = "100%", height = 40, flexDirection = "row", gap = 8,
                        children = {
                            Kit.Btn { text = "收下", variant = "gold", flexGrow = 1, flexBasis = 0, height = 40, fontSize = 13.5, onClick = dismissResult },
                            goForgeBtn,
                        },
                    },
                },
            },
        },
    }

    -- 4. 精炼法则弹窗（首次自动展示，点 ? 可回看）
    guideMask = UI.Panel {
        position = "absolute",
        left = 0, top = 0, right = 0, bottom = 0,
        backgroundColor = { 6, 8, 7, 158 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "88%",
                maxWidth = 380,
                padding = 16,
                gap = 10,
                children = {
                    UI.Label {
                        text = "精炼法则", fontSize = 17, height = 25,
                        fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center", whiteSpace = "nowrap",
                    },
                    Kit.Canvas {
                        position = "relative", width = "100%", height = 84, pointerEvents = "none",
                        onDraw = function(vg, _, _, w, _)
                            Draw.ImageBox(vg, "Textures/Metal/forge_crucible.png", w * 0.5, 42, 74, 74, 0, 1.0)
                        end,
                    },
                    UI.Label { text = "1. 原矿成色隐藏，火炼方知纯度", fontSize = 12, height = 20, fontColor = C.paper, whiteSpace = "nowrap" },
                    UI.Label { text = "2. 深脉厚矿期望高，线索仅供参详", fontSize = 12, height = 20, fontColor = C.paper, whiteSpace = "nowrap" },
                    UI.Label { text = "3. 满100精金银凝1锭，也可直卖", fontSize = 12, height = 20, fontColor = C.paper, whiteSpace = "nowrap" },
                    Kit.Btn { text = "知道了", variant = "gold", width = "100%", height = 40, fontSize = 13.5, onClick = dismissGuide },
                },
            },
        },
    }

    -- 5. 背景与顶部状态铭牌
    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, _)
            if not S then return end
            local pw = min(w - 96, 270)
            local px = floor((w - pw) * 0.5)
            Draw.PlaqueBox(vg, px, 56, pw, 52, 8)
            Draw.TextFit(vg, w * 0.5, 73, "精炼金铺 · 火炼验纯", pw - 16, 13.5, C.gold, "c", "m", "serif", "bold")
            Draw.TextFit(
                vg, w * 0.5, 95,
                string.format("金砂 %d/100 · 银砂 %d/100 | 金%d 银%d",
                    Store.DustCount("gold"), Store.DustCount("silver"),
                    Store.IngotCount("gold"), Store.IngotCount("silver")),
                pw - 16, 10.5, C.text2, "c", "m", "sans", "bold"
            )
        end,
        onDown = function(x, y)
            if not S or S.phase ~= "select" then return end
            S.drag = { x = x, y = y }
            if S.turn then S.turn:Start() end
        end,
        onMove = function(x, y)
            if not S or not S.drag or S.phase ~= "select" then return end
            local dx, dy = x - S.drag.x, y - S.drag.y
            S.drag.x, S.drag.y = x, y
            if S.turn then S.turn:Move(dx, dy) end
        end,
        onUp = function()
            if S then S.drag = nil end
            if S and S.turn then S.turn:End() end
        end,
    }

    page = UI.Panel {
        id = "refineryPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = { canvas, topbar, helpWrap, selectDock, smeltBanner, resultMask, guideMask },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Store.DepositHaulToWarehouse()
    Gfx.SetBgColor(0.024, 0.018, 0.015)
    Gfx.Set3DActive(true)
    Gfx.SetBloom(0.45, 1.15, 3.6)

    local root = Gfx.scene:CreateChild("RefineryRoot")
    local bench = Bench.Setup(root, {
        bg = { 0.024, 0.018, 0.015 },
        cam = { 0, 1.65, -7.4 },
        look = { 0.06, -0.38, 0 },
        fov = 38,
        floor = "wood",
        floorY = -0.82,
        shadowR = 1.6,
    })
    local holder = root:CreateChild("RefineryTurn")
    local turn = Bench.Turn.new(holder, { mode = "turntable", yaw = -14, pitch = -10, auto = 0 })
    local rig = ForgeProps.CreateRefineryRig(holder, "gold")
    local sparks = Fx.Puffs.new(root, { max = 64, size = 0.11, color = { 1.0, 0.78, 0.28 }, additive = true, opacity = 0.96, drag = 1.8, gravity = 1.4 })

    S = {
        root = root,
        bench = bench,
        holder = holder,
        turn = turn,
        rig = rig,
        sparks = sparks,
        phase = "select",
        page = 1,
        selIdx = 1,
        time = 0,
        result = nil,
        scramblePct = 48,
    }
    if guideMask then
        guideMask:SetVisible(not Store.state.seenRefineryGuide and not data.skipGuide)
    end
    refreshUI()
end

function M.Update(dt)
    if not S then return end
    S.time = (S.time or 0) + dt
    if S.rig and S.rig.UpdateAnim then
        S.rig:UpdateAnim(S.time)
    end
    if S.turn and S.phase == "select" and (not guideMask or not guideMask:IsVisible()) then
        S.turn:Update(dt)
    end
    if S.sparks then
        S.sparks:Update(dt)
    end
end

function M.Exit()
    Task.Cancel("refinery")
    Gfx.SetBloom(0.42, 1.25, 3.8)
    if S then
        if S.rig then S.rig:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M.GetState()
    return S
end

function M.StartRefine()
    doStartRefine()
end

function M.DirectSell()
    doDirectSell()
end

function M.DismissResult()
    dismissResult()
end

function M.DismissGuide()
    dismissGuide()
end

return M
