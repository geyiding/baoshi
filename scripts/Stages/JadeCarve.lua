-- 翡翠雕件：构思（题材 × 摆位找俏色）→ 开坯（锯出外形）→ 雕刻（粗雕留余量 / 精雕到位）→ 抛光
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
local JadeData = require("Data/JadeData")
local CarveData = require("Data/CarveData")
local CarveMesh = require("Jade/CarveMesh")
local Judge = require("Core/Judge")
local Poly = require("Gem/Poly")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, abs, sqrt, sin, cos, PI =
    math.min, math.max, math.floor, math.abs, math.sqrt, math.sin, math.cos, math.pi

local ROUGH_OUT_DUR = 1.6
local FINISH_AT = 0.60
local PHASES = { "构思", "开坯", "雕刻", "抛光" }
local PHASE_IDX = { design = 1, roughout = 2, carve = 3, polish = 4 }
local ROT_STEPS = { 0, 15, 30, -30, -15 }

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, designRow, designActRow, carveRow, polishRow
---@type table|nil
local rotBtn, mirrorBtn, flipBtn, roughOutBtn, roughBtn, fineBtn, heatBtn, doneBtn, revealBtn
---@type table<string, table>
local designBtns = {}

-- ---------------------------------------------------------------------------
-- 估价：玉质 × 题材 × 俏色 × 雕工
-- ---------------------------------------------------------------------------
local function judgeCarving(ev, carveQ, polish)
    local r = S.rough
    local def = CarveData.DESIGNS[S.design]
    local green = min(1.0, ev.green * 0.55 + ev.greenMax * 0.45)
    if not ev.hasWhite and ev.green <= 0.0 then green = ev.greenAll end
    local cCnt = S.crackCount or (S.cracked and 1 or 0)
    local out = Judge.JudgeJade({
        stone = r.stone or "jade",
        zhong = r.zhong,
        hue = r.hue,
        green = green,
        cotton = ev.cotton,
        dirt = ev.dirt or 0,
        moss = ev.moss or 0,
        cracked = S.cracked or (cCnt > 0),
        crackCount = cCnt,
        majorCracks = S.majorCracks or 0,
        minorCracks = S.minorCracks or 0,
        phenom = r.phenom,
        polish = polish,
        shape = 0.5 + 0.5 * carveQ,
        product = "carving",
        treat = S.sourcePiece and S.sourcePiece.treat or nil,
    })
    local mul = def.mult * CarveData.QiaoseMul(ev.q)
    out.value = floor(out.value * mul / 10 + 0.5) * 10
    out.green = green
    return out
end

local function evalDesign()
    if not S then return end
    S.ev = CarveData.Evaluate(S.design, S.place, S.greenAt, S.cottonAt)
    local j = judgeCarving(S.ev, 0.92, 0.95)
    S.estValue = floor(j.value * Config.SaleMultiplier(Store.state) + 0.5)
    S.projDirty = true
end

local function samplers()
    local key = S.flip and "flip" or "front"
    if not S.samplerCache[key] then
        local ga, ca = CarveMesh.ColorSampler(S.rough, CarveMesh.FlipMatrix(S.M, S.flip))
        S.samplerCache[key] = { ga, ca }
    end
    S.greenAt, S.cottonAt = S.samplerCache[key][1], S.samplerCache[key][2]
end

-- ---------------------------------------------------------------------------
-- 按钮状态
-- ---------------------------------------------------------------------------
local function refreshUI()
    if not S then return end
    local ph = S.phase
    designRow:SetVisible(ph == "design")
    designActRow:SetVisible(ph == "design")
    carveRow:SetVisible(ph == "carve")
    polishRow:SetVisible(ph == "polish")
    for id, b in pairs(designBtns) do
        b:SetStyle({ borderColor = (S.design == id) and C.gold or C.line2 })
    end
    mirrorBtn:SetStyle({ borderColor = S.place.mirror and C.gold or C.line2 })
    flipBtn:SetStyle({ borderColor = S.flip and C.gold or C.line2 })
    rotBtn:SetText(S.place.rot == 0 and "旋转" or string.format("%+d°", floor(S.place.rot)))
    roughBtn:SetStyle({ borderColor = S.tool == "rough" and C.gold or C.line2 })
    fineBtn:SetStyle({ borderColor = S.tool == "fine" and C.gold or C.line2 })
    heatBtn:SetStyle({ borderColor = S.heat and C.gold or C.line2 })
    if ph == "carve" then
        local st = S.stats or { progress = 0 }
        doneBtn:SetDisabled(st.progress < FINISH_AT)
    end
    if ph == "polish" then
        revealBtn:SetDisabled((S.pol or 0) < 0.5)
    end
end

-- ---------------------------------------------------------------------------
-- 拾取：屏幕 -> 雕件局部平面 / 雕面
-- ---------------------------------------------------------------------------
local function rayLocal(x, y, w, h)
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray or not S or not S.cv or not S.cv.node then return nil end
    ---@type Vector3
    local o = S.cv.node:WorldToLocal(ray.origin)
    ---@type Vector3
    local p1 = S.cv.node:WorldToLocal(ray.origin + ray.direction)
    return o, p1 - o
end

local function hitPlane(o, d, py)
    if abs(d.y) < 1e-5 then return nil end
    local t = (py - o.y) / d.y
    if t <= 0 then return nil end
    return o.x + d.x * t, o.z + d.z * t
end

local function hitSurface(x, y, w, h)
    local o, d = rayLocal(x, y, w, h)
    if not o then return nil end
    local hx, hz = hitPlane(o, d, 0.1)
    if not hx then return nil end
    for _ = 1, 2 do
        local k = S.cv:VertexAt(hx, hz)
        if not k or not S.cv.shape[k] or not S.cv.shape[k].keep then break end
        local nx, nz = hitPlane(o, d, S.cv.top[k].y)
        if not nx then break end
        hx, hz = nx, nz
    end
    return hx, hz
end

-- ---------------------------------------------------------------------------
-- 阶段切换
-- ---------------------------------------------------------------------------
local function startRoughOut()
    if not S or S.phase ~= "design" then return end
    S.phase = "roughout"
    S.phaseT = 0.0
    S.cv:SetPolish(0.0)
    Audio.Loop("saw", 0.4)
    refreshUI()
end

local function startCarve()
    S.cv:SetDesign(S.design, S.place, false)
    S.cv:SetHeat(S.heat and 1.0 or 0.0)
    S.phase = "carve"
    S.stats = S.cv:Stats()
    Audio.Loop("saw", 0)
    Audio.Play("crumble", 0.8)
    if S.dust then
        for _, L in ipairs(S.projOutline or {}) do
            for i = 1, #L, 12 do
                local pt = L[i]
                S.dust:Emit(S.cv.node:LocalToWorld(Vector3(pt.lx, 0.05, pt.lz)), 2, { speed = 0.6, up = 0.5, life = 0.6 })
            end
        end
    end
    Kit.ShowToast("开坯完成：按住雕面下刀")
    refreshUI()
end

local function startPolish()
    if not S or S.phase ~= "carve" then return end
    S.stats = S.cv:Stats()
    S.carveQ = S.stats.carveQ
    S.phase = "polish"
    S.carving = false
    Audio.Loop("grind", 0)
    S.cv:SetHeat(0.0)
    S.cv:Flush()
    S.pol = 0.0
    Audio.Play("meet")
    refreshUI()
end

local function goReveal()
    if not S or S.finishing then return end
    S.finishing = true
    Audio.Loop("rub", 0)
    revealBtn:SetDisabled(true)

    local r = S.rough
    local def = CarveData.DESIGNS[S.design]
    local pol = max(0.5, S.cv:Polish())
    local ev = CarveData.Evaluate(S.design, S.place, S.greenAt, S.cottonAt)
    local carveQ = S.carveQ or 0.6
    local outcome = judgeCarving(ev, carveQ, pol)
    if ev.q >= 0.72 and carveQ >= 0.8 and not S.cracked then
        outcome.grade = min(4, (outcome.grade or 2) + 1)
        outcome.gradeInfo = Judge.GRADES[outcome.grade]
    end
    local finalPrice = floor(outcome.value * Config.SaleMultiplier(Store.state) + 0.5)
    outcome.value = finalPrice
    local workWord = carveQ > 0.9 and "精工" or (carveQ > 0.75 and "细工" or (carveQ > 0.55 and "中工" or "粗工"))
    outcome.words = outcome.words or {}
    outcome.words.qiaose = ev.word
    outcome.words.carve = workWord
    outcome.text = string.format("%s，%s。%s", def.name, ev.word, outcome.text or "")

    local stone = r.stone or "jade"
    local prefix = stone == "jade" and JadeData.ZhongWord(r.zhong or 0.6, stone)
        or ((JadeData.STONES[stone] and JadeData.STONES[stone].prefix) or "")
    local name = prefix .. (ev.q >= 0.5 and "俏色" or "") .. def.name
    local rec = {
        id = Store.NewId(),
        kind = "jade",
        stone = stone,
        product = "carving",
        design = S.design,
        place = { ox = S.place.ox, oz = S.place.oz, rot = S.place.rot, mirror = S.place.mirror },
        flip = S.flip,
        qiaose = ev.q,
        qiaoseWord = ev.word,
        carveQ = carveQ,
        carveWord = workWord,
        hue = r.hue,
        zhong = r.zhong,
        green = outcome.green,
        cotton = ev.cotton,
        dirt = ev.dirt or 0,
        moss = ev.moss or 0,
        cracked = S.cracked,
        crackCount = S.crackCount or (S.cracked and 1 or 0),
        majorCracks = S.majorCracks or 0,
        minorCracks = S.minorCracks or 0,
        crack = r.crack,
        cracks = r.cracks,
        phenom = r.phenom,
        phenomName = outcome.phenomName,
        originId = r.originId,
        originName = r.originName,
        costPaid = r.costPaid,
        partner = r.partner,
        polish = pol,
        shape = 0.5 + 0.5 * carveQ,
        seed = r.seed,
        J = r.J,
        toRough = S.M,
        grade = outcome.grade,
        score = outcome.q,
        price = finalPrice,
        unique = outcome.unique,
        name = name,
    }
    if S.sourcePiece then
        rec.treat = S.sourcePiece.treat
        rec.bought = S.sourcePiece.bought
        rec.costPaid = S.sourcePiece.costPaid
    end
    Store.state.stats.jadeCut = (Store.state.stats.jadeCut or 0) + 1
    Store.state.stats.carved = (Store.state.stats.carved or 0) + 1
    if outcome.unique then Store.state.stats.unique = (Store.state.stats.unique or 0) + 1 end
    Store.MarkDirty()
    if S.sourcePieceId then
        Store.ReplacePiece(S.sourcePieceId, rec)
        App.Goto("reveal", { piece = rec, outcome = outcome, pieces = { rec }, outcomes = { outcome }, alreadyStored = true })
        return
    end
    local pieces = {}
    for _, p in ipairs(S.prePieces or {}) do pieces[#pieces + 1] = p end
    pieces[#pieces + 1] = rec
    local outs = {}
    for _, o in ipairs(S.preOutcomes or {}) do outs[#outs + 1] = o end
    outs[#outs + 1] = outcome
    if S.pendingCarves and #S.pendingCarves > 0 then
        local nxt = S.pendingCarves[1]
        local rest = {}
        for i = 2, #S.pendingCarves do rest[#rest + 1] = S.pendingCarves[i] end
        App.Goto("jadecarve", {
            rough = r,
            M = nxt.M,
            eval = nxt.eval,
            pendingCarves = rest,
            pendingShape = S.pendingShape,
            prePieces = pieces,
            preOutcomes = outs,
        })
    elseif S.pendingShape and S.pendingShape.items and #S.pendingShape.items > 0 then
        local sh = S.pendingShape
        local mainIt = sh.items[1]
        App.Goto("jadeshape", {
            rough = sh.rough or r,
            kind = mainIt.kind,
            M = mainIt.M,
            eval = mainIt.eval,
            items = sh.items,
            prePieces = pieces,
            preOutcomes = outs,
        })
    else
        App.Goto("reveal", { piece = pieces[1], outcome = outs[1], pieces = pieces, outcomes = outs })
    end
end

-- ---------------------------------------------------------------------------
-- 投影缓存（题材墨线 / 俏色分区）
-- ---------------------------------------------------------------------------
local function projectLoops(loops, w, h, yLocal, step)
    step = step or 1
    local out = {}
    local node = S.cv.node
    for _, L in ipairs(loops) do
        local P = {}
        for i = 1, #L - 1, 2 * step do
            local lx, lz = CarveData.FromDesign(S.place, L[i], L[i + 1])
            local wp = node:LocalToWorld(Vector3(lx, yLocal, lz))
            local sx, sy = Kit.WorldToCanvas(wp, w, h)
            if sx then P[#P + 1] = { x = sx, y = sy, lx = lx, lz = lz } end
        end
        if #P >= 3 then out[#out + 1] = P end
    end
    return out
end

local function refreshProjection(w, h)
    if not S.projDirty and S.projW == w and S.projH == h then return end
    S.projDirty = false
    S.projW, S.projH = w, h
    local y = CarveData.TOP + 0.01
    S.projOutline = projectLoops(CarveData.OutlineLoops(S.design), w, h, y, 1)
    S.projGreen = projectLoops(CarveData.RegionLoops(S.design, 1), w, h, y, 1)
    S.projWhite = projectLoops(CarveData.RegionLoops(S.design, 2), w, h, y, 1)
    S.projInk = projectLoops(CarveData.InkLoops(S.design), w, h, y, 2)
end

local function pathLoop(vg, P, upto)
    nvgBeginPath(vg)
    local n = upto or #P
    for i = 1, n do
        local p = P[i]
        if i == 1 then nvgMoveTo(vg, p.x, p.y) else nvgLineTo(vg, p.x, p.y) end
    end
    if not upto then nvgClosePath(vg) end
end

local function drawRegions(vg, alpha)
    for _, P in ipairs(S.projGreen or {}) do
        pathLoop(vg, P)
        nvgFillColor(vg, nvgRGBA(66, 214, 138, floor(44 * alpha)))
        nvgFill(vg)
        nvgStrokeColor(vg, nvgRGBA(96, 236, 160, floor(210 * alpha)))
        nvgStrokeWidth(vg, 1.6)
        nvgStroke(vg)
    end
    for _, P in ipairs(S.projWhite or {}) do
        pathLoop(vg, P)
        nvgFillColor(vg, nvgRGBA(250, 250, 244, floor(40 * alpha)))
        nvgFill(vg)
        nvgStrokeColor(vg, nvgRGBA(250, 248, 236, floor(200 * alpha)))
        nvgStrokeWidth(vg, 1.6)
        nvgStroke(vg)
    end
end

local function drawInk(vg, alpha)
    for _, P in ipairs(S.projInk or {}) do
        pathLoop(vg, P)
        nvgStrokeColor(vg, nvgRGBA(40, 30, 22, floor(120 * alpha)))
        nvgStrokeWidth(vg, 1.0)
        nvgStroke(vg)
    end
    for _, P in ipairs(S.projOutline or {}) do
        pathLoop(vg, P)
        nvgStrokeColor(vg, Theme.Nvg(C.gold, floor(235 * alpha)))
        nvgStrokeWidth(vg, 2.2)
        nvgStroke(vg)
    end
end

local function drawBar(vg, x, y, w, frac, col)
    Draw.RoundRect(vg, x, y, w, 12, 6, nvgRGBA(18, 14, 12, 230), nvgRGBA(201, 166, 107, 95), 1)
    if frac > 0.01 then
        Draw.RoundRect(vg, x + 1, y + 1, max(6, (w - 2) * min(1.0, frac)), 10, 5, Theme.Nvg(col, 230))
    end
end

local function drawPhaseStrip(vg, w)
    local cur = PHASE_IDX[S.phase] or 1
    local gap = 64
    local x0 = w * 0.5 - gap * 1.5
    for i, name in ipairs(PHASES) do
        local x = x0 + (i - 1) * gap
        local col = (i == cur) and C.gold or (i < cur and C.text2 or C.text3)
        Draw.Text(vg, x, 84, name, 13, col, "c", "m", "serif", (i == cur) and "bold" or "normal", 1)
        if i < #PHASES then
            Draw.Text(vg, x + gap * 0.5, 84, "›", 12, C.text3, "c", "m", "sans")
        end
    end
end

-- ---------------------------------------------------------------------------
-- 构建 UI（一次）
-- ---------------------------------------------------------------------------
function M.Build()
    topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function()
            if S and S.returnStage then
                App.Goto(S.returnStage, { tab = S.returnTab, fromWorkshop = S.returnFromWorkshop })
            else
                App.Goto("workshop", {})
            end
        end,
    }

    local dRow = {}
    designBtns = {}
    for _, id in ipairs(CarveData.ORDER) do
        local def = CarveData.DESIGNS[id]
        local b = Kit.Btn {
            text = def.name,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 44,
            paddingHorizontal = 4,
            fontSize = 12.5,
            onClick = function()
                if not S or S.phase ~= "design" or S.design == id then return end
                S.design = id
                S.place = CarveData.DefaultPlace()
                evalDesign()
                refreshUI()
            end,
        }
        designBtns[id] = b
        dRow[#dRow + 1] = b
    end
    designRow = UI.Panel { width = "100%", flexDirection = "row", gap = 6, pointerEvents = "box-none", children = dRow }

    rotBtn = Kit.Btn {
        text = "旋转", variant = "secondary", width = 68, height = 46, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function()
            if not S or S.phase ~= "design" then return end
            local idx = 1
            for i, v in ipairs(ROT_STEPS) do
                if abs(v - (S.place.rot or 0)) < 0.5 then idx = i end
            end
            S.place.rot = ROT_STEPS[(idx % #ROT_STEPS) + 1]
            CarveData.ClampPlace(S.place)
            evalDesign()
            refreshUI()
        end,
    }
    mirrorBtn = Kit.Btn {
        text = "镜像", variant = "secondary", width = 64, height = 46, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function()
            if not S or S.phase ~= "design" then return end
            S.place.mirror = not S.place.mirror
            evalDesign()
            refreshUI()
        end,
    }
    flipBtn = Kit.Btn {
        text = "翻面", variant = "secondary", width = 64, height = 46, paddingHorizontal = 4, fontSize = 12.5,
        onClick = function()
            if not S or S.phase ~= "design" or S.flipping then return end
            S.flipping = true
            Audio.Play("whoosh", 0.55)
            local node = S.cv.node
            Task.Run("carveflip", function()
                Task.Tween(0.34, function(k)
                    if S and node then node.rotation = Quaternion(0, 0, 180 * k) end
                end)
                if not S then return end
                S.flip = not S.flip
                S.cv:SetToRough(CarveMesh.FlipMatrix(S.M, S.flip))
                node.rotation = Quaternion(0, 0, 0)
                samplers()
                evalDesign()
                S.flipping = false
                refreshUI()
            end)
        end,
    }
    roughOutBtn = Kit.Btn {
        text = "定稿开坯", variant = "primary", flexGrow = 1, flexBasis = 0, height = 46, paddingHorizontal = 6,
        onClick = startRoughOut,
    }
    designActRow = UI.Panel { width = "100%", flexDirection = "row", gap = 6, pointerEvents = "box-none", children = { rotBtn, mirrorBtn, flipBtn, roughOutBtn } }

    local function toolBtn(id, label)
        return Kit.Btn {
            text = label, variant = "secondary", flexGrow = 1, flexBasis = 0, height = 46, paddingHorizontal = 4, fontSize = 13,
            onClick = function()
                if not S or S.phase ~= "carve" then return end
                S.tool = id
                refreshUI()
            end,
        }
    end
    roughBtn = toolBtn("rough", "粗雕")
    fineBtn = toolBtn("fine", "精雕")
    heatBtn = Kit.Btn {
        text = "余量", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 46, paddingHorizontal = 4, fontSize = 13,
        onClick = function()
            if not S or S.phase ~= "carve" then return end
            S.heat = not S.heat
            S.cv:SetHeat(S.heat and 1.0 or 0.0)
            refreshUI()
        end,
    }
    doneBtn = Kit.Btn {
        text = "完工", variant = "primary", flexGrow = 1.3, flexBasis = 0, height = 46, paddingHorizontal = 4,
        disabled = true,
        onClick = function()
            if not S or S.phase ~= "carve" then return end
            if (S.stats and S.stats.progress or 0) >= FINISH_AT then startPolish() end
        end,
    }
    carveRow = UI.Panel { width = "100%", flexDirection = "row", gap = 6, pointerEvents = "box-none", children = { roughBtn, fineBtn, heatBtn, doneBtn } }

    revealBtn = Kit.Btn {
        text = "送去鉴定", variant = "primary", flexGrow = 1, flexBasis = 0, height = 46, disabled = true,
        onClick = function()
            if S and S.phase == "polish" and (S.pol or 0) >= 0.5 then goReveal() end
        end,
    }
    polishRow = UI.Panel { width = "100%", flexDirection = "row", gap = 6, pointerEvents = "box-none", children = { revealBtn } }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 3, 3)
            drawPhaseStrip(vg, w)
            refreshProjection(w, h)
            local def = CarveData.DESIGNS[S.design]

            if S.phase == "design" then
                Draw.TextFit(vg, w * 0.5, 106, def.tip .. " · 拖动题材找色", w - 40, 12.5, C.text2, "c", "m", "serif")
                drawRegions(vg, 1.0)
                drawInk(vg, 1.0)
                local ev = S.ev
                local cardY = h - 196
                Draw.PlaqueBox(vg, 16, cardY, w - 32, 58, 10)
                if ev then
                    local whiteW = ev.hasWhite and string.format("%d%%", floor(ev.white * 100 + 0.5)) or "不论"
                    local qc = ev.q >= 0.5 and C.jade or (ev.q >= 0.28 and C.gold or C.warn)
                    local vals = {
                        { ev.word, "俏色", qc },
                        { string.format("%d%%", floor(ev.green * 100 + 0.5)), "要绿处", C.gold },
                        { whiteW, "要白处", C.gold },
                        { Kit.FmtMoney(S.estValue or 0, "金"), "估价", C.gold },
                    }
                    local colW = (w - 32) / 4
                    for i, item in ipairs(vals) do
                        local cx = 16 + colW * (i - 0.5)
                        Draw.TextFit(vg, cx, cardY + 21, item[1], colW - 8, 13.5, item[3], "c", "m", "serif", "bold")
                        Draw.Text(vg, cx, cardY + 41, item[2], 11, C.text2, "c", "m", "serif")
                    end
                end
            elseif S.phase == "roughout" then
                Draw.TextFit(vg, w * 0.5, 106, "沿墨线锯出外形…", w - 40, 12.5, C.text2, "c", "m", "serif")
                local frac = min(1.0, S.phaseT / ROUGH_OUT_DUR)
                drawInk(vg, 1.0 - frac * 0.4)
                for _, P in ipairs(S.projOutline or {}) do
                    local n = max(2, floor(#P * frac))
                    pathLoop(vg, P, n)
                    nvgStrokeColor(vg, nvgRGBA(255, 214, 150, 250))
                    nvgStrokeWidth(vg, 3.2)
                    nvgStroke(vg)
                end
                local cardY = h - 96
                Draw.Text(vg, 34, cardY + 4, string.format("开坯 %d%%", floor(frac * 100 + 0.5)), 12.5, C.paper, "l", "m", "sans", "bold")
                drawBar(vg, 34, cardY + 20, w - 68, frac, C.gold)
            elseif S.phase == "carve" then
                local st = S.stats or { progress = 0, carveQ = 0, roughDone = 0 }
                local hint = (st.roughDone < 0.92) and "粗雕快去料（留一线余量），红处还厚"
                    or (S.tool == "rough" and "余量已薄：换精雕修到位" or "精雕到绿即止，蓝为雕过")
                Draw.TextFit(vg, w * 0.5, 106, hint, w - 40, 12.5, C.text2, "c", "m", "serif")
                if S.cursor then
                    local tool = CarveMesh.TOOLS[S.tool]
                    nvgBeginPath(vg)
                    for i = 0, 24 do
                        local a = i / 24 * PI * 2
                        local lx = S.cursor.x + cos(a) * tool.radius
                        local lz = S.cursor.z + sin(a) * tool.radius
                        local sx, sy = Kit.WorldToCanvas(S.cv.node:LocalToWorld(Vector3(lx, S.cursor.y, lz)), w, h)
                        if sx then
                            if i == 0 then nvgMoveTo(vg, sx, sy) else nvgLineTo(vg, sx, sy) end
                        end
                    end
                    nvgStrokeColor(vg, nvgRGBA(255, 236, 200, 200))
                    nvgStrokeWidth(vg, 1.5)
                    nvgStroke(vg)
                end
                local cardY = h - 134
                local bw = w - 68
                Draw.Text(vg, 34, cardY + 4, string.format("雕刻 %d%%", floor(st.progress * 100 + 0.5)), 12.5, C.paper, "l", "m", "sans", "bold")
                local qc = st.over > 0.03 and C.warn or C.text2
                Draw.Text(vg, 34 + bw, cardY + 4, string.format("雕工 %d%%", floor(st.carveQ * 100 + 0.5)), 12, qc, "r", "m", "sans", "bold")
                drawBar(vg, 34, cardY + 20, bw, st.progress, st.progress >= FINISH_AT and C.jade or C.gold)
                -- 完工线
                local fx = 34 + bw * FINISH_AT
                nvgBeginPath(vg)
                nvgMoveTo(vg, fx, cardY + 17)
                nvgLineTo(vg, fx, cardY + 35)
                nvgStrokeColor(vg, Theme.Nvg(C.paper, 160))
                nvgStrokeWidth(vg, 1)
                nvgStroke(vg)
            elseif S.phase == "polish" then
                Draw.TextFit(vg, w * 0.5, 106, "拖雕面抛光：地子与叶脉都要盘到", w - 40, 12.5, C.text2, "c", "m", "serif")
                local cardY = h - 134
                local pol = S.pol or 0
                Draw.Text(vg, 34, cardY + 4, string.format("抛光 %d%%", floor(pol * 100 + 0.5)), 12.5, C.paper, "l", "m", "sans", "bold")
                Draw.Text(vg, w - 34, cardY + 4, string.format("%s · %s", S.ev and S.ev.word or "", (S.carveQ or 0) > 0.75 and "细工" or "中工"), 12, C.text2, "r", "m", "serif")
                drawBar(vg, 34, cardY + 20, w - 68, pol, pol >= 0.85 and C.jade or C.gold)
            end
        end,
        onDown = function(x, y, w, h)
            if not S or S.finishing then return end
            if S.phase == "design" then
                local o, d = rayLocal(x, y, w, h)
                if not o then return end
                local hx, hz = hitPlane(o, d, CarveData.TOP)
                if hx and abs(hx) <= CarveData.HX + 0.1 and abs(hz) <= CarveData.HZ + 0.1 then
                    S.drag = { x0 = hx, z0 = hz, ox = S.place.ox, oz = S.place.oz }
                end
            elseif S.phase == "carve" then
                -- 从料边外拖进来也能下刀：落在料坯范围内即开始，形外的地方刀不吃料
                local hx, hz = hitSurface(x, y, w, h)
                if hx and abs(hx) <= CarveMesh.GX + 0.15 and abs(hz) <= CarveMesh.GZ + 0.15 then
                    S.carving = true
                    S.cursor = { x = hx, z = hz, y = 0.1 }
                    Audio.Loop("grind", 0.32)
                end
            elseif S.phase == "polish" then
                local hx, hz = hitSurface(x, y, w, h)
                if hx and abs(hx) <= CarveMesh.GX + 0.15 and abs(hz) <= CarveMesh.GZ + 0.15 then
                    S.rubbing = true
                    S.cv:RubAt(hx, hz, 0.22, 0.2)
                    Audio.Loop("rub", 0.42)
                end
            end
        end,
        onMove = function(x, y, w, h)
            if not S or S.finishing then return end
            if S.phase == "design" and S.drag then
                local o, d = rayLocal(x, y, w, h)
                if not o then return end
                local hx, hz = hitPlane(o, d, CarveData.TOP)
                if not hx then return end
                S.place.ox = S.drag.ox + (hx - S.drag.x0)
                S.place.oz = S.drag.oz + (hz - S.drag.z0)
                CarveData.ClampPlace(S.place)
                S.evalPending = true
                S.projDirty = true
            elseif S.phase == "carve" and S.carving then
                local hx, hz = hitSurface(x, y, w, h)
                if hx then
                    S.cursor = S.cursor or {}
                    S.cursor.x, S.cursor.z = hx, hz
                end
            elseif S.phase == "polish" and S.rubbing then
                local hx, hz = hitSurface(x, y, w, h)
                if hx then
                    local changed = S.cv:RubAt(hx, hz, 0.2, 0.2)
                    if changed > 0 and S.sparks and math.random() < 0.35 then
                        S.sparks:Emit(S.cv.node:LocalToWorld(Vector3(hx, 0.15, hz)), 2, { speed = 0.6, up = 0.2, life = 0.45 })
                    end
                    S.pol = S.cv:Polish()
                    if not S.polReady and S.pol >= 0.5 then
                        S.polReady = true
                        Audio.Play("meet")
                        refreshUI()
                    end
                    if S.pol >= 0.965 and not S.polMax then
                        S.polMax = true
                        Kit.ShowToast("盘出玉光，宝光内蕴")
                        Audio.Play("sparkle")
                        goReveal()
                    end
                end
            end
        end,
        onUp = function()
            if not S then return end
            if S.drag then
                S.drag = nil
                evalDesign()
            end
            if S.carving then
                S.carving = false
                S.cursor = nil
                Audio.Loop("grind", 0)
                S.cv:Flush()
                S.stats = S.cv:Stats()
                refreshUI()
            end
            if S.rubbing then
                S.rubbing = false
                Audio.Loop("rub", 0)
            end
        end,
    }

    page = UI.Panel {
        id = "jadeCarvePage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute",
                left = 14,
                right = 14,
                bottom = 24,
                gap = 8,
                pointerEvents = "box-none",
                children = { designRow, designActRow, carveRow, polishRow },
            },
        },
    }
    M.page = page
    return page
end

-- ---------------------------------------------------------------------------
-- 进出场
-- ---------------------------------------------------------------------------
function M.Enter(data)
    data = data or {}
    local rough, matM, planEval
    if data.sourcePiece then
        local sp = data.sourcePiece
        rough, matM = Store.BuildRoughFromPiece(sp)
        planEval = {
            cracked = sp.cracked,
            crackCount = sp.crackCount,
            majorCracks = sp.majorCracks,
            minorCracks = sp.minorCracks,
            dirt = sp.dirt,
            moss = sp.moss,
        }
    else
        rough = data.rough or JadeData.MakeJadeRough(421, { zhong = 0.74, hue = "green", colorAmt = 0.6 })
        matM = data.M or Poly.MatScale(0.48, 0.48, 0.48)
        planEval = data.eval or {}
    end

    local root = Gfx.scene:CreateChild("JadeCarveStage")
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, 5.5, -2.9 }, look = { 0, 0, -0.16 }, fov = 36, floor = "wood", floorY = -0.42, keyPos = { -2.6, 6.8, -3.4 } })

    local cv = CarveMesh.CreateCarving(root, rough, { toRough = matM, polish = 0.55, steps = 18, name = "Carving" })
    local sparks = Fx.Puffs.new(root, { max = 48, size = 0.12, color = { 0.86, 0.96, 1.0 }, additive = true, opacity = 0.9, drag = 2.0, gravity = 1.5 })
    local dust = Fx.Puffs.new(root, { max = 90, size = 0.16, color = { 0.92, 0.94, 0.9 }, additive = false, opacity = 0.75, drag = 2.6, gravity = 0.6 })

    S = {
        root = root,
        cv = cv,
        sparks = sparks,
        dust = dust,
        rough = rough,
        M = matM,
        cracked = planEval.cracked == true,
        crackCount = planEval.crackCount or (planEval.cracked and 1 or 0),
        majorCracks = planEval.majorCracks or 0,
        minorCracks = planEval.minorCracks or 0,
        pendingCarves = data.pendingCarves,
        pendingShape = data.pendingShape,
        prePieces = data.prePieces or {},
        preOutcomes = data.preOutcomes or {},
        sourcePiece = data.sourcePiece,
        sourcePieceId = data.sourcePiece and data.sourcePiece.id or nil,
        returnStage = data.returnStage,
        returnTab = data.returnTab,
        returnFromWorkshop = data.returnFromWorkshop == true,
        dirt = planEval.dirt or 0,
        moss = planEval.moss or 0,
        design = data.design or "leaf",
        place = CarveData.DefaultPlace(),
        flip = false,
        phase = "design",
        phaseT = 0.0,
        tool = "rough",
        heat = true,
        samplerCache = {},
        projDirty = true,
        flushT = 0.0,
        evalT = 0.0,
    }
    if topbar and topbar.backBtn then
        if S.returnStage == "cabinet" then
            topbar.backBtn:SetText(S.returnTab == 2 and "库存" or "展柜")
        else
            topbar.backBtn:SetText("工坊")
        end
    end
    samplers()
    -- 默认挑俏色最好的题材
    if not data.design then
        local bestId, bestV = S.design, -1
        for _, id in ipairs(CarveData.ORDER) do
            S.design = id
            evalDesign()
            if S.estValue > bestV then bestV, bestId = S.estValue, id end
        end
        S.design = bestId
    end
    evalDesign()
    if data.qaPhase == "carve" then
        S.phase = "roughout"
        startCarve()
    elseif data.qaPhase == "polish" then
        S.cv:SetDesign(S.design, S.place, true)
        S.phase = "carve"
        S.stats = S.cv:Stats()
        startPolish()
    end
    refreshUI()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if S.phase == "design" then
        S.evalT = S.evalT + dt
        if S.evalPending and S.evalT >= 0.08 then
            S.evalPending = false
            S.evalT = 0.0
            evalDesign()
        end
    elseif S.phase == "roughout" then
        S.phaseT = S.phaseT + dt
        local frac = min(1.0, S.phaseT / ROUGH_OUT_DUR)
        local L = S.projOutline and S.projOutline[1]
        if L and #L > 0 and S.sparks then
            local p = L[max(1, min(#L, floor(#L * frac)))]
            S.sparks:Emit(S.cv.node:LocalToWorld(Vector3(p.lx, CarveData.TOP, p.lz)), 2, { speed = 1.6, up = 0.6, life = 0.3 })
        end
        if frac >= 1.0 then startCarve() end
    elseif S.phase == "carve" then
        if S.carving and S.cursor then
            local removed = S.cv:CarveAt(S.cursor.x, S.cursor.z, S.tool, dt)
            local k = S.cv:VertexAt(S.cursor.x, S.cursor.z)
            if k and S.cv.top[k] and S.cv.top[k].y then S.cursor.y = S.cv.top[k].y end
            if removed > 0 and S.dust and math.random() < 0.5 then
                S.dust:Emit(S.cv.node:LocalToWorld(Vector3(S.cursor.x, S.cursor.y + 0.02, S.cursor.z)), 1, { speed = 0.5, up = 0.35, life = 0.5 })
            end
            S.flushT = S.flushT + dt
            if S.flushT >= 0.1 then
                S.flushT = 0.0
                S.cv:Flush()
                S.stats = S.cv:Stats()
                refreshUI()
                if S.stats.progress >= 0.985 then
                    Kit.ShowToast("浮雕到位，转入抛光")
                    startPolish()
                end
            end
        end
    end
    if S.cv then S.cv:Update() end
    if S.sparks then S.sparks:Update(dt) end
    if S.dust then S.dust:Update(dt) end
end

function M.Exit()
    Task.Cancel("carveflip")
    Audio.Loop("saw", 0)
    Audio.Loop("grind", 0)
    Audio.Loop("rub", 0)
    if S then
        if S.cv then S.cv:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.dust then S.dust:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        goReveal = goReveal,
        startCarve = startCarve,
        startPolish = startPolish,
    }
end

return M
