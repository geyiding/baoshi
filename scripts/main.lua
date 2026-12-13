-- ============================================================================
-- 从矿工到珠宝大师 (From Miner to Jewelry Master)
-- 项目骨架: 空项目, 手机竖屏
-- UI 系统: urhox-libs/UI (Yoga Flexbox + NanoVG)
-- ============================================================================

local UI = require("urhox-libs/UI")

local CONFIG = {
    Title = "从矿工到珠宝大师",
}

---@type Widget|nil
local uiRoot_ = nil

function Start()
    graphics.windowTitle = CONFIG.Title

    InitUI()
    CreateUI()

    SubscribeToEvents()

    print("=== Game Started: " .. CONFIG.Title .. " ===")
end

function Stop()
    UI.Shutdown()
end

function InitUI()
    UI.Init({
        fonts = {
            { family = "sans", weights = {
                normal = "Fonts/MiSans-Regular.ttf",
            } }
        },
        scale = UI.Scale.DEFAULT,
    })
end

function SubscribeToEvents()
    SubscribeToEvent("Update", "HandleUpdate")
end

function CreateUI()
    uiRoot_ = UI.Panel {
        id = "gameUI",
        width = "100%",
        height = "100%",
        justifyContent = "center",
        alignItems = "center",
        backgroundColor = { 24, 20, 32, 255 },
        pointerEvents = "box-none",
        children = {
            UI.SafeAreaView {
                width = "100%",
                height = "100%",
                justifyContent = "center",
                alignItems = "center",
                children = {
                    UI.Panel {
                        width = "90%",
                        maxWidth = 360,
                        padding = 32,
                        gap = 12,
                        backgroundColor = { 30, 35, 50, 230 },
                        borderRadius = 16,
                        borderWidth = 1,
                        borderColor = { 80, 90, 120, 100 },
                        alignItems = "center",
                        children = {
                            UI.Label {
                                text = CONFIG.Title,
                                fontSize = 22,
                                fontColor = { 255, 255, 255, 255 },
                            },
                            UI.Label {
                                text = "项目已就绪",
                                fontSize = 12,
                                fontColor = { 140, 160, 200, 180 },
                            },
                        }
                    }
                }
            }
        }
    }

    UI.SetRoot(uiRoot_)
end

---@param eventType string
---@param eventData UpdateEventData
function HandleUpdate(eventType, eventData)
    local timeStep = eventData["TimeStep"]:GetFloat()
end
