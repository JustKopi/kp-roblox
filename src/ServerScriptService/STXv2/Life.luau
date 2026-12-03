--!nonstrict
-- Steal The XMas v2 – élet a pályán: szerveroldali NPC-k (R15, alap Roblox-animációkkal).
--   * árusok a vásári bódék pultjai mögött (integetnek, rámutatnak)
--   * sétáló vásárlók a faluban, sétálók a hubban
--   * kántálók a nagy fa előtt
--   * kocogók a Jingle Loop futókörön
-- Az NPC-k nem ütköznek a játékosokkal és egymással (saját collision group), így senkit nem akadályoznak.
local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local Core = require(script.Parent.Core)

local Life = {}

local NPC_GROUP, PLAYER_GROUP = "STXNPC", "STXPlayers"
-- Roblox alap R15 animációk (a beépített Animate script azonosítói)
local ANIM = {
	Idle = "rbxassetid://507766666",
	Idle2 = "rbxassetid://507766951",
	Walk = "rbxassetid://507777826",
	Run = "rbxassetid://507767714",
	Wave = "rbxassetid://507770239",
	Point = "rbxassetid://507770453",
	Cheer = "rbxassetid://507770677",
	Dance = "rbxassetid://507771019",
}

local SKIN = { Color3.fromRGB(255, 220, 190), Color3.fromRGB(234, 184, 146), Color3.fromRGB(196, 140, 100), Color3.fromRGB(140, 96, 66), Color3.fromRGB(96, 64, 44) }
local CLOTH = { Color3.fromRGB(200, 40, 52), Color3.fromRGB(32, 128, 66), Color3.fromRGB(40, 90, 170), Color3.fromRGB(240, 240, 245), Color3.fromRGB(120, 60, 140), Color3.fromRGB(230, 160, 40), Color3.fromRGB(70, 70, 80) }
local PANTS = { Color3.fromRGB(40, 44, 60), Color3.fromRGB(80, 56, 40), Color3.fromRGB(30, 30, 34), Color3.fromRGB(60, 80, 110) }

local rng = Random.new(2412)
local folder: Folder? = nil
local npcs = {}

local function pick(t)
	return t[rng:NextInteger(1, #t)]
end

local function setupGroups()
	pcall(function()
		PhysicsService:RegisterCollisionGroup(NPC_GROUP)
	end)
	pcall(function()
		PhysicsService:RegisterCollisionGroup(PLAYER_GROUP)
	end)
	PhysicsService:CollisionGroupSetCollidable(NPC_GROUP, PLAYER_GROUP, false)
	PhysicsService:CollisionGroupSetCollidable(NPC_GROUP, NPC_GROUP, false)
	local function tagChar(char: Model)
		for _, d in ipairs(char:GetDescendants()) do
			if d:IsA("BasePart") then
				d.CollisionGroup = PLAYER_GROUP
			end
		end
		char.DescendantAdded:Connect(function(d)
			if d:IsA("BasePart") then
				d.CollisionGroup = PLAYER_GROUP
			end
		end)
	end
	local function onPlayer(p: Player)
		p.CharacterAdded:Connect(tagChar)
		if p.Character then
			tagChar(p.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end
end

local function weldTo(part: BasePart, to: BasePart, offset: CFrame)
	part.CFrame = to.CFrame * offset
	part.Anchored = false
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = part
	w.Parent = part
end

local function accessory(model: Model, kind: string, color: Color3)
	local head = model:FindFirstChild("Head") :: BasePart?
	local torso = (model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso")) :: BasePart?
	if not head then
		return
	end
	local function p(size, shape, col, mat)
		local x = Instance.new("Part")
		x.Size = size
		x.Shape = shape or Enum.PartType.Block
		x.Color = col
		x.Material = mat or Enum.Material.Fabric
		x.TopSurface, x.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		x.Parent = model
		return x
	end
	if kind == "Santa" or kind == "Elf" then
		local hatCol = kind == "Santa" and Color3.fromRGB(200, 30, 40) or Color3.fromRGB(30, 140, 60)
		local brim = p(Vector3.new(0.5, 1.45, 1.45), Enum.PartType.Cylinder, Color3.fromRGB(250, 250, 252))
		weldTo(brim, head, CFrame.new(0, 0.55, 0) * CFrame.Angles(0, 0, math.rad(90)))
		local cone = p(Vector3.new(1.1, 1.2, 1.1), Enum.PartType.Block, hatCol)
		weldTo(cone, head, CFrame.new(0, 1.15, 0.1) * CFrame.Angles(math.rad(-12), 0, 0))
		local tip = p(Vector3.new(0.7, 0.8, 0.7), Enum.PartType.Block, hatCol)
		weldTo(tip, head, CFrame.new(0, 1.75, 0.35) * CFrame.Angles(math.rad(-30), 0, 0))
		local pom = p(Vector3.new(0.5, 0.5, 0.5), Enum.PartType.Ball, Color3.fromRGB(250, 250, 252))
		weldTo(pom, head, CFrame.new(0, 2.05, 0.65))
	elseif kind == "Beanie" then
		local b = p(Vector3.new(1.3, 0.7, 1.3), Enum.PartType.Block, color, Enum.Material.Fabric)
		weldTo(b, head, CFrame.new(0, 0.55, 0))
		local pom = p(Vector3.new(0.45, 0.45, 0.45), Enum.PartType.Ball, Color3.fromRGB(250, 250, 252))
		weldTo(pom, head, CFrame.new(0, 1.0, 0))
	end
	if torso and kind ~= "Elf" then
		local scarf = p(Vector3.new(2.1, 0.45, 1.25), Enum.PartType.Block, pick(CLOTH), Enum.Material.Fabric)
		weldTo(scarf, torso, CFrame.new(0, torso.Size.Y / 2 - 0.05, 0))
		local tail = p(Vector3.new(0.45, 1.1, 0.2), Enum.PartType.Block, scarf.Color, Enum.Material.Fabric)
		weldTo(tail, torso, CFrame.new(0.5, torso.Size.Y / 2 - 0.7, -0.66))
	end
end

local function makeNPC(name: string, look: string?): (Model?, Humanoid?)
	local desc = Instance.new("HumanoidDescription")
	local skin = pick(SKIN)
	desc.HeadColor = skin
	desc.LeftArmColor = skin
	desc.RightArmColor = skin
	local shirt = look == "Santa" and Color3.fromRGB(200, 30, 40) or (look == "Elf" and Color3.fromRGB(30, 140, 60) or pick(CLOTH))
	desc.TorsoColor = shirt
	local pants = look == "Santa" and Color3.fromRGB(200, 30, 40) or pick(PANTS)
	desc.LeftLegColor = pants
	desc.RightLegColor = pants
	local s = rng:NextNumber(0.92, 1.06)
	desc.HeightScale = look == "Elf" and 0.85 or s
	desc.WidthScale = rng:NextNumber(0.9, 1.05)
	desc.DepthScale = 1
	desc.HeadScale = 1
	local ok, model = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok or not model then
		warn("[STXv2] NPC create failed", model)
		return nil, nil
	end
	model.Name = name
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum then
		model:Destroy()
		return nil, nil
	end
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	hum.MaxHealth = math.huge
	hum.Health = math.huge
	hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	-- az Animate LocalScript szerveren nem fut: eltávolítjuk, mi animálunk
	local animate = model:FindFirstChild("Animate")
	if animate then
		animate:Destroy()
	end
	accessory(model, look or pick({ "Beanie", "Beanie", "Santa", "None" }), pick(CLOTH))
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CollisionGroup = NPC_GROUP
			d.CastShadow = false
		end
	end
	model:SetAttribute("NPC", true)
	return model, hum
end

local function loadAnims(hum: Humanoid)
	local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = hum
	local tracks = {}
	for k, id in pairs(ANIM) do
		local a = Instance.new("Animation")
		a.AnimationId = id
		local ok, tr = pcall(function()
			return animator:LoadAnimation(a)
		end)
		if ok and tr then
			tracks[k] = tr
		end
	end
	for _, k in ipairs({ "Idle", "Idle2", "Walk", "Run", "Dance" }) do
		if tracks[k] then
			tracks[k].Looped = true
			tracks[k].Priority = Enum.AnimationPriority.Core
		end
	end
	for _, k in ipairs({ "Wave", "Point", "Cheer" }) do
		if tracks[k] then
			tracks[k].Priority = Enum.AnimationPriority.Action
		end
	end
	return tracks
end

-- mozgás-animáció: a Humanoid.Running sebességéhez igazítva
local function autoAnimate(hum: Humanoid, tracks, runner: boolean?)
	local cur
	local function play(name, speed)
		local t = tracks[name]
		if not t then
			return
		end
		if cur ~= t then
			if cur then
				cur:Stop(0.25)
			end
			cur = t
			t:Play(0.25)
		end
		if speed then
			t:AdjustSpeed(speed)
		end
	end
	hum.Running:Connect(function(v)
		if v > 0.75 then
			if runner or v > 14 then
				play("Run", v / 16)
			else
				play("Walk", v / 10)
			end
		else
			play(rng:NextNumber() < 0.5 and "Idle" or "Idle2")
		end
	end)
	play("Idle")
end

local function spawnAt(model: Model, cf: CFrame)
	model:PivotTo(cf)
	model.Parent = folder
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		pcall(function()
			root:SetNetworkOwner(nil)
		end)
	end
	table.insert(npcs, model)
	return root
end

local function randomIn(a)
	return Vector3.new(rng:NextNumber(a.X1, a.X2), 0.5, rng:NextNumber(a.Z1, a.Z2))
end

-- sétáló: a saját területén belül céloz, néha megáll nézelődni / integet
local function wanderer(model: Model, hum: Humanoid, tracks, area)
	task.spawn(function()
		while model.Parent do
			local target = randomIn(area)
			hum:MoveTo(target)
			local done = false
			local c = hum.MoveToFinished:Connect(function()
				done = true
			end)
			local t0 = os.clock()
			while not done and os.clock() - t0 < 12 and model.Parent do
				task.wait(0.5)
			end
			c:Disconnect()
			local r = rng:NextNumber()
			if r < 0.15 and tracks.Wave then
				tracks.Wave:Play(0.2)
			elseif r < 0.22 and tracks.Point then
				tracks.Point:Play(0.2)
			end
			task.wait(rng:NextNumber(1.5, 6))
		end
	end)
end

-- álló NPC (árus / kántáló): rögzített gyökér, időnként gesztus
local function stander(model: Model, tracks, gestures: { string }, loop: string?)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = true
	end
	if loop and tracks[loop] then
		tracks[loop]:Play(0.3)
	elseif tracks.Idle then
		tracks.Idle:Play(0.3)
	end
	task.spawn(function()
		task.wait(rng:NextNumber(0, 6))
		while model.Parent do
			local g = tracks[pick(gestures)]
			if g then
				g:Play(0.2)
			end
			task.wait(rng:NextNumber(5, 12))
		end
	end)
end

local function jogger(model: Model, hum: Humanoid, path: { Vector3 }, startIndex: number, speed: number)
	hum.WalkSpeed = speed
	task.spawn(function()
		local i = startIndex
		while model.Parent do
			local p = path[i]
			hum:MoveTo(p + Vector3.new(0, 0.5, 0))
			local root = model:FindFirstChild("HumanoidRootPart")
			local t0 = os.clock()
			while root and model.Parent and (Vector3.new(root.Position.X, 0, root.Position.Z) - Vector3.new(p.X, 0, p.Z)).Magnitude > 4 and os.clock() - t0 < 6 do
				task.wait(0.15)
			end
			i = i % #path + 1
		end
	end)
end

function Life.Start(root: Instance)
	setupGroups()
	folder = Instance.new("Folder")
	folder.Name = "Life"
	folder.Parent = root
	local Village = require(script.Parent.Village)
	local RunLoop = require(script.Parent.RunLoop)

	-- árusok
	for i, cf in ipairs(Village.VendorSpots) do
		local look = (i % 5 == 0) and "Elf" or ((i % 3 == 0) and "Santa" or nil)
		local m, hum = makeNPC("Vendor" .. i, look)
		if m and hum then
			spawnAt(m, cf)
			stander(m, loadAnims(hum), { "Wave", "Point", "Wave" })
		end
		if i % 3 == 0 then
			task.wait()
		end
	end
	-- kántálók
	for i, cf in ipairs(Village.CarolSpots) do
		local m, hum = makeNPC("Caroler" .. i, i % 2 == 0 and "Santa" or "Beanie")
		if m and hum then
			spawnAt(m, cf)
			stander(m, loadAnims(hum), { "Cheer", "Wave" }, "Dance")
		end
	end
	-- vásárlók a faluban
	local areas = Village.Areas
	for i = 1, 12 do
		local area = areas[(i - 1) % #areas + 1]
		local m, hum = makeNPC("Shopper" .. i)
		if m and hum then
			hum.WalkSpeed = rng:NextNumber(6, 9)
			spawnAt(m, CFrame.new(randomIn(area) + Vector3.new(0, 3, 0)))
			local tr = loadAnims(hum)
			autoAnimate(hum, tr)
			wanderer(m, hum, tr, area)
		end
		task.wait()
	end
	-- sétálók a hubban (a cukorbot-sugárúton és a spawn előtt)
	local hubAreas = {
		{ X1 = -30, X2 = 30, Z1 = -290, Z2 = -110 },
		{ X1 = -30, X2 = 30, Z1 = -10, Z2 = 170 },
		{ X1 = -90, X2 = 90, Z1 = -415, Z2 = -345 },
	}
	for i = 1, 6 do
		local area = hubAreas[(i - 1) % #hubAreas + 1]
		local m, hum = makeNPC("Stroller" .. i)
		if m and hum then
			hum.WalkSpeed = rng:NextNumber(6, 8)
			spawnAt(m, CFrame.new(randomIn(area) + Vector3.new(0, 3, 0)))
			local tr = loadAnims(hum)
			autoAnimate(hum, tr)
			wanderer(m, hum, tr, area)
		end
		task.wait()
	end
	-- kocogók a Jingle Loopon
	local path = RunLoop.Waypoints()
	for i = 1, 4 do
		local m, hum = makeNPC("Jogger" .. i, i == 1 and "Santa" or "Beanie")
		if m and hum then
			local start = math.floor((i - 1) * #path / 4) + 1
			spawnAt(m, CFrame.new(path[start] + Vector3.new(0, 3, 0)))
			local tr = loadAnims(hum)
			autoAnimate(hum, tr, true)
			jogger(m, hum, path, start % #path + 1, rng:NextNumber(17, 21))
		end
		task.wait()
	end
	print(("[STXv2] life: %d NPCs"):format(#npcs))
end

return Life
