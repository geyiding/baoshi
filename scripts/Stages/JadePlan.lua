-- 翡翠取料设计：一料多件（最多4件，支持取镯出芯）、避裂吃绿、汇总估价直进水抛
local UI = require("urhox-libs/UI")
local Config = require("Config")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local Boulder = require("Jade/Boulder")
local Pick = require("Jade/Pick")
local Poly = require("Gem/Poly")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, goBtn, addBtn, delBtn, saveBtn
---@type table<integer, table>
local prodSlotBtns = {}
---@type table<integer, table>
local halfBtns = {}

local MAX_ITEMS = 4

local function isCarvePlan()
    return S ~= nil and S.items[1] ~= nil and S.items[1].kind == "carving"
end

local function shortVal(v)
    v = math.floor((tonumber(v) or 0) + 0.5)
    if v >= 100000000 then
        return (string.format("%.1f", v / 100000000):gsub("%.0$", "")) .. "亿"
    elseif v >= 100000 then
        return tostring(math.floor(v / 10000 + 0.5)) .. "万"
    elseif v >= 10000 then
        return (string.format("%.1f", v / 10000):gsub("%.0$", "")) .. "万"
    end
    return tostring(v)
end

local function totalPlannedCount()
    if not S or not S.halves then return 0 end
    local tot = 0
    for _, h in ipairs(S.halves) do tot = tot + #(h.items or {}) end
    return tot
end

local function isItemBlocked(it)
    return not it or it.conflict or not it.eval or it.eval.outOfBounds or it.eval.crackBlocked or it.eval.fit <= 0.985
end

local function totalBestValue()
    if not S or not S.halves then return 0 end
    local best = 0
    for _, h in ipairs(S.halves) do
        for _, b in pairs(h.bests or {}) do
            if b.e and not b.e.outOfBounds and not b.e.crackBlocked and (b.e.value or 0) > best then
                best = b.e.value
            end
        end
    end
    return best
end

local function calcScrapVal()
    local askRef = max(250, (S and S.rough and (S.rough.costPaid or S.rough.ask)) or 1000)
    return max(80, Config.RoundPrice(askRef * 0.08))
end

local function hasHalfBad(half)
    for _, it in ipairs((half and half.items) or {}) do
        if isItemBlocked(it) then
            return true
        end
    end
    return false
end

local function refreshHalfButtons()
    if not S or not S.halves then return end
    for idx, btn in ipairs(halfBtns) do
        local h = S.halves[idx]
        if h then
            local cnt = #(h.items or {})
            local bestV, anyCrackBlk = 0, false
            for _, b in pairs(h.bests or {}) do
                if b.e then
                    if not b.e.outOfBounds and not b.e.crackBlocked and b.e.value > bestV then
                        bestV = b.e.value
                    end
                    if b.e.crackBlocked and not b.e.outOfBounds then
                        anyCrackBlk = true
                    end
                end
            end
            local lbl
            if cnt == 0 and bestV <= 0 then
                lbl = h.label .. (anyCrackBlk and " (满裂)" or " (料薄)")
            elseif hasHalfBad(h) then
                lbl = string.format("%s (%d件!)", h.label, cnt)
            else
                lbl = string.format("%s (%d件)", h.label, cnt)
            end
            btn:SetText(lbl)
            btn:SetActive(S.activeIdx == idx, "gold")
        end
    end
end

local function refreshConflicts()
    if not S or not S.halves then return false end
    local anyBad = false
    for _, half in ipairs(S.halves) do
        local nVec = half.cut.n
        for i, it in ipairs(half.items) do
            local conflict = false
            for j, other in ipairs(half.items) do
                if i ~= j and not Pick.CanCoexist(it, other, nVec) then
                    conflict = true
                    break
                end
            end
            it.conflict = conflict
            if isItemBlocked(it) then
                anyBad = true
            end
        end
    end
    return not anyBad
end

local function updateActionState()
    if not S then return end
    local allOk = refreshConflicts()
    local totalVal, totalCount, carveCount, shapeCount = 0, 0, 0, 0
    for _, half in ipairs(S.halves or {}) do
        for _, it in ipairs(half.items or {}) do
            totalCount = totalCount + 1
            totalVal = totalVal + (it.eval and it.eval.value or 0)
            if it.kind == "carving" then
                carveCount = carveCount + 1
            else
                shapeCount = shapeCount + 1
            end
        end
    end
    S.totalVal = totalVal
    S.totalCount = totalCount

    local active = S.items[S.sel]
    local order = S.prodOrder or { "bangle", "buckle", "cabochon", "carving" }
    for idx, btn in ipairs(prodSlotBtns) do
        local pk = order[idx]
        btn:SetActive((active and pk and active.kind == pk) == true, "gold")
    end
    refreshHalfButtons()
    local bestPossible = totalBestValue()
    local scrapMode = (bestPossible <= 0) and (not allOk or totalCount == 0)
    S.scrapMode = scrapMode
    if saveBtn then
        saveBtn:SetVisible(not scrapMode)
    end
    if addBtn then
        addBtn:SetDisabled(#S.items >= MAX_ITEMS or isCarvePlan())
    end
    if delBtn then
        delBtn:SetDisabled((bestPossible > 0 and totalCount <= 1) or #S.items == 0)
    end
    if goBtn then
        if scrapMode then
            goBtn:SetDisabled(false)
            goBtn:SetText("回收碎料")
        else
            goBtn:SetDisabled(not allOk or totalCount == 0)
            if carveCount > 0 and shapeCount > 0 then
                goBtn:SetText(string.format("先雕后磨(%d)", totalCount))
            elseif carveCount > 0 then
                goBtn:SetText(string.format("去雕刻(%d)", carveCount))
            else
                goBtn:SetText(string.format("去成型(%d)", shapeCount))
            end
        end
    end
end

local function updateItemEval(idx)
    if not S then return end
    local it = S.items[idx]
    if not it then
        updateActionState()
        return
    end
    it.M = Pick.PickMatrix(it.kind, S.cut.n, it.f, it.rotA or 0.0)
    it.eval = Pick.EvalPick(S.rough, S.fieldB, it.kind, it.M)
    updateActionState()
end

local function refreshProdLabels()
    if not S or not S.bests then return end
    local order = S.prodOrder or { "bangle", "buckle", "cabochon", "carving" }
    local bestKind, bestV = nil, 0
    for _, k in ipairs(order) do
        local b = S.bests[k]
        local v = b and b.e and b.e.value or 0
        if v > bestV then bestV = v; bestKind = k end
    end
    for idx, k in ipairs(order) do
        local btn = prodSlotBtns[idx]
        local b = S.bests[k]
        local info = JadeData.PRODUCTS[k]
        local v = b and b.e and b.e.value or 0
        if btn and info then
            btn:SetVisible((not S.lockProduct) or (k == S.preferKind))
            if v > 0 then
                local star = (k == bestKind) and "★" or ""
                btn:SetText(string.format("%s%s%s", info.name, star, shortVal(v)))
            else
                local cBlk = b and b.e and b.e.crackBlocked and not b.e.outOfBounds
                btn:SetText(info.name .. (cBlk and "跨裂" or "料薄"))
            end
        end
    end
end

local function switchHalf(idx)
    if not S or not S.halves or not S.halves[idx] then return end
    S.activeIdx = idx
    local h = S.halves[idx]
    S.fieldB = h.field
    S.cut = h.cut
    S.bests = h.bests
    S.items = h.items
    S.sel = (#h.items > 0) and 1 or 0
    S.stoneNode = h.node
    S.dragging = false
    for i, node in ipairs(S.stoneNodes or {}) do
        if node then node:SetDeepEnabled(i == idx) end
    end
    refreshProdLabels()
    updateActionState()
end

local function selectProduct(kind)
    if not S then return end
    if S.lockProduct and S.preferKind and kind ~= S.preferKind then return end
    local idx = S.sel or 1
    local it = S.items[idx]
    if not it then
        local b = S.bests and S.bests[kind]
        local f0 = (b and b.f) and V(b.f.x, b.f.y, b.f.z) or Poly.Scale3(S.cut.n, S.cut.d)
        S.items[1] = { kind = kind, f = f0, rotA = 0.0, M = nil, eval = nil, conflict = false }
        S.sel = 1
        updateItemEval(1)
        return
    end
    if kind == "carving" and #S.items > 1 then
        -- 雕件因色走刀，此半料只出一件
        S.items = { it }
        if S.halves and S.halves[S.activeIdx] then
            S.halves[S.activeIdx].items = S.items
        end
        S.sel = 1
        idx = 1
        Kit.ShowToast("此半料改为专雕 1 件")
    end
    it.kind = kind
    if idx == 1 then
        local b = S.bests and S.bests[kind]
        if b and b.f then
            it.f = V(b.f.x, b.f.y, b.f.z)
        else
            it.f = Poly.Scale3(S.cut.n, S.cut.d)
        end
    end
    updateItemEval(idx)
end

local function addPiece()
    if not S or #S.items >= MAX_ITEMS then
        Kit.ShowToast("单半料最多规划 4 件", true)
        return
    end
    if isCarvePlan() then
        Kit.ShowToast("雕件单半只出一件，先换回其他形制", true)
        return
    end
    local spot, pickKind = nil, nil
    local tryOrder = {}
    if S.lockProduct and S.preferKind then
        tryOrder[1] = S.preferKind
    else
        for _, k in ipairs(S.prodOrder or { "bangle", "buckle", "cabochon" }) do
            if k ~= "bangle" and k ~= "carving" then tryOrder[#tryOrder + 1] = k end
        end
        tryOrder[#tryOrder + 1] = "bangle"
    end
    for _, k in ipairs(tryOrder) do
        local res = Pick.FindFreeSpot(S.rough, S.fieldB, S.cut, k, S.items)
        if res then
            spot, pickKind = res, k
            break
        end
    end
    if not spot then
        Kit.ShowToast("此半切面空间不足，可切另一半或换形制", true)
        return
    end
    S.items[#S.items + 1] = {
        kind = pickKind,
        f = spot.f,
        rotA = 0.0,
        M = spot.M,
        eval = spot.e,
        conflict = false,
    }
    S.sel = #S.items
    Audio.Play("pop", 0.7)
    updateActionState()
    Kit.ShowToast(string.format("%s添一件%s（第%d件）", S.halves[S.activeIdx].label, JadeData.PRODUCTS[pickKind].name, S.sel))
end

local function removePiece()
    if not S or #S.items == 0 then return end
    if totalBestValue() > 0 and totalPlannedCount() <= 1 then return end
    table.remove(S.items, S.sel)
    S.sel = (#S.items > 0) and max(1, min(#S.items, S.sel)) or 0
    Audio.Play("click", 0.6)
    updateActionState()
end

local function hitCutPlane(x, y, w, h)
    if not S then return nil end
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray then return nil end
    ---@type Vector3
    local o = S.stoneNode:WorldToLocal(ray.origin)
    ---@type Vector3
    local p1 = S.stoneNode:WorldToLocal(ray.origin + ray.direction)
    ---@type Vector3
    local d = p1 - o
    local n = S.cut.n
    local den = n.x * d.x + n.y * d.y + n.z * d.z
    if math.abs(den) < 1e-4 then return nil end
    local num = S.cut.d - (n.x * o.x + n.y * o.y + n.z * o.z)
    local t = num / den
    if t <= 0 then return nil end
    return V(o.x + d.x * t, o.y + d.y * t, o.z + d.z * t)
end

local function saveRemainingAndLeave(silent)
    if not S then return end
    if not S.committed and not S.scrapMode and S.rough and S.origCut and not S.slabId and totalBestValue() > 0 then
        local slab = Store.AddJadeSlab(S.rough, S.origCut, totalBestValue(), { usedB = S.usedB, usedA = S.usedA })
        if slab then
            S.slabId = slab.id
            Store.Flush()
            if not silent then Kit.ShowToast("切料已暂存") end
        end
    elseif S.slabId and not silent then
        Kit.ShowToast("切料保留在库中")
    end
    local dest = S.returnStage or "workshop"
    local tab = S.returnTab
    App.Goto(dest, tab and { tab = tab } or {})
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() saveRemainingAndLeave(true) end,
    }

    local row = {}
    prodSlotBtns = {}
    for idx = 1, 4 do
        local b = Kit.Btn {
            text = "形制",
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            flexShrink = 1,
            minWidth = 0,
            height = 44,
            paddingHorizontal = 0,
            fontSize = 10,
            onClick = function()
                if not S or not S.prodOrder then return end
                local pk = S.prodOrder[idx]
                if pk then selectProduct(pk) end
            end,
        }
        prodSlotBtns[idx] = b
        row[#row + 1] = b
    end

    addBtn = Kit.Btn {
        text = "+添件",
        variant = "gold",
        width = 68,
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12,
        onClick = addPiece,
    }

    delBtn = Kit.Btn {
        text = "删件",
        variant = "secondary",
        width = 56,
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12,
        disabled = true,
        onClick = removePiece,
    }

    saveBtn = Kit.Btn {
        text = "暂存",
        variant = "secondary",
        width = 56,
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12,
        onClick = function() saveRemainingAndLeave(false) end,
    }

    halfBtns = {}
    for i = 1, 2 do
        local hb = Kit.Btn {
            text = i == 1 and "半料甲" or "半料乙",
            variant = "secondary",
            width = 132,
            height = 32,
            paddingHorizontal = 4,
            fontSize = 11.5,
            onClick = function() switchHalf(i) end,
        }
            halfBtns[i] = hb
        end
    local halfSwitchRow = UI.Panel {
        position = "absolute",
        left = 0,
        right = 0,
        top = 98,
        flexDirection = "row",
        justifyContent = "center",
        gap = 10,
        pointerEvents = "box-none",
        children = halfBtns,
    }

    goBtn = Kit.Btn {
        text = "去成型(1)",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 6,
        onClick = function()
            if not S then return end
            if S.scrapMode then
                local sv = calcScrapVal()
                Economy.AddMoney(sv, "碎料回收")
                if S.slabId then Store.RemoveJadeSlab(S.slabId) end
                S.committed = true
                Store.MarkDirty()
                Audio.Play("coin")
                Kit.RefreshChrome()
                Kit.ShowToast(string.format("碎料回收 +%s金", Kit.FmtMoney(sv)))
                App.Goto(S.returnStage or "workshop", S.returnTab and { tab = S.returnTab } or {})
                return
            end
            if not refreshConflicts() then
                Kit.ShowToast("两半中有取料出界、跨裂或重叠，请调整", true)
                return
            end
            local carveQueue, shapeItems = {}, {}
            local plannedB, plannedA = false, false
            for _, half in ipairs(S.halves or {}) do
                if #(half.items or {}) > 0 then
                    if half.key == "B" then plannedB = true elseif half.key == "A" then plannedA = true end
                end
                for _, it in ipairs(half.items or {}) do
                    local entry = { kind = it.kind, M = it.M, eval = it.eval }
                    if it.kind == "carving" then
                        carveQueue[#carveQueue + 1] = entry
                    else
                        shapeItems[#shapeItems + 1] = entry
                    end
                end
            end
            if #carveQueue == 0 and #shapeItems == 0 then
                Kit.ShowToast("两半料均未选定可取成品", true)
                return
            end
            S.committed = true
            local newUsedB = S.usedB or plannedB
            local newUsedA = S.usedA or plannedA
            if S.slabId then
                local kept = Store.MarkJadeSlabHalves(S.slabId, newUsedB, newUsedA)
                Store.Flush()
                if kept then Kit.ShowToast("未用半料已保留") end
            elseif S.rough and S.origCut and not (newUsedB and newUsedA) then
                local remVal = 0
                for _, half in ipairs(S.halves or {}) do
                    if #(half.items or {}) == 0 then
                        for _, b in pairs(half.bests or {}) do
                            if b.e and not b.e.outOfBounds and not b.e.crackBlocked and b.e.value > remVal then
                                remVal = b.e.value
                            end
                        end
                    end
                end
                if remVal > 0 and Store.AddJadeSlab(S.rough, S.origCut, remVal, { usedB = newUsedB, usedA = newUsedA }) then
                    Store.Flush()
                    Kit.ShowToast("未用半料已暂存")
                end
            end
            if #carveQueue > 0 then
                local c1 = carveQueue[1]
                local rest = {}
                for i = 2, #carveQueue do rest[#rest + 1] = carveQueue[i] end
                App.Goto("jadecarve", {
                    rough = S.rough,
                    M = c1.M,
                    eval = c1.eval,
                    pendingCarves = (#rest > 0) and rest or nil,
                    pendingShape = (#shapeItems > 0) and { rough = S.rough, items = shapeItems } or nil,
                    returnStage = S.returnStage,
                    returnTab = S.returnTab,
                })
                return
            end
            local mainIt = shapeItems[1]
            App.Goto("jadeshape", {
                rough = S.rough,
                kind = mainIt.kind,
                M = mainIt.M,
                eval = mainIt.eval,
                items = shapeItems,
            })
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 3, 2)
            local tot = S.totalCount or #S.items
            local subTitle = tot > 1
                and string.format("切面取料 · 共%d件 · 估总 %s 金", tot, Kit.FmtMoney(S.totalVal or 0))
                or "切面取料 · 拖动避裂或切换另一半"
            Draw.TextFit(vg, w * 0.5, 80, subTitle, w - 36, 13, C.text2, "c", "m", "serif", "bold", 0.8)

            -- 同屏绘制当前半料全部规划金圈（紧贴切面微外偏，彻底消除视角差）
            if S.cut and S.stoneNode then
                local u, v = Pick.FaceBasis(S.cut.n)
                local n3 = S.cut.n
                local uvVec = Vector3(u.x, u.y, u.z)
                local vvVec = Vector3(v.x, v.y, v.z)

                for idx, it in ipairs(S.items) do
                    local isSel = (idx == S.sel)
                    local loops = Pick.Outline(it.kind)
                    local mm = JadeData.PRODUCTS[it.kind].mm
                    local sc = mm / Pick.JADE_UNIT_MM
                    local base = Vector3(it.f.x - n3.x * 0.008, it.f.y - n3.y * 0.008, it.f.z - n3.z * 0.008)

                    local ringCol = isSel and C.gold or { 196, 152, 88 }
                    if isItemBlocked(it) then
                        ringCol = C.danger
                    elseif it.eval and it.eval.cracked then
                        ringCol = C.warn
                    end

                    for _, L in ipairs(loops) do
                        nvgBeginPath(vg)
                        for i, pt in ipairs(L) do
                            local lp = base + uvVec * (pt[1] * sc) + vvVec * (pt[2] * sc)
                            local wp = S.stoneNode:LocalToWorld(lp)
                            local sx, sy = Kit.WorldToCanvas(wp, w, h)
                            if sx and sy then
                                if i == 1 then nvgMoveTo(vg, sx, sy) else nvgLineTo(vg, sx, sy) end
                            end
                        end
                        nvgClosePath(vg)
                        nvgStrokeColor(vg, Theme.Nvg(ringCol, isSel and 245 or 175))
                        nvgStrokeWidth(vg, isSel and 3.0 or 1.8)
                        nvgStroke(vg)
                    end

                    if #S.items > 1 then
                        local wpC = S.stoneNode:LocalToWorld(base)
                        local cx, cy = Kit.WorldToCanvas(wpC, w, h)
                        if cx and cy then
                            Draw.Text(vg, cx, cy, tostring(idx), 12, isSel and C.gold or C.paper, "c", "m", "serif", "bold")
                        end
                    end
                end
            end

            -- 4 项实时评估牌（展示当前选中件）
            local active = S.items[S.sel]
            local e = active and active.eval
            local cardY = h - 196
            Draw.PlaqueBox(vg, 16, cardY, w - 32, 58, 10)
            if e then
                local cw = JadeData.ColorWord(S.rough.hue, e.green, S.rough.stone)
                local cleanW
                if e.crackBlocked then
                    cleanW = (e.majorCracks or 0) > 0 and "跨大裂" or "素面忌裂"
                else
                    cleanW = (e.words and e.words.clean)
                        or ((e.cotton or 0) < 0.06 and "无棉" or "略带棉")
                end
                local badFit = isItemBlocked(active)
                local fitW = active.conflict and "重叠"
                    or ((e.outOfBounds or e.fit <= 0.985) and "出界"
                    or (e.crackBlocked and "禁摆" or "满框"))
                local valW = (e.value > 0 and not badFit) and Kit.FmtMoney(e.value, "金") or "调整"
                local vals = { { cw, "色相" }, { cleanW, "净度" }, { fitW, "吃料" }, { valW, "单件" } }
                local colW = (w - 32) / 4
                for i, item in ipairs(vals) do
                    local cx = 16 + colW * (i - 0.5)
                    local badClean = e.cracked or (e.dirt or 0) >= 0.16 or (e.moss or 0) >= 0.24
                    local vc = (i == 2 and (e.crackBlocked and C.danger or (badClean and C.warn))) or ((i == 3 and badFit) and C.danger) or C.gold
                    Draw.TextFit(vg, cx, cardY + 21, item[1], colW - 8, 13.5, vc, "c", "m", "serif", "bold")
                    Draw.Text(vg, cx, cardY + 41, item[2], 11, C.text2, "c", "m", "serif")
                end
            else
                Draw.TextFit(vg, w * 0.5, cardY + 29, "此半料暂未规划 · 点「+添一件」或切另一半", w - 48, 12, C.text2, "c", "m", "serif")
            end
        end,
        onDown = function(x, y, w, h)
            if not S or #S.items == 0 then return end
            local p = hitCutPlane(x, y, w, h)
            if not p then return end
            local u, v = Pick.FaceBasis(S.cut.n)
            local pickIdx, pickArea = S.sel or 1, 1e9
            for idx, it in ipairs(S.items) do
                local dfx, dfy, dfz = p.x - it.f.x, p.y - it.f.y, p.z - it.f.z
                local du = dfx * u.x + dfy * u.y + dfz * u.z
                local dv = dfx * v.x + dfy * v.y + dfz * v.z
                local dist = sqrt(du * du + dv * dv)
                local fp = Pick.Footprint(it.kind)
                local hit = dist <= fp.rOut * 1.15 and (fp.rIn <= 0 or dist >= fp.rIn * 0.88)
                if hit and fp.rOut < pickArea then
                    pickArea = fp.rOut
                    pickIdx = idx
                end
            end
            S.sel = pickIdx
            updateActionState()
            local it = S.items[S.sel]
            if not it then return end
            S.dragging = true
            S.lastValidF = (not isItemBlocked(it)) and V(it.f.x, it.f.y, it.f.z) or nil
            S.dragOffset = V(it.f.x - p.x, it.f.y - p.y, it.f.z - p.z)
        end,
        onMove = function(x, y, w, h)
            if not S or not S.dragging then return end
            local p = hitCutPlane(x, y, w, h)
            if p then
                local it = S.items[S.sel]
                if not it then return end
                local nx = p.x + S.dragOffset.x
                local ny = p.y + S.dragOffset.y
                local nz = p.z + S.dragOffset.z
                local R = (S.fieldB and S.fieldB.R0 or 0.95) * 0.92
                local c0 = Poly.Scale3(S.cut.n, S.cut.d)
                local dx, dy, dz = nx - c0.x, ny - c0.y, nz - c0.z
                local dl = sqrt(dx * dx + dy * dy + dz * dz)
                if dl > R then
                    local k = R / dl
                    nx, ny, nz = c0.x + dx * k, c0.y + dy * k, c0.z + dz * k
                end
                it.f = V(nx, ny, nz)
                updateItemEval(S.sel)
            end
        end,
        onUp = function()
            if S then
                if S.dragging then
                    local it = S.items[S.sel]
                    if it and it.eval and it.eval.crackBlocked and S.lastValidF then
                        local isMaj = (it.eval.majorCracks or 0) > 0
                        it.f = V(S.lastValidF.x, S.lastValidF.y, S.lastValidF.z)
                        updateItemEval(S.sel)
                        Audio.Play("tink", 0.7)
                        Kit.ShowToast(isMaj and "主裂贯穿不可跨放，已回退" or "素面忌裂，请避开或改雕件", true)
                    end
                end
                S.dragging = false
                S.lastValidF = nil
            end
        end,
    }

    page = UI.Panel {
        id = "jadePlanPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            halfSwitchRow,
            UI.Panel {
                position = "absolute",
                left = 14,
                right = 14,
                bottom = 24,
                gap = 8,
                pointerEvents = "box-none",
                children = {
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = row },
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { addBtn, delBtn, saveBtn, goBtn } },
                },
            },
        },
    }
    M.page = page
    return page
end

local function alignOutNorm(outNorm)
    local dot = outNorm.z * -1.0
    if dot < -0.9995 then
        local ax = math.abs(outNorm.y) < 0.9 and Vector3.UP or Vector3.RIGHT
        local perp = outNorm:CrossProduct(ax):Normalized()
        return Quaternion(180, perp)
    end
    local q = Quaternion()
    q:FromRotationTo(outNorm, Vector3(0, 0, -1))
    return q
end

function M.Enter(data)
    data = data or {}
    local rough = data.rough
    if not rough then
        rough = JadeData.MakeJadeRough(421, { zhong = 0.78, hue = "green", colorAmt = 0.72 })
    end

    local usedB = (data.usedB == true)
    local usedA = (data.usedA == true)
    local cutB
    if data.cut and type(data.cut.n) == "table" then
        local cn = data.cut.n
        cutB = { n = V(cn.x or cn[1] or 0, cn.y or cn[2] or 0, cn.z or cn[3] or 1), d = tonumber(data.cut.d) or 0 }
    else
        cutB = { n = V(0, 0, 1), d = -0.04 }
    end

    local fieldB = data.fieldB
    if not fieldB and not usedB then
        fieldB = Boulder.BuildBoulderField(rough)
        fieldB:ClipPlane(cutB.n.x, cutB.n.y, cutB.n.z, cutB.d, false)
    end

    local fieldA = data.fieldA
    local cutA = data.cutA
    if not cutA then
        cutA = { n = V(-cutB.n.x, -cutB.n.y, -cutB.n.z), d = -cutB.d }
    end
    if not fieldA and not usedA then
        fieldA = Boulder.BuildBoulderField(rough)
        fieldA:ClipPlane(cutB.n.x, cutB.n.y, cutB.n.z, cutB.d, true)
    end

    local bestsB = data.bests or (fieldB and Pick.BestPlacements(rough, fieldB, cutB)) or {}
    if fieldB and not bestsB.carving then
        bestsB.carving = Pick.BestPlacement(rough, fieldB, cutB, "carving")
    end
    local bestsA = data.bestsA or (fieldA and Pick.BestPlacements(rough, fieldA, cutA)) or {}
    if fieldA and not bestsA.carving then
        bestsA.carving = Pick.BestPlacement(rough, fieldA, cutA, "carving")
    end

    local w, h = App.w or 390, App.h or 844
    local aspect = max(0.42, w / max(1, h))
    local fov = 26.0
    local tanH = math.tan(math.rad(fov * 0.5))
    local r0 = max(fieldB.R0 or 0.95, fieldA.R0 or 0.95)
    local distW = (r0 * 1.16) / (tanH * aspect)
    local distH = (r0 * 1.18) / (tanH * 0.48)
    local dist = max(9.2, min(14.5, max(distW, distH)))
    local halfH = dist * tanH
    local camY = -halfH * (30.0 / (h * 0.5))

    local root = Gfx.scene:CreateChild("JadePlanStage")
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, camY, -dist }, look = { 0, camY, 0 }, fov = fov, floor = false, fogStart = 20, fogEnd = 42 })

    local bMat = JadeMat.BoulderMaterial(rough, { revealCore = true })
    local prodOrder = JadeData.PlanProductsForStone(rough.stone)

    local preferKind = data.preferKind
    local lockProduct = (data.lockProduct == true and preferKind ~= nil)
    local function makeHalf(halfKey, label, nameKey, field, cut, bests)
        local node = root:CreateChild(nameKey)
        local outNorm = Vector3(-cut.n.x, -cut.n.y, -cut.n.z)
        node.rotation = alignOutNorm(outNorm)
        node.position = Vector3(0, 0, -cut.d)
        Boulder.AttachBoulder(field, node, bMat)

        local defKind, bestV = nil, 0
        if preferKind then
            local pb = bests[preferKind]
            if pb and pb.e and pb.e.value > 0 and not pb.e.outOfBounds and not pb.e.crackBlocked then
                defKind = preferKind
            end
        end
        if not defKind and not lockProduct then
            for _, k in ipairs(prodOrder) do
                local b = bests[k]
                if k ~= "carving" and b and b.e and b.e.value > bestV and not b.e.outOfBounds and not b.e.crackBlocked then
                    bestV = b.e.value
                    defKind = k
                end
            end
        end
        local items = {}
        if defKind and bests[defKind] and bests[defKind].f then
            local bf = bests[defKind].f
            local it = { kind = defKind, f = V(bf.x, bf.y, bf.z), rotA = 0.0, M = nil, eval = nil, conflict = false }
            it.M = Pick.PickMatrix(it.kind, cut.n, it.f, 0.0)
            it.eval = Pick.EvalPick(rough, field, it.kind, it.M)
            if not it.eval.outOfBounds and not it.eval.crackBlocked and it.eval.value > 0 then
                items[1] = it
            end
        end
        return {
            key = halfKey,
            label = label,
            node = node,
            field = field,
            cut = cut,
            bests = bests,
            items = items,
        }
    end

    local halves, stoneNodes = {}, {}
    if not usedB and fieldB then
        local hB = makeHalf("B", "半料甲", "HalfB", fieldB, cutB, bestsB)
        halves[#halves + 1] = hB
        stoneNodes[#stoneNodes + 1] = hB.node
    end
    if not usedA and fieldA then
        local hA = makeHalf("A", "半料乙", "HalfA", fieldA, cutA, bestsA)
        halves[#halves + 1] = hA
        stoneNodes[#stoneNodes + 1] = hA.node
    end
    for idx, hb in ipairs(halfBtns) do
        local h = halves[idx]
        hb:SetVisible(h ~= nil)
    end
    local initIdx = 1
    if #halves > 1 then
        if preferKind then
            for idx, h in ipairs(halves) do
                if h.items[1] and h.items[1].kind == preferKind then initIdx = idx; break end
            end
        elseif #halves[1].items == 0 and #halves[2].items > 0 then
            initIdx = 2
        end
    end

    S = {
        root = root,
        rough = rough,
        slabId = data.slabId,
        preferKind = preferKind,
        lockProduct = lockProduct,
        origCut = cutB,
        usedB = usedB,
        usedA = usedA,
        returnStage = data.returnStage,
        returnTab = data.returnTab,
        committed = false,
        prodOrder = prodOrder,
        halves = halves,
        stoneNodes = stoneNodes,
        activeIdx = initIdx,
        stoneNode = halves[initIdx] and halves[initIdx].node,
        fieldB = halves[initIdx] and halves[initIdx].field,
        cut = halves[initIdx] and halves[initIdx].cut,
        bests = halves[initIdx] and halves[initIdx].bests,
        items = (halves[initIdx] and halves[initIdx].items) or {},
        sel = 1,
        totalVal = 0,
        totalCount = 0,
    }
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText(S.returnStage == "crafthub" and "精工台" or "工坊")
    end
    switchHalf(initIdx)
    Kit.RefreshChrome()
end

function M.Update(dt)
    if S and S.fieldB then
        S.fieldB:RebuildDirty(4)
    end
end

function M.Exit()
    if S then
        for _, h in ipairs(S.halves or {}) do
            if h.field then h.field:Destroy() end
        end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M._GetQa()
    return {
        S = S,
        goBtn = goBtn,
        addBtn = addBtn,
        delBtn = delBtn,
        halfBtns = halfBtns,
        prodSlotBtns = prodSlotBtns,
        switchHalf = switchHalf,
        selectProduct = selectProduct,
        updateItemEval = updateItemEval,
        refreshConflicts = refreshConflicts,
        isItemBlocked = isItemBlocked,
    }
end

return M
