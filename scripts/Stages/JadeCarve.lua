-- 翡翠雕件：构思（题材 × 摆位找俏色）→ 解压电磨雕刻（整块点按/拖移剥落）→ 抛光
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

local CAM_BASE = { 0, 5.5, -2.9 }
local FINISH_AT = 0.72
local AUTO_FINISH_AT = 0.965
local PHASES = { "构思", "雕刻", "抛光" }
local PHASE_IDX = { design = 1, carve = 2, polish = 3 }
local ROT_STEPS = { 0, 15, 30, -30, -15 }

local TOOL_ART = {
    rough  = { path = "Textures/UI/carver_rough.png",  tipU = 0.090, tipV = 0.898, size = 126 },
    fine   = { path = "Textures/UI/carver_fine.png",   tipU = 0.059, tipV = 0.938, size = 126 },
    polish = { path = "Textures/UI/polisher_wheel.png", tipU = 0.075, tipV = 0.898, size = 126 },
}

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, designRow, designActRow, carveRow, polishRow
---@type table|nil
local rotBtn, mirrorBtn, flipBtn, roughOutBtn, roughBtn, fineBtn, doneBtn, revealBtn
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
        relicMul = r and r.relicMul,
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
        b:SetActive(S.design == id, "gold")
    end
    mirrorBtn:SetActive(S.place.mirror == true, "gold")
    flipBtn:SetActive(S.flip == true, "gold")
    rotBtn:SetText(S.place.rot == 0 and "旋转" or string.format("%+d°", floor(S.place.rot)))
    roughBtn:SetActive(S.tool == "rough", "gold")
    fineBtn:SetActive(S.tool == "fine", "gold")
    if ph == "carve" then
        local st = S.stats or { progress = 0 }
        doneBtn:SetDisabled(st.progress < FINISH_AT)
    end
    if ph == "polish" then
        revealBtn:SetDisabled((S.pol or 0) < 0.55)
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

local function pushCarvePop(cx, cz, text, w, h)
    if not S or not S.cv or not S.cv.node or not w or not h then return end
    S.pops = S.pops or {}
    if #S.pops >= 4 then table.remove(S.pops, 1) end
    local sx, sy = Kit.WorldToCanvas(S.cv.node:LocalToWorld(Vector3(cx, 0.16, cz)), w, h)
    if not sx then return end
    S.pops[#S.pops + 1] = {
        x = max(58, min(w - 58, sx)),
        y = max(132, min(h - 160, sy)),
        text = text,
        age = 0.0,
        dur = 0.92,
    }
end

local function flushIslands(w, h)
    if not S or not S.cv then return 0 end
    local islands = S.cv:DetachIslands()
    if #islands == 0 then return 0 end
    local maxCount = 0
    for _, isl in ipairs(islands) do
        S.totalDetached = (S.totalDetached or 0) + isl.count
        if isl.count > maxCount then maxCount = isl.count end
        local wp = S.cv.node:LocalToWorld(Vector3(isl.cx, 0.12, isl.cz))
        if S.chunks then
            S.chunks:Burst(wp, min(10, 2 + floor(isl.count / 8)), {
                speed = 2.6,
                up = 2.1,
                scale = min(2.2, 0.9 + isl.count * 0.025),
            })
        end
        if S.dust then
            S.dust:Emit(wp, min(8, 2 + floor(isl.count / 10)), { speed = 0.7, up = 0.55, life = 0.55 })
        end
        if isl.count >= 14 then
            pushCarvePop(isl.cx, isl.cz, isl.count >= 42 and "大片剥落!" or "咔嚓脱落", w, h)
        end
    end
    S.shake = max(S.shake or 0, maxCount >= 20 and 0.085 or 0.048)
    Audio.Play("crumble", 0.78)
    if maxCount >= 12 then Audio.Play("pop", 0.68) end
    return #islands
end

local function surfaceYAt(x, z)
    if not S or not S.cv then return 0.10 end
    local k = S.cv:VertexAt(x, z)
    if k and S.cv.top[k] and S.cv.top[k].y then
        return S.cv.top[k].y
    end
    return 0.10
end

local function applyCarveStep(hx, hz, dt, isTap, w, h)
    if not S or not S.cv or S.phase ~= "carve" then return false end
    local tool = CarveMesh.TOOLS[S.tool] or CarveMesh.TOOLS.rough
    local prev = S.prevCursor or { x = hx, z = hz }
    local ddx, ddz = hx - prev.x, hz - prev.z
    local dist = sqrt(ddx * ddx + ddz * ddz)
    local stepLen = max(0.03, tool.radius * 0.38)
    local nSub = isTap and 1 or max(1, min(6, floor(dist / stepLen + 0.5)))
    local subDt = (dt and dt > 0) and (dt / nSub) or 0.016

    local totWaste, totRelief = 0, 0.0
    for si = 1, nSub do
        local f = si / nSub
        local sx = prev.x + ddx * f
        local sz = prev.z + ddz * f
        local cw, rr = S.cv:ChipAt(sx, sz, S.tool, subDt, isTap)
        totWaste = totWaste + cw
        totRelief = totRelief + rr
    end
    S.prevCursor = { x = hx, z = hz }

    local cy = surfaceYAt(hx, hz)
    S.cursor = S.cursor or {}
    S.cursor.x, S.cursor.y, S.cursor.z = hx, cy, hz

    if totWaste > 0 or totRelief > 0.002 then
        S.biting = true
        S.biteHold = 0.11
        local wp = S.cv.node:LocalToWorld(Vector3(hx, cy + 0.03, hz))
        if S.chips and (isTap or math.random() < 0.72) then
            S.chips:Burst(wp, totWaste > 0 and (isTap and 4 or 2) or 1, {
                speed = 2.0,
                up = 1.65,
                scale = (S.tool == "rough") and 1.15 or 0.85,
            })
        end
        if S.sparks and (isTap or math.random() < 0.65) then
            S.sparks:Emit(wp, isTap and 3 or 1, { speed = 1.35, up = 0.85, life = 0.24 })
        end
        if S.dust and (isTap or math.random() < 0.45) then
            S.dust:Emit(wp, 1, { speed = 0.45, up = 0.35, life = 0.42 })
        end
        S.shake = max(S.shake or 0, totWaste > 0 and 0.032 or 0.016)
        if (S.chiselCd or 0) <= 0 then
            Audio.Play("chisel", totWaste > 0 and 0.62 or 0.42)
            S.chiselCd = 0.085
        end
    end

    if totWaste > 0 then
        S.needIslandCheck = true
    end

    local didDetach = false
    if isTap then
        if S.needIslandCheck then
            S.needIslandCheck = false
            flushIslands(w or S.lastW, h or S.lastH)
            didDetach = true
        end
        S.cv:Flush()
        S.stats = S.cv:Stats()
        local hx2, hz2 = S.cv:FindHintPoint()
        S.hintX, S.hintZ = hx2, hz2
        refreshUI()
        if S.stats.progress >= AUTO_FINISH_AT then
            Kit.ShowToast("雕件成型，转入抛光")
            startPolish()
        end
    end
    return (totWaste > 0 or totRelief > 0.002 or didDetach)
end

-- ---------------------------------------------------------------------------
-- 阶段切换
-- ---------------------------------------------------------------------------
local function startCarve()
    if not S then return end
    S.cv:BeginInteractiveCarve(S.design, S.place)
    S.cv:SetPolish(0.0)
    S.phase = "carve"
    S.tool = S.tool or "rough"
    S.carving = false
    S.cursor = nil
    S.prevCursor = nil
    S.totalDetached = 0
    S.needIslandCheck = false
    S.pops = {}
    S.biting = false
    S.biteHold = 0
    S.flushT = 0.0
    S.chiselCd = 0.0
    S.shake = 0.0
    S.stats = S.cv:Stats()
    local hx, hz = S.cv:FindHintPoint()
    S.hintX, S.hintZ = hx, hz
    S.toolVis = nil
    Audio.Play("crumble", 0.55)
    Kit.ShowToast("点按雕刻机，剥落余料成型")
    refreshUI()
end

local function startPolish()
    if not S or S.phase ~= "carve" then return end
    S.stats = S.cv:Stats()
    S.carveQ = max(0.68, S.stats and S.stats.carveQ or 0.72)
    local partial = (S.stats and S.stats.progress or 0) < AUTO_FINISH_AT
    S.cv:SnapFinish(partial)
    S.phase = "polish"
    S.carving = false
    S.rubbing = false
    S.biting = false
    S.biteHold = 0
    S.cursor = nil
    S.prevCursor = nil
    S.prevPolish = nil
    S.shake = 0.0
    if Gfx.cameraNode then
        Gfx.cameraNode.position = Vector3(CAM_BASE[1], CAM_BASE[2], CAM_BASE[3])
    end
    Audio.Loop("grind", 0)
    S.pol = 0.0
    S.polMax = false
    S.polReady = false
    S.polFinishT = 0.0
    S.toolVis = nil
    if S.dust and S.cv and S.cv.node then
        S.dust:Emit(S.cv.node:LocalToWorld(Vector3(0, 0.14, 0)), 14, { speed = 1.2, up = 0.65, life = 0.55 })
    end
    if S.sparks and S.cv and S.cv.node then
        S.sparks:Emit(S.cv.node:LocalToWorld(Vector3(0, 0.16, 0)), 10, { speed = 1.4, up = 0.7, life = 0.45 })
    end
    Audio.Play("meet")
    Kit.ShowToast("成型到位 · 拖动羊毛轮抛光")
    refreshUI()
end

local function goReveal()
    if not S or S.finishing then return end
    S.finishing = true
    Audio.Loop("rub", 0)
    revealBtn:SetDisabled(true)

    local r = S.rough
    local def = CarveData.DESIGNS[S.design]
    local pol = max(0.55, S.cv:Polish())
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
        relicMul = r.relicMul,
        relicTag = r.relicTag,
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
    local gap = 78
    local x0 = w * 0.5 - gap
    for i, name in ipairs(PHASES) do
        local x = x0 + (i - 1) * gap
        local col = (i == cur) and C.gold or (i < cur and C.text2 or C.text3)
        Draw.Text(vg, x, 84, name, 13, col, "c", "m", "serif", "normal", 1)
        if i < #PHASES then
            Draw.Text(vg, x + gap * 0.5, 84, "›", 12, C.text3, "c", "m", "sans", "normal")
        end
    end
end

local function drawToolMachine(vg, w, h)
    if not S or not S.cv or not S.cv.node then return end
    local isPolish = (S.phase == "polish")
    local art = isPolish and TOOL_ART.polish or (TOOL_ART[S.tool] or TOOL_ART.rough)
    local targetX, targetY = (S.hintX or 0.0), (S.hintZ or 0.0)
    local engaged = (S.phase == "carve" and S.carving and S.cursor) or (isPolish and S.rubbing and S.cursor)
    if S.cursor then
        targetX, targetY = S.cursor.x, S.cursor.z
    end
    local ty3 = surfaceYAt(targetX, targetY)
    local sx, sy = Kit.WorldToCanvas(S.cv.node:LocalToWorld(Vector3(targetX, ty3 + 0.02, targetY)), w, h)
    if not sx then return end

    if not S.toolVis then
        S.toolVis = { x = sx + 22, y = sy - 18, lift = 1.0, active = 0.0 }
    end
    local tv = S.toolVis
    local hoverBob = engaged and 0.0 or (sin((S.time or 0) * 3.0) * 5.0 - 7.0)
    local jitX = (S.biting or S.rubbing) and (sin((S.time or 0) * 56.0) * 1.4) or 0.0
    local jitY = (S.biting or S.rubbing) and (cos((S.time or 0) * 48.0) * 1.1) or 0.0
    tv.x = tv.x + (sx - tv.x) * 0.36
    tv.y = tv.y + (sy - tv.y) * 0.36
    tv.active = tv.active + ((engaged and 1.0 or 0.0) - tv.active) * 0.28

    local tipX = tv.x + jitX
    local tipY = tv.y + hoverBob + jitY

    -- 投影工作半径圆圈（闲置微脉动指引 + 落刀实圈）
    local rad = isPolish and 0.25 or ((CarveMesh.TOOLS[S.tool] or CarveMesh.TOOLS.rough).radius)
    local pulseR = engaged and rad or (rad * (0.94 + 0.08 * sin((S.time or 0) * 3.8)))
    nvgBeginPath(vg)
    for i = 0, 24 do
        local a = i / 24 * PI * 2
        local wx, wz = targetX + cos(a) * pulseR, targetY + sin(a) * pulseR
        local px, py = Kit.WorldToCanvas(S.cv.node:LocalToWorld(Vector3(wx, ty3 + 0.015, wz)), w, h)
        if px then
            if i == 0 then nvgMoveTo(vg, px, py) else nvgLineTo(vg, px, py) end
        end
    end
    local ringA = engaged and 210 or floor(110 + 55 * sin((S.time or 0) * 3.8))
    nvgStrokeColor(vg, isPolish and nvgRGBA(248, 240, 212, ringA) or nvgRGBA(232, 200, 134, ringA))
    nvgStrokeWidth(vg, engaged and 1.7 or 1.2)
    nvgStroke(vg)

    -- 地面软接触影（轻柔不抢玉面质感）
    if nvgRadialGradient then
        local sh = nvgRadialGradient(vg, tv.x + 22, sy + 8, 2, 24, nvgRGBA(0, 0, 0, 68), nvgRGBA(0, 0, 0, 0))
        nvgBeginPath(vg)
        nvgEllipse(vg, tv.x + 22, sy + 8, 24, 9)
        nvgFillPaint(vg, sh)
        nvgFill(vg)
    end

    -- 切磨火星与高速光晕
    if (S.biting or S.rubbing) and nvgRadialGradient then
        local glowR = isPolish and 24 or 20
        local gc = isPolish and nvgRGBA(255, 246, 210, 135) or nvgRGBA(255, 224, 146, 175)
        local gl = nvgRadialGradient(vg, tipX, tipY, 2, glowR, gc, nvgRGBA(255, 210, 120, 0))
        nvgBeginPath(vg)
        nvgCircle(vg, tipX, tipY, glowR)
        nvgFillPaint(vg, gl)
        nvgFill(vg)
    end

    -- 电磨头手把实图（严格以磨头尖端 tipU, tipV 对齐接触点，向右上方斜伸避让拇指）
    local hImg, iw, ih = Draw.GetImage(vg, art.path)
    if hImg and hImg > 0 and nvgImagePattern then
        local sz = art.size or 126
        local dw, dh = sz, sz
        if iw > 0 and ih > 0 then
            local sc = sz / max(iw, ih)
            dw, dh = iw * sc, ih * sc
        end
        local ox = tipX - art.tipU * dw
        local oy = tipY - art.tipV * dh
        local ang = engaged and (sin((S.time or 0) * 14.0) * 0.025) or -0.04
        nvgSave(vg)
        nvgTranslate(vg, tipX, tipY)
        nvgRotate(vg, ang)
        local pnt = nvgImagePattern(vg, ox - tipX, oy - tipY, dw, dh, 0, hImg, engaged and 1.0 or 0.92)
        nvgBeginPath(vg)
        nvgRect(vg, ox - tipX, oy - tipY, dw, dh)
        nvgFillPaint(vg, pnt)
        nvgFill(vg)
        nvgRestore(vg)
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
        text = "开始雕刻", variant = "primary", flexGrow = 1, flexBasis = 0, height = 46, paddingHorizontal = 6,
        onClick = startCarve,
    }
    designActRow = UI.Panel { width = "100%", flexDirection = "row", gap = 6, pointerEvents = "box-none", children = { rotBtn, mirrorBtn, flipBtn, roughOutBtn } }

    local function toolBtn(id, label)
        return Kit.Btn {
            text = label, variant = "secondary", flexGrow = 1, flexBasis = 0, height = 46, paddingHorizontal = 4, fontSize = 13,
            onClick = function()
                if not S or S.phase ~= "carve" then return end
                S.tool = id
                Audio.Play("click", 0.65)
                refreshUI()
            end,
        }
    end
    roughBtn = toolBtn("rough", "大磨头")
    fineBtn = toolBtn("fine", "细磨头")
    doneBtn = Kit.Btn {
        text = "去抛光", variant = "primary", flexGrow = 1.25, flexBasis = 0, height = 46, paddingHorizontal = 4,
        disabled = true,
        onClick = function()
            if not S or S.phase ~= "carve" then return end
            if (S.stats and S.stats.progress or 0) >= FINISH_AT then startPolish() end
        end,
    }
    carveRow = UI.Panel { width = "100%", flexDirection = "row", gap = 8, pointerEvents = "box-none", children = { roughBtn, fineBtn, doneBtn } }

    revealBtn = Kit.Btn {
        text = "送去鉴定", variant = "primary", flexGrow = 1, flexBasis = 0, height = 46, disabled = true,
        onClick = function()
            if S and S.phase == "polish" and (S.pol or 0) >= 0.55 then goReveal() end
        end,
    }
    polishRow = UI.Panel { width = "100%", flexDirection = "row", gap = 6, pointerEvents = "box-none", children = { revealBtn } }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            S.lastW, S.lastH = w, h
            Draw.StepDots(vg, w * 0.5, 62, 3, 3)
            drawPhaseStrip(vg, w)
            refreshProjection(w, h)
            local def = CarveData.DESIGNS[S.design]

            if S.phase == "design" then
                Draw.TextFit(vg, w * 0.5, 106, def.tip .. " · 拖动题材找色", w - 40, 12.5, C.text2, "c", "m", "serif", "normal")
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
                        Draw.TextFit(vg, cx, cardY + 21, item[1], colW - 8, 13.5, item[3], "c", "m", "serif", "normal")
                        Draw.Text(vg, cx, cardY + 41, item[2], 11, C.text2, "c", "m", "serif", "normal")
                    end
                end
            elseif S.phase == "carve" then
                local st = S.stats or { progress = 0, carveQ = 0.68, wasteFrac = 0 }
                local hint = (st.progress >= 0.85) and "清理金光残角 · 即将成型"
                    or (((st.wasteFrac or 0) < 0.55) and "点按拖移 · 剥落外围余料" or "继续游走 · 雕出立体浮雕")
                Draw.TextFit(vg, w * 0.5, 106, hint, w - 40, 12.5, C.text2, "c", "m", "serif", "normal")

                drawToolMachine(vg, w, h)

                for _, pop in ipairs(S.pops or {}) do
                    local k = pop.age / pop.dur
                    local a = floor(255 * (1.0 - max(0, (k - 0.55) / 0.45)))
                    local py = pop.y - k * 28
                    Draw.TextFit(vg, pop.x, py, pop.text, 120, 15, C.gold, "c", "m", "serif", "normal", 0.5, a)
                end

                local cardY = h - 134
                local bw = w - 68
                Draw.Text(vg, 34, cardY + 4, string.format("成型 %d%%", floor(st.progress * 100 + 0.5)), 12.5, C.paper, "l", "m", "sans", "normal")
                local qc = st.progress >= FINISH_AT and C.jade or C.text2
                Draw.Text(vg, 34 + bw, cardY + 4, st.progress >= FINISH_AT and "可转抛光" or string.format("已剥落 %d 块", S.totalDetached or 0), 12, qc, "r", "m", "sans", "normal")
                drawBar(vg, 34, cardY + 20, bw, st.progress, st.progress >= FINISH_AT and C.jade or C.gold)
                local fx = 34 + bw * FINISH_AT
                nvgBeginPath(vg)
                nvgMoveTo(vg, fx, cardY + 17)
                nvgLineTo(vg, fx, cardY + 35)
                nvgStrokeColor(vg, Theme.Nvg(C.paper, 160))
                nvgStrokeWidth(vg, 1)
                nvgStroke(vg)
            elseif S.phase == "polish" then
                Draw.TextFit(vg, w * 0.5, 106, "拖移抛光轮 · 擦出玉光", w - 40, 12.5, C.text2, "c", "m", "serif", "normal")
                drawToolMachine(vg, w, h)
                local cardY = h - 134
                local pol = S.pol or 0
                Draw.Text(vg, 34, cardY + 4, string.format("抛光 %d%%", floor(pol * 100 + 0.5)), 12.5, C.paper, "l", "m", "sans", "normal")
                Draw.Text(vg, w - 34, cardY + 4, string.format("%s · %s", S.ev and S.ev.word or "", (S.carveQ or 0) > 0.78 and "细工" or "精工"), 12, C.text2, "r", "m", "serif", "normal")
                drawBar(vg, 34, cardY + 20, w - 68, pol, pol >= 0.85 and C.jade or C.gold)
            end
        end,
        onDown = function(x, y, w, h)
            if not S or S.finishing then return end
            S.lastW, S.lastH = w, h
            if S.phase == "design" then
                local o, d = rayLocal(x, y, w, h)
                if not o then return end
                local hx, hz = hitPlane(o, d, CarveData.TOP)
                if hx and abs(hx) <= CarveData.HX + 0.1 and abs(hz) <= CarveData.HZ + 0.1 then
                    S.drag = { x0 = hx, z0 = hz, ox = S.place.ox, oz = S.place.oz }
                end
            elseif S.phase == "carve" then
                local hx, hz = hitSurface(x, y, w, h)
                if hx and abs(hx) <= CarveMesh.GX + 0.18 and abs(hz) <= CarveMesh.GZ + 0.18 then
                    S.carving = true
                    S.cursor = { x = hx, z = hz, y = surfaceYAt(hx, hz) }
                    S.prevCursor = { x = hx, z = hz }
                    applyCarveStep(hx, hz, 0, true, w, h)
                    Audio.Loop("grind", 0.34)
                end
            elseif S.phase == "polish" then
                local hx, hz = hitSurface(x, y, w, h)
                if hx and abs(hx) <= CarveMesh.GX + 0.18 and abs(hz) <= CarveMesh.GZ + 0.18 then
                    S.rubbing = true
                    S.cursor = { x = hx, z = hz, y = surfaceYAt(hx, hz) }
                    S.prevPolish = { x = hx, z = hz }
                    local changed = S.cv:RubAt(hx, hz, 0.24, 0.25)
                    if changed > 0 and S.sparks then
                        S.sparks:Emit(S.cv.node:LocalToWorld(Vector3(hx, 0.15, hz)), 2, { speed = 0.65, up = 0.25, life = 0.42 })
                    end
                    S.pol = S.cv:Polish()
                    if not S.polReady and S.pol >= 0.55 then
                        S.polReady = true
                        Audio.Play("meet")
                        refreshUI()
                    end
                    if S.pol >= 0.94 and not S.polMax then
                        S.polMax = true
                        S.polFinishT = 0.50
                        Kit.ShowToast("宝光初现，润泽通透")
                        Audio.Play("sparkle")
                    end
                    Audio.Loop("rub", 0.42)
                end
            end
        end,
        onMove = function(x, y, w, h)
            if not S or S.finishing then return end
            S.lastW, S.lastH = w, h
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
                    S.cursor = { x = hx, z = hz, y = surfaceYAt(hx, hz) }
                    local prev = S.prevPolish or { x = hx, z = hz }
                    local ddx, ddz = hx - prev.x, hz - prev.z
                    local dist = sqrt(ddx * ddx + ddz * ddz)
                    local nSub = max(1, min(5, floor(dist / 0.10 + 0.5)))
                    local changed = 0
                    for si = 1, nSub do
                        local f = si / nSub
                        changed = changed + S.cv:RubAt(prev.x + ddx * f, prev.z + ddz * f, 0.20, 0.24)
                    end
                    S.prevPolish = { x = hx, z = hz }
                    if changed > 0 and S.sparks and math.random() < 0.42 then
                        S.sparks:Emit(S.cv.node:LocalToWorld(Vector3(hx, 0.15, hz)), 2, { speed = 0.6, up = 0.22, life = 0.42 })
                    end
                    S.pol = S.cv:Polish()
                    if not S.polReady and S.pol >= 0.55 then
                        S.polReady = true
                        Audio.Play("meet")
                        refreshUI()
                    end
                    if S.pol >= 0.94 and not S.polMax then
                        S.polMax = true
                        S.polFinishT = 0.50
                        Kit.ShowToast("宝光初现，润泽通透")
                        Audio.Play("sparkle")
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
                S.prevCursor = nil
                Audio.Loop("grind", 0)
                if S.needIslandCheck then
                    S.needIslandCheck = false
                    flushIslands(S.lastW, S.lastH)
                end
                S.cv:Flush()
                S.stats = S.cv:Stats()
                local hx, hz = S.cv:FindHintPoint()
                S.hintX, S.hintZ = hx, hz
                S.cursor = nil
                refreshUI()
                if S.stats.progress >= AUTO_FINISH_AT then
                    Kit.ShowToast("雕件成型，转入抛光")
                    startPolish()
                end
            end
            if S.rubbing then
                S.rubbing = false
                S.prevPolish = nil
                S.cursor = nil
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
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = CAM_BASE, look = { 0, 0, -0.16 }, fov = 36, floor = "wood", floorY = -0.42, keyPos = { -2.6, 6.8, -3.4 } })

    local hueDef = JadeData.HUES[rough.hue] or JadeData.HUES.green
    local bodyCol = JadeData.BodyColor(rough.zhong or 0.6, rough.stone)
    local chipCol = {
        bodyCol[1] * 0.55 + hueDef.col[1] * 0.45,
        bodyCol[2] * 0.55 + hueDef.col[2] * 0.45,
        bodyCol[3] * 0.55 + hueDef.col[3] * 0.45,
    }

    local cv = CarveMesh.CreateCarving(root, rough, { toRough = matM, polish = 0.55, steps = 18, name = "Carving" })
    local sparks = Fx.Puffs.new(root, { max = 48, size = 0.12, color = { 1.0, 0.94, 0.72 }, additive = true, opacity = 0.92, drag = 2.0, gravity = 1.5 })
    local dust = Fx.Puffs.new(root, { max = 90, size = 0.16, color = { 0.92, 0.94, 0.9 }, additive = false, opacity = 0.75, drag = 2.6, gravity = 0.6 })
    local chips = Fx.Debris.new(root, { max = 44, size = 0.068, color = chipCol, floorY = -0.38 })
    local chunks = Fx.Debris.new(root, { max = 28, size = 0.14, color = { 0.88, 0.85, 0.78 }, floorY = -0.36 })

    S = {
        root = root,
        cv = cv,
        sparks = sparks,
        dust = dust,
        chips = chips,
        chunks = chunks,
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
        tool = "rough",
        samplerCache = {},
        projDirty = true,
        flushT = 0.0,
        evalT = 0.0,
        chiselCd = 0.0,
        biteHold = 0.0,
        shake = 0.0,
        time = 0.0,
        pops = {},
        totalDetached = 0,
    }
    if topbar and topbar.backBtn then
        if S.returnStage == "cabinet" then
            topbar.backBtn:SetText(S.returnTab == 2 and "库存" or "展柜")
        elseif S.returnStage == "crafthub" then
            topbar.backBtn:SetText("精工台")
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
        startCarve()
    elseif data.qaPhase == "polish" then
        S.cv:SetDesign(S.design, S.place, true)
        S.phase = "carve"
        S.stats = { progress = 1.0, carveQ = 1.0 }
        startPolish()
    end
    refreshUI()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.time = (S.time or 0) + dt
    if (S.chiselCd or 0) > 0 then S.chiselCd = max(0, S.chiselCd - dt) end
    if (S.biteHold or 0) > 0 then
        S.biteHold = max(0, S.biteHold - dt)
        if S.biteHold <= 0 then S.biting = false end
    end
    if S.pops and #S.pops > 0 then
        for i = #S.pops, 1, -1 do
            local p = S.pops[i]
            p.age = p.age + dt
            if p.age >= p.dur then table.remove(S.pops, i) end
        end
    end

    if S.phase == "design" then
        S.evalT = S.evalT + dt
        if S.evalPending and S.evalT >= 0.08 then
            S.evalPending = false
            S.evalT = 0.0
            evalDesign()
        end
    elseif S.phase == "carve" then
        if S.carving and S.cursor then
            applyCarveStep(S.cursor.x, S.cursor.z, dt, false, S.lastW, S.lastH)
            S.flushT = S.flushT + dt
            if S.flushT >= 0.075 then
                S.flushT = 0.0
                if S.needIslandCheck then
                    S.needIslandCheck = false
                    flushIslands(S.lastW, S.lastH)
                end
                S.cv:Flush()
                S.stats = S.cv:Stats()
                local hx, hz = S.cv:FindHintPoint()
                S.hintX, S.hintZ = hx, hz
                refreshUI()
                if S.stats.progress >= AUTO_FINISH_AT then
                    Kit.ShowToast("雕件成型，转入抛光")
                    startPolish()
                    return
                end
            end
        elseif S.stats and (S.stats.progress or 0) >= 0.85 and S.cv then
            S.cv:SetHeat(0.35 + 0.65 * (0.5 + 0.5 * sin(S.time * 5.2)))
        end
        if S.carving and S.stats and (S.stats.progress or 0) >= 0.85 and S.cv then
            S.cv:SetHeat(0.35 + 0.65 * (0.5 + 0.5 * sin(S.time * 5.2)))
        elseif (not S.stats or (S.stats.progress or 0) < 0.85) and S.cv and (S.cv.heat or 0) > 0 then
            S.cv:SetHeat(0.0)
        end
    elseif S.phase == "polish" then
        if (S.polFinishT or 0) > 0 then
            S.polFinishT = S.polFinishT - dt
            if S.polFinishT <= 0 then
                goReveal()
                return
            end
        end
    end

    if (S.shake or 0) > 0.001 then
        S.shake = max(0, S.shake - dt * 0.45)
        if Gfx.cameraNode then
            local k = S.shake
            Gfx.cameraNode.position = Vector3(
                CAM_BASE[1] + sin(S.time * 58.0) * k,
                CAM_BASE[2] + cos(S.time * 47.0) * k * 0.7,
                CAM_BASE[3]
            )
        end
    elseif Gfx.cameraNode and S.phase == "carve" then
        Gfx.cameraNode.position = Vector3(CAM_BASE[1], CAM_BASE[2], CAM_BASE[3])
    end

    if S.cv then S.cv:Update() end
    if S.sparks then S.sparks:Update(dt) end
    if S.dust then S.dust:Update(dt) end
    if S.chips then S.chips:Update(dt) end
    if S.chunks then S.chunks:Update(dt) end
end

function M.Exit()
    Task.Cancel("carveflip")
    Audio.Loop("saw", 0)
    Audio.Loop("grind", 0)
    Audio.Loop("rub", 0)
    if Gfx.cameraNode then
        Gfx.cameraNode.position = Vector3(CAM_BASE[1], CAM_BASE[2], CAM_BASE[3])
    end
    if S then
        if S.cv then S.cv:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.dust then S.dust:Destroy() end
        if S.chips then S.chips:Destroy() end
        if S.chunks then S.chunks:Destroy() end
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
        evalDesign = evalDesign,
        applyCarveStep = applyCarveStep,
        refreshUI = refreshUI,
    }
end

return M
