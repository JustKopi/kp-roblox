--!nonstrict
-- Steal The XMas v2 – kliensoldali hangulat:
--   * sebesség-érzet: a látószög (FOV) a valós futási sebességgel nő, gyors futásnál szél-csíkok a kamera előtt,
--     boostnál (BoostFOVUntil helyi attribútum, ClientFX) extra rúgás
--   * madárrajok körözve a hub, a Jingle Loop és a vásári falu fölött (csak helyi, nem replikált részek)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Ambient = {}

local BASE_FOV, MAX_EXTRA, BOOST_EXTRA = 70, 22, 8
local SPEED_LO, SPEED_HI = 26, 140 -- ennyi stud/s között nő a FOV 0..MAX_EXTRA

-- szél-csíkok -------------------------------------------------------------------------------------------------
local windPart, windEmitter
local function ensureWind()
	if windPart and windPart.Parent then
		return
	end
	windPart = Instance.new("Part")
	windPart.Name = "STXWind"
	windPart.Anchored = true
	windPart.CanCollide = false
	windPart.CanQuery = false
	windPart.CanTouch = false
	windPart.Transparency = 1
	windPart.Size = Vector3.new(26, 16, 1)
	windPart.Parent = workspace.CurrentCamera
	windEmitter = Instance.new("ParticleEmitter")
	windEmitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	windEmitter.Color = ColorSequence.new(Color3.fromRGB(240, 248, 255))
	windEmitter.LightEmission = 0.6
	windEmitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 1) })
	windEmitter.Size = NumberSequence.new(0.12)
	windEmitter.Squash = NumberSequence.new(-3) -- hosszú, vékony csíkok
	windEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
	windEmitter.EmissionDirection = Enum.NormalId.Back
	windEmitter.Lifetime = NumberRange.new(0.25, 0.4)
	windEmitter.Speed = NumberRange.new(60, 90)
	windEmitter.Rate = 0
	windEmitter.Parent = windPart
end

local fov = BASE_FOV
local function stepSpeedFeel(dt: number)
	local cam = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not cam then
		return
	end
	local v = 0
	if root then
		local vel = root.AssemblyLinearVelocity
		v = Vector3.new(vel.X, 0, vel.Z).Magnitude
	end
	local k = math.clamp((v - SPEED_LO) / (SPEED_HI - SPEED_LO), 0, 1)
	local target = BASE_FOV + MAX_EXTRA * (k ^ 0.8)
	if (player:GetAttribute("BoostFOVUntil") or 0) > os.clock() then
		target += BOOST_EXTRA
	end
	fov += (target - fov) * math.min(1, dt * 3)
	cam.FieldOfView = fov
	ensureWind()
	windPart.CFrame = cam.CFrame * CFrame.new(0, 0, -14)
	windEmitter.Rate = k > 0.25 and (k * 140) or 0
end

-- madarak ------------------------------------------------------------------------------------------------------
local FLOCKS = {
	{ Center = Vector3.new(0, 70, -120), Radius = 150, Count = 7, Speed = 0.12 },
	{ Center = Vector3.new(-423, 55, -480), Radius = 90, Count = 5, Speed = -0.16 },
	{ Center = Vector3.new(0, 60, 5040), Radius = 120, Count = 7, Speed = 0.14 },
	{ Center = Vector3.new(0, 80, 2100), Radius = 200, Count = 6, Speed = -0.1 },
}
local birds = {}

local function newBird(parent: Instance, color: Color3)
	local function p(size, col)
		local x = Instance.new("Part")
		x.Anchored = true
		x.CanCollide = false
		x.CanQuery = false
		x.CanTouch = false
		x.CastShadow = false
		x.Material = Enum.Material.SmoothPlastic
		x.Size = size
		x.Color = col
		x.Parent = parent
		return x
	end
	return {
		Body = p(Vector3.new(0.7, 0.6, 1.6), color),
		WingL = p(Vector3.new(1.8, 0.12, 0.9), color),
		WingR = p(Vector3.new(1.8, 0.12, 0.9), color),
	}
end

local function buildBirds()
	local f = Instance.new("Folder")
	f.Name = "STXBirds"
	f.Parent = workspace.CurrentCamera
	local rng = Random.new()
	local cols = { Color3.fromRGB(60, 60, 70), Color3.fromRGB(200, 40, 50), Color3.fromRGB(240, 240, 245) }
	for _, fl in ipairs(FLOCKS) do
		for i = 1, fl.Count do
			local b = newBird(f, cols[rng:NextInteger(1, #cols)])
			b.Flock = fl
			b.Phase = i / fl.Count * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
			b.R = fl.Radius + rng:NextNumber(-20, 20)
			b.H = rng:NextNumber(-8, 8)
			b.Flap = rng:NextNumber(0, math.pi * 2)
			b.FlapSpeed = rng:NextNumber(9, 13)
			table.insert(birds, b)
		end
	end
end

local FAR = CFrame.new(0, -5000, 0)
local function stepBirds(t: number, camPos: Vector3)
	for _, b in ipairs(birds) do
		local fl = b.Flock
		local a = b.Phase + t * fl.Speed
		local pos = fl.Center + Vector3.new(math.cos(a) * b.R, b.H + math.sin(t * 0.7 + b.Phase) * 4, math.sin(a) * b.R)
		if (pos - camPos).Magnitude > 600 then
			if b.Body.CFrame ~= FAR then
				b.Body.CFrame, b.WingL.CFrame, b.WingR.CFrame = FAR, FAR, FAR
			end
		else
			local dir = Vector3.new(-math.sin(a), 0, math.cos(a)) * math.sign(fl.Speed)
			local cf = CFrame.lookAt(pos, pos + dir)
			local flap = math.sin(t * b.FlapSpeed + b.Flap) * 0.7
			b.Body.CFrame = cf
			b.WingL.CFrame = cf * CFrame.new(-0.3, 0.1, 0) * CFrame.Angles(0, 0, flap) * CFrame.new(-0.9, 0, 0)
			b.WingR.CFrame = cf * CFrame.new(0.3, 0.1, 0) * CFrame.Angles(0, 0, -flap) * CFrame.new(0.9, 0, 0)
		end
	end
end

function Ambient.Init()
	buildBirds()
	local acc = 0
	RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(stepSpeedFeel, dt)
		if not ok then
			warn("[STXv2] speed feel", err)
		end
		acc += dt
		if acc >= 1 / 30 then -- madarak 30 fps-sel elegek
			acc = 0
			local cam = workspace.CurrentCamera
			if cam then
				stepBirds(os.clock(), cam.CFrame.Position)
			end
		end
	end)
end

return Ambient
