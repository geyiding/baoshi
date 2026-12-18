-- 全局高光庆贺演出层（委托成交回款艺术大字 + 4 阶里程碑成就勋章队列，严格避让矿洞获宝层）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local NumberFont = require("Gui/NumberFont")
local PieceIcon2D = require("Gui/PieceIcon2D")
local Audio = require("Core/Audio")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, abs, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.abs, math.pi
local rnd = math.random

local TIMING = {
    { intro = 0.40, ready = 0.60 },
    { intro = 0.50, ready = 0.75 },
    { intro = 0.64, ready = 0.95 },
    { intro = 0.78, ready = 1.15 },
}

local TIER_STYLE = {
    { label = "里程达成", rays = 10, c = { 94, 214, 152 },  glow = { 164, 255, 208 } },
    { label = "名阶里程", rays = 14, c = { 238, 198, 104 }, glow = { 255, 232, 160 } },
    { label = "传奇里程", rays = 16, c = { 196, 146, 255 }, glow = { 226, 188, 255 } },
    { label = "旷世里程", rays = 18, c = { 255, 204, 84 },  glow = { 255, 240, 176 } },
}

local INK = { 24, 18, 12 }

local canvas, downInside
local state = {
    active = false,
    closing = nil,
    t = 0,
    tier = 2,
    item = nil,
    queue = {},
    fx = nil,
    lastW = 390,
    lastH = 844,
}

local function clamp(v, lo, hi)
    if v < lo then return lo elseif v > hi then return hi end
    return v
end

local function lerp(a, b, u)
    return a + (b - a) * u
end

local function outCubic(u)
    u = 1.0 - clamp(u, 0.0, 1.0)
    return 1.0 - u * u * u
end

local function outBack(u, s)
    s = s or 1.70158
    u = clamp(u, 0.0, 1.0) - 1.0
    return u * u * ((s + 1.0) * u + s) + 1.0
end

local function seg(t, t0, t1)
    return clamp((t - t0) / max(1e-4, t1 - t0), 0.0, 1.0)
end

local function rr(a, b)
    return a + (b - a) * rnd()
end

local function mixRgb(c1, c2, u)
    return { lerp(c1[1], c2[1], u), lerp(c1[2], c2[2], u), lerp(c1[3], c2[3], u) }
end

local function rgba(c, a)
    return nvgRGBA(
        floor(clamp(c[1] or 255, 0, 255) + 0.5),
        floor(clamp(c[2] or 255, 0, 255) + 0.5),
        floor(clamp(c[3] or 255, 0, 255) + 0.5),
        floor(clamp(a or 255, 0, 255) + 0.5)
    )
end

local function normRgb(rgb, fallback)
    if type(rgb) ~= "table" or not rgb[1] or not rgb[2] or not rgb[3] then
        return { fallback[1], fallback[2], fallback[3] }
    end
    local r, g, b = tonumber(rgb[1]) or 255, tonumber(rgb[2]) or 255, tonumber(rgb[3]) or 255
    if r <= 1.05 and g <= 1.05 and b <= 1.05 then
        r, g, b = r * 255, g * 255, b * 255
    end
    return { clamp(r, 0, 255), clamp(g, 0, 255), clamp(b, 0, 255) }
end

local function isMineLootBusy()
    if App.curName ~= "mine" or not App.cur or type(App.cur._GetQa) ~= "function" then
        return false
    end
    local ok, qa = pcall(App.cur._GetQa)
    return ok and qa ~= nil and qa.revealVisible == true
end

local function syncCanvasVisible()
    if canvas then
        canvas:SetVisible(state.active == true)
    end
end

local function newFx()
    return { parts = {}, rings = {}, shakeAmp = 0, shakeT = 0, shakeDur = 0 }
end

local function fxBurst(fx, x, y, n, base)
    for _ = 1, n do
        local a = rr(base.a0 or 0, base.a1 or PI * 2)
        local sp = rr(base.s0 or 90, base.s1 or 300)
        local col = base.colors and base.colors[rnd(#base.colors)] or base.color
        fx.parts[#fx.parts + 1] = {
            kind = base.kind,
            x = x + rr(-(base.jx or 0), base.jx or 0),
            y = y + rr(-(base.jy or 0), base.jy or 0),
            vx = cos(a) * sp,
            vy = sin(a) * sp,
            g = base.g or 0,
            drag = base.drag or 0,
            t = 0,
            life = rr(base.l0 or 0.6, base.l1 or 1.2),
            size = rr(base.z0 or 5, base.z1 or 10),
            rot = rr(0, 6.28),
            vr = rr(-(base.spin or 6), base.spin or 6),
            color = col,
        }
    end
end

local function fxRing(fx, x, y, r0, r1, color, life, width)
    fx.rings[#fx.rings + 1] = {
        x = x, y = y, r0 = r0, r1 = r1,
        color = color, t = 0, life = life or 0.65, w = width or 10,
    }
end

local function fxUpdate(fx, dt)
    if fx.shakeT > 0 then
        fx.shakeT = max(0, fx.shakeT - dt)
        if fx.shakeT == 0 then fx.shakeAmp = 0 end
    end
    local i = 1
    while i <= #fx.parts do
        local p = fx.parts[i]
        p.t = p.t + dt
        if p.t >= p.life then
            fx.parts[i] = fx.parts[#fx.parts]
            fx.parts[#fx.parts] = nil
        else
            if p.drag ~= 0 then
                local f = max(0, 1 - p.drag * dt)
                p.vx, p.vy = p.vx * f, p.vy * f
            end
            p.vy = p.vy + p.g * dt
            p.x = p.x + p.vx * dt
            p.y = p.y + p.vy * dt
            p.rot = p.rot + p.vr * dt
            i = i + 1
        end
    end
    local j = 1
    while j <= #fx.rings do
        local rg = fx.rings[j]
        rg.t = rg.t + dt
        if rg.t >= rg.life then
            fx.rings[j] = fx.rings[#fx.rings]
            fx.rings[#fx.rings] = nil
        else
            j = j + 1
        end
    end
end

local function drawStar5(vg, cx, cy, r, col, a)
    nvgBeginPath(vg)
    for i = 0, 9 do
        local ang = -PI * 0.5 + i * PI / 5
        local rr0 = (i % 2 == 0) and r or r * 0.44
        local px, py = cx + cos(ang) * rr0, cy + sin(ang) * rr0
        if i == 0 then nvgMoveTo(vg, px, py) else nvgLineTo(vg, px, py) end
    end
    nvgClosePath(vg)
    nvgFillColor(vg, rgba(col, a))
    nvgFill(vg)
end

local function drawRays(vg, cx, cy, r0, r1, count, rot, spread, col, alpha)
    for i = 0, count - 1 do
        local a = rot + i * (PI * 2 / count)
        local w0, w1 = spread * 0.28, spread
        nvgBeginPath(vg)
        nvgMoveTo(vg, cx + cos(a - w0) * r0, cy + sin(a - w0) * r0)
        nvgLineTo(vg, cx + cos(a - w1) * r1, cy + sin(a - w1) * r1)
        nvgLineTo(vg, cx + cos(a + w1) * r1, cy + sin(a + w1) * r1)
        nvgLineTo(vg, cx + cos(a + w0) * r0, cy + sin(a + w0) * r0)
        nvgClosePath(vg)
        nvgFillPaint(vg, nvgLinearGradient(vg, cx + cos(a) * r0, cy + sin(a) * r0,
            cx + cos(a) * r1, cy + sin(a) * r1, rgba(col, alpha), rgba(col, 0)))
        nvgFill(vg)
    end
end

local function drawGlow(vg, x, y, r, col, alpha)
    nvgBeginPath(vg)
    nvgCircle(vg, x, y, r)
    nvgFillPaint(vg, nvgRadialGradient(vg, x, y, r * 0.05, r, rgba(col, alpha), rgba(col, 0)))
    nvgFill(vg)
end

-- 纯多边形燕尾缎带（禁 nvgRoundedRect + nvgStroke 以过严苛门禁）
local function drawRibbon(vg, w, h, col, alphaMul)
    local hw, hh = w * 0.5, h * 0.5
    local notch = h * 0.36
    local earW = h * 0.42
    local dark = mixRgb(col, { 26, 20, 12 }, 0.48)
    for s = -1, 1, 2 do
        nvgBeginPath(vg)
        nvgMoveTo(vg, s * hw, -hh + h * 0.16)
        nvgLineTo(vg, s * (hw + earW), -hh + h * 0.16)
        nvgLineTo(vg, s * (hw + earW - notch), h * 0.16)
        nvgLineTo(vg, s * (hw + earW), hh + h * 0.16)
        nvgLineTo(vg, s * hw, hh + h * 0.16)
        nvgClosePath(vg)
        nvgFillColor(vg, rgba(dark, 232 * alphaMul))
        nvgFill(vg)
    end
    nvgBeginPath(vg)
    nvgMoveTo(vg, -hw, -hh)
    nvgLineTo(vg, hw, -hh)
    nvgLineTo(vg, hw + 5, 0)
    nvgLineTo(vg, hw, hh)
    nvgLineTo(vg, -hw, hh)
    nvgLineTo(vg, -hw - 5, 0)
    nvgClosePath(vg)
    nvgFillPaint(vg, nvgLinearGradient(vg, 0, -hh, 0, hh,
        rgba(mixRgb(col, { 255, 250, 224 }, 0.42), 248 * alphaMul),
        rgba(mixRgb(col, { 24, 18, 12 }, 0.24), 248 * alphaMul)))
    nvgFill(vg)
end

local function outlineText(vg, x, y, txt, maxW, size, col, fam, weight, off, _blur, alpha)
    if not txt or txt == "" then return end
    local a = floor(clamp(alpha or 255, 0, 255) + 0.5)
    local sc = { 16, 12, 8, floor(a * 0.92 + 0.5) }
    local d = off or 1.2
    Draw.TextFit(vg, x + d, y + d, txt, maxW, size, sc, "c", "m", fam, weight)
    Draw.TextFit(vg, x - d * 0.5, y - d * 0.5, txt, maxW, size, sc, "c", "m", fam, weight)
    Draw.TextFit(vg, x, y, txt, maxW, size, { col[1], col[2], col[3], a }, "c", "m", fam, weight)
end

local function startEntry(entry)
    local tier = clamp(floor(tonumber(entry.tier) or 2), 1, 4)
    local ts = TIER_STYLE[tier]
    local col = normRgb(entry.rgb, ts.c)
    local glow = mixRgb(col, { 255, 248, 222 }, 0.50)

    state.active = true
    state.closing = nil
    state.t = 0
    state.tier = tier
    state.item = entry
    state.col = col
    state.glow = glow
    state.fx = newFx()

    if tier == 4 then
        state.fx.shakeAmp = 8.0
        state.fx.shakeT = 0.42
        state.fx.shakeDur = 0.42
        fxBurst(state.fx, 0, -20, 42, { kind = "confetti", s0 = 180, s1 = 560, g = 420, drag = 0.9, l0 = 1.1, l1 = 1.7, z0 = 6, z1 = 11, colors = { glow, { 255, 214, 92 }, { 92, 228, 164 }, { 255, 134, 150 } } })
        fxBurst(state.fx, 0, 20, 16, { kind = "coin", a0 = -PI * 0.85, a1 = -PI * 0.15, s0 = 260, s1 = 560, g = 920, drag = 0.3, l0 = 0.9, l1 = 1.35, z0 = 9, z1 = 13, color = { 255, 212, 84 } })
        fxRing(state.fx, 0, 0, 24, 520, glow, 0.72, 16)
    elseif tier == 3 then
        state.fx.shakeAmp = 4.0
        state.fx.shakeT = 0.28
        state.fx.shakeDur = 0.28
        fxBurst(state.fx, 0, 0, 26, { kind = "spark", s0 = 160, s1 = 440, g = 160, drag = 1.6, l0 = 0.7, l1 = 1.15, z0 = 5, z1 = 9, colors = { glow, { 255, 248, 220 } } })
        fxRing(state.fx, 0, 0, 20, 420, glow, 0.56, 12)
    else
        fxBurst(state.fx, 0, 0, 14, { kind = "spark", s0 = 120, s1 = 340, drag = 2.0, l0 = 0.55, l1 = 0.95, z0 = 5, z1 = 8, colors = { glow, { 255, 250, 228 } } })
        fxRing(state.fx, 0, 0, 20, 320, glow, 0.48, 8)
    end

    if entry.kind == "payout" then
        Audio.Play("coin", 0.95)
        Audio.Play("stamp", 0.82)
        if tier >= 3 then Audio.Play("sparkle", 0.90) end
    else
        Audio.Play("reveal", 0.95)
        Audio.Play("stamp", 0.86)
        if tier >= 3 then Audio.Play("sparkle", 0.92) end
        if tier >= 4 then Audio.Play("coin", 0.78) end
    end
    syncCanvasVisible()
end

local function pumpQueue()
    if state.active or #state.queue == 0 then return end
    if isMineLootBusy() then return end
    local nxt = table.remove(state.queue, 1)
    startEntry(nxt)
end

function M.EnsureBuilt()
    if canvas then return canvas end
    canvas = Kit.Canvas {
        id = "celebrateOverlayCanvas",
        zIndex = 192,
        visible = false,
        pointerEvents = "auto",
        onDraw = function(vg, x, y, w, h)
            state.lastW, state.lastH = w, h
            if not state.active or not state.item then return end

            local it = state.item
            local tier = state.tier
            local t = state.t
            local tm = TIMING[tier]
            local ts = TIER_STYLE[tier]
            local col = state.col or ts.c
            local glow = state.glow or ts.glow
            local closeK = state.closing and clamp(1.0 - state.closing / 0.26, 0.0, 1.0) or 1.0
            local unit = min(w, h * 0.60)
            local cx = x + w * 0.5
            local cy = y + h * 0.35

            nvgSave(vg)
            if nvgGlobalAlpha then nvgGlobalAlpha(vg, closeK) end

            local shx, shy = 0, 0
            local fx = state.fx
            if fx and fx.shakeT > 0 and (fx.shakeDur or 0) > 0 then
                local amp = fx.shakeAmp * (fx.shakeT / fx.shakeDur)
                shx, shy = (rnd() * 2 - 1) * amp, (rnd() * 2 - 1) * amp
            end
            nvgTranslate(vg, shx * unit / 1000, shy * unit / 1000)

            -- 压暗背景 + 本色径向光晕
            local dim = outCubic(seg(t, 0, 0.26)) * (tier >= 3 and 236 or 224)
            nvgBeginPath(vg)
            nvgRect(vg, x - 40, y - 40, w + 80, h + 80)
            nvgFillColor(vg, rgba({ 6, 8, 10 }, dim))
            nvgFill(vg)

            nvgBeginPath(vg)
            nvgRect(vg, x, y, w, h)
            nvgFillPaint(vg, nvgRadialGradient(vg, cx, cy, unit * 0.08, unit * 0.94,
                rgba(col, 96 * seg(t, 0.06, 0.42) * closeK), rgba(col, 0)))
            nvgFill(vg)

            if tier == 4 then
                local fl = seg(t, 0.14, 0.30)
                if fl > 0 and fl < 1 then
                    nvgBeginPath(vg)
                    nvgRect(vg, x - 40, y - 40, w + 80, h + 80)
                    nvgFillColor(vg, rgba(mixRgb(glow, { 255, 250, 232 }, 0.72), 235 * (1.0 - fl) * closeK))
                    nvgFill(vg)
                end
            end

            local rayK = outCubic(seg(t, 0.06, tm.intro))
            if rayK > 0.01 then
                if nvgGlobalCompositeOperation and _G.NVG_LIGHTER then
                    nvgSave(vg)
                    nvgGlobalCompositeOperation(vg, _G.NVG_LIGHTER)
                    drawRays(vg, cx, cy, unit * 0.11, unit * (0.58 + 0.50 * rayK), ts.rays, t * 0.26, 0.085, glow, (68 + tier * 10) * rayK * closeK)
                    if tier >= 3 then
                        drawRays(vg, cx, cy, unit * 0.10, unit * 1.12 * rayK, 9, -t * 0.17, 0.05, { 255, 248, 224 }, 66 * rayK * closeK)
                    end
                    nvgRestore(vg)
                else
                    drawRays(vg, cx, cy, unit * 0.11, unit * (0.58 + 0.50 * rayK), ts.rays, t * 0.26, 0.085, glow, (58 + tier * 8) * rayK * closeK)
                end
            end
            drawGlow(vg, cx, cy, unit * (0.36 + 0.05 * sin(t * 3.0)), glow, (140 + tier * 10) * seg(t, 0.06, 0.36) * closeK)

            -- 主角图标（成件或成就勋章）弹跳升起
            local rise = outBack(seg(t, tier == 4 and 0.14 or 0.06, tm.intro * 0.88), 1.55)
            local size = unit * (0.40 + 0.03 * tier)
            local iy = cy + (1.0 - rise) * h * 0.25 + sin(t * 2.2) * 4
            local sc = 0.62 + 0.38 * rise

            nvgSave(vg)
            nvgTranslate(vg, cx, iy)
            nvgScale(vg, sc, sc)
            nvgBeginPath(vg)
            nvgEllipse(vg, 0, size * 0.50, size * 0.54, size * 0.12)
            nvgFillPaint(vg, nvgRadialGradient(vg, 0, size * 0.50, 2, size * 0.54,
                rgba(glow, 172 * closeK), rgba(glow, 0)))
            nvgFill(vg)
            if it.piece then
                PieceIcon2D.Draw(vg, it.piece, 0, 0, size, size)
            elseif it.image and it.image ~= "" then
                Draw.ImageBox(vg, it.image, 0, 0, size, size, 0, closeK)
            end
            nvgRestore(vg)

            local sweep = seg(t, tm.intro - 0.08, tm.intro + 0.44)
            if sweep > 0 and sweep < 1 then
                drawGlow(vg, cx - size * 0.55 + sweep * size * 1.1, iy - size * 0.1, size * 0.22, { 255, 255, 240 }, 110 * sin(sweep * PI) * closeK)
            end

            -- 粒子与扩散环
            if fx then
                nvgSave(vg)
                nvgTranslate(vg, cx, cy)
                nvgScale(vg, unit / 1000, unit / 1000)
                for _, rg in ipairs(fx.rings) do
                    local u = clamp(rg.t / rg.life, 0, 1)
                    nvgBeginPath(vg)
                    nvgCircle(vg, rg.x, rg.y, lerp(rg.r0, rg.r1, outCubic(u)))
                    nvgStrokeColor(vg, rgba(rg.color, 210 * (1 - u) ^ 1.5 * closeK))
                    nvgStrokeWidth(vg, rg.w * (1 - u * 0.6))
                    nvgStroke(vg)
                end
                for _, p in ipairs(fx.parts) do
                    local a = 1 - clamp(p.t / p.life, 0, 1)
                    if p.kind == "confetti" then
                        nvgSave(vg)
                        nvgTranslate(vg, p.x, p.y)
                        nvgRotate(vg, p.rot)
                        nvgBeginPath(vg)
                        nvgRect(vg, -p.size, -p.size * 0.45, p.size * 2, p.size * 0.9)
                        nvgFillColor(vg, rgba(p.color, 238 * a * closeK))
                        nvgFill(vg)
                        nvgRestore(vg)
                    elseif p.kind == "coin" then
                        local spinW = max(0.22, abs(cos(p.t * 10 + p.rot)))
                        nvgSave(vg)
                        nvgTranslate(vg, p.x, p.y)
                        nvgScale(vg, spinW, 1)
                        nvgBeginPath(vg)
                        nvgCircle(vg, 0, 0, p.size)
                        nvgFillColor(vg, rgba(p.color, 245 * a * closeK))
                        nvgFill(vg)
                        nvgRestore(vg)
                    else
                        drawStar5(vg, p.x, p.y, p.size * (0.6 + 0.4 * sin(p.t * 14)), p.color, 235 * a * closeK)
                    end
                end
                nvgRestore(vg)
            end

            -- 缎带 + 标题 + 艺术大字金额/数值 + 星级/副标
            local tk = outBack(seg(t, tm.intro * 0.62, tm.intro + 0.22), 1.9)
            local rw = unit * (tier >= 4 and 0.84 or 0.72)
            local rh = unit * 0.132
            local promptY = y + h - 84
            local by = min(promptY - rh * 3.85, cy + size * 0.64)
            if tk > 0.01 then
                local titleAlpha = floor(255 * clamp(tk, 0, 1) * closeK + 0.5)
                nvgSave(vg)
                nvgTranslate(vg, cx, by)
                nvgScale(vg, tk, tk)
                drawRibbon(vg, rw, rh, col, closeK)
                outlineText(vg, 0, 0, it.ribbon or ts.label, rw - 16, rh * 0.58, { 255, 250, 236, 255 }, "serif", "bold", 1.0, 1.4, titleAlpha)
                nvgRestore(vg)

                local na = seg(t, tm.intro * 0.88, tm.intro + 0.26)
                local nAlpha = floor(255 * na * closeK + 0.5)
                if nAlpha > 2 then
                    if it.kind == "payout" then
                        local numText = it.numText or ""
                        local sufText = it.numSuffix or "元"
                        local numStyle = it.numStyle or "crit"
                        local numH = (tier >= 3) and 50 or 44
                        local numY = by + rh * 1.42
                        local numW = NumberFont.Measure(numStyle, numText, numH)
                        local sufW = (sufText ~= "") and Draw.MeasureWidth(vg, sufText, 20, "serif", "bold") or 0
                        local gap = (sufW > 0) and 6 or 0
                        local totalW = numW + gap + sufW
                        local maxAvail = w - 40
                        if totalW > maxAvail and totalW > 0 then
                            local scN = maxAvail / totalW
                            numH = max(28, floor(numH * scN))
                            numW = NumberFont.Measure(numStyle, numText, numH)
                            totalW = numW + gap + sufW
                        end
                        local startX = cx - totalW * 0.5
                        NumberFont.Draw(vg, numStyle, numText, startX, numY, numH, { align = "left", valign = "middle", alpha = na * closeK })
                        if sufW > 0 then
                            Draw.Text(vg, startX + numW + gap, numY + 6, sufText, 20, { 246, 224, 158, nAlpha }, "l", "m", "serif", "bold")
                        end
                        outlineText(vg, cx, by + rh * 2.45, it.title or "", w - 48, 17, { 246, 238, 214, 255 }, "serif", "bold", 0.9, 1.2, nAlpha)
                        if it.sub and it.sub ~= "" then
                            outlineText(vg, cx, by + rh * 3.16, it.sub, w - 48, 13, { 164, 228, 188, 255 }, "sans", "normal", 0.6, 1.0, nAlpha)
                        end
                    else
                        local nameCol = mixRgb(col, { 255, 252, 242 }, 0.66)
                        outlineText(vg, cx, by + rh * 1.24, it.title or "成就达成", w - 44, unit * 0.088, nameCol, "serif", "bold", 0.9, 1.5, nAlpha)

                        local stars = clamp(floor(tonumber(it.stars) or (tier + 1)), 1, 5)
                        local sr = unit * 0.036
                        local starY = by + rh * 2.08
                        for i = 1, stars do
                            local sk = outBack(seg(t, tm.intro + 0.06 + i * 0.07, tm.intro + 0.24 + i * 0.07), 2.8)
                            if sk > 0.01 then
                                nvgSave(vg)
                                nvgTranslate(vg, cx + (i - (stars + 1) * 0.5) * sr * 2.5, starY)
                                nvgScale(vg, sk, sk)
                                drawGlow(vg, 0, 0, sr * 2.0, glow, 88 * na * closeK)
                                drawStar5(vg, 0, 0, sr, { 255, 214, 96 }, 255 * na * closeK)
                                nvgRestore(vg)
                            end
                        end

                        if it.numText and it.numText ~= "" then
                            local numH = 32
                            local numY = by + rh * 2.84
                            local numStyle = it.numStyle or "crit"
                            local numW = NumberFont.Measure(numStyle, it.numText, numH)
                            local sufText = it.numSuffix or ""
                            local sufW = (sufText ~= "") and Draw.MeasureWidth(vg, sufText, 16, "serif", "bold") or 0
                            local gap = (sufW > 0) and 4 or 0
                            local startX = cx - (numW + gap + sufW) * 0.5
                            NumberFont.Draw(vg, numStyle, it.numText, startX, numY, numH, { align = "left", valign = "middle", alpha = na * closeK })
                            if sufW > 0 then
                                Draw.Text(vg, startX + numW + gap, numY + 4, sufText, 16, { 246, 224, 158, nAlpha }, "l", "m", "serif", "bold")
                            end
                            if it.sub and it.sub ~= "" then
                                outlineText(vg, cx, by + rh * 3.56, it.sub, w - 48, 12.5, { 228, 220, 200, 255 }, "sans", "normal", 0.5, 1.0, nAlpha)
                            end
                        elseif it.sub and it.sub ~= "" then
                            outlineText(vg, cx, by + rh * 2.86, it.sub, w - 48, 13, { 228, 220, 200, 255 }, "sans", "normal", 0.5, 1.0, nAlpha)
                        end
                    end
                end
            end

            if t >= tm.ready then
                local pulse = (192 + 62 * sin(t * 4.0)) * closeK
                outlineText(vg, cx, promptY, "点击继续", w - 60, 14.5, { 244, 236, 214, 255 }, "serif", "bold", 1.2, 1.6, floor(clamp(pulse, 0, 255) + 0.5))
            end

            nvgRestore(vg)
        end,
        onDown = function()
            if state.active then
                downInside = true
            end
        end,
        onUp = function()
            if not downInside then return end
            downInside = false
            if not state.active then return end
            local tm = TIMING[state.tier or 2]
            if state.t < tm.intro * 0.72 then
                state.t = tm.ready
                return
            end
            if not state.closing then
                state.closing = 0
                Audio.Play("click", 0.55)
            end
        end,
    }
    return canvas
end

function M.IsBusy()
    return state.active == true or (#state.queue > 0)
end

function M.Clear()
    state.active = false
    state.closing = nil
    state.item = nil
    state.queue = {}
    state.fx = nil
    downInside = false
    syncCanvasVisible()
end

function M.Update(dt)
    if not state.active then
        pumpQueue()
        return
    end
    state.t = state.t + (dt or 0)
    if state.fx then
        fxUpdate(state.fx, dt or 0)
    end
    if state.closing then
        state.closing = state.closing + (dt or 0)
        if state.closing >= 0.26 then
            local doneItem = state.item
            state.active = false
            state.closing = nil
            state.item = nil
            syncCanvasVisible()
            if doneItem and doneItem.onClose then
                pcall(doneItem.onClose, doneItem)
            end
            pumpQueue()
        end
    end
end

local function enqueue(entry)
    M.EnsureBuilt()
    if not state.active and not isMineLootBusy() then
        startEntry(entry)
    else
        state.queue[#state.queue + 1] = entry
    end
end

function M.PlayOrderPayout(opts, onClose)
    opts = opts or {}
    local amt = max(0, floor(tonumber(opts.payout) or 0))
    local tier = opts.tier
    if not tier then
        if amt >= 1000000 then tier = 4
        elseif amt >= 50000 then tier = 3
        elseif amt >= 5000 then tier = 2
        else tier = 2 end
    end
    local numText = NumberFont.Format(amt, { sign = true, decimals = 1 })
    local fame = floor(tonumber(opts.fame) or 0)
    local subParts = {}
    if opts.tag and opts.tag ~= "" then subParts[#subParts + 1] = opts.tag end
    if fame > 0 then subParts[#subParts + 1] = string.format("声望 +%d", fame) end
    enqueue({
        kind = "payout",
        tier = tier,
        ribbon = opts.ribbon or "委托成交",
        piece = opts.piece,
        image = opts.image or "Textures/Cabinet/jade_buckle.png",
        numStyle = opts.numStyle or ((amt >= 50000) and "crit" or "heal"),
        numText = numText,
        numSuffix = "元",
        title = opts.title or "款项入账",
        sub = table.concat(subParts, " · "),
        rgb = opts.rgb or { 0.96, 0.78, 0.34 },
        onClose = onClose,
    })
end

function M.PlayAchievement(def, unlockInfo, onClose)
    if not def then return end
    local tier = clamp(floor(tonumber(def.tier) or 1), 1, 4)
    local numText, numSuffix = nil, ""
    if def.unit == "money" then
        numText = NumberFont.Format(def.target or 0, { decimals = 1 })
        numSuffix = "元"
    elseif def.unit == "m" then
        numText = NumberFont.Format(def.target or 0, { decimals = 0 })
        numSuffix = "米"
    elseif def.unit == "count" and (def.target or 1) > 1 then
        numText = NumberFont.Format(def.target or 1, { decimals = 0 })
        numSuffix = "件"
    end
    enqueue({
        kind = "achievement",
        tier = tier,
        stars = min(5, tier + 1),
        ribbon = TIER_STYLE[tier].label,
        image = def.icon or "Textures/Achievements/ach_master.png",
        title = def.title or "里程碑达成",
        numStyle = (tier >= 3) and "crit" or "heal",
        numText = numText,
        numSuffix = numSuffix,
        sub = def.desc or "",
        rgb = def.rgb,
        unlockInfo = unlockInfo,
        onClose = onClose,
    })
end

function M.DismissCurrentForQa()
    if not state.active then return false end
    local doneItem = state.item
    state.active = false
    state.closing = nil
    state.item = nil
    downInside = false
    syncCanvasVisible()
    if doneItem and doneItem.onClose then
        pcall(doneItem.onClose, doneItem)
    end
    pumpQueue()
    return true
end

function M._GetQa()
    return {
        canvas = canvas,
        state = state,
        isBusy = M.IsBusy,
        dismiss = M.DismissCurrentForQa,
    }
end

return M
