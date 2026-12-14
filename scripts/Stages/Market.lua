-- 2D 经营总览：原石摊 / 客户委托 / 逢七拍卖 / 工坊升级 / 宝石翡翠图鉴
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Economy = require("Core/Economy")
local JadeData = require("Data/JadeData")
local Judge = require("Core/Judge")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil

local UPGRADE_ORDER = { "backpack", "faceting", "stripping", "saw", "setting", "cabinet", "license" }
local TAB_NAMES = { "原石", "委托", "拍卖", "工坊", "图鉴" }

---@type table|nil
local page, statusLbl, dayBtn, pickMask
---@type table[]
local tabBtns = {}
---@type table[]
local tabPanels = {}
---@type table[]
local pickRows = {}

-- 各页动态控件引用
local stallCards = {}
local orderCards = {}
local aucStateLbl, aucLotTitle, aucLotSub, aucLotBtn, aucConsignBtn, aucLogLbl, aucSkipBtn
local upgCards = {}
local upgPageLbl, upgPrevBtn, upgNextBtn
local codexStatLbl, codexPageLbl, codexPrevBtn, codexNextBtn, codexGemBtn, codexJadeBtn
local codexCards = {}

local st = {
    tab = 1,
    upgPage = 1,
    codexCat = "gem",
    codexPage = 1,
    pickMode = nil,
    pickOrdIdx = nil,
    lastAucLogs = {},
}

local refreshAll

local function openPiecePicker(title, candidates, onPick)
    st.onPick = onPick
    for i = 1, 6 do
        local row = pickRows[i]
        local p = candidates[i]
        if row then
            if p then
                local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
                row.btn:SetText(string.format("%s · %s · %d金", p.name or "藏品", g.name, floor(p.price or 0)))
                row.btn:SetVisible(true)
                row.piece = p
            else
                row.btn:SetVisible(false)
                row.piece = nil
            end
        end
    end
    if #candidates == 0 then
        Kit.ShowToast("展柜中暂无可交付藏品", true)
        return
    end
    pickMask:SetVisible(true)
end

local function switchTab(idx)
    st.tab = idx
    for i, b in ipairs(tabBtns) do
        b:SetStyle({ borderColor = i == idx and C.gold or C.line2 })
    end
    for i, p in ipairs(tabPanels) do
        p:SetVisible(i == idx)
    end
    if refreshAll then refreshAll() end
end

local function refreshStatus()
    local rank, nextR = Economy.GetRank(Store.state.fame)
    local nextStr = nextR and string.format(" · 距%s还差%d", nextR.name, max(0, nextR.minFame - (Store.state.fame or 0))) or " · 已登顶"
    statusLbl:SetText(string.format("第 %d 天 · %s%s", Store.state.day or 1, rank.name, nextStr))
end

local function refreshMarketTab()
    Economy.EnsureDaily()
    local mkt = Store.state.market or {}
    for i = 1, 3 do
        local card = stallCards[i]
        local r = mkt[i]
        if card then
            if r then
                local rind = (JadeData.RINDS[r.rind] or JadeData.RINDS.huangsha).name
                local sName = JadeData.StoneName(r.stone)
                local clue = r.rescue and "摊主让给学徒试手" or ((r.songhua and "带色花" or "") .. (r.mang and " 见皮脉" or ""))
                if clue == "" then clue = "皮壳紧致，未见明示" end
                card.title:SetText(r.rescue and "学徒试手料" or (sName .. "毛料 · " .. rind))
                card.sub:SetText(clue)
                local cost = floor(r.ask or 0)
                if r.bought then
                    card.btn:SetText("已开切")
                    card.btn:SetDisabled(true)
                else
                    card.btn:SetText(cost <= 0 and "免费取料" or string.format("买下 %d金", cost))
                    card.btn:SetDisabled((Store.state.money or 0) < cost)
                end
                card.root:SetVisible(true)
            else
                card.root:SetVisible(false)
            end
        end
    end
end

local function refreshOrdersTab()
    Economy.EnsureDaily()
    local orders = Store.state.orders or {}
    for i = 1, 3 do
        local card = orderCards[i]
        local ord = orders[i]
        if card and ord then
            card.title:SetText(string.format("%s · %s", ord.client, ord.title))
            card.sub:SetText(string.format("赏金 %d 金 · +%d 声望", ord.reward or 0, ord.fame or 10))
            local matches = Economy.FindMatchingPieces(ord)
            if #matches > 0 then
                card.btn:SetText(string.format("交付(%d)", #matches))
                card.btn:SetDisabled(false)
            else
                card.btn:SetText("暂无匹配")
                card.btn:SetDisabled(true)
            end
        end
    end
end

local function refreshAuctionTab()
    local isDay = Economy.IsAuctionDay()
    if isDay then
        local auc = Economy.EnsureAuction()
        aucStateLbl:SetText(string.format("第 %d 天夜市开拍中", Store.state.day or 7))
        aucLotTitle:SetText(auc.lot and auc.lot.title or "稀罕原石")
        local cost = auc.lot and floor(auc.lot.price or 2400) or 2400
        aucLotSub:SetText(string.format("拍场一口价 %d 金", cost))
        aucLotBtn:SetText(auc.bought and "已拍得" or string.format("拍下 %d金", cost))
        aucLotBtn:SetDisabled(auc.bought or (Store.state.money or 0) < cost)
        aucLotBtn:SetVisible(true)
        aucConsignBtn:SetVisible(true)
        aucSkipBtn:SetVisible(false)
    else
        local rem = Economy.DaysToAuction()
        aucStateLbl:SetText(string.format("每周日开拍 · 距开拍剩 %d 天", rem))
        aucLotTitle:SetText("拍卖会尚未开场")
        aucLotSub:SetText("先备好珍品与高档珠宝再上拍")
        aucLotBtn:SetVisible(false)
        aucConsignBtn:SetVisible(false)
        aucSkipBtn:SetVisible(true)
    end
    if #st.lastAucLogs > 0 then
        aucLogLbl:SetText(table.concat(st.lastAucLogs, "  ->  "))
        aucLogLbl:SetVisible(true)
    else
        aucLogLbl:SetVisible(false)
    end
end

local function refreshUpgradesTab()
    local totalPages = ceil(#UPGRADE_ORDER / 3)
    st.upgPage = max(1, min(totalPages, st.upgPage))
    local startIdx = (st.upgPage - 1) * 3
    for slot = 1, 3 do
        local key = UPGRADE_ORDER[startIdx + slot]
        local card = upgCards[slot]
        if card and key then
            local u = Config.UPGRADES[key]
            local lv = floor(Config.UpgradeLevel(Store.state, key))
            card.title:SetText(string.format("%s  Lv.%d/%d", u.name, lv, u.max))
            local nextLv = min(u.max, lv + 1)
            local eff = u.descs[nextLv] or "已达极境"
            local maxEff = u.descs[u.max] or ""
            card.sub:SetText(lv >= u.max and ("满级：" .. maxEff) or ("下级：" .. eff))
            if lv >= u.max then
                card.btn:SetText("已满级")
                card.btn:SetDisabled(true)
            else
                local cost = u.costs[lv + 1] or 0
                card.btn:SetText(string.format("升级 %d金", cost))
                card.btn:SetDisabled((Store.state.money or 0) < cost)
            end
            card.key = key
            card.root:SetVisible(true)
        elseif card then
            card.root:SetVisible(false)
        end
    end
    upgPageLbl:SetText(string.format("%d / %d 页", st.upgPage, totalPages))
    upgPrevBtn:SetDisabled(st.upgPage <= 1)
    upgNextBtn:SetDisabled(st.upgPage >= totalPages)
end

local function refreshCodexTab()
    local got, total = Economy.CodexStats()
    codexStatLbl:SetText(string.format("馆藏图鉴 · 已收录 %d / %d", got, total))
    codexGemBtn:SetStyle({ borderColor = st.codexCat == "gem" and C.gold or C.line2 })
    codexJadeBtn:SetStyle({ borderColor = st.codexCat == "jade" and C.gold or C.line2 })

    local entries = Economy.GetCodexEntries(st.codexCat)
    local perPage = 6
    local totalPages = max(1, ceil(#entries / perPage))
    st.codexPage = max(1, min(totalPages, st.codexPage))
    local startIdx = (st.codexPage - 1) * perPage

    for slot = 1, 6 do
        local card = codexCards[slot]
        local item = entries[startIdx + slot]
        if card then
            if item then
                card.title:SetText(item.title)
                if item.grade ~= nil then
                    local g = Judge.GRADES[item.grade] or Judge.GRADES[2]
                    card.badge:SetText(g.name)
                    card.badge:SetStyle({ fontColor = C.gold })
                else
                    card.badge:SetText("未收录")
                    card.badge:SetStyle({ fontColor = C.text3 })
                end
                card.root:SetVisible(true)
            else
                card.root:SetVisible(false)
            end
        end
    end
    codexPageLbl:SetText(string.format("%d / %d 页", st.codexPage, totalPages))
    codexPrevBtn:SetDisabled(st.codexPage <= 1)
    codexNextBtn:SetDisabled(st.codexPage >= totalPages)
end

refreshAll = function()
    if not page then return end
    refreshStatus()
    refreshMarketTab()
    refreshOrdersTab()
    refreshAuctionTab()
    refreshUpgradesTab()
    refreshCodexTab()
    Kit.RefreshChrome()
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "展柜",
        onBack = function() App.Goto("cabinet", {}) end,
    }

    statusLbl = UI.Label { text = "第 1 天 · 学徒", fontSize = 12, fontColor = C.text2, fontFamily = "serif", whiteSpace = "nowrap", flexShrink = 1 }
    dayBtn = Kit.Btn {
        text = "明日",
        variant = "secondary",
        height = 30,
        minWidth = 64,
        fontSize = 12,
        paddingHorizontal = 10,
        onClick = function()
            local d = Economy.AdvanceDay()
            Audio.Play("click")
            refreshAll()
            Kit.ShowToast(string.format("来到第 %d 天", d))
        end,
    }

    tabBtns = {}
    for i, t in ipairs(TAB_NAMES) do
        tabBtns[i] = Kit.Btn {
            text = t,
            variant = "secondary",
            flexGrow = 1,
            height = 36,
            fontSize = 12,
            paddingHorizontal = 4,
            onClick = function() switchTab(i) end,
        }
    end

    -- Tab 1: 原石摊
    stallCards = {}
    local stallRows = {}
    for i = 1, 3 do
        local t = UI.Label { text = "翡翠毛料", fontSize = 15, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local sub = UI.Label { text = "线索", fontSize = 12, fontColor = C.text2 }
        local b = Kit.Btn {
            text = "买下",
            variant = "gold",
            height = 40,
            minWidth = 104,
            fontSize = 12.5,
            onClick = function()
                local r = Store.state.market and Store.state.market[i]
                if not r or r.bought then return end
                local cost = floor(r.ask or 0)
                if (Store.state.money or 0) < cost then Kit.ShowToast("金币不足", true); return end
                Store.state.money = Store.state.money - cost
                r.bought = true
                Store.MarkDirty()
                Store.Flush()
                Audio.Play("coin")
                App.Goto("jadecut", { rough = r })
            end,
        }
        local card = UI.Panel {
            width = "100%", padding = 12, gap = 6,
            backgroundColor = { 26, 20, 16, 240 },
            borderRadius = 12, borderWidth = 1, borderColor = C.line2,
            children = {
                UI.Panel {
                    width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 8,
                    children = {
                        UI.Panel { flexGrow = 1, flexShrink = 1, gap = 3, children = { t, sub } },
                        b,
                    },
                },
            },
        }
        stallCards[i] = { root = card, title = t, sub = sub, btn = b }
        stallRows[i] = card
    end
    tabPanels[1] = UI.Panel { width = "100%", gap = 10, children = stallRows }

    -- Tab 2: 委托
    orderCards = {}
    local orderRows = {}
    for i = 1, 3 do
        local t = UI.Label { text = "客户委托", fontSize = 14.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local sub = UI.Label { text = "赏金", fontSize = 12, fontColor = C.gold }
        local b = Kit.Btn {
            text = "交付",
            variant = "primary",
            height = 40,
            minWidth = 96,
            fontSize = 12.5,
            onClick = function()
                local ord = Store.state.orders and Store.state.orders[i]
                if not ord then return end
                local cands = Economy.FindMatchingPieces(ord)
                if #cands == 1 then
                    local ok, rew, fg = Economy.DeliverOrder(i, cands[1].id)
                    if ok then
                        Audio.Play("coin")
                        refreshAll()
                        Kit.ShowToast(string.format("交付成功 +%d金 +%d声望", rew, fg))
                    end
                elseif #cands > 1 then
                    openPiecePicker("选一件交付委托", cands, function(p)
                        local ok, rew, fg = Economy.DeliverOrder(i, p.id)
                        if ok then
                            Audio.Play("coin")
                            refreshAll()
                            Kit.ShowToast(string.format("交付成功 +%d金 +%d声望", rew, fg))
                        end
                    end)
                end
            end,
        }
        local card = UI.Panel {
            width = "100%", padding = 12, gap = 6,
            backgroundColor = { 26, 20, 16, 240 },
            borderRadius = 12, borderWidth = 1, borderColor = C.line2,
            children = {
                UI.Panel {
                    width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 8,
                    children = {
                        UI.Panel { flexGrow = 1, flexShrink = 1, gap = 3, children = { t, sub } },
                        b,
                    },
                },
            },
        }
        orderCards[i] = { root = card, title = t, sub = sub, btn = b }
        orderRows[i] = card
    end
    tabPanels[2] = UI.Panel { width = "100%", gap = 10, visible = false, children = orderRows }

    -- Tab 3: 拍卖
    aucStateLbl = UI.Label { text = "拍卖行", fontSize = 13, fontColor = C.gold, fontWeight = "bold" }
    aucLotTitle = UI.Label { text = "拍品", fontSize = 15.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
    aucLotSub = UI.Label { text = "估价", fontSize = 12, fontColor = C.text2 }
    aucLotBtn = Kit.Btn {
        text = "拍下",
        variant = "gold",
        width = "100%",
        onClick = function()
            local ok, res = Economy.BuyAuctionLot()
            if ok then
                Audio.Play("coin")
                refreshAll()
                Kit.ShowToast("已拍得珍稀原石入篓")
            else
                Kit.ShowToast(res or "拍买失败", true)
            end
        end,
    }
    aucConsignBtn = Kit.Btn {
        text = "选件送拍",
        variant = "primary",
        width = "100%",
        onClick = function()
            local cands = {}
            for _, p in ipairs(Store.state.pieces or {}) do
                if not p.master then cands[#cands + 1] = p end
            end
            openPiecePicker("挑一件送拍", cands, function(p)
                local ok, res = Economy.ConsignAuction(p.id)
                if ok and type(res) == "table" then
                    st.lastAucLogs = {}
                    for _, lg in ipairs(res.logs or {}) do
                        st.lastAucLogs[#st.lastAucLogs + 1] = string.format("%s %d金", lg.who, lg.price)
                    end
                    Audio.Play("stamp")
                    Audio.Play("coin")
                    refreshAll()
                    Kit.ShowToast(string.format("落槌 +%d金 +%d声望", res.finalPrice, res.fame))
                else
                    Kit.ShowToast(type(res) == "string" and res or "无法送拍", true)
                end
            end)
        end,
    }
    aucSkipBtn = Kit.Btn {
        text = "歇业至下次拍卖日",
        variant = "secondary",
        width = "100%",
        onClick = function()
            local rem = max(1, Economy.DaysToAuction())
            for _ = 1, rem do Economy.AdvanceDay() end
            Audio.Play("whoosh")
            refreshAll()
            Kit.ShowToast(string.format("第 %d 天夜市拍卖开场", Store.state.day or 7))
        end,
    }
    aucLogLbl = UI.Label { text = "", fontSize = 12, fontColor = C.gold, whiteSpace = "wrap", visible = false }

    tabPanels[3] = UI.Panel {
        width = "100%", gap = 10, visible = false,
        children = {
            aucStateLbl,
            UI.Panel {
                width = "100%", padding = 14, gap = 8,
                backgroundColor = { 26, 20, 16, 240 },
                borderRadius = 12, borderWidth = 1, borderColor = C.line2,
                children = { aucLotTitle, aucLotSub, aucLotBtn, aucConsignBtn, aucSkipBtn },
            },
            aucLogLbl,
        },
    }

    -- Tab 4: 工坊（3项/页，显式上下翻页）
    upgCards = {}
    local upgRows = {}
    for slot = 1, 3 do
        local t = UI.Label { text = "工坊", fontSize = 14.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local sub = UI.Label { text = "效果", fontSize = 12, fontColor = C.text2 }
        local card = { key = "" }
        local b = Kit.Btn {
            text = "升级",
            variant = "gold",
            height = 40,
            minWidth = 98,
            fontSize = 12.5,
            onClick = function()
                local ok, msg = Economy.BuyUpgrade(card.key)
                if ok then
                    Audio.Play("coin")
                    refreshAll()
                    Kit.ShowToast(msg)
                else
                    Kit.ShowToast(msg or "无法升级", true)
                end
            end,
        }
        card.title, card.sub, card.btn = t, sub, b
        card.root = UI.Panel {
            width = "100%", padding = 12, gap = 6,
            backgroundColor = { 26, 20, 16, 240 },
            borderRadius = 12, borderWidth = 1, borderColor = C.line2,
            children = {
                UI.Panel {
                    width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", gap = 8,
                    children = {
                        UI.Panel { flexGrow = 1, flexShrink = 1, gap = 3, children = { t, sub } },
                        b,
                    },
                },
            },
        }
        upgCards[slot] = card
        upgRows[slot] = card.root
    end
    upgPageLbl = UI.Label { text = "1 / 2 页", fontSize = 12, fontColor = C.text2 }
    upgPrevBtn = Kit.Btn { text = "上页", variant = "secondary", width = 76, height = 36, fontSize = 12, onClick = function() st.upgPage = max(1, st.upgPage - 1); refreshUpgradesTab() end }
    upgNextBtn = Kit.Btn { text = "下页", variant = "secondary", width = 76, height = 36, fontSize = 12, onClick = function() st.upgPage = st.upgPage + 1; refreshUpgradesTab() end }
    tabPanels[4] = UI.Panel {
        width = "100%", gap = 10, visible = false,
        children = {
            upgRows[1], upgRows[2], upgRows[3],
            UI.Panel { width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", children = { upgPrevBtn, upgPageLbl, upgNextBtn } },
        },
    }

    -- Tab 5: 图鉴（6项/页，显式上下翻页）
    codexStatLbl = UI.Label { text = "图鉴", fontSize = 13, fontColor = C.gold, fontWeight = "bold" }
    codexGemBtn = Kit.Btn { text = "宝石(56)", variant = "secondary", flexGrow = 1, height = 34, fontSize = 12, onClick = function() st.codexCat = "gem"; st.codexPage = 1; refreshCodexTab() end }
    codexJadeBtn = Kit.Btn { text = "名玉(12)", variant = "secondary", flexGrow = 1, height = 34, fontSize = 12, onClick = function() st.codexCat = "jade"; st.codexPage = 1; refreshCodexTab() end }
    codexCards = {}
    local codexNodes = {}
    for slot = 1, 6 do
        local t = UI.Label { text = "图鉴", fontSize = 13, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local bg = UI.Label { text = "未收录", fontSize = 11.5, fontColor = C.text3, fontWeight = "bold" }
        local node = UI.Panel {
            width = "48%", padding = 10, gap = 4,
            backgroundColor = { 26, 20, 16, 240 },
            borderRadius = 10, borderWidth = 1, borderColor = C.line2,
            children = { t, bg },
        }
        codexCards[slot] = { root = node, title = t, badge = bg }
        codexNodes[slot] = node
    end
    codexPageLbl = UI.Label { text = "1 / 5 页", fontSize = 12, fontColor = C.text2 }
    codexPrevBtn = Kit.Btn { text = "上页", variant = "secondary", width = 76, height = 36, fontSize = 12, onClick = function() st.codexPage = max(1, st.codexPage - 1); refreshCodexTab() end }
    codexNextBtn = Kit.Btn { text = "下页", variant = "secondary", width = 76, height = 36, fontSize = 12, onClick = function() st.codexPage = st.codexPage + 1; refreshCodexTab() end }

    tabPanels[5] = UI.Panel {
        width = "100%", gap = 8, visible = false,
        children = {
            UI.Panel {
                width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center",
                children = {
                    codexStatLbl,
                    Kit.Btn { text = "全馆图鉴", variant = "gold", height = 32, minWidth = 88, fontSize = 12, paddingHorizontal = 8, onClick = function() App.Goto("codex", {}) end },
                },
            },
            UI.Panel { width = "100%", flexDirection = "row", gap = 8, children = { codexGemBtn, codexJadeBtn } },
            UI.Panel { width = "100%", flexDirection = "row", flexWrap = "wrap", gap = 8, justifyContent = "space-between", children = codexNodes },
            UI.Panel { width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", children = { codexPrevBtn, codexPageLbl, codexNextBtn } },
        },
    }

    -- 选件交付/送拍弹窗
    pickRows = {}
    local pickBtnList = {}
    for i = 1, 6 do
        local row = {}
        local b = Kit.Btn {
            text = "藏品",
            variant = "secondary",
            width = "100%",
            height = 40,
            fontSize = 12,
            onClick = function()
                pickMask:SetVisible(false)
                if st.onPick and row.piece then st.onPick(row.piece) end
            end,
        }
        row.btn = b
        pickRows[i] = row
        pickBtnList[i] = b
    end
    pickMask = UI.Panel {
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 175 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "88%", maxWidth = 360, padding = 16, gap = 8,
                backgroundColor = { 24, 19, 16, 248 },
                borderRadius = 14, borderWidth = 1, borderColor = C.gold,
                children = {
                    UI.Label { text = "选择展柜成件", fontSize = 16, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    pickBtnList[1], pickBtnList[2], pickBtnList[3], pickBtnList[4], pickBtnList[5], pickBtnList[6],
                    Kit.Btn { text = "取消", variant = "secondary", width = "100%", onClick = function() pickMask:SetVisible(false) end },
                },
            },
        },
    }

    page = UI.Panel {
        id = "marketPage",
        width = "100%", height = "100%",
        visible = false,
        backgroundColor = { 16, 12, 10, 255 },
        pointerEvents = "auto",
        children = {
            topbar,
            UI.Panel {
                width = "100%",
                paddingHorizontal = 14,
                paddingTop = 6,
                gap = 10,
                children = {
                    UI.Panel { width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", children = { statusLbl, dayBtn } },
                    UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = tabBtns },
                    tabPanels[1],
                    tabPanels[2],
                    tabPanels[3],
                    tabPanels[4],
                    tabPanels[5],
                },
            },
            pickMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.043, 0.035, 0.031)
    pickMask:SetVisible(false)
    Economy.EnsureDaily()
    switchTab(tonumber(data.tab) or 1)
end

function M.Update(_)
end

function M.Exit()
    if M._root then M._root:Remove(); M._root = nil end
end

return M