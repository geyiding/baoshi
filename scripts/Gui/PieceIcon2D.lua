-- 2D 成品复合图绘制：金属戒托/吊坠 + 切工着色宝石 + 玉石名石器型 + 朱红挂绳（纯 NanoVG 零 3D 开销）
local Draw = require("Gui/Draw")
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local Judge = require("Core/Judge")
local CarveData = require("Data/CarveData")
local MultiData = require("Data/MultiData")
local BeadData = require("Data/BeadData")
local MetalData = require("Data/MetalData")

local M = {}

local min, max, floor, cos, sin, PI = math.min, math.max, math.floor, math.cos, math.sin, math.pi

local CUT_SPRITES = {
    round    = "Textures/Cabinet/cut_round.png",
    oval     = "Textures/Cabinet/cut_oval.png",
    emerald  = "Textures/Cabinet/cut_emerald.png",
    princess = "Textures/Cabinet/cut_princess.png",
    cabochon = "Textures/Cabinet/jade_cabochon.png",
}

local JADE_SPRITES = {
    bangle   = "Textures/Cabinet/jade_bangle.png",
    buckle   = "Textures/Cabinet/jade_buckle.png",
    cabochon = "Textures/Cabinet/jade_cabochon.png",
    plaque   = "Textures/Cabinet/jade_plaque.png",
    seal     = "Textures/Cabinet/jade_seal.png",
}

local CARVE_SPRITES = {
    leaf   = "Textures/Cabinet/carve_leaf.png",
    bamboo = "Textures/Cabinet/carve_bamboo.png",
    gourd  = "Textures/Cabinet/carve_gourd.png",
    fish   = "Textures/Cabinet/carve_fish.png",
}

local CARVE_CORD_X = {
    leaf   =  0.10,
    bamboo = -0.05,
    gourd  =  0.02,
    fish   =  0.14,
}

local function to255(c, a)
    return floor(min(1, max(0, c)) * 255 + 0.5)
end

local function makeTint(rgb, alpha, lift, desat)
    lift = lift or 0.0
    desat = desat or 0.0
    local r = (rgb[1] or 1) * (1 - desat) + desat * 0.6 + lift
    local g = (rgb[2] or 1) * (1 - desat) + desat * 0.6 + lift
    local b = (rgb[3] or 1) * (1 - desat) + desat * 0.6 + lift
    return nvgRGBA(to255(r), to255(g), to255(b), floor((alpha or 1.0) * 255))
end

local function gemColor(piece, locked)
    if locked then
        return nvgRGBA(72, 76, 84, 155)
    end
    local t = Judge.EffectiveTint(piece.species or "sapphire", piece.phenom or piece.rare)
    local sat = tonumber(piece.sat) or 1.0
    if piece.species == "diamond" and not (piece.phenom and Judge.PhenomInfo(piece.phenom) and Judge.PhenomInfo(piece.phenom).tint) then
        return nvgRGBA(246, 250, 255, 255)
    end
    -- 在明亮高反差白钻底图上按饱和度柔亮着色，保留火彩棱面层次
    local mix = min(1.0, max(0.35, sat * 0.78))
    local r = 1.0 * (1 - mix) + min(1.0, t[1] * 1.18) * mix
    local g = 1.0 * (1 - mix) + min(1.0, t[2] * 1.18) * mix
    local b = 1.0 * (1 - mix) + min(1.0, t[3] * 1.18) * mix
    return nvgRGBA(to255(r), to255(g), to255(b), 255)
end

local function metalColor(metalKey, locked)
    if locked then
        return nvgRGBA(78, 80, 86, 155)
    end
    local m = Species.METALS[metalKey or "gold"] or Species.METALS.gold
    local c = m.color or { 1.0, 0.78, 0.38 }
    return nvgRGBA(to255(min(1, c[1] * 1.04)), to255(min(1, c[2] * 1.02)), to255(min(1, c[3] * 1.02)), 255)
end

local function jadeColor(piece, locked)
    if locked then
        return nvgRGBA(72, 76, 82, 160)
    end
    local hue = piece.hue or "green"
    local hd = JadeData.HUES[hue]
    if hue == "none" then
        return nvgRGBA(236, 240, 236, 245)
    end
    local base = hd and hd.col or { 0.14, 0.64, 0.30 }
    local amt = min(1.0, max(0.25, tonumber(piece.green) or 0.75))
    -- 柔和染透温润玉色，避免发黑
    local r = 0.92 * (1 - amt * 0.72) + min(1.0, base[1] * 1.18) * (amt * 0.72)
    local g = 0.93 * (1 - amt * 0.72) + min(1.0, base[2] * 1.18) * (amt * 0.72)
    local b = 0.90 * (1 - amt * 0.72) + min(1.0, base[3] * 1.18) * (amt * 0.72)
    return nvgRGBA(to255(r), to255(g), to255(b), 250)
end

-- 雕件矢量图标：题材外形填玉色，要绿处上色、要白处留白，细刻线压暗
local function drawLoops(vg, loops, cx, cy, k, mirror, step)
    step = step or 1
    local sx = mirror and -k or k
    for _, L in ipairs(loops) do
        nvgBeginPath(vg)
        local first = true
        for i = 1, #L - 1, 2 * step do
            local px, py = cx + L[i] * sx, cy - L[i + 1] * k
            if first then nvgMoveTo(vg, px, py); first = false else nvgLineTo(vg, px, py) end
        end
        nvgClosePath(vg)
    end
end

local function drawCarvingIcon(vg, piece, cx, cy, boxH, locked, jTint)
    local id = piece.design or "leaf"
    local k = boxH / 1.9
    local mirror = piece.place and piece.place.mirror
    local hd = JadeData.HUES[piece.hue or "green"] or JadeData.HUES.green
    local q = tonumber(piece.qiaose) or 0.5
    local outline = CarveData.OutlineLoops(id)
    drawLoops(vg, outline, cx, cy, k, mirror)
    nvgFillColor(vg, locked and nvgRGBA(72, 76, 82, 160) or makeTint({ 0.90, 0.92, 0.88 }, 0.96))
    nvgFill(vg)
    if not locked then
        drawLoops(vg, CarveData.RegionLoops(id, 1), cx, cy, k, mirror)
        nvgFillColor(vg, makeTint(hd.col, 0.45 + 0.5 * q, 0.06))
        nvgFill(vg)
        drawLoops(vg, CarveData.RegionLoops(id, 2), cx, cy, k, mirror)
        nvgFillColor(vg, nvgRGBA(246, 246, 238, 210))
        nvgFill(vg)
        drawLoops(vg, CarveData.InkLoops(id), cx, cy, k, mirror, 2)
        nvgStrokeColor(vg, nvgRGBA(30, 44, 34, 70))
        nvgStrokeWidth(vg, 0.8)
        nvgStroke(vg)
    end
    drawLoops(vg, outline, cx, cy, k, mirror)
    nvgStrokeColor(vg, locked and nvgRGBA(110, 112, 118, 160) or nvgRGBA(36, 52, 40, 150))
    nvgStrokeWidth(vg, 1.0)
    nvgStroke(vg)
end

-- 绘制单件成品 2D 复合图标
local function meleeColor(sp, locked)
    if locked then return nvgRGBA(86, 90, 98, 150) end
    if sp == "diamond" or not sp then return nvgRGBA(246, 250, 255, 255) end
    local t = (Species.SPECIES[sp] or Species.SPECIES.diamond).tint
    return nvgRGBA(to255(t[1] * 1.15), to255(t[2] * 1.15), to255(t[3] * 1.15), 255)
end

-- 一圈配石小点（光环 / 手链共用）：先描金框，再点石
local function drawMeleeRing(vg, seatsStr, cx, cy, rx, ry, dotR, maxDots, mTint, locked)
    local seats, n = MultiData.DecodeSeats(seatsStr)
    if n <= 0 then return end
    local m = math.min(n, maxDots)
    nvgBeginPath(vg)
    nvgEllipse(vg, cx, cy, rx, ry)
    nvgStrokeColor(vg, mTint)
    nvgStrokeWidth(vg, dotR * 1.9)
    nvgStroke(vg)
    for i = 1, m do
        local a = (i - 0.5) / m * PI * 2 - PI * 0.5
        local sp = seats[floor((i - 1) * n / m) + 1]
        local x, y = cx + cos(a) * rx, cy + sin(a) * ry
        nvgBeginPath(vg)
        nvgCircle(vg, x, y, dotR)
        nvgFillColor(vg, meleeColor(sp, locked))
        nvgFill(vg)
        if not locked then
            nvgBeginPath(vg)
            nvgCircle(vg, x - dotR * 0.3, y - dotR * 0.3, dotR * 0.35)
            nvgFillColor(vg, nvgRGBA(255, 255, 255, 170))
            nvgFill(vg)
        end
    end
end

function M.Draw(vg, piece, cx, cy, boxW, boxH, opts)
    if not vg or not piece then return end
    opts = opts or {}
    local locked = opts.locked == true
    local sz = min(boxW, boxH)
    local alpha = locked and 0.65 or 1.0

    -- 珍品/孤品淡金背光
    if not locked and (piece.unique or (piece.grade or 0) >= 3) and nvgRadialGradient then
        local glowR = sz * 0.56
        local c0 = piece.unique and nvgRGBA(246, 210, 128, 72) or nvgRGBA(218, 178, 108, 42)
        local pnt = nvgRadialGradient(vg, cx, cy, glowR * 0.12, glowR, c0, nvgRGBA(246, 210, 128, 0))
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, glowR)
        nvgFillPaint(vg, pnt)
        nvgFill(vg)
    end

    if piece.kind == "metal" then
        local pDef = MetalData.ProductDef(piece.product or "bangle")
        local mTint = metalColor(piece.metal or "gold", locked)
        Draw.ImageBox(vg, pDef.icon, cx, cy, sz * 0.78, sz * 0.78, 0, alpha, mTint)
        if not locked and piece.inlay and piece.inlay ~= "none" then
            local sp = Species.SPECIES[piece.inlay] or Species.SPECIES.diamond
            local t = sp.tint or { 1, 1, 1 }
            local gCol = nvgRGBA(to255(min(1, t[1] * 1.18)), to255(min(1, t[2] * 1.18)), to255(min(1, t[3] * 1.18)), 255)
            local gr = max(3.5, sz * 0.085)
            nvgBeginPath(vg)
            nvgCircle(vg, cx, cy, gr)
            nvgFillColor(vg, gCol)
            nvgFill(vg)
            nvgStrokeColor(vg, nvgRGBA(255, 250, 230, 220))
            nvgStrokeWidth(vg, 1.0)
            nvgStroke(vg)
        end
        return
    end

    if piece.kind == "bracelet" then
        local items = piece.items or {}
        local cordDef = BeadData.CordDef(piece.cordId)
        local cr = cordDef.rgb or { 0.85, 0.85, 0.85 }
        local cordCol = locked and nvgRGBA(86, 90, 98, 150) or nvgRGBA(to255(cr[1]), to255(cr[2]), to255(cr[3]), floor((cordDef.alpha or 1.0) * 235 + 20))
        local rx, ry = sz * 0.34, sz * 0.29
        local loops = piece.loops or 1
        nvgBeginPath(vg)
        nvgEllipse(vg, cx, cy, rx, ry)
        nvgStrokeColor(vg, cordCol)
        nvgStrokeWidth(vg, max(2.2, sz * 0.045))
        nvgStroke(vg)
        if loops >= 2 then
            nvgBeginPath(vg)
            nvgEllipse(vg, cx, cy + sz * 0.03, rx * 0.80, ry * 0.80)
            nvgStrokeColor(vg, cordCol)
            nvgStrokeWidth(vg, max(1.8, sz * 0.036))
            nvgStroke(vg)
        end
        local nItems = #items
        if nItems > 0 then
            local maxDraw = min(nItems, 18)
            local dotR = (nItems <= 4) and max(4.2, sz * 0.09) or max(2.5, sz * 0.056)
            for i = 1, maxDraw do
                local it = items[floor((i - 1) * nItems / maxDraw) + 1]
                local a
                if nItems <= 3 then
                    a = PI * 0.5 + (i - (maxDraw + 1) * 0.5) * 0.45
                else
                    a = (i - 0.5) / maxDraw * PI * 2 - PI * 0.5
                end
                local bx, by = cx + cos(a) * rx, cy + sin(a) * ry
                local rgb = BeadData.BeadColorRgb(it)
                local bCol = locked and nvgRGBA(92, 96, 102, 165) or nvgRGBA(
                    to255(min(1, 0.14 + (rgb[1] or 1) * 0.86)),
                    to255(min(1, 0.14 + (rgb[2] or 1) * 0.86)),
                    to255(min(1, 0.14 + (rgb[3] or 1) * 0.86)),
                    255
                )
                local br = it.type == "charm" and (dotR * 1.35) or dotR
                local bcy = by + (it.type == "charm" and dotR * 0.9 or 0)
                if not Draw.ImageBox(vg, "Textures/Minerals/bead_translucent.png", bx, bcy, br * 2.15, br * 2.15, 0, alpha, bCol) then
                    nvgBeginPath(vg)
                    nvgCircle(vg, bx, bcy, br)
                    nvgFillColor(vg, bCol)
                    nvgFill(vg)
                end
            end
        end
        return
    end

    if piece.kind == "multi" then
        local mT = metalColor(piece.metal or "gold", locked)
        local st = piece.product or "tennis"
        local multiSpr = (st == "beads" and "Textures/Cabinet/multi_beads.png")
            or (st == "choker" and "Textures/Cabinet/multi_choker.png")
            or "Textures/Cabinet/multi_tennis.png"
        local sprTint = (not locked and (piece.metal == nil or piece.metal == "gold")) and nil or mT
        if Draw.ImageBox(vg, multiSpr, cx, cy, sz * 0.90, sz * 0.90, 0, alpha, sprTint) then
            return
        end
        if st == "beads" then
            drawMeleeRing(vg, piece.seats, cx, cy + sz * 0.02, sz * 0.34, sz * 0.29, max(2.2, sz * 0.056), 16, mT, locked)
        elseif st == "choker" then
            drawMeleeRing(vg, piece.seats, cx, cy + sz * 0.04, sz * 0.32, sz * 0.36, max(1.6, sz * 0.036), 24, mT, locked)
        else
            drawMeleeRing(vg, piece.seats, cx, cy + sz * 0.02, sz * 0.36, sz * 0.27, max(1.6, sz * 0.032), 28, mT, locked)
        end
        return
    end

    if piece.kind == "jade" then
        local prod = piece.product or "buckle"
        local spr = JADE_SPRITES[prod] or JADE_SPRITES.buckle
        local jTint = jadeColor(piece, locked)

        if prod == "carving" then
            local did = piece.design
            local cspr = did and CARVE_SPRITES[did] or nil
            if cspr then
                local mirror = (piece.place and piece.place.mirror) == true
                local cordDx = (CARVE_CORD_X[did] or 0) * (mirror and -1 or 1) * sz
                Draw.ImageBox(vg, "Textures/Cabinet/silk_cord.png", cx + cordDx, cy - sz * 0.27, sz * 0.36, sz * 0.42, 0, locked and 0.35 or 0.96, locked and nvgRGBA(88, 72, 74, 140) or nil)
                nvgSave(vg)
                nvgTranslate(vg, cx, cy + sz * 0.06)
                if mirror then nvgScale(vg, -1, 1) end
                Draw.ImageBox(vg, cspr, 0, 0, sz * 0.80, sz * 0.80, 0, alpha, jTint)
                nvgRestore(vg)
            else
                local cTint = (not locked and (piece.hue == nil or piece.hue == "green")) and nil or jTint
                if not Draw.ImageBox(vg, "Textures/Cabinet/jade_carving.png", cx, cy, sz * 0.90, sz * 0.90, 0, alpha, cTint) then
                    Draw.ImageBox(vg, "Textures/Cabinet/silk_cord.png", cx, cy - sz * 0.30, sz * 0.40, sz * 0.46, 0, locked and 0.35 or 0.96, locked and nvgRGBA(88, 72, 74, 140) or nil)
                    drawCarvingIcon(vg, piece, cx, cy + sz * 0.07, sz * 0.80, locked, jTint)
                end
            end
        elseif prod == "buckle" or prod == "plaque" then
            -- 先绘背面微露朱红挂绳，再叠前方玉牌/平安扣
            Draw.ImageBox(vg, "Textures/Cabinet/silk_cord.png", cx, cy - sz * 0.24, sz * 0.44, sz * 0.50, 0, locked and 0.35 or 0.96, locked and nvgRGBA(88, 72, 74, 140) or nil)
            local py = cy + sz * 0.08
            Draw.ImageBox(vg, spr, cx, py, sz * 0.72, sz * 0.72, 0, alpha, jTint)
        elseif prod == "cabochon" then
            if piece.metal then
                -- 金属戒托底座 + 玉蛋面
                local gTint = metalColor(piece.metal, locked)
                Draw.ImageBox(vg, "Textures/Cabinet/ring_band.png", cx, cy + sz * 0.04, sz * 0.78, sz * 0.78, 0, alpha, gTint)
                Draw.ImageBox(vg, spr, cx, cy - sz * 0.21, sz * 0.34, sz * 0.40, 0, alpha, jTint)
            else
                Draw.ImageBox(vg, spr, cx, cy + sz * 0.02, sz * 0.68, sz * 0.74, 0, alpha, jTint)
            end
        elseif prod == "seal" then
            Draw.ImageBox(vg, spr, cx, cy + sz * 0.02, sz * 0.72, sz * 0.76, 0, alpha, jTint)
        else
            -- 手镯
            Draw.ImageBox(vg, spr, cx, cy + sz * 0.02, sz * 0.80, sz * 0.80, 0, alpha, jTint)
        end
        if not locked and (piece.phenom == "spring_color" or piece.phenom == "tricolor") then
            local pnt = nvgRadialGradient and nvgRadialGradient(vg, cx + sz * 0.12, cy - sz * 0.06, 2, sz * 0.22, nvgRGBA(168, 122, 232, 130), nvgRGBA(168, 122, 232, 0))
            if pnt then
                nvgBeginPath(vg)
                nvgCircle(vg, cx + sz * 0.12, cy - sz * 0.06, sz * 0.22)
                nvgFillPaint(vg, pnt)
                nvgFill(vg)
            end
        end
        if not locked and piece.treat and piece.treat.known and piece.treat.level == "处理" then
            local bx = cx + sz * 0.28
            local by = cy + sz * 0.28
            Draw.RoundRect(vg, bx - 7, by - 7, 14, 14, 3, nvgRGBA(168, 34, 42, 235), nvgRGBA(240, 200, 140, 200), 0.9)
            Draw.Text(vg, bx, by, "处", 9.5, { 255, 245, 228, 255 }, "c", "m", "serif", "bold")
        end
        return
    end

    -- 宝石首饰：戒托 / 吊坠 + 切工宝石
    local cutKey = piece.cut or "round"
    local cutSpr = CUT_SPRITES[cutKey] or CUT_SPRITES.round
    local gTint = gemColor(piece, locked)
    if piece.loose == true then
        Draw.ImageBox(vg, cutSpr, cx, cy, sz * 0.80, sz * 0.80, 0, alpha, gTint)
        return
    end
    local mount = piece.mount or piece.kind or "ring"
    if mount == "gem" then mount = "ring" end
    local mTint = metalColor(piece.metal or "gold", locked)

    local gcx, gcy, gsz = cx, cy, sz * 0.34
    local halo = type(piece.halo) == "table" and piece.halo.seats
    if mount == "pendant" then
        Draw.ImageBox(vg, "Textures/Cabinet/pendant_frame.png", cx, cy, sz * 0.82, sz * 0.82, 0, alpha, mTint)
        local gw = (cutKey == "round" or cutKey == "princess") and sz * 0.34 or sz * 0.30
        local gh = (cutKey == "round" or cutKey == "princess") and sz * 0.34 or sz * 0.40
        gcy = cy + sz * 0.13
        gsz = gw
        if halo then drawMeleeRing(vg, halo, gcx, gcy, gw * 0.66, gh * 0.66, max(1.3, sz * 0.024), 16, mTint, locked) end
        Draw.ImageBox(vg, cutSpr, gcx, gcy, gw, gh, 0, alpha, gTint)
    elseif mount == "earrings" then
        if Draw.ImageBox(vg, "Textures/Cabinet/gem_earrings.png", cx, cy, sz * 0.88, sz * 0.88, 0, alpha, nil) then
            return
        end
        nvgBeginPath(vg)
        nvgArc(vg, cx, cy - sz * 0.24, sz * 0.14, PI * 0.9, PI * 2.15, NVG_CW or 2)
        nvgStrokeColor(vg, mTint)
        nvgStrokeWidth(vg, max(1.5, sz * 0.045))
        nvgStroke(vg)
        local gw = (cutKey == "round" or cutKey == "princess") and sz * 0.34 or sz * 0.30
        local gh = (cutKey == "round" or cutKey == "princess") and sz * 0.34 or sz * 0.40
        gcy = cy + sz * 0.10
        gsz = gw
        nvgBeginPath(vg)
        nvgEllipse(vg, gcx, gcy, gw * 0.56, gh * 0.62)
        nvgStrokeColor(vg, mTint)
        nvgStrokeWidth(vg, max(1.4, sz * 0.038))
        nvgStroke(vg)
        if halo then drawMeleeRing(vg, halo, gcx, gcy, gw * 0.72, gh * 0.72, max(1.3, sz * 0.024), 16, mTint, locked) end
        Draw.ImageBox(vg, cutSpr, gcx, gcy, gw, gh, 0, alpha, gTint)
    elseif mount == "brooch" then
        if Draw.ImageBox(vg, "Textures/Cabinet/gem_brooch.png", cx, cy, sz * 0.88, sz * 0.88, 0, alpha, nil) then
            return
        end
        local gw = (cutKey == "round" or cutKey == "princess") and sz * 0.32 or sz * 0.28
        local gh = (cutKey == "round" or cutKey == "princess") and sz * 0.32 or sz * 0.36
        gcy = cy
        gsz = gw
        for ray = 0, 7 do
            local a = ray * PI / 4.0
            nvgBeginPath(vg)
            nvgMoveTo(vg, gcx, gcy)
            nvgLineTo(vg, gcx + cos(a) * sz * 0.37, gcy + sin(a) * sz * 0.37)
            nvgStrokeColor(vg, mTint)
            nvgStrokeWidth(vg, max(1.6, sz * 0.042))
            nvgStroke(vg)
        end
        if halo then drawMeleeRing(vg, halo, gcx, gcy, gw * 0.68, gh * 0.68, max(1.3, sz * 0.024), 16, mTint, locked) end
        Draw.ImageBox(vg, cutSpr, gcx, gcy, gw, gh, 0, alpha, gTint)
    else
        Draw.ImageBox(vg, "Textures/Cabinet/ring_band.png", cx, cy + sz * 0.04, sz * 0.82, sz * 0.82, 0, alpha, mTint)
        local gw = (cutKey == "round" or cutKey == "princess") and sz * 0.33 or sz * 0.28
        local gh = (cutKey == "round" or cutKey == "princess") and sz * 0.33 or sz * 0.36
        gcy = cy - sz * 0.22
        gsz = gw
        if halo then drawMeleeRing(vg, halo, gcx, gcy, gw * 0.66, gh * 0.66, max(1.3, sz * 0.024), 16, mTint, locked) end
        Draw.ImageBox(vg, cutSpr, gcx, gcy, gw, gh, 0, alpha, gTint)
    end

    if not locked and piece.treat and piece.treat.known and piece.treat.level == "处理" then
        local bx = cx + sz * 0.28
        local by = cy + sz * 0.28
        Draw.RoundRect(vg, bx - 7, by - 7, 14, 14, 3, nvgRGBA(168, 34, 42, 235), nvgRGBA(240, 200, 140, 200), 0.9)
        Draw.Text(vg, bx, by, "处", 9.5, { 255, 245, 228, 255 }, "c", "m", "serif", "bold")
    end

    -- 光学异象叠加（星光六射 / 猫眼线 / 达碧兹星轮）
    if not locked then
        local ph = piece.phenom or piece.rare
        if (ph == "star" and cutKey == "cabochon") or ph == "trapiche" then
            local r = gsz * 0.42
            for ray = 0, 2 do
                local a = ray * PI / 3.0
                nvgBeginPath(vg)
                nvgMoveTo(vg, gcx - cos(a) * r, gcy - sin(a) * r)
                nvgLineTo(vg, gcx + cos(a) * r, gcy + sin(a) * r)
                nvgStrokeColor(vg, ph == "trapiche" and nvgRGBA(12, 48, 28, 200) or nvgRGBA(255, 252, 240, 225))
                nvgStrokeWidth(vg, 1.4)
                nvgStroke(vg)
            end
        elseif ph == "catseye" and cutKey == "cabochon" then
            nvgBeginPath(vg)
            nvgMoveTo(vg, gcx, gcy - gsz * 0.44)
            nvgLineTo(vg, gcx, gcy + gsz * 0.44)
            nvgStrokeColor(vg, nvgRGBA(255, 250, 225, 240))
            nvgStrokeWidth(vg, 2.0)
            nvgStroke(vg)
        end
    end
end

return M
