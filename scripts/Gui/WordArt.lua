-- 擦窗表现专属书法艺术字图集查询与绘制
local Draw = require("Gui/Draw")

local M = {}

local PATHS = {
    -- 至臻 / 爆款（2×2 + 2×3）
    diwanglv      = "Textures/WordArt/wa_diwanglv.png",
    bolizhong     = "Textures/WordArt/wa_bolizhong.png",
    dahongpao     = "Textures/WordArt/wa_dahongpao.png",
    qiyingguang   = "Textures/WordArt/wa_qiyingguang.png",
    yangzhibai    = "Textures/WordArt/wa_yangzhibai.png",
    tianhuangdong = "Textures/WordArt/wa_tianhuangdong.png",
    shizihong     = "Textures/WordArt/wa_shizihong.png",
    diwanglan     = "Textures/WordArt/wa_diwanglan.png",
    ziluolan      = "Textures/WordArt/wa_ziluolan.png",
    huangjinhuang = "Textures/WordArt/wa_huangjinhuang.png",
    -- 翡翠 / 名石涨价表现
    yanglv        = "Textures/WordArt/wa_yanglv.png",
    piaolv        = "Textures/WordArt/wa_piaolv.png",
    bingzhong     = "Textures/WordArt/wa_bingzhong.png",
    huangfei      = "Textures/WordArt/wa_huangfei.png",
    mocui         = "Textures/WordArt/wa_mocui.png",
    chundaicai    = "Textures/WordArt/wa_chundaicai.png",
    guihuahuang   = "Textures/WordArt/wa_guihuahuang.png",
    xianjixue     = "Textures/WordArt/wa_xianjixue.png",
    bocailv       = "Textures/WordArt/wa_bocailv.png",
    qingbairun    = "Textures/WordArt/wa_qingbairun.png",
    mansehong     = "Textures/WordArt/wa_mansehong.png",
    sajinqing     = "Textures/WordArt/wa_sajinqing.png",
    -- 跌价 / 裂纹 / 棉絮表现
    yuyinlie      = "Textures/WordArt/wa_yuyinlie.png",
    jianliewen    = "Textures/WordArt/wa_jianliewen.png",
    mianxuzhong   = "Textures/WordArt/wa_mianxuzhong.png",
    jianmianxu    = "Textures/WordArt/wa_jianmianxu.png",
    weijianse     = "Textures/WordArt/wa_weijianse.png",
    chengsedan    = "Textures/WordArt/wa_chengsedan.png",
    -- 通用涨价 & 金币单位
    shuitouzu     = "Textures/WordArt/wa_shuitouzu.png",
    piaohua       = "Textures/WordArt/wa_piaohua.png",
    kaichuangzhang = "Textures/WordArt/wa_kaichuangzhang.png",
    jin           = "Textures/WordArt/wa_jin.png",
}

function M.Has(key)
    return key ~= nil and PATHS[key] ~= nil
end

function M.Measure(vg, key, maxW, maxH)
    local path = key and PATHS[key]
    if not vg or not path then return 0, 0, 0 end
    local handle, iw, ih = Draw.GetImage(vg, path)
    if not handle or handle <= 0 or not iw or iw <= 0 or not ih or ih <= 0 then
        return 0, 0, 0
    end
    local sc = math.min((maxW or iw) / iw, (maxH or ih) / ih)
    return iw * sc, ih * sc, handle
end

function M.Draw(vg, key, cx, cy, maxW, maxH, alpha, tint)
    local path = key and PATHS[key]
    if not vg or not path then return false end
    return Draw.ImageBox(vg, path, cx, cy, maxW, maxH, 0, alpha, tint)
end

return M
