-- 起版镶嵌：选款式/金属/爪数/单石或光环 -> 宝石落托 -> 逐个压爪固定 -> （光环）排配石 + 沿环压珠 -> 鉴定入柜或直接售出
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
local Gem = require("Gem/Gem")
local Cuts = require("Data/Cuts")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local MetalData = require("Data/MetalData")
local Judge = require("Core/Judge")
local Jewelry = require("Metal/Jewelry")
local Multi = require("Metal/Multi")
local MultiData = require("Data/MultiData")
local PaveCtl = require("Gui/PaveCtl")
local MeleeTray = require("Gui/MeleeTray")
local Bench = require("Stages/Bench")
local Facet = require("Stages/Facet")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3
local MM = Config.MM

---@type table|nil
local S = nil
---@type table|nil
local page, choosePanel, setBtn, finishRow, collectBtn, sellBtn, paveBtn, paveRow
---@type table|nil
local tray = nil
---@type table<string, table<string, table>>
local optBtns = { kind = {}, metal = {}, craft = {}, halo = {} }
---@type table|nil
local prongToggleBtn, crownAccBtn

local CRAFT_EXTRA = { plain = 0, twist = 120, filigree = 220 }
local CRAFT_MUL   = { plain = 1.0, twist = 1.10, filigree = 1.16 }
local MOUNT_WORDS = { ring = "戒", pendant = "坠", earrings = "耳饰", brooch = "胸针" }
local CRAFT_WORDS = { plain = "", twist = "扭绳", filigree = "花丝" }

local function crownStock()
    return (Store.state.accessories and Store.state.accessories.filigree_crown) or 0
end

local function metalAndCraftCost(opt)
    local m = Species.METALS[opt.metal] or Species.METALS.gold
    local c = CRAFT_EXTRA[opt.craft or "plain"] or 0
    return m.price + c
end

local BAND_TOP = 8.6 + 1.7

local function girdleFrame(planes)
    local poly = Poly.BuildPolytope(planes)
    local sumY, cnt = 0, 0
    for _, f in ipairs(poly.faces) do
        if planes[f.pid].tier == "girdle" then
            for _, v in ipairs(f.verts) do sumY = sumY + v.y; cnt = cnt + 1 end
        end
    end
    if cnt == 0 then
        for _, v in ipairs(Poly.VerticesOf(poly)) do sumY = sumY + v.y; cnt = cnt + 1 end
    end
    local gy = cnt > 0 and (sumY / cnt) or 0
    return Poly.TransformPlanes(planes, Poly.Mat4Translation(0, -gy, 0))
end

local function rebuildJewelry()
    if not S then return end
    if S.pave then
        S.pave:Destroy()
        S.pave = nil
    end
    if S.jw then
        S.gem.node.parent = S.root
        S.jw:Destroy()
        S.jw = nil
    end
    local o = S.opt
    local lay = o.halo and Multi.HaloLayout(S.planes, S.mm, o.halo == "double") or nil
    S.jw = Jewelry.Create(S.piece, {
        kind = o.kind,
        metal = o.metal,
        craft = o.craft or "plain",
        accessory = o.accessory,
        planes = S.planes,
        gemScaleMM = S.mm,
        prongs = o.prongs,
        haloOuter = lay and lay.outer or nil,
    })
    if lay then
        S.pave = Multi.CreatePave(S.jw.head, {
            kind = "halo",
            R = lay.R,
            R2 = lay.R2,
            n = lay.n,
            nInner = lay.nInner,
            double = lay.double,
            seatR = lay.seatR,
            metal = o.metal,
            posts = (o.kind == "ring") and { yBand = BAND_TOP - S.jw.head.position.y + 0.3, halfW = 1.0 } or nil,
        })
        S.paveCtl = PaveCtl.new(S.pave, { group = "setting", sparks = S.sparks, center = S.sess.rough.species, sel = tray and tray.sel })
    else
        S.paveCtl = nil
    end
    S.gem.node.parent = S.jw.seatNode
    S.gem.node.position = Vector3(0, 0, 0)
    S.gem.node.rotation = Quaternion.IDENTITY
    S.gem.node.scale = Vector3(S.mm, S.mm, S.mm)
    S.jw:SetProngs(0.0)

    local isRing = o.kind == "ring"
    S.piece.position = Vector3(0, isRing and 0.25 or -0.05, 0)
    local fy = isRing and (0.25 - (8.6 + 1.7) * MM) or -1.6
    S.bench:SetFloorY(fy)
    S.bench:SetFloorVisible(isRing)
    S.camTo = isRing and { Vector3(0, 1.5, -10.2), Vector3(0, 0.35, 0) } or { Vector3(0, 0.5, -5.6), Vector3(0, -0.1, 0) }
    S.closed = 0
end

local function refreshOptUI()
    for cat, tbl in pairs(optBtns) do
        for k, btn in pairs(tbl) do
            btn:SetStyle({ borderColor = tostring(S.opt[cat]) == tostring(k) and C.gold or C.line2 })
        end
    end
    if S.opt.accessory == "filigree_crown" and crownStock() <= 0 then
        S.opt.accessory = nil
    end
    if prongToggleBtn then
        prongToggleBtn:SetText(S.opt.prongs == 6 and "六爪" or "四爪")
        prongToggleBtn:SetStyle({ borderColor = (S.opt.prongs == 6) and C.gold or C.line2 })
    end
    if crownAccBtn then
        local n = crownStock()
        crownAccBtn:SetText(string.format("金花托(%d)", n))
        crownAccBtn:SetStyle({ borderColor = (S.opt.accessory == "filigree_crown") and C.gold or C.line2 })
    end
    local metalLabels = { silver = "925银", gold = "18K金", rose = "玫瑰金", platinum = "铂金" }
    for k, lbl in pairs(metalLabels) do
        local mb = optBtns.metal and optBtns.metal[k]
        if mb then
            mb:SetText(string.format("%s(%d)", lbl, Store.IngotCount(k)))
        end
    end
    local ingotN = Store.IngotCount(S.opt.metal)
    local craftFee = CRAFT_EXTRA[S.opt.craft or "plain"] or 0
    if ingotN >= 1 then
        setBtn:SetText(craftFee > 0 and string.format("落石(1锭+%d金)", craftFee) or "落石(耗1锭)")
    else
        setBtn:SetText(string.format("急购(%d金)", MetalData.UrgentPrice(S.opt.metal) + craftFee))
    end
    local hasDouble = Config.HasAbility(Store.state, "setting")
    local db = optBtns.halo["double"]
    if db then db:SetVisible(hasDouble) end
    local hb = optBtns.halo["true"]
    if hb then
        hb:SetText(hasDouble and "单层光环" or string.format("光环(%d)", MultiData.Total(Store.state)))
    end
end

local function finishSetting()
    if not S or S.phase == "done" then return end
    S.phase = "done"
    Audio.Play("reveal")

    local sess = S.sess
    local phenomKey = sess.rough.phenom or sess.rough.rare
    local outcome = Judge.JudgeGem({
        species = sess.rough.species,
        sat = sess.rough.sat,
        clarity = sess.rough.clarity,
        rare = sess.rough.rare,
        phenom = phenomKey,
        crackInside = sess.crackInside,
        crackSevere = sess.crackSevere,
        craftFlaw = sess.craftFlaw,
        tierErr = sess.facet.tierErr,
        polish = sess.polish or 0.96,
        carat = sess.facet.carat,
        cut = sess.cutId,
        kind = S.opt.kind,
        mount = S.opt.kind,
        metal = S.opt.metal,
        prongs = S.opt.prongs,
    })
    -- 光环：主石显大 +12%，再加配石估值（随配色与镶工浮动）
    local halo, haloEv = nil, nil
    if S.paveCtl and S.paveCtl.phase == "done" then
        haloEv = S.paveCtl:Evaluate()
        local craft = S.paveCtl:Craft()
        local mv = MultiData.MeleeValue(haloEv, craft)
        if S.pave.double then mv = mv * 1.8 end
        outcome.value = math.floor(((outcome.value or 0) * 1.12 + mv) / 10 + 0.5) * 10
        halo = {
            seats = MultiData.EncodeSeats(S.pave.seats, S.pave.n),
            n = S.pave.n,
            double = S.pave.double == true,
            word = haloEv.word,
            pairWord = haloEv.pairWord,
            craft = craft,
            craftWord = MultiData.CraftWord(craft),
            dom = haloEv.dom,
            nSpecies = haloEv.nSpecies,
            meleeValue = math.floor(mv),
        }
        outcome.halo = halo
    end
    local craftMul = CRAFT_MUL[S.opt.craft or "plain"] or 1.0
    local usedAcc = nil
    if S.opt.accessory == "filigree_crown" and crownStock() > 0 then
        usedAcc = "filigree_crown"
        Store.state.accessories.filigree_crown = Store.state.accessories.filigree_crown - 1
        if Store.state.accessories.filigree_crown <= 0 then Store.state.accessories.filigree_crown = nil end
    end
    local accMul = usedAcc and 1.18 or 1.0
    outcome.value = math.floor(((outcome.value or 0) * craftMul * accMul) / 10 + 0.5) * 10

    local finalPrice = math.floor((outcome.value or 0) * Config.SaleMultiplier(Store.state) + 0.5)
    outcome.value = finalPrice
    S.outcome = outcome
    local g = Judge.GRADES[outcome.grade] or Judge.GRADES[2]
    local sp = Species.SPECIES[sess.rough.species]
    local mountWord = MOUNT_WORDS[S.opt.kind] or "戒"
    local metalWord = S.opt.metal == "gold" and "金" or (S.opt.metal == "rose" and "玫瑰金" or (S.opt.metal == "platinum" and "铂" or "银"))
    local craftPre = usedAcc and "掐丝" or (CRAFT_WORDS[S.opt.craft or "plain"] or "")
    local phName = outcome.phenomName
    local pieceName
    if phName then
        pieceName = string.format("%s%s%s%s%s", phName, craftPre, sp.name, metalWord, mountWord)
    else
        pieceName = string.format("%s%s%s%s", craftPre, sp.name, metalWord, mountWord)
    end
    if halo then
        local pre = MultiData.HaloPrefix(haloEv, sess.rough.species)
        pieceName = (halo.double and ("双环" .. pre) or pre) .. pieceName
    end

    S.pieceRecord = {
        id = Store.NewId(),
        kind = "gem",
        species = sess.rough.species,
        cut = sess.cutId,
        sat = sess.rough.sat,
        clarity = sess.rough.clarity,
        cloud = sess.rough.cloud or 0,
        rare = sess.rough.rare,
        phenom = phenomKey,
        phenomName = phName,
        originId = sess.rough.originId,
        originName = sess.rough.originName,
        costPaid = sess.rough.costPaid,
        partner = sess.rough.partner,
        unique = outcome.unique,
        seed = sess.rough.seed,
        carat = sess.facet.carat,
        mmPerUnit = sess.facet.mmPerUnit,
        tierErr = sess.facet.tierErr,
        polish = sess.polish or 0.96,
        crackInside = sess.crackInside,
        crackSevere = sess.crackSevere,
        craftFlaw = sess.craftFlaw,
        score = outcome.q,
        grade = outcome.grade,
        price = finalPrice,
        mount = S.opt.kind,
        metal = S.opt.metal,
        craft = S.opt.craft or "plain",
        accessory = usedAcc,
        prongs = S.opt.prongs,
        halo = halo,
        name = pieceName,
    }

    Store.state.stats.cut = (Store.state.stats.cut or 0) + 1
    if halo then Store.state.stats.paved = (Store.state.stats.paved or 0) + 1 end
    if outcome.unique then Store.state.stats.unique = (Store.state.stats.unique or 0) + 1 end
    Store.MarkDirty()

    S.hintMain = string.format("%s · %s · 估价 %d金", g.name, pieceName, finalPrice)
    Task.Run("setting", function()
        Task.Sleep(0.55)
        if not S then return end
        App.Goto("reveal", { piece = S.pieceRecord, outcome = outcome })
    end)
end

local function startSetting()
    local m = Species.METALS[S.opt.metal]
    local craftFee = CRAFT_EXTRA[S.opt.craft or "plain"] or 0
    local hasIngot = Store.IngotCount(S.opt.metal) >= 1
    local urgentCost = hasIngot and 0 or MetalData.UrgentPrice(S.opt.metal)
    local payGold = craftFee + urgentCost
    if payGold > 0 and (Store.state.money or 0) < payGold then
        Kit.ShowToast(hasIngot and "工费金币不足" or "金锭与金币皆不足", true)
        return
    end
    if hasIngot then
        Store.ConsumeIngot(S.opt.metal, 1)
    else
        Kit.ShowToast("无自备锭，已市价急购", true)
    end
    if payGold > 0 then
        Economy.SpendMoney(payGold, "起版金料：" .. m.name)
    end
    Kit.RefreshChrome()
    Audio.Play("coin")

    S.phase = "drop"
    choosePanel:SetVisible(false)
    setBtn:SetVisible(false)
    S.turn.auto = 0

    local y0 = 2.4 / MM
    S.gem.node.position = Vector3(0, y0, 0)
    Task.Run("setting", function()
        Task.Tween(0.55, function(k)
            if S and S.gem then S.gem.node.position = Vector3(0, y0 * (1 - k * k), 0) end
        end)
        if not S then return end
        Audio.Play("drop")
        S.phase = "prong"
        S.hintMain = "点发光镶爪 · 逐个压扣"
    end)
end

local function refreshPave()
    if not S or not S.paveCtl then return end
    local ctl = S.paveCtl
    if tray then tray:Refresh() end
    local filled, n = S.pave:FilledCount(), S.pave.n
    local ev = ctl:Evaluate()
    if ctl.phase == "pave" then
        paveBtn:SetDisabled(filled < n)
        S.hintMain = string.format("已镶 %d / %d · %s", filled, n, ev.word)
    elseif ctl.phase == "bead" then
        S.hintMain = string.format("沿光环来回划 · 起珠压牢 %d / %d", ctl:BeadCount(), n)
    end
end

-- 转正戒头，相机推近光环
local function focusHalo()
    local t0y, t0p = S.turn.yaw, S.turn.pitch
    S.turn.vy, S.turn.vp, S.turn.auto = 0, 0, 0
    Task.Run("setting", function()
        Task.Tween(0.45, function(k)
            if not S then return end
            S.turn.yaw = t0y * (1 - k)
            S.turn.pitch = t0p + (-6 - t0p) * k
            S.turn:SetQuaternion(Quaternion(S.turn.pitch, Vector3.RIGHT) * Quaternion(S.turn.yaw, Vector3.UP))
        end)
        if not S or not S.jw then return end
        local hp = S.jw.head.worldPosition
        if S.opt.kind == "ring" then
            S.camTo = { hp + Vector3(0, 5.0, -4.7), hp }
        else
            S.camTo = { hp + Vector3(0, 0.7, -7.2), hp }
        end
    end)
end

local function enterPave()
    S.phase = "pave"
    S.paveCtl.phase = "pave"
    S.paveCtl.sel = tray.sel
    tray:SetVisible(true)
    paveRow:SetVisible(true)
    paveBtn:SetText("压珠固石")
    focusHalo()
    refreshPave()
    Kit.ShowToast("选一种配石，点石座落石 · 或一键铺满")
end

local function finishBead()
    if not S or S.phase ~= "bead" then return end
    S.paveCtl.phase = "done"
    Audio.Loop("rub", 0)
    Audio.Play("sparkle")
    paveRow:SetVisible(false)
    finishSetting()
end

local function startBead()
    if not S or not S.paveCtl or S.phase ~= "pave" then return end
    if not S.paveCtl:BeginBead() then return end
    S.phase = "bead"
    tray:SetVisible(false)
    paveBtn:SetText("压珠中…")
    paveBtn:SetDisabled(true)
    Kit.RefreshChrome()
    Audio.Play("prong")
    refreshPave()
end

local function pressNextProng()
    if S.phase ~= "prong" or S.pressing then return end
    local idx = S.closed + 1
    local p = S.jw.prongs[idx]
    if not p then return end
    S.pressing = true
    Audio.Play("prong")
    Task.Run("setting", function()
        Task.Tween(0.20, function(k) if S and p then p:SetT(k) end end)
        if not S then return end
        p:SetT(1.0)
        local wp = p:WorldTip()
        if S.sparks then S.sparks:Emit(wp, 10, { speed = 1.6, up = 0.5, life = 0.45 }) end
        S.closed = S.closed + 1
        S.pressing = false
        if S.closed >= #S.jw.prongs then
            if S.paveCtl then enterPave() else finishSetting() end
        end
    end)
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() App.Goto("workshop", {}) end,
    }

    local function makeChip(cat, val, label)
        local b = Kit.Btn {
            text = label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 34,
            fontSize = 11.5,
            paddingHorizontal = 2,
            onClick = function()
                if not S or S.phase ~= "choose" then return end
                S.opt[cat] = val
                rebuildJewelry()
                refreshOptUI()
            end,
        }
        optBtns[cat][tostring(val)] = b
        return b
    end

    prongToggleBtn = Kit.Btn {
        text = "四爪",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 34,
        fontSize = 11.5,
        paddingHorizontal = 2,
        onClick = function()
            if not S or S.phase ~= "choose" then return end
            S.opt.prongs = (S.opt.prongs == 6) and 4 or 6
            rebuildJewelry()
            refreshOptUI()
        end,
    }

    crownAccBtn = Kit.Btn {
        text = "金花托(0)",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 34,
        fontSize = 11,
        paddingHorizontal = 2,
        onClick = function()
            if not S or S.phase ~= "choose" then return end
            if crownStock() <= 0 then
                Kit.ShowToast("下矿可挖得掐丝金花托", true)
                return
            end
            S.opt.accessory = (S.opt.accessory == "filigree_crown") and nil or "filigree_crown"
            rebuildJewelry()
            refreshOptUI()
        end,
    }

    choosePanel = Kit.SkinPanel {
        skin = "card",
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 74,
        padding = 10,
        gap = 5,
        pointerEvents = "auto",
        children = {
            UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = { makeChip("kind", "ring", "戒指"), makeChip("kind", "pendant", "吊坠"), makeChip("kind", "earrings", "耳饰"), makeChip("kind", "brooch", "胸针") } },
            UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = { makeChip("metal", "silver", "925银"), makeChip("metal", "gold", "18K金"), makeChip("metal", "rose", "玫瑰金"), makeChip("metal", "platinum", "铂金") } },
            UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = { makeChip("craft", "plain", "素工"), makeChip("craft", "twist", "扭绳"), makeChip("craft", "filigree", "花丝"), prongToggleBtn } },
            UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = { makeChip("halo", false, "单石镶"), makeChip("halo", true, "光环(0)"), makeChip("halo", "double", "双光环"), crownAccBtn } },
        },
    }

    tray = MeleeTray.new({
        onPick = function(sp)
            if S and S.paveCtl then S.paveCtl.sel = sp end
        end,
        onFill = function()
            if S and S.paveCtl then S.paveCtl:FillAll(); refreshPave() end
        end,
        onClear = function()
            if S and S.paveCtl then S.paveCtl:ClearAll(); refreshPave() end
        end,
        onBuy = function()
            refreshPave()
        end,
        avail = function(sp)
            if S and S.paveCtl then return S.paveCtl:Avail(sp) end
            return MultiData.Count(Store.state, sp)
        end,
    })

    paveBtn = Kit.Btn {
        text = "压珠固石",
        variant = "primary",
        flexGrow = 1,
        onClick = startBead,
    }
    -- 配石不够又没钱补：可放弃光环，按单石出品
    local skipHaloBtn = Kit.Btn {
        text = "不镶光环",
        variant = "secondary",
        width = 104,
        onClick = function()
            if not S or S.phase ~= "pave" or not S.paveCtl then return end
            Task.Cancel("setting")
            S.pave:Destroy()
            S.pave, S.paveCtl = nil, nil
            tray:SetVisible(false)
            paveRow:SetVisible(false)
            finishSetting()
        end,
    }
    paveRow = UI.Panel {
        position = "absolute",
        left = 20,
        right = 20,
        bottom = 24,
        flexDirection = "row",
        gap = 10,
        visible = false,
        children = { skipHaloBtn, paveBtn },
    }

    setBtn = Kit.Btn {
        text = "落石入托",
        variant = "primary",
        flexGrow = 1,
        onClick = startSetting,
    }

    collectBtn = Kit.Btn {
        text = "收入展柜",
        variant = "gold",
        flexGrow = 1,
        onClick = function()
            if not S or not S.pieceRecord then return end
            Store.AddPiece(S.pieceRecord)
            Kit.ShowToast("已收入展柜")
            App.Goto("cabinet", {})
        end,
    }

    sellBtn = Kit.Btn {
        text = "售出",
        variant = "primary",
        flexGrow = 1,
        onClick = function()
            if not S or not S.pieceRecord then return end
            Economy.AddMoney(math.floor(S.pieceRecord.price), "起版直售：" .. (S.pieceRecord.name or ""))
            Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
            Store.MarkDirty()
            Store.Flush()
            Audio.Play("coin")
            Kit.RefreshChrome()
            Kit.ShowToast(string.format("售得 %d 金", math.floor(S.pieceRecord.price)))
            App.Goto("cabinet", {})
        end,
    }

    finishRow = UI.Panel {
        position = "absolute",
        left = 18,
        right = 18,
        bottom = 24,
        flexDirection = "row",
        gap = 10,
        visible = false,
        children = { collectBtn, sellBtn },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 5, 5)
            Draw.Text(vg, w * 0.5, 82, S.phase == "done" and "定型鉴宝" or "起版 · 镶嵌", 13, C.text2, "c", "m", "serif", "bold", 1)
            Draw.Hint(vg, w * 0.5, 108, S.hintMain, nil, false, 1.0)

            -- 压爪提示光圈（投影待压爪位置）
            if S.phase == "prong" and S.jw then
                for idx = S.closed + 1, #S.jw.prongs do
                    local wp = S.jw.prongs[idx]:WorldTip()
                    local sx, sy = Kit.WorldToCanvas(wp, w, h)
                    if sx and sy then
                        nvgBeginPath(vg)
                        nvgCircle(vg, sx, sy, idx == S.closed + 1 and 14 or 9)
                        nvgStrokeColor(vg, Theme.Nvg(idx == S.closed + 1 and C.gold or C.line2, idx == S.closed + 1 and 230 or 120))
                        nvgStrokeWidth(vg, idx == S.closed + 1 and 2.0 or 1.0)
                        nvgStroke(vg)
                    end
                end
                Draw.Text(vg, w * 0.5, h - 54, string.format("压爪 %d / %d", S.closed, #S.jw.prongs), 13, C.gold, "c", "m", "serif", "bold")
            end

            if (S.phase == "pave" or S.phase == "bead") and S.paveCtl then
                S.paveCtl:Draw(vg, w, h)
            end

            if S.phase == "done" and S.outcome then
                local g = Judge.GRADES[S.outcome.grade] or Judge.GRADES[2]
                Draw.Seal(vg, w - 42, 104, 34, g.seal)
            end
        end,
        onDown = function(x, y)
            if not S then return end
            S.downP = { x = x, y = y }
            S.lastP = { x = x, y = y }
            S.lastT = S.time
            S.moved = 0
            if S.phase ~= "bead" then S.turn:Start() end
        end,
        onMove = function(x, y, w, h)
            if not S or not S.downP then return end
            local dx, dy = x - S.lastP.x, y - S.lastP.y
            S.moved = S.moved + math.sqrt(dx * dx + dy * dy)
            if S.phase == "bead" and S.paveCtl then
                local hit, slip = S.paveCtl:BeadStroke(S.lastP.x, S.lastP.y, x, y, w, h, S.time - (S.lastT or S.time))
                Audio.Loop("rub", hit and 0.5 or 0)
                if slip and not S.slipWarned then
                    S.slipWarned = true
                    Kit.ShowToast("划太快会打滑 · 慢一点更稳", true)
                end
                refreshPave()
                if S.paveCtl:BeadDone() then
                    S.downP = nil
                    finishBead()
                    return
                end
            else
                S.turn:Move(dx, dy)
            end
            S.lastP = { x = x, y = y }
            S.lastT = S.time
        end,
        onUp = function(x, y, w, h)
            if not S then return end
            S.turn:End()
            Audio.Loop("rub", 0)
            if S.downP and S.moved < 12 then
                if S.phase == "prong" then
                    pressNextProng()
                elseif S.phase == "pave" and S.paveCtl then
                    if S.paveCtl:TapSeat(x, y, w, h) then refreshPave() end
                end
            end
            S.downP = nil
        end,
    }

    page = UI.Panel {
        id = "settingPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            choosePanel,
            tray.panel,
            paveRow,
            UI.Panel {
                position = "absolute",
                left = 20,
                right = 20,
                bottom = 24,
                flexDirection = "row",
                children = { setBtn },
            },
            finishRow,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    if not App.session or not App.session.facet then
        App.session = Facet.DebugSession((data and data.species) or "sapphire", (data and data.cutId) or "round")
        App.session.facet = Facet.AutoFacet(App.session)
        App.session.polish = 0.97
    end
    local sess = App.session
    local root = Gfx.scene:CreateChild("SettingStage")
    local bench = Bench.Setup(root, { cam = { 0, 1.5, -10.2 }, look = { 0, 0.35, 0 }, fov = 32, floorY = -0.8, shadowR = 1.2 })

    local rawPlanes = {}
    for _, p in ipairs(sess.facet.planes) do
        rawPlanes[#rawPlanes + 1] = { n = V(p.n[1], p.n[2], p.n[3]), d = p.d, tier = p.tier }
    end
    local planes = girdleFrame(rawPlanes)
    local mm = sess.facet.mmPerUnit
    local rough = sess.rough

    local piece = root:CreateChild("SettingPiece")
    piece.scale = Vector3(MM, MM, MM)

    local gem = Gem.new(root, {
        species = rough.species,
        sat = rough.sat,
        clarity = rough.clarity,
        seed = rough.seed,
        planes = planes,
        phenom = rough.phenom or rough.rare,
        cut = sess.cutId,
        isRough = false,
        tint = Judge.EffectiveTint(rough.species, rough.phenom or rough.rare),
    })
    gem:SetClarity(rough.clarity, rough.seed, 1.0)
    if rough.rare == "galaxy" then gem:SetGalaxy(rough.seed, 1.0) end
    if sess.crackLocal then
        gem:AddCrack(V(sess.crackLocal.n[1], sess.crackLocal.n[2], sess.crackLocal.n[3]), V(sess.crackLocal.c[1], sess.crackLocal.c[2], sess.crackLocal.c[3]), sess.crackLocal.r)
    end
    if sess.polishArr and #sess.polishArr == #planes then
        for i = 1, #planes do gem.polish[i] = sess.polishArr[i] end
        gem:UploadPlanes()
    else
        gem:SetPolishAll(sess.polish or 1.0)
    end

    -- 切好一颗主石：边角料磨出几颗同种配石（每颗主石只给一次）
    if not sess.meleeGiven then
        sess.meleeGiven = true
        local nB = MultiData.Byproduct(sess.facet.carat)
        MultiData.Add(Store.state, rough.species, nB)
        Store.MarkDirty()
        Kit.ShowToast(string.format("边角料磨出 %d 颗%s配石", nB, MultiData.SHORT[rough.species] or ""))
    end

    S = {
        root = root,
        sess = sess,
        time = 0,
        bench = bench,
        planes = planes,
        mm = mm,
        piece = piece,
        gem = gem,
        turn = Bench.Turn.new(piece, { mode = "turntable", yaw = 0, pitch = -16, auto = 0.0, minP = -95, maxP = 95 }),
        sparks = Fx.Puffs.new(root, { max = 36, size = 0.16, color = { 1.0, 0.88, 0.56 }, additive = true, opacity = 1.0, drag = 1.5 }),
        phase = "choose",
        opt = {
            kind = (data and (data.qaKind or data.kind)) or "ring",
            metal = (data and data.metal) or "gold",
            craft = (data and (data.qaCraft or data.craft)) or "plain",
            accessory = data and data.accessory or nil,
            prongs = (data and data.prongs) or 4,
            halo = (data and data.halo) or false,
        },
        closed = 0,
        hintMain = "选好款式与金料 · 拖动可看细节",
    }

    choosePanel:SetVisible(true)
    setBtn:SetVisible(true)
    finishRow:SetVisible(false)
    tray:SetVisible(false)
    paveRow:SetVisible(false)
    rebuildJewelry()
    refreshOptUI()
    if data and data.qaPhase == "pave" and S.paveCtl then
        choosePanel:SetVisible(false)
        setBtn:SetVisible(false)
        S.jw:SetProngs(1.0)
        S.closed = #S.jw.prongs
        enterPave()
        if data.fillMelee then S.paveCtl:FillAll(); refreshPave() end
    end
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.time = S.time + dt
    if S.phase ~= "bead" then S.turn:Update(dt) end
    if S.camTo and Gfx.cameraNode then
        local k = 1 - math.exp(-dt * 4)
        Gfx.cameraNode.position = Gfx.cameraNode.position:Lerp(S.camTo[1], k)
        S.camLook = (S.camLook or S.camTo[2]):Lerp(S.camTo[2], k)
        Gfx.cameraNode:LookAt(S.camLook)
    end
    S.gem:Update()
    if S.pave then S.pave:Update() end
    S.sparks:Update(dt)
end

function M.Exit()
    if S then
        if S.gem then S.gem:Destroy() end
        if S.pave then S.pave:Destroy() end
        if S.jw then S.jw:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
