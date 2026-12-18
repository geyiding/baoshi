-- UI 控件工厂：Canvas 画布、统一按钮、防胶囊遮挡顶栏、Toast 与 3D 射线换算
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Audio = require("Core/Audio")
local Config = require("Config")
local CanvasMetrics = require("Gui/Canvas")
local Gfx = require("Core/Gfx")
local Store = require("Core/Store")
local UpdateNotes = require("Core/UpdateNotes")

local M = {}
local C = Theme.C
M.FmtMoney = Config.FmtMoney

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
-- 方案二（翡翠玉润 · 东方新中式镶金风）统一贴图控件与皮肤面板
-- ---------------------------------------------------------------------------
local SKIN_SPECS = {
    jade      = { path = "Textures/UI/btn_jade.png",       dstX = 12, dstY = 12, srcX = 28, srcY = 26 },
    gold      = { path = "Textures/UI/btn_gold.png",       dstX = 12, dstY = 12, srcX = 28, srcY = 26 },
    ink       = { path = "Textures/UI/btn_ink.png",        dstX = 12, dstY = 12, srcX = 28, srcY = 26 },
    inkActive = { path = "Textures/UI/btn_ink_active.png", dstX = 15, dstY = 13, srcX = 40, srcY = 36 },
    cinnabar  = { path = "Textures/UI/btn_cinnabar.png",   dstX = 12, dstY = 12, srcX = 28, srcY = 26 },
    modal     = { path = "Textures/UI/panel_jade_modal.png", dstX = 22, dstY = 22, srcX = 46, srcY = 46 },
    dock      = { path = "Textures/UI/panel_jade_modal.png", dstX = 18, dstY = 16, srcX = 46, srcY = 46 },
    card      = { path = "Textures/UI/card_jade_item.png", dstX = 12, dstY = 12, srcX = 24, srcY = 24 },
    paper     = { path = "Textures/UI/card_paper_ivory.png", dstX = 12, dstY = 12, srcX = 24, srcY = 24 },
    coin      = { path = "Textures/UI/pill_coin.png", dstL = 34, dstR = 14, dstT = 8, dstB = 8, srcL = 108, srcR = 46, srcT = 22, srcB = 22 },
}

local SkinPanelCls = UI.Panel:Extend("BaoSkinPanel")
function SkinPanelCls:Init(props)
    props = props or {}
    self._skin = props.skin or "card"
    self._skinAlpha = props.skinAlpha or 1.0
    props.skin = nil
    props.skinAlpha = nil
    UI.Panel.Init(self, props)
end

function SkinPanelCls:RenderFullBackground(nvg, _)
    local x, y, w, h = self:GetAbsoluteRect()
    if w <= 0 or h <= 0 then return end
    local spec = SKIN_SPECS[self._skin] or SKIN_SPECS.card
    Draw.NineSlice(nvg, spec.path, x, y, w, h, spec, self._skinAlpha or 1.0)
end

function M.SkinPanel(props)
    return SkinPanelCls:new(props)
end

local SkinBtnCls = UI.Button:Extend("BaoSkinButton")
function SkinBtnCls:Init(props)
    props = props or {}
    self._skinVariant = props.variant or "primary"
    self._skinKey = props._skinKey or "cinnabar"
    self._alphaMul = props._alphaMul or 1.0
    props._skinKey = nil
    props._alphaMul = nil
    UI.Button.Init(self, props)
end

function SkinBtnCls:SetVisualState(skinKey, textColor, alphaMul)
    self._skinKey = skinKey or self._skinKey or "ink"
    self._alphaMul = alphaMul or 1.0
    if textColor then
        self.props.textColor = textColor
    end
end

function SkinBtnCls:SetActive(active, activeSkin, dimmed)
    if active then
        local sk = activeSkin or "gold"
        local tc = (sk == "gold") and { 24, 28, 24, 255 }
            or ((sk == "jade") and { 246, 252, 244, 255 })
            or C.paper
        self:SetVisualState(sk, tc, 1.0)
    else
        local tc = dimmed and { 154, 148, 138, 196 } or { 228, 222, 208, 255 }
        self:SetVisualState("ink", tc, dimmed and 0.56 or 1.0)
    end
end

function SkinBtnCls:RenderFullBackground(nvg, _)
    local x, y, w, h = self:GetAbsoluteRect()
    if w <= 0 or h <= 0 then return end
    local p = self.props
    local spec = SKIN_SPECS[self._skinKey] or SKIN_SPECS.ink
    local bc = p.borderColor
    if self._skinKey == "ink" and self._skinVariant == "secondary" and type(bc) == "table" and (bc[1] or 0) > 215 and (bc[2] or 0) > 185 and (bc[4] or 255) >= 220 then
        spec = SKIN_SPECS.inkActive
    end
    local baseA = p.disabled and 0.45 or ((self.state and self.state.pressed) and 0.86 or 1.0)
    Draw.NineSlice(nvg, spec.path, x, y, w, h, spec, baseA * (self._alphaMul or 1.0))
end

function M.Btn(props)
    local variant = props.variant or "primary"
    local skinKey = "ink"
    local tc = { 238, 232, 218, 255 }
    if variant == "primary" or variant == "danger" then
        skinKey = "cinnabar"
        tc = C.paper
    elseif variant == "gold" then
        skinKey = "gold"
        tc = { 24, 28, 24, 255 }
    elseif variant == "jade" then
        skinKey = "jade"
        tc = { 246, 252, 244, 255 }
    end
    local userClick = props.onClick
    return SkinBtnCls:new {
        id = props.id,
        variant = variant,
        _skinKey = skinKey,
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
        fontWeight = props.fontWeight or "normal",
        whiteSpace = "nowrap",
        pressedScale = props.pressedScale or 0.97,
        borderWidth = 0,
        borderColor = props.borderColor or C.line2,
        disabledTextColor = props.disabledTextColor or { 132, 134, 128, 220 },
        textColor = props.textColor or tc,
        disabled = props.disabled,
        visible = props.visible,
        onClick = function(self, ev)
            Audio.Play("click")
            if userClick then userClick(self, ev) end
        end,
        onPointerDown = props.onPointerDown,
        onPointerUp = props.onPointerUp,
    }
end

-- ---------------------------------------------------------------------------
-- 胶囊安全区顶栏（右侧预留 108px 避让 TapTap 菜单胶囊）
-- ---------------------------------------------------------------------------
---@type table[]
local moneyLabels = {}
---@type table[]
local shopNameLabels = {}
---@type table[]
local redDots = {}
---@type table[]
local gearDots = {}
---@type table[]
local achDots = {}

M.HasUnseenAchievements = nil

function M.RefreshChrome()
    local mStr = M.FmtMoney(Store.state.money or 0, true)
    for _, lbl in ipairs(moneyLabels) do
        lbl:SetText(mStr)
    end
    local sStr = Store.ShopName()
    for _, lbl in ipairs(shopNameLabels) do
        lbl:SetText(sStr)
    end
    local unread = UpdateNotes.HasUnread(Store.prefs)
    local achUnseen = (M.HasUnseenAchievements and M.HasUnseenAchievements()) == true
    for _, dot in ipairs(redDots) do
        dot:SetVisible(unread)
    end
    for _, dot in ipairs(gearDots) do
        dot:SetVisible(unread or achUnseen)
    end
    for _, dot in ipairs(achDots) do
        dot:SetVisible(achUnseen)
    end
end

function M.RegisterRedDot(w)
    redDots[#redDots + 1] = w
end

function M.RegisterAchRedDot(w)
    achDots[#achDots + 1] = w
end

function M.Topbar(opts)
    opts = opts or {}
    local leftBtn = nil
    local titleLbl = nil
    if opts.backText then
        leftBtn = M.Btn {
            text = opts.backText,
            variant = "secondary",
            height = 36,
            paddingHorizontal = 10,
            fontSize = 13,
            onClick = opts.onBack,
        }
    elseif opts.onTitleClick then
        local initName = opts.titleText or Store.ShopName()
        titleLbl = UI.Label {
            id = opts.titleId,
            text = initName,
            fontSize = 13.5,
            fontFamily = Theme.Family(initName, "serif"),
            fontWeight = "bold",
            fontColor = C.gold,
            whiteSpace = "nowrap",
            pointerEvents = "none",
        }
        shopNameLabels[#shopNameLabels + 1] = titleLbl
        local editIcon = M.Canvas {
            position = "relative",
            width = 13,
            height = 13,
            flexShrink = 0,
            pointerEvents = "none",
            onDraw = function(vg, _, _, cw, ch)
                nvgSave(vg)
                nvgTranslate(vg, cw * 0.5, ch * 0.5)
                nvgRotate(vg, -0.785398)
                -- 精致金色笔身与笔尖（纯矢量防字体缺字）
                nvgBeginPath(vg)
                nvgRect(vg, -4.2, -1.6, 6.8, 3.2)
                nvgFillColor(vg, Theme.Nvg(C.gold, 230))
                nvgFill(vg)
                nvgBeginPath(vg)
                nvgMoveTo(vg, 2.8, -1.6)
                nvgLineTo(vg, 5.4, 0)
                nvgLineTo(vg, 2.8, 1.6)
                nvgClosePath(vg)
                nvgFillColor(vg, Theme.Nvg(C.paper, 240))
                nvgFill(vg)
                nvgRestore(vg)
                -- 底线
                nvgBeginPath(vg)
                nvgMoveTo(vg, 2.0, ch - 1.5)
                nvgLineTo(vg, cw - 1.5, ch - 1.5)
                nvgStrokeColor(vg, Theme.Nvg(C.gold, 175))
                nvgStrokeWidth(vg, 1.1)
                nvgStroke(vg)
            end,
        }
        leftBtn = M.SkinPanel {
            skin = "ink",
            height = 36,
            paddingLeft = 10,
            paddingRight = 8,
            flexDirection = "row",
            alignItems = "center",
            gap = 5,
            pointerEvents = "auto",
            onClick = function()
                Audio.Play("click", 0.65)
                opts.onTitleClick()
            end,
            children = { titleLbl, editIcon },
        }
    else
        local initName = opts.titleText or Store.ShopName()
        titleLbl = UI.Label {
            id = opts.titleId,
            text = initName,
            fontSize = 15,
            fontFamily = Theme.Family(initName, "serif"),
            fontWeight = "bold",
            fontColor = C.gold,
            whiteSpace = "nowrap",
        }
        shopNameLabels[#shopNameLabels + 1] = titleLbl
        leftBtn = titleLbl
    end

    local moneyLbl = UI.Label {
        text = M.FmtMoney(Store.state.money or 0, true),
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
        visible = UpdateNotes.HasUnread(Store.prefs) or ((M.HasUnseenAchievements and M.HasUnseenAchievements()) == true),
        pointerEvents = "none",
    }
    gearDots[#gearDots + 1] = gearDot

    local gearBtn = UI.Panel {
        position = "relative",
        overflow = "visible",
        children = {
            M.Btn {
                text = "设置",
                variant = "secondary",
                width = 48,
                height = 34,
                paddingHorizontal = 4,
                fontSize = 12,
                onClick = function()
                    if M.OnOpenSettings then M.OnOpenSettings() end
                end,
            },
            gearDot,
        },
    }

    local rightItems = {
        M.SkinPanel {
            skin = "coin",
            height = 34,
            paddingLeft = 34,
            paddingRight = 12,
            justifyContent = "center",
            alignItems = "center",
            children = { moneyLbl },
        },
    }
    if not opts.hideSettings then
        rightItems[#rightItems + 1] = gearBtn
    end

    local bar = UI.SafeAreaView {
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
                        children = rightItems,
                    },
                },
            },
        },
    }
    bar.backBtn = leftBtn
    bar.titleLbl = titleLbl
    return bar
end

-- ---------------------------------------------------------------------------
-- Toast 全局提示
-- ---------------------------------------------------------------------------
local toastState = { text = "", warn = false, timer = 0, topY = 126 }

function M.SetToastY(y)
    toastState.topY = y or 126
end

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
    local ty = toastState.topY or 126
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
