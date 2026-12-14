-- 更新公告数据与未读指纹（最新一期永远在首位）
local M = {}

M.ENTRIES = {
    {
        date = "2026-12-14",
        title = "矿洞矿囊统一版",
        items = {
            "重构极简矿洞网格矿囊与未解原石外皮",
            "矿壁、矿囊与3D开石形状比例完全统一",
            "新增田黄石、鸡血石、和田玉与方章牌形",
            "修复剥皮坍缩并加镜头缩放与平面品相图",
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
