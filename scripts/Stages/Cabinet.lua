-- 展柜主页：3×3 深红木黄铜压条丝绒九格展柜 + 点格特写3D鉴赏与证书交互
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Audio = require("Core/Audio")
local Config = require("Config")
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")
local Judge = require("Core/Judge")
local Bench = require("Stages/Bench")
local Piece = require("Stages/Piece")
local App = require("App")

local M = {}
local C = Theme.C

local floor, min, max, sqrt, abs, sin, cos, PI =
    math.floor, math.min, math.max, math.sqrt, math.abs, math.sin, math.cos, math.pi

---@type number[]
local COLS = { -0.86, 0.0, 0.86 }
---@type number[]
local ROWS = { 1.12, 0.12, -0.88 }

---@type table|nil
local S = nil
---@type table|nil
local page, processBtn, haulMask, inspectPanel, nameMask, nameInput, shelfBar, shelfLbl
---@type table|nil
local certTitleLbl, certSubLbl, certQuoteLbl, certSellBtn, certDeliverBtn, shopTitleLbl, marketDot
---@type table[]
local certFactLabels = {}
---@type table[]
local haulGrid = {}

local function slotCoords(idx0)
    local s0 = idx0 % 9
    local c = (s0 % 3) + 1
    local r = floor(s0 / 3) + 1
    return COLS[c], ROWS[r]
end

local function displayScale(p)
    if p.kind == "jade" then
        if p.product == "bangle" then return 0.31
        elseif p.product == "cabochon" then return 0.23
        else return 0.31 end
    end
    if p.mount == "ring" then return 0.285
    elseif p.mount == "pendant" then return 0.78
    else return 0.28 end
end

local function displayLift(p)
    if p.kind == "jade" then
        if p.product == "bangle" then return -0.08
        elseif p.product == "cabochon" then return 0.08
        else return -0.08 end
    end
    if p.mount == "ring" then return -0.10
    elseif p.mount == "pendant" then return -0.08
    else return 0.0 end
end

local function makeBox(parent, w, h, d, x, y, z, mat)
    local n = parent:CreateChild("CabBox")
    n.position = Vector3(x, y, z)
    local cg = n:CreateComponent("CustomGeometry")
    local hx, hy, hz = w * 0.5, h * 0.5, d * 0.5
    local uS, vS = max(1, floor(w + 0.5)), max(1, floor(h + 0.5))
    local faces = {
        { Vector3(0, 0, -1), Vector3(-hx, -hy, -hz), Vector3(-hx, hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, -hy, -hz), uS, vS },
        { Vector3(0, 0, 1), Vector3(hx, -hy, hz), Vector3(hx, hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, -hy, hz), uS, vS },
        { Vector3(-1, 0, 0), Vector3(-hx, -hy, hz), Vector3(-hx, hy, hz), Vector3(-hx, hy, -hz), Vector3(-hx, -hy, -hz), 1, vS },
        { Vector3(1, 0, 0), Vector3(hx, -hy, -hz), Vector3(hx, hy, -hz), Vector3(hx, hy, hz), Vector3(hx, -hy, hz), 1, vS },
        { Vector3(0, 1, 0), Vector3(-hx, hy, -hz), Vector3(-hx, hy, hz), Vector3(hx, hy, hz), Vector3(hx, hy, -hz), uS, 1 },
        { Vector3(0, -1, 0), Vector3(-hx, -hy, hz), Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), uS, 1 },
    }
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for _, f in ipairs(faces) do
        local nrm, a, b, c, dd, uu, vv = f[1], f[2], f[3], f[4], f[5], f[6], f[7]
        cg:DefineVertex(a); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(0, vv))
        cg:DefineVertex(b); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(0, 0))
        cg:DefineVertex(c); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(uu, 0))
        cg:DefineVertex(a); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(0, vv))
        cg:DefineVertex(c); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(uu, 0))
        cg:DefineVertex(dd); cg:DefineNormal(nrm); cg:DefineTexCoord(Vector2(uu, vv))
    end
    cg:Commit()
    cg:SetMaterial(mat)
    return n
end

local function makePedestal(parent, x, y, r, h, mat)
    local n = parent:CreateChild("Cushion")
    n.position = Vector3(x, y, 0.0)
    local cg = n:CreateComponent("CustomGeometry")
    local segs = 28
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local up = Vector3(0, 1, 0)
    local rt = r * 0.90
    for i = 0, segs - 1 do
        local a0 = (i / segs) * PI * 2
        local a1 = ((i + 1) / segs) * PI * 2
        local c0, s0, c1, s1 = cos(a0), sin(a0), cos(a1), sin(a1)
        cg:DefineVertex(Vector3(0, h * 0.5, 0)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(Vector3(c1 * rt, h * 0.5, s1 * rt)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + c1 * 0.4, 0.5 + s1 * 0.4))
        cg:DefineVertex(Vector3(c0 * rt, h * 0.5, s0 * rt)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + c0 * 0.4, 0.5 + s0 * 0.4))

        local n0 = Vector3(c0, 0.15, s0).normalized
        local n1 = Vector3(c1, 0.15, s1).normalized
        local p0t = Vector3(c0 * rt, h * 0.5, s0 * rt)
        local p1t = Vector3(c1 * rt, h * 0.5, s1 * rt)
        local p0b = Vector3(c0 * r, -h * 0.5, s0 * r)
        local p1b = Vector3(c1 * r, -h * 0.5, s1 * r)
        cg:DefineVertex(p0b); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 1))
        cg:DefineVertex(p1t); cg:DefineNormal(n1); cg:DefineTexCoord(Vector2((i + 1) / segs, 0))
        cg:DefineVertex(p0t); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 0))
        cg:DefineVertex(p0b); cg:DefineNormal(n0); cg:DefineTexCoord(Vector2(i / segs, 1))
        cg:DefineVertex(p1b); cg:DefineNormal(n1); cg:DefineTexCoord(Vector2((i + 1) / segs, 1))
        cg:DefineVertex(p1t); cg:DefineNormal(n1); cg:DefineTexCoord(Vector2((i + 1) / segs, 0))
    end
    cg:Commit()
    cg:SetMaterial(mat)
    return n
end

local velvetBackTexCache = nil
local function getVelvetBackTex()
    if velvetBackTexCache then return velvetBackTexCache end
    local W, H = 96, 128
    local img = Gfx.NewImage(W, H)
    local c = Color(0, 0, 0, 1)
    for y = 0, H - 1 do
        local v = (y + 0.5) / H
        local wy = 1.66 - v * 3.12
        for x = 0, W - 1 do
            local u = (x + 0.5) / W
            local wx = -1.48 + u * 2.96
            local weave = 1.0 + ((y % 3 == 0) and 0.04 or -0.02)
            local r, g, b = 0.09 * weave, 0.022 * weave, 0.032 * weave
            for _, ry in ipairs(ROWS) do
                for _, cx in ipairs(COLS) do
                    local dx = (wx - cx) / 0.44
                    local dy = (wy - (ry + 0.05)) / 0.50
                    local d2 = dx * dx + dy * dy
                    if d2 < 1.2 then
                        local pool = max(0, 1 - sqrt(d2) / 1.05) ^ 1.55
                        r = r + 0.28 * pool
                        g = g + 0.14 * pool
                        b = b + 0.07 * pool
                    end
                end
            end
            c.r, c.g, c.b, c.a = min(1, r), min(1, g), min(1, b), 1
            img:SetPixel(x, y, c)
        end
    end
    velvetBackTexCache = Gfx.ImageToTexture(img, nil, true, false)
    return velvetBackTexCache
end

local function buildCase(cabRoot)
    -- 1. 酒红暗纹丝绒背板（带每格顶射暖光晕）
    local back = cabRoot:CreateChild("VelvetBack")
    back.position = Vector3(0, 0.12, 0.56)
    local bcg = back:CreateComponent("CustomGeometry")
    local hw, hh = 1.48, 1.56
    bcg:SetNumGeometries(1)
    bcg:BeginGeometry(0, TRIANGLE_LIST)
    local bn = Vector3(0, 0, -1)
    bcg:DefineVertex(Vector3(-hw, -hh, 0)); bcg:DefineNormal(bn); bcg:DefineTexCoord(Vector2(0, 1))
    bcg:DefineVertex(Vector3(-hw, hh, 0)); bcg:DefineNormal(bn); bcg:DefineTexCoord(Vector2(0, 0))
    bcg:DefineVertex(Vector3(hw, hh, 0)); bcg:DefineNormal(bn); bcg:DefineTexCoord(Vector2(1, 0))
    bcg:DefineVertex(Vector3(-hw, -hh, 0)); bcg:DefineNormal(bn); bcg:DefineTexCoord(Vector2(0, 1))
    bcg:DefineVertex(Vector3(hw, hh, 0)); bcg:DefineNormal(bn); bcg:DefineTexCoord(Vector2(1, 0))
    bcg:DefineVertex(Vector3(hw, -hh, 0)); bcg:DefineNormal(bn); bcg:DefineTexCoord(Vector2(1, 1))
    bcg:Commit()
    bcg:SetMaterial(Gfx.MatTex(getVelvetBackTex(), 0.92, 0.0, { 1.15, 1.05, 1.0 }))

    -- 2. 深红木横梁隔板 + 竖立柱 + 18K 黄铜前缘压条
    local woodMat = Gfx.MatTex(Tex.Wood("#381d0e"), 0.46, 0.04, { 1.04, 0.94, 0.86 })
    local brassMat = Gfx.MatMetal({ 0.98, 0.80, 0.42 }, 0.22, { envI = 2.0, cabinet = 1.0 })
    for _, y in ipairs({ 1.62, 0.62, -0.38, -1.38 }) do
        makeBox(cabRoot, 2.94, 0.07, 0.90, 0, y, 0.14, woodMat)
        makeBox(cabRoot, 2.94, 0.024, 0.025, 0, y + 0.026, -0.31, brassMat)
    end
    for i, x in ipairs({ -1.45, -0.43, 0.43, 1.45 }) do
        local thick = (i == 1 or i == 4) and 0.12 or 0.032
        makeBox(cabRoot, thick, 3.07, 0.90, x, 0.12, 0.14, woodMat)
    end

    -- 3. 九格酒红丝绒小圆台
    local cushionMat = Gfx.MatTex(Tex.Velvet("#6e1c2b"), 0.88, 0.0, { 1.05, 1.0, 1.0 })
    for _, y in ipairs(ROWS) do
        for _, x in ipairs(COLS) do
            makePedestal(cabRoot, x, y - 0.45, 0.27, 0.08, cushionMat)
        end
    end

    -- 4. 三层格顶暖色点光源（照亮金属切面与宝石）
    for rIdx, y in ipairs(ROWS) do
        local ln = cabRoot:CreateChild("ShelfLight" .. rIdx)
        ln.position = Vector3(0, y + 0.42, -0.78)
        local pl = ln:CreateComponent("Light")
        pl.lightType = LIGHT_POINT
        pl.color = Color(1.0, 0.89, 0.72)
        pl.brightness = 4.8
        pl.range = 4.6
    end
end

local function refreshHaulAndBadges()
    local n = #(Store.state.haul or {})
    if processBtn then
        processBtn:SetText(string.format("开石 (%d)", n))
        processBtn:SetVisible(n > 0)
    end
    if marketDot then
        local showDot = Economy.HasDeliverableOrder() or Economy.IsAuctionDay()
        marketDot:SetVisible(showDot)
    end
end

local function normalizePieceSlots()
    local ps = Store.state.pieces or {}
    local used = {}
    for _, p in ipairs(ps) do
        if type(p.slot) == "number" and p.slot >= 1 and not used[p.slot] then
            used[p.slot] = true
        else
            p.slot = nil
        end
    end
    local nextFree = 1
    for _, p in ipairs(ps) do
        if not p.slot then
            while used[nextFree] do nextFree = nextFree + 1 end
            p.slot = nextFree
            used[nextFree] = true
        end
    end
end

local function clearCabinetSlots()
    if not S then return end
    for _, item in ipairs(S.items or {}) do
        if item.handle then item.handle:Destroy() end
        if item.holder then item.holder:Remove() end
    end
    S.items = {}
end

local function rebuildCabinetSlots()
    if not S or not S.cabinetRoot then return end
    clearCabinetSlots()
    normalizePieceSlots()
    local ps = Store.state.pieces or {}
    local cap = Config.CabinetCapacity(Store.state)
    local totalShelves = max(1, math.ceil(max(cap, #ps) / 9))
    S.shelfPage = max(1, min(totalShelves, S.shelfPage or 1))
    if shelfBar then shelfBar:SetVisible(totalShelves > 1 and not S.inspectPiece) end
    if shelfLbl then
        shelfLbl:SetText(string.format("第%d柜 · %d/%d", S.shelfPage, #ps, cap))
    end

    local firstSlot = (S.shelfPage - 1) * 9 + 1
    local lastSlot = firstSlot + 8
    for _, p in ipairs(ps) do
        local sl = p.slot or 1
        if sl >= firstSlot and sl <= lastSlot then
            local idx0 = sl - firstSlot
            local cx, cy = slotCoords(idx0)
            local holder = S.cabinetRoot:CreateChild("CabSlot_" .. sl)
            local sc = displayScale(p)
            local baseY = cy + displayLift(p)
            holder.position = Vector3(cx, baseY, 0.0)
            holder.scale = Vector3(sc, sc, sc)
            local handle = Piece.Build(holder, p, { bounces = 4, steps = 12, hideChain = true, cabinet = 1.0, envI = 2.05 })
            S.items[#S.items + 1] = {
                slot = sl,
                idx0 = idx0,
                cx = cx,
                cy = cy,
                piece = p,
                holder = holder,
                handle = handle,
                phase = idx0 * 0.72,
            }
        end
    end
end

local function setCabinetCamera()
    Gfx.SetBgColor(0.020, 0.014, 0.013)
    if Gfx.zone then
        Gfx.zone.ambientColor = Color(0.16, 0.12, 0.10)
        Gfx.zone.fogStart = 18.0
        Gfx.zone.fogEnd = 40.0
    end
    if Gfx.cameraNode and Gfx.camera then
        Gfx.cameraNode.position = Vector3(0, 0.14, -9.8)
        Gfx.cameraNode:LookAt(Vector3(0, 0.08, 0))
        Gfx.camera.fov = 33.5
    end
    if Gfx.keyNode and Gfx.keyLight then
        Gfx.keyNode.position = Vector3(-2.5, 4.5, -6.5)
        Gfx.keyNode:LookAt(Vector3(0, 0.1, 0))
        Gfx.keyLight.brightness = 1.85
    end
    if Gfx.rimNode and Gfx.rimLight then
        Gfx.rimNode.position = Vector3(4.0, 2.5, 5.0)
        Gfx.rimNode:LookAt(Vector3(0, 0.1, 0))
        Gfx.rimLight.brightness = 0.85
    end
    Gfx.SetBloom(0.50, 1.08, 3.8)
end

local function closeInspect()
    if not S then return end
    if S.inspectHandle then S.inspectHandle:Destroy(); S.inspectHandle = nil end
    if S.inspectRoot then S.inspectRoot:Remove(); S.inspectRoot = nil end
    S.inspectTurn = nil
    S.inspectPiece = nil
    S.matchOrderIdx = nil
    if inspectPanel then inspectPanel:SetVisible(false) end
    if S.cabinetRoot then S.cabinetRoot:SetDeepEnabled(true) end
    setCabinetCamera()
    rebuildCabinetSlots()
end

local function openInspect(piece)
    if not S or not piece then return end
    local info = Piece.CertInfo(piece)
    if not info then return end

    S.inspectPiece = piece
    if S.cabinetRoot then S.cabinetRoot:SetDeepEnabled(false) end
    if shelfBar then shelfBar:SetVisible(false) end

    if S.inspectHandle then S.inspectHandle:Destroy(); S.inspectHandle = nil end
    if S.inspectRoot then S.inspectRoot:Remove(); S.inspectRoot = nil end
    S.inspectRoot = S.root:CreateChild("InspectRoot")

    Bench.Setup(S.inspectRoot, { cam = { 0, 1.35, -7.8 }, look = { 0, -0.42, 0 }, fov = 36, floor = "leather", floorY = -1.22, shadowR = 1.1 })
    local itemNode = S.inspectRoot:CreateChild("InspectTurn")
    itemNode.position = (piece.kind == "jade" or piece.mount == "pendant") and Vector3(0, 0.34, 0) or Vector3(0, 0.08, 0)
    S.inspectTurn = Bench.Turn.new(itemNode, { mode = "turntable", yaw = -24, pitch = -14, auto = 14.0, minP = -95, maxP = 95 })
    S.inspectHandle = Piece.Build(itemNode, piece, { bounces = 5, steps = 20 })

    certTitleLbl:SetText(info.title .. (info.unique and " · 孤品" or ""))
    certSubLbl:SetText(string.format("%s · 估价 %d 金", info.gradeName, info.price))
    for i = 1, 4 do
        local f = info.facts[i]
        if certFactLabels[i] and f then
            certFactLabels[i].k:SetText(f[1])
            certFactLabels[i].v:SetText(f[2])
        end
    end
    certQuoteLbl:SetText(info.quote)
    if piece.master then
        certSellBtn:SetText("恩师赠藏")
        certSellBtn:SetDisabled(true)
    else
        certSellBtn:SetText(string.format("售出 +%d金", info.price))
        certSellBtn:SetDisabled(false)
    end
    local ordIdx = Economy.FindMatchingOrderForPiece(piece)
    if ordIdx then
        certDeliverBtn:SetVisible(true)
        certDeliverBtn:SetText("交委托")
        S.matchOrderIdx = ordIdx
    else
        certDeliverBtn:SetVisible(false)
        S.matchOrderIdx = nil
    end
    inspectPanel:SetVisible(true)
end

local function openHaulChooser()
    local haul = Store.state.haul or {}
    if #haul == 0 then Kit.ShowToast("矿篓暂无原石，先下矿吧"); return end
    for i = 1, 4 do
        local slot = haulGrid[i]
        local r = haul[i]
        if slot then
            if r then
                local isJade = r.kind == "jade"
                slot.btn:SetText(isJade and "翡翠原石" or "宝石毛料")
                slot.btn:SetDisabled(false)
                slot.btn:SetVisible(true)
            else
                slot.btn:SetVisible(false)
            end
        end
    end
    haulMask:SetVisible(true)
end

function M.Build()
    local topbar = Kit.Topbar { titleText = Store.ShopName() .. "珠宝", titleId = "cabinetShopTitle" }
    shopTitleLbl = UI.FindById("cabinetShopTitle")

    processBtn = Kit.Btn {
        text = "开石",
        variant = "gold",
        height = 38,
        paddingHorizontal = 18,
        visible = false,
        onClick = openHaulChooser,
    }

    shelfLbl = UI.Label { text = "第1柜 · 3/9", fontSize = 11.5, fontFamily = Theme.Family("第1柜", "serif"), fontWeight = "bold", fontColor = C.gold }
    shelfBar = UI.Panel {
        position = "absolute", left = 0, right = 0, top = 56,
        flexDirection = "row", justifyContent = "center", alignItems = "center", gap = 10,
        visible = false, pointerEvents = "box-none",
        children = {
            Kit.Btn { text = "‹", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4, onClick = function()
                if not S then return end
                S.shelfPage = max(1, (S.shelfPage or 1) - 1)
                rebuildCabinetSlots()
            end },
            shelfLbl,
            Kit.Btn { text = "›", variant = "secondary", width = 36, height = 32, paddingHorizontal = 4, onClick = function()
                if not S then return end
                local cap = Config.CabinetCapacity(Store.state)
                local totalShelves = max(1, math.ceil(max(cap, #(Store.state.pieces or {})) / 9))
                S.shelfPage = min(totalShelves, (S.shelfPage or 1) + 1)
                rebuildCabinetSlots()
            end },
        },
    }

    local mineBtn = Kit.Btn {
        text = "下矿",
        variant = "primary",
        flexGrow = 1.1,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 6,
        onClick = function() App.Goto("mine", {}) end,
    }

    marketDot = UI.Panel {
        width = 8, height = 8, borderRadius = 4,
        backgroundColor = C.danger,
        position = "absolute", right = 4, top = 4,
        visible = false, pointerEvents = "none",
    }

    local marketBtn = Kit.Btn {
        text = "经营",
        variant = "gold",
        width = "100%",
        height = 44,
        paddingHorizontal = 6,
        onClick = function() App.Goto("market", { tab = 1 }) end,
    }
    local marketWrap = UI.Panel {
        flexGrow = 1.1, flexBasis = 0, position = "relative", overflow = "visible",
        children = { marketBtn, marketDot },
    }

    local compareBtn = Kit.Btn {
        text = "品相",
        variant = "secondary",
        flexGrow = 0.95,
        flexBasis = 0,
        height = 44,
        paddingHorizontal = 6,
        onClick = function()
            local first = Store.state.pieces and Store.state.pieces[1]
            local sp = (first and first.kind == "jade") and "jade" or (first and first.species) or "sapphire"
            App.Goto("compare", { species = sp })
        end,
    }

    -- 开石选择框
    haulGrid = {}
    local slotBtns = {}
    for i = 1, 4 do
        local btn = Kit.Btn {
            text = "原石", variant = "gold", width = "46%", height = 46,
            onClick = function()
                local r = Store.state.haul and Store.state.haul[i]
                if not r then return end
                table.remove(Store.state.haul, i)
                Store.MarkDirty()
                haulMask:SetVisible(false)
                refreshHaulAndBadges()
                if r.kind == "jade" then
                    App.Goto("jadecut", { rough = r })
                else
                    App.Goto("strip", { rough = r })
                end
            end,
        }
        haulGrid[i] = { btn = btn }
        slotBtns[#slotBtns + 1] = btn
    end

    haulMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 175 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 50, pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "88%", maxWidth = 360, padding = 18, gap = 12,
                backgroundColor = { 24, 19, 16, 248 },
                borderRadius = 14, borderWidth = 1, borderColor = C.line2,
                children = {
                    UI.Label { text = "挑一块开石", fontSize = 17, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    UI.Label { text = "外皮只说三分话，剥开见真章", fontSize = 12, fontColor = C.text2, alignSelf = "center" },
                    UI.Panel { width = "100%", flexDirection = "row", flexWrap = "wrap", gap = 10, justifyContent = "center", children = slotBtns },
                    Kit.Btn { text = "先放着", variant = "secondary", width = "100%", onClick = function() haulMask:SetVisible(false) end },
                },
            },
        },
    }

    -- 单件特写鉴赏宣纸证书（下半屏浮动卡，上方保持 3D 拖转区）
    certTitleLbl = UI.Label { text = "藏品", fontSize = 18, fontFamily = "serif", fontWeight = "bold", fontColor = { 28, 20, 14, 255 } }
    certSubLbl = UI.Label { text = "估价", fontSize = 13, fontColor = { 163, 38, 46, 255 }, fontWeight = "bold" }
    certQuoteLbl = UI.Label { text = "", width = "100%", fontSize = 12, fontColor = { 68, 52, 38, 255 }, whiteSpace = "wrap" }
    certFactLabels = {}
    local factCols = {}
    for i = 1, 4 do
        local vLbl = UI.Label { text = "-", fontSize = 12, fontColor = { 28, 20, 14, 255 }, fontWeight = "bold" }
        local kLbl = UI.Label { text = "-", fontSize = 10.5, fontColor = { 112, 92, 74, 255 } }
        certFactLabels[i] = { k = kLbl, v = vLbl }
        factCols[i] = UI.Panel { flexGrow = 1, alignItems = "center", gap = 2, children = { vLbl, kLbl } }
    end

    certSellBtn = Kit.Btn {
        text = "售出", variant = "primary", flexGrow = 1, flexBasis = 0, height = 42,
        onClick = function()
            if not S or not S.inspectPiece or S.inspectPiece.master then return end
            local p = S.inspectPiece
            local price = floor(p.price or 0)
            Store.RemovePiece(p.id)
            Store.state.money = Store.state.money + price
            Store.state.stats.sold = (Store.state.stats.sold or 0) + 1
            Store.MarkDirty()
            Store.Flush()
            Audio.Play("coin")
            closeInspect()
            refreshHaulAndBadges()
            Kit.RefreshChrome()
            Kit.ShowToast(string.format("售得 %d 金", price))
        end,
    }

    certDeliverBtn = Kit.Btn {
        text = "交委托", variant = "gold", flexGrow = 1, flexBasis = 0, height = 42, visible = false,
        onClick = function()
            if not S or not S.inspectPiece or not S.matchOrderIdx then return end
            local ok, a, b = Economy.DeliverOrder(S.matchOrderIdx, S.inspectPiece.id)
            if ok then
                Audio.Play("coin")
                closeInspect()
                refreshHaulAndBadges()
                Kit.RefreshChrome()
                Kit.ShowToast(string.format("交货 +%d金 +%d声望", a, b))
            end
        end,
    }

    local putBackBtn = Kit.Btn {
        text = "放回", variant = "secondary", flexGrow = 1, flexBasis = 0, height = 42,
        onClick = function()
            Audio.Play("click")
            closeInspect()
        end,
    }

    inspectPanel = UI.Panel {
        position = "absolute", left = 12, right = 12, bottom = 18,
        padding = 16, gap = 8,
        backgroundColor = { 242, 234, 218, 250 },
        borderRadius = 14, borderWidth = 1.5, borderColor = { 168, 134, 82, 210 },
        visible = false, zIndex = 45, pointerEvents = "auto",
        children = {
            certTitleLbl,
            certSubLbl,
            UI.Panel { width = "100%", flexDirection = "row", paddingVertical = 4, children = factCols },
            certQuoteLbl,
            UI.Panel { width = "100%", flexDirection = "row", gap = 8, marginTop = 4, children = { putBackBtn, certSellBtn, certDeliverBtn } },
        },
    }

    -- 初次开张命名弹窗
    nameInput = UI.TextField {
        width = "100%", height = 40, placeholder = "拾光（最多4字）",
        fontSize = 14, textColor = C.paper,
        backgroundColor = { 16, 12, 10, 240 }, borderColor = C.line2, borderWidth = 1, borderRadius = 8,
    }
    nameMask = UI.Panel {
        position = "absolute", left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 0, 0, 0, 185 },
        justifyContent = "center", alignItems = "center",
        visible = false, zIndex = 60, pointerEvents = "auto",
        children = {
            UI.Panel {
                width = "86%", maxWidth = 360, padding = 18, gap = 12,
                backgroundColor = { 24, 19, 16, 248 },
                borderRadius = 14, borderWidth = 1.2, borderColor = C.gold,
                children = {
                    UI.Label { text = "给铺子起个号", fontSize = 17, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold, alignSelf = "center" },
                    UI.Label { text = "一盏灯、一把镊，小店今日开张", fontSize = 12, fontColor = C.text2, alignSelf = "center" },
                    nameInput,
                    UI.Panel {
                        width = "100%", flexDirection = "row", gap = 8,
                        children = {
                            Kit.Btn {
                                text = "暂用宝匠", variant = "secondary", flexGrow = 1,
                                onClick = function()
                                    Store.state.shopName = "宝匠"
                                    Store.MarkDirty()
                                    nameMask:SetVisible(false)
                                    if shopTitleLbl then shopTitleLbl:SetText("宝匠珠宝") end
                                end,
                            },
                            Kit.Btn {
                                text = "挂匾开张", variant = "primary", flexGrow = 1,
                                onClick = function()
                                    local txt = (nameInput and nameInput:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
                                    Store.state.shopName = (txt ~= "") and txt or "宝匠"
                                    Store.MarkDirty()
                                    Store.Flush()
                                    nameMask:SetVisible(false)
                                    if shopTitleLbl then shopTitleLbl:SetText(Store.ShopName() .. "珠宝") end
                                    Audio.Play("stamp")
                                end,
                            },
                        },
                    },
                },
            },
        },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            if S.inspectPiece then
                Draw.Text(vg, w * 0.5, 66, "拖动转看成色 · ±95°细赏", 12, C.text2, "c", "m", "serif")
                return
            end

            local rank = Economy.GetRank(Store.state.fame)
            local cap = Config.CabinetCapacity(Store.state)
            local curN = #(Store.state.pieces or {})
            Draw.Text(vg, w * 0.5, 68, string.format("第 %d 天 · %s · 展位 %d/%d", Store.state.day or 1, rank.name, curN, cap), 12, C.text2, "c", "m", "serif", "bold", 0.5)

            local byIdx = {}
            for _, it in ipairs(S.items or {}) do byIdx[it.idx0] = it.piece end

            local maxNameW = w * 0.28
            for idx0 = 0, 8 do
                local cx, cy = slotCoords(idx0)
                local sx, sy = Kit.WorldToCanvas(Vector3(cx, cy - 0.60, -0.34), w, h)
                if sx and sy then
                    local p = byIdx[idx0]
                    if p then
                        local g = Judge.GRADES[p.grade or 2] or Judge.GRADES[2]
                        local badge = p.unique and "孤" or g.seal
                        local bCol = p.unique and { 246, 214, 140, 255 } or (p.grade >= 3 and { 232, 196, 126, 255 } or { 216, 186, 132, 255 })
                        local txt = badge .. " " .. (p.name or "藏品")
                        Draw.TextFit(vg, sx, sy + 1, txt, maxNameW, 10.5, { 10, 6, 4, 210 }, "c", "m", "serif", "bold")
                        Draw.TextFit(vg, sx, sy, txt, maxNameW, 10.5, bCol, "c", "m", "serif", "bold")
                    else
                        Draw.Text(vg, sx, sy, "空", 10, C.text3, "c", "m", "serif")
                    end
                end
            end
        end,
        onDown = function(x, y)
            if not S then return end
            if S.inspectPiece and S.inspectTurn then
                S.drag = { x = x, y = y }
                S.inspectTurn:Start()
                return
            end
            S.tap = { x = x, y = y }
        end,
        onMove = function(x, y)
            if not S then return end
            if S.inspectPiece and S.drag and S.inspectTurn then
                S.inspectTurn:Move(x - S.drag.x, y - S.drag.y)
                S.drag = { x = x, y = y }
            end
        end,
        onUp = function(x, y, w, h)
            if not S then return end
            if S.inspectPiece then
                if S.inspectTurn then S.inspectTurn:End() end
                S.drag = nil
                return
            end
            local tp = S.tap
            S.tap = nil
            if not tp then return end
            if sqrt((x - tp.x) ^ 2 + (y - tp.y) ^ 2) > 16 then return end

            local ray = Kit.ScreenToRay(x, y, w, h)
            if not ray or abs(ray.direction.z) < 1e-4 then return end
            local t = -ray.origin.z / ray.direction.z
            if t <= 0 then return end
            local wx = ray.origin.x + ray.direction.x * t
            local wy = ray.origin.y + ray.direction.y * t
            local best, bestD = nil, 0.48
            for _, it in ipairs(S.items or {}) do
                local d = sqrt((wx - it.cx) ^ 2 + (wy - it.cy) ^ 2)
                if d < bestD then
                    bestD = d
                    best = it
                end
            end
            if best then
                Audio.Play("click", 0.7)
                openInspect(best.piece)
            end
        end,
    }

    page = UI.Panel {
        id = "cabinetPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            shelfBar,
            UI.Panel {
                position = "absolute", left = 0, right = 0, bottom = 76,
                alignItems = "center", pointerEvents = "box-none",
                children = { processBtn },
            },
            UI.Panel {
                position = "absolute", left = 12, right = 12, bottom = 20,
                flexDirection = "row", alignItems = "center", gap = 6,
                pointerEvents = "box-none",
                children = { compareBtn, marketWrap, mineBtn },
            },
            inspectPanel,
            haulMask,
            nameMask,
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Economy.EnsureDaily()
    local root = Gfx.scene:CreateChild("CabinetStage")
    local cabRoot = root:CreateChild("CabinetCase")
    S = { root = root, cabinetRoot = cabRoot, items = {}, t = 0, shelfPage = 1 }

    setCabinetCamera()
    buildCase(cabRoot)

    if shopTitleLbl then shopTitleLbl:SetText(Store.ShopName() .. "珠宝") end
    rebuildCabinetSlots()
    refreshHaulAndBadges()
    Kit.RefreshChrome()

    local needName = (not data.qaBoot) and (not Store.state.shopName or Store.state.shopName == "")
    if nameMask then nameMask:SetVisible(needName) end
    if haulMask then haulMask:SetVisible(false) end
    if inspectPanel then inspectPanel:SetVisible(false) end
    if data.qaBoot and data.qaInspectIdx and Store.state.pieces[data.qaInspectIdx] then
        openInspect(Store.state.pieces[data.qaInspectIdx])
    end
end

function M.Update(dt)
    if not S then return end
    S.t = S.t + dt
    if S.inspectPiece then
        if S.inspectTurn then S.inspectTurn:Update(dt) end
        if S.inspectHandle then S.inspectHandle:Update() end
        return
    end
    for _, it in ipairs(S.items or {}) do
        if it.holder then
            it.holder.rotation = Quaternion(0, sin(S.t * 0.65 + it.phase) * 34.0, 0)
        end
        if it.handle then it.handle:Update() end
    end
end

function M.Exit()
    if nameMask then nameMask:SetVisible(false) end
    if haulMask then haulMask:SetVisible(false) end
    if inspectPanel then inspectPanel:SetVisible(false) end
    if S then
        if S.inspectHandle then S.inspectHandle:Destroy() end
        clearCabinetSlots()
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
