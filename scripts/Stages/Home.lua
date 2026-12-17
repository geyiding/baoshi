-- 工作室大厅主页（纯 2D 空间导航）：展柜 / 工坊 / 接待桌 + 底栏「下矿 · 经营 · 图鉴 · 设置」
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Modals = require("Gui/Modals")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Config = require("Config")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt

---@type table|nil
local S = nil
---@type table|nil
local page, shopTitleLbl, nameMask, nameInput, auctionDot, marketDot

local function refreshBadges()
    if auctionDot then
        auctionDot:SetVisible(Economy.IsAuctionDay())
    end
    if marketDot then
        marketDot:SetVisible(Economy.HasDeliverableOrder() or Economy.IsAuctionDay() or Economy.IsCatalogDay())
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

    -- 底部导航栏：严格按 下矿 -> 市场 -> 经营 -> 图鉴 -> 设置
    local mineBtn = Kit.Btn {
        text = "下矿",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12.5,
        onClick = function() App.Goto("mine", {}) end,
    }

    auctionDot = UI.Panel {
        width = 8, height = 8, borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute", right = 4, top = 4,
        visible = false, pointerEvents = "none",
    }
    local auctionBtn = Kit.Btn {
        text = "市场",
        variant = "jade",
        width = "100%",
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12.5,
        onClick = function() App.Goto("market_hub", {}) end,
    }
    local auctionWrap = UI.Panel {
        flexGrow = 1, flexBasis = 0, position = "relative", overflow = "visible",
        children = { auctionBtn, auctionDot },
    }

    marketDot = UI.Panel {
        width = 8, height = 8, borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute", right = 4, top = 4,
        visible = false, pointerEvents = "none",
    }
    local marketBtn = Kit.Btn {
        text = "经营",
        variant = "gold",
        width = "100%",
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12.5,
        onClick = function() App.Goto("market", { tab = 1 }) end,
    }
    local marketWrap = UI.Panel {
        flexGrow = 1, flexBasis = 0, position = "relative", overflow = "visible",
        children = { marketBtn, marketDot },
    }

    local codexBtn = Kit.Btn {
        text = "图鉴",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12.5,
        onClick = function() App.Goto("codex", {}) end,
    }

    local settingsDot = UI.Panel {
        width = 8, height = 8, borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute", right = 4, top = 4,
        visible = false, pointerEvents = "none",
    }
    Kit.RegisterRedDot(settingsDot)

    local settingsBtn = Kit.Btn {
        text = "设置",
        variant = "secondary",
        width = "100%",
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12.5,
        onClick = function() Modals.OpenSettings() end,
    }
    local settingsWrap = UI.Panel {
        flexGrow = 1, flexBasis = 0, position = "relative", overflow = "visible",
        children = { settingsBtn, settingsDot },
    }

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

            -- 1. 左侧落地展柜：铭牌移至左上暗木梁墙留白，细金折线引向展柜中心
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

            -- 2. 右侧绿灯工坊：铭牌移至右上护墙板留白，细金折线引向磨盘工作台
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

            -- 3. 前景红绒主桌：铭牌置于红绒桌布下方雕花桌裙暗木区，短金线向上指回红绒桌面
            local tx3, ty3 = w * 0.50, oy + dh * 0.745
            local px3 = clampPlaqueX(w * 0.50, pw, w)
            local py3 = floor(min(h - 78 - ph, oy + dh * 0.825))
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
                { stage = "market",   x = w * 0.16, y = oy + dh * 0.68, w = w * 0.68, h = dh * 0.12 },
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

    page = UI.Panel {
        id = "homePage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            Kit.SkinPanel {
                skin = "dock",
                position = "absolute", left = 10, right = 10, bottom = 10,
                paddingHorizontal = 6, paddingVertical = 8,
                flexDirection = "row", alignItems = "center", gap = 4,
                pointerEvents = "box-none",
                children = { mineBtn, auctionWrap, marketWrap, codexBtn, settingsWrap },
            },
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
    S = { hotspots = {} }
    if shopTitleLbl then shopTitleLbl:SetText(Store.ShopName() .. "珠宝") end
    refreshBadges()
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

return M
