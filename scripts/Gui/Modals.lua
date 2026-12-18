-- 全局弹窗（一次建好、只切换显隐）：总设置、2次红字确认重置、更新公告、云档失败弹窗
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Kit = require("Gui/Kit")
local Audio = require("Core/Audio")
local Store = require("Core/Store")
local UpdateNotes = require("Core/UpdateNotes")
local Achievements = require("Core/Achievements")
local AchievementModal = require("Gui/AchievementModal")

local M = {}
local C = Theme.C

local settingsMask, notesMask, cloudMask, reset1Mask, reset2Mask
local musicToggle, soundToggle, localStatLbl, cloudStatLbl, achStatLbl, codeInput, codeFeedbackLbl
local noteRedDot, achRedDot, notesListPanel
local onResetDoneCb

local function closeAll()
    if settingsMask then settingsMask:SetVisible(false) end
    if notesMask then notesMask:SetVisible(false) end
    if cloudMask then cloudMask:SetVisible(false) end
    if reset1Mask then reset1Mask:SetVisible(false) end
    if reset2Mask then reset2Mask:SetVisible(false) end
    AchievementModal.Close()
end

local function refreshSaveLabels()
    if not localStatLbl or not cloudStatLbl then return end
    local lt = Store.FormatTime(Store.localSavedAt)
    local ct = Store.FormatTime(Store.cloudSavedAt)
    localStatLbl:SetText("本地：" .. Store.localStatus .. " " .. lt)
    cloudStatLbl:SetText("云端：" .. Store.cloudStatus .. " " .. ct)
    if achStatLbl then
        local done, total = Achievements.Summary()
        achStatLbl:SetText(string.format("里程成就：已达成 %d/%d", math.floor(done), math.floor(total)))
    end
    if achRedDot then
        achRedDot:SetVisible(Achievements.HasUnseen())
    end
end

local function openUpdateNotes()
    if UpdateNotes.MarkRead(Store.prefs) then
        Store.SavePrefs()
        Kit.RefreshChrome()
    end
    if noteRedDot then noteRedDot:SetVisible(false) end
    if settingsMask then settingsMask:SetVisible(false) end
    if notesMask then notesMask:SetVisible(true) end
end

local function buildModalBox(title, children, maxW)
    return Kit.SkinPanel {
        skin = "modal",
        width = "90%",
        maxWidth = maxW or 390,
        padding = 20,
        gap = 12,
        pointerEvents = "auto",
        onClick = function() end,
        children = {
            UI.Label {
                text = title,
                fontSize = 17,
                fontFamily = Theme.Family(title, "serif"),
                fontWeight = "bold",
                fontColor = C.gold,
                alignSelf = "center",
            },
            table.unpack(children),
        },
    }
end

local function buildNotesCards()
    local rows = {}
    for idx, entry in ipairs(UpdateNotes.ENTRIES) do
        local itemWidgets = {}
        for _, line in ipairs(entry.items) do
            itemWidgets[#itemWidgets + 1] = UI.Panel {
                width = "100%",
                flexDirection = "row",
                alignItems = "flex-start",
                gap = 6,
                children = {
                    UI.Label {
                        text = "·",
                        fontSize = 13,
                        fontColor = C.gold,
                        flexShrink = 0,
                    },
                    UI.Panel {
                        flexGrow = 1,
                        flexBasis = 0,
                        flexShrink = 1,
                        minWidth = 0,
                        children = {
                            UI.Label {
                                text = line,
                                fontSize = 13,
                                fontFamily = "serif",
                                fontColor = C.text,
                                whiteSpace = "normal",
                            },
                        },
                    },
                },
            }
        end

        rows[#rows + 1] = Kit.SkinPanel {
            skin = "card",
            width = "100%",
            padding = 12,
            gap = 6,
            children = {
                UI.Panel {
                    width = "100%",
                    flexDirection = "row",
                    justifyContent = "space-between",
                    alignItems = "center",
                    children = {
                        UI.Label {
                            text = entry.title .. " · " .. entry.date,
                            fontSize = 13,
                            fontFamily = "serif",
                            fontWeight = "bold",
                            fontColor = idx == 1 and C.gold or C.text2,
                        },
                        UI.Label {
                            text = idx == 1 and "最新" or "",
                            fontSize = 11,
                            fontColor = C.cinnabar2,
                        },
                    },
                },
                table.unpack(itemWidgets),
            },
        }
    end
    return rows
end

function M.Build(opts)
    opts = opts or {}
    onResetDoneCb = opts.onResetDone

    Store.onStatusChanged = refreshSaveLabels
    Store.onCloudError = function()
        if cloudMask then cloudMask:SetVisible(true) end
    end

    musicToggle = UI.Toggle {
        value = Audio.IsMusicEnabled(),
        label = "游戏音乐",
        labelTextColor = C.text,
        labelFontColor = C.text,
        labelFontSize = 14,
        trackBg = { 21, 29, 27, 240 },
        trackBorderColor = C.line2,
        trackCheckedBgColor = { 46, 146, 98, 245 },
        trackCheckedBorderColor = C.gold,
        thumbColor = { 176, 186, 178, 255 },
        thumbCheckedColor = { 126, 236, 176, 255 },
        onChange = function(_, v)
            Audio.SetMusicEnabled(v)
            Store.prefs.music = v
            Store.SavePrefs()
            Audio.Play("click")
        end,
    }

    soundToggle = UI.Toggle {
        value = Audio.IsEnabled(),
        label = "游戏音效",
        labelTextColor = C.text,
        labelFontColor = C.text,
        labelFontSize = 14,
        trackBg = { 21, 29, 27, 240 },
        trackBorderColor = C.line2,
        trackCheckedBgColor = { 46, 146, 98, 245 },
        trackCheckedBorderColor = C.gold,
        thumbColor = { 176, 186, 178, 255 },
        thumbCheckedColor = { 126, 236, 176, 255 },
        onChange = function(_, v)
            Audio.SetEnabled(v)
            Store.prefs.sound = v
            Store.SavePrefs()
            Audio.Play("click")
        end,
    }

    localStatLbl = UI.Label { text = "本地：就绪", fontSize = 12, fontColor = C.text2 }
    cloudStatLbl = UI.Label { text = "云端：本地模式", fontSize = 12, fontColor = C.text2 }
    achStatLbl = UI.Label { text = "里程成就：已达成 0/36", fontSize = 12, fontColor = C.jade }

    codeInput = UI.TextField {
        flexGrow = 1,
        height = 40,
        placeholder = "输入兑换码",
        fontSize = 13,
        textColor = C.text,
        placeholderColor = C.text3,
        backgroundColor = { 16, 13, 11, 240 },
        borderColor = C.line2,
        focusedBorderColor = C.gold,
    }
    codeFeedbackLbl = UI.Label { text = "", fontSize = 12, fontColor = C.gold }

    noteRedDot = UI.Panel {
        width = 8,
        height = 8,
        borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute",
        right = -2,
        top = -2,
        visible = UpdateNotes.HasUnread(Store.prefs),
        pointerEvents = "none",
    }
    Kit.RegisterRedDot(noteRedDot)

    achRedDot = UI.Panel {
        width = 8,
        height = 8,
        borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute",
        right = -2,
        top = -2,
        visible = Achievements.HasUnseen(),
        pointerEvents = "none",
    }
    Kit.RegisterAchRedDot(achRedDot)

    local achWrapBtn = UI.Panel {
        flexGrow = 1,
        overflow = "visible",
        children = {
            Kit.Btn {
                text = "里程成就",
                variant = "gold",
                width = "100%",
                height = 42,
                onClick = function()
                    Audio.Play("click")
                    settingsMask:SetVisible(false)
                    AchievementModal.Open()
                end,
            },
            achRedDot,
        },
    }

    local notesWrapBtn = UI.Panel {
        flexGrow = 1,
        overflow = "visible",
        children = {
            Kit.Btn {
                text = "更新公告",
                variant = "secondary",
                width = "100%",
                height = 42,
                onClick = openUpdateNotes,
            },
            noteRedDot,
        },
    }

    settingsMask = UI.Panel {
        id = "settingsModalMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 124 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 60,
        pointerEvents = "auto",
        onClick = function() settingsMask:SetVisible(false) end,
        children = {
            buildModalBox("设置与存档", {
                UI.Panel {
                    width = "100%",
                    flexDirection = "row",
                    justifyContent = "space-between",
                    alignItems = "center",
                    gap = 10,
                    children = { musicToggle, soundToggle },
                },
                Kit.SkinPanel {
                    skin = "card",
                    width = "100%",
                    padding = 10,
                    gap = 4,
                    children = {
                        UI.Label { text = "自动存档：本地30秒 · 云120秒", fontSize = 11, fontColor = C.text3 },
                        localStatLbl,
                        cloudStatLbl,
                        achStatLbl,
                    },
                },
                UI.Panel {
                    width = "100%",
                    flexDirection = "row",
                    gap = 8,
                    children = { achWrapBtn, notesWrapBtn },
                },
                UI.Panel {
                    width = "100%",
                    flexDirection = "row",
                    gap = 8,
                    children = {
                        Kit.Btn {
                            text = "立即保存",
                            variant = "secondary",
                            flexGrow = 1,
                            height = 42,
                            onClick = function()
                                Store.SaveLocal(false)
                                if Store.IsCloudAvailable() then
                                    Store.SaveCloud("manual", function(ok)
                                        refreshSaveLabels()
                                        Kit.ShowToast(ok and "双端已保存" or "本地已存·云端失败", not ok)
                                    end)
                                else
                                    refreshSaveLabels()
                                    Kit.ShowToast("已保存本地存档")
                                end
                            end,
                        },
                        Kit.Btn {
                            text = "重置存档",
                            variant = "danger",
                            flexGrow = 1,
                            height = 42,
                            onClick = function()
                                settingsMask:SetVisible(false)
                                reset1Mask:SetVisible(true)
                            end,
                        },
                    },
                },
                UI.Panel {
                    width = "100%",
                    flexDirection = "row",
                    gap = 8,
                    alignItems = "center",
                    children = {
                        codeInput,
                        Kit.Btn {
                            text = "兑换",
                            variant = "secondary",
                            width = 76,
                            height = 40,
                            onClick = function()
                                local ok, msg = Store.Redeem(codeInput.props.value)
                                codeFeedbackLbl:SetText(msg)
                                codeFeedbackLbl:SetFontColor(ok and C.jade or C.warn)
                                Kit.RefreshChrome()
                                Kit.ShowToast(msg, not ok)
                            end,
                        },
                    },
                },
                codeFeedbackLbl,
                UI.Panel {
                    width = "100%",
                    alignItems = "center",
                    children = {
                        Kit.Btn {
                            text = "关闭",
                            variant = "secondary",
                            width = 180,
                            height = 40,
                            onClick = function() settingsMask:SetVisible(false) end,
                        },
                    },
                },
            }),
        },
    }

    -- 2 次红色警告确认重置弹窗
    reset1Mask = UI.Panel {
        id = "resetConfirm1Mask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 124 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 70,
        pointerEvents = "auto",
        children = {
            buildModalBox("警告：重置存档", {
                UI.Label {
                    text = "将清除本地与云端全部进度且无法恢复！",
                    fontSize = 14,
                    fontFamily = "serif",
                    fontWeight = "bold",
                    fontColor = C.danger,
                    whiteSpace = "normal",
                },
                UI.Panel {
                    width = "100%",
                    flexDirection = "row",
                    gap = 10,
                    children = {
                        Kit.Btn {
                            text = "取消",
                            variant = "secondary",
                            flexGrow = 1,
                            onClick = function()
                                reset1Mask:SetVisible(false)
                                settingsMask:SetVisible(true)
                            end,
                        },
                        Kit.Btn {
                            text = "继续重置",
                            variant = "danger",
                            flexGrow = 1,
                            onClick = function()
                                reset1Mask:SetVisible(false)
                                reset2Mask:SetVisible(true)
                            end,
                        },
                    },
                },
            }),
        },
    }

    reset2Mask = UI.Panel {
        id = "resetConfirm2Mask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 124 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 75,
        pointerEvents = "auto",
        children = {
            buildModalBox("最后确认", {
                UI.Label {
                    text = "点击后立刻清空所有藏品与资金，绝无撤销！",
                    fontSize = 14,
                    fontFamily = "serif",
                    fontWeight = "bold",
                    fontColor = C.danger,
                    whiteSpace = "normal",
                },
                UI.Panel {
                    width = "100%",
                    flexDirection = "row",
                    gap = 10,
                    children = {
                        Kit.Btn {
                            text = "取消保留",
                            variant = "secondary",
                            flexGrow = 1,
                            onClick = function()
                                reset2Mask:SetVisible(false)
                            end,
                        },
                        Kit.Btn {
                            text = "彻底清空",
                            variant = "danger",
                            flexGrow = 1,
                            onClick = function()
                                Store.Reset()
                                refreshSaveLabels()
                                Kit.RefreshChrome()
                                closeAll()
                                Kit.ShowToast("存档已清空重开")
                                if onResetDoneCb then onResetDoneCb() end
                            end,
                        },
                    },
                },
            }),
        },
    }

    notesListPanel = UI.ScrollView {
        width = "100%",
        maxHeight = 320,
        contentGap = 8,
        children = buildNotesCards(),
    }

    notesMask = UI.Panel {
        id = "updateNotesModalMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 124 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 65,
        pointerEvents = "auto",
        children = {
            buildModalBox("更新公告", {
                notesListPanel,
                Kit.Btn {
                    text = "知道了",
                    variant = "gold",
                    width = "100%",
                    onClick = function() notesMask:SetVisible(false) end,
                },
            }),
        },
    }

    cloudMask = UI.Panel {
        id = "cloudErrorModalMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 8, 10, 9, 124 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 80,
        pointerEvents = "auto",
        children = {
            buildModalBox("云档读取失败", {
                UI.Label {
                    text = "未拉取到云端存档，可重试或暂用本地",
                    fontSize = 13,
                    fontFamily = "serif",
                    fontColor = C.warn,
                    whiteSpace = "normal",
                },
                UI.Panel {
                    width = "100%",
                    flexDirection = "row",
                    gap = 10,
                    children = {
                        Kit.Btn {
                            text = "暂用本地",
                            variant = "secondary",
                            flexGrow = 1,
                            onClick = function()
                                cloudMask:SetVisible(false)
                            end,
                        },
                        Kit.Btn {
                            text = "重试读档",
                            variant = "gold",
                            flexGrow = 1,
                            onClick = function()
                                cloudMask:SetVisible(false)
                                Store.FetchCloud(function(ok)
                                    Kit.RefreshChrome()
                                    Kit.ShowToast(ok and "云档读取成功" or "读取仍失败", not ok)
                                end)
                            end,
                        },
                    },
                },
            }),
        },
    }

    Kit.OnOpenSettings = M.OpenSettings
    refreshSaveLabels()
    return { settingsMask, reset1Mask, reset2Mask, notesMask, cloudMask }
end

function M.OpenSettings()
    closeAll()
    if musicToggle and musicToggle.SetValue then musicToggle:SetValue(Audio.IsMusicEnabled()) end
    if soundToggle and soundToggle.SetValue then soundToggle:SetValue(Audio.IsEnabled()) end
    refreshSaveLabels()
    if settingsMask then settingsMask:SetVisible(true) end
end

function M.ShowCloudError()
    if cloudMask then cloudMask:SetVisible(true) end
end

function M.IsAnyOpen()
    return (settingsMask ~= nil and settingsMask:IsVisible() == true)
        or (notesMask ~= nil and notesMask:IsVisible() == true)
        or (cloudMask ~= nil and cloudMask:IsVisible() == true)
        or (reset1Mask ~= nil and reset1Mask:IsVisible() == true)
        or (reset2Mask ~= nil and reset2Mask:IsVisible() == true)
end

function M._GetQa()
    return {
        settingsMask = settingsMask,
        musicToggle = musicToggle,
        soundToggle = soundToggle,
        achStatLbl = achStatLbl,
        achRedDot = achRedDot,
    }
end

return M
