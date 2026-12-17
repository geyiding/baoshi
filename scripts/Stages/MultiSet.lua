-- 微镶台：网球手链（一圈 36 节方杯链）——选金料 → 排配石（匀色 / 间色）→ 沿链压珠固石 → 鉴定
-- 金料钱在「压珠固石」时才扣：排石途中退出不亏钱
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
local Species = require("Data/Species")
local MetalData = require("Data/MetalData")
local Judge = require("Core/Judge")
local MultiData = require("Data/MultiData")
local Multi = require("Metal/Multi")
local PaveCtl = require("Gui/PaveCtl")
local MeleeTray = require("Gui/MeleeTray")
local OwnedPicker = require("Gui/OwnedPicker")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min = math.floor, math.max, math.min

local PHASES = { "选金", "排石", "压珠" }
local PHASE_IDX = { choose = 1, pave = 2, bead = 3, done = 3 }
local METALS = {
    { key = "gold",     short = "18K金", name = "18K纯金锭", icon = "Textures/Metal/ingot_gold.png",   col = { 246, 206, 98 } },
    { key = "silver",   short = "925银", name = "925精银锭", icon = "Textures/Metal/ingot_silver.png", col = { 232, 236, 242 } },
    { key = "rose",     short = "玫瑰金", name = "玫瑰金锭",  icon = "Textures/Metal/ingot_silver.png", col = { 238, 152, 128 }, tint = { 247, 170, 142, 255 } },
    { key = "platinum", short = "铂金",  name = "铂金锭",   icon = "Textures/Metal/ingot_silver.png", col = { 206, 214, 224 }, tint = { 218, 222, 228, 255 } },
}
local METAL_BY_KEY = {}
for _, m in ipairs(METALS) do METAL_BY_KEY[m.key] = m end

local STYLE_ICONS = {
    tennis = "Textures/Cabinet/multi_tennis.png",
    beads  = "Textures/Cabinet/multi_beads.png",
    choker = "Textures/Cabinet/multi_choker.png",
}

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, chooseRow, startRow, startBtn, paveRow, paveBtn, patternRow
---@type table|nil
local tray, trigStyle, trigMetal, trigAcc = nil, nil, nil, nil
local refreshUI

local ACC_CHIPS = {
    { key = "none",          label = "素链",   icon = "Textures/Cabinet/silk_cord.png" },
    { key = "gold_spacer",   label = "鎏金珠", icon = "Textures/Cabinet/multi_beads.png", col = { 246, 206, 98 } },
    { key = "baroque_pearl", label = "南洋珠", icon = "Textures/Cabinet/cut_oval.png",    col = { 244, 238, 224 }, tint = { 248, 240, 228, 255 } },
    { key = "meteor_clasp",  label = "星纹扣", icon = "Textures/Cabinet/gem_brooch.png",  col = { 174, 198, 236 }, tint = { 196, 214, 242, 255 } },
}
local ACC_BY_KEY = {}
for _, ac in ipairs(ACC_CHIPS) do ACC_BY_KEY[ac.key] = ac end

local function accCount(key)
    if not key or key == "none" then return 0 end
    return (Store.state.accessories and Store.state.accessories[key]) or 0
end

local function metalCost(metal, styleKey)
    return MultiData.MetalValue(metal, styleKey)
end

local function rebuildPave()
    if S.pave then S.pave:Destroy() end
    local lay = Multi.StyleLayout(S.style)
    S.pave = Multi.CreatePave(S.bracelet, {
        kind = lay.kind,
        R = lay.R,
        ovalZ = lay.ovalZ,
        n = lay.n,
        seatR = lay.seatR,
        metal = S.metal,
        accessory = S.accessory,
        bounces = 2,
    })
    S.ctl = PaveCtl.new(S.pave, { group = "multiset", sparks = S.sparks, sel = tray.sel })
end

local function pickSecondaryGem(primary)
    local best, bestN = primary, 0
    for _, sp in ipairs(MultiData.ORDER) do
        if sp ~= primary then
            local c = MultiData.Count(Store.state, sp)
            if c > bestN then
                best, bestN = sp, c
            end
        end
    end
    return best
end

local function applyPattern(mode)
    if not S or not S.ctl or S.phase ~= "pave" then return end
    local primary = S.ctl.sel or "diamond"
    local secondary = pickSecondaryGem(primary)
    local n = S.pave.n
    S.ctl:ClearAll()
    for i = 1, n do
        local sp
        if mode == "alt" then
            sp = (i % 2 == 1) and primary or secondary
        else
            local d = math.min(i - 1, n - i + 1)
            sp = (d < math.floor(n / 4)) and primary or secondary
        end
        if S.ctl:Avail(sp) <= 0 then sp = S.ctl:Avail(primary) > 0 and primary or secondary end
        if S.ctl:Avail(sp) > 0 then S.pave:Set(i, sp) end
    end
    Audio.Play("drop", 0.65)
    refreshUI()
end

refreshUI = function()
    if not S then return end
    local stDef = MultiData.StyleDef(S.style)
    if S.accessory then
        local adef = MultiData.AccessoryDef(S.accessory)
        if not adef or not adef.styles[S.style] or accCount(S.accessory) <= 0 then
            S.accessory = nil
        end
    end
    local ownIng = Store.IngotCount(S.metal)
    local md = METAL_BY_KEY[S.metal] or METALS[1]
    if trigStyle then
        trigStyle:SetValue(stDef.name or "网球手链")
        trigStyle:SetVisible(not S.lockProduct)
    end
    if trigMetal then
        trigMetal:SetValue(md.short, { dotCol = md.col, warn = (ownIng <= 0) })
    end
    if trigAcc then
        local ac = ACC_BY_KEY[S.accessory or "none"] or ACC_CHIPS[1]
        trigAcc:SetValue(ac.label, { dotCol = ac.col or false })
    end
    startBtn:SetText("开始排石")
    local filled, n = S.pave:FilledCount(), S.pave.n
    local ev = S.ctl:Evaluate()
    S.ev = ev
    local needIng = (stDef and stDef.ingots) or 1
    local missingIng = max(0, needIng - ownIng)
    local urgentPay = missingIng * MetalData.UrgentPrice(S.metal)
    if S.phase == "choose" then
        local accDef = MultiData.AccessoryDef(S.accessory)
        local accNote = accDef and (" · 已搭" .. accDef.short) or ""
        S.hint = string.format("%s · %d 节 · %.1f mm%s", stDef.name, n, stDef.stoneMM, accNote)
        S.sub = ownIng >= needIng
            and string.format("耗%d锭 · 现有%d锭", needIng, ownIng)
            or string.format("耗%d锭(缺%d) · 急购%s金", needIng, missingIng, Kit.FmtMoney(urgentPay))
    elseif S.phase == "pave" then
        paveBtn:SetDisabled(filled < n)
        if missingIng == 0 then
            paveBtn:SetText(string.format("压珠(耗%d锭)", needIng))
        elseif ownIng > 0 then
            paveBtn:SetText(string.format("压珠(%d锭+%s)", ownIng, Kit.FmtMoney(urgentPay)))
        else
            paveBtn:SetText("急购" .. Kit.FmtMoney(urgentPay, "金"))
        end
        S.hint = string.format("已镶 %d / %d · %s", filled, n, ev.word)
    elseif S.phase == "bead" then
        S.hint = string.format("沿环来回划 · 起珠压牢 %d / %d", S.ctl:BeadCount(), n)
    end
    if tray then tray:Refresh() end
end

local function setPhase(ph)
    S.phase = ph
    chooseRow:SetVisible(ph == "choose")
    startRow:SetVisible(ph == "choose")
    tray:SetVisible(ph == "pave")
    if patternRow then patternRow:SetVisible(ph == "pave") end
    paveRow:SetVisible(ph == "pave" or ph == "bead")
    if ph == "bead" then
        paveBtn:SetText("压珠中…")
        paveBtn:SetDisabled(true)
    elseif ph == "pave" then
        refreshUI()
    end
    refreshUI()
end

local function startPave()
    if not S or S.phase ~= "choose" then return end
    S.ctl.phase = "pave"
    setPhase("pave")
    if MultiData.Total(Store.state) < S.pave.n then
        Kit.ShowToast(string.format("配石不够一圈（%d 颗）· 点「补一包」", S.pave.n), true)
    end
end

local function finishPiece()
    if not S or S.phase == "done" then return end
    S.phase = "done"
    S.ctl.phase = "done"
    Audio.Loop("rub", 0)
    Audio.Play("sparkle")
    paveRow:SetVisible(false)

    local ev = S.ctl:Evaluate()
    local craft = S.ctl:Craft()
    local out = MultiData.JudgeTennis(ev, craft, S.metal, S.style, S.accessory)
    local price = floor(out.value * Config.SaleMultiplier(Store.state) + 0.5)
    local meleeCost = 0
    for sp, c in pairs(ev.counts) do meleeCost = meleeCost + MultiData.UnitCost(sp) * c end
    local usedAcc = S.accessory
    if usedAcc and Store.state.accessories and (Store.state.accessories[usedAcc] or 0) > 0 then
        Store.state.accessories[usedAcc] = Store.state.accessories[usedAcc] - 1
        if Store.state.accessories[usedAcc] <= 0 then Store.state.accessories[usedAcc] = nil end
    else
        usedAcc = nil
    end
    local rec = {
        id = Store.NewId(),
        kind = "multi",
        product = S.style or "tennis",
        metal = S.metal,
        accessory = usedAcc,
        seats = MultiData.EncodeSeats(S.pave.seats, S.pave.n),
        n = S.pave.n,
        species = ev.dom or "diamond",
        cut = "round",
        mount = (S.style == "choker") and "pendant" or "bracelet",
        sat = 1.0,
        carat = S.pave.n * 0.05,
        harmony = ev.harmony,
        word = ev.word,
        nSpecies = ev.nSpecies,
        craft = craft,
        craftWord = MultiData.CraftWord(craft),
        costPaid = (S.paid or 0) + meleeCost,
        score = out.q,
        grade = out.grade,
        price = price,
        name = MultiData.TennisName(ev, S.metal, S.style, usedAcc),
    }
    local g = Judge.GRADES[out.grade] or Judge.GRADES[2]
    S.hint = string.format("%s · %s · 估价 %s金", g.name, rec.name, Kit.FmtMoney(price))
    Store.state.stats.paved = (Store.state.stats.paved or 0) + 1
    Store.MarkDirty()
    Task.Run("multiset", function()
        Task.Sleep(0.6)
        if not S then return end
        App.Goto("reveal", { piece = rec, outcome = { grade = out.grade, value = price, q = out.q } })
    end)
end

local function openStylePicker()
    if not S or S.phase ~= "choose" or S.lockProduct then return end
    local items = {}
    for _, sk in ipairs(MultiData.STYLE_ORDER) do
        local sd = MultiData.StyleDef(sk)
        items[#items + 1] = {
            key = sk,
            label = sd.name,
            sub = string.format("%d节 · 耗%d锭", sd.n, sd.ingots or 1),
            icon = STYLE_ICONS[sk] or STYLE_ICONS.tennis,
            active = true,
        }
    end
    OwnedPicker.Open({
        title = "选择款式",
        items = items,
        selectedKey = S.style,
        confirmText = "选用款式",
        onSelect = function(it)
            S.style = it.key
            S.accessory = nil
            rebuildPave()
            refreshUI()
        end,
    })
end

local function openMetalPicker()
    if not S or S.phase ~= "choose" then return end
    local stDef = MultiData.StyleDef(S.style)
    local needIng = (stDef and stDef.ingots) or 1
    local items = {}
    for _, m in ipairs(METALS) do
        local cnt = Store.IngotCount(m.key)
        if cnt > 0 then
            items[#items + 1] = {
                key = m.key,
                label = m.name,
                sub = string.format("现有 %d 锭 · 本次耗 %d 锭", cnt, needIng),
                icon = m.icon,
                tint = m.tint and nvgRGBA(m.tint[1], m.tint[2], m.tint[3], m.tint[4]) or nil,
                active = (cnt >= needIng),
                dotCol = (cnt < needIng) and { 212, 134, 62 } or nil,
            }
        end
    end
    OwnedPicker.Open({
        title = "选择金料",
        items = items,
        selectedKey = S.metal,
        emptyText = "暂无金银锭",
        confirmText = "选用金料",
        footerAction = {
            text = "去买金料",
            onClick = function() App.Goto("market_hub", { view = "metal_shop" }) end,
        },
        onSelect = function(it)
            S.metal = it.key
            rebuildPave()
            refreshUI()
        end,
    })
end

local function openAccPicker()
    if not S or S.phase ~= "choose" then return end
    local items = {}
    for _, ac in ipairs(ACC_CHIPS) do
        if ac.key == "none" then
            items[#items + 1] = {
                key = "none",
                label = "素链",
                sub = "不加高定辅料",
                icon = ac.icon,
            }
        else
            local cnt = accCount(ac.key)
            local adef = MultiData.AccessoryDef(ac.key)
            local compat = adef and adef.styles and adef.styles[S.style]
            if compat and cnt > 0 then
                items[#items + 1] = {
                    key = ac.key,
                    label = adef and adef.name or ac.label,
                    sub = string.format("现有 %d 件 · 估值加成", cnt),
                    icon = ac.icon,
                    tint = ac.tint and nvgRGBA(ac.tint[1], ac.tint[2], ac.tint[3], ac.tint[4]) or nil,
                    active = true,
                }
            end
        end
    end
    OwnedPicker.Open({
        title = "选择辅料",
        items = items,
        selectedKey = S.accessory or "none",
        emptyText = "下矿可得高定辅料",
        confirmText = "选用辅料",
        onSelect = function(it)
            S.accessory = (it.key ~= "none") and it.key or nil
            rebuildPave()
            refreshUI()
        end,
    })
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function()
            if S and S.returnStage then
                App.Goto(S.returnStage, S.returnTab and { tab = S.returnTab } or {})
            else
                App.Goto("workshop", {})
            end
        end,
    }

    trigStyle = OwnedPicker.MakeTrigger({
        id = "msTrigStyle",
        label = "款式",
        value = "网球手链",
        flexGrow = 1.05,
        flexBasis = 0,
        height = 54,
        onClick = openStylePicker,
    })
    trigMetal = OwnedPicker.MakeTrigger({
        id = "msTrigMetal",
        label = "金料",
        value = "18K金",
        dotCol = { 246, 206, 98 },
        flexGrow = 1,
        flexBasis = 0,
        height = 54,
        onClick = openMetalPicker,
    })
    trigAcc = OwnedPicker.MakeTrigger({
        id = "msTrigAcc",
        label = "辅料",
        value = "素链",
        flexGrow = 0.95,
        flexBasis = 0,
        height = 54,
        onClick = openAccPicker,
    })

    chooseRow = UI.Panel {
        id = "multiChooseRow",
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 82,
        height = 54,
        flexDirection = "row",
        gap = 8,
        pointerEvents = "auto",
        children = { trigStyle, trigMetal, trigAcc },
    }
    startBtn = Kit.Btn {
        text = "开始排石",
        variant = "primary",
        flexGrow = 1,
        onClick = startPave,
    }
    startRow = UI.Panel {
        position = "absolute", left = 20, right = 20, bottom = 24,
        flexDirection = "row", children = { startBtn },
    }

    tray = MeleeTray.new({
        onPick = function(sp) if S and S.ctl then S.ctl.sel = sp end end,
        onFill = function() if S and S.ctl then S.ctl:FillAll(); refreshUI() end end,
        onClear = function() if S and S.ctl then S.ctl:ClearAll(); refreshUI() end end,
        onBuy = function() refreshUI() end,
        avail = function(sp)
            if S and S.ctl then return S.ctl:Avail(sp) end
            return MultiData.Count(Store.state, sp)
        end,
    })

    patternRow = UI.Panel {
        position = "absolute",
        left = 14,
        bottom = 228,
        width = 166,
        flexDirection = "row",
        gap = 6,
        visible = false,
        pointerEvents = "box-none",
        children = {
            Kit.Btn {
                text = "间色排",
                variant = "secondary",
                flexGrow = 1,
                flexBasis = 0,
                height = 30,
                fontSize = 11.5,
                paddingHorizontal = 4,
                onClick = function() applyPattern("alt") end,
            },
            Kit.Btn {
                text = "对称排",
                variant = "secondary",
                flexGrow = 1,
                flexBasis = 0,
                height = 30,
                fontSize = 11.5,
                paddingHorizontal = 4,
                onClick = function() applyPattern("sym") end,
            },
        },
    }

    paveBtn = Kit.Btn {
        text = "压珠固石",
        variant = "primary",
        flexGrow = 1,
        onClick = function()
            if not S or S.phase ~= "pave" then return end
            local ownIng = Store.IngotCount(S.metal)
            local needIng = (MultiData.StyleDef(S.style).ingots or 1)
            local missingIng = max(0, needIng - ownIng)
            local cost = missingIng * MetalData.UrgentPrice(S.metal)
            if cost > 0 and (Store.state.money or 0) < cost then
                Kit.ShowToast(string.format("缺%d锭需 %s 金急购", missingIng, Kit.FmtMoney(cost)), true)
                return
            end
            if not S.ctl:BeginBead() then return end
            if ownIng > 0 then
                Store.ConsumeIngot(S.metal, min(ownIng, needIng))
            end
            if cost > 0 then
                Economy.SpendMoney(cost, "微镶急购金锭")
                Kit.ShowToast("缺锭已市价急购", true)
            end
            S.paid = cost
            Audio.Play("coin")
            Audio.Play("prong")
            Kit.RefreshChrome()
            setPhase("bead")
        end,
    }
    paveRow = UI.Panel {
        position = "absolute", left = 20, right = 20, bottom = 24,
        flexDirection = "row", visible = false, children = { paveBtn },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, #PHASES, PHASE_IDX[S.phase] or 1)
            local labels = {}
            for i, p in ipairs(PHASES) do labels[i] = (i == (PHASE_IDX[S.phase] or 1)) and ("「" .. p .. "」") or p end
            Draw.Text(vg, w * 0.5, 84, string.format("微镶台 · %s  %s", MultiData.StyleDef(S.style).name, table.concat(labels, " · ")), 12.5, C.text2, "c", "m", "serif", "bold", 0.5)
            Draw.Hint(vg, w * 0.5, 108, S.hint or "", S.phase == "choose" and S.sub or nil, false, 1.0)
            if S.ctl and (S.phase == "pave" or S.phase == "bead") then
                S.ctl:Draw(vg, w, h)
            end
            -- 配色 / 估价小牌（排石时）
            if S.phase == "pave" and S.ev then
                local ev = S.ev
                local est = MultiData.JudgeTennis(ev, 0.9, S.metal, S.style, S.accessory).value
                local pw, ph = 168, 44
                local px, py = w - pw - 14, 128
                Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", px, py, pw, ph, { dstX = 10, dstY = 10, srcX = 24, srcY = 24 }, 0.96)
                Draw.TextFit(vg, px + 10, py + 14, "配色 · " .. ev.word, pw - 20, 12, C.gold, "l", "m", "serif", "bold")
                Draw.TextFit(vg, px + 10, py + 32, "估价约 " .. Kit.FmtMoney(est, "金"), pw - 20, 11.5, C.text2, "l", "m")
            end
        end,
        onDown = function(x, y)
            if not S then return end
            S.downP = { x = x, y = y }
            S.lastP = { x = x, y = y }
            S.lastT = S.time
            S.moved = 0
        end,
        onMove = function(x, y, w, h)
            if not S or not S.downP then return end
            local dx, dy = x - S.lastP.x, y - S.lastP.y
            S.moved = S.moved + math.sqrt(dx * dx + dy * dy)
            if S.phase == "bead" then
                local hit, slip = S.ctl:BeadStroke(S.lastP.x, S.lastP.y, x, y, w, h, S.time - (S.lastT or S.time))
                Audio.Loop("rub", hit and 0.5 or 0)
                if slip and not S.slipWarned then
                    S.slipWarned = true
                    Kit.ShowToast("划太快会打滑 · 慢一点更稳", true)
                end
                refreshUI()
                if S.ctl:BeadDone() then
                    S.downP = nil
                    finishPiece()
                    return
                end
            end
            S.lastP = { x = x, y = y }
            S.lastT = S.time
        end,
        onUp = function(x, y, w, h)
            if not S then return end
            Audio.Loop("rub", 0)
            if S.downP and S.moved < 12 and S.phase == "pave" then
                if S.ctl:TapSeat(x, y, w, h) then refreshUI() end
            end
            S.downP = nil
        end,
    }

    page = UI.Panel {
        id = "multisetPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = { canvas, topbar, chooseRow, startRow, tray.panel, patternRow, paveRow },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local root = Gfx.scene:CreateChild("MultiSetStage")
    local bench = Bench.Setup(root, {
        bg = { 0.030, 0.026, 0.024 },
        cam = { 0, 13.4, -5.9 },
        look = { 0, 0, -0.70 },
        fov = 36,
        fogStart = 20.0,
        fogEnd = 34.0,
        floor = "leather",
        floorY = -0.16,
        shadowR = 2.2,
        keyPos = { -3.0, 8.0, -4.0 },
    })
    local bracelet = root:CreateChild("Bracelet")
    bracelet.scale = Vector3(Config.MM, Config.MM, Config.MM)
    local initStyle = data.qaStyle or data.style or "tennis"
    local needIng = (MultiData.StyleDef(initStyle).ingots or 1)
    local initMetal = data.metal or Store.BestOwnedMetal(needIng) or Store.FirstOwnedMetal() or "gold"
    S = {
        root = root,
        bench = bench,
        bracelet = bracelet,
        style = initStyle,
        metal = initMetal,
        accessory = data.qaAcc or data.accessory,
        lockProduct = (data.lockProduct == true),
        returnStage = data.returnStage,
        returnTab = data.returnTab,
        phase = "choose",
        time = 0,
        sparks = Fx.Puffs.new(root, { max = 40, size = 0.07, color = { 1.0, 0.88, 0.56 }, additive = true, opacity = 1.0, drag = 1.6 }),
    }
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText(S.returnStage == "crafthub" and "精工台" or "工坊")
    end
    if tray.sel == nil then tray.sel = "diamond" end
    rebuildPave()
    setPhase("choose")
    if data.qaPhase == "pave" or data.qaPhase == "bead" then
        S.ctl.phase = "pave"
        setPhase("pave")
        if data.fillMelee then S.ctl:FillAll(); refreshUI() end
    end
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.time = S.time + dt
    if S.pave then S.pave:Update() end
    S.sparks:Update(dt)
end

function M.Exit()
    OwnedPicker.Close()
    Task.Cancel("multiset")
    Audio.Loop("rub", 0)
    if S then
        if S.pave then S.pave:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M._GetQa()
    return {
        S = S,
        chooseRow = chooseRow,
        startBtn = startBtn,
        trigStyle = trigStyle,
        trigMetal = trigMetal,
        trigAcc = trigAcc,
    }
end

return M
