--!nonstrict
-- Steal The XMas v2 – builds the whole map from GameConfig.Map and keeps plot references.
local Lighting = game:GetService("Lighting")

local Core = require(script.Parent.Core)
local Config, Data, RB = Core.Config, Core.Data, Core.RB
local M = Config.Map
local V3 = RB.V3

local World = {
	Folder = nil :: Folder?,
	Plots = {} :: { [number]: any },
	Nests = {} :: { any },
	Gates = {} :: { [string]: BasePart },
	TrainingZones = {} :: { any },
	Pads = {} :: { any },
}

local PALETTE = {}
for k, v in pairs(Config.Palette) do
	PALETTE[k] = RB.RGB(v)
end
World.Palette = PALETTE

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

-- Codex-tervezte modellek (src/ServerStorage/STXModels: Gate_B01..B15, Treadmill_Fir/Peppermint/Aurora)
local function stxModel(name: string, rename: string?): Model?
	local f = game:GetService("ServerStorage"):FindFirstChild("STXModels")
	local t = f and f:FindFirstChild(name)
	if not t then
		return nil
	end
	local m = t:Clone()
	m.Name = rename or name
	-- PrimaryPart nélkül a pivot a befoglaló doboz közepe: tegyük az aljára (talajra), hogy jó magasan álljon
	if not m.PrimaryPart then
		local cf, size = m:GetBoundingBox()
		m.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
	end
	return m
end

local function place(model: Model, pos, yaw: number?, parent)
	model:PivotTo(CFrame.new(V3(pos)) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	model.Parent = parent
	return model
end

local function sign(parent: Instance, cf: CFrame, text: string, size: Vector2?, color: Color3?)
	local s = size or Vector2.new(24, 5)
	local p = Instance.new("Part")
	p.Name = "Sign"
	p.Anchored = true
	p.CanCollide = false
	p.Size = Vector3.new(s.X, s.Y, 0.6)
	p.CFrame = cf
	p.Color = color or PALETTE.Red
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = parent
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		g.LightInfluence = 0
		g.Parent = p
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
		l.TextScaled = true
		l.TextColor3 = PALETTE.Snow
		l.TextStrokeTransparency = 0.4
		l.Text = text
		l.Name = "Text"
		l.Parent = g
	end
	return p
end
World.Sign = sign

function World.SetSignText(p: BasePart, text: string)
	for _, g in ipairs(p:GetChildren()) do
		if g:IsA("SurfaceGui") and g:FindFirstChild("Text") then
			g.Text.Text = text
		end
	end
end

local function lighting()
	Lighting.ClockTime = 16.8
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(120, 130, 160)
	Lighting.OutdoorAmbient = Color3.fromRGB(150, 165, 200)
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") or c:IsA("BloomEffect") or c:IsA("ColorCorrectionEffect") or c:IsA("Sky") then
			c:Destroy()
		end
	end
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.32
	atm.Offset = 0.1
	atm.Color = Color3.fromRGB(205, 225, 255)
	atm.Decay = Color3.fromRGB(110, 130, 190)
	atm.Glare = 0.2
	atm.Haze = 1.4
	atm.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.12
	cc.Contrast = 0.05
	cc.TintColor = Color3.fromRGB(245, 248, 255)
	cc.Parent = Lighting
end

-- szorzós futópadok: az ingyenesek mellett, egy csoportban (tier 1 belül, tier 3 kívül), 11 stud közökkel
function World.PaidPadOffset(tier: number): number
	return 34 + (tier - 1) * 14
end

-- egy Robux-futópad modellje (a hub szorzós padjai és a bérletes játékos pajta előtti padjai is ezt kapják)
function World.PaidPadModel(e): Model
	local col = RB.RGB(e.Color or { 255, 200, 60 })
	local m = stxModel(e.Tier % 2 == 1 and "Treadmill_Peppermint" or "Treadmill_Aurora", "PaidTreadmill") or RB.Get("PaidTreadmill", Config.Models.PaidTreadmill, 7.5)
	if m:FindFirstChild("Treads") then
		-- új modell: saját színvilága marad, a szint színét a fény és a tábla adja
	elseif not m:GetAttribute("AI") then
		RB.SetColor(m, col, Enum.Material.Metal, { Frame = true, RailL = true, RailR = true })
	elseif e.Tier > 1 then
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("MeshPart") then
				d.TextureID = ""
				d.Color = col
				d.Material = Enum.Material.Metal
			end
		end
	end
	return m
end

-- A pajta előtti saját futópadok a megvett fejlesztést mutatják: Robux-bérletnél a bérlet futópadja, és
-- mindig egy tábla a futópad-szinttel (és a szorzóval). passEntry: a legjobb edzés-bérlet (nil = nincs), level: Lv.
function World.SkinPlotPads(plotId: number, passEntry, level: number?)
	local plot = World.Plots[plotId]
	if not plot or not plot.PadSpots then
		return
	end
	local skin = passEntry and passEntry.Id or "Default"
	local Style = require(script.Parent.Style)
	for _, spot in ipairs(plot.PadSpots) do
		local pad = spot.Pad
		if spot.Skin ~= skin then
			spot.Skin = skin
			local m
			if passEntry then
				m = World.PaidPadModel(passEntry)
			else
				m = stxModel("Treadmill_Fir", "Treadmill") or RB.Get("Treadmill", Config.Models.Treadmill1, 7)
			end
			if pad.Model then
				pad.Model:Destroy()
			end
			-- szalag-horgony és ütközők csak az új modellre (ideiglenes mappában, hogy a telek többi modelljét ne érintse)
			local tmp = Instance.new("Folder")
			place(m, spot.Pos, spot.Yaw, tmp)
			Style.Belts(tmp)
			Style.Colliders(tmp)
			m.Parent = spot.Folder
			tmp:Destroy()
			pad.Model = m
			spot.Tag = nil
		end
		-- tábla: "Lv 5" / "Lv 5 • x3"
		local txt = ""
		if level and level >= 1 then
			txt = ("Treadmill Lv %d"):format(level) .. (passEntry and (" • x" .. passEntry.TrainingMultiplier) or "")
		end
		if not spot.Tag or not spot.Tag.Parent then
			local anchor = pad.Model.PrimaryPart or pad.Model:FindFirstChildWhichIsA("BasePart", true)
			if anchor then
				local bb = RB.Billboard(anchor, 7, 200, 30, 60)
				spot.Tag = RB.Label(bb, txt, passEntry and RB.RGB(passEntry.Color or { 255, 200, 60 }) or PALETTE.Snow, 22)
			end
		elseif spot.Tag.Text ~= txt then
			spot.Tag.Text = txt
		end
	end
end

-- "TRAIN YOUR SPEED" kapu: két cukorbot-csíkos oszlop, fenyőzöld felső gerenda a felirattal, aranygömbök
function World.TrainingGate(parent: Instance, center: Vector3, width: number)
	local Arches = require(script.Parent.Arches)
	local arch = Arches.Make("Gate_Training", {
		Name = "TrainingGate",
		Width = width,
		Texts = { Title = "TRAIN YOUR SPEED" },
		CFrame = CFrame.new(center.X, center.Y, center.Z),
		Parent = parent,
	})
	if arch then
		return arch
	end
	local m = Instance.new("Model")
	m.Name = "TrainingGate"
	local function blk(size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Material = mat or Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		p.Size = size
		p.CFrame = cf
		p.Color = color
		p.Parent = m
		return p
	end
	local H = 20
	local red, white = Color3.fromRGB(220, 40, 50), Color3.fromRGB(250, 252, 255)
	local gold = Color3.fromRGB(255, 200, 60)
	for _, sx in ipairs({ -1, 1 }) do
		local x = center.X + sx * width / 2
		-- oszlop: fehér henger piros sávokkal, ütközővel
		local post = blk(Vector3.new(H, 3, 3), CFrame.new(x, H / 2, center.Z) * CFrame.Angles(0, 0, math.rad(90)), white, nil, Enum.PartType.Cylinder)
		post.CanCollide = true
		post.CanQuery = true
		for y = 2, H - 2, 3 do
			blk(Vector3.new(1.2, 3.15, 3.15), CFrame.new(x, y, center.Z) * CFrame.Angles(0, 0, math.rad(90)), red, nil, Enum.PartType.Cylinder)
		end
		blk(Vector3.new(4.6, 1.2, 4.6), CFrame.new(x, 0.6, center.Z), Color3.fromRGB(120, 60, 36), Enum.Material.Wood)
		local ball = blk(Vector3.new(3.4, 3.4, 3.4), CFrame.new(x, H + 2.6, center.Z), gold, Enum.Material.Neon, Enum.PartType.Ball)
		local l = Instance.new("PointLight")
		l.Color = gold
		l.Range = 16
		l.Brightness = 1.4
		l.Parent = ball
	end
	-- felső gerenda: fenyőzöld, hóval a tetején, alatta fényfüzér-gömbök
	blk(Vector3.new(width + 4, 2.4, 3.4), CFrame.new(center.X, H + 0.4, center.Z), PALETTE.Pine or Color3.fromRGB(30, 110, 60), Enum.Material.Wood)
	blk(Vector3.new(width + 4.4, 0.7, 3.8), CFrame.new(center.X, H + 1.9, center.Z), white, Enum.Material.Snow)
	local cols = { red, gold, Color3.fromRGB(80, 200, 120), Color3.fromRGB(90, 170, 255) }
	local n = math.floor(width / 7)
	for i = 0, n do
		local x = center.X - width / 2 + i * width / n
		blk(Vector3.new(0.9, 0.9, 0.9), CFrame.new(x, H - 1.2 + math.sin(i * 1.3) * 0.25, center.Z + 1.8), cols[i % #cols + 1], Enum.Material.Neon, Enum.PartType.Ball)
	end
	m.Parent = parent
	-- a felirat a gerenda alatt, mindkét oldalról olvasható
	sign(parent, CFrame.new(center.X, H - 4.6, center.Z), "TRAIN YOUR SPEED", Vector2.new(46, 6), PALETTE.Pine)
	return m
end

local function prompt(parent: Instance, action: string, object: string, hold: number?, dist: number?)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = action
	pp.ObjectText = object or ""
	pp.HoldDuration = hold or 0
	pp.MaxActivationDistance = dist or 10
	pp.RequiresLineOfSight = false
	pp.Parent = parent
	return pp
end
World.Prompt = prompt

local function zonePart(name, pos, size, parent)
	local z = Instance.new("Part")
	z.Name = name
	z.Anchored = true
	z.CanCollide = false
	z.CanQuery = false
	z.CanTouch = false
	z.Transparency = 1
	z.Size = V3(size)
	z.Position = V3(pos)
	z.Parent = parent
	return z
end

-- Plots -------------------------------------------------------------------------
local function buildPlot(def, parent)
	local origin = CFrame.new(V3(def.Position)) * CFrame.Angles(0, math.rad(def.Yaw or 0), 0)
	local f = folder("Plot" .. def.Id, parent)
	local base = RB.Build(Config.Models.Base, "Base")
	base:PivotTo(origin)
	base.Parent = f
	local floor = base:FindFirstChild("Floor")
	if floor then
		-- a pajta belseje: meleg deszkapadló
		floor.Color = Color3.fromRGB(156, 112, 74)
		floor.Material = Enum.Material.WoodPlanks
		floor.MaterialVariant = ""
		-- a padló teteje egy síkban volt a hub talajával (és a sakktábla lapjai fölötte): villogott (z-fighting)
		floor.CFrame += Vector3.new(0, 0.1, 0)
	end
	-- a régi kerítés helyett zárt pajta (Barn.luau); a kapu a -Z oldalon, a hub közepe felé
	for _, n in ipairs({ "FenceBack", "FenceLeft", "FenceRight", "FenceFrontL", "FenceFrontR", "Sign", "DoorRibbon" }) do
		local fp = base:FindFirstChild(n)
		if fp then
			fp:Destroy()
		end
	end
	require(script.Parent.Barn).Build(f, origin)
	-- névtábla a kapu fölött, kívül (a koszorú fölött)
	local signPart = sign(f, origin * CFrame.new(0, 24.5, -45.6), "Empty Lodge", Vector2.new(24, 5))

	local plot = {
		Id = def.Id,
		Origin = origin,
		Folder = f,
		Sign = signPart,
		Owner = nil,
		SlotCF = {},
		SlotPads = {},
		HatcherCF = {},
		HatcherModels = {},
		Content = folder("Content", f),
	}
	for i, off in ipairs(Config.Base.SlotPositions) do
		local cf = origin * CFrame.new(V3(off))
		plot.SlotCF[i] = cf
		local pad = RB.Build(Config.Models.PenSlot, "Slot" .. i)
		pad:PivotTo(cf)
		pad.Parent = f
		plot.SlotPads[i] = pad
	end
	for i, off in ipairs(M.HatcherOffsets) do
		local cf = origin * CFrame.new(V3(off))
		plot.HatcherCF[i] = cf
		local h = RB.Build(Config.Models.Hatchery, "Hatchery" .. i)
		h:PivotTo(cf)
		local dome = h:FindFirstChild("Dome")
		if dome then
			dome.Transparency = 0.55
			dome.Material = Enum.Material.Glass
			dome.Color = PALETTE.Ice
		end
		h.Parent = f
		plot.HatcherModels[i] = h
	end
	-- saját futópadok a pajtakapu előtt: csak a telek gazdája edz rajtuk (Speed.ZoneAt: PlotTraining<id>)
	local yaw = math.rad(def.Yaw or 0)
	plot.PadSpots = {}
	for i, off in ipairs(Config.Base.PlotTreadmills) do
		local cf = origin * CFrame.new(V3(off))
		local m = stxModel("Treadmill_Fir", "Treadmill") or RB.Get("Treadmill", Config.Models.Treadmill1, 7)
		place(m, { cf.X, 0, cf.Z }, math.deg(yaw), f) -- a szalag a kapura merőleges, a futó a pajta felé néz
		local pad = { Model = m, Paid = false, Plot = def.Id, Index = i }
		table.insert(World.Pads, pad)
		plot.PadSpots[i] = { Pos = { cf.X, 0, cf.Z }, Yaw = math.deg(yaw), Folder = f, Pad = pad, Skin = "Default" }
		local turned = math.abs(math.sin(yaw)) > 0.5 -- ±90°: a zóna X/Z mérete felcserélődik
		local size = turned and { 18, 12, 12 } or { 12, 12, 18 }
		local zp = zonePart("PlotTraining" .. def.Id, { cf.X, 6, cf.Z }, size, f)
		table.insert(World.TrainingZones, { Id = "PlotTraining" .. def.Id, Part = zp, Center = zp.Position, Size = zp.Size })
	end
	-- lock button
	local lock = RB.Build(Config.Models.LockButton, "LockButton")
	lock:PivotTo(origin * CFrame.new(V3(Config.Base.LockButtonOffset)))
	lock.Parent = f
	plot.LockButton = lock
	local btn = lock:FindFirstChild("Button") :: BasePart
	btn.Color = PALETTE.Red
	btn.Material = Enum.Material.Neon
	plot.LockPrompt = prompt(btn, "Lock Base", "", Config.Base.LockActivationHoldSeconds, 8)
	plot.LockPrompt.Enabled = false
	local lockTag = RB.Billboard(btn, 3, 160, 34, 60)
	plot.LockLabel = RB.Label(lockTag, "Lock Base", PALETTE.Snow, 30)
	-- collect pad
	local collect = RB.Build(Config.Models.CollectPad, "CollectPad")
	collect:PivotTo(origin * CFrame.new(V3(Config.Base.CollectPadOffset)))
	collect.Parent = f
	local cpad = collect:FindFirstChild("Pad") :: BasePart
	cpad.Color = PALETTE.Gold
	cpad.Material = Enum.Material.Neon
	cpad.CanTouch = true
	plot.CollectPad = cpad
	local cTag = RB.Billboard(cpad, 4, 200, 50, 80)
	plot.CollectLabel = RB.Label(cTag, "Collect $0", PALETTE.Gold, 46)
	-- lock force field (shown while locked)
	local ff = Instance.new("Part")
	ff.Name = "LockField"
	ff.Anchored = true
	ff.CanCollide = false
	ff.CanQuery = false
	ff.CanTouch = false
	ff.Material = Enum.Material.ForceField
	ff.Color = PALETTE.Ice
	-- körben 2 studdal nagyobb a pajtánál, különben a falak eltakarják (kívülről csillogó jégburok)
	ff.Size = Vector3.new(Config.Map.BaseSize[1] + 4, Config.Base.LockVolumeHeight, Config.Map.BaseSize[3] + 4)
	ff.CFrame = origin * CFrame.new(0, Config.Base.LockVolumeHeight / 2, 0)
	ff.Transparency = 1
	ff.Parent = f
	plot.LockField = ff
	-- lezárva: cukorpálca-rudak a kapu előtt + arany lakat (Barn.luau: kapu 26×15, a -Z falon, a fal külső síkja z = -45)
	local bars = {}
	local function lockPart(name, size, cf, color, mat, shape)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = shape or Enum.PartType.Block
		p.Size = size
		p.CFrame = origin * cf
		p.Color = color
		p.Material = mat
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency = 1
		p.Parent = f
		table.insert(bars, p)
		return p
	end
	local SEG, N = 2.6, 10
	for _, y in ipairs({ 3, 7.5, 12 }) do
		for i = 1, N do
			local x = -13 + SEG * (i - 0.5)
			local col = i % 2 == 1 and Color3.fromRGB(220, 35, 50) or Color3.fromRGB(250, 248, 245)
			lockPart("LockBar", Vector3.new(SEG, 1.3, 1.3), CFrame.new(x, y, -46.2), col, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		end
	end
	local GOLD = Color3.fromRGB(255, 196, 60)
	lockPart("Padlock", Vector3.new(4, 3.4, 1.4), CFrame.new(0, 7.5, -47.2), GOLD, Enum.Material.Metal)
	lockPart("PadlockHole", Vector3.new(0.7, 1.4, 0.2), CFrame.new(0, 7.2, -48), Color3.fromRGB(40, 30, 20), Enum.Material.SmoothPlastic)
	for _, sx in ipairs({ -1.3, 1.3 }) do
		lockPart("PadlockShackle", Vector3.new(0.6, 2.4, 0.6), CFrame.new(sx, 10, -47.2), Color3.fromRGB(215, 220, 230), Enum.Material.Metal)
	end
	lockPart("PadlockShackle", Vector3.new(3.2, 0.6, 0.6), CFrame.new(0, 11.2, -47.2), Color3.fromRGB(215, 220, 230), Enum.Material.Metal)
	plot.LockBars = bars
	return plot
end

function World.PlotLocal(plot, pos: Vector3): Vector3
	return plot.Origin:PointToObjectSpace(pos)
end

function World.InPlot(plot, pos: Vector3, margin: number?): boolean
	local l = plot.Origin:PointToObjectSpace(pos)
	local m = margin or 0
	return math.abs(l.X) <= 50 + m and math.abs(l.Z) <= 44 + m and l.Y > -4 and l.Y < 60
end

function World.PlotAt(pos: Vector3)
	for _, plot in pairs(World.Plots) do
		if World.InPlot(plot, pos) then
			return plot
		end
	end
	return nil
end

function World.SpawnCF(plot): CFrame
	return plot.Origin * CFrame.new(V3(M.SpawnOffset)) * CFrame.Angles(0, math.pi, 0)
end

-- Map ------------------------------------------------------------------------------
-- Elkapás után: rövid repülés/kábulás, majd vissza a saját pajtába (kezdőpont)
function World.SendHome(player: Player, delaySeconds: number?)
	task.delay(delaySeconds or 1.2, function()
		local s = Core.S[player]
		local root = Core.Root(player)
		local plot = s and s.plotId and World.Plots[s.plotId]
		if not root or not plot then
			return
		end
		local hum = Core.Humanoid(player)
		if hum then
			hum.PlatformStand = false
		end
		root.AssemblyLinearVelocity = Vector3.zero
		s.allowTeleportUntil = os.clock() + 2
		root.CFrame = World.SpawnCF(plot) + Vector3.new(0, 3, 0)
		Core.Effect("Caught", { Pos = root.Position })
	end)
end

function World.Build()
	local old = workspace:FindFirstChild("STXv2World")
	if old then
		old:Destroy()
	end
	lighting()
	local root = folder("STXv2World", workspace)
	World.Folder = root
	local terrain = folder("Terrain", root)
	RB.BuildWorld(M.Parts, terrain)
	RB.BuildWorld(M.WorldBarrierParts, terrain)
	for _, p in ipairs(terrain:GetChildren()) do
		if p:IsA("BasePart") and (p.Name:find("Ground") or p.Name == "KrampusArena" or p.Name:find("Platform")) then
			p.CanCollide = true
		end
		if p.Name:find("Ground") and p.Material == Enum.Material.Snow then
			p.Color = PALETTE.Snow
		end
	end

	-- spawn fallback
	for _, s in ipairs(workspace:GetDescendants()) do
		if s:IsA("SpawnLocation") then
			s.Enabled = false
		end
	end
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "HubSpawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = Vector3.new(0, 0.5, -330)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = root

	-- decorations
	local deco = folder("Decor", root)
	-- A Village.woodSign mintájára készült önálló útjelző; nincs Village-függőség.
	local function woodSign(d)
		local m = Instance.new("Model")
		m.Name = "BiomeSign_" .. tostring(d.Position[3])
		local wood, dark = Color3.fromRGB(140, 92, 58), Color3.fromRGB(110, 70, 44)
		-- A teljes tábla az út jobb szélétől legalább 8 studra marad.
		local cf = CFrame.new((M.TrackWidth or 96) / 2 + 17, d.Position[2], d.Position[3])
		local function p(size, offset, color, material, shape)
			local v = Instance.new("Part")
			v.Anchored, v.CanCollide, v.CanQuery, v.CanTouch = true, false, false, false
			v.Size, v.CFrame, v.Color, v.Material = size, cf * offset, color, material
			v.TopSurface, v.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if shape then
				v.Shape = shape
			end
			v.Parent = m
			return v
		end
		for _, side in ipairs({ -1, 1 }) do
			p(Vector3.new(10, 1.4, 1.4), CFrame.new(side * 7, 5, 0) * CFrame.Angles(0, 0, math.pi / 2), dark, Enum.Material.Wood, Enum.PartType.Cylinder)
			p(Vector3.new(2.2, 0.8, 2.2), CFrame.new(side * 7, 0.4, 0), Color3.fromRGB(150, 150, 158), Enum.Material.Cobblestone)
		end
		local board = p(Vector3.new(15, 4, 0.7), CFrame.new(0, 6.8, 0), wood, Enum.Material.WoodPlanks)
		board.Name = "BiomeLabel"
		for _, side in ipairs({ -1, 1 }) do
			p(Vector3.new(15.6, 0.4, 1), CFrame.new(0, 6.8 + side * 2.1, 0), dark, Enum.Material.Wood)
		end
		p(Vector3.new(16.2, 0.5, 2.4), CFrame.new(0, 9.5, 0), dark, Enum.Material.WoodPlanks)
		local cap = p(Vector3.new(16.4, 0.6, 2.6), CFrame.new(0, 10, 0), PALETTE.Snow, Enum.Material.Snow)
		cap.MaterialVariant = "STX_WhiteSnow"
		local b = Data.BiomeAtZ(d.Position[3] + 1)
		local need = d.Need or (b and b.RequiredSpeed or 0)
		local reb = d.Need and 0 or (b and b.RequiredRebirth or 0) -- zóna-táblán csak a Speed
		local text = d.Label .. (need > 0 and ("\nRecommended: ~" .. Core.Format.Money(need) .. " Speed") or "")
		if not Config.OpenWorld and reb > 0 then
			text ..= "  •  Rebirth " .. reb
		end
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local gui = Instance.new("SurfaceGui")
			gui.Face, gui.SizingMode, gui.PixelsPerStud = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 32
			gui.LightInfluence, gui.Parent = 0, board
			local label = Instance.new("TextLabel")
			label.Size, label.Position = UDim2.fromScale(0.92, 0.84), UDim2.fromScale(0.04, 0.08)
			label.BackgroundTransparency = 1
			label.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
			label.Text, label.TextScaled, label.TextColor3 = text, true, PALETTE.Gold
			label.TextStrokeTransparency, label.Parent = 0.4, gui
		end
		local metal = Color3.fromRGB(48, 52, 58)
		p(Vector3.new(1.7, 0.25, 1.7), CFrame.new(5, 10.5, 0), metal, Enum.Material.Metal)
		local lamp = p(Vector3.new(1.1, 1.4, 1.1), CFrame.new(5, 11.3, 0), Color3.fromRGB(255, 195, 115), Enum.Material.Neon)
		p(Vector3.new(1.8, 0.3, 1.8), CFrame.new(5, 12.15, 0), dark, Enum.Material.Wood)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = lamp.Color, 14, 1.2, false
		light.Parent = lamp
		m.Parent = deco
	end
	-- biom neve -> Id (a díszített íves kapukhoz)
	local biomeByName = {}
	for _, b in ipairs(Config.Biomes) do
		biomeByName[b.Name] = b
	end
	for _, d in ipairs(M.Decorations) do
		if d.Model == "Gate" then
			local b = biomeByName[d.Label]
			local arch = b and stxModel(("Gate_B%02d"):format(tonumber(b.Id:match("%d+")) or 0), "BiomeArch_" .. b.Id)
			if arch then
				-- díszített íves kapu (égősor + girland), a tábla mindkét oldalán a biom neve és a követelmény
				-- ütközés: a lábak, az ív és a tábla szilárd; az apró díszek (égők, girland-levelek) nem, hogy ne akadjon bele a játékos
				for _, p in ipairs(arch:GetDescendants()) do
					if p:IsA("BasePart") and p.Transparency < 1 then
						local big = math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 2 and not p:GetAttribute("LightGroup")
						p.CanCollide = big
						p.CanQuery = big
					end
				end
				-- felirat: csak ajánlott sebesség (nyitott világ, nincs zár)
				for _, l in ipairs(arch:GetDescendants()) do
					-- a TextScaled 100 px-nél megáll: kisebb PixelsPerStud mellett tölti ki a felirat a táblát
					if l:IsA("SurfaceGui") then
						l.PixelsPerStud = 14
					end
					if l:IsA("TextLabel") and l.Text:find("Speed") then
						l.Text = b.RequiredSpeed > 0 and ("Recommended: ~" .. Core.Format.Money(b.RequiredSpeed) .. " Speed") or "Free entry"
					end
				end
				place(arch, { 0, d.Position[2], d.Position[3] }, 0, deco)
			elseif d.Label ~= "" then
				woodSign(d)
			end
			continue
		end
		local m
		if d.Model == "GiantEgg" then
			-- óriás gömbdísz a hub közepén (a régi óriástojás helyett)
			local Ornament = require(game:GetService("ReplicatedStorage"):WaitForChild("STXv2"):WaitForChild("Ornament"))
			m = RB.Build(Ornament.Recipe(Data.Egg.E21.Recipe, "E21"), "GiantOrnament", 6)
		else
			m = RB.Build(Config.Models[d.Model], d.Model)
		end
		place(m, d.Position, d.Yaw, deco)
	end

	-- biome gates (server ejects; clients collide locally when locked)
	local gates = folder("Gates", root)
	for _, b in ipairs(Config.Biomes) do
		if b.RequiredSpeed > 0 and not Config.OpenWorld then
			local g = Instance.new("Part")
			g.Name = "Gate_" .. b.Id
			g.Anchored = true
			g.CanCollide = false
			g.CanQuery = false
			g.Size = V3(b.GateSize)
			g.Position = V3(b.GatePosition)
			g.Material = Enum.Material.ForceField
			g.Color = RB.RGB(b.AmbientRGB)
			g.Transparency = 0.3
			g:SetAttribute("RequiredSpeed", b.RequiredSpeed)
			g:SetAttribute("RequiredRebirth", b.RequiredRebirth or 0)
			g:SetAttribute("Biome", b.Id)
			g.Parent = gates
			World.Gates[b.Id] = g
		end
		-- biom-zónák (fészek-sorok) kapui + táblái: a kliens ugyanúgy ütközik velük, a szerver ugyanúgy visszadob
		for _, z in ipairs(Config.BiomeZones(b)) do
			if z.Index > 1 and Config.OpenWorld then
				woodSign({ Position = { 0, 0, z.ZMin }, Label = "Zone " .. z.Index, Need = z.RequiredSpeed })
			elseif z.Index > 1 then
				local g = Instance.new("Part")
				g.Name = "Zone_" .. b.Id .. "_" .. z.Index
				g.Anchored = true
				g.CanCollide = false
				g.CanQuery = false
				g.Size = Vector3.new(480, 20, 2)
				g.Position = Vector3.new(0, 10, z.ZMin)
				g.Material = Enum.Material.ForceField
				g.Color = RB.RGB(b.AmbientRGB)
				g.Transparency = 0.3
				g:SetAttribute("RequiredSpeed", z.RequiredSpeed)
				g:SetAttribute("RequiredRebirth", z.RequiredRebirth)
				g:SetAttribute("Biome", b.Id)
				g:SetAttribute("Zone", z.Index)
				g.Parent = gates
				woodSign({ Position = { 0, 0, z.ZMin }, Label = "Zone " .. z.Index, Need = z.RequiredSpeed })
			end
		end
	end

	-- shared treadmills
	local training = folder("Training", root)
	for i, pad in ipairs(M.TrainingPads) do
		local m = stxModel("Treadmill_Fir", "Treadmill") or RB.Get("Treadmill", Config.Models["Treadmill" .. (pad.TierVisual or 1)], 7)
		place(m, pad.Position, pad.Yaw, training)
		table.insert(World.Pads, { Model = m, Paid = false, Index = i })
	end
	-- paid treadmills either side, one column per pass tier (x1.5 / x2 / x3)
	local paidTiers = {}
	for _, e in ipairs(Config.Monetization.Entries) do
		if e.Type == "GamePass" and e.TrainingMultiplier and e.Tier then
			table.insert(paidTiers, e)
		end
	end
	table.sort(paidTiers, function(a, b)
		return a.Tier < b.Tier
	end)
	for _, e in ipairs(paidTiers) do
	local col = RB.RGB(e.Color or { 255, 200, 60 })
	local off = World.PaidPadOffset(e.Tier)
	for _, x in ipairs({ -off, off }) do
		local m = World.PaidPadModel(e)
		place(m, { x, 0, -440 }, 0, training)
		local glow = Instance.new("PointLight")
		glow.Color = col
		glow.Range = 14
		glow.Brightness = 1.5
		local root2 = Instance.new("Part")
		root2.Name = "PromptAnchor"
		root2.Anchored = true
		root2.CanCollide = false
		root2.Transparency = 1
		root2.Size = Vector3.new(2, 2, 2)
		root2.Position = Vector3.new(x, 4, -440)
		root2.Parent = m
		glow.Parent = root2
		local pp = prompt(root2, e.Name, "x" .. e.TrainingMultiplier .. " training", 0, 12)
		pp:SetAttribute("Product", e.Id)
		-- E = felszállás (TreadmillLock), F = Bonk: a vásárlás R, és a felszállás-prompt fölé kerül, hogy ne fedjék egymást
		pp.KeyboardKeyCode = Enum.KeyCode.R
		pp.UIOffset = Vector2.new(0, -90)
		pp.GamepadKeyCode = Enum.KeyCode.ButtonY
		local tag = RB.Billboard(root2, 6, 220, 60, 90)
		RB.Label(tag, "x" .. e.TrainingMultiplier .. " TREADMILL", col, 30)
		RB.Label(tag, e.Name .. " • " .. e.SuggestedRobux .. " R$", PALETTE.Snow, 24, 32, false)
		table.insert(World.Pads, { Model = m, Paid = true, Product = e.Id })
	end
	end
	-- bejárati kapu a felirattal (a hub felől, +Z oldalon); a terület díszítése: HubDecor.TrainingArea
	World.TrainingGate(training, Vector3.new(0, 0, -419), 140)
	for _, z in ipairs(M.TrainingZones) do
		local part = zonePart(z.Id, z.Position, z.Size, training)
		table.insert(World.TrainingZones, { Id = z.Id, Part = part, Center = V3(z.Position), Size = V3(z.Size) })
	end
	for _, e in ipairs(paidTiers) do
		local off = World.PaidPadOffset(e.Tier)
		for _, x in ipairs({ -off, off }) do
			local part = zonePart("PaidTraining", { x, 6, -440 }, { 10, 12, 16 }, training)
			table.insert(World.TrainingZones, {
				Id = "PaidTraining",
				Part = part,
				Center = part.Position,
				Size = part.Size,
				Paid = true,
				Mult = e.TrainingMultiplier,
				Product = e.Id,
			})
		end
	end

	-- shops: igényes fabódék (Stall.luau), az árus NPC a pult mögött áll (Life.luau, beszélgethető)
	local Stall = require(script.Parent.Stall)
	local SP = Stall.Part
	local function rgb(r, g, b)
		return Color3.fromRGB(r, g, b)
	end
	local SHOPSTYLE = {
		TreadmillShop = { { rgb(40, 110, 200), rgb(250, 250, 252) }, rgb(30, 70, 140), function(m, top)
			SP(m, Vector3.new(5, 0.4, 2), top * CFrame.new(-3, 0.3, 0), rgb(40, 40, 46), false, Enum.Material.Rubber)
			SP(m, Vector3.new(0.3, 1.8, 0.3), top * CFrame.new(-5.3, 1, -0.6), rgb(200, 200, 210), false, Enum.Material.Metal)
			SP(m, Vector3.new(0.3, 1.8, 0.3), top * CFrame.new(-5.3, 1, 0.6), rgb(200, 200, 210), false, Enum.Material.Metal)
			SP(m, Vector3.new(1.4, 1, 1), top * CFrame.new(3, 0.5, 0), rgb(220, 40, 50), false)
			SP(m, Vector3.new(1.4, 0.4, 1.05), top * CFrame.new(3, 0.2, 0), rgb(250, 250, 252), false)
		end },
		BaseShop = { { rgb(32, 128, 66), rgb(250, 250, 252) }, rgb(120, 60, 36), function(m, top)
			for i, x in ipairs({ -3.5, 0, 3.5 }) do
				SP(m, Vector3.new(2, 1.5, 1.6), top * CFrame.new(x, 0.75, 0), ({ rgb(190, 60, 50), rgb(160, 110, 70), rgb(70, 120, 180) })[i], false, Enum.Material.WoodPlanks)
				SP(m, Vector3.new(2.3, 0.4, 1.9), top * CFrame.new(x, 1.7, 0), rgb(250, 250, 255), false, Enum.Material.Snow)
			end
		end },
		LauncherShop = { { rgb(90, 160, 230), rgb(250, 250, 252) }, rgb(40, 80, 140), function(m, top)
			for _, p in ipairs({ { -1, 0 }, { 0, 0 }, { 1, 0 }, { -0.5, 0.85 }, { 0.5, 0.85 }, { 0, 1.7 } }) do
				SP(m, Vector3.new(1, 1, 1), top * CFrame.new(-3 + p[1], 0.5 + p[2], 0), rgb(245, 250, 255), false, Enum.Material.Snow, Enum.PartType.Ball)
			end
			SP(m, Vector3.new(3, 0.9, 0.9), top * CFrame.new(3, 0.5, 0), rgb(36, 127, 95), false)
			SP(m, Vector3.new(1.6, 0.5, 0.5), top * CFrame.new(5, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(255, 235, 200), false, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		end },
		StyleShop = { { rgb(150, 70, 190), rgb(255, 210, 90) }, rgb(90, 40, 120), function(m, top)
			for i = -2, 2 do
				SP(m, Vector3.new(1.2, 1.2, 1.2), top * CFrame.new(i * 1.7, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)), ({ rgb(220, 40, 50), rgb(255, 200, 80), rgb(40, 160, 90), rgb(80, 140, 255), rgb(240, 120, 200) })[i + 3], false, Enum.Material.Fabric, Enum.PartType.Cylinder)
			end
		end },
		PetSellStand = { { rgb(230, 140, 40), rgb(250, 250, 252) }, rgb(140, 80, 30), function(m, top)
			for i, x in ipairs({ -3.5, 0, 3.5 }) do
				local c = ({ rgb(250, 240, 230), rgb(190, 140, 90), rgb(160, 200, 240) })[i]
				SP(m, Vector3.new(1.5, 1.5, 1.5), top * CFrame.new(x, 0.75, 0), c, false, Enum.Material.Fabric, Enum.PartType.Ball)
				SP(m, Vector3.new(1, 1, 1), top * CFrame.new(x, 1.8, 0), c, false, Enum.Material.Fabric, Enum.PartType.Ball)
				for _, s in ipairs({ -1, 1 }) do
					SP(m, Vector3.new(0.35, 0.35, 0.35), top * CFrame.new(x + s * 0.35, 2.3, 0), c, false, Enum.Material.Fabric, Enum.PartType.Ball)
				end
				SP(m, Vector3.new(0.6, 0.4, 0.05), top * CFrame.new(x + 0.6, 0.9, -0.75), rgb(255, 220, 90), false)
			end
		end },
		GiftDeliveryBoard = { { rgb(220, 40, 50), rgb(40, 150, 90) }, rgb(150, 30, 40), function(m, top)
			for i, p in ipairs({ { -3, 0, 1.4 }, { -1.2, 0, 1.1 }, { 1, 0, 1.6 }, { 3.2, 0, 1.2 }, { -2, 1.3, 1 } }) do
				local sz = p[3]
				local b = SP(m, Vector3.new(sz, sz, sz), top * CFrame.new(p[1], p[2] + sz / 2, 0), ({ rgb(220, 50, 60), rgb(40, 150, 90), rgb(60, 110, 210), rgb(240, 190, 60), rgb(150, 70, 190) })[i], false)
				SP(m, Vector3.new(sz + 0.05, sz + 0.05, sz * 0.2), b.CFrame, rgb(255, 245, 220), false)
			end
		end },
	}
	World.ShopVendors = {}
	local shops = folder("Shops", root)
	for _, sdef in ipairs(M.Shops) do
		local st = SHOPSTYLE[sdef.Id] or SHOPSTYLE.BaseShop
		local cf = CFrame.new(V3(sdef.Position)) * CFrame.Angles(0, math.rad((sdef.Yaw or 0) + 180), 0) -- eleje a hub közepe (+Z) felé
		local m, counter, vendorCF = Stall.Build(shops, cf, { Name = sdef.Name, ModelName = sdef.Id, Width = 18, Depth = 11, Awning = st[1], SignColor = st[2], Goods = st[3], Seed = #sdef.Id * 13 })
		World.ShopCounters = World.ShopCounters or {}
		World.ShopCounters[sdef.Id] = counter
		local pp = prompt(counter, "Open", sdef.Name, 0, 14)
		pp:SetAttribute("OpenPanel", sdef.Id)
		table.insert(World.ShopVendors, { Id = sdef.Id, CF = vendorCF })
		local _ = m
	end

	-- Krampus arena portal (hub) + return pad
	local portal = Instance.new("Part")
	portal.Name = "ArenaPortal"
	portal.Shape = Enum.PartType.Cylinder
	portal.Anchored = true
	portal.CanCollide = false
	portal.Size = Vector3.new(0.6, 16, 16)
	portal.CFrame = CFrame.new(220, 0.3, -300) * CFrame.Angles(0, 0, math.rad(90))
	portal.Material = Enum.Material.Neon
	portal.Color = PALETTE.Red
	portal.Parent = root
	local pp = prompt(portal, "Join Krampus Battle", "Arena", 0, 14)
	pp:SetAttribute("Action", "ArenaEnter")
	-- díszített íves kapu a portál fölött (a régi lebegő tábla helyett)
	local portalArch = require(script.Parent.Arches).Make("Gate_B07", {
		Name = "ArenaPortalArch",
		Width = 24,
		Texts = { Title = "KRAMPUS ARENA" },
		CFrame = CFrame.new(220, 0, -300),
		Parent = root,
	})
	if not portalArch then
		sign(root, CFrame.new(220, 12, -312) * CFrame.Angles(0, math.pi, 0), "KRAMPUS ARENA", Vector2.new(26, 4), PALETTE.Red)
	end
	World.ArenaPortal = portal

	-- plots
	local plots = folder("Plots", root)
	for _, def in ipairs(M.BasePositions) do
		World.Plots[def.Id] = buildPlot(def, plots)
	end

	-- nests
	local nests = folder("Nests", root)
	for _, b in ipairs(Config.Biomes) do
		for i, pos in ipairs(b.Nests) do
			local m = RB.Build(Config.Models.Nest, "Nest_" .. b.Id .. "_" .. i)
			place(m, pos, 0, nests)
			table.insert(World.Nests, {
				Id = b.Id .. "_" .. i,
				Def = b.NestDefs and b.NestDefs[i] or nil, -- V4: őrök (vezető + flankerek), tojás-tábla
				Biome = b,
				Position = V3(pos),
				Model = m,
				Egg = nil,
				RespawnAt = 0,
			})
		end
	end
	World.EggsFolder = folder("Eggs", root)
	World.NPCFolder = folder("NPC", root)
	World.FXFolder = folder("FX", root)
	-- élénk szimulátor-stílus (talaj, falak, fények, futópad-szalagok)
	require(script.Parent.Style).Apply(root, terrain)
	return root
end

return World
