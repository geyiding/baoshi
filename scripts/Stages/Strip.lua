-- 剥离围岩（开石）：体素包壳包裹真实宝石晶体，锤凿(3D小石锤)/精修(3D细钢錾)/透光(3)
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Config = require("Config")
local Audio = require("Core/Audio")
local Gfx = require("Core/Gfx")
local Fx = require("Core/Fx")
local Field = require("Rock/Field")
local RockMat = require("Rock/RockMat")
local Rough = require("Gem/Rough")
local Gem = require("Gem/Gem")
local GemMat = require("Gem/GemMat")
local Poly = require("Gem/Poly")
local Species = require("Data/Species")
local Judge = require("Core/Judge")
local Pack = require("Core/Pack")
local Bench = require("Stages/Bench")
local StripTool3D = require("Stages/StripTool3D")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local min, max, floor, sin, sqrt = math.min, math.max, math.floor, math.sin, math.sqrt

---@type table|nil
local S = nil
---@type table|nil
local page, takeBtn, nextBtn, topbar
---@type table<string, table>
local toolBtns = {}

local HAMMER_SPEC = { radius = 0.33, shake = 0.10, riskMul = 0.92, debris = 8 }

local function stripFragility(sp)
    local h = (sp and tonumber(sp.hardness)) or 7.0
    local hNorm = max(0, min(1, (h - 3.0) / 7.0))
    local tough = max(0.05, min(1.0, (sp and tonumber(sp.tough)) or 0.5))
    -- 综合耐受度：莫氏硬度占 55% + 韧性占 45%
    local resist = hNorm * 0.55 + tough * 0.45
    local fragility = max(0.10, 1.12 - resist)
    -- 硬度越低，崩角切深越大、允许崩损的下限体积越低（最低仍保留 >=24% 保证凸多面体合法）
    local chipDepthScale = 0.55 + (1.0 - hNorm) * 0.95
    local minVolFrac = 0.22 + hNorm * 0.34
    -- 硬度越高，围岩敲击的安全缓冲余量越宽
    local safeMargin = 0.01 + hNorm * 0.035
    -- 直击裸露晶体的损伤风险（硬度主导，钢锤莫氏约 6.0~6.5）
    local directBase = max(0.08, min(1.35, 1.15 - hNorm * 0.82 - tough * 0.28))
    return {
        hardness = h,
        hNorm = hNorm,
        tough = tough,
        resist = resist,
        fragility = fragility,
        chipDepthScale = chipDepthScale,
        minVolFrac = minVolFrac,
        safeMargin = safeMargin,
        directBase = directBase,
    }
end

local function countSolidVoxels(field)
    if not field or not field.d then return 999 end
    local d = field.d
    local cnt = 0
    for i = 1, #d do
        if d[i] > 0 then
            cnt = cnt + 1
            if cnt > 16 then return cnt end
        end
    end
    return cnt
end

local function calcExposure()
    local samples = S.info and S.info.samples or {}
    if #samples == 0 or countSolidVoxels(S.field) <= 16 then
        S.exp = 1.0
    else
        local open = 0
        for _, sm in ipairs(samples) do
            local qx = sm.p.x + sm.n.x * 0.11
            local qy = sm.p.y + sm.n.y * 0.11
            local qz = sm.p.z + sm.n.z * 0.11
            if S.field:Sample(qx, qy, qz) <= 0 then open = open + 1 end
        end
        S.exp = open / #samples
    end
    if S.exp >= 0.40 and (S.rough.phenom == "star" or S.rough.phenom == "catseye") and not S.opticalHinted then
        S.opticalHinted = true
        S.hintSub = "见定向丝绢 · 宜选素面"
    end
    if S.exp >= 0.80 and not S.ready then
        S.ready = true
        takeBtn:SetDisabled(false)
        S.hintMain = "晶体露出过半，可取出"
        Audio.Play("sparkle")
    end
end

local function updateToolButtons()
    if not S then return end
    for k, btn in pairs(toolBtns) do
        local active = (S.tool == k)
        if k == "light" then
            btn:SetActive(active, "gold", S.lightUses <= 0)
        elseif k == "burr" then
            btn:SetActive(active, "jade", false)
        else
            btn:SetActive(active, "gold", false)
        end
    end
    toolBtns.light:SetText(string.format("透光(%d)", floor(S.lightUses or 0)))
    toolBtns.light:SetDisabled(S.lightUses <= 0)
end

local function setLight(on)
    if on == S.lightOn then return end
    S.lightOn = on
    S.field:SetMaterial(on and S.rockMat.ghost or S.rockMat.opaque)
    local t = Species.SPECIES[S.rough.species].tint
    if on then
        S.gem:SetGlow(t[1] * 0.55, t[2] * 0.55, t[3] * 0.55)
        S.lightUses = max(0, S.lightUses - 1)
        updateToolButtons()
        Audio.Play("lantern_on", 0.75)
    else
        S.gem:SetGlow(0, 0, 0)
    end
end

local function hitRockOrGem(x, y, w, h)
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray then return nil end
    local hr = S.field:Raycast(ray, 25)
    local hg = S.gem:Raycast(ray, 25)
    if hg and (not hr or hg.dist < hr.dist) then
        return { gem = true, hit = hg }
    end
    if hr then
        return { rock = true, hit = hr }
    end
    return nil
end

local function protectFn(x, y, z)
    return Poly.InsideDepth(S.planes, V(x, y, z)) > -0.035
end

local function tryInflictCrack(lp, worldPos, risk, severeThresh, toastMsg)
    if Config.HasAbility(Store.state, "stripping") and not S.warnUsed and not S.crackWarn then
        S.warnUsed = true
        S.crackWarn = { timer = 0.5, pos = worldPos }
        S.gem:SetGlow(1.0, 0.28, 0.14)
        Audio.Play("tink")
        Kit.ShowToast("精修预警！切精修细剥更稳", true)
        return "warn"
    end
    S.crackWarn = nil
    S.gem:SetGlow(0, 0, 0)
    local dv = V(lp.x - S.info.c.x, lp.y - S.info.c.y, lp.z - S.info.c.z)
    local rv = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5)
    local nx = dv.y * rv.z - dv.z * rv.y
    local ny = dv.z * rv.x - dv.x * rv.z
    local nz = dv.x * rv.y - dv.y * rv.x
    local l = max(1e-6, sqrt(nx * nx + ny * ny + nz * nz))
    local nrm = V(nx / l, ny / l, nz / l)
    local at = V(S.info.c.x * 0.45 + lp.x * 0.55, S.info.c.y * 0.45 + lp.y * 0.55, S.info.c.z * 0.45 + lp.z * 0.55)
    local rr = 0.16 + min(1.2, risk) * 0.28
    S.gem:AddCrack(nrm, at, rr)
    S.sess.crackInside = true
    S.sess.crackSevere = risk > (severeThresh or 0.58)
    S.sess.crack = { n = { nrm.x, nrm.y, nrm.z }, c = { at.x, at.y, at.z }, r = rr }
    Audio.Play("crack")
    S.shake = 0.26
    Kit.ShowToast(toastMsg or "震出石纹了", true)
    return "crack"
end

local function tryInflictChip(lp, worldPos, worldNormal, depth, f, toastMsg)
    if #S.info.vs == 0 or #S.planes >= (GemMat.MAX_PLANES - 8) then return false end
    local ux, uy, uz = lp.x - S.info.c.x, lp.y - S.info.c.y, lp.z - S.info.c.z
    local ul = max(1e-6, sqrt(ux * ux + uy * uy + uz * uz))
    local u = V(ux / ul, uy / ul, uz / ul)
    local sup = -1e9
    for _, v in ipairs(S.info.vs) do
        local d = u.x * v.x + u.y * v.y + u.z * v.z
        if d > sup then sup = d end
    end
    local cutDepth = min(0.18 * f.chipDepthScale, (depth * 0.42 + 0.024) * f.chipDepthScale)
    local cutD = sup - cutDepth
    local before = S.info.vol
    local minVol = (S.origVol or before) * f.minVolFrac
    local candPlanes = {}
    for _, p in ipairs(S.planes) do candPlanes[#candPlanes + 1] = p end
    candPlanes[#candPlanes + 1] = { n = u, d = cutD, tier = "chip", polish = 0.2 }
    local candPoly = Poly.BuildPolytope(candPlanes)
    local candVol = Poly.VolumeOf(candPoly)
    if #candPoly.faces >= 6 and candVol >= minVol then
        S.planes = candPlanes
        S.gem:SetPlanes(S.planes)
        S.info = Rough.CrystalInfo(S.planes)
        S.sess.chipLoss = (S.sess.chipLoss or 0) + (1 - S.info.vol / max(1e-6, before))
        Audio.Play("tink")
        S.sparks:Emit(worldPos, 12, { speed = 2.6, up = 0.4, life = 0.45, dir = worldNormal })
        Kit.ShowToast(toastMsg or "崩掉一角", true)
        return true
    end
    Audio.Play("tink")
    return false
end

local function applyHammerImpact(lp, worldPos, worldNormal)
    if not S or not S.field or S.taking then return end
    local pwr = HAMMER_SPEC
    S.field:Carve(lp.x, lp.y, lp.z, pwr.radius, 1.0, (S.n % 97), protectFn)
    S.n = S.n + 1
    S.field:RebuildDirty(16)
    Audio.Play("chisel", 0.96)
    S.shake = pwr.shake
    S.debris:Burst(worldPos + worldNormal * 0.05, pwr.debris, { speed = 1.9, up = 1.7, dir = worldNormal, scale = 0.7 })
    S.dust:Emit(worldPos, pwr.debris, { speed = 0.6, up = 0.2, life = 1.4, dir = worldNormal })

    local sp = Species.SPECIES[S.rough.species]
    local f = stripFragility(sp)
    local depth = Poly.InsideDepth(S.planes, lp) + pwr.radius * 0.72
    if depth > f.safeMargin then
        local chipScale = Config.StripChipScale(Store.state)
        local risk = max(0, min(1.5, (depth - f.safeMargin + 0.02) / 0.28)) * f.fragility * chipScale * pwr.riskMul
        local roll = math.random()
        if not S.sess.crackInside and roll < risk * 0.5 then
            if tryInflictCrack(lp, worldPos, risk, 0.58, "震出石纹了") == "warn" then
                calcExposure()
                return
            end
        elseif roll < risk * 0.9 then
            if not tryInflictChip(lp, worldPos, worldNormal, depth, f, "崩掉一角") then
                Kit.ShowToast("险些崩角，换精修稳妥", true)
            end
        end
    end
    calcExposure()
end

local function applyGemDirectImpact(lp, worldPos, worldNormal)
    if not S or not S.gem or S.taking then return end
    local sp = Species.SPECIES[S.rough.species]
    local f = stripFragility(sp)
    local chipScale = Config.StripChipScale(Store.state)
    local directRisk = f.directBase * chipScale
    S.shake = 0.08
    S.sparks:Emit(worldPos, 10, { speed = 2.8, up = 0.5, life = 0.4, dir = worldNormal })

    local roll = math.random()
    if roll >= directRisk then
        Audio.Play("tink", 1.0)
        if f.hardness >= 8.5 then
            Kit.ShowToast(string.format("叮！莫氏%.1f够硬，锤头弹开了", f.hardness), false)
        else
            Kit.ShowToast("险些敲伤晶体，换精修稳妥", true)
        end
    else
        if f.hardness <= 5.5 then
            if not S.sess.crackInside then
                local crRes = tryInflictCrack(lp, worldPos, max(0.82, directRisk), 0.58, "晶体太软，一锤砸裂了！")
                if crRes ~= "warn" then
                    tryInflictChip(lp, worldPos, worldNormal, 0.24, f, "晶体太软，砸裂并崩掉一大块！")
                end
            else
                S.sess.crackSevere = true
                if not tryInflictChip(lp, worldPos, worldNormal, 0.26, f, "晶体太软，又崩掉一块！") then
                    Kit.ShowToast("晶体受重砸，内裂进一步加剧！", true)
                end
            end
        else
            if not S.sess.crackInside and roll < directRisk * 0.55 then
                tryInflictCrack(lp, worldPos, max(0.35, directRisk), 0.62, "直击晶面！砸出内裂")
            else
                local chipped = tryInflictChip(lp, worldPos, worldNormal, 0.22, f, "直击晶面！崩掉一角")
                if not chipped then
                    if S.sess.crackInside and f.hardness <= 6.5 and directRisk > 0.60 then
                        S.sess.crackSevere = true
                        Kit.ShowToast("反复重砸，内裂加重了！", true)
                    else
                        Kit.ShowToast("小心，别再直砸晶体", true)
                    end
                end
            end
        end
    end
    calcExposure()
end

---@param hg table
local function hammerGemDirect(hg)
    local lp = hg.localPos
    local wp = hg.worldPos
    local ln = hg.localNormal
    local wn = Vector3(0, 0, -1)
    if ln and S and S.gem and S.gem.node then
        wn = (S.gem.node.worldRotation * Vector3(ln.x, ln.y, ln.z)):Normalized()
    end
    if S and S.tool3d then
        S.tool3d:SwingAt(wp, wn, function()
            applyGemDirectImpact(lp, wp, wn)
        end)
    else
        applyGemDirectImpact(lp, wp, wn)
    end
end

---@param hr table
local function hammerAt(hr)
    local lp = hr.localPos - hr.localNormal * 0.10
    local wp, wn = hr.worldPos, hr.worldNormal
    if S and S.tool3d then
        S.tool3d:SwingAt(wp, wn, function()
            applyHammerImpact(lp, wp, wn)
        end)
    else
        applyHammerImpact(lp, wp, wn)
    end
end

---@param hr table
local function burrAt(hr)
    ---@type any
    local lp = hr.localPos - hr.localNormal * 0.05
    S.field:Carve(lp.x, lp.y, lp.z, 0.21, 0.56, (S.n % 97), protectFn)
    S.n = S.n + 1
    S.dust:Emit(hr.worldPos, 3, { speed = 0.8, up = 0.2, life = 1.0, dir = hr.worldNormal })
    if S and S.tool3d then
        S.tool3d:EngageChisel(hr.worldPos, hr.worldNormal)
    end
end

local function takeOut()
    if S.taking then return end
    if S.tool3d then S.tool3d:FlushPendingImpact(); S.tool3d:Reset() end
    S.taking = true
    takeBtn:SetDisabled(true)
    Audio.Play("crumble")
    S.field:CarveAllOutside(protectFn)
    S.field:RebuildDirty(999)
    S.field.node:SetEnabled(false)
    S.debris:Burst(Vector3(0, 0.2, 0), 18, { speed = 2.4, up = 2.2, scale = 1.0 })
    S.dust:Emit(Vector3(0, 0.2, 0), 18, { speed = 1.0, up = 0.3, life = 1.8 })
    S.gem:SetPolishAll(0.22)
    S.gem.gm.cloud = 0.22
    GemMat.SyncParams(S.gem.gm)

    local sp = Species.SPECIES[S.rough.species]
    local xtal = {}
    for _, p in ipairs(S.planes) do
        xtal[#xtal + 1] = { n = { p.n.x, p.n.y, p.n.z }, d = p.d, tier = p.tier }
    end
    S.sess.xtal = xtal
    S.sess.xtalVol = S.info.vol
    local mm = Config.ROUGH_MM
    local ct = S.info.vol * (mm ^ 3) * 1e-3 * sp.density / 0.2 * (tonumber(S.rough and S.rough.caratMul) or 1.0)
    S.sess.roughCt = ct

    Audio.Play("reveal")
    S.revealed = true
    Store.RecordMineralCodex("gem:" .. tostring(S.rough.species or "amethyst"), (S.rough and tonumber(S.rough.ask)) or 0)
    S.hintMain = string.format("%s · 原晶 %.2fct", sp.name, ct)
    S.hintSub = sp.note
    takeBtn:SetVisible(false)
    nextBtn:SetVisible(true)
end

function M.Build()
    topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function()
            if S and S.rough and not S.returned then
                S.returned = true
                if S.revealed and S.sess then
                    S.rough.preStripped = true
                    S.rough.xtal = S.sess.xtal
                    S.rough.xtalVol = S.sess.xtalVol
                    S.rough.roughCt = S.sess.roughCt
                end
                Store.ReturnWarehouseRough(S.rough)
                Kit.ShowToast(S.revealed and "原晶已退回原石仓库" or "原石已退回原石仓库")
            end
            App.Goto("workshop", {})
        end,
    }

    toolBtns = {
        hammer = Kit.Btn {
            text = "锤凿",
            variant = "gold",
            flexGrow = 1,
            flexBasis = 0,
            height = 44,
            onClick = function()
                if not S then return end
                S.tool = "hammer"
                Audio.Play("click", 0.65)
                updateToolButtons()
                S.hintMain = "点石头锤凿 · 拖动转石头"
            end,
        },
        burr = Kit.Btn {
            text = "精修",
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 44,
            onClick = function()
                if not S then return end
                S.tool = "burr"
                Audio.Play("click", 0.65)
                updateToolButtons()
                S.hintMain = "按住滑动精修 · 零崩裂风险"
            end,
        },
        light = Kit.Btn {
            text = "透光(3)",
            variant = "secondary",
            flexGrow = 1,
            flexBasis = 0,
            height = 44,
            onClick = function()
                if not S or S.lightUses <= 0 then return end
                S.tool = "light"
                Audio.Play("click", 0.65)
                updateToolButtons()
                S.hintMain = "按住石头透视内部晶核"
            end,
        },
    }

    takeBtn = Kit.Btn {
        text = "取出晶体",
        variant = "primary",
        flexGrow = 1,
        disabled = true,
        onClick = takeOut,
    }

    nextBtn = Kit.Btn {
        text = "设计切工",
        variant = "primary",
        flexGrow = 1,
        visible = false,
        onClick = function()
            App.Goto("plan", {})
        end,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 5, 1)
            Draw.Text(vg, w * 0.5, 82, "开石剥皮 · 晶体露出", 13, C.text2, "c", "m", "serif", "bold", 1)

            local bw = 200
            local bx = (w - bw) * 0.5
            local frac = max(0, min(1, S.exp))
            Draw.RoundRect(vg, bx, 96, bw, 9, 4.5, nvgRGBA(18, 14, 12, 220), nvgRGBA(201, 166, 107, 90), 1)
            if frac > 0.01 then
                Draw.RoundRect(vg, bx + 1, 97, max(6, (bw - 2) * frac), 7, 3.5, Theme.Nvg(frac >= 0.80 and C.jade or C.gold, 230))
            end
            Draw.Text(vg, w * 0.5, 114, string.format("%d%%", floor(frac * 100)), 11, C.text2, "c", "m", "sans", "bold")

            local sp = S.rough and Species.SPECIES[S.rough.species]
            if sp then
                local f = stripFragility(sp)
                local tgTxt = f.resist <= 0.47 and "极脆"
                    or (f.resist <= 0.57 and "偏脆"
                    or (f.resist <= 0.76 and "韧硬" or "极硬"))
                local tgCol = f.resist <= 0.47 and C.danger
                    or (f.resist <= 0.57 and C.warn or C.jade)
                Draw.RoundRect(vg, w * 0.5 - 88, 124, 176, 20, 6, nvgRGBA(18, 14, 12, 210), Theme.Nvg(tgCol, 140), 0.9)
                Draw.TextFit(vg, w * 0.5, 134, string.format("%s · 硬度%.1f · %s", sp.name, f.hardness, tgTxt), 164, 10.5, tgCol, "c", "m", "serif", "bold")
            end

            Draw.Hint(vg, w * 0.5, h - 168, S.hintMain, S.hintSub, false, 1.0)
            if S.crackWarn and S.crackWarn.pos and S.crackWarn.timer > 0 then
                local sx, sy = Kit.WorldToCanvas(S.crackWarn.pos, w, h)
                if sx and sy then
                    local pulse = 18 + sin(S.t * 28) * 5
                    nvgBeginPath(vg)
                    nvgCircle(vg, sx, sy, pulse)
                    nvgStrokeColor(vg, nvgRGBA(255, 92, 64, 235))
                    nvgStrokeWidth(vg, 2.4)
                    nvgStroke(vg)
                end
            end
        end,
        onDown = function(x, y, w, h)
            if not S then return end
            S.downP = { x = x, y = y }
            S.lastP = { x = x, y = y }
            S.moved = 0
            local hit = hitRockOrGem(x, y, w, h)
            if S.taking then
                S.mode = "turn"
                S.turn:Start()
            elseif S.tool == "light" and S.lightUses > 0 and hit then
                S.mode = "light"
                setLight(true)
            elseif S.tool == "burr" and hit and hit.rock then
                S.mode = "burr"
                Audio.Loop("grind", 0.40)
            else
                S.mode = hit and "tap" or "turn"
                if S.mode == "turn" then S.turn:Start() end
            end
        end,
        onMove = function(x, y, w, h)
            if not S or not S.downP then return end
            local dx, dy = x - S.lastP.x, y - S.lastP.y
            S.moved = S.moved + sqrt(dx * dx + dy * dy)
            S.lastP = { x = x, y = y }
            if S.mode == "tap" and S.moved > 10 then
                S.mode = "turn"
                S.turn:Start()
            end
            if S.mode == "turn" then
                S.turn:Move(dx, dy)
            elseif S.mode == "burr" then
                local hit = hitRockOrGem(x, y, w, h)
                if hit and hit.rock then burrAt(hit.hit) end
            end
        end,
        onUp = function(x, y, w, h)
            if not S or not S.downP then return end
            if S.mode == "tap" then
                local hit = hitRockOrGem(x, y, w, h)
                if S.tool == "hammer" then
                    if hit and hit.rock then hammerAt(hit.hit)
                    elseif hit and hit.gem then hammerGemDirect(hit.hit) end
                elseif S.tool == "burr" and hit and hit.gem then
                    Kit.ShowToast("精修针贴面细剥，不会伤到晶体", false)
                end
            elseif S.mode == "turn" then
                S.turn:End()
            elseif S.mode == "burr" then
                Audio.Loop("grind", 0)
                if S.tool3d then S.tool3d:ReleaseChisel() end
                S.field:RebuildDirty(64)
                calcExposure()
            elseif S.mode == "light" then
                setLight(false)
                if S.lightUses <= 0 then
                    S.tool = "hammer"
                    updateToolButtons()
                end
            end
            S.downP = nil
            S.mode = nil
        end,
    }

    local zoomBtns = UI.Panel {
        position = "absolute",
        right = 14,
        top = 152,
        gap = 6,
        pointerEvents = "box-none",
        children = {
            Kit.Btn {
                text = "放大",
                variant = "secondary",
                width = 48,
                height = 34,
                paddingHorizontal = 4,
                fontSize = 11.5,
                onClick = function()
                    if not S then return end
                    S.targetZoom = max(0.55, (S.targetZoom or 0.92) - 0.16)
                end,
            },
            Kit.Btn {
                text = "缩小",
                variant = "secondary",
                width = 48,
                height = 34,
                paddingHorizontal = 4,
                fontSize = 11.5,
                onClick = function()
                    if not S then return end
                    S.targetZoom = min(1.25, (S.targetZoom or 0.92) + 0.16)
                end,
            },
            Kit.Btn {
                text = "复位",
                variant = "secondary",
                width = 48,
                height = 34,
                paddingHorizontal = 4,
                fontSize = 11.5,
                onClick = function()
                    if not S then return end
                    S.targetZoom = 0.92
                end,
            },
        },
    }

    page = UI.Panel {
        id = "stripPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            zoomBtns,
            UI.Panel {
                position = "absolute",
                left = 18,
                right = 18,
                bottom = 78,
                flexDirection = "row",
                gap = 8,
                pointerEvents = "box-none",
                children = { toolBtns.hammer, toolBtns.burr, toolBtns.light },
            },
            UI.Panel {
                position = "absolute",
                left = 20,
                right = 20,
                bottom = 24,
                flexDirection = "row",
                children = { takeBtn, nextBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    local rough = data and data.rough
    if not rough then
        rough = Rough.MakeRough(((os.time() % 80000) + 17), { force = data and data.species or nil })
    end
    App.session = { rough = rough, crackInside = false, crackSevere = false, chipLoss = 0 }

    local root = Gfx.scene:CreateChild("StripStage")
    Bench.Setup(root, { cam = { 0, 1.4 * 0.92, -7.8 * 0.92 }, look = { 0, 0.12, 0 }, fov = 40, floorY = -1.55, shadowR = 1.65 })

    local planes = Rough.BuildCrystalPlanes(rough)
    local info = Rough.CrystalInfo(planes)
    local rockMat = RockMat.Create({ scale = 6.5, bump = 0.28, rough = 0.86, sparkle = 0.45 })
    local initSub = string.format("%s · 可先透光查看 · 近核切精修", Pack.DisplayLabel(rough))

    S = {
        root = root,
        rough = rough,
        sess = App.session,
        planes = planes,
        info = info,
        origVol = info.vol,
        rockMat = rockMat,
        n = 1,
        tool = "hammer",
        lightUses = 3,
        lightOn = false,
        exp = 0,
        shake = 0,
        zoom = 0.92,
        targetZoom = 0.92,
        t = 0,
        ready = false,
        taking = false,
        warnUsed = false,
        crackWarn = nil,
        hintMain = "点石头锤凿 · 拖动转石头",
        hintSub = initSub,
    }

    local spin = root:CreateChild("SpinHolder")
    spin.position = Vector3(0, 0.15, 0)
    S.spin = spin
    S.turn = Bench.Turn.new(spin, { mode = "trackball", yaw = 28, pitch = -14, auto = 0 })

    -- 体素包裹外壳（28×28×28，按矿石占格比例塑形）
    Pack.InitRoughShape(rough)
    local sh = Pack.Shape3D(rough.shapeId)
    local N, cell = 28, 0.112
    local half = (N - 1) * cell * 0.5
    local f = Field.new(N, N, N, cell, -half, -half, -half)
    local maxAx = max(sh.ax, sh.ay, sh.az)
    local baseR = min(1.06 + ((rough.lump or 1.0) - 1.0) * 0.42, (half - 0.14) / maxAx)
    local ax, ay, az = sh.ax * baseR, sh.ay * baseR, sh.az * baseR
    local seedMod = rough.seed % 113
    f:Fill(function(x, y, z)
        local ex, ey, ez = x / ax, y / ay, z / az
        local ell = sqrt(ex * ex + ey * ey + ez * ez)
        local L = max(1e-6, sqrt(x * x + y * y + z * z))
        local dx, dy, dz = x / L, y / L, z / L
        local n1 = Field.Fbm(dx * 1.6, dy * 1.6, dz * 1.6, 3, seedMod)
        local n2 = Field.Fbm(dx * 5, dy * 5, dz * 5, 2, seedMod + 3)
        local dShell = 1.0 - ell + 0.15 * n1 + 0.04 * n2
        if sh.notch then
            dShell = dShell - Pack.CornerNotch(ex, ey) * 1.50
        end
        if y < -ay * 0.68 then
            dShell = min(dShell, (y + ay * 0.68) * 1.8)
        end
        local dc = -Poly.InsideDepth(planes, V(x, y, z))
        if dc >= 0.035 and dc < 0.16 then
            dShell = max(dShell, (0.16 - dc) * 1.5)
        end
        local d = dShell * 3.8
        if dc < 0.035 then d = min(d, (dc - 0.035) * 8.0) end
        local m = (dShell < 0.11) and 0 or 1
        if dc < 0.15 and m == 1 then m = 2 end
        return d, m, 0.12
    end)

    local rc = Rough.RIND[rough.matrix] or { 0.45, 0.40, 0.36 }
    local mc = Rough.MATRIX[rough.matrix] or { 0.60, 0.54, 0.48 }
    local tc = Species.SPECIES[rough.species].rough or { 0.5, 0.5, 0.5 }
    local s71 = rough.seed % 71
    f:Attach(spin, rockMat.opaque, function(x, y, z, mid)
        local nv = 0.82 + 0.30 * Field.VNoise(x * 7, y * 7, z * 7, s71)
        local c = mid == 0 and rc or mc
        if mid == 2 then
            c = { mc[1] * 0.5 + tc[1] * 0.5, mc[2] * 0.5 + tc[2] * 0.5, mc[3] * 0.5 + tc[3] * 0.5 }
        end
        local k = mid == 0 and (nv * 0.72) or nv
        return c[1] * k, c[2] * k, c[3] * k
    end, function() return 0.12 end, 0.55)
    S.field = f

    local gem = Gem.new(spin, {
        species = rough.species,
        sat = rough.sat,
        clarity = rough.clarity,
        cloud = 0.22,
        seed = rough.seed,
        planes = planes,
        phenom = rough.phenom or rough.rare,
        isRough = true,
        tint = Judge.EffectiveTint(rough.species, rough.phenom or rough.rare),
    })
    gem:SetClarity(rough.clarity, rough.seed, info.ext)
    if rough.rare == "galaxy" then gem:SetGalaxy(rough.seed, info.ext) end
    S.gem = gem

    S.debris = Fx.Debris.new(root, { max = 48, size = 0.048, floorY = -1.53 })
    S.dust = Fx.Puffs.new(root, { max = 96, size = 0.42, color = { 0.68, 0.60, 0.52 }, opacity = 0.32, drag = 1.6 })
    S.sparks = Fx.Puffs.new(root, { max = 40, size = 0.12, color = { 1.0, 0.80, 0.55 }, additive = true, opacity = 0.95, drag = 2.4, gravity = 3.0 })
    S.tool3d = StripTool3D.Create(root)

    takeBtn:SetDisabled(true)
    takeBtn:SetVisible(true)
    nextBtn:SetVisible(false)
    updateToolButtons()
    calcExposure()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.t = S.t + dt
    if Gfx.cameraNode and S.targetZoom then
        local z = S.zoom + (S.targetZoom - S.zoom) * min(1, dt * 8.0)
        S.zoom = z
        Gfx.cameraNode.position = Vector3(0, 1.4 * z, -7.8 * z)
        Gfx.cameraNode:LookAt(Vector3(0, 0.12, 0))
    end
    S.turn:Update(dt)
    if S.field then
        local rebuilt = S.field:RebuildDirty(3)
        if rebuilt > 0 then calcExposure() end
    end
    if S.shake > 0 then
        S.shake = max(0, S.shake - dt)
        S.spin.position = Vector3(sin(S.t * 80) * S.shake * 0.12, 0.15, 0)
    else
        S.spin.position = Vector3(0, 0.15, 0)
    end
    if S.crackWarn then
        S.crackWarn.timer = S.crackWarn.timer - dt
        if S.crackWarn.timer <= 0 then
            S.crackWarn = nil
            if not S.lightOn then S.gem:SetGlow(0, 0, 0) end
        elseif not S.lightOn then
            local p = 0.5 + 0.5 * sin(S.t * 32)
            S.gem:SetGlow(0.7 + 0.3 * p, 0.18 + 0.14 * p, 0.10)
        end
    end
    S.gem:Update()
    if S.tool3d then S.tool3d:Update(dt) end
    S.debris:Update(dt)
    S.dust:Update(dt)
    S.sparks:Update(dt)
end

function M.Exit()
    Audio.Loop("grind", 0)
    if S then
        if S.tool3d then S.tool3d:Destroy(); S.tool3d = nil end
        if S.gem then S.gem:Destroy() end
        if S.field then S.field:Destroy() end
        if S.debris then S.debris:Destroy() end
        if S.dust then S.dust:Destroy() end
        if S.sparks then S.sparks:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

function M.GetState()
    return S
end

function M._GetQa()
    return {
        S = S,
        topbar = topbar,
        toolBtns = toolBtns,
        takeBtn = takeBtn,
        nextBtn = nextBtn,
        stripFragility = stripFragility,
        hammerGemDirect = hammerGemDirect,
        applyGemDirectImpact = applyGemDirectImpact,
        applyHammerImpact = applyHammerImpact,
        takeOut = takeOut,
    }
end

return M
