-- 起版镶嵌：选款式/金属/爪数 -> 宝石落托 -> 逐个压爪固定 -> 鉴定入柜或直接售出
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Audio = require("Core/Audio")
local Task = require("Core/Task")
local Gfx = require("Core/Gfx")
local Fx = require("Core/Fx")
local Gem = require("Gem/Gem")
local Cuts = require("Data/Cuts")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local Judge = require("Core/Judge")
local Jewelry = require("Metal/Jewelry")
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
local page, choosePanel, setBtn, finishRow, collectBtn, sellBtn
---@type table<string, table<string, table>>
local optBtns = { kind = {}, metal = {}, prongs = {} }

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
    if S.jw then
        S.gem.node.parent = S.root
        S.jw:Destroy()
        S.jw = nil
    end
    local o = S.opt
    S.jw = Jewelry.Create(S.piece, {
        kind = o.kind,
        metal = o.metal,
        planes = S.planes,
        gemScaleMM = S.mm,
        prongs = o.prongs,
    })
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
    local m = Species.METALS[S.opt.metal]
    setBtn:SetText(string.format("落石入托 (%d金)", m.price))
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
    local finalPrice = math.floor((outcome.value or 0) * Config.SaleMultiplier(Store.state) + 0.5)
    outcome.value = finalPrice
    S.outcome = outcome
    local g = Judge.GRADES[outcome.grade] or Judge.GRADES[2]
    local sp = Species.SPECIES[sess.rough.species]
    local mountWord = S.opt.kind == "ring" and "戒" or "坠"
    local metalWord = S.opt.metal == "gold" and "金" or (S.opt.metal == "rose" and "玫瑰金" or (S.opt.metal == "platinum" and "铂" or "银"))
    local phName = outcome.phenomName
    local pieceName
    if phName then
        pieceName = string.format("%s%s%s%s", phName, sp.name, metalWord, mountWord)
    else
        pieceName = string.format("%s%s%s", sp.name, metalWord, mountWord)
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
        prongs = S.opt.prongs,
        name = pieceName,
    }

    Store.state.stats.cut = (Store.state.stats.cut or 0) + 1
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
    if Store.state.money < m.price then
        Kit.ShowToast("金不够，换个金料", true)
        return
    end
    Store.state.money = Store.state.money - m.price
    Store.MarkDirty()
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
            finishSetting()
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
            height = 38,
            fontSize = 12.5,
            paddingHorizontal = 4,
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

    choosePanel = Kit.SkinPanel {
        skin = "card",
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 78,
        padding = 12,
        gap = 6,
        pointerEvents = "auto",
        children = {
            UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { makeChip("kind", "ring", "戒指"), makeChip("kind", "pendant", "吊坠"), makeChip("prongs", 4, "四爪"), makeChip("prongs", 6, "六爪") } },
            UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { makeChip("metal", "silver", "925银"), makeChip("metal", "gold", "18K金"), makeChip("metal", "rose", "玫瑰金"), makeChip("metal", "platinum", "铂金") } },
        },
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
            Store.state.money = Store.state.money + math.floor(S.pieceRecord.price)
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

            if S.phase == "done" and S.outcome then
                local g = Judge.GRADES[S.outcome.grade] or Judge.GRADES[2]
                Draw.Seal(vg, w - 42, 104, 34, g.seal)
            end
        end,
        onDown = function(x, y)
            if not S then return end
            S.downP = { x = x, y = y }
            S.lastP = { x = x, y = y }
            S.moved = 0
            S.turn:Start()
        end,
        onMove = function(x, y)
            if not S or not S.downP then return end
            local dx, dy = x - S.lastP.x, y - S.lastP.y
            S.moved = S.moved + math.sqrt(dx * dx + dy * dy)
            S.lastP = { x = x, y = y }
            S.turn:Move(dx, dy)
        end,
        onUp = function()
            if not S then return end
            S.turn:End()
            if S.downP and S.moved < 12 and S.phase == "prong" then
                pressNextProng()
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

    S = {
        root = root,
        sess = sess,
        bench = bench,
        planes = planes,
        mm = mm,
        piece = piece,
        gem = gem,
        turn = Bench.Turn.new(piece, { mode = "turntable", yaw = 0, pitch = -16, auto = 0.0, minP = -95, maxP = 95 }),
        sparks = Fx.Puffs.new(root, { max = 36, size = 0.16, color = { 1.0, 0.88, 0.56 }, additive = true, opacity = 1.0, drag = 1.5 }),
        phase = "choose",
        opt = { kind = (data and data.kind) or "ring", metal = (data and data.metal) or "gold", prongs = 4 },
        closed = 0,
        hintMain = "选好款式与金料 · 拖动可看细节",
    }

    choosePanel:SetVisible(true)
    setBtn:SetVisible(true)
    finishRow:SetVisible(false)
    rebuildJewelry()
    refreshOptUI()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.turn:Update(dt)
    if S.camTo and Gfx.cameraNode then
        local k = 1 - math.exp(-dt * 4)
        Gfx.cameraNode.position = Gfx.cameraNode.position:Lerp(S.camTo[1], k)
        S.camLook = (S.camLook or S.camTo[2]):Lerp(S.camTo[2], k)
        Gfx.cameraNode:LookAt(S.camLook)
    end
    S.gem:Update()
    S.sparks:Update(dt)
end

function M.Exit()
    if S then
        if S.gem then S.gem:Destroy() end
        if S.jw then S.jw:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
