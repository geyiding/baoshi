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
local BeadData = require("Data/BeadData")
local Pack = require("Core/Pack")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, ceil, sqrt, sin = math.floor, math.max, math.min, math.ceil, math.sqrt, math.sin

local refreshAll

-- 数据驱动摊位注册表：各街区节点与二级店铺共用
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

local STALL_BY_ID = {}
for _, st in ipairs(STALLS) do
    STALL_BY_ID[st.id] = st
end

local function countUnstrippedJade()
    local cnt = 0
    for _, r in ipairs(Store.state.warehouse or {}) do
        if type(r) == "table" and r.kind == "jade" and not r.preStripped then
            cnt = cnt + 1
        end
    end
    return cnt
end

local function jadeDistrictBadge()
    if ((Store.state.day or 1) % 7) == 0 then
        return "标王"
    end
    local cnt = countUnstrippedJade()
    return cnt > 0 and (tostring(cnt) .. "待解") or nil
end

local function craftDistrictBadge()
    local n = Store.OreCount()
    return n > 0 and (tostring(n) .. "待炼") or nil
end

local function certDistrictBadge()
    local st = STALL_BY_ID.cert_agency
    return st and st.badge and st.badge() or nil
end

local MAP_SCENES = {
    hub = {
        bg = "Textures/Scenes/market_map_bg.png",
        title = "宝匠坊市",
        hint = "点选街区 · 入市交易",
        showMetals = false,
        drawPins = false,
        nodes = {
            {
                id = "cert_agency",
                label = "鉴证中心",
                stallId = "cert_agency",
                badge = certDistrictBadge,
                u = 0.25, v = 0.20, uw = 0.54, vh = 0.22,
                pu = 0.50, pv = 0.185, tu = 0.51, tv = 0.29,
            },
            {
                id = "district_craft",
                label = "金工匠街",
                targetView = "district_craft",
                badge = craftDistrictBadge,
                u = 0.45, v = 0.39, uw = 0.50, vh = 0.26,
                pu = 0.75, pv = 0.395, tu = 0.71, tv = 0.53,
            },
            {
                id = "district_jade",
                label = "原石玉市",
                targetView = "district_jade",
                badge = jadeDistrictBadge,
                u = 0.09, v = 0.57, uw = 0.52, vh = 0.21,
                pu = 0.33, pv = 0.565, tu = 0.34, tv = 0.68,
            },
        },
    },
    district_jade = {
        bg = "Textures/Scenes/market_jade_yard_bg.png",
        title = "原石玉市",
        hint = "点选摊位 · 入场相石",
        showMetals = false,
        drawPins = true,
        nodes = {
            {
                id = "auction",
                label = "原石公盘",
                stallId = "auction",
                u = 0.31, v = 0.26, uw = 0.54, vh = 0.27,
                pu = 0.55, pv = 0.225, tu = 0.56, tv = 0.295,
            },
            {
                id = "public_cut",
                label = "公开解石",
                stallId = "public_cut",
                u = 0.08, v = 0.48, uw = 0.35, vh = 0.21,
                pu = 0.24, pv = 0.44, tu = 0.26, tv = 0.54,
            },
            {
                id = "rough_market",
                label = "毛料早市",
                stallId = "rough_market",
                u = 0.56, v = 0.57, uw = 0.36, vh = 0.20,
                pu = 0.73, pv = 0.545, tu = 0.73, tv = 0.61,
            },
        },
    },
    district_craft = {
        bg = "Textures/Scenes/market_craft_lane_bg.png",
        title = "金工匠街",
        hint = "点选店面 · 进铺交易",
        showMetals = true,
        drawPins = true,
        nodes = {
            {
                id = "refinery",
                label = "精炼金铺",
                stallId = "refinery",
                u = 0.09, v = 0.25, uw = 0.41, vh = 0.22,
                pu = 0.31, pv = 0.235, tu = 0.32, tv = 0.31,
            },
            {
                id = "metal_shop",
                label = "金银料行",
                stallId = "metal_shop",
                u = 0.53, v = 0.35, uw = 0.41, vh = 0.26,
                pu = 0.74, pv = 0.34, tu = 0.73, tv = 0.42,
            },
            {
                id = "melee_shop",
                label = "配石辅料",
                stallId = "melee_shop",
                u = 0.08, v = 0.50, uw = 0.42, vh = 0.27,
                pu = 0.27, pv = 0.49, tu = 0.29, tv = 0.57,
            },
            {
                id = "mold_shop",
                label = "金工模具",
                stallId = "mold_shop",
                u = 0.56, v = 0.61, uw = 0.38, vh = 0.26,
                pu = 0.73, pv = 0.61, tu = 0.75, tv = 0.68,
            },
        },
    },
}

local VALID_VIEWS = {
    hub = true,
    district_jade = true,
    district_craft = true,
    metal_shop = true,
    rough_market = true,
    melee_shop = true,
    mold_shop = true,
    cert_agency = true,
}

local PARENT_VIEW = {
    district_jade = "hub",
    district_craft = "hub",
    cert_agency = "hub",
    rough_market = "district_jade",
    metal_shop = "district_craft",
    melee_shop = "district_craft",
    mold_shop = "district_craft",
}

local TOP_BACK_TEXT = {
    hub = "大厅",
    district_jade = "回总图",
    district_craft = "回总图",
    cert_agency = "回总图",
    rough_market = "回玉市",
    metal_shop = "回匠街",
    melee_shop = "回匠街",
    mold_shop = "回匠街",
}

local SUB_BACK_TEXT = {
    rough_market = "返回玉市",
    metal_shop = "返回匠街",
    melee_shop = "返回匠街",
    mold_shop = "返回匠街",
    cert_agency = "返回坊市",
}

local SUB_BG = {
    rough_market = "Textures/Scenes/market_jade_yard_bg.png",
    metal_shop = "Textures/Scenes/market_craft_lane_bg.png",
    melee_shop = "Textures/Scenes/market_craft_lane_bg.png",
    mold_shop = "Textures/Scenes/market_craft_lane_bg.png",
    cert_agency = "Textures/Scenes/public_auction_bg.png",
}

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, subContainer, backHubBtn, backHubInnerBtn, oreRowPanel
local certNavRow, certPageLbl, certPrevBtn, certNextBtn, certEmptyLbl
local meleeTabRow, meleeTabMeleeBtn, meleeTabAccBtn, meleeTabBeadBtn
local beadNavRow, beadPageLbl, beadPrevBtn, beadNextBtn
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

local function switchView(viewName)
    if not S then return end
    S.view = (viewName and VALID_VIEWS[viewName]) and viewName or "hub"
    S.pressedId = nil
    S.tap = nil
    S.hotspots = {}
    S.lastPlaques = {}
    refreshAll()
end

local function goBack()
    if not S or S.view == "hub" then
        App.Goto("home", {})
    else
        switchView(PARENT_VIEW[S.view] or "hub")
    end
end

local function openNode(nodeId)
    if not S then return end
    local scene = MAP_SCENES[S.view or "hub"]
    if not scene then return end
    local target = nil
    for _, n in ipairs(scene.nodes) do
        if n.id == nodeId then
            target = n
            break
        end
    end
    if not target then return end
    Audio.Play("click", 0.72)
    if target.targetView then
        switchView(target.targetView)
        return
    end
    local st = STALL_BY_ID[target.stallId or target.id]
    if not st then return end
    if st.onOpen then
        st.onOpen()
    elseif st.view then
        switchView(st.view)
    end
end

refreshAll = function()
    if not S or not page then return end
    Economy.EnsureDaily()
    local v = S.view or "hub"
    local isMap = (MAP_SCENES[v] ~= nil)
    subContainer:SetVisible(not isMap)
    if backHubBtn then backHubBtn:SetVisible(not isMap) end
    if backHubInnerBtn and not isMap then
        backHubInnerBtn:SetText(SUB_BACK_TEXT[v] or "返回坊市")
    end
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText(TOP_BACK_TEXT[v] or "大厅")
    end

    if oreRowPanel then
        oreRowPanel:SetVisible(v == "metal_shop")
    end
    if meleeTabRow then
        meleeTabRow:SetVisible(v == "melee_shop")
    end
    if beadNavRow then
        beadNavRow:SetVisible(v == "melee_shop" and (S.meleeTab == "beads"))
    end
    if isMap then
        -- 俯视路线图画布每帧直读 Store.state，无需刷新卡片节点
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
        local tab = S.meleeTab or "melee"
        if meleeTabMeleeBtn then meleeTabMeleeBtn:SetActive(tab == "melee", "gold", false) end
        if meleeTabAccBtn then meleeTabAccBtn:SetActive(tab == "acc", "gold", false) end
        if meleeTabBeadBtn then meleeTabBeadBtn:SetActive(tab == "beads", "gold", false) end
        if tab == "beads" then
            local allItems = {}
            for _, bid in ipairs(BeadData.SHOP_BEADS or {}) do
                allItems[#allItems + 1] = { bId = bid }
            end
            for _, cid in ipairs(BeadData.SHOP_CORDS or {}) do
                allItems[#allItems + 1] = { cordId = cid }
            end
            local totalP = max(1, ceil(#allItems / 6))
            S.beadPage = max(1, min(totalP, S.beadPage or 1))
            if beadPageLbl then beadPageLbl:SetText(string.format("%d / %d 页", S.beadPage, totalP)) end
            if beadPrevBtn then beadPrevBtn:SetDisabled(S.beadPage <= 1) end
            if beadNextBtn then beadNextBtn:SetDisabled(S.beadPage >= totalP) end
            local offset = (S.beadPage - 1) * 6
            for i = 1, 6 do
                local row = meleeRows[i]
                local entry = allItems[offset + i]
                if row then
                    row.accId = nil
                    row.sp = nil
                    row.beadShopId = entry and entry.bId or nil
                    row.cordShopId = entry and entry.cordId or nil
                    if entry and entry.bId then
                        local def = BeadData.ORGANICS[entry.bId]
                        local cnt = 0
                        local sk = BeadData.StackKey(def)
                        for _, ex in ipairs(Store.state.beads or {}) do
                            if BeadData.StackKey(ex) == sk then cnt = cnt + (ex.qty or 0) end
                        end
                        row.title:SetText(string.format("%s · 存%d", def.name, cnt))
                        row.sub:SetText(def.sub or string.format("%d颗/包", def.packQty or 6))
                        row.btn:SetText(Kit.FmtMoney(def.packPrice or 800, "金"))
                        row.btn:SetDisabled((Store.state.money or 0) < (def.packPrice or 800))
                        row.root:SetVisible(true)
                    elseif entry and entry.cordId then
                        local cdef = BeadData.CordDef(entry.cordId)
                        local cnt = Store.CordCount(entry.cordId)
                        row.title:SetText(string.format("%s · 存%d条", cdef.name, cnt))
                        row.sub:SetText(string.format("%s · 加成+%d金", cdef.style or "手串编绳", cdef.bonus or 0))
                        row.btn:SetText(Kit.FmtMoney(cdef.price or 180, "金"))
                        row.btn:SetDisabled((Store.state.money or 0) < (cdef.price or 180))
                        row.root:SetVisible(true)
                    else
                        row.root:SetVisible(false)
                    end
                end
            end
        elseif tab == "acc" then
            local accList = MultiData.ACCESSORY_ORDER or {}
            for i = 1, 6 do
                local row = meleeRows[i]
                local accId = accList[i]
                if row then
                    row.beadShopId = nil
                    row.cordShopId = nil
                    if accId then
                        local def = MultiData.AccessoryDef(accId)
                        local cnt = (Store.state.accessories and Store.state.accessories[accId]) or 0
                        local cost = (def and def.price) or 3500
                        row.accId = accId
                        row.sp = nil
                        row.title:SetText(string.format("%s · 存%d", def and def.name or accId, cnt))
                        row.sub:SetText((def and def.note) or "高定镶饰辅料")
                        row.btn:SetText(Kit.FmtMoney(cost, "金"))
                        row.btn:SetDisabled((Store.state.money or 0) < cost)
                        row.root:SetVisible(true)
                    else
                        row.accId = nil
                        row.sp = nil
                        row.root:SetVisible(false)
                    end
                end
            end
        else
            local meleeList = MultiData.ORDER or { "diamond", "ruby", "sapphire", "emerald", "amethyst", "aquamarine" }
            for i = 1, 6 do
                local row = meleeRows[i]
                local sp = meleeList[i]
                if row then
                    row.beadShopId = nil
                    row.cordShopId = nil
                    if sp then
                        local cnt = MultiData.Count(Store.state, sp)
                        local cost = MultiData.PackCost(sp)
                        row.accId = nil
                        row.sp = sp
                        row.title:SetText(string.format("%s配石 · 存%d", MultiData.SHORT[sp] or sp, cnt))
                        row.sub:SetText(string.format("%d颗/包", MultiData.PACK))
                        row.btn:SetText(Kit.FmtMoney(cost, "金"))
                        row.btn:SetDisabled((Store.state.money or 0) < cost)
                        row.root:SetVisible(true)
                    else
                        row.accId = nil
                        row.sp = nil
                        row.root:SetVisible(false)
                    end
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
    topbar = Kit.Topbar {
        backText = "大厅",
        onBack = goBack,
    }

    -- 2. 二级商店视图：金银料行 / 毛料早市 / 配石辅料（固定高卡片，零跳变）
    metalRows = {}
    local subChildren = {}
    for i = 1, 4 do
        local row = { key = nil }
        local t = UI.Label { text = "金锭", fontSize = 14, fontFamily = "serif", fontWeight = "normal", fontColor = C.paper }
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
        local t = UI.Label { text = "毛料", fontSize = 14, fontFamily = "serif", fontWeight = "normal", fontColor = C.paper, whiteSpace = "nowrap" }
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

    meleeTabMeleeBtn = Kit.Btn {
        text = "碎钻配石",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 36,
        fontSize = 12,
        onClick = function()
            if S then
                S.meleeTab = "melee"
                Audio.Play("click", 0.6)
                refreshAll()
            end
        end,
    }
    meleeTabAccBtn = Kit.Btn {
        text = "高定辅料",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 36,
        fontSize = 12,
        onClick = function()
            if S then
                S.meleeTab = "acc"
                Audio.Play("click", 0.6)
                refreshAll()
            end
        end,
    }
    meleeTabBeadBtn = Kit.Btn {
        text = "散珠绳结",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 36,
        fontSize = 12,
        onClick = function()
            if S then
                S.meleeTab = "beads"
                S.beadPage = 1
                Audio.Play("click", 0.6)
                refreshAll()
            end
        end,
    }
    meleeTabRow = UI.Panel {
        width = "100%",
        height = 36,
        flexDirection = "row",
        gap = 6,
        visible = false,
        children = { meleeTabMeleeBtn, meleeTabAccBtn, meleeTabBeadBtn },
    }
    subChildren[#subChildren + 1] = meleeTabRow

    meleeRows = {}
    for i = 1, 6 do
        local row = { sp = nil, accId = nil, beadShopId = nil, cordShopId = nil }
        local t = UI.Label { text = "配石", fontSize = 13.5, fontFamily = "serif", fontWeight = "normal", fontColor = C.paper }
        local sub = UI.Label { text = "10颗/包", fontSize = 11, fontColor = C.text2 }
        local ico = Kit.Canvas {
            position = "relative", width = 38, height = 38, flexShrink = 0, pointerEvents = "none",
            onDraw = function(vg, _, _, cw, ch)
                if row.beadShopId then
                    local def = BeadData.ORGANICS[row.beadShopId]
                    if def then
                        if row.beadShopId == "spacer_lotus_gold" or row.beadShopId == "guru_gold" or row.beadShopId == "turquoise" then
                            Draw.ImageBox(vg, def.icon, cw * 0.5, ch * 0.5, 34, 34, 0, 1.0)
                        else
                            local rgb = def.rgb or { 0.9, 0.9, 0.9 }
                            local r0 = floor(min(255, rgb[1] * 255))
                            local g0 = floor(min(255, rgb[2] * 255))
                            local b0 = floor(min(255, rgb[3] * 255))
                            local cx, cy, rad = cw * 0.5, ch * 0.5, 14
                            if def.shape == "barrel" then
                                Draw.RoundRect(vg, cx - 14, cy - 10, 28, 20, 6, nvgRGBA(r0, g0, b0, 255), nvgRGBA(255, 244, 210, 110), 1.0)
                            else
                                local p = nvgRadialGradient and nvgRadialGradient(vg, cx - 4, cy - 4, 2, rad * 1.15, nvgRGBA(min(255, r0 + 75), min(255, g0 + 75), min(255, b0 + 75), 255), nvgRGBA(floor(r0 * 0.52), floor(g0 * 0.52), floor(b0 * 0.52), 255)) or nil
                                nvgBeginPath(vg)
                                nvgCircle(vg, cx, cy, rad)
                                if p then nvgFillPaint(vg, p) else nvgFillColor(vg, nvgRGBA(r0, g0, b0, 255)) end
                                nvgFill(vg)
                            end
                            nvgBeginPath(vg)
                            nvgCircle(vg, cx - 4, cy - 4.5, 3.2)
                            nvgFillColor(vg, nvgRGBA(255, 255, 255, 195))
                            nvgFill(vg)
                        end
                    end
                elseif row.cordShopId then
                    local cdef = BeadData.CordDef(row.cordShopId)
                    local rgb = cdef.rgb or { 0.8, 0.2, 0.2 }
                    local tc = (row.cordShopId == "red_silk") and nil
                        or nvgRGBA(floor(min(255, rgb[1] * 255)), floor(min(255, rgb[2] * 255)), floor(min(255, rgb[3] * 255)), 255)
                    Draw.ImageBox(vg, cdef.icon, cw * 0.5, ch * 0.5, 34, 34, 0, 1.0, tc)
                elseif row.accId then
                    local def = MultiData.AccessoryDef(row.accId)
                    if def and def.icon then
                        Draw.ImageBox(vg, def.icon, cw * 0.5, ch * 0.5, 34, 34, 0, 1.0)
                    end
                elseif row.sp then
                    local spDef = require("Data/Species").SPECIES[row.sp]
                    local tc = spDef and spDef.tint and nvgRGBA(
                        floor(min(255, spDef.tint[1] * 255)),
                        floor(min(255, spDef.tint[2] * 255)),
                        floor(min(255, spDef.tint[3] * 255)),
                        255
                    ) or nil
                    Draw.ImageBox(vg, "Textures/Cabinet/cut_round.png", cw * 0.5, ch * 0.5, 30, 30, 0, 1.0, tc)
                end
            end,
        }
        row.buy = function()
            if row.beadShopId then
                local def = BeadData.ORGANICS[row.beadShopId]
                local cost = (def and def.packPrice) or 800
                if not Economy.SpendMoney(cost, "购入" .. (def and def.name or "散珠")) then
                    Kit.ShowToast("金币不足", true)
                    return
                end
                local spec = BeadData.MakeOrganicBead(row.beadShopId)
                local qty = (def and def.packQty) or 6
                Store.AddBeads(spec, qty)
                Store.Flush()
                Audio.Play("coin")
                Kit.ShowToast(string.format("%s +%d颗", def.name, qty))
                refreshAll()
                return
            end
            if row.cordShopId then
                local cdef = BeadData.CordDef(row.cordShopId)
                local cost = cdef.price or 180
                if not Economy.SpendMoney(cost, "购入" .. cdef.name) then
                    Kit.ShowToast("金币不足", true)
                    return
                end
                Store.AddCord(row.cordShopId, 1)
                Store.Flush()
                Audio.Play("coin")
                Kit.ShowToast(string.format("购入 %s +1条", cdef.name))
                refreshAll()
                return
            end
            if row.accId then
                local def = MultiData.AccessoryDef(row.accId)
                local cost = (def and def.price) or 3500
                if not Economy.SpendMoney(cost, "购入" .. (def and def.name or "辅料")) then
                    Kit.ShowToast("金币不足", true)
                    return
                end
                Store.AddAccessory(row.accId, 1)
                Store.Flush()
                Audio.Play("coin")
                Kit.ShowToast("购入 " .. (def and def.name or "辅料"))
                refreshAll()
                return
            end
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
        end
        local b = Kit.Btn {
            text = "补一包",
            variant = "jade",
            width = 82,
            height = 36,
            fontSize = 12,
            onClick = row.buy,
        }
        row.title, row.sub, row.btn = t, sub, b
        row.root = Kit.SkinPanel {
            skin = "card", width = "100%", height = 56, padding = 8, visible = false,
            flexDirection = "row", alignItems = "center", gap = 8,
            children = { ico, UI.Panel { flexGrow = 1, flexShrink = 1, gap = 2, children = { t, sub } }, b },
        }
        meleeRows[i] = row
        subChildren[#subChildren + 1] = row.root
    end

    beadPrevBtn = Kit.Btn {
        text = "上页", variant = "secondary", width = 76, height = 34, fontSize = 12,
        onClick = function()
            if S and (S.beadPage or 1) > 1 then
                S.beadPage = S.beadPage - 1
                Audio.Play("click", 0.5)
                refreshAll()
            end
        end,
    }
    beadPageLbl = UI.Label { text = "1 / 2 页", fontSize = 12, fontColor = C.text2, flexGrow = 1, textAlign = "center" }
    beadNextBtn = Kit.Btn {
        text = "下页", variant = "secondary", width = 76, height = 34, fontSize = 12,
        onClick = function()
            if S then
                S.beadPage = (S.beadPage or 1) + 1
                Audio.Play("click", 0.5)
                refreshAll()
            end
        end,
    }
    beadNavRow = UI.Panel {
        width = "100%", height = 36, flexDirection = "row", alignItems = "center", gap = 8, visible = false,
        children = { beadPrevBtn, beadPageLbl, beadNextBtn },
    }
    subChildren[#subChildren + 1] = beadNavRow

    moldRows = {}
    for i = 1, 4 do
        local row = { moldId = nil }
        local t = UI.Label { text = "模具", fontSize = 14, fontFamily = "serif", fontWeight = "normal", fontColor = C.paper }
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
        text = "暂无可送检藏品",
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
        local t = UI.Label { text = "藏品", fontSize = 13.5, fontFamily = "serif", fontWeight = "normal", fontColor = C.paper, whiteSpace = "nowrap" }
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

    backHubInnerBtn = Kit.Btn {
        text = "返回坊市",
        variant = "secondary",
        width = "100%",
        height = 44,
        fontSize = 13.5,
        onClick = goBack,
    }
    backHubBtn = UI.Panel {
        position = "absolute",
        left = 20,
        right = 20,
        bottom = 18,
        visible = false,
        pointerEvents = "box-none",
        children = { backHubInnerBtn },
    }

    local function hitNodeId(x, y)
        if not S or not S.hotspots then return nil end
        for _, hs in ipairs(S.hotspots) do
            if x >= hs.x and x <= (hs.x + hs.w) and y >= hs.y and y <= (hs.y + hs.h) then
                return hs.id
            end
        end
        return nil
    end

    local canvas = Kit.Canvas {
        onDown = function(x, y)
            if not S or not MAP_SCENES[S.view or "hub"] then return end
            local id = hitNodeId(x, y)
            S.tap = { x = x, y = y, id = id }
            S.pressedId = id
        end,
        onMove = function(x, y)
            if S and S.tap and sqrt((x - S.tap.x) ^ 2 + (y - S.tap.y) ^ 2) > 16 then
                S.pressedId = nil
            end
        end,
        onUp = function(x, y)
            if not S then return end
            local tp = S.tap
            S.tap = nil
            S.pressedId = nil
            if not tp or not MAP_SCENES[S.view or "hub"] then return end
            if sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) <= 16 then
                local id = hitNodeId(x, y)
                if id and id == tp.id then
                    openNode(id)
                end
            end
        end,
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            S.lastCanvasSize = { w = w, h = h }
            local v = S.view or "hub"
            local scene = MAP_SCENES[v]

            if scene then
                local ox, oy, dw, dh = Draw.ImageCover(vg, scene.bg, 0, 0, w, h, 0.50)

                -- 顶部柔暗渐变，保障顶栏与横匾识读清晰
                if nvgLinearGradient then
                    local topGrad = nvgLinearGradient(vg, 0, 0, 0, 108, nvgRGBA(8, 12, 11, 200), nvgRGBA(8, 12, 11, 0))
                    nvgBeginPath(vg)
                    nvgRect(vg, 0, 0, w, 108)
                    nvgFillPaint(vg, topGrad)
                    nvgFill(vg)
                end

                -- 顶部标题横匾
                if not scene.showMetals then
                    local hpw, hph = 172, 38
                    local hpx = floor((w - hpw) * 0.5)
                    local hpy = 56
                    local lineW = max(16, min(48, hpx - 18))
                    local cy = hpy + hph * 0.5
                    local dL = hpx - 6
                    local dR = hpx + hpw + 6
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, dL - lineW, cy)
                    nvgLineTo(vg, dL, cy)
                    nvgMoveTo(vg, dR, cy)
                    nvgLineTo(vg, dR + lineW, cy)
                    nvgStrokeColor(vg, nvgRGBA(218, 188, 128, 165))
                    nvgStrokeWidth(vg, 1.0)
                    nvgStroke(vg)

                    for _, dx in ipairs({ dL, dR }) do
                        nvgBeginPath(vg)
                        nvgMoveTo(vg, dx, cy - 3.5)
                        nvgLineTo(vg, dx + 3.5, cy)
                        nvgLineTo(vg, dx, cy + 3.5)
                        nvgLineTo(vg, dx - 3.5, cy)
                        nvgClosePath(vg)
                        nvgFillColor(vg, nvgRGBA(223, 193, 134, 210))
                        nvgFill(vg)
                    end

                    Draw.RoundRect(vg, hpx + 2, hpy + 3, hpw - 4, hph - 2, 8, nvgRGBA(0, 0, 0, 135))
                    Draw.NineSlice(vg, "Textures/UI/btn_ink.png", hpx, hpy, hpw, hph, { dstX = 12, dstY = 12, srcX = 28, srcY = 26 }, 0.98)
                    Draw.TextFit(vg, w * 0.5, cy, scene.title, hpw - 24, 17, C.gold, "c", "m", "serif", "normal", 2.0)
                else
                    local hpw = min(w - 28, 332)
                    local hph = 52
                    local hpx = floor((w - hpw) * 0.5)
                    local hpy = 56
                    Draw.PlaqueBox(vg, hpx, hpy, hpw, hph, 10)
                    Draw.TextFit(vg, w * 0.5, hpy + 18, scene.title, hpw - 20, 15, C.gold, "c", "m", "serif", "normal", 2.0)
                    local subHdr = string.format("金矿:%d 银矿:%d | 银:%d 金:%d 玫:%d 铂:%d",
                        Store.OreCount("gold"), Store.OreCount("silver"),
                        Store.IngotCount("silver"), Store.IngotCount("gold"), Store.IngotCount("rose"), Store.IngotCount("platinum"))
                    Draw.TextFit(vg, w * 0.5, hpy + 39, subHdr, hpw - 18, 10.5, C.text2, "c", "m", "sans", "normal")
                end

                local minY = scene.showMetals and 118 or 106
                local maxY = h - 50
                local pulse = 0.5 + 0.5 * sin((S.pulseT or 0) * 2.8)
                local plaqueHits, buildingHits, plaquesOut = {}, {}, {}

                for _, node in ipairs(scene.nodes) do
                    local btxt = nil
                    if node.badge then
                        btxt = node.badge()
                    elseif node.stallId then
                        local st = STALL_BY_ID[node.stallId]
                        if st and st.badge then btxt = st.badge() end
                    end
                    local hasBadge = (btxt ~= nil and btxt ~= "")
                    local isPressed = (S.pressedId == node.id)
                    local tx = ox + dw * node.tu
                    local ty = oy + dh * node.tv

                    if (isPressed or hasBadge) and nvgRadialGradient then
                        local rad = isPressed and 54 or (30 + pulse * 10)
                        local alpha = isPressed and 130 or floor(40 + pulse * 36)
                        local gp = nvgRadialGradient(vg, tx, ty, 3, rad, nvgRGBA(232, 198, 122, alpha), nvgRGBA(232, 198, 122, 0))
                        nvgBeginPath(vg)
                        nvgCircle(vg, tx, ty, rad)
                        nvgFillPaint(vg, gp)
                        nvgFill(vg)
                    end

                    local pw = node.pw or 110
                    local ph = 34
                    local px = floor(max(10, min(w - pw - (hasBadge and 14 or 10), ox + dw * node.pu - pw * 0.5)))
                    local py = floor(max(minY + (hasBadge and 11 or 0), min(maxY - ph, oy + dh * node.pv - ph * 0.5)))

                    if scene.drawPins then
                        local ax = px + pw * 0.5
                        local ay = (ty >= py + ph * 0.5) and (py + ph - 3) or (py + 3)
                        local dist = sqrt((tx - ax) ^ 2 + (ty - ay) ^ 2)
                        if dist > 12 then
                            nvgSave(vg)
                            if nvgLineCap and NVG_ROUND then nvgLineCap(vg, NVG_ROUND) end
                            local function strokePtr(col, lw)
                                nvgBeginPath(vg)
                                nvgMoveTo(vg, ax, ay)
                                nvgLineTo(vg, tx, ty)
                                nvgStrokeColor(vg, col)
                                nvgStrokeWidth(vg, lw)
                                nvgStroke(vg)
                            end
                            strokePtr(nvgRGBA(10, 14, 12, 195), 2.6)
                            strokePtr(nvgRGBA(226, 200, 144, 232), 1.25)
                            nvgRestore(vg)
                        end
                        if not Draw.ImageBox(vg, "Textures/UI/pin_jade_gold.png", tx, ty, 18, 18, 0, 1.0) then
                            nvgBeginPath(vg)
                            nvgCircle(vg, tx, ty, 4)
                            nvgFillColor(vg, Theme.Nvg(C.jade, 255))
                            nvgFill(vg)
                        end
                    end

                    Draw.RoundRect(vg, px + 2, py + 4, pw - 4, ph - 2, 7, nvgRGBA(0, 0, 0, 130))
                    if isPressed then
                        Draw.NineSlice(vg, "Textures/UI/btn_ink_active.png", px, py + 1, pw, ph, { dstX = 15, dstY = 13, srcX = 40, srcY = 36 }, 1.0)
                    else
                        Draw.NineSlice(vg, "Textures/UI/btn_ink.png", px, py, pw, ph, { dstX = 12, dstY = 12, srcX = 28, srcY = 26 }, 0.98)
                    end
                    Draw.TextFit(vg, px + pw * 0.5, py + ph * 0.5 + (isPressed and 1 or 0), node.label, pw - 16, 14.5, C.gold, "c", "m", "serif", "normal", 1.2)

                    local bx, by, bw, bh
                    if hasBadge then
                        bw = floor(max(38, min(64, Draw.MeasureWidth(vg, btxt, 10.5, "sans", "normal") + 14)))
                        bh = 17
                        bx = floor(min(w - bw - 4, px + pw - bw + 6))
                        by = floor(max(4, py - 11))
                        if btxt == "标王" then
                            Draw.RoundRect(vg, bx, by, bw, bh, 5, nvgRGBA(218, 178, 92, 248), nvgRGBA(255, 242, 200, 235), 1.0)
                            Draw.Text(vg, bx + bw * 0.5, by + bh * 0.5, btxt, 10.5, { 26, 22, 16, 255 }, "c", "m", "sans", "normal")
                        else
                            Draw.RoundRect(vg, bx, by, bw, bh, 5, Theme.Nvg(C.cinnabar, 244), nvgRGBA(244, 214, 158, 220), 1.0)
                            Draw.Text(vg, bx + bw * 0.5, by + bh * 0.5, btxt, 10.5, C.paper, "c", "m", "sans", "normal")
                        end
                    end

                    plaquesOut[#plaquesOut + 1] = {
                        id = node.id, label = node.label, badge = btxt,
                        x = px, y = py, w = pw, h = ph,
                        bx = bx, by = by, bw = bw, bh = bh,
                    }
                    plaqueHits[#plaqueHits + 1] = { id = node.id, x = px - 2, y = py - 2, w = pw + 4, h = ph + 4 }

                    local hx = max(0, ox + dw * node.u)
                    local hy = max(minY - 8, oy + dh * node.v)
                    local hx2 = min(w, ox + dw * (node.u + node.uw))
                    local hy2 = min(h - 44, oy + dh * (node.v + node.vh))
                    if hx2 > hx + 8 and hy2 > hy + 8 then
                        buildingHits[#buildingHits + 1] = { id = node.id, x = hx, y = hy, w = hx2 - hx, h = hy2 - hy }
                    end
                end

                local mergedHits = {}
                for _, hRec in ipairs(plaqueHits) do mergedHits[#mergedHits + 1] = hRec end
                for _, hRec in ipairs(buildingHits) do mergedHits[#mergedHits + 1] = hRec end
                S.hotspots = mergedHits
                S.lastPlaques = plaquesOut

                -- 底部极窄指引条
                local barH = 42
                local barY = h - barH
                nvgBeginPath(vg)
                nvgRect(vg, 0, barY, w, barH)
                nvgFillColor(vg, nvgRGBA(14, 18, 17, 226))
                nvgFill(vg)
                nvgBeginPath(vg)
                nvgMoveTo(vg, 0, barY)
                nvgLineTo(vg, w, barY)
                nvgStrokeColor(vg, nvgRGBA(214, 182, 122, 150))
                nvgStrokeWidth(vg, 1.0)
                nvgStroke(vg)
                Draw.TextFit(vg, w * 0.5, barY + barH * 0.5, scene.hint, w - 32, 13, C.gold, "c", "m", "serif", "normal", 1.2)
                return
            end

            S.hotspots = {}
            S.lastPlaques = {}
            Draw.ImageCover(vg, SUB_BG[v] or "Textures/Scenes/public_auction_bg.png", 0, 0, w, h, 0.5)
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, h)
            nvgFillColor(vg, nvgRGBA(8, 10, 9, 178))
            nvgFill(vg)

            local titleMap = {
                cert_agency = "鉴证中心 · 权威出证",
                metal_shop = "金银料行 · 购金银锭",
                rough_market = "毛料早市 · 每日三石",
                melee_shop = "配石辅料 · 碎钻宝石",
                mold_shop = "金工模具 · 浇铸定型",
            }
            local pw = min(w - 28, 344)
            local px = floor((w - pw) * 0.5)
            Draw.PlaqueBox(vg, px, 56, pw, 54, 10)
            Draw.TextFit(vg, w * 0.5, 73, titleMap[v] or "宝匠坊市", pw - 20, 13.5, C.gold, "c", "m", "serif", "normal")
            local subHdr
            if v == "cert_agency" then
                subHdr = "常规鉴证定级 · 珍品大证认产地"
            else
                subHdr = string.format("金矿:%d 银矿:%d | 银:%d 金:%d 玫:%d 铂:%d",
                    Store.OreCount("gold"), Store.OreCount("silver"),
                    Store.IngotCount("silver"), Store.IngotCount("gold"), Store.IngotCount("rose"), Store.IngotCount("platinum"))
            end
            Draw.TextFit(
                vg, w * 0.5, 95,
                subHdr,
                pw - 18, 10.5, C.text2, "c", "m", "sans", "normal"
            )
        end,
    }

    page = UI.Panel {
        id = "marketHubPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = { canvas, topbar, subContainer, backHubBtn },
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
    local initView = (data.view and VALID_VIEWS[data.view]) and data.view or "hub"
    S = {
        view = initView,
        meleeTab = data.meleeTab or "melee",
        beadPage = 1,
        certPage = certPage,
        pulseT = 0,
        hotspots = {},
        lastPlaques = {},
    }
    refreshAll()
end

function M.Update(dt)
    if S then
        S.pulseT = (S.pulseT or 0) + (tonumber(dt) or 0)
    end
end

function M.Exit()
    PieceDetailModal.CloseConfirm()
    S = nil
end

function M.SwitchView(viewName)
    switchView(viewName)
end

function M._GetQa()
    return {
        S = S,
        switchView = switchView,
        openNode = openNode,
        goBack = goBack,
        topbar = topbar,
        backHubInnerBtn = backHubInnerBtn,
        meleeRows = meleeRows,
        meleeTabBeadBtn = meleeTabBeadBtn,
        Economy = Economy,
    }
end

return M
