--!nonstrict
-- Steal The XMas v2 – client entry: remotes, input, gates, prompts, tutorial guide, training animation.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("STXv2")
local Data = require(Shared:WaitForChild("Data"))
local Config = Data.Config
local Remotes = Shared:WaitForChild("Remotes")
local Public = Shared:WaitForChild("Public")
local UI = require(script.Parent:WaitForChild("ClientUI"))
local FX = require(script.Parent:WaitForChild("ClientFX"))

local player = Players.LocalPlayer
local ActionRemote = Remotes:WaitForChild("Action")

local function send(action: string, payload)
	ActionRemote:FireServer(action, payload)
end

UI.Init(send)
task.spawn(require(script.Parent:WaitForChild("ClientAnim")).Init)
task.spawn(require(script.Parent:WaitForChild("Ambient")).Init) -- sebesség-érzet (FOV, szél) + madarak
task.spawn(require(script.Parent:WaitForChild("TreadmillLock")).Init) -- szorzós futópadon nem lehet átfutni
task.spawn(require(script.Parent:WaitForChild("AdminPanel")).Init) -- csak adminoknak (Studio-ban mindenkinek)
task.spawn(require(script.Parent:WaitForChild("HeistHUD")).Init) -- Great Tree Heist kijelző

UI.ShakeFn = FX.Shake

local state = nil
Remotes:WaitForChild("State").OnClientEvent:Connect(function(s)
	state = s
	UI.SetState(s)
end)

Remotes:WaitForChild("Notify").OnClientEvent:Connect(function(kind, d)
	if kind == "Toast" then
		UI.Toast(d.Text, d.Kind)
	elseif kind == "Popup" then
		UI.Popup(d)
	elseif kind == "Spin" then
		UI.SpinResult(d)
	elseif kind == "Effect" then
		if d.Kind == "MiniSpawn" then
			UI.MiniBossCall(d.Data or {})
		else
			FX.Handle(d.Kind, d.Data or {}, UI)
		end
	elseif kind == "Chase" then
		FX.Shake(0.3, 0.3)
	elseif kind == "Hurt" then
		FX.Shake(0.2, 0.5)
	end
end)

-- World refs ------------------------------------------------------------------------------------------
local worldRoot = workspace:WaitForChild("STXv2World", 60)

local function myPlot()
	local id = player:GetAttribute("PlotId")
	local plots = worldRoot and worldRoot:FindFirstChild("Plots")
	return id and plots and plots:FindFirstChild("Plot" .. id)
end

local function plotOrigin(): CFrame?
	local def = Config.Map.BasePositions[player:GetAttribute("PlotId") or 0]
	if not def then
		return nil
	end
	return CFrame.new(def.Position[1], def.Position[2], def.Position[3]) * CFrame.Angles(0, math.rad(def.Yaw or 0), 0)
end

UI.InOwnPlot = function()
	local o = plotOrigin()
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not o or not root then
		return false
	end
	local l = o:PointToObjectSpace(root.Position)
	return math.abs(l.X) <= 54 and math.abs(l.Z) <= 48 and l.Y < 40
end

-- Gates: collide locally while the player is too slow ------------------------------------------------------
local function updateGates()
	local gates = worldRoot and worldRoot:FindFirstChild("Gates")
	if not gates then
		return
	end
	local speed = player:GetAttribute("Speed") or 0
	for _, g in ipairs(gates:GetChildren()) do
		local need = g:GetAttribute("RequiredSpeed") or 0
		local open = speed >= need
		g.CanCollide = not open
		g.Transparency = open and 0.92 or 0.3
	end
end
player:GetAttributeChangedSignal("Speed"):Connect(updateGates)
task.defer(updateGates)

-- Bázis-zár: bezárt mező mindenkinek szilárd fal, kivéve a tulajdonost (helyi ütközés);
-- a tulajdonosnak áttetszőbb, hogy bentről ne vakítson.
local function watchLockField(ff: BasePart)
	local plotId = tonumber(ff.Parent and ff.Parent.Name:match("^Plot(%d+)$"))
	local function apply()
		local mine = plotId ~= nil and player:GetAttribute("PlotId") == plotId
		local locked = ff.Transparency < 1
		ff.CanCollide = locked and not mine
		if mine and locked and ff.Transparency < 0.85 then
			ff.Transparency = 0.85
		end
	end
	ff:GetPropertyChangedSignal("Transparency"):Connect(apply)
	player:GetAttributeChangedSignal("PlotId"):Connect(apply)
	apply()
end
task.spawn(function()
	local plots = worldRoot and worldRoot:WaitForChild("Plots", 30)
	if not plots then
		return
	end
	for _, d in ipairs(plots:GetDescendants()) do
		if d.Name == "LockField" and d:IsA("BasePart") then
			watchLockField(d)
		end
	end
	plots.DescendantAdded:Connect(function(d)
		if d.Name == "LockField" and d:IsA("BasePart") then
			watchLockField(d)
		end
	end)
end)

-- Prompts ---------------------------------------------------------------------------------------------------
local function setupPrompt(pp: ProximityPrompt)
	local owner = pp:GetAttribute("OwnerId")
	if owner and owner == player.UserId then
		pp.Enabled = false
	end
	local plotId = pp:GetAttribute("PlotId")
	if plotId and plotId ~= player:GetAttribute("PlotId") then
		pp.Enabled = false
	end
end
for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("ProximityPrompt") then
		setupPrompt(d)
	end
end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then
		task.defer(setupPrompt, d)
	end
end)
player:GetAttributeChangedSignal("PlotId"):Connect(function()
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d:GetAttribute("PlotId") then
			d.Enabled = d:GetAttribute("PlotId") == player:GetAttribute("PlotId")
		end
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(pp)
	local panel = pp:GetAttribute("OpenPanel")
	if panel then
		if panel == "StyleShop" then
			UI.Open("Styles")
		else
			UI.Open("Shop")
		end
		return
	end
	local product = pp:GetAttribute("Product")
	if product then
		UI.Popup({ Kind = "Product", Id = product })
	end
end)

-- Throwing --------------------------------------------------------------------------------------------------
local lastFire = 0
local function canThrow()
	return player:GetAttribute("InArena") == true or player:GetAttribute("MiniZone") ~= nil
end

local function fireAt(target: Vector3)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not state then
		return
	end
	local l = Config.Launchers[state.LauncherTier] or Config.Launchers[1]
	if os.clock() - lastFire < l.CooldownSeconds then
		return
	end
	lastFire = os.clock()
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local dir = (target - origin)
	if dir.Magnitude < 0.1 then
		return
	end
	dir = dir.Unit
	send("Fire", { Dir = dir })
	FX.Handle("LocalShot", { From = origin + dir * 2, Dir = dir, Speed = l.ProjectileSpeed, Range = l.Range, Tier = state.LauncherTier }, UI)
end

local function nearestTarget(): Vector3?
	local npc = worldRoot and worldRoot:FindFirstChild("NPC")
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not npc or not root then
		return nil
	end
	local best, bd = nil, Config.Combat.MobileAimAssistRange
	for _, m in ipairs(npc:GetChildren()) do
		if m:GetAttribute("Hittable") and m.PrimaryPart then
			local cf, size = m:GetBoundingBox()
			local d = (cf.Position - root.Position).Magnitude
			if d < bd then
				best, bd = cf.Position + Vector3.new(0, size.Y * 0.1, 0), d
			end
		end
	end
	return best
end

UI.OnThrowButton = function()
	local t = nearestTarget()
	if t then
		fireAt(t)
	else
		local cam = workspace.CurrentCamera
		fireAt(cam.CFrame.Position + cam.CFrame.LookVector * 150)
	end
end

local mouseHeld = false
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F then
		send("Bonk")
	elseif input.KeyCode == Enum.KeyCode.G then
		send("Drop")
	elseif input.KeyCode == Enum.KeyCode.L then
		send("Lock")
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and canThrow() then
		mouseHeld = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		mouseHeld = false
	end
end)
RunService.RenderStepped:Connect(function()
	if mouseHeld and canThrow() then
		local mouse = player:GetMouse()
		local hit = mouse.Hit and mouse.Hit.Position
		if hit then
			local t = nearestTarget()
			-- light aim assist: snap if the mouse ray passes near a target
			if t and (hit - t).Magnitude < 14 then
				hit = t
			end
			fireAt(hit)
		end
	end
end)

-- Training animation ------------------------------------------------------------------------------------------
local runTrack = nil
local function updateTrainingAnim()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	if player:GetAttribute("Training") then
		if not runTrack then
			local animate = char:FindFirstChild("Animate")
			local runVal = animate and animate:FindFirstChild("run")
			local anim = runVal and runVal:FindFirstChildOfClass("Animation")
			if anim then
				runTrack = animator:LoadAnimation(anim)
				runTrack.Priority = Enum.AnimationPriority.Action
				runTrack.Looped = true
			end
		end
		if runTrack and not runTrack.IsPlaying then
			runTrack:Play(0.2, 1, 1.6)
		end
	elseif runTrack then
		runTrack:Stop(0.2)
	end
end
player:GetAttributeChangedSignal("Training"):Connect(updateTrainingAnim)
player.CharacterAdded:Connect(function()
	runTrack = nil
end)

-- Tutorial guide: hint text + beam to the target ---------------------------------------------------------------------
local beam, a0, a1
local function ensureBeam()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	if not a0 or a0.Parent ~= root then
		a0 = Instance.new("Attachment")
		a0.Name = "GuideA"
		a0.Parent = root
		local anchor = workspace:FindFirstChild("STXv2_GuideAnchor") or Instance.new("Part")
		anchor.Name = "STXv2_GuideAnchor"
		anchor.Anchored = true
		anchor.CanCollide = false
		anchor.CanQuery = false
		anchor.Transparency = 1
		anchor.Size = Vector3.new(1, 1, 1)
		anchor.Parent = workspace
		a1 = anchor:FindFirstChild("GuideB") or Instance.new("Attachment")
		a1.Name = "GuideB"
		a1.Parent = anchor
		if beam then
			beam:Destroy()
		end
		beam = Instance.new("Beam")
		beam.Attachment0 = a0
		beam.Attachment1 = a1
		beam.Width0 = 1.2
		beam.Width1 = 1.2
		beam.FaceCamera = true
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 220, 110))
		beam.LightEmission = 1
		beam.Texture = "rbxassetid://446111271"
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = 3
		beam.TextureSpeed = 2
		beam.Transparency = NumberSequence.new(0.2)
		beam.Parent = root
	end
	return true
end

local TUT_TEXT = {
	Config.UI.Strings.Tutorial1 or "Step 1: Train on a treadmill.",
	Config.UI.Strings.Tutorial2 or "Step 2: Run to the marked nest.",
	Config.UI.Strings.Tutorial3 or "Step 3: Take the ornament and run!",
	Config.UI.Strings.Tutorial4 or "Step 4: Bring the ornament to your pen.",
	Config.UI.Strings.Tutorial5 or "Step 5: Buy a pen slot.",
}

local function guideTarget(step: number): Vector3?
	if step == 1 then
		local o = plotOrigin()
		local own = o and (o * CFrame.new(Config.Base.TreadmillOffset[1], 2, Config.Base.TreadmillOffset[3])).Position
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local shared = Vector3.new(0, 2, -440)
		if own and root and (root.Position - own).Magnitude < (root.Position - shared).Magnitude then
			return own
		end
		return shared
	elseif step == 2 or step == 3 then
		local n = Config.Tutorial.Nest
		return Vector3.new(n[1], 2, n[3])
	elseif step == 4 then
		local o = plotOrigin()
		return o and (o.Position + Vector3.new(0, 2, 0))
	elseif step == 5 then
		local s = Config.Map.Shops[2]
		return Vector3.new(s.Position[1], 2, s.Position[3])
	end
	return nil
end

local function updateGuide()
	local step = state and state.Tutorial or 99
	local target = nil
	local text = nil
	if step <= 5 then
		text = TUT_TEXT[step]
		if step == 1 then
			text = ("Step 1: Train on a treadmill to %d Speed (%d/%d)"):format(Config.Tutorial.Steps[1].Target, math.floor(state.Speed), Config.Tutorial.Steps[1].Target)
		elseif step == 4 and state.Carrying == nil then
			text = "Step 4: Grab an ornament again and bring it home!"
		end
		target = guideTarget(step)
		if step == 3 and state.Carrying then
			target = guideTarget(4)
		end
	elseif state and state.Carrying then
		text = nil
		target = guideTarget(4)
	end
	UI.SetHint(text)
	if target and ensureBeam() then
		a1.Parent.Position = target
		beam.Enabled = true
	elseif beam then
		beam.Enabled = false
	end
end

-- Periodic UI tick --------------------------------------------------------------------------------------------------------
local lastStorm = nil
task.spawn(function()
	while true do
		task.wait(0.25)
		local now = workspace:GetServerTimeNow()
		pcall(UI.Tick, Public, now)
		pcall(updateGuide)
		local storm = Public:GetAttribute("EventId") == "Snowstorm"
		if storm ~= lastStorm then
			lastStorm = storm
			FX.SetStorm(storm)
		end
		if state then
			local r = UI.Refs.Rate
			r.Text = player:GetAttribute("Training") and ("+" .. string.format(state.TrainRate < 10 and "%.1f" or "%.0f", state.TrainRate) .. "/s") or ""
		end
	end
end)
