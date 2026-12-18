-- 切工库与原石晶形：与 web-demo/src/gem/cuts.js 数学一致
local Poly = require("Gem/Poly")

local M = {}

local sin, cos, tan, rad, PI = math.sin, math.cos, math.tan, math.rad, math.pi
local V = Poly.V3

local function az(phi, r, y)
    return V(r * cos(phi), y, r * sin(phi))
end

-- ---------------------------------------------------------------------------
-- 圆形明亮式（57+ 面，R=1）
-- ---------------------------------------------------------------------------
function M.RoundBrilliant(o)
    o = o or {}
    local p = {
        table = o.table or 0.56,
        crown = o.crown or 34.5,
        pavilion = o.pavilion or 40.8,
        girdle = o.girdle or 0.028,
        star = o.star or 0.5,
        lower = o.lower or 0.78,
        girdleN = o.girdleN or 32,
    }
    local R, g = 1.0, p.girdle
    local b = rad(p.crown)
    local gm = rad(p.pavilion)
    local rt = p.table
    local yt = g + (R - rt) * tan(b)
    local c22 = cos(rad(22.5))
    local planes = {}
    local O = V(0, 0, 0)

    local function pushPlane(pl, tier)
        pl.tier = tier
        planes[#planes + 1] = pl
    end

    -- 腰棱
    for i = 0, p.girdleN - 1 do
        local phi = (i + 0.5) / p.girdleN * PI * 2.0
        pushPlane(Poly.Plane(V(cos(phi), 0, sin(phi)), R), "girdle")
    end

    -- 亭部主刻面
    local dP = sin(gm) * R + cos(gm) * g
    for k = 0, 7 do
        local phi = rad(k * 45)
        local n = V(sin(gm) * cos(phi), -cos(gm), sin(gm) * sin(phi))
        planes[#planes + 1] = { n = n, d = dP, tier = "pav_main" }
    end

    -- 下腰面
    local rl = R * (1.0 - p.lower)
    for k = 0, 7 do
        local phi = rad(k * 45)
        local ph2 = phi + rad(22.5)
        local yl = (sin(gm) * rl * c22 - dP) / cos(gm)
        local L = az(ph2, rl, yl)
        local G0 = az(phi, R, -g)
        local G1 = az(ph2, R, -g)
        local G2 = az(phi + rad(45), R, -g)
        pushPlane(Poly.PlaneFrom3(L, G0, G1, O), "pav_lower")
        pushPlane(Poly.PlaneFrom3(L, G1, G2, O), "pav_lower")
    end

    -- 台面
    planes[#planes + 1] = { n = V(0, 1, 0), d = yt, tier = "table" }

    -- 冠部主刻面
    local dC = sin(b) * R + cos(b) * g
    for k = 0, 7 do
        local phi = rad(k * 45)
        planes[#planes + 1] = { n = V(sin(b) * cos(phi), cos(b), sin(b) * sin(phi)), d = dC, tier = "crown_main" }
    end

    -- 星刻面 + 上腰面
    local rtm = rt * c22
    local rs = rtm + p.star * (R - rtm)
    local ys = (dC - sin(b) * rs * c22) / cos(b)
    local stars, uppers = {}, {}
    for k = 0, 7 do
        local phi = rad(k * 45)
        local ph2 = phi + rad(22.5)
        local T0 = az(phi, rt, yt)
        local T1 = az(phi + rad(45), rt, yt)
        local S = az(ph2, rs, ys)
        local st = Poly.PlaneFrom3(T0, T1, S, O)
        st.tier = "star"
        stars[#stars + 1] = st

        local G0 = az(phi, R, g)
        local G1 = az(ph2, R, g)
        local G2 = az(phi + rad(45), R, g)
        local u1 = Poly.PlaneFrom3(S, G0, G1, O)
        u1.tier = "crown_upper"
        local u2 = Poly.PlaneFrom3(S, G1, G2, O)
        u2.tier = "crown_upper"
        uppers[#uppers + 1] = u1
        uppers[#uppers + 1] = u2
    end
    for _, st in ipairs(stars) do planes[#planes + 1] = st end
    for _, up in ipairs(uppers) do planes[#planes + 1] = up end

    return {
        id = "round",
        name = "圆形明亮式",
        planes = planes,
        params = p,
        tiers = { "girdle", "pav_main", "pav_lower", "table", "crown_main", "star", "crown_upper" },
    }
end

function M.OvalBrilliant(o)
    o = o or {}
    local merged = { table = 0.55, crown = 35, pavilion = 41.2 }
    for k, v in pairs(o) do merged[k] = v end
    local c = M.RoundBrilliant(merged)
    local m = Poly.MatScale(1.0, 1.0, 0.74)
    c.id = "oval"
    c.name = "椭圆形"
    c.planes = Poly.TransformPlanes(c.planes, m)
    return c
end

function M.StepCut(o)
    o = o or {}
    local p = {
        a = o.a or 1.0,
        b = o.b or 0.72,
        corner = o.corner or 0.24,
        girdle = o.girdle or 0.026,
        crown = o.crown or { { ang = 50, w = 0.09 }, { ang = 38, w = 0.085 }, { ang = 27, w = 0.075 } },
        pav = o.pav or { { ang = 58, w = 0.13 }, { ang = 49, w = 0.15 }, { ang = 41, w = 1.0 } },
        id = o.id or "emerald",
        name = o.name or "祖母绿形",
    }
    local s2 = math.sqrt(0.5)
    local diag = (p.a + p.b - p.corner) * s2
    local dirs = {
        { V(1, 0, 0), p.a },
        { V(s2, 0, s2), diag },
        { V(0, 0, 1), p.b },
        { V(-s2, 0, s2), diag },
        { V(-1, 0, 0), p.a },
        { V(-s2, 0, -s2), diag },
        { V(0, 0, -1), p.b },
        { V(s2, 0, -s2), diag },
    }
    local planes = {}
    local g = p.girdle
    for _, item in ipairs(dirs) do
        planes[#planes + 1] = { n = Poly.Clone3(item[1]), d = item[2], tier = "girdle" }
    end

    local inset, y = 0.0, -g
    for i, t in ipairs(p.pav) do
        local th = rad(t.ang)
        for _, item in ipairs(dirs) do
            local u, d = item[1], item[2]
            local n = V(sin(th) * u.x, -cos(th), sin(th) * u.z)
            local P = V(u.x * (d - inset), y, u.z * (d - inset))
            planes[#planes + 1] = { n = n, d = Poly.Dot3(n, P), tier = "pav" .. i }
        end
        inset = inset + t.w
        y = y - t.w * tan(th)
    end

    inset, y = 0.0, g
    local crownTiers = {}
    for i, t in ipairs(p.crown) do
        local th = rad(t.ang)
        for _, item in ipairs(dirs) do
            local u, d = item[1], item[2]
            local n = V(sin(th) * u.x, cos(th), sin(th) * u.z)
            local P = V(u.x * (d - inset), y, u.z * (d - inset))
            crownTiers[#crownTiers + 1] = { n = n, d = Poly.Dot3(n, P), tier = "crown" .. i }
        end
        inset = inset + t.w
        y = y + t.w * tan(th)
    end
    planes[#planes + 1] = { n = V(0, 1, 0), d = y, tier = "table" }
    for _, pl in ipairs(crownTiers) do planes[#planes + 1] = pl end

    return {
        id = p.id,
        name = p.name,
        planes = planes,
        params = p,
        tiers = { "girdle", "pav1", "pav2", "pav3", "table", "crown1", "crown2", "crown3" },
    }
end

function M.EmeraldCut(o)
    return M.StepCut(o)
end

function M.AsscherCut(o)
    o = o or {}
    local merged = {
        a = 1.0, b = 1.0, corner = 0.42,
        id = "asscher", name = "阿斯切形",
        crown = { { ang = 48, w = 0.1 }, { ang = 36, w = 0.09 }, { ang = 26, w = 0.08 } },
        pav = { { ang = 56, w = 0.15 }, { ang = 48, w = 0.17 }, { ang = 41, w = 1.0 } },
    }
    for k, v in pairs(o) do merged[k] = v end
    return M.StepCut(merged)
end

function M.PrincessCut(o)
    o = o or {}
    local p = {
        girdle = o.girdle or 0.024,
        crownAng = o.crownAng or 36,
        table = o.table or 0.7,
    }
    local planes = {}
    local g = p.girdle
    local dirs = { V(1, 0, 0), V(0, 0, 1), V(-1, 0, 0), V(0, 0, -1) }
    for _, u in ipairs(dirs) do
        planes[#planes + 1] = { n = Poly.Clone3(u), d = 1.0, tier = "girdle" }
    end
    local s2 = math.sqrt(0.5)
    for _, u in ipairs({ V(s2, 0, s2), V(-s2, 0, s2), V(-s2, 0, -s2), V(s2, 0, -s2) }) do
        planes[#planes + 1] = { n = u, d = 1.36, tier = "girdle" }
    end

    local pavA = { { 64, 0.0 }, { 54, 0.16 }, { 43, 0.4 } }
    local py, pIns, pAng = -g, 0.0, 64.0
    local upY = V(0, 1, 0)
    for i, item in ipairs(pavA) do
        local ang, ins = item[1], item[2]
        local th = rad(ang)
        py = py - (ins - pIns) * tan(rad(pAng))
        pIns, pAng = ins, ang
        for _, u in ipairs(dirs) do
            for _, tw in ipairs({ -14, 14 }) do
                local r = Poly.ApplyAxisAngle(u, upY, rad(tw))
                local n = V(sin(th) * r.x, -cos(th), sin(th) * r.z)
                local P = V(u.x * (1.0 - ins), py + 0.004 * (i - 1), u.z * (1.0 - ins))
                planes[#planes + 1] = { n = n, d = Poly.Dot3(n, P), tier = "pav" .. i }
            end
        end
    end

    local th = rad(p.crownAng)
    local yt = g + (1.0 - p.table) * tan(th)
    planes[#planes + 1] = { n = V(0, 1, 0), d = yt, tier = "table" }
    for _, u in ipairs(dirs) do
        local n = V(sin(th) * u.x, cos(th), sin(th) * u.z)
        local P1 = V(u.x, g, u.z)
        planes[#planes + 1] = { n = n, d = Poly.Dot3(n, P1), tier = "crown1" }
        for _, tw in ipairs({ -30, 30 }) do
            local r = Poly.ApplyAxisAngle(u, upY, rad(tw))
            local th2 = rad(p.crownAng + 6)
            local n2 = V(sin(th2) * r.x, cos(th2), sin(th2) * r.z)
            local P2 = V(u.x * 0.98, g, u.z * 0.98)
            planes[#planes + 1] = { n = n2, d = Poly.Dot3(n2, P2) + 0.004, tier = "crown2" }
        end
    end

    return {
        id = "princess",
        name = "公主方",
        planes = planes,
        params = p,
        tiers = { "girdle", "pav1", "pav2", "pav3", "table", "crown1", "crown2" },
    }
end

function M.CabochonCut(o)
    o = o or {}
    local p = {
        girdle = o.girdle or 0.06,
        scaleZ = o.scaleZ or 0.78,
    }
    local planes = {}
    local R, g = 1.0, p.girdle
    planes[#planes + 1] = { n = V(0, -1, 0), d = g, tier = "girdle" }
    for i = 0, 15 do
        local a = (i / 16) * PI * 2.0
        planes[#planes + 1] = { n = V(cos(a), 0, sin(a)), d = R, tier = "girdle" }
    end
    local th1 = rad(54)
    local d1 = sin(th1) * R + cos(th1) * g
    for i = 0, 15 do
        local a = (i / 16) * PI * 2.0
        planes[#planes + 1] = { n = V(sin(th1) * cos(a), cos(th1), sin(th1) * sin(a)), d = d1, tier = "dome_low" }
    end
    local th2 = rad(28)
    local d2 = sin(th2) * 0.62 + cos(th2) * 0.44
    for i = 0, 11 do
        local a = (i / 12) * PI * 2.0
        planes[#planes + 1] = { n = V(sin(th2) * cos(a), cos(th2), sin(th2) * sin(a)), d = d2, tier = "dome_mid" }
    end
    planes[#planes + 1] = { n = V(0, 1, 0), d = 0.62, tier = "dome_top" }

    local m = Poly.MatScale(1.0, 1.0, p.scaleZ)
    return {
        id = "cabochon",
        name = "高拱素面",
        planes = Poly.TransformPlanes(planes, m),
        params = p,
        tiers = { "girdle", "dome_low", "dome_mid", "dome_top" },
    }
end

M.CUTS = {
    round = { make = M.RoundBrilliant, name = "圆形明亮", note = "火彩最盛", yieldHint = "损耗大" },
    oval = { make = M.OvalBrilliant, name = "椭圆", note = "显大", yieldHint = "损耗中" },
    emerald = { make = M.EmeraldCut, name = "祖母绿", note = "显色显净", yieldHint = "保重高" },
    princess = { make = M.PrincessCut, name = "公主方", note = "锋利明亮", yieldHint = "保重中" },
    cabochon = { make = M.CabochonCut, name = "高拱素面", note = "激星光猫眼", yieldHint = "保重极高" },
}

-- 真实宝石学权衡与工艺熟练度参数
M.CUT_SPECS = {
    round = {
        priceMul = 1.32, dispBonus = 0.14, colorBonus = 0.04, clarityWeight = 0.90,
        difficulty = 3, sweetMul = 0.78, baseRisk = 32,
        tag = "火彩溢价最高 · 极考技艺",
    },
    princess = {
        priceMul = 1.18, dispBonus = 0.08, colorBonus = 0.06, clarityWeight = 1.00,
        difficulty = 2, sweetMul = 0.90, baseRisk = 18,
        tag = "四角锋锐高亮 · 中高熟练度佳",
    },
    oval = {
        priceMul = 1.12, dispBonus = 0.04, colorBonus = 0.08, clarityWeight = 0.92,
        difficulty = 2, sweetMul = 0.95, baseRisk = 14,
        tag = "显台面显大 · 容瑕均衡",
    },
    emerald = {
        priceMul = 0.92, dispBonus = 0.00, colorBonus = 0.16, clarityWeight = 1.48,
        difficulty = 1, sweetMul = 1.12, baseRisk = 6,
        tag = "保重最高 · 净差露瑕 · 极稳妥",
    },
    cabochon = {
        priceMul = 0.88, dispBonus = 0.00, colorBonus = 0.14, clarityWeight = 0.62,
        difficulty = 1, sweetMul = 1.18, baseRisk = 4,
        tag = "素面保重 · 激星光猫眼",
    },
}

M.TIER_NAMES = {
    girdle = "腰棱",
    pav_main = "亭部主面",
    pav_lower = "下腰面",
    table = "台面",
    crown_main = "冠部主面",
    star = "星刻面",
    crown_upper = "上腰面",
    pav1 = "亭部一级",
    pav2 = "亭部二级",
    pav3 = "亭部三级",
    crown1 = "冠部一级",
    crown2 = "冠部二级",
    crown3 = "冠部三级",
    dome_low = "下弧面",
    dome_mid = "上弧面",
    dome_top = "穹顶",
}

function M.NormalizeCut(cut)
    local poly = Poly.BuildPolytope(cut.planes)
    local b = Poly.BoundsOf(poly)
    local c = b.center
    local m = Poly.MatTranslation(-c.x, -c.y, -c.z)
    local out = {}
    for k, val in pairs(cut) do out[k] = val end
    out.planes = Poly.TransformPlanes(cut.planes, m)
    out.size = b.size
    return out
end

function M.CrystalHabit(kind, rnd)
    rnd = rnd or math.random
    local function jit(a) return 1.0 + (rnd() - 0.5) * a end
    local planes = {}
    local function push(n, d, tier)
        local pl = Poly.Plane(n, d, tier or "xtal")
        planes[#planes + 1] = pl
    end

    if kind == "octahedron" then
        for _, sx in ipairs({ -1, 1 }) do
            for _, sy in ipairs({ -1, 1 }) do
                for _, sz in ipairs({ -1, 1 }) do
                    push(V(sx, sy * 1.05, sz), 1.0 * jit(0.16))
                end
            end
        end
        local axes = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }
        for _, ax in ipairs(axes) do
            push(V(ax[1], ax[2], ax[3]), 0.86 * jit(0.12))
        end
    elseif kind == "hexprism" then
        local h = 1.05 * jit(0.2)
        for k = 0, 5 do
            local a = rad(k * 60)
            push(V(cos(a), 0, sin(a)), 0.62 * jit(0.1))
        end
        push(V(0, 1, 0), h)
        push(V(0, -1, 0), h * jit(0.2))
        for k = 0, 5 do
            local a = rad(k * 60 + 30)
            push(V(cos(a) * 0.9, 1.4, sin(a) * 0.9), h * 0.98)
        end
    elseif kind == "barrel" then
        for k = 0, 5 do
            local a = rad(k * 60)
            push(V(cos(a), 0, sin(a)), 0.7 * jit(0.1))
        end
        for k = 0, 5 do
            local a = rad(k * 60)
            push(V(cos(a), 0.32, sin(a)), 0.76 * jit(0.08))
            push(V(cos(a), -0.32, sin(a)), 0.76 * jit(0.08))
        end
        push(V(0, 1, 0), 0.9 * jit(0.15))
        push(V(0, -1, 0), 0.9 * jit(0.15))
    elseif kind == "dodeca" then
        local vs = {
            { 1, 1, 0 }, { 1, -1, 0 }, { -1, 1, 0 }, { -1, -1, 0 },
            { 1, 0, 1 }, { 1, 0, -1 }, { -1, 0, 1 }, { -1, 0, -1 },
            { 0, 1, 1 }, { 0, 1, -1 }, { 0, -1, 1 }, { 0, -1, -1 },
        }
        for _, v in ipairs(vs) do
            push(V(v[1], v[2], v[3]), 0.9 * jit(0.12))
        end
    elseif kind == "quartz" then
        for k = 0, 5 do
            local a = rad(k * 60)
            push(V(cos(a), 0, sin(a)), 0.55 * jit(0.14))
        end
        for k = 0, 5 do
            local a = rad(k * 60)
            push(V(cos(a), 0.75, sin(a)), 0.85 * ((k % 2 ~= 0) and 1.04 or 0.98) * jit(0.06))
        end
        push(V((rnd() - 0.5) * 0.4, -1, (rnd() - 0.5) * 0.4), 0.9 * jit(0.2))
    else
        for _ = 1, 14 do
            local n = Poly.Norm3(V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5))
            push(n, 0.8 * jit(0.3))
        end
    end

    return planes
end

local ROUGH_AXES = {
    s1x1 = { 0.92, 0.88, 0.90, false },
    s1x2 = { 0.72, 1.32, 0.74, false },
    s1x3 = { 0.64, 1.56, 0.68, false },
    s2x2 = { 1.06, 0.96, 1.02, false },
    sL3  = { 1.04, 0.98, 0.96, true },
    s2x3 = { 0.98, 1.34, 0.96, false },
}

-- 不规则天然矿物原晶：剥开岩壳后呈现磨砂粗粝、解理起伏且贴合占格形态的毛坯（13~17 面）
function M.NaturalRough(habit, shapeId, rnd)
    rnd = rnd or math.random
    local ax = ROUGH_AXES[shapeId] or ROUGH_AXES.s2x2
    local sx, sy, sz, hasNotch = ax[1], ax[2], ax[3], ax[4]

    local function jit(a) return 1.0 + (rnd() - 0.5) * a end
    local function buildAttempt(tightness)
        local planes = {}
        local function push(nx, ny, nz, d)
            planes[#planes + 1] = Poly.Plane(V(nx, ny, nz), d, "xtal")
        end

        -- 6~7 道歪斜柱面/围岩解理面，保留晶系倾向但打破规整对称
        local sideN = (habit == "hexprism" or habit == "quartz" or habit == "barrel") and 6 or 7
        local basePhi = rnd() * 6.28318
        for k = 0, sideN - 1 do
            local a = basePhi + k * (6.28318 / sideN) + (rnd() - 0.5) * 0.34
            local tilt = (rnd() - 0.5) * 0.42
            local d = (0.70 + (rnd() - 0.5) * 0.22) * tightness
            push(cos(a), tilt, sin(a), d)
        end

        -- 顶底天然断口（不平齐）
        push((rnd() - 0.5) * 0.42, 1.0, (rnd() - 0.5) * 0.42, (0.76 + (rnd() - 0.5) * 0.16) * tightness)
        push((rnd() - 0.5) * 0.46, -1.0, (rnd() - 0.5) * 0.46, (0.74 + (rnd() - 0.5) * 0.16) * tightness)

        -- 4 道斜向解理断茬，形成凹凸错落的原始晶棱
        for _ = 1, 4 do
            local theta = rnd() * 6.28318
            local py = (rnd() < 0.5 and 1 or -1) * (0.48 + rnd() * 0.42)
            local d = (0.78 + rnd() * 0.18) * tightness
            push(cos(theta) * 0.85, py, sin(theta) * 0.85, d)
        end

        -- 崩角料（sL3）：右上角追加一道较大的斜向崩缺面，与矿壁/背包缺角一致
        if hasNotch then
            push(0.68 + (rnd() - 0.5) * 0.12, 0.56 + (rnd() - 0.5) * 0.12, 0.34, 0.58 * tightness)
        end

        local scaled = Poly.TransformPlanes(planes, Poly.Mat4Scale(sx, sy, sz))
        local poly = Poly.BuildPolytope(scaled)
        local vol = Poly.VolumeOf(poly)
        if #poly.faces >= 6 and vol >= 0.08 then
            local b = Poly.BoundsOf(poly)
            local c = b.center
            return Poly.TransformPlanes(scaled, Poly.MatTranslation(-c.x, -c.y, -c.z))
        end
        return nil
    end

    local out = buildAttempt(1.0) or buildAttempt(1.08)
    if out then return out end

    -- 安全兜底：12 面微扰八面体+轴面，确保永远合法闭合
    local fallback = {}
    local dirs = {
        { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 },
        { 0.7, 0.7, 0.3 }, { -0.7, 0.6, -0.4 }, { 0.5, -0.7, 0.5 }, { -0.6, -0.6, -0.5 },
    }
    for _, dv in ipairs(dirs) do
        fallback[#fallback + 1] = Poly.Plane(V(dv[1], dv[2], dv[3]), 0.82 * jit(0.14), "xtal")
    end
    return Poly.TransformPlanes(fallback, Poly.Mat4Scale(sx, sy, sz))
end

M.HABIT_OF = {
    diamond = "octahedron",
    spinel = "octahedron",
    ruby = "barrel",
    sapphire = "barrel",
    emerald = "hexprism",
    aquamarine = "hexprism",
    amethyst = "quartz",
    citrine = "quartz",
    demantoid = "dodeca",
    garnet = "dodeca",
    peridot = "dodeca",
    tanzanite = "barrel",
    tourmaline = "hexprism",
    phosphophyllite = "hexprism",
    grandidierite = "hexprism",
    taaffeite = "barrel",
    painite = "hexprism",
}

return M
