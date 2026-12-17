-- 熔炼与双路径 3D 金银塑形台：熔炉提炼 + 手工自由锻打 / 模具浇铸定型 + 极致镜面抛光绽放
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Config = require("Config")
local Audio = require("Core/Audio")
local Task = require("Core/Task")
local Gfx = require("Core/Gfx")
local Fx = require("Core/Fx")
local MetalData = require("Data/MetalData")
local MultiData = require("Data/MultiData")
local PureMetal = require("Metal/PureMetal")
local ForgeProps = require("Metal/ForgeProps")
local OwnedPicker = require("Gui/OwnedPicker")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, sqrt, sin, cos, abs, atan, PI =
    math.floor, math.max, math.min, math.sqrt, math.sin, math.cos, math.abs, math.atan, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, tabRow, tabSmeltBtn, tabCraftBtn, smeltPanel, craftPanel, smeltBtn, craftBtn, hintLbl
---@type table|nil
local handDock, finishCraftBtn, moldDock, moldActBtn, craftCostLbl
---@type table|nil
local trigMode, trigProd, trigMetal, trigInlay
local recipeBtns = {}
local toolBtns, finishBtns = {}, {}

local MODE_CHIPS = {
    { key = "hand", label = "手工锻打" },
    { key = "mold", label = "模具浇铸" },
}

local PROD_SHORT = {
    band = "竹节戒",
    earring = "耳环",
    bangle = "手镯",
    lock = "平安锁",
}

local PROD_ICONS = {
    band = "Textures/UI/forge_style_band.png",
    earring = "Textures/UI/forge_style_earring.png",
    bangle = "Textures/UI/forge_style_bangle.png",
    lock = "Textures/UI/forge_style_lock.png",
}

local METAL_CHIPS = {
    { key = "gold",     label = "足金", icon = "Textures/Metal/ingot_gold.png",   col = { 246, 206, 98, 255 } },
    { key = "silver",   label = "足银", icon = "Textures/Metal/ingot_silver.png", col = { 232, 236, 242, 255 } },
    { key = "rose",     label = "玫金", icon = "Textures/Metal/ingot_silver.png", col = { 238, 152, 128, 255 }, tint = { 247, 170, 142, 255 } },
    { key = "platinum", label = "铂金", icon = "Textures/Metal/ingot_silver.png", col = { 206, 214, 224, 255 }, tint = { 218, 222, 228, 255 } },
}
local METAL_BY_KEY = {}
for _, mc in ipairs(METAL_CHIPS) do METAL_BY_KEY[mc.key] = mc end

local INLAY_CHIPS = {
    { key = "none",     label = "素工", icon = "Textures/Metal/metal_band.png" },
    { key = "diamond",  label = "嵌钻", icon = "Textures/Cabinet/cut_round.png", col = { 242, 248, 255, 255 }, tint = { 244, 248, 255, 255 } },
    { key = "ruby",     label = "红宝", icon = "Textures/Cabinet/cut_round.png", col = { 222, 46, 68, 255 },  tint = { 236, 64, 86, 255 } },
    { key = "emerald",  label = "祖母", icon = "Textures/Cabinet/cut_round.png", col = { 42, 186, 108, 255 }, tint = { 56, 206, 126, 255 } },
    { key = "sapphire", label = "蓝宝", icon = "Textures/Cabinet/cut_round.png", col = { 62, 118, 242, 255 }, tint = { 82, 136, 246, 255 } },
}
local INLAY_BY_KEY = {}
for _, ic in ipairs(INLAY_CHIPS) do INLAY_BY_KEY[ic.key] = ic end

local TOOL_CHIPS = {
    { key = "extend", label = "延展" },
    { key = "bend", label = "弯塑" },
    { key = "chase", label = "錾纹" },
}

local function defaultFinishFor(prod)
    if prod == "band" then return "ridge" end
    if prod == "bangle" then return "hammer" end
    return "smooth"
end

local function makeFreshShape(mode, prod)
    local fin = (mode == "mold") and MetalData.MoldForProduct(prod).finish or defaultFinishFor(prod)
    local moldId = (mode == "mold") and MetalData.MoldForProduct(prod).id or nil
    return {
        mode = mode,
        moldId = moldId,
        finish = fin,
        widthScale = 1.0,
        curveScale = 1.0,
        bins = { 0, 0, 0, 0, 0, 0, 0, 0 },
    }
end

local function clamp(v, lo, hi)
    return max(lo, min(hi, v))
end

local function syncHandPose()
    if not S or not S.holder or not S.turn then return end
    local m = clamp(S.morph or 0, 0, 1)
    if S.product == "bangle" then
        S.holder.position = Vector3(0, -0.15 - 0.03 * m, -0.04)
        S.turn:SetQuaternion(Quaternion(-18 - 10 * m, Vector3.RIGHT) * Quaternion(8, Vector3.UP))
    elseif S.product == "band" then
        S.holder.position = Vector3(0, -0.22 + 0.34 * m, -0.05)
        S.turn:SetQuaternion(Quaternion(-54 + 26 * m, Vector3.RIGHT) * Quaternion(8, Vector3.UP))
    elseif S.product == "lock" then
        S.holder.position = Vector3(0, -0.18 + 0.32 * m, -0.05)
        S.turn:SetQuaternion(Quaternion(-48 + 30 * m, Vector3.RIGHT) * Quaternion(8, Vector3.UP))
    else
        S.holder.position = Vector3(0, -0.20 + 0.30 * m, -0.05)
        S.turn:SetQuaternion(Quaternion(-42 + 26 * m, Vector3.RIGHT) * Quaternion(6, Vector3.UP))
    end
end

local function clearStageActors()
    if not S then return end
    if S.crucible then S.crucible:Destroy(); S.crucible = nil end
    if S.piece3D then S.piece3D:Destroy(); S.piece3D = nil end
    if S.anvil then S.anvil:Destroy(); S.anvil = nil end
    if S.hammer then S.hammer:Destroy(); S.hammer = nil end
    if S.moldRig then S.moldRig:Destroy(); S.moldRig = nil end
end

local function refundConsumed(silent)
    if not S or not S.consumed then return end
    local co = S.consumed
    S.consumed = nil
    if (co.ownUsed or 0) > 0 then
        Store.AddIngot(co.metal, co.ownUsed)
    end
    if (co.goldPaid or 0) > 0 then
        Economy.AddMoney(co.goldPaid, "锻造退料")
    end
    if co.inlay and co.inlay ~= "none" then
        MultiData.Add(Store.state, co.inlay, 1)
    end
    Store.Flush()
    if not silent then
        Kit.ShowToast("未完成已退回原料")
    end
end

local function computeHandCraftScore()
    if not S then return 0.85 end
    local sh = S.shape or {}
    local bins = sh.bins or {}
    local symDiff = 0
    for i = 1, 4 do
        symDiff = symDiff + abs((bins[i] or 0) - (bins[9 - i] or 0))
    end
    local symScore = clamp(1.0 - symDiff * 0.45, 0.55, 1.0)
    local textureBonus = (sh.finish ~= "smooth" or (S.chaseHits or 0) >= 2) and 0.08 or 0.02
    local lv = Config.UpgradeLevel(Store.state, "setting")
    local base = 0.72 + symScore * 0.16 + textureBonus + min(0.08, lv * 0.02)
    return clamp(base, 0.58, 0.99)
end

local function computeMoldCraftScore()
    if not S then return 0.86 end
    local lv = Config.UpgradeLevel(Store.state, "setting")
    local pour = S.pourScore or 0.90
    return clamp(0.68 + pour * 0.22 + min(0.08, lv * 0.02), 0.62, 0.98)
end

local function rebuildStage3D()
    if not S or not S.holder then return end
    clearStageActors()
    S.holder.position = Vector3(0, 0, 0)
    S.holder.scale = Vector3(1, 1, 1)
    S.holder.scale = Vector3(1, 1, 1)

    if S.tab == "smelt" then
        S.crucible = ForgeProps.CreateRefineryRig(S.holder, "rose")
        S.crucible:SetOrePreview(false)
        S.crucible:SetSlag(0.0)
        S.crucible:SetHeat(0.28)
        S.turn.auto = 0.0
        S.turn:SetQuaternion(Quaternion(-14, Vector3.RIGHT) * Quaternion(-14, Vector3.UP))
        S.bench:SetFloorY(-0.82)
        S.bench:SetFloorVisible(true)
        S.camTo = { Vector3(0, 1.55, -6.8), Vector3(0.05, -0.30, 0) }
    elseif S.phase == "prep" then
        local sh = (S.mode == "mold") and { finish = MetalData.MoldForProduct(S.product).finish } or { finish = defaultFinishFor(S.product) }
        S.piece3D = PureMetal.CreatePiece(S.holder, {
            product = S.product,
            metal = S.metal,
            inlay = S.inlay,
            shape = sh,
        }, { morph = 1.0 })
        S.turn.auto = 0.0
        if S.product == "bangle" then
            S.turn:SetQuaternion(Quaternion(-38, Vector3.RIGHT) * Quaternion(10, Vector3.UP))
        else
            S.turn:SetQuaternion(Quaternion(-12, Vector3.RIGHT) * Quaternion(8, Vector3.UP))
        end
        S.bench:SetFloorY(-1.45)
        S.bench:SetFloorVisible(true)
        S.camTo = { Vector3(0, 1.08, -7.35), Vector3(0, -0.36, 0) }
    elseif S.phase == "shape_hand" then
        S.anvil = ForgeProps.CreateAnvil(S.root)
        S.hammer = ForgeProps.CreateHammer(S.root)
        S.piece3D = PureMetal.CreatePiece(S.holder, {
            product = S.product,
            metal = S.metal,
            inlay = S.inlay,
            shape = S.shape,
        }, {
            morph = S.morph or 0.0,
            rough = 0.56,
            envI = 1.25,
            light = 0.88,
            heat = S.heat or 0.88,
            hideInlay = true,
        })
        S.holder.scale = Vector3(0.74, 0.74, 0.74)
        S.turn.auto = 0.0
        syncHandPose()
        S.bench:SetFloorY(-1.45)
        S.bench:SetFloorVisible(true)
        S.camTo = { Vector3(0, 1.60, -8.35), Vector3(0, -0.38, 0) }
    elseif S.phase == "shape_mold" then
        S.moldRig = ForgeProps.CreateMoldRig(S.root, S.metal, S.product)
        S.turn:SetQuaternion(Quaternion(0, Vector3.UP))
        S.bench:SetFloorY(-1.45)
        S.bench:SetFloorVisible(true)
        S.camTo = { Vector3(0, 1.15, -7.85), Vector3(0.02, -0.12, 0.05) }
    elseif S.phase == "polish" then
        S.piece3D = PureMetal.CreatePiece(S.holder, {
            product = S.product,
            metal = S.metal,
            inlay = S.inlay,
            shape = S.shape,
        }, {
            morph = 1.0,
            rough = 0.80,
            envI = 1.05,
            light = 0.72,
            heat = 0.14,
            hideInlay = true,
        })
        S.turn.auto = 0.0
        if S.product == "bangle" then
            S.turn:SetQuaternion(Quaternion(-36, Vector3.RIGHT) * Quaternion(12, Vector3.UP))
        else
            S.turn:SetQuaternion(Quaternion(-14, Vector3.RIGHT) * Quaternion(10, Vector3.UP))
        end
        S.bench:SetFloorY(-1.45)
        S.bench:SetFloorVisible(true)
        S.camTo = { Vector3(0, 1.02, -7.0), Vector3(0, -0.10, 0) }
    end
end

local function refreshUI()
    if not S or not page then return end
    local isSmelt = (S.tab == "smelt")
    local showTabs = isSmelt or (S.phase == "prep")
    if tabRow then tabRow:SetVisible(showTabs) end
    tabSmeltBtn:SetActive(isSmelt, "gold")
    tabCraftBtn:SetActive(not isSmelt, "gold")

    smeltPanel:SetVisible(isSmelt and not S.smelting)
    craftPanel:SetVisible((not isSmelt) and (S.phase == "prep"))
    if handDock then handDock:SetVisible((not isSmelt) and (S.phase == "shape_hand")) end
    if moldDock then moldDock:SetVisible((not isSmelt) and (S.phase == "shape_mold")) end

    for _, mk in ipairs(MetalData.SMELT_ORDER) do
        local b = recipeBtns[mk]
        local def = MetalData.IngotDef(mk)
        if b then
            b:SetText(string.format("%s(%s)", def.short, def.recipeText or ""))
            b:SetActive(S.recipe == mk, "gold")
        end
    end

    if trigMode then
        trigMode:SetValue(S.mode == "mold" and "模具浇铸" or "手工锻打")
    end
    if trigProd then
        local pdCur = MetalData.ProductDef(S.product)
        local locked = (S.mode == "mold") and (not Store.HasMold(MetalData.MoldForProduct(S.product).id))
        trigProd:SetValue((PROD_SHORT[S.product] or pdCur.name) .. (locked and "·锁" or ""), { warn = locked })
    end
    if trigMetal then
        local mc = METAL_BY_KEY[S.metal] or METAL_CHIPS[1]
        local cnt = Store.IngotCount(S.metal)
        trigMetal:SetValue(cnt > 0 and string.format("%s(%d)", mc.label, cnt) or mc.label, { dotCol = mc.col, warn = (cnt <= 0) })
    end
    if trigInlay then
        local ic = INLAY_BY_KEY[S.inlay] or INLAY_CHIPS[1]
        trigInlay:SetValue(ic.label, { dotCol = ic.col or false })
    end

    for _, tc in ipairs(TOOL_CHIPS) do
        local b = toolBtns[tc.key]
        if b then
            b:SetActive(S.tool == tc.key, "gold")
        end
    end
    for _, fk in ipairs(MetalData.FINISH_ORDER) do
        local b = finishBtns[fk]
        if b then
            local curFin = S.shape and S.shape.finish or "smooth"
            b:SetActive(curFin == fk, "jade")
        end
    end

    if isSmelt then
        local def = MetalData.IngotDef("rose")
        local can = MetalData.CanAlloy(Store.state, "rose")
        local yield = tonumber(def.alloyYield) or 4
        smeltBtn:SetDisabled(not can or S.smelting)
        smeltBtn:SetText(S.smelting and "合炼中…" or "合炼玫瑰金")
        if recipeBtns.goRefinery then
            local oreN = Store.OreCount()
            recipeBtns.goRefinery:SetText(oreN > 0 and string.format("坊市提纯(%d)", oreN) or "去提纯")
        end
        if hintLbl then
            hintLbl:SetText(S.smelting and "炉火正旺 · 金银熔合" or string.format("%s · %s → %d锭", def.name, def.recipeText or "", yield))
        end
    elseif S.phase == "prep" then
        local pd = MetalData.ProductDef(S.product)
        local md = MetalData.IngotDef(S.metal)
        local own = Store.IngotCount(S.metal)
        local missing = max(0, pd.ingots - own)
        local needGold = missing * MetalData.UrgentPrice(S.metal)
        local inlayOk = (S.inlay == "none") or (MultiData.Count(Store.state, S.inlay) >= 1)
        local mold = (S.mode == "mold") and MetalData.MoldForProduct(S.product) or nil
        if craftCostLbl then
            if mold and not Store.HasMold(mold.id) then
                craftCostLbl:SetText(string.format("%s · 解锁后可无限浇铸", mold.name))
                craftCostLbl:SetStyle({ fontColor = C.gold })
            elseif not inlayOk then
                craftCostLbl:SetText(string.format("缺少%s配石", MultiData.SHORT[S.inlay] or "宝石"))
                craftCostLbl:SetStyle({ fontColor = C.warn })
            elseif missing > 0 then
                craftCostLbl:SetText(string.format("缺 %d 锭%s · 急购 %s 金", missing, md.name, Kit.FmtMoney(needGold)))
                craftCostLbl:SetStyle({ fontColor = C.warn })
            else
                local inlayNote = (S.inlay == "none") and "素工" or ((MultiData.SHORT[S.inlay] or "") .. "×1")
                craftCostLbl:SetText(string.format("耗%s×%d（余%d）· %s", md.name, pd.ingots, own, inlayNote))
                craftCostLbl:SetStyle({ fontColor = C.gold })
            end
        end
        if mold and not Store.HasMold(mold.id) then
            craftBtn:SetText(string.format("购%s(%s金)", mold.short, Kit.FmtMoney(mold.price)))
            craftBtn:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
            craftBtn:SetDisabled((Store.state.money or 0) < mold.price)
            if hintLbl then
                hintLbl:SetText(string.format("%s · %s · 购入后可无限浇铸", mold.name, mold.patternName))
            end
        elseif not inlayOk then
            craftBtn:SetText("去补配石")
            craftBtn:SetVisualState("jade", { 246, 252, 244, 255 }, 1.0)
            craftBtn:SetDisabled(false)
            if hintLbl then hintLbl:SetText("坊市配石辅料可购") end
        elseif missing == 0 then
            craftBtn:SetText(S.mode == "mold" and "开模浇铸" or "开炉打制")
            craftBtn:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
            craftBtn:SetDisabled(false)
            if hintLbl then
                if mold then
                    hintLbl:SetText(string.format("%s · %s · 约%.1f克", mold.name, mold.patternName, pd.grams))
                else
                    hintLbl:SetText(string.format("%s · 约 %.1fg · %s", pd.name, pd.grams, (S.inlay == "none") and "素工" or (MultiData.SHORT[S.inlay] or "")))
                end
            end
        elseif (Store.state.money or 0) < needGold then
            craftBtn:SetText("去买金料")
            craftBtn:SetVisualState("jade", { 246, 252, 244, 255 }, 1.0)
            craftBtn:SetDisabled(false)
            if hintLbl then
                hintLbl:SetText(string.format("%s · 缺 %d 锭", pd.name, missing))
            end
        else
            craftBtn:SetText(string.format("急购(%s金)", Kit.FmtMoney(needGold)))
            craftBtn:SetVisualState("gold", { 24, 28, 24, 255 }, 1.0)
            craftBtn:SetDisabled(false)
            if hintLbl then
                hintLbl:SetText(string.format("%s · 约 %.1fg · 耗%d锭", pd.name, pd.grams, pd.ingots))
            end
        end
    elseif S.phase == "shape_hand" then
        local pct = floor(clamp(S.morph or 0, 0, 1) * 100 + 0.5)
        if finishCraftBtn then
            if (S.morph or 0) >= 0.999 then
                finishCraftBtn:SetText("定型抛光")
                finishCraftBtn:SetDisabled(false)
            else
                finishCraftBtn:SetText(string.format("塑形中 %d%%", pct))
                finishCraftBtn:SetDisabled(true)
            end
        end
        if hintLbl then
            if (S.morph or 0) >= 0.999 then
                hintLbl:SetText("坯体已成 · 可继续雕微形或点「定型抛光」")
            else
                hintLbl:SetText(string.format("点击或划动砧上金胚锻打塑形 · %d%%", pct))
            end
        end
    elseif S.phase == "shape_mold" then
        if moldActBtn then
            if S.moldSub == "pour" then
                moldActBtn:SetText(S.pouring and "浇注中 · 90%以上松手" or "按住浇注金液")
                moldActBtn:SetDisabled(false)
            elseif S.moldSub == "quench" then
                moldActBtn:SetText("急冷定型中…")
                moldActBtn:SetDisabled(true)
            elseif S.moldSub == "crack" then
                moldActBtn:SetText("点击脱模取件")
                moldActBtn:SetDisabled(false)
            else
                moldActBtn:SetText("正在脱模…")
                moldActBtn:SetDisabled(true)
            end
        end
        if hintLbl then
            if S.moldSub == "pour" then
                hintLbl:SetText(string.format("按住注满金液(%d%%) · 90~100%%满模无泡", floor(clamp(S.fillProg or 0, 0, 1) * 100 + 0.5)))
            elseif S.moldSub == "quench" then
                hintLbl:SetText("急冷定型 · 金液凝成毛坯")
            elseif S.moldSub == "crack" then
                hintLbl:SetText("已凝固定型 · 点击脱模取件")
            else
                hintLbl:SetText("正在脱模…")
            end
        end
    elseif S.phase == "polish" then
        local pct = floor(clamp(S.polishProg or 0, 0, 1) * 100 + 0.5)
        if hintLbl then
            hintLbl:SetText(string.format("来回轻划抛光出镜面金光 · %d%%", pct))
        end
    elseif S.phase == "showcase" then
        if hintLbl then
            hintLbl:SetText("百炼成金 · 镜面宝光乍现")
        end
    end
end

local function enterPolish()
    if not S then return end
    S.phase = "polish"
    S.polishProg = 0
    S.inlayPopped = false
    S.inlayPopT = 0
    if S.anvil then S.anvil:Destroy(); S.anvil = nil end
    if S.hammer then S.hammer:Destroy(); S.hammer = nil end
    if S.moldRig then S.moldRig:Destroy(); S.moldRig = nil end

    if S.piece3D then
        S.piece3D:Rebuild(1.0, S.shape)
        S.piece3D:SetParams(0.80, 1.05, 0.72)
        S.piece3D:SetForge(0.14, S.piece3D.relief, 0.0, 0.0)
        S.piece3D:SetInlayVisible(false)
    else
        rebuildStage3D()
    end
    S.holder.position = Vector3(0, 0, 0)
    S.holder.scale = Vector3(1, 1, 1)
    S.turn.auto = 0.0
    if S.product == "bangle" then
        S.turn:SetQuaternion(Quaternion(-36, Vector3.RIGHT) * Quaternion(12, Vector3.UP))
    else
        S.turn:SetQuaternion(Quaternion(-14, Vector3.RIGHT) * Quaternion(10, Vector3.UP))
    end
    S.camTo = { Vector3(0, 1.02, -7.0), Vector3(0, -0.10, 0) }
    Audio.Play("whoosh", 0.7)
    refreshUI()
end

local function finishForgedPiece()
    if not S or S.phase == "showcase" then return end
    S.phase = "showcase"
    S.consumed = nil
    Audio.Loop("rub", 0)
    Audio.Play("sparkle", 0.95)
    Audio.Play("reveal", 0.9)

    if S.piece3D then
        S.piece3D:SetParams(0.06, 2.45, 1.18)
        S.piece3D:SetInlayVisible(true, 1.0)
    end
    Gfx.SetBloom(0.62, 1.05, 4.2)

    local pd = MetalData.ProductDef(S.product)
    local md = MetalData.IngotDef(S.metal)
    local inlayKey = (S.inlay and S.inlay ~= "none") and S.inlay or nil
    local craftScore = (S.mode == "hand") and computeHandCraftScore() or computeMoldCraftScore()

    local cleanBins = {}
    if S.shape and type(S.shape.bins) == "table" then
        for i = 1, 8 do
            cleanBins[i] = floor((tonumber(S.shape.bins[i]) or 0) * 100 + 0.5) / 100
        end
    end
    local cleanShape = {
        mode = S.mode or "hand",
        moldId = S.shape and S.shape.moldId or nil,
        finish = S.shape and S.shape.finish or defaultFinishFor(S.product),
        widthScale = floor((tonumber(S.shape and S.shape.widthScale) or 1.0) * 100 + 0.5) / 100,
        curveScale = floor((tonumber(S.shape and S.shape.curveScale) or 1.0) * 100 + 0.5) / 100,
        bins = cleanBins,
    }

    local out = MetalData.JudgeMetal({
        metal = S.metal,
        product = S.product,
        inlay = inlayKey,
        craft = craftScore,
        shape = cleanShape,
    })
    local finalPrice = floor((out.value or 0) * Config.SaleMultiplier(Store.state) + 0.5)
    out.value = finalPrice

    local rec = {
        id = Store.NewId(),
        kind = "metal",
        product = S.product,
        metal = S.metal,
        inlay = inlayKey,
        grams = pd.grams,
        purity = md.purity,
        craft = craftScore,
        craftWord = out.craftWord,
        grade = out.grade,
        unique = out.unique,
        price = finalPrice,
        name = MetalData.MetalPieceName(S.metal, S.product, inlayKey),
        shape = cleanShape,
    }
    Store.state.stats.forged = (Store.state.stats.forged or 0) + 1
    Store.MarkDirty()
    refreshUI()

    Task.Run("forge", function()
        if S and S.sparks then
            for k = 1, 18 do
                local ang = (k / 18) * PI * 2
                S.sparks:Emit(Vector3(cos(ang) * 0.72, sin(ang) * 0.52, -0.35), 2, { speed = 2.4, up = 0.6, life = 0.75 })
            end
        end
        Task.Tween(0.65, function(k)
            if not S or not S.piece3D then return end
            local flash = sin(k * PI)
            S.piece3D:SetForge(0.0, S.piece3D.relief, flash, -1.6 + 3.2 * k)
        end)
        if not S then return end
        if S.piece3D then S.piece3D:SetForge(0.0, S.piece3D.relief, 0.0, 0.0) end
        Task.Sleep(0.40)
        if not S then return end
        App.Goto("reveal", { piece = rec, outcome = out })
    end)
end

local function crackMold()
    if not S or S.phase ~= "shape_mold" or S.moldSub ~= "crack" then return end
    S.moldSub = "open"
    Audio.Play("crack", 0.85)
    Audio.Play("pop", 0.75)
    S.piece3D = PureMetal.CreatePiece(S.holder, {
        product = S.product,
        metal = S.metal,
        inlay = S.inlay,
        shape = S.shape,
    }, {
        morph = 1.0,
        rough = 0.80,
        envI = 1.05,
        light = 0.74,
        heat = 0.36,
        hideInlay = true,
    })
    S.holder.position = Vector3(0, -0.18, 0.12)
    if S.product == "bangle" then
        S.turn:SetQuaternion(Quaternion(-34, Vector3.RIGHT) * Quaternion(12, Vector3.UP))
    else
        S.turn:SetQuaternion(Quaternion(-14, Vector3.RIGHT) * Quaternion(10, Vector3.UP))
    end
    refreshUI()

    Task.Run("forge", function()
        Task.Tween(0.55, function(k)
            if not S or not S.moldRig then return end
            local e = k * k * (3 - 2 * k)
            S.moldRig:SetDemold(e)
            S.holder.position = Vector3(0, -0.18 * (1 - e), 0.12 * (1 - e))
            if S.piece3D then
                S.piece3D:SetForge(0.36 - 0.22 * e, S.piece3D.relief, 0, 0)
            end
        end)
        if not S then return end
        if S.moldRig then S.moldRig:Destroy(); S.moldRig = nil end
        enterPolish()
    end)
end

local function finishPourAndQuench()
    if not S or S.phase ~= "shape_mold" or S.moldSub ~= "pour" then return end
    S.pouring = false
    if S.moldRig then S.moldRig:SetPouring(false) end
    local f = clamp(S.fillProg or 0, 0, 1)
    if f >= 0.90 then
        S.pourScore = 1.0
        Kit.ShowToast("满模无泡 · 完美浇注")
    else
        S.pourScore = 0.90
        Kit.ShowToast("已注满 · 急冷定型中")
    end
    S.moldSub = "quench"
    Audio.Play("whoosh", 0.85)
    refreshUI()

    Task.Run("forge", function()
        if S and S.sparks then
            S.sparks:Emit(Vector3(0, 0.18, -0.15), 8, { speed = 1.6, up = 2.0, life = 0.50 })
        end
        Task.Tween(0.45, function(k)
            if not S or not S.moldRig then return end
            S.moldRig:SetCool(k)
        end)
        if not S then return end
        S.moldSub = "crack"
        Audio.Play("tink", 0.65)
        refreshUI()
    end)
end

local function applyHammerStrike(nx, ny)
    if not S or S.phase ~= "shape_hand" then return end
    nx = clamp(nx or 0, -1, 1)
    ny = clamp(ny or 0, -1, 1)
    local hitPos = Vector3(clamp(nx * 1.25, -1.02, 1.02), -0.18 + clamp(-ny * 0.40, -0.22, 0.22), -0.14)
    if S.hammer then S.hammer:Strike(hitPos) end
    if S.sparks then
        S.sparks:Emit(hitPos, 10, { speed = 2.8, up = 1.6, life = 0.52 })
    end
    Audio.Play(S.tool == "chase" and "chisel" or "tink", 0.78)
    S.heat = min(0.78, (S.heat or 0.55) + 0.10)
    S.shake = 0.045

    local sh = S.shape
    local binIdx = floor(((atan(-ny, nx) + PI) / (2 * PI)) * 8) % 8 + 1
    if S.tool == "extend" then
        S.morph = clamp((S.morph or 0) + 0.115, 0, 1)
        sh.widthScale = clamp(sh.widthScale + 0.032, 0.80, 1.28)
        sh.curveScale = clamp(sh.curveScale - 0.014, 0.80, 1.28)
        sh.bins[binIdx] = clamp((sh.bins[binIdx] or 0) + 0.024, -0.14, 0.16)
    elseif S.tool == "bend" then
        S.morph = clamp((S.morph or 0) + 0.135, 0, 1)
        sh.curveScale = clamp(sh.curveScale + 0.032, 0.80, 1.28)
        sh.widthScale = clamp(sh.widthScale - 0.012, 0.80, 1.28)
        sh.bins[binIdx] = clamp((sh.bins[binIdx] or 0) - 0.018, -0.14, 0.16)
    else
        S.morph = clamp((S.morph or 0) + 0.045, 0, 1)
        if sh.finish == "smooth" then
            sh.finish = "hammer"
        end
        S.chaseHits = (S.chaseHits or 0) + 1
        sh.bins[binIdx] = clamp((sh.bins[binIdx] or 0) + 0.015, -0.14, 0.16)
    end

    local wasDone = S.handReadyToast == true
    if (S.morph or 0) >= 0.999 and not wasDone then
        S.handReadyToast = true
        Audio.Play("sparkle", 0.75)
        Kit.ShowToast("器型已成 · 可点「定型抛光」")
    end

    if S.piece3D then
        S.piece3D:Rebuild(S.morph, S.shape)
        S.piece3D:SetForge(S.heat, S.piece3D.relief, 0, 0)
    end
    syncHandPose()
    refreshUI()
end

local function doSmelt()
    if not S or S.smelting or not MetalData.CanAlloy(Store.state, "rose") then return end
    local def = MetalData.IngotDef("rose")
    for mk, req in pairs(def.alloyRecipe or {}) do
        Store.ConsumeIngot(mk, req)
    end
    Store.MarkDirty()
    S.smelting = true
    Audio.Play("whoosh", 0.8)
    refreshUI()

    Task.Run("forge", function()
        Task.Tween(0.95, function(k)
            if not S or not S.crucible then return end
            S.crucible:SetHeat(0.28 + 0.72 * k)
            if S.sparks and math.random() < 0.55 then
                S.sparks:Emit(Vector3(-0.34, 0.25, 0), 2, { speed = 2.0, up = 1.6, life = 0.55 })
            end
        end)
        if not S then return end
        local yield = tonumber(def.alloyYield) or 2
        if S.crucible then
            S.crucible:SetIngotVisible(true, 1.0, yield)
        end
        Store.AddIngot("rose", yield)
        Store.Flush()
        Audio.Play("sparkle", 0.95)
        Audio.Play("coin", 0.75)
        if S.sparks then
            S.sparks:Emit(Vector3(0.88, -0.45, -0.10), 18, { speed = 2.8, up = 1.2, life = 0.7 })
        end
        Kit.ShowToast(string.format("炼成 %s +%d", def.name, yield))
        Task.Sleep(0.55)
        if not S then return end
        S.smelting = false
        if S.crucible then S.crucible:SetHeat(0.28) end
        refreshUI()
    end)
end

local function beginCraftOrUnlockMold()
    if not S or S.tab ~= "craft" or S.phase ~= "prep" then return end
    if S.mode == "mold" then
        local mold = MetalData.MoldForProduct(S.product)
        if not Store.HasMold(mold.id) then
            if not Economy.SpendMoney(mold.price, "购入" .. mold.name) then
                Kit.ShowToast("金币不足", true)
                return
            end
            Store.UnlockMold(mold.id)
            Store.Flush()
            Audio.Play("coin", 0.9)
            Kit.ShowToast("解锁 " .. mold.name)
            refreshUI()
            return
        end
    end

    local pd = MetalData.ProductDef(S.product)
    local own = Store.IngotCount(S.metal)
    local missing = max(0, pd.ingots - own)
    local payGold = missing * MetalData.UrgentPrice(S.metal)
    if payGold > 0 and (Store.state.money or 0) < payGold then
        App.Goto("market_hub", { view = "metal_shop" })
        return
    end
    if S.inlay ~= "none" then
        if MultiData.Count(Store.state, S.inlay) < 1 then
            App.Goto("market_hub", { view = "melee_shop" })
            return
        end
        Store.state.melee[S.inlay] = Store.state.melee[S.inlay] - 1
    end
    local ownUsed = min(own, pd.ingots)
    if ownUsed > 0 then
        Store.ConsumeIngot(S.metal, ownUsed)
    end
    if payGold > 0 then
        Economy.SpendMoney(payGold, "塑形急购金锭")
        Kit.ShowToast("缺锭已市价急购", true)
    end
    S.consumed = {
        metal = S.metal,
        ownUsed = ownUsed,
        goldPaid = payGold,
        inlay = (S.inlay ~= "none") and S.inlay or nil,
    }
    Kit.RefreshChrome()

    S.shape = makeFreshShape(S.mode, S.product)
    S.morph = (S.mode == "mold") and 1.0 or 0.0
    S.heat = 0.68
    S.chaseHits = 0
    S.handReadyToast = false
    S.pourScore = 0.92
    S.fillProg = 0
    S.pouring = false
    S.pourHold = 0
    S.moldSub = "pour"
    S.phase = (S.mode == "mold") and "shape_mold" or "shape_hand"

    Audio.Play("prong", 0.85)
    rebuildStage3D()
    refreshUI()
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function()
            if S and S.consumed then refundConsumed(false) end
            if S and S.returnStage then
                App.Goto(S.returnStage, S.returnTab and { tab = S.returnTab } or {})
            else
                App.Goto("workshop", {})
            end
        end,
    }

    tabSmeltBtn = Kit.Btn {
        text = "配玫瑰金",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 36,
        fontSize = 12.5,
        onClick = function()
            if not S or S.smelting or S.phase ~= "prep" then return end
            S.tab = "smelt"
            rebuildStage3D()
            refreshUI()
        end,
    }
    tabCraftBtn = Kit.Btn {
        text = "金银塑形",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 36,
        fontSize = 12.5,
        onClick = function()
            if not S or S.smelting or S.phase ~= "prep" then return end
            S.tab = "craft"
            rebuildStage3D()
            refreshUI()
        end,
    }
    tabRow = UI.Panel {
        position = "absolute",
        left = 16,
        right = 16,
        top = 56,
        flexDirection = "row",
        gap = 8,
        pointerEvents = "box-none",
        children = { tabCraftBtn, tabSmeltBtn },
    }

    hintLbl = UI.Label {
        text = "熔炉就绪",
        fontSize = 12,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
        alignSelf = "center",
    }

    -- 1. 合金熔配区（1纯金锭 + 1精银锭 → 2玫瑰金锭；原矿提纯前往坊市精炼金铺）
    local alloyBadge = Kit.Btn {
        text = "1金+1银→2玫",
        variant = "secondary",
        flexGrow = 1.15,
        flexBasis = 0,
        height = 38,
        paddingHorizontal = 2,
        fontSize = 11.5,
        onClick = function()
            if not S or S.smelting then return end
            S.recipe = "rose"
            if S.crucible then S.crucible:SetMetal("rose") end
            refreshUI()
        end,
    }
    local goRefineryBtn = Kit.Btn {
        text = "去坊市提纯",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 38,
        paddingHorizontal = 2,
        fontSize = 11.5,
        onClick = function()
            if not S or S.smelting then return end
            App.Goto("refinery", {})
        end,
    }
    recipeBtns.rose = alloyBadge
    recipeBtns.goRefinery = goRefineryBtn
    local rBtns = { alloyBadge, goRefineryBtn }
    smeltBtn = Kit.Btn {
        text = "合炼玫瑰金",
        variant = "gold",
        width = "100%",
        height = 42,
        fontSize = 13.5,
        onClick = doSmelt,
    }
    smeltPanel = Kit.SkinPanel {
        skin = "dock",
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 18,
        padding = 12,
        gap = 8,
        pointerEvents = "auto",
        children = {
            UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = rBtns },
            smeltBtn,
        },
    }

    -- 2. 塑形准备区（2×2 统一选择键 + 耗材汇总 + 主操作键，绝不铺陈 (0) 缺货项）
    local function openModePicker()
        if not S or S.phase ~= "prep" then return end
        OwnedPicker.Open({
            title = "选择做法",
            items = {
                { key = "hand", label = "手工锻打", sub = "锤打塑形 · 任选肌理纹", icon = "Textures/Metal/metal_bangle.png", active = true },
                { key = "mold", label = "模具浇铸", sub = "需已解锁模具 · 浇注成型", icon = "Textures/Metal/forge_crucible.png", active = true },
            },
            selectedKey = S.mode,
            confirmText = "选用做法",
            onSelect = function(it)
                S.mode = it.key
                if S.mode == "mold" then
                    local curMold = MetalData.MoldForProduct(S.product)
                    if not Store.HasMold(curMold.id) then
                        for _, pk in ipairs(MetalData.PRODUCT_ORDER) do
                            local mld = MetalData.MoldForProduct(pk)
                            if Store.HasMold(mld.id) then
                                S.product = pk
                                break
                            end
                        end
                    end
                end
                rebuildStage3D()
                refreshUI()
            end,
        })
    end

    local function openProdPicker()
        if not S or S.phase ~= "prep" then return end
        local items = {}
        for _, pk in ipairs(MetalData.PRODUCT_ORDER) do
            local pd = MetalData.ProductDef(pk)
            if S.mode == "mold" then
                local mld = MetalData.MoldForProduct(pk)
                if Store.HasMold(mld.id) then
                    items[#items + 1] = {
                        key = pk,
                        label = mld.name,
                        sub = string.format("%s · 耗%d锭", mld.patternName, pd.ingots),
                        icon = PROD_ICONS[pk],
                        active = true,
                    }
                end
            else
                items[#items + 1] = {
                    key = pk,
                    label = pd.name,
                    sub = string.format("约%.1fg · 耗%d锭", pd.grams, pd.ingots),
                    icon = PROD_ICONS[pk],
                    active = true,
                }
            end
        end
        OwnedPicker.Open({
            title = S.mode == "mold" and "选择模具" or "选择款式",
            items = items,
            selectedKey = S.product,
            emptyText = "暂无可用模具",
            confirmText = "选用款式",
            footerAction = (S.mode == "mold") and {
                text = "去购模具",
                onClick = function() App.Goto("market_hub", { view = "mold_shop" }) end,
            } or nil,
            onSelect = function(it)
                S.product = it.key
                rebuildStage3D()
                refreshUI()
            end,
        })
    end

    local function openMetalPicker()
        if not S or S.phase ~= "prep" then return end
        local need = MetalData.ProductDef(S.product).ingots or 1
        local items = {}
        for _, mc in ipairs(METAL_CHIPS) do
            local cnt = Store.IngotCount(mc.key)
            if cnt > 0 then
                local mDef = MetalData.IngotDef(mc.key)
                items[#items + 1] = {
                    key = mc.key,
                    label = mDef.name,
                    sub = string.format("现有 %d 锭 · 本次耗 %d 锭", cnt, need),
                    icon = mc.icon,
                    tint = mc.tint and nvgRGBA(mc.tint[1], mc.tint[2], mc.tint[3], mc.tint[4]) or nil,
                    active = (cnt >= need),
                    dotCol = (cnt < need) and { 212, 134, 62 } or nil,
                }
            end
        end
        OwnedPicker.Open({
            title = "选择金料",
            items = items,
            selectedKey = S.metal,
            emptyText = "暂无可用金银锭",
            confirmText = "选用金料",
            footerAction = {
                text = "去买金料",
                onClick = function() App.Goto("market_hub", { view = "metal_shop" }) end,
            },
            onSelect = function(it)
                S.metal = it.key
                rebuildStage3D()
                refreshUI()
            end,
        })
    end

    local function openInlayPicker()
        if not S or S.phase ~= "prep" then return end
        local items = {}
        for _, ic in ipairs(INLAY_CHIPS) do
            if ic.key == "none" then
                items[#items + 1] = {
                    key = "none",
                    label = "素工打制",
                    sub = "纯金属不嵌配石",
                    icon = ic.icon,
                    active = true,
                }
            else
                local cnt = MultiData.Count(Store.state, ic.key)
                if cnt > 0 then
                    items[#items + 1] = {
                        key = ic.key,
                        label = MetalData.INLAY_NAMES[ic.key] or ic.label,
                        sub = string.format("现有 %d 粒 · 耗 1 粒", cnt),
                        icon = ic.icon,
                        tint = ic.tint and nvgRGBA(ic.tint[1], ic.tint[2], ic.tint[3], ic.tint[4]) or nil,
                        active = true,
                    }
                end
            end
        end
        OwnedPicker.Open({
            title = "选择镶嵌",
            items = items,
            selectedKey = S.inlay,
            confirmText = "选用镶嵌",
            footerAction = {
                text = "去买配石",
                onClick = function() App.Goto("market_hub", { view = "melee_shop" }) end,
            },
            onSelect = function(it)
                S.inlay = it.key
                rebuildStage3D()
                refreshUI()
            end,
        })
    end

    trigMode = OwnedPicker.MakeTrigger({ id = "fgTrigMode", label = "做法", value = "手工锻打", flexGrow = 1, flexBasis = 0, height = 48, onClick = openModePicker })
    trigProd = OwnedPicker.MakeTrigger({ id = "fgTrigProd", label = "款式", value = "手镯", flexGrow = 1, flexBasis = 0, height = 48, onClick = openProdPicker })
    trigMetal = OwnedPicker.MakeTrigger({ id = "fgTrigMetal", label = "金料", value = "足金", dotCol = { 246, 206, 98 }, flexGrow = 1, flexBasis = 0, height = 48, onClick = openMetalPicker })
    trigInlay = OwnedPicker.MakeTrigger({ id = "fgTrigInlay", label = "镶嵌", value = "素工", flexGrow = 1, flexBasis = 0, height = 48, onClick = openInlayPicker })

    craftCostLbl = UI.Label {
        text = "耗纯金锭×1",
        width = "100%",
        height = 20,
        fontSize = 11.5,
        fontColor = C.gold,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    craftBtn = Kit.Btn {
        text = "开炉打制",
        variant = "gold",
        width = "100%",
        height = 42,
        fontSize = 13.5,
        onClick = beginCraftOrUnlockMold,
    }
    craftPanel = UI.Panel {
        id = "forgeCraftPanel",
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 16,
        gap = 6,
        visible = false,
        pointerEvents = "auto",
        children = {
            UI.Panel { width = "100%", flexDirection = "row", gap = 8, children = { trigMode, trigProd } },
            UI.Panel { width = "100%", flexDirection = "row", gap = 8, children = { trigMetal, trigInlay } },
            craftCostLbl,
            craftBtn,
        },
    }

    -- 3. 手工自由锻打栏（工具 + 4 种表面肌理 + 定型抛光）
    local tRow, fRow = {}, {}
    for _, tc in ipairs(TOOL_CHIPS) do
        local b = Kit.Btn {
            text = tc.label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 32,
            paddingHorizontal = 4,
            fontSize = 12,
            onClick = function()
                if not S or S.phase ~= "shape_hand" then return end
                S.tool = tc.key
                Audio.Play("click", 0.65)
                refreshUI()
            end,
        }
        toolBtns[tc.key] = b
        tRow[#tRow + 1] = b
    end
    for _, fk in ipairs(MetalData.FINISH_ORDER) do
        local b = Kit.Btn {
            text = MetalData.FinishName(fk),
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 30,
            paddingHorizontal = 2,
            fontSize = 11,
            onClick = function()
                if not S or S.phase ~= "shape_hand" or not S.shape then return end
                S.shape.finish = fk
                if S.piece3D then S.piece3D:Rebuild(S.morph, S.shape) end
                Audio.Play("click", 0.65)
                refreshUI()
            end,
        }
        finishBtns[fk] = b
        fRow[#fRow + 1] = b
    end
    finishCraftBtn = Kit.Btn {
        text = "定型抛光",
        variant = "gold",
        width = "100%",
        height = 40,
        fontSize = 13.5,
        onClick = function()
            if not S or S.phase ~= "shape_hand" or (S.morph or 0) < 0.999 then return end
            enterPolish()
        end,
    }
    handDock = Kit.SkinPanel {
        skin = "dock",
        position = "absolute",
        left = 12,
        right = 12,
        bottom = 14,
        padding = 8,
        gap = 4,
        visible = false,
        pointerEvents = "auto",
        children = {
            UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = tRow },
            UI.Panel { width = "100%", flexDirection = "row", gap = 4, children = fRow },
            finishCraftBtn,
        },
    }

    -- 4. 模具浇铸极简操作栏（包一层 UI.Panel 才能正确底对齐）
    moldActBtn = Kit.Btn {
        text = "按住浇注金液",
        variant = "gold",
        width = "100%",
        height = 46,
        fontSize = 14,
        onPointerDown = function()
            if not S or S.phase ~= "shape_mold" then return end
            if S.moldSub == "pour" then
                S.pouring = true
                S.pourHold = 0
                refreshUI()
            elseif S.moldSub == "crack" then
                crackMold()
            end
        end,
        onPointerUp = function()
            if not S or S.phase ~= "shape_mold" then return end
            if S.moldSub == "pour" and S.pouring then
                S.pouring = false
                if S.moldRig then S.moldRig:SetPouring(false) end
                if (S.fillProg or 0) >= 0.85 then
                    finishPourAndQuench()
                else
                    refreshUI()
                end
            end
        end,
    }
    moldDock = UI.Panel {
        position = "absolute",
        left = 20,
        right = 20,
        bottom = 18,
        visible = false,
        pointerEvents = "box-none",
        children = { moldActBtn },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local pw = min(w - 28, 344)
            local px = floor((w - pw) * 0.5)
            local gIng = Store.IngotCount("gold")
            local sIng = Store.IngotCount("silver")
            local rIng = Store.IngotCount("rose")
            local pIng = Store.IngotCount("platinum")
            if S.tab == "smelt" or S.phase == "prep" then
                Draw.PlaqueBox(vg, px, 98, pw, 28, 8)
                local items = {
                    { txt = string.format("足金 %d", gIng), col = { 246, 206, 98, 255 } },
                    { txt = string.format("足银 %d", sIng), col = { 232, 236, 242, 255 } },
                    { txt = string.format("玫瑰金 %d", rIng), col = { 238, 152, 128, 255 } },
                    { txt = string.format("铂金 %d", pIng), col = { 206, 214, 224, 255 } },
                }
                local segW = floor((pw - 16) / 4)
                for idx, it in ipairs(items) do
                    local sx = px + 8 + (idx - 1) * segW
                    local tw = min(segW - 12, Draw.MeasureWidth(vg, it.txt, 10.5, "sans", "bold"))
                    local gx = sx + floor((segW - tw - 11) * 0.5)
                    nvgBeginPath(vg)
                    nvgCircle(vg, gx + 3.5, 112, 3.5)
                    nvgFillColor(vg, nvgRGBA(it.col[1], it.col[2], it.col[3], 255))
                    nvgFill(vg)
                    Draw.TextFit(vg, gx + 10, 112, it.txt, segW - 12, 10.5, C.paper, "l", "m", "sans", "bold")
                end
                local capY = (S.tab == "craft") and (h - 266) or (h - 144)
                local ht = hintLbl and hintLbl.props and hintLbl.props.text or ""
                if ht ~= "" then
                    Draw.TextFit(vg, w * 0.5, capY, ht, w - 32, 12.5, C.paper, "c", "m", "serif", "bold")
                end
            else
                Draw.PlaqueBox(vg, px, 56, pw, 44, 8)
                Draw.TextFit(
                    vg, w * 0.5, 69,
                    string.format("足金:%d  足银:%d  玫瑰金:%d  铂金:%d", gIng, sIng, rIng, pIng),
                    pw - 18, 10.5, C.paper, "c", "m", "sans", "bold"
                )
                local ht = hintLbl and hintLbl.props and hintLbl.props.text or ""
                Draw.TextFit(vg, w * 0.5, 88, ht, pw - 18, 11.5, C.gold, "c", "m", "serif", "bold")
            end

            -- 模具浇铸注液百分比弧环（清晰呈现 90%..100% 满模区）
            if S.tab == "craft" and S.phase == "shape_mold" and (S.moldSub == "pour" or S.moldSub == "quench") then
                local gy = h - 98
                local gw = min(w - 64, 240)
                local gx = floor((w - gw) * 0.5)
                Draw.PlaqueBox(vg, gx - 8, gy - 7, gw + 16, 26, 6)
                nvgBeginPath(vg)
                nvgRoundedRect(vg, gx, gy, gw, 12, 6)
                nvgFillColor(vg, nvgRGBA(12, 16, 15, 220))
                nvgFill(vg)

                -- 90%~100% 黄金满模区标注
                local sweetX = gx + gw * 0.90
                nvgBeginPath(vg)
                nvgRect(vg, sweetX, gy + 1, gw * 0.10 - 1, 10)
                nvgFillColor(vg, nvgRGBA(246, 198, 72, 95))
                nvgFill(vg)

                local fp = clamp(S.fillProg or 0, 0, 1)
                if fp > 0.01 then
                    nvgBeginPath(vg)
                    nvgRoundedRect(vg, gx + 1, gy + 1, max(4, (gw - 2) * fp), 10, 5)
                    nvgFillColor(vg, fp >= 0.90 and nvgRGBA(252, 216, 108, 245) or nvgRGBA(236, 138, 42, 235))
                    nvgFill(vg)
                end
            elseif S.tab == "craft" and S.phase == "polish" then
                local pp = clamp(S.polishProg or 0, 0, 1)
                local gy = h - 42
                local gw = min(w - 56, 260)
                local gx = floor((w - gw) * 0.5)
                Draw.PlaqueBox(vg, gx - 10, gy - 26, gw + 20, 48, 8)
                nvgBeginPath(vg)
                nvgRoundedRect(vg, gx, gy, gw, 12, 6)
                nvgFillColor(vg, nvgRGBA(12, 16, 15, 220))
                nvgFill(vg)
                if pp > 0.01 then
                    nvgBeginPath(vg)
                    nvgRoundedRect(vg, gx + 1, gy + 1, max(4, (gw - 2) * pp), 10, 5)
                    nvgFillColor(vg, nvgRGBA(252, 224, 128, 245))
                    nvgFill(vg)
                end
                Draw.TextFit(vg, w * 0.5, gy - 12, string.format("镜面光泽度 · %d%%", floor(pp * 100 + 0.5)), gw, 12, C.gold, "c", "m", "serif", "bold")
            end
        end,
        onDown = function(x, y, w, h)
            if not S or S.smelting or S.phase == "showcase" then return end
            S.down = { x = x, y = y, lastX = x, lastY = y, hitCooldown = 0 }
            if S.tab == "craft" and S.phase == "shape_hand" then
                local cw = max(1, w or graphics:GetWidth() / max(1, graphics:GetDPR()))
                local ch = max(1, h or graphics:GetHeight() / max(1, graphics:GetDPR()))
                local nx = (x - cw * 0.5) / (cw * 0.42)
                local ny = (y - ch * 0.44) / (ch * 0.28)
                applyHammerStrike(nx, ny)
                S.down.hitCooldown = 0.14
            elseif S.tab == "craft" and S.phase == "shape_mold" then
                if S.moldSub == "pour" then
                    S.pouring = true
                    S.pourHold = 0
                    refreshUI()
                elseif S.moldSub == "crack" then
                    crackMold()
                end
            elseif S.turn then
                S.turn:Start()
            end
        end,
        onMove = function(x, y, w, h)
            if not S or not S.down or S.smelting or S.phase == "showcase" then return end
            local dx, dy = x - S.down.lastX, y - S.down.lastY
            if S.tab == "craft" and S.phase == "shape_hand" then
                local dist = sqrt(dx * dx + dy * dy)
                if dist >= 14 and (S.down.hitCooldown or 0) <= 0 then
                    local cw = max(1, w or graphics:GetWidth() / max(1, graphics:GetDPR()))
                    local ch = max(1, h or graphics:GetHeight() / max(1, graphics:GetDPR()))
                    local nx = (x - cw * 0.5) / (cw * 0.42)
                    local ny = (y - ch * 0.44) / (ch * 0.28)
                    applyHammerStrike(nx, ny)
                    S.down.hitCooldown = 0.17
                end
            elseif S.tab == "craft" and S.phase == "polish" then
                local dist = sqrt(dx * dx + dy * dy)
                if dist > 2 then
                    S.polishProg = min(1.0, (S.polishProg or 0) + dist / 420.0)
                    local pp = S.polishProg
                    if S.piece3D then
                        S.piece3D:SetParams(0.80 - 0.74 * pp, 1.05 + 1.40 * pp, 0.72 + 0.43 * pp)
                        S.piece3D:SetForge(0.14 * (1 - pp), S.piece3D.relief, 0.0, 0.0)
                    end
                    S.camTo = { Vector3(0, 1.02 - 0.20 * pp, -7.0 + 1.15 * pp), Vector3(0, -0.10, 0) }
                    if Gfx.keyNode then
                        Gfx.keyNode.position = Vector3(-4.2 + 8.0 * pp, 6.2, -4.5)
                        Gfx.keyNode:LookAt(Vector3(0, -0.1, 0))
                    end
                    Audio.Loop("rub", 0.45)
                    if S.sparks and math.random() < 0.42 then
                        local cw = max(1, w or 390)
                        local ch = max(1, h or 844)
                        local spPos = Vector3(((x - cw * 0.5) / cw) * 1.4, -((y - ch * 0.45) / ch) * 1.2, -0.45)
                        S.sparks:Emit(spPos, 2, { speed = 1.6, up = 0.7, life = 0.42 })
                    end
                    if pp >= 0.78 and S.inlay ~= "none" and not S.inlayPopped then
                        S.inlayPopped = true
                        S.inlayPopT = 0
                        if S.piece3D then S.piece3D:SetInlayVisible(true, 1.18) end
                        Audio.Play("prong", 0.9)
                        if S.sparks then
                            S.sparks:Emit(Vector3(0, 0.05, -0.6), 12, { speed = 2.4, up = 0.8, life = 0.55 })
                        end
                    end
                    refreshUI()
                    if pp >= 1.0 then
                        S.down = nil
                        finishForgedPiece()
                        return
                    end
                end
            elseif S.turn and S.phase == "prep" then
                S.turn:Move(dx, dy)
            end
            S.down.lastX, S.down.lastY = x, y
        end,
        onUp = function()
            if not S then return end
            Audio.Loop("rub", 0)
            if S.tab == "craft" and S.phase == "shape_mold" and S.moldSub == "pour" and S.pouring then
                S.pouring = false
                if S.moldRig then S.moldRig:SetPouring(false) end
                if (S.fillProg or 0) >= 0.85 then
                    finishPourAndQuench()
                else
                    refreshUI()
                end
            end
            if S.turn then S.turn:End() end
            S.down = nil
        end,
    }

    page = UI.Panel {
        id = "forgePage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = { canvas, topbar, tabRow, smeltPanel, craftPanel, handDock, moldDock },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local root = Gfx.scene:CreateChild("ForgeStage")
    local bench = Bench.Setup(root, {
        bg = { 0.032, 0.024, 0.020 },
        cam = { 0, 1.35, -5.8 },
        look = { 0, -0.1, 0 },
        fov = 38,
        floor = "wood",
        floorY = -0.82,
        shadowR = 1.6,
    })
    local holder = root:CreateChild("ForgeHolder")
    local turn = Bench.Turn.new(holder, { mode = "turntable", yaw = -18, pitch = -16, auto = 0 })
    local sparks = Fx.Puffs.new(root, { max = 64, size = 0.11, color = { 1.0, 0.78, 0.28 }, additive = true, opacity = 0.96, drag = 1.8, gravity = 1.4 })

    local initProd = data.product or "bangle"
    local needIng = MetalData.ProductDef(initProd).ingots or 1
    local initMetal = data.metal or Store.BestOwnedMetal(needIng) or Store.FirstOwnedMetal() or "gold"
    S = {
        root = root,
        bench = bench,
        holder = holder,
        turn = turn,
        sparks = sparks,
        tab = (data.tab == "smelt") and "smelt" or "craft",
        phase = "prep",
        mode = (data.mode == "mold") and "mold" or "hand",
        tool = "extend",
        recipe = "rose",
        product = initProd,
        metal = initMetal,
        inlay = data.inlay or "none",
        returnStage = data.returnStage,
        returnTab = data.returnTab,
        shape = makeFreshShape("hand", initProd),
        morph = 1.0,
        heat = 0.0,
        shake = 0.0,
        smelting = false,
        pouring = false,
        fillProg = 0,
        moldSub = "pour",
        polishProg = 0,
        time = 0,
        camTo = { Vector3(0, 1.45, -5.8), Vector3(0.2, -0.1, 0) },
    }
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText(S.returnStage == "crafthub" and "精工台" or "工坊")
    end
    rebuildStage3D()
    if S.camTo and Gfx.cameraNode then
        Gfx.cameraNode.position = S.camTo[1]
        Gfx.cameraNode:LookAt(S.camTo[2])
    end
    refreshUI()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.time = (S.time or 0) + dt
    if S.down and (S.down.hitCooldown or 0) > 0 then
        S.down.hitCooldown = max(0, S.down.hitCooldown - dt)
    end
    if S.hammer then S.hammer:Update(dt) end

    if S.phase == "shape_hand" and S.piece3D then
        -- 保持炽红煅打工作温热（轻微缓慢余温波动，不强制停工退火）
        S.heat = max(0.38, (S.heat or 0.60) - dt * 0.08)
        S.piece3D:SetForge(S.heat, S.piece3D.relief, 0, 0)
    elseif S.phase == "shape_mold" and S.moldRig then
        S.moldRig:UpdateAnim(S.time)
        if S.moldSub == "pour" then
            if S.pouring then
                S.pourHold = (S.pourHold or 0) + dt
                S.fillProg = min(1.0, (S.fillProg or 0) + dt * 0.46)
                local tilt = clamp(S.pourHold * 4.5, 0, 1)
                S.moldRig:SetTilt(tilt)
                S.moldRig:SetPouring(tilt > 0.45, (S.pourHold or 0) * 14.0)
                S.moldRig:SetFill(S.fillProg)
                if S.sparks and tilt > 0.45 and math.random() < 0.45 then
                    S.sparks:Emit(S.moldRig:GetFunnelPos(), 1, { speed = 1.8, up = 1.2, life = 0.35 })
                end
                if S.fillProg >= 1.0 then
                    finishPourAndQuench()
                elseif S.moldHoldRefresh == nil or (S.pourHold - (S.moldHoldRefresh or 0)) > 0.12 then
                    S.moldHoldRefresh = S.pourHold
                    refreshUI()
                end
            else
                S.moldRig:SetTilt(0)
                S.moldRig:SetPouring(false)
            end
        end
    elseif S.phase == "polish" and S.inlayPopped and (S.inlayPopT or 0) < 1.0 and S.piece3D then
        S.inlayPopT = min(1.0, (S.inlayPopT or 0) + dt * 4.5)
        local sc = 1.18 - 0.18 * S.inlayPopT
        S.piece3D:SetInlayVisible(true, sc)
    elseif S.phase == "showcase" and S.turn then
        S.turn.auto = 0.55
    end

    if S.turn and S.phase ~= "shape_hand" and S.phase ~= "shape_mold" and not S.smelting then
        S.turn:Update(dt)
    end
    if S.piece3D then S.piece3D:Update(Gfx.cameraNode) end
    if S.crucible and S.crucible.UpdateAnim then S.crucible:UpdateAnim(S.time) end
    if S.sparks then S.sparks:Update(dt) end

    if S.shake and S.shake > 0.001 then
        S.shake = max(0, S.shake - dt * 0.35)
    end
    if S.camTo and Gfx.cameraNode then
        local k = 1 - math.exp(-dt * 5.2)
        local jOff = (S.shake and S.shake > 0.001) and Vector3(0, -S.shake * 0.4, 0) or Vector3(0, 0, 0)
        Gfx.cameraNode.position = Gfx.cameraNode.position:Lerp(S.camTo[1] + jOff, k)
        Gfx.cameraNode:LookAt(S.camTo[2])
    end
end

function M.Exit()
    OwnedPicker.Close()
    Audio.Loop("rub", 0)
    if Gfx.keyNode then
        Gfx.keyNode.position = Vector3(-3.5, 6.5, -4.5)
        Gfx.keyNode:LookAt(Vector3(0, -0.2, 0))
    end
    Gfx.SetBloom(0.42, 1.25, 3.8)
    if S then
        if S.consumed then refundConsumed(true) end
        clearStageActors()
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

-- 自动化验证与调试接口
function M.GetState() return S end
function M.SelectMode(m) if S and S.phase == "prep" then S.mode = m; rebuildStage3D(); refreshUI() end end
function M.SelectProduct(p) if S and S.phase == "prep" then S.product = p; rebuildStage3D(); refreshUI() end end
function M.SelectTool(t) if S and S.phase == "shape_hand" then S.tool = t; refreshUI() end end
function M.SelectFinish(f)
    if S and S.phase == "shape_hand" and S.shape then
        S.shape.finish = f
        if S.piece3D then S.piece3D:Rebuild(S.morph, S.shape) end
        refreshUI()
    end
end
function M.BeginCraft() beginCraftOrUnlockMold() end
function M.StrikeAt(nx, ny) applyHammerStrike(nx, ny) end
function M.EnterPolish() enterPolish() end
function M.DebugSetMoldPour(fill, crackNow)
    if not S or S.phase ~= "shape_mold" then return end
    S.fillProg = clamp(fill or 0.95, 0, 1)
    if S.moldRig then
        S.moldRig:SetTilt(0.95)
        S.moldRig:SetPouring(true, 1.2)
        S.moldRig:SetFill(S.fillProg)
    end
    refreshUI()
    if crackNow then
        finishPourAndQuench()
    end
end
function M.DebugCrackMold()
    if not S or S.phase ~= "shape_mold" then return end
    S.moldSub = "crack"
    crackMold()
end
function M.DebugAddPolish(delta)
    if not S or S.phase ~= "polish" then return end
    S.polishProg = clamp((S.polishProg or 0) + (delta or 0.25), 0, 1)
    local pp = S.polishProg
    if S.piece3D then
        S.piece3D:SetParams(0.80 - 0.74 * pp, 1.05 + 1.40 * pp, 0.72 + 0.43 * pp)
        S.piece3D:SetForge(0.14 * (1 - pp), S.piece3D.relief, 0.0, 0.0)
    end
    if pp >= 0.78 and S.inlay ~= "none" and not S.inlayPopped then
        S.inlayPopped = true
        if S.piece3D then S.piece3D:SetInlayVisible(true, 1.0) end
    end
    refreshUI()
    if pp >= 1.0 then
        finishForgedPiece()
    end
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        smeltPanel = smeltPanel,
        craftPanel = craftPanel,
        hintLbl = hintLbl,
        craftCostLbl = craftCostLbl,
        craftBtn = craftBtn,
        trigMode = trigMode,
        trigProd = trigProd,
        trigMetal = trigMetal,
        trigInlay = trigInlay,
    }
end

return M
