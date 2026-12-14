-- 全馆图文图鉴（纯 2D 零 3D 开销）：展示 11 种矿石及各自可制的全部 68 款饰品
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceIcon2D = require("Gui/PieceIcon2D")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Judge = require("Core/Judge")
local App = require("App")

local M = {}
local C = Theme.C

local floor, min, max = math.floor, math.min, math.max

---@type table|nil
local S = nil
---@type table|nil
local page

local function selectStoneIdx(idx)
    if not S or not S.stones or #S.stones == 0 then return end
    S.selIdx = max(1, min(#S.stones, idx))
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "展柜",
        onBack = function() App.Goto("cabinet", {}) end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.stones then return end
            local stones = S.stones
            local sel = stones[S.selIdx or 1]

            -- 顶摘要行（保持精简克制）
            Draw.TextFit(
                vg, w * 0.5, 62,
                string.format("全馆图鉴 · %d种矿石 %d款饰品 · 已收录 %d/%d", #stones, S.totalAll or 68, S.gotAll or 0, S.totalAll or 68),
                w - 24, 12.5, C.gold, "c", "m", "serif", "bold"
            )

            -- 1. 上半区：11 种矿石主列表（6 + 5 两排）
            local marginX = 12
            local gap = 5
            local colsTop = 6
            local tileW = floor((w - marginX * 2 - gap * (colsTop - 1)) / colsTop)
            local tileH = min(56, max(48, floor((h - 140) * 0.11)))
            local topY = 78
            local stoneRects = {}

            for i, st in ipairs(stones) do
                local r = (i <= 6) and 0 or 1
                local c = (i <= 6) and (i - 1) or (i - 7)
                local rowCount = (r == 0) and 6 or (#stones - 6)
                local rowW = rowCount * tileW + (rowCount - 1) * gap
                local rx0 = floor((w - rowW) * 0.5)
                local tx = rx0 + c * (tileW + gap)
                local ty = topY + r * (tileH + gap)
                local isSel = (i == (S.selIdx or 1))
                stoneRects[i] = { x = tx, y = ty, w = tileW, h = tileH, idx = i }

                Draw.RoundRect(
                    vg, tx, ty, tileW, tileH, 8,
                    isSel and nvgRGBA(48, 36, 22, 245) or nvgRGBA(24, 19, 16, 232),
                    isSel and Theme.Nvg(C.gold, 245) or nvgRGBA(120, 96, 68, 90),
                    isSel and 1.6 or 1.0
                )
                Draw.ImageBox(vg, st.icon, tx + tileW * 0.5, ty + tileH * 0.38, tileW * 0.66, tileH * 0.50, 0, 1.0)
                Draw.TextFit(vg, tx + tileW * 0.5, ty + tileH - 11, st.name, tileW - 6, 9.5, isSel and C.gold or C.paper, "c", "m", "serif", "bold")
                -- 右上角收集计数小标
                local cStr = string.format("%d/%d", st.unlocked, st.total)
                Draw.Text(vg, tx + tileW - 4, ty + 8, cStr, 8, st.unlocked > 0 and C.jade or C.text3, "r", "m", "sans", "bold")
            end
            S.stoneRects = stoneRects

            if not sel then return end

            -- 2. 中部矿石标题与可制款数摘要
            local detY = topY + tileH * 2 + gap + 12
            Draw.RoundRect(vg, marginX, detY, w - marginX * 2, 46, 10, nvgRGBA(22, 17, 14, 242), nvgRGBA(168, 134, 82, 110), 1.0)
            Draw.TextFit(
                vg, marginX + 12, detY + 15,
                string.format("%s · %s", sel.name, sel.craftSummary),
                w - marginX * 2 - 24, 13.5, C.gold, "l", "m", "serif", "bold"
            )
            Draw.TextFit(
                vg, marginX + 12, detY + 34,
                sel.note or "",
                w - marginX * 2 - 24, 11, C.text2, "l", "m", "serif"
            )

            -- 3. 下半区：当前选中矿石的全部可制饰品陈列网格（宝石 2×4 共 8 款；名玉印石 3 列共 3 款）
            local items = sel.items or {}
            local gridY = detY + 56
            local gridH = max(140, h - gridY - 16)
            local gridW = w - marginX * 2
            local cols = (#items <= 3) and #items or 2
            local rows = math.ceil(#items / max(1, cols))
            local cGap = 8
            local cardW = floor((gridW - cGap * (cols - 1)) / max(1, cols))
            local cardH = (#items <= 3) and min(168, floor(gridH * 0.56)) or min(132, floor((gridH - cGap * (rows - 1)) / max(1, rows)))
            local startY = gridY + ((#items <= 3) and 8 or max(0, floor((gridH - (rows * cardH + (rows - 1) * cGap)) * 0.5)))

            for idx, item in ipairs(items) do
                local col = (idx - 1) % cols
                local row = floor((idx - 1) / cols)
                local cx = marginX + col * (cardW + cGap)
                local cy = startY + row * (cardH + cGap)
                local unlocked = (item.grade ~= nil)

                Draw.RoundRect(
                    vg, cx, cy, cardW, cardH, 10,
                    unlocked and nvgRGBA(32, 22, 18, 244) or nvgRGBA(18, 16, 15, 225),
                    unlocked and nvgRGBA(201, 166, 107, 175) or nvgRGBA(86, 74, 62, 85),
                    unlocked and 1.3 or 1.0
                )

                if cols == 2 then
                    -- 横向排版：左图右文（8款宝石饰品在 360×667 也清晰饱满）
                    local iconSz = min(cardH - 12, cardW * 0.44)
                    PieceIcon2D.Draw(vg, item.pieceSpec, cx + iconSz * 0.58, cy + cardH * 0.5, iconSz, iconSz, { locked = not unlocked })
                    local tx = cx + iconSz + 10
                    local tw = cardW - iconSz - 16
                    Draw.TextFit(vg, tx, cy + cardH * 0.36, item.title, tw, 13, unlocked and C.paper or C.text2, "l", "m", "serif", "bold")
                    if unlocked then
                        local g = Judge.GRADES[item.grade] or Judge.GRADES[2]
                        Draw.TextFit(vg, tx, cy + cardH * 0.68, g.name, tw, 11.5, C.gold, "l", "m", "serif", "bold")
                    else
                        Draw.TextFit(vg, tx, cy + cardH * 0.68, "未收录", tw, 11, C.text3, "l", "m", "serif")
                    end
                else
                    -- 竖向陈列：3款名玉器型大卡
                    local iconSz = min(cardW - 14, cardH - 42)
                    PieceIcon2D.Draw(vg, item.pieceSpec, cx + cardW * 0.5, cy + (cardH - 32) * 0.5, iconSz, iconSz, { locked = not unlocked })
                    Draw.TextFit(vg, cx + cardW * 0.5, cy + cardH - 24, item.title, cardW - 10, 12.5, unlocked and C.paper or C.text2, "c", "m", "serif", "bold")
                    if unlocked then
                        local g = Judge.GRADES[item.grade] or Judge.GRADES[2]
                        Draw.TextFit(vg, cx + cardW * 0.5, cy + cardH - 9, g.name, cardW - 10, 10.5, C.gold, "c", "m", "serif", "bold")
                    else
                        Draw.TextFit(vg, cx + cardW * 0.5, cy + cardH - 9, "未收录", cardW - 10, 10, C.text3, "c", "m", "serif")
                    end
                end
            end
        end,
        onUp = function(x, y)
            if not S then return end
            for _, sr in ipairs(S.stoneRects or {}) do
                if x >= sr.x and x <= sr.x + sr.w and y >= sr.y and y <= sr.y + sr.h then
                    Audio.Play("click", 0.7)
                    selectStoneIdx(sr.idx)
                    return
                end
            end
        end,
    }

    page = UI.Panel {
        id = "codexPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = { canvas, topbar },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.032, 0.024, 0.020)
    local stones, gotAll, totalAll = Economy.GetStoneCodexCatalog()
    local selIdx = 1
    if data.stoneId then
        for i, st in ipairs(stones) do
            if st.id == data.stoneId then selIdx = i; break end
        end
    end
    S = {
        stones = stones,
        gotAll = gotAll,
        totalAll = totalAll,
        selIdx = selIdx,
        stoneRects = {},
    }
    Kit.RefreshChrome()
end

function M.Update(_)
end

function M.Exit()
    S = nil
end

return M
