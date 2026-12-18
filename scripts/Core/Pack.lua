-- 网格背包系统：原石真实占格形状、碰撞检测、1kg碎矿克重叠加与自动排布
local Species = require("Data/Species")
local JadeData = require("Data/JadeData")
local MetalData = require("Data/MetalData")
local FossilData = require("Data/FossilData")
local Rough = require("Gem/Rough")

local M = {}

local floor, max, min, sqrt = math.floor, math.max, math.min, math.sqrt
M.ORE_STACK_MAX_G = MetalData.ORE_STACK_MAX_G or 1000
M.OreWeightG = MetalData.OreWeightG
M.FormatWeight = MetalData.FormatWeight

-- 0° 基准占格（相对左上角 0-based {dx, dy}）
M.SHAPES = {
    s1x1 = { name = "小粒", cells = { { 0, 0 } } },
    s1x2 = { name = "晶柱", cells = { { 0, 0 }, { 0, 1 } } },
    s1x3 = { name = "长脉", cells = { { 0, 0 }, { 0, 1 }, { 0, 2 } } },
    s2x2 = { name = "厚块", cells = { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } },
    s2x3 = { name = "巨料", cells = { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 }, { 0, 2 }, { 1, 2 } } },
    sL3  = { name = "崩角料", cells = { { 0, 0 }, { 0, 1 }, { 1, 1 } } },
}

-- 背包占格 -> 矿壁/剥岩/切石 3D 统一比例真源
M.SHAPE_3D = {
    s1x1 = { ax = 0.72, ay = 0.68, az = 0.70, notch = false, rad = 0.31, cryScale = 0.78 },
    s2x2 = { ax = 1.06, ay = 0.94, az = 1.00, notch = false, rad = 0.44, cryScale = 1.00 },
    s1x2 = { ax = 0.66, ay = 1.12, az = 0.68, notch = false, rad = 0.37, cryScale = 0.84 },
    sL3  = { ax = 1.04, ay = 0.98, az = 0.96, notch = true,  rad = 0.41, cryScale = 0.88 },
    s1x3 = { ax = 0.56, ay = 1.24, az = 0.60, notch = false, rad = 0.40, cryScale = 0.82 },
    s2x3 = { ax = 0.94, ay = 1.22, az = 0.92, notch = false, rad = 0.48, cryScale = 1.04 },
}

function M.Shape3D(shapeId)
    return M.SHAPE_3D[shapeId] or M.SHAPE_3D.s2x2
end

-- 柔和自然崩角凹缺：以右上角外侧球形凹面平滑削去一角，过渡圆润无机械直角
function M.CornerNotch(ex, ey)
    local dx = ex - 0.74
    local dy = ey - 0.74
    local dist = sqrt(dx * dx + dy * dy)
    local r = 0.86
    if dist >= r then return 0 end
    local t = 1.0 - dist / r
    return t * t * (3.0 - 2.0 * t) * 0.68
end

local MATRIX_SHORT = {
    geode = "彩宝·晶洞料",
    pegmatite = "彩宝·伟晶料",
    schist = "彩宝·片岩料",
    marble = "彩宝·灰岩料",
    serpentine = "彩宝·蛇纹料",
    kimberlite = "彩宝·角砾料",
}

local MATRIX_SUSPECT = {
    geode = "疑似紫水晶/黑欧泊",
    pegmatite = "疑似海蓝宝/托帕/碧玺",
    schist = "疑似祖母绿/坦桑/石榴",
    marble = "疑似红蓝宝/尖晶/帕帕",
    serpentine = "疑似翠榴石 · 高火彩",
    kimberlite = "疑似钻石 · 角砾母岩",
}

local MATRIX_GLOW = {
    geode = { 0.62, 0.42, 0.78 },
    pegmatite = { 0.56, 0.78, 0.88 },
    schist = { 0.28, 0.66, 0.44 },
    marble = { 0.82, 0.34, 0.48 },
    serpentine = { 0.36, 0.72, 0.28 },
    kimberlite = { 0.82, 0.88, 0.96 },
}

M.CATEGORY_COLOR = {
    jade = { 64, 198, 134, 240 },
    gem = { 196, 118, 224, 240 },
    crystal = { 116, 212, 244, 240 },
    ore = { 236, 194, 88, 240 },
    curio = { 255, 216, 112, 240 },
    fossil = { 242, 186, 92, 240 },
}

local SANDY_RINDS = { huangsha = true, baiyan = true, sajin = true, baishipi = true }
local RUSSET_RINDS = { hongpi = true, zaohong = true, qiulipi = true }
local YELLOW_WIN_RINDS = { huangsha = true, hongpi = true, zaohong = true, qiulipi = true, sajin = true, baishipi = true }

local DEPTH_ORIG = { [1] = "浅层砂岩", [2] = "中层石英脉", [3] = "深层玄岩脉" }

function M.CategoryOf(r)
    if not r then return "gem" end
    if r.kind == "fossil" then return "fossil" end
    if r.kind == "curio" then return "curio" end
    if r.kind == "ore" then return "ore" end
    if r.kind == "jade" then return "jade" end
    if r.preStripped then return "crystal" end
    return "gem"
end

function M.RoughGlowRgb(r)
    if not r then return nil end
    local cat = M.CategoryOf(r)
    if cat == "crystal" then
        local sp = Species.SPECIES[r.species]
        return (sp and sp.tint) or { 0.78, 0.86, 0.96 }
    elseif cat == "gem" then
        return MATRIX_GLOW[r.matrix] or { 0.72, 0.78, 0.88 }
    elseif cat == "jade" then
        local hasWin = (r.form == "window" or r.form == "bright" or (type(r.preWindows) == "table" and #r.preWindows > 0))
        if hasWin then
            local hDef = JadeData.HUES and JadeData.HUES[r.hue or "green"]
            return (hDef and hDef.col) or { 0.18, 0.68, 0.42 }
        end
        return nil
    elseif cat == "ore" then
        return (r.oreType == "silver") and { 0.78, 0.84, 0.92 } or { 0.94, 0.76, 0.28 }
    elseif cat == "curio" then
        return { 0.96, 0.82, 0.38 }
    elseif cat == "fossil" then
        local fdef = FossilData.Get(r.fossilId)
        return (type(r.glow) == "table" and r.glow) or (fdef and fdef.glow) or { 0.92, 0.72, 0.34 }
    end
    return nil
end

local function shortOrigin(r)
    local o = r and r.originName
    if type(o) == "string" and o ~= "" then
        o = o:gsub("^帕敢·", "")
        if o ~= "" and o ~= "本地老坑" then
            return o
        end
    end
    local dt = r and tonumber(r.depthTier)
    if dt and DEPTH_ORIG[floor(dt)] then
        return DEPTH_ORIG[floor(dt)]
    end
    return ""
end

function M.DisplayLabel(r)
    if not r then return "原石毛料" end
    local cat = M.CategoryOf(r)
    if cat == "curio" then
        return r.name or "天然奇物"
    end
    if cat == "fossil" then
        local fdef = FossilData.Get(r.fossilId)
        return r.name or (fdef and fdef.name) or "远古化石"
    end
    if cat == "ore" then
        return (r.oreType == "silver") and "原生银矿" or "原生金矿"
    end
    if cat == "crystal" then
        local sp = Species.SPECIES[r.species or "ruby"]
        return ((sp and sp.name) or "宝石") .. "原晶"
    end
    if cat == "jade" then
        local stDef = JadeData.STONES and JadeData.STONES[r.stone or "jade"]
        local prefix = (stDef and stDef.prefix) or "翡翠"
        local rind = JadeData.RINDS[r.rind] or JadeData.RINDS.huangsha
        local hasWin = (r.form == "window" or r.form == "bright" or (type(r.preWindows) == "table" and #r.preWindows > 0))
        return prefix .. "·" .. rind.name .. (hasWin and "(窗)" or "")
    end
    return MATRIX_SHORT[r.matrix] or "彩宝·围岩料"
end

function M.ClueLine(r)
    if not r then return "" end
    local cat = M.CategoryOf(r)
    if cat == "curio" then
        return (r.effectShort and r.effectShort ~= "") and r.effectShort or "镇店天然奇物"
    end
    if cat == "fossil" then
        local fdef = FossilData.Get(r.fossilId)
        local era = r.era or (fdef and fdef.era) or "远古地质遗珍"
        return string.format("%s · %s", r.gradeLabel or "完整古件", era)
    end
    if cat == "crystal" then
        return string.format("已剥原晶 · %.2fct可直切", tonumber(r.roughCt) or 0)
    end
    if cat == "ore" then
        return string.format("%s · 可火炼或直售", M.FormatWeight(M.OreWeightG(r)))
    end
    if cat == "jade" then
        local o = shortOrigin(r)
        local hasWin = (r.form == "window" or r.form == "bright" or (type(r.preWindows) == "table" and #r.preWindows > 0))
        local feat = hasWin and ("开窗见" .. JadeData.ZhongWord(JadeData.SurfaceZhong(r), r.stone))
            or (r.songhua and "带色花" or (r.mang and "见皮脉" or "皮壳紧实"))
        return (o ~= "" and (o .. " · ") or "") .. feat
    end
    return MATRIX_SUSPECT[r.matrix] or "围岩包壳 · 疑似彩宝"
end

local CRYSTAL_SPRITES = {
    amethyst = "Textures/Minerals/amethyst.png",
    aquamarine = "Textures/Minerals/aquamarine.png",
    demantoid = "Textures/Minerals/demantoid.png",
    diamond = "Textures/Minerals/diamond.png",
    emerald = "Textures/Minerals/emerald.png",
    garnet = "Textures/Minerals/garnet.png",
    moonstone = "Textures/Minerals/moonstone.png",
    opal = "Textures/Minerals/opal.png",
    padparadscha = "Textures/Minerals/padparadscha.png",
    ruby = "Textures/Minerals/ruby.png",
    sapphire = "Textures/Minerals/sapphire.png",
    spinel = "Textures/Minerals/spinel.png",
    tanzanite = "Textures/Minerals/tanzanite.png",
    topaz = "Textures/Minerals/topaz.png",
    tourmaline = "Textures/Minerals/tourmaline.png",
    phosphophyllite = "Textures/Minerals/phosphophyllite.png",
    grandidierite = "Textures/Minerals/grandidierite.png",
    taaffeite = "Textures/Minerals/taaffeite.png",
    painite = "Textures/Minerals/painite.png",
}

function M.CrystalSprite(species)
    return CRYSTAL_SPRITES[species or "aquamarine"] or "Textures/Minerals/aquamarine.png"
end

local function pickSprite(r)
    if r.preStripped and r.kind ~= "jade" then
        return M.CrystalSprite(r.species)
    end
    if r.kind == "fossil" then
        if r.sprite and r.sprite ~= "" then return r.sprite end
        local fdef = FossilData.Get(r.fossilId)
        return (fdef and fdef.sprite) or "Textures/Rough/curio_amber_fossil.png"
    end
    if r.kind == "curio" then
        if r.sprite and r.sprite ~= "" then return r.sprite end
        return (r.curioId == "water_crystal") and "Textures/Rough/curio_water_crystal.png" or "Textures/Rough/curio_amber_fossil.png"
    end
    if r.kind == "ore" then
        return (r.oreType == "silver") and "Textures/Metal/ore_silver.png" or "Textures/Metal/ore_gold.png"
    end
    if r.kind == "jade" then
        local hasWin = (r.form == "window" or r.form == "bright" or (type(r.preWindows) == "table" and #r.preWindows > 0))
        if hasWin then
            if YELLOW_WIN_RINDS[r.rind] or r.stone == "tianhuang" then
                return "Textures/Rough/stall_win_yellow.png"
            end
            return "Textures/Rough/stall_win_pale.png"
        end
        if r.stone == "tianhuang" then
            return "Textures/Rough/tianhuang_2x2.png"
        elseif r.stone == "jixue" then
            return "Textures/Rough/jixue_2x3.png"
        elseif r.stone == "hetian" then
            return "Textures/Rough/hetian_l3.png"
        elseif r.stone == "nanhong" or RUSSET_RINDS[r.rind] then
            return "Textures/Rough/stall_raw_russet.png"
        elseif r.rind == "wusha" or r.rind == "heipiqiao" or r.rind == "wuyapi" then
            return "Textures/Rough/stall_raw_black.png"
        end
        return "Textures/Rough/jade_2x2.png"
    end
    -- 彩宝毛料按地质围岩母岩区分
    local mx = r.matrix
    if mx == "geode" then
        return "Textures/Rough/geode_1x1.png"
    elseif mx == "pegmatite" then
        return "Textures/Rough/prism_1x2.png"
    elseif mx == "schist" then
        return "Textures/Rough/vein_1x3.png"
    elseif mx == "marble" then
        return "Textures/Rough/stall_gem_matrix.png"
    elseif mx == "serpentine" then
        return "Textures/Rough/lshape_l3.png"
    elseif mx == "kimberlite" then
        return "Textures/Rough/boulder_2x2.png"
    end
    local shape = r.shapeId or "s2x2"
    if shape == "s1x1" then
        return "Textures/Rough/geode_1x1.png"
    elseif shape == "s1x2" then
        return "Textures/Rough/prism_1x2.png"
    elseif shape == "s1x3" then
        return "Textures/Rough/vein_1x3.png"
    elseif shape == "s2x3" then
        return "Textures/Rough/jixue_2x3.png"
    elseif shape == "sL3" then
        return "Textures/Rough/lshape_l3.png"
    end
    return "Textures/Rough/boulder_2x2.png"
end

local rotCache = {}

function M.RotateCells(shapeId, rot)
    local def = M.SHAPES[shapeId] or M.SHAPES.s1x1
    local r = (floor(tonumber(rot) or 0) % 4 + 4) % 4
    local key = (M.SHAPES[shapeId] and shapeId or "s1x1") .. ":" .. tostring(r)
    if rotCache[key] then
        local c = rotCache[key]
        return c.cells, c.bw, c.bh
    end

    local pts = {}
    local minX, minY = 999, 999
    for _, cell in ipairs(def.cells) do
        local x, y = cell[1], cell[2]
        local rx, ry
        if r == 0 then
            rx, ry = x, y
        elseif r == 1 then
            rx, ry = -y, x
        elseif r == 2 then
            rx, ry = -x, -y
        else
            rx, ry = y, -x
        end
        if rx < minX then minX = rx end
        if ry < minY then minY = ry end
        pts[#pts + 1] = { rx, ry }
    end

    local maxX, maxY = 0, 0
    local out = {}
    for i, p in ipairs(pts) do
        local nx = p[1] - minX
        local ny = p[2] - minY
        if nx > maxX then maxX = nx end
        if ny > maxY then maxY = ny end
        out[i] = { nx, ny }
    end
    local entry = { cells = out, bw = maxX + 1, bh = maxY + 1 }
    rotCache[key] = entry
    return entry.cells, entry.bw, entry.bh
end

function M.CellCount(shapeId)
    local def = M.SHAPES[shapeId] or M.SHAPES.s1x1
    return #def.cells
end

function M.RoughCells(r)
    if type(r) ~= "table" then return 1 end
    M.EnsureShape(r)
    return floor(M.CellCount(r.shapeId))
end

function M.EnsureShape(r)
    if not r then return r end
    if r.kind == "fossil" then
        local fdef = FossilData.Get(r.fossilId)
        local sid = r.shapeId or (fdef and fdef.shapeId) or "s1x1"
        r.shapeId = M.SHAPES[sid] and sid or "s1x1"
        r.rot = 0
        r.sprite = pickSprite(r)
        r.label = M.DisplayLabel(r)
        return r
    end
    if r.kind == "curio" then
        r.shapeId = "s1x1"
        r.rot = 0
        r.sprite = pickSprite(r)
        r.label = M.DisplayLabel(r)
        return r
    end
    if r.kind == "ore" then
        r.weightG = MetalData.OreWeightG(r)
        r.mass = floor(r.weightG / 10 + 0.5) / 100
        if r.weightG <= M.ORE_STACK_MAX_G then
            r.shapeId = "s1x1"
        elseif r.shapeId ~= "s2x2" then
            r.shapeId = (r.weightG >= 3000) and "s2x2" or "s1x1"
        end
        r.rot = 0
        r.sprite = pickSprite(r)
        r.label = M.DisplayLabel(r)
        return r
    end
    if not r.shapeId or not M.SHAPES[r.shapeId] then
        -- 贴合真实矿场产出比例：近七成为圆块/小砾，辅以长条、少量崩角大料与偶见巨料
        local seed = floor(tonumber(r.seed) or 17)
        local h = ((seed * 2654435761) % 100 + 100) % 100
        if h < 35 then
            r.shapeId = "s1x1"
        elseif h < 67 then
            r.shapeId = "s2x2"
        elseif h < 80 then
            r.shapeId = "s1x2"
        elseif h < 90 then
            r.shapeId = "sL3"
        elseif h < 95 then
            r.shapeId = "s1x3"
        else
            r.shapeId = "s2x3"
        end
    end

    r.rot = 0
    r.sprite = pickSprite(r)
    r.label = M.DisplayLabel(r)
    return r
end

function M.InitRoughShape(r)
    if not r then return r end
    M.EnsureShape(r)
    r.clue = M.ClueLine(r)
    return r
end

local function buildOccupancy(haul, cols, rows, ignoreItem)
    local occ = {}
    for y = 0, rows - 1 do
        occ[y] = {}
        for x = 0, cols - 1 do
            occ[y][x] = false
        end
    end
    for _, it in ipairs(haul or {}) do
        if it ~= ignoreItem and it.gx ~= nil and it.gy ~= nil then
            M.InitRoughShape(it)
            local cells = M.RotateCells(it.shapeId, it.rot or 0)
            for _, c in ipairs(cells) do
                local px = it.gx + c[1]
                local py = it.gy + c[2]
                if px >= 0 and px < cols and py >= 0 and py < rows then
                    occ[py][px] = true
                end
            end
        end
    end
    return occ
end

function M.CanPlace(haul, cols, rows, item, gx, gy, rot, ignoreItem)
    if not item then return false end
    M.InitRoughShape(item)
    local cells = M.RotateCells(item.shapeId, rot or 0)
    local occ = buildOccupancy(haul, cols, rows, ignoreItem)
    for _, c in ipairs(cells) do
        local px = gx + c[1]
        local py = gy + c[2]
        if px < 0 or px >= cols or py < 0 or py >= rows then
            return false
        end
        if occ[py][px] then
            return false
        end
    end
    return true
end

function M.FindSpot(haul, cols, rows, item, _)
    if not item then return nil end
    M.InitRoughShape(item)
    local occ = buildOccupancy(haul, cols, rows, item)
    local cells, bw, bh = M.RotateCells(item.shapeId, 0)
    for gy = 0, rows - bh do
        for gx = 0, cols - bw do
            local ok = true
            for _, c in ipairs(cells) do
                if occ[gy + c[2]][gx + c[1]] then
                    ok = false
                    break
                end
            end
            if ok then
                return gx, gy, 0
            end
        end
    end
    return nil
end

M.MAX_STACK = 9

function M.StackKey(r)
    if not r then return "" end
    M.InitRoughShape(r)
    if r.kind == "curio" then
        return "curio:" .. tostring(r.curioId or r.name or "")
    end
    if r.kind == "fossil" then
        return "fossil:" .. tostring(r.fossilId or r.name or "")
    end
    if r.kind == "ore" then
        return string.format("ore:%s:%s", r.oreType or "gold", r.shapeId or "s1x1")
    end
    if r.kind == "jade" then
        return string.format("jade:%s:%s:%s", r.stone or "jade", r.rind or "huangsha", r.shapeId or "s2x2")
    end
    return string.format("gem:%s:%s", r.matrix or "geode", r.shapeId or "s2x2")
end

function M.ItemCount(it)
    if not it then return 0 end
    return 1 + (type(it.stack) == "table" and #it.stack or 0)
end

function M.TryAdd(haul, cols, rows, item, allowStack)
    if not item then return false end
    M.InitRoughShape(item)
    if item.kind == "ore" and item.shapeId == "s1x1" and M.OreWeightG(item) <= M.ORE_STACK_MAX_G then
        local addTotal = M.OreWeightG(item)
        local targets = {}
        local freeRoom = 0
        for _, ex in ipairs(haul or {}) do
            if ex.gx ~= nil and ex.gy ~= nil and ex.kind == "ore" and ex.oreType == item.oreType and ex.shapeId == "s1x1" then
                local exG = M.OreWeightG(ex)
                if exG < M.ORE_STACK_MAX_G then
                    targets[#targets + 1] = ex
                    freeRoom = freeRoom + (M.ORE_STACK_MAX_G - exG)
                end
            end
        end
        local overflow = max(0, addTotal - freeRoom)
        local ovGx, ovGy
        if overflow > 0 then
            ovGx, ovGy = M.FindSpot(haul, cols, rows, {
                kind = "ore",
                oreType = item.oreType,
                shapeId = "s1x1",
                weightG = overflow,
            })
            if ovGx == nil then
                return false
            end
        end

        local remG = addTotal
        local merged = false
        local lastTarget = nil
        local inPurity = tonumber(item.purity) or 0.50
        local inDepth = tonumber(item.depthTier) or 1
        for _, ex in ipairs(targets) do
            if remG <= 0 then break end
            local exG = M.OreWeightG(ex)
            local room = M.ORE_STACK_MAX_G - exG
            if room > 0 then
                local addG = min(remG, room)
                local newG = exG + addG
                local exP = tonumber(ex.purity) or 0.50
                ex.purity = floor(((exP * exG + inPurity * addG) / newG) * 100 + 0.5) / 100
                ex.depthTier = max(tonumber(ex.depthTier) or 1, inDepth)
                ex.weightG = newG
                ex.mass = floor(newG / 10 + 0.5) / 100
                ex.label = M.DisplayLabel(ex)
                remG = remG - addG
                merged = true
                lastTarget = ex
            end
        end
        if remG > 0 then
            item.weightG = remG
            item.mass = floor(remG / 10 + 0.5) / 100
            item.shapeId = "s1x1"
            item.gx = ovGx
            item.gy = ovGy
            item.rot = 0
            item.stack = nil
            haul[#haul + 1] = item
            lastTarget = item
        end
        return true, merged, lastTarget
    end

    if allowStack then
        local key = M.StackKey(item)
        for _, ex in ipairs(haul or {}) do
            if ex.gx ~= nil and ex.gy ~= nil and M.StackKey(ex) == key and M.ItemCount(ex) < M.MAX_STACK then
                ex.stack = type(ex.stack) == "table" and ex.stack or {}
                item.gx, item.gy, item.rot, item.stack = nil, nil, nil, nil
                ex.stack[#ex.stack + 1] = item
                return true, true, ex
            end
        end
    end
    local gx, gy = M.FindSpot(haul, cols, rows, item)
    if gx == nil then return false end
    item.gx = gx
    item.gy = gy
    item.rot = 0
    haul[#haul + 1] = item
    return true, false, item
end

function M.EnsurePacked(haul, cols, rows)
    if not haul then return end
    local needRepack = {}
    local placed = {}
    for _, it in ipairs(haul) do
        M.InitRoughShape(it)
        it.rot = 0
        if it.gx ~= nil and it.gy ~= nil and M.CanPlace(placed, cols, rows, it, it.gx, it.gy, 0) then
            placed[#placed + 1] = it
        else
            it.gx, it.gy = nil, nil
            needRepack[#needRepack + 1] = it
        end
    end
    for _, it in ipairs(needRepack) do
        local gx, gy = M.FindSpot(placed, cols, rows, it)
        if gx ~= nil then
            it.gx, it.gy, it.rot = gx, gy, 0
            placed[#placed + 1] = it
        end
    end
end

function M.UsedCells(haul)
    local total = 0
    for _, it in ipairs(haul or {}) do
        M.InitRoughShape(it)
        total = total + M.CellCount(it.shapeId)
    end
    return total
end

function M.ItemAtCell(haul, gx, gy)
    for idx, it in ipairs(haul or {}) do
        if it.gx ~= nil and it.gy ~= nil then
            M.InitRoughShape(it)
            local cells = M.RotateCells(it.shapeId, it.rot or 0)
            for _, c in ipairs(cells) do
                if it.gx + c[1] == gx and it.gy + c[2] == gy then
                    return it, idx
                end
            end
        end
    end
    return nil, nil
end

function M.SlabSprite(r)
    if not r then return "Textures/Rough/slab_jade_green.png" end
    local st = r.stone or "jade"
    if st == "lapis" then
        return "Textures/Rough/slab_lapis_blue.png"
    elseif st == "tianhuang" or (st == "jade" and r.hue == "yellow") then
        return "Textures/Rough/slab_tianhuang_gold.png"
    elseif st == "nanhong" or st == "jixue" then
        return "Textures/Rough/slab_red_agate.png"
    elseif st == "hetian" or (st == "jade" and r.hue == "none") then
        return "Textures/Rough/slab_hetian_white.png"
    elseif st == "jade" and r.hue == "lavender" then
        return "Textures/Rough/slab_jade_lavender.png"
    end
    return "Textures/Rough/slab_jade_green.png"
end

function M.RoughSprite(r)
    if not r then return "Textures/Rough/boulder_2x2.png" end
    M.InitRoughShape(r)
    return r.sprite or "Textures/Rough/boulder_2x2.png"
end

function M.NoduleRadius(rough)
    M.InitRoughShape(rough)
    return M.Shape3D(rough.shapeId).rad
end

return M
