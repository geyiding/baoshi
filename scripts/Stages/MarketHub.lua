-- 珠宝坊市中心（可扩展配置表驱动架构）：原石公盘 / 金银料行 / 毛料早市 / 配石辅料
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local PieceDetailModal = require("Gui/PieceDetailModal")
local Warehouse = require("Gui/Warehouse")
local CertData = require("Data/CertData")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Config = require("Config")
local JadeData = require("Data/JadeData")
local MetalData = require("Data/MetalData")
local MultiData = require("Data/MultiData")
local Pack = require("Core/Pack")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, ceil, sqrt = math.floor, math.max, math.min, math.ceil, math.sqrt

-- 数据驱动摊位注册表：后期新增坊市区块只需在此追加配置即可自动排布翻页
local STALLS = {
    {
        id = "auction",
        title = "原石公盘",
        sub = "明码相石 · 压灯挑选",
        icon = "Textures/Rough/stall_grand_king.png",
        badge = function() return ((Store.state.day or 1) % 7) == 0 and "标王" or nil end,
        onOpen = function() App.Goto("public_auction", {}) end,
    },
    {
        id = "public_cut",
        title = "公开解石",
        sub = "当场擦窗 · 行家抢收",
        icon = "Textures/Rough/jade_2x2.png",
        badge = function()
            local cnt = 0
            for _, r in ipairs(Store.state.warehouse or {}) do
                if type(r) == "table" and r.kind == "jade" and not r.preStripped then cnt = cnt + 1 end
            end
            return cnt > 0 and (tostring(cnt) .. "待解") or nil
        end,
        onOpen = function()
            Store.DepositHaulToWarehouse()
            local cnt = 0
            for _, r in ipairs(Store.state.warehouse or {}) do
                if type(r) == "table" and r.kind == "jade" and not r.preStripped then cnt = cnt + 1 end
            end
            if cnt == 0 then
                Kit.ShowToast("暂无玉石毛料，可下矿或去早市购料", true)
                return
            end
            Warehouse.Open({
                filterKind = "jade",
                titleText = "选料公开解石",
                primaryLabel = "去公开解石",
                onOpenStone = function(r)
                    if r then App.Goto("jadecut", { rough = r, fromMarket = true, publicMode = true }) end
                end,
                onChanged = refreshAll,
            })
        end,
    },
    {
        id = "refinery",
        title = "精炼金铺",
        sub = "火炼提纯 · 验金出锭",
        icon = "Textures/Metal/forge_crucible.png",
        badge = function()
            local n = Store.OreCount()
            return n > 0 and (tostring(n) .. "待炼") or nil
        end,
        onOpen = function() App.Goto("refinery", {}) end,
    },
    {
        id = "cert_agency",
        title = "鉴证中心",
        sub = "权威出证 · 验真定级",
        icon = "Textures/UI/cert_stall_icon.png",
        badge = function()
            local cnt = 0
            for _, p in ipairs(Store.state.pieces or {}) do
                if not p.master and type(p.cert) ~= "table" then cnt = cnt + 1 end
            end
            return cnt > 0 and (tostring(cnt) .. "未证") or nil
        end,
        view = "cert_agency",
    },
    {
        id = "metal_shop",
        title = "金银料行",
        sub = "直购成品金银锭",
        icon = "Textures/Metal/ingot_gold.png",
        view = "metal_shop",
    },
    {
        id = "rough_market",
        title = "毛料早市",
        sub = "每日三料 · 择优入手",
        icon = "Textures/Rough/boulder_2x2.png",
        view = "rough_market",
    },
    {
        id = "melee_shop",
        title = "配石辅料",
        sub = "微镶碎钻 · 十粒装",
        icon = "Textures/Cabinet/cut_round.png",
        view = "melee_shop",
    },
    {
        id = "mold_shop",
        title = "金工模具",
        sub = "古法雕模 · 浇铸定型",
        icon = "Textures/Metal/forge_crucible.png",
        view = "mold_shop",
    },
}

---@type table|nil
local S = nil
---@type table|nil
local page, hubGrid, subContainer, backHubBtn, pageNavRow, pageLbl, prevBtn, nextBtn, oreRowPanel
local certNavRow, certPageLbl, certPrevBtn, certNextBtn, certEmptyLbl
local stallCards = {}
local metalRows, oreSellBtns = {}, {}
local roughRows = {}
local meleeRows = {}
local moldRows = {}
local certRows = {}

local function certList()
    local out = {}
    for _, p in ipairs(Store.state.pieces or {}) do
        if not p.master then out[#out + 1] = p end
    end
    return out
end

local refreshAll

local function switchView(viewName)
    if not S then return end
    S.view = viewName or "hub"
    refreshAll()
end

refreshAll = function()
    if not S or not page then return end
    Economy.EnsureDaily()
    local isHub = (S.view == "hub")
    hubGrid:SetVisible(isHub)
    subContainer:SetVisible(not isHub)
    if backHubBtn then backHubBtn:SetVisible(not isHub) end

    if oreRowPanel then
        oreRowPanel:SetVisible(S.view == "metal_shop")
    end
    if isHub then
        local totalPages = max(1, ceil(#STALLS / 4))
        S.hubPage = max(1, min(totalPages, S.hubPage or 1))
        pageNavRow:SetVisible(totalPages > 1)
        pageLbl:SetText(string.format("%d / %d", S.hubPage, totalPages))
        prevBtn:SetDisabled(S.hubPage <= 1)
        nextBtn:SetDisabled(S.hubPage >= totalPages)
        local baseIdx = (S.hubPage - 1) * 4
        for slot = 1, 4 do
            local stDef = STALLS[baseIdx + slot]
            local sc = stallCards[slot]
            if sc then
                sc.stall = stDef
                if stDef then
                    sc.title:SetText(stDef.title)
                    sc.sub:SetText(stDef.sub)
                    sc.root:SetVisible(true)
                else
                    sc.root:SetVisible(false)
                end
            end
        end
    elseif S.view == "metal_shop" then
        for i, mk in ipairs(MetalData.INGOT_ORDER) do
            local row = metalRows[i]
            local def = MetalData.IngotDef(mk)
            if row then
                row.root:SetVisible(true)
                local own = Store.IngotCount(mk)
                local price = MetalData.ShopPrice(mk)
                row.title:SetText(string.format("%s · 存%d", def.name, own))
                row.sub:SetText(string.format("%s · %s金/锭", def.purity, Kit.FmtMoney(price)))
                row.btn:SetText(Kit.FmtMoney(price, "金"))
                row.btn:SetDisabled((Store.state.money or 0) < price)
                row.key = mk
            end
        end
        if oreSellBtns[1] then
            local qty = Store.OreCount()
            oreSellBtns[1]:SetText(qty > 0 and string.format("去精炼金铺(%d)", qty) or "去精炼金铺")
        end
        for i = 1, 4 do if roughRows[i] then roughRows[i].root:SetVisible(false) end end
        for i = 1, 6 do if meleeRows[i] then meleeRows[i].root:SetVisible(false) end end
        for i = 1, 4 do if moldRows[i] then moldRows[i].root:SetVisible(false) end end
        for i = 1, 4 do if certRows[i] then certRows[i].root:SetVisible(false) end end
        if certNavRow then certNavRow:SetVisible(false) end
        if certEmptyLbl then certEmptyLbl:SetVisible(false) end
    elseif S.view == "rough_market" then
        for i = 1, 4 do if metalRows[i] then metalRows[i].root:SetVisible(false) end end
        for i = 1, 6 do if meleeRows[i] then meleeRows[i].root:SetVisible(false) end end
        for i = 1, 4 do if moldRows[i] then moldRows[i].root:SetVisible(false) end end
        for i = 1, 4 do if certRows[i] then certRows[i].root:SetVisible(false) end end
        if certNavRow then certNavRow:SetVisible(false) end
        if certEmptyLbl then certEmptyLbl:SetVisible(false) end
        local mkt = Store.state.market or {}
        for i = 1, 3 do
            local row = roughRows[i]
            local r = mkt[i]
            if row then
                row.rough = r
                if r then
                    local rind = (JadeData.RINDS[r.rind] or JadeData.RINDS.huangsha).name
                    local sName = JadeData.StoneName(r.stone)
                    local clue = r.rescue and "免费试手" or (r.songhua and (r.mang and "色花皮脉" or "带色花") or (r.mang and "见皮脉" or "皮壳紧致"))
                    local cost = floor(r.ask or 0)
                    row.title:SetText(r.rescue and "学徒试手料" or string.format("%s · %s", r.originName or sName, JadeData.FormLabel(r.form)))
                    row.sub:SetText(string.format("%s · %s · %s", rind, clue, cost <= 0 and "免费" or Kit.FmtMoney(cost, "金")))
                    if r.bought then
                        row.btn:SetText("已购入")
                        row.btn:SetDisabled(true)
                    else
                        row.btn:SetText("看料")
                        row.btn:SetDisabled(false)
                    end
                    row.root:SetVisible(true)
                else
                    row.root:SetVisible(false)
                end
            end
        end
    elseif S.view == "melee_shop" then
        for i = 1, 4 do if metalRows[i] then metalRows[i].root:SetVisible(false) end end
        for i = 1, 3 do if roughRows[i] then roughRows[i].root:SetVisible(false) end end
        for i = 1, 4 do if moldRows[i] then moldRows[i].root:SetVisible(false) end end
        for i = 1, 4 do if certRows[i] then certRows[i].root:SetVisible(false) end end
        if certNavRow then certNavRow:SetVisible(false) end
        if certEmptyLbl then certEmptyLbl:SetVisible(false) end
        local meleeList = MultiData.ORDER or { "diamond", "ruby", "sapphire", "emerald", "amethyst", "aquamarine" }
        for i = 1, 6 do
            local row = meleeRows[i]
            local sp = meleeList[i]
            if row then
                if sp then
                    local cnt = MultiData.Count(Store.state, sp)
                    local cost = MultiData.PackCost(sp)
                    row.sp = sp
                    row.title:SetText(string.format("%s配石 · 存%d", MultiData.SHORT[sp] or sp, cnt))
                    row.sub:SetText(string.format("%d颗/包", MultiData.PACK))
                    row.btn:SetText(Kit.FmtMoney(cost, "金"))
                    row.btn:SetDisabled((Store.state.money or 0) < cost)
                    row.root:SetVisible(true)
                else
                    row.root:SetVisible(false)
                end
            end
        end
    elseif S.view == "mold_shop" then
        for i = 1, 4 do if metalRows[i] then metalRows[i].root:SetVisible(false) end end
        for i = 1, 3 do if roughRows[i] then roughRows[i].root:SetVisible(false) end end
        for i = 1, 6 do if meleeRows[i] then meleeRows[i].root:SetVisible(false) end end
        for i = 1, 4 do if certRows[i] then certRows[i].root:SetVisible(false) end end
        if certNavRow then certNavRow:SetVisible(false) end
        if certEmptyLbl then certEmptyLbl:SetVisible(false) end
        for i, mid in ipairs(MetalData.MOLD_ORDER) do
            local row = moldRows[i]
            local mld = MetalData.MoldDef(mid)
            if row then
                row.moldId = mid
                local owned = Store.HasMold(mid)
                row.title:SetText(mld.name)
                row.sub:SetText(string.format("%s · %s", mld.patternName, owned and "可无限浇铸" or (Kit.FmtMoney(mld.price or 0) .. "金解锁")))
                if owned then
                    row.btn:SetText("已拥有")
                    row.btn:SetDisabled(true)
                else
                    row.btn:SetText(Kit.FmtMoney(mld.price or 0, "金"))
                    row.btn:SetDisabled((Store.state.money or 0) < (mld.price or 0))
                end
                row.root:SetVisible(true)
            end
        end
    elseif S.view == "cert_agency" then
        for i = 1, 4 do if metalRows[i] then metalRows[i].root:SetVisible(false) end end
        for i = 1, 3 do if roughRows[i] then roughRows[i].root:SetVisible(false) end end
        for i = 1, 6 do if meleeRows[i] then meleeRows[i].root:SetVisible(false) end end
        for i = 1, 4 do if moldRows[i] then moldRows[i].root:SetVisible(false) end end

        local list = certList()
        local totalP = max(1, ceil(#list / 4))
        S.certPage = max(1, min(totalP, S.certPage or 1))
        if certEmptyLbl then certEmptyLbl:SetVisible(#list == 0) end
        if certNavRow then certNavRow:SetVisible(#list > 4) end
        if certPageLbl then certPageLbl:SetText(string.format("%d / %d 页", S.certPage, totalP)) end
        if certPrevBtn then certPrevBtn:SetDisabled(S.certPage <= 1) end
        if certNextBtn then certNextBtn:SetDisabled(S.certPage >= totalP) end

        local startIdx = (S.certPage - 1) * 4
        local money = floor(Store.state.money or 0)
        for i = 1, 4 do
            local row = certRows[i]
            local p = list[startIdx + i]
            if row then
                row.piece = p
                if p then
                    local cert = type(p.cert) == "table" and p.cert or nil
                    local stdFee = CertData.Fee(p, "std")
                    local orgFee = CertData.Fee(p, "origin")
                    local canOrg = CertData.CanIssueOrigin(p)
                    row.title:SetText(p.name or "展柜藏品")
                    if not cert then
                        row.sub:SetText(canOrg and string.format("常规%s金 · 大证%s金", Kit.FmtMoney(stdFee), Kit.FmtMoney(orgFee)) or ("常规鉴证需 " .. Kit.FmtMoney(stdFee, true)))
                        row.btnStd:SetText("常规")
                        row.btnStd:SetDisabled(money < stdFee)
                        row.btnStd:SetVisible(true)
                        row.btnOrg:SetText("大证")
                        row.btnOrg:SetDisabled(money < orgFee)
                        row.btnOrg:SetVisible(canOrg)
                        row.btnView:SetVisible(false)
                    elseif cert.authentic == false then
                        row.sub:SetText(string.format("非天然 · %s", cert.conclusion or "处理货"))
                        row.btnStd:SetVisible(false)
                        row.btnOrg:SetVisible(false)
                        row.btnView:SetText("看报告")
                        row.btnView:SetVisualState("cinnabar", C.paper, 1.0)
                        row.btnView:SetVisible(true)
                    elseif cert.tier == "std" and canOrg then
                        row.sub:SetText("已出常规证 · 补" .. Kit.FmtMoney(orgFee) .. "金升大证")
                        row.btnStd:SetVisible(false)
                        row.btnOrg:SetText("升大证")
                        row.btnOrg:SetDisabled(money < orgFee)
                        row.btnOrg:SetVisible(true)
                        row.btnView:SetText("看证")
                        row.btnView:SetVisualState("ink", { 228, 222, 208, 255 }, 1.0)
                        row.btnView:SetVisible(true)
                    else
                        row.sub:SetText(string.format("%s · %s", cert.code or "", cert.badge or "天然"))
                        row.btnStd:SetVisible(false)
                        row.btnOrg:SetVisible(false)
                        row.btnView:SetText("看证书")
                        row.btnView:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
                        row.btnView:SetVisible(true)
                    end
                    row.root:SetVisible(true)
                else
                    row.root:SetVisible(false)
                end
            end
        end
    end
    Kit.RefreshChrome()
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function()
            if S and S.view ~= "hub" then
                switchView("hub")
            else
                App.Goto("home", {})
            end
        end,
    }

    -- 1. 坊市 2x2 主摊位网格（图大字少，统一翡翠镶金皮肤）
    stallCards = {}
    for slot = 1, 4 do
        local sc = { stall = nil }
        local t = UI.Label { text = "摊位", fontSize = 15, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, whiteSpace = "nowrap" }
        local sub = UI.Label { text = "说明", fontSize = 11.5, fontColor = C.text2, whiteSpace = "nowrap" }
        local ico = Kit.Canvas {
            position = "relative",
            width = "100%",
            height = 96,
            pointerEvents = "none",
            onDraw = function(vg, _, _, cw, ch)
                local stDef = sc.stall
                if not stDef or not stDef.icon then return end
                Draw.ImageBox(vg, stDef.icon, cw * 0.5, ch * 0.5, min(cw - 16, 86), 86, 0, 1.0)
                if stDef.badge then
                    local btxt = stDef.badge()
                    if btxt and btxt ~= "" then
                        local bw = max(44, min(68, #btxt * 5 + 16))
                        Draw.RoundRect(vg, cw - bw - 2, 2, bw, 18, 2, Theme.Nvg(C.cinnabar, 238), nvgRGBA(223, 193, 134, 220), 1.0)
                        Draw.Text(vg, cw - bw * 0.5 - 2, 11, btxt, 10, C.paper, "c", "m", "sans", "bold")
                    end
                end
            end,
        }
        local enterBtn = Kit.Btn {
            text = "进入",
            variant = "gold",
            width = "100%",
            height = 34,
            fontSize = 12.5,
            onClick = function()
                if not sc.stall then return end
                Audio.Play("click", 0.7)
                if sc.stall.onOpen then
                    sc.stall.onOpen()
                elseif sc.stall.view then
                    switchView(sc.stall.view)
                end
            end,
        }
        sc.title, sc.sub = t, sub
        sc.root = Kit.SkinPanel {
            skin = "card",
            width = "48%",
            height = 196,
            padding = 10,
            justifyContent = "space-between",
            alignItems = "center",
            children = { ico, t, sub, enterBtn },
        }
        stallCards[slot] = sc
    end

    prevBtn = Kit.Btn { text = "上页", variant = "secondary", width = 76, height = 34, fontSize = 12, onClick = function() if S then S.hubPage = max(1, S.hubPage - 1); refreshAll() end end }
    pageLbl = UI.Label { text = "1 / 1", fontSize = 12, fontColor = C.text2 }
    nextBtn = Kit.Btn { text = "下页", variant = "secondary", width = 76, height = 34, fontSize = 12, onClick = function() if S then S.hubPage = S.hubPage + 1; refreshAll() end end }
    pageNavRow = UI.Panel {
        width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", visible = false,
        children = { prevBtn, pageLbl, nextBtn },
    }

    hubGrid = UI.Panel {
        position = "absolute",
        left = 14,
        right = 14,
        top = 124,
        gap = 10,
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = "100%", flexDirection = "row", flexWrap = "wrap", justifyContent = "space-between", gap = 10,
                children = { stallCards[1].root, stallCards[2].root, stallCards[3].root, stallCards[4].root },
            },
            pageNavRow,
        },
    }

    -- 2. 二级商店视图：金银料行 / 毛料早市 / 配石辅料（固定高卡片，零跳变）
    metalRows = {}
    local subChildren = {}
    for i = 1, 4 do
        local row = { key = nil }
        local t = UI.Label { text = "金锭", fontSize = 14, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local sub = UI.Label { text = "纯度", fontSize = 11.5, fontColor = C.text2 }
        local ico = Kit.Canvas {
            position = "relative", width = 48, height = 48, flexShrink = 0, pointerEvents = "none",
            onDraw = function(vg, _, _, cw, ch)
                if not row.key then return end
                local def = MetalData.IngotDef(row.key)
                local tc = def.tint or { 1, 1, 1 }
                local tint = (row.key == "gold") and nil or nvgRGBA(floor(tc[1] * 255), floor(tc[2] * 255), floor(tc[3] * 255), 255)
                Draw.ImageBox(vg, def.icon, cw * 0.5, ch * 0.5, 44, 44, 0, 1.0, tint)
            end,
        }
        local b = Kit.Btn {
            text = "购买",
            variant = "gold",
            width = 86,
            height = 38,
            fontSize = 12.5,
            onClick = function()
                if not row.key then return end
                local def = MetalData.IngotDef(row.key)
                local price = MetalData.ShopPrice(row.key)
                if not Economy.SpendMoney(price, "市购" .. def.name) then
                    Kit.ShowToast("金币不足", true)
                    return
                end
                Store.AddIngot(row.key, 1)
                Store.Flush()
                Audio.Play("coin")
                Kit.ShowToast("购入 " .. def.name .. " +1")
                refreshAll()
            end,
        }
        row.title, row.sub, row.btn = t, sub, b
        row.root = Kit.SkinPanel {
            skin = "card", width = "100%", height = 70, padding = 8, visible = false,
            flexDirection = "row", alignItems = "center", gap = 8,
            children = { ico, UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { t, sub } }, b },
        }
        metalRows[i] = row
        subChildren[#subChildren + 1] = row.root
    end

    oreSellBtns = {}
    oreSellBtns[1] = Kit.Btn {
        text = "去精炼金铺",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 38,
        fontSize = 12.5,
        onClick = function()
            App.Goto("refinery", {})
        end,
    }
    oreRowPanel = UI.Panel {
        width = "100%", flexDirection = "row", gap = 8,
        children = { oreSellBtns[1] },
    }
    subChildren[#subChildren + 1] = oreRowPanel

    roughRows = {}
    for i = 1, 3 do
        local row = { rough = nil }
        local t = UI.Label { text = "毛料", fontSize = 14, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper, whiteSpace = "nowrap" }
        local sub = UI.Label { text = "线索", fontSize = 11.5, fontColor = C.text2, whiteSpace = "nowrap", maxLines = 1 }
        local ico = Kit.Canvas {
            position = "relative", width = 44, height = 44, flexShrink = 0, pointerEvents = "none",
            onDraw = function(vg, _, _, cw, ch)
                if not row.rough then return end
                Draw.ImageBox(vg, Pack.RoughSprite(row.rough), cw * 0.5, ch * 0.5, 42, 42, 0, row.rough.bought and 0.45 or 1.0)
            end,
        }
        local b = Kit.Btn {
            text = "看料",
            variant = "gold",
            width = 76,
            height = 40,
            fontSize = 12.5,
            onClick = function()
                local r = Store.state.market and Store.state.market[i]
                if not r or r.bought then return end
                Audio.Play("click", 0.7)
                App.Goto("public_auction", { mode = "market", lotIdx = i })
            end,
        }
        row.title, row.sub, row.btn = t, sub, b
        row.root = Kit.SkinPanel {
            skin = "card", width = "100%", height = 76, padding = 10, visible = false,
            flexDirection = "row", alignItems = "center", gap = 8,
            children = { ico, UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { t, sub } }, b },
        }
        roughRows[i] = row
        subChildren[#subChildren + 1] = row.root
    end

    meleeRows = {}
    for i = 1, 6 do
        local row = { sp = nil }
        local t = UI.Label { text = "配石", fontSize = 13.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local sub = UI.Label { text = "10颗/包", fontSize = 11, fontColor = C.text2 }
        local b = Kit.Btn {
            text = "补一包",
            variant = "jade",
            width = 82,
            height = 36,
            fontSize = 12,
            onClick = function()
                if not row.sp then return end
                local cost = MultiData.PackCost(row.sp)
                if not Economy.SpendMoney(cost, "购入配石") then
                    Kit.ShowToast("金币不足", true)
                    return
                end
                MultiData.Add(Store.state, row.sp, MultiData.PACK)
                Store.Flush()
                Audio.Play("coin")
                Kit.ShowToast(string.format("%s +%d颗", MultiData.SHORT[row.sp] or "", MultiData.PACK))
                refreshAll()
            end,
        }
        row.title, row.sub, row.btn = t, sub, b
        row.root = Kit.SkinPanel {
            skin = "card", width = "100%", height = 56, padding = 8, visible = false,
            flexDirection = "row", alignItems = "center", gap = 8,
            children = { UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { t, sub } }, b },
        }
        meleeRows[i] = row
        subChildren[#subChildren + 1] = row.root
    end

    moldRows = {}
    for i = 1, 4 do
        local row = { moldId = nil }
        local t = UI.Label { text = "模具", fontSize = 14, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper }
        local sub = UI.Label { text = "纹样", fontSize = 11.5, fontColor = C.text2 }
        local ico = Kit.Canvas {
            position = "relative", width = 48, height = 48, flexShrink = 0, pointerEvents = "none",
            onDraw = function(vg, _, _, cw, ch)
                if not row.moldId then return end
                local mld = MetalData.MoldDef(row.moldId)
                Draw.ImageBox(vg, mld.icon, cw * 0.5, ch * 0.5, 44, 44, 0, 1.0)
            end,
        }
        local b = Kit.Btn {
            text = "购买",
            variant = "gold",
            width = 86,
            height = 38,
            fontSize = 12.5,
            onClick = function()
                if not row.moldId or Store.HasMold(row.moldId) then return end
                local mld = MetalData.MoldDef(row.moldId)
                local cost = mld.price or 0
                if not Economy.SpendMoney(cost, "购入" .. mld.name) then
                    Kit.ShowToast("金币不足", true)
                    return
                end
                Store.UnlockMold(row.moldId)
                Store.Flush()
                Audio.Play("coin", 0.9)
                Kit.ShowToast("购入 " .. mld.name)
                refreshAll()
            end,
        }
        row.title, row.sub, row.btn = t, sub, b
        row.root = Kit.SkinPanel {
            skin = "card", width = "100%", height = 70, padding = 8, visible = false,
            flexDirection = "row", alignItems = "center", gap = 8,
            children = { ico, UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { t, sub } }, b },
        }
        moldRows[i] = row
        subChildren[#subChildren + 1] = row.root
    end

    certEmptyLbl = UI.Label {
        text = "展柜暂无可送检藏品",
        width = "100%",
        height = 120,
        fontSize = 13,
        fontColor = C.text2,
        textAlign = "center",
        visible = false,
    }
    subChildren[#subChildren + 1] = certEmptyLbl

    certRows = {}
    for i = 1, 4 do
        local row = { piece = nil }
        local tapPos = nil
        local t = UI.Label { text = "藏品", fontSize = 13.5, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper, whiteSpace = "nowrap" }
        local sub = UI.Label { text = "待检", fontSize = 11, fontColor = C.text2, whiteSpace = "nowrap", maxLines = 1 }
        local ico = Kit.Canvas {
            position = "relative", width = 48, height = 48, flexShrink = 0, pointerEvents = "auto",
            onDraw = function(vg, _, _, cw, ch)
                if not row.piece then return end
                PieceIcon2D.Draw(vg, row.piece, cw * 0.5, ch * 0.5, 44, 44)
            end,
            onDown = function(x, y) tapPos = { x = x, y = y } end,
            onUp = function(x, y)
                local tp = tapPos; tapPos = nil
                if not tp or not row.piece or sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end
                Audio.Play("click")
                PieceDetailModal.Open(row.piece, {})
            end,
        }
        local function issueTier(tier)
            if not row.piece then return end
            local target = row.piece
            PieceDetailModal.OpenCertConfirm(target, tier, function()
                local ok, res, fee = Economy.IssueCertificate(target, tier)
                if not ok then
                    Kit.ShowToast(tostring(res), true)
                    return
                end
                Audio.Play("stamp")
                Audio.Play("sparkle")
                refreshAll()
                Kit.ShowToast(res.authentic and ("出证！-" .. Kit.FmtMoney(fee, "金")) or ("检出处理货！-" .. Kit.FmtMoney(fee, "金")), not res.authentic)
                PieceDetailModal.Open(target, {})
            end)
        end
        local bStd = Kit.Btn {
            text = "常规", variant = "jade", width = 54, height = 36, paddingHorizontal = 2, fontSize = 11.5,
            onClick = function() issueTier("std") end,
        }
        local bOrg = Kit.Btn {
            text = "大证", variant = "gold", width = 62, height = 36, paddingHorizontal = 2, fontSize = 11.5,
            onClick = function() issueTier("origin") end,
        }
        local bView = Kit.Btn {
            text = "看证", variant = "secondary", width = 62, height = 36, paddingHorizontal = 2, fontSize = 11.5, visible = false,
            onClick = function()
                if not row.piece then return end
                Audio.Play("click")
                PieceDetailModal.Open(row.piece, {})
            end,
        }
        row.title, row.sub, row.btnStd, row.btnOrg, row.btnView = t, sub, bStd, bOrg, bView
        row.root = Kit.SkinPanel {
            skin = "card", width = "100%", height = 70, padding = 8, visible = false,
            flexDirection = "row", alignItems = "center", gap = 6,
            children = {
                ico,
                UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { t, sub } },
                UI.Panel { flexDirection = "row", gap = 4, flexShrink = 0, children = { bStd, bOrg, bView } },
            },
        }
        certRows[i] = row
        subChildren[#subChildren + 1] = row.root
    end

    certPrevBtn = Kit.Btn { text = "上页", variant = "secondary", width = 76, height = 34, fontSize = 12, onClick = function() if S then S.certPage = max(1, (S.certPage or 1) - 1); refreshAll() end end }
    certPageLbl = UI.Label { text = "1 / 1 页", fontSize = 12, fontColor = C.text2, whiteSpace = "nowrap" }
    certNextBtn = Kit.Btn { text = "下页", variant = "secondary", width = 76, height = 34, fontSize = 12, onClick = function() if S then S.certPage = (S.certPage or 1) + 1; refreshAll() end end }
    certNavRow = UI.Panel {
        width = "100%", flexDirection = "row", justifyContent = "space-between", alignItems = "center", visible = false,
        children = { certPrevBtn, certPageLbl, certNextBtn },
    }
    subChildren[#subChildren + 1] = certNavRow

    subContainer = UI.Panel {
        position = "absolute",
        left = 14,
        right = 14,
        top = 124,
        gap = 8,
        visible = false,
        pointerEvents = "box-none",
        children = subChildren,
    }

    backHubBtn = UI.Panel {
        position = "absolute",
        left = 20,
        right = 20,
        bottom = 18,
        visible = false,
        pointerEvents = "box-none",
        children = {
            Kit.Btn {
                text = "返回坊市",
                variant = "secondary",
                width = "100%",
                height = 44,
                fontSize = 13.5,
                onClick = function() switchView("hub") end,
            },
        },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.ImageCover(vg, "Textures/Scenes/public_auction_bg.png", 0, 0, w, h, 0.5)
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, h)
            nvgFillColor(vg, nvgRGBA(8, 10, 9, 178))
            nvgFill(vg)

            local titleMap = {
                hub = "宝匠坊市 · 择市交易",
                cert_agency = "鉴证中心 · 权威出证",
                metal_shop = "金银料行 · 购金银锭",
                rough_market = "毛料早市 · 每日三石",
                melee_shop = "配石辅料 · 碎钻宝石",
                mold_shop = "金工模具 · 浇铸定型",
            }
            local pw = min(w - 28, 344)
            local px = floor((w - pw) * 0.5)
            Draw.PlaqueBox(vg, px, 56, pw, 54, 10)
            Draw.TextFit(vg, w * 0.5, 73, titleMap[S.view or "hub"] or "宝匠坊市", pw - 20, 13.5, C.gold, "c", "m", "serif", "bold")
            local subHdr
            if S.view == "cert_agency" then
                subHdr = "常规鉴证定级 · 珍品大证认产地"
            else
                subHdr = string.format("金矿:%d 银矿:%d | 银:%d 金:%d 玫:%d 铂:%d",
                    Store.OreCount("gold"), Store.OreCount("silver"),
                    Store.IngotCount("silver"), Store.IngotCount("gold"), Store.IngotCount("rose"), Store.IngotCount("platinum"))
            end
            Draw.TextFit(
                vg, w * 0.5, 95,
                subHdr,
                pw - 18, 10.5, C.text2, "c", "m", "sans", "bold"
            )
        end,
    }

    page = UI.Panel {
        id = "marketHubPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = { canvas, topbar, hubGrid, subContainer, backHubBtn },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Economy.EnsureDaily()
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.022, 0.020, 0.018)
    local certPage = 1
    if data.pieceId then
        for idx, p in ipairs(certList()) do
            if p.id == data.pieceId then
                certPage = ceil(idx / 4)
                break
            end
        end
    end
    S = {
        view = data.view or "hub",
        hubPage = 1,
        certPage = certPage,
    }
    refreshAll()
end

function M.Update(_)
end

function M.Exit()
    PieceDetailModal.CloseConfirm()
    S = nil
end

function M.SwitchView(viewName)
    switchView(viewName)
end

return M
