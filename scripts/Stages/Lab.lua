-- 真 3D 鉴伪实验台：360°手转实物 + 10×光学放大镜 + 365nm紫外荧光Shader + 3D激光拉曼光谱仪
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local PieceDetailModal = require("Gui/PieceDetailModal")
local CertData = require("Data/CertData")
local Store = require("Core/Store")
local Economy = require("Core/Economy")
local Config = require("Config")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Fx = require("Core/Fx")
local Bench = require("Stages/Bench")
local Piece = require("Stages/Piece")
local App = require("App")

local M = {}
local C = Theme.C

local min, max, floor, sin, cos, exp, sqrt, PI =
    math.min, math.max, math.floor, math.sin, math.cos, math.exp, math.sqrt, math.pi

---@type table|nil
local S = nil
---@type table|nil
local page, torchBtn, loupeBtn, paidBtn, paidMask, uvBtn, specBtn, sendBtn, actionRow, buyBtn, haggleBtn, refuseBtn, backCabBtn

local TREAT_MSG = {
    b_jade     = { loupe = "发现酸蚀蛛网裂纹", uv = "充胶脉络泛强蓝白荧光", spec = "2870/2930 树脂特征峰", final = "确认为 B 货（酸洗充胶）" },
    lead_glass = { loupe = "裂隙见蓝橙闪光效应", uv = "裂隙见斑驳橙蓝荧光",   spec = "检出 Pb 铅玻璃充填峰",   final = "确认为铅玻璃充填处理" },
    oil        = { loupe = "裂隙含无色微油痕",   uv = "隙间微弱黄绿荧光",     spec = "检出常规净度优化油峰",   final = "常规注油优化，可放心收" },
}

local function inspectTorchClue(piece)
    local h = ((tonumber(piece and piece.seed) or 17) * 37 + 13) % 100
    local tr = piece and piece.treat
    local kind = (type(tr) == "table") and tr.kind or "natural"
    if kind == "b_jade" then
        return (h < 65) and "手电透光：内部微散发闷，疑有注胶，可收费复检" or "手电透光：表层光感尚可，深层难辨"
    elseif kind == "lead_glass" then
        return (h < 65) and "手电透光：裂隙现玻璃闪光，疑为充填，可收费复检" or "手电透光：火彩偏强，细节待复检"
    elseif kind == "oil" then
        return "手电透光：隙间微见油润丝纹，多属常规优化"
    end
    return (h < 85) and "手电透光：水头清润连贯，未见明显异象" or "手电透光：微有棉丝杂点，建议细看"
end

local function toolOwned(key)
    local lab = Store.state.lab
    return lab and lab.tools and (lab.tools[key] or 0) >= 1
end

local function treatModeForShader(piece)
    local tr = piece and piece.treat
    if type(tr) ~= "table" then return 0.0 end
    if tr.kind == "b_jade" or tr.kind == "lead_glass" then return 1.0 end
    if tr.kind == "oil" then return 2.0 end
    return 0.0
end

local function makeLaserBeam(parent, targetPos)
    local node = parent:CreateChild("LabLaserBeam")
    local cg = node:CreateComponent("CustomGeometry")
    local mat = Gfx.MatUnlit({ 0.25, 0.92, 1.0 })
    mat:SetShaderParameter("MatEmissiveColor", Variant(Color(0.8, 3.6, 4.2)))
    local a = Vector3(1.85, 1.95, -2.35)
    local b = targetPos or Vector3(0.0, 0.14, 0.0)
    local d = (b - a):Normalized()
    local ref = math.abs(d.y) < 0.9 and Vector3(0, 1, 0) or Vector3(1, 0, 0)
    local u = d:CrossProduct(ref):Normalized()
    local v = d:CrossProduct(u):Normalized()
    local r = 0.016
    local seg = 8
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    for i = 0, seg - 1 do
        local a0 = (i / seg) * PI * 2
        local a1 = ((i + 1) / seg) * PI * 2
        local n0 = u * cos(a0) + v * sin(a0)
        local n1 = u * cos(a1) + v * sin(a1)
        cg:DefineVertex(a + n0 * r); cg:DefineVertex(b + n0 * r); cg:DefineVertex(b + n1 * r)
        cg:DefineVertex(a + n0 * r); cg:DefineVertex(b + n1 * r); cg:DefineVertex(a + n1 * r)
    end
    cg:Commit()
    cg:SetMaterial(mat)
    node:SetEnabled(false)
    return node
end

local function refreshButtons()
    if not S then return end
    local tools = (Store.state.lab and Store.state.lab.tools) or { loupe = 1, uv = 0, spec = 0 }
    local hasUv = (tools.uv or 0) >= 1
    local hasSpec = (tools.spec or 0) >= 1

    if torchBtn then
        torchBtn:SetText(S.tool == "torch" and "关手电" or "手电打灯")
        torchBtn:SetActive(S.tool == "torch", "jade")
    end

    loupeBtn:SetText(S.tool == "loupe" and "关十倍镜" or "十倍镜")
    loupeBtn:SetActive(S.tool == "loupe", "jade")

    if paidBtn then
        local paidOn = (S.tool == "uv" or S.tool == "spec")
        paidBtn:SetText(paidOn and "收费检查·开" or "收费检查")
        paidBtn:SetActive(paidOn, "gold")
    end

    uvBtn:SetText(hasUv and (S.tool == "uv" and "关紫外" or "启用") or ("购 " .. Kit.FmtMoney(Config.LAB_TOOLS.uv.price)))
    uvBtn:SetActive(S.tool == "uv", "jade")

    specBtn:SetText(hasSpec and ((S.tool == "spec" and S.specDone) and "关光谱" or "启用") or ("购 " .. Kit.FmtMoney(Config.LAB_TOOLS.spec.price)))
    specBtn:SetActive(S.tool == "spec", "gold")

    local fromCab = S.fromCabinet == true
    if fromCab then
        if S.piece and type(S.piece.cert) == "table" then
            sendBtn:SetText("看证书")
            sendBtn:SetDisabled(false)
        else
            sendBtn:SetText("出证" .. Kit.FmtMoney(CertData.Fee(S.piece, "std")))
            sendBtn:SetDisabled(false)
        end
    else
        local sent = (Store.state.lab and Store.state.lab.sentDay == (Store.state.day or 1)) and (Store.state.lab.sentToday or 0) or 0
        sendBtn:SetText("外检" .. Kit.FmtMoney(Economy.LabSendFee(S.piece), "元"))
        sendBtn:SetDisabled(sent >= 2)
    end
    buyBtn:SetVisible(not fromCab)
    haggleBtn:SetVisible(not fromCab)
    refuseBtn:SetVisible(not fromCab)
    backCabBtn:SetVisible(fromCab)

    if not fromCab and S.seller then
        local tr = S.piece and S.piece.treat
        buyBtn:SetText("收 " .. Kit.FmtMoney(S.seller.ask or 0, "元"))
        haggleBtn:SetText((tr and tr.known and tr.level == "处理") and "识破压价" or "压价")
    end
end

local function applyEnvironment()
    if not S then return end
    local isUv = (S.tool == "uv")
    local isTorch = (S.tool == "torch")
    local isLoupe = (S.tool == "loupe")
    if isUv then
        Gfx.SetBgColor(0.010, 0.010, 0.022)
        if Gfx.keyLight then
            Gfx.keyLight.color = Color(0.45, 0.42, 1.0)
            Gfx.keyLight.brightness = 0.35
        end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.45 end
        if S.handle then S.handle:SetLight(0.32) end
    elseif isTorch then
        Gfx.SetBgColor(0.012, 0.015, 0.017)
        if Gfx.keyLight then
            Gfx.keyLight.color = Color(1.0, 0.96, 0.86)
            Gfx.keyLight.brightness = 2.45
        end
        if Gfx.rimLight then Gfx.rimLight.brightness = 1.35 end
        if S.handle then S.handle:SetLight(2.15) end
    else
        Gfx.SetBgColor(0.036, 0.029, 0.026)
        if Gfx.keyLight then
            Gfx.keyLight.color = Color(1.0, 0.95, 0.88)
            Gfx.keyLight.brightness = 1.65
        end
        if Gfx.rimLight then Gfx.rimLight.brightness = 0.90 end
        if S.handle then S.handle:SetLight(1.0) end
    end
    local isBangle = S.piece and S.piece.product == "bangle"
    if isLoupe then
        S.camTargetPos = isBangle and Vector3(0, 0.35, -5.0) or Vector3(0, 0.82, -4.55)
        S.fovTarget = isBangle and 22.0 or 17.5
        S.lookTarget = isBangle and Vector3(0, -0.52, 0) or Vector3(0, 0.05, 0)
    else
        S.camTargetPos = isBangle and Vector3(0, 1.35, -8.8) or Vector3(0, 1.35, -7.2)
        S.fovTarget = 34.0
        S.lookTarget = Vector3(0, 0.08, 0)
    end
    if S.laserNode then S.laserNode:SetEnabled(S.tool == "spec" and (not S.specDone or S.qaKeepLaser == true)) end
    for _, m in ipairs(S.markers or {}) do
        m.node:SetEnabled(isLoupe and m.active)
    end
end

local function markFound(toolKey, hitMsg)
    if not S or not S.piece then return end
    local tr = S.piece.treat
    if type(tr) == "table" then
        tr.found = tr.found or {}
        tr.found[toolKey] = true
        if tr.tells and tr.tells[toolKey] then
            tr.known = true
            Economy.RefreshPieceAppraisal(S.piece)
            S.verdict = hitMsg or (TREAT_MSG[tr.kind] and TREAT_MSG[tr.kind][toolKey]) or "检出异常处理"
            Audio.Play("sparkle")
        else
            S.verdict = (toolKey == "loupe") and "镜下未见异常（未排疑）" or ((toolKey == "uv") and "未见异常荧光" or "光谱呈天然特征")
        end
    else
        S.verdict = (toolKey == "loupe") and "天然生长纹理 · 无异象" or ((toolKey == "uv") and "未见异常荧光" or "光谱呈天然矿石特征")
        Audio.Play("pop", 0.55)
    end
    Store.MarkDirty()
    refreshButtons()
end

local function selectTool(key)
    if not S then return end
    if key == "uv" and not toolOwned("uv") then
        local ok, msg = Economy.BuyLabTool("uv")
        Kit.ShowToast(msg, not ok)
        Kit.RefreshChrome()
        if not ok then return end
    elseif key == "spec" and not toolOwned("spec") then
        local ok, msg = Economy.BuyLabTool("spec")
        Kit.ShowToast(msg, not ok)
        Kit.RefreshChrome()
        if not ok then return end
    end

    if key == "uv" and S.tool == "uv" then
        S.tool = "idle"
    elseif key == "torch" and S.tool == "torch" then
        S.tool = "idle"
    elseif key == "loupe" and S.tool == "loupe" then
        S.tool = "idle"
    elseif key == "spec" and S.tool == "spec" and S.specDone then
        S.tool = "idle"
    else
        S.tool = key
    end
    if (key == "uv" or key == "spec") and paidMask then
        paidMask:SetVisible(false)
    end
    Audio.Play(S.tool == "torch" and "lantern_on" or "click", 0.72)

    if S.tool == "torch" then
        S.verdict = inspectTorchClue(S.piece)
    elseif S.tool == "uv" then
        markFound("uv", S.piece.treat and TREAT_MSG[S.piece.treat.kind] and TREAT_MSG[S.piece.treat.kind].uv)
    elseif S.tool == "spec" then
        S.specProg = 0.0
        S.specDone = false
        S.verdict = "激光扫描拉曼光谱中…"
    elseif S.tool == "loupe" then
        S.loupeSweepT = 0
        S.loupeAutoDone = (S.piece and S.piece.treat and S.piece.treat.found and S.piece.treat.found.loupe) == true
        S.verdict = "拖动360°细察 · 再点「关十倍镜」恢复"
    else
        S.verdict = "点「手电」「十倍镜」免费初检或选「收费检查」"
    end
    applyEnvironment()
    refreshButtons()
end

local function drawSpectrumCard(vg, w, h)
    local cw = min(336, w - 24)
    local ch = 120
    local cx = floor((w - cw) * 0.5)
    local cy = h - 134 - ch
    Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", cx, cy, cw, ch, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.96)

    local gx, gy, gw, gh = cx + 14, cy + 28, cw - 28, ch - 46
    nvgBeginPath(vg)
    nvgMoveTo(vg, gx, gy + gh)
    nvgLineTo(vg, gx + gw, gy + gh)
    nvgStrokeColor(vg, nvgRGBA(120, 110, 96, 140))
    nvgStrokeWidth(vg, 1.0)
    nvgStroke(vg)

    local tr = S.piece and S.piece.treat
    local kind = (type(tr) == "table") and tr.kind or "natural"
    local peaks
    if kind == "b_jade" then
        peaks = { { 0.22, 0.35, "玉石基峰" }, { 0.64, 0.88, "2870 胶峰" }, { 0.80, 0.78, "2930 树脂" } }
    elseif kind == "lead_glass" then
        peaks = { { 0.28, 0.42, "刚玉峰" }, { 0.76, 0.92, "Pb 铅充填峰" } }
    elseif kind == "oil" then
        peaks = { { 0.30, 0.68, "绿柱石峰" }, { 0.68, 0.32, "微油优化峰" } }
    else
        peaks = { { 0.32, 0.78, "天然晶格峰" }, { 0.62, 0.46, "天然矿物峰" } }
    end

    local revealFrac = S.specDone and 1.0 or max(0.05, min(1.0, S.specProg or 0.0))
    Draw.TextFit(vg, cx + 14, cy + 15, S.specDone and "拉曼光谱图 · 峰值已定标" or "激光拉曼采集…", cw - 28, 11.5, C.gold, "l", "m", "serif", "bold")

    local steps = 64
    local maxI = max(2, floor(steps * revealFrac))
    local isBad = (kind == "b_jade" or kind == "lead_glass")
    nvgBeginPath(vg)
    for i = 0, maxI do
        local u = i / steps
        local yv = 0.08 + 0.03 * sin(u * 43.0)
        for _, pk in ipairs(peaks) do
            local du = (u - pk[1]) / 0.045
            yv = yv + pk[2] * exp(-du * du)
        end
        yv = min(0.98, yv)
        local px = gx + u * gw
        local py = gy + gh * (1.0 - yv)
        if i == 0 then nvgMoveTo(vg, px, py) else nvgLineTo(vg, px, py) end
    end
    nvgStrokeColor(vg, isBad and nvgRGBA(246, 98, 86, 240) or nvgRGBA(82, 224, 174, 240))
    nvgStrokeWidth(vg, 2.0)
    nvgStroke(vg)

    if S.specDone then
        for _, pk in ipairs(peaks) do
            local px = gx + pk[1] * gw
            local py = gy + gh * (1.0 - pk[2]) - 10
            px = max(gx + 34, min(gx + gw - 34, px))
            Draw.TextFit(vg, px, max(gy + 8, py), pk[3], 68, 10, isBad and C.danger or C.jade, "c", "m", "sans", "normal")
        end
    end
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "返回",
        onBack = function()
            if S and S.fromCabinet then App.Goto("cabinet", { tab = S.returnTab or 1, fromWorkshop = S.returnFromWorkshop }) else App.Goto("market", {}) end
        end,
    }

    torchBtn = Kit.Btn { text = "手电打灯", variant = "secondary", flexGrow = 1, flexBasis = 0, flexShrink = 1, height = 38, fontSize = 11.5, paddingHorizontal = 2, onClick = function() selectTool("torch") end }
    loupeBtn = Kit.Btn { text = "十倍镜", variant = "secondary", flexGrow = 1, flexBasis = 0, flexShrink = 1, height = 38, fontSize = 11.5, paddingHorizontal = 2, onClick = function() selectTool("loupe") end }
    paidBtn  = Kit.Btn {
        text = "收费检查", variant = "gold", flexGrow = 1, flexBasis = 0, flexShrink = 1, height = 38, fontSize = 11.5, paddingHorizontal = 2,
        onClick = function()
            Audio.Play("click", 0.65)
            refreshButtons()
            if paidMask then paidMask:SetVisible(true) end
        end,
    }
    uvBtn    = Kit.Btn { text = "启用", variant = "secondary", width = 104, height = 34, fontSize = 11.5, paddingHorizontal = 4, onClick = function() selectTool("uv") end }
    specBtn  = Kit.Btn { text = "启用", variant = "secondary", width = 104, height = 34, fontSize = 11.5, paddingHorizontal = 4, onClick = function() selectTool("spec") end }
    sendBtn  = Kit.Btn {
        text = "外检",
        variant = "gold",
        width = 104,
        height = 34,
        fontSize = 11.5,
        paddingHorizontal = 4,
        onClick = function()
            if not S or not S.piece then return end
            if paidMask then paidMask:SetVisible(false) end
            if S.fromCabinet and type(S.piece.cert) == "table" then
                PieceDetailModal.Open(S.piece, {})
                return
            end
            if S.fromCabinet then
                local target = S.piece
                PieceDetailModal.OpenCertConfirm(target, "std", function()
                    if not S or S.piece ~= target then return end
                    local ok, res, cert, oldP, newP = Economy.SendToLab(target, true)
                    if not ok then
                        Kit.ShowToast(tostring(res), true)
                        return
                    end
                    S.tool = "spec"
                    S.specProg = 1.0
                    S.specDone = true
                    local tr = S.piece.treat
                    S.verdict = (type(tr) == "table" and TREAT_MSG[tr.kind] and TREAT_MSG[tr.kind].final) or "权威外检：天然正品"
                    Audio.Play("sparkle")
                    Kit.RefreshChrome()
                    applyEnvironment()
                    refreshButtons()
                    if cert then
                        local msg = (not cert.authentic)
                            and ("检出处理货！-" .. Kit.FmtMoney(res, "元"))
                            or (((newP or 0) > (oldP or 0))
                                and string.format("出证！估价%s→%s元", Kit.FmtMoney(oldP), Kit.FmtMoney(newP))
                                or ("出证！-" .. Kit.FmtMoney(res, "元")))
                        Kit.ShowToast(msg, not cert.authentic)
                        PieceDetailModal.Open(S.piece, {})
                    end
                end)
                return
            end
            local target = S.piece
            local fee = Economy.LabSendFee(target)
            PieceDetailModal.OpenLabSendConfirm(target, fee, function()
                if not S or S.piece ~= target then return end
                local ok, res = Economy.SendToLab(target, false)
                if not ok then
                    Kit.ShowToast(tostring(res), true)
                    return
                end
                S.tool = "spec"
                S.specProg = 1.0
                S.specDone = true
                local tr = S.piece.treat
                S.verdict = (type(tr) == "table" and TREAT_MSG[tr.kind] and TREAT_MSG[tr.kind].final) or "权威外检：天然正品"
                Audio.Play("sparkle")
                Kit.RefreshChrome()
                applyEnvironment()
                refreshButtons()
            end)
        end,
    }
    local function makePaidRow(title, sub, btn)
        return Kit.SkinPanel {
            skin = "card",
            width = "100%",
            paddingHorizontal = 12,
            paddingVertical = 9,
            flexDirection = "row",
            alignItems = "center",
            justifyContent = "space-between",
            gap = 8,
            children = {
                UI.Panel {
                    flexGrow = 1,
                    flexShrink = 1,
                    gap = 2,
                    children = {
                        UI.Label { text = title, fontSize = 13, fontFamily = "serif", fontWeight = "bold", fontColor = C.paper, whiteSpace = "nowrap" },
                        UI.Label { text = sub, fontSize = 10.5, fontColor = C.text2, whiteSpace = "nowrap" },
                    },
                },
                btn,
            },
        }
    end
    paidMask = UI.Panel {
        id = "labPaidMask",
        position = "absolute",
        left = 0, top = 0, width = "100%", height = "100%",
        backgroundColor = { 8, 10, 9, 176 },
        justifyContent = "center",
        alignItems = "center",
        visible = false,
        zIndex = 60,
        pointerEvents = "auto",
        onClick = function() if paidMask then paidMask:SetVisible(false) end end,
        children = {
            Kit.SkinPanel {
                skin = "modal",
                width = "90%",
                maxWidth = 376,
                padding = 14,
                gap = 8,
                pointerEvents = "auto",
                onClick = function() end,
                children = {
                    UI.Panel {
                        width = "100%",
                        flexDirection = "row",
                        justifyContent = "space-between",
                        alignItems = "center",
                        children = {
                            UI.Label { text = "收费检查", fontSize = 16, fontFamily = "serif", fontWeight = "bold", fontColor = C.gold },
                            Kit.Btn { text = "×", variant = "secondary", width = 30, height = 28, fontSize = 15, paddingHorizontal = 2, onClick = function() if paidMask then paidMask:SetVisible(false) end end },
                        },
                    },
                    makePaidRow("365nm 紫外荧光", "识破注胶与充填荧光脉络", uvBtn),
                    makePaidRow("激光拉曼光谱", "定标树脂与铅玻璃特征峰", specBtn),
                    makePaidRow("权威机构外检", "查明真伪底细（限2件/日）", sendBtn),
                    UI.Label {
                        text = "风险提示：外检若查出处理货将定性贬值",
                        width = "100%",
                        fontSize = 11.5,
                        fontColor = { 248, 122, 102, 255 },
                        whiteSpace = "normal",
                        textAlign = "center",
                    },
                },
            },
        },
    }
    local toolRow = UI.Panel {
        position = "absolute", left = 12, right = 12, bottom = 78,
        flexDirection = "row", gap = 6, pointerEvents = "auto",
        children = { torchBtn, loupeBtn, paidBtn },
    }

    buyBtn = Kit.Btn {
        text = "收下",
        variant = "gold",
        flexGrow = 1.25,
        flexBasis = 0,
        flexShrink = 1,
        height = 44,
        fontSize = 12.5,
        paddingHorizontal = 4,
        onClick = function()
            if not S or not S.seller then return end
            local ok, res, _, inVault = Economy.BuyFromSeller(S.seller.id)
            if not ok then
                Kit.ShowToast(tostring(res), true)
                return
            end
            Audio.Play("coin")
            Kit.RefreshChrome()
            Kit.ShowToast(inVault and ("展柜满，已入库存：" .. (S.piece.name or "")) or ("已收下入柜：" .. (S.piece.name or "")))
            App.Goto("market", {})
        end,
    }
    haggleBtn = Kit.Btn {
        text = "压价",
        variant = "primary",
        flexGrow = 0.9,
        flexBasis = 0,
        flexShrink = 1,
        height = 44,
        fontSize = 12.5,
        paddingHorizontal = 4,
        onClick = function()
            if not S or not S.seller then return end
            local ok, newAsk, reason = Economy.HaggleSeller(S.seller.id)
            if not ok then
                Kit.ShowToast(tostring(newAsk), true)
                return
            end
            Audio.Play("click")
            S.verdict = string.format("%s · 改口 %s元", reason or "让价", Kit.FmtMoney(newAsk or 0))
            refreshButtons()
        end,
    }
    refuseBtn = Kit.Btn {
        text = "请回",
        variant = "secondary",
        flexGrow = 0.75,
        flexBasis = 0,
        flexShrink = 1,
        height = 44,
        fontSize = 12.5,
        paddingHorizontal = 4,
        onClick = function()
            if not S or not S.seller then return end
            local ok, bonus = Economy.RefuseSeller(S.seller.id)
            if ok then
                Audio.Play("drop", 0.65)
                if bonus and bonus > 0 then
                    Kit.ShowToast(string.format("慧眼拒伪！声望 +%d", bonus))
                else
                    Kit.ShowToast("已婉拒来客")
                end
            end
            App.Goto("market", {})
        end,
    }
    backCabBtn = Kit.Btn {
        text = "回展柜",
        variant = "secondary",
        flexGrow = 1,
        flexBasis = 0,
        height = 44,
        fontSize = 13,
        visible = false,
        onClick = function() App.Goto("cabinet", {}) end,
    }
    actionRow = UI.Panel {
        position = "absolute", left = 12, right = 12, bottom = 22,
        flexDirection = "row", gap = 6, pointerEvents = "auto",
        children = { buyBtn, haggleBtn, refuseBtn, backCabBtn },
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S or not S.piece then return end
            local p = S.piece
            if S.tool == "torch" and nvgRadialGradient then
                local tg = nvgRadialGradient(vg, w * 0.5, h * 0.44, 14, 136, nvgRGBA(255, 246, 214, 86), nvgRGBA(255, 246, 214, 0))
                nvgBeginPath(vg)
                nvgCircle(vg, w * 0.5, h * 0.44, 136)
                nvgFillPaint(vg, tg)
                nvgFill(vg)
            end
            local hw = min(336, w - 24)
            local hx = floor((w - hw) * 0.5)
            Draw.NineSlice(vg, "Textures/UI/card_jade_item.png", hx, 52, hw, 48, { dstX = 12, dstY = 12, srcX = 24, srcY = 24 }, 0.94)
            Draw.TextFit(vg, w * 0.5, 68, "验货台 · " .. (p.name or "待检藏品"), hw - 20, 13.5, C.gold, "c", "m", "serif", "bold")
            local sub = S.verdict or "点「手电」「十倍镜」免费初检或选「收费检查」"
            Draw.TextFit(vg, w * 0.5, 88, sub, hw - 20, 11, (p.treat and p.treat.known and p.treat.level == "处理") and C.danger or C.text2, "c", "m", "serif")

            -- 10× 光学放大镜圆环准星（真实 3D 视口中心缩放）
            if S.tool == "loupe" then
                local lx, ly, lr = w * 0.5, h * 0.44, 68
                nvgBeginPath(vg)
                nvgCircle(vg, lx, ly, lr)
                nvgStrokeColor(vg, Theme.Nvg(C.gold, 225))
                nvgStrokeWidth(vg, 2.2)
                nvgStroke(vg)
                nvgBeginPath(vg)
                nvgMoveTo(vg, lx - 10, ly); nvgLineTo(vg, lx + 10, ly)
                nvgMoveTo(vg, lx, ly - 10); nvgLineTo(vg, lx, ly + 10)
                nvgStrokeColor(vg, Theme.Nvg(C.gold, 150))
                nvgStrokeWidth(vg, 1.0)
                nvgStroke(vg)

                for _, m in ipairs(S.markers or {}) do
                    if m.active then
                        local sx, sy = Kit.WorldToCanvas(m.node.worldPosition, w, h)
                        if sx and sy then
                            local d = sqrt((sx - lx) ^ 2 + (sy - ly) ^ 2)
                            if d < lr then
                                nvgBeginPath(vg)
                                nvgCircle(vg, sx, sy, m.found and 13 or 10)
                                nvgStrokeColor(vg, m.found and nvgRGBA(246, 92, 72, 235) or Theme.Nvg(C.gold, 210))
                                nvgStrokeWidth(vg, 1.8)
                                nvgStroke(vg)
                            end
                        end
                    end
                end
            elseif S.tool == "spec" then
                drawSpectrumCard(vg, w, h)
            end
        end,
        onDown = function(x, y)
            if not S or not S.turn then return end
            S.drag = { x = x, y = y }
            S.turn:Start()
        end,
        onMove = function(x, y)
            if not S or not S.drag or not S.turn then return end
            S.turn:Move(x - S.drag.x, y - S.drag.y)
            S.drag = { x = x, y = y }
        end,
        onUp = function()
            if S and S.turn then S.turn:End() end
            if S then S.drag = nil end
        end,
    }

    page = UI.Panel {
        id = "labPage",
        width = "100%", height = "100%",
        visible = false, pointerEvents = "box-none",
        children = { canvas, topbar, toolRow, actionRow, paidMask },
    }
    M.page = page
    return page
end

function M.Enter(data)
    data = data or {}
    Economy.EnsureDaily()
    local seller = data.sellerId and Economy.FindSeller(data.sellerId) or data.seller
    if not seller and not data.fromCabinet and not data.qaPiece then
        local sl = Store.state.sellers or {}
        for _, it in ipairs(sl) do
            if it.state == "active" and it.piece then seller = it; break end
        end
    end
    local piece = data.qaPiece or data.piece or (seller and seller.piece)
    if not piece then
        App.Goto("market", {})
        return
    end

    local isBangle = piece and piece.product == "bangle"
    local root = Gfx.scene:CreateChild("LabStage")
    Bench.Setup(root, { cam = isBangle and { 0, 1.35, -8.8 } or { 0, 1.35, -7.2 }, look = { 0, 0.08, 0 }, fov = 34, floor = "leather", floorY = -1.25 })
    local itemNode = root:CreateChild("LabItem")
    itemNode.position = (piece.kind == "jade" or piece.mount == "pendant") and Vector3(0, 0.22, 0) or Vector3(0, 0.06, 0)
    local handle = Piece.Build(itemNode, piece, { bounces = 5, steps = 20 })
    local turn = Bench.Turn.new(itemNode, { mode = "trackball", yaw = data.qaYaw or 12, pitch = data.qaPitch or -14, auto = 0.0 })

    -- 3D 表面破绽微粒标记点（自建 8 面体几何体，不依赖外部 mdl）
    local markers = {}
    local tr = piece.treat
    if type(tr) == "table" and tr.tells and tr.tells.loupe and type(tr.spots3D) == "table" then
        local mMat = Gfx.MatUnlit({ 0.98, 0.65, 0.24 })
        for _, sp in ipairs(tr.spots3D) do
            local mn = itemNode:CreateChild("TellSpot")
            mn.position = Vector3(sp[1] or 0.25, sp[2] or 0.2, sp[3] or -0.25)
            local mcg = mn:CreateComponent("CustomGeometry")
            local r = 0.055
            local vx = { Vector3(0, r, 0), Vector3(r, 0, 0), Vector3(0, 0, r), Vector3(-r, 0, 0), Vector3(0, 0, -r), Vector3(0, -r, 0) }
            mcg:SetNumGeometries(1)
            mcg:BeginGeometry(0, TRIANGLE_LIST)
            for k = 1, 4 do
                local kn = (k % 4) + 1
                mcg:DefineVertex(vx[1]); mcg:DefineVertex(vx[k + 1]); mcg:DefineVertex(vx[kn + 1])
                mcg:DefineVertex(vx[6]); mcg:DefineVertex(vx[kn + 1]); mcg:DefineVertex(vx[k + 1])
            end
            mcg:Commit()
            mcg:SetMaterial(mMat)
            mn:SetEnabled(false)
            markers[#markers + 1] = { node = mn, active = true, hold = 0, found = false }
        end
    end

    local laserHit = Vector3(0, 0.14, 0)
    if handle.gem and handle.gem.node then
        laserHit = handle.gem.node.worldPosition
    elseif handle.jp and handle.jp.node then
        laserHit = handle.jp.node.worldPosition
    end
    local laserNode = makeLaserBeam(root, laserHit)
    local sparks = Fx.Puffs.new(root, { max = 28, size = 0.08, color = { 0.35, 0.92, 1.0 }, additive = true, opacity = 0.95, drag = 1.4 })

    S = {
        root = root,
        itemNode = itemNode,
        handle = handle,
        turn = turn,
        piece = piece,
        seller = seller,
        fromCabinet = data.fromCabinet == true or (seller == nil),
        returnTab = data.returnTab,
        returnFromWorkshop = data.returnFromWorkshop == true,
        tool = data.qaTool or "idle",
        t = 0,
        specProg = data.qaSpecDone and 1.0 or 0.0,
        specDone = data.qaSpecDone == true,
        qaKeepLaser = data.qaSpecDone == true,
        loupeSweepT = 0,
        loupeAutoDone = false,
        curLook = Vector3(0, 0.08, 0),
        lookTarget = Vector3(0, 0.08, 0),
        laserNode = laserNode,
        laserHit = laserHit,
        sparks = sparks,
        markers = markers,
        verdict = "点「手电」「十倍镜」免费初检或选「收费检查」",
    }

    if S.tool == "uv" then
        markFound("uv", tr and TREAT_MSG[tr.kind] and TREAT_MSG[tr.kind].uv)
    elseif S.tool == "spec" and S.specDone then
        markFound("spec", tr and TREAT_MSG[tr.kind] and TREAT_MSG[tr.kind].final)
    end
    applyEnvironment()
    refreshButtons()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.t = S.t + dt
    if S.turn then S.turn:Update(dt) end

    -- 平滑推进 3D 镜头焦距与放大镜倍率
    if Gfx.cameraNode and Gfx.camera then
        local k = 1 - exp(-dt * 6.5)
        if S.lookTarget and S.curLook then
            S.curLook = S.curLook:Lerp(S.lookTarget, k)
        end
        if S.camTargetPos then
            Gfx.cameraNode.position = Gfx.cameraNode.position:Lerp(S.camTargetPos, k)
            Gfx.cameraNode:LookAt(S.curLook or Vector3(0, 0.05, 0))
        end
        if S.fovTarget then
            Gfx.camera.fov = Gfx.camera.fov + (S.fovTarget - Gfx.camera.fov) * k
        end
    end

    -- Shader 光学鉴伪参数实时同步
    local tm = treatModeForShader(S.piece)
    local uvOn = (S.tool == "uv") and 1.0 or 0.0
    local loupeOn = (S.tool == "loupe") and 1.0 or 0.0
    local pulse = 0.5 + 0.5 * sin(S.t * 5.2)
    if S.handle then
        if S.handle.SetLab then S.handle:SetLab(uvOn, pulse, tm, loupeOn) end
        S.handle:Update()
    end

    -- 十倍镜准星锁点检测
    if S.tool == "loupe" and S.piece then
        local w, h = App.w or 390, App.h or 844
        local lx, ly = w * 0.5, h * 0.44
        local anyHit = false
        for _, m in ipairs(S.markers or {}) do
            if m.active and not m.found then
                local sx, sy = Kit.WorldToCanvas(m.node.worldPosition, w, h)
                if sx and sy and sqrt((sx - lx) ^ 2 + (sy - ly) ^ 2) <= 28 then
                    anyHit = true
                    m.hold = m.hold + dt
                    if m.hold >= 0.25 then
                        m.found = true
                        markFound("loupe", S.piece.treat and TREAT_MSG[S.piece.treat.kind] and TREAT_MSG[S.piece.treat.kind].loupe)
                    end
                end
            end
        end
        if not anyHit and #(S.markers or {}) == 0 then
            S.loupeSweepT = S.loupeSweepT + dt
            if S.loupeSweepT >= 2.2 and not S.loupeAutoDone then
                S.loupeAutoDone = true
                markFound("loupe")
            end
        end
    elseif S.tool == "spec" and not S.specDone then
        S.specProg = min(1.0, (S.specProg or 0) + dt * 0.72)
        if S.sparks and math.random() < 0.45 then
            S.sparks:Emit(S.laserHit or Vector3(0, 0.14, 0), 2, { speed = 0.9, up = 0.3, life = 0.25 })
        end
        if S.specProg >= 1.0 then
            S.specDone = true
            if S.laserNode then S.laserNode:SetEnabled(false) end
            local tr = S.piece and S.piece.treat
            markFound("spec", tr and TREAT_MSG[tr.kind] and TREAT_MSG[tr.kind].final)
        end
    end
    if S.sparks then S.sparks:Update(dt) end
end

function M.Exit()
    if paidMask then paidMask:SetVisible(false) end
    if Gfx.keyLight then Gfx.keyLight.color = Color(1.0, 1.0, 1.0); Gfx.keyLight.brightness = 1.65 end
    if Gfx.rimLight then Gfx.rimLight.brightness = 0.90 end
    if S then
        if S.handle then S.handle:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M._GetQa()
    return {
        S = S,
        torchBtn = torchBtn,
        loupeBtn = loupeBtn,
        paidBtn = paidBtn,
        paidMask = paidMask,
        uvBtn = uvBtn,
        specBtn = specBtn,
        sendBtn = sendBtn,
        buyBtn = buyBtn,
        haggleBtn = haggleBtn,
        refuseBtn = refuseBtn,
        selectTool = selectTool,
    }
end

return M
