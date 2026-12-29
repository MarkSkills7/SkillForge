--[[
	PetAnimator - moves the joints of a PetForge pet. No Animation assets needed.

		local anim = PetAnimator.new(petModel)
		anim:Step(dt, groundCFrame, speed)   -- call once per frame, speed in studs/second

	groundCFrame is where the pet's feet are. Run it on the client.
]]

local PetAnimator = {}
PetAnimator.__index = PetAnimator

local sin, cos, rad = math.sin, math.cos, math.rad
local A = CFrame.Angles

function PetAnimator.new(model: Model)
	local self = setmetatable({}, PetAnimator)
	self.Model = model
	self.Gait = model:GetAttribute("Gait") or "trot"
	self.Scale = model:GetAttribute("PetScale") or 1
	self.Lift = if self.Gait == "float" then 1.3 * self.Scale else 0 -- resting height of floating pets
	self.Phase = math.random() * 10
	self.Clock = math.random() * 10
	self.Move = 0 -- 0 idle .. 1 moving, smoothed
	self.Look, self.LookGoal, self.NextLook = Vector2.zero, Vector2.zero, 0

	local joints = {}
	for _, v in model:WaitForChild("Joints"):GetChildren() do
		local index = tonumber(string.match(v.Name, "%d+$")) or 0
		table.insert(joints, {
			name = v.Name, rest = v.Value, parent = v:GetAttribute("Parent"), order = v:GetAttribute("Order"),
			kind = string.gsub(v.Name, "%d+$", ""), index = index,
		})
	end
	table.sort(joints, function(a, b)
		return a.order < b.order
	end)
	self.Joints = joints

	self.Parts, self.PartJoints, self.Offsets = {}, {}, {}
	for _, p in model:GetChildren() do
		local joint = p:IsA("BasePart") and p:GetAttribute("Joint")
		if joint then
			table.insert(self.Parts, p)
			table.insert(self.PartJoints, joint)
			table.insert(self.Offsets, CFrame.new(p:GetAttribute("Offset")))
		end
	end
	return self
end

-- Leg swing for a trot: diagonal pairs move together.
local LEG_PHASE = { LegFR = 0, LegBL = 0.12, LegFL = math.pi, LegBR = math.pi + 0.12 }

function PetAnimator:Pose(kind: string, index: number, t: number, p: number, m: number): CFrame
	local gait, s = self.Gait, self.Scale
	local still = 1 - m
	if kind == "Body" then
		if gait == "hop" then
			local h = math.max(0, sin(p))
			return CFrame.new(0, (h * 1.5 * m + sin(t * 2.4) * 0.03 * still) * s, 0) * A(-cos(p) * 0.28 * m, 0, 0)
		elseif gait == "fly" then
			return CFrame.new(0, ((1.5 + sin(t * 2.2) * 0.32) * m + sin(t * 2) * 0.05 * still) * s, 0) * A(-0.16 * m + sin(t * 2.2) * 0.05, 0, sin(t * 1.3) * 0.05 * m)
		elseif gait == "float" then
			return CFrame.new(0, (1.3 + 0.7 * m + sin(t * 1.7) * 0.3) * s, 0) * A(-0.22 * m + sin(t * 1.7 + 0.6) * 0.06, 0, sin(t * 1.1) * 0.05)
		end
		return CFrame.new(0, (math.abs(sin(p)) * 0.2 * m + sin(t * 2.4) * 0.035 * still) * s, 0) * A(sin(p * 2) * 0.045 * m, sin(p) * 0.04 * m, sin(p) * 0.045 * m)
	elseif kind == "Head" then
		local look = self.Look
		return A(sin(t * 2.4 - 0.5) * 0.035 + look.Y * still - (if gait == "trot" then sin(p * 2 - 0.6) * 0.06 * m else 0), look.X * still, sin(t * 1.2) * 0.035)
	elseif LEG_PHASE[kind] then
		if gait == "hop" then
			local front = kind == "LegFR" or kind == "LegFL"
			return A((if front then -cos(p) else cos(p)) * 0.75 * m, 0, 0)
		elseif gait == "fly" then
			return A((0.55 + sin(t * 2.2 + LEG_PHASE[kind]) * 0.12) * m, 0, 0)
		end
		return A(sin(p + LEG_PHASE[kind]) * (if gait == "march" then 0.5 else 0.62) * m, 0, 0)
	elseif kind == "ArmR" or kind == "ArmL" then
		-- the empty hand swings with the opposite leg, the weapon arm only a little
		local side = if kind == "ArmR" then 1 else -1
		local breath = sin(t * 2.4 - 0.4) * 0.04
		return A(-sin(p) * (if side == 1 then 0.16 else -0.6) * m + breath, 0, side * (breath + 0.05 * m))
	elseif kind == "HandR" or kind == "HandL" then
		local side = if kind == "HandR" then 1 else -1
		return A(sin(t * 2.4 - 0.9) * 0.05 + (if side == -1 then (0.3 + sin(p) * 0.25) * m else 0), 0, 0)
	elseif kind == "Cloth" then
		return A(sin(p * 2) * 0.12 * m - 0.12 * m + sin(t * 1.9) * 0.04, 0, sin(p) * 0.1 * m + sin(t * 1.3) * 0.03)
	elseif kind == "Cape" then
		return A(-0.1 - 0.42 * m + sin(t * 2.1) * (0.03 + 0.05 * m), 0, sin(p) * 0.06 * m + sin(t * 1.1) * 0.02)
	elseif kind == "Tail" then
		local wag = if gait == "trot" then 1 else 0.75
		local w = t * 2.1 + index * 0.72
		return A(sin(w) * 0.09 + sin(p * 2 + index * 0.5) * 0.08 * m, sin(w * 0.86 + 1) * (0.13 + 0.1 * m) * wag, sin(w * 0.6) * 0.06)
	elseif kind == "EarR" or kind == "EarL" then
		local side = if kind == "EarR" then 1 else -1
		return A(sin(t * 2.4 + side) * 0.07 - (if gait == "hop" then cos(p - 0.8) * 0.4 * m else sin(p * 2) * 0.1 * m), 0, side * sin(t * 1.4) * 0.05)
	elseif kind == "WingR" or kind == "WingL" then
		local side = if kind == "WingR" then 1 else -1
		-- folded back and breathing while idle, strong asymmetric flaps in the air
		local f = sin(t * 7.5) + 0.25 * sin(t * 15)
		local flap = f * 0.72 * m + sin(t * 2) * 0.07 * still - 0.14 * still
		return A(0, -side * 0.5 * still + side * cos(t * 7.5) * 0.14 * m, side * flap)
	elseif kind == "Tentacle" then
		local w = t * (1.6 + 1.4 * m) + index * 0.8
		return A(sin(w) * (0.14 + 0.12 * m) + 0.3 * m, sin(w * 0.7) * 0.1, 0)
	elseif kind == "TentacleTip" then
		return A(sin(t * (1.6 + 1.4 * m) + index * 0.8 - 1.1) * 0.34, sin(t * 1.3 + index) * 0.16, 0)
	end
	return CFrame.identity
end

function PetAnimator:Step(dt: number, ground: CFrame, speed: number)
	self.Clock += dt
	local goal = math.clamp(speed / 6, 0, 1)
	self.Move += (goal - self.Move) * (1 - math.exp(-dt * 9))
	-- stride length grows with speed, so feet do not slide much
	self.Phase += dt * (if speed > 0.5 then 5 + math.min(speed, 40) * 0.42 / self.Scale else 0)
	if self.Clock > self.NextLook then
		self.NextLook = self.Clock + 1.2 + math.random() * 2.6
		self.LookGoal = if math.random() < 0.35 then Vector2.zero else Vector2.new((math.random() - 0.5) * 1.1, (math.random() - 0.4) * 0.3)
	end
	self.Look = self.Look:Lerp(self.LookGoal, 1 - math.exp(-dt * 5))

	local world = {}
	for _, j in self.Joints do
		local parent = if j.parent ~= "" then world[j.parent] else ground
		world[j.name] = parent * j.rest * self:Pose(j.kind, j.index, self.Clock, self.Phase, self.Move)
	end
	local frames = table.create(#self.Parts)
	for i, name in self.PartJoints do
		frames[i] = world[name] * self.Offsets[i]
	end
	if self.Model:IsDescendantOf(workspace) and #self.Parts > 0 then
		workspace:BulkMoveTo(self.Parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	else
		-- ViewportFrames are not part of the workspace
		for i, part in self.Parts do
			part.CFrame = frames[i]
		end
	end
	local root = self.Model.PrimaryPart
	if root then
		root.CFrame = ground
	end
end

return PetAnimator
