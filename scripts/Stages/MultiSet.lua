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
local Judge = require("Core/Judge")
local MultiData = require("Data/MultiData")
local Multi = require("Metal/Multi")
local PaveCtl = require("Gui/PaveCtl")
local MeleeTray = require("Gui/MeleeTray")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min = math.floor, math.max, math.min

local PHASES = { "选金", "排石", "压珠" }
local PHASE_IDX = { choose = 1, pave = 2, bead = 3, done = 3 }
local METALS = { { "silver", "925银" }, { "gold", "18K金" }, { "rose", "玫瑰金" }, { "platinum", "铂金" } }

---@type table|nil
local S = nil
---@type table|nil
local page, chooseRow, startRow, startBtn, paveRow, paveBtn
---@type table|nil
local tray = nil
local metalBtns = {}

local function metalCost(metal)
    return (Species.METALS[metal] or Species.METALS.gold).price * 2
end

local function rebuildPave()
    if S.pave then S.pave:Destroy() end
    local lay = Multi.TennisLayout()
    S.pave = Multi.CreatePave(S.bracelet, {
        kind = "tennis",
        R = lay.R,
        n = lay.n,
        seatR = lay.seatR,
        metal = S.metal,
        bounces = 2,
    })
    S.ctl = PaveCtl.new(S.pave, { group = "multiset", sparks = S.sparks, sel = tray.sel })
end

local function refreshUI()
    if not S then return end
    for _, m in ipairs(METALS) do
        local b = metalBtns[m[1]]
        if b then b:SetStyle({ borderColor = (S.metal == m[1]) and C.gold or C.line2 }) end
    end
    startBtn:SetText("开始排石")
    local filled, n = S.pave:FilledCount(), S.pave.n
    local ev = S.ctl:Evaluate()
    S.ev = ev
    if S.phase == "choose" then
        S.hint = string.format("一圈 %d 节 · 每节一颗 %.1f mm 配石", n, MultiData.TENNIS.stoneMM)
        S.sub = string.format("金料 %d金 · 压珠时扣", metalCost(S.metal))
    elseif S.phase == "pave" then
        paveBtn:SetDisabled(filled < n)
        S.hint = string.format("已镶 %d / %d · %s", filled, n, ev.word)
    elseif S.phase == "bead" then
        S.hint = string.format("沿链来回划 · 起珠压牢 %d / %d", S.ctl:BeadCount(), n)
    end
    if tray then tray:Refresh() end
end

local function setPhase(ph)
    S.phase = ph
    chooseRow:SetVisible(ph == "choose")
    startRow:SetVisible(ph == "choose")
    tray:SetVisible(ph == "pave")
    paveRow:SetVisible(ph == "pave" or ph == "bead")
    if ph == "bead" then
        paveBtn:SetText("压珠中…")
        paveBtn:SetDisabled(true)
    elseif ph == "pave" then
        paveBtn:SetText(string.format("压珠固石 (金料%d)", metalCost(S.metal)))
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
    local out = MultiData.JudgeTennis(ev, craft, S.metal)
    local price = floor(out.value * Config.SaleMultiplier(Store.state) + 0.5)
    local meleeCost = 0
    for sp, c in pairs(ev.counts) do meleeCost = meleeCost + MultiData.UnitCost(sp) * c end
    local rec = {
        id = Store.NewId(),
        kind = "multi",
        product = "tennis",
        metal = S.metal,
        seats = MultiData.EncodeSeats(S.pave.seats, S.pave.n),
        n = S.pave.n,
        species = ev.dom or "diamond",
        cut = "round",
        mount = "bracelet",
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
        name = MultiData.TennisName(ev, S.metal),
    }
    local g = Judge.GRADES[out.grade] or Judge.GRADES[2]
    S.hint = string.format("%s · %s · 估价 %d金", g.name, rec.name, price)
    Store.state.stats.paved = (Store.state.stats.paved or 0) + 1
    Store.MarkDirty()
    Task.Run("multiset", function()
        Task.Sleep(0.6)
        if not S then return end
        App.Goto("reveal", { piece = rec, outcome = { grade = out.grade, value = price, q = out.q } })
    end)
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() App.Goto("workshop", {}) end,
    }

    local chips = {}
    for _, m in ipairs(METALS) do
        local key = m[1]
        local b = Kit.Btn {
            text = m[2],
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 44,
            fontSize = 12.5,
            paddingHorizontal = 4,
            onClick = function()
                if not S or S.phase ~= "choose" then return end
                S.metal = key
                rebuildPave()
                refreshUI()
            end,
        }
        metalBtns[key] = b
        chips[#chips + 1] = b
    end
    chooseRow = Kit.SkinPanel {
        skin = "card",
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 78,
        padding = 10,
        gap = 6,
        pointerEvents = "auto",
        children = {
            UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = chips },
        },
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

    paveBtn = Kit.Btn {
        text = "压珠固石",
        variant = "primary",
        flexGrow = 1,
        onClick = function()
            if not S or S.phase ~= "pave" then return end
            local cost = metalCost(S.metal)
            if (Store.state.money or 0) < cost then
                Kit.ShowToast(string.format("金料要 %d 金，钱不够", cost), true)
                return
            end
            if not S.ctl:BeginBead() then return end
            Economy.SpendMoney(cost, "微镶金料")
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
            Draw.Text(vg, w * 0.5, 84, "微镶台 · 网球手链  " .. table.concat(labels, " · "), 12.5, C.text2, "c", "m", "serif", "bold", 0.5)
            Draw.Hint(vg, w * 0.5, 108, S.hint or "", S.phase == "choose" and S.sub or nil, false, 1.0)
            if S.ctl and (S.phase == "pave" or S.phase == "bead") then
                S.ctl:Draw(vg, w, h)
            end
            -- 配色 / 估价小牌（排石时）
            if S.phase == "pave" and S.ev then
                local ev = S.ev
                local est = MultiData.JudgeTennis(ev, 0.9, S.metal).value
                local pw, ph = 168, 44
                local px, py = w - pw - 14, 128
                Draw.RoundRect(vg, px, py, pw, ph, 8, Theme.Nvg(C.panel, 225), Theme.Nvg(C.line2, 160), 1)
                Draw.TextFit(vg, px + 10, py + 14, "配色 · " .. ev.word, pw - 20, 12, C.gold, "l", "m", "serif", "bold")
                Draw.TextFit(vg, px + 10, py + 32, string.format("估价约 %d金", est), pw - 20, 11.5, C.text2, "l", "m")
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
        children = { canvas, topbar, chooseRow, startRow, tray.panel, paveRow },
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
    S = {
        root = root,
        bench = bench,
        bracelet = bracelet,
        metal = data.metal or "gold",
        phase = "choose",
        time = 0,
        sparks = Fx.Puffs.new(root, { max = 40, size = 0.07, color = { 1.0, 0.88, 0.56 }, additive = true, opacity = 1.0, drag = 1.6 }),
    }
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
    Task.Cancel("multiset")
    Audio.Loop("rub", 0)
    if S then
        if S.pave then S.pave:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
