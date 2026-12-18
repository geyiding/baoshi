-- 共享玉蛋面镶戒模块：展柜与精工台共用（统一金料选择弹窗 + 镶工定价）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Config = require("Config")
local Audio = require("Core/Audio")
local Species = require("Data/Species")
local MetalData = require("Data/MetalData")
local JadeData = require("Data/JadeData")
local Judge = require("Core/Judge")
local OwnedPicker = require("Gui/OwnedPicker")
local App = require("App")

local M = {}
local C = Theme.C

local floor = math.floor

local MOUNT_METALS = {
    { key = "gold",     short = "18K金", icon = "Textures/Metal/ingot_gold.png",   col = { 246, 206, 98, 255 } },
    { key = "silver",   short = "925银", icon = "Textures/Metal/ingot_silver.png", col = { 232, 236, 242, 255 } },
    { key = "rose",     short = "玫瑰金", icon = "Textures/Metal/ingot_silver.png", col = { 238, 152, 128, 255 }, tint = { 247, 170, 142, 255 } },
    { key = "platinum", short = "铂金",  icon = "Textures/Metal/ingot_silver.png", col = { 206, 214, 224, 255 }, tint = { 218, 222, 228, 255 } },
}

local METAL_BY_KEY = {}
for _, md in ipairs(MOUNT_METALS) do
    METAL_BY_KEY[md.key] = md
end

local mountMask, mountTitleLbl, metalTrig, payCashBtn, payIngotBtn, mountCostLbl, mountDiffLbl, mountConfirmBtn
local S = {
    piece = nil,
    metal = "gold",
    useIngot = false,
    onDone = nil,
}

local function refreshUI()
    if not mountMask then return end
    local m = S.metal or "gold"
    local md = METAL_BY_KEY[m] or MOUNT_METALS[1]
    local mDef = Species.METALS[m] or Species.METALS.gold
    local ownIngots = Store.IngotCount(m)
    if S.useIngot and ownIngots < 1 then
        local alt = Store.FirstOwnedMetal(m)
        if alt then
            m = alt
            S.metal = alt
            md = METAL_BY_KEY[alt] or md
            mDef = Species.METALS[alt] or mDef
            ownIngots = Store.IngotCount(alt)
        end
    end

    if metalTrig then
        if S.useIngot and ownIngots < 1 then
            metalTrig:SetValue("无金锭", { dotCol = { 212, 92, 82 }, warn = true })
        elseif S.useIngot then
            metalTrig:SetValue(string.format("%s(%d)", md.short, ownIngots), { dotCol = md.col, warn = false })
        else
            metalTrig:SetValue(md.short, { dotCol = md.col, warn = false })
        end
    end

    if payCashBtn then payCashBtn:SetActive(not S.useIngot, "gold") end
    if payIngotBtn then
        local anyIng = Store.FirstOwnedMetal() ~= nil
        payIngotBtn:SetDisabled(not anyIng)
        payIngotBtn:SetActive(S.useIngot == true, "jade")
    end

    local mountPrice = floor(mDef.price or 2200)
    local setFee = 350
    local totalCost = mountPrice + setFee
    if mountCostLbl then
        mountCostLbl:SetText(string.format("空托 %s + 镶工 %d = %s元", Kit.FmtMoney(mountPrice), setFee, Kit.FmtMoney(totalCost)))
    end

    local money = floor(Store.state.money or 0)
    local canConfirm = false
    if S.useIngot then
        local melt = floor((MetalData.IngotDef(m) and MetalData.IngotDef(m).sellPrice) or 0)
        local diff = melt - totalCost
        canConfirm = (ownIngots >= 1) and (diff >= 0 or money >= -diff)
        if mountDiffLbl then
            mountDiffLbl:SetStyle({ fontColor = canConfirm and C.jade or C.warn })
            if ownIngots < 1 then
                mountDiffLbl:SetText("暂无可用金锭，可切资金购托")
            elseif diff >= 0 then
                mountDiffLbl:SetText(string.format("耗1%s锭 · 余料返 +%s元", md.short, Kit.FmtMoney(diff)))
            else
                mountDiffLbl:SetText(string.format("耗1%s锭 · 补差 -%s元", md.short, Kit.FmtMoney(-diff)))
            end
        end
    else
        canConfirm = (money >= totalCost)
        if mountDiffLbl then
            mountDiffLbl:SetStyle({ fontColor = canConfirm and C.jade or C.warn })
            mountDiffLbl:SetText(canConfirm and string.format("余额 %s 元", Kit.FmtMoney(money)) or string.format("余额不足（需 %s 元）", Kit.FmtMoney(totalCost)))
        end
    end

    if mountConfirmBtn then
        mountConfirmBtn:SetDisabled(not canConfirm)
    end
end

local function openMetalPicker()
    local items = {}
    for _, md in ipairs(MOUNT_METALS) do
        local cnt = Store.IngotCount(md.key)
        local mDef = Species.METALS[md.key] or Species.METALS.gold
        if (not S.useIngot) or cnt > 0 then
            local subTxt = S.useIngot
                and string.format("现有 %d 锭 · 折 %s元", cnt, Kit.FmtMoney((MetalData.IngotDef(md.key) and MetalData.IngotDef(md.key).sellPrice) or 0))
                or string.format("空托+镶工 %s元", Kit.FmtMoney(floor(mDef.price or 2200) + 350))
            items[#items + 1] = {
                key = md.key,
                label = (MetalData.IngotDef(md.key) and MetalData.IngotDef(md.key).name) or md.short,
                sub = subTxt,
                icon = md.icon,
                tint = md.tint and nvgRGBA(md.tint[1], md.tint[2], md.tint[3], md.tint[4]) or nil,
                active = (cnt > 0),
            }
        end
    end
    OwnedPicker.Open({
        title = "选择金料",
        items = items,
        selectedKey = S.metal,
        emptyText = "暂无可用金锭",
        confirmText = "选用金料",
        footerAction = {
            text = "去买金料",
            onClick = function()
                M.Close()
                App.Goto("market_hub", { view = "metal_shop" })
            end,
        },
        onSelect = function(it)
            S.metal = it.key
            refreshUI()
        end,
    })
end

function M.SetOpt(metalId, useIngot)
    if metalId ~= nil then S.metal = metalId end
    if useIngot ~= nil then S.useIngot = (useIngot == true) end
    refreshUI()
end

function M.Confirm()
    local p = S.piece
    if not p or p.master or p.kind ~= "jade" or p.product ~= "cabochon" or p.metal then return end
    local m = S.metal or "gold"
    local mDef = Species.METALS[m] or Species.METALS.gold
    local totalCost = floor(mDef.price or 2200) + 350
    if S.useIngot then
        if Store.IngotCount(m) < 1 then
            Kit.ShowToast("自备金属锭不足", true)
            refreshUI()
            return
        end
        local melt = floor((MetalData.IngotDef(m) and MetalData.IngotDef(m).sellPrice) or 0)
        local diff = melt - totalCost
        if diff < 0 and (Store.state.money or 0) < -diff then
            Kit.ShowToast("资金不足以补差价", true)
            refreshUI()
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
            Kit.ShowToast("资金不足，无法购买空托", true)
            refreshUI()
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
    M.Close()
    Kit.ShowToast("镶嵌完成：" .. (p.name or ""))
    if S.onDone then S.onDone(p) end
end

function M.EnsureBuilt()
    if mountMask then return mountMask end

    mountTitleLbl = UI.Label {
        text = "蛋面包镶",
        height = 26,
        fontSize = 17,
        fontFamily = "serif",
        fontWeight = "normal",
        fontColor = C.gold,
        alignSelf = "center",
        whiteSpace = "nowrap",
    }
    metalTrig = OwnedPicker.MakeTrigger({
        label = "金料",
        value = "18K金",
        width = "100%",
        height = 50,
        onClick = openMetalPicker,
    })
    payCashBtn = Kit.Btn {
        text = "资金购托",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 38,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = function() M.SetOpt(nil, false) end,
    }
    payIngotBtn = Kit.Btn {
        text = "耗1锭",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 38,
        paddingHorizontal = 4,
        fontSize = 12,
        onClick = function()
            local first = Store.FirstOwnedMetal(S.metal)
            if first then S.metal = first end
            M.SetOpt(nil, true)
        end,
    }
    mountCostLbl = UI.Label {
        text = "",
        width = "100%",
        height = 20,
        fontSize = 12.5,
        fontColor = C.paper,
        whiteSpace = "nowrap",
    }
    mountDiffLbl = UI.Label {
        text = "",
        width = "100%",
        height = 20,
        fontSize = 12,
        fontColor = C.jade,
        whiteSpace = "nowrap",
    }
    mountConfirmBtn = Kit.Btn {
        text = "确认镶嵌",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        paddingHorizontal = 6,
        fontSize = 13,
        onClick = M.Confirm,
    }
    local mountCancelBtn = Kit.Btn {
        text = "取消",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        paddingHorizontal = 6,
        fontSize = 13,
        onClick = M.Close,
    }

    mountMask = UI.Panel {
        id = "cabMountMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 122 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 85,
        pointerEvents = "auto",
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%",
                maxWidth = 396,
                padding = 18,
                gap = 10,
                children = {
                    mountTitleLbl,
                    metalTrig,
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { payCashBtn, payIngotBtn } },
                    mountCostLbl,
                    mountDiffLbl,
                    UI.Panel { width = "100%", flexDirection = "row", gap = 8, marginTop = 2, children = { mountCancelBtn, mountConfirmBtn } },
                },
            },
        },
    }
    return mountMask
end

function M.Open(piece, opts)
    if not piece or piece.master or piece.kind ~= "jade" or piece.product ~= "cabochon" or piece.metal then
        return
    end
    M.EnsureBuilt()
    opts = opts or {}
    S.piece = piece
    S.onDone = opts.onDone
    local owned = Store.FirstOwnedMetal("gold")
    S.useIngot = (owned ~= nil)
    S.metal = owned or "gold"
    if mountTitleLbl then
        mountTitleLbl:SetText("蛋面包镶")
    end
    refreshUI()
    mountMask:SetVisible(true)
end

function M.Close()
    OwnedPicker.Close()
    if mountMask then mountMask:SetVisible(false) end
end

function M.GetMask()
    return mountMask
end

return M
