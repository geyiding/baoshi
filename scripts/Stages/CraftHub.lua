-- 精工台（精加工统一入口）：玉石 / 镶嵌 / 金饰 / 微镶 4 类收口，衔接切好玉料 / 抛光裸石 / 展柜库存半成品与委托直达
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local Cuts = require("Data/Cuts")
local JadeData = require("Data/JadeData")
local MetalData = require("Data/MetalData")
local MultiData = require("Data/MultiData")
local BeadData = require("Data/BeadData")
local PieceIcon2D = require("Gui/PieceIcon2D")
local OwnedPicker = require("Gui/OwnedPicker")
local MountHelper = require("Gui/MountHelper")
local Warehouse = require("Gui/Warehouse")
local Gfx = require("Core/Gfx")
local Audio = require("Core/Audio")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt
local ORDER_CARD_SLICE = { dstX = 12, dstY = 12, srcX = 18, srcY = 18 }

local TABS = {
    { key = "jade",  label = "玉石" },
    { key = "mount", label = "镶嵌" },
    { key = "metal", label = "金饰" },
    { key = "multi", label = "微镶" },
}

local RECIPES = {
    jade = {
        { key = "bangle",   name = "手镯",   cat = "jade", piece = { kind = "jade", product = "bangle", hue = "green", green = 0.78, zhong = 0.76 } },
        { key = "buckle",   name = "平安扣", cat = "jade", piece = { kind = "jade", product = "buckle", hue = "green", green = 0.72, zhong = 0.74 } },
        { key = "plaque",   name = "无事牌", cat = "jade", piece = { kind = "jade", product = "plaque", hue = "yangzhi", green = 0.55, zhong = 0.80 } },
        { key = "seal",     name = "方章",   cat = "jade", piece = { kind = "jade", product = "seal", stone = "tianhuang", hue = "juhuang", green = 0.75, zhong = 0.72 } },
        { key = "cabochon", name = "蛋面",   cat = "jade", piece = { kind = "jade", product = "cabochon", hue = "green", green = 0.88, zhong = 0.84 } },
        { key = "carving",  name = "玉雕",   cat = "jade", piece = { kind = "jade", product = "carving", design = "bamboo", hue = "green", green = 0.78, zhong = 0.76 } },
    },
    mount = {
        { key = "ring",      name = "宝石戒指", cat = "mount", piece = { kind = "gem", mount = "ring", species = "ruby", cut = "round", metal = "gold" } },
        { key = "pendant",   name = "宝石吊坠", cat = "mount", piece = { kind = "gem", mount = "pendant", species = "sapphire", cut = "oval", metal = "gold" } },
        { key = "earrings",  name = "宝石耳饰", cat = "mount", piece = { kind = "gem", mount = "earrings", species = "ruby", cut = "oval", metal = "gold" } },
        { key = "brooch",    name = "宝石胸针", cat = "mount", piece = { kind = "gem", mount = "brooch", species = "sapphire", cut = "round", metal = "gold" } },
        { key = "jade_ring", name = "蛋面镶戒", cat = "jade_ring", piece = { kind = "jade", product = "cabochon", hue = "green", green = 0.86, zhong = 0.82, metal = "gold" } },
    },
    metal = {
        { key = "band",       name = "竹节戒",   cat = "metal", ingots = 1, piece = { kind = "metal", product = "band", metal = "gold" } },
        { key = "earring",    name = "流苏耳环", cat = "metal", ingots = 1, piece = { kind = "metal", product = "earring", metal = "gold" } },
        { key = "bangle",     name = "古法手镯", cat = "metal", ingots = 3, piece = { kind = "metal", product = "bangle", metal = "gold" } },
        { key = "lock",       name = "平安金锁", cat = "metal", ingots = 2, piece = { kind = "metal", product = "lock", metal = "gold" } },
        { key = "alloy_rose", name = "合炼玫金", cat = "alloy", icon = "Textures/Metal/forge_crucible.png" },
        { key = "bead_metal", name = "古法金珠", cat = "bead_metal", ingots = 1, icon = "Textures/Beads/bead_gold.png" },
    },
    multi = {
        { key = "tennis",   name = "网球手链", cat = "multi", piece = { kind = "multi", product = "tennis", metal = "gold", seats = "d*36" } },
        { key = "bracelet", name = "自由手串", cat = "bracelet", icon = "Textures/Beads/bead_round.png" },
        { key = "choker",   name = "星轨颈链", cat = "multi", piece = { kind = "multi", product = "choker", metal = "gold", seats = "d*24" } },
    },
}

local RECIPE_LIST = {}
local TAB_IDX = {}
for i, tb in ipairs(TABS) do
    TAB_IDX[tb.key] = i
    for _, r in ipairs(RECIPES[tb.key] or {}) do
        RECIPE_LIST[#RECIPE_LIST + 1] = r
    end
end

local TabBtnCls = UI.Button:Extend("CraftUnderlineTab")
function TabBtnCls:Init(props)
    props = props or {}
    self._active = props._active == true
    self._dot = props._dot == true
    props._active = nil
    props._dot = nil
    UI.Button.Init(self, props)
end

function TabBtnCls:SetActive(active, _, showDot)
    self._active = (active == true)
    self._dot = (showDot == true)
    self.props.textColor = self._active and { 255, 246, 222, 255 } or { 228, 218, 196, 238 }
end

function TabBtnCls:RenderFullBackground(nvg, _)
    local x, y, w, h = self:GetAbsoluteRect()
    if w <= 0 or h <= 0 then return end
    if self._active then
        nvgBeginPath(nvg)
        nvgRect(nvg, x + 3, y + 3, max(8, w - 6), max(8, h - 6))
        nvgFillColor(nvg, nvgRGBA(223, 193, 134, 34))
        nvgFill(nvg)
        nvgBeginPath(nvg)
        nvgRect(nvg, x + 12, y + h - 3, max(14, w - 24), 2.5)
        nvgFillColor(nvg, nvgRGBA(240, 210, 148, 255))
        nvgFill(nvg)
    end
    if self._dot then
        nvgBeginPath(nvg)
        nvgCircle(nvg, x + w * 0.5 + 22, y + 10, 3.0)
        nvgFillColor(nvg, nvgRGBA(218, 96, 76, 240))
        nvgFill(nvg)
        nvgStrokeColor(nvg, nvgRGBA(14, 18, 16, 220))
        nvgStrokeWidth(nvg, 1.0)
        nvgStroke(nvg)
    end
end

local function makeUnderlineTab(props)
    local userClick = props.onClick
    return TabBtnCls:new {
        id = props.id,
        text = props.text or "",
        height = 34,
        flexGrow = 1,
        flexBasis = 0,
        paddingHorizontal = 2,
        fontSize = 13.5,
        fontFamily = "serif",
        fontWeight = "normal",
        whiteSpace = "nowrap",
        pressedScale = 0.98,
        borderWidth = 0,
        textColor = { 190, 178, 156, 208 },
        onClick = function(self, ev)
            Audio.Play("nav_tab", 0.68)
            if userClick then userClick(self, ev) end
        end,
    }
end

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, actionBtn
local tabBtns = {}

local function hasWarehouseKind(kind)
    for _, it in ipairs(Store.state.warehouse or {}) do
        if type(it) == "table" then
            if kind == "jade" and it.kind == "jade" and not it.preStripped then
                return true
            elseif kind == "gem" and it.kind ~= "jade" and it.kind ~= "ore" then
                return true
            end
        end
    end
    return false
end

local function openWarehouseByKind(kind, titleText, refreshCb)
    Store.DepositHaulToWarehouse()
    Warehouse.Open({
        filterKind = kind,
        titleText = titleText,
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
        onChanged = refreshCb,
    })
end

local function slabCandidatesFor(prodKey)
    local out = {}
    for _, s in ipairs(Store.state.jadeSlabs or {}) do
        if Store.JadeSlabSupportsProduct(s, prodKey) then
            out[#out + 1] = { kind = "slab", slab = s }
        end
    end
    if prodKey == "carving" then
        for _, p in ipairs(Store.state.pieces or {}) do
            if Store.CanCarvePiece(p) then
                out[#out + 1] = { kind = "plaque", piece = p }
            end
        end
    end
    return out
end

local function cabochonMountCandidates()
    local out = {}
    for _, p in ipairs(Store.state.pieces or {}) do
        if Store.CanMountPiece(p) then
            out[#out + 1] = p
        end
    end
    return out
end

local function orderTargetTabAndKey(ord)
    if not ord then return nil, nil end
    if ord.kind == "jade" then
        if ord.product == "cabochon" and ord.metal then
            return "mount", "jade_ring"
        end
        return "jade", ord.product or "buckle"
    elseif ord.kind == "gem" then
        return "mount", ord.mount or "ring"
    elseif ord.kind == "metal" then
        return "metal", ord.product or "band"
    elseif ord.kind == "bracelet" or (ord.kind == "multi" and ord.product == "beads") then
        return "multi", "bracelet"
    elseif ord.kind == "multi" then
        return "multi", ord.product or "tennis"
    end
    return nil, nil
end

local function recipeMatchesOrder(rec, ord)
    if not rec or not ord then return false end
    local ot, ok = orderTargetTabAndKey(ord)
    local rt = TAB_IDX[ot] and ot or nil
    if rec.cat == "jade" then return ot == "jade" and ok == rec.key end
    if rec.cat == "mount" then return ot == "mount" and ok == rec.key end
    if rec.cat == "jade_ring" then return ot == "mount" and ok == "jade_ring" end
    if rec.cat == "metal" then return ot == "metal" and ok == rec.key end
    if rec.cat == "bracelet" then return rt == "multi" and ok == "bracelet" end
    if rec.cat == "multi" then return rt == "multi" and ok == rec.key end
    return false
end

local function evalRecipe(rec)
    if not rec then return nil end
    if rec.cat == "jade" then
        local cands = slabCandidatesFor(rec.key)
        local n = #cands
        if n > 0 then
            local req = (rec.key == "carving") and "切好玉料 / 无事牌" or "切好玉料 · 1块"
            return {
                ready = true,
                reqText = req,
                ownText = string.format("可用 %d 件", n),
                btnText = "开始加工",
                btnVariant = "gold",
                cands = cands,
            }
        end
        local hasWh = hasWarehouseKind("jade")
        return {
            ready = false,
            reqText = (rec.key == "carving") and "切好玉料 / 无事牌" or "切好玉料 · 1块",
            ownText = hasWh and "暂无切料 · 仓有毛料" or "暂无切料与毛料",
            btnText = hasWh and "去下料" or "去采买",
            btnVariant = "secondary",
            lackKind = hasWh and "warehouse_jade" or "market_jade",
        }
    elseif rec.cat == "mount" then
        local lgCnt = #(Store.state.looseGems or {})
        local ingCnt = Store.TotalIngots()
        if lgCnt > 0 and ingCnt > 0 then
            return {
                ready = true,
                reqText = "抛光裸石 · 金锭×1",
                ownText = string.format("裸石 %d · 金锭 %d", lgCnt, ingCnt),
                btnText = "开始加工",
                btnVariant = "gold",
                cands = Store.state.looseGems or {},
            }
        elseif lgCnt == 0 then
            local hasWh = hasWarehouseKind("gem")
            return {
                ready = false,
                reqText = "抛光裸石 · 金锭×1",
                ownText = hasWh and "无裸石 · 仓有宝石矿" or "暂无抛光裸石",
                btnText = hasWh and "去下料" or "去下矿",
                btnVariant = "secondary",
                lackKind = hasWh and "warehouse_gem" or "mine",
            }
        else
            local oreCnt = Store.OreCount()
            return {
                ready = false,
                reqText = "抛光裸石 · 金锭×1",
                ownText = string.format("裸石 %d · 缺金银锭", lgCnt),
                btnText = (oreCnt > 0) and "去提纯" or "去采买",
                btnVariant = "secondary",
                lackKind = (oreCnt > 0) and "refinery" or "market_metal",
            }
        end
    elseif rec.cat == "jade_ring" then
        local cands = cabochonMountCandidates()
        if #cands > 0 then
            return {
                ready = true,
                reqText = "素面玉蛋面 · 戒托",
                ownText = string.format("素面蛋面 %d 件", #cands),
                btnText = "开始加工",
                btnVariant = "gold",
                cands = cands,
            }
        end
        local cabSlabs = slabCandidatesFor("cabochon")
        if #cabSlabs > 0 then
            return {
                ready = false,
                reqText = "素面玉蛋面 · 戒托",
                ownText = string.format("暂无蛋面 · 有切料%d", #cabSlabs),
                btnText = "去切蛋面",
                btnVariant = "secondary",
                lackKind = "make_cabochon",
            }
        end
        local hasWh = hasWarehouseKind("jade")
        return {
            ready = false,
            reqText = "素面玉蛋面 · 戒托",
            ownText = hasWh and "无蛋面 · 仓有玉料" or "暂无玉蛋面",
            btnText = hasWh and "去下料" or "去采买",
            btnVariant = "secondary",
            lackKind = hasWh and "warehouse_jade" or "market_jade",
        }
    elseif rec.cat == "bracelet" then
        App.Goto("bracelet_diy", { returnStage = "crafthub", returnTab = "multi" })
    elseif rec.cat == "bead_metal" then
        local mKey = ev.bestMetal or Store.BestOwnedMetal(1)
        if not mKey or not Store.ConsumeIngot(mKey, 1) then
            Kit.ShowToast("金银锭不足", true)
            refreshSelection()
            return
        end
        local md = MetalData.IngotDef(mKey)
        local unitGold = max(120, floor(((md.price or 1600) + 400) / 10 / 10 + 0.5) * 10)
        Store.AddBeads({
            matType = "metal", shape = "round", mm = 8.0, metal = mKey,
            unitVal = unitGold, name = md.name:gsub("锭", "") .. "古法珠",
        }, 8)
        Store.AddBeads({
            matType = "spacer", shape = "lotus", mm = 8.0, metal = mKey,
            unitVal = max(140, floor(unitGold * 1.15 / 10 + 0.5) * 10),
            name = md.name:gsub("锭", "") .. "莲花托",
        }, 4)
        Store.state.stats.forged = (Store.state.stats.forged or 0) + 1
        Store.Flush()
        Audio.Play("hammer", 0.85)
        Audio.Play("sparkle", 0.72)
        Kit.RefreshChrome()
        Kit.ShowToast(string.format("锻出%s珠×8 · 莲花托×4，已入珠匣", md.name:gsub("锭", "")))
        refreshSelection()
    elseif rec.cat == "alloy" then
        local g = Store.IngotCount("gold")
        local s = Store.IngotCount("silver")
        local can = MetalData.CanAlloy(Store.state, "rose")
        if can then
            return {
                ready = true,
                reqText = "纯金锭×3 · 银锭×1",
                ownText = string.format("金%d · 银%d", g, s),
                btnText = "去合炼",
                btnVariant = "gold",
            }
        end
        local oreCnt = Store.OreCount()
        return {
            ready = false,
            reqText = "纯金锭×3 · 银锭×1",
            ownText = string.format("金%d · 银%d（不足）", g, s),
            btnText = (oreCnt > 0) and "去提纯" or "去采买",
            btnVariant = "secondary",
            lackKind = (oreCnt > 0) and "refinery" or "market_metal",
        }
    elseif rec.cat == "bracelet" then
        local bCnt = Store.TotalBeadCount()
        local cCnt = #Store.BraceletCharmCandidates()
        local rdy = (bCnt > 0 or cCnt > 0)
        return {
            ready = true,
            reqText = "散珠/绳结/挂件 自由配",
            ownText = string.format("散珠%d颗 · 可挂%d件", bCnt, cCnt),
            btnText = rdy and "打开手串台" or "进入手串台",
            btnVariant = rdy and "gold" or "jade",
        }
    elseif rec.cat == "bead_metal" then
        local best = Store.BestOwnedMetal(1)
        local tot = Store.TotalIngots()
        if best then
            local md = MetalData.IngotDef(best)
            return {
                ready = true,
                reqText = "金属锭×1 → 8圆珠+4隔片",
                ownText = string.format("将用%s（余%d）", md.name, tot),
                btnText = "锻造金银珠",
                btnVariant = "gold",
                bestMetal = best,
            }
        end
        local oreCnt = Store.OreCount()
        return {
            ready = false,
            reqText = "金属锭×1 → 8圆珠+4隔片",
            ownText = "暂无金银锭",
            btnText = (oreCnt > 0) and "去提纯" or "去采买",
            btnVariant = "secondary",
            lackKind = (oreCnt > 0) and "refinery" or "market_metal",
        }
    elseif rec.cat == "metal" then
        local need = rec.ingots or 1
        local best = Store.BestOwnedMetal(need)
        local tot = Store.TotalIngots()
        if best then
            return {
                ready = true,
                reqText = string.format("金银锭 ×%d", need),
                ownText = string.format("库存金银锭 %d 枚", tot),
                btnText = "开始加工",
                btnVariant = "gold",
                bestMetal = best,
            }
        end
        local oreCnt = Store.OreCount()
        return {
            ready = false,
            reqText = string.format("金银锭 ×%d", need),
            ownText = (tot > 0) and string.format("现有 %d 锭（缺料）", tot) or "暂无金银锭",
            btnText = (oreCnt > 0) and "去提纯" or "去采买",
            btnVariant = "secondary",
            lackKind = (oreCnt > 0) and "refinery" or "market_metal",
        }
    elseif rec.cat == "multi" then
        local stDef = MultiData.StyleDef(rec.key)
        local needIng = stDef.ingots or 1
        local needMelee = stDef.n or 24
        local best = Store.BestOwnedMetal(needIng)
        local totIng = Store.TotalIngots()
        local mel = MultiData.Total(Store.state)
        if best and mel >= needMelee then
            return {
                ready = true,
                reqText = string.format("金锭×%d · 配石×%d", needIng, needMelee),
                ownText = string.format("金锭%d · 配石%d", totIng, mel),
                btnText = "开始加工",
                btnVariant = "gold",
                bestMetal = best,
            }
        elseif not best then
            local oreCnt = Store.OreCount()
            return {
                ready = false,
                reqText = string.format("金锭×%d · 配石×%d", needIng, needMelee),
                ownText = string.format("缺金锭（现%d）· 配石%d", totIng, mel),
                btnText = (oreCnt > 0) and "去提纯" or "去采买",
                btnVariant = "secondary",
                lackKind = (oreCnt > 0) and "refinery" or "market_metal",
            }
        else
            return {
                ready = false,
                reqText = string.format("金锭×%d · 配石×%d", needIng, needMelee),
                ownText = string.format("金锭%d · 配石%d（不足）", totIng, mel),
                btnText = "去补配石",
                btnVariant = "secondary",
                lackKind = "market_melee",
            }
        end
    end
    return { ready = false, reqText = "", ownText = "", btnText = "前往", btnVariant = "secondary" }
end

local function ensureAllSlabFitVals()
    local flushed = false
    for _, sl in ipairs(Store.state.jadeSlabs or {}) do
        local _, updated = Store.EnsureSlabFitVals(sl)
        if updated then flushed = true end
    end
    if flushed then
        Store.Flush()
    end
end

local function refreshSelection(preferSelKey)
    if not S then return end
    ensureAllSlabFitVals()
    local ord = S.focusOrder or (Store.state.orders and Store.state.orders[1]) or nil
    for _, tb in ipairs(TABS) do
        local btn = tabBtns[tb.key]
        if btn then
            local hasOrderInTab = false
            for _, r in ipairs(RECIPES[tb.key] or {}) do
                if recipeMatchesOrder(r, ord) then hasOrderInTab = true; break end
            end
            btn:SetActive(S.tab == tb.key, nil, hasOrderInTab)
        end
    end

    local rawList = RECIPES[S.tab] or {}
    local evalCache = {}
    local visibleList = {}
    for _, r in ipairs(rawList) do
        local ev = evalRecipe(r)
        evalCache[r.key] = ev
        if S.tab ~= "jade" or ev.ready then
            visibleList[#visibleList + 1] = r
        end
    end
    S.evalCache = evalCache
    S.visibleList = visibleList

    if #visibleList == 0 then
        S.selIdx = 0
    elseif preferSelKey then
        local foundIdx = nil
        for i, r in ipairs(visibleList) do
            if r.key == preferSelKey then foundIdx = i; break end
        end
        S.selIdx = foundIdx or 1
    else
        S.selIdx = max(1, min(#visibleList, S.selIdx or 1))
    end

    local rec = (S.selIdx >= 1) and visibleList[S.selIdx] or nil
    local ev = rec and evalCache[rec.key] or nil
    S.curEval = ev

    if actionBtn then
        if rec and ev then
            local blockedJade = (rec.cat == "jade" and not ev.ready)
            actionBtn:SetDisabled(blockedJade)
            actionBtn:SetText(blockedJade and "暂无符合半料" or (ev.btnText or "开始加工"))
            actionBtn:SetVisualState(
                ev.btnVariant == "gold" and "gold" or "jade",
                ev.btnVariant == "gold" and { 24, 28, 24, 255 } or { 246, 252, 244, 255 },
                blockedJade and 0.65 or 1.0
            )
        else
            actionBtn:SetDisabled(true)
            actionBtn:SetText("暂无符合半料")
            actionBtn:SetVisualState("jade", { 196, 188, 174, 195 }, 0.60)
        end
    end
end

local function switchTab(tabKey, selKey, warnMissing)
    if not S or not RECIPES[tabKey] then return end
    S.tab = tabKey
    refreshSelection(selKey)
    if warnMissing and selKey and tabKey == "jade" then
        local cur = (S.selIdx and S.selIdx >= 1) and (S.visibleList or {})[S.selIdx] or nil
        if not cur or cur.key ~= selKey then
            local targetName = selKey
            for _, r in ipairs(RECIPES.jade or {}) do
                if r.key == selKey then targetName = r.name; break end
            end
            Kit.ShowToast(string.format("暂无可做「%s」的半料", targetName), true)
        end
    end
end

local function launchJadeEntry(entry, rec)
    if not entry then return end
    if entry.kind == "plaque" then
        App.Goto("jadecarve", {
            sourcePiece = entry.piece,
            returnStage = "crafthub",
            returnTab = "jade",
        })
        return
    end
    local slab = entry.slab
    App.Goto("jadeplan", {
        slabId = slab.id,
        rough = slab.rough,
        cut = slab.cut,
        usedB = slab.usedB,
        usedA = slab.usedA,
        preferKind = rec.key,
        lockProduct = true,
        returnStage = "crafthub",
        returnTab = "jade",
    })
end

local function launchMountEntry(lg, rec)
    if not lg then return end
    App.session = Store.BuildSessionFromLooseGem(lg)
    App.Goto("setting", {
        looseGemId = lg.id,
        kind = rec.key,
        lockProduct = true,
        metal = Store.BestOwnedMetal(1),
        returnStage = "crafthub",
        returnTab = "mount",
    })
end

local function goLackTarget(lackKind)
    if lackKind == "warehouse_jade" then
        openWarehouseByKind("jade", "玉石下料", refreshSelection)
    elseif lackKind == "warehouse_gem" then
        openWarehouseByKind("gem", "宝石下料", refreshSelection)
    elseif lackKind == "market_jade" then
        App.Goto("market_hub", { view = "district_jade" })
    elseif lackKind == "mine" then
        App.Goto("mine_prep", { returnStage = "crafthub", returnData = { tab = S and S.tab } })
    elseif lackKind == "refinery" then
        App.Goto("refinery", {})
    elseif lackKind == "market_metal" then
        App.Goto("market_hub", { view = "metal_shop" })
    elseif lackKind == "market_melee" then
        App.Goto("market_hub", { view = "melee_shop" })
    elseif lackKind == "make_cabochon" then
        switchTab("jade", "cabochon")
        Kit.ShowToast("先从切料取蛋面")
    else
        App.Goto("workshop", {})
    end
end

local function triggerAction()
    if not S then return end
    local list = S.visibleList or {}
    local rec = (S.selIdx and S.selIdx >= 1) and list[S.selIdx] or nil
    local ev = rec and evalRecipe(rec) or nil
    if not rec or not ev then return end
    if rec.cat == "jade" and not ev.ready then
        refreshSelection()
        return
    end

    if not ev.ready then
        goLackTarget(ev.lackKind)
        return
    end

    if rec.cat == "jade" then
        local cands = ev.cands or {}
        if #cands == 1 then
            launchJadeEntry(cands[1], rec)
            return
        end
        local pickItems = {}
        for _, en in ipairs(cands) do
            if en.kind == "plaque" then
                local p = en.piece
                pickItems[#pickItems + 1] = {
                    key = p.id,
                    label = p.name or "素面无事牌",
                    sub = string.format("%s · 可精雕", Store.IsInCabinet(p) and "展柜" or "库存"),
                    piece = p,
                    active = true,
                    dotCol = { 218, 96, 76 },
                    data = en,
                }
            else
                local sl = en.slab
                Pack.InitRoughShape(sl.rough)
                local sName = JadeData.StoneName(sl.rough.stone)
                local zw = JadeData.ZhongWord(sl.rough.zhong or 0.6, sl.rough.stone)
                local halfLeft = "单片切料"
                pickItems[#pickItems + 1] = {
                    key = sl.id,
                    label = string.format("%s · %s", sName, zw),
                    sub = string.format("%s · 估%s金", halfLeft, Kit.FmtMoney(sl.bestVal or 0)),
                    icon = sl.rough.sprite,
                    active = true,
                    data = en,
                }
            end
        end
        OwnedPicker.Open({
            title = "选择玉料",
            items = pickItems,
            confirmText = "选用玉料",
            footerAction = hasWarehouseKind("jade") and {
                text = "去下料",
                onClick = function() openWarehouseByKind("jade", "玉石下料", refreshSelection) end,
            } or nil,
            onSelect = function(it) launchJadeEntry(it.data, rec) end,
        })
    elseif rec.cat == "mount" then
        local list = ev.cands or {}
        if #list == 1 then
            launchMountEntry(list[1], rec)
            return
        end
        local ord = S.focusOrder or (Store.state.orders and Store.state.orders[1]) or nil
        local pickItems = {}
        for _, lg in ipairs(list) do
            local sp = Species.SPECIES[lg.rough.species]
            local cut = Cuts.CUTS[lg.cutId]
            local matchOrd = ord and ord.kind == "gem" and ord.species == lg.rough.species
            pickItems[#pickItems + 1] = {
                key = lg.id,
                label = string.format("%s · %s", sp and sp.name or "宝石", cut and cut.name or "切工"),
                sub = string.format("%.2fct · 抛光%d%%", tonumber(lg.carat) or 1.0, floor((lg.polish or 0.96) * 100 + 0.5)),
                piece = { kind = "gem", loose = true, species = lg.rough.species, cut = lg.cutId, sat = lg.rough.sat, phenom = lg.rough.phenom or lg.rough.rare },
                active = true,
                dotCol = matchOrd and { 218, 96, 76 } or nil,
                data = lg,
            }
        end
        OwnedPicker.Open({
            title = "选择裸石",
            items = pickItems,
            confirmText = "选用裸石",
            onSelect = function(it) launchMountEntry(it.data, rec) end,
        })
    elseif rec.cat == "jade_ring" then
        local list = ev.cands or {}
        if #list == 1 then
            MountHelper.Open(list[1], { onDone = refreshSelection })
            return
        end
        local pickItems = {}
        for _, p in ipairs(list) do
            pickItems[#pickItems + 1] = {
                key = p.id,
                label = p.name or "素面蛋面",
                sub = string.format("%s · 估%s金", Store.IsInCabinet(p) and "展柜" or "库存", Kit.FmtMoney(p.price or 0)),
                piece = p,
                active = true,
                data = p,
            }
        end
        OwnedPicker.Open({
            title = "选择蛋面",
            items = pickItems,
            confirmText = "选用蛋面",
            onSelect = function(it) MountHelper.Open(it.data, { onDone = refreshSelection }) end,
        })
    elseif rec.cat == "bracelet" then
        App.Goto("bracelet_diy", { returnStage = "crafthub", returnTab = "multi" })
    elseif rec.cat == "bead_metal" then
        local mKey = ev.bestMetal or Store.BestOwnedMetal(1)
        if not mKey or not Store.ConsumeIngot(mKey, 1) then
            Kit.ShowToast("金银锭不足", true)
            refreshSelection()
            return
        end
        local md = MetalData.IngotDef(mKey)
        local unitGold = max(120, floor(((md.price or 1600) + 400) / 10 / 10 + 0.5) * 10)
        Store.AddBeads({
            matType = "metal", shape = "round", mm = 8.0, metal = mKey,
            unitVal = unitGold, name = md.name:gsub("锭", "") .. "古法珠",
        }, 8)
        Store.AddBeads({
            matType = "spacer", shape = "lotus", mm = 8.0, metal = mKey,
            unitVal = max(140, floor(unitGold * 1.15 / 10 + 0.5) * 10),
            name = md.name:gsub("锭", "") .. "莲花托",
        }, 4)
        Store.state.stats.forged = (Store.state.stats.forged or 0) + 1
        Store.Flush()
        Audio.Play("hammer", 0.85)
        Audio.Play("sparkle", 0.72)
        Kit.RefreshChrome()
        Kit.ShowToast(string.format("锻出%s珠×8 · 莲花托×4，已入珠匣", md.name:gsub("锭", "")))
        refreshSelection()
    elseif rec.cat == "alloy" then
        App.Goto("forge", { tab = "smelt", lockTab = true, returnStage = "crafthub", returnTab = "metal" })
    elseif rec.cat == "bracelet" then
        local bCnt = Store.TotalBeadCount()
        local cCnt = #Store.BraceletCharmCandidates()
        local rdy = (bCnt > 0 or cCnt > 0)
        return {
            ready = true,
            reqText = "散珠/绳结/挂件 自由配",
            ownText = string.format("散珠%d颗 · 可挂%d件", bCnt, cCnt),
            btnText = rdy and "打开手串台" or "进入手串台",
            btnVariant = rdy and "gold" or "jade",
        }
    elseif rec.cat == "bead_metal" then
        local best = Store.BestOwnedMetal(1)
        local tot = Store.TotalIngots()
        if best then
            local md = MetalData.IngotDef(best)
            return {
                ready = true,
                reqText = "金属锭×1 → 8圆珠+4隔片",
                ownText = string.format("将用%s（余%d）", md.name, tot),
                btnText = "锻造金银珠",
                btnVariant = "gold",
                bestMetal = best,
            }
        end
        local oreCnt = Store.OreCount()
        return {
            ready = false,
            reqText = "金属锭×1 → 8圆珠+4隔片",
            ownText = "暂无金银锭",
            btnText = (oreCnt > 0) and "去提纯" or "去采买",
            btnVariant = "secondary",
            lackKind = (oreCnt > 0) and "refinery" or "market_metal",
        }
    elseif rec.cat == "metal" then
        App.Goto("forge", { tab = "craft", mode = "hand", product = rec.key, lockProduct = true, metal = ev.bestMetal or "gold", returnStage = "crafthub", returnTab = "metal" })
    elseif rec.cat == "multi" then
        App.Goto("multiset", { style = rec.key, lockProduct = true, metal = ev.bestMetal or "gold", returnStage = "crafthub", returnTab = "multi" })
    end
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function()
            if S and S.returnStage then
                App.Goto(S.returnStage, S.returnData or {})
            else
                App.Goto("workshop", {})
            end
        end,
    }

    local tabs = {}
    for _, tb in ipairs(TABS) do
        local key = tb.key
        local b = makeUnderlineTab {
            id = "craftTab_" .. key,
            text = tb.label,
            onClick = function() switchTab(key) end,
        }
        tabBtns[key] = b
        tabs[#tabs + 1] = b
    end

    local tabRow = UI.Panel {
        id = "craftHubTabRow",
        position = "absolute",
        left = 14,
        right = 14,
        top = 54,
        height = 38,
        paddingHorizontal = 4,
        flexDirection = "row",
        pointerEvents = "box-none",
        children = tabs,
    }

    actionBtn = Kit.Btn {
        id = "craftHubActionBtn",
        text = "开始加工",
        variant = "gold",
        width = "100%",
        height = 42,
        fontSize = 14,
        onClick = triggerAction,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.ImageCover(vg, "Textures/Scenes/workshop_bench_bg.png", 0, 0, w, h, 0.90)
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, h)
            nvgFillColor(vg, nvgRGBA(18, 15, 11, 68))
            nvgFill(vg)

            local topGrad = nvgLinearGradient(vg, 0, 0, 0, 128, nvgRGBA(14, 12, 9, 108), nvgRGBA(14, 12, 9, 0))
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, 128)
            nvgFillPaint(vg, topGrad)
            nvgFill(vg)

            local tbX, tbY, tbW, tbH = 14, 54, w - 28, 38
            Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", tbX, tbY, tbW, tbH, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.98)
            nvgBeginPath(vg)
            nvgRect(vg, tbX + 4, tbY + 4, tbW - 8, tbH - 8)
            nvgFillColor(vg, nvgRGBA(64, 94, 82, 162))
            nvgFill(vg)
            for i = 1, 3 do
                local dx = floor(tbX + (tbW * i) / 4) + 0.5
                nvgBeginPath(vg)
                nvgMoveTo(vg, dx, tbY + 10)
                nvgLineTo(vg, dx, tbY + tbH - 10)
                nvgStrokeColor(vg, nvgRGBA(218, 192, 136, 68))
                nvgStrokeWidth(vg, 1.0)
                nvgStroke(vg)
            end

            local dockH = 176
            local dockY = h - 194
            local frameX = 14
            local frameW = w - 28
            local maxAvailH = max(250, dockY - 10 - 100)
            local cs = min(98, floor((frameW - 48) / 3), floor((maxAvailH - 116) / 2))
            cs = max(66, cs)
            local rowStride = cs + 28
            local totalGridH = rowStride + cs + 18
            local frameH = min(maxAvailH, 48 + totalGridH + 22)
            local frameY = floor(100 + (maxAvailH - frameH) * 0.42)
            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", frameX, frameY, frameW, frameH, { dstX = 22, dstY = 22, srcX = 46, srcY = 46 }, 0.94)
            nvgBeginPath(vg)
            nvgRect(vg, frameX + 8, frameY + 8, frameW - 16, frameH - 16)
            nvgFillColor(vg, nvgRGBA(68, 98, 86, 156))
            nvgFill(vg)

            local ord = S.focusOrder or (Store.state.orders and Store.state.orders[1]) or nil
            if ord then
                local sum = Economy.OrderSpecSummary(ord)
                local ordStr = "当前委托 · " .. (sum.itemName or "定制件")
                Draw.TextFit(vg, w * 0.5, frameY + 22, ordStr, frameW - 32, 12.5, { 248, 234, 198, 250 }, "c", "m", "serif", "normal")
                S.orderBannerRect = { x = frameX + 12, y = frameY + 6, w = frameW - 24, h = 30 }
            else
                Draw.TextFit(vg, w * 0.5, frameY + 22, "精加工台 · 选品类直达制作", frameW - 32, 12.5, { 248, 234, 198, 240 }, "c", "m", "serif", "normal")
                S.orderBannerRect = nil
            end
            nvgBeginPath(vg)
            nvgMoveTo(vg, frameX + 18, frameY + 38)
            nvgLineTo(vg, frameX + frameW - 18, frameY + 38)
            nvgStrokeColor(vg, nvgRGBA(218, 192, 136, 85))
            nvgStrokeWidth(vg, 1.0)
            nvgStroke(vg)

            local gridTop = frameY + 46
            local innerH = max(totalGridH, (frameY + frameH - 12) - gridTop)
            local gapX = min(14, max(8, floor((frameW - cs * 3 - 28) / 2)))
            local gw = cs * 3 + gapX * 2
            local x0 = floor((w - gw) * 0.5)
            local y0 = floor(gridTop + max(4, (innerH - totalGridH) * 0.5))

            S.cellRects = {}
            local list = S.visibleList or {}
            local evalCache = S.evalCache or {}
            for slot = 0, 5 do
                local idx = slot + 1
                local col = slot % 3
                local row = floor(slot / 3)
                local sx = x0 + col * (cs + gapX)
                local sy = y0 + row * rowStride
                local rec = list[idx]
                local isSel = (rec ~= nil and idx == (S.selIdx or 1))
                local ev = rec and (evalCache[rec.key] or evalRecipe(rec)) or nil

                if rec then
                    S.cellRects[idx] = { x = sx, y = sy, w = cs, h = cs + 24 }
                    local skinPath = isSel and "Textures/UI/btn_ink_active.png" or "Textures/UI/card_jade_item.png"
                    local slice = isSel and { dstX = 14, dstY = 12, srcX = 40, srcY = 36 } or { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }
                    local unready = (ev and not ev.ready) == true
                    Draw.NineSlice(vg, skinPath, sx, sy, cs, cs, slice, 1.0)
                    nvgBeginPath(vg)
                    nvgRect(vg, sx + 4, sy + 4, cs - 8, cs - 8)
                    nvgFillColor(vg, nvgRGBA(72, 104, 90, isSel and 168 or 132))
                    nvgFill(vg)

                    local icx, icy = sx + cs * 0.5, sy + cs * 0.5
                    if rec.icon then
                        Draw.ImageBox(vg, rec.icon, icx, icy, cs * 0.78, cs * 0.78, 0, 1.0, nil, 1.02)
                    elseif rec.piece then
                        PieceIcon2D.Draw(vg, rec.piece, icx, icy, cs * 0.84, cs * 0.84, {})
                    end
                    if unready then
                        nvgBeginPath(vg)
                        nvgRect(vg, sx + 5, sy + 5, cs - 10, cs - 10)
                        nvgFillColor(vg, nvgRGBA(20, 30, 26, 46))
                        nvgFill(vg)
                    end

                    local matchOrd = ord and recipeMatchesOrder(rec, ord)
                    if matchOrd or (ev and ev.ready) then
                        local dotCol = matchOrd and nvgRGBA(218, 96, 76, 245) or nvgRGBA(64, 186, 122, 240)
                        nvgBeginPath(vg)
                        nvgCircle(vg, sx + cs - 13, sy + 13, 3.6)
                        nvgFillColor(vg, dotCol)
                        nvgFill(vg)
                        nvgStrokeColor(vg, nvgRGBA(10, 14, 12, 230))
                        nvgStrokeWidth(vg, 1.4)
                        nvgStroke(vg)
                    end

                    local capCol = isSel and { 252, 226, 162, 255 } or (unready and { 222, 214, 198, 232 } or { 250, 244, 232, 255 })
                    Draw.TextFit(vg, icx, sy + cs + 14, rec.name, cs + 10, 12.5, capCol, "c", "m", "serif", "normal")
                else
                    nvgBeginPath(vg)
                    nvgRect(vg, sx + 2, sy + 2, cs - 4, cs - 4)
                    nvgFillColor(vg, nvgRGBA(30, 46, 40, 132))
                    nvgFill(vg)
                    nvgStrokeColor(vg, nvgRGBA(198, 174, 122, 62))
                    nvgStrokeWidth(vg, 1.0)
                    nvgStroke(vg)
                end
            end
            if #list == 0 then
                Draw.TextFit(vg, w * 0.5, y0 + rowStride - 10, "暂无可加工半料", gw - 16, 14, { 228, 218, 196, 215 }, "c", "m", "serif", "normal")
            end

            -- 底部洁净素宣详情卡
            local slipX, slipW = 16, w - 32
            Draw.NineSlice(vg, "Textures/UI/card_order_ivory.png", slipX, dockY, slipW, dockH, ORDER_CARD_SLICE, 1.0)

            local curRec = (S.selIdx and S.selIdx >= 1) and list[S.selIdx] or nil
            local curEv = curRec and (S.curEval or evalCache[curRec.key]) or nil
            if curRec and curEv then
                local lcx, lcy = slipX + 54, dockY + 58
                if nvgRadialGradient then
                    local sh = nvgRadialGradient(vg, lcx, lcy + 4, 4, 44, nvgRGBA(48, 34, 20, 46), nvgRGBA(48, 34, 20, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, lcx, lcy + 4, 44)
                    nvgFillPaint(vg, sh)
                    nvgFill(vg)
                end
                if curRec.icon then
                    Draw.ImageBox(vg, curRec.icon, lcx, lcy, 76, 76, 0, 1.0, nil, 1.02)
                elseif curRec.piece then
                    PieceIcon2D.Draw(vg, curRec.piece, lcx, lcy, 82, 82, {})
                end

                local rx = slipX + 106
                local rw = slipW - 122
                Draw.TextFit(vg, rx, dockY + 30, curRec.name, rw - 44, 18, { 34, 24, 16, 255 }, "l", "m", "serif", "bold")
                if ord and recipeMatchesOrder(curRec, ord) then
                    local nw = min(rw - 48, Draw.MeasureWidth(vg, curRec.name, 18, "serif", "bold"))
                    local tx = rx + nw + 8
                    nvgBeginPath(vg)
                    nvgRect(vg, tx, dockY + 21, 32, 18)
                    nvgFillColor(vg, nvgRGBA(168, 46, 42, 24))
                    nvgFill(vg)
                    Draw.Text(vg, tx + 16, dockY + 30, "委托", 10.5, { 164, 42, 38, 255 }, "c", "m", "serif", "normal")
                end

                nvgBeginPath(vg)
                nvgMoveTo(vg, rx, dockY + 46)
                nvgLineTo(vg, slipX + slipW - 16, dockY + 46)
                nvgStrokeColor(vg, nvgRGBA(178, 154, 114, 120))
                nvgStrokeWidth(vg, 1.0)
                nvgStroke(vg)

                Draw.Text(vg, rx, dockY + 66, "所需原料", 12, { 112, 92, 68, 255 }, "l", "m", "serif", "normal")
                Draw.TextFit(vg, slipX + slipW - 18, dockY + 66, curEv.reqText or "", rw - 58, 12, { 42, 30, 20, 255 }, "r", "m", "serif", "normal")

                Draw.Text(vg, rx, dockY + 90, "当前库存", 12, { 112, 92, 68, 255 }, "l", "m", "serif", "normal")
                local ownCol = curEv.ready and { 36, 122, 74, 255 } or { 164, 58, 44, 255 }
                Draw.TextFit(vg, slipX + slipW - 18, dockY + 90, curEv.ownText or "", rw - 58, 12, ownCol, "r", "m", "serif", "normal")
            elseif S.tab == "jade" then
                Draw.TextFit(vg, slipX + slipW * 0.5, dockY + 46, "暂无符合半料", slipW - 36, 16, { 68, 52, 36, 235 }, "c", "m", "serif", "bold")
                local subEmpty = (#(Store.state.jadeSlabs or {}) > 0) and "现有切料暂无适配坯型" or "请先前往工坊下料切石"
                Draw.TextFit(vg, slipX + slipW * 0.5, dockY + 74, subEmpty, slipW - 36, 12, { 112, 92, 68, 225 }, "c", "m", "serif", "normal")
            end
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
            local br = S.orderBannerRect
            local ord = S.focusOrder or (Store.state.orders and Store.state.orders[1]) or nil
            if br and ord and x >= br.x and x <= br.x + br.w and y >= br.y and y <= br.y + br.h then
                local ot, ok = orderTargetTabAndKey(ord)
                if ot then
                    Audio.Play("click", 0.65)
                    switchTab(ot, ok, true)
                end
                return
            end
            for idx, r in pairs(S.cellRects or {}) do
                if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
                    S.selIdx = idx
                    Audio.Play("click", 0.65)
                    refreshSelection()
                    return
                end
            end
        end,
    }

    page = UI.Panel {
        id = "craftHubPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            tabRow,
            UI.Panel {
                position = "absolute",
                left = 30,
                right = 30,
                bottom = 32,
                height = 42,
                children = { actionBtn },
            },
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
    Gfx.SetBgColor(0.024, 0.020, 0.018)

    local initTab = data.tab
    local initKey = data.key
    if data.focusOrder then
        local ot, ok = orderTargetTabAndKey(data.focusOrder)
        if ot then
            initTab = initTab or ot
            initKey = initKey or ok
        end
    end
    if not initTab or not RECIPES[initTab] then
        initTab = "jade"
    end

    S = {
        tab = initTab,
        selIdx = 1,
        focusOrder = data.focusOrder,
        returnStage = data.returnStage,
        returnData = data.returnData,
        cellRects = {},
        visibleList = {},
        evalCache = {},
    }
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText(S.returnStage == "market" and "经营" or "工坊")
    end
    switchTab(initTab, initKey)
    Kit.RefreshChrome()
end

function M.Update(_)
end

function M.Exit()
    OwnedPicker.Close()
    MountHelper.Close()
    S = nil
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        tabBtns = tabBtns,
        actionBtn = actionBtn,
        switchTab = switchTab,
        triggerAction = triggerAction,
        evalRecipe = evalRecipe,
    }
end

return M
