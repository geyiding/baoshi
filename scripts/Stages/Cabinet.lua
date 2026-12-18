-- 展柜主页：纯 2D 3×3 深红木黄铜丝绒展柜（零常驻 3D，放百件零卡顿） + 点格进入单件 3D 手转鉴赏
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local PieceDetailModal = require("Gui/PieceDetailModal")
local CelebrateOverlay = require("Gui/CelebrateOverlay")
local CertData = require("Data/CertData")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local MountHelper = require("Gui/MountHelper")
local Config = require("Config")
local Gfx = require("Core/Gfx")
local Judge = require("Core/Judge")
local Bench = require("Stages/Bench")
local Piece = require("Stages/Piece")
local Species = require("Data/Species")
local MetalData = require("Data/MetalData")
local JadeData = require("Data/JadeData")
local VaultCatalog = require("Core/VaultCatalog")
local Pack = require("Core/Pack")
local App = require("App")

local M = {}
local C = Theme.C

local floor, min, max, ceil, sqrt = math.floor, math.min, math.max, math.ceil, math.sqrt

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, inspectPanel, shelfBar, shelfLbl, modeBar, cabTabBtn, vaultTabBtn, chrTabBtn
---@type table|nil
local vaultBar, vaultPagerBar, vaultPageLbl, vaultPrevBtn, vaultNextBtn, vaultAllBtn, vaultCraftBtn
---@type table|nil
local vaultDock, vaultTitleLbl, vaultMetaLbl, vaultSubLbl, vaultAct1Btn, vaultAct2Btn
local vaultCatBtns = {}
---@type table|nil
local chrBar, chrPageLbl, chrPrevBtn, chrNextBtn
---@type table|nil
local certTitleLbl, certSubLbl, certQuoteLbl, certDeliverBtn, certVipBtn, certCarveBtn, certMountBtn, certMoveBtn, certShowcaseBtn, certViewBtn, lightBtn, certActRow1
---@type table|nil
local qaMountHooks = nil
---@type table|nil
local deliverCfmMask, deliverCfmBodyLbl, deliverCfmOkCb
---@type table[]
local certFactLabels = {}

local LIGHT_MODES = {
    { label = "暖光", bg = { 0.043, 0.035, 0.031 }, keyCol = { 1.0, 0.95, 0.86 }, keyMul = 1.65, rimMul = 0.90, pieceLight = 1.00 },
    { label = "冷光", bg = { 0.028, 0.036, 0.048 }, keyCol = { 0.86, 0.94, 1.00 }, keyMul = 1.80, rimMul = 1.05, pieceLight = 1.08 },
    { label = "暗室", bg = { 0.010, 0.010, 0.014 }, keyCol = { 1.0, 0.88, 0.68 }, keyMul = 1.00, rimMul = 1.25, pieceLight = 0.82 },
}

local function applyInspectLight()
    if not S then return end
    local lm = LIGHT_MODES[S.lightIdx or 1] or LIGHT_MODES[1]
    Gfx.SetBgColor(lm.bg[1], lm.bg[2], lm.bg[3])
    if Gfx.keyLight then
        Gfx.keyLight.color = Color(lm.keyCol[1], lm.keyCol[2], lm.keyCol[3])
        Gfx.keyLight.brightness = lm.keyMul
    end
    if Gfx.rimLight then Gfx.rimLight.brightness = lm.rimMul end
    if S.inspectHandle and S.inspectHandle.SetLight then S.inspectHandle:SetLight(lm.pieceLight) end
    if lightBtn then lightBtn:SetText(lm.label) end
end

local function normalizePieceSlots()
    local ps = Store.CabinetPieces()
    local used = {}
    for _, p in ipairs(ps) do
        if type(p.slot) == "number" and p.slot >= 1 and not used[p.slot] then
            used[p.slot] = true
        else
            p.slot = nil
        end
    end
    local nextFree = 1
    for _, p in ipairs(ps) do
        if not p.slot then
            while used[nextFree] do nextFree = nextFree + 1 end
            p.slot = nextFree
            used[nextFree] = true
        end
    end
end

local function vaultFilteredList()
    local cat = (S and S.vaultCat) or "pieces"
    if S and S.pickTargetSlot then
        cat = "pieces"
    end
    return VaultCatalog.ItemsForTab(cat, { pickSlot = S and S.pickTargetSlot })
end

local function refreshTabHeaders()
    if not S then return end
    local cap = Config.CabinetCapacity(Store.state)
    local cabN = Store.CabinetCount()
    local vaultN = VaultCatalog.TotalCount()
    if cabTabBtn then
        cabTabBtn:SetText(string.format("展柜 %d/%d", cabN, cap))
        cabTabBtn:SetVisualState(S.tab == 1 and "gold" or "ink", S.tab == 1 and { 24, 28, 24, 255 } or { 228, 222, 208, 255 }, 1.0)
    end
    if vaultTabBtn then
        vaultTabBtn:SetText(vaultN > 0 and string.format("库存 %d", vaultN) or "库存")
        vaultTabBtn:SetVisualState(S.tab == 2 and "gold" or "ink", S.tab == 2 and { 24, 28, 24, 255 } or { 228, 222, 208, 255 }, 1.0)
    end
    if chrTabBtn then
        chrTabBtn:SetVisualState(S.tab == 3 and "gold" or "ink", S.tab == 3 and { 24, 28, 24, 255 } or { 228, 222, 208, 255 }, 1.0)
    end
end

local function selectedVaultEntry()
    if not S then return nil end
    local list = S.vaultItems or {}
    local idx = S.vaultSelIdx or 1
    return (idx >= 1 and list[idx]) or nil
end

local function refreshVaultDock()
    if not S then return end
    local show = (S.tab == 2 and not S.inspectPiece)
    if vaultDock then vaultDock:SetVisible(show) end
    if not show then return end
    local sel = selectedVaultEntry()
    if not sel then
        if vaultTitleLbl then vaultTitleLbl:SetText("当前分类暂空") end
        if vaultMetaLbl then
            vaultMetaLbl:SetText("")
            vaultMetaLbl:SetVisible(false)
            vaultMetaLbl:SetStyle({ height = 0 })
        end
        if vaultSubLbl then vaultSubLbl:SetText("下矿、开石或前往坊市获取后均汇集于此") end
        if vaultAct1Btn then vaultAct1Btn:SetVisible(false) end
        if vaultAct2Btn then vaultAct2Btn:SetVisible(false) end
        return
    end
    if vaultTitleLbl then vaultTitleLbl:SetText(sel.title or "藏品") end
    if vaultMetaLbl then
        local mTxt = (type(sel.meta) == "string" and sel.meta ~= "") and sel.meta or nil
        if mTxt then
            vaultMetaLbl:SetText(mTxt)
            vaultMetaLbl:SetVisible(true)
            vaultMetaLbl:SetStyle({ height = 18 })
        else
            vaultMetaLbl:SetText("")
            vaultMetaLbl:SetVisible(false)
            vaultMetaLbl:SetStyle({ height = 0 })
        end
    end
    if vaultSubLbl then vaultSubLbl:SetText(sel.sub or "") end
    local a1 = sel.act1Label
    local a2 = sel.act2Label
    if sel.kind == "piece" and sel.piece then
        if S.pickTargetSlot then
            a1 = "上架展柜"
            a2 = "鉴赏"
        else
            a1 = "鉴赏详情"
            a2 = Store.IsInVault(sel.piece) and (Store.CanDisplayInCabinet(sel.piece) and "上架" or nil) or nil
        end
    end
    if vaultAct1Btn then
        vaultAct1Btn:SetVisible(a1 ~= nil)
        if a1 then vaultAct1Btn:SetText(a1) end
    end
    if vaultAct2Btn then
        vaultAct2Btn:SetVisible(a2 ~= nil)
        if a2 then vaultAct2Btn:SetText(a2) end
    end
end

local function refreshVaultBar()
    if not S then return end
    local list = S.vaultItems or vaultFilteredList()
    local totalP = max(1, ceil(#list / 9))
    S.vaultPage = max(1, min(totalP, S.vaultPage or 1))
    if vaultBar then vaultBar:SetVisible(S.tab == 2 and not S.inspectPiece) end
    if vaultPagerBar then vaultPagerBar:SetVisible(S.tab == 2 and not S.inspectPiece) end
    if vaultPageLbl then vaultPageLbl:SetText(string.format("%d / %d", S.vaultPage, totalP)) end
    if vaultPrevBtn then vaultPrevBtn:SetDisabled(S.vaultPage <= 1) end
    if vaultNextBtn then vaultNextBtn:SetDisabled(S.vaultPage >= totalP) end
    local curCat = S.pickTargetSlot and "pieces" or (S.vaultCat or "pieces")
    for _, tb in ipairs(VaultCatalog.TABS) do
        local b = vaultCatBtns[tb.key]
        if b then
            b:SetActive(curCat == tb.key, "gold", S.pickTargetSlot ~= nil and tb.key ~= "pieces")
            b:SetDisabled(S.pickTargetSlot ~= nil and tb.key ~= "pieces")
        end
    end
    refreshVaultDock()
end

local function refreshChronicleBar()
    if not S then return end
    local list = Store.state.chronicle or {}
    local totalP = max(1, ceil(#list / 4))
    S.chrPage = max(1, min(totalP, S.chrPage or 1))
    if chrBar then chrBar:SetVisible(S.tab == 3 and not S.inspectPiece) end
    if chrPageLbl then chrPageLbl:SetText(string.format("%d / %d 页", S.chrPage, totalP)) end
    if chrPrevBtn then chrPrevBtn:SetDisabled(S.chrPage <= 1) end
    if chrNextBtn then chrNextBtn:SetDisabled(S.chrPage >= totalP) end
end

local function switchModeTab(tabIdx)
    if not S then return end
    if tabIdx == 2 then
        S.tab = 2
    elseif tabIdx == 3 then
        S.tab = 3
        S.pickTargetSlot = nil
    else
        S.tab = 1
        S.pickTargetSlot = nil
    end
    refreshTabHeaders()
    if shelfBar then
        local cap = Config.CabinetCapacity(Store.state)
        local cabN = Store.CabinetCount()
        local totalShelves = max(1, ceil(max(cap, cabN) / 9))
        shelfBar:SetVisible(S.tab == 1 and totalShelves > 1 and not S.inspectPiece)
    end
    refreshVaultBar()
    refreshChronicleBar()
end

local function rebuildCabinetSlots()
    if not S then return end
    normalizePieceSlots()
    local ps = Store.CabinetPieces()
    local cap = Config.CabinetCapacity(Store.state)
    local totalShelves = max(1, math.ceil(max(cap, #ps) / 9))
    S.shelfPage = max(1, min(totalShelves, S.shelfPage or 1))
    if shelfBar then shelfBar:SetVisible(S.tab == 1 and totalShelves > 1 and not S.inspectPiece) end
    if shelfLbl then
        shelfLbl:SetText(string.format("第%d柜 · %d/%d", S.shelfPage, #ps, cap))
    end

    local firstSlot = (S.shelfPage - 1) * 9 + 1
    local lastSlot = firstSlot + 8
    local slotMap = {}
    for _, p in ipairs(ps) do
        local sl = p.slot or 1
        if sl >= firstSlot and sl <= lastSlot then
            slotMap[sl - firstSlot] = p
        end
    end
    S.slotMap = slotMap

    local vList = vaultFilteredList()
    S.vaultItems = vList
    local vPages = max(1, ceil(#vList / 9))
    S.vaultPage = max(1, min(vPages, S.vaultPage or 1))
    local vStart = (S.vaultPage - 1) * 9 + 1
    if #vList == 0 then
        S.vaultSelIdx = 0
    elseif not S.vaultSelIdx or S.vaultSelIdx < vStart or S.vaultSelIdx > min(#vList, vStart + 8) then
        S.vaultSelIdx = vStart
    end
    local vaultMap = {}
    for idx0 = 0, 8 do
        vaultMap[idx0] = vList[vStart + idx0]
    end
    S.vaultMap = vaultMap

    refreshTabHeaders()
    refreshVaultBar()
end

local function setVaultCat(catKey)
    if not S then return end
    if S.pickTargetSlot and catKey ~= "pieces" then return end
    S.vaultCat = catKey or "pieces"
    S.vaultPage = 1
    S.vaultSelIdx = 1
    rebuildCabinetSlots()
end

local function setVaultFilter(f)
    if not S then return end
    S.vaultFilter = (f == "craftable") and "craftable" or "all"
    if S.vaultFilter == "craftable" then
        S.vaultCat = "semi"
    end
    S.vaultPage = 1
    S.vaultSelIdx = 1
    rebuildCabinetSlots()
end

local function setHome2DBackground()
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.024, 0.016, 0.014)
    if Gfx.keyLight then Gfx.keyLight.color = Color(1.0, 1.0, 1.0); Gfx.keyLight.brightness = 1.65 end
    if Gfx.rimLight then Gfx.rimLight.brightness = 0.90 end
end

local function closeInspect()
    if not S then return end
    if S.inspectHandle then S.inspectHandle:Destroy(); S.inspectHandle = nil end
    if S.inspectRoot then S.inspectRoot:Remove(); S.inspectRoot = nil end
    S.inspectTurn = nil
    S.inspectPiece = nil
    S.matchOrderIdx = nil
    if lightBtn then lightBtn:SetVisible(false) end
    if inspectPanel then inspectPanel:SetVisible(false) end
    MountHelper.Close()
    if modeBar then modeBar:SetVisible(true) end
    setHome2DBackground()
    rebuildCabinetSlots()
    refreshChronicleBar()
end

local function openInspect(piece)
    if not S or not piece then return end
    local info = Piece.CertInfo(piece)
    if not info then return end

    S.inspectPiece = piece
    if modeBar then modeBar:SetVisible(false) end
    if shelfBar then shelfBar:SetVisible(false) end
    if vaultBar then vaultBar:SetVisible(false) end
    if vaultPagerBar then vaultPagerBar:SetVisible(false) end
    if vaultDock then vaultDock:SetVisible(false) end
    if chrBar then chrBar:SetVisible(false) end

    if S.inspectHandle then S.inspectHandle:Destroy(); S.inspectHandle = nil end
    if S.inspectRoot then S.inspectRoot:Remove(); S.inspectRoot = nil end
    S.inspectRoot = S.root:CreateChild("InspectRoot")

    Bench.Setup(S.inspectRoot, { cam = { 0, 1.35, -8.4 }, look = { 0, -0.34, 0 }, fov = 36, floor = "leather", floorY = -1.22, shadowR = 1.1 })
    local itemNode = S.inspectRoot:CreateChild("InspectTurn")
    itemNode.position = (piece.kind == "jade" or piece.kind == "multi" or piece.kind == "bracelet" or piece.mount == "pendant") and Vector3(0, 0.34, 0) or Vector3(0, 0.08, 0)
    -- 取消自转：正面静止进入，玩家可自由拖转细赏
    S.inspectTurn = Bench.Turn.new(itemNode, { mode = "turntable", yaw = 0, pitch = -12, auto = 0.0, minP = -95, maxP = 95 })
    S.inspectHandle = Piece.Build(itemNode, piece, { bounces = 5, steps = 20 })
    S.lightIdx = 1
    if lightBtn then lightBtn:SetVisible(true) end
    applyInspectLight()

    certTitleLbl:SetText(info.title .. (info.unique and " · 孤品" or ""))
    if CertData.IsUnverified(piece) then
        certSubLbl:SetText(string.format("%s · 外观估 %s 元（未验真）", info.gradeName, Kit.FmtMoney(piece.apparentPrice or info.price)))
    else
        certSubLbl:SetText(string.format("%s · 估价 %s 元", info.gradeName, Kit.FmtMoney(info.price)))
    end
    for i = 1, 4 do
        local f = info.facts[i]
        if certFactLabels[i] and f then
            certFactLabels[i].k:SetText(f[1])
            certFactLabels[i].v:SetText(f[2])
        end
    end
    certQuoteLbl:SetText(info.quote)
    local inCab = Store.IsInCabinet(piece)
    local canVip = false
    if piece.master then
        if certVipBtn then certVipBtn:SetVisible(false) end
        if certShowcaseBtn then certShowcaseBtn:SetVisible(false) end
        if certMoveBtn then certMoveBtn:SetVisible(false) end
    else
        local canDisp = Store.CanDisplayInCabinet(piece)
        canVip = canDisp and ((piece.grade or 0) >= 3 or piece.unique == true or piece.phenomName ~= nil)
        if certVipBtn then certVipBtn:SetVisible(canVip) end
        if certMoveBtn then
            if inCab then
                certMoveBtn:SetVisible(true)
                certMoveBtn:SetText("入库")
                certMoveBtn:SetVisualState("ink", { 228, 222, 208, 255 }, 1.0)
            elseif canDisp then
                certMoveBtn:SetVisible(true)
                certMoveBtn:SetText("上架")
                certMoveBtn:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
            else
                certMoveBtn:SetVisible(false)
            end
        end
        if certShowcaseBtn then
            local hasShow = inCab and Config.HasAbility(Store.state, "cabinet")
            certShowcaseBtn:SetVisible(hasShow)
            if hasShow then
                local isShow = Store.state.showcasePieceId == piece.id
                certShowcaseBtn:SetText(isShow and "撤镇" or "镇店")
            end
        end
    end
    local ordIdx = Economy.FindMatchingOrderForPiece(piece)
    if ordIdx then
        certDeliverBtn:SetVisible(true)
        certDeliverBtn:SetText("交委托")
        S.matchOrderIdx = ordIdx
    else
        certDeliverBtn:SetVisible(false)
        S.matchOrderIdx = nil
    end
    local canCarve = Store.CanCarvePiece(piece)
    local canMount = Store.CanMountPiece(piece)
    if certCarveBtn then
        certCarveBtn:SetVisible(canCarve)
    end
    if certMountBtn then
        certMountBtn:SetVisible(canMount)
    end
    if certActRow1 then
        local hasRow1 = (not piece.master) and ((ordIdx ~= nil) or canCarve or canMount or canVip)
        certActRow1:SetVisible(hasRow1)
        certActRow1:SetStyle({ height = hasRow1 and 40 or 0, marginTop = hasRow1 and 2 or 0 })
    end
    if certViewBtn then
        local hasCert = type(piece.cert) == "table"
        certViewBtn:SetText(hasCert and "证书" or "详档")
        certViewBtn:SetVisualState(hasCert and "gold" or "ink", hasCert and { 24, 28, 24, 255 } or { 228, 222, 208, 255 }, 1.0)
        certViewBtn:SetVisible(true)
    end
    inspectPanel:SetVisible(true)
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function()
            if S and S.inspectPiece then
                Audio.Play("click")
                closeInspect()
            elseif S and S.fromWorkshop then
                App.Goto("workshop", {})
            else
                App.Goto("home", {})
            end
        end,
    }

    cabTabBtn = Kit.Btn {
        text = "展柜", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 34, fontSize = 12, paddingHorizontal = 2,
        onClick = function() Audio.Play("click", 0.65); switchModeTab(1) end,
    }
    vaultTabBtn = Kit.Btn {
        text = "库存", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 34, fontSize = 12, paddingHorizontal = 2,
        onClick = function() Audio.Play("click", 0.65); switchModeTab(2) end,
    }
    chrTabBtn = Kit.Btn {
        text = "战绩", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 34, fontSize = 12, paddingHorizontal = 2,
        onClick = function() Audio.Play("click", 0.65); switchModeTab(3) end,
    }
    modeBar = UI.Panel {
        position = "absolute", left = 14, right = 14, top = 54,
        flexDirection = "row", gap = 6, pointerEvents = "box-none",
        children = { cabTabBtn, vaultTabBtn, chrTabBtn },
    }

    vaultCatBtns = {}
    local catChildren = {}
    for _, tb in ipairs(VaultCatalog.TABS) do
        local b = Kit.Btn {
            text = tb.label, variant = "secondary", flexGrow = 1, flexBasis = 0, height = 30, fontSize = 11.5, paddingHorizontal = 2,
            onClick = function() Audio.Play("click", 0.6); setVaultCat(tb.key) end,
        }
        vaultCatBtns[tb.key] = b
        catChildren[#catChildren + 1] = b
    end
    vaultAllBtn = vaultCatBtns.pieces
    vaultCraftBtn = vaultCatBtns.semi
    vaultPrevBtn = Kit.Btn {
        text = "上页", variant = "secondary", width = 72, height = 28, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function()
            if not S then return end
            S.vaultPage = max(1, (S.vaultPage or 1) - 1)
            rebuildCabinetSlots()
        end,
    }
    vaultPageLbl = UI.Label { text = "1 / 1", fontSize = 12, height = 19, fontWeight = "normal", fontColor = C.gold, whiteSpace = "nowrap" }
    vaultNextBtn = Kit.Btn {
        text = "下页", variant = "secondary", width = 72, height = 28, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function()
            if not S then return end
            local list = S.vaultItems or vaultFilteredList()
            local totalP = max(1, ceil(#list / 9))
            S.vaultPage = min(totalP, (S.vaultPage or 1) + 1)
            rebuildCabinetSlots()
        end,
    }
    vaultBar = UI.Panel {
        position = "absolute", left = 12, right = 12, top = 96, height = 30,
        flexDirection = "row", gap = 4,
        visible = false, pointerEvents = "box-none",
        children = catChildren,
    }
    vaultPagerBar = UI.Panel {
        position = "absolute", left = 16, right = 16, bottom = 126, height = 30,
        flexDirection = "row", justifyContent = "space-between", alignItems = "center",
        visible = false, pointerEvents = "box-none",
        children = { vaultPrevBtn, vaultPageLbl, vaultNextBtn },
    }

    local function removeWarehouseRough(target)
        local wh = Store.state and Store.state.warehouse
        if type(wh) ~= "table" or not target then return end
        for i = #wh, 1, -1 do
            local it = wh[i]
            if it == target or (target.id and it and it.id == target.id) then
                table.remove(wh, i)
                break
            end
        end
        Store.MarkDirty()
    end

    local function executeVaultAction(slotNo)
        local sel = selectedVaultEntry()
        if not sel then return end
        if sel.kind == "piece" and sel.piece then
            local p = sel.piece
            if slotNo == 1 and S.pickTargetSlot then
                local ok, slotOrErr = Store.MoveToCabinet(p.id, S.pickTargetSlot)
                if not ok then
                    Kit.ShowToast(tostring(slotOrErr), true)
                    return
                end
                Audio.Play("pop")
                Kit.ShowToast(string.format("已上架至第%d位", slotOrErr))
                S.pickTargetSlot = nil
                switchModeTab(1)
                rebuildCabinetSlots()
            elseif slotNo == 2 and Store.IsInVault(p) and Store.CanDisplayInCabinet(p) then
                local ok, slotOrErr = Store.MoveToCabinet(p.id)
                if not ok then
                    Kit.ShowToast(tostring(slotOrErr), true)
                    return
                end
                Audio.Play("pop")
                Kit.ShowToast(string.format("已上架至第%d位", slotOrErr))
                rebuildCabinetSlots()
            else
                Audio.Play("click", 0.7)
                openInspect(p)
            end
            return
        end
        if sel.kind == "rough" and sel.rough then
            local r = sel.rough
            if slotNo == 2 or r.kind == "fossil" then
                App.Goto("market_hub", { view = "buyback_shop", buybackTab = (r.kind == "fossil") and "fossil" or "rough" })
                return
            end
            removeWarehouseRough(r)
            if r.kind == "ore" then
                Store.AddRawOreChunk(r)
                Store.MarkDirty()
                App.Goto("refinery", {})
            elseif r.preStripped then
                App.Goto("plan", { rough = r })
            elseif r.kind == "jade" then
                App.Goto("jadecut", { rough = r, publicMode = false })
            else
                App.Goto("strip", { rough = r })
            end
            return
        end
        if sel.kind == "slab" and sel.slab then
            local sl = sel.slab
            App.Goto("jadeplan", {
                slabId = sl.id, rough = sl.rough, cut = sl.cut, usedB = sl.usedB, usedA = sl.usedA,
                returnStage = "cabinet", returnTab = 2,
            })
        elseif sel.kind == "loose_gem" and sel.looseGem then
            local lg = sel.looseGem
            if Store.TotalIngots() > 0 then
                App.session = Store.BuildSessionFromLooseGem(lg)
                App.Goto("setting", { looseGemId = lg.id, metal = Store.BestOwnedMetal(1), returnStage = "cabinet" })
            else
                Kit.ShowToast("暂无金银锭，先备锭镶嵌")
                App.Goto("crafthub", { tab = "mount" })
            end
        elseif sel.kind == "piece_carve" and sel.piece then
            App.Goto("jadecarve", { sourcePiece = sel.piece, returnStage = "cabinet", returnTab = 2 })
        elseif sel.kind == "piece_mount" and sel.piece then
            MountHelper.Open(sel.piece, { onDone = function() rebuildCabinetSlots() end })
        elseif sel.kind == "ingot" then
            App.Goto("crafthub", { tab = (slotNo == 2) and "mount" or "metal" })
        elseif sel.kind == "dust" or sel.kind == "raw_ore" then
            App.Goto("refinery", {})
        elseif sel.kind == "mold" then
            App.Goto("crafthub", { tab = "metal" })
        elseif sel.kind == "bead" or sel.kind == "cord" then
            App.Goto("bracelet_diy", {})
        elseif sel.kind == "melee" or sel.kind == "accessory" then
            App.Goto("crafthub", { tab = "multi" })
        end
    end

    local vaultThumbCanvas = Kit.Canvas {
        position = "relative", width = 68, height = 68, flexShrink = 0, pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            local sel = selectedVaultEntry()
            Draw.RoundRect(vg, 0, 0, cw, ch, 8, nvgRGBA(12, 20, 17, 236), nvgRGBA(223, 193, 134, 120), 1.0)
            if sel then
                VaultCatalog.DrawItemThumb(vg, sel, cw * 0.5, ch * 0.5, 56)
            end
        end,
    }
    vaultTitleLbl = UI.Label {
        text = "全部资产", fontSize = 14, height = 21, fontFamily = "serif", fontWeight = "normal", fontColor = C.gold, whiteSpace = "nowrap",
    }
    vaultMetaLbl = UI.Label {
        text = "", fontSize = 11, height = 18, fontColor = C.jade, whiteSpace = "nowrap",
    }
    vaultSubLbl = UI.Label {
        text = "", fontSize = 11.5, height = 19, fontColor = C.paper, whiteSpace = "nowrap",
    }
    vaultAct1Btn = Kit.Btn {
        text = "鉴赏详情", variant = "gold", flexGrow = 1, flexBasis = 0, height = 34, fontSize = 12, paddingHorizontal = 4,
        onClick = function() executeVaultAction(1) end,
    }
    vaultAct2Btn = Kit.Btn {
        text = "上架", variant = "secondary", flexGrow = 0.85, flexBasis = 0, height = 34, fontSize = 12, paddingHorizontal = 4, visible = false,
        onClick = function() executeVaultAction(2) end,
    }
    vaultDock = Kit.SkinPanel {
        skin = "card",
        position = "absolute", left = 12, right = 12, bottom = 12, height = 110, padding = 9,
        flexDirection = "row", alignItems = "center", gap = 10,
        visible = false, pointerEvents = "auto",
        children = {
            vaultThumbCanvas,
            UI.Panel {
                flexGrow = 1, flexShrink = 1, height = 92, justifyContent = "space-between",
                children = {
                    UI.Panel { width = "100%", gap = 0, children = { vaultTitleLbl, vaultMetaLbl, vaultSubLbl } },
                    UI.Panel { width = "100%", height = 34, flexDirection = "row", gap = 6, children = { vaultAct1Btn, vaultAct2Btn } },
                },
            },
        },
    }

    chrPageLbl = UI.Label { text = "1 / 1 页", fontSize = 12, fontWeight = "normal", fontColor = C.gold, whiteSpace = "nowrap" }
    chrPrevBtn = Kit.Btn {
        text = "上页", variant = "secondary", width = 78, height = 36, fontSize = 12,
        onClick = function() if S then S.chrPage = max(1, (S.chrPage or 1) - 1); refreshChronicleBar() end end,
    }
    chrNextBtn = Kit.Btn {
        text = "下页", variant = "secondary", width = 78, height = 36, fontSize = 12,
        onClick = function() if S then S.chrPage = (S.chrPage or 1) + 1; refreshChronicleBar() end end,
    }
    chrBar = UI.Panel {
        position = "absolute", left = 18, right = 18, bottom = 18,
        flexDirection = "row", justifyContent = "space-between", alignItems = "center",
        visible = false, pointerEvents = "box-none",
        children = { chrPrevBtn, chrPageLbl, chrNextBtn },
    }

    shelfLbl = UI.Label { text = "第1柜 · 3/9", fontSize = 11.5, fontFamily = Theme.Family("第1柜", "serif"), fontWeight = "normal", fontColor = C.gold }
    shelfBar = UI.Panel {
        position = "absolute", left = 16, right = 16, bottom = 16, height = 32,
        flexDirection = "row", justifyContent = "center", alignItems = "center", gap = 10,
        visible = false, pointerEvents = "box-none",
        children = {
            Kit.Btn { text = "‹", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4, onClick = function()
                if not S then return end
                S.shelfPage = max(1, (S.shelfPage or 1) - 1)
                rebuildCabinetSlots()
            end },
            shelfLbl,
            Kit.Btn { text = "›", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4, onClick = function()
                if not S then return end
                local cap = Config.CabinetCapacity(Store.state)
                local totalShelves = max(1, math.ceil(max(cap, Store.CabinetCount()) / 9))
                S.shelfPage = min(totalShelves, (S.shelfPage or 1) + 1)
                rebuildCabinetSlots()
            end },
        },
    }

    -- 单件特写鉴赏宣纸证书（下半屏浮动卡，上方保持 3D 拖转区）
    certTitleLbl = UI.Label { text = "藏品", fontSize = 18, fontFamily = "serif", fontWeight = "bold", fontColor = { 28, 20, 14, 255 } }
    certSubLbl = UI.Label { text = "估价", fontSize = 13, fontColor = { 163, 38, 46, 255 }, fontWeight = "normal" }
    certQuoteLbl = UI.Label { text = "", width = "100%", fontSize = 11.5, fontColor = { 68, 52, 38, 255 }, whiteSpace = "normal" }
    certFactLabels = {}
    local factCols = {}
    for i = 1, 4 do
        local vLbl = UI.Label { text = "-", fontSize = 12, fontColor = { 28, 20, 14, 255 }, fontWeight = "normal" }
        local kLbl = UI.Label { text = "-", fontSize = 10.5, fontColor = { 112, 92, 74, 255 } }
        certFactLabels[i] = { k = kLbl, v = vLbl }
        factCols[i] = UI.Panel { flexGrow = 1, alignItems = "center", gap = 2, children = { vLbl, kLbl } }
    end

    certVipBtn = Kit.Btn {
        text = "抢拍", variant = "jade", flexGrow = 1, flexBasis = 0, height = 40, paddingHorizontal = 2, fontSize = 11.5, visible = false,
        onClick = function()
            if not S or not S.inspectPiece or S.inspectPiece.master then return end
            local p = S.inspectPiece
            closeInspect()
            App.Goto("market", { vipPiece = p })
        end,
    }

    certCarveBtn = Kit.Btn {
        text = "去雕刻", variant = "jade", flexGrow = 1, flexBasis = 0, height = 40, paddingHorizontal = 2, fontSize = 11.5, visible = false,
        onClick = function()
            if not S or not S.inspectPiece or not Store.CanCarvePiece(S.inspectPiece) then return end
            local p = S.inspectPiece
            local rTab = S.tab or 1
            local rFromWs = (S.fromWorkshop == true)
            closeInspect()
            App.Goto("jadecarve", {
                sourcePiece = p,
                returnStage = "cabinet",
                returnTab = rTab,
                returnFromWorkshop = rFromWs,
            })
        end,
    }

    certDeliverBtn = Kit.Btn {
        text = "交委托", variant = "gold", flexGrow = 1, flexBasis = 0, height = 40, paddingHorizontal = 2, fontSize = 11.5, visible = false,
        onClick = function()
            if not S or not S.inspectPiece or not S.matchOrderIdx then return end
            local ord = Store.state.orders and Store.state.orders[S.matchOrderIdx]
            local piece = S.inspectPiece
            local ordIdx = S.matchOrderIdx
            local function doDeliver()
                local ok, a, b, early, certed, est = Economy.DeliverOrder(ordIdx, piece.id)
                if ok then
                    Audio.Play("coin")
                    closeInspect()
                    Kit.RefreshChrome()
                    local tagTxt = Economy.FormatOrderPayoutTag(est)
                    CelebrateOverlay.PlayOrderPayout({
                        payout = a,
                        fame = b,
                        piece = piece,
                        ribbon = "委托成交",
                        title = (ord and ord.title) or "定制委托",
                        tag = tagTxt,
                    })
                    if certed then
                        Kit.ShowToast(string.format("%s = +%s元", tagTxt, Kit.FmtMoney(a)))
                    elseif early and est and (est.earlyAmt or 0) > 0 then
                        Kit.ShowToast(string.format("约赏%s + 提前奖%s = +%s元", Kit.FmtMoney(est.basePay), Kit.FmtMoney(est.earlyAmt), Kit.FmtMoney(a)))
                    else
                        Kit.ShowToast(string.format("交货 +%s元 +%d声望", Kit.FmtMoney(a), b))
                    end
                end
            end
            if ord and deliverCfmMask then
                local est = Economy.EstimateOrderPayout(ord, piece)
                if est.isLoss then
                    deliverCfmBodyLbl:SetText(string.format("估价%s元，实得%s元\n差额-%s元，仍要交付？", Kit.FmtMoney(piece.price or 0), Kit.FmtMoney(est.payout), Kit.FmtMoney(-est.diff)))
                    deliverCfmOkCb = doDeliver
                    deliverCfmMask:SetVisible(true)
                    return
                end
            end
            doDeliver()
        end,
    }

    certShowcaseBtn = Kit.Btn {
        text = "镇店", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 2, fontSize = 11, visible = false,
        onClick = function()
            if not S or not S.inspectPiece or S.inspectPiece.master then return end
            if not Config.HasAbility(Store.state, "cabinet") or not Store.IsInCabinet(S.inspectPiece) then return end
            local p = S.inspectPiece
            Audio.Play("click")
            if Store.state.showcasePieceId == p.id then
                Store.state.showcasePieceId = nil
                certShowcaseBtn:SetText("镇店")
                Kit.ShowToast("已撤下镇店之宝")
            else
                Store.state.showcasePieceId = p.id
                certShowcaseBtn:SetText("撤镇")
                Kit.ShowToast("已设镇店之宝：前厅上限+10%")
            end
            Store.MarkDirty()
            Store.Flush()
        end,
    }

    local putBackBtn = Kit.Btn {
        text = "返回", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 2, fontSize = 11,
        onClick = function()
            Audio.Play("click")
            closeInspect()
        end,
    }

    certMoveBtn = Kit.Btn {
        text = "入库", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 2, fontSize = 11, visible = false,
        onClick = function()
            if not S or not S.inspectPiece or S.inspectPiece.master then return end
            local p = S.inspectPiece
            if Store.IsInVault(p) then
                local wantSlot = S.pickTargetSlot
                local ok, slotOrErr = Store.MoveToCabinet(p.id, wantSlot)
                if not ok then
                    Kit.ShowToast(tostring(slotOrErr), true)
                    return
                end
                Audio.Play("pop")
                Kit.ShowToast(string.format("已上架至第%d位", slotOrErr))
                if wantSlot then
                    S.pickTargetSlot = nil
                    closeInspect()
                    switchModeTab(1)
                else
                    rebuildCabinetSlots()
                    openInspect(p)
                end
            else
                local ok, err = Store.MoveToVault(p.id)
                if not ok then
                    Kit.ShowToast(tostring(err), true)
                    return
                end
                Audio.Play("pop")
                Kit.ShowToast("已收进库存")
                rebuildCabinetSlots()
                openInspect(p)
            end
        end,
    }

    certViewBtn = Kit.Btn {
        text = "详档", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 2, fontSize = 11,
        onClick = function()
            if not S or not S.inspectPiece then return end
            local p = S.inspectPiece
            PieceDetailModal.Open(p, {
                contextTag = Store.IsInVault(p) and "库存藏品" or "展柜藏品",
            })
        end,
    }

    lightBtn = Kit.Btn {
        text = "暖光", variant = "secondary",
        position = "absolute", right = 14, top = 56, width = 62, height = 32, paddingHorizontal = 4, fontSize = 12,
        visible = false, zIndex = 46,
        onClick = function()
            if not S or not S.inspectPiece then return end
            S.lightIdx = ((S.lightIdx or 1) % #LIGHT_MODES) + 1
            Audio.Play("click", 0.65)
            applyInspectLight()
        end,
    }

    local function openMountModal()
        if not S or not S.inspectPiece then return end
        MountHelper.Open(S.inspectPiece, {
            onDone = function(updated)
                rebuildCabinetSlots()
                openInspect(updated)
            end,
        })
    end

    certMountBtn = Kit.Btn {
        text = "镶戒托", variant = "jade", flexGrow = 1, flexBasis = 0, height = 40, paddingHorizontal = 2, fontSize = 11.5, visible = false,
        onClick = openMountModal,
    }

    deliverCfmBodyLbl = UI.Label { text = "", width = "100%", minHeight = 40, fontSize = 13, fontColor = C.paper, whiteSpace = "normal", textAlign = "center" }
    deliverCfmMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 8, 10, 9, 122 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 70, pointerEvents = "auto",
        onClick = function() deliverCfmOkCb = nil; deliverCfmMask:SetVisible(false) end,
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%", maxWidth = 390, padding = 18, gap = 10,
                pointerEvents = "auto",
                onClick = function() end,
                children = {
                    UI.Label { text = "亏本交付", fontSize = 16, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center", whiteSpace = "nowrap" },
                    deliverCfmBodyLbl,
                    UI.Panel {
                        width = "100%", flexDirection = "row", gap = 8,
                        children = {
                            Kit.Btn { text = "留着自卖", variant = "gold", flexGrow = 1, flexBasis = 0, height = 42, fontSize = 13, onClick = function() deliverCfmOkCb = nil; deliverCfmMask:SetVisible(false) end },
                            Kit.Btn { text = "确认交付", variant = "danger", flexGrow = 1, flexBasis = 0, height = 42, fontSize = 13, onClick = function() local cb = deliverCfmOkCb; deliverCfmOkCb = nil; deliverCfmMask:SetVisible(false); if cb then cb() end end },
                        },
                    },
                },
            },
        },
    }

    qaMountHooks = { openInspect = openInspect, openMountModal = openMountModal, setMountOpt = MountHelper.SetOpt, confirmMount = MountHelper.Confirm }

    certActRow1 = UI.Panel { width = "100%", height = 40, flexDirection = "row", gap = 4, marginTop = 2, overflow = "hidden", children = { certDeliverBtn, certCarveBtn, certMountBtn, certVipBtn } }

    inspectPanel = Kit.SkinPanel {
        skin = "paper",
        position = "absolute", left = 12, right = 12, bottom = 18,
        padding = 14, gap = 6,
        visible = false, zIndex = 45, pointerEvents = "auto",
        children = {
            certTitleLbl,
            certSubLbl,
            UI.Panel { width = "100%", flexDirection = "row", paddingVertical = 2, children = factCols },
            certQuoteLbl,
            certActRow1,
            UI.Panel { width = "100%", flexDirection = "row", gap = 4, children = { putBackBtn, certMoveBtn, certViewBtn, certShowcaseBtn } },
        },
    }

    local function drawPieceCellBadge(vg, p, cx, cy, cellW, isShowcase)
        if not p then return end
        local tag, fillCol, borderCol
        if Store.CanCarvePiece(p) then
            tag = "半成品"
            fillCol = nvgRGBA(34, 128, 86, 238)
            borderCol = nvgRGBA(182, 238, 206, 210)
        elseif Store.CanMountPiece(p) then
            tag = "可镶"
            fillCol = nvgRGBA(196, 148, 54, 238)
            borderCol = nvgRGBA(248, 224, 166, 220)
        end
        if not tag then return end
        local tw, th = (tag == "半成品") and 38 or 30, 16
        local tx = isShowcase and (cx + cellW - 56) or (cx + cellW - tw - 4)
        local ty = cy + 4
        Draw.RoundRect(vg, tx, ty, tw, th, 4, fillCol, borderCol, 0.9)
        Draw.Text(vg, tx + tw * 0.5, ty + th * 0.5, tag, 9.5, C.paper, "c", "m", "sans", "normal")
    end

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            if S.inspectPiece then
                local locHint
                if Store.IsInVault(S.inspectPiece) then
                    locHint = Store.CanDisplayInCabinet(S.inspectPiece)
                        and "库存 · 未上架 · 拖动细赏"
                        or "库存 · 半成品（精雕后可上架）· 拖动细赏"
                else
                    locHint = string.format("展柜 · 第%d位 · 拖动细赏", S.inspectPiece.slot or 1)
                end
                Draw.Text(vg, w * 0.5, 66, locHint, 12, C.text2, "c", "m", "serif", "normal")
                return
            end

            local bgPath = S.fromWorkshop and "Textures/Scenes/workshop_bench_bg.png" or "Textures/Scenes/studio_home_bg.png"
            Draw.ImageCover(vg, bgPath, 0, 0, w, h, 0.5)
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, h)
            nvgFillColor(vg, nvgRGBA(10, 12, 11, 118))
            nvgFill(vg)

            if S.tab == 3 then
                local list = Store.state.chronicle or {}
                Draw.TextFit(vg, w * 0.5, 102, string.format("神料战绩档案 · 共记 %d 件奇珍", #list), w - 28, 12.5, C.gold, "c", "m", "serif", "normal")
                if #list == 0 then
                    local cw = min(w - 36, 340)
                    local cx = floor((w - cw) * 0.5)
                    local cy = floor(h * 0.36)
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", cx, cy, cw, 112, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.98)
                    Draw.TextFit(vg, w * 0.5, cy + 44, "尚无神料战绩记录", cw - 32, 15, C.gold, "c", "m", "serif", "normal")
                    Draw.TextFit(vg, w * 0.5, cy + 74, "切出高价神料或大涨后自动记入", cw - 32, 12, C.text2, "c", "m", "serif")
                    return
                end
                local pIdx = max(1, S.chrPage or 1)
                local startI = (pIdx - 1) * 4 + 1
                local topY = 122
                local botLimit = h - 68
                local gapY = 10
                local cardH = min(114, max(88, floor((botLimit - topY - gapY * 3) / 4)))
                local cardW = w - 24
                for slot = 0, 3 do
                    local rec = list[startI + slot]
                    if not rec then break end
                    local cy = topY + slot * (cardH + gapY)
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", 12, cy, cardW, cardH, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.98)
                    if rec.pieceSpec then
                        PieceIcon2D.Draw(vg, rec.pieceSpec, 46, cy + cardH * 0.5, 56, 56)
                    else
                        Draw.Seal(vg, 46, cy + cardH * 0.5, 36, "神")
                    end
                    local midX = 82
                    local rightW = 92
                    local midW = cardW - 82 - rightW - 10
                    local titleStr = rec.name or "神料佳作"
                    if rec.phenomName and not titleStr:find(rec.phenomName, 1, true) then
                        titleStr = titleStr .. " · " .. rec.phenomName
                    end
                    Draw.TextFit(vg, midX, cy + cardH * 0.30, titleStr, midW, 13.5, C.gold, "l", "m", "serif", "normal")
                    local origStr = string.format("%s · %s", rec.origin or "老坑", rec.soldVia or "成交")
                    Draw.TextFit(vg, midX, cy + cardH * 0.54, origStr, midW, 11, C.paper, "l", "m", "serif")
                    local costStr = (rec.cost or 0) > 0 and string.format("成本 %s元 · 第%d天", Kit.FmtMoney(rec.cost), floor(rec.day or 1)) or string.format("亲挖直出 · 第%d天", floor(rec.day or 1))
                    Draw.TextFit(vg, midX, cy + cardH * 0.76, costStr, midW, 10.5, C.text2, "l", "m", "serif")

                    local rx = 12 + cardW - 12
                    Draw.TextFit(vg, rx, cy + cardH * 0.36, Kit.FmtMoney(rec.price or 0, "元"), rightW, 14, C.paper, "r", "m", "sans", "normal")
                    local multBadge = (rec.cost or 0) > 0 and string.format("%.1f倍", rec.multiple or 1) or "孤品奇珍"
                    Draw.TextFit(vg, rx, cy + cardH * 0.68, multBadge, rightW, 11.5, C.jade, "r", "m", "serif", "normal")
                end
                return
            end

            if S.tab == 2 then
                local items = S.vaultItems or {}
                local curCat = S.pickTargetSlot and "pieces" or (S.vaultCat or "pieces")
                local hdrTxt = S.pickTargetSlot
                    and string.format("选件上架至第%d展位 · 共%d件", S.pickTargetSlot, #items)
                    or string.format("库存 · 当前分类 %d 项", #items)
                Draw.Text(vg, w * 0.5, 138, hdrTxt, 11.5, C.text2, "c", "m", "serif", "normal", 0.3)

                local topY = 152
                local botPad = 166
                local availH = max(220, h - topY - botPad)
                local availW = min(w - 24, 384)
                local cellW = floor(availW / 3)
                local cellH = min(cellW, floor(availH / 3))
                cellW = cellH
                local gridW = cellW * 3
                local gridH = cellH * 3
                local x0 = floor((w - gridW) * 0.5)
                local y0 = topY + floor((availH - gridH) * 0.5)

                Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", x0 - 12, y0 - 12, gridW + 24, gridH + 24, { dstX = 20, dstY = 20, srcX = 46, srcY = 46 }, 0.99)
                Draw.RoundRect(vg, x0, y0, gridW, gridH, 4, nvgRGBA(13, 19, 17, 238))

                local slotRects = {}
                local vaultMap = S.vaultMap or {}
                local startIdx = ((S.vaultPage or 1) - 1) * 9
                for idx0 = 0, 8 do
                    local col = idx0 % 3
                    local row = floor(idx0 / 3)
                    local cx = x0 + col * cellW
                    local cy = y0 + row * cellH
                    local globalIdx = startIdx + idx0 + 1
                    local it = vaultMap[idx0]
                    local isSel = (it ~= nil and globalIdx == (S.vaultSelIdx or 1))
                    slotRects[idx0 + 1] = { x = cx, y = cy, w = cellW, h = cellH, entry = it, globalIdx = globalIdx }
                    if it then
                        nvgBeginPath(vg)
                        nvgRect(vg, cx, cy, cellW, cellH)
                        nvgFillColor(vg, isSel and nvgRGBA(42, 48, 36, 232) or nvgRGBA(24, 34, 30, 224))
                        nvgFill(vg)
                        VaultCatalog.DrawItemThumb(vg, it, cx + cellW * 0.5, cy + cellH * 0.5, cellW * 0.80)
                        if it.certAuth == "gold" then
                            Draw.ImageBox(vg, "Textures/UI/cert_seal_gold.png", cx + 12, cy + 12, 14, 14, 0, 0.96)
                        elseif it.certAuth == "red" then
                            Draw.ImageBox(vg, "Textures/UI/cert_seal_red.png", cx + 12, cy + 12, 13, 13, 0, 0.92)
                        elseif it.dotColor then
                            local cc = it.dotColor
                            local mx, my, mr = cx + 9.5, cy + 9.5, 4.0
                            nvgBeginPath(vg)
                            nvgMoveTo(vg, mx, my - mr)
                            nvgLineTo(vg, mx + mr, my)
                            nvgLineTo(vg, mx, my + mr)
                            nvgLineTo(vg, mx - mr, my)
                            nvgClosePath(vg)
                            nvgFillColor(vg, nvgRGBA(cc[1], cc[2], cc[3], cc[4] or 240))
                            nvgFill(vg)
                        end
                        if it.badge and it.badge ~= "" then
                            local bCol = (it.badge == "在展" or it.badge == "奇") and { 244, 206, 112, 240 } or { 216, 232, 218, 230 }
                            Draw.RoundRect(vg, cx + cellW - 28, cy + 4, 24, 14, 4, nvgRGBA(12, 18, 16, 210))
                            Draw.TextFit(vg, cx + cellW - 16, cy + 11, it.badge, 22, 9.5, bCol, "c", "m", "sans", "normal")
                        end
                    end
                end
                local lineCol = nvgRGBA(223, 193, 134, 72)
                for i = 1, 2 do
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, x0 + i * cellW + 0.5, y0)
                    nvgLineTo(vg, x0 + i * cellW + 0.5, y0 + gridH)
                    nvgStrokeColor(vg, lineCol)
                    nvgStrokeWidth(vg, 1.0)
                    nvgStroke(vg)
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, x0, y0 + i * cellH + 0.5)
                    nvgLineTo(vg, x0 + gridW, y0 + i * cellH + 0.5)
                    nvgStroke(vg, lineCol)
                    nvgStrokeWidth(vg, 1.0)
                    nvgStroke(vg)
                end
                Draw.RoundRect(vg, x0, y0, gridW, gridH, 4, nil, nvgRGBA(223, 193, 134, 155), 1.2)
                if curCat and S.vaultSelIdx then
                    local sSlot = (S.vaultSelIdx - startIdx - 1)
                    if sSlot >= 0 and sSlot < 9 and vaultMap[sSlot] then
                        local sgx, sgy = sSlot % 3, floor(sSlot / 3)
                        Draw.RoundRect(vg, x0 + sgx * cellW + 1, y0 + sgy * cellH + 1, cellW - 2, cellH - 2, 2, nil, nvgRGBA(223, 193, 134, 245), 1.8)
                    end
                end
                S.slotRects = slotRects
                return
            end

            local rank = Economy.GetRank(Store.state.fame)
            local cap = Config.CabinetCapacity(Store.state)
            local curN = Store.CabinetCount()
            local vaultN = Store.VaultCount()
            local hasShelfNav = shelfBar and shelfBar.props and shelfBar.props.visible
            Draw.Text(vg, w * 0.5, 98, string.format("第%d天 · %s · 展位 %d/%d · 库%d", Store.state.day or 1, rank.name, curN, cap, vaultN), 12, C.text2, "c", "m", "serif", "normal", 0.4)

            local topY = 114
            local botPad = hasShelfNav and 56 or 22
            local availH = max(260, h - topY - botPad)
            local availW = min(w - 18, 412)
            local cellW = floor(availW / 3)
            local cellH = min(floor(cellW * 1.16), floor(availH / 3))
            cellW = min(cellW, floor(cellH * 0.96))
            local gridW = cellW * 3
            local gridH = cellH * 3
            local x0 = floor((w - gridW) * 0.5)
            local y0 = topY + floor((availH - gridH) * 0.5)

            -- 红木外框底座
            Draw.RoundRect(vg, x0 - 4, y0 - 4, gridW + 8, gridH + 8, 8, nvgRGBA(28, 15, 9, 255), nvgRGBA(168, 134, 82, 135), 1.2)

            local boothImg = Draw.GetImage(vg, "Textures/Cabinet/booth_bg.png")
            local slotRects = {}
            local slotMap = S.slotMap or {}
            local firstSlot = ((S.shelfPage or 1) - 1) * 9 + 1
            for idx0 = 0, 8 do
                local col = idx0 % 3
                local row = floor(idx0 / 3)
                local cx = x0 + col * cellW
                local cy = y0 + row * cellH
                local slotNum = firstSlot + idx0

                if boothImg and boothImg > 0 and nvgImagePattern then
                    nvgBeginPath(vg)
                    nvgRect(vg, cx, cy, cellW, cellH)
                    nvgFillPaint(vg, nvgImagePattern(vg, cx, cy, cellW, cellH, 0, boothImg, 1.0))
                    nvgFill(vg)
                else
                    Draw.RoundRect(vg, cx + 1, cy + 1, cellW - 2, cellH - 2, 4, nvgRGBA(36, 12, 16, 250))
                end

                local p = slotMap[idx0]
                slotRects[idx0 + 1] = { x = cx, y = cy, w = cellW, h = cellH, piece = p, slotNum = slotNum }

                if p then
                    PieceIcon2D.Draw(vg, p, cx + cellW * 0.5, cy + cellH * 0.45, cellW * 0.72, cellH * 0.62)
                    if CertData.IsAuthentic(p) then
                        Draw.ImageBox(vg, "Textures/UI/cert_seal_gold.png", cx + 13, cy + 13, 16, 16, 0, 0.96)
                    elseif type(p.cert) == "table" and p.cert.authentic == false then
                        Draw.ImageBox(vg, "Textures/UI/cert_seal_red.png", cx + 13, cy + 13, 14, 14, 0, 0.92)
                    end
                    local isShow = (Store.state.showcasePieceId ~= nil and p.id == Store.state.showcasePieceId)
                    if isShow then
                        local bx, by = cx + cellW - 22, cy + 4
                        Draw.RoundRect(vg, bx, by, 18, 16, 4, { 214, 166, 68, 240 })
                        Draw.Text(vg, bx + 9, by + 8, "镇", 10, { 32, 18, 6, 255 }, "c", "m", "serif", "normal")
                    end
                    drawPieceCellBadge(vg, p, cx, cy, cellW, isShow)
                    local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
                    local badge = p.unique and "孤" or g.seal
                    local bCol = p.unique and { 248, 218, 144, 255 } or ((p.grade or 0) >= 3 and { 234, 198, 128, 255 } or { 218, 188, 136, 255 })
                    local txt = badge .. " " .. (p.name or "藏品")
                    local ly = cy + cellH - 12
                    Draw.RoundRect(vg, cx + 4, ly - 8, cellW - 8, 16, 4, nvgRGBA(16, 8, 6, 175))
                    Draw.TextFit(vg, cx + cellW * 0.5, ly, txt, cellW - 12, 10, bCol, "c", "m", "serif", "normal")
                else
                    local emptyTxt = (vaultN > 0 and slotNum <= cap) and "空 · 点上架" or "空"
                    Draw.Text(vg, cx + cellW * 0.5, cy + cellH - 12, emptyTxt, 9.5, (vaultN > 0 and slotNum <= cap) and C.text2 or C.text3, "c", "m", "serif")
                end
            end
            S.slotRects = slotRects
        end,
        onDown = function(x, y)
            if not S then return end
            if S.inspectPiece and S.inspectTurn then
                S.drag = { x = x, y = y }
                S.inspectTurn:Start()
                return
            end
            S.tap = { x = x, y = y }
        end,
        onMove = function(x, y)
            if not S then return end
            if S.inspectPiece and S.drag and S.inspectTurn then
                S.inspectTurn:Move(x - S.drag.x, y - S.drag.y)
                S.drag = { x = x, y = y }
            end
        end,
        onUp = function(x, y)
            if not S then return end
            if S.inspectPiece then
                if S.inspectTurn then S.inspectTurn:End() end
                S.drag = nil
                return
            end
            local tp = S.tap
            S.tap = nil
            if not tp then return end
            if sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end

            if S.tab == 3 then return end
            for _, sr in ipairs(S.slotRects or {}) do
                if x >= sr.x and x <= sr.x + sr.w and y >= sr.y and y <= sr.y + sr.h then
                    if S.tab == 2 then
                        if sr.entry then
                            Audio.Play("click", 0.55)
                            S.vaultSelIdx = sr.globalIdx
                            refreshVaultDock()
                        end
                        return
                    elseif sr.piece then
                        Audio.Play("click", 0.7)
                        openInspect(sr.piece)
                        return
                    elseif S.tab == 1 and sr.slotNum and sr.slotNum <= Config.CabinetCapacity(Store.state) and Store.VaultCount() > 0 then
                        S.pickTargetSlot = sr.slotNum
                        S.vaultFilter = "all"
                        S.vaultCat = "pieces"
                        S.vaultPage = 1
                        S.vaultSelIdx = 1
                        Audio.Play("click", 0.65)
                        switchModeTab(2)
                        rebuildCabinetSlots()
                        Kit.ShowToast(string.format("选件上架至第%d位", S.pickTargetSlot))
                        return
                    end
                end
            end
        end,
    }

    page = UI.Panel {
        id = "cabinetPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            modeBar,
            shelfBar,
            vaultBar,
            vaultPagerBar,
            vaultDock,
            chrBar,
            inspectPanel,
            deliverCfmMask,
            lightBtn,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Store.DepositHaulToWarehouse()
    Economy.EnsureDaily()
    local root = Gfx.scene:CreateChild("CabinetStage")
    local wantCraft = (data.filter == "craftable" and Store.VaultCount("craftable") > 0)
    local initCat = data.vaultCat or (wantCraft and "semi" or "pieces")
    S = {
        root = root,
        slotMap = {},
        vaultMap = {},
        vaultItems = {},
        slotRects = {},
        shelfPage = 1,
        vaultPage = 1,
        vaultSelIdx = 1,
        vaultCat = initCat,
        vaultFilter = wantCraft and "craftable" or "all",
        chrPage = 1,
        tab = 1,
        fromWorkshop = (data.fromWorkshop == true),
        pickTargetSlot = nil,
    }
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText(S.fromWorkshop and "工坊" or "大厅")
    end

    setHome2DBackground()
    switchModeTab(tonumber(data.tab) or 1)
    rebuildCabinetSlots()
    Kit.RefreshChrome()

    if inspectPanel then inspectPanel:SetVisible(false) end
    if deliverCfmMask then deliverCfmMask:SetVisible(false) end
    deliverCfmOkCb = nil
    if data.qaBoot and data.qaInspectIdx then
        local cabPs = Store.CabinetPieces()
        if cabPs[data.qaInspectIdx] then
            openInspect(cabPs[data.qaInspectIdx])
        end
    end
end

function M.Update(dt)
    if not S then return end
    if S.inspectPiece then
        if S.inspectTurn then S.inspectTurn:Update(dt) end
        if S.inspectHandle then S.inspectHandle:Update() end
    end
end

function M.Exit()
    if Gfx.keyLight then Gfx.keyLight.color = Color(1.0, 1.0, 1.0); Gfx.keyLight.brightness = 1.65 end
    if Gfx.rimLight then Gfx.rimLight.brightness = 0.90 end
    if lightBtn then lightBtn:SetVisible(false) end
    if inspectPanel then inspectPanel:SetVisible(false) end
    MountHelper.Close()
    if deliverCfmMask then deliverCfmMask:SetVisible(false) end
    deliverCfmOkCb = nil
    if vaultBar then vaultBar:SetVisible(false) end
    if vaultDock then vaultDock:SetVisible(false) end
    if chrBar then chrBar:SetVisible(false) end
    if S then
        if S.inspectHandle then S.inspectHandle:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M._GetQa()
    local h = qaMountHooks or {}
    return {
        S = S,
        topbar = topbar,
        openInspect = h.openInspect,
        openMountModal = h.openMountModal,
        setMountOpt = h.setMountOpt,
        confirmMount = h.confirmMount,
        switchModeTab = switchModeTab,
        rebuildCabinetSlots = rebuildCabinetSlots,
        vaultFilteredList = vaultFilteredList,
        setVaultFilter = setVaultFilter,
        setVaultCat = setVaultCat,
        vaultCatBtns = vaultCatBtns,
        vaultAct1Btn = vaultAct1Btn,
        vaultAct2Btn = vaultAct2Btn,
        vaultTabBtn = vaultTabBtn,
        vaultAllBtn = vaultAllBtn,
        vaultCraftBtn = vaultCraftBtn,
        certMountBtn = certMountBtn,
        certCarveBtn = certCarveBtn,
        certMoveBtn = certMoveBtn,
        certVipBtn = certVipBtn,
        certActRow1 = certActRow1,
        certShowcaseBtn = certShowcaseBtn,
        mountMask = MountHelper.GetMask(),
        deliverCfmMask = deliverCfmMask,
        certDeliverBtn = certDeliverBtn,
    }
end

return M
