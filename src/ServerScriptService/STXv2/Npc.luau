--!nonstrict
-- Steal The XMas v2 – smooth server-owned NPC movement using AlignPosition/AlignOrientation
-- (physics replication interpolates, so movement looks smooth for clients).
local Core = require(script.Parent.Core)
local RB = Core.RB

local Npc = {}
Npc.__index = Npc

function Npc.new(model: Model, cf: CFrame, parent: Instance)
	local self = setmetatable({}, Npc)
	model:PivotTo(cf)
	RB.WeldAll(model, false)
	local root = model.PrimaryPart
	root.Anchored = false
	root.Massless = false
	local a0 = Instance.new("Attachment")
	a0.Parent = root
	local ap = Instance.new("AlignPosition")
	ap.Mode = Enum.PositionAlignmentMode.OneAttachment
	ap.Attachment0 = a0
	ap.MaxForce = math.huge
	ap.Responsiveness = 60
	ap.MaxVelocity = 20
	ap.Position = cf.Position
	ap.Parent = root
	local ao = Instance.new("AlignOrientation")
	ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
	ao.Attachment0 = a0
	ao.MaxTorque = math.huge
	ao.Responsiveness = 30
	ao.CFrame = cf - cf.Position
	ao.Parent = root
	model:SetAttribute("Anim", "Walk")
	model.Parent = parent
	pcall(function()
		root:SetNetworkOwner(nil)
	end)
	self.Model = model
	self.Root = root
	self.AP = ap
	self.AO = ao
	self.Height = RB.Height(model)
	return self
end

function Npc:Position(): Vector3
	return self.Root.Position
end

-- Move toward a ground point (Y is forced to groundY) at speed studs/s.
function Npc:MoveTo(target: Vector3, speed: number, groundY: number?)
	local goal = Vector3.new(target.X, groundY or 0, target.Z)
	self.AP.MaxVelocity = math.max(1, speed)
	self.AP.Position = goal
	local here = self.Root.Position
	local dir = Vector3.new(goal.X - here.X, 0, goal.Z - here.Z)
	if dir.Magnitude > 0.5 then
		self.AO.CFrame = CFrame.lookAt(Vector3.zero, dir.Unit)
	end
end

function Npc:Face(point: Vector3)
	local here = self.Root.Position
	local dir = Vector3.new(point.X - here.X, 0, point.Z - here.Z)
	if dir.Magnitude > 0.1 then
		self.AO.CFrame = CFrame.lookAt(Vector3.zero, dir.Unit)
	end
end

-- Animációs jelzések a kliensnek (ClientAnim) – csak attribútumok, a szerverlogikát nem érintik.
-- kind: "Slam" | "Lunge" | "Pounce" | "Roar" | "Summon" | "Alert"; windup: felhúzás (telegraph) hossza mp-ben.
-- Az időbélyeg szerveridő (GetServerTimeNow), mert az os.clock() gépenként más.
function Npc:SignalAttack(kind: string, windup: number?)
	local m = self.Model
	if not m or not m.Parent then
		return
	end
	m:SetAttribute("AttackKind", kind)
	m:SetAttribute("AttackWind", windup or 0)
	m:SetAttribute("Attack", workspace:GetServerTimeNow())
end

-- állapot (pl. őr: "Idle" / "Chase" / "Return") – a kliens a testtartáshoz használja
function Npc:SetAnimState(state: string?)
	local m = self.Model
	if m and m:GetAttribute("State") ~= state then
		m:SetAttribute("State", state)
	end
end

function Npc:Teleport(cf: CFrame)
	self.Model:PivotTo(cf)
	self.AP.Position = cf.Position
end

function Npc:Destroy()
	if self.Model then
		self.Model:Destroy()
	end
end

return Npc
