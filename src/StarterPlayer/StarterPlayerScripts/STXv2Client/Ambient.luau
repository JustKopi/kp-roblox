--!nonstrict
-- Steal The XMas v2 – kliensoldali hangulat:
--   * sebesség-érzet: a látószög (FOV) a valós futási sebességgel nő, gyors futásnál szél-csíkok a kamera előtt,
--     boostnál (BoostFOVUntil helyi attribútum, ClientFX) extra rúgás
--   * madárrajok körözve a hub, a Jingle Loop és a vásári falu fölött (csak helyi, nem replikált részek)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Ambient = {}

local BASE_FOV, MAX_EXTRA, BOOST_EXTRA = 70, 32, 10
local SPEED_LO, SPEED_HI = 24, 120 -- ennyi stud/s között nő az effekt-erősség (k) 0..1

-- szél-csíkok a kamera előtt (3D) -------------------------------------------------------------------------------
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
	windPart.Size = Vector3.new(48, 28, 1)
	windPart.Parent = workspace.CurrentCamera
	windEmitter = Instance.new("ParticleEmitter")
	windEmitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	windEmitter.Color = ColorSequence.new(Color3.fromRGB(245, 250, 255))
	windEmitter.LightEmission = 0.8
	windEmitter.LightInfluence = 0
	windEmitter.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.35), NumberSequenceKeypoint.new(1, 1) })
	windEmitter.Size = NumberSequence.new(0.22)
	windEmitter.Squash = NumberSequence.new(-4) -- hosszú, vékony csíkok
	windEmitter.Orientation = Enum.ParticleOrientation.VelocityParallel
	windEmitter.EmissionDirection = Enum.NormalId.Back
	windEmitter.Lifetime = NumberRange.new(0.3, 0.45)
	windEmitter.Speed = NumberRange.new(70, 110)
	windEmitter.Rate = 0
	windEmitter.Parent = windPart
end

-- képernyő-széli sebességvonalak (anime "speed lines") ------------------------------------------------------------
local LINE_COUNT = 34
local lineGui, lines
local function ensureLines()
	if lineGui and lineGui.Parent then
		return true
	end
	local pg = player:FindFirstChild("PlayerGui")
	if not pg then
		return false
	end
	lineGui = Instance.new("ScreenGui")
	lineGui.Name = "STXSpeedLines"
	lineGui.IgnoreGuiInset = true
	lineGui.ResetOnSpawn = false
	lineGui.DisplayOrder = -5 -- a HUD alatt
	lineGui.Parent = pg
	lines = {}
	local rng = Random.new()
	for i = 1, LINE_COUNT do
		local f = Instance.new("Frame")
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BackgroundTransparency = 1
		f.Parent = lineGui
		local g = Instance.new("UIGradient")
		g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0), NumberSequenceKeypoint.new(1, 1) })
		g.Parent = f
		table.insert(lines, { F = f, A = rng:NextNumber(0, math.pi * 2), R = rng:NextNumber(0.5, 1.1), W = rng:NextNumber(1.5, 3.5), L = rng:NextNumber(0.12, 0.28), V = rng:NextNumber(1.6, 2.6) })
	end
	return true
end

local lineRng = Random.new()
local function stepLines(dt: number, k: number)
	if not ensureLines() then
		return
	end
	local size = lineGui.AbsoluteSize
	local half = size / 2
	local diag = half.Magnitude
	local alpha = k < 0.18 and 0 or math.clamp((k - 0.18) / 0.6, 0, 1)
	for _, ln in ipairs(lines) do
		local f = ln.F
		if alpha <= 0 then
			if f.BackgroundTransparency < 1 then
				f.BackgroundTransparency = 1
			end
		else
			ln.R += ln.V * dt * (0.6 + k)
			if ln.R > 1.15 then
				ln.R = lineRng:NextNumber(0.5, 0.65)
				ln.A = lineRng:NextNumber(0, math.pi * 2)
				ln.L = lineRng:NextNumber(0.12, 0.28)
			end
			local dir = Vector2.new(math.cos(ln.A), math.sin(ln.A))
			local p = half + dir * (ln.R * diag)
			f.Position = UDim2.fromOffset(p.X, p.Y)
			f.Size = UDim2.fromOffset(ln.L * diag * (0.6 + k * 0.6), ln.W)
			f.Rotation = math.deg(ln.A)
			-- középen (a karakter körül) átlátszóbb, a széleken erősebb
			f.BackgroundTransparency = 1 - alpha * 0.55 * math.clamp((ln.R - 0.45) * 2.2, 0, 1)
		end
	end
end

-- lábnál felcsapódó hó + szélzúgás -------------------------------------------------------------------------------
local kick, kickChar, windSound
local function ensureKick(root: BasePart)
	if kick and kick.Parent and kickChar == root then
		return
	end
	kickChar = root
	local a = Instance.new("Attachment")
	a.Name = "STXSnowKick"
	a.Position = Vector3.new(0, -2.8, 0.8)
	a.Parent = root
	kick = Instance.new("ParticleEmitter")
	kick.Texture = "rbxasset://textures/particles/smoke_main.dds"
	kick.Color = ColorSequence.new(Color3.fromRGB(245, 250, 255))
	kick.LightInfluence = 0.6
	kick.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.4) })
	kick.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	kick.Lifetime = NumberRange.new(0.45, 0.8)
	kick.Speed = NumberRange.new(4, 9)
	kick.SpreadAngle = Vector2.new(35, 35)
	kick.EmissionDirection = Enum.NormalId.Back
	kick.Acceleration = Vector3.new(0, -6, 0)
	kick.Drag = 3
	kick.Rotation = NumberRange.new(0, 360)
	kick.RotSpeed = NumberRange.new(-90, 90)
	kick.Rate = 0
	kick.Parent = a
end

local function ensureWindSound()
	if windSound and windSound.Parent then
		return
	end
	windSound = Instance.new("Sound")
	windSound.Name = "STXWindRush"
	windSound.SoundId = "rbxasset://sounds/action_falling.mp3" -- beépített szélzúgás (nem kell feltöltés)
	windSound.Looped = true
	windSound.Volume = 0
	windSound.Parent = workspace.CurrentCamera
	windSound:Play()
end

local fov = BASE_FOV
local shakeT = 0
local function stepSpeedFeel(dt: number)
	local cam = workspace.CurrentCamera
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not cam then
		return
	end
	local v = 0
	if root then
		local vel = root.AssemblyLinearVelocity
		v = Vector3.new(vel.X, 0, vel.Z).Magnitude
	end
	-- futópadon (helyben futás) is érződjön a tempó
	if player:GetAttribute("Training") and hum and hum.MoveDirection.Magnitude > 0.1 then
		v = math.max(v, hum.WalkSpeed)
	end
	local k = math.clamp((v - SPEED_LO) / (SPEED_HI - SPEED_LO), 0, 1)
	local boosted = (player:GetAttribute("BoostFOVUntil") or 0) > os.clock()
	local target = BASE_FOV + MAX_EXTRA * (k ^ 0.75)
	if boosted then
		target += BOOST_EXTRA
		k = math.min(1, k + 0.25)
	end
	fov += (target - fov) * math.min(1, dt * 4)
	cam.FieldOfView = fov
	-- 3D szél-csíkok
	ensureWind()
	windPart.CFrame = cam.CFrame * CFrame.new(0, 0, -22)
	windEmitter.Rate = k > 0.15 and (k * 260) or 0
	-- képernyő-vonalak
	stepLines(dt, k)
	-- hó a lábaknál (csak talajon)
	if root and hum then
		ensureKick(root)
		local grounded = hum.FloorMaterial ~= Enum.Material.Air
		kick.Rate = (grounded and v > 18) and (10 + k * 70) or 0
		-- enyhe kamera-rezgés nagy tempónál
		shakeT += dt * (8 + k * 10)
		local amp = k > 0.35 and (k - 0.35) * 0.22 or 0
		hum.CameraOffset = Vector3.new(math.sin(shakeT * 1.3) * amp, math.abs(math.sin(shakeT)) * amp * 0.8, 0)
	end
	-- szélzúgás
	ensureWindSound()
	local vol = k > 0.1 and (k * 0.55) or 0
	windSound.Volume += (vol - windSound.Volume) * math.min(1, dt * 3)
	windSound.PlaybackSpeed = 0.85 + k * 0.5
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
