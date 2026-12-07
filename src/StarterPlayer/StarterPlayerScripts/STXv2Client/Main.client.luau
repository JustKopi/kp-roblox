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
task.spawn(require(script.Parent:WaitForChild("BarnView")).Init)
task.spawn(require(script.Parent:WaitForChild("SecretFX")).Init) -- titkos dísz közelében sötét kép -- pajta-tető elhalványítása, ha bent vagy
task.spawn(require(script.Parent:WaitForChild("BiomeLighting")).Start) -- V4: B6–B15 saját fény/köd hangulata

UI.ShakeFn = FX.Shake

local state = nil
Remotes:WaitForChild("State").OnClientEvent:Connect(function(s)
	state = s
	UI.SetState(s)
end)

Remotes:WaitForChild("Notify").OnClientEvent:Connect(function(kind, d)
	if kind == "Toast" then
		UI.Toast(d.Text, d.Kind, d.All)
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
	local reb = player:GetAttribute("Rebirths") or 0
	for _, g in ipairs(gates:GetChildren()) do
		local need = g:GetAttribute("RequiredSpeed") or 0
		local open = speed >= need and reb >= (g:GetAttribute("RequiredRebirth") or 0)
		g.CanCollide = not open
		g.Transparency = open and 0.92 or 0.3
	end
end
player:GetAttributeChangedSignal("Speed"):Connect(updateGates)
player:GetAttributeChangedSignal("Rebirths"):Connect(updateGates)
task.defer(updateGates)

-- Díszek ajánlott Speedje: zöld, ha megvan, piros, ha még nincs --------------------------------------------
local REC_OK, REC_LOW = Color3.fromRGB(120, 235, 120), Color3.fromRGB(255, 110, 100)
local function colorRec(m: Instance)
	local rec = m:GetAttribute("RecSpeed")
	local tag = rec and m:IsA("Model") and m.PrimaryPart and m.PrimaryPart:FindFirstChild("Tag")
	local lbl = tag and tag:FindFirstChild("RecSpeed")
	if lbl then
		lbl.TextColor3 = (player:GetAttribute("Speed") or 0) >= rec and REC_OK or REC_LOW
	end
end
task.spawn(function()
	local eggs = worldRoot and worldRoot:WaitForChild("Eggs", 30)
	if not eggs then
		return
	end
	eggs.ChildAdded:Connect(function(m)
		task.defer(colorRec, m)
	end)
	local function all()
		for _, m in ipairs(eggs:GetChildren()) do
			colorRec(m)
		end
	end
	player:GetAttributeChangedSignal("Speed"):Connect(all)
	all()
end)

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

local Guides = require(game:GetService("ReplicatedStorage").STXv2.GameConfig.Guides)
ProximityPromptService.PromptTriggered:Connect(function(pp)
	local guide = pp:GetAttribute("GuideId")
	if guide then
		UI.Dialog(Guides[guide], pp.Parent)
		return
	end
	local panel = pp:GetAttribute("OpenPanel")
	if panel then
		if panel == "StyleShop" then
			UI.Open("Styles")
		elseif panel == "PetSellStand" then
			UI.Open("SellStand")
		elseif panel == "GiftDeliveryBoard" then
			UI.Open("Delivery")
		elseif panel == "LauncherShop" then
			UI.Open("Workshop")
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

-- Throwing (havas fegyverek) --------------------------------------------------------------------------------
local WCFG = Config.Weapons
local lastFire = -99
local lastSpecial = -99
local chargeFrom = nil -- os.clock(), amikor a töltés elkezdődött
local function canThrow()
	return player:GetAttribute("InArena") == true or player:GetAttribute("MiniZone") ~= nil
end
local function gear()
	local G = state and state.Gear or {}
	return WCFG.ById[G.Weapon or "W01"] or WCFG.Weapons[1], WCFG.ById[G.Snowball or "SnowFluff"] or WCFG.Snowballs[1], (G.Special and G.Special ~= "") and WCFG.ById[G.Special] or nil
end
UI.Gear = gear

-- irány: egyenes lövésnél a cél felé; ívesnél a kisebb dobási szög (vízszintes táv + magasság közelítés)
local function aimDir(origin: Vector3, target: Vector3, speed: number, g: number): Vector3
	local d = target - origin
	if g <= 0 then
		return d.Unit
	end
	local flat = Vector3.new(d.X, 0, d.Z)
	local x = math.max(1, flat.Magnitude)
	local v2 = speed * speed
	local disc = v2 * v2 - g * (g * x * x + 2 * d.Y * v2)
	local ang
	if disc < 0 then
		ang = math.rad(45) -- nem éri el: a legmesszebbre dob
	else
		ang = math.atan((v2 - math.sqrt(disc)) / (g * x))
	end
	return (flat.Unit * math.cos(ang) + Vector3.new(0, math.sin(ang), 0)).Unit
end

local function shotFX(def, ammo, origin: Vector3, dir: Vector3, special: boolean?)
	local color = (not special and ammo and ammo.Id ~= "SnowFluff") and ammo.Color or def.Color
	FX.Handle("LocalShot", { From = origin + dir * 2, Dir = dir, Speed = def.Speed, Range = def.Range, Gravity = def.Gravity, Color = color, Size = def.Size, Special = special }, UI)
end

local function fireAt(target: Vector3)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root or not state then
		return
	end
	local w, ammo = gear()
	local now = os.clock()
	if now - lastFire < w.Cooldown or now - lastSpecial < WCFG.Rules.SharedAttackLockSeconds then
		return
	end
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	if (target - origin).Magnitude < 0.1 then
		return
	end
	if w.Charge > 0 then
		-- töltés: első kérés indítja, teljes töltéskor magától lő
		if not chargeFrom then
			chargeFrom = now
			send("ChargeStart")
			UI.SetCharge(0)
			return
		end
		local k = (now - chargeFrom) / w.Charge
		UI.SetCharge(math.min(1, k))
		if k < 1 then
			return
		end
		chargeFrom = nil
		UI.SetCharge(nil)
	end
	lastFire = now
	local dir = aimDir(origin, target, w.Speed, w.Gravity)
	send("Fire", { Dir = dir })
	shotFX(w, ammo, origin, dir)
	for i = 2, w.Projectiles do
		task.delay((i - 1) * math.max(0.05, w.BurstInterval), function()
			local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if r then
				shotFX(w, ammo, r.Position + Vector3.new(0, 1.5, 0), dir)
			end
		end)
	end
end

local function throwAt(target: Vector3)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local _, _, sp = gear()
	if not root or not sp then
		if not sp then
			UI.Toast("No special equipped", "Info")
		end
		return
	end
	local now = os.clock()
	if now - lastSpecial < sp.Cooldown then
		return
	end
	lastSpecial = now
	chargeFrom = nil
	UI.SetCharge(nil)
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local dir = aimDir(origin, target, sp.Speed, sp.Gravity)
	send("ThrowSpecial", { Dir = dir })
	shotFX(sp, nil, origin, dir, true)
end
UI.SpecialReadyIn = function()
	local _, _, sp = gear()
	return sp and math.max(0, sp.Cooldown - (os.clock() - lastSpecial)) or 0
end
UI.FireReadyIn = function()
	local w = gear()
	return math.max(0, w.Cooldown - (os.clock() - lastFire))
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

local function autoTarget(): Vector3
	local t = nearestTarget()
	if t then
		return t
	end
	local cam = workspace.CurrentCamera
	return cam.CFrame.Position + cam.CFrame.LookVector * 150
end

-- érintős / hotbar gombok: töltős fegyvernél a gomb lenyomva tartás nélkül is végigtölt
local autoFire = false
UI.OnThrowButton = function()
	if not canThrow() then
		return UI.Toast("Blasters work in the Krampus Arena and at mini-boss platforms.", "Info")
	end
	local w = gear()
	if w.Charge > 0 then
		autoFire = true
	end
	fireAt(autoTarget())
end
UI.OnSpecialButton = function()
	if not canThrow() then
		return UI.Toast("Blasters work in the Krampus Arena and at mini-boss platforms.", "Info")
	end
	throwAt(autoTarget())
end

local function mouseTarget(): Vector3?
	local mouse = player:GetMouse()
	local hit = mouse.Hit and mouse.Hit.Position
	if hit then
		local t = nearestTarget()
		-- light aim assist: snap if the mouse ray passes near a target
		if t and (hit - t).Magnitude < 14 then
			hit = t
		end
	end
	return hit
end

local mouseHeld = false
UserInputService.InputBegan:Connect(function(input, processed)
	-- a Tab-ot a Roblox a játékoslistának is jelzi (processed = true), ezért előbb kezeljük; gépelés közben nem
	if input.KeyCode == Enum.KeyCode.Tab and not UserInputService:GetFocusedTextBox() then
		UI.ToggleHotbar()
		return
	end
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.One then
		send("Bonk")
	elseif input.KeyCode == Enum.KeyCode.G then
		send("Drop")
	elseif input.KeyCode == Enum.KeyCode.L then
		send("Lock")
	elseif input.KeyCode == Enum.KeyCode.B then
		UI.Open("Inventory")
	elseif (input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.Three) and canThrow() then
		local t = mouseTarget()
		if t then
			throwAt(t)
		end
	elseif input.KeyCode == Enum.KeyCode.Two and canThrow() then
		UI.OnThrowButton()
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 and canThrow() then
		mouseHeld = true
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		mouseHeld = false
		-- töltős fegyver: korai elengedés megszakít
		if chargeFrom and not autoFire then
			chargeFrom = nil
			UI.SetCharge(nil)
		end
	end
end)
RunService.RenderStepped:Connect(function()
	if not canThrow() then
		if chargeFrom then
			chargeFrom = nil
			autoFire = false
			UI.SetCharge(nil)
		end
		return
	end
	if mouseHeld then
		local hit = mouseTarget()
		if hit then
			fireAt(hit)
		end
	elseif autoFire then
		fireAt(autoTarget())
		if not chargeFrom then
			autoFire = false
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

-- Nagy sebességnél ne essen el / ne boruljon fel a karakter, ha nekimegy valaminek.
-- A humanoid állapotait a kliens (hálózati tulajdonos) dönti el, ezért itt is tiltani kell (a szerver Life.luau mellett).
local function noTrip(char: Model)
	local hum = char:WaitForChild("Humanoid", 10)
	local root = char:WaitForChild("HumanoidRootPart", 10)
	if not hum or not root then
		return
	end
	-- a szándékos leütés (őr elkapás, Heist) PlatformStand-et használ, azt nem tiltjuk
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	-- ha a test nagyon megbillen (ütközés nagy sebességnél), egyenesbe állítjuk; az irány megmarad
	local conn
	conn = game:GetService("RunService").Heartbeat:Connect(function()
		if not char.Parent then
			conn:Disconnect()
			return
		end
		if hum.Health > 0 and not hum.PlatformStand and not hum.Sit and root.CFrame.UpVector.Y < 0.7 then
			local look = root.CFrame.LookVector
			local flat = Vector3.new(look.X, 0, look.Z)
			if flat.Magnitude < 0.1 then
				flat = Vector3.new(0, 0, -1)
			end
			root.CFrame = CFrame.lookAt(root.Position, root.Position + flat.Unit)
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end)
end
if player.Character then
	task.spawn(noTrip, player.Character)
end
player.CharacterAdded:Connect(noTrip)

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
		return Vector3.new(0, 2, -440) -- a közös futópadok (a területek saját futópadjai megszűntek)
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
	elseif state and state.Job and state.Job.Active and state.Job.Target then
		local t = state.Job.Target
		target = Vector3.new(t[1], 2, t[3])
		text = state.Job.Return and "Gift Delivery: return to the board!" or ("Gift Delivery: bring the gifts to Gift Stop %d (%d/%d)"):format(state.Job.StopNo or 0, (state.Job.Next or 1) - 1, state.Job.Total or 3)
	end
	-- a Beállításokban kikapcsolható (felirat + jelzőcsík)
	if not UI.GuideOn() then
		text, target = nil, nil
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
			r.Text = state.Activity and ("+" .. string.format(state.TrainRate < 10 and "%.2f" or "%.0f", state.TrainRate) .. " Speed/s") or ""
		end
	end
end)

-- falnak rohanva a fizika az égbe lőhet: túl a láthatatlan falakon (160 stud).
-- Ugrás ~53, knockback max ~50 felfelé, ezért 80 fölötti emelkedés hiba; ha mégis felrepülsz, vissza az utolsó talajra.
local MAX_UP, MAX_RISE = 80, 45
local lastGround, prevPos = nil, nil
RunService.Heartbeat:Connect(function(dt)
	local c = player.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if not root or not h or h.PlatformStand or h.Sit or root.Anchored then
		lastGround, prevPos = nil, nil -- admin repülés / ülés / horgonyzás: nem figyeljük
		return
	end
	local pos = root.Position
	-- teleport (portál, respawn): egy frame alatt messzebb kerültünk, mint amit a sebesség magyaráz
	if prevPos and (pos - prevPos).Magnitude > root.AssemblyLinearVelocity.Magnitude * dt * 2 + 10 then
		lastGround = nil
	end
	prevPos = pos
	if h.FloorMaterial ~= Enum.Material.Air then
		lastGround = pos
		return
	end
	local v = root.AssemblyLinearVelocity
	if v.Y > MAX_UP then
		root.AssemblyLinearVelocity = Vector3.new(v.X, MAX_UP, v.Z)
	end
	if lastGround and pos.Y > lastGround.Y + MAX_RISE then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(lastGround) * root.CFrame.Rotation
	end
end)
