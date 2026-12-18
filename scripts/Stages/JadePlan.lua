-- 翡翠取料设计（单片取料）：下方形制直点添加、金圈右上×快捷删除、避裂调位直进成型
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
local BeadData = require("Data/BeadData")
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
local page, topbar, goBtn, clearBtn, saveBtn, beadBtn
---@type table<integer, table>
local prodSlotBtns = {}

local MAX_ITEMS = 24
local MAX_RECOMMEND_ITEMS = 10

local function isCarvePlan()
    if not S then return false end
    for _, it in ipairs(S.items or {}) do
        if it.kind == "carving" then return true end
    end
    return false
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

local function isItemBlocked(it)
    return not it or it.conflict or not it.eval or it.eval.outOfBounds or it.eval.crackBlocked or it.eval.fit <= 0.985
end

local function bestSingleValue()
    if not S or not S.bests then return 0 end
    local best = 0
    for _, b in pairs(S.bests) do
        if b.e and not b.e.outOfBounds and not b.e.crackBlocked and (b.e.value or 0) > best then
            best = b.e.value
        end
    end
    return best
end

local function calcScrapVal()
    local askRef = max(250, (S and S.rough and (S.rough.costPaid or S.rough.ask)) or 1000)
    return max(80, Config.RoundPrice(askRef * 0.08))
end

local function refreshConflicts()
    if not S or not S.cut then return false end
    local anyBad = false
    local nVec = S.cut.n
    for i, it in ipairs(S.items or {}) do
        local conflict = false
        for j, other in ipairs(S.items) do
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
    return not anyBad
end

local function refreshProdLabels()
    if not S or not S.bests then return end
    local order = S.prodOrder or { "bangle", "buckle", "cabochon", "carving" }
    local counts, sumVals = {}, {}
    for _, it in ipairs(S.items or {}) do
        counts[it.kind] = (counts[it.kind] or 0) + 1
        sumVals[it.kind] = (sumVals[it.kind] or 0) + (it.eval and it.eval.value or 0)
    end
    local bestKind, bestV = nil, 0
    for _, k in ipairs(order) do
        local b = S.bests[k]
        local v = (b and b.e and not b.e.outOfBounds and not b.e.crackBlocked) and (b.e.value or 0) or 0
        if v > bestV then bestV = v; bestKind = k end
    end
    S.prodPrices = {}
    for idx, k in ipairs(order) do
        local btn = prodSlotBtns[idx]
        local b = S.bests[k]
        local info = JadeData.PRODUCTS[k]
        local v = (b and b.e and not b.e.outOfBounds and not b.e.crackBlocked) and (b.e.value or 0) or 0
        local vis = (not S.lockProduct) or (k == S.preferKind)
        local cnt = counts[k] or 0
        local avgV = (cnt > 0) and floor((sumVals[k] or 0) / cnt + 0.5) or 0
        S.prodPrices[idx] = { visible = vis, v = v, avgV = avgV, isBest = (k == bestKind), cnt = cnt }
        if btn and info then
            btn:SetVisible(vis)
            btn:SetDisabled(v <= 0)
            if v <= 0 then
                local cBlk = b and b.e and b.e.crackBlocked and not b.e.outOfBounds
                btn:SetText(info.name .. (cBlk and "·裂" or "·薄"))
                btn:SetActive(false, "gold")
            else
                if cnt > 0 then
                    btn:SetText(string.format("+%s×%d", info.name, cnt))
                else
                    local star = (k == bestKind) and "★" or ""
                    btn:SetText(string.format("+%s%s", info.name, star))
                end
                local active = S.items[S.sel]
                btn:SetActive((active and active.kind == k) == true, "gold")
            end
        end
    end

    if beadBtn then
        local beadB = S.bests and S.bests.bead
        local beadV = (beadB and beadB.e and not beadB.e.outOfBounds and not beadB.e.crackBlocked) and (beadB.e.value or 0) or 0
        local beadCnt = counts.bead or 0
        beadBtn:SetVisible(not S.scrapMode and not S.lockProduct)
        beadBtn:SetDisabled(beadV <= 0)
        if beadV <= 0 then
            local cBlk = beadB and beadB.e and beadB.e.crackBlocked and not beadB.e.outOfBounds
            beadBtn:SetText("车珠·" .. (cBlk and "裂" or "薄"))
            beadBtn:SetActive(false, "jade")
        else
            beadBtn:SetText(beadCnt > 0 and string.format("+车珠×%d", beadCnt) or "+车珠")
            local active = S.items[S.sel]
            beadBtn:SetActive((active and active.kind == "bead") == true, "gold")
        end
    end
end

local function updateActionState()
    if not S then return end
    local allOk = refreshConflicts()
    local totalVal, totalCount, carveCount, shapeCount, beadCount = 0, 0, 0, 0, 0
    for _, it in ipairs(S.items or {}) do
        totalCount = totalCount + 1
        totalVal = totalVal + (it.eval and it.eval.value or 0)
        if it.kind == "carving" then
            carveCount = carveCount + 1
        elseif it.kind == "bead" then
            beadCount = beadCount + 1
        else
            shapeCount = shapeCount + 1
        end
    end
    S.totalVal = totalVal
    S.totalCount = totalCount

    local bestPossible = bestSingleValue()
    local scrapMode = (bestPossible <= 0) and (not allOk or totalCount == 0)
    S.scrapMode = scrapMode
    refreshProdLabels()
    if saveBtn then
        saveBtn:SetVisible(not scrapMode)
    end
    if clearBtn then
        clearBtn:SetVisible(not scrapMode)
        clearBtn:SetText(totalCount > 0 and "清空" or "推荐")
        clearBtn:SetDisabled(false)
    end
    if goBtn then
        if scrapMode then
            goBtn:SetDisabled(false)
            goBtn:SetText("回收碎料")
        else
            goBtn:SetDisabled(not allOk or totalCount == 0)
            if carveCount > 0 and beadCount > 0 then
                goBtn:SetText(string.format("雕刻+%d珠", beadCount))
            elseif carveCount > 0 then
                goBtn:SetText(string.format("去雕刻(%d)", carveCount))
            elseif shapeCount > 0 and beadCount > 0 then
                goBtn:SetText(string.format("成型(%d)+%d珠", shapeCount, beadCount))
            elseif shapeCount > 0 then
                goBtn:SetText(string.format("去成型(%d)", shapeCount))
            elseif beadCount > 0 then
                goBtn:SetText(string.format("去车珠(%d)", beadCount))
            else
                goBtn:SetText("去成型(0)")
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

local function makePlannedEntry(kind, rough, fieldB, cut, bests, existingItems)
    if not existingItems or #existingItems == 0 then
        local b = bests and bests[kind]
        if b and b.f and b.e and not b.e.outOfBounds and not b.e.crackBlocked and (b.e.fit or 0) > 0.985 and (b.e.value or 0) > 0 then
            return {
                kind = kind,
                f = V(b.f.x, b.f.y, b.f.z),
                rotA = 0.0,
                M = b.M or Pick.PickMatrix(kind, cut.n, b.f, 0.0),
                eval = b.e,
                conflict = false,
            }
        end
    end
    local spot = Pick.FindFreeSpot(rough, fieldB, cut, kind, existingItems or {})
    if not spot then return nil end
    return {
        kind = kind,
        f = V(spot.f.x, spot.f.y, spot.f.z),
        rotA = 0.0,
        M = spot.M,
        eval = spot.e,
        conflict = false,
    }
end

local function addOrPlaceProduct(kind)
    if not S or not kind then return end
    if S.lockProduct and S.preferKind and kind ~= S.preferKind then return end
    local info = JadeData.PRODUCTS[kind]
    if not info then return end

    if kind == "carving" then
        if isCarvePlan() then
            Kit.ShowToast("雕件单片只出一件")
            return
        end
        local prevNonBead = 0
        local keptBeads = {}
        for _, it in ipairs(S.items or {}) do
            if it.kind == "bead" then
                keptBeads[#keptBeads + 1] = it
            else
                prevNonBead = prevNonBead + 1
            end
        end
        local entry = makePlannedEntry("carving", S.rough, S.fieldB, S.cut, S.bests, {})
        if not entry then
            Kit.ShowToast("此片暂不适合雕刻", true)
            return
        end
        S.items = { entry }
        for _, bk in ipairs(keptBeads) do
            if Pick.CanCoexist(entry, bk, S.cut.n) then
                S.items[#S.items + 1] = bk
            end
        end
        S.sel = 1
        S.delBadge = nil
        Audio.Play("pop", 0.7)
        updateActionState()
        if prevNonBead > 0 then
            Kit.ShowToast("改为专雕 1 件")
        end
        return
    end

    if kind ~= "bead" and isCarvePlan() then
        local keptBeads = {}
        for _, it in ipairs(S.items or {}) do
            if it.kind == "bead" then
                keptBeads[#keptBeads + 1] = it
            end
        end
        local entry = makePlannedEntry(kind, S.rough, S.fieldB, S.cut, S.bests, keptBeads)
        if not entry then
            Kit.ShowToast("切面暂放不下" .. info.name, true)
            return
        end
        S.items = { entry }
        for _, bk in ipairs(keptBeads) do
            S.items[#S.items + 1] = bk
        end
        S.sel = 1
        S.delBadge = nil
        Audio.Play("pop", 0.7)
        updateActionState()
        return
    end

    if #S.items >= MAX_ITEMS then
        Kit.ShowToast(string.format("单片最多规划 %d 件", MAX_ITEMS), true)
        return
    end

    local entry = makePlannedEntry(kind, S.rough, S.fieldB, S.cut, S.bests, S.items)
    if not entry then
        Kit.ShowToast("切面放不下更多" .. info.name .. "，可拖动或删件", true)
        return
    end
    S.items[#S.items + 1] = entry
    S.sel = #S.items
    Audio.Play("pop", 0.7)
    updateActionState()
end

local function deleteSelected()
    if not S or #S.items == 0 or not S.sel or S.sel < 1 or S.sel > #S.items then return end
    table.remove(S.items, S.sel)
    S.sel = (#S.items > 0) and max(1, min(#S.items, S.sel)) or 0
    S.delBadge = nil
    Audio.Play("click", 0.6)
    updateActionState()
end

local function recommendLayout()
    if not S then return end
    local order = S.prodOrder or { "bangle", "buckle", "cabochon", "carving" }
    local ranked = {}
    if S.lockProduct and S.preferKind then
        ranked[1] = S.preferKind
    else
        for _, k in ipairs(order) do
            if k ~= "carving" then
                local b = S.bests and S.bests[k]
                local v = (b and b.e and not b.e.outOfBounds and not b.e.crackBlocked) and (b.e.value or 0) or 0
                if v > 0 then
                    ranked[#ranked + 1] = { k = k, v = v }
                end
            end
        end
        table.sort(ranked, function(a, b) return a.v > b.v end)
        for i = 1, #ranked do ranked[i] = ranked[i].k end
    end

    S.items = {}
    S.sel = 0
    S.delBadge = nil
    if #ranked > 0 and ranked[1] == "carving" then
        local c = makePlannedEntry("carving", S.rough, S.fieldB, S.cut, S.bests, {})
        if c then
            S.items[1] = c
            S.sel = 1
        end
    else
        while #S.items < MAX_RECOMMEND_ITEMS do
            local added = false
            for _, k in ipairs(ranked) do
                local en = makePlannedEntry(k, S.rough, S.fieldB, S.cut, S.bests, S.items)
                if en then
                    S.items[#S.items + 1] = en
                    added = true
                    break
                end
            end
            if not added then break end
        end
        if #S.items == 0 then
            local c = makePlannedEntry("carving", S.rough, S.fieldB, S.cut, S.bests, {})
            if c then S.items[1] = c end
        end
        if #S.items == 0 then
            while #S.items < MAX_RECOMMEND_ITEMS do
                local bk = makePlannedEntry("bead", S.rough, S.fieldB, S.cut, S.bests, S.items)
                if not bk then break end
                S.items[#S.items + 1] = bk
            end
        end
        S.sel = #S.items
    end
    Audio.Play("pop", 0.7)
    updateActionState()
end

local function clearOrRecommend()
    if not S then return end
    if #S.items > 0 then
        S.items = {}
        S.sel = 0
        S.delBadge = nil
        Audio.Play("click", 0.55)
        updateActionState()
    else
        recommendLayout()
    end
end

local function hitCutPlane(x, y, w, h)
    if not S or not S.stoneNode then return nil end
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
    local bv = bestSingleValue()
    if not S.committed and not S.scrapMode and S.rough and S.origCut and not S.slabId and bv > 0 then
        local opts = (S.halfKey == "A") and { usedB = true, usedA = false } or { usedB = false, usedA = true }
        opts.fitVals = Pick.ExtractFitVals(S.bests)
        local slab = Store.AddJadeSlab(S.rough, S.origCut, bv, opts)
        if slab then
            S.slabId = slab.id
            if Store.slabBestsCache and S.bests then
                Store.slabBestsCache[slab.id] = S.bests
            end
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
            fontSize = 10.5,
            onClick = function()
                if not S or not S.prodOrder then return end
                local pk = S.prodOrder[idx]
                if pk then addOrPlaceProduct(pk) end
            end,
        }
        prodSlotBtns[idx] = b
        row[#row + 1] = b
    end

    clearBtn = Kit.Btn {
        text = "清空",
        variant = "secondary",
        width = 58,
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12,
        onClick = clearOrRecommend,
    }

    beadBtn = Kit.Btn {
        text = "+车珠",
        variant = "jade",
        width = 76,
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12,
        onClick = function() addOrPlaceProduct("bead") end,
    }

    saveBtn = Kit.Btn {
        text = "暂存",
        variant = "secondary",
        width = 58,
        height = 46,
        paddingHorizontal = 2,
        fontSize = 12,
        onClick = function() saveRemainingAndLeave(false) end,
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
                Kit.ShowToast(string.format("碎料回收 +%s元", Kit.FmtMoney(sv)))
                App.Goto(S.returnStage or "workshop", S.returnTab and { tab = S.returnTab } or {})
                return
            end
            if not refreshConflicts() then
                Kit.ShowToast("取料出界、跨裂或重叠，请拖动或点×调整", true)
                return
            end
            local carveQueue, shapeItems, beadItems = {}, {}, {}
            for _, it in ipairs(S.items or {}) do
                if it.kind == "bead" then
                    beadItems[#beadItems + 1] = it
                else
                    local entry = { kind = it.kind, M = it.M, eval = it.eval }
                    if it.kind == "carving" then
                        carveQueue[#carveQueue + 1] = entry
                    else
                        shapeItems[#shapeItems + 1] = entry
                    end
                end
            end
            if #carveQueue == 0 and #shapeItems == 0 and #beadItems == 0 then
                Kit.ShowToast("点下方形制或+车珠添件后再成型", true)
                return
            end
            S.committed = true
            if S.slabId then
                if S.halfKey == "A" then
                    Store.MarkJadeSlabHalves(S.slabId, nil, true)
                else
                    Store.MarkJadeSlabHalves(S.slabId, true, nil)
                end
                Store.Flush()
            end
            if #beadItems > 0 then
                for _, bi in ipairs(beadItems) do
                    local spec = BeadData.MakeSingleJadeBead(S.rough, bi.eval, "round")
                    Store.AddBeads(spec, 1)
                end
                Store.Flush()
            end
            if #carveQueue == 0 and #shapeItems == 0 then
                Audio.Play("sparkle", 0.85)
                Kit.ShowToast(string.format("车制 %d 颗玉珠已入珠匣，余料已弃", #beadItems))
                App.Goto(S.returnStage or "workshop", S.returnTab and { tab = S.returnTab } or {})
                return
            end
            if #beadItems > 0 then
                Kit.ShowToast(string.format("附车 %d 颗玉珠已入珠匣", #beadItems))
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
            S.delBadge = nil
            Draw.StepDots(vg, w * 0.5, 62, 3, 2)
            local tot = S.totalCount or #S.items
            local subTitle = tot > 1
                and string.format("单片取料 · 共%d件 · 估总 %s 元", tot, Kit.FmtMoney(S.totalVal or 0))
                or "单片取料 · 拖动调位 · 点下方形制添件"
            Draw.TextFit(vg, w * 0.5, 80, subTitle, w - 36, 13, C.text2, "c", "m", "serif", "bold", 0.8)

            -- 同屏绘制当前单片全部规划金圈 + 选中件右上角快捷 × 气泡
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

                    local ringCol = isSel and C.gold or (it.kind == "bead" and { 118, 224, 168 } or { 196, 152, 88 })
                    if isItemBlocked(it) then
                        ringCol = C.danger
                    elseif it.eval and it.eval.cracked then
                        ringCol = C.warn
                    end

                    local badgeSx, badgeSy, bestDiag = nil, nil, -1e9
                    for li, L in ipairs(loops) do
                        nvgBeginPath(vg)
                        for i, pt in ipairs(L) do
                            local lp = base + uvVec * (pt[1] * sc) + vvVec * (pt[2] * sc)
                            local wp = S.stoneNode:LocalToWorld(lp)
                            local sx, sy = Kit.WorldToCanvas(wp, w, h)
                            if sx and sy then
                                if i == 1 then nvgMoveTo(vg, sx, sy) else nvgLineTo(vg, sx, sy) end
                                if isSel and li == 1 then
                                    local diag = sx - sy
                                    if diag > bestDiag then
                                        bestDiag = diag
                                        badgeSx, badgeSy = sx, sy
                                    end
                                end
                            end
                        end
                        nvgClosePath(vg)
                        nvgStrokeColor(vg, Theme.Nvg(ringCol, isSel and 245 or 175))
                        nvgStrokeWidth(vg, isSel and 3.0 or 1.8)
                        nvgStroke(vg)
                    end

                    if #S.items > 1 then
                        local lblPos = base
                        if it.kind == "bangle" then
                            local fp = Pick.Footprint("bangle")
                            local midR = (fp.rIn + fp.rOut) * 0.5
                            lblPos = base + vvVec * midR
                        end
                        local wpC = S.stoneNode:LocalToWorld(lblPos)
                        local cx, cy = Kit.WorldToCanvas(wpC, w, h)
                        if cx and cy then
                            Draw.Text(vg, cx, cy, tostring(idx), 12, isSel and C.gold or C.paper, "c", "m", "serif", "bold")
                        end
                    end

                    if isSel and badgeSx and badgeSy then
                        local bx = max(28, min(w - 28, badgeSx + 4))
                        local by = max(104, min(h - 216, badgeSy - 4))
                        S.delBadge = { x = bx, y = by, r = 13, idx = idx }
                        nvgBeginPath(vg)
                        nvgCircle(vg, bx, by + 1.5, 13.5)
                        nvgFillColor(vg, nvgRGBA(0, 0, 0, 150))
                        nvgFill(vg)
                        nvgBeginPath(vg)
                        nvgCircle(vg, bx, by, 12.5)
                        nvgFillColor(vg, nvgRGBA(178, 46, 48, 242))
                        nvgFill(vg)
                        nvgStrokeColor(vg, Theme.Nvg(C.gold, 235))
                        nvgStrokeWidth(vg, 1.8)
                        nvgStroke(vg)
                        nvgBeginPath(vg)
                        nvgMoveTo(vg, bx - 4.4, by - 4.4)
                        nvgLineTo(vg, bx + 4.4, by + 4.4)
                        nvgMoveTo(vg, bx - 4.4, by + 4.4)
                        nvgLineTo(vg, bx + 4.4, by - 4.4)
                        nvgStrokeColor(vg, nvgRGBA(252, 248, 240, 245))
                        nvgStrokeWidth(vg, 2.2)
                        nvgStroke(vg)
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
                local valW = (e.value > 0 and not badFit) and Kit.FmtMoney(e.value, "元") or "调整"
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
                Draw.TextFit(vg, w * 0.5, cardY + 29, "点下方形制添件，可拖动调位", w - 48, 12.5, C.text2, "c", "m", "serif")
            end

            -- 形制按键上方贴合单件估价短标
            local visSlots = {}
            for idx = 1, 4 do
                local pp = S.prodPrices and S.prodPrices[idx]
                if pp and pp.visible then
                    visSlots[#visSlots + 1] = pp
                end
            end
            if #visSlots > 0 then
                local slotGap = 6
                local totalW = w - 28
                local slotW = (totalW - slotGap * (#visSlots - 1)) / #visSlots
                for vi, pp in ipairs(visSlots) do
                    local cx = 14 + (vi - 1) * (slotW + slotGap) + slotW * 0.5
                    local txt
                    if (pp.v or 0) <= 0 then
                        txt = "不可取"
                    elseif (pp.cnt or 0) > 1 then
                        txt = string.format("均%s元", shortVal(pp.avgV or pp.v))
                    elseif (pp.cnt or 0) == 1 then
                        txt = shortVal(pp.avgV or pp.v) .. "元"
                    else
                        txt = "单约" .. shortVal(pp.v) .. "元"
                    end
                    local col = (pp.v or 0) <= 0 and C.text2 or ((pp.isBest or (pp.cnt or 0) > 0) and C.gold or C.paper2)
                    Draw.TextFit(vg, cx, h - 130, txt, slotW - 4, 10.5, col, "c", "m", "serif", "bold")
                end
            end
        end,
        onDown = function(x, y, w, h)
            if not S then return end
            if S.delBadge and sqrt((x - S.delBadge.x) ^ 2 + (y - S.delBadge.y) ^ 2) <= 20 then
                deleteSelected()
                return
            end
            if #S.items == 0 then return end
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
            UI.Panel {
                position = "absolute",
                left = 14,
                right = 14,
                bottom = 24,
                gap = 8,
                pointerEvents = "box-none",
                children = {
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = row },
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { clearBtn, beadBtn, saveBtn, goBtn } },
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

    local halfKey = (data.halfKey == "A" or (data.halfKey == nil and data.usedB == true and data.usedA ~= true)) and "A" or "B"
    local origCut
    if data.cut and type(data.cut.n) == "table" then
        local cn = data.cut.n
        origCut = { n = V(cn.x or cn[1] or 0, cn.y or cn[2] or 0, cn.z or cn[3] or 1), d = tonumber(data.cut.d) or 0 }
    else
        origCut = { n = V(0, 0, 1), d = -0.04 }
    end

    local activeCut = (halfKey == "A")
        and { n = V(-origCut.n.x, -origCut.n.y, -origCut.n.z), d = -origCut.d }
        or origCut

    local field = data.field
    if field then
        if data.fieldA and data.fieldA ~= field then data.fieldA:Destroy() end
        if data.fieldB and data.fieldB ~= field then data.fieldB:Destroy() end
    else
        if halfKey == "A" then
            field = data.fieldA
            if data.fieldB then data.fieldB:Destroy() end
        else
            field = data.fieldB
            if data.fieldA then data.fieldA:Destroy() end
        end
    end
    if not field then
        field = Boulder.BuildBoulderField(rough)
        field:ClipPlane(origCut.n.x, origCut.n.y, origCut.n.z, origCut.d, halfKey == "A")
    end

    local preferKind = data.preferKind
    local lockProduct = (data.lockProduct == true and preferKind ~= nil)
    local bests = data.bests
        or (halfKey == "A" and data.bestsA)
        or (data.slabId and Store.slabBestsCache and Store.slabBestsCache[data.slabId])
    if not bests then
        if lockProduct then
            bests = { [preferKind] = Pick.BestPlacement(rough, field, activeCut, preferKind) }
        else
            bests = Pick.BestPlacements(rough, field, activeCut)
            if data.slabId and Store.slabBestsCache then
                Store.slabBestsCache[data.slabId] = bests
            end
        end
    elseif not bests.carving and not (lockProduct and preferKind ~= "carving") then
        bests.carving = Pick.BestPlacement(rough, field, activeCut, "carving")
    end
    if not bests.bead and not lockProduct then
        bests.bead = Pick.BestPlacement(rough, field, activeCut, "bead")
    end

    local w, h = App.w or 390, App.h or 844
    local aspect = max(0.42, w / max(1, h))
    local fov = 26.0
    local tanH = math.tan(math.rad(fov * 0.5))
    local r0 = field.R0 or 0.95
    local distW = (r0 * 1.16) / (tanH * aspect)
    local distH = (r0 * 1.18) / (tanH * 0.48)
    local dist = max(9.2, min(14.5, max(distW, distH)))
    local halfH = dist * tanH
    local camY = -halfH * (30.0 / (h * 0.5))

    local root = Gfx.scene:CreateChild("JadePlanStage")
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, camY, -dist }, look = { 0, camY, 0 }, fov = fov, floor = false, fogStart = 20, fogEnd = 42 })

    local bMat = JadeMat.BoulderMaterial(rough, { revealCore = true })
    local prodOrder = JadeData.PlanProductsForStone(rough.stone)

    local stoneNode = root:CreateChild("JadeSlabSingle")
    local outNorm = Vector3(-activeCut.n.x, -activeCut.n.y, -activeCut.n.z)
    stoneNode.rotation = alignOutNorm(outNorm)
    stoneNode.position = Vector3(0, 0, -activeCut.d)
    Boulder.AttachBoulder(field, stoneNode, bMat)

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
        if not defKind then
            local bb = bests.bead
            if bb and bb.e and (bb.e.value or 0) > 0 and not bb.e.outOfBounds and not bb.e.crackBlocked then
                defKind = "bead"
            end
        end
    end
    local items = {}
    if defKind and bests[defKind] and bests[defKind].f then
        local defB = bests[defKind]
        local bf = defB.f
        local m = defB.M or Pick.PickMatrix(defKind, activeCut.n, bf, 0.0)
        local ev = defB.e or Pick.EvalPick(rough, field, defKind, m)
        if ev and not ev.outOfBounds and not ev.crackBlocked and (ev.fit or 0) > 0.985 and (ev.value or 0) > 0 then
            items[1] = { kind = defKind, f = V(bf.x, bf.y, bf.z), rotA = 0.0, M = m, eval = ev, conflict = false }
        end
    end

    S = {
        root = root,
        rough = rough,
        slabId = data.slabId,
        halfKey = halfKey,
        preferKind = preferKind,
        lockProduct = lockProduct,
        origCut = origCut,
        returnStage = data.returnStage,
        returnTab = data.returnTab,
        committed = false,
        prodOrder = prodOrder,
        stoneNode = stoneNode,
        fieldB = field,
        cut = activeCut,
        bests = bests,
        items = items,
        sel = (#items > 0) and 1 or 0,
        delBadge = nil,
        prodPrices = {},
        scrapMode = false,
        totalVal = 0,
        totalCount = 0,
    }
    if topbar and topbar.backBtn then
        topbar.backBtn:SetText(S.returnStage == "crafthub" and "精工台" or "工坊")
    end
    updateActionState()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if S and S.fieldB then
        S.fieldB:RebuildDirty(4)
    end
end

function M.Exit()
    if S then
        if S.fieldB then S.fieldB:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        goBtn = goBtn,
        clearBtn = clearBtn,
        saveBtn = saveBtn,
        beadBtn = beadBtn,
        prodSlotBtns = prodSlotBtns,
        addOrPlaceProduct = addOrPlaceProduct,
        clearOrRecommend = clearOrRecommend,
        deleteSelected = deleteSelected,
        updateItemEval = updateItemEval,
        refreshConflicts = refreshConflicts,
        isItemBlocked = isItemBlocked,
    }
end

return M
