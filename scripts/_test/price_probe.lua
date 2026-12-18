-- 理论最优料估值：直接调 Judge 公式，代入各线参数上限
local Judge = require("Core/Judge")
local Config = require("Config")

function Start()
    local ok, err = pcall(function()
        -- 宝石线：深潜钻石 臻品 圆明亮(含dispBonus) 帕拉伊巴? 不——钻石最高 fancy_blue 4.8
        local cases = {
            { "深潜钻石 4ct 臻+蓝钻异象 铂胸针", { species="diamond", sat=0.05, clarity=0, polish=1, cut="round", carat=4, tierErr={t=0}, seed=1, kind="brooch", metal="platinum", phenom="fancy_blue" } },
            { "深潜钻石 8ct 臻+粉钻 铂胸针",      { species="diamond", sat=0.05, clarity=0, polish=1, cut="round", carat=8, tierErr={t=0}, seed=1, kind="brooch", metal="platinum", phenom="fancy_pink" } },
            { "海蓝宝 6ct 臻+帕拉伊巴(12x) 素面",  { species="aquamarine", sat=0.95, clarity=0, polish=1, cut="cabochon", carat=6, tierErr={t=0}, seed=1, kind="ring", metal="platinum", phenom="paraiba" } },
            { "钻石 6ct 臻+星河 素面 铂坠",        { species="diamond", sat=0.05, clarity=0, polish=1, cut="cabochon", carat=6, tierErr={t=0}, seed=1, kind="pendant", metal="platinum", phenom="galaxy" } },
        }
        for _, c in ipairs(cases) do
            local r = Judge.JudgeGem(c[2])
            local sell = math.floor(r.value * 1.30 + 0.5)  -- 满级卖台 1.15+琥珀0.15
            log:Write(LOG_INFO, string.format("[v] %s  估价=%s 到手≈%s (g=%s unique=%s)", c[1], tostring(r.value), tostring(sell), tostring(r.grade), tostring(r.unique)))
        end
        -- 玉石线：田黄玻璃地 手镯 孤品+异象 顶配
        local jc = {
            { "田黄 z0.97 juhuang g0.9 手镯 龙石种x3.4 无瑕疵", { stone="tianhuang", zhong=0.97, hue="juhuang", green=0.9, cotton=0, dirt=0, moss=0, cracked=false, crackCount=0, polish=1, shape=1, product="seal", phenom="dragon_stone" } },
            { "田黄 z0.97 juhuang g0.9 雕件 俏色满分",           { stone="tianhuang", zhong=0.97, hue="juhuang", green=0.9, cotton=0, dirt=0, moss=0, cracked=false, crackCount=0, polish=1, shape=1, product="carving" } },
            { "翡翠 z0.97 帝王绿 g0.9 手镯 满工",                { stone="jade", zhong=0.97, hue="green", green=0.9, cotton=0.02, dirt=0, moss=0, cracked=false, crackCount=0, polish=1, shape=1, product="bangle" } },
            { "翡翠 z0.97 绿 龙石种 手镯",                       { stone="jade", zhong=0.97, hue="green", green=0.9, cotton=0.02, dirt=0, moss=0, cracked=false, crackCount=0, polish=1, shape=1, product="bangle", phenom="dragon_stone" } },
        }
        for _, c in ipairs(jc) do
            local r = Judge.JudgeJade(c[2])
            local sell = math.floor(r.value * 1.30 + 0.5)
            log:Write(LOG_INFO, string.format("[v] %s  估价=%s 到手≈%s (g=%s unique=%s)", c[1], tostring(r.value), tostring(sell), tostring(r.grade), tostring(r.unique)))
        end
        -- 高定手串：16 颗全钻 满镶精镶 金料
        local Melee = require("Data/MultiData")
        local seats = {}
        for i = 1, 16 do seats[i] = "diamond" end
        local ev = Melee.Evaluate(seats, 16, nil)
        local prog = {}
        for i = 1, 16 do prog[i] = 1.0 end
        local craft = Melee.Craft(prog, 16)
        local t = Melee.JudgeTennis(ev, craft, "gold", "beads", "gold_spacer")
        log:Write(LOG_INFO, string.format("[v] 古法手串 16钻 满镶精镶+鎏金隔珠 估价=%s 到手≈%s", tostring(t.value), tostring(math.floor(t.value * 1.30 + 0.5))))
        -- 单颗配石价值核对
        log:Write(LOG_INFO, "[v] 钻石配石单价=" .. tostring(Melee.UnitValue("diamond")) .. " ×16=" .. tostring(Melee.UnitValue("diamond") * 16))
    end)
    if not ok then
        log:Write(LOG_ERROR, "[v] crashed: " .. tostring(err))
    end
    engine:Exit()
end
