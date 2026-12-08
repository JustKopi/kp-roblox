--!nonstrict
-- Steal The XMas v2 – "Great Tree Heist" (2026-12-08: két fa).
--
--   1) Két ellopható fa (tartsd lenyomva az E-t), mindkettő a futósáv közepén:
--      * Nagy Fa (Great Tree): a pálya közepén, a B5 végén (Z ≈ 5060), Rebirth 4-től.
--      * Óriásfa (Colossal Tree): a pálya legvégén, a B15 végén (Z ≈ 15050), Rebirth 14-től; nehezebb, többet ér.
--      Egyszerre egy heist futhat (közös az Escape Aréna); a másik fa addig várakozik.
--   2) Cipelés: a fa a hátadon van, ~10%-kal lassabb vagy, és a pálya MINDEN lénye rád vadászik:
--      a fészekőrök a biomjukból, és vadászok teremnek eléd / melléd. Ha elkapnak, a fa visszakerül.
--      A fát NEM haza kell vinni, hanem az Escape Arénába (a plaza keleti fala mögött).
--   3) Escape Aréna: a fa a szánra kerül, a kapu bezárul, és 45 mp-ig túl kell élni: a lények minden
--      irányból jönnek, egyre gyorsabban. Itt mindenki azonos tempóval fut (a Speed nem számít, ügyesség).
--   4) Siker: Cash, cím, és maga a fa: fa alakú dísz, amiből a fa kel ki petként (E67 → P121, E68 → P122).
--      A fa a fáfüggő idő (Regrow) után újranő.
local Players = game:GetService("Players")

local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Npc = require(script.Parent.Npc)
local Eggs = require(script.Parent.Eggs)
local Guardians = require(script.Parent.Guardians)
local Mountains = require(script.Parent.Mountains)
local Config, Data, RB, Format = Core.Config, Core.Data, Core.RB, Core.Format
local pub = Core.Public

local Heist = {}

-- a két fa -------------------------------------------------------------------------------------------------------
-- Pos: a fa talpa (a futósáv közepén). FloorR: a jeges tisztás sugara. Rebirth/Speed: indítás/csatlakozás feltétele.
-- Carry*/Hunter*: cipelés; G*: Escape Aréna; Regrow/FailRegrow: újranövés siker/kudarc után (mp).
-- Egg: a jutalom-dísz (maga a fa, TreeLook), Pet: ami kikel belőle; Cash: alap pénzjutalom (× (1 + 0.5 × rebirth)).
local TREES = {
	{
		Id = "Great",
		Name = "Great Tree",
		Where = "Aurora Crown (middle of the track)",
		Pos = Vector3.new(0, 0.3, 5060), -- B5 vége: a CrownGifts óriás ajándékai (X ±80) között
		Height = 44,
		FloorR = 55,
		Rebirth = 4,
		Speed = 14000,
		CarryMax = 300,
		HunterEvery = 2.4,
		HunterMax = 9,
		HunterK = 0.9,
		GauntletSeconds = 45,
		GSpeed = { 19, 28.5 },
		GEvery = { 3.2, 1.3 },
		GMax = 14,
		Regrow = 60,
		FailRegrow = 25,
		LobbyRadius = 60,
		Egg = "E67",
		Pet = "P121",
		Cash = 60000,
		Title = "Tree Thief",
		Color = Color3.fromRGB(255, 200, 70),
	},
	{
		Id = "Colossal",
		Name = "Colossal Tree",
		Where = "the very end of the track",
		Pos = Vector3.new(0, 0.3, 15050), -- B15 vége, a záró fal (Z 15200) előtt
		Height = 150,
		FloorR = 85,
		Rebirth = 14,
		Speed = 165000,
		CarryMax = 420,
		HunterEvery = 1.6,
		HunterMax = 14,
		HunterK = 0.97,
		GauntletSeconds = 60,
		GSpeed = { 22, 33 },
		GEvery = { 2.6, 0.9 },
		GMax = 20,
		Regrow = 180,
		FailRegrow = 60,
		LobbyRadius = 110,
		Egg = "E68",
		Pet = "P122",
		Cash = 3000000,
		Title = "Colossal Thief",
		Color = Color3.fromRGB(140, 240, 255),
	},
}
Heist.Trees = TREES

-- igaz, ha a pont valamelyik fa tisztásán (+ margó) van: ide más díszítő ne tegyen semmit
function Heist.InClearing(x: number, z: number, margin: number?): boolean
	for _, t in ipairs(TREES) do
		local r = t.FloorR + (margin or 0)
		if (x - t.Pos.X) ^ 2 + (z - t.Pos.Z) ^ 2 < r * r then
			return true
		end
	end
	return false
end

-- geometria ------------------------------------------------------------------------------------------------------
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

-- közös hangolás (a fánkénti értékek a TREES-ben) ---------------------------------------------------------------
local GAUNTLET_WALK = 30
local CATCH_R = 4.6
-- V4 co-op (design/PROGRESSION_V4.md 9.): 1–4 fős csapat, 30 s lobby
local LOBBY_SECONDS = 30
local MAX_PARTY = 4
local HANDOFF_COOLDOWN = 3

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
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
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

local function treeModel(height: number, starColor: Color3?): Model
	local m = RB.AIModel("XmasTree", height)
	if not m then
		m = Instance.new("Model")
		local root = part(m, Vector3.new(1, 1, 1), CFrame.new(), WHITE, false)
		root.Name = "Root"
		root.Transparency = 1
		m.PrimaryPart = root
		part(m, Vector3.new(height * 0.6, height * 0.8, height * 0.6), CFrame.new(0, height * 0.5, 0), Color3.fromRGB(30, 130, 60), false, Enum.Material.Grass, Enum.PartType.Ball)
	end
	-- csillag a csúcsán + izzás (Nagy Fa: arany, Óriásfa: jégkék)
	local sc = starColor or GOLD
	local star = part(m, Vector3.new(1, 1, 1) * math.max(1, height * 0.08), CFrame.new(0, height + height * 0.04, 0) * CFrame.Angles(0, 0, math.rad(45)), sc, false, Enum.Material.Neon)
	star.Name = "Star"
	light(star, sc, math.min(60, height * 1.2), 2.5)
	m.Name = "GreatTree"
	return m
end

-- dekor-modell (AI modell a ReplicatedStorage.Models-ból), nincs ütközése
local function deco(parent: Instance, id: string, height: number, cf: CFrame): Model?
	local m = RB.AIModel(id, height)
	if not m then
		return nil
	end
	m:PivotTo(cf)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
		end
	end
	m.Parent = parent
	return m
end

local function collider(parent: Instance, size: Vector3, cf: CFrame, name: string)
	local c = part(parent, size, cf, WHITE, true)
	c.Transparency = 1
	c.Name = name
	return c
end

-- jégkristály-csokor: egy magas középső kristály + kifelé dőlő kisebbek, halvány kék fénnyel
local CRYSTAL_COLORS = { Color3.fromRGB(150, 215, 255), Color3.fromRGB(185, 235, 255), Color3.fromRGB(120, 190, 245), Color3.fromRGB(205, 245, 255) }
local function crystals(parent: Instance, pos: Vector3, h: number, rng: Random)
	local m = Instance.new("Model")
	m.Name = "IceCrystals"
	m.Parent = parent
	local w = math.max(2.4, h * 0.22)
	local main = part(m, Vector3.new(w, h, w), CFrame.new(pos + Vector3.new(0, h / 2 - 0.6, 0)) * CFrame.Angles(0, rng:NextNumber(0, math.pi), math.rad(rng:NextNumber(-5, 5))), CRYSTAL_COLORS[1], false, Enum.Material.Ice)
	main.Transparency = 0.08
	main.Reflectance = 0.1
	local tip = part(m, Vector3.new(w * 0.7, w * 0.7, w * 0.7), main.CFrame * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(45)), CRYSTAL_COLORS[4], false, Enum.Material.Ice)
	tip.Transparency = 0.08
	local n = rng:NextInteger(5, 7)
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
		local hh = h * rng:NextNumber(0.3, 0.65)
		local ww = w * rng:NextNumber(0.45, 0.75)
		local dir = Vector3.new(math.cos(a), 0, math.sin(a))
		local base = pos + dir * (w * 0.7)
		local tilt = math.rad(rng:NextNumber(18, 34))
		-- kifelé döntjük: a tengely a (dir, fel) síkban
		local up = (Vector3.yAxis * math.cos(tilt) + dir * math.sin(tilt)).Unit
		local cf = CFrame.fromMatrix(base + up * (hh / 2 - 0.5), dir:Cross(up).Unit, up)
		local c = part(m, Vector3.new(ww, hh, ww), cf, CRYSTAL_COLORS[rng:NextInteger(1, #CRYSTAL_COLORS)], false, Enum.Material.Ice)
		c.Transparency = 0.1
		part(m, Vector3.new(ww * 0.7, ww * 0.7, ww * 0.7), cf * CFrame.new(0, hh / 2, 0) * CFrame.Angles(0, 0, math.rad(45)), c.Color, false, Enum.Material.Ice).Transparency = 0.1
	end
	-- hó a tövénél
	part(m, Vector3.new(1.6, w * 3.2, w * 3.2), CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 246, 255), false, Enum.Material.Snow, Enum.PartType.Cylinder)
	local glow = part(m, Vector3.new(1, 1, 1), CFrame.new(pos + Vector3.new(0, h * 0.4, 0)), CRYSTAL_COLORS[1], false)
	glow.Transparency = 1
	light(glow, Color3.fromRGB(140, 210, 255), h * 1.1, 0.9)
	return m, w
end

-- sziklás jégbarlang (lény-kapu): cf a nyílás közepe a talajon, -Z az aréna felé néz
local ROCK = { Color3.fromRGB(92, 100, 118), Color3.fromRGB(110, 118, 136), Color3.fromRGB(78, 86, 104) }
local function caveMouth(parent: Instance, cf: CFrame, rng: Random)
	local m = Instance.new("Model")
	m.Name = "Cave"
	m.Parent = parent
	local function rock(size: Vector3, off: CFrame, collide: boolean)
		return part(m, size, cf * off * CFrame.Angles(math.rad(rng:NextNumber(-8, 8)), math.rad(rng:NextNumber(-15, 15)), math.rad(rng:NextNumber(-8, 8))), ROCK[rng:NextInteger(1, #ROCK)], collide, Enum.Material.Slate)
	end
	-- sötét belső (a barlang mélye)
	local inner = part(m, Vector3.new(14, 13, 3), cf * CFrame.new(0, 6.5, 4), Color3.fromRGB(10, 12, 22), false, Enum.Material.SmoothPlastic)
	inner.Name = "CaveMouth"
	part(m, Vector3.new(16, 1, 8), cf * CFrame.new(0, 0.1, 2), Color3.fromRGB(45, 50, 64), false, Enum.Material.Slate)
	-- oldalsó sziklák + szemöldök
	rock(Vector3.new(8, 17, 8), CFrame.new(-11, 8, 1), true)
	rock(Vector3.new(8, 17, 8), CFrame.new(11, 8, 1), true)
	rock(Vector3.new(6, 9, 6), CFrame.new(-16, 4.5, -1.5), true)
	rock(Vector3.new(6, 8, 6), CFrame.new(16, 4, -1.5), true)
	rock(Vector3.new(28, 7, 9), CFrame.new(0, 17, 1.5), false)
	rock(Vector3.new(12, 6, 8), CFrame.new(-6, 21.5, 2.5), false)
	rock(Vector3.new(10, 5, 7), CFrame.new(7, 21, 2.5), false)
	-- hósapka
	part(m, Vector3.new(30, 1.6, 10), cf * CFrame.new(0, 20.8, 1.5) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-3, 3))), Color3.fromRGB(240, 246, 255), false, Enum.Material.Snow)
	part(m, Vector3.new(9, 1.4, 9), cf * CFrame.new(-11, 16.9, 1), Color3.fromRGB(240, 246, 255), false, Enum.Material.Snow)
	part(m, Vector3.new(9, 1.4, 9), cf * CFrame.new(11, 16.9, 1), Color3.fromRGB(240, 246, 255), false, Enum.Material.Snow)
	-- jégcsapok a szemöldökön
	for i = -3, 3 do
		local len = rng:NextNumber(1.5, 3.6)
		local ic = part(m, Vector3.new(0.7, len, 0.7), cf * CFrame.new(i * 1.9 + rng:NextNumber(-0.4, 0.4), 13.4 - len / 2, -2.6) * CFrame.Angles(0, math.rad(45), 0), CRYSTAL_COLORS[2], false, Enum.Material.Ice)
		ic.Transparency = 0.15
	end
	-- izzó szemek a sötétben
	local eye1 = part(m, Vector3.new(1, 0.8, 0.4), cf * CFrame.new(-2, 6, 2.3), Color3.fromRGB(255, 50, 50), false, Enum.Material.Neon)
	part(m, Vector3.new(1, 0.8, 0.4), cf * CFrame.new(2, 6, 2.3), Color3.fromRGB(255, 50, 50), false, Enum.Material.Neon)
	light(eye1, Color3.fromRGB(255, 60, 60), 14, 1)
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
-- Globális (egyszerre egy heist): Ready | Lobby | Carry | Gauntlet. S.Tree: az éppen lopott fa (TREES eleme).
-- Fánként: t.Model (a ligetben álló fa), t.Prompt (lopás-prompt), t.Regrowing (újranövés alatt nem lopható).
local S = {
	State = "Ready",
	Tree = nil,
	Player = nil, -- a fát vivő játékos
	Roster = {}, -- [Player] = true: a csapat (a vivő is)
	Leader = nil,
	HandoffAt = 0,
	HandPrompt = nil,
	Ends = 0,
	Hunters = {},
	NextHunter = 0,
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
	pub:SetAttribute("HeistTree", S.Tree and S.Tree.Name or nil) -- a kliens HUD ebből írja ki, melyik fáról van szó
	pub:SetAttribute("HeistReq", S.Tree and S.Tree.Rebirth or nil)
	pub:SetAttribute("HeistWhere", S.Tree and S.Tree.Where or nil)
	pub:SetAttribute("HeistBy", (S.Player and S.Player.DisplayName) or (S.Leader and S.Leader.DisplayName) or nil)
	pub:SetAttribute("HeistEnds", S.Ends)
	local n = 0
	for pl in pairs(S.Roster) do
		n += 1
		if pl.Parent then
			local v = nil
			if S.State == "Lobby" then
				v = "Lobby"
			elseif S.State == "Carry" or S.State == "Gauntlet" then
				v = (pl == S.Player) and S.State or "Escort"
			end
			pl:SetAttribute("Heist", v)
		end
	end
	pub:SetAttribute("HeistCount", n)
end

-- V4: ki indíthat / csatlakozhat (nil = mehet; "" = csendes tiltás)
local function heistBlock(player: Player, s, tree): string?
	if not s then
		return ""
	end
	if (s.profile.Rebirths or 0) < tree.Rebirth or (s.profile.Speed or 0) < tree.Speed then
		return ("The %s heist needs Rebirth %d and %s Speed."):format(tree.Name, tree.Rebirth, Format.Money(tree.Speed))
	end
	if s.carrying then
		return "Put down your ornament first!"
	end
	if s.job then
		return "Finish your gift delivery first."
	end
	if s.inArena then
		return ""
	end
	return nil
end

local function rosterList()
	local out = {}
	for pl in pairs(S.Roster) do
		table.insert(out, pl)
	end
	return out
end

-- a legközelebbi csapattag (a vadászok őt üldözik; Gauntletben csak az arénán belüliek)
local function nearestMember(from: Vector3)
	local best, bd, broot
	for pl in pairs(S.Roster) do
		local r = Core.Root(pl)
		if r and (S.State ~= "Gauntlet" or Heist.InArena(r.Position)) then
			local d = Vector3.new(r.Position.X - from.X, 0, r.Position.Z - from.Z).Magnitude
			if not bd or d < bd then
				best, bd, broot = pl, d, r
			end
		end
	end
	return best, bd, broot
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
	local t = S.Tree
	local m = treeModel(t and t.Id == "Colossal" and 9 or 7, t and t.Color)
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
-- a fa promptja alaphelyzetben
local function idlePrompt(t)
	if t.Prompt then
		t.Prompt.ActionText = "Steal the " .. t.Name
		t.Prompt.ObjectText = "Rebirth " .. t.Rebirth .. " • party of 1-4"
	end
end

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
	if S.HandPrompt then
		S.HandPrompt:Destroy()
		S.HandPrompt = nil
	end
	local all = rosterList()
	if S.Player and not S.Roster[S.Player] then
		table.insert(all, S.Player)
	end
	for _, p in ipairs(all) do
		if p.Parent then
			p:SetAttribute("Heist", nil)
		end
		local s = Core.S[p]
		if s then
			s.heist = nil
			s.heistWalk = nil
			s.dirty = true
		end
	end
	S.Player = nil
	S.Roster = {}
	S.Leader = nil
	if S.Tree then
		idlePrompt(S.Tree)
	end
end

-- egy kísérőt elkaptak: kiesik a csapatból és hazakerül, a heist megy tovább
local function knockOut(pl: Player, from: Vector3?)
	S.Roster[pl] = nil
	local ps = Core.S[pl]
	if ps then
		ps.heist = nil
		ps.heistWalk = nil
	end
	if pl.Parent then
		pl:SetAttribute("Heist", nil)
		local r = Core.Root(pl)
		if r then
			Core.Effect("Caught", { Pos = r.Position })
		end
		World.SendHome(pl, 1.4)
		Core.Toast(pl, "A hunter caught you – you're out of the heist!", "Bad")
	end
	publish()
end

-- a lopott fa újranő; közben a másik fa már lopható (a heist-állapot azonnal Ready)
local function regrowAfter(seconds: number)
	local t = S.Tree
	S.State = "Ready"
	S.Tree = nil
	S.Ends = 0
	publish()
	if not t then
		return
	end
	t.Regrowing = true
	task.delay(seconds, function()
		if t.Regrowing then
			t.Regrowing = false
			setVisible(t.Model, true)
			t.Prompt.Enabled = true
			Core.ToastAll(("🎄 The %s has regrown at %s!"):format(t.Name, t.Where), "Event")
		end
	end)
end

-- a lezárás hibája se hagyja láthatatlanul a fát: a visszanövés mindig elindul
local function safeFinish()
	local ok, err = pcall(finish)
	if not ok then
		warn("[STXv2] heist finish", err)
	end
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
	if p and from then
		World.SendHome(p, 1.4) -- elkapás után vissza a saját pajtába
	end
	local t = S.Tree
	safeFinish()
	Core.ToastAll(("🎄 %s %s – the %s returns to its grove."):format(name, reason, t and t.Name or "tree"), "Bad")
	regrowAfter(t and t.FailRegrow or 25)
end

-- jutalom: Cash + cím + maga a fa (fa alakú dísz, amiből a fa kel ki petként; méret és mutáció véletlen)
local function rewardOne(p: Player, t)
	local s = p and Core.S[p]
	if p and p.Parent and s then
		local prof = s.profile
		local cash = math.floor(t.Cash * (1 + 0.5 * (prof.Rebirths or 0)))
		Core.AddCash(p, cash)
		prof.Titles[t.Title] = true
		prof.Stats.TreeHeists = (prof.Stats.TreeHeists or 0) + 1
		local granted = Data.Egg[t.Egg] ~= nil and Eggs.GrantEgg(p, t.Egg, { PetId = Data.Pet[t.Pet] and t.Pet or nil })
		Core.Popup(p, { Kind = "BossReward", Cash = cash, Egg = granted and t.Egg or nil, Damage = 0, Name = "The " .. t.Name })
		local root = Core.Root(p)
		Core.Effect("BossDefeat", { Pos = root and root.Position or CENTER })
	end
end

local function succeed()
	local p = S.Player
	local name = p and p.DisplayName or "?"
	local party = rosterList()
	if p and not S.Roster[p] then
		table.insert(party, p)
	end
	local t = S.Tree
	for _, m in ipairs(party) do
		local ok, err = pcall(rewardOne, m, t)
		if not ok then
			warn("[STXv2] heist reward", err)
		end
	end
	if #party > 1 then
		name = name .. "'s party"
	end
	safeFinish()
	Core.ToastAll(("🎄 %s ESCAPED with the %s! Legendary!"):format(name, t.Name), "Event")
	regrowAfter(t.Regrow)
end

-- lopás ------------------------------------------------------------------------------------------------------------
local function startHunt(player: Player)
	Guardians.Hunt(player, function()
		local hum = Core.Humanoid(player)
		return hum and hum.WalkSpeed * 0.85 or 30
	end, function(p, from)
		if p == S.Player and S.State == "Carry" then
			fail("was caught by a guardian", from)
		end
	end)
end

local handoff
local function addHandPrompt(carrier: Player)
	if S.HandPrompt then
		S.HandPrompt:Destroy()
		S.HandPrompt = nil
	end
	local root = Core.Root(carrier)
	if not root then
		return
	end
	local pp = Instance.new("ProximityPrompt")
	pp.Name = "HeistHandoff"
	pp.ActionText = "Take the Tree"
	pp.ObjectText = "Heist party only"
	pp.HoldDuration = 0.8
	pp.MaxActivationDistance = 10
	pp.RequiresLineOfSight = false
	pp.Parent = root
	pp.Triggered:Connect(function(by)
		handoff(by)
	end)
	S.HandPrompt = pp
end

local function beginCarry(player: Player)
	local s = Core.S[player]
	local t = S.Tree
	S.State = "Carry"
	S.Player = player
	S.Roster[player] = true
	S.Ends = Core.Unix() + t.CarryMax
	S.NextHunter = os.clock() + 2
	S.HandoffAt = os.clock() + HANDOFF_COOLDOWN
	for pl in pairs(S.Roster) do
		local ps = Core.S[pl]
		if ps then
			ps.heist = (pl == player) and "Carry" or "Escort"
			ps.dirty = true
		end
	end
	setVisible(t.Model, false)
	t.Prompt.Enabled = false
	attachBackTree(player)
	addHandPrompt(player)
	publish()
	local n = #rosterList()
	local up = t.Name:upper()
	if n > 1 then
		Core.ToastAll(("🎄 %s's party (%d) STOLE THE %s! Every creature is hunting them!"):format(player.DisplayName, n, up), "Boss")
		for pl in pairs(S.Roster) do
			if pl ~= player then
				Core.Toast(pl, "Escort " .. player.DisplayName .. "! Lure hunters away – hold E on them to take the tree.", "Info")
			end
		end
	else
		Core.ToastAll(("🎄 %s STOLE THE %s! Every creature is hunting them!"):format(player.DisplayName, up), "Boss")
	end
	Core.Toast(player, "RUN! Bring the tree to the ESCAPE ARENA – east of the plaza!", "Bad")
	Core.NotifyRemote:FireClient(player, "Chase", { Name = "Every creature" })
	startHunt(player)
	if s then
		s.dirty = true
	end
end

-- átadás: egy csapattag átveszi a fát (a vadászat vele folytatódik)
function handoff(by: Player)
	if S.State ~= "Carry" or by == S.Player then
		return
	end
	if not S.Roster[by] then
		return Core.Toast(by, "Only the heist party can take the tree.", "Warn")
	end
	if os.clock() < S.HandoffAt then
		return
	end
	local old = S.Player
	local r1, r2 = Core.Root(old), Core.Root(by)
	if not (r1 and r2) or (r1.Position - r2.Position).Magnitude > 14 then
		return
	end
	removeBackTree()
	local os_ = Core.S[old]
	if os_ then
		os_.heist = "Escort"
	end
	local ns = Core.S[by]
	if ns then
		ns.heist = "Carry"
	end
	S.Player = by
	S.HandoffAt = os.clock() + HANDOFF_COOLDOWN
	attachBackTree(by)
	addHandPrompt(by)
	Guardians.StopHunt()
	startHunt(by)
	publish()
	Core.NotifyRemote:FireClient(by, "Chase", { Name = "Every creature" })
	for pl in pairs(S.Roster) do
		Core.Toast(pl, ("🎄 %s took the %s from %s!"):format(by.DisplayName, S.Tree.Name, old.DisplayName), "Info")
	end
end

local function resetLobby()
	S.State = "Ready"
	S.Ends = 0
	for pl in pairs(S.Roster) do
		if pl.Parent then
			pl:SetAttribute("Heist", nil)
		end
	end
	S.Roster = {}
	S.Leader = nil
	if S.Tree then
		idlePrompt(S.Tree)
	end
	S.Tree = nil
	publish()
end

-- lobby vége: aki már nincs a fa mellett vagy nem jogosult, kiesik; a vezető (vagy bárki) viszi a fát
local function startFromLobby()
	local t = S.Tree
	for _, pl in ipairs(rosterList()) do
		local ps = Core.S[pl]
		local r = Core.Root(pl)
		local far = not r or Vector3.new(r.Position.X - t.Pos.X, 0, r.Position.Z - t.Pos.Z).Magnitude > t.LobbyRadius
		if not pl.Parent or heistBlock(pl, ps, t) or far then
			S.Roster[pl] = nil
			if pl.Parent then
				pl:SetAttribute("Heist", nil)
				Core.Toast(pl, ("You weren't at the %s when the heist started."):format(t.Name), "Warn")
			end
		end
	end
	local leader = S.Roster[S.Leader] and S.Leader or next(S.Roster)
	if not leader then
		return resetLobby()
	end
	beginCarry(leader)
end

local function onPrompt(player: Player, t)
	local s = Core.S[player]
	if t.Regrowing then
		return
	end
	if S.State ~= "Ready" and S.Tree ~= t then
		-- közös az Escape Aréna: egyszerre csak egy fát lehet lopni
		return Core.Toast(player, ("Another heist is running (%s) – try again when it ends."):format(S.Tree and S.Tree.Name or "?"), "Warn")
	end
	if S.State == "Ready" then
		local why = heistBlock(player, s, t)
		if why then
			if why ~= "" then
				Core.Toast(player, why, "Warn")
			end
			return
		end
		S.State = "Lobby"
		S.Tree = t
		S.Roster = { [player] = true }
		S.Leader = player
		S.Ends = Core.Unix() + LOBBY_SECONDS
		t.Prompt.ActionText = "Join the Heist"
		t.Prompt.ObjectText = ("Party 1/%d"):format(MAX_PARTY)
		publish()
		for pl, ps in pairs(Core.S) do
			if pl ~= player and not heistBlock(pl, ps, t) then
				Core.Toast(pl, ("🎄 %s is forming a %s heist! Join at the tree within %d s."):format(player.DisplayName, t.Name, LOBBY_SECONDS), "Event")
			end
		end
		Core.Toast(player, "Heist party open! Hold E again to start now, or wait for helpers.", "Info")
	elseif S.State == "Lobby" then
		if S.Roster[player] then
			if player == S.Leader then
				startFromLobby()
			end
			return
		end
		local why = heistBlock(player, s, t)
		if why then
			if why ~= "" then
				Core.Toast(player, why, "Warn")
			end
			return
		end
		local n = #rosterList()
		if n >= MAX_PARTY then
			return Core.Toast(player, "The heist party is full.", "Warn")
		end
		S.Roster[player] = true
		t.Prompt.ObjectText = ("Party %d/%d"):format(n + 1, MAX_PARTY)
		publish()
		for pl in pairs(S.Roster) do
			Core.Toast(pl, ("%s joined the heist (%d/%d)."):format(player.DisplayName, n + 1, MAX_PARTY), "Info")
		end
	end
end

local function startGauntlet()
	local p = S.Player
	local s = p and Core.S[p]
	if not s then
		return fail("vanished")
	end
	local tree = S.Tree
	S.State = "Gauntlet"
	S.Ends = Core.Unix() + tree.GauntletSeconds
	S.Start = os.clock()
	S.NextHunter = os.clock() + 2.5
	s.heist = "Gauntlet"
	s.heistWalk = GAUNTLET_WALK
	if S.HandPrompt then
		S.HandPrompt:Destroy()
		S.HandPrompt = nil
	end
	for pl in pairs(S.Roster) do
		local ps = Core.S[pl]
		local r = Core.Root(pl)
		if ps and pl ~= p and r and inArena(r.Position) then
			ps.heistWalk = GAUNTLET_WALK -- az arénában mindenki azonos tempóval fut
		end
	end
	clearHunters()
	Guardians.StopHunt()
	removeBackTree()
	-- a fa a szánra kerül
	local t = treeModel(22, tree.Color)
	t:PivotTo(CFrame.new(CENTER + Vector3.new(0, 1.6, 0)))
	t.Parent = S.Folder
	S.SleighTree = t
	-- kapu zár; aki még bent van (a tolvajon kívül), kikerül
	S.Blocker.CanCollide = true
	S.Blocker.Transparency = 0.45
	for plr in pairs(Core.S) do
		local r = Core.Root(plr)
		if plr ~= p and not S.Roster[plr] and r and inArena(r.Position) then
			r.CFrame = CFrame.new(ARENA.X1 - 30, 4, (Heist.Opening[1] + Heist.Opening[2]) / 2)
		end
	end
	publish()
	s.dirty = true
	Core.ToastAll(("🎄 %s reached the Escape Arena – survive %d seconds!"):format(p.DisplayName, tree.GauntletSeconds), "Boss")
	Core.Toast(p, "The gates are sealed. SURVIVE! Keep moving!", "Bad")
end

-- fő ciklus ----------------------------------------------------------------------------------------------------------
local function tick()
	if S.State == "Lobby" then
		if Core.Unix() >= S.Ends then
			startFromLobby()
		end
		return
	end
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
	local T = S.Tree
	if S.State == "Carry" then
		if Core.Unix() > S.Ends then
			return fail("ran out of time")
		end
		if inArena(pos) then
			return startGauntlet()
		end
		-- vadászok: a tolvaj ELÉ (a plaza felé, -Z) és mellé teremnek
		if now >= S.NextHunter and #S.Hunters < T.HunterMax then
			S.NextHunter = now + T.HunterEvery
			local v = root.AssemblyLinearVelocity
			local dir = Vector3.new(v.X, 0, v.Z)
			dir = dir.Magnitude > 4 and dir.Unit or Vector3.new(0, 0, -1)
			local side = Vector3.new(-dir.Z, 0, dir.X)
			local spot = pos + dir * Core.Rng:NextNumber(70, 115) + side * Core.Rng:NextNumber(-45, 45)
			spot = Vector3.new(math.clamp(spot.X, -225, 225), 0, spot.Z)
			if spot.Z > -300 then -- a hubban már nem terem
				spawnHunter(spot, hum.WalkSpeed * T.HunterK)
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
				h.Speed = hum.WalkSpeed * T.HunterK
				-- a legközelebbi csapattagot üldözi (a kísérők elcsalhatják a vivőtől)
				local tgt, td, troot = nearestMember(hp)
				tgt, td, troot = tgt or p, td or d, troot or root
				h.Npc:MoveTo(troot.Position, h.Speed, 0)
				if td <= CATCH_R and math.abs(troot.Position.Y - hp.Y) < 9 then
					h.Npc:SignalAttack("Pounce", 0.1)
					if tgt == p then
						return fail("was caught by a hunter", hp)
					end
					knockOut(tgt, hp)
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
		local k = math.clamp((now - S.Start) / T.GauntletSeconds, 0, 1)
		local speed = T.GSpeed[1] + (T.GSpeed[2] - T.GSpeed[1]) * k
		if now >= S.NextHunter and #S.Hunters < T.GMax then
			S.NextHunter = now + (T.GEvery[1] + (T.GEvery[2] - T.GEvery[1]) * k)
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
			if k > 0.55 and #S.Hunters < T.GMax then
				spawnHunter(GATES[Core.Rng:NextInteger(1, #GATES)], speed * 0.92)
			end
		end
		for _, h in ipairs(S.Hunters) do
			local hp = h.Npc:Position()
			h.Speed = speed
			local tgt, _, troot = nearestMember(hp)
			tgt, troot = tgt or p, troot or root
			local tpos = troot.Position
			-- kis előrevetítés: a mozgás irányába vágnak
			local v = troot.AssemblyLinearVelocity
			local lead = Vector3.new(v.X, 0, v.Z) * math.clamp((hp - tpos).Magnitude / 60, 0, 0.6)
			local goal = tpos + lead
			goal = Vector3.new(math.clamp(goal.X, ARENA.X1 + 4, ARENA.X2 - 4), 0, math.clamp(goal.Z, ARENA.Z1 + 4, ARENA.Z2 - 4))
			h.Npc:MoveTo(goal, speed, 0)
			local d = Vector3.new(tpos.X - hp.X, 0, tpos.Z - hp.Z).Magnitude
			if d <= CATCH_R and math.abs(tpos.Y - hp.Y) < 9 then
				h.Npc:SignalAttack("Pounce", 0.1)
				if tgt == p then
					return fail("was caught in the Escape Arena", hp)
				end
				knockOut(tgt, hp)
				break
			end
		end
	end
end

-- építés -------------------------------------------------------------------------------------------------------------
-- egy fa ligete a futósáv közepén: jeges tisztás, arany talapzat, jégkristály-kör, tábla, a fa és a lopás-prompt.
-- A kristályok csak a futósávon (X ±48) kívül ütköznek, hogy a futókat ne akassza meg a liget.
local LANE_HALF = 50
local function buildGrove(root: Instance, t)
	local P = t.Pos
	local big = t.FloorR / 55 -- méretarány a Nagy Fához képest
	local f = Instance.new("Folder")
	f.Name = "TreeGrove"
	f:SetAttribute("Tree", t.Id)
	f.Parent = root
	-- jeges kör alakú tisztás, arany kőkör
	local floor = part(f, Vector3.new(0.4, t.FloorR * 2, t.FloorR * 2), CFrame.new(P.X, 0.2, P.Z) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(205, 230, 255), true, Enum.Material.Ice, Enum.PartType.Cylinder)
	floor.Name = "GroveFloor"
	part(f, Vector3.new(1.2, 34 * big, 34 * big), CFrame.new(P + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), t.Color, true, Enum.Material.Marble, Enum.PartType.Cylinder).Name = "Pedestal"
	local grng = Random.new(5120 + math.floor(P.Z))
	local n = t.Id == "Colossal" and 16 or 12
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2
		local p = P + Vector3.new(math.cos(a) * t.FloorR * 0.8, 0, math.sin(a) * t.FloorR * 0.8)
		local h = (10 + (i % 3) * 4) * big
		local _, w = crystals(f, p, h, grng)
		if math.abs(p.X) > LANE_HALF then
			collider(f, Vector3.new(w * 1.2, h, w * 1.2), CFrame.new(p + Vector3.new(0, h / 2, 0)), "IcePillar")
		end
		local cap = part(f, Vector3.new(1.6, 1.6, 1.6) * big, CFrame.new(p + Vector3.new(0, h + 2.5 * big, 0)), (i % 2 == 0) and t.Color or RED, false, Enum.Material.Neon, Enum.PartType.Ball)
		light(cap, cap.Color, 18 * big, 1.2)
	end
	-- figyelmeztető tábla a fa előtt, a sáv bal szélén (a plaza felé néz)
	local sp = P + Vector3.new(-t.FloorR * 0.55, 0, -(t.FloorR + 6))
	local post = part(f, Vector3.new(1, 10, 1), CFrame.new(sp + Vector3.new(0, 5, 0)), Color3.fromRGB(120, 80, 50), true)
	post.Name = "SignPost"
	local board = part(f, Vector3.new(30, 7, 0.6), CFrame.new(sp + Vector3.new(0, 12, 0)), DARK, false)
	local text = ("THE %s\nsteal it… if you dare"):format(t.Name:upper())
	signText(board, text, Enum.NormalId.Front, t.Color)
	signText(board, text, Enum.NormalId.Back, t.Color)
	-- a fa + lopás-prompt
	local tree = treeModel(t.Height, t.Color)
	tree.Name = t.Id .. "Tree"
	tree:PivotTo(CFrame.new(P + Vector3.new(0, 1.2, 0)))
	tree.Parent = f
	local _, size = tree:GetBoundingBox()
	local col = part(f, Vector3.new(size.X * 0.25, size.Y, size.Z * 0.25), CFrame.new(P + Vector3.new(0, size.Y / 2, 0)), WHITE, true)
	col.Transparency = 1
	col.Name = "TreeCollider"
	local anchor = part(f, Vector3.new(2, 2, 2), CFrame.new(P + Vector3.new(0, 4, -(size.Z * 0.3 + 6))), WHITE, false)
	anchor.Transparency = 1
	anchor.Name = "StealAnchor"
	local pp = Instance.new("ProximityPrompt")
	pp.HoldDuration = 2.5
	pp.MaxActivationDistance = 16 * big
	pp.RequiresLineOfSight = false
	pp.Parent = anchor
	pp.Triggered:Connect(function(player)
		onPrompt(player, t)
	end)
	t.Model, t.Prompt, t.Regrowing = tree, pp, false
	idlePrompt(t)
	-- fény + szikrák a fán
	local glow = part(f, Vector3.new(1, 1, 1), CFrame.new(P + Vector3.new(0, t.Height * 0.45, 0)), t.Color, false)
	glow.Transparency = 1
	light(glow, t.Color, 60, 1.6)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(t.Color)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8 * big), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(1.5, 2.5)
	e.Rate = 25 * big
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
	-- kapu-ív és tábla (a hub felé): díszített íves kapu (Arches), ha nincs, a régi oszlopos
	local Arches = require(script.Parent.Arches)
	local arch = Arches.Make("Gate_B12", {
		Name = "ArenaArch",
		Width = o2 - o1 + 2,
		Texts = { Title = "ESCAPE ARENA" },
		CFrame = CFrame.new(W.X1 - 3, 0, (o1 + o2) / 2) * CFrame.Angles(0, math.rad(90), 0),
		Parent = f,
	})
	for _, z in ipairs(arch and {} or { o1 - 3, o2 + 3 }) do
		local pillar = part(f, Vector3.new(5, 36, 5), CFrame.new(W.X1 - 3, 18, z), RED, true)
		pillar.Name = "GatePillar"
		light(part(f, Vector3.new(2, 2, 2), CFrame.new(W.X1 - 3, 37, z), GOLD, false, Enum.Material.Neon, Enum.PartType.Ball), GOLD, 26, 2)
	end
	if not arch then
		local beam = part(f, Vector3.new(2, 7, o2 - o1 + 10), CFrame.new(W.X1 - 3, 33, (o1 + o2) / 2), DARK, false)
		signText(beam, "ESCAPE ARENA", Enum.NormalId.Left, GOLD)
		signText(beam, "SURVIVE!", Enum.NormalId.Right, RED)
	end
	-- akadályok: jégkristály-csokrok, rönkfalak (fix elrendezés)
	local rng = Random.new(2512)
	local pillars = {
		{ 340, -400 }, { 400, -380 }, { 500, -385 }, { 560, -410 }, { 330, -500 }, { 380, -560 },
		{ 470, -580 }, { 550, -560 }, { 580, -490 }, { 505, -450 }, { 375, -455 }, { 430, -610 },
	}
	for _, p in ipairs(pillars) do
		local r = rng:NextNumber(4, 7)
		local h = rng:NextNumber(14, 24)
		local pos = Vector3.new(p[1], 0, p[2])
		crystals(f, pos, h, rng)
		local c = part(f, Vector3.new(h, r * 1.6, r * 1.6), CFrame.new(p[1], h / 2, p[2]) * CFrame.Angles(0, 0, math.rad(90)), ICE, true, Enum.Material.Ice, Enum.PartType.Cylinder)
		c.Transparency = 1
		c.Name = "IcePillar"
		-- egy-két havas szikla a tövénél
		deco(f, "SnowyBoulder", rng:NextNumber(3, 5), CFrame.new(pos + Vector3.new(rng:NextNumber(-1, 1), 0, 0) + Vector3.new(r + 1.5, 0, rng:NextNumber(-2, 2))) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
	end
	local LOG = Color3.fromRGB(118, 80, 52)
	for _, w in ipairs({ { 440, -420, 0 }, { 440, -560, 0 }, { 360, -490, 90 }, { 520, -490, 90 }, { 330, -600, 35 }, { 560, -375, 35 } }) do
		local cf = CFrame.new(w[1], 0, w[2]) * CFrame.Angles(0, math.rad(w[3]), 0)
		local lw = collider(f, Vector3.new(30, 5, 3), cf * CFrame.new(0, 2.5, 0), "LowWall")
		local _ = lw
		-- két egymásra rakott rönk + végoszlopok + hó a tetején
		part(f, Vector3.new(30, 2.6, 2.6), cf * CFrame.new(0, 1.3, 0), LOG, false, Enum.Material.Wood, Enum.PartType.Cylinder)
		part(f, Vector3.new(29, 2.4, 2.4), cf * CFrame.new(0.4, 3.6, 0) * CFrame.Angles(math.rad(30), 0, 0), Color3.fromRGB(132, 90, 58), false, Enum.Material.Wood, Enum.PartType.Cylinder)
		for _, x in ipairs({ -15.2, 15.2 }) do
			part(f, Vector3.new(6, 2.8, 2.8), cf * CFrame.new(x, 3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(96, 64, 42), false, Enum.Material.Wood, Enum.PartType.Cylinder)
			part(f, Vector3.new(0.8, 3, 3), cf * CFrame.new(x, 6.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(240, 246, 255), false, Enum.Material.Snow, Enum.PartType.Cylinder)
		end
		part(f, Vector3.new(29, 0.9, 2.2), cf * CFrame.new(0.4, 5.1, 0), Color3.fromRGB(240, 246, 255), false, Enum.Material.Snow)
		-- hókupac az egyik végén
		deco(f, "SnowPile", 3, cf * CFrame.new(rng:NextNumber(-12, 12), 0, 3.5))
	end
	-- középen a szán-talapzat
	part(f, Vector3.new(1.4, 26, 26), CFrame.new(CENTER + Vector3.new(0, 0.7, 0)) * CFrame.Angles(0, 0, math.rad(90)), GOLD, true, Enum.Material.Marble, Enum.PartType.Cylinder).Name = "Sleigh"
	local runL = part(f, Vector3.new(1, 1, 18), CFrame.new(CENTER + Vector3.new(-5, 1.9, 0)), RED, true)
	runL.Name = "SleighRunner"
	part(f, Vector3.new(1, 1, 18), CFrame.new(CENTER + Vector3.new(5, 1.9, 0)), RED, true).Name = "SleighRunner"
	-- ajándékok a talapzat körül
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + 0.3
		deco(f, "Gift", rng:NextNumber(2.2, 3.4), CFrame.new(CENTER + Vector3.new(math.cos(a) * 15.5, 0, math.sin(a) * 15.5)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
	end
	-- lény-barlangok (spawn-pontok)
	local crng = Random.new(77)
	for _, g in ipairs(GATES) do
		local look = Vector3.new(CENTER.X, 0, CENTER.Z)
		local cf = CFrame.lookAt(g, look)
		caveMouth(f, cf, crng)
	end
	-- fenyők és sziklák a peremen (a kapuktól és a bejárattól távol)
	local function nearGate(p: Vector3): boolean
		for _, g in ipairs(GATES) do
			if (Vector3.new(g.X, 0, g.Z) - p).Magnitude < 26 then
				return true
			end
		end
		return p.X < W.X1 + 30 and p.Z > o1 - 20 and p.Z < o2 + 20
	end
	local edge = {}
	local INSET = 9
	for x = W.X1 + 14, W.X2 - 14, 24 do
		table.insert(edge, Vector3.new(x, 0, W.Z1 + INSET))
		table.insert(edge, Vector3.new(x, 0, W.Z2 - INSET))
	end
	for z = W.Z1 + 30, W.Z2 - 30, 24 do
		table.insert(edge, Vector3.new(W.X1 + INSET, 0, z))
		table.insert(edge, Vector3.new(W.X2 - INSET, 0, z))
	end
	for _, p in ipairs(edge) do
		if not nearGate(p) then
			local jitter = Vector3.new(rng:NextNumber(-5, 5), 0, rng:NextNumber(-3, 3))
			local pos = p + jitter
			if rng:NextNumber() < 0.72 then
				local h = rng:NextNumber(28, 46)
				if deco(f, "SnowyRedwood", h, CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)) then
					collider(f, Vector3.new(3, 14, 3), CFrame.new(pos + Vector3.new(0, 7, 0)), "TreeTrunk")
				end
			else
				deco(f, "SnowyBoulder", rng:NextNumber(6, 10), CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
				collider(f, Vector3.new(6, 6, 6), CFrame.new(pos + Vector3.new(0, 3, 0)), "Rock")
			end
		end
	end
	-- elszórt hókupacok, rönkök (nem ütköznek)
	for _ = 1, 22 do
		local pos = Vector3.new(rng:NextNumber(W.X1 + 20, W.X2 - 20), 0, rng:NextNumber(W.Z1 + 20, W.Z2 - 20))
		if (pos - Vector3.new(CENTER.X, 0, CENTER.Z)).Magnitude > 24 then
			deco(f, rng:NextNumber() < 0.75 and "SnowPile" or "SnowyLog", rng:NextNumber(2, 3.5), CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0))
		end
	end
	-- lámpák (utcalámpa modell + meleg fény), a közepén nincs (ott a szán)
	for _, p in ipairs({ { 330, -380 }, { 550, -380 }, { 330, -600 }, { 550, -600 }, { 440, -430 }, { 440, -550 } }) do
		local pos = Vector3.new(p[1], 0, p[2])
		local m = deco(f, "StreetLamp", 16, CFrame.lookAt(pos, Vector3.new(CENTER.X, 0, CENTER.Z)))
		if not m then
			part(f, Vector3.new(1.2, 16, 1.2), CFrame.new(pos + Vector3.new(0, 8, 0)), DARK, false, Enum.Material.Metal)
		end
		collider(f, Vector3.new(1.4, 14, 1.4), CFrame.new(pos + Vector3.new(0, 7, 0)), "LampPost")
		local bulb = part(f, Vector3.new(1, 1, 1), CFrame.new(pos + Vector3.new(0, 15, 0)), Color3.fromRGB(255, 220, 160), false)
		bulb.Transparency = 1
		light(bulb, Color3.fromRGB(255, 214, 150), 48, 1.4)
	end
end

function Heist.Build(root: Instance)
	for _, t in ipairs(TREES) do
		local ok, err = pcall(buildGrove, root, t)
		if not ok then
			warn("[STXv2] heist grove " .. t.Id, err)
		end
	end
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
		elseif S.Roster[p] then
			S.Roster[p] = nil
			if S.Leader == p then
				S.Leader = next(S.Roster)
			end
			if S.State == "Lobby" and not next(S.Roster) then
				resetLobby()
			else
				publish()
			end
		end
	end)
end

-- admin: azonnali visszaállítás
function Heist.Reset()
	if S.State == "Carry" or S.State == "Gauntlet" or S.State == "Lobby" then
		safeFinish()
	end
	S.State = "Ready"
	S.Tree = nil
	S.Ends = 0
	for _, t in ipairs(TREES) do
		t.Regrowing = false
		if t.Model then
			setVisible(t.Model, true)
		end
		if t.Prompt then
			t.Prompt.Enabled = true
			idlePrompt(t)
		end
	end
	publish()
end

return Heist
