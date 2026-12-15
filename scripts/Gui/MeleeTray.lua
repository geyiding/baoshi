-- 配石盘（光环镶 / 微镶台共用）：7 种配石选色 + 补一包 + 一键铺满 / 清空
-- 只建一次；阶段切换时 SetVisible，数量变化时 Refresh
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local MultiData = require("Data/MultiData")

---@class MeleeTray
---@field panel any
---@field chips table<string, any>
---@field cb table
---@field sel string
---@field buyBtn any
---@field fillBtn any
---@field clearBtn any
local M = {}
M.__index = M

local C = Theme.C

-- 钻石放第一位：光环与手链最常用
M.SLOTS = { "diamond", "ruby", "sapphire", "emerald", "demantoid", "aquamarine", "amethyst" }

-- cb: { onPick(sp), onFill(), onClear(), onBuy(sp), avail(sp) -> 可用颗数 }
---@param cb table
---@return MeleeTray
function M.new(cb)
    local self = setmetatable({ cb = cb, chips = {}, sel = "diamond" }, M)

    local function chip(sp, grow)
        local b = Kit.Btn {
            text = MultiData.SHORT[sp] .. " 0",
            variant = "secondary",
            flexGrow = grow or 1,
            flexBasis = 0,
            height = 40,
            fontSize = 11.5,
            paddingHorizontal = 2,
            onClick = function()
                self.sel = sp
                if cb.onPick then cb.onPick(sp) end
                self:Refresh()
            end,
        }
        self.chips[sp] = b
        return b
    end

    self.buyBtn = Kit.Btn {
        text = "补一包",
        variant = "gold",
        flexGrow = 1.54,
        flexBasis = 0,
        height = 40,
        fontSize = 11,
        paddingHorizontal = 2,
        onClick = function()
            local sp = self.sel
            local cost = MultiData.PackCost(sp)
            if not Economy.SpendMoney(cost, "购入配石：" .. (MultiData.SHORT[sp] or sp)) then
                Kit.ShowToast(string.format("一包%s配石要 %d 金", MultiData.SHORT[sp], cost), true)
                return
            end
            MultiData.Add(Store.state, sp, MultiData.PACK)
            Store.MarkDirty()
            Kit.RefreshChrome()
            Audio.Play("coin")
            Kit.ShowToast(string.format("购入%s配石 %d 颗", MultiData.SHORT[sp], MultiData.PACK))
            if cb.onBuy then cb.onBuy(sp) end
            self:Refresh()
        end,
    }
    self.fillBtn = Kit.Btn {
        text = "一键铺满",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 40,
        fontSize = 12.5,
        onClick = function()
            if cb.onFill then cb.onFill() end
            self:Refresh()
        end,
    }
    self.clearBtn = Kit.Btn {
        text = "全部取下",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 40,
        fontSize = 12.5,
        onClick = function()
            if cb.onClear then cb.onClear() end
            self:Refresh()
        end,
    }

    local row1, row2 = {}, {}
    for i, sp in ipairs(M.SLOTS) do
        if i <= 4 then
            row1[#row1 + 1] = chip(sp, sp == "emerald" and 1.18 or 0.94)
        else
            row2[#row2 + 1] = chip(sp, 0.82)
        end
    end
    row2[#row2 + 1] = self.buyBtn

    self.panel = Kit.SkinPanel {
        skin = "card",
        position = "absolute",
        left = 14,
        right = 14,
        bottom = 78,
        padding = 10,
        gap = 6,
        visible = false,
        pointerEvents = "auto",
        children = {
            UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = row1 },
            UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = row2 },
            UI.Panel { width = "100%", flexDirection = "row", gap = 6, children = { self.fillBtn, self.clearBtn } },
        },
    }
    return self
end

function M:SetVisible(v)
    self.panel:SetVisible(v)
end

function M:Refresh()
    for _, sp in ipairs(M.SLOTS) do
        local b = self.chips[sp]
        local n = self.cb.avail and self.cb.avail(sp) or MultiData.Count(Store.state, sp)
        b:SetText(string.format("%s %d", MultiData.SHORT[sp], math.max(0, n)))
        b:SetStyle({ borderColor = (sp == self.sel) and C.gold or C.line2 })
    end
    self.buyBtn:SetText(string.format("补一包 %d金", MultiData.PackCost(self.sel)))
end

return M
