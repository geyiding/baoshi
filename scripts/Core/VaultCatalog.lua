-- 全资产统一库存总表：聚合 成品 / 原石 / 半料 / 金银 / 配饰 五大池子并直达对应工坊与坊市功能
local Config = require("Config")
local Store = require("Core/Store")
local Pack = require("Core/Pack")
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local MetalData = require("Data/MetalData")
local MultiData = require("Data/MultiData")
local BeadData = require("Data/BeadData")
local MineData = require("Data/MineData")
local CertData = require("Data/CertData")
local Judge = require("Core/Judge")
local Draw = require("Gui/Draw")
local PieceIcon2D = require("Gui/PieceIcon2D")

local M = {}

local floor, max, min = math.floor, math.max, math.min

M.TABS = {
    { key = "pieces", label = "成品" },
    { key = "rough",  label = "原石" },
    { key = "semi",   label = "半料" },
    { key = "metal",  label = "金银" },
    { key = "acc",    label = "配饰" },
}

local function fmtPrice(n)
    return Config.FmtMoney(n or 0, "元")
end

local function buildPiecesItems(opts)
    local out = {}
    local pickSlot = opts and opts.pickSlot ~= nil
    local list = pickSlot and Store.VaultPieces() or (Store.state and Store.state.pieces or {})
    -- 库存待上架件优先排列，展柜中藏品排后并标「在展」
    local ordered = {}
    for _, p in ipairs(list) do
        if type(p) == "table" and not (pickSlot and not Store.CanDisplayInCabinet(p)) then
            ordered[#ordered + 1] = p
        end
    end
    if not pickSlot then
        table.sort(ordered, function(a, b)
            local va = Store.IsInVault(a) and 0 or 1
            local vb = Store.IsInVault(b) and 0 or 1
            if va ~= vb then return va < vb end
            return (tonumber(a.price) or 0) > (tonumber(b.price) or 0)
        end)
    end
    for _, p in ipairs(ordered) do
        local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
        local inCab = Store.IsInCabinet(p)
        local badge = inCab and "在展" or (p.unique and "孤" or g.seal)
        local statusTxt = inCab and ("展柜第" .. tostring(p.slot or 1) .. "位") or "库存未上架"
        out[#out + 1] = {
            cat = "pieces",
            kind = "piece",
            title = p.name or "藏品",
            sub = string.format("%s · %s · 估%s", g.name, statusTxt, fmtPrice(p.price)),
            badge = badge,
            piece = p,
            certAuth = CertData.IsAuthentic(p) and "gold" or (type(p.cert) == "table" and p.cert.authentic == false and "red" or nil),
        }
    end
    return out
end

local function buildRoughItems()
    local out = {}
    for _, r in ipairs((Store.state and Store.state.warehouse) or {}) do
        if type(r) == "table" then
            Pack.InitRoughShape(r)
            local cat = Pack.CategoryOf(r)
            local act1 = (r.kind == "ore") and "去提纯" or (r.preStripped and "设计切工" or "去开石")
            local act2 = (r.kind ~= "curio") and "玉市卖" or nil
            local hasWin = (r.form == "window" or r.form == "bright" or (type(r.preWindows) == "table" and #r.preWindows > 0))
            local badge = (cat == "ore") and "矿" or ((cat == "crystal") and "晶" or (hasWin and "窗" or nil))
            out[#out + 1] = {
                cat = "rough",
                kind = "rough",
                title = Pack.DisplayLabel(r),
                sub = Pack.ClueLine(r),
                badge = badge,
                rough = r,
                sprite = Pack.RoughSprite(r),
                glowRgb = Pack.RoughGlowRgb(r),
                dotColor = Pack.CATEGORY_COLOR[cat],
                act1Label = act1,
                act2Label = act2,
            }
        end
    end
    return out
end

local function buildSemiItems()
    local out = {}
    for _, sl in ipairs((Store.state and Store.state.jadeSlabs) or {}) do
        if type(sl) == "table" and sl.rough then
            local sName = JadeData.StoneName(sl.rough.stone)
            local zw = JadeData.ZhongWord(sl.rough.zhong or 0.6, sl.rough.stone)
            out[#out + 1] = {
                cat = "semi",
                kind = "slab",
                title = string.format("%s%s切料", zw, sName),
                sub = (sl.bestVal or 0) > 0 and string.format("未规划取件 · 估%s", fmtPrice(sl.bestVal)) or "边角薄料 · 可点开调整",
                badge = "片",
                slab = sl,
                sprite = Pack.RoughSprite(sl.rough),
                glowRgb = Pack.RoughGlowRgb(sl.rough),
                act1Label = "去取料",
            }
        end
    end
    for _, lg in ipairs((Store.state and Store.state.looseGems) or {}) do
        if type(lg) == "table" and lg.rough then
            local sp = Species.SPECIES[lg.rough.species or "ruby"]
            local spName = (sp and sp.name) or "彩宝"
            out[#out + 1] = {
                cat = "semi",
                kind = "loose_gem",
                title = string.format("%s裸石 · %.2fct", spName, tonumber(lg.carat) or 0),
                sub = string.format("待镶嵌 · 估%s", fmtPrice(lg.val)),
                badge = "裸",
                looseGem = lg,
                act1Label = "去镶嵌",
            }
        end
    end
    for _, p in ipairs((Store.state and Store.state.pieces) or {}) do
        if Store.CanCarvePiece(p) then
            out[#out + 1] = {
                cat = "semi",
                kind = "piece_carve",
                title = p.name or "素面无事牌",
                sub = string.format("待精雕 · 估%s", fmtPrice(p.price)),
                badge = "雕",
                piece = p,
                act1Label = "去雕刻",
            }
        elseif Store.CanMountPiece(p) then
            out[#out + 1] = {
                cat = "semi",
                kind = "piece_mount",
                title = p.name or "玉石蛋面",
                sub = string.format("待镶戒托 · 估%s", fmtPrice(p.price)),
                badge = "镶",
                piece = p,
                act1Label = "镶戒托",
            }
        end
    end
    return out
end

local function buildMetalItems()
    local out = {}
    for _, mk in ipairs(MetalData.INGOT_ORDER) do
        local cnt = Store.IngotCount(mk)
        if cnt > 0 then
            local def = MetalData.IngotDef(mk)
            out[#out + 1] = {
                cat = "metal",
                kind = "ingot",
                metalKey = mk,
                title = string.format("%s ×%d", def.name, cnt),
                sub = string.format("%s · 可打金或镶嵌", def.purity),
                badge = "×" .. tostring(cnt),
                sprite = def.icon,
                tint = (mk == "rose" or mk == "platinum") and def.tint or nil,
                glowRgb = def.tint,
                act1Label = "去打金",
                act2Label = "去镶嵌",
            }
        end
    end
    for _, ok in ipairs({ "gold", "silver" }) do
        local pts = Store.DustCount(ok)
        if pts > 0 then
            local isS = (ok == "silver")
            out[#out + 1] = {
                cat = "metal",
                kind = "dust",
                oreType = ok,
                title = isS and "精银砂" or "精金砂",
                sub = string.format("积砂 %d/100 · 满百成锭", pts),
                badge = tostring(pts) .. "%",
                sprite = isS and "Textures/Metal/ore_silver.png" or "Textures/Metal/ore_gold.png",
                glowRgb = isS and { 0.80, 0.86, 0.96 } or { 0.98, 0.78, 0.28 },
                act1Label = "去提纯",
            }
        end
    end
    for _, ore in ipairs((Store.state and Store.state.rawOres) or {}) do
        if type(ore) == "table" then
            Pack.InitRoughShape(ore)
            out[#out + 1] = {
                cat = "metal",
                kind = "raw_ore",
                ore = ore,
                title = string.format("%s · %s", Pack.DisplayLabel(ore), MetalData.FormatWeight(MetalData.OreWeightG(ore))),
                sub = Pack.ClueLine(ore),
                badge = "矿",
                sprite = Pack.RoughSprite(ore),
                glowRgb = Pack.RoughGlowRgb(ore),
                act1Label = "去提纯",
            }
        end
    end
    for _, mid in ipairs(MetalData.MOLD_ORDER) do
        if Store.HasMold(mid) then
            local mld = MetalData.MoldDef(mid)
            out[#out + 1] = {
                cat = "metal",
                kind = "mold",
                moldId = mid,
                title = mld.name,
                sub = string.format("%s · 永久金工模", mld.patternName or "古法纹"),
                badge = "模",
                sprite = mld.icon,
                act1Label = "去打金",
            }
        end
    end
    return out
end

local function buildAccItems()
    local out = {}
    for _, b in ipairs((Store.state and Store.state.beads) or {}) do
        local qty = floor(tonumber(b.qty) or 0)
        if qty > 0 then
            out[#out + 1] = {
                cat = "acc",
                kind = "bead",
                bead = b,
                title = string.format("%s ×%d", b.name or "手串散珠", qty),
                sub = "手串散珠 · 可自由穿串",
                badge = "×" .. tostring(qty),
                act1Label = "做手串",
            }
        end
    end
    for _, cid in ipairs(BeadData.CORD_ORDER or {}) do
        if cid ~= "elastic" then
            local cnt = Store.CordCount(cid)
            if cnt > 0 then
                local cdef = BeadData.CordDef(cid)
                out[#out + 1] = {
                    cat = "acc",
                    kind = "cord",
                    cordId = cid,
                    title = string.format("%s ×%d", cdef.name, cnt),
                    sub = string.format("%s · 加成+%s", cdef.style or "编绳", fmtPrice(cdef.bonus)),
                    badge = "×" .. tostring(cnt),
                    sprite = cdef.icon,
                    tint = (cid ~= "red_silk") and cdef.rgb or nil,
                    act1Label = "做手串",
                }
            end
        end
    end
    for _, spk in ipairs(MultiData.ORDER or {}) do
        local cnt = MultiData.Count(Store.state, spk)
        if cnt > 0 then
            local spDef = Species.SPECIES[spk]
            out[#out + 1] = {
                cat = "acc",
                kind = "melee",
                species = spk,
                title = string.format("%s配石 ×%d", MultiData.SHORT[spk] or spk, cnt),
                sub = "高定微镶辅石 · 满12可配",
                badge = "×" .. tostring(cnt),
                tint = spDef and spDef.tint or { 0.85, 0.85, 0.95 },
                act1Label = "去微镶",
            }
        end
    end
    local accMap = (Store.state and type(Store.state.accessories) == "table") and Store.state.accessories or {}
    for _, aid in ipairs(MultiData.ACCESSORY_ORDER or {}) do
        local cnt = floor(tonumber(accMap[aid]) or 0)
        if cnt > 0 then
            local def = MultiData.AccessoryDef(aid)
            if def then
                out[#out + 1] = {
                    cat = "acc",
                    kind = "accessory",
                    accId = aid,
                    title = string.format("%s ×%d", def.name, cnt),
                    sub = def.note or "高定镶饰辅料",
                    badge = "×" .. tostring(cnt),
                    sprite = def.icon,
                    act1Label = "去微镶",
                }
            end
        end
    end
    local curioMap = (Store.state and type(Store.state.curios) == "table") and Store.state.curios or {}
    for _, ef in ipairs(MineData.EXTRA_FINDS or {}) do
        local cCnt = floor(tonumber(curioMap[ef.id]) or 0)
        if ef.cat == "curio" and cCnt > 0 then
            out[#out + 1] = {
                cat = "acc",
                kind = "curio",
                curioId = ef.id,
                title = ef.name,
                sub = ef.effectShort or "镇店永久光环",
                badge = "奇",
                sprite = ef.sprite,
                glowRgb = ef.glow,
            }
        end
    end
    return out
end

function M.ItemsForTab(tabKey, opts)
    opts = opts or {}
    if tabKey == "rough" then
        return buildRoughItems()
    elseif tabKey == "semi" then
        return buildSemiItems()
    elseif tabKey == "metal" then
        return buildMetalItems()
    elseif tabKey == "acc" then
        return buildAccItems()
    end
    return buildPiecesItems(opts)
end

function M.TabCount(tabKey, opts)
    return #M.ItemsForTab(tabKey, opts)
end

function M.TotalCount()
    if not Store.state then return 0 end
    local vp = #Store.VaultPieces()
    local wh = #(Store.state.warehouse or {})
    local semi = #(Store.state.jadeSlabs or {}) + #(Store.state.looseGems or {})
    local met = Store.TotalIngots() + #(Store.state.rawOres or {})
        + (Store.DustCount("gold") > 0 and 1 or 0) + (Store.DustCount("silver") > 0 and 1 or 0)
    local acc = #(Store.state.beads or {})
    for _, k in pairs(Store.state.melee or {}) do
        if (tonumber(k) or 0) > 0 then acc = acc + 1 end
    end
    for _, k in pairs(Store.state.accessories or {}) do
        if (tonumber(k) or 0) > 0 then acc = acc + 1 end
    end
    for _, k in pairs(Store.state.curios or {}) do
        if (tonumber(k) or 0) > 0 then acc = acc + 1 end
    end
    return vp + wh + semi + met + acc
end

local function rgbNvg(rgb, alpha)
    if not rgb then return nil end
    return nvgRGBA(floor(min(255, (rgb[1] or 1) * 255)), floor(min(255, (rgb[2] or 1) * 255)), floor(min(255, (rgb[3] or 1) * 255)), alpha or 255)
end

function M.DrawItemThumb(vg, it, cx, cy, sz)
    if not it or not vg then return end
    if it.glowRgb and nvgRadialGradient then
        local c0 = rgbNvg(it.glowRgb, 88)
        local c1 = rgbNvg(it.glowRgb, 0)
        local gp = nvgRadialGradient(vg, cx, cy, 2, sz * 0.56, c0, c1)
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, sz * 0.56)
        nvgFillPaint(vg, gp)
        nvgFill(vg)
    end

    if it.piece then
        PieceIcon2D.Draw(vg, it.piece, cx, cy, sz, sz)
        return
    end
    if it.kind == "loose_gem" and it.looseGem and it.looseGem.rough then
        PieceIcon2D.Draw(vg, {
            kind = "gem",
            species = it.looseGem.rough.species,
            cut = "round",
            sat = it.looseGem.rough.sat,
            phenom = it.looseGem.rough.phenom or it.looseGem.rough.rare,
        }, cx, cy, sz, sz)
        return
    end
    if it.rough and it.rough.preStripped then
        local sp = Species.SPECIES[it.rough.species or "ruby"]
        local t = (sp and sp.tint) or { 0.85, 0.25, 0.35 }
        local r8, g8, b8 = floor(min(255, t[1] * 255)), floor(min(255, t[2] * 255)), floor(min(255, t[3] * 255))
        local r = sz * 0.34
        nvgBeginPath(vg)
        nvgMoveTo(vg, cx, cy - r * 1.15)
        nvgLineTo(vg, cx + r * 0.88, cy - r * 0.32)
        nvgLineTo(vg, cx + r * 0.62, cy + r * 0.92)
        nvgLineTo(vg, cx - r * 0.72, cy + r * 0.98)
        nvgLineTo(vg, cx - r * 0.92, cy - r * 0.24)
        nvgClosePath(vg)
        nvgFillColor(vg, nvgRGBA(floor(r8 * 0.72), floor(g8 * 0.72), floor(b8 * 0.72), 235))
        nvgFill(vg)
        nvgStrokeColor(vg, nvgRGBA(min(255, r8 + 70), min(255, g8 + 70), min(255, b8 + 70), 220))
        nvgStrokeWidth(vg, 1.3)
        nvgStroke(vg)
        return
    end
    if it.kind == "melee" then
        local c = it.tint or { 0.85, 0.88, 0.98 }
        local r8, g8, b8 = floor(min(255, c[1] * 255)), floor(min(255, c[2] * 255)), floor(min(255, c[3] * 255))
        local rad = sz * 0.34
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, rad)
        if nvgRadialGradient then
            local p = nvgRadialGradient(vg, cx - rad * 0.28, cy - rad * 0.28, 2, rad * 1.15, nvgRGBA(min(255, r8 + 80), min(255, g8 + 80), min(255, b8 + 80), 255), nvgRGBA(floor(r8 * 0.50), floor(g8 * 0.50), floor(b8 * 0.50), 255))
            nvgFillPaint(vg, p)
        else
            nvgFillColor(vg, nvgRGBA(r8, g8, b8, 255))
        end
        nvgFill(vg)
        nvgStrokeColor(vg, nvgRGBA(255, 255, 255, 190))
        nvgStrokeWidth(vg, 1.1)
        nvgStroke(vg)
        return
    end
    if it.kind == "bead" and it.bead then
        local b = it.bead
        if b.matType == "metal" then
            local spr = (b.shape == "lotus") and "Textures/Beads/spacer_lotus.png" or "Textures/Beads/bead_gold.png"
            Draw.ImageBox(vg, spr, cx, cy, sz * 0.88, sz * 0.88, 0, 1.0)
            return
        end
        local rgb = b.rgb
        if not rgb and b.species and Species.SPECIES[b.species] then
            rgb = Species.SPECIES[b.species].tint
        end
        rgb = rgb or { 0.36, 0.78, 0.52 }
        local r8, g8, b8 = floor(min(255, rgb[1] * 255)), floor(min(255, rgb[2] * 255)), floor(min(255, rgb[3] * 255))
        local rad = sz * 0.34
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, rad)
        if nvgRadialGradient then
            local p = nvgRadialGradient(vg, cx - rad * 0.25, cy - rad * 0.25, 2, rad * 1.15, nvgRGBA(min(255, r8 + 70), min(255, g8 + 70), min(255, b8 + 70), 255), nvgRGBA(floor(r8 * 0.55), floor(g8 * 0.55), floor(b8 * 0.55), 255))
            nvgFillPaint(vg, p)
        else
            nvgFillColor(vg, nvgRGBA(r8, g8, b8, 255))
        end
        nvgFill(vg)
        return
    end
    if it.sprite and it.sprite ~= "" then
        Draw.ImageBox(vg, it.sprite, cx, cy, sz, sz, 0, 1.0, it.tint and rgbNvg(it.tint, 255) or nil, 1.02)
    end
end

return M
