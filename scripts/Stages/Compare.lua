-- 品相横比：五级（残/次/良/珍/臻）同台比看 + 盲看考验
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Cuts = require("Data/Cuts")
local Gem = require("Gem/Gem")
local Species = require("Data/Species")
local Judge = require("Core/Judge")
local JadeData = require("Data/JadeData")
local JadeMat = require("Jade/JadeMat")
local Bench = require("Stages/Bench")
local App = require("App")

local M = {}
local C = Theme.C

---@type table|nil
local S = nil
---@type table|nil
local page, blindBtn
---@type table<string, table>
local tabBtns = {}

local TABS = {
    { id = "amethyst", name = "紫水晶" },
    { id = "aquamarine", name = "海蓝宝" },
    { id = "emerald", name = "祖母绿" },
    { id = "ruby", name = "红宝石" },
    { id = "sapphire", name = "蓝宝石" },
    { id = "demantoid", name = "翠榴石" },
    { id = "diamond", name = "钻石" },
    { id = "jade", name = "翡翠" },
}

local GEM_PRESETS = {
    { seal = "残", trait = "重瑕漏光", satMul = 0.42, clarity = 0.78, cloud = 0.35, polish = 0.45, scale = 0.85 },
    { seal = "次", trait = "浅淡偏糊", satMul = 0.65, clarity = 0.45, cloud = 0.18, polish = 0.68, scale = 0.92 },
    { seal = "良", trait = "色明微瑕", satMul = 0.86, clarity = 0.22, cloud = 0.05, polish = 0.86, scale = 0.98 },
    { seal = "珍", trait = "色正火足", satMul = 1.00, clarity = 0.08, cloud = 0.00, polish = 0.96, scale = 1.04 },
    { seal = "臻", trait = "无瑕满火", satMul = 1.06, clarity = 0.01, cloud = 0.00, polish = 1.00, scale = 1.10 },
}

local JADE_PRESETS = {
    { seal = "残", trait = "豆种泛棉", zhong = 0.16, colorAmt = 0.15, cotton = 0.42, polish = 0.55 },
    { seal = "次", trait = "糯种偏白", zhong = 0.34, colorAmt = 0.30, cotton = 0.22, polish = 0.72 },
    { seal = "良", trait = "糯冰飘绿", zhong = 0.52, colorAmt = 0.55, cotton = 0.10, polish = 0.88 },
    { seal = "珍", trait = "冰种阳绿", zhong = 0.74, colorAmt = 0.78, cotton = 0.04, polish = 0.96 },
    { seal = "臻", trait = "玻璃帝王", zhong = 0.92, colorAmt = 0.95, cotton = 0.01, polish = 1.00 },
}

-- 2+2+1 五宫格台位（适配 9:16 竖屏）
local SLOTS = {
    Vector3(-1.32, 1.32, 0),
    Vector3(1.32, 1.32, 0),
    Vector3(-1.32, -0.10, 0),
    Vector3(1.32, -0.10, 0),
    Vector3(0.00, -1.52, -0.15),
}

local function buildComparison(kind)
    if not S then return end
    if S.group then S.group:Remove() end
    S.items = {}
    S.kind = kind
    S.group = S.root:CreateChild("CompareGroup")

    for k, btn in pairs(tabBtns) do
        btn:SetStyle({ borderColor = k == kind and C.gold or C.line2 })
    end

    if kind == "jade" then
        for i, pr in ipairs(JADE_PRESETS) do
            local wrap = S.group:CreateChild("J" .. i)
            wrap.position = SLOTS[i]
            local rough = JadeData.MakeJadeRough(500 + i * 37, { zhong = pr.zhong, hue = "green", colorAmt = pr.colorAmt, cotton = pr.cotton })
            local jp = JadeMat.CreatePiece(wrap, rough, { kind = "buckle", polish = pr.polish, steps = 12 })
            jp.node.scale = Vector3(0.76, 0.76, 0.76)
            wrap.rotation = Quaternion(-18, -20 + i * 8, 0)
            S.items[i] = { wrap = wrap, jp = jp, seal = pr.seal, trait = pr.trait, anchor = SLOTS[i] + Vector3(0, -0.74, 0) }
        end
    else
        local sp = Species.SPECIES[kind] or Species.SPECIES.sapphire
        local planes = Cuts.NormalizeCut(Cuts.CUTS.round.make()).planes
        for i, pr in ipairs(GEM_PRESETS) do
            local wrap = S.group:CreateChild("G" .. i)
            wrap.position = SLOTS[i]
            local sat = kind == "diamond" and (1.0 - pr.satMul * 0.85) or (1.05 * pr.satMul)
            local gem = Gem.new(wrap, {
                species = kind,
                sat = sat,
                clarity = pr.clarity,
                cloud = pr.cloud,
                seed = 300 + i * 19,
                planes = planes,
            })
            gem:SetPolishAll(pr.polish)
            gem:SetMaxBounces(3)
            gem.node.scale = Vector3(pr.scale * 0.62, pr.scale * 0.62, pr.scale * 0.62)
            wrap.rotation = Quaternion(-22, -20 + i * 8, 0)
            S.items[i] = { wrap = wrap, gem = gem, seal = pr.seal, trait = pr.trait, anchor = SLOTS[i] + Vector3(0, -0.68, 0) }
        end
    end
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "展柜",
        onBack = function() App.Goto("cabinet", {}) end,
    }

    tabBtns = {}
    local row1, row2 = {}, {}
    for i, t in ipairs(TABS) do
        local b = Kit.Btn {
            text = t.name,
            variant = "secondary",
            flexGrow = 1,
            height = 34,
            fontSize = 11.5,
            paddingHorizontal = 4,
            onClick = function() buildComparison(t.id) end,
        }
        tabBtns[t.id] = b
        if i <= 4 then row1[#row1 + 1] = b else row2[#row2 + 1] = b end
    end

    blindBtn = Kit.Btn {
        text = "盲看测试",
        variant = "gold",
        width = "100%",
        height = 44,
        onClick = function()
            if not S then return end
            S.blind = not S.blind
            blindBtn:SetText(S.blind and "揭晓品级" or "盲看测试")
            Audio.Play("click")
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.items then return end
            if S.blind then
                Draw.Text(vg, w * 0.5, h - 88, "盲看中 · 仔细对比火彩、通透与内含物", 12, C.gold, "c", "m", "serif", "bold")
                return
            end
            for _, it in ipairs(S.items) do
                local sx, sy = Kit.WorldToCanvas(it.anchor, w, h)
                if sx and sy then
                    Draw.Seal(vg, sx - 26, sy, 22, it.seal)
                    Draw.TextFit(vg, sx - 10, sy, it.trait, 84, 12, C.paper, "l", "m", "serif", "bold")
                end
            end
        end,
        onDown = function(x, y)
            if not S then return end
            S.drag = { x = x, y = y }
        end,
        onMove = function(x, y)
            if not S or not S.drag then return end
            local dx = x - S.drag.x
            S.yaw = S.yaw - dx * 0.45
            S.drag = { x = x, y = y }
        end,
        onUp = function()
            if S then S.drag = nil end
        end,
    }

    page = UI.Panel {
        id = "comparePage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute",
                left = 12,
                right = 12,
                top = 60,
                gap = 6,
                pointerEvents = "box-none",
                children = {
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = row1 },
                    UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = row2 },
                },
            },
            UI.Panel {
                position = "absolute",
                left = 20,
                right = 20,
                bottom = 22,
                pointerEvents = "box-none",
                children = { blindBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    local root = Gfx.scene:CreateChild("CompareStage")
    Bench.Setup(root, { bg = { 0.035, 0.028, 0.026 }, cam = { 0, 0.05, -10.8 }, look = { 0, -0.15, 0 }, fov = 42, floor = false })
    if Gfx.zone then
        Gfx.zone.fogStart = 18
        Gfx.zone.fogEnd = 36
    end

    S = {
        root = root,
        items = {},
        yaw = 0,
        blind = false,
    }
    blindBtn:SetText("盲看测试")
    buildComparison(data.species or "sapphire")
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    if not S.drag then S.yaw = S.yaw + dt * 18.0 end
    for i, it in ipairs(S.items) do
        if it.wrap then
            it.wrap.rotation = Quaternion(-20, S.yaw + i * 12, 0)
        end
        if it.gem then it.gem:Update() end
        if it.jp then it.jp:Update() end
    end
end

function M.Exit()
    if S then
        for _, it in ipairs(S.items or {}) do
            if it.gem then it.gem:Destroy() end
            if it.jp then it.jp:Destroy() end
        end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M