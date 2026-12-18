-- 匠心工坊（纯 2D 工作台空间）：开石加工 / 每日毛料盘 / 切工研习与器具升级
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local VaultCatalog = require("Core/VaultCatalog")
local Config = require("Config")
local Economy = require("Core/Economy")
local JadeData = require("Data/JadeData")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local Cuts = require("Data/Cuts")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Warehouse = require("Gui/Warehouse")
local OwnedPicker = require("Gui/OwnedPicker")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, ceil, sqrt = math.floor, math.max, math.min, math.ceil, math.sqrt

local UPGRADE_ORDER = { "headlamp", "faceting", "warehouse", "backpack", "stripping", "setting", "cabinet", "license" }
local CUT_MASTERY_LIST = {
    { id = "round", label = "圆形" },
    { id = "princess", label = "公主" },
    { id = "oval", label = "椭圆" },
    { id = "emerald", label = "祖母" },
}

local UPGRADE_ICONS = {
    headlamp = "Textures/Mine/gear_headlamp.png",
    faceting = "Textures/UI/polisher_wheel.png",
    warehouse = "Textures/Rough/boulder_2x2.png",
    backpack = "Textures/Mine/gear_backpack.png",
    stripping = "Textures/UI/carver_rough.png",
    setting = "Textures/Metal/forge_crucible.png",
    cabinet = "Textures/Cabinet/jade_bangle.png",
    license = "Textures/Mine/gear_license.png",
}
local CUT_ICONS = {
    round = "Textures/Cabinet/cut_round.png",
    princess = "Textures/Cabinet/cut_princess.png",
    oval = "Textures/Cabinet/cut_oval.png",
    emerald = "Textures/Cabinet/cut_emerald.png",
}
local CUT_LABEL_BY_ID = { round = "圆形", princess = "公主", oval = "椭圆", emerald = "祖母" }

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, upgradeMask, openBtn, craftBtn, craftDot, vaultBtn
local masteryBtns = {}
local upgPageLbl, upgPrevBtn, upgNextBtn, upgTitleLbl, upgSubLbl, upgBuyBtn

local function refreshOpenBtn()
    local n = #(Store.state.warehouse or {})
    local vn = VaultCatalog.TotalCount()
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

local function refreshMasteryBar()
    local fc = S and S.upgFocusCut or nil
    for i, cm in ipairs(CUT_MASTERY_LIST) do
        local b = masteryBtns[i]
        if b then
            b:SetActive(fc == cm.id, "gold", false)
        end
    end
end

local function refreshUpgradeDock()
    if not S then return end
    refreshMasteryBar()
    if S.upgFocusCut then
        local info = Config.CutMasteryInfo(Store.state, S.upgFocusCut)
        local lbl = CUT_LABEL_BY_ID[S.upgFocusCut] or "切工"
        upgTitleLbl:SetText(string.format("%s切工 · Lv.%d", lbl, info.masteryLv or 0))
        upgSubLbl:SetText(string.format("切石%d次 · 风险%s · 甜区%.0f%%", info.xp or 0, info.riskText or "稳妥", (info.sweetScale or 1) * 100))
        upgBuyBtn:SetVisible(false)
        return
    end
    upgBuyBtn:SetVisible(true)
    local key = UPGRADE_ORDER[S.upgSelIdx or 1] or UPGRADE_ORDER[1]
    local u = Config.UPGRADES[key]
    if not u then return end
    local lv = floor(Config.UpgradeLevel(Store.state, key))
    upgTitleLbl:SetText(string.format("%s · Lv.%d/%d", u.name, lv, u.max))
    local nextLv = min(u.max, lv + 1)
    local eff = u.descs[nextLv] or "已满级"
    upgSubLbl:SetText(lv >= u.max and ("满级：" .. (u.descs[u.max] or "")) or eff)
    if lv >= u.max then
        upgBuyBtn:SetText("已满级")
        upgBuyBtn:SetDisabled(true)
    else
        local cost = u.costs[lv + 1] or 0
        upgBuyBtn:SetText(Kit.FmtMoney(cost, "元"))
        upgBuyBtn:SetDisabled((Store.state.money or 0) < cost)
    end
end

local function refreshUpgradeModal()
    if not S then return end
    local totalPages = ceil(#UPGRADE_ORDER / 6)
    S.upgPage = max(1, min(totalPages, S.upgPage or 1))
    local minIdx = (S.upgPage - 1) * 6 + 1
    local maxIdx = min(#UPGRADE_ORDER, S.upgPage * 6)
    S.upgSelIdx = max(minIdx, min(maxIdx, S.upgSelIdx or minIdx))
    upgPageLbl:SetText(string.format("%d / %d", S.upgPage, totalPages))
    upgPrevBtn:SetDisabled(S.upgPage <= 1)
    upgNextBtn:SetDisabled(S.upgPage >= totalPages)
    refreshUpgradeDock()
end

local function openWarehouseBench()
    Store.DepositHaulToWarehouse()
    local list = Store.state.warehouse or {}
    if #list == 0 then
        Kit.ShowToast("仓库暂空，可下矿或逛坊市", true)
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

local function openSemiWarehouse()
    local flushed = false
    for _, sl in ipairs(Store.state.jadeSlabs or {}) do
        local _, updated = Store.EnsureSlabFitVals(sl)
        if updated then flushed = true end
    end
    if flushed then Store.Flush() end

    local items = {}
    for _, sl in ipairs(Store.state.jadeSlabs or {}) do
        Pack.InitRoughShape(sl.rough)
        local fitNames = {}
        local SHORT_PROD = { bangle = "镯", buckle = "扣", cabochon = "蛋面", plaque = "牌", seal = "章", carving = "雕" }
        local shortFit = {}
        for _, pk in ipairs(JadeData.PlanProductsForStone(sl.rough.stone)) do
            if Store.JadeSlabSupportsProduct(sl, pk) then
                local info = JadeData.PRODUCTS[pk]
                if info then
                    fitNames[#fitNames + 1] = info.name
                    shortFit[#shortFit + 1] = SHORT_PROD[pk] or info.name
                end
            end
        end
        local sName = JadeData.StoneName(sl.rough.stone)
        local zw = JadeData.ZhongWord(sl.rough.zhong or 0.6, sl.rough.stone)
        local joinedFit = (#fitNames > 2) and table.concat(shortFit, "/") or table.concat(fitNames, "/")
        local subStr = (#fitNames > 0)
            and string.format("可做:%s · 估%s元", joinedFit, Kit.FmtMoney(sl.bestVal or 0))
            or "料薄/跨裂 · 点击回收"
        items[#items + 1] = {
            key = sl.id,
            label = string.format("%s · %s", sName, zw),
            sub = subStr,
            icon = Pack.SlabSprite(sl.rough),
            active = true,
            dotCol = (#fitNames > 0) and C.jade or C.warn,
            kind = "slab",
            slab = sl,
        }
    end
    for _, lg in ipairs(Store.state.looseGems or {}) do
        local sp = Species.SPECIES[lg.rough.species]
        local cut = Cuts.CUTS[lg.cutId]
        items[#items + 1] = {
            key = lg.id,
            label = string.format("%s · %s", sp and sp.name or "宝石", cut and cut.name or "切工"),
            sub = string.format("%.2fct · 抛光%d%%", tonumber(lg.carat) or 1.0, floor((lg.polish or 0.96) * 100 + 0.5)),
            piece = {
                kind = "gem",
                loose = true,
                species = lg.rough.species,
                cut = lg.cutId,
                sat = lg.rough.sat,
                phenom = lg.rough.phenom or lg.rough.rare,
            },
            active = true,
            dotCol = C.gold,
            kind = "gem",
            gem = lg,
        }
    end

    OwnedPicker.Open({
        title = "半料仓库",
        items = items,
        confirmText = "前往加工",
        emptyText = "暂无半料与裸石",
        footerAction = (#items > 0)
            and { text = "去精工台", onClick = function() App.Goto("crafthub", {}) end }
            or { text = "去下料", onClick = openWarehouseBench },
        onSelect = function(it)
            if not it then return end
            if it.kind == "slab" and it.slab then
                App.Goto("jadeplan", {
                    slabId = it.slab.id,
                    rough = it.slab.rough,
                    cut = it.slab.cut,
                    usedB = it.slab.usedB,
                    usedA = it.slab.usedA,
                    returnStage = "workshop",
                })
            elseif it.kind == "gem" and it.gem then
                if Store.TotalIngots() > 0 then
                    App.session = Store.BuildSessionFromLooseGem(it.gem)
                    App.Goto("setting", {
                        looseGemId = it.gem.id,
                        metal = Store.BestOwnedMetal(1),
                        returnStage = "workshop",
                    })
                else
                    Kit.ShowToast("暂无金银锭，先备锭镶嵌")
                    App.Goto("crafthub", { tab = "mount" })
                end
            end
        end,
    })
end

local function openUpgradeModal()
    refreshUpgradeModal()
    if upgradeMask then upgradeMask:SetVisible(true) end
end

local function clampPlaqueX(cx, pw, sw)
    return floor(max(12, min(sw - pw - 12, cx - pw * 0.5)))
end

function M.Build()
    topbar = Kit.Topbar {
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
            local hasCraft = (#(Store.state.jadeSlabs or {}) > 0) or (#(Store.state.looseGems or {}) > 0) or (Store.VaultCount("craftable") > 0)
            App.Goto("cabinet", { tab = 2, vaultCat = hasCraft and "semi" or "pieces", fromWorkshop = true })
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

    -- 匠艺研习弹窗（单排4类切工页签 + 3×2 纯图方格工坊升级 + 底部详情坞）
    masteryBtns = {}
    local chipNodes = {}
    for i, cm in ipairs(CUT_MASTERY_LIST) do
        local b = Kit.Btn {
            text = cm.label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 30,
            fontSize = 11.5,
            paddingHorizontal = 2,
            onClick = function()
                if not S then return end
                S.upgFocusCut = cm.id
                Audio.Play("click", 0.55)
                refreshUpgradeDock()
            end,
        }
        masteryBtns[i] = b
        chipNodes[i] = b
    end

    local upgTap = nil
    local upgGridCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 176,
        onDraw = function(vg, _, _, cw, ch)
            if not S then return end
            local cs = min(floor((cw - 8) / 3), floor((ch - 4) / 2))
            cs = max(64, min(88, cs))
            local gw, gh = cs * 3, cs * 2
            local x0 = floor((cw - gw) * 0.5)
            local y0 = floor((ch - gh) * 0.5)

            nvgBeginPath(vg)
            nvgRect(vg, x0, y0, gw, gh)
            nvgFillColor(vg, nvgRGBA(13, 19, 17, 238))
            nvgFill(vg)

            local startIdx = ((S.upgPage or 1) - 1) * 6
            local slots = {}
            for idx0 = 0, 5 do
                local col = idx0 % 3
                local row = floor(idx0 / 3)
                local cx = x0 + col * cs
                local cy = y0 + row * cs
                local gIdx = startIdx + idx0 + 1
                local key = UPGRADE_ORDER[gIdx]
                local isSel = (key ~= nil and gIdx == (S.upgSelIdx or 1))
                slots[idx0 + 1] = { x = cx, y = cy, w = cs, h = cs, idx = gIdx, key = key }
                if key then
                    local u = Config.UPGRADES[key]
                    local lv = floor(Config.UpgradeLevel(Store.state, key))
                    nvgBeginPath(vg)
                    nvgRect(vg, cx, cy, cs, cs)
                    nvgFillColor(vg, isSel and nvgRGBA(38, 46, 36, 236) or nvgRGBA(22, 32, 28, 224))
                    nvgFill(vg)
                    local iconPath = UPGRADE_ICONS[key] or "Textures/Mine/gear_pickaxe.png"
                    Draw.ImageBox(vg, iconPath, cx + cs * 0.5, cy + cs * 0.5, cs * 0.72, cs * 0.72, 0, 1.0)
                    local lvTxt = string.format("%d/%d", lv, u.max)
                    local bw = floor(max(26, Draw.MeasureWidth(vg, lvTxt, 10, "sans", "normal") + 10))
                    local bx = cx + cs - bw - 4
                    local by = cy + 4
                    local isMax = (lv >= u.max)
                    Draw.RoundRect(vg, bx, by, bw, 16, 4, isMax and nvgRGBA(38, 122, 92, 230) or nvgRGBA(22, 28, 25, 220), nvgRGBA(206, 178, 122, 165), 0.9)
                    Draw.Text(vg, bx + bw * 0.5, by + 8, lvTxt, 10, isMax and C.paper or C.gold, "c", "m", "sans", "normal")
                end
            end
            S.upgSlots = slots

            nvgBeginPath(vg)
            nvgRect(vg, x0, y0, gw, gh)
            nvgStrokeColor(vg, nvgRGBA(172, 146, 98, 200))
            nvgStrokeWidth(vg, 1.2)
            nvgStroke(vg)
            for c = 1, 2 do
                nvgBeginPath(vg)
                nvgMoveTo(vg, x0 + c * cs, y0)
                nvgLineTo(vg, x0 + c * cs, y0 + gh)
                nvgStrokeColor(vg, nvgRGBA(168, 142, 96, 175))
                nvgStrokeWidth(vg, 1.0)
                nvgStroke(vg)
            end
            nvgBeginPath(vg)
            nvgMoveTo(vg, x0, y0 + cs)
            nvgLineTo(vg, x0 + gw, y0 + cs)
            nvgStrokeColor(vg, nvgRGBA(168, 142, 96, 175))
            nvgStrokeWidth(vg, 1.0)
            nvgStroke(vg)

            for _, sl in ipairs(slots) do
                if not S.upgFocusCut and sl.key and sl.idx == (S.upgSelIdx or 1) then
                    nvgBeginPath(vg)
                    nvgRect(vg, sl.x + 1.5, sl.y + 1.5, sl.w - 3, sl.h - 3)
                    nvgStrokeColor(vg, Theme.Nvg(C.gold, 246))
                    nvgStrokeWidth(vg, 2.2)
                    nvgStroke(vg)
                    break
                end
            end
        end,
        onDown = function(x, y) upgTap = { x = x, y = y } end,
        onUp = function(x, y)
            local tp = upgTap
            upgTap = nil
            if not S or not tp or sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end
            for _, sl in ipairs(S.upgSlots or {}) do
                if x >= sl.x and x <= sl.x + sl.w and y >= sl.y and y <= sl.y + sl.h then
                    if sl.key then
                        S.upgFocusCut = nil
                        S.upgSelIdx = sl.idx
                        Audio.Play("click", 0.55)
                        refreshUpgradeDock()
                    end
                    return
                end
            end
        end,
    }

    local upgPreviewCanvas = Kit.Canvas {
        position = "relative",
        width = 48,
        height = 48,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            if not S then return end
            Draw.RoundRect(vg, 1, 1, cw - 2, ch - 2, 6, nvgRGBA(14, 20, 18, 224), nvgRGBA(172, 146, 98, 165), 1.0)
            local icon
            if S.upgFocusCut then
                icon = CUT_ICONS[S.upgFocusCut] or "Textures/Cabinet/cut_round.png"
            else
                local key = UPGRADE_ORDER[S.upgSelIdx or 1] or UPGRADE_ORDER[1]
                icon = UPGRADE_ICONS[key] or "Textures/Mine/gear_pickaxe.png"
            end
            Draw.ImageBox(vg, icon, cw * 0.5, ch * 0.5, 38, 38, 0, 1.0)
        end,
    }
    upgTitleLbl = UI.Label { text = "工坊升级", width = "100%", height = 22, fontSize = 13.5, fontFamily = "serif", fontWeight = "normal", fontColor = C.paper, whiteSpace = "nowrap" }
    upgSubLbl = UI.Label { text = "效果说明", width = "100%", height = 19, fontSize = 11, fontColor = C.text2, whiteSpace = "nowrap" }
    upgBuyBtn = Kit.Btn {
        text = "升级",
        variant = "gold",
        width = 76,
        height = 36,
        fontSize = 12,
        paddingHorizontal = 4,
        flexShrink = 0,
        onClick = function()
            if not S then return end
            local key = UPGRADE_ORDER[S.upgSelIdx or 1] or UPGRADE_ORDER[1]
            local ok, msg = Economy.BuyUpgrade(key)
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

    upgPageLbl = UI.Label { text = "1 / 2", height = 19, fontSize = 11.5, fontColor = C.text2, whiteSpace = "nowrap" }
    upgPrevBtn = Kit.Btn { text = "上页", variant = "secondary", width = 68, height = 28, fontSize = 11.5, onClick = function() if S then S.upgFocusCut = nil; S.upgPage = max(1, (S.upgPage or 1) - 1); refreshUpgradeModal() end end }
    upgNextBtn = Kit.Btn { text = "下页", variant = "secondary", width = 68, height = 28, fontSize = 11.5, onClick = function() if S then S.upgFocusCut = nil; S.upgPage = (S.upgPage or 1) + 1; refreshUpgradeModal() end end }

    upgradeMask = UI.Panel {
        id = "workshopUpgradeMask",
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 8, 10, 9, 118 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "92%", maxWidth = 404, padding = 14, gap = 6,
                children = {
                    UI.Label { text = "匠艺研习", height = 24, fontSize = 16, fontFamily = "serif", fontWeight = "normal", fontColor = C.gold, alignSelf = "center", whiteSpace = "nowrap" },
                    UI.Panel { width = "100%", height = 30, flexDirection = "row", gap = 5, children = chipNodes },
                    upgGridCanvas,
                    UI.Panel { width = "100%", height = 30, flexDirection = "row", justifyContent = "space-between", alignItems = "center", children = { upgPrevBtn, upgPageLbl, upgNextBtn } },
                    Kit.SkinPanel {
                        skin = "card", width = "100%", height = 64, padding = 8,
                        flexDirection = "row", alignItems = "center", gap = 8,
                        children = {
                            upgPreviewCanvas,
                            UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { upgTitleLbl, upgSubLbl } },
                            upgBuyBtn,
                        },
                    },
                    UI.Panel {
                        width = "100%",
                        alignItems = "center",
                        children = {
                            Kit.Btn { text = "收起", variant = "secondary", width = 168, height = 38, fontSize = 12.5, onClick = function() upgradeMask:SetVisible(false) end },
                        },
                    },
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
            local slabN = #(Store.state.jadeSlabs or {})
            local gemN = #(Store.state.looseGems or {})
            local semiN = slabN + gemN
            local pw, ph = 114, 44

            -- 0. 左侧木盘：半料仓库（切好半片与抛光裸石）
            local tx1, ty1 = ox + dw * 0.175, oy + dh * 0.472
            local px1 = clampPlaqueX(ox + dw * 0.195, pw, w)
            local py1 = floor(oy + dh * 0.345)
            local semiSub = semiN > 0 and string.format("切料%d · 裸石%d", slabN, gemN) or "空置 · 切后存此"
            local r1 = Draw.CalloutPlaque(vg, {
                x = px1, y = py1, w = pw, h = ph,
                tx = tx1, ty = ty1,
                bx = tx1, by = py1 + ph + 14,
                title = "半料仓库",
                sub = semiSub,
                showDot = semiN > 0,
                dotColor = C.gold,
            })

            -- 1. 右侧磨盘研习：铭牌移至右下空木桌面，金线向上引至铜制刻面磨盘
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

            -- 2. 中央皮垫开石：铭牌移至左下空木桌面，金线向右上引至皮革垫边缘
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
                { act = "semis",   x = r1.x, y = r1.y, w = r1.w, h = r1.h },
                { act = "semis",   x = max(0, ox), y = oy + dh * 0.41, w = dw * 0.44, h = dh * 0.135 },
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
                    if hs.act == "upgrade" then
                        openUpgradeModal()
                    elseif hs.act == "semis" then
                        openSemiWarehouse()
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
            upgradeMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    if data.modal == "stall" then
        App.Goto("public_auction", {}, true)
        return
    end
    Store.DepositHaulToWarehouse()
    Economy.EnsureDaily()
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.028, 0.020, 0.016)
    S = { upgPage = 1, upgSelIdx = 1, upgSlots = {}, hotspots = {} }
    if upgradeMask then upgradeMask:SetVisible(false) end
    refreshOpenBtn()
    Kit.RefreshChrome()
    if data.modal == "upgrade" then
        openUpgradeModal()
    elseif data.modal == "warehouse" then
        openWarehouseBench()
    elseif data.modal == "semis" then
        openSemiWarehouse()
    end
end

function M.Update(_)
end

function M.Exit()
    OwnedPicker.Close()
    if upgradeMask then upgradeMask:SetVisible(false) end
    S = nil
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        openBtn = openBtn,
        craftBtn = craftBtn,
        vaultBtn = vaultBtn,
        upgradeMask = upgradeMask,
        openUpgradeModal = openUpgradeModal,
        openSemiWarehouse = openSemiWarehouse,
        OwnedPicker = OwnedPicker,
        refreshUpgradeModal = refreshUpgradeModal,
        upgPrevBtn = upgPrevBtn,
        upgNextBtn = upgNextBtn,
        upgBuyBtn = upgBuyBtn,
        masteryBtns = masteryBtns,
        selectUpgrade = function(idx)
            if not S then return false end
            if idx >= 1 and idx <= #UPGRADE_ORDER then
                S.upgFocusCut = nil
                S.upgSelIdx = idx
                S.upgPage = floor((idx - 1) / 6) + 1
                refreshUpgradeModal()
                return true
            end
            return false
        end,
    }
end

return M
