-- 珠宝坊市中心（可扩展配置表驱动架构）：原石公盘 / 公开解石 / 收购 / 金银料行 / 配石辅料
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local PieceDetailModal = require("Gui/PieceDetailModal")
local RoughAppraiseModal = require("Gui/RoughAppraiseModal")
local Warehouse = require("Gui/Warehouse")
local VaultCatalog = require("Core/VaultCatalog")
local RoughTrade = require("Core/RoughTrade")
local CertData = require("Data/CertData")
local Judge = require("Core/Judge")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Config = require("Config")
local Species = require("Data/Species")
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
local function countBuybackSellable()
    local st = Store.state
    if not st then return 0 end
    local cnt = 0
    for _, p in ipairs(st.pieces or {}) do
        if type(p) == "table" and not p.master then cnt = cnt + 1 end
    end
    for _, r in ipairs(st.warehouse or {}) do
        if type(r) == "table" and r.kind ~= "curio" then cnt = cnt + 1 end
    end
    cnt = cnt + #(st.jadeSlabs or {}) + #(st.looseGems or {}) + #(st.rawOres or {})
    cnt = cnt + Store.TotalIngots() + #(st.beads or {})
    for _, cid in ipairs(BeadData.CORD_ORDER or {}) do
        if cid ~= "elastic" and Store.CordCount(cid) > 0 then cnt = cnt + 1 end
    end
    for _, spk in ipairs(MultiData.ORDER or {}) do
        if MultiData.Count(st, spk) > 0 then cnt = cnt + 1 end
    end
    for _, aid in ipairs(MultiData.ACCESSORY_ORDER or {}) do
        if (st.accessories and (st.accessories[aid] or 0) > 0) then cnt = cnt + 1 end
    end
    return cnt
end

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
                Kit.ShowToast("暂无玉石毛料，可下矿或去公盘购料", true)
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
        id = "rough_sell",
        title = "收购",
        sub = "全品收购 · 行家议价",
        icon = "Textures/Rough/stall_gem_matrix.png",
        badge = function()
            local cnt = countBuybackSellable()
            return cnt > 0 and (tostring(cnt) .. "待售") or nil
        end,
        view = "buyback_shop",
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
                id = "rough_sell",
                label = "收购",
                stallId = "rough_sell",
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
    melee_shop = true,
    mold_shop = true,
    cert_agency = true,
    buyback_shop = true,
}

local PARENT_VIEW = {
    district_jade = "hub",
    district_craft = "hub",
    cert_agency = "hub",
    buyback_shop = "district_jade",
    metal_shop = "district_craft",
    melee_shop = "district_craft",
    mold_shop = "district_craft",
}

local TOP_BACK_TEXT = {
    hub = "大厅",
    district_jade = "回总图",
    district_craft = "回总图",
    cert_agency = "回总图",
    buyback_shop = "回玉市",
    metal_shop = "回匠街",
    melee_shop = "回匠街",
    mold_shop = "回匠街",
}

local SUB_BACK_TEXT = {
    buyback_shop = "返回玉市",
    metal_shop = "返回匠街",
    melee_shop = "返回匠街",
    mold_shop = "返回匠街",
    cert_agency = "返回坊市",
}

local SUB_BG = {
    buyback_shop = "Textures/Scenes/market_jade_yard_bg.png",
    metal_shop = "Textures/Scenes/market_craft_lane_bg.png",
    melee_shop = "Textures/Scenes/market_craft_lane_bg.png",
    mold_shop = "Textures/Scenes/market_craft_lane_bg.png",
    cert_agency = "Textures/Scenes/public_auction_bg.png",
}

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, subContainer, backHubBtn, backHubInnerBtn
local shopTitleLbl, shopCountLbl, shopMetaLbl
local meleeTabRow, meleeTabMeleeBtn, meleeTabAccBtn, meleeTabBeadBtn
local buybackTabRow
local buybackTabBtns = {}
local shopPrevBtn, shopPageLbl, shopNextBtn
local shopDetailTitleLbl, shopDetailMetaLbl, shopDetailSubLbl, shopAct1Btn, shopAct2Btn

local function certList()
    local out = {}
    for _, p in ipairs(Store.state.pieces or {}) do
        if not p.master then out[#out + 1] = p end
    end
    return out
end

local function drawBeadVisual(vg, def, cx, cy, rad)
    if not def then return end
    if def.id == "spacer_lotus_gold" or def.id == "guru_gold" or def.id == "turquoise" then
        Draw.ImageBox(vg, def.icon, cx, cy, rad * 2.2, rad * 2.2, 0, 1.0)
        return
    end
    local rgb = def.rgb or { 0.9, 0.9, 0.9 }
    local r0 = floor(min(255, rgb[1] * 255))
    local g0 = floor(min(255, rgb[2] * 255))
    local b0 = floor(min(255, rgb[3] * 255))
    if def.shape == "barrel" then
        Draw.RoundRect(vg, cx - rad * 0.95, cy - rad * 0.68, rad * 1.9, rad * 1.36, 6, nvgRGBA(r0, g0, b0, 255), nvgRGBA(255, 244, 210, 110), 1.0)
    else
        local p = nvgRadialGradient and nvgRadialGradient(vg, cx - rad * 0.25, cy - rad * 0.25, 2, rad * 1.15, nvgRGBA(min(255, r0 + 75), min(255, g0 + 75), min(255, b0 + 75), 255), nvgRGBA(floor(r0 * 0.52), floor(g0 * 0.52), floor(b0 * 0.52), 255)) or nil
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, rad)
        if p then nvgFillPaint(vg, p) else nvgFillColor(vg, nvgRGBA(r0, g0, b0, 255)) end
        nvgFill(vg)
    end
    nvgBeginPath(vg)
    nvgCircle(vg, cx - rad * 0.26, cy - rad * 0.3, max(2.2, rad * 0.22))
    nvgFillColor(vg, nvgRGBA(255, 255, 255, 195))
    nvgFill(vg)
end

local function drawShopItemVisual(vg, it, cx, cy, sz)
    if not it then return end
    if it.kind == "metal" then
        local def = MetalData.IngotDef(it.key)
        local tc = def.tint or { 1, 1, 1 }
        local tint = (it.key == "gold") and nil or nvgRGBA(floor(tc[1] * 255), floor(tc[2] * 255), floor(tc[3] * 255), 255)
        Draw.ImageBox(vg, def.icon, cx, cy, sz, sz, 0, 1.0, tint)
    elseif it.kind == "melee" then
        local spDef = Species.SPECIES[it.sp]
        local tc = spDef and spDef.tint and nvgRGBA(
            floor(min(255, spDef.tint[1] * 255)),
            floor(min(255, spDef.tint[2] * 255)),
            floor(min(255, spDef.tint[3] * 255)),
            255
        ) or nil
        Draw.ImageBox(vg, "Textures/Cabinet/cut_round.png", cx, cy, sz * 0.86, sz * 0.86, 0, 1.0, tc)
    elseif it.kind == "acc" then
        local def = MultiData.AccessoryDef(it.accId)
        if def and def.icon then
            Draw.ImageBox(vg, def.icon, cx, cy, sz * 0.9, sz * 0.9, 0, 1.0)
        end
    elseif it.kind == "bead" then
        drawBeadVisual(vg, BeadData.ORGANICS[it.beadShopId], cx, cy, sz * 0.36)
    elseif it.kind == "cord" then
        local cdef = BeadData.CordDef(it.cordShopId)
        local rgb = cdef.rgb or { 0.8, 0.2, 0.2 }
        local tc = (it.cordShopId == "red_silk") and nil
            or nvgRGBA(floor(min(255, rgb[1] * 255)), floor(min(255, rgb[2] * 255)), floor(min(255, rgb[3] * 255)), 255)
        Draw.ImageBox(vg, cdef.icon, cx, cy, sz * 0.9, sz * 0.9, 0, 1.0, tc)
    elseif it.kind == "mold" then
        local mld = MetalData.MoldDef(it.moldId)
        Draw.ImageBox(vg, mld.icon, cx, cy, sz, sz, 0, 1.0)
    elseif it.kind == "cert" and it.piece then
        PieceIcon2D.Draw(vg, it.piece, cx, cy, sz * 0.96, sz * 0.96)
    elseif it.kind == "buyback" and it.vaultEntry then
        VaultCatalog.DrawItemThumb(vg, it.vaultEntry, cx, cy, sz * 0.96)
    end
end

local function buildShopItems(v)
    local out = {}
    local money = floor(Store.state.money or 0)
    if v == "metal_shop" then
        for _, mk in ipairs(MetalData.INGOT_ORDER) do
            local def = MetalData.IngotDef(mk)
            local own = Store.IngotCount(mk)
            local price = MetalData.ShopPrice(mk)
            out[#out + 1] = {
                kind = "metal",
                key = mk,
                title = string.format("%s · 存%d", def.name, own),
                sub = string.format("%s · %s元/锭", def.purity, Kit.FmtMoney(price)),
                badge = own > 0 and ("×" .. own) or nil,
                act1Text = "去炼金铺",
                act1Variant = "secondary",
                act1Fn = function() App.Goto("refinery", {}) end,
                act2Text = Kit.FmtMoney(price, "元"),
                act2Variant = "gold",
                act2Disabled = (money < price),
                act2Fn = function()
                    if not Economy.SpendMoney(price, "市购" .. def.name) then
                        Kit.ShowToast("资金不足", true)
                        return
                    end
                    Store.AddIngot(mk, 1)
                    Store.Flush()
                    Audio.Play("coin")
                    Kit.ShowToast("购入 " .. def.name .. " +1")
                    refreshAll()
                end,
            }
        end
    elseif v == "melee_shop" then
        local tab = (S and S.meleeTab) or "melee"
        if tab == "acc" then
            for _, accId in ipairs(MultiData.ACCESSORY_ORDER or {}) do
                local def = MultiData.AccessoryDef(accId)
                local cnt = (Store.state.accessories and Store.state.accessories[accId]) or 0
                local cost = (def and def.price) or 3500
                out[#out + 1] = {
                    kind = "acc",
                    accId = accId,
                    title = string.format("%s · 存%d", def and def.name or accId, cnt),
                    sub = (def and def.note) or "高定镶饰辅料",
                    badge = cnt > 0 and ("×" .. cnt) or nil,
                    act2Text = Kit.FmtMoney(cost, "元"),
                    act2Variant = "jade",
                    act2Disabled = (money < cost),
                    act2Fn = function()
                        if not Economy.SpendMoney(cost, "购入" .. (def and def.name or "辅料")) then
                            Kit.ShowToast("资金不足", true)
                            return
                        end
                        Store.AddAccessory(accId, 1)
                        Store.Flush()
                        Audio.Play("coin")
                        Kit.ShowToast("购入 " .. (def and def.name or "辅料"))
                        refreshAll()
                    end,
                }
            end
        elseif tab == "beads" then
            for _, bid in ipairs(BeadData.SHOP_BEADS or {}) do
                local def = BeadData.ORGANICS[bid]
                if def then
                    local cnt = 0
                    local sk = BeadData.StackKey(def)
                    for _, ex in ipairs(Store.state.beads or {}) do
                        if BeadData.StackKey(ex) == sk then cnt = cnt + (ex.qty or 0) end
                    end
                    local cost = def.packPrice or 800
                    local qty = def.packQty or 6
                    out[#out + 1] = {
                        kind = "bead",
                        beadShopId = bid,
                        title = string.format("%s · 存%d", def.name, cnt),
                        sub = def.sub or string.format("%d颗/包", qty),
                        badge = cnt > 0 and ("×" .. cnt) or nil,
                        act2Text = Kit.FmtMoney(cost, "元"),
                        act2Variant = "jade",
                        act2Disabled = (money < cost),
                        act2Fn = function()
                            if not Economy.SpendMoney(cost, "购入" .. def.name) then
                                Kit.ShowToast("资金不足", true)
                                return
                            end
                            Store.AddBeads(BeadData.MakeOrganicBead(bid), qty)
                            Store.Flush()
                            Audio.Play("coin")
                            Kit.ShowToast(string.format("%s +%d颗", def.name, qty))
                            refreshAll()
                        end,
                    }
                end
            end
            for _, cid in ipairs(BeadData.SHOP_CORDS or {}) do
                local cdef = BeadData.CordDef(cid)
                local cnt = Store.CordCount(cid)
                local cost = cdef.price or 180
                out[#out + 1] = {
                    kind = "cord",
                    cordShopId = cid,
                    title = string.format("%s · 存%d条", cdef.name, cnt),
                    sub = string.format("%s · 加成+%d元", cdef.style or "手串编绳", cdef.bonus or 0),
                    badge = cnt > 0 and ("×" .. cnt) or nil,
                    act2Text = Kit.FmtMoney(cost, "元"),
                    act2Variant = "jade",
                    act2Disabled = (money < cost),
                    act2Fn = function()
                        if not Economy.SpendMoney(cost, "购入" .. cdef.name) then
                            Kit.ShowToast("资金不足", true)
                            return
                        end
                        Store.AddCord(cid, 1)
                        Store.Flush()
                        Audio.Play("coin")
                        Kit.ShowToast(string.format("购入 %s +1条", cdef.name))
                        refreshAll()
                    end,
                }
            end
        else
            for _, sp in ipairs(MultiData.ORDER or { "diamond", "ruby", "sapphire", "emerald", "amethyst", "aquamarine" }) do
                local cnt = MultiData.Count(Store.state, sp)
                local cost = MultiData.PackCost(sp)
                out[#out + 1] = {
                    kind = "melee",
                    sp = sp,
                    title = string.format("%s配石 · 存%d", MultiData.SHORT[sp] or sp, cnt),
                    sub = string.format("%d颗/包", MultiData.PACK),
                    badge = cnt > 0 and ("×" .. cnt) or nil,
                    act2Text = Kit.FmtMoney(cost, "元"),
                    act2Variant = "jade",
                    act2Disabled = (money < cost),
                    act2Fn = function()
                        if not Economy.SpendMoney(cost, "购入配石") then
                            Kit.ShowToast("资金不足", true)
                            return
                        end
                        MultiData.Add(Store.state, sp, MultiData.PACK)
                        Store.Flush()
                        Audio.Play("coin")
                        Kit.ShowToast(string.format("%s +%d颗", MultiData.SHORT[sp] or "", MultiData.PACK))
                        refreshAll()
                    end,
                }
            end
        end
    elseif v == "mold_shop" then
        for _, mid in ipairs(MetalData.MOLD_ORDER) do
            local mld = MetalData.MoldDef(mid)
            local owned = Store.HasMold(mid)
            local cost = mld.price or 0
            out[#out + 1] = {
                kind = "mold",
                moldId = mid,
                title = mld.name,
                sub = string.format("%s · %s", mld.patternName, owned and "可无限浇铸" or (Kit.FmtMoney(cost) .. "元解锁")),
                badge = owned and "已购" or nil,
                act2Text = owned and "已拥有" or Kit.FmtMoney(cost, "元"),
                act2Variant = "gold",
                act2Disabled = owned or (money < cost),
                act2Fn = function()
                    if Store.HasMold(mid) then return end
                    if not Economy.SpendMoney(cost, "购入" .. mld.name) then
                        Kit.ShowToast("资金不足", true)
                        return
                    end
                    Store.UnlockMold(mid)
                    Store.Flush()
                    Audio.Play("coin", 0.9)
                    Kit.ShowToast("购入 " .. mld.name)
                    refreshAll()
                end,
            }
        end
    elseif v == "cert_agency" then
        local function issueTier(target, tier)
            if not target then return end
            PieceDetailModal.OpenCertConfirm(target, tier, function()
                local ok, res, fee, oldP, newP = Economy.IssueCertificate(target, tier)
                if not ok then
                    Kit.ShowToast(tostring(res), true)
                    return
                end
                Audio.Play("stamp")
                Audio.Play("sparkle")
                refreshAll()
                local msg
                if not res.authentic then
                    msg = "检出处理货！-" .. Kit.FmtMoney(fee, "元")
                elseif (newP or 0) > (oldP or 0) then
                    msg = string.format("出证！估价%s→%s元", Kit.FmtMoney(oldP), Kit.FmtMoney(newP))
                else
                    msg = "出证！-" .. Kit.FmtMoney(fee, "元")
                end
                Kit.ShowToast(msg, not res.authentic)
                PieceDetailModal.Open(target, {})
            end)
        end
        for _, p in ipairs(certList()) do
            local cert = type(p.cert) == "table" and p.cert or nil
            local stdFee = CertData.Fee(p, "std")
            local orgFee = CertData.Fee(p, "origin")
            local canOrg = CertData.CanIssueOrigin(p)
            local sub, act1T, act1V, act1Dis, act1Fn, act2T, act2V, act2Dis, act2Fn
            if not cert then
                sub = canOrg and string.format("常规%s元 · 大证%s元", Kit.FmtMoney(stdFee), Kit.FmtMoney(orgFee))
                    or ("常规鉴证需 " .. Kit.FmtMoney(stdFee, "元"))
                act1T, act1V, act1Dis, act1Fn = "常规", "jade", (money < stdFee), function() issueTier(p, "std") end
                if canOrg then
                    act2T, act2V, act2Dis, act2Fn = "大证", "gold", (money < orgFee), function() issueTier(p, "origin") end
                end
            elseif cert.authentic == false then
                sub = string.format("非天然 · %s", cert.conclusion or "处理货")
                act2T, act2V, act2Dis, act2Fn = "看报告", "danger", false, function()
                    Audio.Play("click")
                    PieceDetailModal.Open(p, {})
                end
            elseif cert.tier == "std" and canOrg then
                sub = "已出常规证 · 补" .. Kit.FmtMoney(orgFee) .. "元升大证"
                act1T, act1V, act1Dis, act1Fn = "看证", "secondary", false, function()
                    Audio.Play("click")
                    PieceDetailModal.Open(p, {})
                end
                act2T, act2V, act2Dis, act2Fn = "升大证", "gold", (money < orgFee), function() issueTier(p, "origin") end
            else
                sub = string.format("%s · %s", cert.code or "", cert.badge or "天然")
                act2T, act2V, act2Dis, act2Fn = "看证书", "gold", false, function()
                    Audio.Play("click")
                    PieceDetailModal.Open(p, {})
                end
            end
            out[#out + 1] = {
                kind = "cert",
                piece = p,
                seal = cert and ((cert.authentic == false) and "red" or "gold") or nil,
                title = p.name or "展柜藏品",
                meta = VaultCatalog.PieceMetaLine(p, { hideCert = true }),
                sub = sub,
                act1Text = act1T,
                act1Variant = act1V,
                act1Disabled = act1Dis,
                act1Fn = act1Fn,
                act2Text = act2T,
                act2Variant = act2V,
                act2Disabled = act2Dis,
                act2Fn = act2Fn,
            }
        end
    elseif v == "buyback_shop" then
        Store.DepositHaulToWarehouse()
        local tab = (S and S.buybackTab) or "pieces"
        local st = Store.state or {}
        local function addBuybackEntry(asset, thumb, badge, subTxt, onSelfOpenFn, metaTxt)
            local info = RoughTrade.AssetBaseValue(asset)
            if not info then return end
            asset.thumb = thumb
            local canFree = RoughTrade.CanFreeRefreshBuyback()
            out[#out + 1] = {
                kind = "buyback",
                vaultEntry = thumb,
                badge = badge,
                seal = (asset.kind == "piece" and asset.piece and thumb.certAuth) or nil,
                title = info.label,
                meta = metaTxt,
                sub = subTxt or info.colorHint,
                act1Text = canFree and "免费换客" or "今日已换",
                act1Variant = canFree and "secondary" or "ghost",
                act1Disabled = not canFree,
                act1Fn = function()
                    if not RoughTrade.UseFreeRefreshBuyback() then
                        Kit.ShowToast("今日免费换客已用完，明日自动换新")
                        return
                    end
                    Audio.Play("click", 0.72)
                    Kit.ShowToast("已换来两位新买家")
                    refreshAll()
                end,
                act2Text = "询价出手",
                act2Variant = "gold",
                act2Disabled = false,
                act2Fn = function()
                    Audio.Play("click", 0.65)
                    RoughAppraiseModal.Open({
                        asset = asset,
                        rough = asset.rough,
                        onSelfOpen = onSelfOpenFn,
                        onSold = refreshAll,
                        onChanged = refreshAll,
                    })
                end,
            }
        end

        if tab == "pieces" then
            for _, p in ipairs(st.pieces or {}) do
                if type(p) == "table" and not p.master and Store.CanDisplayInCabinet(p) then
                    local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
                    local inCab = Store.IsInCabinet(p)
                    local thumb = {
                        kind = "piece",
                        piece = p,
                        certAuth = CertData.IsAuthentic(p) and "gold" or (type(p.cert) == "table" and p.cert.authentic == false and "red" or nil),
                    }
                    addBuybackEntry(
                        { kind = "piece", piece = p },
                        thumb,
                        inCab and "在展" or g.seal,
                        VaultCatalog.PieceSpecLine(p),
                        nil,
                        VaultCatalog.PieceMetaLine(p)
                    )
                end
            end
        elseif tab == "semi" then
            for _, sl in ipairs(st.jadeSlabs or {}) do
                if type(sl) == "table" and sl.rough then
                    local thumb = {
                        kind = "slab",
                        slab = sl,
                        sprite = Pack.SlabSprite(sl.rough),
                        glowRgb = Pack.RoughGlowRgb(sl.rough),
                    }
                    addBuybackEntry(
                        { kind = "slab", slab = sl },
                        thumb,
                        "片",
                        nil,
                        function()
                            App.Goto("jadeplan", {
                                slabId = sl.id, rough = sl.rough, cut = sl.cut, usedB = sl.usedB, usedA = sl.usedA,
                                returnStage = "market_hub", returnView = "buyback_shop",
                            })
                        end,
                        VaultCatalog.SlabMetaLine(sl)
                    )
                end
            end
            for _, lg in ipairs(st.looseGems or {}) do
                if type(lg) == "table" and lg.rough then
                    local thumb = {
                        kind = "loose_gem",
                        looseGem = lg,
                    }
                    addBuybackEntry(
                        { kind = "loose_gem", looseGem = lg },
                        thumb,
                        "裸",
                        nil,
                        function()
                            if Store.TotalIngots() > 0 then
                                App.session = Store.BuildSessionFromLooseGem(lg)
                                App.Goto("setting", { looseGemId = lg.id, metal = Store.BestOwnedMetal(1), returnStage = "market_hub" })
                            else
                                Kit.ShowToast("暂无金银锭，先备锭镶嵌")
                                App.Goto("crafthub", { tab = "mount" })
                            end
                        end,
                        VaultCatalog.LooseGemMetaLine(lg)
                    )
                end
            end
            for _, p in ipairs(st.pieces or {}) do
                if type(p) == "table" and not p.master and not Store.CanDisplayInCabinet(p) then
                    local thumb = { kind = "piece", piece = p }
                    addBuybackEntry(
                        { kind = "piece", piece = p },
                        thumb,
                        "坯",
                        string.format("半成品 · 参考 %s元", Kit.FmtMoney(p.price or 0))
                    )
                end
            end
        elseif tab == "rough" then
            for _, r in ipairs(st.warehouse or {}) do
                if type(r) == "table" and r.kind ~= "curio" and r.kind ~= "fossil" then
                    Pack.InitRoughShape(r)
                    local cat = Pack.CategoryOf(r)
                    local hasWin = (r.form == "window" or r.form == "bright" or (type(r.preWindows) == "table" and #r.preWindows > 0))
                    local badge = (cat == "ore") and "矿" or ((cat == "crystal") and "晶" or (hasWin and "窗" or nil))
                    local thumb = {
                        kind = "rough",
                        rough = r,
                        sprite = Pack.RoughSprite(r),
                        glowRgb = Pack.RoughGlowRgb(r),
                    }
                    addBuybackEntry(
                        { kind = "rough", rough = r },
                        thumb,
                        badge,
                        Pack.ClueLine(r),
                        function(targetR)
                            local wh = Store.state and Store.state.warehouse
                            if type(wh) == "table" then
                                for i = #wh, 1, -1 do
                                    if wh[i] == targetR or (targetR.id and wh[i] and wh[i].id == targetR.id) then
                                        table.remove(wh, i)
                                        break
                                    end
                                end
                                Store.DepositHaulToWarehouse()
                                Store.MarkDirty()
                            end
                            if targetR.kind == "ore" then
                                Store.AddRawOreChunk(targetR)
                                Store.MarkDirty()
                                App.Goto("refinery", {})
                            elseif targetR.preStripped then
                                App.Goto("plan", { rough = targetR })
                            elseif targetR.kind == "jade" then
                                App.Goto("jadecut", { rough = targetR, publicMode = false })
                            else
                                App.Goto("strip", { rough = targetR })
                            end
                        end
                    )
                end
            end
        elseif tab == "fossil" then
            for _, r in ipairs(st.warehouse or {}) do
                if type(r) == "table" and r.kind == "fossil" then
                    Pack.InitRoughShape(r)
                    local thumb = {
                        kind = "rough",
                        rough = r,
                        sprite = Pack.RoughSprite(r),
                        glowRgb = Pack.RoughGlowRgb(r),
                    }
                    addBuybackEntry(
                        { kind = "rough", rough = r },
                        thumb,
                        "化",
                        Pack.ClueLine(r),
                        nil,
                        VaultCatalog.RoughMetaLine(r)
                    )
                end
            end
        else
            for _, o in ipairs(st.rawOres or {}) do
                if type(o) == "table" then
                    Pack.InitRoughShape(o)
                    local thumb = {
                        kind = "raw_ore",
                        ore = o,
                        sprite = Pack.RoughSprite(o),
                        glowRgb = Pack.RoughGlowRgb(o),
                    }
                    addBuybackEntry({ kind = "raw_ore", ore = o }, thumb, "矿")
                end
            end
            for _, mk in ipairs(MetalData.INGOT_ORDER) do
                local cnt = Store.IngotCount(mk)
                if cnt > 0 then
                    local def = MetalData.IngotDef(mk)
                    local thumb = {
                        kind = "ingot",
                        metalKey = mk,
                        sprite = def.icon,
                        tint = (mk == "rose" or mk == "platinum") and def.tint or nil,
                        glowRgb = def.tint,
                    }
                    addBuybackEntry({ kind = "ingot", metalKey = mk }, thumb, "×" .. tostring(cnt))
                end
            end
            for _, b in ipairs(st.beads or {}) do
                local qty = floor(tonumber(b.qty) or 0)
                if qty > 0 then
                    local thumb = { kind = "bead", bead = b }
                    addBuybackEntry({ kind = "bead", bead = b, beadId = b.id }, thumb, "×" .. tostring(qty))
                end
            end
            for _, cid in ipairs(BeadData.CORD_ORDER or {}) do
                if cid ~= "elastic" then
                    local cnt = Store.CordCount(cid)
                    if cnt > 0 then
                        local cdef = BeadData.CordDef(cid)
                        local thumb = {
                            kind = "cord",
                            cordId = cid,
                            sprite = cdef.icon,
                            tint = (cid ~= "red_silk") and cdef.rgb or nil,
                        }
                        addBuybackEntry({ kind = "cord", cordId = cid }, thumb, "×" .. tostring(cnt))
                    end
                end
            end
            for _, spk in ipairs(MultiData.ORDER or {}) do
                local cnt = MultiData.Count(st, spk)
                if cnt > 0 then
                    local spDef = Species.SPECIES[spk]
                    local thumb = {
                        kind = "melee",
                        species = spk,
                        tint = spDef and spDef.tint or { 0.85, 0.85, 0.95 },
                    }
                    addBuybackEntry({ kind = "melee", species = spk }, thumb, "×" .. tostring(cnt))
                end
            end
            local accMap = type(st.accessories) == "table" and st.accessories or {}
            for _, aid in ipairs(MultiData.ACCESSORY_ORDER or {}) do
                local cnt = floor(tonumber(accMap[aid]) or 0)
                if cnt > 0 then
                    local def = MultiData.AccessoryDef(aid)
                    if def then
                        local thumb = { kind = "accessory", accId = aid, sprite = def.icon }
                        addBuybackEntry({ kind = "accessory", accId = aid }, thumb, "×" .. tostring(cnt))
                    end
                end
            end
        end
    end
    return out
end

local function switchView(viewName)
    if not S then return end
    S.view = (viewName and VALID_VIEWS[viewName]) and viewName or "hub"
    S.shopPage = 1
    S.shopSelIdx = 1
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

local SHOP_TITLES = {
    buyback_shop = "坊市收购 · 全品变现",
    metal_shop = "金银料行 · 购金银锭",
    melee_shop = "配石辅料 · 碎钻绳珠",
    mold_shop = "金工模具 · 浇铸定型",
    cert_agency = "鉴证中心 · 权威出证",
}

local function refreshShopDock()
    if not S then return end
    local items = S.shopItems or {}
    local idx = (#items > 0) and max(1, min(#items, S.shopSelIdx or 1)) or 0
    S.shopSelIdx = idx
    local sel = (idx >= 1 and items[idx]) or nil

    if sel then
        shopDetailTitleLbl:SetText(sel.title or "")
        if shopDetailMetaLbl then
            local mTxt = (type(sel.meta) == "string" and sel.meta ~= "") and sel.meta or nil
            if mTxt then
                shopDetailMetaLbl:SetText(mTxt)
                shopDetailMetaLbl:SetVisible(true)
                shopDetailMetaLbl:SetStyle({ height = 18 })
            else
                shopDetailMetaLbl:SetText("")
                shopDetailMetaLbl:SetVisible(false)
                shopDetailMetaLbl:SetStyle({ height = 0 })
            end
        end
        shopDetailSubLbl:SetText(sel.sub or "")
        if sel.act1Text and sel.act1Fn then
            shopAct1Btn:SetText(sel.act1Text)
            shopAct1Btn:SetVisualState(sel.act1Variant or "secondary", (sel.act1Variant == "gold") and { 24, 28, 24, 255 } or C.paper, 1.0)
            shopAct1Btn:SetDisabled(sel.act1Disabled == true)
            shopAct1Btn:SetVisible(true)
        else
            shopAct1Btn:SetVisible(false)
        end
        if sel.act2Text and sel.act2Fn then
            shopAct2Btn:SetText(sel.act2Text)
            shopAct2Btn:SetVisualState(sel.act2Variant or "gold", (sel.act2Variant == "gold") and { 24, 28, 24, 255 } or C.paper, 1.0)
            shopAct2Btn:SetDisabled(sel.act2Disabled == true)
            shopAct2Btn:SetVisible(true)
        else
            shopAct2Btn:SetVisible(false)
        end
    else
        shopDetailTitleLbl:SetText(S.view == "cert_agency" and "暂无可送检藏品" or (S.view == "buyback_shop" and "该类暂无可售藏品" or "暂无商品"))
        if shopDetailMetaLbl then
            shopDetailMetaLbl:SetText("")
            shopDetailMetaLbl:SetVisible(false)
            shopDetailMetaLbl:SetStyle({ height = 0 })
        end
        shopDetailSubLbl:SetText(S.view == "cert_agency" and "制作成品后可来此出证定级" or (S.view == "buyback_shop" and "可切换上方分类或下矿制作后再来" or ""))
        shopAct1Btn:SetVisible(false)
        shopAct2Btn:SetVisible(false)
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

    if isMap then
        S.shopItems = {}
        Kit.RefreshChrome()
        return
    end

    if meleeTabRow then
        local showM = (v == "melee_shop")
        meleeTabRow:SetVisible(showM)
        meleeTabRow:SetStyle({ height = showM and 30 or 0, marginBottom = showM and 2 or 0 })
        if showM then
            local tab = S.meleeTab or "melee"
            meleeTabMeleeBtn:SetActive(tab == "melee", "gold", false)
            meleeTabAccBtn:SetActive(tab == "acc", "gold", false)
            meleeTabBeadBtn:SetActive(tab == "beads", "gold", false)
        end
    end

    if buybackTabRow then
        local showB = (v == "buyback_shop")
        buybackTabRow:SetVisible(showB)
        buybackTabRow:SetStyle({ height = showB and 30 or 0, marginBottom = showB and 2 or 0 })
        if showB then
            local btab = S.buybackTab or "pieces"
            for bk, btn in pairs(buybackTabBtns) do
                btn:SetActive(btab == bk, "gold", false)
            end
        end
    end

    local items = buildShopItems(v)
    S.shopItems = items
    local n = #items
    local totalP = max(1, ceil(n / 6))
    S.shopPage = max(1, min(totalP, S.shopPage or 1))
    if n == 0 then
        S.shopSelIdx = 0
    else
        S.shopSelIdx = max(1, min(n, S.shopSelIdx or 1))
        local minOnPage = (S.shopPage - 1) * 6 + 1
        local maxOnPage = min(n, S.shopPage * 6)
        if S.shopSelIdx < minOnPage or S.shopSelIdx > maxOnPage then
            S.shopSelIdx = minOnPage
        end
    end

    shopTitleLbl:SetText(SHOP_TITLES[v] or "宝匠坊市")
    shopCountLbl:SetText(string.format("%d项", n))
    if v == "metal_shop" then
        shopMetaLbl:SetText(string.format("金矿:%d 银矿:%d | 银:%d 金:%d 玫:%d 铂:%d",
            Store.OreCount("gold"), Store.OreCount("silver"),
            Store.IngotCount("silver"), Store.IngotCount("gold"), Store.IngotCount("rose"), Store.IngotCount("platinum")))
    elseif v == "melee_shop" then
        shopMetaLbl:SetText("点选格子核价 · 购入直入宝库总仓")
    elseif v == "mold_shop" then
        local ownCnt = 0
        for _, mid in ipairs(MetalData.MOLD_ORDER) do
            if Store.HasMold(mid) then ownCnt = ownCnt + 1 end
        end
        shopMetaLbl:SetText(string.format("已解锁 %d/%d 套模具 · 可无限浇铸", ownCnt, #MetalData.MOLD_ORDER))
    elseif v == "buyback_shop" then
        local canFree = RoughTrade.CanFreeRefreshBuyback()
        shopMetaLbl:SetText(canFree and "每日自动换客 · 今日免费换客 1/1" or "今日已换客 · 明日自动换新")
    else
        shopMetaLbl:SetText("出证定级 · 若为处理货将大幅贬值")
    end

    shopPageLbl:SetText(string.format("%d / %d", S.shopPage, totalP))
    shopPrevBtn:SetDisabled(S.shopPage <= 1)
    shopNextBtn:SetDisabled(S.shopPage >= totalP)
    refreshShopDock()
    Kit.RefreshChrome()
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "大厅",
        onBack = goBack,
    }

    shopTitleLbl = UI.Label {
        text = "金银料行 · 购金银锭",
        height = 24,
        fontSize = 15,
        fontFamily = "serif",
        fontWeight = "normal",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    shopCountLbl = UI.Label {
        text = "0项",
        height = 20,
        fontSize = 12,
        fontColor = C.jade,
        whiteSpace = "nowrap",
    }
    shopMetaLbl = UI.Label {
        text = "",
        width = "100%",
        height = 19,
        fontSize = 11,
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }

    meleeTabMeleeBtn = Kit.Btn {
        text = "碎钻配石", variant = "gold", flexGrow = 1, flexBasis = 0, height = 30, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function()
            if S then
                S.meleeTab = "melee"
                S.shopPage = 1
                S.shopSelIdx = 1
                Audio.Play("click", 0.6)
                refreshAll()
            end
        end,
    }
    meleeTabAccBtn = Kit.Btn {
        text = "高定辅料", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 30, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function()
            if S then
                S.meleeTab = "acc"
                S.shopPage = 1
                S.shopSelIdx = 1
                Audio.Play("click", 0.6)
                refreshAll()
            end
        end,
    }
    meleeTabBeadBtn = Kit.Btn {
        text = "散珠绳结", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 30, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function()
            if S then
                S.meleeTab = "beads"
                S.shopPage = 1
                S.shopSelIdx = 1
                Audio.Play("click", 0.6)
                refreshAll()
            end
        end,
    }
    meleeTabRow = UI.Panel {
        width = "100%",
        height = 30,
        flexDirection = "row",
        gap = 6,
        overflow = "hidden",
        visible = false,
        children = { meleeTabMeleeBtn, meleeTabAccBtn, meleeTabBeadBtn },
    }

    local BUYBACK_TABS = {
        { key = "pieces", label = "成品" },
        { key = "semi",   label = "半料" },
        { key = "rough",  label = "原石" },
        { key = "fossil", label = "化石" },
        { key = "mat",    label = "杂料" },
    }
    buybackTabBtns = {}
    local bbTabChildren = {}
    for _, bt in ipairs(BUYBACK_TABS) do
        local btn = Kit.Btn {
            text = bt.label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 30,
            fontSize = 11,
            paddingHorizontal = 1,
            onClick = function()
                if S then
                    S.buybackTab = bt.key
                    S.shopPage = 1
                    S.shopSelIdx = 1
                    Audio.Play("click", 0.6)
                    refreshAll()
                end
            end,
        }
        buybackTabBtns[bt.key] = btn
        bbTabChildren[#bbTabChildren + 1] = btn
    end
    buybackTabRow = UI.Panel {
        width = "100%",
        height = 30,
        flexDirection = "row",
        gap = 5,
        overflow = "hidden",
        visible = false,
        children = bbTabChildren,
    }

    local gridTap = nil
    local shopGridCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        height = 192,
        onDraw = function(vg, _, _, cw, ch)
            if not S then return end
            local items = S.shopItems or {}
            local cs = min(floor((cw - 8) / 3), floor((ch - 4) / 2))
            cs = max(68, min(96, cs))
            local gw, gh = cs * 3, cs * 2
            local x0 = floor((cw - gw) * 0.5)
            local y0 = floor((ch - gh) * 0.5)
            S.shopGridRect = { x0 = x0, y0 = y0, cs = cs, gw = gw, gh = gh }

            nvgBeginPath(vg)
            nvgRect(vg, x0, y0, gw, gh)
            nvgFillColor(vg, nvgRGBA(13, 19, 17, 238))
            nvgFill(vg)

            local startIdx = ((S.shopPage or 1) - 1) * 6
            local slots = {}
            for idx0 = 0, 5 do
                local col = idx0 % 3
                local row = floor(idx0 / 3)
                local cx = x0 + col * cs
                local cy = y0 + row * cs
                local gIdx = startIdx + idx0 + 1
                local it = items[gIdx]
                local isSel = (it ~= nil and gIdx == (S.shopSelIdx or 0))
                slots[idx0 + 1] = { x = cx, y = cy, w = cs, h = cs, idx = gIdx, it = it }
                if it then
                    nvgBeginPath(vg)
                    nvgRect(vg, cx, cy, cs, cs)
                    nvgFillColor(vg, isSel and nvgRGBA(38, 46, 36, 236) or nvgRGBA(22, 32, 28, 224))
                    nvgFill(vg)
                    drawShopItemVisual(vg, it, cx + cs * 0.5, cy + cs * 0.5, cs * 0.72)
                    if it.seal == "gold" then
                        Draw.ImageBox(vg, "Textures/UI/cert_seal_gold.png", cx + 12, cy + 12, 14, 14, 0, 0.96)
                    elseif it.seal == "red" then
                        Draw.ImageBox(vg, "Textures/UI/cert_seal_red.png", cx + 12, cy + 12, 14, 14, 0, 0.96)
                    end
                    if it.badge then
                        local bw = floor(max(24, Draw.MeasureWidth(vg, it.badge, 10, "sans", "normal") + 10))
                        local bx = cx + cs - bw - 4
                        local by = cy + 4
                        local bgCol = (it.badge == "已购") and nvgRGBA(38, 122, 92, 230) or nvgRGBA(22, 28, 25, 220)
                        local txtCol = (it.badge == "已购") and C.paper or C.gold
                        Draw.RoundRect(vg, bx, by, bw, 16, 4, bgCol, nvgRGBA(206, 178, 122, 160), 0.9)
                        Draw.Text(vg, bx + bw * 0.5, by + 8, it.badge, 10, txtCol, "c", "m", "sans", "normal")
                    end
                end
            end
            S.shopSlots = slots

            -- 格线（外框 + 1px 十字线）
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
                if sl.it and sl.idx == (S.shopSelIdx or 0) then
                    nvgBeginPath(vg)
                    nvgRect(vg, sl.x + 1.5, sl.y + 1.5, sl.w - 3, sl.h - 3)
                    nvgStrokeColor(vg, Theme.Nvg(C.gold, 246))
                    nvgStrokeWidth(vg, 2.2)
                    nvgStroke(vg)
                    break
                end
            end
        end,
        onDown = function(x, y) gridTap = { x = x, y = y } end,
        onUp = function(x, y)
            local tp = gridTap
            gridTap = nil
            if not S or not tp or sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end
            for _, sl in ipairs(S.shopSlots or {}) do
                if x >= sl.x and x <= sl.x + sl.w and y >= sl.y and y <= sl.y + sl.h then
                    if sl.it then
                        S.shopSelIdx = sl.idx
                        Audio.Play("click", 0.55)
                        refreshShopDock()
                    end
                    return
                end
            end
        end,
    }

    shopPrevBtn = Kit.Btn {
        text = "上页", variant = "secondary", width = 68, height = 28, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function()
            if not S or (S.shopPage or 1) <= 1 then return end
            S.shopPage = S.shopPage - 1
            S.shopSelIdx = (S.shopPage - 1) * 6 + 1
            Audio.Play("click", 0.5)
            refreshAll()
        end,
    }
    shopPageLbl = UI.Label {
        text = "1 / 1",
        height = 19,
        fontSize = 11.5,
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }
    shopNextBtn = Kit.Btn {
        text = "下页", variant = "secondary", width = 68, height = 28, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function()
            if not S then return end
            local totalP = max(1, ceil(#(S.shopItems or {}) / 6))
            if (S.shopPage or 1) >= totalP then return end
            S.shopPage = (S.shopPage or 1) + 1
            S.shopSelIdx = (S.shopPage - 1) * 6 + 1
            Audio.Play("click", 0.5)
            refreshAll()
        end,
    }

    local previewTap = nil
    local shopPreviewCanvas = Kit.Canvas {
        position = "relative",
        width = 62,
        height = 62,
        flexShrink = 0,
        onDraw = function(vg, _, _, cw, ch)
            if not S then return end
            local items = S.shopItems or {}
            local it = (S.shopSelIdx and S.shopSelIdx >= 1) and items[S.shopSelIdx] or nil
            Draw.RoundRect(vg, 1, 1, cw - 2, ch - 2, 6, nvgRGBA(14, 20, 18, 224), nvgRGBA(172, 146, 98, 165), 1.0)
            if it then
                drawShopItemVisual(vg, it, cw * 0.5, ch * 0.5, 48)
            end
        end,
        onDown = function(x, y) previewTap = { x = x, y = y } end,
        onUp = function(x, y)
            local tp = previewTap
            previewTap = nil
            if not S or not tp or sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end
            local items = S.shopItems or {}
            local it = (S.shopSelIdx and S.shopSelIdx >= 1) and items[S.shopSelIdx] or nil
            if it and it.kind == "cert" and it.piece then
                Audio.Play("click")
                PieceDetailModal.Open(it.piece, {})
            end
        end,
    }
    shopDetailTitleLbl = UI.Label {
        text = "",
        width = "100%",
        height = 22,
        fontSize = 13.5,
        fontFamily = "serif",
        fontWeight = "normal",
        fontColor = C.paper,
        whiteSpace = "nowrap",
    }
    shopDetailMetaLbl = UI.Label {
        text = "",
        width = "100%",
        height = 18,
        fontSize = 11,
        fontColor = C.jade,
        whiteSpace = "nowrap",
    }
    shopDetailSubLbl = UI.Label {
        text = "",
        width = "100%",
        height = 19,
        fontSize = 11,
        fontColor = C.text2,
        whiteSpace = "nowrap",
    }
    shopAct1Btn = Kit.Btn {
        text = "去炼金铺", variant = "secondary", flexGrow = 0.9, flexBasis = 0, height = 34, fontSize = 11.5, paddingHorizontal = 4, visible = false,
        onClick = function()
            if not S then return end
            local items = S.shopItems or {}
            local it = (S.shopSelIdx and S.shopSelIdx >= 1) and items[S.shopSelIdx] or nil
            if it and it.act1Fn then it.act1Fn() end
        end,
    }
    shopAct2Btn = Kit.Btn {
        text = "购买", variant = "gold", flexGrow = 1.1, flexBasis = 0, height = 34, fontSize = 12, paddingHorizontal = 4, visible = false,
        onClick = function()
            if not S then return end
            local items = S.shopItems or {}
            local it = (S.shopSelIdx and S.shopSelIdx >= 1) and items[S.shopSelIdx] or nil
            if it and it.act2Fn then it.act2Fn() end
        end,
    }

    local shopModal = Kit.SkinPanel {
        skin = "modal",
        width = "94%",
        maxWidth = 414,
        padding = 12,
        gap = 5,
        children = {
            UI.Panel {
                width = "100%", height = 24, flexDirection = "row", justifyContent = "space-between", alignItems = "center",
                children = { shopTitleLbl, shopCountLbl },
            },
            shopMetaLbl,
            meleeTabRow,
            buybackTabRow,
            shopGridCanvas,
            UI.Panel {
                width = "100%", height = 30, flexDirection = "row", justifyContent = "space-between", alignItems = "center",
                children = { shopPrevBtn, shopPageLbl, shopNextBtn },
            },
            Kit.SkinPanel {
                skin = "card",
                width = "100%", height = 112, padding = 8,
                flexDirection = "row", alignItems = "center", gap = 8,
                children = {
                    shopPreviewCanvas,
                    UI.Panel {
                        flexGrow = 1, flexShrink = 1, height = 96, justifyContent = "space-between",
                        children = {
                            UI.Panel { width = "100%", gap = 0, children = { shopDetailTitleLbl, shopDetailMetaLbl, shopDetailSubLbl } },
                            UI.Panel { width = "100%", height = 34, flexDirection = "row", gap = 6, children = { shopAct1Btn, shopAct2Btn } },
                        },
                    },
                },
            },
        },
    }

    subContainer = UI.Panel {
        position = "absolute",
        left = 0, right = 0, top = 56, bottom = 60,
        justifyContent = "center", alignItems = "center",
        visible = false,
        pointerEvents = "box-none",
        children = { shopModal },
    }

    backHubInnerBtn = Kit.Btn {
        text = "返回坊市",
        variant = "secondary",
        width = 184,
        height = 40,
        fontSize = 13,
        onClick = goBack,
    }
    backHubBtn = UI.Panel {
        position = "absolute",
        left = 0, right = 0, bottom = 14,
        alignItems = "center",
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
            nvgFillColor(vg, nvgRGBA(8, 10, 9, 114))
            nvgFill(vg)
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
    if data.view == "rough_market" then
        App.Goto("public_auction", {}, true)
        return
    end
    Economy.EnsureDaily()
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.022, 0.020, 0.018)
    local initView = (data.view and VALID_VIEWS[data.view]) and data.view or "hub"
    local initPage, initSel = 1, 1
    if initView == "cert_agency" and data.pieceId then
        for idx, p in ipairs(certList()) do
            if p.id == data.pieceId then
                initPage = ceil(idx / 6)
                initSel = idx
                break
            end
        end
    end
    S = {
        view = initView,
        meleeTab = data.meleeTab or "melee",
        buybackTab = data.buybackTab or "pieces",
        shopPage = initPage,
        shopSelIdx = initSel,
        shopItems = {},
        shopSlots = {},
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
        shopAct1Btn = shopAct1Btn,
        shopAct2Btn = shopAct2Btn,
        shopPrevBtn = shopPrevBtn,
        shopNextBtn = shopNextBtn,
        shopMetaLbl = shopMetaLbl,
        meleeTabMeleeBtn = meleeTabMeleeBtn,
        meleeTabAccBtn = meleeTabAccBtn,
        meleeTabBeadBtn = meleeTabBeadBtn,
        buybackTabBtns = buybackTabBtns,
        shopItemCount = function() return (S and S.shopItems) and #S.shopItems or 0 end,
        shopSelectIdx = function(i)
            if not S then return false end
            local items = S.shopItems or {}
            if i >= 1 and i <= #items then
                S.shopSelIdx = i
                S.shopPage = floor((i - 1) / 6) + 1
                refreshAll()
                return true
            end
            return false
        end,
        Economy = Economy,
    }
end

return M
