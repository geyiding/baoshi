-- 自由手串台：无限颗数/多材质3D盘绕手串DIY（单珠红绳/单圈/多圈绕腕）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Judge = require("Core/Judge")
local VaultCatalog = require("Core/VaultCatalog")
local Config = require("Config")
local Economy = require("Core/Economy")
local BeadData = require("Data/BeadData")
local BeadMesh = require("Bead/BeadMesh")
local Bench = require("Stages/Bench")
local Gfx = require("Core/Gfx")
local Audio = require("Core/Audio")
local CanvasMetrics = require("Gui/Canvas")
local App = require("App")

local M = {}
local C = Theme.C

local floor, ceil, max, min, abs = math.floor, math.ceil, math.max, math.min, math.abs

local CARD_SLICE = { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }
local MODAL_SLICE = { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }

local PICK_TABS = {
    { key = "jade",  label = "玉石" },
    { key = "gem",   label = "彩宝" },
    { key = "extra", label = "金配" },
    { key = "charm", label = "挂件" },
}
local STRIP_PER_PAGE = 9
local PICK_PER_PAGE = 8

---@type table|nil
local S = nil
---@type table|nil
local page, topbar, statusPillLbl, finishBtn
local pickerOverlay, cordOverlay
local pickTabBtns = {}

local function to255(v)
    return max(0, min(255, floor((v or 0) * 255 + 0.5)))
end

local function drawBeadThumb(vg, item, cx, cy, sz)
    if item.type == "charm" or (item.isCharm) then
        Draw.ImageBox(vg, BeadData.BeadIcon(item.pieceSpec and { type = "charm", pieceSpec = item.pieceSpec } or item), cx, cy, sz, sz, 0, 1.0)
        return
    end
    local mt = item.matType or "organic"
    if mt == "metal" or mt == "spacer" or mt == "guru" then
        Draw.ImageBox(vg, BeadData.BeadIcon(item), cx, cy, sz, sz, 0, 1.0)
        return
    end
    if mt == "jade" and (item.hue == nil or item.hue == "green") and (item.shape or "round") ~= "faceted" then
        Draw.ImageBox(vg, BeadData.BeadIcon(item), cx, cy, sz, sz, 0, 1.0)
        return
    end
    -- 其余材质（珍珠/蜜蜡/紫檀/黑曜/松石/白水晶/彩色宝玉）按真色高光球/切珠绘制，避免绿底底图染色失真
    local rgb = BeadData.BeadColorRgb(item)
    local r0, g0, b0 = to255(rgb[1]), to255(rgb[2]), to255(rgb[3])
    local rad = sz * 0.43
    local shp = item.shape or "round"
    if shp == "barrel" then
        Draw.RoundRect(vg, cx - rad * 1.02, cy - rad * 0.72, rad * 2.04, rad * 1.44, rad * 0.36, nvgRGBA(r0, g0, b0, 255), nvgRGBA(255, 246, 224, 95), 1.0)
    elseif shp == "abacus" then
        nvgBeginPath(vg)
        nvgEllipse(vg, cx, cy, rad * 1.04, rad * 0.66)
        nvgFillColor(vg, nvgRGBA(r0, g0, b0, 255))
        nvgFill(vg)
    else
        if nvgRadialGradient then
            local hi = nvgRGBA(min(255, r0 + 75), min(255, g0 + 75), min(255, b0 + 75), 255)
            local lo = nvgRGBA(max(0, floor(r0 * 0.52)), max(0, floor(g0 * 0.52)), max(0, floor(b0 * 0.52)), 255)
            local p = nvgRadialGradient(vg, cx - rad * 0.30, cy - rad * 0.30, rad * 0.1, rad * 1.15, hi, lo)
            nvgBeginPath(vg)
            nvgCircle(vg, cx, cy, rad)
            nvgFillPaint(vg, p)
            nvgFill(vg)
        else
            nvgBeginPath(vg)
            nvgCircle(vg, cx, cy, rad)
            nvgFillColor(vg, nvgRGBA(r0, g0, b0, 255))
            nvgFill(vg)
        end
    end
    nvgBeginPath(vg)
    nvgCircle(vg, cx - rad * 0.30, cy - rad * 0.32, rad * 0.24)
    nvgFillColor(vg, nvgRGBA(255, 255, 255, 195))
    nvgFill(vg)
end

local function cloneItemForSeq(src)
    local out = {}
    for k, v in pairs(src) do
        if k ~= "qty" then out[k] = v end
    end
    return out
end

local function countUsedInSeq()
    local beadUsed, charmUsed = {}, {}
    for _, it in ipairs((S and S.seq) or {}) do
        if it.type == "charm" and it.pieceId then
            charmUsed[it.pieceId] = true
        elseif it.beadId then
            beadUsed[it.beadId] = (beadUsed[it.beadId] or 0) + 1
        end
    end
    return beadUsed, charmUsed
end

local function availForBead(beadId)
    local b = Store.FindBead(beadId)
    if not b then return 0 end
    local bu = countUsedInSeq()
    return max(0, (b.qty or 0) - (bu[beadId] or 0))
end

local function rebuildBracelet3D()
    if not S or not S.holder then return end
    if S.handle then
        S.handle:Destroy()
        S.handle = nil
    end
    local spec = {
        kind = "bracelet",
        cordId = S.cordId or "elastic",
        items = S.seq or {},
    }
    S.layout = BeadData.ComputeLayout(S.seq or {})
    S.judge = BeadData.JudgeBracelet(spec)
    S.handle = BeadMesh.Build(S.holder, spec, {
        envI = 1.90,
        light = 1.0,
        selectedIdx = (S.selIdx and S.selIdx >= 1 and S.selIdx <= #(S.seq or {})) and S.selIdx or nil,
    })

    if statusPillLbl then
        local lay = S.layout
        local jd = S.judge
        local n = #(S.seq or {})
        local modeTxt = (lay.loops or 1) >= 2 and string.format("%d圈绕腕", lay.loops)
            or ((lay.mode == "cord_fill" and n <= 3) and "编绳单挂" or "单圈")
        if n == 0 then
            statusPillLbl:SetText("空绳待串 · 点「+添珠」开串")
        else
            statusPillLbl:SetText(string.format("%s · %d颗 · %dmm · 估%s元",
                modeTxt, n, lay.totalMM or 0, Kit.FmtMoney(jd.value or 0)))
        end
    end
    if finishBtn then
        finishBtn:SetDisabled(#(S.seq or {}) == 0)
    end
end

local function ensureSelPage()
    if not S then return end
    local n = #(S.seq or {})
    if n == 0 then
        S.selIdx = 0
        S.stripPage = 1
        return
    end
    S.selIdx = max(1, min(n, S.selIdx or n))
    S.stripPage = max(1, ceil(S.selIdx / STRIP_PER_PAGE))
end

local function addSeqItem(item)
    if not S then return false end
    local idx = (#S.seq > 0 and S.selIdx and S.selIdx >= 1 and S.selIdx <= #S.seq) and (S.selIdx + 1) or (#S.seq + 1)
    table.insert(S.seq, idx, item)
    S.selIdx = idx
    ensureSelPage()
    Audio.Play("pop", 0.7)
    rebuildBracelet3D()
    return true
end

local function addBeadById(beadId)
    if not S then return false end
    local b = Store.FindBead(beadId)
    if not b or availForBead(beadId) <= 0 then
        Kit.ShowToast("该散珠库存已用完", true)
        return false
    end
    local entry = cloneItemForSeq(b)
    entry.type = "bead"
    entry.beadId = b.id
    return addSeqItem(entry)
end

local function addCharmByPieceId(pieceId)
    if not S then return false end
    local p = Store.FindPiece(pieceId)
    if not p or not Store.CanMountInBracelet(p) then return false end
    local _, cu = countUsedInSeq()
    if cu[pieceId] then
        Kit.ShowToast("该挂件已在串中", true)
        return false
    end
    return addSeqItem({
        type = "charm",
        pieceId = p.id,
        pieceSpec = {
            kind = p.kind,
            stone = p.stone,
            product = p.product,
            design = p.design,
            hue = p.hue,
            zhong = p.zhong,
            green = p.green,
            cotton = p.cotton,
            J = p.J,
            toRough = p.toRough,
            place = p.place,
            flip = p.flip,
            metal = p.metal,
            species = p.species,
            cut = p.cut,
            mount = p.mount,
            carat = p.carat,
            sat = p.sat,
            clarity = p.clarity,
            polish = p.polish,
            price = p.price,
            name = p.name,
        },
        unitVal = p.price or 1200,
        name = p.name or "挂件",
    })
end

local function moveSel(delta)
    if not S or #(S.seq or {}) < 2 then return end
    local i = S.selIdx or 0
    local j = i + delta
    if j < 1 or j > #S.seq then return end
    S.seq[i], S.seq[j] = S.seq[j], S.seq[i]
    S.selIdx = j
    ensureSelPage()
    Audio.Play("click", 0.5)
    rebuildBracelet3D()
end

local function dupSel()
    if not S or not S.selIdx or S.selIdx < 1 then return end
    local it = S.seq[S.selIdx]
    if not it then return end
    if it.type == "charm" then
        Kit.ShowToast("独件挂件不可同串重复", true)
        return
    end
    if it.beadId then
        addBeadById(it.beadId)
    end
end

local function delSel()
    if not S or not S.selIdx or S.selIdx < 1 or S.selIdx > #S.seq then return end
    table.remove(S.seq, S.selIdx)
    if #S.seq == 0 then
        S.selIdx = 0
    else
        S.selIdx = min(S.selIdx, #S.seq)
    end
    ensureSelPage()
    Audio.Play("click", 0.55)
    rebuildBracelet3D()
end

local function applySymmetry()
    if not S then return end
    local seq = S.seq or {}
    if #seq == 0 then
        Kit.ShowToast("先添加至少1颗珠子", true)
        return
    end
    -- 先在已有串基础上镜像补齐有余量的珠子（跳过独件挂件）
    local added = 0
    local origLen = #seq
    for i = origLen, 1, -1 do
        local it = seq[i]
        if it.type ~= "charm" and it.beadId and availForBead(it.beadId) > 0 then
            if origLen ~= 1 or i ~= 1 then
                local copy = cloneItemForSeq(it)
                seq[#seq + 1] = copy
                added = added + 1
            end
        end
    end
    if added > 0 then
        Audio.Play("sparkle", 0.72)
        ensureSelPage()
        rebuildBracelet3D()
        Kit.ShowToast(string.format("对称补齐 +%d 颗", added))
        return
    end
    -- 若无剩余可镜像补齐，则对现有散珠按对称重排（重珠外扩或中心聚焦）
    if #seq >= 4 then
        local left, right = {}, {}
        table.sort(seq, function(a, b)
            return (tonumber(a.unitVal) or 0) > (tonumber(b.unitVal) or 0)
        end)
        for i, it in ipairs(seq) do
            if i % 2 == 1 then
                left[#left + 1] = it
            else
                table.insert(right, 1, it)
            end
        end
        local merged = {}
        for _, v in ipairs(left) do merged[#merged + 1] = v end
        for _, v in ipairs(right) do merged[#merged + 1] = v end
        S.seq = merged
        Audio.Play("pop", 0.7)
        ensureSelPage()
        rebuildBracelet3D()
        Kit.ShowToast("已重排为对称格局")
    else
        Kit.ShowToast("余珠不足，可去散珠铺补料", true)
    end
end

local function buildPickerItems()
    local tab = (S and S.pickTab) or "jade"
    local list = {}
    if tab == "charm" then
        local _, cu = countUsedInSeq()
        for _, p in ipairs(Store.BraceletCharmCandidates()) do
            if not cu[p.id] then
                local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
                list[#list + 1] = {
                    isCharm = true,
                    pieceId = p.id,
                    piece = p,
                    label = p.name or "挂件",
                    meta = VaultCatalog.PieceMetaLine(p),
                    sub = string.format("%s · %s · %s元", VaultCatalog.PieceLocationTag(p), g.name, Kit.FmtMoney(p.price or 0)),
                    avail = 1,
                }
            end
        end
        return list
    end
    local bu = countUsedInSeq()
    for _, b in ipairs(Store.state.beads or {}) do
        local rem = max(0, (b.qty or 0) - (bu[b.id] or 0))
        if rem > 0 then
            local mt = b.matType or "organic"
            local match = (tab == "jade" and mt == "jade")
                or (tab == "gem" and mt == "gem")
                or (tab == "extra" and (mt == "metal" or mt == "spacer" or mt == "guru" or mt == "organic"))
            if match then
                list[#list + 1] = {
                    isBead = true,
                    bead = b,
                    label = BeadData.ItemDisplayName(b),
                    sub = string.format("余%d · %s元", rem, Kit.FmtMoney(b.unitVal or 100)),
                    avail = rem,
                    rgb = BeadData.BeadColorRgb(b),
                    icon = BeadData.BeadIcon(b),
                }
            end
        end
    end
    return list
end

local function finishBracelet()
    if not S or S.finishing then return end
    local seq = S.seq or {}
    if #seq == 0 then
        Kit.ShowToast("请先添加散珠或挂件", true)
        return
    end
    local cordId = S.cordId or "elastic"
    if Store.CordCount(cordId) <= 0 then
        Kit.ShowToast("编绳不足，请购买或前往坊市配石辅料购绳", true)
        if cordOverlay then cordOverlay:SetVisible(true); S.cordOpen = true end
        return
    end
    local beadUsed, charmUsed = countUsedInSeq()
    for bId, cnt in pairs(beadUsed) do
        local b = Store.FindBead(bId)
        if not b or (b.qty or 0) < cnt then
            Kit.ShowToast("散珠库存不足，请调整序列", true)
            return
        end
    end
    for pId, _ in pairs(charmUsed) do
        if not Store.FindPiece(pId) then
            Kit.ShowToast("所选挂件已不在库存", true)
            return
        end
    end

    S.finishing = true
    for bId, cnt in pairs(beadUsed) do
        Store.TakeBeads(bId, cnt)
    end
    for pId, _ in pairs(charmUsed) do
        Store.RemovePiece(pId)
    end
    Store.TakeCord(cordId, 1)

    local savedItems = {}
    for _, it in ipairs(seq) do
        local c = cloneItemForSeq(it)
        c.beadId = nil
        c.pieceId = nil
        savedItems[#savedItems + 1] = c
    end
    local spec = {
        id = Store.NewId(),
        kind = "bracelet",
        product = "bracelet",
        cordId = cordId,
        items = savedItems,
    }
    local jd = BeadData.JudgeBracelet(spec)
    local saleMul = Config.SaleMultiplier(Store.state)
    local finalPrice = max(200, Config.RoundPrice(jd.value * saleMul))
    spec.price = finalPrice
    spec.grade = jd.grade
    spec.score = jd.q
    spec.harmony = jd.harmony
    spec.unique = jd.unique
    spec.word = jd.word
    spec.beadCount = jd.beadCount
    spec.totalMM = jd.totalMM
    spec.loops = jd.loops
    spec.name = jd.name
    spec.day = Store.state.day or 1

    Store.AddPiece(spec, { toVault = true })
    Store.state.stats.paved = (Store.state.stats.paved or 0) + 1
    Store.Flush()
    Audio.Play("reveal", 0.9)
    App.Goto("reveal", { piece = spec, outcome = jd })
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "精工台",
        onBack = function()
            App.Goto((S and S.returnStage) or "crafthub", (S and S.returnTab) and { tab = S.returnTab } or {})
        end,
    }

    statusPillLbl = UI.Label {
        text = "自由手串 · 准备中",
        fontSize = 12,
        fontFamily = "serif",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    local statusPill = Kit.SkinPanel {
        skin = "card",
        position = "absolute",
        top = 56,
        alignSelf = "center",
        paddingHorizontal = 14,
        height = 28,
        justifyContent = "center",
        alignItems = "center",
        children = { statusPillLbl },
    }

    local stageCanvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            S.stripRects = {}
            S.microRects = {}
            local seq = S.seq or {}
            local stripW = min(w - 24, 366)
            local stripX = floor((w - stripW) * 0.5)
            local stripH = 54
            local stripY = h - 76 - stripH - 12

            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", stripX, stripY, stripW, stripH, MODAL_SLICE, 0.94)

            local innerX = stripX + 26
            local innerW = stripW - 52
            local slotW = floor(innerW / STRIP_PER_PAGE)
            local dotR = min(15, floor((slotW - 4) * 0.5))
            local totalPages = max(1, ceil(max(1, #seq) / STRIP_PER_PAGE))
            S.stripPage = max(1, min(totalPages, S.stripPage or 1))
            local sIdx0 = (S.stripPage - 1) * STRIP_PER_PAGE + 1

            -- 左右翻页微键
            if totalPages > 1 then
                S.stripPrev = { x = stripX + 4, y = stripY + 8, w = 20, h = stripH - 16 }
                S.stripNext = { x = stripX + stripW - 24, y = stripY + 8, w = 20, h = stripH - 16 }
                Draw.Text(vg, stripX + 14, stripY + stripH * 0.5, "‹", 18, S.stripPage > 1 and C.gold or C.text3, "c", "m", "sans", "bold")
                Draw.Text(vg, stripX + stripW - 14, stripY + stripH * 0.5, "›", 18, S.stripPage < totalPages and C.gold or C.text3, "c", "m", "sans", "bold")
            else
                S.stripPrev, S.stripNext = nil, nil
            end

            if #seq == 0 then
                Draw.TextFit(vg, w * 0.5, stripY + stripH * 0.5, "点击「+添珠」选择散珠或库存挂件", innerW, 12, C.text2, "c", "m", "serif", "normal")
            else
                for slot = 1, STRIP_PER_PAGE do
                    local idx = sIdx0 + slot - 1
                    local it = seq[idx]
                    if not it then break end
                    local cx = innerX + (slot - 0.5) * slotW
                    local cy = stripY + stripH * 0.5
                    local isSel = (idx == S.selIdx)
                    S.stripRects[#S.stripRects + 1] = { idx = idx, x = cx - slotW * 0.5, y = stripY, w = slotW, h = stripH }
                    if isSel then
                        nvgBeginPath(vg)
                        nvgCircle(vg, cx, cy, dotR + 3.5)
                        nvgStrokeColor(vg, Theme.Nvg(C.gold, 240))
                        nvgStrokeWidth(vg, 2.0)
                        nvgStroke(vg)
                    end
                    drawBeadThumb(vg, it, cx, cy, dotR * 2.0)
                end
            end

            -- 选中珠上方 4 个微调浮动键
            if S.selIdx and S.selIdx >= 1 and S.selIdx <= #seq then
                local btns = {
                    { act = "left",  lbl = "←" },
                    { act = "right", lbl = "→" },
                    { act = "dup",   lbl = "+" },
                    { act = "del",   lbl = "×" },
                }
                local bw, bh, bgap = 34, 28, 8
                local tot = #btns * bw + (#btns - 1) * bgap
                local bx0 = floor((w - tot) * 0.5)
                local by0 = stripY - bh - 8
                for bi, b in ipairs(btns) do
                    local bx = bx0 + (bi - 1) * (bw + bgap)
                    S.microRects[bi] = { act = b.act, x = bx, y = by0, w = bw, h = bh }
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", bx, by0, bw, bh, CARD_SLICE, 0.96)
                    local col = (b.act == "del") and C.danger or C.gold
                    Draw.Text(vg, bx + bw * 0.5, by0 + bh * 0.5, b.lbl, 14, col, "c", "m", "sans", "bold")
                end
            end
        end,
        onDown = function(x, y)
            if not S or S.pickOpen or S.cordOpen then return end
            for _, mr in ipairs(S.microRects or {}) do
                if x >= mr.x and x <= mr.x + mr.w and y >= mr.y and y <= mr.y + mr.h then
                    S.downHit = mr.act
                    return
                end
            end
            if S.stripPrev and x >= S.stripPrev.x and x <= S.stripPrev.x + S.stripPrev.w and y >= S.stripPrev.y and y <= S.stripPrev.y + S.stripPrev.h then
                S.downHit = "prev"
                return
            end
            if S.stripNext and x >= S.stripNext.x and x <= S.stripNext.x + S.stripNext.w and y >= S.stripNext.y and y <= S.stripNext.y + S.stripNext.h then
                S.downHit = "next"
                return
            end
            for _, sr in ipairs(S.stripRects or {}) do
                if x >= sr.x and x <= sr.x + sr.w and y >= sr.y and y <= sr.y + sr.h then
                    S.downHit = "sel_" .. tostring(sr.idx)
                    S.selIdx = sr.idx
                    Audio.Play("click", 0.45)
                    rebuildBracelet3D()
                    return
                end
            end
            S.downP = { x = x, y = y }
            if S.turn then S.turn:Start() end
        end,
        onMove = function(x, y)
            if not S or not S.downP or not S.turn then return end
            S.turn:Move(x - S.downP.x, y - S.downP.y)
            S.downP = { x = x, y = y }
        end,
        onUp = function()
            if not S then return end
            if S.downHit then
                local h = S.downHit
                S.downHit = nil
                if h == "left" then moveSel(-1)
                elseif h == "right" then moveSel(1)
                elseif h == "dup" then dupSel()
                elseif h == "del" then delSel()
                elseif h == "prev" and (S.stripPage or 1) > 1 then
                    S.stripPage = S.stripPage - 1
                    Audio.Play("click", 0.45)
                elseif h == "next" then
                    local tp = max(1, ceil(max(1, #(S.seq or {})) / STRIP_PER_PAGE))
                    if (S.stripPage or 1) < tp then
                        S.stripPage = S.stripPage + 1
                        Audio.Play("click", 0.45)
                    end
                end
                return
            end
            if S.downP and S.turn then S.turn:End() end
            S.downP = nil
        end,
    }

    -- 添珠分页纯图网格弹窗
    for _, tb in ipairs(PICK_TABS) do
        local b = Kit.Btn {
            text = tb.label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 34,
            fontSize = 12,
            onClick = function()
                if S then
                    S.pickTab = tb.key
                    S.pickPage = 1
                    Audio.Play("click", 0.5)
                end
            end,
        }
        pickTabBtns[tb.key] = b
    end
    local pickCanvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.pickOpen then return end
            local ly = {
                mw = min(w - 20, 368),
                mh = min(h - 90, 448),
            }
            ly.mx = floor((w - ly.mw) * 0.5)
            ly.my = floor((h - ly.mh) * 0.5)
            S.pickLy = ly

            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, h)
            nvgFillColor(vg, nvgRGBA(6, 8, 8, 200))
            nvgFill(vg)

            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", ly.mx, ly.my, ly.mw, ly.mh, MODAL_SLICE, 1.0)
            Draw.Text(vg, ly.mx + 18, ly.my + 26, "选择添串用料", 16.5, C.gold, "l", "m", "serif", "bold")
            Draw.Text(vg, ly.mx + ly.mw - 18, ly.my + 26, string.format("共%d颗", Store.TotalBeadCount()), 12, C.paper2, "r", "m", "sans", "normal")

            for _, tb in ipairs(PICK_TABS) do
                if pickTabBtns[tb.key] then
                    pickTabBtns[tb.key]:SetActive(S.pickTab == tb.key, "gold")
                end
            end

            local items = buildPickerItems()
            local totalP = max(1, ceil(max(1, #items) / PICK_PER_PAGE))
            S.pickPage = max(1, min(totalP, S.pickPage or 1))
            S.pickCells = {}

            local gx0 = ly.mx + 14
            local gy0 = ly.my + 92
            local gap = 8
            local cw = floor((ly.mw - 28 - gap * 3) / 4)
            local ch = floor((ly.mh - 196) / 2)

            if #items == 0 then
                Draw.TextFit(vg, ly.mx + ly.mw * 0.5, gy0 + ch,
                    S.pickTab == "charm" and "暂无可挂的库存成品" or "此分类暂无散珠，可车珠/磨珠或去散珠铺",
                    ly.mw - 40, 12.5, C.text2, "c", "m", "serif", "normal")
            else
                local i0 = (S.pickPage - 1) * PICK_PER_PAGE + 1
                for k = 1, PICK_PER_PAGE do
                    local it = items[i0 + k - 1]
                    if not it then break end
                    local colIdx = (k - 1) % 4
                    local rowIdx = floor((k - 1) / 4)
                    local cx = gx0 + colIdx * (cw + gap)
                    local cy = gy0 + rowIdx * (ch + gap)
                    S.pickCells[#S.pickCells + 1] = { x = cx, y = cy, w = cw, h = ch, item = it }
                    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", cx, cy, cw, ch, CARD_SLICE, 0.98)
                    local iconSz = min(cw - 14, ch - 26)
                    local icx, icy = cx + cw * 0.5, cy + (ch - 18) * 0.52
                    if it.isCharm then
                        Draw.ImageBox(vg, BeadData.BeadIcon({ type = "charm", pieceSpec = it.piece }), icx, icy, iconSz, iconSz, 0, 1.0)
                    else
                        drawBeadThumb(vg, it.bead, icx, icy, iconSz)
                    end
                    Draw.TextFit(vg, cx + cw * 0.5, cy + ch - 11, it.label, cw - 6, 10, C.paper, "c", "m", "serif", "normal")
                    -- 数量角标
                    Draw.RoundRect(vg, cx + cw - 24, cy + 4, 20, 14, 7, nvgRGBA(16, 22, 18, 225), nvgRGBA(223, 193, 134, 180), 0.9)
                    Draw.Text(vg, cx + cw - 14, cy + 11, tostring(it.avail), 9.5, C.gold, "c", "m", "sans", "bold")
                end
            end
            Draw.Text(vg, ly.mx + ly.mw * 0.5, ly.my + ly.mh - 74, string.format("%d / %d 页", S.pickPage, totalP), 11.5, C.text2, "c", "m", "sans", "normal")
        end,
        onUp = function(x, y)
            if not S or not S.pickOpen then return end
            for _, cell in ipairs(S.pickCells or {}) do
                if x >= cell.x and x <= cell.x + cell.w and y >= cell.y and y <= cell.y + cell.h then
                    local it = cell.item
                    if it.isCharm then
                        addCharmByPieceId(it.pieceId)
                    elseif it.bead then
                        addBeadById(it.bead.id)
                    end
                    return
                end
            end
        end,
    }

    local pickModalPanel = Kit.SkinPanel {
        skin = "modal",
        position = "absolute",
        top = "50%",
        left = "50%",
        width = 0,
        height = 0,
        pointerEvents = "none",
    }
    local function closePicker()
        if S then S.pickOpen = false end
        if pickerOverlay then pickerOverlay:SetVisible(false) end
    end
    pickerOverlay = UI.Panel {
        id = "beadPickerOverlay",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        zIndex = 60,
        visible = false,
        pointerEvents = "auto",
        children = {
            pickCanvas,
            UI.Panel {
                position = "absolute",
                left = 24,
                right = 24,
                top = "50%",
                marginTop = -172,
                flexDirection = "row",
                gap = 6,
                children = { pickTabBtns.jade, pickTabBtns.gem, pickTabBtns.extra, pickTabBtns.charm },
            },
            UI.Panel {
                position = "absolute",
                left = 24,
                right = 24,
                top = "50%",
                marginTop = 166,
                flexDirection = "row",
                gap = 8,
                children = {
                    Kit.Btn {
                        text = "上页",
                        variant = "secondary",
                        width = 64,
                        height = 38,
                        fontSize = 12,
                        onClick = function()
                            if S and (S.pickPage or 1) > 1 then
                                S.pickPage = S.pickPage - 1
                                Audio.Play("click", 0.5)
                            end
                        end,
                    },
                    Kit.Btn {
                        text = "下页",
                        variant = "secondary",
                        width = 64,
                        height = 38,
                        fontSize = 12,
                        onClick = function()
                            if S then
                                local tp = max(1, ceil(max(1, #buildPickerItems()) / PICK_PER_PAGE))
                                if (S.pickPage or 1) < tp then
                                    S.pickPage = S.pickPage + 1
                                    Audio.Play("click", 0.5)
                                end
                            end
                        end,
                    },
                    Kit.Btn {
                        text = "去散珠铺",
                        variant = "jade",
                        flexGrow = 1,
                        height = 38,
                        fontSize = 12,
                        onClick = function()
                            closePicker()
                            App.Goto("market_hub", { view = "melee_shop", meleeTab = "beads" })
                        end,
                    },
                    Kit.Btn {
                        text = "完成",
                        variant = "gold",
                        width = 72,
                        height = 38,
                        fontSize = 12.5,
                        onClick = closePicker,
                    },
                },
            },
            pickModalPanel,
        },
    }

    -- 绳结选择窗
    local cordCanvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.cordOpen then return end
            local mw = min(w - 28, 344)
            local mh = 368
            local mx = floor((w - mw) * 0.5)
            local my = floor((h - mh) * 0.5)

            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, h)
            nvgFillColor(vg, nvgRGBA(6, 8, 8, 200))
            nvgFill(vg)

            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", mx, my, mw, mh, MODAL_SLICE, 1.0)
            Draw.Text(vg, mx + 18, my + 24, "选择手串绳结", 16.5, C.gold, "l", "m", "serif", "bold")

            S.cordRows = {}
            local rx = mx + 14
            local rw = mw - 28
            local rh = 52
            for i, cid in ipairs(BeadData.CORD_ORDER) do
                local def = BeadData.CordDef(cid)
                local ry = my + 48 + (i - 1) * (rh + 6)
                local isSel = (S.cordId == cid)
                local own = Store.CordCount(cid)
                S.cordRows[i] = { x = rx, y = ry, w = rw, h = rh, cordId = cid }
                Draw.NineSlice(vg, isSel and "Textures/UI/btn_ink_active.png" or "Textures/UI/card_jade_item.png", rx, ry, rw, rh, CARD_SLICE, 0.98)
                local tc = nvgRGBA(to255(def.rgb[1]), to255(def.rgb[2]), to255(def.rgb[3]), 255)
                Draw.ImageBox(vg, def.icon, rx + 26, ry + rh * 0.5, 34, 34, 0, 1.0, (cid == "red_silk") and nil or tc)
                Draw.Text(vg, rx + 52, ry + rh * 0.34, def.name, 13, isSel and C.gold or C.paper, "l", "m", "serif", "bold")
                Draw.Text(vg, rx + 52, ry + rh * 0.68, string.format("%s · +%d估价", def.style or "", def.bonus or 0), 10.5, C.text2, "l", "m", "sans", "normal")
                local rTxt = (own > 0) and string.format("持有 %d条", own) or string.format("急购%d元", def.price)
                local rCol = (own > 0) and C.jade or C.warn
                Draw.Text(vg, rx + rw - 12, ry + rh * 0.5, rTxt, 11.5, rCol, "r", "m", "sans", "bold")
            end
        end,
        onUp = function(x, y, w, h)
            if not S or not S.cordOpen then return end
            for _, rc in ipairs(S.cordRows or {}) do
                if x >= rc.x and x <= rc.x + rc.w and y >= rc.y and y <= rc.y + rc.h then
                    local cid = rc.cordId
                    local def = BeadData.CordDef(cid)
                    if Store.CordCount(cid) <= 0 then
                        if not Economy.SpendMoney(def.price, "购入" .. def.name) then
                            Kit.ShowToast("资金不足", true)
                            return
                        end
                        Store.AddCord(cid, 1)
                        Audio.Play("coin", 0.8)
                        Kit.ShowToast("购入 " .. def.name)
                        Kit.RefreshChrome()
                    else
                        Audio.Play("click", 0.55)
                    end
                    S.cordId = cid
                    S.cordOpen = false
                    if cordOverlay then cordOverlay:SetVisible(false) end
                    rebuildBracelet3D()
                    return
                end
            end
            local mw, mh = min(w - 28, 344), 368
            local mx, my = floor((w - mw) * 0.5), floor((h - mh) * 0.5)
            if x < mx or x > mx + mw or y < my or y > my + mh then
                S.cordOpen = false
                if cordOverlay then cordOverlay:SetVisible(false) end
            end
        end,
    }
    cordOverlay = UI.Panel {
        id = "cordPickerOverlay",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        zIndex = 65,
        visible = false,
        pointerEvents = "auto",
        children = { cordCanvas },
    }

    local addBeadBtn = Kit.Btn {
        text = "+添珠",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = function()
            if not S then return end
            S.pickOpen = true
            S.pickPage = 1
            Audio.Play("click", 0.55)
            if pickerOverlay then pickerOverlay:SetVisible(true) end
        end,
    }
    local cordBtn = Kit.Btn {
        text = "绳结",
        variant = "secondary",
        width = 68,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = function()
            if not S then return end
            S.cordOpen = true
            Audio.Play("click", 0.55)
            if cordOverlay then cordOverlay:SetVisible(true) end
        end,
    }
    local symBtn = Kit.Btn {
        text = "对称",
        variant = "jade",
        width = 68,
        height = 46,
        paddingHorizontal = 4,
        fontSize = 12.5,
        onClick = applySymmetry,
    }
    finishBtn = Kit.Btn {
        text = "收口成串",
        variant = "gold",
        flexGrow = 1.25,
        flexBasis = 0,
        height = 46,
        paddingHorizontal = 6,
        fontSize = 13.5,
        onClick = finishBracelet,
    }

    page = UI.Panel {
        id = "braceletDiyPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            stageCanvas,
            topbar,
            statusPill,
            UI.Panel {
                position = "absolute",
                left = 14,
                right = 14,
                bottom = 22,
                flexDirection = "row",
                gap = 6,
                children = { addBeadBtn, cordBtn, symBtn, finishBtn },
            },
            pickerOverlay,
            cordOverlay,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Gfx.Set3DActive(true)
    local root = Gfx.scene:CreateChild("BraceletDIYStage")
    Bench.Setup(root, { cam = { 0, 3.2, -7.2 }, look = { 0, 0.05, 0 }, fov = 38, floor = "leather", floorY = -1.30, shadowR = 1.65 })
    if Gfx.keyLight then Gfx.keyLight.brightness = 1.85 end
    if Gfx.rimLight then Gfx.rimLight.brightness = 1.05 end

    local holder = root:CreateChild("BraceletTurn")
    holder.position = Vector3(0, 0.54, 0)
    holder.rotation = Quaternion(-48, 0, 0)

    local seq = {}
    if type(data.initialItems) == "table" then
        for _, it in ipairs(data.initialItems) do
            seq[#seq + 1] = it
        end
    end

    local initCord = data.cordId
    if not initCord then
        for _, cid in ipairs(BeadData.CORD_ORDER) do
            if Store.CordCount(cid) > 0 then
                initCord = cid
                break
            end
        end
        initCord = initCord or "elastic"
    end

    S = {
        root = root,
        holder = holder,
        turn = Bench.Turn.new(holder, { mode = "turntable", yaw = 0, pitch = -48, auto = 0.0, minP = -88, maxP = 88 }),
        seq = seq,
        selIdx = #seq > 0 and #seq or 0,
        stripPage = 1,
        cordId = initCord,
        pickTab = "jade",
        pickPage = 1,
        pickOpen = false,
        cordOpen = false,
        returnStage = data.returnStage or "crafthub",
        returnTab = data.returnTab or "multi",
        finishing = false,
    }
    if pickerOverlay then pickerOverlay:SetVisible(false) end
    if cordOverlay then cordOverlay:SetVisible(false) end
    rebuildBracelet3D()
    Kit.RefreshChrome()
end

function M.Resize()
    CanvasMetrics.Update()
end

function M.Update(dt)
    if not S then return end
    if S.turn then S.turn:Update(dt) end
    if S.handle and S.handle.Update then S.handle:Update() end
end

function M.Exit()
    if pickerOverlay then pickerOverlay:SetVisible(false) end
    if cordOverlay then cordOverlay:SetVisible(false) end
    if S then
        if S.handle then S.handle:Destroy(); S.handle = nil end
        if S.root then S.root:Remove(); S.root = nil end
    end
    S = nil
end

function M._GetQa()
    return {
        S = function() return S end,
        addBeadById = addBeadById,
        addCharmByPieceId = addCharmByPieceId,
        setCord = function(cid)
            if S then S.cordId = cid; rebuildBracelet3D() end
        end,
        applySymmetry = applySymmetry,
        finishBracelet = finishBracelet,
        openPicker = function(tab)
            if S then
                S.pickTab = tab or "jade"
                S.pickPage = 1
                S.pickOpen = true
                if pickerOverlay then pickerOverlay:SetVisible(true) end
            end
        end,
        closePicker = function()
            if S then S.pickOpen = false end
            if pickerOverlay then pickerOverlay:SetVisible(false) end
        end,
        finishBtn = finishBtn,
    }
end

return M
