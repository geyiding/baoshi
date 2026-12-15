-- 翡翠取料设计：一料多件（最多4件，支持取镯出芯）、避裂吃绿、汇总估价直进水抛
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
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
local page, goBtn, addBtn, delBtn
---@type table<integer, table>
local prodSlotBtns = {}

local MAX_ITEMS = 4

local function isCarvePlan()
    return S ~= nil and S.items[1] ~= nil and S.items[1].kind == "carving"
end

local function shortVal(v)
    if v >= 10000 then return string.format("%.1f万", v / 10000) end
    return tostring(floor(v))
end

local function refreshConflicts()
    if not S then return false end
    local anyBad = false
    for i, it in ipairs(S.items) do
        local conflict = false
        for j, other in ipairs(S.items) do
            if i ~= j and not Pick.CanCoexist(it, other, S.cut.n) then
                conflict = true
                break
            end
        end
        it.conflict = conflict
        if conflict or not it.eval or it.eval.fit <= 0.985 then
            anyBad = true
        end
    end
    return not anyBad
end

local function updateActionState()
    if not S then return end
    local allOk = refreshConflicts()
    local totalVal = 0
    for _, it in ipairs(S.items) do
        totalVal = totalVal + (it.eval and it.eval.value or 0)
    end
    S.totalVal = totalVal

    local active = S.items[S.sel]
    local order = S.prodOrder or { "bangle", "buckle", "cabochon", "carving" }
    for idx, btn in ipairs(prodSlotBtns) do
        local pk = order[idx]
        btn:SetStyle({ borderColor = (active and pk and active.kind == pk) and C.gold or C.line2 })
    end
    if addBtn then
        addBtn:SetDisabled(#S.items >= MAX_ITEMS or isCarvePlan())
    end
    if delBtn then
        delBtn:SetDisabled(#S.items <= 1)
    end
    if goBtn then
        goBtn:SetDisabled(not allOk or #S.items == 0)
        goBtn:SetText(isCarvePlan() and "上雕台" or string.format("磨轮成型 (%d件)", #S.items))
    end
end

local function updateItemEval(idx)
    if not S then return end
    local it = S.items[idx]
    if not it then return end
    it.M = Pick.PickMatrix(it.kind, S.cut.n, it.f, it.rotA or 0.0)
    it.eval = Pick.EvalPick(S.rough, S.fieldB, it.kind, it.M)
    updateActionState()
end

local function selectProduct(kind)
    if not S then return end
    local idx = S.sel or 1
    local it = S.items[idx]
    if not it then return end
    if kind == "carving" and #S.items > 1 then
        -- 雕件因色走刀，一料只出一件
        S.items = { it }
        S.sel = 1
        idx = 1
        Kit.ShowToast("雕件因色取料，一料只雕一件")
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
        Kit.ShowToast("一料最多规划 4 件", true)
        return
    end
    if isCarvePlan() then
        Kit.ShowToast("雕件一料一件，先换回其他形制", true)
        return
    end
    local spot, pickKind = nil, nil
    local tryOrder = {}
    for _, k in ipairs(S.prodOrder or { "bangle", "buckle", "cabochon" }) do
        if k ~= "bangle" and k ~= "carving" then tryOrder[#tryOrder + 1] = k end
    end
    tryOrder[#tryOrder + 1] = "bangle"
    for _, k in ipairs(tryOrder) do
        local res = Pick.FindFreeSpot(S.rough, S.fieldB, S.cut, k, S.items)
        if res then
            spot, pickKind = res, k
            break
        end
    end
    if not spot then
        Kit.ShowToast("切面空间不足，无法再添", true)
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
    Kit.ShowToast(string.format("添一件%s（第%d件）", JadeData.PRODUCTS[pickKind].name, S.sel))
end

local function removePiece()
    if not S or #S.items <= 1 then return end
    table.remove(S.items, S.sel)
    S.sel = max(1, min(#S.items, S.sel))
    Audio.Play("click", 0.6)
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
            if v > 0 then
                local star = (k == bestKind) and "★" or ""
                btn:SetText(string.format("%s%s %s", info.name, star, shortVal(v)))
            else
                btn:SetText(info.name .. " 料薄")
            end
        end
    end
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

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function() App.Goto("workshop", {}) end,
    }

    local row = {}
    prodSlotBtns = {}
    for idx = 1, 4 do
        local b = Kit.Btn {
            text = "形制",
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 44,
            paddingHorizontal = 2,
            fontSize = 11.5,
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
        text = "+添一件",
        variant = "gold",
        width = 86,
        height = 46,
        paddingHorizontal = 6,
        fontSize = 12.5,
        onClick = addPiece,
    }

    delBtn = Kit.Btn {
        text = "删此件",
        variant = "secondary",
        width = 76,
        height = 46,
        paddingHorizontal = 6,
        fontSize = 12.5,
        disabled = true,
        onClick = removePiece,
    }

    goBtn = Kit.Btn {
        text = "磨轮成型 (1件)",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 8,
        onClick = function()
            if not S or not refreshConflicts() then
                Kit.ShowToast("有取料出界或重叠", true)
                return
            end
            if isCarvePlan() then
                local it = S.items[1]
                App.Goto("jadecarve", { rough = S.rough, M = it.M, eval = it.eval })
                return
            end
            local planned = {}
            for _, it in ipairs(S.items) do
                planned[#planned + 1] = { kind = it.kind, M = it.M, eval = it.eval }
            end
            local mainIt = planned[1]
            App.Goto("jadeshape", {
                rough = S.rough,
                kind = mainIt.kind,
                M = mainIt.M,
                eval = mainIt.eval,
                items = planned,
            })
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 3, 2)
            local subTitle = #S.items > 1
                and string.format("切面取料 · %d件 · 估总 %d 金", #S.items, floor(S.totalVal or 0))
                or "切面取料 · 拖动划定形制或+添一件"
            Draw.TextFit(vg, w * 0.5, 82, subTitle, w - 36, 13, C.text2, "c", "m", "serif", "bold", 0.8)

            -- 同屏绘制全部规划金圈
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
                    local base = Vector3(it.f.x + n3.x * 0.02, it.f.y + n3.y * 0.02, it.f.z + n3.z * 0.02)

                    local ringCol = isSel and C.gold or { 196, 152, 88 }
                    if it.conflict or (it.eval and it.eval.fit <= 0.985) then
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
                            Draw.Text(vg, cx, cy, tostring(idx), 12, isSel and C.gold or C.paper, "c", "m", "sans", "bold")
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
                local cleanW = e.cracked and "避不过裂" or (e.cotton < 0.08 and "无棉" or "略带棉")
                local fitW = active.conflict and "重叠" or (e.fit > 0.985 and "满框" or string.format("%d%%", floor(e.fit * 100)))
                local valW = (e.value > 0 and not active.conflict) and string.format("%d金", floor(e.value)) or "调整"
                local vals = { { cw, "色相" }, { cleanW, "净度" }, { fitW, "吃料" }, { valW, "单件" } }
                local colW = (w - 32) / 4
                for i, item in ipairs(vals) do
                    local cx = 16 + colW * (i - 0.5)
                    local badFit = active.conflict or e.fit <= 0.985
                    local vc = (i == 2 and e.cracked) and C.warn or ((i == 3 and badFit) and C.danger or C.gold)
                    Draw.TextFit(vg, cx, cardY + 21, item[1], colW - 8, 13.5, vc, "c", "m", "serif", "bold")
                    Draw.Text(vg, cx, cardY + 41, item[2], 11, C.text2, "c", "m", "serif")
                end
            end
        end,
        onDown = function(x, y, w, h)
            if not S then return end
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
            S.dragging = true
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
            if S then S.dragging = false end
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
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { addBtn, delBtn, goBtn } },
                },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local rough = data.rough
    local fieldB = data.fieldB
    local cut = data.cut
    if not rough then
        rough = JadeData.MakeJadeRough(421, { zhong = 0.78, hue = "green", colorAmt = 0.72 })
    end
    if not fieldB or not cut then
        fieldB = Boulder.BuildBoulderField(rough)
        cut = { n = V(0, 0, 1), d = -0.04 }
        fieldB:ClipPlane(cut.n.x, cut.n.y, cut.n.z, cut.d, false)
    end
    local bests = data.bests or Pick.BestPlacements(rough, fieldB, cut)
    if not bests.carving then
        bests.carving = Pick.BestPlacement(rough, fieldB, cut, "carving")
    end

    local root = Gfx.scene:CreateChild("JadePlanStage")
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, 0.9, -5.2 }, look = { 0, -0.08, 0 }, fov = 38, floor = "wood", floorY = -1.32 })

    local stoneNode = root:CreateChild("HalfB")
    stoneNode.position = Vector3(0, 0.12, 0)
    local outNorm = Vector3(-cut.n.x, -cut.n.y, -cut.n.z)
    local q = Quaternion()
    q:FromRotationTo(outNorm, Vector3(0, 0, -1))
    stoneNode.rotation = Quaternion(-12, 0, 0) * q

    local bMat = JadeMat.BoulderMaterial(rough)
    Boulder.AttachBoulder(fieldB, stoneNode, bMat)

    local prodOrder = JadeData.PlanProductsForStone(rough.stone)
    local defKind = prodOrder[1] or "buckle"
    local bestV = -1
    for _, k in ipairs(prodOrder) do
        local b = bests[k]
        if k ~= "carving" and b and b.e and b.e.value > bestV then
            bestV = b.e.value
            defKind = k
        end
    end
    local b0 = bests[defKind]
    local f0 = (b0 and b0.f) and V(b0.f.x, b0.f.y, b0.f.z) or Poly.Scale3(cut.n, cut.d)

    S = {
        root = root,
        stoneNode = stoneNode,
        rough = rough,
        fieldB = fieldB,
        cut = cut,
        bests = bests,
        prodOrder = prodOrder,
        items = {
            { kind = defKind, f = f0, rotA = 0.0, M = nil, eval = nil, conflict = false },
        },
        sel = 1,
        totalVal = 0,
    }
    refreshProdLabels()
    updateItemEval(1)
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

return M
