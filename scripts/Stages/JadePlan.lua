-- 翡翠取料设计：在切面上拖动规划手镯/平安扣/蛋面线框，避裂吃绿评估价值
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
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

local floor, max, min = math.floor, math.max, math.min

---@type table|nil
local S = nil
---@type table|nil
local page, goBtn
---@type table<string, table>
local prodBtns = {}

local PROD_ORDER = { "bangle", "buckle", "cabochon" }

local function updateEval()
    if not S then return end
    S.M = Pick.PickMatrix(S.kind, S.cut.n, S.f, S.rotA)
    S.eval = Pick.EvalPick(S.rough, S.fieldB, S.kind, S.M)
    local okFit = S.eval.fit > 0.985
    if goBtn then goBtn:SetDisabled(not okFit) end
end

local function selectProduct(kind)
    if not S then return end
    S.kind = kind
    local b = S.bests and S.bests[kind]
    if b and b.f then
        S.f = V(b.f.x, b.f.y, b.f.z)
    else
        S.f = Poly.Scale3(S.cut.n, S.cut.d)
    end
    for k, btn in pairs(prodBtns) do
        btn:SetStyle({ borderColor = k == kind and C.gold or C.line2 })
    end
    updateEval()
end

local function refreshProdLabels()
    if not S or not S.bests then return end
    local bestKind, bestV = nil, 0
    for _, k in ipairs(PROD_ORDER) do
        local b = S.bests[k]
        local v = b and b.e and b.e.value or 0
        if v > bestV then bestV = v; bestKind = k end
    end
    for _, k in ipairs(PROD_ORDER) do
        local btn = prodBtns[k]
        local b = S.bests[k]
        local info = JadeData.PRODUCTS[k]
        local v = b and b.e and b.e.value or 0
        if btn then
            if v > 0 then
                local star = (k == bestKind) and "★" or ""
                btn:SetText(string.format("%s%s %d", info.name, star, floor(v)))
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
        backText = "展柜",
        onBack = function() App.Goto("cabinet", {}) end,
    }

    local row = {}
    prodBtns = {}
    for _, k in ipairs(PROD_ORDER) do
        local info = JadeData.PRODUCTS[k]
        local b = Kit.Btn {
            text = info.name,
            variant = "secondary",
            flexGrow = 1,
            height = 42,
            paddingHorizontal = 4,
            fontSize = 12,
            onClick = function() selectProduct(k) end,
        }
        prodBtns[k] = b
        row[#row + 1] = b
    end

    goBtn = Kit.Btn {
        text = "开始成型",
        variant = "primary",
        width = "100%",
        height = 46,
        onClick = function()
            if not S or not S.eval or S.eval.fit <= 0.985 then
                Kit.ShowToast("选料超出石面边界", true)
                return
            end
            App.Goto("jadeshape", {
                rough = S.rough,
                kind = S.kind,
                M = S.M,
                eval = S.eval,
            })
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 3, 2)
            Draw.Text(vg, w * 0.5, 82, "切面取料 · 拖动划定形制位置", 13, C.text2, "c", "m", "serif", "bold", 1)

            -- 3D 轮廓环投影至 NanoVG（永远清晰无遮挡）
            if S.cut and S.stoneNode then
                local loops = Pick.Outline(S.kind)
                local mm = JadeData.PRODUCTS[S.kind].mm
                local sc = mm / Pick.JADE_UNIT_MM
                local u, v = Pick.FaceBasis(S.cut.n)
                local n3 = S.cut.n
                local base = Vector3(S.f.x + n3.x * 0.02, S.f.y + n3.y * 0.02, S.f.z + n3.z * 0.02)
                local uvVec = Vector3(u.x, u.y, u.z)
                local vvVec = Vector3(v.x, v.y, v.z)

                local ringCol = C.gold
                if S.eval then
                    if S.eval.fit <= 0.985 then ringCol = C.danger
                    elseif S.eval.cracked then ringCol = C.warn end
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
                    nvgStrokeColor(vg, Theme.Nvg(ringCol, 240))
                    nvgStrokeWidth(vg, 2.8)
                    nvgStroke(vg)
                end
            end

            -- 4 项实时评估牌
            local e = S.eval
            local cardY = h - 196
            Draw.PlaqueBox(vg, 16, cardY, w - 32, 58, 10)
            if e then
                local cw = JadeData.ColorWord(S.rough.hue, e.green)
                local cleanW = e.cracked and "避不过裂" or (e.cotton < 0.08 and "无棉" or "略带棉")
                local fitW = e.fit > 0.985 and "满框" or string.format("%d%%", floor(e.fit * 100))
                local valW = e.value > 0 and string.format("%d金", floor(e.value)) or "吃不满"
                local vals = { { cw, "色相" }, { cleanW, "净度" }, { fitW, "吃料" }, { valW, "估价" } }
                local colW = (w - 32) / 4
                for i, item in ipairs(vals) do
                    local cx = 16 + colW * (i - 0.5)
                    local vc = (i == 2 and e.cracked) and C.warn or ((i == 3 and e.fit <= 0.985) and C.danger or C.gold)
                    Draw.TextFit(vg, cx, cardY + 21, item[1], colW - 8, 13.5, vc, "c", "m", "serif", "bold")
                    Draw.Text(vg, cx, cardY + 41, item[2], 11, C.text2, "c", "m", "serif")
                end
            end
        end,
        onDown = function(x, y, w, h)
            if not S then return end
            local p = hitCutPlane(x, y, w, h)
            if p then
                S.dragging = true
                S.dragOffset = V(S.f.x - p.x, S.f.y - p.y, S.f.z - p.z)
            end
        end,
        onMove = function(x, y, w, h)
            if not S or not S.dragging then return end
            local p = hitCutPlane(x, y, w, h)
            if p then
                local nx = p.x + S.dragOffset.x
                local ny = p.y + S.dragOffset.y
                local nz = p.z + S.dragOffset.z
                local R = (S.fieldB and S.fieldB.R0 or 0.95) * 0.92
                local c0 = Poly.Scale3(S.cut.n, S.cut.d)
                local dx, dy, dz = nx - c0.x, ny - c0.y, nz - c0.z
                local dl = math.sqrt(dx * dx + dy * dy + dz * dz)
                if dl > R then
                    local k = R / dl
                    nx, ny, nz = c0.x + dx * k, c0.y + dy * k, c0.z + dz * k
                end
                S.f = V(nx, ny, nz)
                updateEval()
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
                    goBtn,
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

    local root = Gfx.scene:CreateChild("JadePlanStage")
    Bench.Setup(root, { bg = { 0.028, 0.035, 0.039 }, cam = { 0, 0.9, -5.2 }, look = { 0, -0.08, 0 }, fov = 38, floor = "wood", floorY = -1.32 })

    local stoneNode = root:CreateChild("HalfB")
    stoneNode.position = Vector3(0, 0.12, 0)
    -- 让 cut.n（深入岩石内部）指向 +Z，从而扁平切面朝向 -Z 相机
    local outNorm = Vector3(-cut.n.x, -cut.n.y, -cut.n.z)
    local q = Quaternion()
    q:FromRotationTo(outNorm, Vector3(0, 0, -1))
    stoneNode.rotation = Quaternion(-12, 0, 0) * q

    local bMat = JadeMat.BoulderMaterial(rough)
    Boulder.AttachBoulder(fieldB, stoneNode, bMat)

    -- 选最高价值可切形制作为默认
    local defKind = "buckle"
    local bestV = -1
    for _, k in ipairs(PROD_ORDER) do
        local b = bests[k]
        if b and b.e and b.e.value > bestV then
            bestV = b.e.value
            defKind = k
        end
    end

    S = {
        root = root,
        stoneNode = stoneNode,
        rough = rough,
        fieldB = fieldB,
        cut = cut,
        bests = bests,
        kind = defKind,
        f = V(0, 0, 0),
        rotA = 0.0,
    }
    refreshProdLabels()
    selectProduct(defKind)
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