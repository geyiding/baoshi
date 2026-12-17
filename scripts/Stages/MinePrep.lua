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

---@type table|nil
local S = nil
---@type table|nil
local page, viewBagWrap, viewBagBtn, startBtnWrap, startBtn

local function buildToolCards(st)
    local lampLv = floor(Config.UpgradeLevel(st, "headlamp"))
    local licLv = floor(Config.UpgradeLevel(st, "license"))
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
            name = "老坑矿证",
            badge = string.format("Lv.%d/4", licLv),
            icon = "Textures/Mine/gear_license.png",
            msg = licLv > 0 and string.format("矿证加成：体力+%d", licLv * 4) or "矿证进阶后续开放",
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
    UI.Layout()
end

local function drawSectionBanner(vg, cx, y, label)
    local pw, ph = 112, 24
    local px = floor(cx - pw * 0.5)
    local py = floor(y - ph * 0.5)
    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", px, py, pw, ph, CARD_SLICE, 0.98)
    Draw.TextFit(vg, cx, y + 0.5, label, pw - 18, 12, C.gold, "c", "m", "serif", "normal")
end

local function startDive()
    if not S then return end
    Audio.Play("lantern_on", 0.80)
    App.Goto("mine", { districtId = "local_pit" })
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
            Draw.TextFit(vg, w * 0.5, ly.hdrY + 12, "矿口整备", w - 40, 21, C.gold, "c", "m", "serif", "bold", 1.2)
            local depthSub = string.format("深岩老坑 · 已掘 %.1f米 · 第%d段", S.totalDepthM or 0, (S.seam or 0) + 1)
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
            local statusTxt = (licLv >= 3) and "指路就绪" or (licLv > 0 and string.format("矿证+%d", licLv * 4) or "状态饱满")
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
                S.toolRects[i] = { x = sx, y = sy0, w = ly.slotSz, h = ly.slotSz + 22, msg = tool.msg }
                Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", sx, sy0, ly.slotSz, ly.slotSz, CARD_SLICE, 0.98)
                Draw.ImageBox(vg, tool.icon, sx + ly.slotSz * 0.5, sy0 + ly.slotSz * 0.52, ly.slotSz * 0.78, ly.slotSz * 0.78, 0, 1.0)

                local bW, bH = 48, 17
                local bx, by = floor(sx + (ly.slotSz - bW) * 0.5), sy0 - 7
                Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", bx, by, bW, bH, GOLD_PILL_SLICE, 0.98)
                Draw.TextFit(vg, bx + bW * 0.5, by + bH * 0.5, tool.badge, bW - 8, 10, C.paper, "c", "m", "sans", "normal")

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
        end,
        onUp = function(x, y)
            if not S then return end
            for _, rc in ipairs(S.toolRects or {}) do
                if x >= rc.x and x <= rc.x + rc.w and y >= rc.y and y <= rc.y + rc.h then
                    Audio.Play("click", 0.65)
                    Kit.ShowToast(rc.msg)
                    return
                end
            end
        end,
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
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Store.DepositHaulToWarehouse()
    local sh = Store.EnsureMineShaft()
    MinePreload.SetDistrict("local_pit")
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.022, 0.016, 0.014)
    local totalM = (sh and sh.totalM) or 0
    local seam = (sh and sh.seam) or 0
    S = {
        returnStage = data.returnStage or "home",
        returnData = data.returnData or {},
        totalDepthM = totalM,
        seam = seam,
        toolRects = {},
        lastW = 0,
        lastH = 0,
        ly = nil,
    }
    if startBtn then
        startBtn:SetText((totalM >= 0.3) and "继续下矿" or "开始下矿")
    end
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
    S = nil
end

function M._GetQa()
    return {
        S = function() return S end,
        viewBagBtn = viewBagBtn,
        startBtn = startBtn,
        tapTool = function(idx)
            local rc = S and S.toolRects and S.toolRects[idx]
            if rc then
                Audio.Play("click", 0.65)
                Kit.ShowToast(rc.msg)
            end
        end,
    }
end

return M
