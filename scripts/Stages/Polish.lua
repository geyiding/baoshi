-- 抛光净面：擦去磨砂刻面、逐面浮出宝石火彩
local UI = require("urhox-libs/UI")
local Theme = require("Gui/Theme")
local Draw = require("Gui/Draw")
local Kit = require("Gui/Kit")
local Store = require("Core/Store")
local Audio = require("Core/Audio")
local Task = require("Core/Task")
local Gfx = require("Core/Gfx")
local Judge = require("Core/Judge")
local Fx = require("Core/Fx")
local Gem = require("Gem/Gem")
local Poly = require("Gem/Poly")
local Bench = require("Stages/Bench")
local Facet = require("Stages/Facet")
local App = require("App")

local M = {}
local C = Theme.C
local V = Poly.V3

local min, max, floor, abs, sqrt = math.min, math.max, math.floor, math.abs, math.sqrt
local GS = 0.85

---@type table|nil
local S = nil
---@type table|nil
local page, doneBtn, saveBtn

local function calcProgress()
    local sum, cnt = 0, 0
    for _, idx in ipairs(S.live) do
        sum = sum + min(1.0, S.gem.polish[idx] or 0)
        cnt = cnt + 1
    end
    return cnt > 0 and (sum / cnt) or 0
end

local function syncPolishToSess()
    S.sess.polish = calcProgress()
    local pArr = {}
    for i, v in ipairs(S.gem.polish) do pArr[i] = v end
    S.sess.polishArr = pArr
end

local function saveLooseGem()
    if not S or S.done then return end
    S.done = true
    S.downP = nil
    S.mode = nil
    S.speed = 0
    doneBtn:SetDisabled(true)
    if saveBtn then saveBtn:SetDisabled(true) end
    Audio.Loop("rub", 0)
    syncPolishToSess()
    local entry, mel, err = Store.AddLooseGem(S.sess)
    if not entry then
        S.done = false
        doneBtn:SetDisabled(false)
        if saveBtn then saveBtn:SetDisabled(false) end
        Kit.ShowToast(err or "裸石库已满", true)
        return
    end
    Store.Flush()
    Audio.Play("sparkle")
    Kit.ShowToast(mel > 0 and string.format("已存裸石 · 赠%d粒配石", mel) or "已暂存裸石，可去精工台镶嵌")
    App.Goto("workshop", {})
end

local function finishPolish()
    if not S or S.done then return end
    S.done = true
    S.downP = nil
    S.mode = nil
    S.speed = 0
    doneBtn:SetDisabled(true)
    if saveBtn then saveBtn:SetDisabled(true) end
    Audio.Loop("rub", 0)
    syncPolishToSess()
    Audio.Play("sparkle")
    S.hintMain = "镜面生辉"
    Task.Run("polish", function()
        Task.Sleep(0.45)
        if not S then return end
        App.Goto("setting", { fromPolish = true })
    end)
end

local function refreshProgress()
    local p = calcProgress()
    S.progress = p
    doneBtn:SetDisabled(p < 0.55)
    if saveBtn then saveBtn:SetDisabled(p < 0.55) end
    if p >= 0.985 and not S.fullPolish then
        S.fullPolish = true
        for _, idx in ipairs(S.live) do
            S.gem.polish[idx] = 1.0
        end
        S.gem:UploadPlanes()
        S.downP = nil
        S.mode = nil
        S.speed = 0
        Audio.Loop("rub", 0)
        Audio.Play("sparkle")
        S.progress = 1.0
        S.hintMain = "镜面生辉 · 可暂存裸石或去镶嵌"
        Kit.ShowToast("抛光完成，可存裸石或直接镶嵌")
    end
    return p
end

local function rubAt(x, y, w, h, dt)
    local ray = Kit.ScreenToRay(x, y, w, h)
    if not ray then return false end
    local hit = S.gem:Raycast(ray, 25)
    if not hit then return false end
    local fid = hit.planeIdx
    local plHit = S.gem.planes[fid]
    if not plHit then return false end
    local hn = plHit.n
    local lp = hit.localPos
    local R = 0.36
    local changed = false
    for _, idx in ipairs(S.live) do
        local pl = S.gem.planes[idx]
        local dot = pl.n.x * hn.x + pl.n.y * hn.y + pl.n.z * hn.z
        if dot >= 0.35 then
            local dist = abs((pl.n.x * lp.x + pl.n.y * lp.y + pl.n.z * lp.z) - pl.d)
            if idx == fid or dist <= R then
                local wt = idx == fid and 1.0 or (1.0 - dist / R)
                local before = S.gem.polish[idx] or 0.2
                if before < 1.0 then
                    S.gem.polish[idx] = min(1.0, before + dt * 2.8 * wt * (0.6 + S.speed))
                    if before < 1.0 and S.gem.polish[idx] >= 1.0 then
                        Audio.Play("tink")
                        S.glint:Emit(hit.worldPos, 4, { speed = 0.5, up = 0.15, life = 0.45 })
                    end
                    changed = true
                end
            end
        end
    end
    if changed then S.gem:UploadPlanes() end
    S.powder:Emit(hit.worldPos, 1, { speed = 0.3, up = 0.05, life = 0.8 })
    return true
end

function M.Build()
    local topbar = Kit.Topbar {
        backText = "工坊",
        onBack = function()
            if S and not S.done and calcProgress() >= 0.55 then
                syncPolishToSess()
                local entry = Store.AddLooseGem(S.sess)
                if entry then
                    Store.Flush()
                    Kit.ShowToast("抛光裸石已自动暂存")
                end
            end
            App.Goto("workshop", {})
        end,
    }

    saveBtn = Kit.Btn {
        text = "暂存裸石",
        variant = "gold",
        flexGrow = 0.9,
        flexBasis = 0,
        disabled = true,
        onClick = saveLooseGem,
    }

    doneBtn = Kit.Btn {
        text = "去镶嵌",
        variant = "primary",
        flexGrow = 1.1,
        flexBasis = 0,
        disabled = true,
        onClick = finishPolish,
    }

    local canvas = Kit.Canvas {
        onDraw = function(vg, _, _, w, h)
            if not S then return end
            Draw.StepDots(vg, w * 0.5, 62, 5, 4)
            Draw.Text(vg, w * 0.5, 82, "氧化铈抛光 · 镜面度", 13, C.text2, "c", "m", "serif", "bold", 1)

            local bw = 200
            local bx = (w - bw) * 0.5
            local frac = max(0, min(1, S.progress or 0))
            Draw.RoundRect(vg, bx, 96, bw, 9, 4.5, nvgRGBA(18, 14, 12, 220), nvgRGBA(201, 166, 107, 90), 1)
            if frac > 0.01 then
                Draw.RoundRect(vg, bx + 1, 97, max(6, (bw - 2) * frac), 7, 3.5, Theme.Nvg(frac >= 0.55 and C.jade or C.gold, 230))
            end
            Draw.Text(vg, w * 0.5, 114, string.format("%d%%", floor(frac * 100)), 11, C.text2, "c", "m", "sans", "bold")

            Draw.Hint(vg, w * 0.5, h - 102, S.hintMain, "每面都要擦到 · 拖空白处翻转", false, 1.0)
        end,
        onDown = function(x, y, w, h)
            if not S or S.done then return end
            S.downP = { x = x, y = y }
            S.lastP = { x = x, y = y }
            local ray = Kit.ScreenToRay(x, y, w, h)
            local hit = ray and S.gem:Raycast(ray, 25) or nil
            if hit then
                S.mode = "rub"
                S.turn.auto = 0
                Audio.Loop("rub", 0.45)
            else
                S.mode = "turn"
                S.turn:Start()
            end
        end,
        onMove = function(x, y, w, h)
            if not S or not S.downP then return end
            local dx, dy = x - S.lastP.x, y - S.lastP.y
            S.lastP = { x = x, y = y }
            if S.mode == "turn" then
                S.turn:Move(dx, dy)
                return
            end
            local dist = sqrt(dx * dx + dy * dy)
            S.speed = max(0, min(1.4, S.speed * 0.8 + dist * 0.02))
            if rubAt(x, y, w, h, min(0.05, dist / 240)) then
                refreshProgress()
            end
        end,
        onUp = function()
            if not S then return end
            if S.mode == "turn" then S.turn:End() end
            if S.mode == "rub" then
                Audio.Loop("rub", 0)
            end
            S.downP = nil
            S.mode = nil
            S.speed = 0
        end,
    }

    page = UI.Panel {
        id = "polishPage",
        width = "100%",
        height = "100%",
        visible = false,
        pointerEvents = "box-none",
        children = {
            canvas,
            topbar,
            UI.Panel {
                position = "absolute",
                left = 20,
                right = 20,
                bottom = 24,
                flexDirection = "row",
                gap = 10,
                children = { saveBtn, doneBtn },
            },
        },
    }
    M.page = page
    return page
end

function M.Enter(data)
    if not App.session or not App.session.facet then
        App.session = Facet.DebugSession((data and data.species) or "ruby", (data and data.cutId) or "round")
        App.session.facet = Facet.AutoFacet(App.session)
    end
    local sess = App.session
    local root = Gfx.scene:CreateChild("PolishStage")
    Bench.Setup(root, { cam = { 0, 1.5, -7.2 }, look = { 0, 0.2, 0 }, fov = 36, floorY = -1.25, shadowR = 1.15 })

    local planes = {}
    for _, p in ipairs(sess.facet.planes) do
        planes[#planes + 1] = { n = V(p.n[1], p.n[2], p.n[3]), d = p.d, tier = p.tier }
    end

    local spin = root:CreateChild("PolishSpin")
    spin.position = Vector3(0, 0.28, 0)
    spin.scale = Vector3(GS, GS, GS)

    local rough = sess.rough
    local gem = Gem.new(spin, {
        species = rough.species,
        sat = rough.sat,
        clarity = rough.clarity,
        seed = rough.seed,
        planes = planes,
        phenom = rough.phenom or rough.rare,
        cut = sess.cutId,
        isRough = false,
        tint = Judge.EffectiveTint(rough.species, rough.phenom or rough.rare),
    })
    gem:SetClarity(rough.clarity, rough.seed, 1.0)
    if rough.rare == "galaxy" then gem:SetGalaxy(rough.seed, 1.0) end
    if sess.crackLocal then
        gem:AddCrack(V(sess.crackLocal.n[1], sess.crackLocal.n[2], sess.crackLocal.n[3]), V(sess.crackLocal.c[1], sess.crackLocal.c[2], sess.crackLocal.c[3]), sess.crackLocal.r)
    end
    for i, p in ipairs(planes) do
        gem.polish[i] = (p.tier == "xtal" or p.tier == "chip") and 0.45 or 0.18
    end
    gem:UploadPlanes()

    local poly = Poly.BuildPolytope(planes)
    local liveSet, live = {}, {}
    for _, f in ipairs(poly.faces) do
        if not liveSet[f.pid] then
            liveSet[f.pid] = true
            live[#live + 1] = f.pid
        end
    end

    S = {
        root = root,
        sess = sess,
        spin = spin,
        gem = gem,
        live = live,
        turn = Bench.Turn.new(spin, { mode = "trackball", yaw = 0, pitch = -22, auto = 0.0 }),
        powder = Fx.Puffs.new(root, { max = 60, size = 0.11, color = { 0.95, 0.92, 0.88 }, opacity = 0.45, drag = 2.4, gravity = 0.5 }),
        glint = Fx.Puffs.new(root, { max = 40, size = 0.28, color = { 1.0, 0.96, 0.90 }, additive = true, opacity = 1.0, drag = 2.0 }),
        speed = 0,
        done = false,
        progress = 0,
        hintMain = "在宝石上来回擦亮刻面",
    }
    refreshProgress()
    Kit.RefreshChrome()
end

function M.Update(dt)
    if not S then return end
    S.turn:Update(dt)
    S.gem:Update()
    S.powder:Update(dt)
    S.glint:Update(dt)
end

function M.Exit()
    Audio.Loop("rub", 0)
    if S then
        if S.gem then S.gem:Destroy() end
        if S.powder then S.powder:Destroy() end
        if S.glint then S.glint:Destroy() end
        if S.root then S.root:Remove() end
    end
    S = nil
end

return M
