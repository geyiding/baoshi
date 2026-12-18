-- 全球五大传奇矿区远征图（纯 2D 空间选矿 + 勘探解锁 + 承包矿口每日直供原石）
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local MineData = require("Data/MineData")
local MinePreload = require("Stages/MinePreload")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local App = require("App")

local M = {}
local C = Theme.C

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt

---@type table|nil
local S = nil
---@type table|nil
local page, dockTitleLbl, dockSubLbl, unlockBtn, leaseBtn, diveBtn

local ROUTE_PAIRS = {
    { "local_pit", "hpakant" },
    { "hpakant", "mogok" },
    { "hpakant", "muzo" },
    { "mogok", "kimberlite" },
    { "muzo", "kimberlite" },
}

local function drawDashedRoute(vg, x0, y0, x1, y1, col)
    local dx, dy = x1 - x0, y1 - y0
    local len = sqrt(dx * dx + dy * dy)
    if len < 8 then return end
    local step = 11
    local cnt = floor(len / step)
    nvgBeginPath(vg)
    for i = 0, cnt - 1, 2 do
        local t0 = i / max(1, cnt)
        local t1 = min(1, (i + 1) / max(1, cnt))
        nvgMoveTo(vg, x0 + dx * t0, y0 + dy * t0)
        nvgLineTo(vg, x0 + dx * t1, y0 + dy * t1)
    end
    nvgStrokeColor(vg, col)
    nvgStrokeWidth(vg, 1.8)
    nvgStroke(vg)
end

local function refreshDock()
    if not S or not page then return end
    local dId = S.selId or "local_pit"
    local d = MineData.GetDistrict(dId)
    local unlocked = (Store.state.unlockedDistricts and Store.state.unlockedDistricts[dId]) == true
    local remDays = floor(tonumber(Store.state.concessions and Store.state.concessions[dId]) or 0)

    dockTitleLbl:SetText(string.format("%s · %s", d.name, d.specialty or ""))
    if unlocked then
        if remDays > 0 then
            dockSubLbl:SetText(string.format("矿队直供中 · 剩%d天 · 续包%s元", remDays, Kit.FmtMoney(d.leaseCost or 12000)))
        else
            dockSubLbl:SetText(string.format("已通矿脉 · 承包3天 %s元(每日送%d石)", Kit.FmtMoney(d.leaseCost or 12000), d.leaseBatch or 2))
        end
        unlockBtn:SetVisible(false)
        leaseBtn:SetVisible(true)
        leaseBtn:SetText(remDays > 0 and "续包3天" or "承包矿口")
        leaseBtn:SetDisabled((Store.state.money or 0) < (d.leaseCost or 12000))
        diveBtn:SetVisible(true)
    else
        local cost = Economy.DistrictUnlockPrice(dId)
        local fameMet = (Store.state.fame or 0) >= (d.unlockFame or 0)
        local tag = fameMet and "声望七折" or string.format("声望%d七折", d.unlockFame or 0)
        dockSubLbl:SetText(string.format("勘探许可 %s元 · %s", Kit.FmtMoney(cost), tag))
        unlockBtn:SetVisible(true)
        unlockBtn:SetDisabled((Store.state.money or 0) < cost)
        leaseBtn:SetVisible(false)
        diveBtn:SetVisible(false)
    end
    Kit.RefreshChrome()
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "大厅",
        titleText = "全球矿区",
        onBack = function() App.Goto("home", {}) end,
    }

    dockTitleLbl = UI.Label {
        text = "本地老坑",
        fontSize = 13.5,
        fontFamily = "serif",
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    dockSubLbl = UI.Label {
        text = "可承包",
        fontSize = 11.5,
        fontColor = C.paper2,
        whiteSpace = "nowrap",
    }

    unlockBtn = Kit.Btn {
        text = "解锁矿区",
        variant = "gold",
        width = "100%",
        height = 44,
        fontSize = 13.5,
        visible = false,
        onClick = function()
            if not S then return end
            local ok, msg = Economy.UnlockDistrict(S.selId)
            if ok then
                Audio.Play("stamp")
                Audio.Play("sparkle")
                MinePreload.SetDistrict(S.selId)
                Kit.ShowToast(msg)
                refreshDock()
            else
                Kit.ShowToast(msg or "解锁失败", true)
            end
        end,
    }

    leaseBtn = Kit.Btn {
        text = "承包矿口",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        onClick = function()
            if not S then return end
            local ok, msg = Economy.LeaseDistrict(S.selId)
            if ok then
                Audio.Play("coin")
                Audio.Play("pop")
                Kit.ShowToast(msg)
                refreshDock()
            else
                Kit.ShowToast(msg or "承包失败", true)
            end
        end,
    }

    diveBtn = Kit.Btn {
        text = "下矿探采",
        variant = "primary",
        flexGrow = 1.15,
        flexBasis = 0,
        height = 44,
        fontSize = 13.5,
        onClick = function()
            if not S then return end
            Store.state.activeDistrict = S.selId
            Store.MarkDirty()
            MinePreload.SetDistrict(S.selId)
            Audio.Play("whoosh", 0.75)
            App.Goto("mine", { districtId = S.selId })
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            local ox, oy, dw, dh = Draw.ImageCover(vg, "Textures/Scenes/mine_map_bg.png", 0, 0, w, h, 0.5)

            local topGrad = nvgLinearGradient(vg, 0, 0, 0, 96, nvgRGBA(8, 6, 5, 225), nvgRGBA(8, 6, 5, 0))
            nvgBeginPath(vg)
            nvgRect(vg, 0, 0, w, 96)
            nvgFillPaint(vg, topGrad)
            nvgFill(vg)

            local dockH = 126
            local dockY = h - 12 - dockH
            local pinCoords = {}
            for _, dId in ipairs(MineData.DISTRICT_ORDER) do
                local d = MineData.GetDistrict(dId)
                local px = floor(max(60, min(w - 60, ox + dw * d.pin[1])))
                local py = floor(max(98, min(dockY - 38, oy + dh * d.pin[2])))
                pinCoords[dId] = { x = px, y = py }
            end

            -- 古金虚线航迹连线
            for _, pair in ipairs(ROUTE_PAIRS) do
                local a, b = pinCoords[pair[1]], pinCoords[pair[2]]
                if a and b then
                    drawDashedRoute(vg, a.x, a.y, b.x, b.y, nvgRGBA(178, 142, 82, 165))
                end
            end

            -- 5 大传奇矿区玉金锚点
            local unlockedMap = Store.state.unlockedDistricts or { local_pit = true }
            local leaseMap = Store.state.concessions or {}
            local rects = {}
            for _, dId in ipairs(MineData.DISTRICT_ORDER) do
                local d = MineData.GetDistrict(dId)
                local pt = pinCoords[dId]
                local isSel = (S.selId == dId)
                local isUnl = unlockedMap[dId] == true
                local rem = floor(tonumber(leaseMap[dId]) or 0)
                local cx, cy = pt.x, pt.y

                if isSel and nvgRadialGradient then
                    local gp = nvgRadialGradient(vg, cx, cy, 8, 36, nvgRGBA(240, 206, 128, 130), nvgRGBA(240, 206, 128, 0))
                    nvgBeginPath(vg)
                    nvgCircle(vg, cx, cy, 36)
                    nvgFillPaint(vg, gp)
                    nvgFill(vg)
                end

                local rMed = isSel and 23 or 20
                nvgBeginPath(vg)
                nvgCircle(vg, cx, cy, rMed)
                nvgFillColor(vg, isUnl and nvgRGBA(22, 34, 30, 244) or nvgRGBA(24, 22, 20, 225))
                nvgFill(vg)
                nvgStrokeColor(vg, isSel and Theme.Nvg(C.gold, 255) or nvgRGBA(198, 168, 108, isUnl and 200 or 115))
                nvgStrokeWidth(vg, isSel and 2.2 or 1.4)
                nvgStroke(vg)

                Draw.ImageBox(vg, d.icon, cx, cy, rMed * 1.32, rMed * 1.32, 0, isUnl and 1.0 or 0.48)

                -- 底部铭牌（复用 Style 2 贴图控件）
                local pw, ph = 84, 24
                local px, py = cx - pw * 0.5, cy + rMed + 4
                local tex = isSel and "Textures/UI/btn_ink_active.png" or "Textures/UI/card_jade_item.png"
                local spec = isSel and { dstX = 10, dstY = 8, srcX = 40, srcY = 36 } or { dstX = 10, dstY = 8, srcX = 24, srcY = 24 }
                Draw.NineSlice(vg, tex, px, py, pw, ph, spec, 0.98)
                Draw.TextFit(vg, cx, py + ph * 0.5, d.name, pw - 12, 11, isSel and C.gold or (isUnl and C.paper or C.text2), "c", "m", "serif", "bold")

                -- 状态角标（承包中/未解锁）
                if rem > 0 then
                    Draw.NineSlice(vg, "Textures/UI/btn_gold.png", cx + 10, cy - rMed - 4, 34, 16, { dstX = 6, dstY = 4, srcX = 28, srcY = 26 }, 1.0)
                    Draw.Text(vg, cx + 27, cy - rMed + 4, string.format("包%d天", rem), 8.5, { 24, 28, 24, 255 }, "c", "m", "sans", "bold")
                elseif not isUnl then
                    Draw.NineSlice(vg, "Textures/UI/card_paper_ivory.png", cx + 12, cy - rMed - 4, 22, 16, { dstX = 6, dstY = 4, srcX = 24, srcY = 24 }, 0.95)
                    Draw.Text(vg, cx + 23, cy - rMed + 4, "锁", 8.5, { 142, 42, 38, 255 }, "c", "m", "serif", "bold")
                end

                rects[#rects + 1] = { id = dId, x = cx - 44, y = cy - rMed - 8, w = 88, h = rMed * 2 + ph + 14 }
            end
            S.pinRects = rects

            Draw.RoundRect(vg, 14, dockY + 3, w - 28, dockH - 2, 10, nvgRGBA(0, 0, 0, 120))
            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 12, dockY, w - 24, dockH, { dstX = 20, dstY = 18, srcX = 46, srcY = 46 }, 0.98)
        end,
        onUp = function(x, y)
            if not S then return end
            for _, rc in ipairs(S.pinRects or {}) do
                if x >= rc.x and x <= rc.x + rc.w and y >= rc.y and y <= rc.y + rc.h then
                    S.selId = rc.id
                    Audio.Play("click", 0.7)
                    refreshDock()
                    return
                end
            end
        end,
    }

    local dockPanel = UI.Panel {
        position = "absolute",
        left = 12, right = 12, bottom = 12,
        height = 126,
        paddingHorizontal = 16, paddingVertical = 12, gap = 6,
        justifyContent = "center",
        pointerEvents = "box-none",
        children = {
            dockTitleLbl,
            dockSubLbl,
            UI.Panel {
                width = "100%", flexDirection = "row", gap = 8,
                children = { unlockBtn, leaseBtn, diveBtn },
            },
        },
    }

    page = UI.Panel {
        id = "mineMapPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "auto",
        children = {
            canvas,
            topbar,
            dockPanel,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Gfx.Set3DActive(false)
    Gfx.SetBgColor(0.024, 0.018, 0.014)
    local sel = data.districtId or Store.state.activeDistrict or "local_pit"
    S = {
        selId = MineData.DISTRICTS[sel] and sel or "local_pit",
        pinRects = {},
    }
    refreshDock()
end

function M.Update(_)
end

function M.Exit()
    S = nil
end

return M
