-- 工作室大厅主页（纯 2D 空间导航）：展柜 / 工坊 / 接待桌 + 真实图标底部导航栏（下矿 · 市场 · 图鉴 · 设置）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Modals = require("Gui/Modals")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Config = require("Config")
local UpdateNotes = require("Core/UpdateNotes")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt

local DOCK_H = 74
local DOCK_SLICE = { dstL = 43, dstR = 43, dstT = 22, dstB = 10, srcL = 86, srcR = 86, srcT = 36, srcB = 16 }

local NAV_ITEMS = {
    { key = "mine",     label = "下矿", icon = "Textures/UI/nav_mine.png",     featured = true },
    { key = "market",   label = "市场", icon = "Textures/UI/nav_market.png",   dot = "auction" },
    { key = "codex",    label = "图鉴", icon = "Textures/UI/nav_codex.png" },
    { key = "settings", label = "设置", icon = "Textures/UI/nav_settings.png", dot = "settings" },
}

---@type table|nil
local S = nil
---@type table|nil
local page, shopTitleLbl, nameMask, nameInput

local function triggerNav(key)
    Audio.Play("nav_tab", 0.75)
    if key == "mine" then
        App.Goto("mine_prep", { returnStage = "home" })
    elseif key == "market" then
        App.Goto("market_hub", {})
    elseif key == "codex" then
        App.Goto("codex", {})
    elseif key == "settings" then
        Modals.OpenSettings()
    end
end

local function clampPlaqueX(cx, pw, sw)
    return floor(max(12, min(sw - pw - 12, cx - pw * 0.5)))
end

function M.Build()
    local topbar = Kit.Topbar {
        titleText = Store.ShopName() .. "珠宝",
        titleId = "homeShopTitle",
        hideSettings = true,
    }
    shopTitleLbl = UI.FindById("homeShopTitle")

    -- 初次开张起号弹窗
    nameInput = UI.TextField {
        width = "100%", height = 40, placeholder = "拾光（最多4字）",
        fontSize = 14, textColor = C.paper,
        backgroundColor = { 16, 12, 10, 240 }, borderColor = C.line2, borderWidth = 1, borderRadius = 8,
    }
    nameMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 185 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 390, padding = 20, gap = 12,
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
            local ox, oy, dw, dh = Draw.ImageCover(vg, "Textures/Scenes/studio_home_bg.png", 0, 0, w, h, 0.5)

            -- 顶部柔暗渐变，保证顶栏与段位可读
            local topGrad = nvgLinearGradient(vg, 0, 0, 0, 110, nvgRGBA(8, 6, 5, 200), nvgRGBA(8, 6, 5, 0))
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, 110)
            nvgFillPaint(vg, topGrad)
            nvgFill(vg)

            local rank = Economy.GetRank(Store.state.fame)
            Draw.TextFit(vg, w * 0.5, 62, string.format("第 %d 天 · %s", Store.state.day or 1, rank.name), w - 32, 12.5, C.gold, "c", "m", "serif", "bold", 0.5)

            local cap = Config.CabinetCapacity(Store.state)
            local cabCnt = Store.CabinetCount()
            local vaultCnt = Store.VaultCount()
            local haulCnt = #(Store.state.warehouse or {})
            local needMarketDot = Economy.HasDeliverableOrder() or Economy.IsAuctionDay() or Economy.IsCatalogDay()

            local pw, ph = 116, 44

            -- 1. 左侧落地展柜
            local tx1, ty1 = ox + dw * 0.16, oy + dh * 0.44
            local px1 = clampPlaqueX(ox + dw * 0.25, pw, w)
            local py1 = floor(max(86, oy + dh * 0.20))
            local cabSub = vaultCnt > 0 and string.format("展%d/%d · 库%d", cabCnt, cap, vaultCnt) or string.format("陈列 %d/%d", cabCnt, cap)
            local r1 = Draw.CalloutPlaque(vg, {
                x = px1, y = py1, w = pw, h = ph,
                tx = tx1, ty = ty1,
                bx = px1 + pw * 0.5, by = ty1 - 18,
                title = "珍宝展柜",
                sub = cabSub,
                showDot = false,
            })

            -- 2. 右侧绿灯工坊
            local tx2, ty2 = ox + dw * 0.80, oy + dh * 0.555
            local px2 = clampPlaqueX(ox + dw * 0.77, pw, w)
            local py2 = floor(max(92, oy + dh * 0.31))
            local workSub = haulCnt > 0 and string.format("待开 %d 块", haulCnt) or "开石·研习"
            local r2 = Draw.CalloutPlaque(vg, {
                x = px2, y = py2, w = pw, h = ph,
                tx = tx2, ty = ty2,
                bx = px2 + pw * 0.5, by = ty2 - 18,
                title = "匠心工坊",
                sub = workSub,
                showDot = haulCnt > 0,
                dotColor = C.jade,
            })

            -- 3. 前景红绒主桌（保留客户定制与拍卖入口）
            local tx3, ty3 = w * 0.50, oy + dh * 0.735
            local px3 = clampPlaqueX(w * 0.50, pw, w)
            local py3 = floor(min(h - DOCK_H - 12 - ph, oy + dh * 0.795))
            local deskSub = Economy.IsAuctionDay() and "夜市开拍中" or (Economy.IsCatalogDay() and "明日夜市图录" or "定制·议价")
            local r3 = Draw.CalloutPlaque(vg, {
                x = px3, y = py3, w = pw, h = ph,
                tx = tx3, ty = ty3,
                title = "接待客人",
                sub = deskSub,
                showDot = needMarketDot,
            })

            S.hotspots = {
                { stage = "cabinet",  x = r1.x, y = r1.y, w = r1.w, h = r1.h },
                { stage = "cabinet",  x = max(0, ox), y = oy + dh * 0.27, w = max(w * 0.34, dw * 0.30), h = dh * 0.40 },
                { stage = "workshop", x = r2.x, y = r2.y, w = r2.w, h = r2.h },
                { stage = "workshop", x = min(w * 0.66, ox + dw * 0.66), y = oy + dh * 0.43, w = max(w * 0.34, dw * 0.34), h = dh * 0.25 },
                { stage = "market",   x = r3.x, y = r3.y, w = r3.w, h = r3.h },
                { stage = "market",   x = w * 0.16, y = oy + dh * 0.66, w = w * 0.68, h = dh * 0.12 },
            }
        end,
        onDown = function(x, y)
            if not S then return end
            S.tap = { x = x, y = y }
        end,
        onUp = function(x, y)
            if not S then return end
            local tp = S.tap
            S.tap = nil
            if not tp or sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end
            for _, hs in ipairs(S.hotspots or {}) do
                if x >= hs.x and x <= hs.x + hs.w and y >= hs.y and y <= hs.y + hs.h then
                    Audio.Play("click", 0.75)
                    if hs.stage == "market" then
                        App.Goto("market", { tab = 1 })
                    else
                        App.Goto(hs.stage, {})
                    end
                    return
                end
            end
        end,
    }

    -- 真正的底部图标导航栏：下矿 · 市场 · 图鉴 · 设置（包在 bottom=0 容器内，避免 Kit.Canvas 默认 top=0 贴顶）
    local dockCanvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.NineSlice(vg, "Textures/UI/nav_bar_dock.png", 0, 0, w, h, DOCK_SLICE, 1.0)

            local segW = w / #NAV_ITEMS
            local aucDot = Economy.IsAuctionDay()
            local noteDot = UpdateNotes.HasUnread(Store.prefs)

            for i, it in ipairs(NAV_ITEMS) do
                local x0 = (i - 1) * segW
                local cx = x0 + segW * 0.5
                local pressed = (S.navPress == i)

                if it.featured or pressed then
                    local ga = pressed and 96 or 44
                    if nvgRadialGradient then
                        local gp = nvgRadialGradient(vg, cx, h * 0.54, 4, segW * 0.54, nvgRGBA(242, 198, 108, ga), nvgRGBA(242, 198, 108, 0))
                        nvgBeginPath(vg)
                        nvgRect(vg, x0 + 2, 10, segW - 4, h - 12)
                        nvgFillPaint(vg, gp)
                        nvgFill(vg)
                    end
                end

                if i < #NAV_ITEMS then
                    local dx = floor(i * segW) + 0.5
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, dx, 18)
                    nvgLineTo(vg, dx, h - 10)
                    nvgStrokeColor(vg, nvgRGBA(218, 186, 122, 54))
                    nvgStrokeWidth(vg, 1.0)
                    nvgStroke(vg)
                end

                local icoSz = pressed and 37 or 34
                Draw.ImageBox(vg, it.icon, cx, 30, icoSz, icoSz, 0, 1.0)

                local showDot = (it.dot == "auction" and aucDot) or (it.dot == "settings" and noteDot)
                if showDot then
                    local dx, dy = cx + 17, 15
                    nvgBeginPath(vg)
                    nvgCircle(vg, dx, dy, 4.4)
                    nvgFillColor(vg, Theme.Nvg(C.danger, 255))
                    nvgFill(vg)
                    nvgStrokeColor(vg, nvgRGBA(24, 16, 14, 240))
                    nvgStrokeWidth(vg, 1.3)
                    nvgStroke(vg)
                end

                local lblCol = (it.featured or pressed) and C.gold or C.paper
                Draw.TextFit(vg, cx, 58, it.label, segW - 10, 12, lblCol, "c", "m", "serif", "normal")
            end
        end,
        onDown = function(x, y, w, h)
            if not S or x < 0 or x > w or y < 0 or y > h then return end
            local idx = max(1, min(#NAV_ITEMS, floor(x / max(1, w / #NAV_ITEMS)) + 1))
            S.navPress = idx
        end,
        onMove = function(x, y, w, h)
            if not S or not S.navPress then return end
            if y < -12 or y > h + 12 or x < 0 or x > w then
                S.navPress = nil
            else
                S.navPress = max(1, min(#NAV_ITEMS, floor(x / max(1, w / #NAV_ITEMS)) + 1))
            end
        end,
        onUp = function(x, y, w, h)
            if not S then return end
            local prev = S.navPress
            S.navPress = nil
            if not prev or y < -10 or y > h + 10 or x < 0 or x > w then return end
            local idx = max(1, min(#NAV_ITEMS, floor(x / max(1, w / #NAV_ITEMS)) + 1))
            local it = NAV_ITEMS[idx]
            if it then triggerNav(it.key) end
        end,
    }

    local dockBar = UI.Panel {
        id = "homeBottomDock",
        position = "absolute",
        left = 0,
        right = 0,
        bottom = 0,
        height = DOCK_H,
        zIndex = 20,
        pointerEvents = "box-none",
        children = { dockCanvas },
    }

    page = UI.Panel {
        id = "homePage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            dockBar,
            nameMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Economy.EnsureDaily()
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.024, 0.016, 0.014)
    S = { hotspots = {}, navPress = nil }
    if shopTitleLbl then shopTitleLbl:SetText(Store.ShopName() .. "珠宝") end
    Kit.RefreshChrome()

    local needName = (not data.qaBoot) and (not Store.state.shopName or Store.state.shopName == "")
    if nameMask then nameMask:SetVisible(needName) end
end

function M.Update(_)
end

function M.Exit()
    if nameMask then nameMask:SetVisible(false) end
    S = nil
end

function M._GetQa()
    return {
        navItems = NAV_ITEMS,
        clickNav = triggerNav,
        dockH = DOCK_H,
        hotspots = function() return S and S.hotspots or {} end,
    }
end

return M
