-- 共享摄影棚工作台 + 惯性手转控制器（左手法则）
local Gfx = require("Core/Gfx")
local Tex = require("Core/Tex")

local M = {}

local min, max, sin, cos, exp, PI = math.min, math.max, math.sin, math.cos, math.exp, math.pi

local function makeDisc(parent, radius, segs, mat, y)
    local n = parent:CreateChild("BenchFloor")
    n.position = Vector3(0, y, 0)
    local cg = n:CreateComponent("CustomGeometry")
    cg:SetNumGeometries(1)
    cg:BeginGeometry(0, TRIANGLE_LIST)
    local up = Vector3(0, 1, 0)
    for i = 0, segs - 1 do
        local a0 = (i / segs) * PI * 2
        local a1 = ((i + 1) / segs) * PI * 2
        local x0, z0 = cos(a0) * radius, sin(a0) * radius
        local x1, z1 = cos(a1) * radius, sin(a1) * radius
        -- 法线朝 +Y（绕序: 中心 -> (x1,z1) -> (x0,z0) 得 (v1-v0)×(v2-v0)·+Y > 0）
        cg:DefineVertex(Vector3(0, 0, 0)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5, 0.5))
        cg:DefineVertex(Vector3(x1, 0, z1)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + x1 * 0.2, 0.5 + z1 * 0.2))
        cg:DefineVertex(Vector3(x0, 0, z0)); cg:DefineNormal(up); cg:DefineTexCoord(Vector2(0.5 + x0 * 0.2, 0.5 + z0 * 0.2))
    end
    cg:Commit()
    cg:SetMaterial(mat)
    return n
end

function M.Setup(root, opts)
    opts = opts or {}
    Gfx.Set3DActive(true)
    local bg = opts.bg or { 0.043, 0.035, 0.031 }
    Gfx.SetBgColor(bg[1], bg[2], bg[3])
    if Gfx.zone then
        Gfx.zone.ambientColor = Color(0.08, 0.07, 0.065)
        Gfx.zone.fogStart = opts.fogStart or 5.5
        Gfx.zone.fogEnd = opts.fogEnd or 13.5
    end
    Gfx.SetBloom(0.42, 1.25, 3.8)

    local camPos = opts.cam or { 0, 1.5, -7.2 }
    local look = opts.look or { 0, 0.1, 0 }
    if Gfx.cameraNode and Gfx.camera then
        Gfx.cameraNode.position = Vector3(camPos[1], camPos[2], camPos[3])
        Gfx.cameraNode:LookAt(Vector3(look[1], look[2], look[3]))
        Gfx.camera.fov = opts.fov or 40.0
    end

    if Gfx.keyNode and Gfx.keyLight then
        local kp = opts.keyPos or { -3.5, 6.5, -4.5 }
        Gfx.keyNode.position = Vector3(kp[1], kp[2], kp[3])
        Gfx.keyNode:LookAt(Vector3(look[1], look[2] - 0.2, look[3]))
        Gfx.keyLight.brightness = opts.keyI or 1.65
    end
    if Gfx.rimNode and Gfx.rimLight then
        Gfx.rimNode.position = Vector3(5.0, 2.8, 5.0)
        Gfx.rimNode:LookAt(Vector3(look[1], look[2], look[3]))
        Gfx.rimLight.brightness = opts.rimI or 0.90
    end

    local floorY = opts.floorY or -1.45
    local floorKind = opts.floor
    if floorKind == nil then floorKind = "leather" end
    local floorNode = nil
    local shadow = nil
    if floorKind then
        local tex = floorKind == "wood" and Tex.Wood("#2c1b10") or Tex.Leather("#22160f")
        local mat = Gfx.MatTex(tex, 0.78, 0.02, { 1, 1, 1 })
        floorNode = makeDisc(root, 6.5, 40, mat, floorY)
        shadow = Gfx.MakeContactShadow(root, opts.shadowR or 1.4, 0.55)
        shadow.position = Vector3(0, floorY + 0.005, 0)
    end

    return {
        floorNode = floorNode,
        shadow = shadow,
        floorY = floorY,
        SetFloorY = function(_, y)
            if floorNode then floorNode.position = Vector3(0, y, 0) end
            if shadow then shadow.position = Vector3(0, y + 0.005, 0) end
        end,
        SetFloorVisible = function(_, vis)
            if floorNode then floorNode:SetEnabled(vis) end
            if shadow then shadow:SetEnabled(vis) end
        end,
    }
end

-- 惯性手转控制器（trackball：相机空间四元数无死角；turntable：世界系俯仰×局部偏航）
local Turn = {}
Turn.__index = Turn

local function makeTurntableQ(pitch, yaw)
    return Quaternion(pitch, Vector3.RIGHT) * Quaternion(yaw, Vector3.UP)
end

local function camAxes()
    local cn = Gfx.cameraNode
    if cn then
        return cn.worldRight, cn.worldUp
    end
    return Vector3.RIGHT, Vector3.UP
end

function Turn.new(node, opts)
    opts = opts or {}
    local mode = opts.mode or "trackball"
    local yaw = opts.yaw or 25.0
    local pitch = opts.pitch or -18.0
    local q = opts.q or makeTurntableQ(pitch, yaw)
    local self = setmetatable({
        node = node,
        mode = mode,
        yaw = yaw,
        pitch = pitch,
        minP = opts.minP or -95.0,
        maxP = opts.maxP or 95.0,
        sens = opts.sens or 0.68,
        pitchSens = opts.pitchSens or 0.58,
        vy = 0.0,
        vp = 0.0,
        auto = opts.auto or 0.0,
        q = q,
        drag = false,
    }, Turn)
    if node then node.rotation = self.q end
    return self
end

function Turn:SetQuaternion(q)
    self.q = q:Normalized()
    if self.node then self.node.rotation = self.q end
end

function Turn:Start()
    self.drag = true
    self.vy = 0.0
    self.vp = 0.0
end

function Turn:Move(dx, dy)
    if self.mode == "turntable" then
        local dYaw = -dx * self.sens
        local dPitch = -dy * self.pitchSens
        self.yaw = self.yaw + dYaw
        self.pitch = max(self.minP, min(self.maxP, self.pitch + dPitch))
        self.vy = dYaw * 48.0
        self.vp = dPitch * 48.0
        self.q = makeTurntableQ(self.pitch, self.yaw)
    else
        local dYaw = -dx * self.sens
        local dPitch = -dy * self.sens
        local camR, camU = camAxes()
        local dq = Quaternion(dPitch, camR) * Quaternion(dYaw, camU)
        self.q = (dq * self.q):Normalized()
        self.vy = dYaw * 48.0
        self.vp = dPitch * 48.0
    end
    if self.node then self.node.rotation = self.q end
end

function Turn:End()
    self.drag = false
end

function Turn:Update(dt)
    local moving = self.drag
        or math.abs(self.vy) > 0.02
        or math.abs(self.vp) > 0.02
        or math.abs(self.auto) > 1e-4
    if not moving then
        return false
    end
    if not self.drag then
        if self.mode == "turntable" then
            self.yaw = self.yaw + self.vy * dt + self.auto * dt
            self.pitch = max(self.minP, min(self.maxP, self.pitch + self.vp * dt))
            self.q = makeTurntableQ(self.pitch, self.yaw)
        else
            local stepY = self.vy * dt + self.auto * dt
            local stepP = self.vp * dt
            if math.abs(stepY) > 1e-4 or math.abs(stepP) > 1e-4 then
                local camR, camU = camAxes()
                local dq = Quaternion(stepP, camR) * Quaternion(stepY, camU)
                self.q = (dq * self.q):Normalized()
            end
        end
        local k = exp(-dt * 4.2)
        self.vy = math.abs(self.vy * k) > 0.02 and (self.vy * k) or 0.0
        self.vp = math.abs(self.vp * k) > 0.02 and (self.vp * k) or 0.0
    end
    if self.node then
        self.node.rotation = self.q
    end
    return true
end

M.Turn = Turn
return M
