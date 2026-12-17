-- 匠心工坊（纯 2D 工作台空间）：开石加工 / 每日毛料盘 / 切工研习与器具升级
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Economy = require("Core/Economy")
local JadeData = require("Data/JadeData")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Warehouse = require("Gui/Warehouse")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, ceil, sqrt = math.floor, math.max, math.min, math.ceil, math.sqrt

local UPGRADE_ORDER = { "headlamp", "faceting", "warehouse", "backpack", "stripping", "saw", "setting", "cabinet", "license" }
local CUT_MASTERY_LIST = {
    { id = "round", label = "圆形" },
    { id = "princess", label = "公主" },
    { id = "oval", label = "椭圆" },
    { id = "emerald", label = "祖母" },
}

---@type table|nil
local S = nil
---@type table|nil
local page, stallMask, upgradeMask, openBtn, craftBtn, craftDot, vaultBtn
local stallCards = {}
local masteryChips = {}
local upgCards = {}
local upgPageLbl, upgPrevBtn, upgNextBtn

local function refreshOpenBtn()
    local n = #(Store.state.warehouse or {})
    local vn = Store.VaultCount()
    if openBtn then
        openBtn:SetText(n > 0 and string.format("下料%d", n) or "下料")
    end
    if vaultBtn then
        vaultBtn:SetText(vn > 0 and string.format("库存%d", vn) or "库存")
    end
    if craftDot then
        local hasSemi = #(Store.state.jadeSlabs or {}) > 0 or #(Store.state.looseGems or {}) > 0 or Store.VaultCount("craftable") > 0
        craftDot:SetVisible(hasSemi)
    end
end

local function refreshStallModal()
    Economy.EnsureDaily()
    local mkt = Store.state.market or {}
    for i = 1, 3 do
        local card = stallCards[i]
        local r = mkt[i]
        if card then
            if r then
                local rind = (JadeData.RINDS[r.rind] or JadeData.RINDS.huangsha).name
                local sName = JadeData.StoneName(r.stone)
                local clue = r.rescue and "学徒试手料" or ((r.songhua and "带色花" or "") .. (r.mang and " 见皮脉" or ""))
                if clue == "" then clue = "皮壳紧致" end
                card.title:SetText(r.rescue and "学徒试手料" or (sName .. " · " .. rind))
                card.sub:SetText(clue)
                local cost = floor(r.ask or 0)
                if r.bought then
                    card.btn:SetText("已开切")
                    card.btn:SetDisabled(true)
                else
                    card.btn:SetText(cost <= 0 and "免费取" or Kit.FmtMoney(cost, "金"))
                    card.btn:SetDisabled((Store.state.money or 0) < cost)
                end
                card.root:SetVisible(true)
            else
                card.root:SetVisible(false)
            end
        end
    end
end

local function refreshUpgradeModal()
    if not S then return end
    for i, cm in ipairs(CUT_MASTERY_LIST) do
        local info = Config.CutMasteryInfo(Store.state, cm.id)
        local lbl = masteryChips[i]
        if lbl then
            lbl:SetText(string.format("%s Lv.%d", cm.label, info.masteryLv or 0))
        end
    end

    local totalPages = ceil(#UPGRADE_ORDER / 3)
    S.upgPage = max(1, min(totalPages, S.upgPage or 1))
    local startIdx = (S.upgPage - 1) * 3
    for slot = 1, 3 do
        local key = UPGRADE_ORDER[startIdx + slot]
        local card = upgCards[slot]
        if card and key then
            local u = Config.UPGRADES[key]
            local lv = floor(Config.UpgradeLevel(Store.state, key))
            card.title:SetText(string.format("%s Lv.%d/%d", u.name, lv, u.max))
            local nextLv = min(u.max, lv + 1)
            local eff = u.descs[nextLv] or "已满级"
            card.sub:SetText(lv >= u.max and ("满级：" .. (u.descs[u.max] or "")) or eff)
            if lv >= u.max then
                card.btn:SetText("已满级")
                card.btn:SetDisabled(true)
            else
                local cost = u.costs[lv + 1] or 0
                card.btn:SetText(Kit.FmtMoney(cost, "金"))
                card.btn:SetDisabled((Store.state.money or 0) < cost)
            end
            card.key = key
            card.root:SetVisible(true)
        elseif card then
            card.root:SetVisible(false)
        end
    end
    upgPageLbl:SetText(string.format("%d / %d 页", S.upgPage, totalPages))
    upgPrevBtn:SetDisabled(S.upgPage <= 1)
    upgNextBtn:SetDisabled(S.upgPage >= totalPages)
end

local function openWarehouseBench()
    Store.DepositHaulToWarehouse()
    local list = Store.state.warehouse or {}
    if #list == 0 then
        Kit.ShowToast("仓库暂空，可下矿或选料盘", true)
        return
    end
    Warehouse.Open({
        onOpenStone = function(r)
            if not r then return end
            if r.kind == "ore" then
                Store.AddRawOreChunk(r)
                Store.MarkDirty()
                App.Goto("refinery", {})
                return
            end
            if r.preStripped then
                App.Goto("plan", { rough = r })
            elseif r.kind == "jade" then
                App.Goto("jadecut", { rough = r, publicMode = false })
            else
                App.Goto("strip", { rough = r })
            end
        end,
        onPublicCut = function(r)
            if r then App.Goto("jadecut", { rough = r, fromWorkshop = true, publicMode = true }) end
        end,
        onChanged = refreshOpenBtn,
    })
end

local function openStallModal()
    refreshStallModal()
    if upgradeMask then upgradeMask:SetVisible(false) end
    if stallMask then stallMask:SetVisible(true) end
end

local function openUpgradeModal()
    refreshUpgradeModal()
    if stallMask then stallMask:SetVisible(false) end
    if upgradeMask then upgradeMask:SetVisible(true) end
end

local function clampPlaqueX(cx, pw, sw)
    return floor(max(12, min(sw - pw - 12, cx - pw * 0.5)))
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function() App.Goto("home", {}) end,
    }

    openBtn = Kit.Btn {
        text = "下料",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        fontSize = 12,
        paddingHorizontal = 2,
        onClick = openWarehouseBench,
    }
    craftDot = UI.Panel {
        width = 8, height = 8, borderRadius = 4,
        backgroundColor = C.jade,
        position = "absolute", right = 4, top = 4,
        visible = false, pointerEvents = "none",
    }
    craftBtn = Kit.Btn {
        text = "精加工",
        variant = "primary",
        width = "100%",
        height = 46,
        fontSize = 12,
        paddingHorizontal = 2,
        onClick = function() App.Goto("crafthub", {}) end,
    }
    local craftWrap = UI.Panel {
        flexGrow = 1, flexBasis = 0, position = "relative", overflow = "visible",
        children = { craftBtn, craftDot },
    }
    vaultBtn = Kit.Btn {
        text = "库存",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        fontSize = 12,
        paddingHorizontal = 2,
        onClick = function()
            local hasCraft = Store.VaultCount("craftable") > 0
            App.Goto("cabinet", { tab = 2, filter = hasCraft and "craftable" or "all", fromWorkshop = true })
        end,
    }
    local mineBtn = Kit.Btn {
        text = "下矿",
        variant = "jade",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        fontSize = 12,
        paddingHorizontal = 2,
        onClick = function() App.Goto("mine_prep", { returnStage = "workshop" }) end,
    }

    -- 老坑料盘弹窗（每日 3 块毛料）
    stallCards = {}
    local stallRows = {}
    for i = 1, 3 do
        local t = UI.Label { text = "毛料", fontSize = 14.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local sub = UI.Label { text = "线索", fontSize = 11.5, fontColor = C.text2 }
        local b = Kit.Btn {
            text = "买下",
            variant = "gold",
            height = 40,
            minWidth = 88,
            fontSize = 12.5,
            onClick = function()
                local r = Store.state.market and Store.state.market[i]
                if not r or r.bought then return end
                local cost = floor(r.ask or 0)
                if not Economy.SpendMoney(cost, "料盘购石") then Kit.ShowToast("金币不足", true); return end
                r.bought = true
                r.costPaid = cost
                Store.MarkDirty()
                Store.Flush()
                Audio.Play("coin")
                Kit.RefreshChrome()
                stallMask:SetVisible(false)
                App.Goto("jadecut", { rough = r, publicMode = false })
            end,
        }
        local card = Kit.SkinPanel {
            skin = "card",
            width = "100%", padding = 10, gap = 4,
            children = {
                UI.Panel {
                    width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 8,
                    children = {
                        UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { t, sub } },
                        b,
                    },
                },
            },
        }
        stallCards[i] = { root = card, title = t, sub = sub, btn = b }
        stallRows[i] = card
    end

    stallMask = UI.Panel {
        id = "workshopStallMask",
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 180 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 396, padding = 20, gap = 10,
                children = {
                    UI.Label { text = "老坑料盘", fontSize = 17, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    stallRows[1], stallRows[2], stallRows[3],
                    Kit.Btn { text = "收起", variant = "secondary", width = "100%", onClick = function() stallMask:SetVisible(false) end },
                },
            },
        },
    }

    -- 匠艺研习弹窗（切工熟练度 + 7 项工坊器具升级，3 项/页）
    masteryChips = {}
    local chipNodes = {}
    for i = 1, 4 do
        local lbl = UI.Label { text = "圆形 Lv.0", fontSize = 11.5, fontColor = C.gold, whiteSpace = "nowrap" }
        masteryChips[i] = lbl
        chipNodes[i] = Kit.SkinPanel {
            skin = "card",
            width = "48%", height = 28,
            justifyContent = "center", alignItems = "center",
            children = { lbl },
        }
    end

    upgCards = {}
    local upgRows = {}
    for slot = 1, 3 do
        local t = UI.Label { text = "工坊", fontSize = 14, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local sub = UI.Label { text = "效果", fontSize = 11.5, fontColor = C.text2 }
        local card = { key = "" }
        local b = Kit.Btn {
            text = "升级",
            variant = "gold",
            height = 38,
            minWidth = 84,
            fontSize = 12,
            onClick = function()
                local ok, msg = Economy.BuyUpgrade(card.key)
                if ok then
                    Audio.Play("coin")
                    Kit.RefreshChrome()
                    refreshUpgradeModal()
                    Kit.ShowToast(msg)
                else
                    Kit.ShowToast(msg or "无法升级", true)
                end
            end,
        }
        card.title, card.sub, card.btn = t, sub, b
        card.root = Kit.SkinPanel {
            skin = "card",
            width = "100%", height = 68, padding = 10,
            justifyContent = "center",
            children = {
                UI.Panel {
                    width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 8,
                    children = {
                        UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { t, sub } },
                        b,
                    },
                },
            },
        }
        upgCards[slot] = card
        upgRows[slot] = card.root
    end
    upgPageLbl = UI.Label { text = "1 / 3 页", fontSize = 12, fontColor = C.text2 }
    upgPrevBtn = Kit.Btn { text = "上页", variant = "secondary", width = 76, height = 36, fontSize = 12, onClick = function() if S then S.upgPage = max(1, S.upgPage - 1); refreshUpgradeModal() end end }
    upgNextBtn = Kit.Btn { text = "下页", variant = "secondary", width = 76, height = 36, fontSize = 12, onClick = function() if S then S.upgPage = S.upgPage + 1; refreshUpgradeModal() end end }

    upgradeMask = UI.Panel {
        id = "workshopUpgradeMask",
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 180 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 396, padding = 20, gap = 8,
                children = {
                    UI.Label { text = "匠艺研习", fontSize = 17, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    UI.Panel { width = "100%", flexDirection = "row", flexWrap = "wrap", gap = 6, justifyContent = "space-between", children = chipNodes },
                    upgRows[1], upgRows[2], upgRows[3],
                    UI.Panel { width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", children = { upgPrevBtn, upgPageLbl, upgNextBtn } },
                    Kit.Btn { text = "收起", variant = "secondary", width = "100%", onClick = function() upgradeMask:SetVisible(false) end },
                },
            },
        },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local ox, oy, dw, dh = Draw.ImageCover(vg, "Textures/Scenes/workshop_bench_bg.png", 0, 0, w, h, 0.5)

            local topGrad = nvgLinearGradient(vg, 0, 0, 0, 108, nvgRGBA(8, 6, 5, 205), nvgRGBA(8, 6, 5, 0))
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, 108)
            nvgFillPaint(vg, topGrad)
            nvgFill(vg)

            Draw.TextFit(vg, w * 0.5, 62, string.format("匠心工坊 · 第 %d 天", Store.state.day or 1), w - 32, 12.5, C.gold, "c", "m", "serif", "bold", 0.5)

            local haulN = #(Store.state.warehouse or {})
            local mkt = Store.state.market or {}
            local availMkt = 0
            for _, r in ipairs(mkt) do
                if r and not r.bought then availMkt = availMkt + 1 end
            end

            local pw, ph = 114, 44

            -- 1. 左侧木盒毛料盘：铭牌移至上方墙裙留白区，完全露出整盒毛料
            local tx1, ty1 = ox + dw * 0.24, oy + dh * 0.475
            local px1 = clampPlaqueX(ox + dw * 0.26, pw, w)
            local py1 = floor(max(86, oy + dh * 0.345))
            local stallSub = (mkt[1] and mkt[1].rescue) and "学徒试手" or string.format("今日毛料 %d", availMkt)
            local r1 = Draw.CalloutPlaque(vg, {
                x = px1, y = py1, w = pw, h = ph,
                tx = tx1, ty = ty1,
                bx = tx1, by = py1 + ph + 10,
                title = "老坑料盘",
                sub = stallSub,
            })

            -- 2. 右侧磨盘研习：铭牌移至右下空木桌面，金线向上引至铜制刻面磨盘
            local tx2, ty2 = ox + dw * 0.85, oy + dh * 0.50
            local px2 = clampPlaqueX(ox + dw * 0.78, pw, w)
            local py2 = floor(min(h - 74 - ph, oy + dh * 0.765))
            local r2 = Draw.CalloutPlaque(vg, {
                x = px2, y = py2, w = pw, h = ph,
                tx = tx2, ty = ty2,
                bx = tx2, by = py2 - 28,
                title = "匠艺研习",
                sub = "器具 · 熟练",
            })

            -- 3. 中央皮垫开石：铭牌移至左下空木桌面，金线向右上引至皮革垫边缘
            local tx3, ty3 = ox + dw * 0.36, oy + dh * 0.615
            local px3 = clampPlaqueX(ox + dw * 0.22, pw, w)
            local py3 = floor(min(h - 74 - ph, oy + dh * 0.765))
            local openSub = haulN > 0 and string.format("存料 %d/%d", haulN, Store.WarehouseCap()) or string.format("空置 0/%d", Store.WarehouseCap())
            local r3 = Draw.CalloutPlaque(vg, {
                x = px3, y = py3, w = pw, h = ph,
                tx = tx3, ty = ty3,
                bx = px3 + pw * 0.5, by = ty3 + 22,
                title = "原石下料",
                sub = openSub,
                showDot = haulN > 0,
                dotColor = C.jade,
            })

            S.hotspots = {
                { act = "stall",   x = r1.x, y = r1.y, w = r1.w, h = r1.h },
                { act = "stall",   x = max(0, ox), y = oy + dh * 0.41, w = max(w * 0.42, dw * 0.42), h = dh * 0.16 },
                { act = "upgrade", x = r2.x, y = r2.y, w = r2.w, h = r2.h },
                { act = "upgrade", x = min(w * 0.58, ox + dw * 0.60), y = oy + dh * 0.41, w = max(w * 0.42, dw * 0.40), h = dh * 0.18 },
                { act = "open",    x = r3.x, y = r3.y, w = r3.w, h = r3.h },
                { act = "open",    x = w * 0.18, y = oy + dh * 0.55, w = w * 0.64, h = dh * 0.16 },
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
                    if hs.act == "stall" then
                        openStallModal()
                    elseif hs.act == "upgrade" then
                        openUpgradeModal()
                    else
                        openWarehouseBench()
                    end
                    return
                end
            end
        end,
    }

    page = UI.Panel {
        id = "workshopPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute", left = 14, right = 14, bottom = 16,
                flexDirection = "row", gap = 6, pointerEvents = "box-none",
                children = { openBtn, craftWrap, vaultBtn, mineBtn },
            },
            stallMask,
            upgradeMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Store.DepositHaulToWarehouse()
    Economy.EnsureDaily()
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.028, 0.020, 0.016)
    S = { upgPage = 1, hotspots = {} }
    if stallMask then stallMask:SetVisible(false) end
    if upgradeMask then upgradeMask:SetVisible(false) end
    refreshOpenBtn()
    Kit.RefreshChrome()
    if data.modal == "stall" then
        openStallModal()
    elseif data.modal == "upgrade" then
        openUpgradeModal()
    elseif data.modal == "warehouse" then
        openWarehouseBench()
    end
end

function M.Update(_)
end

function M.Exit()
    if stallMask then stallMask:SetVisible(false) end
    if upgradeMask then upgradeMask:SetVisible(false) end
    S = nil
end

function M._GetQa()
    return {
        openBtn = openBtn,
        craftBtn = craftBtn,
        vaultBtn = vaultBtn,
    }
end

return M
