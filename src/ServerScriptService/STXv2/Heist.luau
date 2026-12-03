--!nonstrict
-- Steal The XMas v2 – "Great Tree Heist" (a pálya vége).
--
--   1) A pálya végén (Z ≈ 4900..5195) áll az Aranyfa. Ellopható (tartsd lenyomva az E-t).
--   2) Cipelés: a fa a hátadon van, ~10%-kal lassabb vagy, és a pálya MINDEN lénye rád vadászik:
--      a fészekőrök a biomjukból, és vadászok teremnek eléd / melléd. Ha elkapnak, a fa visszakerül.
--      A fát NEM haza kell vinni, hanem az Escape Arénába (a plaza keleti fala mögött).
--   3) Escape Aréna: a fa a szánra kerül, a kapu bezárul, és 45 mp-ig túl kell élni: a lények minden
--      irányból jönnek, egyre gyorsabban. Itt mindenki azonos tempóval fut (a Speed nem számít, ügyesség).
--   4) Siker: nagy jutalom (Cash, XP, ritka gömbdísz, "Tree Thief" cím). A fa 60 mp múlva újranő.
local Players = game:GetService("Players")

local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Npc = require(script.Parent.Npc)
local Eggs = require(script.Parent.Eggs)
local Guardians = require(script.Parent.Guardians)
local Mountains = require(script.Parent.Mountains)
local Config, Data, RB = Core.Config, Core.Data, Core.RB
local pub = Core.Public

local Heist = {}

-- geometria ------------------------------------------------------------------------------------------------------
local TREE_POS = Vector3.new(0, 0.3, 5120)
local ARENA = { X1 = 280, X2 = 600, Z1 = -640, Z2 = -340 }
Heist.Opening = { -510, -450 } -- nyílás a hub keleti falán (Style.luau)
local CENTER = Vector3.new((ARENA.X1 + ARENA.X2) / 2, 0, (ARENA.Z1 + ARENA.Z2) / 2)
local GATES = {
	Vector3.new(360, 0, ARENA.Z2 - 4),
	Vector3.new(520, 0, ARENA.Z2 - 4),
	Vector3.new(ARENA.X2 - 4, 0, -560),
	Vector3.new(ARENA.X2 - 4, 0, -420),
	Vector3.new(360, 0, ARENA.Z1 + 4),
	Vector3.new(520, 0, ARENA.Z1 + 4),
}

-- hangolás -------------------------------------------------------------------------------------------------------
local CARRY_MAX = 300 -- mp, ennyi idő alatt kell az arénába érni
local CARRY_WALK_MULT = 0.9
local HUNTER_EVERY, HUNTER_MAX = 2.4, 9
local HUNTER_SPEED_K = 0.9 -- a tolvaj aktuális sebességéhez képest
local GAUNTLET_SECONDS = 45
local GAUNTLET_WALK = 30
local G_SPEED_FROM, G_SPEED_TO = 19, 28.5
local G_EVERY_FROM, G_EVERY_TO = 3.2, 1.3
local G_MAX = 14
local CATCH_R = 4.6
local REGROW = 60
local FAIL_REGROW = 25

local RED, GOLD, WHITE, ICE, DARK = Color3.fromRGB(200, 40, 50), Color3.fromRGB(255, 200, 70), Color3.fromRGB(250, 252, 255), Color3.fromRGB(170, 220, 255), Color3.fromRGB(40, 44, 60)

local function part(parent, size: Vector3, cf: CFrame, color: Color3, collide: boolean?, mat: Enum.Material?, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanQuery = collide == true
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

local function signText(p: BasePart, text: string, face: Enum.NormalId, color: Color3?)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 24
	g.LightInfluence = 0
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color or WHITE
	l.TextStrokeTransparency = 0.3
	l.Text = text
	l.Parent = g
	return l
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

local function treeModel(height: number): Model
	local m = RB.AIModel("XmasTree", height)
	if not m then
		m = Instance.new("Model")
		local root = part(m, Vector3.new(1, 1, 1), CFrame.new(), WHITE, false)
		root.Name = "Root"
		root.Transparency = 1
		m.PrimaryPart = root
		part(m, Vector3.new(height * 0.6, height * 0.8, height * 0.6), CFrame.new(0, height * 0.5, 0), Color3.fromRGB(30, 130, 60), false, Enum.Material.Grass, Enum.PartType.Ball)
	end
	-- arany díszítés: csillag a csúcsán + izzás
	local star = part(m, Vector3.new(1, 1, 1) * math.max(1, height * 0.08), CFrame.new(0, height + height * 0.04, 0) * CFrame.Angles(0, 0, math.rad(45)), GOLD, false, Enum.Material.Neon)
	star.Name = "Star"
	light(star, GOLD, height * 1.2, 2.5)
	m.Name = "GreatTree"
	return m
end

local function setVisible(m: Model, on: boolean)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "Root" then
			if d:GetAttribute("BaseT") == nil then
				d:SetAttribute("BaseT", d.Transparency)
			end
			d.Transparency = on and d:GetAttribute("BaseT") or 1
		elseif d:IsA("Light") or d:IsA("ParticleEmitter") then
			d.Enabled = on
		end
	end
end

-- állapot ----------------------------------------------------------------------------------------------------------
local S = {
	State = "Ready", -- Ready | Carry | Gauntlet | Regrow
	Player = nil,
	Ends = 0,
	Hunters = {},
	NextHunter = 0,
	GroveTree = nil,
	Prompt = nil,
	BackTree = nil,
	SleighTree = nil,
	Blocker = nil,
	Folder = nil,
}
Heist.S = S

local function inArena(pos: Vector3): boolean
	return pos.X > ARENA.X1 + 2 and pos.X < ARENA.X2 and pos.Z > ARENA.Z1 and pos.Z < ARENA.Z2 and pos.Y < 40
end
Heist.InArena = inArena

local function publish()
	pub:SetAttribute("HeistState", S.State)
	pub:SetAttribute("HeistBy", S.Player and S.Player.DisplayName or nil)
	pub:SetAttribute("HeistEnds", S.Ends)
	if S.Player then
		S.Player:SetAttribute("Heist", (S.State == "Carry" or S.State == "Gauntlet") and S.State or nil)
	end
end

-- vadászok ---------------------------------------------------------------------------------------------------------
local function spawnHunter(pos: Vector3, speed: number)
	local defs = Config.Guardians
	local def = defs[Core.Rng:NextInteger(1, #defs)]
	local model = RB.Get(def.Id, def.Recipe, 8)
	model.Name = "Hunter"
	local target = S.Player and Core.Root(S.Player)
	local look = target and Vector3.new(target.Position.X, 0, target.Position.Z) or (pos + Vector3.new(0, 0, -1))
	if (look - pos).Magnitude < 0.5 then
		look = pos + Vector3.new(0, 0, -1)
	end
	local npc = Npc.new(model, CFrame.lookAt(pos, look), World.NPCFolder)
	npc.Model:SetAttribute("State", "Chase")
	npc:SignalAttack("Roar", 0.4)
	local bb = RB.Billboard(npc.Root, npc.Height + 1.5, 140, 30, 80)
	RB.Label(bb, "HUNTER", Color3.fromRGB(255, 90, 90), 20)
	local h = { Npc = npc, Speed = speed, Born = os.clock() }
	table.insert(S.Hunters, h)
	return h
end

local function clearHunters()
	for _, h in ipairs(S.Hunters) do
		h.Npc:Destroy()
	end
	table.clear(S.Hunters)
end

-- a fa a hátadon -------------------------------------------------------------------------------------------------
local function attachBackTree(player: Player)
	local root = Core.Root(player)
	if not root then
		return
	end
	local m = treeModel(7)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = false
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
		end
	end
	m:PivotTo(root.CFrame * CFrame.new(0, -1.6, 1.6) * CFrame.Angles(math.rad(12), 0, 0))
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			local w = Instance.new("WeldConstraint")
			w.Part0 = root
			w.Part1 = d
			w.Parent = d
		end
	end
	m.Parent = root.Parent
	S.BackTree = m
end

local function removeBackTree()
	if S.BackTree then
		S.BackTree:Destroy()
		S.BackTree = nil
	end
end

-- vége: siker / kudarc --------------------------------------------------------------------------------------------
local function finish()
	clearHunters()
	Guardians.StopHunt()
	removeBackTree()
	if S.SleighTree then
		S.SleighTree:Destroy()
		S.SleighTree = nil
	end
	if S.Blocker then
		S.Blocker.CanCollide = false
		S.Blocker.Transparency = 1
	end
	local p = S.Player
	if p then
		p:SetAttribute("Heist", nil)
		local s = Core.S[p]
		if s then
			s.heist = nil
			s.heistWalk = nil
			s.dirty = true
		end
	end
	S.Player = nil
end

local function regrowAfter(seconds: number)
	S.State = "Regrow"
	S.Ends = Core.Unix() + seconds
	publish()
	task.delay(seconds, function()
		if S.State == "Regrow" then
			S.State = "Ready"
			S.Ends = 0
			setVisible(S.GroveTree, true)
			S.Prompt.Enabled = true
			publish()
			Core.ToastAll("🎄 The Great Tree has regrown at the end of the track!", "Event")
		end
	end)
end

local function fail(reason: string, from: Vector3?)
	if S.State ~= "Carry" and S.State ~= "Gauntlet" then
		return
	end
	local p = S.Player
	local root = p and Core.Root(p)
	local hum = p and Core.Humanoid(p)
	if root and hum and from then
		local away = root.Position - from
		away = Vector3.new(away.X, 0, away.Z)
		away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, 1)
		hum.PlatformStand = true
		root.AssemblyLinearVelocity = away * 50 + Vector3.new(0, 40, 0)
		task.delay(1.4, function()
			if hum.Parent then
				hum.PlatformStand = false
			end
		end)
		Core.Effect("Caught", { Pos = root.Position })
	end
	local name = p and p.DisplayName or "The thief"
	finish()
	Core.ToastAll(("🎄 %s %s – the Great Tree returns to its grove."):format(name, reason), "Bad")
	regrowAfter(FAIL_REGROW)
end

local function succeed()
	local p = S.Player
	local s = p and Core.S[p]
	local name = p and p.DisplayName or "?"
	if p and s then
		local prof = s.profile
		local cash = math.floor(60000 * (1 + 0.5 * (prof.Rebirths or 0)) + Data.Level(prof.XP) * 800)
		Core.AddCash(p, cash)
		Core.AddXP(p, 450)
		prof.Titles["Tree Thief"] = true
		prof.Stats.TreeHeists = (prof.Stats.TreeHeists or 0) + 1
		-- a legritkább gömbdísz az utolsó biomból
		local rows = Config.EggsForBiome(Config.Biomes[#Config.Biomes].Id)
		local best
		for _, r in ipairs(rows or {}) do
			if not best or r.Weight < best.Weight then
				best = r
			end
		end
		if best then
			Eggs.GrantEgg(p, best.Id)
		end
		Core.Popup(p, { Kind = "BossReward", Cash = cash, XP = 450, Egg = best and best.Id or nil, Damage = 0, Name = "The Great Tree" })
		local root = Core.Root(p)
		Core.Effect("BossDefeat", { Pos = root and root.Position or CENTER })
	end
	finish()
	Core.ToastAll(("🎄 %s ESCAPED with the Great Tree! Legendary!"):format(name), "Event")
	regrowAfter(REGROW)
end

-- lopás ------------------------------------------------------------------------------------------------------------
local function steal(player: Player)
	local s = Core.S[player]
	if not s or S.State ~= "Ready" then
		return
	end
	if s.carrying then
		return Core.Toast(player, "Put down your ornament first!", "Warn")
	end
	if s.inArena then
		return
	end
	S.State = "Carry"
	S.Player = player
	S.Ends = Core.Unix() + CARRY_MAX
	S.NextHunter = os.clock() + 2
	s.heist = "Carry"
	setVisible(S.GroveTree, false)
	S.Prompt.Enabled = false
	attachBackTree(player)
	publish()
	s.dirty = true
	Core.ToastAll(("🎄 %s STOLE THE GREAT TREE! Every creature is hunting them!"):format(player.DisplayName), "Boss")
	Core.Toast(player, "RUN! Bring the tree to the ESCAPE ARENA – east of the plaza!", "Bad")
	Core.NotifyRemote:FireClient(player, "Chase", { Name = "Every creature" })
	Guardians.Hunt(player, function()
		local hum = Core.Humanoid(player)
		return hum and hum.WalkSpeed * 0.85 or 30
	end, function(p, from)
		if p == S.Player and S.State == "Carry" then
			fail("was caught by a guardian", from)
		end
	end)
end

local function startGauntlet()
	local p = S.Player
	local s = p and Core.S[p]
	if not s then
		return fail("vanished")
	end
	S.State = "Gauntlet"
	S.Ends = Core.Unix() + GAUNTLET_SECONDS
	S.Start = os.clock()
	S.NextHunter = os.clock() + 2.5
	s.heist = "Gauntlet"
	s.heistWalk = GAUNTLET_WALK
	clearHunters()
	Guardians.StopHunt()
	removeBackTree()
	-- a fa a szánra kerül
	local t = treeModel(22)
	t:PivotTo(CFrame.new(CENTER + Vector3.new(0, 1.6, 0)))
	t.Parent = S.Folder
	S.SleighTree = t
	-- kapu zár; aki még bent van (a tolvajon kívül), kikerül
	S.Blocker.CanCollide = true
	S.Blocker.Transparency = 0.45
	for plr in pairs(Core.S) do
		local r = Core.Root(plr)
		if plr ~= p and r and inArena(r.Position) then
			r.CFrame = CFrame.new(ARENA.X1 - 30, 4, (Heist.Opening[1] + Heist.Opening[2]) / 2)
		end
	end
	publish()
	s.dirty = true
	Core.ToastAll(("🎄 %s reached the Escape Arena – survive %d seconds!"):format(p.DisplayName, GAUNTLET_SECONDS), "Boss")
	Core.Toast(p, "The gates are sealed. SURVIVE! Keep moving!", "Bad")
end

-- fő ciklus ----------------------------------------------------------------------------------------------------------
local function tick()
	local p = S.Player
	if S.State ~= "Carry" and S.State ~= "Gauntlet" then
		return
	end
	local s = p and Core.S[p]
	local root = p and Core.Root(p)
	local hum = p and Core.Humanoid(p)
	if not s or not p.Parent then
		return fail("left the game")
	end
	if not root or not hum then
		return fail("fell")
	end
	local pos = root.Position
	local now = os.clock()
	if S.State == "Carry" then
		if Core.Unix() > S.Ends then
			return fail("ran out of time")
		end
		if inArena(pos) then
			return startGauntlet()
		end
		-- vadászok: a tolvaj ELÉ (a plaza felé, -Z) és mellé teremnek
		if now >= S.NextHunter and #S.Hunters < HUNTER_MAX then
			S.NextHunter = now + HUNTER_EVERY
			local v = root.AssemblyLinearVelocity
			local dir = Vector3.new(v.X, 0, v.Z)
			dir = dir.Magnitude > 4 and dir.Unit or Vector3.new(0, 0, -1)
			local side = Vector3.new(-dir.Z, 0, dir.X)
			local spot = pos + dir * Core.Rng:NextNumber(70, 115) + side * Core.Rng:NextNumber(-45, 45)
			spot = Vector3.new(math.clamp(spot.X, -225, 225), 0, spot.Z)
			if spot.Z > -300 then -- a hubban már nem terem
				spawnHunter(spot, hum.WalkSpeed * HUNTER_SPEED_K)
			end
		end
		for i = #S.Hunters, 1, -1 do
			local h = S.Hunters[i]
			local hp = h.Npc:Position()
			local d = Vector3.new(pos.X - hp.X, 0, pos.Z - hp.Z).Magnitude
			if d > 260 or now - h.Born > 40 then
				h.Npc:Destroy()
				table.remove(S.Hunters, i)
			else
				h.Speed = hum.WalkSpeed * HUNTER_SPEED_K
				h.Npc:MoveTo(pos, h.Speed, 0)
				if d <= CATCH_R and math.abs(pos.Y - hp.Y) < 9 then
					h.Npc:SignalAttack("Pounce", 0.1)
					return fail("was caught by a hunter", hp)
				end
			end
		end
	else -- Gauntlet
		if Core.Unix() >= S.Ends then
			return succeed()
		end
		if not inArena(pos) then
			-- a lezárt kapun elvileg nem lehet kijutni; ha mégis (pl. respawn): kudarc
			return fail("fled the arena")
		end
		local k = math.clamp((now - S.Start) / GAUNTLET_SECONDS, 0, 1)
		local speed = G_SPEED_FROM + (G_SPEED_TO - G_SPEED_FROM) * k
		if now >= S.NextHunter and #S.Hunters < G_MAX then
			S.NextHunter = now + (G_EVERY_FROM + (G_EVERY_TO - G_EVERY_FROM) * k)
			-- a tolvajtól legtávolabbi kapuk egyikéből
			local best, bd = GATES[1], -1
			for _ = 1, 3 do
				local g = GATES[Core.Rng:NextInteger(1, #GATES)]
				local d = (g - pos).Magnitude
				if d > bd then
					best, bd = g, d
				end
			end
			spawnHunter(best, speed)
			if k > 0.55 and #S.Hunters < G_MAX then
				spawnHunter(GATES[Core.Rng:NextInteger(1, #GATES)], speed * 0.92)
			end
		end
		for _, h in ipairs(S.Hunters) do
			local hp = h.Npc:Position()
			h.Speed = speed
			-- kis előrevetítés: a mozgás irányába vágnak
			local v = root.AssemblyLinearVelocity
			local lead = Vector3.new(v.X, 0, v.Z) * math.clamp((hp - pos).Magnitude / 60, 0, 0.6)
			local goal = pos + lead
			goal = Vector3.new(math.clamp(goal.X, ARENA.X1 + 4, ARENA.X2 - 4), 0, math.clamp(goal.Z, ARENA.Z1 + 4, ARENA.Z2 - 4))
			h.Npc:MoveTo(goal, speed, 0)
			local d = Vector3.new(pos.X - hp.X, 0, pos.Z - hp.Z).Magnitude
			if d <= CATCH_R and math.abs(pos.Y - hp.Y) < 9 then
				h.Npc:SignalAttack("Pounce", 0.1)
				return fail("was caught in the Escape Arena", hp)
			end
		end
	end
end

-- építés -------------------------------------------------------------------------------------------------------------
local function buildGrove(root: Instance)
	local f = Instance.new("Folder")
	f.Name = "TreeGrove"
	f.Parent = root
	-- jeges kör alakú tisztás, arany kőkör
	local floor = part(f, Vector3.new(0.4, 110, 110), CFrame.new(TREE_POS.X, 0.2, TREE_POS.Z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(205, 230, 255), true, Enum.Material.Ice, Enum.PartType.Cylinder)
	floor.Name = "GroveFloor"
	part(f, Vector3.new(1.2, 34, 34), CFrame.new(TREE_POS + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, true, Enum.Material.Marble, Enum.PartType.Cylinder).Name = "Pedestal"
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		local p = TREE_POS + Vector3.new(math.cos(a) * 44, 0, math.sin(a) * 44)
		local h = 10 + (i % 3) * 4
		local pillar = part(f, Vector3.new(3.4, h, 3.4), CFrame.new(p + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, a, math.rad(6)), ICE, true, Enum.Material.Glass)
		pillar.Transparency = 0.15
		pillar.Name = "IcePillar"
		local cap = part(f, Vector3.new(1.6, 1.6, 1.6), CFrame.new(p + Vector3.new(0, h + 1, 0)), (i % 2 == 0) and GOLD or RED, false, Enum.Material.Neon, Enum.PartType.Ball)
		light(cap, cap.Color, 18, 1.2)
	end
	-- figyelmeztető tábla a fa előtt (a plaza felé néz)
	local post = part(f, Vector3.new(1, 10, 1), CFrame.new(TREE_POS + Vector3.new(0, 5, -60)), Color3.fromRGB(120, 80, 50), true)
	post.Name = "SignPost"
	local board = part(f, Vector3.new(30, 7, 0.6), CFrame.new(TREE_POS + Vector3.new(0, 12, -60)), DARK, false)
	signText(board, "THE GREAT TREE\nsteal it… if you dare", Enum.NormalId.Front, GOLD)
	signText(board, "THE GREAT TREE\nsteal it… if you dare", Enum.NormalId.Back, GOLD)
	-- a fa + lopás-prompt
	local tree = treeModel(44)
	tree:PivotTo(CFrame.new(TREE_POS + Vector3.new(0, 1.2, 0)))
	tree.Parent = f
	local _, size = tree:GetBoundingBox()
	local col = part(f, Vector3.new(size.X * 0.25, size.Y, size.Z * 0.25), CFrame.new(TREE_POS + Vector3.new(0, size.Y / 2, 0)), WHITE, true)
	col.Transparency = 1
	col.Name = "TreeCollider"
	local anchor = part(f, Vector3.new(2, 2, 2), CFrame.new(TREE_POS + Vector3.new(0, 4, -14)), WHITE, false)
	anchor.Transparency = 1
	anchor.Name = "StealAnchor"
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Steal the Great Tree"
	pp.ObjectText = "Every creature will hunt you!"
	pp.HoldDuration = 2.5
	pp.MaxActivationDistance = 16
	pp.RequiresLineOfSight = false
	pp.Parent = anchor
	pp.Triggered:Connect(steal)
	S.GroveTree, S.Prompt = tree, pp
	-- aranyfény + szikrák a fán
	local glow = part(f, Vector3.new(1, 1, 1), CFrame.new(TREE_POS + Vector3.new(0, 20, 0)), GOLD, false)
	glow.Transparency = 1
	light(glow, GOLD, 60, 1.6)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(GOLD)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(1.5, 2.5)
	e.Rate = 25
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = glow
	glow:SetAttribute("TreeFX", true)
end

local function buildArena(root: Instance)
	local f = Instance.new("Folder")
	f.Name = "EscapeArena"
	f.Parent = root
	S.Folder = f
	local W = ARENA
	local cx, cz = (W.X1 + W.X2) / 2, (W.Z1 + W.Z2) / 2
	-- ugyanaz a hó, mint a hubban (Style.SNOW_*), hogy ne legyen anyagváltás
	local SNOW, SNOW_VAR = Color3.fromRGB(222, 230, 242), "STX_WhiteSnow"
	local floor = part(f, Vector3.new(W.X2 - W.X1 + 12, 2, W.Z2 - W.Z1 + 12), CFrame.new(cx, -1, cz), SNOW, true, Enum.Material.Snow)
	floor.Name = "ArenaGround"
	floor.MaterialVariant = SNOW_VAR
	-- folyosó a hub keleti falától (a fal-nyílásban fakapu van: Style.gateZ; külön krémszínű út-lap nincs)
	local o1, o2 = Heist.Opening[1], Heist.Opening[2]
	local corridor = part(f, Vector3.new(W.X1 - 250, 2, o2 - o1 + 8), CFrame.new((250 + W.X1) / 2, -1, (o1 + o2) / 2), SNOW, true, Enum.Material.Snow)
	corridor.Name = "ArenaCorridor"
	corridor.MaterialVariant = SNOW_VAR
	-- falak (nyugaton nyílás): a helyükön hegyek vannak (Mountains.luau), a fal láthatatlan, magas ütköző
	local WALL_H = 30
	local COLLIDER_H = 160
	local function wall(size, cf)
		local w = part(f, Vector3.new(size.X, COLLIDER_H, size.Z), cf + Vector3.new(0, (COLLIDER_H - size.Y) / 2, 0), Color3.fromRGB(70, 80, 110), true)
		w.Name = "Wall"
		w.Transparency = 1
	end
	wall(Vector3.new(W.X2 - W.X1 + 12, WALL_H, 6), CFrame.new(cx, WALL_H / 2, W.Z1 - 3))
	wall(Vector3.new(W.X2 - W.X1 + 12, WALL_H, 6), CFrame.new(cx, WALL_H / 2, W.Z2 + 3))
	wall(Vector3.new(6, WALL_H, W.Z2 - W.Z1), CFrame.new(W.X2 + 3, WALL_H / 2, cz))
	wall(Vector3.new(6, WALL_H, o1 - W.Z1), CFrame.new(W.X1 - 3, WALL_H / 2, (W.Z1 + o1) / 2))
	wall(Vector3.new(6, WALL_H, W.Z2 - o2), CFrame.new(W.X1 - 3, WALL_H / 2, (o2 + W.Z2) / 2))
	Mountains.AddX(W.Z1, 1, W.X1 - 6, W.X2 + 6)
	Mountains.AddX(W.Z2, -1, W.X1 - 6, W.X2 + 6)
	Mountains.AddZ(W.X2, -1, W.Z1, W.Z2)
	Mountains.AddZ(W.X1, 1, W.Z1, o1)
	Mountains.AddZ(W.X1, 1, o2, W.Z2)
	-- záró kapu (túlélés alatt szilárd)
	local blocker = part(f, Vector3.new(2, WALL_H, o2 - o1), CFrame.new(W.X1 - 1, WALL_H / 2, (o1 + o2) / 2), RED, false, Enum.Material.ForceField)
	blocker.Transparency = 1
	blocker.Name = "ArenaGate"
	S.Blocker = blocker
	-- kapu-ív és tábla (a hub felé)
	for _, z in ipairs({ o1 - 3, o2 + 3 }) do
		local pillar = part(f, Vector3.new(5, 36, 5), CFrame.new(W.X1 - 3, 18, z), RED, true)
		pillar.Name = "GatePillar"
		light(part(f, Vector3.new(2, 2, 2), CFrame.new(W.X1 - 3, 37, z), GOLD, false, Enum.Material.Neon, Enum.PartType.Ball), GOLD, 26, 2)
	end
	local beam = part(f, Vector3.new(2, 7, o2 - o1 + 10), CFrame.new(W.X1 - 3, 33, (o1 + o2) / 2), DARK, false)
	signText(beam, "ESCAPE ARENA", Enum.NormalId.Left, GOLD)
	signText(beam, "SURVIVE!", Enum.NormalId.Right, RED)
	-- akadályok: jégoszlopok, alacsony falak, hókupacok (fix elrendezés)
	local rng = Random.new(2512)
	local pillars = {
		{ 340, -400 }, { 400, -380 }, { 500, -385 }, { 560, -410 }, { 330, -500 }, { 380, -560 },
		{ 470, -580 }, { 550, -560 }, { 580, -490 }, { 505, -450 }, { 375, -455 }, { 430, -610 },
	}
	for _, p in ipairs(pillars) do
		local r = rng:NextNumber(4, 7)
		local h = rng:NextNumber(14, 24)
		local c = part(f, Vector3.new(h, r * 2, r * 2), CFrame.new(p[1], h / 2, p[2]) * CFrame.Angles(0, 0, math.rad(90)), ICE, true, Enum.Material.Glass, Enum.PartType.Cylinder)
		c.Transparency = 0.1
		c.Name = "IcePillar"
	end
	for _, w in ipairs({ { 440, -420, 0 }, { 440, -560, 0 }, { 360, -490, 90 }, { 520, -490, 90 }, { 330, -600, 35 }, { 560, -375, 35 } }) do
		local lw = part(f, Vector3.new(30, 5, 3), CFrame.new(w[1], 2.5, w[2]) * CFrame.Angles(0, math.rad(w[3]), 0), Color3.fromRGB(120, 85, 60), true, Enum.Material.Wood)
		lw.Name = "LowWall"
		part(f, Vector3.new(31, 1, 4), lw.CFrame * CFrame.new(0, 3, 0), WHITE, false, Enum.Material.Snow)
	end
	-- középen a szán-talapzat
	part(f, Vector3.new(1.4, 26, 26), CFrame.new(CENTER + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, true, Enum.Material.Marble, Enum.PartType.Cylinder).Name = "Sleigh"
	local runL = part(f, Vector3.new(1, 1, 18), CFrame.new(CENTER + Vector3.new(-5, 1.9, 0)), RED, true)
	runL.Name = "SleighRunner"
	part(f, Vector3.new(1, 1, 18), CFrame.new(CENTER + Vector3.new(5, 1.9, 0)), RED, true).Name = "SleighRunner"
	-- lény-barlangok (spawn-pontok)
	for _, g in ipairs(GATES) do
		local toC = (CENTER - g)
		local cf = CFrame.lookAt(g + Vector3.new(0, 6, 0), CENTER + Vector3.new(0, 6, 0))
		local mouth = part(f, Vector3.new(16, 12, 2), cf * CFrame.new(0, 0, 1.5), Color3.fromRGB(15, 15, 22), false)
		mouth.Name = "CaveMouth"
		local eye1 = part(f, Vector3.new(1, 1, 0.4), cf * CFrame.new(-2, 2, 0.2), Color3.fromRGB(255, 50, 50), false, Enum.Material.Neon)
		part(f, Vector3.new(1, 1, 0.4), cf * CFrame.new(2, 2, 0.2), Color3.fromRGB(255, 50, 50), false, Enum.Material.Neon)
		light(eye1, Color3.fromRGB(255, 60, 60), 14, 1)
		local _ = toC
	end
	-- fények
	for _, p in ipairs({ { 330, -380 }, { 550, -380 }, { 330, -600 }, { 550, -600 }, { 440, -490 } }) do
		local lamp = part(f, Vector3.new(1.2, 26, 1.2), CFrame.new(p[1], 13, p[2]), DARK, true, Enum.Material.Metal)
		local bulb = part(f, Vector3.new(2.4, 2.4, 2.4), CFrame.new(p[1], 27, p[2]), Color3.fromRGB(180, 220, 255), false, Enum.Material.Neon, Enum.PartType.Ball)
		light(bulb, Color3.fromRGB(190, 220, 255), 60, 1.6)
		local _ = lamp
	end
end

function Heist.Build(root: Instance)
	buildGrove(root)
	buildArena(root)
	publish()
end

function Heist.Start()
	task.spawn(function()
		while true do
			task.wait(0.1)
			local ok, err = pcall(tick)
			if not ok then
				warn("[STXv2] heist tick", err)
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		if p == S.Player then
			fail("left the game")
		end
	end)
end

-- admin: azonnali visszaállítás
function Heist.Reset()
	if S.State == "Carry" or S.State == "Gauntlet" then
		finish()
	end
	S.State = "Ready"
	S.Ends = 0
	if S.GroveTree then
		setVisible(S.GroveTree, true)
	end
	if S.Prompt then
		S.Prompt.Enabled = true
	end
	publish()
end

return Heist
