-- 场景导出（开发用）：把当前 3D 场景（相机、CustomGeometry、材质、贴图）写成 JSON，
-- 交给 devtools/emulator 在浏览器里按 UrhoX 的颜色管线复刻画面。需先设 E.capture = true。
local E = require("stub/engine")
local S = E.S

local D = {}

local function enabledChain(n)
    while n do
        local s = S(n)
        if not s.enabled then return false end
        n = s.parent
    end
    return true
end

local function fmt(x) return string.format("%.5g", x) end

local function numArray(out, arr)
    out[#out + 1] = "["
    local n = #arr
    for i = 1, n do
        out[#out + 1] = fmt(arr[i])
        if i < n then out[#out + 1] = "," end
    end
    out[#out + 1] = "]"
end

function D.Dump(path, camComp)
    local out = {}
    local images, imgIds = {}, {}
    local function imageId(img)
        if not img then return -1 end
        if imgIds[img] then return imgIds[img] end
        images[#images + 1] = img
        imgIds[img] = #images - 1
        return #images - 1
    end
    local cs = S(camComp)
    local cn = cs.node
    local cx, cy, cz = E.worldPoint(cn, 0, 0, 0)
    local q = E.worldRot(cn)
    local fx, fy, fz = E.qrot(q, 0, 0, 1)
    local ux, uy, uz = E.qrot(q, 0, 1, 0)
    out[#out + 1] = string.format('{"camera":{"pos":[%s,%s,%s],"fwd":[%s,%s,%s],"up":[%s,%s,%s],"fov":%s,"near":%s,"far":%s,"w":%d,"h":%d},"draws":[',
        fmt(cx), fmt(cy), fmt(cz), fmt(fx), fmt(fy), fmt(fz), fmt(ux), fmt(uy), fmt(uz), fmt(cs.fov), fmt(cs.nearClip), fmt(cs.farClip), E.screenW, E.screenH)
    local first = true
    local function visit(n)
        local s = S(n)
        if not s.enabled then return end
        for _, e in ipairs(s.comps) do
            if e.kind == "CustomGeometry" then
                local gs = S(e.comp)
                if gs.data then
                    for gi, d in pairs(gs.data) do
                        local mat = (gs.mats and (gs.mats[gi] or gs.mats.all))
                        if mat and #d.v > 0 then
                            local ms = S(mat)
                            local tex = ms.texUnits and ms.texUnits[0]
                            local img = tex and S(tex).img
                            local srgb = tex and S(tex).srgb or false
                            -- 顶点转世界坐标
                            local wv = {}
                            for i = 1, #d.v, 3 do
                                local x, y, z = E.worldPoint(n, d.v[i], d.v[i + 1], d.v[i + 2])
                                wv[i], wv[i + 1], wv[i + 2] = x, y, z
                            end
                            local params = {}
                            for k, v in pairs(ms.params) do
                                local mt = getmetatable(v)
                                if type(v) == "number" then params[#params + 1] = string.format('"%s":%s', k, fmt(v))
                                elseif mt and mt.__name == "Color" then params[#params + 1] = string.format('"%s":[%s,%s,%s,%s]', k, fmt(v.r), fmt(v.g), fmt(v.b), fmt(v.a))
                                elseif mt and mt.__name == "Vector4" then params[#params + 1] = string.format('"%s":[%s,%s,%s,%s]', k, fmt(v.x), fmt(v.y), fmt(v.z), fmt(v.w))
                                elseif mt and mt.__name == "Vector3" then params[#params + 1] = string.format('"%s":[%s,%s,%s]', k, fmt(v.x), fmt(v.y), fmt(v.z))
                                elseif mt and mt.__name == "Vector2" then params[#params + 1] = string.format('"%s":[%s,%s]', k, fmt(v.x), fmt(v.y))
                                elseif mt and mt.__name == "Matrix4" then
                                    local m = {}
                                    for mi = 1, 16 do m[mi] = fmt(v.m[mi]) end
                                    params[#params + 1] = string.format('"%s":{"m4":[%s]}', k, table.concat(m, ","))
                                end
                            end
                            -- 自定义表面着色器贴图：内存图像给编号，资源贴图给路径
                            for tk, tex in pairs(ms.surfTex or {}) do
                                local ts = S(tex)
                                if ts.img then
                                    params[#params + 1] = string.format('"%s":{"img":%d}', tk, imageId(ts.img))
                                elseif ts.path then
                                    params[#params + 1] = string.format('"%s":{"path":"%s"}', tk, ts.path)
                                end
                            end
                            -- 局部坐标（表面着色器在物体空间工作）
                            local lv = d.v
                            if not first then out[#out + 1] = "," end
                            first = false
                            out[#out + 1] = string.format('{"node":"%s","tech":"%s","img":%d,"srgb":%s,"params":{%s},"v":', s.name, ms.tech or "", imageId(img), tostring(srgb), table.concat(params, ","))
                            numArray(out, wv)
                            out[#out + 1] = ',"t":'
                            numArray(out, d.t)
                            out[#out + 1] = ',"n":'
                            local wq = E.worldRot(n)
                            local wn = {}
                            for i = 1, #d.n, 3 do
                                local x, y, z = E.qrot(wq, d.n[i], d.n[i + 1], d.n[i + 2])
                                wn[i], wn[i + 1], wn[i + 2] = x, y, z
                            end
                            numArray(out, wn)
                            out[#out + 1] = ',"c":'
                            numArray(out, d.c or {})
                            out[#out + 1] = ',"lv":'
                            numArray(out, lv)
                            out[#out + 1] = ',"ln":'
                            numArray(out, d.n)
                            out[#out + 1] = "}"
                        end
                    end
                end
            end
        end
        for _, c in ipairs(s.children) do visit(c) end
    end
    visit(E.scene)
    out[#out + 1] = '],"images":['
    for i, img in ipairs(images) do
        local is = S(img)
        if i > 1 then out[#out + 1] = "," end
        out[#out + 1] = string.format('{"w":%d,"h":%d,"px":', is.w, is.h)
        local px = is.px or {}
        local arr = {}
        for k = 1, is.w * is.h * 4 do arr[k] = px[k] or 0 end
        numArray(out, arr)
        out[#out + 1] = "}"
    end
    out[#out + 1] = "]}"
    local f = assert(io.open(path, "w"))
    f:write(table.concat(out))
    f:close()
    return #images
end

return D
