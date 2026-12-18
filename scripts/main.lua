-- 《宝匠：从矿工到珠宝大师》UrhoX 入口
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Canvas = require("Gui/Canvas")
local Kit = require("Gui/Kit")
local Modals = require("Gui/Modals")
local Backpack = require("Gui/Backpack")
local Warehouse = require("Gui/Warehouse")
local RoughAppraiseModal = require("Gui/RoughAppraiseModal")
local OwnedPicker = require("Gui/OwnedPicker")
local MountHelper = require("Gui/MountHelper")
local PieceDetailModal = require("Gui/PieceDetailModal")
local Tutorial = require("Gui/Tutorial")
local AchievementModal = require("Gui/AchievementModal")
local CelebrateOverlay = require("Gui/CelebrateOverlay")
local MineSummaryModal = require("Gui/MineSummaryModal")
local Achievements = require("Core/Achievements")
local MinePreload = require("Stages/MinePreload")
local DevConsole = require("Gui/DevConsole")
local App = require("App")
local Gfx = require("Core/Gfx")
local Task = require("Core/Task")
local Audio = require("Core/Audio")
local Store = require("Core/Store")

local STAGE_ORDER = {
    "home", "cabinet", "workshop", "crafthub", "forge", "mine_prep", "mine", "strip", "plan", "facet", "polish", "setting", "multiset", "bracelet_diy",
    "jadecut", "jadeplan", "jadeshape", "jadecarve", "reveal", "compare", "market", "market_hub", "public_auction", "refinery", "codex", "lab",
}
local STAGE_MODULES = {
    home = "Stages/Home",
    cabinet = "Stages/Cabinet",
    workshop = "Stages/Workshop",
    crafthub = "Stages/CraftHub",
    forge = "Stages/Forge",
    mine_prep = "Stages/MinePrep",
    mine = "Stages/Mine",
    strip = "Stages/Strip",
    plan = "Stages/Plan",
    facet = "Stages/Facet",
    polish = "Stages/Polish",
    setting = "Stages/Setting",
    multiset = "Stages/MultiSet",
    bracelet_diy = "Stages/BraceletDIY",
    jadecut = "Stages/JadeCut",
    jadeplan = "Stages/JadePlan",
    jadeshape = "Stages/JadeShape",
    jadecarve = "Stages/JadeCarve",
    reveal = "Stages/Reveal",
    compare = "Stages/Compare",
    market = "Stages/Market",
    market_hub = "Stages/MarketHub",
    public_auction = "Stages/PublicAuction",
    refinery = "Stages/Refinery",
    codex = "Stages/Codex",
    lab = "Stages/Lab",
}

local hostPanel = nil
local lastVpX, lastVpY, lastVpW, lastVpH = -1, -1, -1, -1

local function applyViewport()
    if not Gfx.viewport then return end
    Canvas.Update()
    local x, y, w, h = Canvas.Rect()
    if w <= 0 or h <= 0 then return end
    if x == lastVpX and y == lastVpY and w == lastVpW and h == lastVpH then return end
    lastVpX, lastVpY, lastVpW, lastVpH = x, y, w, h
    local gw, gh = graphics:GetWidth(), graphics:GetHeight()
    if x <= 0 and math.abs(w - gw) <= 1 then
        Gfx.viewport:SetRect(IntRect(0, 0, gw, gh))
    else
        Gfx.viewport:SetRect(IntRect(x, y, x + w, y + h))
    end
end

local function syncHost()
    if not hostPanel then return end
    local off, wid = Canvas.OffsetX(), Canvas.Width()
    if hostPanel.props.left ~= off or hostPanel.props.width ~= wid then
        hostPanel.props.left = off
        hostPanel.props.width = wid
        UI.Layout()
    end
    App.SetSize(wid, Canvas.Height())
end

local function drawGlobalOverlay(vg)
    -- 平板/横屏居中时两侧遮幅黑边
    local l, r = Canvas.Bars()
    if l > 0 or r > 0 then
        local vw, vh = UI.GetWidth(), UI.GetHeight()
        nvgBeginPath(vg)
        nvgRect(vg, 0, 0, l, vh)
        nvgRect(vg, vw - r, 0, r, vh)
        nvgFillColor(vg, nvgRGBA(8, 6, 5, 255))
        nvgFill(vg)
    end

    -- 切幕黑幕
    if App.fade > 0.004 then
        local vw, vh = UI.GetWidth(), UI.GetHeight()
        nvgBeginPath(vg)
        nvgRect(vg, 0, 0, vw, vh)
        nvgFillColor(vg, nvgRGBA(8, 6, 5, math.floor(255 * math.min(1, App.fade))))
        nvgFill(vg)
    end

    Kit.DrawToast(vg, UI.GetWidth(), UI.GetHeight())
end

local function parseBootStage()
    local target, species, cutId, tab, qaBoot = "home", nil, nil, nil, false
    if type(GetArguments) == "function" then
        local ok, args = pcall(GetArguments)
        if ok and type(args) == "table" then
            for _, a in ipairs(args) do
                if type(a) == "string" then
                    local s1 = a:match("^%-stage=(.+)$")
                    if s1 and STAGE_MODULES[s1] then target = s1; qaBoot = true end
                    local s2 = a:match("^%-species=(.+)$")
                    if s2 then species = s2 end
                    local s3 = a:match("^%-cut=(.+)$")
                    if s3 then cutId = s3 end
                    local s4 = a:match("^%-tab=(.+)$")
                    if s4 then tab = tonumber(s4) end
                end
            end
        end
    end
    return target, { species = species, cutId = cutId, tab = tab, qaBoot = qaBoot }
end

function Start()
    graphics.windowTitle = "宝匠：从矿工到珠宝大师"
    UI.Init({
        theme = "default-dark",
        fonts = Theme.FONTS,
        scale = Canvas.Scale,
    })

    Gfx.Init()
    Audio.Init(Gfx.scene)
    Store.Load()
    Audio.SetEnabled(Store.prefs.sound ~= false)
    Audio.SetMusicEnabled(Store.prefs.music ~= false)
    applyViewport()

    local pages = {}
    for _, name in ipairs(STAGE_ORDER) do
        local st = require(STAGE_MODULES[name])
        App.Register(name, st)
        pages[#pages + 1] = st.Build()
    end

    local modalList = Modals.Build({
        onResetDone = function()
            MinePreload.Invalidate()
            Tutorial.ResetRuntime()
            CelebrateOverlay.Clear()
            AchievementModal.Close()
            MineSummaryModal.Close()
            App.Goto("home", {}, true)
        end,
    })
    for _, m in ipairs(modalList) do
        pages[#pages + 1] = m
    end

    pages[#pages + 1] = Backpack.EnsureBuilt()
    pages[#pages + 1] = Warehouse.EnsureBuilt()
    pages[#pages + 1] = RoughAppraiseModal.EnsureBuilt()
    pages[#pages + 1] = PieceDetailModal.EnsureBuilt()
    pages[#pages + 1] = MountHelper.EnsureBuilt()
    pages[#pages + 1] = OwnedPicker.EnsureBuilt()
    pages[#pages + 1] = Tutorial.EnsureBuilt()
    pages[#pages + 1] = AchievementModal.EnsureBuilt()
    pages[#pages + 1] = CelebrateOverlay.EnsureBuilt()
    pages[#pages + 1] = MineSummaryModal.EnsureBuilt()

    Achievements.onUnlock = function(def, info)
        CelebrateOverlay.PlayAchievement(def, info)
    end
    Achievements.onChanged = Kit.RefreshChrome
    Kit.HasUnseenAchievements = Achievements.HasUnseen

    local devList = DevConsole.Build()
    for _, d in ipairs(devList) do
        pages[#pages + 1] = d
    end

    hostPanel = UI.Panel {
        id = "hostPanel",
        position = "absolute",
        left = Canvas.OffsetX(),
        top = 0,
        width = Canvas.Width(),
        height = "100%",
        pointerEvents = "box-none",
        children = pages,
    }

    local root = UI.Panel {
        id = "gameRoot",
        width = "100%",
        height = "100%",
        pointerEvents = "box-none",
        children = {
            hostPanel,
            Kit.Canvas {
                pointerEvents = "none",
                zIndex = 200,
                onDraw = function(vg) drawGlobalOverlay(vg) end,
            },
        },
    }

    UI.SetRoot(root)
    SubscribeToEvent("Update", "HandleUpdate")
    SubscribeToEvent("KeyDown", "HandleKeyDown")
    SubscribeToEvent("MouseWheel", "HandleMouseWheel")

    local bootStage, bootData = parseBootStage()
    if bootData.qaBoot then
        Tutorial.SetQaMuted(true)
    end
    App.onEnter = function(name)
        Audio.OnStageEnter(name)
    end
    _G.GameRuntime = { App = App, Audio = Audio, Gfx = Gfx, Modals = Modals, Task = Task, Kit = Kit, MinePreload = MinePreload, UI = UI, Store = Store, Backpack = Backpack, Warehouse = Warehouse, RoughAppraiseModal = RoughAppraiseModal, OwnedPicker = OwnedPicker, MountHelper = MountHelper, PieceDetailModal = PieceDetailModal, Tutorial = Tutorial, Achievements = Achievements, AchievementModal = AchievementModal, CelebrateOverlay = CelebrateOverlay, MineSummaryModal = MineSummaryModal, Require = require }
    App.Goto(bootStage, bootData, true)
    print("=== 《宝匠：从矿工到珠宝大师》启动 -> " .. bootStage .. " ===")
end

function Stop()
    Store.Flush()
    Audio.StopAll()
    UI.Shutdown()
end

local updateErrCounts = {}
local function safeCall(tag, fn, arg)
    local ok, err = pcall(fn, arg)
    if not ok then
        local n = (updateErrCounts[tag] or 0) + 1
        updateErrCounts[tag] = n
        if n <= 5 or n % 60 == 0 then
            print(string.format("[Main:%s] error (#%d): %s", tag, n, tostring(err)))
        end
    end
end

---@param _ string
---@param eventData UpdateEventData
function HandleUpdate(_, eventData)
    local dt = math.min(0.05, math.max(0.0, eventData["TimeStep"]:GetFloat()))
    safeCall("viewport", applyViewport)
    safeCall("syncHost", syncHost)
    safeCall("Task", Task.Update, dt)
    safeCall("App", App.Update, dt)
    safeCall("MinePreload", MinePreload.Tick, dt)
    safeCall("Audio", Audio.Update, dt)
    safeCall("Toast", Kit.UpdateToast, dt)
    safeCall("Celebrate", CelebrateOverlay.Update, dt)
    safeCall("MineSummary", MineSummaryModal.Update, dt)
    safeCall("Tutorial", Tutorial.Update, dt)
    safeCall("Store", Store.Tick, dt)
end

---@param _ string
---@param eventData KeyDownEventData
function HandleKeyDown(_, eventData)
    local key = eventData["Key"]:GetInt()
    DevConsole.HandleKeyDown(key)
end

---@param _ string
---@param eventData MouseWheelEventData
function HandleMouseWheel(_, eventData)
    local wheel = eventData["Wheel"]:GetInt()
    if wheel ~= 0 and App.stages and App.stages.mine and App.stages.mine.OnWheel then
        App.stages.mine.OnWheel(wheel)
    end
end
