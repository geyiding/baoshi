-- 全馆图文图鉴（纯 2D 零 3D 开销）：2 页 × 12 格展示 21 种矿石及全部可制饰品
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

local floor, ceil, min, max = math.floor, math.ceil, math.min, math.max

local PER_PAGE = 12

---@type table|nil
local S = nil
---@type table|nil
local page

local function selectStoneIdx(idx)
    if not S or not S.stones or #S.stones == 0 then return end
    S.selIdx = max(1, min(#S.stones, idx))
    S.pageIdx = ceil(S.selIdx / PER_PAGE)
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        onBack = function() App.Goto("home", {}) end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.stones then return end
            local stones = S.stones
            local totalPages = max(1, ceil(#stones / PER_PAGE))
            S.pageIdx = max(1, min(totalPages, S.pageIdx or 1))
            local sel = stones[S.selIdx or 1]

            -- 顶摘要行 + 翻页控件
            Draw.TextFit(
                vg, 14, 62,
                string.format("全馆图鉴 · %d石 %d/%d", #stones, S.gotAll or 0, S.totalAll or 120),
                w - 124, 12.5, C.gold, "l", "m", "serif", "bold"
            )
            local pBtnW, pBtnH = 26, 22
            local navX = w - 12 - pBtnW * 2 - 42
            local navY = 51
            S.prevRect = { x = navX, y = navY, w = pBtnW, h = pBtnH }
            S.nextRect = { x = navX + pBtnW + 42, y = navY, w = pBtnW, h = pBtnH }
            Draw.RoundRect(vg, navX, navY, pBtnW, pBtnH, 6, nvgRGBA(24, 19, 16, 232), nvgRGBA(201, 166, 107, 140), 1.0)
            Draw.Text(vg, navX + pBtnW * 0.5, navY + pBtnH * 0.5, "‹", 13, C.gold, "c", "m", "sans", "bold")
            Draw.Text(vg, navX + pBtnW + 21, navY + pBtnH * 0.5, string.format("%d/%d", S.pageIdx, totalPages), 11, C.text2, "c", "m", "sans", "bold")
            Draw.RoundRect(vg, S.nextRect.x, navY, pBtnW, pBtnH, 6, nvgRGBA(24, 19, 16, 232), nvgRGBA(201, 166, 107, 140), 1.0)
            Draw.Text(vg, S.nextRect.x + pBtnW * 0.5, navY + pBtnH * 0.5, "›", 13, C.gold, "c", "m", "sans", "bold")

            -- 1. 上半区：固定 2×6 矿石分页网格（12 格/页，换页 0px 跳变）
            local marginX = 12
            local gap = 5
            local colsTop = 6
            local tileW = floor((w - marginX * 2 - gap * (colsTop - 1)) / colsTop)
            local tileH = min(56, max(48, floor((h - 140) * 0.11)))
            local topY = 78
            local stoneRects = {}
            local startIdx = (S.pageIdx - 1) * PER_PAGE

            for slot = 1, PER_PAGE do
                local stIdx = startIdx + slot
                local st = stones[stIdx]
                local r = floor((slot - 1) / colsTop)
                local c = (slot - 1) % colsTop
                local tx = marginX + c * (tileW + gap)
                local ty = topY + r * (tileH + gap)
                if st then
                    local isSel = (stIdx == (S.selIdx or 1))
                    stoneRects[#stoneRects + 1] = { x = tx, y = ty, w = tileW, h = tileH, idx = stIdx }

                    Draw.RoundRect(
                        vg, tx, ty, tileW, tileH, 8,
                        isSel and nvgRGBA(48, 36, 22, 245) or nvgRGBA(24, 19, 16, 232),
                        isSel and Theme.Nvg(C.gold, 245) or nvgRGBA(120, 96, 68, 90),
                        isSel and 1.6 or 1.0
                    )
                    if st.icon then
                        Draw.ImageBox(vg, st.icon, tx + tileW * 0.5, ty + tileH * 0.42, tileW * 0.54, tileH * 0.44, 0, 1.0)
                    elseif st.thumbSpec then
                        PieceIcon2D.Draw(vg, st.thumbSpec, tx + tileW * 0.5, ty + tileH * 0.42, tileW * 0.54, tileH * 0.46)
                    end
                    Draw.TextFit(vg, tx + tileW * 0.5, ty + tileH - 11, st.name, tileW - 6, 9.5, isSel and C.gold or C.paper, "c", "m", "serif", "bold")
                    local cStr = string.format("%d/%d", st.unlocked, st.total)
                    Draw.Text(vg, tx + tileW - 4, ty + 8, cStr, 8, st.unlocked > 0 and C.jade or C.text3, "r", "m", "sans", "bold")
                end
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

            -- 3. 下半区：当前选中矿石的全部可制饰品陈列网格
            local items = sel.items or {}
            local gridY = detY + 56
            local gridH = max(140, h - gridY - 14)
            local gridW = w - marginX * 2
            local cols = (#items <= 3) and #items or 2
            local rows = ceil(#items / max(1, cols))
            local cGap = 7
            local cardW = floor((gridW - cGap * (cols - 1)) / max(1, cols))
            local cardH = (#items <= 3) and min(168, floor(gridH * 0.56)) or min(116, floor((gridH - cGap * (rows - 1)) / max(1, rows)))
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
                    local iconSz = min(cardH - 10, cardW * 0.42)
                    PieceIcon2D.Draw(vg, item.pieceSpec, cx + iconSz * 0.58, cy + cardH * 0.5, iconSz, iconSz, { locked = not unlocked })
                    local tx = cx + iconSz + 8
                    local tw = cardW - iconSz - 14
                    Draw.TextFit(vg, tx, cy + cardH * 0.36, item.title, tw, 12.5, unlocked and C.paper or C.text2, "l", "m", "serif", "bold")
                    if unlocked then
                        local g = Judge.GRADES[item.grade] or Judge.GRADES[2]
                        Draw.TextFit(vg, tx, cy + cardH * 0.68, g.name, tw, 11, C.gold, "l", "m", "serif", "bold")
                    else
                        Draw.TextFit(vg, tx, cy + cardH * 0.68, "未收录", tw, 10.5, C.text3, "l", "m", "serif")
                    end
                else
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
            local pr, nr = S.prevRect, S.nextRect
            local totalPages = max(1, ceil(#S.stones / PER_PAGE))
            if pr and x >= pr.x and x <= pr.x + pr.w and y >= pr.y and y <= pr.y + pr.h then
                S.pageIdx = (S.pageIdx <= 1) and totalPages or (S.pageIdx - 1)
                Audio.Play("click", 0.7)
                return
            end
            if nr and x >= nr.x and x <= nr.x + nr.w and y >= nr.y and y <= nr.y + nr.h then
                S.pageIdx = (S.pageIdx >= totalPages) and 1 or (S.pageIdx + 1)
                Audio.Play("click", 0.7)
                return
            end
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
        pageIdx = ceil(selIdx / PER_PAGE),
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
