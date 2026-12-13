-- 原石（毛料）：挖出来时只看得见外皮，品种、晶体大小、颜色、净度都藏在里面
local JadeField = require("Core/JadeField")
local Species = require("Data/Species")

local M = {}

local floor = math.floor

-- 矿脉产出权重（越稀有越少）
local WEIGHTS = {
    { "amethyst", 26 },
    { "aquamarine", 20 },
    { "emerald", 13 },
    { "ruby", 11 },
    { "sapphire", 11 },
    { "demantoid", 8 },
    { "diamond", 11 },
}

-- 外皮颜色：按围岩类型
M.RIND = {
    geode = { 0.42, 0.38, 0.34 },
    pegmatite = { 0.56, 0.52, 0.47 },
    schist = { 0.33, 0.33, 0.30 },
    marble = { 0.62, 0.60, 0.56 },
    serpentine = { 0.30, 0.34, 0.28 },
    kimberlite = { 0.26, 0.28, 0.27 },
}

-- 原石内部基质颜色
M.MATRIX = {
    geode = { 0.50, 0.46, 0.42 },
    pegmatite = { 0.72, 0.66, 0.58 },
    schist = { 0.36, 0.38, 0.34 },
    marble = { 0.80, 0.78, 0.74 },
    serpentine = { 0.32, 0.42, 0.32 },
    kimberlite = { 0.22, 0.26, 0.26 },
}

local function toBase36(n)
    local chars = "0123456789abcdefghijklmnopqrstuvwxyz"
    n = floor(n)
    if n == 0 then return "0" end
    local neg = n < 0
    if neg then n = -n end
    local t = {}
    while n > 0 do
        local r = (n % 36) + 1
        t[#t + 1] = chars:sub(r, r)
        n = floor(n / 36)
    end
    local s = table.concat(t):reverse()
    return neg and ("-" .. s) or s
end

function M.MakeRough(seed, opts)
    opts = opts or {}
    local r = JadeField.Rng(seed)
    local species = opts.force
    if not species then
        local tot = 0
        for _, w in ipairs(WEIGHTS) do tot = tot + w[2] end
        local x = r() * tot
        for _, w in ipairs(WEIGHTS) do
            x = x - w[2]
            if x <= 0 then
                species = w[1]
                break
            end
        end
    end
    local sp = Species.SPECIES[species]
    local sat = species == "diamond" and ((r() ^ 1.4) * 0.65) or (0.55 + r() * 0.75)
    local clarity = (r() ^ 1.7) * (species == "emerald" and 0.95 or 0.7)
    return {
        id = "r" .. toBase36(seed),
        seed = seed,
        species = species,
        habit = sp.habit,
        matrix = sp.matrix,
        size = 0.62 + r() * 0.38,
        lump = 1.0 + r() * 0.35,
        sat = sat,
        clarity = clarity,
        rare = r() < 0.06 and "galaxy" or nil,
    }
end

function M.RindColor(rough)
    return M.RIND[rough.matrix] or { 0.45, 0.42, 0.38 }
end

return M
