-- 坊市「公开解石场」：热闹坊市背景面片、防剧透实时估值与不可退出行家抢收弹窗
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Canvas = require("Gui/Canvas")
local Config = require("Config")
local Gfx = require("Core/Gfx")
local Economy = require("Core/Economy")
local JadeData = require("Data/JadeData")
local JadeField = require("Core/JadeField")
local Audio = require("Core/Audio")

local M = {}
local C = Theme.C

local min, max, floor, abs, rad, tan, sin, cos, sqrt, PI =
    math.min, math.max, math.floor, math.abs, math.rad, math.tan, math.sin, math.cos, math.sqrt, math.pi

local BACKDROP_TEX = "Textures/Scenes/public_cut_yard_bg.png"
local BACKDROP_DIST = 24.0
local BACKDROP_GAIN = 0.85
local IMG_ASPECT = 756 / 1344
local TABLE_ANCHOR_Y = 0.612
local TARGET_BINS = 36

-- 复用 6 位现有人物立绘与性格配置
M.BUYERS = {
    { client = "南市玉器行", role = "玉器行东", portrait = "Textures/Clients/jade_boss.png", trait = "impatient", offerMul = 1.06, raiseSuccess = 0.72, line = "见绿就收，这个数归我！" },
    { client = "城东藏家", role = "名流藏家", portrait = "Textures/Clients/eastern_collector.png", trait = "wealthy", offerMul = 1.14, raiseSuccess = 0.78, line = "我出高价抢收，落袋为安！" },
    { client = "街口银楼", role = "银楼掌柜", portrait = "Textures/Clients/silver_merchant.png", trait = "shrewd", offerMul = 0.92, raiseSuccess = 0.42, line = "趁现在品相好，不如转给我！" },
    { client = "茶馆古玩客", role = "古玩雅士", portrait = "Textures/Clients/tea_scholar.png", trait = "connoisseur", offerMul = 1.04, raiseSuccess = 0.58, line = "水头真亮，现钱马上结清！" },
    { client = "林家绣楼", role = "绣楼东家", portrait = "Textures/Clients/embroidery_lady.png", trait = "easygoing", offerMul = 1.00, raiseSuccess = 0.62, line = "成色难得，加价诚心收！" },
    { client = "沈氏婚庆", role = "大宅贵妇", portrait = "Textures/Clients/noble_madam.png", trait = "stingy", offerMul = 0.86, raiseSuccess = 0.28, line = "好货别再切，让我收了吧！" },
}

local HUE_MULTS = {
    green = 1.15, dahong = 1.18, xianxue = 1.12, yangzhi = 1.16,
    juhuang = 1.14, jinyou = 1.16, shizihong = 1.12, jinhong = 1.14,
    diwanglan = 1.12, lavender = 1.08, yellow = 1.05, biyu = 1.08,
    none = 0.78,
}

-- ---------------------------------------------------------------------------
-- 3D 坊市背景面片
-- ---------------------------------------------------------------------------

local function applyBackdropBrightness(mat, factor)
    if not mat then return end
    local g = BACKDROP_GAIN * (factor or 1.0)
    mat:SetShaderParameter("MatDiffColor", Variant(Color(g * 1.02, g * 1.00, g * 0.96, 1.0)))
end

function M.AttachBackdrop(root, camNode, cam)
    if not root or not camNode or not cam then return nil end
    local tex = cache:GetResource("Texture2D", BACKDROP_TEX)
    if tex then
        if tex.SetNumLevels then tex:SetNumLevels(1) end
        if tex.SetAddressMode and _G.COORD_U and _G.COORD_V and _G.ADDRESS_CLAMP then
            tex:SetAddressMode(COORD_U, ADDRESS_CLAMP)
            tex:SetAddressMode(COORD_V, ADDRESS_CLAMP)
        end
        if tex.SetFilterMode and _G.FILTER_BILINEAR then
            tex:SetFilterMode(FILTER_BILINEAR)
        end
    end

    local mat = Gfx.MatUnlitTex(tex, false)
    if _G.CULL_NONE and mat.SetCullMode then
        mat:SetCullMode(CULL_NONE)
    end
    applyBackdropBrightness(mat, 1.0)

    local node = root:CreateChild("PublicCutBackdrop")
    local cg = node:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local nrm = Vector3(0, 0, -1)
    local corners = {
        { -0.5, 0.5, 0, 0 },
        { 0.5, 0.5, 1, 0 },
        { 0.5, -0.5, 1, 1 },
        { -0.5, -0.5, 0, 1 },
    }
    for _, idx in ipairs({ 1, 2, 3, 1, 3, 4 }) do
        local c = corners[idx]
        cg:DefineVertex(Vector3(c[1], c[2], 0))
        cg:DefineNormal(nrm)
        cg:DefineTexCoord(Vector2(c[3], c[4]))
    end
    cg:Commit()
    cg:SetMaterial(mat)

    node.worldPosition = camNode.worldPosition + camNode.worldDirection * BACKDROP_DIST
    node.worldRotation = camNode.worldRotation

    local bd = { node = node, mat = mat, camNode = camNode, cam = cam, lastW = -1, lastH = -1, scaleY = 1.0 }
    M.UpdateBackdrop(bd)
    return bd
end

function M.UpdateBackdrop(bd)
    if not bd or not bd.node or not bd.cam then return end
    local vpW, vpH = Canvas.Width(), Canvas.Height()
    if vpW <= 0 or vpH <= 0 then return end
    if vpW == bd.lastW and vpH == bd.lastH then return end
    bd.lastW, bd.lastH = vpW, vpH

    local frustumH = 2.0 * BACKDROP_DIST * tan(rad((bd.cam.fov or 38.0) * 0.5))
    local vpAspect = vpW / max(1.0, vpH)
    local qw, qh
    if vpAspect <= IMG_ASPECT then
        qh = frustumH
        qw = frustumH * IMG_ASPECT
    else
        qw = frustumH * vpAspect
        qh = qw / IMG_ASPECT
    end
    bd.scaleY = qh / max(1e-4, frustumH)
    bd.node.scale = Vector3(qw, qh, 1.0)
end

function M.SyncBackdropPose(bd)
    if not bd or not bd.node or not bd.camNode then return end
    bd.node.worldPosition = bd.camNode.worldPosition + bd.camNode.worldDirection * BACKDROP_DIST
    bd.node.worldRotation = bd.camNode.worldRotation
    bd.lastW = -1
    M.UpdateBackdrop(bd)
end

function M.TableWorldY(bd)
    if not bd or not bd.cam then return -0.61 end
    local ndcY = (0.5 - TABLE_ANCHOR_Y) * 2.0 * (bd.scaleY or 1.0)
    local v = 0.5 - ndcY * 0.5
    local ray = bd.cam:GetScreenRay(0.5, v)
    if not ray or abs(ray.direction.z) < 1e-4 then return -0.61 end
    local t = (0.0 - ray.origin.z) / ray.direction.z
    return ray.origin.y + ray.direction.y * t
end

function M.ConfigureBoulderMat(bMat, tableY)
    if not bMat then return end
    bMat:SetShaderParameter("u_key_dir", Variant(Vector4(-0.22, 0.88, -0.42, 0.78)))
    bMat:SetShaderParameter("u_key_col", Variant(Vector3(1.00, 0.88, 0.70)))
    bMat:SetShaderParameter("u_rim_dir", Variant(Vector4(0.18, 0.58, 0.79, 0.38)))
    bMat:SetShaderParameter("u_rim_col", Variant(Vector3(1.00, 0.74, 0.40)))
    bMat:SetShaderParameter("u_amb_sky", Variant(Vector4(0.46, 0.43, 0.37, 1.0)))
    bMat:SetShaderParameter("u_amb_gnd", Variant(Vector4(0.14, 0.25, 0.21, 0.0)))
    bMat:SetShaderParameter("u_ground", Variant(Vector4(tableY or -0.61, 0.44, 0.64, 1.0)))
end

function M.ConfigureStudioMat(bMat)
    if not bMat then return end
    bMat:SetShaderParameter("u_key_dir", Variant(Vector4(-0.4, 0.82, -0.45, 0.65)))
    bMat:SetShaderParameter("u_key_col", Variant(Vector3(1.0, 0.95, 0.88)))
    bMat:SetShaderParameter("u_rim_dir", Variant(Vector4(0.65, 0.35, 0.65, 0.25)))
    bMat:SetShaderParameter("u_rim_col", Variant(Vector3(0.55, 0.65, 0.85)))
    bMat:SetShaderParameter("u_amb_sky", Variant(Vector4(0.62, 0.58, 0.50, 0.0)))
    bMat:SetShaderParameter("u_amb_gnd", Variant(Vector4(0.16, 0.27, 0.23, 0.0)))
    bMat:SetShaderParameter("u_ground", Variant(Vector4(0.0, 0.42, 0.0, 0.0)))
end

function M.SampleFieldHull(field)
    local pts = {}
    if field and field.Sample then
        local maxR = max(1.35, (field.R0 or 1.0) * 1.35)
        local step = max(0.03, (field.cell or 0.088) * 0.5)
        local nDirs = 36
        local golden = PI * (3.0 - sqrt(5.0))
        for i = 0, nDirs - 1 do
            local y = 1.0 - (i / (nDirs - 1)) * 2.0
            local rr = sqrt(max(0.0, 1.0 - y * y))
            local theta = golden * i
            local dx, dy, dz = cos(theta) * rr, y, sin(theta) * rr
            local r = maxR
            while r >= 0.0 do
                local px, py, pz = dx * r, dy * r, dz * r
                if field:Sample(px, py, pz) > 0 then
                    pts[#pts + 1] = Vector3(px, py, pz)
                    break
                end
                r = r - step
            end
        end
    end
    if #pts == 0 then
        pts = {
            Vector3(0.6, 0, 0), Vector3(-0.6, 0, 0),
            Vector3(0, 0.6, 0), Vector3(0, -0.6, 0),
            Vector3(0, 0, 0.6), Vector3(0, 0, -0.6),
        }
    end
    return pts
end

function M.AttachTableShadow(root)
    local castNode, castMat = Gfx.MakeContactShadow(root, 1.0, 0.74, { 0.008, 0.015, 0.012 })
    local aoNode, aoMat = Gfx.MakeContactShadow(root, 1.0, 0.96, { 0.004, 0.009, 0.007 })
    return {
        castNode = castNode,
        castMat = castMat,
        aoNode = aoNode,
        aoMat = aoMat,
        lastTableY = nil,
    }
end

function M.SyncBoulderOnTable(bd, spin, hullPts, shadows, bMat, isLifted, torchOn, dt, snap)
    if not spin or not hullPts or not shadows then return end
    local tableY = M.TableWorldY(bd)
    local rot = spin.worldRotation
    local sc = spin.scale.x
    local minX, maxX = 1e9, -1e9
    local minY = 1e9
    local minZ, maxZ = 1e9, -1e9
    for i = 1, #hullPts do
        local v = rot * hullPts[i]
        local vx, vy, vz = v.x * sc, v.y * sc, v.z * sc
        if vx < minX then minX = vx end
        if vx > maxX then maxX = vx end
        if vy < minY then minY = vy end
        if vz < minZ then minZ = vz end
        if vz > maxZ then maxZ = vz end
    end
    if minY > 1e8 then minX, maxX, minY, minZ, maxZ = -0.35, 0.35, -0.35, -0.35, 0.35 end

    local restY = tableY - minY + (isLifted and 0.07 or 0.0)
    local curY = spin.position.y
    if snap then
        curY = restY
    else
        local k = min(1.0, (dt or 0.016) * 10.0)
        curY = curY + (restY - curY) * k
        if abs(restY - curY) < 0.001 then curY = restY end
    end
    spin.position = Vector3(0, curY, 0)

    local gap = max(0.0, (curY + minY) - tableY)
    local liftMul = 1.0 + min(0.22, gap * 0.65)
    local liftFade = 1.0 - min(0.32, gap * 0.9)

    local cx = (minX + maxX) * 0.5
    local cz = (minZ + maxZ) * 0.5
    local fw = maxX - minX
    local fd = maxZ - minZ

    if shadows.aoNode then
        shadows.aoNode.position = Vector3(cx, tableY + 0.004, cz - 0.02)
        shadows.aoNode.scale = Vector3(
            min(1.16, max(0.62, fw * 1.32 * liftMul)),
            1.0,
            min(0.92, max(0.50, fd * 1.24 * liftMul))
        )
    end
    if shadows.castNode then
        shadows.castNode.position = Vector3(cx + 0.09, tableY, cz - 0.06)
        shadows.castNode.scale = Vector3(
            min(1.36, max(0.84, fw * 1.80 * liftMul)),
            1.0,
            min(1.06, max(0.66, fd * 1.62 * liftMul))
        )
    end

    local aoA = 0.96 * liftFade * (torchOn and 0.72 or 1.0)
    local castA = 0.74 * liftFade * (torchOn and 0.40 or 1.0)
    if shadows.aoMat then
        shadows.aoMat:SetShaderParameter("MatDiffColor", Variant(Color(0.004, 0.009, 0.007, aoA)))
    end
    if shadows.castMat then
        shadows.castMat:SetShaderParameter("MatDiffColor", Variant(Color(0.008, 0.015, 0.012, castA)))
    end

    if bMat and shadows.lastTableY ~= tableY then
        bMat:SetShaderParameter("u_ground", Variant(Vector4(tableY, 0.44, 0.64, 1.0)))
        shadows.lastTableY = tableY
    end
end

function M.SetBackdropDim(bd, factor)
    if not bd or not bd.mat then return end
    applyBackdropBrightness(bd.mat, factor)
end

-- ---------------------------------------------------------------------------
-- 反剧透实时市价估值 & 里程碑抢收判断
-- ---------------------------------------------------------------------------

local function recomputeMarketValue(ps, rough)
    local avgG = ps.sampleCount > 0 and (ps.greenSum / ps.sampleCount) or 0.0
    local avgCot = ps.sampleCount > 0 and (ps.cottonSum / ps.sampleCount) or 0.0
    local z = JadeData.SurfaceZhong(rough)
    local hueMul = HUE_MULTS[rough.hue or "green"] or 1.0
    local phenomBonus = rough.phenom and 0.35 or 0.0
    local crackMul = (ps.crackHits >= 2) and 0.62 or 1.0
    local w = min(0.92, (ps.revealPct or 0) ^ 0.82)
    local revealedScore = (0.38 + z * 1.15)
        * (0.55 + (avgG * 0.62 + ps.greenMax * 0.38) * 2.15 * hueMul + phenomBonus)
        * (1.0 - min(0.45, avgCot * 0.45))
        * crackMul
    local minFloor = max(100, floor(ps.baseBlind * 0.15))
    local revealedVal = max(minFloor, ps.baseBlind * revealedScore)
    local target = Config.RoundPrice(ps.baseBlind * (1.0 - w) + revealedVal * w)
    target = max(minFloor, target)

    local prev = ps.currentVal
    ps.currentVal = target
    local flashThres = max(20, floor(prev * 0.005))
    if target >= prev + flashThres then
        ps.flashTimer = 0.75
        ps.flashDir = 1
    elseif target <= prev - flashThres then
        ps.flashTimer = 0.75
        ps.flashDir = -1
    end
end

local function recordPoint(ps, rough, lp, green, cotton, nearCrack)
    ps.sampleCount = ps.sampleCount + 1
    ps.greenSum = ps.greenSum + (green or 0)
    ps.cottonSum = ps.cottonSum + (cotton or 0)
    if (green or 0) > ps.greenMax then
        ps.greenMax = green or 0
    end
    if nearCrack then
        ps.crackHits = ps.crackHits + 1
    end
    local key = string.format("%d_%d_%d", floor(lp.x * 5), floor(lp.y * 5), floor(lp.z * 5))
    if not ps.bins[key] then
        ps.bins[key] = true
        ps.binCount = ps.binCount + 1
    end
    ps.revealPct = min(1.0, ps.binCount / TARGET_BINS)
    recomputeMarketValue(ps, rough)
end

function M.CreateSession(rough)
    local costPaid = floor(tonumber(rough.costPaid) or 0)
    local isPurchased = costPaid > 0
    local baseBlind = max(250, floor(tonumber(rough.ask) or (isPurchased and costPaid or 2500)))
    local costRef = isPurchased and costPaid or baseBlind
    local ps = {
        isPurchased = isPurchased,
        costPaid = costPaid,
        baseBlind = baseBlind,
        costRef = costRef,
        currentVal = baseBlind,
        displayVal = baseBlind,
        lastOfferMarket = baseBlind,
        flashTimer = 0.0,
        flashDir = 0,
        bins = {},
        binCount = 0,
        sampleCount = 0,
        greenSum = 0.0,
        greenMax = 0.0,
        cottonSum = 0.0,
        crackHits = 0,
        mythicNoted = {},
        revealPct = 0.0,
        tier = 0,
        offersShown = 0,
        usedBuyers = {},
        activeOffer = nil,
    }
    if type(rough.preWindows) == "table" and rough.J then
        for _, pw in ipairs(rough.preWindows) do
            local lp = { x = pw.x or 0, y = pw.y or 0, z = pw.z or -0.8 }
            local gr, cot = JadeField.JadeAt(lp.x, lp.y, lp.z, rough.J)
            recordPoint(ps, rough, lp, gr, cot, false)
        end
        ps.lastOfferMarket = ps.currentVal
        ps.displayVal = ps.currentVal
    end
    return ps
end

local function pickNextBuyer(ps, rough)
    local seed = floor(tonumber(rough.seed) or 1)
    local startIdx = ((seed + ps.offersShown * 2) % #M.BUYERS) + 1
    for step = 0, #M.BUYERS - 1 do
        local b = M.BUYERS[((startIdx - 1 + step) % #M.BUYERS) + 1]
        if b.client ~= rough.partner and not ps.usedBuyers[b.client] then
            return b
        end
    end
    for _, b in ipairs(M.BUYERS) do
        if b.client ~= rough.partner then return b end
    end
    return M.BUYERS[1]
end

function M.BuildOffer(ps, rough, tier, tagOverride)
    if not ps or ps.offersShown >= 3 then return nil end
    local b = pickNextBuyer(ps, rough)
    ps.usedBuyers[b.client] = true
    local tr = (Economy.BUYER_TRAITS and Economy.BUYER_TRAITS[b.trait]) or { name = "急买手", col = C.gold }
    local avgG = ps.sampleCount > 0 and (ps.greenSum / ps.sampleCount) or 0.0
    local offerPrice = max(150, Config.RoundPrice(ps.currentVal * b.offerMul * (1.0 + (tier - 1) * 0.04)))
    local raisedPrice = max(offerPrice + 50, Config.RoundPrice(offerPrice * 1.15))
    local raiseSucc = min(0.90, max(0.15, b.raiseSuccess + (avgG > 0.45 and 0.08 or 0.0)))
    local defaultTag = (tier == 1 and "初见表现") or (tier == 2 and "表现大涨") or "全场抢收"

    local offer = {
        tier = tier,
        tag = tagOverride or defaultTag,
        client = b.client,
        role = b.role,
        portrait = b.portrait,
        traitId = b.trait,
        traitName = tr.name or "行家",
        traitCol = tr.col or C.gold,
        line = b.line,
        marketPrice = floor(ps.currentVal),
        price = offerPrice,
        raisedPrice = raisedPrice,
        raiseSuccess = raiseSucc,
    }
    ps.activeOffer = offer
    ps.offersShown = ps.offersShown + 1
    ps.tier = max(ps.tier, tier)
    return offer
end

local function classifySampleReason(rough, ps, green, cotton, nearCrack, delta, prevCrackHits)
    local g = green or 0
    local cot = cotton or 0
    local z = JadeData.SurfaceZhong(rough)
    local stone = rough.stone or "jade"
    local hue = rough.hue or "none"

    if delta < 0 then
        if nearCrack and prevCrackHits < 2 and ps.crackHits >= 2 then
            return "yuyinlie", "遇隐裂", "drop_big"
        elseif nearCrack then
            return "jianliewen", "见裂纹", "drop"
        elseif cot >= 0.42 then
            return "mianxuzhong", "棉絮重", "drop"
        elseif cot >= 0.24 then
            return "jianmianxu", "见棉絮", "drop"
        elseif g < 0.14 then
            return "weijianse", "未见色", "drop"
        end
        return "chengsedan", "成色淡", "drop"
    end

    local function claimMythic(key, label)
        ps.mythicNoted = ps.mythicNoted or {}
        if not ps.mythicNoted[key] then
            ps.mythicNoted[key] = true
            return key, label, "mythic"
        end
        return nil, nil, nil
    end

    -- 1. 顶级异象（每块原石首次）
    if rough.phenom and g >= 0.35 then
        local k, l, t = claimMythic("qiyingguang", "起荧光")
        if k then return k, l, t end
    end

    -- 2. 顶级色系（每块原石首次）
    if stone == "jade" and hue == "green" and g > 0.65 then
        local k, l, t = claimMythic("diwanglv", "帝王绿")
        if k then return k, l, t end
    elseif stone == "jade" and hue == "lavender" and g > 0.50 then
        local k, l, t = claimMythic("ziluolan", "紫罗兰")
        if k then return k, l, t end
    elseif stone == "jixue" and hue == "dahong" and g > 0.55 then
        local k, l, t = claimMythic("dahongpao", "大红袍")
        if k then return k, l, t end
    elseif stone == "hetian" and hue == "yangzhi" and g > 0.35 then
        local k, l, t = claimMythic("yangzhibai", "羊脂白")
        if k then return k, l, t end
    elseif stone == "nanhong" and hue == "shizihong" and g > 0.50 then
        local k, l, t = claimMythic("shizihong", "柿子红")
        if k then return k, l, t end
    elseif stone == "lapis" and hue == "diwanglan" and g > 0.52 then
        local k, l, t = claimMythic("diwanglan", "帝王蓝")
        if k then return k, l, t end
    elseif stone == "tianhuang" and ((hue == "jinyou" and g > 0.45) or (hue == "juhuang" and g > 0.50)) then
        local k, l, t = claimMythic("huangjinhuang", "黄金黄")
        if k then return k, l, t end
    end

    -- 3. 顶级种水（每块原石首次，绿翠也能分别弹出 玻璃种 与 帝王绿）
    if stone == "jade" and z > 0.82 then
        local k, l, t = claimMythic("bolizhong", "玻璃种")
        if k then return k, l, t end
    elseif stone == "tianhuang" and z > 0.80 then
        local k, l, t = claimMythic("tianhuangdong", "田黄冻")
        if k then return k, l, t end
    elseif stone == "hetian" and z > 0.82 then
        local k, l, t = claimMythic("yangzhibai", "羊脂白")
        if k then return k, l, t end
    end

    -- 4. 常规涨价表现
    if stone == "jade" then
        if hue == "green" then
            if g > 0.42 then return "yanglv", "出阳绿", "good" end
            if g >= 0.24 then return "piaolv", "见飘绿", "good" end
            if g >= 0.14 then return "piaohua", "见飘花", "good" end
        elseif hue == "lavender" and g >= 0.20 then
            return "chundaicai", "春带彩", "good"
        elseif hue == "yellow" and g >= 0.24 then
            return "huangfei", "见黄翡", "good"
        elseif hue == "black" and g >= 0.24 then
            return "mocui", "见墨翠", "good"
        end
        if z >= 0.62 then return "bingzhong", "见冰种", "good" end
        return "kaichuangzhang", "开窗涨", "good"
    elseif stone == "tianhuang" then
        if g >= 0.22 then return "guihuahuang", "桂花黄", "good" end
        if z >= 0.62 then return "shuitouzu", "水头足", "good" end
        return "kaichuangzhang", "开窗涨", "good"
    elseif stone == "jixue" then
        if g >= 0.14 then return "xianjixue", "鲜鸡血", "good" end
        if z >= 0.62 then return "shuitouzu", "水头足", "good" end
        return "kaichuangzhang", "开窗涨", "good"
    elseif stone == "hetian" then
        if hue == "biyu" and g >= 0.24 then return "bocailv", "菠菜绿", "good" end
        if g >= 0.20 then return "qingbairun", "青白润", "good" end
        return "shuitouzu", "水头足", "good"
    elseif stone == "nanhong" then
        if g >= 0.20 then return "mansehong", "满色红", "good" end
        return "shuitouzu", "水头足", "good"
    elseif stone == "lapis" then
        if g >= 0.20 then return "sajinqing", "洒金青", "good" end
        return "kaichuangzhang", "开窗涨", "good"
    end
    return "kaichuangzhang", "开窗涨", "good"
end

function M.OnSample(ps, rough, lp, green, cotton, nearCrack)
    if not ps then return nil, nil end
    local prevVal = ps.currentVal
    local prevCrackHits = ps.crackHits
    recordPoint(ps, rough, lp, green, cotton, nearCrack)
    local delta = floor(ps.currentVal - prevVal + 0.5)
    local priceEvent = nil
    if delta ~= 0 then
        local artKey, reason, tier = classifySampleReason(rough, ps, green, cotton, nearCrack, delta, prevCrackHits)
        priceEvent = {
            delta = delta,
            artKey = artKey,
            reason = reason,
            tier = tier,
            val = ps.currentVal,
            urgent = (tier == "mythic" or tier == "drop_big"),
        }
    end
    if ps.activeOffer ~= nil or ps.offersShown >= 3 then
        return nil, priceEvent
    end
    local avgG = ps.sampleCount > 0 and (ps.greenSum / ps.sampleCount) or 0.0
    local ref = max(ps.lastOfferMarket, ps.baseBlind)
    if ps.tier < 1 and ps.revealPct >= 0.22 and (ps.currentVal >= ps.baseBlind * 1.12 or ps.greenMax >= 0.28) then
        return M.BuildOffer(ps, rough, 1, "初见表现"), priceEvent
    elseif ps.tier < 2 and ps.revealPct >= 0.52 and (ps.currentVal >= ref * 1.18 or ps.greenMax >= 0.52) then
        return M.BuildOffer(ps, rough, 2, "表现大涨"), priceEvent
    elseif ps.tier < 3 and ps.revealPct >= 0.82 and (ps.currentVal >= ref * 1.15 or avgG >= 0.42) then
        return M.BuildOffer(ps, rough, 3, "全场抢收"), priceEvent
    end
    return nil, priceEvent
end

function M.OnSliced(ps, rough, bestVal)
    if not ps then return nil end
    ps.revealPct = 1.0
    ps.currentVal = max(100, Config.RoundPrice((bestVal or 0) * 0.92))
    ps.flashTimer = 0.85
    ps.flashDir = (ps.currentVal >= ps.costRef) and 1 or -1
    if not ps.activeOffer and ps.offersShown < 3 and ps.currentVal >= ps.costRef * 1.15 then
        return M.BuildOffer(ps, rough, 3, "压轴抢收")
    end
    return nil
end

function M.SeedQaReveal(ps, rough, pct)
    if not ps or not rough or not rough.J then return end
    local wantBins = min(TARGET_BINS, max(1, floor(TARGET_BINS * (pct or 0.35) + 0.5)))
    for i = 0, wantBins - 1 do
        local a = i * 2.39996
        local y = -0.6 + ((i % 7) / 6.0) * 1.2
        local r = 0.65
        local lp = { x = math.cos(a) * r, y = y, z = math.sin(a) * r }
        local gr, cot = JadeField.JadeAt(lp.x, lp.y, lp.z, rough.J)
        recordPoint(ps, rough, lp, gr, cot, false)
    end
    ps.lastOfferMarket = ps.currentVal
    ps.displayVal = ps.currentVal
    ps.flashTimer = 0.0
    ps.flashDir = 0
end

function M.Tick(ps, dt)
    if not ps then return end
    local k = min(1.0, (dt or 0.016) * 8.5)
    ps.displayVal = ps.displayVal + (ps.currentVal - ps.displayVal) * k
    if abs(ps.currentVal - ps.displayVal) < 2.0 then
        ps.displayVal = ps.currentVal
    end
    if ps.flashTimer > 0 then
        ps.flashTimer = max(0.0, ps.flashTimer - (dt or 0.016))
    end
end

-- ---------------------------------------------------------------------------
-- 顶部实时市价 HUD 绘制
-- ---------------------------------------------------------------------------

function M.DrawHud(vg, w, h, ps, rough, isCloseup)
    if not ps then return end
    -- 边缘柔和压暗 + 顶/底遮罩，确保主体收拢与文字清晰可读
    if not isCloseup and nvgRadialGradient then
        local vig = nvgRadialGradient(vg, w * 0.5, h * 0.52, w * 0.34, max(w, h) * 0.72, nvgRGBA(10, 8, 6, 0), nvgRGBA(10, 8, 6, 88))
        nvgBeginPath(vg)
        nvgRect(vg, 0, 0, w, h)
        nvgFillPaint(vg, vig)
        nvgFill(vg)
    end
    if nvgLinearGradient then
        local topH = isCloseup and 160 or 176
        local topA = isCloseup and 140 or 224
        local topG = nvgLinearGradient(vg, 0, 0, 0, topH, nvgRGBA(10, 8, 6, topA), nvgRGBA(10, 8, 6, 0))
        nvgBeginPath(vg)
        nvgRect(vg, 0, 0, w, topH)
        nvgFillPaint(vg, topG)
        nvgFill(vg)

        local botH = isCloseup and 140 or 156
        local botA = isCloseup and 165 or 238
        local botG = nvgLinearGradient(vg, 0, h - botH, 0, h, nvgRGBA(10, 8, 6, 0), nvgRGBA(10, 8, 6, botA))
        nvgBeginPath(vg)
        nvgRect(vg, 0, h - botH, w, botH)
        nvgFillPaint(vg, botG)
        nvgFill(vg)
    end
    if not isCloseup and nvgRadialGradient then
        local bandG = nvgRadialGradient(vg, w * 0.5, 76, 48, 175, nvgRGBA(8, 6, 5, 138), nvgRGBA(8, 6, 5, 0))
        nvgBeginPath(vg)
        nvgRect(vg, 0, 48, w, 54)
        nvgFillPaint(vg, bandG)
        nvgFill(vg)
    end

    local pw = min(332, floor(w - 28))
    local px = floor((w - pw) * 0.5)
    local py = (h < 760) and 94 or 96
    local ph = (h < 760) and 50 or 52
    Draw.PlaqueBox(vg, px, py, pw, ph, 10)

    local lblText = "当前市价"
    local lblW = Draw.MeasureWidth(vg, lblText, 11.5, "serif", "normal")
    Draw.Text(vg, px + 14, py + 21, lblText, 11.5, C.paper2, "l", "m", "serif", "normal")
    local valCol = C.gold
    if ps.flashTimer > 0 then
        valCol = (ps.flashDir > 0) and { 110, 232, 168, 255 } or { 240, 128, 112, 255 }
    end
    local bw, bh = 70, 22
    local bx, by = px + pw - bw - 12, py + 10
    local valX = px + 14 + lblW + 8
    local valStr = Kit.FmtMoney(ps.displayVal, true)
    Draw.TextFit(vg, valX, py + 21, valStr, max(64, bx - valX - 10), 18, valCol, "l", "m", "sans", "bold")

    -- 右侧涨跌徽标
    local badgeTxt, bgCol, brCol, txtCol
    if ps.sampleCount == 0 and not (rough and type(rough.preWindows) == "table" and #rough.preWindows > 0) then
        badgeTxt = "毛料盲估"
        bgCol = nvgRGBA(36, 46, 42, 220)
        brCol = nvgRGBA(223, 193, 134, 115)
        txtCol = C.paper2
    else
        local pct = floor(((ps.currentVal - ps.costRef) / max(1, ps.costRef)) * 100 + 0.5)
        if pct >= 0 then
            badgeTxt = string.format("+%d%%", pct)
            bgCol = nvgRGBA(24, 92, 62, 228)
            brCol = nvgRGBA(92, 214, 152, 180)
            txtCol = { 138, 244, 186, 255 }
        else
            badgeTxt = string.format("%d%%", pct)
            bgCol = nvgRGBA(108, 32, 34, 228)
            brCol = nvgRGBA(224, 108, 100, 180)
            txtCol = { 252, 178, 170, 255 }
        end
    end
    Draw.RoundRect(vg, bx, by, bw, bh, 6, bgCol, brCol, 1.0)
    Draw.TextFit(vg, bx + bw * 0.5, by + bh * 0.5, badgeTxt, bw - 8, 11, txtCol, "c", "m", "sans", "normal")

    -- 底部进度条 + 三处里程碑刻度点
    local barX, barY, barW = px + 14, py + ph - 10, pw - 28
    Draw.RoundRect(vg, barX, barY, barW, 3.5, 1.75, nvgRGBA(14, 20, 18, 220))
    local fillW = floor(barW * min(1.0, ps.revealPct))
    if fillW > 0 then
        Draw.RoundRect(vg, barX, barY, fillW, 3.5, 1.75, nvgRGBA(88, 214, 152, 235))
    end
    for _, tick in ipairs({ 0.22, 0.52, 0.82 }) do
        local tx = barX + barW * tick
        nvgBeginPath(vg)
        nvgCircle(vg, tx, barY + 1.75, 3.2)
        nvgFillColor(vg, nvgRGBA(8, 12, 10, 220))
        nvgFill(vg)
        nvgBeginPath(vg)
        nvgCircle(vg, tx, barY + 1.75, 2.2)
        nvgFillColor(vg, ps.revealPct >= tick and Theme.Nvg(C.gold, 255) or nvgRGBA(168, 158, 140, 145))
        nvgFill(vg)
    end
end

-- ---------------------------------------------------------------------------
-- 不可退出的「行家叫价」3选1 抢收弹窗
-- ---------------------------------------------------------------------------

local modal = {
    mask = nil,
    dealBtn = nil,
    raiseBtn = nil,
    refuseBtn = nil,
    backdrop = nil,
    ps = nil,
    rough = nil,
    offer = nil,
    callbacks = nil,
    lastWarnTime = -10,
}

local function clearModalSession()
    if modal.ps then modal.ps.activeOffer = nil end
    modal.ps = nil
    modal.rough = nil
    modal.offer = nil
    if modal.mask then modal.mask:SetVisible(false) end
end

function M.EnsureModal(callbacks)
    modal.callbacks = callbacks
    if modal.mask then return modal.mask end

    modal.backdrop = Kit.Canvas {
        onUp = function()
            local now = (time and time.elapsedTime) or os.clock()
            if now - (modal.lastWarnTime or -10) >= 1.2 then
                modal.lastWarnTime = now
                Kit.ShowToast("请先拍板再继续", true)
            end
        end,
    }

    local drawCanvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            local offer = modal.offer
            local ps = modal.ps
            local rough = modal.rough
            if not offer or not ps then return end

            Draw.NineSlice(vg, "Textures/UI/panel_jade_modal.png", 0, 0, w, h, { dstX = 20, dstY = 20, srcX = 46, srcY = 46 }, 0.99)

            if nvgRadialGradient then
                local gp = nvgRadialGradient(vg, w * 0.5, 110, 10, 96, nvgRGBA(223, 193, 134, 88), nvgRGBA(223, 193, 134, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, w * 0.5, 110, 96)
                nvgFillPaint(vg, gp)
                nvgFill(vg)
            end

            nvgSave(vg)
            if nvgIntersectScissor then
                nvgIntersectScissor(vg, 8, 8, w - 16, 194)
            end
            Draw.ImageBox(vg, offer.portrait, w * 0.5, 114, 182, 182, 0, 1.0, nvgRGBA(255, 246, 232, 255))
            if nvgLinearGradient then
                local fadeG = nvgLinearGradient(vg, 0, 180, 0, 202, nvgRGBA(17, 25, 22, 0), nvgRGBA(17, 25, 22, 175))
                nvgBeginPath(vg)
                nvgRect(vg, 8, 180, w - 16, 22)
                nvgFillPaint(vg, fadeG)
                nvgFill(vg)
            end
            nvgRestore(vg)

            nvgBeginPath(vg)
            nvgMoveTo(vg, 16, 202.5)
            nvgLineTo(vg, w - 16, 202.5)
            nvgStrokeColor(vg, nvgRGBA(223, 193, 134, 110))
            nvgStrokeWidth(vg, 1.0)
            nvgStroke(vg)

            -- 顶左触发阶段标签
            Draw.RoundRect(vg, 16, 16, 78, 22, 6, nvgRGBA(16, 24, 21, 225), nvgRGBA(223, 193, 134, 150), 1.0)
            Draw.TextFit(vg, 55, 27, offer.tag or "当场叫价", 70, 11, C.gold, "c", "m", "serif", "normal")

            -- 顶右性格标签
            local tcol = offer.traitCol or C.gold
            Draw.RoundRect(vg, w - 94, 16, 78, 22, 6, nvgRGBA(16, 24, 21, 225), nvgRGBA(tcol[1], tcol[2], tcol[3], 185), 1.0)
            Draw.TextFit(vg, w - 55, 27, offer.traitName or "行家", 70, 11, tcol, "c", "m", "serif", "normal")

            Draw.TextFit(vg, w * 0.5, 220, string.format("%s · %s", offer.client, offer.role), w - 32, 15.5, C.gold, "c", "m", "serif", "bold")
            Draw.TextFit(vg, w * 0.5, 244, string.format("「%s」", offer.line or ""), w - 32, 12.5, C.paper, "c", "m", "serif", "normal")

            -- 三列价格对比条
            local cx, cy, cw, ch = 16, 264, w - 32, 64
            Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", cx, cy, cw, ch, { dstX = 10, dstY = 10, srcX = 24, srcY = 24 }, 0.98)
            local colW = cw / 3
            local netVal = floor(offer.price)
            local netTitle = "预计净赚"
            if rough and rough.partner then
                netVal = floor(offer.price * 0.5)
                netTitle = "合股实得"
            elseif ps.isPurchased then
                netVal = floor(offer.price - ps.costRef)
            else
                netTitle = "较盲估"
                netVal = floor(offer.price - ps.baseBlind)
            end
            local netSign = (netVal >= 0) and "+" or ""
            local netCol = (netVal >= 0) and C.jade or C.warn
            local cols = {
                { "当前市价", Kit.FmtMoney(offer.marketPrice, true), C.paper2 },
                { "行家出价", Kit.FmtMoney(offer.price, true), C.gold },
                { netTitle, netSign .. Kit.FmtMoney(netVal, true), netCol },
            }
            for i, col in ipairs(cols) do
                local midX = cx + (i - 0.5) * colW
                Draw.TextFit(vg, midX, cy + 20, col[1], colW - 8, 11, C.text2, "c", "m", "serif", "normal")
                Draw.TextFit(vg, midX, cy + 44, col[2], colW - 8, 14.5, col[3], "c", "m", "sans", "normal")
                if i < 3 then
                    local lx = floor(cx + i * colW) + 0.5
                    nvgBeginPath(vg)
                    nvgMoveTo(vg, lx, cy + 12)
                    nvgLineTo(vg, lx, cy + ch - 12)
                    nvgStrokeColor(vg, nvgRGBA(223, 193, 134, 64))
                    nvgStrokeWidth(vg, 1.0)
                    nvgStroke(vg)
                end
            end

            local raiseHint = string.format("硬抬目标 %s 金 · 失败则撤单", Kit.FmtMoney(offer.raisedPrice))
            Draw.TextFit(vg, w * 0.5, 340, raiseHint, w - 32, 11, C.text2, "c", "m", "sans", "normal")
        end,
    }

    modal.dealBtn = Kit.Btn {
        text = "当场成交",
        variant = "gold",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13,
        paddingHorizontal = 4,
        onClick = function()
            local o = modal.offer
            local cb = modal.callbacks
            if not o then return end
            local price = floor(o.price)
            clearModalSession()
            if cb and cb.onDeal then cb.onDeal(price, "行家抢收") end
        end,
    }

    modal.raiseBtn = Kit.Btn {
        text = "硬抬 +15%",
        variant = "primary",
        flexGrow = 1,
        flexBasis = 0,
        height = 42,
        fontSize = 13,
        paddingHorizontal = 4,
        onClick = function()
            local o, ps, cb = modal.offer, modal.ps, modal.callbacks
            if not o or not ps then return end
            local rate = (ps._qaRaiseSuccess ~= nil) and tonumber(ps._qaRaiseSuccess) or o.raiseSuccess
            local won = (rate >= 1.0) or (rate > 0.0 and math.random() < rate)
            if won then
                local price = floor(o.raisedPrice)
                Audio.Play("sparkle", 0.9)
                Kit.ShowToast("成交！硬抬至 " .. Kit.FmtMoney(price, true))
                clearModalSession()
                if cb and cb.onDeal then cb.onDeal(price, "抬价抢收") end
            else
                ps.lastOfferMarket = ps.currentVal
                Audio.Play("drop", 0.7)
                Kit.ShowToast("对方甩袖撤单 · 报价作废", true)
                clearModalSession()
                if cb and cb.onClosed then cb.onClosed() end
            end
        end,
    }

    modal.refuseBtn = Kit.Btn {
        text = "继续切石",
        variant = "secondary",
        width = "100%",
        height = 38,
        fontSize = 13,
        onClick = function()
            local ps, cb = modal.ps, modal.callbacks
            if ps then ps.lastOfferMarket = ps.currentVal end
            Audio.Play("click", 0.55)
            clearModalSession()
            if cb and cb.onClosed then cb.onClosed() end
        end,
    }

    local card = UI.Panel {
        width = "92%",
        maxWidth = 440,
        height = 466,
        position = "relative",
        pointerEvents = "auto",
        children = {
            drawCanvas,
            UI.Panel {
                position = "absolute",
                left = 16,
                right = 16,
                bottom = 16,
                height = 88,
                gap = 8,
                pointerEvents = "box-none",
                children = {
                    UI.Panel {
                        width = "100%",
                        height = 42,
                        flexDirection = "row",
                        gap = 8,
                        children = { modal.dealBtn, modal.raiseBtn },
                    },
                    modal.refuseBtn,
                },
            },
        },
    }

    modal.mask = UI.Panel {
        id = "publicOfferMask",
        position = "absolute",
        left = 0,
        top = 0,
        width = "100%",
        height = "100%",
        backgroundColor = { 4, 7, 6, 208 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 95,
        pointerEvents = "auto",
        children = { modal.backdrop, card },
    }
    return modal.mask
end

function M.ShowOffer(ps, rough, offer)
    if not offer then return end
    M.EnsureModal(modal.callbacks)
    modal.ps = ps
    modal.rough = rough
    modal.offer = offer
    if modal.mask then modal.mask:SetVisible(true) end
end

function M.HideModal()
    clearModalSession()
end

function M.IsModalOpen()
    return modal.mask ~= nil and modal.mask:IsVisible() == true and modal.offer ~= nil
end

function M.GetModalHandles()
    return {
        mask = modal.mask,
        backdrop = modal.backdrop,
        dealBtn = modal.dealBtn,
        raiseBtn = modal.raiseBtn,
        refuseBtn = modal.refuseBtn,
        offer = modal.offer,
    }
end

return M
