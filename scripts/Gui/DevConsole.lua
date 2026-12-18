-- 隐藏管理员测试控制台（Fail-Closed）：普通玩家 DOM 中完全不存在
local UI = require("urhox-libs/UI")
local AdminAccess = require("Core/AdminAccess")
local Audio = require("Core/Audio")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Rough = require("Gem/Rough")
local JadeData = require("Data/JadeData")
local Config = require("Config")
local Theme = require("Gui/Theme")
local Kit = require("Gui/Kit")
local App = require("App")
local Modals = require("Gui/Modals")
local Achievements = require("Core/Achievements")

local M = {}
local C = Theme.C

local panelMask, entryBtn, infoLbl
local tabPanels = {}
local activeTab = 1

local function safeRun(fn, msg)
    if not AdminAccess.IsAdmin() then return end
    local ok, err = pcall(fn)
    if not ok then
        print("[DevConsole] err: " .. tostring(err))
        Kit.ShowToast("调试执行异常", true)
    elseif msg then
        Kit.RefreshChrome()
        Kit.ShowToast(msg)
    end
end

local function switchTab(idx)
    activeTab = idx
    for i, p in ipairs(tabPanels) do
        p:SetVisible(i == idx)
    end
end

function M.Toggle()
    if not AdminAccess.IsAdmin() or not panelMask then return end
    local vis = not panelMask.props.visible
    panelMask:SetVisible(vis)
    if vis and infoLbl then
        local uid = AdminAccess.GetCurrentUserId() or "local"
        infoLbl:SetText(string.format("UID:%s 天:%d 藏:%d", uid, Store.state.day or 1, #(Store.state.pieces or {})))
    end
end

function M.HandleKeyDown(key)
    if not AdminAccess.IsAdmin() then return end
    if key == _G.KEY_F9 or key == _G.KEY_BACKQUOTE then
        M.Toggle()
    end
end

function M.IsOpen()
    return panelMask ~= nil and panelMask:IsVisible() == true
end

local function actionBtn(label, fn, msg)
    return Kit.Btn {
        text = label,
        variant = "secondary",
        height = 36,
        minWidth = 86,
        fontSize = 12,
        onClick = function() safeRun(fn, msg) end,
    }
end

function M.Build()
    if not AdminAccess.IsAdmin() then
        return {}
    end

    entryBtn = UI.Button {
        id = "adminConsoleEntry",
        text = "调试",
        position = "absolute",
        left = 8,
        bottom = 12,
        width = 64,
        height = 30,
        paddingHorizontal = 6,
        fontSize = 11,
        fontFamily = "sans",
        fontColor = C.gold,
        backgroundColor = { 24, 19, 16, 200 },
        borderWidth = 1,
        borderColor = C.gold,
        borderRadius = 8,
        zIndex = 90,
        onClick = function()
            Audio.Play("click")
            M.Toggle()
        end,
    }

    infoLbl = UI.Label { text = "Admin", fontSize = 11, fontColor = C.text2 }

    local tabNames = { "资源", "时间", "环节", "原石", "存档" }
    local tabBtns = {}
    for i, t in ipairs(tabNames) do
        tabBtns[i] = Kit.Btn {
            text = t,
            variant = "secondary",
            flexGrow = 1,
            height = 32,
            fontSize = 12,
            paddingHorizontal = 4,
            onClick = function() switchTab(i) end,
        }
    end

    tabPanels[1] = UI.Panel {
        width = "100%",
        flexDirection = "row",
        flexWrap = "wrap",
        gap = 8,
        children = {
            actionBtn("+5万元", function() Economy.AddMoney(50000, "调试加金") end, "+5万元"),
            actionBtn("+50声望", function() Economy.AddFame(50, "调试加声望") end, "+50声望"),
            actionBtn("工坊满级", function()
                for k, u in pairs(Config.UPGRADES) do Store.state.upgrades[k] = u.max end
                Store.MarkDirty()
            end, "全工坊已满级"),
            actionBtn("重置升级", function() Store.state.upgrades = {}; Store.MarkDirty() end, "升级已清零"),
        },
    }

    tabPanels[2] = UI.Panel {
        width = "100%",
        flexDirection = "row",
        flexWrap = "wrap",
        gap = 8,
        visible = false,
        children = {
            actionBtn("推进一天", function() Store.state.day = Store.state.day + 1; Store.state.tripsToday = 0; Store.MarkDirty() end, "已到下一天"),
            actionBtn("跳拍卖日", function()
                local d = Store.state.day or 1
                local add = 7 - (d % 7)
                if add == 7 then add = 7 end
                Store.state.day = d + add
                Store.state.tripsToday = 0
                Store.MarkDirty()
            end, "已至逢七拍卖日"),
            actionBtn("重置今日次数", function() Store.state.tripsToday = 0; Store.MarkDirty() end, "今日次数归零"),
        },
    }

    local stageJump = {
        { "大厅", "home" }, { "工坊", "workshop" }, { "熔炼", "forge" }, { "展柜", "cabinet" }, { "图鉴", "codex" },
        { "下矿", "mine" }, { "坊市", "market_hub" }, { "公盘", "public_auction" }, { "开石", "strip" },
        { "设计", "plan" }, { "刻面", "facet" }, { "抛光", "polish" }, { "镶嵌", "setting" },
        { "切玉", "jadecut" }, { "取料", "jadeplan" }, { "成型", "jadeshape" }, { "揭晓", "reveal" },
        { "经营", "market" },
    }
    local jumpBtns = {}
    for _, sj in ipairs(stageJump) do
        jumpBtns[#jumpBtns + 1] = actionBtn(sj[1], function()
            M.Toggle()
            App.Goto(sj[2], { debug = true })
        end)
    end
    tabPanels[3] = UI.Panel {
        width = "100%",
        flexDirection = "row",
        flexWrap = "wrap",
        gap = 8,
        visible = false,
        children = jumpBtns,
    }

    tabPanels[4] = UI.Panel {
        width = "100%",
        flexDirection = "row",
        flexWrap = "wrap",
        gap = 8,
        visible = false,
        children = {
            actionBtn("塞宝石料", function()
                local s = (os.time() * 31 + #(Store.state.warehouse or {})) % 90000 + 11
                Store.AddWarehouseRough(Rough.MakeRough(s, { force = "ruby" }))
            end, "已放入工坊仓库"),
            actionBtn("塞翡翠料", function()
                local s = (os.time() * 17 + #(Store.state.warehouse or {})) % 90000 + 23
                Store.AddWarehouseRough(JadeData.MakeJadeRough(s))
            end, "已放入工坊仓库"),
            actionBtn("给星光红", function()
                local r = Rough.MakeRough(os.time() % 9000 + 7, { force = "ruby" })
                r.phenom = "star"
                r.originName = "抹谷红宝"
                r.costPaid = 2000
                Store.AddWarehouseRough(r)
            end, "已入仓库星光红"),
            actionBtn("给帝王绿", function()
                local r = JadeData.MakeJadeRough(os.time() % 9000 + 13, { stone = "jade", zhong = 0.88, hue = "green", colorAmt = 0.84, rind = "wusha" })
                r.phenom = "imperial_green"
                r.originName = "帕敢·莫湾基"
                r.costPaid = 1500
                Store.AddWarehouseRough(r)
            end, "已入帝王绿料"),
            actionBtn("给金银矿锭", function()
                Store.AddOre("gold", 6)
                Store.AddOre("silver", 6)
                Store.AddIngot("gold", 3)
                Store.AddIngot("silver", 3)
                Store.AddIngot("rose", 2)
                Store.AddIngot("platinum", 2)
            end, "已补足金银矿与金属锭"),
            actionBtn("赠臻品蓝宝", function()
                Store.AddPiece({
                    kind = "gem", species = "sapphire", cut = "round", sat = 1.05, clarity = 0.02,
                    cloud = 0, seed = 999, carat = 2.68, score = 0.96, grade = 4, price = 280000,
                    mount = "ring", metal = "platinum", prongs = 6, name = "臻品蓝宝铂戒",
                })
            end, "已赠臻品蓝宝"),
        },
    }

    tabPanels[5] = UI.Panel {
        width = "100%",
        flexDirection = "row",
        flexWrap = "wrap",
        gap = 8,
        visible = false,
        children = {
            actionBtn("强制存本地", function() Store.SaveLocal(false) end, "本地已保存"),
            actionBtn("强制存云端", function() Store.SaveCloud("admin") end, "已发起云保存"),
            actionBtn("模拟云错框", function() M.Toggle(); Modals.ShowCloudError() end),
            actionBtn("模拟成就", function() M.Toggle(); Achievements.DebugUnlock("rough_2000w") end),
            actionBtn("清空重开", function() Store.Reset(); App.Goto("home", {}, true) end, "已清档重开"),
        },
    }

    panelMask = UI.Panel {
        id = "adminConsoleMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 0, 0, 0, 175 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 95,
        pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "90%",
                maxWidth = 360,
                padding = 14,
                gap = 10,
                backgroundColor = { 22, 18, 16, 248 },
                borderRadius = 12,
                borderWidth = 1.2,
                borderColor = C.gold,
                children = {
                    UI.Panel {
                        width = "100%",
                        flexDirection = "row",
                        justifyContent = "space-between",
                        alignItems = "center",
                        children = {
                            UI.Label { text = "测试控制台", fontSize = 15, fontColor = C.gold, fontWeight = "bold" },
                            Kit.Btn { text = "关闭", variant = "secondary", width = 60, height = 32, fontSize = 12, onClick = M.Toggle },
                        },
                    },
                    infoLbl,
                    UI.Panel { width = "100%", flexDirection = "row", gap = 4, children = tabBtns },
                    tabPanels[1],
                    tabPanels[2],
                    tabPanels[3],
                    tabPanels[4],
                    tabPanels[5],
                },
            },
        },
    }

    return { entryBtn, panelMask }
end

return M
