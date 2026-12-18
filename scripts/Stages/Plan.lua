-- 设计切工：计算 4 种切工在原石晶体内的最大可容缩放与摆放姿态，金色线框透视预览
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Gem = require("Gem/Gem")
local GemMat = require("Gem/GemMat")
local Cuts = require("Data/Cuts")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local Rough = require("Gem/Rough")
local Judge = require("Core/Judge")
local Economy = require("Core/Economy")
local BeadData = require("Data/BeadData")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local PI, min, max = math.pi, math.min, math.max

---@type table|nil
local S = nil
---@type table|nil
local page
---@type table<string, table>
local cutBtns = {}
---@type table<integer, table>
local splitBtns = {}

local SPLIT_OPTIONS = {
    { n = 1, label = "整颗精雕" },
    { n = 2, label = "一石分2颗" },
    { n = 3, label = "一石分3颗" },
}

local function fitCut(cut, xtal, seed)
    local cvs = Poly.VerticesOf(Poly.BuildPolytope(cut.planes))
    local xvs = Poly.VerticesOf(Poly.BuildPolytope(xtal))
    local cx, cy, cz = 0, 0, 0
    for _, v in ipairs(xvs) do cx, cy, cz = cx + v.x, cy + v.y, cz + v.z end
    local inv = 1 / max(1, #xvs)
    local c0 = V(cx * inv, cy * inv, cz * inv)

    local rots = {}
    local axes = {
        { 0, 0, 0 }, { PI * 0.5, 0, 0 }, { -PI * 0.5, 0, 0 },
        { PI, 0, 0 }, { 0, 0, PI * 0.5 }, { 0, 0, -PI * 0.5 },
    }
    for _, a in ipairs(axes) do
        for k = 0, 3 do
            rots[#rots + 1] = Poly.Mat4Euler(a[1], k * PI * 0.25, a[3])
        end
    end
    local r = Judge.Rng(seed)
    for _ = 1, 24 do
        rots[#rots + 1] = Poly.Mat4Euler(r() * 6.28, r() * 6.28, r() * 6.28)
    end

    local best = { s = 0, R = rots[1], c = c0 }
    local tmp = {}
    local function tryFit(R, c)
        for i = 1, #cvs do tmp[i] = Poly.TransformPoint(R, cvs[i]) end
        local s = Poly.MaxScaleInside(tmp, xtal, c)
        if s > best.s then
            best = { s = s, R = R, c = c }
        end
    end

    for _, R in ipairs(rots) do tryFit(R, c0) end
    for i = 1, 36 do
        local k = 1 - (i - 1) / 36
        local jr = Poly.Mat4Euler((r() - 0.5) * 0.3 * k, (r() - 0.5) * 0.3 * k, (r() - 0.5) * 0.3 * k)
        local R2 = Poly.Mat4Mul(best.R, jr)
        local c2 = V(best.c.x + (r() - 0.5) * 0.12 * k, best.c.y + (r() - 0.5) * 0.12 * k, best.c.z + (r() - 0.5) * 0.12 * k)
        tryFit(R2, c2)
    end
    best.s = best.s * 0.985
    return best
end

local CUTS_NOTE = {
    round = "圆钻明亮 · 火彩最足",
    oval = "椭圆明亮 · 显台面显大",
    emerald = "祖母绿阶梯 · 保重显深色",
    princess = "公主方 · 四角利落闪耀",
    cabochon = "高拱素面 · 聚星光猫眼",
}

local CUT_ORDER = { "round", "oval", "emerald", "princess", "cabochon" }
local SHORT_CUT_NAME = {
    round = "圆钻",
    oval = "椭圆",
    emerald = "祖母",
    princess = "公主",
    cabochon = "素面",
}

local function fillMultiWireGeometry(geom, polys)
    geom:Clear()
    geom:SetNumGeometries(1)
    geom:BeginGeometry(0, LINE_LIST)

    local function keyOf(p)
        return math.floor(p.x * 10000 + 0.5) .. "," .. math.floor(p.y * 10000 + 0.5) .. "," .. math.floor(p.z * 10000 + 0.5)
    end

    local va, vb = Vector3(0, 0, 0), Vector3(0, 0, 0)
    for _, poly in ipairs(polys) do
        local seen = {}
        for _, f in ipairs(poly.faces) do
            local vs = f.verts
            local nvs = #vs
            for i = 1, nvs do
                local a = vs[i]
                local b = vs[(i % nvs) + 1]
                local ka, kb = keyOf(a), keyOf(b)
                local k = ka < kb and (ka .. "|" .. kb) or (kb .. "|" .. ka)
                if not seen[k] then
                    seen[k] = true
                    va.x, va.y, va.z = a.x, a.y, a.z
                    vb.x, vb.y, vb.z = b.x, b.y, b.z
                    geom:DefineVertex(va)
                    geom:DefineVertex(vb)
                end
            end
        end
    end
    geom:Commit()
end

local function cloneRawPlanes(planes)
    local raw = {}
    for _, p in ipairs(planes) do
        raw[#raw + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d, tier = p.tier or "xtal" }
    end
    return raw
end

local function cloneV3Planes(planes, polishVal)
    local out = {}
    for _, p in ipairs(planes) do
        out[#out + 1] = { n = V(p.n.x, p.n.y, p.n.z), d = p.d, tier = p.tier or "xtal", polish = polishVal or p.polish or 0.24 }
    end
    return out
end

-- 沿原晶最长轴将凸多面体锯切为 splitN 块（保留 0.05 锯缝间距）
local function buildSplitPieces(xtal, xtalVol, roughCt, sp, splitN)
    if splitN == 1 then
        local poly = Poly.BuildPolytope(xtal)
        local b = Poly.BoundsOf(poly)
        return {
            {
                planes = cloneV3Planes(xtal, 0.24),
                xtalRaw = cloneRawPlanes(xtal),
                vol = xtalVol,
                roughCt = roughCt,
                center = b.center,
            },
        }
    end

    local fullPoly = Poly.BuildPolytope(xtal)
    local vs = Poly.VerticesOf(fullPoly)
    if #vs < 4 then return nil end
    local minX, maxX = math.huge, -math.huge
    local minY, maxY = math.huge, -math.huge
    local minZ, maxZ = math.huge, -math.huge
    for _, v in ipairs(vs) do
        if v.x < minX then minX = v.x end
        if v.x > maxX then maxX = v.x end
        if v.y < minY then minY = v.y end
        if v.y > maxY then maxY = v.y end
        if v.z < minZ then minZ = v.z end
        if v.z > maxZ then maxZ = v.z end
    end
    local spanX, spanY, spanZ = maxX - minX, maxY - minY, maxZ - minZ
    local ax, lo, hi
    if spanY >= spanX and spanY >= spanZ then
        ax, lo, hi = V(0, 1, 0), minY, maxY
    elseif spanX >= spanZ then
        ax, lo, hi = V(1, 0, 0), minX, maxX
    else
        ax, lo, hi = V(0, 0, 1), minZ, maxZ
    end

    local kerf = 0.025
    local pieces = {}
    for i = 1, splitN do
        local t0 = lo + (hi - lo) * ((i - 1) / splitN)
        local t1 = lo + (hi - lo) * (i / splitN)
        local subPlanes = cloneV3Planes(xtal, 0.24)
        if i > 1 then
            subPlanes[#subPlanes + 1] = Poly.Plane(V(-ax.x, -ax.y, -ax.z), -(t0 + kerf), "xtal")
        end
        if i < splitN then
            subPlanes[#subPlanes + 1] = Poly.Plane(V(ax.x, ax.y, ax.z), t1 - kerf, "xtal")
        end
        local poly = Poly.BuildPolytope(subPlanes)
        local vol = Poly.VolumeOf(poly)
        local rawCtNoMul = vol * (Config.ROUGH_MM ^ 3) * 1e-3 * sp.density / 0.2
        if #poly.faces < 5 or vol < 0.04 or rawCtNoMul < 0.22 then
            return nil
        end
        local cMul = (S and S.sess and S.sess.rough and tonumber(S.sess.rough.caratMul)) or 1.0
        local subRoughCt = rawCtNoMul * cMul
        local b = Poly.BoundsOf(poly)
        pieces[#pieces + 1] = {
            planes = subPlanes,
            xtalRaw = cloneRawPlanes(subPlanes),
            vol = vol,
            roughCt = subRoughCt,
            center = b.center,
        }
    end
    return pieces
end

local function updateWireAndMetrics()
    if not S then return end
    local spEntry = S.splits and S.splits[S.splitN]
    local pack = spEntry and spEntry.byCut[S.cutId]
    if not pack then return end

    for k, btn in pairs(cutBtns) do
        btn:SetStyle({ borderColor = k == S.cutId and C.gold or C.line2 })
    end
    for n, btn in pairs(splitBtns) do
        local valid = S.splits[n] and S.splits[n].feasible
        btn:SetDisabled(not valid)
        btn:SetStyle({ borderColor = n == S.splitN and C.gold or C.line2 })
    end

    if S.ghostNode then S.ghostNode:Remove() end
    local polys = {}
    for _, pc in ipairs(pack.pieces) do
        local f = pc.fit
        local m = Poly.Mat4Mul(Poly.Mat4Translation(f.c.x, f.c.y, f.c.z), Poly.Mat4Mul(f.R, Poly.Mat4Scale(f.s)))
        local planes = Poly.TransformPlanes(f.cut.planes, m)
        polys[#polys + 1] = Poly.BuildPolytope(planes)
    end

    local gn = S.spin:CreateChild("GhostWire")
    local cg = gn:CreateComponent("CustomGeometry")
    fillMultiWireGeometry(cg, polys)
    local wmat = Material:new()
    if wmat:SetSurfaceShader("Shaders/BLGL/WireGhost.shader") then
        wmat:SetShaderParameter("u_color", Variant(Vector4(0.98, 0.82, 0.48, 0.92)))
        cg:SetMaterial(wmat)
    else
        cg:SetMaterial(Gfx.MatUnlit({ 0.95, 0.80, 0.48 }))
    end
    S.ghostNode = gn

    local id = S.cutId
    local sp = Species.SPECIES[S.sess.rough.species]
    local mInfo = pack.mInfo or Config.CutMasteryInfo(Store.state, id)
    local spec = Cuts.CUT_SPECS[id] or Cuts.CUT_SPECS.round
    S.infoCt = string.format("%.2fct", pack.sumCt)
    S.infoYield = string.format("%d%%", math.floor(pack.totalYield * 100 + 0.5))
    S.infoRisk = mInfo.riskText or "稳妥"
    S.infoRiskWarn = mInfo.riskPct > 18
    S.infoVal = "~" .. Kit.FmtMoney(pack.sumVal or 0, "元")
    if S.splitN > 1 then
        S.noteLine = string.format("一石分%d颗 · 均重%.2fct · 副料×%d入仓库", S.splitN, pack.sumCt / S.splitN, S.splitN - 1)
    elseif pack.order then
        S.noteLine = string.format("委托指定 · %s · 赏%s元", pack.order.title, Kit.FmtMoney(pack.order.reward or 0))
    else
        S.noteLine = (spec and spec.tag) or (CUTS_NOTE[id] or sp.note)
    end
end

local function selectCut(id)
    if not S then return end
    S.cutId = id
    updateWireAndMetrics()
end

local function selectSplit(n)
    if not S or not S.splits or not S.splits[n] or not S.splits[n].feasible then return end
    S.splitN = n
    updateWireAndMetrics()
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function()
            if S and S.sess and S.sess.rough and not S.returned then
                S.returned = true
                local r = S.sess.rough
                r.preStripped = true
                if S.sess.xtal then r.xtal = S.sess.xtal end
                if S.sess.xtalVol then r.xtalVol = S.sess.xtalVol end
                if S.sess.roughCt then r.roughCt = S.sess.roughCt end
                Store.ReturnWarehouseRough(r)
                Kit.ShowToast("原晶已退回原石仓库")
            end
            App.Goto("workshop", {})
        end,
    }

    cutBtns = {}
    local row = {}
    for _, id in ipairs(CUT_ORDER) do
        local b = Kit.Btn {
            text = SHORT_CUT_NAME[id] or Cuts.CUTS[id].name,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 44,
            paddingHorizontal = 2,
            fontSize = 11.5,
            onClick = function() selectCut(id) end,
        }
        cutBtns[id] = b
        row[#row + 1] = b
    end

    splitBtns = {}
    local splitRow = {}
    for _, opt in ipairs(SPLIT_OPTIONS) do
        local sb = Kit.Btn {
            text = opt.label,
            variant = "secondary",
            flexGrow = 1,
            height = 36,
            paddingHorizontal = 4,
            fontSize = 12,
            onClick = function() selectSplit(opt.n) end,
        }
        splitBtns[opt.n] = sb
        splitRow[#splitRow + 1] = sb
    end

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 5, 2)
            local sp = Species.SPECIES[S.sess.rough.species]
            Draw.Text(vg, w * 0.5, 82, string.format("%s · 原晶 %.2fct", sp.name, S.sess.roughCt or 0), 13, C.text2, "c", "m", "serif", "bold", 1)

            local phenom = S.sess.rough.phenom or S.sess.rough.rare
            local hasSweetBand = Config.HasAbility(Store.state, "faceting")
            if phenom == "star" or phenom == "catseye" then
                local ph = Judge.PhenomInfo(phenom)
                local phName = ph and ph.name or "光学异象"
                local isCab = S.cutId == "cabochon"
                local tipText = isCab and ("高拱素面激发" .. phName) or "见丝绢异象 · 刻面将切碎星光"
                local tipCol = isCab and C.jade or C.warn
                local tipY = hasSweetBand and (h - 310) or (h - 282)
                Draw.RoundRect(vg, 28, tipY, w - 56, 24, 6, nvgRGBA(16, 22, 20, 228), Theme.Nvg(tipCol, 195), 1.0)
                Draw.TextFit(vg, w * 0.5, tipY + 12, tipText, w - 68, 11.5, tipCol, "c", "m", "serif", "bold")
            end

            -- 切工技艺 Lv3+：显甜区色带
            if hasSweetBand then
                local mInfo = Config.CutMasteryInfo(Store.state, S.cutId)
                local sweetFrac = max(0.22, min(0.66, (mInfo.sweetScale or 1.0) * 0.24))
                local sbX, sbY, sbW, sbH = 24, h - 274, w - 48, 18
                Draw.RoundRect(vg, sbX, sbY, sbW, sbH, 5, nvgRGBA(168, 48, 44, 190), nvgRGBA(201, 166, 107, 130), 0.9)
                local amW = min(sbW - 8, sbW * min(0.88, sweetFrac + 0.20))
                Draw.RoundRect(vg, sbX + (sbW - amW) * 0.5, sbY + 1, amW, sbH - 2, 4, nvgRGBA(208, 160, 64, 215))
                local grW = sbW * sweetFrac
                Draw.RoundRect(vg, sbX + (sbW - grW) * 0.5, sbY + 1, grW, sbH - 2, 4, nvgRGBA(58, 178, 120, 235))
                Draw.TextFit(vg, w * 0.5, sbY + 9, string.format("甜区色带 · 容错×%.2f", mInfo.sweetScale or 1.0), sbW - 12, 10.5, C.paper, "c", "m", "sans", "bold")
            end

            -- 四项切工权衡指标（估重 / 保重 / 工艺风险 / 预估身价）
            local cardY = h - 250
            Draw.PlaqueBox(vg, 14, cardY, w - 28, 58, 10)
            local colW = (w - 28) / 4
            local vals = {
                { S.infoCt or "--", "估重", C.gold },
                { S.infoYield or "--", "保重率", C.paper },
                { S.infoRisk or "--", "工艺风险", S.infoRiskWarn and C.warn or C.jade },
                { S.infoVal or "--", "预估身价", C.gold },
            }
            for i, v in ipairs(vals) do
                local cx = 14 + colW * (i - 0.5)
                Draw.TextFit(vg, cx, cardY + 21, v[1], colW - 8, 13.5, v[3], "c", "m", "sans", "bold")
                Draw.Text(vg, cx, cardY + 41, v[2], 10.5, C.text2, "c", "m", "serif")
            end
            Draw.TextFit(vg, w * 0.5, h - 177, S.noteLine or "", w - 34, 12, C.text2, "c", "m", "serif")
        end,
        onDown = function(x, y)
            if not S then return end
            S.downP = { x = x, y = y }
            S.turn:Start()
        end,
        onMove = function(x, y)
            if not S or not S.downP then return end
            S.turn:Move(x - S.downP.x, y - S.downP.y)
            S.downP = { x = x, y = y }
        end,
        onUp = function()
            if S then S.downP = nil; S.turn:End() end
        end,
    }

    page = UI.Panel {
        id = "planPage",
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
                bottom = 126,
                flexDirection = "row",
                gap = 6,
                pointerEvents = "box-none",
                children = splitRow,
            },
            UI.Panel {
                position = "absolute",
                left = 14,
                right = 14,
                bottom = 76,
                flexDirection = "row",
                gap = 4,
                pointerEvents = "box-none",
                children = row,
            },
            UI.Panel {
                position = "absolute",
                left = 20,
                right = 20,
                bottom = 22,
                flexDirection = "row",
                gap = 8,
                children = {
                    Kit.Btn {
                        text = "磨珠",
                        variant = "jade",
                        width = 96,
                        paddingHorizontal = 4,
                        onClick = function()
                            if not S or not S.sess or not S.sess.rough then return end
                            local spec, qty = BeadData.MakeGemBeadsFromRough(S.sess.rough, S.sess.roughCt, "faceted")
                            Store.AddBeads(spec, qty)
                            Store.Flush()
                            Audio.Play("sparkle", 0.85)
                            Kit.ShowToast(string.format("磨制 %s ×%d颗，已入珠匣", spec.name or "宝珠", qty))
                            App.Goto("workshop", {})
                        end,
                    },
                    Kit.Btn {
                        text = "开始刻面",
                        variant = "primary",
                        flexGrow = 1,
                        onClick = function()
                            if not S then return end
                            local spEntry = S.splits and S.splits[S.splitN]
                            local pack = spEntry and spEntry.byCut[S.cutId]
                            if not pack or not pack.pieces or #pack.pieces == 0 then return end
                            local p1 = pack.pieces[1]
                            if S.splitN > 1 and Store.WarehouseFree() < (S.splitN - 1) then
                                Kit.ShowToast("仓库余位不足，请先清理或扩容", true)
                                return
                            end
                            S.sess.cutId = S.cutId
                            if S.splitN > 1 then
                                S.sess.xtal = p1.xtalRaw
                                S.sess.xtalVol = p1.vol
                                S.sess.roughCt = p1.roughCt
                                local r0 = S.sess.rough
                                for i = 2, #pack.pieces do
                                    local sub = pack.pieces[i]
                                    local centered = Poly.TransformPlanes(sub.planes, Poly.MatTranslation(-sub.center.x, -sub.center.y, -sub.center.z))
                                    Store.AddWarehouseRough({
                                        id = Store.NewId(),
                                        kind = "gem",
                                        preStripped = true,
                                        species = r0.species,
                                        habit = r0.habit,
                                        matrix = r0.matrix,
                                        sat = r0.sat,
                                        clarity = r0.clarity,
                                        rare = r0.rare,
                                        phenom = r0.phenom,
                                        caratMul = r0.caratMul,
                                        giantTag = r0.giantTag,
                                        originId = r0.originId,
                                        originName = r0.originName,
                                        costPaid = r0.costPaid and math.floor(r0.costPaid / S.splitN) or nil,
                                        partner = r0.partner,
                                        seed = ((r0.seed or 1) + i * 137) & 0x7FFFFFFF,
                                        size = r0.size,
                                        shapeId = "s1x1",
                                        xtal = cloneRawPlanes(centered),
                                        xtalVol = sub.vol,
                                        roughCt = sub.roughCt,
                                    })
                                end
                                Store.Flush()
                                Kit.ShowToast(string.format("分拆%d颗 · 副料×%d已入仓库", S.splitN, S.splitN - 1))
                            end
                            local f = p1.fit
                            S.sess.fit = {
                                R = f.R,
                                c = { f.c.x, f.c.y, f.c.z },
                                s = f.s,
                                ct = f.ct,
                                yield = f.yield,
                            }
                            App.Goto("facet", {})
                        end,
                    },
                },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    if data and data.rough then
        local rgh = data.rough
        local rawXtal = rgh.xtal
        if not rawXtal or #rawXtal < 4 then
            local rng = Judge.Rng(((rgh.seed or 4242) * 13 + 1) & 0xFFFFFFFF)
            local planes = Cuts.NaturalRough(rgh.habit, rgh.shapeId, rng)
            local sc = (rgh.size or 1.0) * 0.72
            rawXtal = {}
            for _, p in ipairs(planes) do
                rawXtal[#rawXtal + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d * sc, tier = "xtal" }
            end
        end
        local xPts = {}
        for _, p in ipairs(rawXtal) do
            xPts[#xPts + 1] = { n = V(p.n[1], p.n[2], p.n[3]), d = p.d, tier = p.tier or "xtal" }
        end
        local xVol = rgh.xtalVol or Poly.VolumeOf(Poly.BuildPolytope(xPts))
        local sp = Species.SPECIES[rgh.species] or Species.SPECIES.amethyst
        local cMul = tonumber(rgh.caratMul) or 1.0
        App.session = {
            rough = rgh,
            crackInside = false,
            xtal = rawXtal,
            xtalVol = xVol,
            roughCt = rgh.roughCt or (xVol * (Config.ROUGH_MM ^ 3) * 1e-3 * sp.density / 0.2 * cMul),
        }
    elseif not App.session or not App.session.xtal then
        local rough = Rough.MakeRough(4242, { force = (data and data.species) or "sapphire" })
        local r = Judge.Rng((rough.seed * 13 + 1) & 0xFFFFFFFF)
        local planes = Cuts.NaturalRough(rough.habit, rough.shapeId, r)
        local scaled = {}
        for _, p in ipairs(planes) do scaled[#scaled + 1] = { n = p.n, d = p.d * rough.size * 0.8, tier = p.tier } end
        scaled = Poly.TransformPlanes(scaled, Poly.Mat4Euler(0.4, 0.3, 0.2))
        local xtalVol = Poly.VolumeOf(Poly.BuildPolytope(scaled))
        local xtal = {}
        for _, p in ipairs(scaled) do xtal[#xtal + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d, tier = p.tier } end
        App.session = {
            rough = rough, crackInside = false, xtal = xtal, xtalVol = xtalVol,
            roughCt = xtalVol * (Config.ROUGH_MM ^ 3) * 1e-3 * Species.SPECIES[rough.species].density / 0.2,
        }
    end

    local sess = App.session
    local xtal = {}
    for _, p in ipairs(sess.xtal) do
        xtal[#xtal + 1] = { n = V(p.n[1], p.n[2], p.n[3]), d = p.d, tier = p.tier, polish = 0.24 }
    end

    local root = Gfx.scene:CreateChild("PlanStage")
    Bench.Setup(root, { cam = { 0, 1.4, -6.4 }, look = { 0, 0.2, 0 }, fov = 38, floorY = -1.0, shadowR = 1.25 })

    local spin = root:CreateChild("PlanSpin")
    spin.position = Vector3(0, 0.35, 0)

    ---@type table
    local rough = sess.rough
    local gem = Gem.new(spin, {
        species = rough.species,
        sat = rough.sat,
        clarity = rough.clarity,
        cloud = 0.20,
        seed = rough.seed,
        planes = xtal,
        phenom = rough.phenom or rough.rare,
        isRough = true,
        tint = Judge.EffectiveTint(rough.species, rough.phenom or rough.rare),
    })
    local vs = Poly.VerticesOf(Poly.BuildPolytope(xtal))
    local ext = 0.0
    for _, v in ipairs(vs) do ext = max(ext, math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z)) end
    gem:SetClarity(rough.clarity, rough.seed, ext)
    if rough.rare == "galaxy" then gem:SetGalaxy(rough.seed, ext) end
    if sess.crack then
        gem:AddCrack(V(sess.crack.n[1], sess.crack.n[2], sess.crack.n[3]), V(sess.crack.c[1], sess.crack.c[2], sess.crack.c[3]), sess.crack.r)
    end
    gem:SetLight(0.75)

    local sp = Species.SPECIES[rough.species]
    local normCuts = {}
    for _, id in ipairs(CUT_ORDER) do
        local c = Cuts.NormalizeCut(Cuts.CUTS[id].make())
        normCuts[id] = { cut = c, unitVol = Poly.VolumeOf(Poly.BuildPolytope(c.planes)) }
    end

    local splits = {}
    for splitN = 1, 3 do
        local pieces = buildSplitPieces(xtal, sess.xtalVol, sess.roughCt, sp, splitN)
        if pieces then
            local byCut = {}
            local minBestCt = 0
            for _, id in ipairs(CUT_ORDER) do
                local nc = normCuts[id]
                local cutPieces = {}
                local sumCt, sumVol, sumVal = 0, 0, 0
                local minCutCt = math.huge
                for pi, pc in ipairs(pieces) do
                    local f = fitCut(nc.cut, pc.planes, (rough.seed + #id * 31 + splitN * 97 + pi * 17) & 0xFFFFFFFF)
                    local vol = nc.unitVol * (f.s ^ 3)
                    f.cut = nc.cut
                    f.yield = vol / max(1e-6, pc.vol)
                    local cMul = tonumber(rough.caratMul) or 1.0
                    f.ct = vol * (Config.ROUGH_MM ^ 3) * 1e-3 * sp.density / 0.2 * cMul
                    f.estVal = Judge.EstimatePlanValue(rough, id, f.ct, sess.crackInside)
                    sumCt = sumCt + f.ct
                    sumVol = sumVol + vol
                    sumVal = sumVal + f.estVal
                    if f.ct < minCutCt then minCutCt = f.ct end
                    cutPieces[pi] = {
                        planes = pc.planes,
                        xtalRaw = pc.xtalRaw,
                        vol = pc.vol,
                        roughCt = pc.roughCt,
                        center = pc.center,
                        fit = f,
                    }
                end
                if minCutCt > minBestCt then minBestCt = minCutCt end
                byCut[id] = {
                    pieces = cutPieces,
                    sumCt = sumCt,
                    totalYield = sumVol / max(1e-6, sess.xtalVol),
                    sumVal = sumVal,
                    minCt = minCutCt,
                    mInfo = Config.CutMasteryInfo(Store.state, id),
                    order = Economy.FindOrderForCut(rough.species, id),
                }
            end
            local feasible = (splitN == 1) or (minBestCt >= 0.12)
            splits[splitN] = { feasible = feasible, byCut = byCut }
        else
            splits[splitN] = { feasible = false, byCut = {} }
        end
    end

    local bestId, bestVal = "round", -1
    local fits1 = splits[1].byCut
    local opticalNeedCab = (rough.phenom == "star" or rough.phenom == "catseye")
    for _, id in ipairs(CUT_ORDER) do
        local pk = fits1[id]
        local rankScore = (pk.sumVal or 0) + (pk.order and 800 or 0)
        if not (opticalNeedCab and id == "cabochon") and rankScore > bestVal then
            bestVal = rankScore
            bestId = id
        end
    end
    for _, id in ipairs(CUT_ORDER) do
        local pk = fits1[id]
        local tag = pk.order and "·委" or ((id == bestId and not opticalNeedCab) and "*" or "")
        cutBtns[id]:SetText((SHORT_CUT_NAME[id] or Cuts.CUTS[id].name) .. tag)
    end

    S = {
        root = root,
        sess = sess,
        spin = spin,
        gem = gem,
        splits = splits,
        splitN = 1,
        cutId = bestId,
        turn = Bench.Turn.new(spin, { mode = "trackball", yaw = 0, pitch = -14, auto = 0.0 }),
    }
    updateWireAndMetrics()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.turn:Update(dt)
    S.gem:Update()
end

function M.Exit()
    if S then
        if S.gem then S.gem:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
