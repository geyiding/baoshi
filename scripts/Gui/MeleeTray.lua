-- 配石盘（光环镶 / 微镶台共用）：15 种配石 2 页网格（8 格/页定高防抖）+ 补一包 + 铺满 / 清空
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
---@field slotBtns table[]
---@field slotSpecs (string|nil)[]
---@field pageIdx integer
---@field pageCount integer
---@field cb table
---@field sel string
---@field prevBtn any
---@field nextBtn any
---@field pageLbl any
---@field buyBtn any
---@field fillBtn any
---@field clearBtn any
local M = {}
M.__index = M

local C = Theme.C

-- 钻石放首位，随后按稀珍至常见配石排列（每页 8 格）
M.SLOTS = {
    "diamond", "painite", "taaffeite", "grandidierite",
    "phosphophyllite", "ruby", "sapphire", "emerald",
    "demantoid", "spinel", "tanzanite", "padparadscha",
    "opal", "tourmaline", "topaz", "moonstone",
    "garnet", "aquamarine", "amethyst",
}

local PER_PAGE = 8

-- cb: { onPick(sp), onFill(), onClear(), onBuy(sp), avail(sp) -> 可用颗数 }
---@param cb table
---@return MeleeTray
function M.new(cb)
    local totalPages = math.max(1, math.ceil(#M.SLOTS / PER_PAGE))
    local self = setmetatable({
        cb = cb,
        slotBtns = {},
        slotSpecs = {},
        pageIdx = 1,
        pageCount = totalPages,
        sel = "diamond",
    }, M)

    local function makeSlotBtn(slotPos)
        local b = Kit.Btn {
            text = "钻石 0",
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 38,
            fontSize = 11,
            paddingHorizontal = 2,
            onClick = function()
                local sp = self.slotSpecs[slotPos]
                if not sp then return end
                self.sel = sp
                Audio.Play("click", 0.65)
                if cb.onPick then cb.onPick(sp) end
                self:Refresh()
            end,
        }
        self.slotBtns[slotPos] = b
        return b
    end

    self.prevBtn = Kit.Btn {
        text = "‹", variant = "secondary", width = 32, height = 38, paddingHorizontal = 2, fontSize = 14,
        onClick = function()
            self.pageIdx = (self.pageIdx <= 1) and self.pageCount or (self.pageIdx - 1)
            Audio.Play("click", 0.65)
            self:Refresh()
        end,
    }
    self.pageLbl = UI.Label {
        text = "1/2", width = 30, height = 24, fontSize = 11, fontColor = C.text2,
        textAlign = "center", whiteSpace = "nowrap",
    }
    self.nextBtn = Kit.Btn {
        text = "›", variant = "secondary", width = 32, height = 38, paddingHorizontal = 2, fontSize = 14,
        onClick = function()
            self.pageIdx = (self.pageIdx >= self.pageCount) and 1 or (self.pageIdx + 1)
            Audio.Play("click", 0.65)
            self:Refresh()
        end,
    }

    self.buyBtn = Kit.Btn {
        text = "补一包",
        variant = "gold",
        flexGrow = 1.45,
        flexBasis = 0,
        height = 38,
        fontSize = 11,
        paddingHorizontal = 2,
        onClick = function()
            local sp = self.sel
            local cost = MultiData.PackCost(sp)
            if not Economy.SpendMoney(cost, "购入配石：" .. (MultiData.SHORT[sp] or sp)) then
                Kit.ShowToast(string.format("一包%s配石要 %s 元", MultiData.SHORT[sp], Kit.FmtMoney(cost)), true)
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
        text = "铺满",
        variant = "secondary",
        flexGrow = 0.9,
        flexBasis = 0,
        height = 38,
        fontSize = 12,
        paddingHorizontal = 2,
        onClick = function()
            if cb.onFill then cb.onFill() end
            self:Refresh()
        end,
    }
    self.clearBtn = Kit.Btn {
        text = "清空",
        variant = "secondary",
        flexGrow = 0.9,
        flexBasis = 0,
        height = 38,
        fontSize = 12,
        paddingHorizontal = 2,
        onClick = function()
            if cb.onClear then cb.onClear() end
            self:Refresh()
        end,
    }

    local row1, row2 = {}, {}
    for i = 1, 4 do row1[i] = makeSlotBtn(i) end
    for i = 5, 8 do row2[i - 4] = makeSlotBtn(i) end

    self.panel = Kit.SkinPanel {
        skin = "card",
        position = "absolute",
        left = 12,
        right = 12,
        bottom = 78,
        padding = 9,
        gap = 6,
        visible = false,
        pointerEvents = "auto",
        children = {
            UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = row1 },
            UI.Panel { width = "100%", flexDirection = "row", gap = 5, children = row2 },
            UI.Panel {
                width = "100%", flexDirection = "row", alignItems = "center", gap = 5,
                children = { self.prevBtn, self.pageLbl, self.nextBtn, self.buyBtn, self.fillBtn, self.clearBtn },
            },
        },
    }
    return self
end

function M:SetVisible(v)
    self.panel:SetVisible(v)
end

function M:Refresh()
    local startIdx = (self.pageIdx - 1) * PER_PAGE
    for i = 1, PER_PAGE do
        local sp = M.SLOTS[startIdx + i]
        self.slotSpecs[i] = sp
        local b = self.slotBtns[i]
        if sp then
            local n = self.cb.avail and self.cb.avail(sp) or MultiData.Count(Store.state, sp)
            b:SetText(string.format("%s %d", MultiData.SHORT[sp] or sp, math.max(0, n)))
            b:SetDisabled(false)
            b:SetStyle({
                opacity = 1.0,
                borderColor = (sp == self.sel) and C.gold or C.line2,
            })
        else
            b:SetText("")
            b:SetDisabled(true)
            b:SetStyle({
                opacity = 0.0,
                borderColor = { 0, 0, 0, 0 },
            })
        end
    end
    self.pageLbl:SetText(string.format("%d/%d", self.pageIdx, self.pageCount))
    self.buyBtn:SetText("补包" .. Kit.FmtMoney(MultiData.PackCost(self.sel), "元"))
end

return M
