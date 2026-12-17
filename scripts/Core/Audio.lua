-- 音频系统：柔和双环境 BGM 交叉淡入淡出 + 28 路短音效（含防连击微调音高）+ 5 条无缝循环底噪
local M = {}

local max, min = math.max, math.min

---@type Scene|nil
local scene_ = nil
---@type Node|nil
local node_ = nil
local cacheS = {}
local loops = {}
local enabled = true
local musicEnabled = true

local BGM = {
    studio = "audio/bgm_studio_20261217052740.mp3",
    mine   = "audio/bgm_mine_20261217052852.mp3",
}

local BGM_TARGET_GAIN = {
    studio = 0.28,
    mine   = 0.24,
}
local BGM_FADE_SEC = 1.25

local bgmKey = nil
---@type {src:SoundSource, key:string, gain:number, target:number}|nil
local bgmCur = nil
---@type {src:SoundSource, key:string, gain:number, target:number}|nil
local bgmPrev = nil

local SFX = {
    -- 高频核心音效（已升级为柔和清亮录制风音效）
    click   = "audio/sfx/click_ui.mp3",
    pick    = "audio/sfx/pick_rock.mp3",
    coin    = "audio/sfx/coin_gain.mp3",
    sparkle = "audio/sfx/sparkle_gem.mp3",
    reveal  = "audio/sfx/reveal_piece.mp3",
    stamp   = "audio/sfx/stamp_seal.mp3",
    crack   = "audio/sfx/crack_stone.mp3",
    crumble = "audio/sfx/crumble_rock.mp3",
    -- 补全细分工序与交互音效
    hammer_anvil = "audio/sfx/hammer_anvil.mp3",
    torch_solder = "audio/sfx/torch_solder.mp3",
    quench       = "audio/sfx/quench.mp3",
    furnace_pour = "audio/sfx/furnace_pour.mp3",
    gavel        = "audio/sfx/gavel.mp3",
    bag_rustle   = "audio/sfx/bag_rustle.mp3",
    nav_tab          = "audio/sfx/nav_tab.mp3",
    lantern_on       = "audio/sfx/lantern_on.mp3",
    rock_thud_hard   = "audio/sfx/rock_thud_hard.mp3",
    rock_hollow_echo = "audio/sfx/rock_hollow_echo.mp3",
    geode_breach     = "audio/sfx/geode_breach.mp3",
    -- 保留专用交互短音
    chisel  = "Sounds/chisel.wav",
    tink    = "Sounds/tink.wav",
    drip    = "Sounds/drip.wav",
    drop    = "Sounds/drop.wav",
    meet    = "Sounds/meet.wav",
    over    = "Sounds/over.wav",
    pop     = "Sounds/pop.wav",
    prong   = "Sounds/prong.wav",
    whoosh  = "Sounds/whoosh.wav",
}

local LOOPS = {
    lap   = "Sounds/loop_lap.wav",
    grind = "Sounds/loop_grind.wav",
    rub   = "Sounds/loop_rub.wav",
    cave  = "Sounds/loop_cave.wav",
    saw   = "Sounds/loop_saw.wav",
}

local JITTER_SFX = {
    click        = 0.04,
    nav_tab      = 0.03,
    pick         = 0.07,
    tink         = 0.06,
    chisel       = 0.06,
    hammer_anvil     = 0.06,
    coin             = 0.05,
    pop              = 0.05,
    rock_thud_hard   = 0.06,
    rock_hollow_echo = 0.05,
}

M.SFX = SFX
M.BGM = BGM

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

local function ensureAudioPlaying()
    if audio and audio.initialized and not audio.playing then
        pcall(function() audio:Play() end)
    end
end

local function syncMasterGains()
    if not audio or not audio.SetMasterGain then return end
    pcall(function()
        audio:SetMasterGain(SOUND_EFFECT, enabled and 1.0 or 0.0)
        audio:SetMasterGain(SOUND_MUSIC, musicEnabled and 1.0 or 0.0)
    end)
end

local function destroyBgmSlot(slot)
    if not slot then return end
    if slot.src then
        pcall(function()
            slot.src:Stop()
            slot.src:Remove()
        end)
    end
end

---@param scene Scene
function M.Init(scene)
    scene_ = scene
    node_ = scene:CreateChild("Audio")
    syncMasterGains()
end

function M.SetEnabled(v)
    enabled = v and true or false
    syncMasterGains()
    if not enabled then
        M.StopLoops()
    end
end

function M.IsEnabled()
    return enabled
end

function M.SetMusicEnabled(v)
    local on = v and true or false
    musicEnabled = on
    syncMasterGains()
    if not on then
        M.StopBgm()
        return
    end
    ensureAudioPlaying()
    if bgmKey and not bgmCur then
        local k = bgmKey
        bgmKey = nil
        M.PlayBgm(k, false)
    end
end

function M.IsMusicEnabled()
    return musicEnabled
end

function M.CurrentBgm()
    return bgmKey
end

function M.PlayBgm(key, instant)
    if not key or not BGM[key] then return end
    if key == bgmKey and (bgmCur ~= nil or not musicEnabled) then
        return
    end
    bgmKey = key
    if not musicEnabled or not node_ then
        destroyBgmSlot(bgmCur); bgmCur = nil
        destroyBgmSlot(bgmPrev); bgmPrev = nil
        return
    end
    ensureAudioPlaying()
    local s = getSound(BGM[key], true)
    if not s then return end

    if bgmPrev then
        destroyBgmSlot(bgmPrev)
        bgmPrev = nil
    end
    if bgmCur then
        bgmPrev = bgmCur
        bgmCur = nil
    end

    local target = BGM_TARGET_GAIN[key] or 0.25
    local startGain = instant and target or 0.005
    local src = node_:CreateComponent("SoundSource")
    src.soundType = SOUND_MUSIC
    src:Play(s, 0, startGain)
    bgmCur = { src = src, key = key, gain = startGain, target = target }
end

function M.OnStageEnter(stageName)
    local target = (stageName == "mine" or stageName == "mine_prep") and "mine" or "studio"
    M.PlayBgm(target, false)
end

function M.Update(dt)
    dt = max(0, min(0.05, tonumber(dt) or 0))
    if dt <= 0 then return end
    if bgmCur and bgmCur.src then
        local tgt = musicEnabled and (bgmCur.target or 0.25) or 0
        local step = (tgt / BGM_FADE_SEC) * dt
        if bgmCur.gain < tgt then
            bgmCur.gain = min(tgt, bgmCur.gain + step)
            bgmCur.src.gain = bgmCur.gain
        elseif bgmCur.gain > tgt then
            bgmCur.gain = max(tgt, bgmCur.gain - step)
            bgmCur.src.gain = bgmCur.gain
        end
    end
    if bgmPrev then
        local step = ((bgmPrev.target or 0.25) / BGM_FADE_SEC) * dt
        bgmPrev.gain = max(0, bgmPrev.gain - step)
        if bgmPrev.gain <= 0.002 then
            destroyBgmSlot(bgmPrev)
            bgmPrev = nil
        elseif bgmPrev.src then
            bgmPrev.src.gain = bgmPrev.gain
        end
    end
end

function M.Play(name, gain, pitchJitter)
    if not enabled or not node_ then return end
    local path = SFX[name]
    if not path then return end
    ensureAudioPlaying()
    local s = getSound(path, false)
    if not s then return end
    local src = node_:CreateComponent("SoundSource")
    src.soundType = SOUND_EFFECT
    src.autoRemoveMode = REMOVE_COMPONENT
    local jit = pitchJitter or JITTER_SFX[name]
    local freq = 0
    if jit and jit > 0 and s.GetFrequency then
        local baseF = s:GetFrequency()
        if baseF and baseF > 0 then
            freq = baseF * (1.0 + (math.random() * 2 - 1) * jit)
        end
    end
    src:Play(s, freq, gain or 0.78)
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
    ensureAudioPlaying()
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

function M.StopBgm()
    destroyBgmSlot(bgmCur)
    bgmCur = nil
    destroyBgmSlot(bgmPrev)
    bgmPrev = nil
end

function M.StopAll()
    M.StopLoops()
    M.StopBgm()
end

return M
