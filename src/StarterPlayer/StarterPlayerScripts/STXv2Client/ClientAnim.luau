--!nonstrict
-- Steal The XMas v2 – kliensoldali, procedurális animációk (csak kinézet, nem replikálódik):
--   Anim = "Walk"  (őrök, minibossok, Krampus, minionok): mozgáskor ugrálós-billegő járás, álló helyzetben "levegővétel"
--   Anim = "Pet"   (petek a karámban): testrészenkénti animáció fajtánként (járás, totyogás, repkedés, farokcsóválás, pislogás)
--   Anim = "Egg"   (tojások fészken / karámban): időnkénti ringatózás
--   BeltAnchor     (futópadok): mozgó szalagcsíkok, gyorsabban ha valaki fut rajta
-- A Walk modellek Weld-del (AnimWeld) vannak a Root-hoz rögzítve; a kliens a C0-t tolja el helyben.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Anim = {}
local player = Players.LocalPlayer

local walkers = {} -- model -> state
local statics = {} -- model -> state
local belts = {} -- anchor -> state

local CULL = 220 -- ennél távolabb nem animálunk

local function camPos()
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position or Vector3.zero
end

local function addWalker(m: Model, tries: number?)
	if walkers[m] or not m.Parent then
		return
	end
	local root = m.PrimaryPart or m:FindFirstChild("Root")
	local function retry()
		if (tries or 0) < 4 then
			task.delay(1, addWalker, m, (tries or 0) + 1)
		end
	end
	if not root then
		return retry()
	end
	local welds = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Weld") and d.Name == "AnimWeld" and d.Part0 == root then
			table.insert(welds, { W = d, Base = d.C0 })
		end
	end
	if #welds == 0 then
		return retry()
	end
	local _, size = m:GetBoundingBox()
	walkers[m] = { Root = root, Welds = welds, H = math.max(2, size.Y), Phase = math.random() * 6, Blend = 0 }
end

local function addStatic(m: Model, kind: string, tries: number?)
	if statics[m] or not m.Parent then
		return
	end
	local root = m.PrimaryPart
	if not root then
		if (tries or 0) < 4 then
			task.delay(1, addStatic, m, kind, (tries or 0) + 1)
		end
		return
	end
	if not root.Anchored then
		return
	end
	statics[m] = { Kind = kind, Base = m:GetPivot(), Last = nil, Seed = math.random() * 10 }
end

local function addBelt(a: BasePart)
	if belts[a] then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "BeltFX"
	local L, W = a.Size.Z, a.Size.X
	local base = Instance.new("Part")
	base.Anchored, base.CanCollide, base.CanQuery, base.CanTouch, base.CastShadow = true, false, false, false, false
	base.Material = Enum.Material.SmoothPlastic
	base.Color = Color3.fromRGB(38, 40, 50)
	base.Size = Vector3.new(W, 0.1, L)
	base.CFrame = a.CFrame
	base.Parent = folder
	local slats = {}
	local N = 7
	for i = 1, N do
		local s = Instance.new("Part")
		s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
		s.Material = Enum.Material.SmoothPlastic
		s.Color = Color3.fromRGB(95, 100, 120)
		s.Size = Vector3.new(W * 0.94, 0.12, 0.22)
		s.Parent = folder
		slats[i] = s
	end
	folder.Parent = workspace.CurrentCamera -- csak helyi
	belts[a] = { Anchor = a, Folder = folder, Slats = slats, Off = 0, Speed = 3 }
end

-- Petek: testrészenkénti procedurális animáció ---------------------------------------------------------------
-- Fajta a részek nevéből: szárny → "Fly" (bagoly, sárkány), uszony → "Waddle" (pingvin), különben "Walk" (négylábú).
-- Állapotgép: Idle (lélegzés, fejforgatás, fülrezgés, pislogás) → Walk (kis séta a helyén, lábak felváltva)
-- → Hop (örömugrás pörgéssel). A Root nem mozog (a szerver azt helyezi át), a látható részeket a kliens rakja.
local HEADSET = { Head = 1, Muzzle = 1, Nose = 1, EyeL = 1, EyeR = 1, AntlerL = 1, AntlerForkL = 1, AntlerR = 1, AntlerForkR = 1, Beak = 1, HornL = 1, HornR = 1, EyePatchL = 1, EyePatchR = 1, EarL = 1, EarR = 1 }
local pets = {} -- model -> state

local function J(joint: Vector3, r: CFrame)
	return CFrame.new(joint) * r * CFrame.new(-joint)
end

local function addPet(m: Model, tries: number?)
	if pets[m] or not m.Parent then
		return
	end
	local root = m.PrimaryPart
	local function retry()
		if (tries or 0) < 4 then
			task.delay(1, addPet, m, (tries or 0) + 1)
		end
	end
	if not root then
		return retry()
	end
	if not root.Anchored then
		return
	end
	local base = root.CFrame
	local parts, head, wing, flip = {}, nil, false, false
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root then
			local e = { P = d, Rel = base:ToObjectSpace(d.CFrame), N = d.Name, Sz = d.Size }
			if d.Name == "Head" then
				head = e
			elseif d.Name:find("^Wing") then
				wing = true
			elseif d.Name:find("^Flipper") then
				flip = true
			end
			table.insert(parts, e)
		end
	end
	if #parts == 0 then
		return retry()
	end
	local _, size = m:GetBoundingBox()
	local H = math.max(1, size.Y)
	local neck = head and (head.Rel.Position + Vector3.new(0, -head.Sz.Y * 0.45, head.Sz.Z * 0.35)) or Vector3.new(0, H * 0.6, 0)
	local eyes = {}
	for _, e in ipairs(parts) do
		local n, pos, sz = e.N, e.Rel.Position, e.Sz
		e.Side = pos.X < 0 and -1 or 1
		if n:find("^Foot%d") then
			e.K = "Foot"
			e.Joint = pos + Vector3.new(0, sz.Y * 1.1, 0)
			e.Ph = ((pos.X < 0) == (pos.Z < 0)) and 0 or math.pi -- átlós lábpárok
		elseif n == "EarL" or n == "EarR" then
			e.K = "Ear"
			e.Joint = pos - Vector3.new(0, sz.Y * 0.45, 0)
		elseif HEADSET[n] then
			e.K = "Head"
			if n == "EyeL" or n == "EyeR" then
				table.insert(eyes, e)
			end
		elseif n == "Tail" then
			e.K = "Tail"
			e.Vertical = sz.Y > sz.Z
			local zs = pos.Z >= 0 and 1 or -1
			e.Joint = e.Vertical and (pos - Vector3.new(0, sz.Y * 0.42, 0)) or (pos - Vector3.new(0, 0, zs * sz.Z * 0.42))
		elseif n:find("^Wing") or n:find("^Flipper") then
			e.K = "Wing"
			e.Joint = pos + Vector3.new(-e.Side * sz.X * 0.5, sz.Y > sz.X and sz.Y * 0.4 or 0, 0)
		else
			e.K = "Body"
		end
	end
	pets[m] = {
		Root = root,
		Parts = parts,
		Eyes = eyes,
		Neck = neck,
		H = H,
		Kind = wing and "Fly" or (flip and "Waddle" or "Walk"),
		Seed = math.random() * 10,
		State = "Idle",
		Until = os.clock() + 1 + math.random() * 3,
		Pos = Vector3.zero,
		Goal = Vector3.zero,
		Yaw = 0,
		Phase = 0,
		Walk = 0, -- 0..1 járás-keverés
		Air = 0, -- repülők lebegési magassága
		HopT = 0,
		BlinkAt = os.clock() + 1 + math.random() * 4,
	}
end

local function petNextState(st, t)
	local r = math.random()
	if st.State == "Walk" or st.State == "Hop" or r < 0.45 then
		st.State = "Idle"
		st.Until = t + 1.5 + math.random() * 3
	elseif r < 0.85 then
		st.State = "Walk"
		local R = st.H * 0.45
		local a = math.random() * math.pi * 2
		-- ha messze van a helyétől, inkább visszafelé indul
		st.Goal = st.Pos.Magnitude > R * 0.6 and Vector3.zero or Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
		st.Until = t + 4
	else
		st.State = "Hop"
		st.HopT = 0
		st.Until = t + 0.7
	end
end

local petParts, petCFs = {}, {}
local function stepPets(dt: number, cp: Vector3)
	local t = os.clock()
	table.clear(petParts)
	table.clear(petCFs)
	for m, st in pairs(pets) do
		if not m.Parent or not st.Root.Parent then
			pets[m] = nil
			continue
		end
		local base = st.Root.CFrame
		if (base.Position - cp).Magnitude > CULL then
			continue
		end
		local H = st.H
		if t >= st.Until then
			petNextState(st, t)
		end
		-- mozgás a cél felé
		local walking = false
		if st.State == "Walk" then
			local d = st.Goal - st.Pos
			local dist = d.Magnitude
			if dist < 0.05 then
				st.Until = t
			else
				local step = math.min(dist, H * 0.55 * dt)
				st.Pos += d.Unit * step
				local want = math.atan2(-d.X, -d.Z)
				local diff = (want - st.Yaw + math.pi) % (2 * math.pi) - math.pi
				st.Yaw += diff * math.min(1, dt * 6)
				walking = true
			end
		end
		st.Walk += ((walking and 1 or 0) - st.Walk) * math.min(1, dt * 6)
		st.Phase += dt * (walking and 10 or 0)
		local w = st.Walk
		local ph = st.Phase
		local s = st.Seed
		-- test
		local lift, pitch, roll, spin = 0, 0, 0, 0
		local breathe = math.sin(t * 2.2 + s) * H * 0.012
		if st.Kind == "Fly" then
			local wantAir = (walking or st.State == "Hop") and H * 0.35 or H * 0.08
			st.Air += (wantAir - st.Air) * math.min(1, dt * 3)
			lift = st.Air + math.sin(t * 3 + s) * H * 0.04
			pitch = -math.rad(10) * w
		elseif st.Kind == "Waddle" then
			lift = math.abs(math.sin(ph)) * H * 0.04 * w + breathe
			roll = math.sin(ph) * math.rad(12) * w
		else
			lift = math.abs(math.sin(ph)) * H * 0.05 * w + breathe
			pitch = math.sin(ph * 2) * math.rad(3) * w
		end
		if st.State == "Hop" then
			st.HopT += dt
			local k = math.clamp(st.HopT / 0.6, 0, 1)
			lift += math.sin(k * math.pi) * H * 0.35
			spin = k * math.pi * 2
		end
		local body = base * CFrame.new(st.Pos.X, lift, st.Pos.Z) * CFrame.Angles(0, st.Yaw + spin, 0) * CFrame.Angles(pitch, 0, roll)
		-- fej: körbenézés állva, bólogatás járás közben
		local look = (1 - w) * math.sin(t * 0.8 + s) * math.rad(25)
		local nod = w * math.sin(ph * 2) * math.rad(5) + (1 - w) * math.sin(t * 1.3 + s) * math.rad(4)
		local tilt = (1 - w) * math.sin(t * 0.5 + s * 2) * math.rad(8)
		local headCF = body * J(st.Neck, CFrame.Angles(nod, look, tilt))
		-- pislogás
		if t >= st.BlinkAt then
			st.BlinkAt = t + 2.5 + math.random() * 4
			st.BlinkEnd = t + 0.13
			for _, e in ipairs(st.Eyes) do
				e.P.Size = Vector3.new(e.Sz.X, e.Sz.Y * 0.15, e.Sz.Z)
			end
		elseif st.BlinkEnd and t >= st.BlinkEnd then
			st.BlinkEnd = nil
			for _, e in ipairs(st.Eyes) do
				e.P.Size = e.Sz
			end
		end
		local happy = (st.State == "Hop" or walking) and 1 or 0.35
		local wag = math.sin(t * (6 + 8 * happy) + s) * math.rad(28) * happy
		local flap
		if st.Kind == "Fly" then
			flap = math.sin(t * 16 + s) * math.rad(40) * math.clamp(st.Air / (H * 0.2), 0.25, 1)
		elseif st.Kind == "Waddle" then
			flap = math.rad(15) + math.sin(ph) * math.rad(25) * w + math.sin(t * 2 + s) * math.rad(4)
		else
			flap = 0
		end
		for _, e in ipairs(st.Parts) do
			local cf
			local k = e.K
			if k == "Body" then
				cf = body * e.Rel
			elseif k == "Head" then
				cf = headCF * e.Rel
			elseif k == "Ear" then
				local twitch = math.max(0, math.sin(t * 1.7 + s + e.Side)) ^ 8 * math.rad(25)
				cf = headCF * J(e.Joint, CFrame.Angles(0, 0, e.Side * (twitch + w * math.sin(ph) * math.rad(10)))) * e.Rel
			elseif k == "Foot" then
				local fp = ph + e.Ph
				local swing = math.sin(fp) * math.rad(35) * w
				local up = math.max(0, -math.cos(fp)) * H * 0.05 * w
				if st.Kind == "Fly" then
					swing = math.sin(t * 2 + e.Ph) * math.rad(10) * math.clamp(st.Air / (H * 0.2), 0, 1)
					up = 0
				end
				cf = body * CFrame.new(0, up, 0) * J(e.Joint, CFrame.Angles(swing, 0, 0)) * e.Rel
			elseif k == "Tail" then
				cf = body * J(e.Joint, e.Vertical and CFrame.Angles(0, 0, wag) or CFrame.Angles(0, wag, 0)) * e.Rel
			elseif k == "Wing" then
				cf = body * J(e.Joint, CFrame.Angles(0, 0, e.Side * flap)) * e.Rel
			end
			table.insert(petParts, e.P)
			table.insert(petCFs, cf)
		end
	end
	if #petParts > 0 then
		workspace:BulkMoveTo(petParts, petCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- pálya: forgó érmék / díszek, ugrató padok (TrackBuilder attribútumai)
local spinners = {} -- model -> { Base, Dps }
local bouncers = {} -- part -> true
local bounceReady = 0

local function scan(inst: Instance)
	if inst:IsA("Model") and inst:GetAttribute("SpinDps") then
		task.defer(function()
			if inst.Parent then
				spinners[inst] = { Base = inst:GetPivot(), Dps = inst:GetAttribute("SpinDps"), A = math.random() * 360 }
			end
		end)
		return
	end
	if inst:IsA("BasePart") and inst:GetAttribute("BounceUp") then
		bouncers[inst] = true
	end
	if inst:IsA("Model") then
		local k = inst:GetAttribute("Anim")
		if k == "Walk" then
			task.defer(addWalker, inst)
		elseif k == "Pet" then
			task.defer(addPet, inst)
		elseif k == "Egg" then
			task.defer(addStatic, inst, k)
		end
	elseif inst:IsA("BasePart") and inst.Name == "BeltAnchor" then
		addBelt(inst)
	end
end

local function step(dt: number)
	local cp = camPos()
	local t = os.clock()
	-- járók
	for m, st in pairs(walkers) do
		if not m.Parent or not st.Root.Parent then
			walkers[m] = nil
		elseif (st.Root.Position - cp).Magnitude < CULL * 1.5 then
			local v = st.Root.AssemblyLinearVelocity
			local speed = Vector3.new(v.X, 0, v.Z).Magnitude
			local moving = speed > 1.5
			st.Blend += ((moving and 1 or 0) - st.Blend) * math.min(1, dt * 8)
			st.Phase += dt * (moving and (7 + math.min(speed, 40) * 0.12) or 2.2)
			local h = st.H
			local hop = math.abs(math.sin(st.Phase)) * h * 0.07 * st.Blend + (math.sin(st.Phase) * 0.5 + 0.5) * h * 0.012 * (1 - st.Blend)
			local roll = math.sin(st.Phase) * math.rad(8) * st.Blend
			local pitch = -math.rad(7) * st.Blend
			local off = CFrame.new(0, hop, 0) * CFrame.Angles(pitch, 0, roll)
			for _, w in ipairs(st.Welds) do
				if w.W.Parent then
					w.W.C0 = off * w.Base
				end
			end
		end
	end
	stepPets(dt, cp)
	-- forgó pálya-elemek
	for m, st in pairs(spinners) do
		if not m.Parent then
			spinners[m] = nil
		elseif (st.Base.Position - cp).Magnitude < CULL then
			st.A = (st.A + st.Dps * dt) % 360
			m:PivotTo(st.Base * CFrame.Angles(0, math.rad(st.A), 0) + Vector3.new(0, math.sin(t * 2 + st.A * 0.01) * 0.4, 0))
		end
	end
	-- ugrató padok (csak a saját karakter)
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if myRoot and t >= bounceReady then
		for p in pairs(bouncers) do
			if not p.Parent then
				bouncers[p] = nil
			else
				local l = p.CFrame:PointToObjectSpace(myRoot.Position)
				if math.abs(l.X) <= p.Size.X / 2 + 1 and math.abs(l.Z) <= p.Size.Z / 2 + 2 and l.Y > -1 and l.Y < 5 then
					bounceReady = t + (p:GetAttribute("BounceCooldown") or 3)
					local v = myRoot.AssemblyLinearVelocity
					myRoot.AssemblyLinearVelocity = Vector3.new(v.X * 1.2, p:GetAttribute("BounceUp") or 24, v.Z * 1.2) + myRoot.CFrame.LookVector * 10
					break
				end
			end
		end
	end
	-- tojások / gömbdíszek (rögzített modellek)
	for m, st in pairs(statics) do
		if not m.Parent then
			statics[m] = nil
		else
			local pv = m:GetPivot()
			-- ha a szerver máshová tette, új alap
			if st.Last and (pv.Position - st.Last.Position).Magnitude > 0.05 then
				st.Base = pv
			end
			if (st.Base.Position - cp).Magnitude < CULL then
				local cf
				if st.Kind == "Pet" then
					local bob = (math.sin(t * 2.4 + st.Seed) * 0.5 + 0.5) * 0.6
					local yaw = math.sin(t * 0.7 + st.Seed) * math.rad(18)
					local tilt = math.sin(t * 4.8 + st.Seed) * math.rad(3)
					cf = st.Base * CFrame.new(0, bob, 0) * CFrame.Angles(0, yaw, tilt)
				else
					-- tojás: 3 mp-enként rövid ringatózás
					local cyc = (t + st.Seed) % 3
					local wob = cyc < 0.8 and math.sin(cyc / 0.8 * math.pi * 4) * math.rad(9) * (1 - cyc / 0.8) or 0
					cf = st.Base * CFrame.Angles(0, 0, wob)
				end
				m:PivotTo(cf)
				st.Last = cf
			end
		end
	end
	-- futópad szalagok
	local chars = {}
	for _, p in ipairs(Players:GetPlayers()) do
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			table.insert(chars, hrp.Position)
		end
	end
	for a, st in pairs(belts) do
		if not a.Parent then
			st.Folder:Destroy()
			belts[a] = nil
		elseif (a.Position - cp).Magnitude < CULL then
			local busy = false
			for _, pos in ipairs(chars) do
				local lp = a.CFrame:PointToObjectSpace(pos)
				if math.abs(lp.X) < a.Size.X and math.abs(lp.Z) < a.Size.Z * 0.7 and lp.Y > 0 and lp.Y < 6 then
					busy = true
					break
				end
			end
			st.Speed += ((busy and 16 or 3) - st.Speed) * math.min(1, dt * 4)
			st.Off = (st.Off + st.Speed * dt) % a.Size.Z
			local L = a.Size.Z
			local n = #st.Slats
			for i, s in ipairs(st.Slats) do
				local z = ((i - 1) / n * L + st.Off) % L - L / 2
				s.CFrame = a.CFrame * CFrame.new(0, 0.06, z)
			end
		end
	end
end

function Anim.Init()
	local world = workspace:WaitForChild("STXv2World", 30)
	if not world then
		return
	end
	for _, d in ipairs(world:GetDescendants()) do
		scan(d)
	end
	world.DescendantAdded:Connect(scan)
	RunService.RenderStepped:Connect(step)
end

return Anim
