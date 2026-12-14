-- 更新公告数据与未读指纹（最新一期永远在首位）
local M = {}

M.ENTRIES = {
    {
        date = "2026-12-14",
        title = "精工典藏优化版",
        items = {
            "主页改纯2D高清展柜，点入单件开启3D",
            "全局取消自动旋转，全面减负省电",
            "新增切工价值博弈、工艺难度与指定委托",
            "修复镶嵌宝石歪斜并上线11石68款图文图鉴",
        },
    },
    {
        date = "2026-12-13",
        title = "开业初版",
        items = {
            "开放深岩矿洞采集原石",
            "实装剥岩设计与刻面抛光",
            "实装戒托吊坠镶嵌与展柜",
        },
    },
}

function M.Latest()
    return M.ENTRIES[1]
end

function M.LatestId()
    local e = M.ENTRIES[1]
    if not e then return "" end
    local raw = e.date .. "|" .. e.title .. "|" .. table.concat(e.items, "|")
    local h = 5381
    for i = 1, #raw do
        h = (h * 33 + raw:byte(i)) % 2147483647
    end
    return string.format("%s#%d", e.date, h)
end

function M.HasUnread(prefsOrState)
    local id = M.LatestId()
    if id == "" then return false end
    local seen = prefsOrState and prefsOrState.seenUpdateNoteId or ""
    return seen ~= id
end

function M.MarkRead(prefsOrState)
    local id = M.LatestId()
    if id == "" or not prefsOrState then return false end
    if prefsOrState.seenUpdateNoteId ~= id then
        prefsOrState.seenUpdateNoteId = id
        return true
    end
    return false
end

return M
