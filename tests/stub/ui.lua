-- urhox-libs/UI 替身：控件树 + 简化布局 + 严格属性检查 + 测试辅助（点击 / 指针 / 渲染遍历）。
-- 同时把《UI 规范》里能机器检查的条款写成断言：按钮 ≤4 字、按钮字号 ≥16、按钮高 ≥44、文字字号 ≥12、
-- 回调里不许重建界面（SetRoot 只能一次；构建后再 new 控件会被记录）。

local E = require("stub/engine")
local UI = {}

local fonts = {}
local rootW, rootH = 390, 844
UI._built = false
UI._createdAfterBuild = 0
UI._root = nil
UI._modals = {}
UI._toasts = {}
UI._unknownProps = {}
UI._warn = {}
local function warn(msg) UI._warn[msg] = true end

local function fail(msg) error(msg, 3) end

local ALLOWED = {}
for _, k in ipairs({
    "id", "text", "variant", "fontSize", "fontFamily", "fontWeight", "textColor", "fontColor", "backgroundColor",
    "hoverBackgroundColor", "pressedBackgroundColor", "borderColor", "borderWidth", "borderRadius", "height", "minHeight",
    "maxHeight", "width", "minWidth", "maxWidth", "flexGrow", "flexShrink", "flexBasis", "position", "left", "right", "top", "bottom",
    "disabled", "visible", "onClick", "textAlign", "verticalAlign", "whiteSpace", "lineHeight", "letterSpacing",
    "pointerEvents", "children", "flexDirection", "alignItems", "justifyContent", "alignSelf", "gap", "padding", "paddingLeft",
    "paddingRight", "paddingTop", "paddingBottom", "margin", "marginLeft", "marginRight", "marginTop", "marginBottom",
    "onPointerDown", "onPointerMove", "onPointerUp", "onPointerEnter", "onPointerLeave", "value", "placeholder", "maxLength",
    "title", "size", "closeOnOverlay", "showCloseButton", "opacity", "overflow", "flexWrap", "onChange", "onSubmit",
    -- 自定义控件透传
    "rowGap", "columnGap", "flex", "marginHorizontal", "marginVertical", "paddingHorizontal", "paddingVertical",
    "shadowColor", "shadowBlur", "shadowOffsetX", "shadowOffsetY", "password",
    "contentPadding", "contentGap", "footerPadding", "titleTextColor", "titleFontWeight", "titleFontSize",
    "headerHeight", "headerBorderWidth", "headerStripeColor", "headerStripeHeight",
    "closeIconColor", "closeButtonBgColor", "closeButtonHoverBgColor", "closeButtonBorderRadius",
    "onClose", "onOpen", "onDraw", "onDown", "onMove", "onUp", "colors",
    "preset", "glazeId", "collected", "preview", "traitId",
}) do ALLOWED[k] = true end

local COLOR_KEYS = { textColor = 1, fontColor = 1, backgroundColor = 1, hoverBackgroundColor = 1, pressedBackgroundColor = 1, borderColor = 1 }
local EASINGS = {}
for _, e in ipairs({ "linear", "easeIn", "easeOut", "easeInOut", "easeInCubic", "easeOutCubic", "easeInOutCubic", "easeInExpo", "easeOutExpo", "easeInBack", "easeOutBack", "easeInOutBack", "spring" }) do EASINGS[e] = true end

local function checkColor(k, c)
    if type(c) ~= "table" or #c < 3 then fail(k .. ": color must be {r,g,b[,a]} table") end
    for i = 1, #c do
        local v = c[i]
        if type(v) ~= "number" or v < 0 or v > 255 then fail(k .. ": color component out of 0..255") end
    end
end

local function ulen(s) return utf8.len(s) or #s end

local function checkFont(p)
    if p.fontFamily then
        local f = fonts[p.fontFamily]
        if not f then fail("unknown fontFamily '" .. tostring(p.fontFamily) .. "'") end
        local w = p.fontWeight or "normal"
        if not f[w] then fail("font family '" .. p.fontFamily .. "' has no weight '" .. w .. "'") end
    end
end

local function checkProps(kind, p)
    for k, v in pairs(p) do
        if not ALLOWED[k] then UI._unknownProps[k] = true end
        if COLOR_KEYS[k] then checkColor(kind .. "." .. k, v) end
        if (k == "width" or k == "height" or k == "left" or k == "right" or k == "top" or k == "bottom") and type(v) ~= "number" then
            if type(v) ~= "string" or not v:match("^%d+%%$") then fail(kind .. "." .. k .. " must be number or 'N%'") end
        end
    end
    if p.flexDirection and p.flexDirection ~= "row" and p.flexDirection ~= "column" then fail("bad flexDirection") end
    if p.position and p.position ~= "absolute" and p.position ~= "relative" then fail("bad position " .. tostring(p.position)) end
    if p.pointerEvents and not ({ auto = 1, none = 1, ["box-none"] = 1, ["box-only"] = 1 })[p.pointerEvents] then fail("bad pointerEvents") end
    checkFont(p)
end

-- ---------------------------------------------------------------------------
-- Widget
-- ---------------------------------------------------------------------------
local Widget = {}
Widget.__index = Widget
Widget.__name = "Widget"

local function construct(cls, props)
    local o = setmetatable({}, cls)
    if UI._built then UI._createdAfterBuild = UI._createdAfterBuild + 1 end
    o:Init(props or {})
    return o
end

function Widget:Extend(name)
    local cls = setmetatable({}, { __index = self, __call = construct })
    cls.__index = cls
    cls.__name = name
    return cls
end
setmetatable(Widget, { __call = construct })
function Widget.new(cls, props) return construct(cls, props) end

function Widget:Init(props)
    checkProps(self.__name or "Widget", props)
    self.props = props
    self.visible = props.visible ~= false
    self.disabled = props.disabled and true or false
    self.children = {}
    self.style = {}
    for _, c in ipairs(props.children or {}) do
        if type(c) ~= "table" or not c.Init then fail("child is not a widget") end
        c.parent = self
        self.children[#self.children + 1] = c
    end
end

function Widget:SetVisible(v) if type(v) ~= "boolean" then fail("SetVisible expects boolean, got " .. tostring(v)) end self.visible = v end
function Widget:IsVisible() return self.visible end
function Widget:SetDisabled(v) if type(v) ~= "boolean" then fail("SetDisabled expects boolean, got " .. tostring(v)) end self.disabled = v end
function Widget:SetStyle(t)
    for k, v in pairs(t) do
        if not ALLOWED[k] then UI._unknownProps[k] = true end
        if COLOR_KEYS[k] then checkColor("SetStyle." .. k, v) end
        self.style[k] = v
    end
end
function Widget:Animate(o)
    if type(o) ~= "table" or type(o.keyframes) ~= "table" then fail("Animate: keyframes required") end
    if type(o.duration) ~= "number" or o.duration <= 0 then fail("Animate: duration > 0 required") end
    if o.easing and not EASINGS[o.easing] then fail("Animate: unknown easing " .. tostring(o.easing)) end
    for k, kf in pairs(o.keyframes) do
        if type(k) ~= "number" or k < 0 or k > 1 then fail("Animate: keyframe key must be 0..1") end
        for p in pairs(kf) do
            if not ({ opacity = 1, scale = 1, translateX = 1, translateY = 1, rotate = 1, scaleX = 1, scaleY = 1 })[p] then fail("Animate: unknown prop " .. p) end
        end
    end
    self.anim = o
end
function Widget:StopAnimation() self.anim = nil end

--- 简化布局：绝对定位按 left/top/right/bottom/width/height；流式子项按方向依次排开
local function dim(v, total, default)
    if type(v) == "number" then return v end
    if type(v) == "string" then return total * tonumber(v:match("^(%d+)%%$")) / 100 end
    return default
end
function Widget:GetAbsoluteLayout()
    local p = self.props
    local par = self.parent
    if not par then return { x = 0, y = 0, w = rootW, h = rootH } end
    local pl = par:GetAbsoluteLayout()
    if p.position == "absolute" then
        local w = dim(p.width, pl.w, nil)
        local h = dim(p.height, pl.h, nil)
        local x, y
        if p.left and p.right and not w then w = pl.w - p.left - p.right end
        if p.top and p.bottom and not h then h = pl.h - p.top - p.bottom end
        w = w or 120; h = h or 60
        x = p.left and (pl.x + p.left) or (p.right and (pl.x + pl.w - p.right - w) or pl.x)
        y = p.top and (pl.y + p.top) or (p.bottom and (pl.y + pl.h - p.bottom - h) or pl.y)
        return { x = x, y = y, w = w, h = h }
    end
    -- 流式：按兄弟顺序累加
    local dir = par.props.flexDirection or "column"
    local gap = par.props.gap or 0
    local off = 0
    for _, c in ipairs(par.children) do
        if c == self then break end
        if c.props.position ~= "absolute" then
            local cw = dim(c.props.width, pl.w, 80)
            local ch = dim(c.props.height, pl.h, 40)
            off = off + (dir == "row" and cw or ch) + gap
        end
    end
    local w = dim(p.width, pl.w, dir == "row" and 80 or pl.w)
    local h = dim(p.height, pl.h, 40)
    if dir == "row" then return { x = pl.x + off, y = pl.y, w = w, h = h } end
    return { x = pl.x, y = pl.y + off, w = w, h = h }
end

function Widget:Render(nvg) if self.RenderFullBackground then self:RenderFullBackground(nvg) end end
function Widget:GetAbsoluteRect() local l = self:GetAbsoluteLayout(); return l.x, l.y, l.w, l.h end
function Widget:GetRect() local l = self:GetAbsoluteLayout(); return l.x, l.y, l.w, l.h end
function Widget:GetChildren() return self.children end
function Widget:AddChild(c) c.parent = self; self.children[#self.children + 1] = c end
function Widget:RemoveChild(c) for i, x in ipairs(self.children) do if x == c then table.remove(self.children, i); break end end end
function Widget:ClearChildren() self.children = {} end
function Widget:RemoveAllChildren() self.children = {} end
function Widget:IsDisabled() return self.disabled end
function Widget:SetProp(k, v) self.props[k] = v end

-- ---------------------------------------------------------------------------
-- 内置控件
-- ---------------------------------------------------------------------------
UI.Widget = Widget
UI.Panel = Widget:Extend("Panel")

UI.Label = Widget:Extend("Label")
function UI.Label:Init(props)
    Widget.Init(self, props)
    if props.fontSize and props.fontSize < 12 then warn("Label fontSize < 12: " .. tostring(props.text)) end
    if props.text ~= nil and type(props.text) ~= "string" then fail("Label text must be string") end
    self.text = props.text or ""
end
function UI.Label:SetText(s) if type(s) ~= "string" then fail("Label:SetText expects string, got " .. tostring(s)) end self.text = s end
function UI.Label:SetFontColor(c) checkColor("SetFontColor", c) end

UI.Button = Widget:Extend("Button")
local function checkBtnText(s)
    if type(s) ~= "string" then fail("Button text must be string") end
    if ulen(s) > 4 then warn("Button text longer than 4 chars: '" .. s .. "'") end
end
function UI.Button:Init(props)
    Widget.Init(self, props)
    checkBtnText(props.text)
    if (props.fontSize or 16) < 16 then warn("Button fontSize < 16: " .. props.text) end
    if props.fontWeight ~= "bold" then warn("Button text must be bold: " .. props.text) end
    if (props.height or 44) < 44 and (props.minHeight or 0) < 44 then warn("Button height < 44: " .. props.text) end
    if props.height and props.height < 44 then warn("Button height < 44: " .. props.text) end
    self.text = props.text
end
function UI.Button:SetText(s) checkBtnText(s); self.text = s end

UI.TextField = Widget:Extend("TextField")
function UI.TextField:Init(props) Widget.Init(self, props); self.value = props.value or "" end
function UI.TextField:GetValue() return self.value end
function UI.TextField:SetValue(v) if type(v) ~= "string" then fail("TextField:SetValue expects string") end self.value = v end

UI.Modal = Widget:Extend("Modal")
function UI.Modal:Init(props)
    Widget.Init(self, props)
    self.title = props.title or ""
    self.isOpen = false
    self.content = {}
    self.footer = nil
    UI._modals[#UI._modals + 1] = self
end
function UI.Modal:AddContent(w) if type(w) ~= "table" or not w.Init then fail("AddContent expects widget") end w.parent = nil; w.modal = self; self.content[#self.content + 1] = w end
function UI.Modal:SetFooter(w) if type(w) ~= "table" or not w.Init then fail("SetFooter expects widget") end w.modal = self; self.footer = w end
function UI.Modal:SetTitle(s) if type(s) ~= "string" then fail("Modal:SetTitle expects string") end self.title = s end
function UI.Modal:Open() self.isOpen = true end
function UI.Modal:Close() self.isOpen = false end
function UI.Modal:IsOpen() return self.isOpen end

UI.Toast = { Show = function(msg, opts) if type(msg) ~= "string" then fail("Toast.Show expects string") end UI._toasts[#UI._toasts + 1] = msg end }
UI.Scale = { DEFAULT = "default" }

UI.Theme = {
    FontFace = function(family, weight)
        local f = fonts[family]
        if not f then fail("Theme.FontFace: unknown family " .. tostring(family)) end
        local file = f[weight or "normal"]
        if not file then fail("Theme.FontFace: family " .. family .. " has no weight " .. tostring(weight)) end
        return family .. "-" .. (weight or "normal")
    end,
    FontSize = function(n) if type(n) ~= "number" or n <= 0 then fail("Theme.FontSize bad size") end return n end,
}

function UI.Init(opts)
    if type(opts) ~= "table" or not opts.scale then fail("UI.Init: scale required") end
    for _, f in ipairs(opts.fonts or {}) do
        if type(f.family) ~= "string" or type(f.weights) ~= "table" or not f.weights.normal then fail("UI.Init: bad font entry") end
        fonts[f.family] = f.weights
    end
    if not fonts.sans then fonts.sans = { normal = "Fonts/MiSans-Regular.ttf", bold = "Fonts/MiSans-Bold.ttf" } end
    UI._fonts = fonts
end

function UI.SetRoot(root)
    if UI._root then fail("UI.SetRoot called more than once (rebuild in callback?)") end
    UI._root = root
    UI._built = true
end
function UI.GetRoot() return UI._root end
function UI.Shutdown() end
function UI.Layout() end
function UI.GetWidth() return rootW end
function UI.GetHeight() return rootH end
function UI.FindById(id)
    local found
    local function look(w) if found then return end if w.props.id == id then found = w end for _, c in ipairs(w.children or {}) do look(c) end end
    if UI._root then look(UI._root) end
    return found
end
UI.ScrollView = Widget:Extend("ScrollView")
UI.SafeAreaView = Widget:Extend("SafeAreaView")
UI.Toggle = Widget:Extend("Toggle")
function UI.IsPointerOverUI() return false end

-- ---------------------------------------------------------------------------
-- 测试辅助
-- ---------------------------------------------------------------------------
local T = {}
UI._test = T

function T.shown(w)
    if w.modal then return w.modal.isOpen and w.visible end
    local c = w
    while c do
        if not c.visible then return false end
        if c.modal then return c.modal.isOpen end
        c = c.parent
    end
    return true
end

local function walk(w, fn)
    fn(w)
    for _, c in ipairs(w.children or {}) do walk(c, fn) end
end
T.walk = walk

--- 渲染一帧：所有可见控件的 Render（含打开的弹窗）
function T.render()
    local vg = E.vg
    local function r(w)
        if not w.visible then return end
        w:Render(vg)
        if E.saveDepth() ~= 0 then UI._warn["nvgSave/nvgRestore unbalanced after " .. tostring(w.__name)] = true; E.resetDepth() end
        for _, c in ipairs(w.children) do r(c) end
    end
    r(UI._root)
    for _, m in ipairs(UI._modals) do
        if m.isOpen then
            for _, c in ipairs(m.content) do r(c) end
            if m.footer then r(m.footer) end
        end
    end
end

--- 按文字找当前可见的按钮
function T.button(text)
    local found = nil
    local function look(w)
        if found then return end
        if (w.__name == "Button" or w.__name == "BaoSkinButton") and w.text == text and T.shown(w) then found = w end
        for _, c in ipairs(w.children or {}) do look(c) end
    end
    look(UI._root)
    for _, m in ipairs(UI._modals) do
        if m.isOpen then
            for _, c in ipairs(m.content) do look(c) end
            if m.footer then look(m.footer) end
        end
    end
    return found
end

function T.click(text)
    local b = T.button(text)
    if not b then error("no visible button '" .. text .. "'", 2) end
    if b.disabled then error("button '" .. text .. "' is disabled", 2) end
    b.props.onClick(b, { x = 0, y = 0 })
    return b
end

--- 找到当前可见页面的全屏画布（最上层可见的 CiqiCanvas，pointerEvents ~= none）
function T.canvas()
    local best = nil
    local function look(w)
        if not w.visible then return end
        if (w.__name == "CiqiCanvas" or w.__name == "BaoCanvas") and w.props.pointerEvents ~= "none" and w.props.width == "100%" then best = w end
        for _, c in ipairs(w.children) do look(c) end
    end
    look(UI._root)
    return best
end

local lastX, lastY = 0, 0
local function ev(cv, x, y)
    x, y = x or lastX, y or lastY
    lastX, lastY = x, y
    local l = cv:GetAbsoluteLayout()
    if cv.__name == "BaoCanvas" then
        -- 宝匠 Kit.Canvas 自己减去布局原点：事件坐标给屏幕绝对值
        return { x = x, y = y, pointerId = 1, pointerType = "touch", isPrimary = true }
    end
    return { x = x - l.x, y = y - l.y, pointerId = 1, pointerType = "touch", isPrimary = true }
end
function T.down(x, y, cv) cv = cv or T.canvas(); cv.props.onPointerDown(ev(cv, x, y), cv) end
function T.move(x, y, cv) cv = cv or T.canvas(); cv.props.onPointerMove(ev(cv, x, y), cv) end
function T.up(x, y, cv) cv = cv or T.canvas(); cv.props.onPointerUp(ev(cv, x, y), cv) end

--- 点一个小画布控件（例如烧窑的投柴 / 风门）
function T.tapWidget(pred)
    local target = nil
    walk(UI._root, function(w) if not target and (w.__name == "CiqiCanvas" or w.__name == "BaoCanvas") and T.shown(w) and pred(w) then target = w end end)
    if not target then error("tapWidget: not found", 2) end
    local l = target:GetAbsoluteLayout()
    T.down(l.x + l.w / 2, l.y + l.h / 2, target)
    T.up(l.x + l.w / 2, l.y + l.h / 2, target)
end

function T.openModals()
    local n = {}
    for _, m in ipairs(UI._modals) do if m.isOpen then n[#n + 1] = m end end
    return n
end

T.W, T.H = rootW, rootH
--- 模拟换屏幕尺寸（基准像素）
function T.setRoot(w, h) rootW, rootH = w, h; T.W, T.H = w, h end

return UI
