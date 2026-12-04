--!nonstrict
-- Steal The XMas v2 – futópad-rögzítés (kliens).
-- Felszállás: E gomb (ProximityPrompt) a futópad mellett, vagy ráugrik a szalagra. Ekkor a futószalag közepére kerül, és ott helyben fut
-- a konzol felé (magától, gombnyomás nélkül). Leszállni csak ugrással lehet.
-- Gyorsasággal sem lehet kicsúszni: rögzítés után a pozíciót minden képkockán visszaállítjuk,
-- a felszállást pedig az előző és a mostani pozíció közti szakaszon keressük (nagy sebességnél sem ugorja át).
-- Minden futópadra érvényes (ingyenes, szorzós és a pajta futópadjai is).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local Lock = {}

local SKIP = { Root = true, PromptAnchor = true, Collider = true, BeltAnchor = true }
local NAMES = { Treadmill = true, PaidTreadmill = true }
local LOCK_WALK = 16 -- helyben futás tempója (az animáció ehhez igazodik)
local RELOCK_DELAY = 0.45 -- ugrás után ennyi ideig nem rögzít újra

local pads = {}
local promptFolder = nil
local onPrompt = nil -- function(pad), lent definiálva

local function boundsIn(pivot: CFrame, parts)
	local mn, mx
	for _, d in ipairs(parts) do
		local cf, size = d.CFrame, d.Size
		for _, sx in ipairs({ -0.5, 0.5 }) do
			for _, sy in ipairs({ -0.5, 0.5 }) do
				for _, sz in ipairs({ -0.5, 0.5 }) do
					local p = pivot:PointToObjectSpace(cf * Vector3.new(size.X * sx, size.Y * sy, size.Z * sz))
					mn = mn and mn:Min(p) or p
					mx = mx and mx:Max(p) or p
				end
			end
		end
	end
	return mn, mx
end

-- a futópad "eleje" (konzol): név szerint, különben a legmagasabb, szinte teljes szélességű elem oldala
local function frontSide(pivot, body, mn, mx)
	local list = {}
	for _, d in ipairs(body) do
		local a = d
		while a and not NAMES[a.Name] do
			if a.Name:lower():find("console") then
				table.insert(list, d)
				break
			end
			a = a.Parent
		end
	end
	local cMn, cMx = boundsIn(pivot, list)
	if cMn and (cMx.Z - cMn.Z) < (mx.Z - mn.Z) * 0.5 then
		return (cMn.Z + cMx.Z) / 2 < 0, cMn, cMx
	end
	local best, bestTop
	for _, d in ipairs(body) do
		local lo, hi = boundsIn(pivot, { d })
		if (hi.X - lo.X) > (mx.X - mn.X) * 0.4 and (hi.Z - lo.Z) < (mx.Z - mn.Z) * 0.4 and (not bestTop or hi.Y > bestTop) then
			best, bestTop = { lo, hi }, hi.Y
		end
	end
	if best then
		return (best[1].Z + best[2].Z) / 2 < 0, best[1], best[2]
	end
	return true, nil, nil
end

local function scan()
	local w = workspace:FindFirstChild("STXv2World")
	if not w then
		return
	end
	local list = {}
	for _, m in ipairs(w:GetDescendants()) do
		if m:IsA("Model") and NAMES[m.Name] then
			local pivot = m:GetPivot()
			local body = {}
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") and not SKIP[d.Name] then
					table.insert(body, d)
				end
			end
			local mn, mx = boundsIn(pivot, body)
			if mn then
				local frontNeg, cMn, cMx = frontSide(pivot, body, mn, mx)
				local front, back
				if frontNeg then
					front = cMx and (cMx.Z + 0.9) or (mn.Z + 2.4)
					back = mx.Z - 0.6
				else
					front = cMn and (cMn.Z - 0.9) or (mx.Z - 2.4)
					back = mn.Z + 0.6
				end
				local zLo, zHi = math.min(front, back), math.max(front, back)
				-- a szalag tetejének magassága (helyi térben): DeckCollider / Belt teteje, különben becslés
				local deckY
				for _, d in ipairs(m:GetDescendants()) do
					if d:IsA("BasePart") and (d.Name == "DeckCollider" or d.Name == "Belt") then
						local _, hi = boundsIn(pivot, { d })
						deckY = math.max(deckY or -math.huge, hi.Y)
					end
				end
				table.insert(list, {
					Model = m,
					DeckY = deckY or (mn.Y + (mx.Y - mn.Y) * 0.25),
					CF = pivot,
					Mn = mn,
					Mx = mx,
					-- a szalag közepe (helyi térben) és a futás iránya (a konzol felé)
					Spot = Vector3.new((mn.X + mx.X) / 2, 0, (zLo + zHi) / 2),
					Dir = frontNeg and Vector3.new(0, 0, -1) or Vector3.new(0, 0, 1),
					ZLo = zLo,
					ZHi = zHi,
				})
			end
		end
	end
	pads = list
	-- E-gombos felszállás: minden padhoz egy helyi (csak kliens) láthatatlan horgony + prompt
	if not promptFolder or not promptFolder.Parent then
		promptFolder = Instance.new("Folder")
		promptFolder.Name = "STXTreadmillPrompts"
		promptFolder.Parent = workspace
	end
	local keep = {}
	for _, pad in ipairs(list) do
		local anchor = pad.Model:GetAttribute("_STXPromptKey") and promptFolder:FindFirstChild(pad.Model:GetAttribute("_STXPromptKey"))
		if not anchor then
			local key = "Pad" .. tostring(math.random(1, 1e9))
			pad.Model:SetAttribute("_STXPromptKey", key)
			anchor = Instance.new("Part")
			anchor.Name = key
			anchor.Anchored = true
			anchor.CanCollide = false
			anchor.CanQuery = false
			anchor.CanTouch = false
			anchor.Transparency = 1
			anchor.Size = Vector3.new(1, 1, 1)
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = "Hop on"
			pp.ObjectText = "Treadmill"
			pp.KeyboardKeyCode = Enum.KeyCode.E
			pp.GamepadKeyCode = Enum.KeyCode.ButtonX
			pp.HoldDuration = 0
			pp.MaxActivationDistance = 9
			pp.RequiresLineOfSight = false
			pp.UIOffset = Vector2.new(0, 0)
			pp.Parent = anchor
			anchor.Parent = promptFolder
		end
		anchor.CFrame = pad.CF * CFrame.new(pad.Spot + Vector3.new(0, pad.DeckY + 3, 0))
		local pp = anchor:FindFirstChildOfClass("ProximityPrompt")
		pad.Prompt = pp
		if pp and not pp:GetAttribute("_Wired") then
			pp:SetAttribute("_Wired", true)
			pp.Triggered:Connect(function()
				for _, cur in ipairs(pads) do
					if cur.Prompt == pp and onPrompt then
						onPrompt(cur)
						return
					end
				end
			end)
		end
		keep[anchor] = true
	end
	for _, a in ipairs(promptFolder:GetChildren()) do
		if not keep[a] then
			a:Destroy()
		end
	end
end

-- a pont a futószalag fölött van-e (a talajon mellette álló játékos gyökere alacsonyabban van)
local function onBelt(pad, worldPos)
	local p = pad.CF:PointToObjectSpace(worldPos)
	return p.X > pad.Mn.X and p.X < pad.Mx.X and p.Y > pad.Mn.Y + 3.7 and p.Y < pad.Mx.Y + 4 and p.Z > pad.ZLo - 0.5 and p.Z < pad.ZHi + 0.5
end

-- felszállás keresése az előző és a mostani pozíció közti szakaszon (nagy sebességnél se ugorja át)
local function findPad(from: Vector3, to: Vector3)
	local dist = (to - from).Magnitude
	if dist > 60 then
		from, dist = to, 0 -- teleport: nem futott át semmin
	end
	local steps = math.clamp(math.ceil(dist / 0.75), 1, 200)
	for _, pad in ipairs(pads) do
		if (pad.CF.Position - to).Magnitude < dist + 30 then
			for i = steps, 0, -1 do
				local q = from:Lerp(to, i / steps)
				if onBelt(pad, q) then
					return pad
				end
			end
		end
	end
	return nil
end

local AIR = { [Enum.HumanoidStateType.Jumping] = true, [Enum.HumanoidStateType.Freefall] = true }

local locked = nil -- { Pad, Hum }
local serverWalk = nil -- a szerver által beállított WalkSpeed (rögzítés alatt ezt tesszük félre)
local releasedAt = 0
local lastPos = nil

local function release(hum)
	if not locked then
		return
	end
	local was = locked.Hum
	if locked.Pad.Prompt then
		locked.Pad.Prompt.Enabled = true
	end
	locked = nil
	releasedAt = os.clock()
	if hum and hum == was and serverWalk then
		hum.WalkSpeed = serverWalk
	end
end

local function lockTo(pad, hum, root)
	serverWalk = hum.WalkSpeed
	local spot = pad.CF:PointToWorldSpace(pad.Spot)
	locked = { Pad = pad, Hum = hum }
	if pad.Prompt then
		pad.Prompt.Enabled = false
	end
	local dir = pad.CF:VectorToWorldSpace(pad.Dir)
	-- ha lentről jött (E a pad mellett), feldobjuk a szalag tetejére
	local y = root.Position.Y
	local deckTop = pad.CF:PointToWorldSpace(Vector3.new(0, pad.DeckY, 0)).Y
	local hip = 3.1
	local hum2 = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if hum2 then
		hip = hum2.HipHeight + root.Size.Y / 2 + 0.1
	end
	if y < deckTop + hip - 0.3 then
		y = deckTop + hip
	end
	root.CFrame = CFrame.lookAt(Vector3.new(spot.X, y, spot.Z), Vector3.new(spot.X + dir.X, y, spot.Z + dir.Z))
	root.AssemblyLinearVelocity = Vector3.new(0, math.min(root.AssemblyLinearVelocity.Y, 0), 0) -- a beérkező lendület elvész
end

-- fizika után: rögzítés és visszahúzás a szalag közepére
local function afterPhysics()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then
		if locked and locked.Pad.Prompt then
			locked.Pad.Prompt.Enabled = true
		end
		locked = nil
		lastPos = nil
		return
	end
	local pos = root.Position
	if locked then
		local pad = locked.Pad
		local spot = pad.CF:PointToWorldSpace(pad.Spot)
		local far = Vector3.new(pos.X - spot.X, 0, pos.Z - spot.Z).Magnitude > 12 -- a szerver máshová teleportálta
		if locked.Hum ~= hum or hum.Jump or AIR[hum:GetState()] or far then
			release(hum)
		else
			-- csak a vízszintes helyzetet húzzuk vissza: a sebesség marad (ettől fut az animáció), az ugrás szabad
			root.CFrame = CFrame.new(Vector3.new(spot.X, pos.Y, spot.Z)) * root.CFrame.Rotation
		end
	elseif #pads > 0 and not AIR[hum:GetState()] and not hum.Jump and os.clock() - releasedAt > RELOCK_DELAY then
		local pad = findPad(lastPos or pos, pos)
		if pad then
			lockTo(pad, hum, root)
		end
	end
	lastPos = root.Position
end

-- a vezérlés után: rögzítve magától fut a konzol felé (a játékos irányítását felülírjuk, az ugrást nem)
local function driveRun()
	if not locked then
		return
	end
	local hum = locked.Hum
	if not hum or not hum.Parent then
		return
	end
	if hum.Jump then
		release(hum) -- ugrás: már ebben a képkockában elengedjük, a játékos maga irányít
		return
	end
	if hum.WalkSpeed ~= LOCK_WALK then
		serverWalk = hum.WalkSpeed -- a szerver közben új értéket küldött: ezt állítjuk vissza leszálláskor
		hum.WalkSpeed = LOCK_WALK
	end
	hum:Move(locked.Pad.CF:VectorToWorldSpace(locked.Pad.Dir), false)
end

onPrompt = function(pad)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if locked or not root or not hum or hum.Health <= 0 then
		return
	end
	lockTo(pad, hum, root)
	lastPos = root.Position
end

function Lock.Init()
	task.spawn(function()
		while true do
			pcall(scan)
			task.wait(#pads == 0 and 2 or 10)
		end
	end)
	RunService:BindToRenderStep("STXv2TreadmillRun", Enum.RenderPriority.Input.Value + 1, function()
		local ok, err = pcall(driveRun)
		if not ok then
			warn("[STXv2] treadmill run", err)
		end
	end)
	RunService.PostSimulation:Connect(function()
		local ok, err = pcall(afterPhysics)
		if not ok then
			warn("[STXv2] treadmill lock", err)
		end
	end)
end

return Lock
