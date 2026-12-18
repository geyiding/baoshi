-- 音频系统：柔和双环境 BGM 交叉淡入淡出（断流续播守护）+ 16 路复用池短音效 + 5 条按需启停循环底噪
local M = {}

local max, min = math.max, math.min

---@type Scene|nil
local scene_ = nil
---@type Node|nil
local node_ = nil
local cacheS = {}
local loops = {}
local sfxPool = {}
local sfxCursor = 1
local lastPlayT = {}
local playCounts = {}
local dedupBlocked = 0
local enabled = true
local musicEnabled = true

local function nowSec()
    if time and time.elapsedTime then
        return tonumber(time.elapsedTime) or os.clock()
    end
    return os.clock()
end

local SFX_POOL_SIZE = 16
local BGM_RETRY_SEC = 0.35

local BGM = {
    studio = "audio/bgm_studio_20261217052740.mp3",
    mine   = "audio/bgm_mine_20261217052852.mp3",
}

local BGM_TARGET_GAIN = {
    studio = 0.26,
    mine   = 0.22,
}
local BGM_FADE_SEC = 1.25

local bgmKey = nil
local bgmSeq = 0
local bgmReady = {}
---@type {src:SoundSource, sound:Sound, key:string, gain:number, target:number, retryTimer:number}|nil
local bgmCur = nil
---@type {src:SoundSource, sound?:Sound, key:string, gain:number, target:number}|nil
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

local function isSoundReady(s)
    if not s then return false end
    local len, ds = 0, 0
    pcall(function()
        len = tonumber(s.length) or 0
        ds = tonumber(s.dataSize) or 0
    end)
    return len > 0.005 or ds > 0
end

local function getSound(path, looped)
    if not cache then return nil end
    local s = cacheS[path]
    if not s then
        s = cache:GetResource("Sound", path)
        if s then
            cacheS[path] = s
        end
    end
    if s then
        local want = (looped == true)
        if s.looped ~= want then
            s.looped = want
        end
    end
    return s
end

local function ensureAudioPlaying()
    if node_ and not node_.enabled then
        node_.enabled = true
    end
    if not audio then return end
    if audio.initialized and not audio.playing then
        pcall(function() audio:Play() end)
    end
    if audio.IsSoundTypePaused and audio.ResumeSoundType then
        pcall(function()
            if _G.SOUND_EFFECT and audio:IsSoundTypePaused(SOUND_EFFECT) then
                audio:ResumeSoundType(SOUND_EFFECT)
            end
            if _G.SOUND_MUSIC and audio:IsSoundTypePaused(SOUND_MUSIC) then
                audio:ResumeSoundType(SOUND_MUSIC)
            end
        end)
    end
end

local function syncMasterGains()
    if not audio or not audio.SetMasterGain then return end
    pcall(function()
        if _G.SOUND_MASTER then audio:SetMasterGain(SOUND_MASTER, 1.0) end
        audio:SetMasterGain(SOUND_EFFECT, enabled and 1.0 or 0.0)
        audio:SetMasterGain(SOUND_MUSIC, musicEnabled and 1.0 or 0.0)
    end)
end

local function destroyBgmSlot(slot)
    if not slot then return end
    if slot.src then
        pcall(function()
            slot.src:StopImmediate()
            slot.src:Remove()
        end)
    end
end

local function rebuildSfxPool()
    sfxPool = {}
    sfxCursor = 1
    if not node_ then return end
    for i = 1, SFX_POOL_SIZE do
        local src = node_:CreateComponent("SoundSource")
        if src then
            src.soundType = SOUND_EFFECT
            if _G.REMOVE_DISABLED ~= nil then
                src.autoRemoveMode = REMOVE_DISABLED
            end
            sfxPool[#sfxPool + 1] = src
        end
    end
end

local function acquireSfxSource()
    local n = #sfxPool
    if n == 0 then
        rebuildSfxPool()
        n = #sfxPool
    end
    if n == 0 then return nil end
    for off = 0, n - 1 do
        local idx = ((sfxCursor - 1 + off) % n) + 1
        local src = sfxPool[idx]
        if src and not src:IsPlaying() and not src:IsFadingIn() then
            sfxCursor = (idx % n) + 1
            return src
        end
    end
    local idx = ((sfxCursor - 1) % n) + 1
    sfxCursor = (idx % n) + 1
    local src = sfxPool[idx]
    if src then
        pcall(function() src:StopImmediate() end)
    end
    return src
end

local function preloadSmallAudio()
    if not cache or not cache.DownloadResources then return end
    local list = {}
    for _, p in pairs(SFX) do list[#list + 1] = p end
    for _, p in pairs(LOOPS) do list[#list + 1] = p end
    pcall(function()
        cache:DownloadResources(list)
    end)
end

---@param scene Scene
function M.Init(scene)
    scene_ = scene
    loops = {}
    bgmCur = nil
    bgmPrev = nil
    node_ = scene:CreateChild("Audio")
    rebuildSfxPool()
    syncMasterGains()
    preloadSmallAudio()
end

function M.SetEnabled(v)
    enabled = v and true or false
    syncMasterGains()
    if not enabled then
        M.StopLoops()
        for _, src in ipairs(sfxPool) do
            if src then pcall(function() src:StopImmediate() end) end
        end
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

local function startBgmSlot(key, s, instant, seq)
    if seq ~= bgmSeq or not musicEnabled or not node_ or not s then return end
    if bgmKey ~= key then return end
    ensureAudioPlaying()
    s.looped = true
    if s.SetLooped then pcall(function() s:SetLooped(true) end) end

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
    if _G.REMOVE_DISABLED ~= nil then
        src.autoRemoveMode = REMOVE_DISABLED
    end
    src:Play(s, 0, startGain)
    bgmCur = { src = src, sound = s, key = key, gain = startGain, target = target, retryTimer = 0 }
end

function M.PlayBgm(key, instant)
    if not key or not BGM[key] then return end
    if key == bgmKey then
        if not musicEnabled then return end
        if bgmCur and bgmCur.src then
            if bgmCur.sound and not bgmCur.sound.looped then
                bgmCur.sound.looped = true
            end
            if bgmCur.src:IsPlaying() or bgmCur.src:IsFadingIn() then
                return
            end
        end
    end
    bgmKey = key
    bgmSeq = bgmSeq + 1
    local seq = bgmSeq

    if not musicEnabled or not node_ then
        destroyBgmSlot(bgmCur); bgmCur = nil
        destroyBgmSlot(bgmPrev); bgmPrev = nil
        return
    end
    ensureAudioPlaying()

    local path = BGM[key]
    local s = getSound(path, true)
    if s and (bgmReady[key] or isSoundReady(s)) then
        bgmReady[key] = true
        startBgmSlot(key, s, instant, seq)
        return
    end
    if cache and cache.GetResourceAsync then
        local handled = pcall(function()
            cache:GetResourceAsync("Sound", path, function(res)
                if res then
                    bgmReady[key] = true
                    cacheS[path] = res
                    startBgmSlot(key, res, instant, seq)
                end
            end)
        end)
        if handled then return end
    end
    if s then
        startBgmSlot(key, s, instant, seq)
    end
end

function M.OnStageEnter(stageName)
    local target = (stageName == "mine" or stageName == "mine_prep") and "mine" or "studio"
    M.PlayBgm(target, false)
end

function M.Update(dt)
    dt = max(0, min(0.05, tonumber(dt) or 0))
    if dt <= 0 then return end
    if node_ and not node_.enabled then
        node_.enabled = true
    end
    if bgmCur and bgmCur.src and bgmCur.sound then
        if not bgmCur.sound.looped then
            bgmCur.sound.looped = true
        end
        if musicEnabled and not bgmCur.src:IsPlaying() and not bgmCur.src:IsFadingOut() then
            bgmCur.retryTimer = (bgmCur.retryTimer or 0) + dt
            if bgmCur.retryTimer >= BGM_RETRY_SEC then
                bgmCur.retryTimer = 0
                ensureAudioPlaying()
                bgmCur.src:Play(bgmCur.sound, 0, max(0.05, bgmCur.gain or 0.05))
            end
        else
            bgmCur.retryTimer = 0
        end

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
    local tNow = nowSec()
    if lastPlayT[name] and (tNow - lastPlayT[name]) < 0.06 and (tNow - lastPlayT[name]) >= 0 then
        dedupBlocked = dedupBlocked + 1
        return
    end
    lastPlayT[name] = tNow
    playCounts[name] = (playCounts[name] or 0) + 1
    ensureAudioPlaying()
    local s = getSound(path, false)
    if not isSoundReady(s) then return end
    local src = acquireSfxSource()
    if not src then return end
    local jit = pitchJitter or JITTER_SFX[name]
    local freq = 0
    if jit and jit > 0 and s.GetFrequency then
        local baseF = s:GetFrequency()
        if baseF and baseF > 0 then
            freq = baseF * (1.0 + (math.random() * 2 - 1) * jit)
        end
    end
    src:Play(s, freq, gain or 0.85)
end

function M.Loop(name, level)
    if not node_ then return end
    level = enabled and (level or 0) or 0
    local L = loops[name]
    if level <= 0.001 then
        if L and L.src then
            L.src.gain = 0
            if L.src:IsPlaying() then
                L.src:Stop()
            end
        end
        return
    end
    ensureAudioPlaying()
    local path = LOOPS[name]
    local s = path and getSound(path, true) or nil
    if not isSoundReady(s) then return end
    if not L then
        local src = node_:CreateComponent("SoundSource")
        src.soundType = SOUND_EFFECT
        if _G.REMOVE_DISABLED ~= nil then
            src.autoRemoveMode = REMOVE_DISABLED
        end
        L = { src = src, sound = s }
        loops[name] = L
    else
        L.sound = s
    end
    if not L.src:IsPlaying() then
        L.src:Play(L.sound, 0, level)
    else
        L.src.gain = level
    end
end

function M.StopLoops()
    for k, L in pairs(loops) do
        if L and L.src then
            pcall(function()
                L.src:StopImmediate()
                L.src:Remove()
            end)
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

function M._GetStats()
    local activeLoops = 0
    for _, L in pairs(loops) do
        if L and L.src and L.src:IsPlaying() then
            activeLoops = activeLoops + 1
        end
    end
    return {
        poolSize = #sfxPool,
        nodeEnabled = node_ and node_.enabled or false,
        bgmKey = bgmKey,
        bgmPlaying = (bgmCur and bgmCur.src and bgmCur.src:IsPlaying()) or false,
        bgmLooped = (bgmCur and bgmCur.sound and bgmCur.sound.looped) or false,
        activeLoops = activeLoops,
        sceneMatches = (scene_ ~= nil and node_ ~= nil),
        playCounts = playCounts,
        dedupBlocked = dedupBlocked,
    }
end

return M
