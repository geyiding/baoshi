-- UI 控件工厂：Canvas 画布、统一按钮、防胶囊遮挡顶栏、Toast 与 3D 射线换算
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Audio = require("Core/Audio")
local CanvasMetrics = require("Gui/Canvas")
local Gfx = require("Core/Gfx")
local Store = require("Core/Store")
local UpdateNotes = require("Core/UpdateNotes")

local M = {}
local C = Theme.C

-- ---------------------------------------------------------------------------
-- Canvas：整页自绘 + 指针捕获（坐标换算为当前页画布局部逻辑坐标）
-- ---------------------------------------------------------------------------
local Canvas = UI.Widget:Extend("BaoCanvas")

function Canvas:Init(props)
    props = props or {}
    props.width = props.width or "100%"
    props.height = props.height or "100%"
    props.position = props.position or "absolute"
    props.left = props.left or 0
    props.top = props.top or 0
    props.pointerEvents = props.pointerEvents or "auto"
    self.onDraw_ = props.onDraw
    self.onDown_ = props.onDown
    self.onMove_ = props.onMove
    self.onUp_ = props.onUp
    props.onPointerDown = function(event, widget) widget:Forward_(widget.onDown_, event) end
    props.onPointerMove = function(event, widget) widget:Forward_(widget.onMove_, event) end
    props.onPointerUp = function(event, widget) widget:Forward_(widget.onUp_, event) end
    UI.Widget.Init(self, props)
end

function Canvas:Render(nvg)
    if not self.onDraw_ then return end
    local l = self:GetAbsoluteLayout()
    if nvgSave then
        nvgSave(nvg)
        nvgTranslate(nvg, l.x, l.y)
        local ok, err = pcall(self.onDraw_, nvg, 0, 0, l.w, l.h, l.x, l.y)
        nvgRestore(nvg)
        if not ok then
            self._drawErrs = (self._drawErrs or 0) + 1
            if self._drawErrs <= 3 then
                print("[Canvas] onDraw error: " .. tostring(err))
            end
        end
    else
        local ok, err = pcall(self.onDraw_, nvg, l.x, l.y, l.w, l.h, 0, 0)
        if not ok then
            self._drawErrs = (self._drawErrs or 0) + 1
            if self._drawErrs <= 3 then
                print("[Canvas] onDraw error: " .. tostring(err))
            end
        end
    end
end

function Canvas:Forward_(fn, event)
    if not fn then return end
    local l = self:GetAbsoluteLayout()
    fn(event.x - l.x, event.y - l.y, l.w, l.h)
end

M.Canvas = Canvas

-- ---------------------------------------------------------------------------
-- 统一按钮（不换行 + >= 44px 点击高度）
-- ---------------------------------------------------------------------------
function M.Btn(props)
    local variant = props.variant or "primary"
    local bg = { 34, 26, 21, 240 }
    local bgH = { 46, 36, 29, 250 }
    local bgP = { 26, 20, 16, 250 }
    local bc = C.line2
    local tc = C.text
    if variant == "primary" then
        bg = { 163, 38, 46, 245 }
        bgH = { 186, 48, 56, 255 }
        bgP = { 132, 30, 36, 255 }
        bc = { 216, 174, 114, 170 }
        tc = C.paper
    elseif variant == "gold" then
        bg = { 168, 128, 66, 245 }
        bgH = { 194, 152, 82, 255 }
        bgP = { 138, 102, 52, 255 }
        bc = { 235, 205, 148, 180 }
        tc = { 26, 18, 12, 255 }
    elseif variant == "danger" then
        bg = { 156, 36, 32, 245 }
        bgH = { 184, 44, 40, 255 }
        bgP = { 122, 26, 22, 255 }
        bc = { 238, 140, 130, 190 }
        tc = C.paper
    end
    local userClick = props.onClick
    return UI.Button {
        id = props.id,
        text = props.text or "",
        width = props.width,
        height = props.height or 44,
        minWidth = props.minWidth,
        flexGrow = props.flexGrow,
        flexBasis = props.flexBasis,
        flexShrink = props.flexShrink,
        paddingHorizontal = props.paddingHorizontal or 12,
        fontSize = props.fontSize or 14,
        fontFamily = Theme.Family(props.text or "", "serif"),
        fontWeight = "bold",
        whiteSpace = "nowrap",
        borderRadius = props.borderRadius or 10,
        borderWidth = 1,
        borderColor = props.borderColor or bc,
        backgroundColor = props.backgroundColor or bg,
        hoverBackgroundColor = bgH,
        pressedBackgroundColor = bgP,
        disabledBackgroundColor = { 42, 34, 28, 215 },
        disabledTextColor = { 132, 120, 104, 225 },
        textColor = props.textColor or tc,
        disabled = props.disabled,
        visible = props.visible,
        onClick = function(self, ev)
            Audio.Play("click")
            if userClick then userClick(self, ev) end
        end,
    }
end

-- ---------------------------------------------------------------------------
-- 胶囊安全区顶栏（右侧预留 108px 避让 TapTap 菜单胶囊）
-- ---------------------------------------------------------------------------
---@type table[]
local moneyLabels = {}
---@type table[]
local redDots = {}

function M.RefreshChrome()
    local mStr = string.format("%d 金", math.floor(Store.state.money or 0))
    for _, lbl in ipairs(moneyLabels) do
        lbl:SetText(mStr)
    end
    local unread = UpdateNotes.HasUnread(Store.prefs)
    for _, dot in ipairs(redDots) do
        dot:SetVisible(unread)
    end
end

function M.RegisterRedDot(w)
    redDots[#redDots + 1] = w
end

function M.Topbar(opts)
    opts = opts or {}
    local leftBtn = nil
    if opts.backText then
        leftBtn = M.Btn {
            text = opts.backText,
            variant = "secondary",
            height = 36,
            paddingHorizontal = 10,
            fontSize = 13,
            onClick = opts.onBack,
        }
    else
        leftBtn = UI.Label {
            id = opts.titleId,
            text = opts.titleText or (Store.ShopName() .. "珠宝"),
            fontSize = 16,
            fontFamily = Theme.Family(opts.titleText or "", "serif"),
            fontWeight = "bold",
            fontColor = C.gold,
            whiteSpace = "nowrap",
        }
    end

    local moneyLbl = UI.Label {
        text = string.format("%d 金", math.floor(Store.state.money or 0)),
        fontSize = 13,
        fontFamily = "sans",
        fontWeight = "bold",
        fontColor = C.gold,
        whiteSpace = "nowrap",
    }
    moneyLabels[#moneyLabels + 1] = moneyLbl

    local gearDot = UI.Panel {
        width = 8,
        height = 8,
        borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute",
        right = -2,
        top = -2,
        visible = UpdateNotes.HasUnread(Store.prefs),
        pointerEvents = "none",
    }
    redDots[#redDots + 1] = gearDot

    local gearBtn = UI.Panel {
        width = 36,
        height = 36,
        borderRadius = 10,
        backgroundColor = { 30, 23, 19, 225 },
        borderWidth = 1,
        borderColor = C.line2,
        justifyContent = "center",
        alignItems = "center",
        overflow = "visible",
        pointerEvents = "auto",
        onClick = function()
            Audio.Play("click")
            if M.OnOpenSettings then M.OnOpenSettings() end
        end,
        children = {
            UI.Label {
                text = "设置",
                fontSize = 12,
                fontFamily = "serif",
                fontWeight = "bold",
                fontColor = C.text,
                whiteSpace = "nowrap",
                pointerEvents = "none",
            },
            gearDot,
        },
    }

    return UI.SafeAreaView {
        edges = "top",
        nativeMenuInset = false,
        width = "100%",
        paddingTop = 8,
        paddingLeft = 12,
        paddingRight = 108,
        pointerEvents = "box-none",
        children = {
            UI.Panel {
                width = "100%",
                height = 40,
                flexDirection = "row",
                alignItems = "center",
                justifyContent = "space-between",
                overflow = "visible",
                pointerEvents = "box-none",
                children = {
                    leftBtn,
                    UI.Panel {
                        flexDirection = "row",
                        alignItems = "center",
                        gap = 8,
                        overflow = "visible",
                        pointerEvents = "box-none",
                        children = {
                            UI.Panel {
                                height = 34,
                                paddingHorizontal = 10,
                                borderRadius = 10,
                                backgroundColor = { 26, 20, 16, 225 },
                                borderWidth = 1,
                                borderColor = C.line2,
                                justifyContent = "center",
                                alignItems = "center",
                                children = { moneyLbl },
                            },
                            gearBtn,
                        },
                    },
                },
            },
        },
    }
end

-- ---------------------------------------------------------------------------
-- Toast 全局提示
-- ---------------------------------------------------------------------------
local toastState = { text = "", warn = false, timer = 0 }

function M.ShowToast(text, warn)
    toastState.text = text or ""
    toastState.warn = warn and true or false
    toastState.timer = 2.2
end

function M.UpdateToast(dt)
    if toastState.timer > 0 then
        toastState.timer = math.max(0, toastState.timer - dt)
    end
end

function M.DrawToast(vg, w, _)
    if toastState.timer <= 0 or toastState.text == "" then return end
    local alpha = math.min(1, toastState.timer * 3)
    local tw = math.min(w - 40, math.max(120, Draw.MeasureWidth(vg, toastState.text, 13.5, "serif", "bold") + 28))
    local tx = (w - tw) * 0.5
    local ty = 98
    Draw.RoundRect(
        vg,
        tx, ty, tw, 34, 17,
        toastState.warn and nvgRGBA(88, 28, 26, math.floor(235 * alpha)) or nvgRGBA(28, 22, 18, math.floor(232 * alpha)),
        toastState.warn and nvgRGBA(230, 120, 110, math.floor(210 * alpha)) or nvgRGBA(201, 166, 107, math.floor(160 * alpha)),
        1
    )
    Draw.TextFit(vg, w * 0.5, ty + 17, toastState.text, tw - 18, 13, toastState.warn and C.warn or C.paper, "c", "m", "serif", "bold", 0.5, math.floor(255 * alpha))
end

-- ---------------------------------------------------------------------------
-- 射线辅助：画布局部坐标 -> Camera:GetScreenRay 归一化 UV (0..1)
-- ---------------------------------------------------------------------------
function M.ScreenToRay(lx, ly, lw, lh)
    if not Gfx.camera or lw <= 0 or lh <= 0 then return nil end
    local vx, vy, vw, vh = Gfx.ViewNorm()
    local u = vx + (lx / lw) * vw
    local v = vy + (ly / lh) * vh
    return Gfx.camera:GetScreenRay(u, v)
end

function M.WorldToCanvas(worldPos, lw, lh)
    if not Gfx.camera or not worldPos then return nil end
    local pt = Gfx.camera:WorldToScreenPoint(worldPos)
    local vx, vy, vw, vh = Gfx.ViewNorm()
    return ((pt.x - vx) / vw) * lw, ((pt.y - vy) / vh) * lh
end

return M
