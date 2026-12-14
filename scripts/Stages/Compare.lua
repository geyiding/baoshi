-- 品相横比（纯平面 2D 静态对比展示）：五级（残/次/良/珍/臻）正面静态图 + 盲看测试
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, PI = math.floor, math.max, math.min, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, blindBtn, catGemBtn, catJadeBtn
---@type table[]
local slotBtns = {}

local GEM_TABS = {
    { id = "amethyst", name = "紫水晶" },
    { id = "aquamarine", name = "海蓝宝" },
    { id = "emerald", name = "祖母绿" },
    { id = "ruby", name = "红宝石" },
    { id = "sapphire", name = "蓝宝石" },
    { id = "demantoid", name = "翠榴石" },
    { id = "diamond", name = "钻石" },
}

local STONE_TABS = {
    { id = "jade", name = "翡翠" },
    { id = "tianhuang", name = "田黄石" },
    { id = "jixue", name = "鸡血石" },
    { id = "hetian", name = "和田玉" },
}

local GEM_PRESETS = {
    { grade = 1, seal = "残", trait = "重瑕漏光", scale = 0.84, tint = { 142, 134, 130, 212 }, haze = 0.42, crack = true, glow = 0.0, stars = 0 },
    { grade = 2, seal = "次", trait = "浅淡偏糊", scale = 0.89, tint = { 196, 192, 188, 232 }, haze = 0.22, crack = false, glow = 0.05, stars = 0 },
    { grade = 3, seal = "良", trait = "色明微瑕", scale = 0.94, tint = { 238, 236, 234, 248 }, haze = 0.06, crack = false, glow = 0.16, stars = 1 },
    { grade = 4, seal = "珍", trait = "色正火足", scale = 0.98, tint = { 255, 255, 255, 255 }, haze = 0.00, crack = false, glow = 0.34, stars = 2 },
    { grade = 5, seal = "臻", trait = "无瑕满火", scale = 1.02, tint = { 255, 252, 244, 255 }, haze = 0.00, crack = false, glow = 0.62, stars = 3 },
}

local STONE_PRESETS = {
    jade = {
        { grade = 1, seal = "残", trait = "豆种泛棉", scale = 0.84, tint = { 148, 152, 144, 210 }, haze = 0.44, crack = true, glow = 0.0, stars = 0 },
        { grade = 2, seal = "次", trait = "糯种偏白", scale = 0.89, tint = { 196, 200, 194, 232 }, haze = 0.22, crack = false, glow = 0.06, stars = 0 },
        { grade = 3, seal = "良", trait = "糯冰飘绿", scale = 0.94, tint = { 238, 240, 236, 248 }, haze = 0.06, crack = false, glow = 0.16, stars = 1 },
        { grade = 4, seal = "珍", trait = "冰种阳绿", scale = 0.98, tint = { 255, 255, 255, 255 }, haze = 0.00, crack = false, glow = 0.35, stars = 2 },
        { grade = 5, seal = "臻", trait = "玻璃帝王", scale = 1.02, tint = { 255, 252, 246, 255 }, haze = 0.00, crack = false, glow = 0.62, stars = 3 },
    },
    tianhuang = {
        { grade = 1, seal = "残", trait = "粗石带裂", scale = 0.84, tint = { 146, 134, 118, 210 }, haze = 0.40, crack = true, glow = 0.0, stars = 0 },
        { grade = 2, seal = "次", trait = "细石偏淡", scale = 0.89, tint = { 198, 188, 166, 232 }, haze = 0.20, crack = false, glow = 0.06, stars = 0 },
        { grade = 3, seal = "良", trait = "黄金丝纹", scale = 0.94, tint = { 238, 232, 218, 248 }, haze = 0.06, crack = false, glow = 0.18, stars = 1 },
        { grade = 4, seal = "珍", trait = "银裹金冻", scale = 0.98, tint = { 255, 252, 242, 255 }, haze = 0.00, crack = false, glow = 0.38, stars = 2 },
        { grade = 5, seal = "臻", trait = "田黄橘皮", scale = 1.02, tint = { 255, 248, 230, 255 }, haze = 0.00, crack = false, glow = 0.64, stars = 3 },
    },
    jixue = {
        { grade = 1, seal = "残", trait = "刚地淡斑", scale = 0.84, tint = { 148, 140, 138, 210 }, haze = 0.40, crack = true, glow = 0.0, stars = 0 },
        { grade = 2, seal = "次", trait = "灰地少血", scale = 0.89, tint = { 196, 188, 188, 232 }, haze = 0.20, crack = false, glow = 0.06, stars = 0 },
        { grade = 3, seal = "良", trait = "灰冻条血", scale = 0.94, tint = { 238, 234, 234, 248 }, haze = 0.06, crack = false, glow = 0.18, stars = 1 },
        { grade = 4, seal = "珍", trait = "牛角鲜血", scale = 0.98, tint = { 255, 255, 255, 255 }, haze = 0.00, crack = false, glow = 0.36, stars = 2 },
        { grade = 5, seal = "臻", trait = "冻大红袍", scale = 1.02, tint = { 255, 250, 246, 255 }, haze = 0.00, crack = false, glow = 0.62, stars = 3 },
    },
    hetian = {
        { grade = 1, seal = "残", trait = "粗山偏灰", scale = 0.84, tint = { 150, 150, 146, 210 }, haze = 0.40, crack = true, glow = 0.0, stars = 0 },
        { grade = 2, seal = "次", trait = "山料少润", scale = 0.89, tint = { 198, 198, 192, 232 }, haze = 0.20, crack = false, glow = 0.06, stars = 0 },
        { grade = 3, seal = "良", trait = "细青白玉", scale = 0.94, tint = { 240, 240, 236, 248 }, haze = 0.06, crack = false, glow = 0.18, stars = 1 },
        { grade = 4, seal = "珍", trait = "细籽油润", scale = 0.98, tint = { 255, 255, 252, 255 }, haze = 0.00, crack = false, glow = 0.36, stars = 2 },
        { grade = 5, seal = "臻", trait = "羊脂凝膏", scale = 1.02, tint = { 255, 254, 248, 255 }, haze = 0.00, crack = false, glow = 0.62, stars = 3 },
    },
}

local function isStoneKind(k)
    return k == "jade" or k == "tianhuang" or k == "jixue" or k == "hetian"
end

local function refreshTabs()
    if not S then return end
    local tabs = S.cat == "jade" and STONE_TABS or GEM_TABS
    if catGemBtn then catGemBtn:SetStyle({ borderColor = S.cat == "gem" and C.gold or C.line2 }) end
    if catJadeBtn then catJadeBtn:SetStyle({ borderColor = S.cat == "jade" and C.gold or C.line2 }) end
    for i = 1, 7 do
        local btn = slotBtns[i]
        local t = tabs[i]
        if btn then
            if t then
                btn:SetText(t.name)
                btn:SetStyle({ borderColor = (t.id == S.kind) and C.gold or C.line2 })
                btn:SetVisible(true)
            else
                btn:SetVisible(false)
            end
        end
    end
end

local function buildCards(kind)
    if not S then return end
    S.kind = kind
    S.cat = isStoneKind(kind) and "jade" or "gem"
    local src = STONE_PRESETS[kind] or GEM_PRESETS
    local cards = {}
    for i, pr in ipairs(src) do
        cards[i] = {
            grade = pr.grade,
            seal = pr.seal,
            trait = pr.trait,
            scale = pr.scale,
            tint = pr.tint,
            haze = pr.haze,
            crack = pr.crack,
            glow = pr.glow,
            stars = pr.stars,
            revealed = false,
        }
    end
    S.cards = cards
    S.order = { 1, 2, 3, 4, 5 }
    if S.blind then
        -- 盲看态洗牌
        for i = 5, 2, -1 do
            local j = math.random(1, i)
            S.order[i], S.order[j] = S.order[j], S.order[i]
        end
    end
    refreshTabs()
end

local function drawFourPointStar(vg, cx, cy, r, alpha)
    local ir = r * 0.24
    nvgBeginPath(vg)
    nvgMoveTo(vg, cx, cy - r)
    nvgLineTo(vg, cx + ir, cy - ir)
    nvgLineTo(vg, cx + r, cy)
    nvgLineTo(vg, cx + ir, cy + ir)
    nvgLineTo(vg, cx, cy + r)
    nvgLineTo(vg, cx - ir, cy + ir)
    nvgLineTo(vg, cx - r, cy)
    nvgLineTo(vg, cx - ir, cy - ir)
    nvgClosePath(vg)
    nvgFillColor(vg, nvgRGBA(255, 248, 224, alpha or 220))
    nvgFill(vg)
end

local function drawCardStatic(vg, card, rect, spritePath, blind)
    local x, y, w, h = rect.x, rect.y, rect.w, rect.h
    local isBest = (not blind or card.revealed) and card.grade == 5
    Draw.RoundRect(
        vg, x, y, w, h, 12,
        nvgRGBA(24, 19, 16, 232),
        isBest and Theme.Nvg(C.gold, 210) or nvgRGBA(120, 96, 68, 85),
        isBest and 1.4 or 1.0
    )

    local imgAreaH = h - 30
    local cx = x + w * 0.5
    local cy = y + 6 + imgAreaH * 0.5

    -- 暗绒背景柔光
    if nvgRadialGradient and nvgFillPaint then
        local gR = min(w, imgAreaH) * 0.52
        local ga = floor(35 + card.glow * 120)
        local pnt = nvgRadialGradient(
            vg, cx, cy, gR * 0.1, gR,
            nvgRGBA(235, 192, 118, ga),
            nvgRGBA(24, 19, 16, 0)
        )
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, gR)
        nvgFillPaint(vg, pnt)
        nvgFill(vg)
    end

    -- 静态 2D 实物主图（占格 78%+）
    local mw = (w - 16) * card.scale
    local mh = (imgAreaH - 6) * card.scale
    local tc = card.tint
    local tintCol = nvgRGBA(tc[1], tc[2], tc[3], tc[4])
    Draw.ImageBox(vg, spritePath, cx, cy, mw, mh, 0, 1.0, tintCol)

    -- 残/次 品相雾翳与裂纹叠加层，直观拉开品质差距
    if card.haze > 0.05 and nvgRadialGradient and nvgFillPaint then
        local hr = min(mw, mh) * 0.42
        local pnt = nvgRadialGradient(
            vg, cx, cy, 2, hr,
            nvgRGBA(218, 214, 206, floor(card.haze * 155)),
            nvgRGBA(218, 214, 206, 0)
        )
        nvgBeginPath(vg)
        nvgCircle(vg, cx, cy, hr)
        nvgFillPaint(vg, pnt)
        nvgFill(vg)
    end
    if card.crack then
        nvgBeginPath(vg)
        nvgMoveTo(vg, cx - mw * 0.18, cy - mh * 0.14)
        nvgLineTo(vg, cx + mw * 0.04, cy + mh * 0.02)
        nvgLineTo(vg, cx + mw * 0.20, cy - mh * 0.06)
        nvgStrokeColor(vg, nvgRGBA(245, 240, 232, 165))
        nvgStrokeWidth(vg, 1.4)
        nvgStroke(vg)
    end

    -- 良/珍/臻 静态星芒点缀
    if card.stars >= 1 then
        drawFourPointStar(vg, cx - mw * 0.28, cy - mh * 0.26, 6.5, 195)
    end
    if card.stars >= 2 then
        drawFourPointStar(vg, cx + mw * 0.26, cy - mh * 0.18, 8.0, 225)
    end
    if card.stars >= 3 then
        drawFourPointStar(vg, cx + mw * 0.22, cy + mh * 0.22, 6.0, 210)
    end

    -- 底部印章与品相短词
    local labelY = y + h - 15
    if blind and not card.revealed then
        Draw.Text(vg, cx, labelY, "点选甄别", 11.5, C.gold, "c", "m", "serif", "bold")
    else
        Draw.Seal(vg, cx - 28, labelY, 20, card.seal)
        Draw.TextFit(vg, cx - 14, labelY, card.trait, w * 0.5 + 8, 11.5, C.paper, "l", "m", "serif", "bold")
    end
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "展柜",
        onBack = function() App.Goto("cabinet", {}) end,
    }

    catGemBtn = Kit.Btn {
        text = "刻面宝石",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 34,
        fontSize = 12,
        paddingHorizontal = 6,
        onClick = function()
            if not S then return end
            buildCards("sapphire")
        end,
    }
    catJadeBtn = Kit.Btn {
        text = "名玉印石",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 34,
        fontSize = 12,
        paddingHorizontal = 6,
        onClick = function()
            if not S then return end
            buildCards("jade")
        end,
    }

    slotBtns = {}
    local rowA, rowB = {}, {}
    for i = 1, 7 do
        local b = Kit.Btn {
            text = "品种",
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 32,
            fontSize = 11.5,
            paddingHorizontal = 4,
            onClick = function()
                if not S then return end
                local tabs = S.cat == "jade" and STONE_TABS or GEM_TABS
                local t = tabs[i]
                if t then buildCards(t.id) end
            end,
        }
        slotBtns[i] = b
        if i <= 4 then rowA[#rowA + 1] = b else rowB[#rowB + 1] = b end
    end

    blindBtn = Kit.Btn {
        text = "盲看测试",
        variant = "gold",
        width = "100%",
        height = 44,
        onClick = function()
            if not S then return end
            S.blind = not S.blind
            blindBtn:SetText(S.blind and "揭晓全部" or "盲看测试")
            buildCards(S.kind)
            Audio.Play("click")
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.cards then return end
            local topY = 178
            local botY = h - 78
            local availH = max(240, botY - topY)
            local gapX = 12
            local gapY = 10
            local cardW = floor((w - 28 - gapX) * 0.5)
            local cardH = floor((availH - gapY * 2) / 3)
            local xL = floor((w - (cardW * 2 + gapX)) * 0.5)
            local xR = xL + cardW + gapX
            local xC = floor((w - cardW) * 0.5)

            local rects = {
                { x = xL, y = topY, w = cardW, h = cardH },
                { x = xR, y = topY, w = cardW, h = cardH },
                { x = xL, y = topY + cardH + gapY, w = cardW, h = cardH },
                { x = xR, y = topY + cardH + gapY, w = cardW, h = cardH },
                { x = xC, y = topY + (cardH + gapY) * 2, w = cardW, h = cardH },
            }
            S.cardRects = rects

            local spritePath = "Textures/Compare/" .. (S.kind or "sapphire") .. ".png"
            for slotIdx = 1, 5 do
                local cardIdx = S.order[slotIdx] or slotIdx
                local card = S.cards[cardIdx]
                if card then
                    drawCardStatic(vg, card, rects[slotIdx], spritePath, S.blind)
                end
            end
        end,
        onUp = function(x, y)
            if not S or not S.blind or not S.cardRects then return end
            for slotIdx, r in ipairs(S.cardRects) do
                if x >= r.x and x <= r.x + r.w and y >= r.y and y <= r.y + r.h then
                    local cardIdx = S.order[slotIdx] or slotIdx
                    local card = S.cards[cardIdx]
                    if card and not card.revealed then
                        card.revealed = true
                        if card.grade == 5 then
                            Audio.Play("sparkle")
                            Kit.ShowToast("慧眼识臻品！")
                        else
                            Audio.Play("click")
                            Kit.ShowToast("此件为" .. card.seal .. "品（" .. card.trait .. "）")
                        end
                    end
                    return
                end
            end
        end,
    }

    page = UI.Panel {
        id = "comparePage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute",
                left = 12,
                right = 12,
                top = 56,
                height = 112,
                gap = 6,
                pointerEvents = "box-none",
                children = {
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { catGemBtn, catJadeBtn } },
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = rowA },
                    UI.Panel { width = "100%", height = 32, flexDirection = "row", gap = 6, children = rowB },
                },
            },
            UI.Panel {
                position = "absolute",
                left = 20,
                right = 20,
                bottom = 20,
                pointerEvents = "box-none",
                children = { blindBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.035, 0.028, 0.026)
    S = {
        kind = data.species or "sapphire",
        cat = isStoneKind(data.species) and "jade" or "gem",
        blind = false,
        cards = {},
        order = { 1, 2, 3, 4, 5 },
    }
    blindBtn:SetText("盲看测试")
    buildCards(S.kind)
    Kit.RefreshChrome()
end

function M.Update(_)
end

function M.Exit()
    S = nil
end

return M
