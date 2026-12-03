-- MapBuilder: procedurally builds the Wishworks Depot plaza and 8 Cozy Cabin plots.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Config = require(ReplicatedStorage.Shared.GameConfig)
local M = Config.Map

local MapBuilder = {}

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local COLORS = {
	snow = rgb(235, 242, 250),
	plaza = rgb(210, 222, 235),
	path = rgb(196, 170, 140),
	wood = rgb(120, 78, 52),
	darkWood = rgb(84, 54, 38),
	red = rgb(201, 57, 76),
	green = rgb(48, 133, 103),
	gold = rgb(255, 201, 87),
	ice = rgb(96, 192, 232),
	cream = rgb(255, 239, 201),
	night = rgb(28, 48, 66),
}

local function part(parent, props)
	local p = Instance.new(props.Class or "Part")
	props.Class = nil
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = parent
	return p
end

local function billboard(adornee, text, color, offsetY, size)
	local bb = Instance.new("BillboardGui")
	bb.Name = "Label"
	bb.Size = size or UDim2.fromOffset(220, 50)
	bb.StudsOffset = Vector3.new(0, offsetY or 4, 0)
	bb.AlwaysOnTop = false
	bb.MaxDistance = 120
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Text = text
	local s = Instance.new("UIStroke")
	s.Thickness = 2
	s.Color = Color3.fromRGB(18, 32, 49)
	s.Parent = t
	t.Parent = bb
	bb.Parent = adornee
	return bb
end
MapBuilder.Billboard = billboard

local function tree(parent, pos, scale)
	scale = scale or 1
	local m = Instance.new("Model")
	m.Name = "PineTree"
	part(m, { Name = "Trunk", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3 * scale, 1.6 * scale, 1.6 * scale), CFrame = CFrame.new(pos + Vector3.new(0, 1.5 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = COLORS.darkWood, Material = Enum.Material.Wood })
	local layers = { { 9, 2.5 }, { 7, 2.2 }, { 5, 2 }, { 3, 1.8 } }
	local y = 3 * scale
	for i, l in ipairs(layers) do
		local d, h = l[1] * scale, l[2] * scale
		part(m, { Name = "Layer" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(h, d, d), CFrame = CFrame.new(pos + Vector3.new(0, y + h / 2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = rgb(36, 110, 78), Material = Enum.Material.Grass })
		part(m, { Name = "Snow" .. i, Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.3 * scale, d * 0.8, d * 0.8), CFrame = CFrame.new(pos + Vector3.new(0, y + h + 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = COLORS.snow, Material = Enum.Material.Snow })
		-- ornaments
		for k = 1, 4 do
			local a = math.rad(k * 90 + i * 30)
			local colors = { COLORS.red, COLORS.gold, COLORS.ice, COLORS.cream }
			part(m, { Name = "Orn", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.6 * scale, Position = pos + Vector3.new(math.cos(a) * d / 2, y + 0.3 * scale, math.sin(a) * d / 2), Color = colors[(k + i) % 4 + 1], Material = Enum.Material.Neon, CanCollide = false })
		end
		y += h
	end
	local star = part(m, { Name = "Star", Shape = Enum.PartType.Ball, Size = Vector3.one * 1.4 * scale, Position = pos + Vector3.new(0, y + 0.8 * scale, 0), Color = COLORS.gold, Material = Enum.Material.Neon, CanCollide = false })
	local l = Instance.new("PointLight")
	l.Color = COLORS.gold
	l.Range = 12 * scale
	l.Brightness = 1
	l.Parent = star
	m.Parent = parent
	return m
end

local function lightString(parent, cfA, cfB, count)
	local colors = { COLORS.red, COLORS.gold, COLORS.green, COLORS.ice }
	for i = 0, count - 1 do
		local p = cfA.Position:Lerp(cfB.Position, (i + 0.5) / count)
		part(parent, { Name = "Bulb", Shape = Enum.PartType.Ball, Size = Vector3.one * 0.5, Position = p, Color = colors[i % 4 + 1], Material = Enum.Material.Neon, CanCollide = false, CanQuery = false })
	end
end

local function station(parent, name, pos, size, color, label, labelColor)
	local m = Instance.new("Model")
	m.Name = name
	local base = part(m, { Name = "Base", Size = size, Position = pos + Vector3.new(0, size.Y / 2, 0), Color = color, Material = Enum.Material.Wood })
	part(m, { Name = "Top", Size = Vector3.new(size.X + 0.4, 0.3, size.Z + 0.4), Position = pos + Vector3.new(0, size.Y + 0.15, 0), Color = COLORS.cream, Material = Enum.Material.SmoothPlastic })
	-- canopy
	part(m, { Name = "PoleL", Size = Vector3.new(0.4, 6, 0.4), Position = pos + Vector3.new(-size.X / 2, size.Y + 3, size.Z / 2 - 0.3), Color = COLORS.red })
	part(m, { Name = "PoleR", Size = Vector3.new(0.4, 6, 0.4), Position = pos + Vector3.new(size.X / 2, size.Y + 3, size.Z / 2 - 0.3), Color = COLORS.red })
	part(m, { Name = "Canopy", Size = Vector3.new(size.X + 1, 0.4, size.Z + 1), Position = pos + Vector3.new(0, size.Y + 6.2, 0), Color = labelColor or COLORS.red, Material = Enum.Material.Fabric })
	m.PrimaryPart = base
	billboard(base, label, labelColor or Color3.new(1, 1, 1), size.Y + 7.5, UDim2.fromOffset(260, 56))
	m.Parent = parent
	return m
end

function MapBuilder.BuildPlot(parent, index)
	local center = v3(M.PlotCenters[index])
	local yaw = M.PlotYaw[index]
	local cf = CFrame.new(center) * CFrame.Angles(0, math.rad(yaw), 0)
	local function L(x, y, z)
		return cf * CFrame.new(x, y, z)
	end
	local plot = Instance.new("Model")
	plot.Name = "Plot" .. index
	plot:SetAttribute("PlotIndex", index)
	local floor = part(plot, { Name = "Floor", Size = v3(M.PlotSize), CFrame = cf, Color = rgb(150, 110, 80), Material = Enum.Material.WoodPlanks })
	plot.PrimaryPart = floor
	local W, D = M.PlotSize[1], M.PlotSize[3]
	local wallH = M.WallHeight
	local walls = Instance.new("Folder")
	walls.Name = "Walls"
	walls.Parent = plot
	local wallColor = rgb(176, 96, 70)
	part(walls, { Name = "Left", Size = Vector3.new(1, wallH, D), CFrame = L(-W / 2 + 0.5, 0.5 + wallH / 2, 0), Color = wallColor, Material = Enum.Material.Brick })
	part(walls, { Name = "Right", Size = Vector3.new(1, wallH, D), CFrame = L(W / 2 - 0.5, 0.5 + wallH / 2, 0), Color = wallColor, Material = Enum.Material.Brick })
	part(walls, { Name = "Back", Size = Vector3.new(W, wallH, 1), CFrame = L(0, 0.5 + wallH / 2, D / 2 - 0.5), Color = wallColor, Material = Enum.Material.Brick })
	local ew = M.EntranceWidth
	local sideW = (W - ew) / 2
	part(walls, { Name = "FrontL", Size = Vector3.new(sideW, wallH, 1), CFrame = L(-(ew / 2 + sideW / 2), 0.5 + wallH / 2, -D / 2 + 0.5), Color = wallColor, Material = Enum.Material.Brick })
	part(walls, { Name = "FrontR", Size = Vector3.new(sideW, wallH, 1), CFrame = L(ew / 2 + sideW / 2, 0.5 + wallH / 2, -D / 2 + 0.5), Color = wallColor, Material = Enum.Material.Brick })
	part(walls, { Name = "Lintel", Size = Vector3.new(ew, 3, 1), CFrame = L(0, 0.5 + wallH - 1.5, -D / 2 + 0.5), Color = wallColor, Material = Enum.Material.Brick })
	-- snowy roof (transparent so you can see inside from above)
	local roof = part(walls, { Name = "Roof", Size = Vector3.new(W + 2, 1, D + 2), CFrame = L(0, M.RoofHeight, 0), Color = COLORS.snow, Material = Enum.Material.Snow, Transparency = Config.Feedback.RoofTransparency, CanCollide = true })
	roof.CastShadow = false
	-- string lights on front
	lightString(plot, L(-W / 2, 0.5 + wallH + 0.3, -D / 2), L(W / 2, 0.5 + wallH + 0.3, -D / 2), 18)

	-- Owner sign above entrance
	local sign = part(plot, { Name = "OwnerSign", Size = Vector3.new(16, 3, 0.5), CFrame = L(0, 0.5 + wallH + 2.2, -D / 2 + 0.2), Color = COLORS.green, Material = Enum.Material.SmoothPlastic })
	local sg = Instance.new("SurfaceGui")
	sg.Name = "SignGui"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 40
	sg.LightInfluence = 0
	local st = Instance.new("TextLabel")
	st.Name = "Text"
	st.Size = UDim2.fromScale(1, 1)
	st.BackgroundTransparency = 1
	st.Font = Enum.Font.GothamBold
	st.TextScaled = true
	st.TextColor3 = COLORS.cream
	st.Text = "Empty Cabin"
	st.Parent = sg
	sg.Parent = sign

	-- Entrance barrier (visual lock)
	part(plot, { Name = "Barrier", Size = Vector3.new(ew, wallH - 3, 0.6), CFrame = L(0, 0.5 + (wallH - 3) / 2 + 0.5, -D / 2 + 0.5), Color = rgb(255, 90, 110), Material = Enum.Material.ForceField, Transparency = 1, CanCollide = false, CanQuery = false })

	-- Spawn marker
	part(plot, { Name = "SpawnPoint", Size = Vector3.new(4, 0.2, 4), CFrame = L(M.BaseSpawn[1], 1.1, M.BaseSpawn[3]), Color = COLORS.cream, Transparency = 0.6, CanCollide = false, CanQuery = false })

	-- Claim pad
	local claim = part(plot, { Name = "ClaimPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 7, 7), CFrame = L(M.ClaimPad[1], 1.2, M.ClaimPad[3]) * CFrame.Angles(0, 0, math.rad(90)), Color = COLORS.green, Material = Enum.Material.Neon, CanCollide = false })
	billboard(claim, "🎁 Drop gifts here", COLORS.cream, 3, UDim2.fromOffset(200, 40))

	-- Collect pad
	local collect = part(plot, { Name = "CollectPad", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 6, 6), CFrame = L(M.CollectPad[1], 1.2, M.CollectPad[3]) * CFrame.Angles(0, 0, math.rad(90)), Color = COLORS.gold, Material = Enum.Material.Neon, CanCollide = false })
	local cb = billboard(collect, "💰 $0", COLORS.gold, 3.5, UDim2.fromOffset(200, 50))
	cb.Name = "CashLabel"

	-- Lock button
	local lockBase = part(plot, { Name = "LockPedestal", Size = Vector3.new(2, 2.5, 2), CFrame = L(M.LockButton[1], 2.25, M.LockButton[3]), Color = COLORS.night })
	local lockBtn = part(plot, { Name = "LockButton", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.5, 1.8, 1.8), CFrame = L(M.LockButton[1], 3.75, M.LockButton[3]) * CFrame.Angles(0, 0, math.rad(90)), Color = COLORS.red, Material = Enum.Material.Neon })
	local lb = billboard(lockBtn, "🔒 Lock", COLORS.cream, 2.5, UDim2.fromOffset(180, 40))
	lb.Name = "LockLabel"
	local lp = Instance.new("ProximityPrompt")
	lp.Name = "LockPrompt"
	lp.ActionText = "Lock cabin"
	lp.ObjectText = "Cabin lock"
	lp.HoldDuration = 0.2
	lp.MaxActivationDistance = 9
	lp.RequiresLineOfSight = false
	lp.Parent = lockBtn
	lockBase.Parent = plot

	-- Upgrade sign
	local up = part(plot, { Name = "UpgradeSign", Size = Vector3.new(3, 3, 0.4), CFrame = L(M.UpgradeSign[1], 3, M.UpgradeSign[3]), Color = COLORS.ice, Material = Enum.Material.SmoothPlastic })
	billboard(up, "⬆ Upgrades", COLORS.cream, 2.5, UDim2.fromOffset(180, 40))
	local upp = Instance.new("ProximityPrompt")
	upp.Name = "UpgradePrompt"
	upp.ActionText = "Open upgrades"
	upp.ObjectText = "Cabin"
	upp.HoldDuration = 0
	upp.MaxActivationDistance = 9
	upp.RequiresLineOfSight = false
	upp.Parent = up

	-- Slots
	local slots = Instance.new("Folder")
	slots.Name = "Slots"
	slots.Parent = plot
	local i = 0
	for _, z in ipairs(M.SlotZ) do
		for _, x in ipairs(M.SlotX) do
			i += 1
			local ped = part(slots, { Name = "Slot" .. i, Size = Vector3.new(6, 2, 5), CFrame = L(x, 1.5, z), Color = i == 1 and COLORS.gold or rgb(225, 230, 240), Material = Enum.Material.Marble })
			ped:SetAttribute("SlotIndex", i)
			local tag = billboard(ped, i == 1 and "🛡 Safe slot" or "Empty", COLORS.cream, 3, UDim2.fromOffset(160, 34))
			tag.Name = "SlotLabel"
			tag.MaxDistance = 45
		end
	end

	-- Decorative trees beside entrance
	tree(plot, (L(-(ew / 2 + 3), 1, -D / 2 - 3)).Position, 0.45)
	tree(plot, (L(ew / 2 + 3, 1, -D / 2 - 3)).Position, 0.45)

	plot.Parent = parent
	return plot
end

function MapBuilder.Build()
	local old = workspace:FindFirstChild("STX_Map")
	if old then
		old:Destroy()
	end
	local map = Instance.new("Folder")
	map.Name = "STX_Map"

	local ground = part(map, { Name = "Ground", Size = v3(M.GroundSize), Position = v3(M.GroundCenter), Color = COLORS.snow, Material = Enum.Material.Snow })
	ground.Size = Vector3.new(M.GroundSize[1], M.GroundSize[2], M.GroundSize[3])
	part(map, { Name = "Plaza", Size = v3(M.CenterSize), Position = v3(M.CenterPosition), Color = COLORS.plaza, Material = Enum.Material.Slate })

	-- Paths: plaza edge -> plot entrances
	local paths = Instance.new("Folder")
	paths.Name = "Paths"
	paths.Parent = map
	for i = 1, #M.PlotCenters do
		local c = v3(M.PlotCenters[i])
		local cf = CFrame.new(c) * CFrame.Angles(0, math.rad(M.PlotYaw[i]), 0)
		local entrance = (cf * CFrame.new(0, 0, -M.PlotSize[3] / 2)).Position
		local dir = -cf.LookVector -- local -Z is LookVector; entrance faces plaza
		local _ = dir
		-- find plaza edge point along the plot facing direction
		local half = M.CenterSize[1] / 2
		local look = cf.LookVector
		local edge
		if math.abs(look.Z) > 0.5 then
			edge = Vector3.new(entrance.X, 0, math.sign(entrance.Z) * half)
		else
			edge = Vector3.new(math.sign(entrance.X) * half, 0, entrance.Z)
		end
		local mid = (edge + Vector3.new(entrance.X, 0, entrance.Z)) / 2
		local len = (edge - Vector3.new(entrance.X, 0, entrance.Z)).Magnitude + 2
		local size = math.abs(look.Z) > 0.5 and Vector3.new(M.PathWidth, 1, len) or Vector3.new(len, 1, M.PathWidth)
		part(paths, { Name = "Path" .. i, Size = size, Position = Vector3.new(mid.X, 0.5, mid.Z), Color = COLORS.path, Material = Enum.Material.Cobblestone })
	end

	-- Conveyor
	local depot = Instance.new("Folder")
	depot.Name = "Depot"
	depot.Parent = map
	local conv = part(depot, { Name = "Conveyor", Size = v3(M.ConveyorSize), Position = Vector3.new(M.ConveyorPosition[1], M.ConveyorPosition[2], M.ConveyorPosition[3]), Color = rgb(40, 44, 56), Material = Enum.Material.DiamondPlate })
	for s = -1, 1, 2 do
		part(depot, { Name = "Rail", Size = Vector3.new(M.ConveyorSize[1], 1, 0.6), Position = conv.Position + Vector3.new(0, 0.5, s * (M.ConveyorSize[3] / 2 + 0.3)), Color = COLORS.red, Material = Enum.Material.Neon })
	end
	local tex = Instance.new("Texture")
	tex.Face = Enum.NormalId.Top
	tex.Texture = ""
	tex.Parent = conv
	local beltSign = part(depot, { Name = "ConveyorSign", Size = Vector3.new(16, 3, 0.5), Position = Vector3.new(0, 9, -5), Color = COLORS.red })
	billboard(beltSign, "🎁 Gift Conveyor — hold E to buy", COLORS.cream, 3, UDim2.fromOffset(380, 50))
	part(depot, { Name = "ArchL", Size = Vector3.new(1, 8, 1), Position = Vector3.new(-8, 5, -5), Color = COLORS.cream })
	part(depot, { Name = "ArchR", Size = Vector3.new(1, 8, 1), Position = Vector3.new(8, 5, -5), Color = COLORS.cream })

	local plazaTop = M.CenterPosition[2] + M.CenterSize[2] / 2
	local function at(t)
		return Vector3.new(t[1], plazaTop, t[3])
	end
	station(depot, "StarterShelf", at(M.StarterShelf), Vector3.new(8, 3, 6), COLORS.wood, "🛡 Starter Gift", COLORS.cream)
	station(depot, "RareShelf", at(M.RestockShelves[1]), Vector3.new(8, 3, 6), COLORS.wood, "💎 Rare Shelf", Color3.fromRGB(101, 187, 255))
	station(depot, "EpicShelf", at(M.RestockShelves[2]), Vector3.new(8, 3, 6), COLORS.wood, "🔮 Epic Shelf", Color3.fromRGB(191, 141, 255))
	local sell = station(depot, "SellDesk", at(M.SellDesk), Vector3.new(8, 3, 6), COLORS.green, "💰 Sell Desk", COLORS.gold)
	local sp = Instance.new("ProximityPrompt")
	sp.Name = "SellPrompt"
	sp.ActionText = "Sell gifts"
	sp.ObjectText = "Sell desk"
	sp.HoldDuration = 0
	sp.MaxActivationDistance = 10
	sp.RequiresLineOfSight = false
	sp.Parent = sell.PrimaryPart
	local shop = station(depot, "GearShop", at(M.GearShop), Vector3.new(12, 3, 6), COLORS.red, "🛒 Gear Shop", COLORS.cream)
	local gp = Instance.new("ProximityPrompt")
	gp.Name = "ShopPrompt"
	gp.ActionText = "Open shop"
	gp.ObjectText = "Gear shop"
	gp.HoldDuration = 0
	gp.MaxActivationDistance = 10
	gp.RequiresLineOfSight = false
	gp.Parent = shop.PrimaryPart

	-- Event board
	local board = part(depot, { Name = "EventBoard", Size = Vector3.new(14, 7, 1), Position = at(M.EventSign) + Vector3.new(0, 6, 0), Color = COLORS.night })
	part(depot, { Name = "BoardLegL", Size = Vector3.new(0.8, 3, 0.8), Position = at(M.EventSign) + Vector3.new(-6, 1.5, 0), Color = COLORS.darkWood })
	part(depot, { Name = "BoardLegR", Size = Vector3.new(0.8, 3, 0.8), Position = at(M.EventSign) + Vector3.new(6, 1.5, 0), Color = COLORS.darkWood })
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui")
		g.Name = "BoardGui" .. face.Name
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		g.LightInfluence = 0
		local t = Instance.new("TextLabel")
		t.Name = "Text"
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.TextColor3 = COLORS.cream
		t.Text = "Winter clock"
		t.Parent = g
		g.Parent = board
	end

	local pad = part(depot, { Name = "EventPad", Size = Vector3.new(8, 0.4, 8), Position = at(M.EventPad) + Vector3.new(0, 0.2, 0), Color = COLORS.gold, Material = Enum.Material.Neon, Transparency = 0.5 })
	billboard(pad, "✨ Dawn Sleigh lands here", COLORS.gold, 3, UDim2.fromOffset(260, 40))

	-- Big plaza trees
	for _, p in ipairs({ Vector3.new(-46, plazaTop, -46), Vector3.new(46, plazaTop, -46), Vector3.new(-46, plazaTop, 46), Vector3.new(46, plazaTop, 46) }) do
		tree(depot, p, 1.1)
	end
	-- Scattered trees outside
	local rng = Random.new(42)
	for _ = 1, 26 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(140, 152)
		tree(map, Vector3.new(math.cos(a) * r, 0, math.sin(a) * r), rng:NextNumber(0.8, 1.3))
	end
	for _, c in ipairs({ { 72, 72 }, { -72, 72 }, { 72, -72 }, { -72, -72 } }) do
		tree(map, Vector3.new(c[1], 0, c[2]), 1.3)
	end

	-- Invisible boundary walls
	local b = M.BoundaryStuds
	for _, w in ipairs({ { 0, b, 2 * b, 1 }, { 0, -b, 2 * b, 1 }, { b, 0, 1, 2 * b }, { -b, 0, 1, 2 * b } }) do
		part(map, { Name = "Boundary", Size = Vector3.new(w[3], 60, w[4]), Position = Vector3.new(w[1], 30, w[2]), Transparency = 1, CanQuery = false })
	end

	-- Snowstorm emitter (enabled by EventService)
	local snow = part(map, { Name = "SnowCloud", Size = Vector3.new(320, 1, 320), Position = Vector3.new(0, 60, 0), Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false })
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Snow"
	pe.Rate = 400
	pe.Lifetime = NumberRange.new(8, 10)
	pe.Speed = NumberRange.new(6, 8)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Size = NumberSequence.new(0.35)
	pe.Color = ColorSequence.new(Color3.new(1, 1, 1))
	pe.LightEmission = 0.4
	pe.SpreadAngle = Vector2.new(15, 15)
	pe.Enabled = false
	pe.Parent = snow

	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plots.Parent = map
	for i = 1, #M.PlotCenters do
		MapBuilder.BuildPlot(plots, i)
	end

	local offers = Instance.new("Folder")
	offers.Name = "Offers"
	offers.Parent = map

	map.Parent = workspace

	-- Lighting
	local A = Config.Art
	Lighting.ClockTime = A.ClockTime
	Lighting.Brightness = A.Brightness
	Lighting.Ambient = rgb(A.Ambient[1], A.Ambient[2], A.Ambient[3])
	Lighting.OutdoorAmbient = rgb(A.OutdoorAmbient[1], A.OutdoorAmbient[2], A.OutdoorAmbient[3])
	Lighting.FogStart = A.FogStart
	Lighting.FogEnd = A.FogEnd
	Lighting.FogColor = rgb(A.FogColor[1], A.FogColor[2], A.FogColor[3])

	-- Remove default baseplate/spawn if present
	local bp = workspace:FindFirstChild("Baseplate")
	if bp then
		bp:Destroy()
	end
	local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn then
		spawn.Position = Vector3.new(0, 1.6, 30)
		spawn.Size = Vector3.new(6, 1, 6)
		spawn.Transparency = 1
		spawn.CanCollide = false
		spawn.Neutral = true
		local decal = spawn:FindFirstChildOfClass("Decal")
		if decal then
			decal:Destroy()
		end
	end
	return map
end

return MapBuilder
