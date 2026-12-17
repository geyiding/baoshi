-- 更新公告数据与未读指纹（最新一期永远在首位）
local M = {}

M.ENTRIES = {
    {
        date = "2026-12-17",
        title = "精工台统一入口与选料减负",
        items = {
            "下料与精加工分开，可存切好玉料与抛光裸石",
            "新增精工台，统一汇聚玉雕、镶嵌、打金与微镶",
            "选择金料/辅料改为纯图网格，仅显示已有条目",
            "重绘雕件、耳饰、胸针及微镶手链项链高清图标",
        },
    },
    {
        date = "2026-12-17",
        title = "解压玉雕机与双竹连通修复",
        items = {
            "雕刻改为操控电磨机点按拖移，余料块状崩落",
            "新增大/细磨头与羊毛抛光轮，去除了雕过扣分",
            "修复节节高双竹悬空断离，全部雕件实心一体",
        },
    },
    {
        date = "2026-12-17",
        title = "前厅来客语气与委托单排版",
        items = {
            "委托与卖货客按性格开口，取消杂乱白框气泡",
            "委托改为单张洁净宣纸「2×2」规格表与印章",
            "底栏与页签减负，已接列表同步精简",
        },
    },
    {
        date = "2026-12-17",
        title = "成品库存互通与无事牌精雕",
        items = {
            "新增成品与半成品库存，揭晓自动存库防丢",
            "展柜与库存支持一键上架、下架互通",
            "展柜与库存素面无事牌可直接取去精雕",
            "工坊、委托、鉴证与拍卖全面互通库存",
        },
    },
    {
        date = "2026-12-17",
        title = "坊市俯视路线图上线",
        items = {
            "坊市改为俯视路线图，分三大街区",
            "原石玉市汇聚公盘、公开解石与早市",
            "金工匠街汇聚料行、配石、模具与精炼",
        },
    },
    {
        date = "2026-12-16",
        title = "原石公盘摊位改版",
        items = {
            "原石公盘改为摊位实景陈列选石",
            "未付款仅限转石压灯，禁切禁擦",
            "改为明码标价，付款后可选带回或公切",
            "水胆晶簇改为公盘压灯续航+3秒",
        },
    },
    {
        date = "2026-12-15",
        title = "鉴证中心与前厅改版",
        items = {
            "坊市新增鉴证中心，出常规证与名矿产地大证",
            "前厅点桌看珠宝与证书，按声望高低顺序迎客",
            "新增特急/加急/常规委托期限与违约扣款机制",
            "工坊熔炼更名打金，重排高对比选料塑形面板",
        },
    },
    {
        date = "2026-12-15",
        title = "金银熔铸与坊市扩容",
        items = {
            "矿洞采出金银矿，熔炉提炼金/银/玫瑰金锭",
            "新增4款3D纯金银首饰（手镯/金锁/竹节戒/流苏耳环）",
            "起版镶嵌与微镶改为耗金属锭，无锭可市价急购",
            "市场升级可扩展坊市：含公盘、金银料行与配石",
            "原石仓限18格可扩，切玉无限打灯，满囊横幅提示",
        },
    },
    {
        date = "2026-12-14",
        title = "原石公盘与全球矿区",
        items = {
            "上线原石公盘：强光压灯鉴皮、暗标竞料与邀客合股",
            "翡翠开石新增擦窗半明料竞收与一刀分胜负",
            "新增六射星光、猫眼素面切工及十余种天然异象",
            "开放全球五大传奇矿区、帕敢名场口与矿口承包",
            "新增包厢多客抢拍与神料暴涨战绩榜",
        },
    },
    {
        date = "2026-12-14",
        title = "工作室空间改版",
        items = {
            "主界面改实景工作室，点击展柜/工坊分流进入",
            "底栏调整为下矿、经营、图鉴、设置；品相并入设置",
            "新增匠心工坊工作台，统一承接开石、料盘与研习",
            "经营改为第一人称接待桌，桌前洽谈委托与拍卖",
        },
    },
    {
        date = "2026-12-14",
        title = "精工典藏优化版",
        items = {
            "主页改纯2D高清展柜，点入单件开启3D",
            "全局取消自动旋转，全面减负省电",
            "新增切工价值权衡、工艺难度与指定委托",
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
