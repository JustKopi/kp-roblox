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
		l.Font = Enum.Font.FredokaOne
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
		floor.Color = PALETTE.Snow
		floor.Material = Enum.Material.Snow
		floor.MaterialVariant = "STX_WhiteSnow" -- AI-generált valósághű hó (MaterialService)
		-- a padló teteje egy síkban volt a hub talajával (és a sakktábla lapjai fölötte): villogott (z-fighting)
		floor.CFrame += Vector3.new(0, 0.1, 0)
	end
	local signPart = sign(f, origin * CFrame.new(0, 9, 42), "Empty Lodge", Vector2.new(24, 5))
	-- decorative lights along the fence
	for i = -2, 2 do
		local bulb = Instance.new("Part")
		bulb.Shape = Enum.PartType.Ball
		bulb.Size = Vector3.new(1.2, 1.2, 1.2)
		bulb.Material = Enum.Material.Neon
		bulb.Color = (i % 2 == 0) and PALETTE.Red or PALETTE.Gold
		bulb.Anchored = true
		bulb.CanCollide = false
		bulb.CFrame = origin * CFrame.new(i * 20, 5.6, 44)
		bulb.Parent = f
	end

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
	ff.Size = Vector3.new(Config.Map.BaseSize[1], Config.Base.LockVolumeHeight, Config.Map.BaseSize[3])
	ff.CFrame = origin * CFrame.new(0, Config.Base.LockVolumeHeight / 2, 0)
	ff.Transparency = 1
	ff.Parent = f
	plot.LockField = ff
	-- private treadmill in front of the lodge
	local tcf = origin * CFrame.new(V3(Config.Base.TreadmillOffset))
	local tm = RB.Get("Treadmill", Config.Models.Treadmill1, 7)
	tm:PivotTo(tcf)
	tm.Parent = f
	plot.Treadmill = tm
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
	for _, d in ipairs(M.Decorations) do
		local m
		if d.Model == "GiantEgg" then
			-- óriás gömbdísz a hub közepén (a régi óriástojás helyett)
			local Ornament = require(game:GetService("ReplicatedStorage"):WaitForChild("STXv2"):WaitForChild("Ornament"))
			m = RB.Build(Ornament.Recipe(Data.Egg.E21.Recipe, "E21"), "GiantOrnament", 6)
		else
			m = RB.Build(Config.Models[d.Model], d.Model)
		end
		place(m, d.Position, d.Yaw, deco)
		if d.Model == "Gate" and d.Label ~= "" then
			local b = Data.BiomeAtZ(d.Position[3] + 1)
			local need = b and b.RequiredSpeed or 0
			local txt = d.Label .. (need > 0 and ("  •  " .. Core.Format.Money(need) .. " Speed") or "")
			sign(deco, CFrame.new(d.Position[1], 30, d.Position[3] - 2) * CFrame.Angles(0, math.pi, 0), txt, Vector2.new(60, 7), PALETTE.Pine)
		end
	end

	-- biome gates (server ejects; clients collide locally when locked)
	local gates = folder("Gates", root)
	for _, b in ipairs(Config.Biomes) do
		if b.RequiredSpeed > 0 then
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
			g:SetAttribute("Biome", b.Id)
			g.Parent = gates
			World.Gates[b.Id] = g
		end
	end

	-- shared treadmills
	local training = folder("Training", root)
	for i, pad in ipairs(M.TrainingPads) do
		local m = RB.Get("Treadmill", Config.Models["Treadmill" .. (pad.TierVisual or 1)], 7)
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
	local off = 124 + (e.Tier - 1) * 24
	for _, x in ipairs({ -off, off }) do
		local m = RB.Get("PaidTreadmill", Config.Models.PaidTreadmill, 7.5)
		if not m:GetAttribute("AI") then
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
		local tag = RB.Billboard(root2, 6, 220, 60, 90)
		RB.Label(tag, "x" .. e.TrainingMultiplier .. " TREADMILL", col, 30)
		RB.Label(tag, e.Name .. " • " .. e.SuggestedRobux .. " R$", PALETTE.Snow, 24, 32, false)
		table.insert(World.Pads, { Model = m, Paid = true, Product = e.Id })
	end
	end
	sign(training, CFrame.new(0, 14, -456), "TRAIN YOUR SPEED", Vector2.new(46, 6), PALETTE.Pine)
	for _, z in ipairs(M.TrainingZones) do
		local part = zonePart(z.Id, z.Position, z.Size, training)
		table.insert(World.TrainingZones, { Id = z.Id, Part = part, Center = V3(z.Position), Size = V3(z.Size) })
	end
	for _, e in ipairs(paidTiers) do
		local off = 124 + (e.Tier - 1) * 24
		for _, x in ipairs({ -off, off }) do
			local part = zonePart("PaidTraining", { x, 6, -440 }, { 12, 12, 16 }, training)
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

	-- shops
	local shops = folder("Shops", root)
	for _, sdef in ipairs(M.Shops) do
		local m = RB.Build(Config.Models.Shop, sdef.Id)
		place(m, sdef.Position, sdef.Yaw, shops)
		local counter = m:FindFirstChild("Counter") :: BasePart
		local pp = prompt(counter, "Open", sdef.Name, 0, 14)
		pp:SetAttribute("OpenPanel", sdef.Id)
		sign(shops, CFrame.new(V3(sdef.Position) + Vector3.new(0, 12.5, 3)) * CFrame.Angles(0, math.pi, 0), sdef.Name, Vector2.new(20, 3.5), PALETTE.Red)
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
	sign(root, CFrame.new(220, 12, -312) * CFrame.Angles(0, math.pi, 0), "KRAMPUS ARENA", Vector2.new(26, 4), PALETTE.Red)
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
