-- 自动生成：BSBrush 子集包含的字（码位 > 127，共 18 字）
---@type table<integer, boolean>
local S = {}
local list = {
    19968, 19978, 19990, 20102, 20214, 21482, 22446, 22823, 23396, 24179, 27425, 27492, 27531, 28072, 29645, 33275,
    33391, 39063,
}
for i = 1, #list do S[list[i]] = true end
return S
