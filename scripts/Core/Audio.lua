-- 音频系统：17 个短音效 + 5 条无缝循环底噪
local M = {}

---@type Scene|nil
local scene_ = nil
---@type Node|nil
local node_ = nil
local cacheS = {}
local loops = {}
local enabled = true

local SFX = {
    click = "Sounds/click.wav",
    pick = "Sounds/pick.wav",
    tink = "Sounds/tink.wav",
    chisel = "Sounds/chisel.wav",
    crack = "Sounds/crack.wav",
    pop = "Sounds/pop.wav",
    crumble = "Sounds/crumble.wav",
    drip = "Sounds/drip.wav",
    meet = "Sounds/meet.wav",
    over = "Sounds/over.wav",
    prong = "Sounds/prong.wav",
    drop = "Sounds/drop.wav",
    stamp = "Sounds/stamp.wav",
    coin = "Sounds/coin.wav",
    sparkle = "Sounds/sparkle.wav",
    reveal = "Sounds/reveal.wav",
    whoosh = "Sounds/whoosh.wav",
}

local LOOPS = {
    lap = "Sounds/loop_lap.wav",
    grind = "Sounds/loop_grind.wav",
    rub = "Sounds/loop_rub.wav",
    cave = "Sounds/loop_cave.wav",
    saw = "Sounds/loop_saw.wav",
}

local function getSound(path, looped)
    local s = cacheS[path]
    if s == nil then
        s = cache:GetResource("Sound", path) or false
        if s and looped then
            s.looped = true
        end
        cacheS[path] = s
    end
    return s or nil
end

---@param scene Scene
function M.Init(scene)
    scene_ = scene
    node_ = scene:CreateChild("Audio")
end

function M.SetEnabled(v)
    enabled = v and true or false
    if not enabled then
        M.StopLoops()
    end
end

function M.IsEnabled()
    return enabled
end

function M.Play(name, gain)
    if not enabled or not node_ then return end
    local path = SFX[name]
    if not path then return end
    local s = getSound(path, false)
    if not s then return end
    local src = node_:CreateComponent("SoundSource")
    src.soundType = SOUND_EFFECT
    src.gain = gain or 0.78
    src.autoRemoveMode = REMOVE_COMPONENT
    src:Play(s)
end

function M.Loop(name, level)
    if not node_ then return end
    level = enabled and (level or 0) or 0
    local L = loops[name]
    if level <= 0.001 then
        if L and not L.dummy then
            L.src.gain = 0
        end
        return
    end
    if not L then
        local path = LOOPS[name]
        local s = path and getSound(path, true) or nil
        if not s then
            loops[name] = { src = { gain = 0 }, dummy = true }
            return
        end
        local src = node_:CreateComponent("SoundSource")
        src.soundType = SOUND_EFFECT
        src.gain = 0
        src:Play(s)
        L = { src = src, dummy = false }
        loops[name] = L
    end
    if L.dummy then return end
    L.src.gain = level
end

function M.StopLoops()
    for k, L in pairs(loops) do
        if not L.dummy then
            L.src:Stop()
            L.src:Remove()
        end
        loops[k] = nil
    end
end

return M
