-- 矿物与化石全馆图鉴（纯矿物/化石标本 · 零成品 · 翡翠玉润镶金 3×3 分页纯图网格）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Config = require("Config")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max

local PER_PAGE = 9

local TABS = {
    { key = "all",    label = "全部" },
    { key = "gem",    label = "彩宝" },
    { key = "jade",   label = "名玉" },
    { key = "ore",    label = "金银" },
    { key = "fossil", label = "化石" },
}

local RARITY_TAG = {
    [1] = "常见",
    [2] = "少见",
    [3] = "稀有",
    [4] = "珍稀",
    [5] = "绝世",
}

---@type table|nil
local S = nil
---@type table|nil
local page, titleLbl, countLbl
local prevBtn, nextBtn, pageLbl
local detTitleLbl, detSpecLbl, detStatusLbl
local tabBtns = {}

local function strokeSeg(vg, x1, y1, x2, y2, col, width)
    nvgBeginPath(vg)
    nvgMoveTo(vg, x1, y1)
    nvgLineTo(vg, x2, y2)
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, width)
    nvgStroke(vg)
end

local function rgbNvg(rgb, alpha)
    if not rgb then return nil end
    return nvgRGBA(
        floor(min(255, max(0, (rgb[1] or 1) * 255))),
        floor(min(255, max(0, (rgb[2] or 1) * 255))),
        floor(min(255, max(0, (rgb[3] or 1) * 255))),
        alpha or 255
    )
end

local function refreshUI()
    if not S then return end
    local entries, gotInCat, totalInCat, gotAll, totalAll = Economy.GetMineralCodexCatalog(S.cat or "all")
    S.entries = entries
    S.gotInCat = gotInCat
    S.totalInCat = totalInCat
    S.gotAll = gotAll
    S.totalAll = totalAll

    local n = #entries
    local totalPages = max(1, ceil(n / PER_PAGE))
    S.pageIdx = max(1, min(totalPages, S.pageIdx or 1))
    if n == 0 then
        S.selIdx = 0
    else
        S.selIdx = max(1, min(n, S.selIdx or 1))
        local minSlot = (S.pageIdx - 1) * PER_PAGE + 1
        local maxSlot = min(n, S.pageIdx * PER_PAGE)
        if S.selIdx < minSlot or S.selIdx > maxSlot then
            S.selIdx = minSlot
        end
    end

    for _, tb in ipairs(TABS) do
        local b = tabBtns[tb.key]
        if b then
            b:SetActive((S.cat or "all") == tb.key, "gold", false)
        end
    end

    if titleLbl then
        titleLbl:SetText("矿物化石图鉴")
    end
    if countLbl then
        countLbl:SetText(string.format("已收录 %d/%d", floor(gotAll or 0), floor(totalAll or 30)))
    end
    if pageLbl then
        pageLbl:SetText(string.format("%d / %d", floor(S.pageIdx), floor(totalPages)))
    end
    if prevBtn then prevBtn:SetDisabled(S.pageIdx <= 1) end
    if nextBtn then nextBtn:SetDisabled(S.pageIdx >= totalPages) end

    local sel = (S.selIdx >= 1) and entries[S.selIdx] or nil
    if not sel then
        if detTitleLbl then detTitleLbl:SetText("暂无条目") end
        if detSpecLbl then detSpecLbl:SetText("") end
        if detStatusLbl then detStatusLbl:SetText("") end
        return
    end

    local rTag = RARITY_TAG[sel.rarity or 1] or "珍稀"
    if sel.discovered then
        if detTitleLbl then
            detTitleLbl:SetText(string.format("%s · %s%s", sel.name, rTag, sel.catLabel or ""))
            detTitleLbl:SetStyle({ fontColor = C.gold })
        end
        if detSpecLbl then
            detSpecLbl:SetText(string.format("%s · %s", sel.specLine or "", sel.note or ""))
            detSpecLbl:SetStyle({ fontColor = C.paper })
        end
        if detStatusLbl then
            local valTxt = (sel.bestVal and sel.bestVal > 0)
                and string.format(" · 最高估 %s元", Config.FmtMoney(sel.bestVal))
                or (sel.baseVal and string.format(" · 参考 %s元起", Config.FmtMoney(sel.baseVal)) or "")
            detStatusLbl:SetText(string.format("已发现 %d 次%s", floor(max(1, sel.count or 1)), valTxt))
            detStatusLbl:SetStyle({ fontColor = C.jade })
        end
    else
        if detTitleLbl then
            detTitleLbl:SetText(string.format("？？？ · %s%s", rTag, sel.catLabel or ""))
            detTitleLbl:SetStyle({ fontColor = C.text2 })
        end
        if detSpecLbl then
            detSpecLbl:SetText(sel.specLine or "尚未发掘收录的天然矿藏")
            detSpecLbl:SetStyle({ fontColor = C.text2 })
        end
        if detStatusLbl then
            detStatusLbl:SetText(sel.depthHint or "继续深挖或逛坊市即可发掘")
            detStatusLbl:SetStyle({ fontColor = C.text3 })
        end
    end
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function() App.Goto("home", {}) end,
    }

    local bgCanvas = Kit.Canvas {
        position = "absolute",
        left = 0,
        top = 0,
        right = 0,
        bottom = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, w, h)
            Draw.ImageCover(vg, "Textures/Scenes/studio_home_bg.png", 0, 0, w, h, 0.5, 0.92)
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, h)
            nvgFillPaint(vg, nvgLinearGradient(vg, 0, 0, 0, h, nvgRGBA(10, 18, 15, 178), nvgRGBA(8, 14, 12, 218)))
            nvgFill(vg)
        end,
    }

    titleLbl = UI.Label {
        text = "矿物化石图鉴",
        fontSize = 16,
        height = 24,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    countLbl = UI.Label {
        text = "已收录 0/30",
        fontSize = 12.5,
        height = 20,
        fontFamily = "sans",
        fontWeight = "bold",
        fontColor = C.jade,
        whiteSpace = "nowrap",
    }
    local headerRow = UI.Panel {
        width = "100%",
        height = 28,
        flexShrink = 0,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        paddingHorizontal = 14,
        children = { titleLbl, countLbl },
    }

    tabBtns = {}
    local tabChildren = {}
    for _, tb in ipairs(TABS) do
        local b = Kit.Btn {
            text = tb.label,
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 32,
            fontSize = 11.5,
            paddingHorizontal = 2,
            onClick = function()
                if not S then return end
                S.cat = tb.key
                S.pageIdx = 1
                S.selIdx = 1
                Audio.Play("click", 0.6)
                refreshUI()
            end,
        }
        tabBtns[tb.key] = b
        tabChildren[#tabChildren + 1] = b
    end
    local tabRow = UI.Panel {
        width = "100%",
        height = 34,
        flexShrink = 0,
        flexDirection = "row",
        gap = 5,
        paddingHorizontal = 12,
        marginTop = 2,
        marginBottom = 4,
        children = tabChildren,
    }

    local gridCanvas = Kit.Canvas {
        position = "relative",
        width = "100%",
        flexGrow = 1,
        flexShrink = 1,
        pointerEvents = "auto",
        onDraw = function(vg, _, _, cw, ch)
            if not S or not S.entries then return end
            local entries = S.entries
            local padX = 12
            local cs = min(floor((cw - padX * 2) / 3), floor((ch - 8) / 3))
            cs = max(72, min(118, cs))
            local gw, gh = cs * 3, cs * 3
            local x0 = floor((cw - gw) * 0.5)
            local y0 = floor((ch - gh) * 0.5)
            S.gridRect = { x0 = x0, y0 = y0, cs = cs, gw = gw, gh = gh }

            Draw.RoundRect(vg, x0 + 2, y0 + 3, gw - 4, gh - 2, 6, nvgRGBA(0, 0, 0, 90))
            nvgBeginPath(vg)
            nvgRect(vg, x0, y0, gw, gh)
            nvgFillPaint(vg, nvgLinearGradient(vg, x0, y0, x0, y0 + gh, nvgRGBA(20, 32, 27, 232), nvgRGBA(13, 21, 18, 240)))
            nvgFill(vg)

            local startIdx = ((S.pageIdx or 1) - 1) * PER_PAGE
            for slot = 0, 8 do
                local idx = startIdx + slot + 1
                local gx, gy = slot % 3, floor(slot / 3)
                local cx = x0 + gx * cs
                local cy = y0 + gy * cs
                local it = entries[idx]
                local isSel = (it ~= nil and idx == S.selIdx)

                if it then
                    if isSel then
                        nvgBeginPath(vg)
                        nvgRect(vg, cx, cy, cs, cs)
                        nvgFillColor(vg, nvgRGBA(40, 52, 42, 232))
                        nvgFill(vg)
                    end
                    local midX, midY = cx + cs * 0.5, cy + cs * 0.5
                    local iconSz = cs - 16
                    if it.discovered then
                        local glow = it.glow or { 0.85, 0.78, 0.52 }
                        if nvgRadialGradient then
                            local gp = nvgRadialGradient(vg, midX, midY, 2, cs * 0.44, rgbNvg(glow, 96), rgbNvg(glow, 0))
                            nvgBeginPath(vg)
                            nvgCircle(vg, midX, midY, cs * 0.44)
                            nvgFillPaint(vg, gp)
                            nvgFill(vg)
                        end
                        Draw.ImageBox(vg, it.icon, midX, midY, iconSz, iconSz, 0, 1.0, nil, 1.02)
                    else
                        Draw.ImageBox(vg, it.icon, midX, midY, iconSz * 0.90, iconSz * 0.90, 0, 0.62, nvgRGBA(68, 92, 82, 215), 1.02)
                    end
                end
            end

            local lineCol = nvgRGBA(223, 193, 134, 72)
            for i = 1, 2 do
                strokeSeg(vg, x0 + i * cs + 0.5, y0, x0 + i * cs + 0.5, y0 + gh, lineCol, 1.0)
                strokeSeg(vg, x0, y0 + i * cs + 0.5, x0 + gw, y0 + i * cs + 0.5, lineCol, 1.0)
            end
            Draw.RoundRect(vg, x0, y0, gw, gh, 4, nil, nvgRGBA(223, 193, 134, 155), 1.2)

            local selSlot = (S.selIdx or 1) - startIdx - 1
            if S.selIdx and S.selIdx >= 1 and entries[S.selIdx] and selSlot >= 0 and selSlot < 9 then
                local sgx, sgy = selSlot % 3, floor(selSlot / 3)
                Draw.RoundRect(vg, x0 + sgx * cs + 1, y0 + sgy * cs + 1, cs - 2, cs - 2, 2, nil, nvgRGBA(223, 193, 134, 248), 1.8)
            end
        end,
        onUp = function(x, y)
            if not S or not S.gridRect then return end
            local gr = S.gridRect
            local gx = floor((x - gr.x0) / gr.cs)
            local gy = floor((y - gr.y0) / gr.cs)
            if gx >= 0 and gx < 3 and gy >= 0 and gy < 3 then
                local idx = ((S.pageIdx or 1) - 1) * PER_PAGE + gy * 3 + gx + 1
                if S.entries and S.entries[idx] then
                    S.selIdx = idx
                    Audio.Play("click", 0.58)
                    refreshUI()
                end
            end
        end,
    }

    prevBtn = Kit.Btn {
        text = "上页",
        variant = "secondary",
        width = 74,
        height = 30,
        fontSize = 11.5,
        onClick = function()
            if not S or (S.pageIdx or 1) <= 1 then return end
            S.pageIdx = S.pageIdx - 1
            S.selIdx = (S.pageIdx - 1) * PER_PAGE + 1
            Audio.Play("click", 0.58)
            refreshUI()
        end,
    }
    pageLbl = UI.Label {
        text = "1 / 4",
        fontSize = 12,
        height = 20,
        fontColor = C.paper,
        textAlign = "center",
        whiteSpace = "nowrap",
    }
    nextBtn = Kit.Btn {
        text = "下页",
        variant = "secondary",
        width = 74,
        height = 30,
        fontSize = 11.5,
        onClick = function()
            if not S then return end
            local totalP = max(1, ceil(#(S.entries or {}) / PER_PAGE))
            if (S.pageIdx or 1) >= totalP then return end
            S.pageIdx = S.pageIdx + 1
            S.selIdx = (S.pageIdx - 1) * PER_PAGE + 1
            Audio.Play("click", 0.58)
            refreshUI()
        end,
    }
    local pagerRow = UI.Panel {
        width = "100%",
        height = 34,
        flexShrink = 0,
        paddingHorizontal = 16,
        marginBottom = 4,
        flexDirection = "row",
        justifyContent = "space-between",
        alignItems = "center",
        children = { prevBtn, pageLbl, nextBtn },
    }

    local detThumb = Kit.Canvas {
        position = "relative",
        width = 74,
        height = 74,
        flexShrink = 0,
        pointerEvents = "none",
        onDraw = function(vg, _, _, cw, ch)
            Draw.RoundRect(vg, 0, 0, cw, ch, 8, nvgRGBA(12, 20, 17, 236), nvgRGBA(223, 193, 134, 125), 1.0)
            local sel = (S and S.entries and S.selIdx >= 1) and S.entries[S.selIdx] or nil
            if not sel then return end
            if sel.discovered then
                local glow = sel.glow or { 0.88, 0.78, 0.48 }
                if nvgRadialGradient then
                    local gp = nvgRadialGradient(vg, cw * 0.5, ch * 0.5, 2, cw * 0.46, rgbNvg(glow, 108), rgbNvg(glow, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, cw * 0.5, ch * 0.5, cw * 0.46)
                    nvgFillPaint(vg, gp)
                    nvgFill(vg)
                end
                Draw.ImageBox(vg, sel.icon, cw * 0.5, ch * 0.5, 60, 60, 0, 1.0, nil, 1.02)
            else
                Draw.ImageBox(vg, sel.icon, cw * 0.5, ch * 0.5, 56, 56, 0, 0.62, nvgRGBA(68, 92, 82, 215), 1.02)
            end
        end,
    }
    detTitleLbl = UI.Label {
        text = "矿物标本",
        fontSize = 14.5,
        height = 22,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    detSpecLbl = UI.Label {
        text = "",
        width = "100%",
        fontSize = 11,
        minHeight = 18,
        fontColor = C.paper,
        whiteSpace = "normal",
    }
    detStatusLbl = UI.Label {
        text = "",
        width = "100%",
        fontSize = 11,
        height = 18,
        fontColor = C.jade,
        whiteSpace = "nowrap",
    }
    local detailDock = Kit.SkinPanel {
        skin = "card",
        height = 108,
        flexShrink = 0,
        marginHorizontal = 12,
        marginBottom = 10,
        padding = 10,
        flexDirection = "row",
        alignItems = "center",
        gap = 10,
        children = {
            detThumb,
            UI.Panel {
                flexGrow = 1,
                flexShrink = 1,
                justifyContent = "center",
                gap = 4,
                children = { detTitleLbl, detSpecLbl, detStatusLbl },
            },
        },
    }

    local body = UI.Panel {
        position = "absolute",
        left = 0,
        right = 0,
        top = 56,
        bottom = 0,
        flexDirection = "column",
        children = { headerRow, tabRow, gridCanvas, pagerRow, detailDock },
    }

    page = UI.Panel {
        id = "codexPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = { bgCanvas, body, topbar },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.032, 0.044, 0.038)
    S = {
        cat = data.cat or "all",
        pageIdx = 1,
        selIdx = 1,
        entries = {},
        gridRect = nil,
    }
    refreshUI()
    if data.stoneId and S.entries then
        for i, st in ipairs(S.entries) do
            if st.id == data.stoneId then
                S.selIdx = i
                S.pageIdx = ceil(i / PER_PAGE)
                refreshUI()
                break
            end
        end
    end
    Kit.RefreshChrome()
end

function M.Update(_)
end

function M.Exit()
    S = nil
end

function M._GetQa()
    return {
        state = S,
        refreshUI = refreshUI,
        switchCat = function(k)
            if S then
                S.cat = k
                S.pageIdx = 1
                S.selIdx = 1
                refreshUI()
            end
        end,
        selectIdx = function(i)
            if S and S.entries and S.entries[i] then
                S.selIdx = i
                S.pageIdx = ceil(i / PER_PAGE)
                refreshUI()
            end
        end,
    }
end

return M
