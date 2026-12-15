-- 纯 Lua 引擎桩：在没有 UrhoX 运行时的环境里跑游戏逻辑与绘制代码（冒烟测试用）。
-- 严格模式：未知方法 / 未知属性 / nil / NaN / 越界参数一律报错，已 Remove 的节点再访问也报错。
-- 数学（四元数、节点层级变换、相机投影与拾取射线）按引擎约定实现：左手系，相机看向 +Z。

local E = {}
local sqrt, sin, cos, tan, rad, abs, floor = math.sqrt, math.sin, math.cos, math.tan, math.rad, math.abs, math.floor

local function fail(msg) error(msg, 3) end
E.unknown = {}
-- 宽松桩：未实现的引擎成员先记录下来、返回一个吞掉一切调用的替身，方便一边跑一边补齐
local Mock
Mock = setmetatable({}, {
    __index = function(t, k) return Mock end,
    __newindex = function() end,
    __call = function() return Mock end,
})
E.Mock = Mock
local function softUnknown(cls, k)
    local key = cls .. "." .. tostring(k)
    E.unknown[key] = (E.unknown[key] or 0) + 1
    return function() return Mock end
end
E.softUnknown = softUnknown
local function isnum(v) return type(v) == "number" and v == v and v ~= math.huge and v ~= -math.huge end
local function num(v, what) if not isnum(v) then fail((what or "number") .. " expected, got " .. tostring(v)) end return v end
E.num = num

E.stats = { nvgCalls = 0, texts = 0, vertices = 0, pixels = 0, sounds = {}, nodes = 0, maxNodes = 0 }

-- ---------------------------------------------------------------------------
-- 值类型
-- ---------------------------------------------------------------------------
-- 值类型：字段存放在隐藏表里，读写都经过元方法，赋值时检查有限数值（抓 NaN / nil）
local function valueType(name, fields)
    local mt = {}
    local allowed = {}
    for _, f in ipairs(fields) do allowed[f] = true end
    mt.__name = name
    mt.methods = {}
    mt.getters = {}
    mt.__index = function(t, k)
        local d = rawget(t, "_d")
        if allowed[k] then return d[k] end
        local g = mt.getters[k]
        if g then return g(t) end
        local m = mt.methods[k]
        if m then return m end
        return softUnknown(name, k)
    end
    mt.__newindex = function(t, k, v)
        if not allowed[k] then error(name .. ": cannot set unknown field '" .. tostring(k) .. "'", 2) end
        if not isnum(v) then error(name .. "." .. k .. " must be a finite number, got " .. tostring(v), 2) end
        rawget(t, "_d")[k] = v
    end
    mt.new = function(d) return setmetatable({ _d = d }, mt) end
    return mt
end

local V3 = valueType("Vector3", { "x", "y", "z" })
local function _V3(x, y, z)
    return V3.new({ x = num(x or 0, "Vector3.x"), y = num(y or 0, "Vector3.y"), z = num(z or 0, "Vector3.z") })
end
Vector3 = setmetatable({
    UP = _V3(0, 1, 0), DOWN = _V3(0, -1, 0), RIGHT = _V3(1, 0, 0), LEFT = _V3(-1, 0, 0),
    FORWARD = _V3(0, 0, 1), BACK = _V3(0, 0, -1), ZERO = _V3(0, 0, 0), ONE = _V3(1, 1, 1),
}, { __call = function(_, ...) return _V3(...) end })
local function v3copy(v) return _V3(v.x, v.y, v.z) end
local function isV3(v) return getmetatable(v) == V3 end
V3.__add = function(a, b) return _V3(a.x + b.x, a.y + b.y, a.z + b.z) end
V3.__sub = function(a, b) return _V3(a.x - b.x, a.y - b.y, a.z - b.z) end
V3.__mul = function(a, b)
    if type(a) == "number" then return _V3(a * b.x, a * b.y, a * b.z) end
    if type(b) == "number" then return _V3(a.x * b, a.y * b, a.z * b) end
    return _V3(a.x * b.x, a.y * b.y, a.z * b.z)
end
V3.methods.Length = function(v) return sqrt(v.x * v.x + v.y * v.y + v.z * v.z) end
V3.methods.LengthSquared = function(v) return v.x * v.x + v.y * v.y + v.z * v.z end
V3.methods.DotProduct = function(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end
V3.methods.AbsDotProduct = function(a, b) return abs(a.x * b.x) + abs(a.y * b.y) + abs(a.z * b.z) end
V3.methods.CrossProduct = function(a, b) return _V3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x) end
V3.methods.Normalized = function(v)
    local l = sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
    if l < 1e-20 then return _V3(v.x, v.y, v.z) end
    return _V3(v.x / l, v.y / l, v.z / l)
end
V3.methods.Normalize = function(v)
    local l = sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
    if l > 1e-20 then v.x, v.y, v.z = v.x / l, v.y / l, v.z / l end
end
V3.methods.Lerp = function(a, b, t) return _V3(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, a.z + (b.z - a.z) * t) end
V3.methods.Abs = function(v) return _V3(abs(v.x), abs(v.y), abs(v.z)) end
V3.methods.Equals = function(a, b) return abs(a.x - b.x) < 1e-6 and abs(a.y - b.y) < 1e-6 and abs(a.z - b.z) < 1e-6 end
V3.getters.normalized = V3.methods.Normalized
V3.getters.length = V3.methods.Length
V3.getters.lengthSquared = V3.methods.LengthSquared
V3.__unm = function(a) return _V3(-a.x, -a.y, -a.z) end
V3.__div = function(a, b)
    if type(b) == "number" then return _V3(a.x / b, a.y / b, a.z / b) end
    return _V3(a.x / b.x, a.y / b.y, a.z / b.z)
end
V3.__eq = function(a, b) return a.x == b.x and a.y == b.y and a.z == b.z end
V3.__tostring = function(v) return string.format("Vector3(%.3f, %.3f, %.3f)", v.x, v.y, v.z) end
E.isV3 = isV3

local V2 = valueType("Vector2", { "x", "y" })
function Vector2(x, y) return V2.new({ x = num(x or 0, "Vector2.x"), y = num(y or 0, "Vector2.y") }) end

local V4 = valueType("Vector4", { "x", "y", "z", "w" })
function Vector4(x, y, z, w) return V4.new({ x = num(x or 0), y = num(y or 0), z = num(z or 0), w = num(w or 0) }) end

local COL = valueType("Color", { "r", "g", "b", "a" })
function Color(r, g, b, a)
    return COL.new({ r = num(r or 1, "Color.r"), g = num(g or 1, "Color.g"), b = num(b or 1, "Color.b"), a = num(a or 1, "Color.a") })
end
local function colcopy(c) return Color(c.r, c.g, c.b, c.a) end

local QT = valueType("Quaternion", { "w", "x", "y", "z" })
local function quat(w, x, y, z) return QT.new({ w = num(w, "Quaternion.w"), x = num(x, "Quaternion.x"), y = num(y, "Quaternion.y"), z = num(z, "Quaternion.z") }) end
local QuatCtor
QuatCtor = function(a, axis, c, d)
    if a == nil then return quat(1, 0, 0, 0) end
    if isV3(a) and isV3(axis) then
        local q = quat(1, 0, 0, 0)
        QT.methods.FromRotationTo(q, a, axis)
        return q
    end
    if isV3(axis) then
        num(a, "Quaternion angle")
        local l = sqrt(axis.x * axis.x + axis.y * axis.y + axis.z * axis.z)
        if l < 1e-9 then fail("Quaternion axis is zero") end
        local h = rad(a) / 2
        local s = sin(h) / l
        return quat(cos(h), axis.x * s, axis.y * s, axis.z * s)
    end
    if type(axis) == "number" and d == nil then
        -- 欧拉角（度）：Urho 约定 Y * X * Z
        local qx = Quaternion(num(a), Vector3(1, 0, 0))
        local qy = Quaternion(num(axis), Vector3(0, 1, 0))
        local qz = Quaternion(num(c or 0), Vector3(0, 0, 1))
        return qy * qx * qz
    end
    if type(axis) == "number" then return quat(num(a), num(axis), num(c), num(d)) end
    if getmetatable(a) == QT then return quat(a.w, a.x, a.y, a.z) end
    fail("Quaternion: unsupported constructor arguments")
end
Quaternion = setmetatable({ IDENTITY = quat(1, 0, 0, 0) }, { __call = function(_, ...) return QuatCtor(...) end })
local function qmul(a, b)
    return quat(
        a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z,
        a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y,
        a.w * b.y - a.x * b.z + a.y * b.w + a.z * b.x,
        a.w * b.z + a.x * b.y - a.y * b.x + a.z * b.w)
end
local function qrot(q, x, y, z)
    local qx, qy, qz, w = q.x, q.y, q.z, q.w
    local tx, ty, tz = 2 * (qy * z - qz * y), 2 * (qz * x - qx * z), 2 * (qx * y - qy * x)
    return x + w * tx + (qy * tz - qz * ty), y + w * ty + (qz * tx - qx * tz), z + w * tz + (qx * ty - qy * tx)
end
QT.__mul = function(a, b)
    if getmetatable(b) == QT then return qmul(a, b) end
    if isV3(b) then local x, y, z = qrot(a, b.x, b.y, b.z); return Vector3(x, y, z) end
    fail("Quaternion * unsupported")
end
local function qcopy(q) return quat(q.w, q.x, q.y, q.z) end
local function qnorm(w, x, y, z)
    local l = sqrt(w * w + x * x + y * y + z * z)
    if l < 1e-12 then return quat(1, 0, 0, 0) end
    return quat(w / l, x / l, y / l, z / l)
end
QT.methods.Inverse = function(q) return quat(q.w, -q.x, -q.y, -q.z) end
QT.methods.Conjugate = QT.methods.Inverse
QT.methods.Normalized = function(q) return qnorm(q.w, q.x, q.y, q.z) end
QT.methods.Slerp = function(a, b, t)
    local cosA = a.w * b.w + a.x * b.x + a.y * b.y + a.z * b.z
    local bw, bx, by, bz = b.w, b.x, b.y, b.z
    if cosA < 0 then cosA = -cosA; bw, bx, by, bz = -bw, -bx, -by, -bz end
    local t1, t2
    if cosA < 0.9995 then
        local ang = math.acos(cosA)
        local sinA = sin(ang)
        t1 = sin((1 - t) * ang) / sinA
        t2 = sin(t * ang) / sinA
    else
        t1, t2 = 1 - t, t
    end
    return qnorm(a.w * t1 + bw * t2, a.x * t1 + bx * t2, a.y * t1 + by * t2, a.z * t1 + bz * t2)
end
QT.methods.Nlerp = function(a, b, t)
    local d = a.w * b.w + a.x * b.x + a.y * b.y + a.z * b.z
    local sgn = d < 0 and -1 or 1
    return qnorm(a.w + (b.w * sgn - a.w) * t, a.x + (b.x * sgn - a.x) * t, a.y + (b.y * sgn - a.y) * t, a.z + (b.z * sgn - a.z) * t)
end
QT.methods.FromRotationTo = function(q, a, b)
    local an, bn = a:Normalized(), b:Normalized()
    local d = an:DotProduct(bn)
    local w, x, y, z
    if d > -0.999999 then
        local c = an:CrossProduct(bn)
        local s2 = sqrt((1 + d) * 2)
        w, x, y, z = 0.5 * s2, c.x / s2, c.y / s2, c.z / s2
    else
        local ax = Vector3(1, 0, 0):CrossProduct(an)
        if ax:Length() < 1e-6 then ax = Vector3(0, 1, 0):CrossProduct(an) end
        ax = ax:Normalized()
        w, x, y, z = 0, ax.x, ax.y, ax.z
    end
    local d2 = rawget(q, "_d")
    d2.w, d2.x, d2.y, d2.z = w, x, y, z
end
QT.methods.FromAngleAxis = function(q, ang, axis)
    local r = Quaternion(ang, axis)
    local d2 = rawget(q, "_d")
    d2.w, d2.x, d2.y, d2.z = r.w, r.x, r.y, r.z
end
QT.methods.Equals = function(a, b) return abs(a.w - b.w) + abs(a.x - b.x) + abs(a.y - b.y) + abs(a.z - b.z) < 1e-6 end
QT.getters.inverse = QT.methods.Inverse
QT.getters.normalized = QT.methods.Normalized
E.qrot = qrot

local BB = valueType("BoundingBox", { "min", "max" })
function BoundingBox(a, b) return BB.new({}) end

-- Matrix4：行主序 16 个数（与 UrhoX 构造参数顺序一致）
local M4 = { __name = "Matrix4" }
function Matrix4(...)
    local a = { ... }
    if #a == 0 then a = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 } end
    if #a ~= 16 then fail("Matrix4 expects 16 numbers") end
    for i = 1, 16 do num(a[i], "Matrix4") end
    return setmetatable({ m = a }, M4)
end

local VAR = { __name = "Variant" }
function Variant(v)
    if v == nil then fail("Variant(nil)") end
    if type(v) == "number" then num(v, "Variant") end
    return setmetatable({ value = v }, VAR)
end

-- ---------------------------------------------------------------------------
-- 严格对象：方法表 + 属性白名单
-- ---------------------------------------------------------------------------
local function strictClass(name, props, methods, setters)
    local cls = { name = name, props = props, methods = methods, setters = setters or {} }
    return cls
end

local function newObject(cls, init)
    local store = init or {}
    local o = {}
    local meta = {}
    meta.__name = cls.name
    meta.__index = function(t, k)
        if rawget(store, "__removed") then error(cls.name .. ": access to '" .. tostring(k) .. "' after Remove()", 2) end
        local m = cls.methods[k]
        if m then return m end
        if cls.props[k] then
            local getter = cls.getters and cls.getters[k]
            if getter then return getter(t) end
            return store[k]
        end
        if store[k] ~= nil then return store[k] end
        return softUnknown(cls.name, k)
    end
    meta.__newindex = function(t, k, v)
        if rawget(store, "__removed") then error(cls.name .. ": set '" .. tostring(k) .. "' after Remove()", 2) end
        if not cls.props[k] then E.unknown[cls.name .. "=" .. k] = true; store[k] = v; return end
        local kind = cls.props[k]
        if kind == "num" then
            if not isnum(v) then error(cls.name .. "." .. k .. " must be a finite number, got " .. tostring(v), 2) end
        elseif kind == "bool" then
            if type(v) ~= "boolean" then error(cls.name .. "." .. k .. " must be boolean, got " .. tostring(v), 2) end
        elseif kind == "v3" then
            if not isV3(v) then error(cls.name .. "." .. k .. " must be Vector3", 2) end
            v = v3copy(v)
        elseif kind == "q" then
            if getmetatable(v) ~= QT then error(cls.name .. "." .. k .. " must be Quaternion", 2) end
            v = qcopy(v)
        elseif kind == "col" then
            if getmetatable(v) ~= COL then error(cls.name .. "." .. k .. " must be Color", 2) end
            v = colcopy(v)
        elseif kind == "v2" then
            if getmetatable(v) ~= V2 then error(cls.name .. "." .. k .. " must be Vector2", 2) end
            v = Vector2(v.x, v.y)
        elseif kind == "str" then
            if type(v) ~= "string" then error(cls.name .. "." .. k .. " must be string", 2) end
        elseif kind == "readonly" then
            error(cls.name .. "." .. k .. " is read-only", 2)
        elseif kind == "any" then
            if v == nil then error(cls.name .. "." .. k .. " set to nil", 2) end
        end
        local setter = cls.setters[k]
        if setter then setter(t, store, v) else store[k] = v end
    end
    setmetatable(o, meta)
    rawset(o, "__store", nil)
    E.storeOf = E.storeOf or setmetatable({}, { __mode = "k" })
    E.storeOf[o] = store
    return o
end
local function S(o) return E.storeOf[o] end
E.S = S

-- ---------------------------------------------------------------------------
-- 资源
-- ---------------------------------------------------------------------------
local Technique = strictClass("Technique", {}, {})
local Model = strictClass("Model", {}, {})
local Sound = strictClass("Sound", { looped = "bool" }, {})
local TextureCube = strictClass("TextureCube", {}, {})
local XMLFile = strictClass("XMLFile", {}, {})

local Material
Material = strictClass("Material", {}, {
    SetTechnique = function(self, i, t) num(i); if not t then fail("SetTechnique(nil)") end; S(self).tech = S(t).path end,
    SetShaderParameter = function(self, name, v)
        if type(name) ~= "string" then fail("SetShaderParameter name") end
        if getmetatable(v) ~= VAR then fail("SetShaderParameter expects Variant for " .. name) end
        S(self).params[name] = v.value
    end,
    GetShaderParameter = function(self, name) return S(self).params[name] end,
    SetSurfaceShader = function(self, path) S(self).tech = "surface:" .. tostring(path); return true end,
    SetSurfaceTexture = function(self, name, tex) S(self).surfTex = S(self).surfTex or {}; S(self).surfTex[name] = tex end,
    SetUVTransform = function(self, off, rot, rep)
        if getmetatable(off) ~= V2 then fail("SetUVTransform offset must be Vector2") end
        num(rot, "SetUVTransform rotation")
        local rx, ry
        if type(rep) == "number" then rx, ry = rep, rep
        elseif getmetatable(rep) == V2 then rx, ry = rep.x, rep.y
        else fail("SetUVTransform repeat") end
        local c, sn = cos(rad(rot)), sin(rad(rot))
        -- 同 Urho Material::SetUVTransform：绕 (0.5,0.5) 旋转，再缩放、平移
        local m00, m01, m10, m11 = c * rx, sn * ry, -sn * rx, c * ry
        local m03 = 0.5 - 0.5 * (c + sn) + off.x
        local m13 = 0.5 - 0.5 * (-sn + c) + off.y
        S(self).params.UOffset = Vector4(m00, m01, 0, m03)
        S(self).params.VOffset = Vector4(m10, m11, 0, m13)
    end,
    SetTexture = function(self, unit, tex) num(unit); if tex == nil then fail("SetTexture(nil)") end; S(self).tex = tex; S(self).texUnits = S(self).texUnits or {}; S(self).texUnits[unit] = tex end,
    SetCullMode = function(self, m) num(m, "cull mode"); S(self).cull = m end,
    Clone = function(self) return newObject(Material, { params = {} }) end,
})
Material.new = function(_) return newObject(Material, { params = {} }) end
_G.Material = setmetatable({ new = function(self) return newObject(Material, { params = {} }) end }, {})

local Image
Image = strictClass("Image", {}, {
    SetSize = function(self, w, h, c)
        num(w); num(h); num(c)
        if w < 1 or h < 1 or w ~= floor(w) or h ~= floor(h) then fail("Image:SetSize bad size") end
        local s = S(self); s.w, s.h = w, h; s.px = nil; s.ver = (s.ver or 0) + 1
    end,
    GetPixel = function(self, x, y)
        local s = S(self)
        if x ~= floor(x) or y ~= floor(y) or x < 0 or y < 0 or x >= s.w or y >= s.h then fail("GetPixel out of range") end
        local px = s.px
        if not px then return Color(0, 0, 0, 1) end
        local i = (y * s.w + x) * 4
        return Color(px[i + 1] or 0, px[i + 2] or 0, px[i + 3] or 0, px[i + 4] or 1)
    end,
    SetPixel = function(self, x, y, c)
        local s = S(self)
        if not s.w then fail("SetPixel before SetSize") end
        if x ~= floor(x) or y ~= floor(y) or x < 0 or y < 0 or x >= s.w or y >= s.h then fail("SetPixel out of range " .. x .. "," .. y) end
        if getmetatable(c) ~= COL then fail("SetPixel expects Color") end
        E.stats.pixels = E.stats.pixels + 1
        if E.capture then
            local px = s.px
            if not px then px = {}; s.px = px end
            local i = (y * s.w + x) * 4
            local d = rawget(c, "_d")
            px[i + 1], px[i + 2], px[i + 3], px[i + 4] = d.r, d.g, d.b, d.a
        end
    end,
    GetWidth = function(self) return S(self).w end,
    GetHeight = function(self) return S(self).h end,
})
_G.Image = setmetatable({ new = function(self) return newObject(Image, {}) end }, { __call = function() return newObject(Image, {}) end })

local Texture2D = strictClass("Texture2D", {}, {
    SetData = function(self, img, alpha) if getmetatable(img) == nil or not S(img).w then fail("Texture2D:SetData bad image") end; S(self).img = img end,
    SetSRGB = function(self, v) if type(v) ~= "boolean" then fail("SetSRGB expects boolean") end; S(self).srgb = v end,
    SetAddressMode = function(self, coord, mode) num(coord); num(mode) end,
})
_G.Texture2D = setmetatable({ new = function(self) return newObject(Texture2D, {}) end }, { __call = function() return newObject(Texture2D, {}) end })
_G.TextureCube = { new = function(self) return newObject(strictClass("TextureCube", {}, {}), {}) end }

E.missing = {}   -- 模拟缺失的资源路径
local resources = {}
cache = {
    GetResource = function(self, kind, path)
        if self ~= cache then fail("cache.GetResource called with '.' instead of ':'") end
        if type(kind) ~= "string" or type(path) ~= "string" then fail("GetResource args") end
        if E.missing[path] or E.missing[kind] then return nil end
        local key = kind .. ":" .. path
        if resources[key] then return resources[key] end
        local r
        if kind == "Technique" then r = newObject(Technique, {})
        elseif kind == "Model" then r = newObject(Model, {})
        elseif kind == "Sound" then r = newObject(Sound, {})
        elseif kind == "TextureCube" then r = newObject(TextureCube, {})
        elseif kind == "Texture2D" then r = newObject(Texture2D, {})
        elseif kind == "XMLFile" then r = newObject(XMLFile, {})
        elseif kind == "Material" then r = newObject(Material, { params = {} })
        else fail("GetResource: unexpected kind " .. kind) end
        S(r).path = path
        resources[key] = r
        return r
    end,
}

-- 常量
TRIANGLE_LIST, CULL_NONE, CULL_CCW, TU_DIFFUSE = 0, 0, 1, 0
LIGHT_DIRECTIONAL, LIGHT_POINT, LIGHT_SPOT = 0, 2, 1
SOUND_EFFECT, REMOVE_COMPONENT = "Effect", 3
FILE_READ, FILE_WRITE = 0, 1

-- ---------------------------------------------------------------------------
-- 场景图
-- ---------------------------------------------------------------------------
local Node
local compClasses = {}

local function worldPoint(node, x, y, z)
    local s = S(node)
    while s do
        local sc, q, p = s.scale, s.rotation, s.position
        x, y, z = x * sc.x, y * sc.y, z * sc.z
        x, y, z = qrot(q, x, y, z)
        x, y, z = x + p.x, y + p.y, z + p.z
        s = s.parent and S(s.parent) or nil
    end
    return x, y, z
end
local function worldRot(node)
    local s = S(node)
    local q = quat(1, 0, 0, 0)
    while s do q = qmul(s.rotation, q); s = s.parent and S(s.parent) or nil end
    return q
end
E.worldPoint = worldPoint
E.worldRot = function(n) return worldRot(n) end

local function newNode(parent, name)
    local n = newObject(Node, {
        name = name or "", position = Vector3(0, 0, 0), rotation = quat(1, 0, 0, 0), scale = Vector3(1, 1, 1),
        enabled = true, children = {}, comps = {}, parent = parent,
    })
    E.stats.nodes = E.stats.nodes + 1
    if E.stats.nodes > E.stats.maxNodes then E.stats.maxNodes = E.stats.nodes end
    return n
end

local function removeTree(n)
    local s = S(n)
    for _, c in ipairs(s.children) do removeTree(c) end
    s.__removed = true
    E.stats.nodes = E.stats.nodes - 1
end

Node = strictClass("Node", {
    name = "str", position = "v3", rotation = "q", scale = "v3", direction = "v3", enabled = "bool",
    worldPosition = "readonly", worldRotation = "readonly", worldScale = "readonly", parent = "any",
    scene = "readonly", worldDirection = "readonly", up = "readonly", right = "readonly",
}, {
    CreateChild = function(self, name)
        local c = newNode(self, name)
        local s = S(self)
        s.children[#s.children + 1] = c
        return c
    end,
    CreateComponent = function(self, kind)
        local cls = compClasses[kind]
        if not cls then E.unknown["component:" .. tostring(kind)] = true; return Mock end
        local c = newObject(cls, cls.init and cls.init(self) or {})
        S(c).node = self
        local s = S(self)
        s.comps[#s.comps + 1] = { kind = kind, comp = c }
        return c
    end,
    GetComponent = function(self, kind)
        for _, e in ipairs(S(self).comps) do if e.kind == kind then return e.comp end end
        return nil
    end,
    SetDeepEnabled = function(self, v)
        local function rec(n)
            S(n).enabled = v and true or false
            for _, c in ipairs(S(n).children) do rec(c) end
        end
        rec(self)
    end,
    Remove = function(self)
        local s = S(self)
        if s.parent then
            local ps = S(s.parent)
            for i, c in ipairs(ps.children) do if c == self then table.remove(ps.children, i); break end end
        end
        removeTree(self)
    end,
    LookAt = function(self, target, up)
        if not isV3(target) then fail("LookAt expects Vector3") end
        local s = S(self)
        local px, py, pz = worldPoint(self, 0, 0, 0)
        local fx, fy, fz = target.x - px, target.y - py, target.z - pz
        local l = sqrt(fx * fx + fy * fy + fz * fz)
        if l < 1e-9 then return false end
        fx, fy, fz = fx / l, fy / l, fz / l
        -- right = up × fwd
        local rx, ry, rz = 1 * fz - 0 * fy, 0 * fx - 0 * fz, 0 * fy - 1 * fx
        local rl = sqrt(rx * rx + ry * ry + rz * rz)
        if rl < 1e-9 then rx, ry, rz = 1, 0, 0 else rx, ry, rz = rx / rl, ry / rl, rz / rl end
        local ux, uy, uz = fy * rz - fz * ry, fz * rx - fx * rz, fx * ry - fy * rx
        -- 矩阵列 = right, up, fwd → 四元数
        local m00, m01, m02 = rx, ux, fx
        local m10, m11, m12 = ry, uy, fy
        local m20, m21, m22 = rz, uz, fz
        local tr = m00 + m11 + m22
        local w, x, y, z
        if tr > 0 then
            local t = sqrt(tr + 1) * 2
            w, x, y, z = 0.25 * t, (m21 - m12) / t, (m02 - m20) / t, (m10 - m01) / t
        elseif m00 > m11 and m00 > m22 then
            local t = sqrt(1 + m00 - m11 - m22) * 2
            w, x, y, z = (m21 - m12) / t, 0.25 * t, (m01 + m10) / t, (m02 + m20) / t
        elseif m11 > m22 then
            local t = sqrt(1 + m11 - m00 - m22) * 2
            w, x, y, z = (m02 - m20) / t, (m01 + m10) / t, 0.25 * t, (m12 + m21) / t
        else
            local t = sqrt(1 + m22 - m00 - m11) * 2
            w, x, y, z = (m10 - m01) / t, (m02 + m20) / t, (m12 + m21) / t, 0.25 * t
        end
        s.rotation = quat(w, x, y, z)   -- 相机节点挂在场景根下：局部 = 世界
        return true
    end,
    Yaw = function(self, a) num(a, "Yaw angle"); local s = S(self); s.rotation = qmul(s.rotation, Quaternion(a, Vector3.UP)) end,
    Pitch = function(self, a) num(a, "Pitch angle"); local s = S(self); s.rotation = qmul(s.rotation, Quaternion(a, Vector3.RIGHT)) end,
    Roll = function(self, a) num(a, "Roll angle"); local s = S(self); s.rotation = qmul(s.rotation, Quaternion(a, Vector3.FORWARD)) end,
    WorldToLocal = function(self, v)
        if not isV3(v) then fail("WorldToLocal expects Vector3") end
        -- 逐级逆变换：先把世界点变到父级，再到本级
        local chain = {}
        local s = S(self)
        local n = self
        while n do chain[#chain + 1] = n; local sn = S(n); n = sn.parent end
        local x, y, z = v.x, v.y, v.z
        for i = #chain, 1, -1 do
            local sn = S(chain[i])
            local p, q, sc = sn.position, sn.rotation, sn.scale
            x, y, z = x - p.x, y - p.y, z - p.z
            x, y, z = qrot(quat(q.w, -q.x, -q.y, -q.z), x, y, z)
            x, y, z = x / sc.x, y / sc.y, z / sc.z
        end
        return Vector3(x, y, z)
    end,
    SetEnabled = function(self, v) S(self).enabled = v and true or false end,
    IsEnabled = function(self) return S(self).enabled end,
    GetChildren = function(self) local out = {}; for i, c in ipairs(S(self).children) do out[i] = c end; return out end,
    GetNumChildren = function(self) return #S(self).children end,
    SetPosition = function(self, v) S(self).position = v3copy(v) end,
    SetRotation = function(self, q) S(self).rotation = qcopy(q) end,
    SetScale = function(self, v) if type(v) == "number" then S(self).scale = Vector3(v, v, v) else S(self).scale = v3copy(v) end end,
    Translate = function(self, v) local s = S(self); s.position = s.position + v end,
    Rotate = function(self, q) local s = S(self); s.rotation = qmul(s.rotation, q) end,
    LocalToWorld = function(self, v)
        if not isV3(v) then fail("LocalToWorld expects Vector3") end
        local x, y, z = worldPoint(self, v.x, v.y, v.z)
        return Vector3(x, y, z)
    end,
})
Node.getters = {
    worldPosition = function(t) local x, y, z = worldPoint(t, 0, 0, 0); return Vector3(x, y, z) end,
    worldRotation = function(t) return worldRot(t) end,
    worldScale = function(t)
        local s = S(t)
        local x, y, z = 1, 1, 1
        while s do x, y, z = x * s.scale.x, y * s.scale.y, z * s.scale.z; s = s.parent and S(s.parent) or nil end
        return Vector3(x, y, z)
    end,
    parent = function(t) return S(t).parent end,
    scene = function(t) return E.scene end,
    direction = function(t) local x, y, z = qrot(S(t).rotation, 0, 0, 1); return Vector3(x, y, z) end,
    worldDirection = function(t) local x, y, z = qrot(worldRot(t), 0, 0, 1); return Vector3(x, y, z) end,
    up = function(t) local x, y, z = qrot(S(t).rotation, 0, 1, 0); return Vector3(x, y, z) end,
    right = function(t) local x, y, z = qrot(S(t).rotation, 1, 0, 0); return Vector3(x, y, z) end,
}

Node.setters.parent = function(t, st, v)
    if st.parent then
        local ps = S(st.parent)
        for i, c in ipairs(ps.children) do if c == t then table.remove(ps.children, i); break end end
    end
    st.parent = v
    local vs = S(v)
    vs.children[#vs.children + 1] = t
end
Node.setters.direction = function(t, st, v)
    local q = quat(1, 0, 0, 0)
    QT.methods.FromRotationTo(q, Vector3(0, 0, 1), v)
    st.rotation = q
end

local function comp(name, props, methods, init)
    local cls = strictClass(name, props, methods)
    cls.init = init
    compClasses[name] = cls
    props.node = "readonly"
    cls.getters = { node = function(t) return S(t).node end }
    methods.Remove = function(self)
        local n = S(self).node
        local ns = S(n)
        for i, e in ipairs(ns.comps) do if e.comp == self then table.remove(ns.comps, i); break end end
        S(self).__removed = true
    end
    return cls
end

comp("Octree", {}, {})
comp("Zone", { boundingBox = "any", ambientColor = "col", fogColor = "col", fogStart = "num", fogEnd = "num", zoneTexture = "any" }, {})
comp("StaticModel", { castShadows = "bool" }, {
    SetModel = function(self, m) if m == nil then fail("SetModel(nil)") end end,
    SetMaterial = function(self, a, b) if b == nil then if a == nil then fail("SetMaterial(nil)") end else num(a); if b == nil then fail("SetMaterial(i, nil)") end end end,
})
comp("Light", { lightType = "num", color = "col", brightness = "num", castShadows = "bool", range = "num" }, {})

local function geomCheckVertex(s)
    if not s.inGeom then fail("CustomGeometry: Define* outside BeginGeometry") end
end
comp("CustomGeometry", { castShadows = "bool" }, {
    SetNumGeometries = function(self, n) num(n); if n < 1 then fail("SetNumGeometries < 1") end S(self).numGeom = n end,
    BeginGeometry = function(self, i, prim)
        num(i); num(prim)
        local s = S(self)
        if not s.numGeom or i >= s.numGeom then fail("BeginGeometry index out of range") end
        s.inGeom = true; s.counts = s.counts or {}; s.counts[i] = 0; s.cur = i
        if E.capture then s.data = s.data or {}; s.data[i] = { v = {}, n = {}, t = {}, c = {} } end
    end,
    DefineVertex = function(self, v)
        local s = S(self); geomCheckVertex(s)
        if not isV3(v) then fail("DefineVertex expects Vector3") end
        s.counts[s.cur] = s.counts[s.cur] + 1
        if E.capture then local d = s.data[s.cur].v; d[#d + 1] = v.x; d[#d + 1] = v.y; d[#d + 1] = v.z end
        E.stats.vertices = E.stats.vertices + 1
    end,
    DefineNormal = function(self, v)
        geomCheckVertex(S(self))
        if not isV3(v) then fail("DefineNormal expects Vector3") end
        local l = sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
        if l < 1e-6 then fail("DefineNormal: zero-length normal") end
        local s = S(self)
        if E.capture then local d = s.data[s.cur].n; d[#d + 1] = v.x; d[#d + 1] = v.y; d[#d + 1] = v.z end
    end,
    DefineTexCoord = function(self, v)
        local s = S(self); geomCheckVertex(s)
        if getmetatable(v) ~= V2 then fail("DefineTexCoord expects Vector2") end
        if E.capture then local d = s.data[s.cur].t; d[#d + 1] = v.x; d[#d + 1] = v.y end
    end,
    DefineColor = function(self, c)
        local s = S(self); geomCheckVertex(s)
        if getmetatable(c) ~= COL then fail("DefineColor expects Color") end
        if E.capture then local d = s.data[s.cur].c; d[#d + 1] = c.r; d[#d + 1] = c.g; d[#d + 1] = c.b; d[#d + 1] = c.a end
    end,
    SetDynamic = function(self, v) end,
    Commit = function(self)
        local s = S(self)
        for i, c in pairs(s.counts or {}) do
            if c % 3 ~= 0 then fail("CustomGeometry: geometry " .. i .. " vertex count " .. c .. " not multiple of 3") end
        end
        s.inGeom = false
        s.committed = true
    end,
    Clear = function(self) local s = S(self); s.counts = {}; s.inGeom = false; s.data = nil; s.mats = {} end,
    SetMaterial = function(self, a, b)
        local s = S(self)
        s.mats = s.mats or {}
        if b == nil then if a == nil then fail("SetMaterial(nil)") end; s.mats.all = a; return end
        s.mats[a] = b
        num(a)
        if b == nil then fail("SetMaterial(i, nil)") end
        if not s.numGeom or a >= s.numGeom then fail("CustomGeometry:SetMaterial index " .. a .. " >= numGeometries") end
    end,
})

local Billboard = strictClass("Billboard", { position = "v3", size = "v2", color = "col", enabled = "bool", rotation = "num", uv = "any" }, {})
comp("BillboardSet", { numBillboards = "num", sorted = "bool", relative = "bool", scaled = "bool" }, {
    SetMaterial = function(self, m) if m == nil then fail("BillboardSet:SetMaterial(nil)") end end,
    GetBillboard = function(self, i)
        local s = S(self)
        num(i)
        if not s.numBillboards or i < 0 or i >= s.numBillboards then fail("GetBillboard out of range " .. tostring(i)) end
        s.bbs = s.bbs or {}
        if not s.bbs[i] then s.bbs[i] = newObject(Billboard, { position = Vector3(0, 0, 0), size = Vector2(1, 1), color = Color(1, 1, 1, 1), enabled = false }) end
        return s.bbs[i]
    end,
    Commit = function(self) end,
})
compClasses.BillboardSet.setters = {}
-- numBillboards 改变时旧的 Billboard 失效
compClasses.BillboardSet.setters.numBillboards = function(t, s, v) s.numBillboards = v; s.bbs = {} end

comp("SoundSource", { soundType = "str", gain = "num", autoRemoveMode = "num" }, {
    Play = function(self, snd)
        if snd == nil then fail("SoundSource:Play(nil)") end
        E.stats.sounds[#E.stats.sounds + 1] = snd
    end,
    Stop = function(self) end,
})

-- 相机（投影与拾取射线）
graphics = {
    windowTitle = "",
    GetWidth = function(self) if self ~= graphics then fail("graphics.GetWidth needs ':'") end return E.screenW end,
    GetHeight = function(self) if self ~= graphics then fail("graphics.GetHeight needs ':'") end return E.screenH end,
}
E.screenW, E.screenH = 1170, 2532

local function camBasis(cam)
    local n = S(cam).node
    local q = worldRot(n)
    local px, py, pz = worldPoint(n, 0, 0, 0)
    local rx, ry, rz = qrot(q, 1, 0, 0)
    local ux, uy, uz = qrot(q, 0, 1, 0)
    local fx, fy, fz = qrot(q, 0, 0, 1)
    return px, py, pz, rx, ry, rz, ux, uy, uz, fx, fy, fz
end
comp("Camera", { nearClip = "num", farClip = "num", fov = "num", aspectRatio = "num" }, {
    WorldToScreenPoint = function(self, v)
        if not isV3(v) then fail("WorldToScreenPoint expects Vector3") end
        local s = S(self)
        local px, py, pz, rx, ry, rz, ux, uy, uz, fx, fy, fz = camBasis(self)
        local dx, dy, dz = v.x - px, v.y - py, v.z - pz
        local cx, cy, cz = dx * rx + dy * ry + dz * rz, dx * ux + dy * uy + dz * uz, dx * fx + dy * fy + dz * fz
        if cz < 1e-4 then cz = 1e-4 end
        local th = tan(rad(s.fov) / 2)
        local aspect = E.screenW / E.screenH
        local nx, ny = cx / (cz * th * aspect), cy / (cz * th)
        return Vector2((nx + 1) / 2, (1 - ny) / 2)
    end,
    GetScreenRay = function(self, x, y)
        num(x, "GetScreenRay x"); num(y, "GetScreenRay y")
        local s = S(self)
        local px, py, pz, rx, ry, rz, ux, uy, uz, fx, fy, fz = camBasis(self)
        local th = tan(rad(s.fov) / 2)
        local aspect = E.screenW / E.screenH
        local nx, ny = (x * 2 - 1) * th * aspect, (1 - y * 2) * th
        local dx, dy, dz = fx + rx * nx + ux * ny, fy + ry * nx + uy * ny, fz + rz * nx + uz * ny
        local l = sqrt(dx * dx + dy * dy + dz * dz)
        return { origin = Vector3(px, py, pz), direction = Vector3(dx / l, dy / l, dz / l) }
    end,
}, function() return { fov = 45, nearClip = 0.1, farClip = 1000 } end)

function Scene()
    local n = newNode(nil, "Scene")
    E.scene = n
    return n
end

local Viewport = strictClass("Viewport", {}, {
    SetRect = function(self, r) S(self).rect = r end,
    GetRect = function(self) return S(self).rect or { left = 0, top = 0, right = E.screenW, bottom = E.screenH } end,
    GetRenderPath = function(self) return { Append = function(_, x) if x == nil then fail("RenderPath:Append(nil)") end end } end,
})
_G.Viewport = { new = function(self, scene, cam)
    if scene == nil or cam == nil then fail("Viewport:new(nil)") end
    return newObject(Viewport, {})
end }
renderer = { SetViewport = function(self, i, vp) if self ~= renderer then fail("renderer.SetViewport needs ':'") end num(i); if vp == nil then fail("SetViewport(nil)") end end }

-- ---------------------------------------------------------------------------
-- 文件（内存文件系统）
-- ---------------------------------------------------------------------------
E.files = {}
fileSystem = { FileExists = function(self, p) if self ~= fileSystem then fail("fileSystem.FileExists needs ':'") end return E.files[p] ~= nil end }
function File(path, mode)
    local f = { path = path, mode = mode, open = true }
    function f:IsOpen() return self.open end
    function f:ReadString() if self.mode ~= FILE_READ then fail("ReadString on write file") end return E.files[self.path] or "" end
    function f:WriteString(s) if self.mode ~= FILE_WRITE then fail("WriteString on read file") end if type(s) ~= "string" then fail("WriteString non-string") end E.files[self.path] = s end
    function f:Close() self.open = false end
    return f
end

-- 事件
E.subscriptions = {}
function SubscribeToEvent(a, b) E.subscriptions[a] = b end

-- ---------------------------------------------------------------------------
-- NanoVG（参数严格检查）
-- ---------------------------------------------------------------------------
NVG_ALIGN_LEFT, NVG_ALIGN_CENTER, NVG_ALIGN_RIGHT = 1, 2, 4
NVG_ALIGN_TOP, NVG_ALIGN_MIDDLE, NVG_ALIGN_BOTTOM, NVG_ALIGN_BASELINE = 8, 16, 32, 64
NVG_CW, NVG_CCW, NVG_SOLID, NVG_HOLE = 2, 1, 1, 2
NVG_ROUND, NVG_BUTT, NVG_SQUARE, NVG_BEVEL, NVG_MITER = 1, 0, 2, 3, 4

E.vg = { __vg = true }
local PAINT = { __name = "NVGpaint" }
local NVGCOL = { __name = "NVGcolor" }
local depth = 0
local function vgcheck(vg, fn) if vg ~= E.vg then error(fn .. ": bad NanoVG context", 3) end E.stats.nvgCalls = E.stats.nvgCalls + 1 end
local function nums(fn, ...)
    local n = select("#", ...)
    for i = 1, n do
        local v = select(i, ...)
        if not isnum(v) then error(fn .. ": arg " .. (i + 1) .. " must be a finite number, got " .. tostring(v), 3) end
    end
end
local function numfn(name, count)
    _G[name] = function(vg, ...)
        vgcheck(vg, name)
        if select("#", ...) < count then error(name .. ": expected " .. count .. " numeric args", 2) end
        nums(name, select(1, ...))
    end
end
for name, cnt in pairs({
    nvgMoveTo = 2, nvgLineTo = 2, nvgRect = 4, nvgRoundedRect = 5, nvgCircle = 3, nvgEllipse = 4, nvgArc = 6,
    nvgBezierTo = 6, nvgQuadTo = 4, nvgStrokeWidth = 1, nvgTranslate = 2, nvgRotate = 1, nvgScale = 2,
    nvgTransform = 6, nvgFontSize = 1, nvgTextLetterSpacing = 1, nvgTextAlign = 1, nvgLineJoin = 1, nvgLineCap = 1,
    nvgPathWinding = 1, nvgGlobalAlpha = 1, nvgScissor = 4, nvgIntersectScissor = 4, nvgFontBlur = 1, nvgTextLineHeight = 1,
}) do numfn(name, cnt) end
for _, name in ipairs({ "nvgBeginPath", "nvgClosePath", "nvgFill", "nvgStroke", "nvgResetScissor" }) do
    _G[name] = function(vg) vgcheck(vg, name) end
end
function nvgSave(vg) vgcheck(vg, "nvgSave"); depth = depth + 1 end
function nvgRestore(vg) vgcheck(vg, "nvgRestore"); depth = depth - 1; if depth < 0 then error("nvgRestore without nvgSave", 2) end end
function E.saveDepth() return depth end
function E.resetDepth() depth = 0 end
function nvgRGBA(r, g, b, a)
    for i, v in ipairs({ r, g, b, a }) do
        if not isnum(v) or v < 0 or v > 255 then error("nvgRGBA: component " .. i .. " out of 0..255: " .. tostring(v), 2) end
    end
    return setmetatable({}, NVGCOL)
end
function nvgRGBAf(r, g, b, a) nums("nvgRGBAf", r, g, b, a); return setmetatable({}, NVGCOL) end
local function iscol(c) return getmetatable(c) == NVGCOL end
function nvgFillColor(vg, c) vgcheck(vg, "nvgFillColor"); if not iscol(c) then error("nvgFillColor: bad color", 2) end end
function nvgStrokeColor(vg, c) vgcheck(vg, "nvgStrokeColor"); if not iscol(c) then error("nvgStrokeColor: bad color", 2) end end
function nvgFillPaint(vg, p) vgcheck(vg, "nvgFillPaint"); if getmetatable(p) ~= PAINT then error("nvgFillPaint: bad paint", 2) end end
function nvgStrokePaint(vg, p) vgcheck(vg, "nvgStrokePaint"); if getmetatable(p) ~= PAINT then error("nvgStrokePaint: bad paint", 2) end end
local function gradient(name, n)
    _G[name] = function(vg, ...)
        vgcheck(vg, name)
        local args = { ... }
        for i = 1, n do if not isnum(args[i]) then error(name .. ": arg " .. (i + 1) .. " not a finite number: " .. tostring(args[i]), 2) end end
        if not iscol(args[n + 1]) or not iscol(args[n + 2]) then error(name .. ": bad colors", 2) end
        return setmetatable({}, PAINT)
    end
end
gradient("nvgLinearGradient", 4)
gradient("nvgRadialGradient", 4)
gradient("nvgBoxGradient", 6)
function nvgImagePatternTinted(vg, ox, oy, ex, ey, angle, image, tint)
    vgcheck(vg, "nvgImagePatternTinted"); nums("nvgImagePatternTinted", ox, oy, ex, ey, angle)
    return setmetatable({}, PAINT)
end
function nvgImagePattern(vg, ox, oy, ex, ey, angle, image, alpha)
    vgcheck(vg, "nvgImagePattern"); nums("nvgImagePattern", ox, oy, ex, ey, angle, alpha)
    return setmetatable({}, PAINT)
end
function nvgCreateImage(vg, path, flags)
    vgcheck(vg, "nvgCreateImage")
    if type(path) ~= "string" then error("nvgCreateImage: string expected", 2) end
    return 1
end
function nvgImageSize(vg, img)
    vgcheck(vg, "nvgImageSize")
    return 756, 1344
end
function nvgFontFace(vg, f) vgcheck(vg, "nvgFontFace"); if type(f) ~= "string" or f == "" then error("nvgFontFace: bad face " .. tostring(f), 2) end end
function nvgText(vg, x, y, s, e)
    vgcheck(vg, "nvgText"); nums("nvgText", x, y)
    if type(s) ~= "string" then error("nvgText: string expected, got " .. tostring(s), 2) end
    E.stats.texts = E.stats.texts + 1
    E.drawnTexts[#E.drawnTexts + 1] = s
    return x + #s * 8
end
function nvgTextBox(vg, x, y, w, s) vgcheck(vg, "nvgTextBox"); nums("nvgTextBox", x, y, w); if type(s) ~= "string" then error("nvgTextBox: string", 2) end end
function nvgTextBounds(vg, x, y, s) vgcheck(vg, "nvgTextBounds"); nums("nvgTextBounds", x, y); return #s * 8, { x, y - 8, x + #s * 8, y + 8 } end
E.drawnTexts = {}

-- ---------------------------------------------------------------------------
-- JSON（cjson 替身）
-- ---------------------------------------------------------------------------
package.preload["cjson"] = function() return require("stub/json") end

-- 未实现的全局（引擎常量 / 构造函数 / 子系统）：记录并返回替身
IntRect = function(a, b, c, d) return { left = a, top = b, right = c, bottom = d } end
setmetatable(_G, {
    __index = function(t, k)
        if type(k) == "string" and (k:match("^[A-Z]") or k:match("^nvg") or k:match("^[a-z]+System$") or k == "input" or k == "ui" or k == "time" or k == "audio" or k == "network" or k == "engine" or k == "log" or k == "console") then
            if k == "GetArguments" or k == "Start" or k == "Stop" or k == "HandleUpdate" or k == "HandleKeyDown" then return nil end
            E.unknown["global:" .. k] = true
            if k:match("^[A-Z][A-Z0-9_]+$") then
                -- 引擎常量：给一个稳定的数值
                local h = 7
                for i = 1, #k do h = (h * 31 + k:byte(i)) % 1000 end
                rawset(t, k, 100 + h)
                return 100 + h
            end
            return Mock
        end
        return nil
    end,
})

return E
