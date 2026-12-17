-- 展柜主页：纯 2D 3×3 深红木黄铜丝绒展柜（零常驻 3D，放百件零卡顿） + 点格进入单件 3D 手转鉴赏
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local PieceDetailModal = require("Gui/PieceDetailModal")
local CertData = require("Data/CertData")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local Config = require("Config")
local Gfx = require("Core/Gfx")
local Judge = require("Core/Judge")
local Bench = require("Stages/Bench")
local Piece = require("Stages/Piece")
local Species = require("Data/Species")
local MetalData = require("Data/MetalData")
local JadeData = require("Data/JadeData")
local App = require("App")

local M = {}
local C = Theme.C

local floor, min, max, ceil, sqrt = math.floor, math.min, math.max, math.ceil, math.sqrt

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, inspectPanel, shelfBar, shelfLbl, modeBar, cabTabBtn, vaultTabBtn, chrTabBtn
---@type table|nil
local vaultBar, vaultPageLbl, vaultPrevBtn, vaultNextBtn, vaultAllBtn, vaultCraftBtn
---@type table|nil
local chrBar, chrPageLbl, chrPrevBtn, chrNextBtn
---@type table|nil
local certTitleLbl, certSubLbl, certQuoteLbl, certSellBtn, certDeliverBtn, certVipBtn, certCarveBtn, certMountBtn, certMoveBtn, certShowcaseBtn, certLabBtn, certViewBtn, lightBtn
---@type table|nil
local mountMask, mountCostLbl, mountDiffLbl, mountConfirmBtn, payCashBtn, payIngotBtn, qaMountHooks
---@type table|nil
local deliverCfmMask, deliverCfmBodyLbl, deliverCfmOkCb
---@type table<string, table>
local mountMetalBtns = {}
---@type table[]
local certFactLabels = {}

local MOUNT_METALS = {
    { key = "silver",   short = "925银" },
    { key = "gold",     short = "18K金" },
    { key = "rose",     short = "玫瑰金" },
    { key = "platinum", short = "铂金" },
}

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
    local all = Store.VaultPieces()
    if not S or S.vaultFilter ~= "craftable" then
        return all
    end
    local out = {}
    for _, p in ipairs(all) do
        if Store.CanCarvePiece(p) or Store.CanMountPiece(p) then
            out[#out + 1] = p
        end
    end
    return out
end

local function refreshTabHeaders()
    if not S then return end
    local cap = Config.CabinetCapacity(Store.state)
    local cabN = Store.CabinetCount()
    local vaultN = Store.VaultCount()
    if cabTabBtn then
        cabTabBtn:SetText(string.format("展柜 %d/%d", cabN, cap))
        cabTabBtn:SetStyle({ borderColor = S.tab == 1 and C.gold or C.line2 })
    end
    if vaultTabBtn then
        vaultTabBtn:SetText(vaultN > 0 and string.format("库存 %d", vaultN) or "库存")
        vaultTabBtn:SetStyle({ borderColor = S.tab == 2 and C.gold or C.line2 })
    end
    if chrTabBtn then
        chrTabBtn:SetStyle({ borderColor = S.tab == 3 and C.gold or C.line2 })
    end
end

local function refreshVaultBar()
    if not S then return end
    local list = vaultFilteredList()
    local totalP = max(1, ceil(#list / 9))
    S.vaultPage = max(1, min(totalP, S.vaultPage or 1))
    if vaultBar then vaultBar:SetVisible(S.tab == 2 and not S.inspectPiece) end
    if vaultPageLbl then vaultPageLbl:SetText(string.format("%d/%d", S.vaultPage, totalP)) end
    if vaultPrevBtn then vaultPrevBtn:SetDisabled(S.vaultPage <= 1) end
    if vaultNextBtn then vaultNextBtn:SetDisabled(S.vaultPage >= totalP) end
    local isCraft = (S.vaultFilter == "craftable")
    if vaultAllBtn then vaultAllBtn:SetActive(not isCraft, "gold") end
    if vaultCraftBtn then vaultCraftBtn:SetActive(isCraft, "gold") end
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
    local vPages = max(1, ceil(#vList / 9))
    S.vaultPage = max(1, min(vPages, S.vaultPage or 1))
    local vStart = (S.vaultPage - 1) * 9 + 1
    local vaultMap = {}
    for idx0 = 0, 8 do
        vaultMap[idx0] = vList[vStart + idx0]
    end
    S.vaultMap = vaultMap

    refreshTabHeaders()
    refreshVaultBar()
end

local function setVaultFilter(f)
    if not S then return end
    S.vaultFilter = (f == "craftable") and "craftable" or "all"
    S.vaultPage = 1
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
    if mountMask then mountMask:SetVisible(false) end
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
    if chrBar then chrBar:SetVisible(false) end

    if S.inspectHandle then S.inspectHandle:Destroy(); S.inspectHandle = nil end
    if S.inspectRoot then S.inspectRoot:Remove(); S.inspectRoot = nil end
    S.inspectRoot = S.root:CreateChild("InspectRoot")

    Bench.Setup(S.inspectRoot, { cam = { 0, 1.35, -8.4 }, look = { 0, -0.34, 0 }, fov = 36, floor = "leather", floorY = -1.22, shadowR = 1.1 })
    local itemNode = S.inspectRoot:CreateChild("InspectTurn")
    itemNode.position = (piece.kind == "jade" or piece.kind == "multi" or piece.mount == "pendant") and Vector3(0, 0.34, 0) or Vector3(0, 0.08, 0)
    -- 取消自转：正面静止进入，玩家可自由拖转细赏
    S.inspectTurn = Bench.Turn.new(itemNode, { mode = "turntable", yaw = 0, pitch = -12, auto = 0.0, minP = -95, maxP = 95 })
    S.inspectHandle = Piece.Build(itemNode, piece, { bounces = 5, steps = 20 })
    S.lightIdx = 1
    if lightBtn then lightBtn:SetVisible(true) end
    applyInspectLight()

    certTitleLbl:SetText(info.title .. (info.unique and " · 孤品" or ""))
    certSubLbl:SetText(string.format("%s · 估价 %s 金", info.gradeName, Kit.FmtMoney(info.price)))
    for i = 1, 4 do
        local f = info.facts[i]
        if certFactLabels[i] and f then
            certFactLabels[i].k:SetText(f[1])
            certFactLabels[i].v:SetText(f[2])
        end
    end
    certQuoteLbl:SetText(info.quote)
    local inCab = Store.IsInCabinet(piece)
    if piece.master then
        certSellBtn:SetText("赠藏")
        certSellBtn:SetDisabled(true)
        if certVipBtn then certVipBtn:SetVisible(false) end
        if certShowcaseBtn then certShowcaseBtn:SetVisible(false) end
        if certMoveBtn then certMoveBtn:SetVisible(false) end
    else
        certSellBtn:SetText("售出")
        certSellBtn:SetDisabled(false)
        local canVip = (piece.grade or 0) >= 3 or piece.unique == true or piece.phenomName ~= nil
        if certVipBtn then certVipBtn:SetVisible(canVip) end
        if certMoveBtn then
            certMoveBtn:SetVisible(true)
            if inCab then
                certMoveBtn:SetText("入库")
                certMoveBtn:SetVisualState("ink", { 228, 222, 208, 255 }, 1.0)
            else
                certMoveBtn:SetText("上架")
                certMoveBtn:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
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
    if certCarveBtn then
        certCarveBtn:SetVisible(Store.CanCarvePiece(piece))
    end
    if certMountBtn then
        certMountBtn:SetVisible(Store.CanMountPiece(piece))
    end
    if certLabBtn then certLabBtn:SetVisible(not piece.master and piece.kind ~= "metal") end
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

    vaultAllBtn = Kit.Btn {
        text = "全部", variant = "secondary", width = 56, height = 32, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function() Audio.Play("click", 0.65); setVaultFilter("all") end,
    }
    vaultCraftBtn = Kit.Btn {
        text = "可加工", variant = "secondary", width = 62, height = 32, fontSize = 11.5, paddingHorizontal = 4,
        onClick = function() Audio.Play("click", 0.65); setVaultFilter("craftable") end,
    }
    vaultPrevBtn = Kit.Btn {
        text = "‹", variant = "secondary", width = 32, height = 32, paddingHorizontal = 2,
        onClick = function()
            if not S then return end
            S.vaultPage = max(1, (S.vaultPage or 1) - 1)
            rebuildCabinetSlots()
        end,
    }
    vaultPageLbl = UI.Label { text = "1/1", fontSize = 11.5, fontWeight = "normal", fontColor = C.gold, whiteSpace = "nowrap" }
    vaultNextBtn = Kit.Btn {
        text = "›", variant = "secondary", width = 32, height = 32, paddingHorizontal = 2,
        onClick = function()
            if not S then return end
            local list = vaultFilteredList()
            local totalP = max(1, ceil(#list / 9))
            S.vaultPage = min(totalP, (S.vaultPage or 1) + 1)
            rebuildCabinetSlots()
        end,
    }
    vaultBar = UI.Panel {
        position = "absolute", left = 14, right = 14, top = 112,
        flexDirection = "row", justifyContent = "space-between", alignItems = "center",
        visible = false, pointerEvents = "box-none",
        children = {
            UI.Panel { flexDirection = "row", gap = 6, children = { vaultAllBtn, vaultCraftBtn } },
            UI.Panel { flexDirection = "row", gap = 6, alignItems = "center", children = { vaultPrevBtn, vaultPageLbl, vaultNextBtn } },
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
        position = "absolute", left = 0, right = 0, top = 112,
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

    certSellBtn = Kit.Btn {
        text = "售出", variant = "primary", flexGrow = 1, flexBasis = 0, height = 40, paddingHorizontal = 2, fontSize = 11.5,
        onClick = function()
            if not S or not S.inspectPiece or S.inspectPiece.master then return end
            local p = S.inspectPiece
            local price = floor(p.price or 0)
            Economy.RecordPieceSold(p, price, "展柜直售")
            Store.RemovePiece(p.id)
            Economy.AddMoney(price, "展柜直售：" .. (p.name or ""))
            Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
            Store.MarkDirty()
            Store.Flush()
            Audio.Play("coin")
            closeInspect()
            Kit.RefreshChrome()
            Kit.ShowToast("售得 " .. Kit.FmtMoney(price, true))
        end,
    }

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
                local ok, a, b = Economy.DeliverOrder(ordIdx, piece.id)
                if ok then
                    Audio.Play("coin")
                    closeInspect()
                    Kit.RefreshChrome()
                    Kit.ShowToast(string.format("交货 +%s金 +%d声望", Kit.FmtMoney(a), b))
                end
            end
            if ord and deliverCfmMask then
                local est = Economy.EstimateOrderPayout(ord, piece)
                if est.isLoss then
                    deliverCfmBodyLbl:SetText(string.format("估价%s金，实得%s金\n差额-%s金，仍要交付？", Kit.FmtMoney(piece.price or 0), Kit.FmtMoney(est.payout), Kit.FmtMoney(-est.diff)))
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

    certLabBtn = Kit.Btn {
        text = "鉴伪", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 2, fontSize = 11,
        onClick = function()
            if not S or not S.inspectPiece then return end
            local p = S.inspectPiece
            local rTab = S.tab or 1
            local rFromWs = (S.fromWorkshop == true)
            closeInspect()
            App.Goto("lab", { piece = p, fromCabinet = true, returnTab = rTab, returnFromWorkshop = rFromWs })
        end,
    }

    certViewBtn = Kit.Btn {
        text = "详档", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 2, fontSize = 11,
        onClick = function()
            if not S or not S.inspectPiece then return end
            local p = S.inspectPiece
            PieceDetailModal.Open(p, {
                contextTag = Store.IsInVault(p) and "库存藏品" or "展柜藏品",
                onCertify = not p.master and function(piece)
                    closeInspect()
                    App.Goto("market_hub", { view = "cert_agency", pieceId = piece.id })
                end or nil,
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

    local refreshMountModal
    local openMountModal
    local setMountOpt
    local confirmMount

    refreshMountModal = function()
        if not S then return end
        local m = S.mountMetal or "gold"
        local mDef = Species.METALS[m] or Species.METALS.gold
        local ownIngots = Store.IngotCount(m)
        if S.mountUseIngot and ownIngots < 1 then
            S.mountUseIngot = false
        end
        for _, md in ipairs(MOUNT_METALS) do
            local btn = mountMetalBtns[md.key]
            if btn then
                btn:SetText(string.format("%s(%d)", md.short, Store.IngotCount(md.key)))
                btn:SetActive(m == md.key, "gold")
            end
        end
        if payCashBtn then payCashBtn:SetActive(not S.mountUseIngot, "gold") end
        if payIngotBtn then
            payIngotBtn:SetDisabled(ownIngots < 1)
            payIngotBtn:SetActive(S.mountUseIngot == true, "jade")
        end

        local mountPrice = floor(mDef.price or 2200)
        local setFee = 350
        local totalCost = mountPrice + setFee
        if mountCostLbl then
            mountCostLbl:SetText(string.format("空托 %s + 镶工 %d = %s金", Kit.FmtMoney(mountPrice), setFee, Kit.FmtMoney(totalCost)))
        end
        local money = floor(Store.state.money or 0)
        local canConfirm = false
        if S.mountUseIngot then
            local melt = floor((MetalData.IngotDef(m) and MetalData.IngotDef(m).sellPrice) or 0)
            local diff = melt - totalCost
            canConfirm = (ownIngots >= 1) and (diff >= 0 or money >= -diff)
            if mountDiffLbl then
                if diff >= 0 then
                    mountDiffLbl:SetText(string.format("耗1枚%s锭 · 返余料 +%s金", mDef.name, Kit.FmtMoney(diff)))
                else
                    mountDiffLbl:SetText(string.format("耗1枚%s锭 · 补差价 -%s金", mDef.name, Kit.FmtMoney(-diff)))
                end
            end
        else
            canConfirm = (money >= totalCost)
            if mountDiffLbl then
                mountDiffLbl:SetText(canConfirm and string.format("当前余额 %s 金", Kit.FmtMoney(money)) or string.format("余额不足（需 %s 金）", Kit.FmtMoney(totalCost)))
            end
        end
        if mountConfirmBtn then
            mountConfirmBtn:SetDisabled(not canConfirm)
        end
    end

    setMountOpt = function(metalId, useIngot)
        if not S then return end
        if metalId ~= nil then S.mountMetal = metalId end
        if useIngot ~= nil then S.mountUseIngot = (useIngot == true) end
        refreshMountModal()
    end

    openMountModal = function()
        if not S or not S.inspectPiece then return end
        local p = S.inspectPiece
        if p.master or p.kind ~= "jade" or p.product ~= "cabochon" or p.metal then return end
        S.mountMetal = S.mountMetal or "gold"
        if S.mountUseIngot == nil then
            S.mountUseIngot = Store.IngotCount(S.mountMetal) >= 1
        end
        refreshMountModal()
        if mountMask then mountMask:SetVisible(true) end
    end

    confirmMount = function()
        if not S or not S.inspectPiece then return end
        local p = S.inspectPiece
        if p.master or p.kind ~= "jade" or p.product ~= "cabochon" or p.metal then return end
        local m = S.mountMetal or "gold"
        local mDef = Species.METALS[m] or Species.METALS.gold
        local totalCost = floor(mDef.price or 2200) + 350
        if S.mountUseIngot then
            if Store.IngotCount(m) < 1 then
                Kit.ShowToast("自备金属锭不足", true)
                refreshMountModal()
                return
            end
            local melt = floor((MetalData.IngotDef(m) and MetalData.IngotDef(m).sellPrice) or 0)
            local diff = melt - totalCost
            if diff < 0 and (Store.state.money or 0) < -diff then
                Kit.ShowToast("金币不足以补差价", true)
                refreshMountModal()
                return
            end
            if not Store.ConsumeIngot(m, 1) then return end
            if diff > 0 then
                Economy.AddMoney(diff, "蛋面镶嵌余料折返")
            elseif diff < 0 then
                Economy.SpendMoney(-diff, "蛋面镶嵌补差")
            end
        else
            if not Economy.SpendMoney(totalCost, "蛋面空托与镶工：" .. (mDef.name or m)) then
                Kit.ShowToast("金币不足，无法购买空托", true)
                refreshMountModal()
                return
            end
        end

        p.metal = m
        p.mount = "ring"
        p.costPaid = (tonumber(p.costPaid) or 0) + totalCost
        local outcome = Judge.JudgeJade({
            stone = p.stone or "jade",
            zhong = p.zhong or 0.6,
            hue = p.hue or "green",
            green = p.green or 0.5,
            cotton = p.cotton or 0.08,
            dirt = p.dirt or 0,
            moss = p.moss or 0,
            cracked = p.cracked or false,
            crackCount = p.crackCount or (p.cracked and 1 or 0),
            phenom = p.phenom,
            polish = p.polish or 0.94,
            shape = p.shape or 1.0,
            product = "cabochon",
            metal = m,
            treat = p.treat,
        })
        p.price = floor(outcome.value * Config.SaleMultiplier(Store.state) + 0.5)
        p.grade = outcome.grade
        local baseName = JadeData.JadeName({ stone = p.stone or "jade", hue = p.hue, zhong = p.zhong, green = p.green, product = "cabochon", metal = m })
        local phName = outcome.phenomName
        p.name = (phName and not baseName:find(phName, 1, true)) and (phName .. baseName) or baseName
        if type(p.cert) == "table" then
            p.cert.price = p.price
            p.cert.title = p.name
        end
        Store.MarkDirty()
        Store.Flush()
        Kit.RefreshChrome()
        Audio.Play("reveal")
        Audio.Play("coin")
        if mountMask then mountMask:SetVisible(false) end
        rebuildCabinetSlots()
        openInspect(p)
        Kit.ShowToast("镶嵌完成：" .. (p.name or ""))
    end

    certMountBtn = Kit.Btn {
        text = "镶戒托", variant = "jade", flexGrow = 1, flexBasis = 0, height = 40, paddingHorizontal = 2, fontSize = 11.5, visible = false,
        onClick = openMountModal,
    }

    local metalBtnRow = {}
    for _, md in ipairs(MOUNT_METALS) do
        local key = md.key
        local b = Kit.Btn {
            text = md.short, variant = "secondary", flexGrow = 1, flexBasis = 0, flexShrink = 1, height = 38, paddingHorizontal = 2, fontSize = 11,
            onClick = function() setMountOpt(key, nil) end,
        }
        mountMetalBtns[key] = b
        metalBtnRow[#metalBtnRow + 1] = b
    end
    payCashBtn = Kit.Btn {
        text = "金币购托", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 4, fontSize = 12,
        onClick = function() setMountOpt(nil, false) end,
    }
    payIngotBtn = Kit.Btn {
        text = "耗1锭抵扣", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 38, paddingHorizontal = 4, fontSize = 12,
        onClick = function() setMountOpt(nil, true) end,
    }
    mountCostLbl = UI.Label { text = "", width = "100%", fontSize = 12.5, fontColor = { 44, 30, 20, 255 }, whiteSpace = "normal" }
    mountDiffLbl = UI.Label { text = "", width = "100%", fontSize = 12, fontColor = { 138, 46, 36, 255 }, whiteSpace = "normal" }
    mountConfirmBtn = Kit.Btn {
        text = "确认镶嵌", variant = "primary", flexGrow = 1, flexBasis = 0, height = 42, paddingHorizontal = 6, fontSize = 13,
        onClick = confirmMount,
    }
    local mountCancelBtn = Kit.Btn {
        text = "取消", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 42, paddingHorizontal = 6, fontSize = 13,
        onClick = function() if mountMask then mountMask:SetVisible(false) end end,
    }
    mountMask = UI.Panel {
        id = "cabMountMask",
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 8, 6, 5, 190 }, justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "paper", width = 328, maxWidth = "92%", padding = 16, gap = 10,
                children = {
                    UI.Label { text = "蛋面包镶 · 选金料", fontSize = 18, fontFamily = "serif", fontWeight = "bold", fontColor = { 34, 24, 16, 255 } },
                    UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = metalBtnRow },
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { payCashBtn, payIngotBtn } },
                    mountCostLbl,
                    mountDiffLbl,
                    UI.Panel { width = "100%", flexDirection = "row", gap = 8, marginTop = 2, children = { mountCancelBtn, mountConfirmBtn } },
                },
            },
        },
    }

    deliverCfmBodyLbl = UI.Label { text = "", width = "100%", minHeight = 40, fontSize = 13, fontColor = C.paper, whiteSpace = "normal", textAlign = "center" }
    deliverCfmMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 185 },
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

    qaMountHooks = { openInspect = openInspect, openMountModal = openMountModal, setMountOpt = setMountOpt, confirmMount = confirmMount }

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
            UI.Panel { width = "100%", flexDirection = "row", gap = 4, marginTop = 2, children = { certDeliverBtn, certCarveBtn, certMountBtn, certVipBtn, certSellBtn } },
            UI.Panel { width = "100%", flexDirection = "row", gap = 4, children = { putBackBtn, certMoveBtn, certViewBtn, certLabBtn, certShowcaseBtn } },
        },
    }

    local function drawPieceCellBadge(vg, p, cx, cy, cellW, isShowcase)
        if not p then return end
        local tag, fillCol, borderCol
        if Store.CanCarvePiece(p) then
            tag = "可雕"
            fillCol = nvgRGBA(34, 128, 86, 238)
            borderCol = nvgRGBA(182, 238, 206, 210)
        elseif Store.CanMountPiece(p) then
            tag = "可镶"
            fillCol = nvgRGBA(196, 148, 54, 238)
            borderCol = nvgRGBA(248, 224, 166, 220)
        end
        if not tag then return end
        local tw, th = 30, 16
        local tx = isShowcase and (cx + cellW - 56) or (cx + cellW - tw - 4)
        local ty = cy + 4
        Draw.RoundRect(vg, tx, ty, tw, th, 4, fillCol, borderCol, 0.9)
        Draw.Text(vg, tx + tw * 0.5, ty + th * 0.5, tag, 9.5, C.paper, "c", "m", "sans", "normal")
    end

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            if S.inspectPiece then
                local locHint = Store.IsInVault(S.inspectPiece) and "库存 · 未上架 · 拖动细赏" or string.format("展柜 · 第%d位 · 拖动细赏", S.inspectPiece.slot or 1)
                Draw.Text(vg, w * 0.5, 66, locHint, 12, C.text2, "c", "m", "serif", "normal")
                return
            end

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
                    local costStr = (rec.cost or 0) > 0 and string.format("成本 %s金 · 第%d天", Kit.FmtMoney(rec.cost), floor(rec.day or 1)) or string.format("亲挖直出 · 第%d天", floor(rec.day or 1))
                    Draw.TextFit(vg, midX, cy + cardH * 0.76, costStr, midW, 10.5, C.text2, "l", "m", "serif")

                    local rx = 12 + cardW - 12
                    Draw.TextFit(vg, rx, cy + cardH * 0.36, Kit.FmtMoney(rec.price or 0, "金"), rightW, 14, C.paper, "r", "m", "sans", "normal")
                    local multBadge = (rec.cost or 0) > 0 and string.format("%.1f倍", rec.multiple or 1) or "孤品奇珍"
                    Draw.TextFit(vg, rx, cy + cardH * 0.68, multBadge, rightW, 11.5, C.jade, "r", "m", "serif", "normal")
                end
                return
            end

            if S.tab == 2 then
                local filtered = vaultFilteredList()
                local vaultN = Store.VaultCount()
                local hdrTxt = S.pickTargetSlot
                    and string.format("选件上架至第%d展位 · 共%d件", S.pickTargetSlot, #filtered)
                    or string.format("成品与半成品库存 · 共%d件", vaultN)
                Draw.Text(vg, w * 0.5, 98, hdrTxt, 12, C.text2, "c", "m", "serif", "normal", 0.4)

                if #filtered == 0 then
                    S.slotRects = {}
                    local cw = min(w - 36, 340)
                    local cx = floor((w - cw) * 0.5)
                    local cy = floor(h * 0.38)
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", cx, cy, cw, 112, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.98)
                    Draw.TextFit(vg, w * 0.5, cy + 44, S.vaultFilter == "craftable" and "暂无可雕刻或镶嵌件" or "库存暂空", cw - 32, 15, C.gold, "c", "m", "serif", "normal")
                    Draw.TextFit(vg, w * 0.5, cy + 74, "成件与半成品将自动暂存至此", cw - 32, 12, C.text2, "c", "m", "serif")
                    return
                end

                local topY = 150
                local botPad = 24
                local availH = max(260, h - topY - botPad)
                local availW = min(w - 18, 412)
                local cellW = floor(availW / 3)
                local cellH = min(floor(cellW * 1.16), floor(availH / 3))
                cellW = min(cellW, floor(cellH * 0.96))
                local gridW = cellW * 3
                local gridH = cellH * 3
                local x0 = floor((w - gridW) * 0.5)
                local y0 = topY + floor((availH - gridH) * 0.5)

                Draw.RoundRect(vg, x0 - 4, y0 - 4, gridW + 8, gridH + 8, 8, nvgRGBA(14, 24, 21, 255), nvgRGBA(182, 156, 102, 135), 1.2)
                local slotRects = {}
                local vaultMap = S.vaultMap or {}
                for idx0 = 0, 8 do
                    local col = idx0 % 3
                    local row = floor(idx0 / 3)
                    local cx = x0 + col * cellW
                    local cy = y0 + row * cellH
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", cx + 1, cy + 1, cellW - 2, cellH - 2, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.96)
                    local p = vaultMap[idx0]
                    slotRects[idx0 + 1] = { x = cx, y = cy, w = cellW, h = cellH, piece = p }
                    if p then
                        PieceIcon2D.Draw(vg, p, cx + cellW * 0.5, cy + cellH * 0.45, cellW * 0.72, cellH * 0.62)
                        if CertData.IsAuthentic(p) then
                            Draw.ImageBox(vg, "Textures/UI/cert_seal_gold.png", cx + 13, cy + 13, 16, 16, 0, 0.96)
                        elseif type(p.cert) == "table" and p.cert.authentic == false then
                            Draw.ImageBox(vg, "Textures/UI/cert_seal_red.png", cx + 13, cy + 13, 14, 14, 0, 0.92)
                        end
                        drawPieceCellBadge(vg, p, cx, cy, cellW, false)
                        local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
                        local badge = p.unique and "孤" or g.seal
                        local bCol = p.unique and { 248, 218, 144, 255 } or ((p.grade or 0) >= 3 and { 234, 198, 128, 255 } or { 218, 188, 136, 255 })
                        local txt = badge .. " " .. (p.name or "藏品")
                        local ly = cy + cellH - 12
                        Draw.RoundRect(vg, cx + 4, ly - 8, cellW - 8, 16, 4, nvgRGBA(10, 18, 15, 190))
                        Draw.TextFit(vg, cx + cellW * 0.5, ly, txt, cellW - 12, 10, bCol, "c", "m", "serif", "normal")
                    else
                        Draw.Text(vg, cx + cellW * 0.5, cy + cellH - 12, "空", 9.5, C.text3, "c", "m", "serif")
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

            local topY = hasShelfNav and 150 or 116
            local botPad = 24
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
                    if sr.piece then
                        Audio.Play("click", 0.7)
                        openInspect(sr.piece)
                        return
                    elseif S.tab == 1 and sr.slotNum and sr.slotNum <= Config.CabinetCapacity(Store.state) and Store.VaultCount() > 0 then
                        S.pickTargetSlot = sr.slotNum
                        S.vaultFilter = "all"
                        S.vaultPage = 1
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
            chrBar,
            inspectPanel,
            mountMask,
            deliverCfmMask,
            lightBtn,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Economy.EnsureDaily()
    local root = Gfx.scene:CreateChild("CabinetStage")
    local wantCraft = (data.filter == "craftable" and Store.VaultCount("craftable") > 0)
    S = {
        root = root,
        slotMap = {},
        vaultMap = {},
        slotRects = {},
        shelfPage = 1,
        vaultPage = 1,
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
    if mountMask then mountMask:SetVisible(false) end
    if deliverCfmMask then deliverCfmMask:SetVisible(false) end
    deliverCfmOkCb = nil
    if vaultBar then vaultBar:SetVisible(false) end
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
        vaultTabBtn = vaultTabBtn,
        vaultAllBtn = vaultAllBtn,
        vaultCraftBtn = vaultCraftBtn,
        certMountBtn = certMountBtn,
        certCarveBtn = certCarveBtn,
        certMoveBtn = certMoveBtn,
        certVipBtn = certVipBtn,
        certSellBtn = certSellBtn,
        certShowcaseBtn = certShowcaseBtn,
        mountMask = mountMask,
        deliverCfmMask = deliverCfmMask,
        certDeliverBtn = certDeliverBtn,
    }
end

return M
