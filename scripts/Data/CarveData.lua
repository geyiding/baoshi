-- 翡翠雕件题材：外形（二维有向距离场）、浮雕目标高度、俏色分区（要绿 / 要白），以及摆位换算与轮廓提取
-- 坐标：雕件局部空间（料坯中心为原点），x 左右、z 上下（+z 为挂绳一端）、y 厚度方向（+y 为雕刻正面）
-- 料坯：圆角板 半宽 HX × 半厚 HY × 半高 HZ；题材画在 |x| ≤ 0.62、|z| ≤ 0.88 内，留出摆位余量
local M = {}

local sqrt, abs, min, max, floor, sin, cos, atan, PI =
    math.sqrt, math.abs, math.min, math.max, math.floor, math.sin, math.cos, math.atan, math.pi

M.HX, M.HY, M.HZ = 0.70, 0.18, 0.95
M.MM = 24.0                -- 1 局部单位 = 24 mm（料坯约 34 × 46 × 8.6 mm）
M.TOP = M.HY               -- 料坯正面高度
M.FLOOR = -0.02            -- 浮雕最低处（地子）
M.MAX_OFF = 0.12           -- 摆位平移上限
M.MAX_ROT = 30.0           -- 摆位旋转上限（度）

-- ---------------------------------------------------------------------------
-- 二维距离场工具
-- ---------------------------------------------------------------------------
local function len2(x, y) return sqrt(x * x + y * y) end

local function sdCircle(px, pz, cx, cz, r)
    return len2(px - cx, pz - cz) - r
end

-- 旋转到局部框架：返回 (横向, 纵向)
local function frame(px, pz, cx, cz, angDeg)
    local a = angDeg * PI / 180.0
    local c, s = cos(a), sin(a)
    local dx, dz = px - cx, pz - cz
    return dx * c + dz * s, -dx * s + dz * c
end

-- 椭圆（近似距离，内部为负）
local function sdEllipse(px, pz, cx, cz, ax, az, angDeg)
    local u, v = frame(px, pz, cx, cz, angDeg or 0)
    local k = len2(u / ax, v / az)
    return (k - 1.0) * min(ax, az)
end

-- 叶形（两圆相交的尖叶）：半长 L（沿纵向）、半宽 W
local function sdLeaf(px, pz, cx, cz, L, W, angDeg, bend)
    local u, v = frame(px, pz, cx, cz, angDeg or 0)
    if bend and bend ~= 0 then
        u = u - bend * (1.0 - (v / L) ^ 2)
    end
    local R = (L * L + W * W) / (2.0 * W)
    local d = R - W
    local x, y = abs(u), abs(v)
    if (y - L) * d > x * L then
        return len2(x, y - L)
    end
    return len2(x + d, y) - R
end

local function sdCapsule(px, pz, ax, az, bx, bz, r)
    local pax, paz = px - ax, pz - az
    local bax, baz = bx - ax, bz - az
    local h = max(0.0, min(1.0, (pax * bax + paz * baz) / (bax * bax + baz * baz)))
    return len2(pax - bax * h, paz - baz * h) - r
end

local function smin(a, b, k)
    local h = max(k - abs(a - b), 0.0) / k
    return min(a, b) - h * h * k * 0.25
end

local function smoothstep(a, b, x)
    local t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3.0 - 2.0 * t)
end

-- 刻线：距离 dist 处的槽深（宽 w、深 depth）
local function groove(dist, w, depth)
    local t = abs(dist) / w
    if t >= 1.0 then return 0.0 end
    return depth * (1.0 - t * t)
end

-- 枕形隆起：离边界越远越高（-d 为向内距离）
local function pillow(d, rise)
    return smoothstep(0.0, rise, -d)
end

-- ---------------------------------------------------------------------------
-- 题材定义：Eval(x, z) -> d（外形距离，内负）, T（目标高度）, region（1 要绿 / 2 要白 / 0 不论）
-- ---------------------------------------------------------------------------
local D = {}

-- 金枝玉叶：一片微弯的大叶，主脉 + 侧脉，顶端一截枝梗
D.leaf = {
    name = "金枝玉叶",
    short = "叶",
    mult = 1.0,
    tip = "叶面要绿",
    pair = "绿叶",
    Eval = function(x, z)
        local blade = sdLeaf(x, z, 0.02, -0.08, 0.74, 0.40, -16, 0.07)
        local stem = sdCapsule(x, z, 0.14, 0.58, 0.20, 0.84, 0.06)
        local d = smin(blade, stem, 0.06)
        -- 浮雕：叶面枕形隆起 + 主脉凹槽 + 侧脉
        local u, v = frame(x, z, 0.02, -0.08, -16)
        u = u - 0.07 * (1.0 - (v / 0.74) ^ 2)
        local T = 0.03 + 0.11 * pillow(blade, 0.20)
        T = T - groove(u, 0.028, 0.035) * smoothstep(-0.72, -0.4, -abs(v))
        local vv = (v - 0.55 * abs(u)) / 0.17
        local fr = vv - floor(vv)
        if abs(u) > 0.035 and blade < -0.04 then
            T = T - groove(fr - 0.5, 0.11, 0.022)
        end
        local Ts = 0.07 + 0.06 * pillow(stem, 0.05)
        local region = 0
        if blade < 0 and blade <= stem then
            region = 1
        else
            T = max(T, Ts)
        end
        if stem < blade then T = Ts end
        return d, T, region
    end,
}

-- 福禄葫芦：大小双肚葫芦，顶上一枝叶蔓；俏色讲究「白葫芦绿叶」
D.gourd = {
    name = "福禄葫芦",
    short = "葫芦",
    mult = 1.3,
    tip = "叶要绿 · 葫芦要白",
    pair = "绿叶白葫芦",
    Eval = function(x, z)
        local low = sdCircle(x, z, 0.0, -0.30, 0.42)
        local up = sdCircle(x, z, 0.0, 0.26, 0.27)
        local body = smin(low, up, 0.14)
        local stem = sdCapsule(x, z, 0.0, 0.48, 0.05, 0.74, 0.055)
        local leaf = sdLeaf(x, z, 0.30, 0.52, 0.27, 0.15, -52, 0.03)
        local deco = min(stem, leaf)
        local d = smin(body, deco, 0.05)
        -- 浮雕：两个球肚 + 束腰，叶子压在肚上略高，叶脉一道
        local rl = len2(x, z + 0.30) / 0.42
        local ru = len2(x, z - 0.26) / 0.27
        local domeL = rl < 1 and sqrt(1.0 - rl * rl) or 0.0
        local domeU = ru < 1 and sqrt(1.0 - ru * ru) or 0.0
        local Tb = 0.03 + 0.13 * max(domeL, domeU * 0.92) * pillow(body, 0.05)
        local lu = frame(x, z, 0.30, 0.52, -52)
        local Tl = 0.11 + 0.05 * pillow(leaf, 0.07) - groove(lu, 0.022, 0.025)
        local Ts = 0.10 + 0.04 * pillow(stem, 0.05)
        local T, region
        if leaf < 0.0 or stem < 0.0 then
            T = leaf < stem and Tl or Ts
            region = 1
            if body < 0 then T = max(T, Tb + 0.02) end
        else
            T = Tb
            region = (body < 0) and 2 or 0
        end
        return d, T, region
    end,
}

-- 年年有余：一尾鲤鱼斜跃在荷叶上；俏色讲究「绿荷白鱼」
D.fish = {
    name = "年年有余",
    short = "鱼",
    mult = 1.45,
    tip = "荷叶要绿 · 鱼身要白",
    pair = "绿荷白鱼",
    Eval = function(x, z)
        local body = sdEllipse(x, z, 0.10, 0.14, 0.23, 0.50, 32)
        local tailA = sdLeaf(x, z, -0.24, -0.32, 0.16, 0.07, 72, 0)
        local tailB = sdLeaf(x, z, -0.10, -0.42, 0.16, 0.07, 12, 0)
        local fish = smin(body, min(tailA, tailB), 0.06)
        local ang = atan(z + 0.40, x + 0.12)
        local lotus = sdCircle(x, z, -0.12, -0.40, 0.40 + 0.025 * sin(ang * 9.0))
        local d = smin(fish, lotus, 0.04)
        -- 荷叶：低平 + 放射叶脉
        local lr = len2(x + 0.12, z + 0.40)
        local Tl = 0.03 + 0.04 * pillow(lotus, 0.12)
        local fan = (ang / (2 * PI)) * 11.0
        local frac = fan - floor(fan)
        if lr > 0.06 then Tl = Tl - groove(frac - 0.5, 0.10, 0.018) * smoothstep(0.05, 0.12, lr) end
        -- 鱼：隆起的身子 + 鳞纹 + 眼窝 + 背鳍线
        local u, v = frame(x, z, 0.10, 0.14, 32)
        local kr = len2(u / 0.23, v / 0.50)
        local Tf = 0.07 + 0.10 * (kr < 1 and sqrt(1.0 - kr * kr) or 0.0)
        local sc = (v * 9.0 + abs(u) * 6.0)
        local sf = sc - floor(sc)
        if v < 0.30 then Tf = Tf - groove(sf - 0.5, 0.16, 0.012) end
        Tf = Tf - groove(len2(u - 0.07, v - 0.36), 0.045, 0.03)
        Tf = Tf - groove(u + 0.0, 0.02, 0.018) * smoothstep(0.3, 0.1, abs(v - 0.05))
        local Tt = 0.07 + 0.04 * pillow(min(tailA, tailB), 0.04)
        local T, region
        if fish < 0.0 then
            T = (body < 0.0) and Tf or Tt
            region = 2
        else
            T = Tl
            region = (lotus < 0.0) and 1 or 0
        end
        return d, T, region
    end,
}

-- 节节高：双竹实心并立（底节承托 + 并竿相依凹槽 + 错落双棱竹节 + 斜叶搭桥）
D.bamboo = {
    name = "节节高",
    short = "竹",
    mult = 1.15,
    tip = "竹竿要绿",
    pair = "满绿竹",
    Eval = function(x, z)
        local sa = sdCapsule(x, z, -0.10, -0.74, -0.07, 0.72, 0.155)
        local sb = sdCapsule(x, z,  0.14, -0.70,  0.16, 0.44, 0.125)
        local base = sdEllipse(x, z, 0.02, -0.74, 0.24, 0.10, 0)
        local stalks = smin(smin(sa, sb, 0.03), base, 0.06)
        local lMid = sdLeaf(x, z, 0.06, 0.18, 0.22, 0.075, -54, 0.02)
        local l1 = sdLeaf(x, z, 0.29, 0.58, 0.23, 0.082, -48, 0.02)
        local l2 = sdLeaf(x, z, 0.35, 0.34, 0.21, 0.075, -82, 0.02)
        local l3 = sdLeaf(x, z, -0.22, 0.58, 0.20, 0.072, 46, -0.02)
        local leaves = min(min(l1, l2), min(l3, lMid))
        local d = smin(stalks, leaves, 0.045)
        -- 竹竿：圆柱截面 + 经典双棱竹节（节中凹 + 节侧微凸）
        local function stalkT(px, pz, ax, az, bx, bz, r, sd, phase)
            local t = (pz - az) / (bz - az)
            local cx = ax + (bx - ax) * max(0, min(1, t))
            local k = abs(px - cx) / r
            local h = 0.045 + 0.105 * (k < 1 and sqrt(1.0 - k * k) or 0.0)
            local nodes = (pz + 0.76 + (phase or 0)) / 0.31
            local nf = nodes - floor(nodes) - 0.5
            local m = smoothstep(0.0, -0.03, sd)
            h = h + (groove(nf - 0.095, 0.065, 0.018) + groove(nf + 0.095, 0.065, 0.018)) * m - groove(nf, 0.065, 0.036) * m
            return h
        end
        local Ta = stalkT(x, z, -0.10, -0.74, -0.07, 0.72, 0.155, sa, 0.0)
        local Tb = stalkT(x, z,  0.14, -0.70,  0.16, 0.44, 0.125, sb, 0.11)
        local Tstalk = (sa < sb) and Ta or Tb
        Tstalk = Tstalk - groove(abs(sa - sb), 0.055, 0.062) * smoothstep(0.04, -0.02, max(sa, sb) - 0.02)
        local T, region
        if lMid < 0.0 then
            local lu = frame(x, z, 0.06, 0.18, -54)
            local Tm = 0.13 + 0.03 * pillow(lMid, 0.04) - groove(lu, 0.018, 0.018)
            T = max(Tstalk + 0.018, Tm)
            region = 1
        elseif leaves < 0.0 and leaves < stalks then
            T = 0.11 + 0.035 * pillow(leaves, 0.045)
            region = 1
        else
            T = Tstalk
            region = (stalks < 0.0) and 1 or 0
        end
        return d, T, region
    end,
}

M.DESIGNS = D
M.ORDER = { "leaf", "bamboo", "gourd", "fish" }

-- ---------------------------------------------------------------------------
-- 摆位：place = { ox, oz, rot（度）, mirror（bool） }；雕件局部点 -> 题材坐标
-- ---------------------------------------------------------------------------
function M.DefaultPlace()
    return { ox = 0.0, oz = 0.0, rot = 0.0, mirror = false }
end

function M.ToDesign(place, x, z)
    local px, pz = x - (place.ox or 0), z - (place.oz or 0)
    local a = -(place.rot or 0) * PI / 180.0
    local c, s = cos(a), sin(a)
    local dx, dz = px * c - pz * s, px * s + pz * c
    if place.mirror then dx = -dx end
    return dx, dz
end

function M.FromDesign(place, dx, dz)
    if place.mirror then dx = -dx end
    local a = (place.rot or 0) * PI / 180.0
    local c, s = cos(a), sin(a)
    return dx * c - dz * s + (place.ox or 0), dx * s + dz * c + (place.oz or 0)
end

function M.ClampPlace(place)
    place.ox = max(-M.MAX_OFF, min(M.MAX_OFF, place.ox or 0))
    place.oz = max(-M.MAX_OFF, min(M.MAX_OFF, place.oz or 0))
    place.rot = max(-M.MAX_ROT, min(M.MAX_ROT, place.rot or 0))
    return place
end

--- 局部点处的题材取值：d, T, region（T 已夹在料坯厚度内）
function M.EvalAt(id, place, x, z)
    local def = D[id] or D.leaf
    local dx, dz = M.ToDesign(place, x, z)
    local d, T, region = def.Eval(dx, dz)
    T = max(M.FLOOR, min(M.TOP - 0.01, T))
    return d, T, region
end

-- ---------------------------------------------------------------------------
-- 俏色与料况评估：greenAt(x, z) / cottonAt(x, z) 返回雕件局部点处的色与棉
-- ---------------------------------------------------------------------------
function M.QiaoseWord(q)
    if q >= 0.72 then return "巧色天成" end
    if q >= 0.50 then return "俏色得宜" end
    if q >= 0.28 then return "色随形走" end
    return "色不随形"
end

function M.Evaluate(id, place, greenAt, cottonAt, step)
    step = step or 0.06
    local gK, nK, gW, nW, gAll, nAll, cot, gMax = 0.0, 0, 0.0, 0, 0.0, 0, 0.0, 0.0
    local x = -M.HX + step * 0.5
    while x < M.HX do
        local z = -M.HZ + step * 0.5
        while z < M.HZ do
            local d, _, region = M.EvalAt(id, place, x, z)
            if d < -0.01 then
                local g = greenAt(x, z)
                nAll = nAll + 1
                gAll = gAll + g
                if cottonAt then cot = cot + cottonAt(x, z) end
                if region == 1 then
                    gK = gK + g; nK = nK + 1
                    if g > gMax then gMax = g end
                elseif region == 2 then
                    gW = gW + g; nW = nW + 1
                end
            end
            z = z + step
        end
        x = x + step
    end
    local mK = nK > 0 and gK / nK or 0.0
    local mW = nW > 0 and gW / nW or 0.0
    local q
    if nW > 0 then
        -- 双色题材：该绿处绿、该白处白
        q = mK * 1.25 - mW * 1.1 + 0.08
    else
        q = mK * 1.25
    end
    q = max(0.0, min(1.0, q))
    return {
        q = q,
        word = M.QiaoseWord(q),
        green = mK,
        greenMax = gMax,
        white = 1.0 - mW,
        greenAll = nAll > 0 and gAll / nAll or 0.0,
        cotton = nAll > 0 and cot / nAll or 0.0,
        hasWhite = nW > 0,
    }
end

--- 俏色带来的价格倍率
function M.QiaoseMul(q)
    return 0.75 + 1.25 * (q ^ 1.3)
end

-- ---------------------------------------------------------------------------
-- 轮廓提取（Marching Squares + 线段串联成闭环），用于 2D 图标与构思墨线
-- field(x, z) 返回标量，0 等值线为边界；返回 { {x1,z1,x2,z2,...}, ... }（题材坐标）
-- ---------------------------------------------------------------------------
local function traceLoops(field, x0, z0, x1, z1, nx, nz)
    local dx, dz = (x1 - x0) / nx, (z1 - z0) / nz
    local V = {}
    for j = 0, nz do
        V[j] = {}
        for i = 0, nx do
            V[j][i] = field(x0 + i * dx, z0 + j * dz)
        end
    end
    local function lerpPt(ia, ja, ib, jb)
        local va, vb = V[ja][ia], V[jb][ib]
        local t = va / (va - vb)
        return x0 + (ia + (ib - ia) * t) * dx, z0 + (ja + (jb - ja) * t) * dz
    end
    local segs = {}
    for j = 0, nz - 1 do
        for i = 0, nx - 1 do
            local a, b, c, d = V[j][i], V[j][i + 1], V[j + 1][i + 1], V[j + 1][i]
            local idx = (a < 0 and 1 or 0) + (b < 0 and 2 or 0) + (c < 0 and 4 or 0) + (d < 0 and 8 or 0)
            if idx ~= 0 and idx ~= 15 then
                local e = {}
                if (a < 0) ~= (b < 0) then e[#e + 1] = { lerpPt(i, j, i + 1, j) } end
                if (b < 0) ~= (c < 0) then e[#e + 1] = { lerpPt(i + 1, j, i + 1, j + 1) } end
                if (c < 0) ~= (d < 0) then e[#e + 1] = { lerpPt(i + 1, j + 1, i, j + 1) } end
                if (d < 0) ~= (a < 0) then e[#e + 1] = { lerpPt(i, j + 1, i, j) } end
                if #e == 2 then
                    segs[#segs + 1] = { e[1][1], e[1][2], e[2][1], e[2][2] }
                elseif #e == 4 then
                    segs[#segs + 1] = { e[1][1], e[1][2], e[2][1], e[2][2] }
                    segs[#segs + 1] = { e[3][1], e[3][2], e[4][1], e[4][2] }
                end
            end
        end
    end
    -- 端点串联
    local function key(x, z) return floor(x * 4000 + 0.5) .. ":" .. floor(z * 4000 + 0.5) end
    local byEnd = {}
    for si, s in ipairs(segs) do
        local k1, k2 = key(s[1], s[2]), key(s[3], s[4])
        byEnd[k1] = byEnd[k1] or {}
        byEnd[k2] = byEnd[k2] or {}
        table.insert(byEnd[k1], si)
        table.insert(byEnd[k2], si)
    end
    local used = {}
    local loops = {}
    for si, s in ipairs(segs) do
        if not used[si] then
            used[si] = true
            local pts = { s[1], s[2], s[3], s[4] }
            local cx, cz = s[3], s[4]
            local guard = 0
            while guard < 4000 do
                guard = guard + 1
                local nextSi = nil
                for _, cand in ipairs(byEnd[key(cx, cz)] or {}) do
                    if not used[cand] then nextSi = cand; break end
                end
                if not nextSi then break end
                used[nextSi] = true
                local t = segs[nextSi]
                if key(t[1], t[2]) == key(cx, cz) then
                    cx, cz = t[3], t[4]
                else
                    cx, cz = t[1], t[2]
                end
                pts[#pts + 1] = cx
                pts[#pts + 1] = cz
            end
            if #pts >= 8 then loops[#loops + 1] = pts end
        end
    end
    return loops
end
M.TraceLoops = traceLoops

local outlineCache = {}
--- 题材外形轮廓（题材坐标）
function M.OutlineLoops(id)
    if outlineCache[id] then return outlineCache[id] end
    local def = D[id] or D.leaf
    local loops = traceLoops(function(x, z)
        local d = def.Eval(x, z)
        return d
    end, -0.70, -0.95, 0.70, 0.95, 42, 57)
    outlineCache[id] = loops
    return loops
end

local regionCache = {}
--- 俏色分区轮廓：which = 1（要绿）/ 2（要白）
function M.RegionLoops(id, which)
    local ck = id .. ":" .. which
    if regionCache[ck] then return regionCache[ck] end
    local def = D[id] or D.leaf
    local loops = traceLoops(function(x, z)
        local d, _, region = def.Eval(x, z)
        if d >= 0 then return 1.0 end
        return region == which and -1.0 or 1.0
    end, -0.70, -0.95, 0.70, 0.95, 42, 57)
    regionCache[ck] = loops
    return loops
end

--- 浮雕细节墨线（目标高度的等高线，题材坐标）
local inkCache = {}
function M.InkLoops(id)
    if inkCache[id] then return inkCache[id] end
    local def = D[id] or D.leaf
    local all = {}
    for _, lv in ipairs({ 0.06, 0.10, 0.13 }) do
        local loops = traceLoops(function(x, z)
            local d, T = def.Eval(x, z)
            if d >= 0 then return 1.0 end
            return lv - T
        end, -0.70, -0.95, 0.70, 0.95, 56, 76)
        for _, l in ipairs(loops) do all[#all + 1] = l end
    end
    inkCache[id] = all
    return all
end

--- 连通性审计：在料坯内统计四邻域连通块数量，确保无悬空断离碎块
function M.CountComponents(id, place, nx, nz)
    place = place or M.DefaultPlace()
    nx = nx or 60
    nz = nz or 80
    local gx, gz = M.HX + 0.05, M.HZ + 0.05
    local vw = nx + 1
    local slabR = 0.12
    local inside = {}
    for j = 0, nz do
        local z = -gz + j / nz * (2.0 * gz)
        for i = 0, nx do
            local x = -gx + i / nx * (2.0 * gx)
            local qx, qz = abs(x) - M.HX + slabR, abs(z) - M.HZ + slabR
            local mx, mz = max(qx, 0.0), max(qz, 0.0)
            local slab = sqrt(mx * mx + mz * mz) + min(max(qx, qz), 0.0) - slabR
            local d = M.EvalAt(id, place, x, z)
            inside[j * vw + i + 1] = (max(d, slab) < 0.0)
        end
    end
    local vis = {}
    local sizes = {}
    for k = 1, vw * (nz + 1) do
        if inside[k] and not vis[k] then
            vis[k] = true
            local q = { k }
            local head, tail = 1, 1
            while head <= tail do
                local cur = q[head]
                head = head + 1
                local idx0 = cur - 1
                local i = idx0 % vw
                local j = floor(idx0 / vw)
                if i > 0 then
                    local nb = cur - 1
                    if inside[nb] and not vis[nb] then vis[nb] = true; tail = tail + 1; q[tail] = nb end
                end
                if i < nx then
                    local nb = cur + 1
                    if inside[nb] and not vis[nb] then vis[nb] = true; tail = tail + 1; q[tail] = nb end
                end
                if j > 0 then
                    local nb = cur - vw
                    if inside[nb] and not vis[nb] then vis[nb] = true; tail = tail + 1; q[tail] = nb end
                end
                if j < nz then
                    local nb = cur + vw
                    if inside[nb] and not vis[nb] then vis[nb] = true; tail = tail + 1; q[tail] = nb end
                end
            end
            sizes[#sizes + 1] = tail
        end
    end
    table.sort(sizes, function(a, b) return a > b end)
    return #sizes, sizes
end

--- 成品命名
function M.PieceName(rec)
    local def = D[rec.design or "leaf"] or D.leaf
    return def.name
end

return M
