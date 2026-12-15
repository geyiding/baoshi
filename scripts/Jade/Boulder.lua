-- 翡翠原石（砾石体素场）：外皮风化壳 v_col.a=0，擦窗/切面露肉 v_col.a=1
local Field = require("Rock/Field")
local Pack = require("Core/Pack")

local M = {}

local sqrt, max, min = math.sqrt, math.max, math.min

function M.BuildBoulderField(rough)
    local N = 32
    local cell = 0.088
    local f = Field.new(N, N, N, cell)
    Pack.InitRoughShape(rough)
    local sh = Pack.Shape3D(rough.shapeId)
    local maxAx = max(sh.ax, sh.ay, sh.az)
    local sc = min(0.92 + ((rough.lump or 1.0) - 1.0) * 0.42, 1.22 / maxAx)
    local ax, ay, az = sh.ax * sc, sh.ay * sc, sh.az * sc
    local s = (rough.seed or 7) % 97

    local function depthFn(x, y, z)
        local ex, ey, ez = x / ax, y / ay, z / az
        local ell = sqrt(ex * ex + ey * ey + ez * ez)
        local n1 = Field.Fbm(x * 1.5, y * 1.5, z * 1.5, 3, s)
        local n2 = Field.VNoise(x * 4.0, y * 4.0, z * 4.0, s + 19)
        local d = 1.0 - ell + 0.13 * n1 + 0.04 * n2
        if sh.notch then
            d = d - Pack.CornerNotch(ex, ey) * 1.55
        end
        return d
    end

    f:Fill(function(x, y, z)
        return depthFn(x, y, z) * 4.0, 0, 0
    end)
    local origD = {}
    for idx = 1, #f.d do
        origD[idx] = f.d[idx]
    end
    f.origD = origD
    if type(rough.preWindows) == "table" then
        for i, w in ipairs(rough.preWindows) do
            f:Carve(w.x or 0, w.y or 0, w.z or -0.8, w.r or 0.24, 0.92, ((rough.seed or 7) + i * 17) % 97)
        end
    end
    f.R0 = maxAx * sc
    f.depthFn = depthFn
    return f
end

function M.AttachBoulder(field, parentNode, mat)
    local depthFn = field.depthFn
    return field:Attach(
        parentNode,
        mat,
        function() return 1.0, 1.0, 1.0 end,
        function() return 0.0 end,
        0.55,
        function(x, y, z)
            if not depthFn then return 0.0 end
            return max(0.0, min(1.0, (depthFn(x, y, z) - 0.025) / 0.05))
        end
    )
end

return M