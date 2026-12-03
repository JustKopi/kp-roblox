--!nonstrict
-- Steal The XMas v2 – "Jinglewild Market": karácsonyi vásári falu a futópálya elején, a Tinsel Meadow bejáratánál (Z 215..400).
--   * fabódék csíkos ponyvával, havas tetővel, meleg fényekkel, áruval és kéményfüsttel, két sorban
--   * fényfüzérek a főutca fölött, bejárati kapu, nagy karácsonyfa a téren, korcsolyapálya, körhinta, tűzkosarak
--   * interakció: forró kakaó (rövid sebesség-löket), díszbolt (Holiday Styles panel)
--   * Life.luau ide küld árusokat és sétáló vásárlókat (Village.VendorSpots / Village.Areas)
local Core = require(script.Parent.Core)
local RB = Core.RB

local Village = {
	VendorSpots = {} :: { CFrame },
	Areas = {} :: { { X1: number, X2: number, Z1: number, Z2: number } },
	CarolSpots = {} :: { CFrame },
}

local Z1, Z2 = 215, 400
local STALL_Z = { 244, 288, 332, 376 }
local HALF = 238
local STREET = 48 -- a futópálya fél-szélessége (szabadon marad)
local COCOA_BOOST, COCOA_SECONDS, COCOA_COOLDOWN = 1.25, 20, 90

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local RED, WHITE, GOLD, GREEN, WOOD, WOOD2, SNOW = rgb(205, 40, 52), rgb(250, 252, 255), rgb(255, 196, 70), rgb(32, 128, 66), rgb(140, 92, 58), rgb(110, 70, 44), rgb(244, 249, 255)
local AWNINGS = { { RED, WHITE }, { GREEN, WHITE }, { rgb(40, 90, 170), WHITE }, { RED, GOLD } }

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

local function signText(p: BasePart, text: string, face: Enum.NormalId?, color: Color3?)
	local g = Instance.new("SurfaceGui")
	g.Face = face or Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 28
	g.LightInfluence = 0
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color or WHITE
	l.TextStrokeTransparency = 0.35
	l.Text = text
	l.Parent = g
end

local function smoke(parent: BasePart)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(rgb(200, 200, 205))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4) })
	e.Lifetime = NumberRange.new(3, 5)
	e.Rate = 3
	e.Speed = NumberRange.new(2, 4)
	e.SpreadAngle = Vector2.new(12, 12)
	e.Acceleration = Vector3.new(0.6, 0.4, 0)
	e.LightInfluence = 1
	e.Parent = parent
end

local function warmLight(parent: BasePart, range: number?, brightness: number?)
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 190, 120)
	l.Range = range or 14
	l.Brightness = brightness or 1.4
	l.Shadows = false
	l.Parent = parent
end

-- áru a pulton: kis színes tárgyak
local GOODS = {
	Ornaments = function(f, cf)
		for i = -4, 4, 2 do
			local b = part(f, Vector3.new(1.2, 1.2, 1.2), cf * CFrame.new(i, 0.8, 0), ({ RED, GOLD, GREEN, rgb(60, 120, 230) })[(i // 2) % 4 + 1], false, Enum.Material.Glass, Enum.PartType.Ball)
			b.Reflectance = 0.2
		end
	end,
	Cocoa = function(f, cf)
		for i = -4, 4, 2 do
			part(f, Vector3.new(0.9, 1.1, 0.9), cf * CFrame.new(i, 0.75, 0), WHITE, false, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder).CFrame = cf * CFrame.new(i, 0.75, 0) * CFrame.Angles(0, 0, math.rad(90))
			part(f, Vector3.new(0.2, 0.8, 0.8), cf * CFrame.new(i, 1.32, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(110, 60, 30), false, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
		end
	end,
	Gingerbread = function(f, cf)
		for i = -4, 4, 2 do
			part(f, Vector3.new(1.4, 1.8, 0.4), cf * CFrame.new(i, 1, 0), rgb(176, 108, 56), false)
			part(f, Vector3.new(1.5, 0.15, 0.45), cf * CFrame.new(i, 1.4, 0), WHITE, false)
		end
	end,
	Candles = function(f, cf)
		for i = -4, 4, 1.6 do
			local c = part(f, Vector3.new(0.5, 1.6, 0.5), cf * CFrame.new(i, 0.9, 0), (i > 0) and RED or WHITE, false)
			local fl = part(f, Vector3.new(0.3, 0.45, 0.3), cf * CFrame.new(i, 1.9, 0), GOLD, false, Enum.Material.Neon)
			fl.Name = "Flame"
			c.Name = "Candle"
		end
	end,
	Toys = function(f, cf)
		part(f, Vector3.new(1.6, 1.6, 1.6), cf * CFrame.new(-3.5, 0.9, 0), RED, false)
		part(f, Vector3.new(1.4, 1.4, 1.4), cf * CFrame.new(-1.2, 0.8, 0), rgb(60, 120, 230), false)
		part(f, Vector3.new(1.8, 1.1, 1.1), cf * CFrame.new(1.4, 0.65, 0), GREEN, false)
		part(f, Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(3.6, 0.75, 0), GOLD, false, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end,
	Chestnuts = function(f, cf)
		local pan = part(f, Vector3.new(0.4, 5, 5), cf * CFrame.new(0, 0.3, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(40, 40, 45), false, Enum.Material.Metal, Enum.PartType.Cylinder)
		for i = 1, 9 do
			part(f, Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(math.cos(i) * 1.6, 0.6, math.sin(i) * 1.6), rgb(120, 60, 30), false, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		end
		smoke(pan)
	end,
}

-- egy bódé (pivot = talaj közepe, eleje -Z felé)
local function stall(parent, cf: CFrame, name: string, goods: string, awning)
	local f = Instance.new("Model")
	f.Name = "Stall_" .. name:gsub("%s", "")
	part(f, Vector3.new(14, 0.6, 10), cf * CFrame.new(0, 0.3, 0), WOOD2, true)
	part(f, Vector3.new(14, 9, 0.6), cf * CFrame.new(0, 5, 4.7), WOOD, true)
	for _, s in ipairs({ -1, 1 }) do
		part(f, Vector3.new(0.6, 9, 10), cf * CFrame.new(s * 6.7, 5, 0), WOOD, true)
		-- sarokoszlopok
		part(f, Vector3.new(0.8, 9.6, 0.8), cf * CFrame.new(s * 6.8, 4.8, -4.8), WOOD2, true)
	end
	-- pult
	part(f, Vector3.new(13.2, 3.2, 1.6), cf * CFrame.new(0, 1.6 + 0.6, -4), WOOD, true)
	local top = part(f, Vector3.new(14, 0.3, 2), cf * CFrame.new(0, 3.95, -4), rgb(170, 120, 80), true)
	-- tető (döntött) + hósapka
	local roof = part(f, Vector3.new(16, 0.6, 13), cf * CFrame.new(0, 10.4, -0.4) * CFrame.Angles(math.rad(-14), 0, 0), WOOD2, true)
	part(f, Vector3.new(16.2, 0.5, 13.2), roof.CFrame * CFrame.new(0, 0.5, 0), SNOW, false, Enum.Material.Snow)
	-- csíkos ponyva elöl
	for i = 0, 7 do
		local c = (i % 2 == 0) and awning[1] or awning[2]
		part(f, Vector3.new(2, 1.8, 0.2), cf * CFrame.new(-7 + i * 2 + 1, 8.6, -6.4), c, false, Enum.Material.Fabric)
	end
	-- névtábla
	local board = part(f, Vector3.new(10, 2, 0.4), cf * CFrame.new(0, 12.6, -5.6) * CFrame.Angles(math.rad(-14), 0, 0), GREEN, false)
	signText(board, name, Enum.NormalId.Front, WHITE)
	-- izzósor a ponyva alján
	for i = 0, 6 do
		local b = part(f, Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(-6 + i * 2, 7.5, -6.5), (i % 2 == 0) and GOLD or RED, false, Enum.Material.Neon, Enum.PartType.Ball)
		b.Name = "Bulb"
	end
	local lamp = part(f, Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(0, 7.8, 0), GOLD, false, Enum.Material.Neon)
	warmLight(lamp, 16, 1.2)
	-- kémény füsttel
	local pipe = part(f, Vector3.new(1, 4, 1), cf * CFrame.new(4.5, 13, 3), rgb(60, 60, 66), true, Enum.Material.Metal)
	smoke(pipe)
	local g = GOODS[goods]
	if g then
		g(f, top.CFrame * CFrame.new(0, 0.15, 0))
	end
	f.Parent = parent
	-- árus helye: a pult mögött, előre nézve
	table.insert(Village.VendorSpots, cf * CFrame.new(0, 3.6, -1.6)) -- HRP-magasság a bódé padlója fölött
	return f, top
end

local function festoon(parent, a: Vector3, b: Vector3, sag: number, step: number)
	local n = math.max(2, math.floor((b - a).Magnitude / step))
	local cols = { RED, GOLD, GREEN, rgb(80, 150, 255), WHITE }
	for i = 0, n do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		part(parent, Vector3.new(0.9, 0.9, 0.9), CFrame.new(p), cols[i % #cols + 1], false, Enum.Material.Neon, Enum.PartType.Ball).Name = "Bulb"
	end
end

local function brazier(parent, pos: Vector3)
	part(parent, Vector3.new(0.6, 3, 0.6), CFrame.new(pos + Vector3.new(0, 1.5, 0)), rgb(50, 50, 55), true, Enum.Material.Metal)
	local bowl = part(parent, Vector3.new(1.2, 3.4, 3.4), CFrame.new(pos + Vector3.new(0, 3.4, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(50, 50, 55), true, Enum.Material.Metal, Enum.PartType.Cylinder)
	local fire = Instance.new("Fire")
	fire.Heat = 6
	fire.Size = 4
	fire.Color = rgb(255, 150, 60)
	fire.SecondaryColor = rgb(255, 60, 20)
	fire.Parent = bowl
	warmLight(bowl, 18, 2)
end

local function cocoaPrompt(counter: BasePart)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Drink Hot Cocoa"
	pp.ObjectText = ("x%.2g speed for %ds"):format(COCOA_BOOST, COCOA_SECONDS)
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp.Parent = counter
	local last = {}
	pp.Triggered:Connect(function(player)
		local s = Core.S[player]
		if not s then
			return
		end
		local now = os.clock()
		if last[player] and now - last[player] < COCOA_COOLDOWN then
			Core.Toast(player, ("Still warm! Next cocoa in %ds."):format(math.ceil(COCOA_COOLDOWN - (now - last[player]))), "Warn")
			return
		end
		last[player] = now
		s.boostUntil = now + COCOA_SECONDS
		s.boostMult = math.max(s.boostMult or 1, COCOA_BOOST)
		Core.NotifyRemote:FireClient(player, "Effect", { Kind = "Boost", Data = { Seconds = COCOA_SECONDS } })
		Core.Toast(player, "Mmm, hot cocoa! Speed boost for " .. COCOA_SECONDS .. "s", "Good")
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

local function stylePrompt(counter: BasePart)
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = "Browse"
	pp.ObjectText = "Holiday Styles"
	pp.MaxActivationDistance = 12
	pp.RequiresLineOfSight = false
	pp:SetAttribute("OpenPanel", "StyleShop")
	pp.Parent = counter
end

local function prop(parent, id, h, pos: Vector3, yaw, col: Vector3?)
	local m = RB.AIModel(id, h)
	if not m then
		return nil
	end
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	m.Parent = parent
	if col then
		part(m, col, CFrame.new(pos + Vector3.new(0, col.Y / 2, 0)), WHITE, true).Transparency = 1
	end
	return m
end

function Village.Build(root: Instance)
	local f = Instance.new("Folder")
	f.Name = "ChristmasMarket"
	f.Parent = root
	local ZM = (Z1 + Z2) / 2

	-- macskaköves tér a főutca két oldalán (a futópálya marad)
	for _, s in ipairs({ -1, 1 }) do
		local x1, x2 = STREET + 0.5, HALF
		part(f, Vector3.new(x2 - x1, 0.3, Z2 - Z1), CFrame.new(s * (x1 + x2) / 2, 0.12, ZM), rgb(196, 186, 178), true, Enum.Material.Cobblestone).Name = "MarketFloor"
	end
	task.wait()

	-- bejárati kapu (a hub felől érkezőknek)
	for _, s in ipairs({ -1, 1 }) do
		part(f, Vector3.new(3, 26, 3), CFrame.new(s * (STREET + 3), 13, Z1), RED, true).Name = "GatePillar"
		part(f, Vector3.new(3.4, 1.2, 3.4), CFrame.new(s * (STREET + 3), 26.6, Z1), GOLD, false, Enum.Material.Neon)
	end
	local beam = part(f, Vector3.new(STREET * 2 + 10, 5, 1), CFrame.new(0, 23, Z1), GREEN, false)
	signText(beam, "JINGLEWILD CHRISTMAS MARKET", Enum.NormalId.Front, GOLD)
	signText(beam, "JINGLEWILD CHRISTMAS MARKET", Enum.NormalId.Back, GOLD)
	festoon(f, Vector3.new(-STREET - 3, 20.5, Z1 - 0.8), Vector3.new(STREET + 3, 20.5, Z1 - 0.8), 1.5, 3)
	-- kijárati kapu (a Tinsel Meadow felé), kisebb
	for _, s in ipairs({ -1, 1 }) do
		part(f, Vector3.new(2.4, 18, 2.4), CFrame.new(s * (STREET + 3), 9, Z2), GREEN, true).Name = "GatePillar"
	end
	local beam2 = part(f, Vector3.new(STREET * 2 + 8, 3.5, 1), CFrame.new(0, 16.5, Z2), RED, false)
	signText(beam2, "TINSEL MEADOW  ➜", Enum.NormalId.Back, WHITE)
	signText(beam2, "MARKET  ➜", Enum.NormalId.Front, WHITE)

	-- bódék: egy sor mindkét oldalon, a főutcára néz
	local names = {
		{ "Hot Cocoa", "Cocoa" }, { "Ornaments", "Ornaments" }, { "Gingerbread", "Gingerbread" }, { "Roasted Chestnuts", "Chestnuts" },
		{ "Candles", "Candles" }, { "Wooden Toys", "Toys" }, { "Mulled Punch", "Cocoa" }, { "Glass Baubles", "Ornaments" },
	}
	local k = 0
	for _, side in ipairs({ -1, 1 }) do
		for _, z in ipairs(STALL_Z) do
			k += 1
			local def = names[(k - 1) % #names + 1]
			local cf = CFrame.new(side * 72, 0.27, z) * CFrame.Angles(0, math.rad(side > 0 and 90 or -90), 0)
			local _, counter = stall(f, cf, def[1], def[2], AWNINGS[(k % #AWNINGS) + 1])
			if def[2] == "Cocoa" then
				cocoaPrompt(counter)
			elseif def[2] == "Ornaments" then
				stylePrompt(counter)
			end
		end
		task.wait()
	end
	-- fényfüzérek a főutca fölött
	for _, z in ipairs(STALL_Z) do
		festoon(f, Vector3.new(-66, 13.5, z), Vector3.new(66, 13.5, z), 3, 4)
	end
	task.wait()

	-- jobb oldal: nagy karácsonyfa ajándékokkal, padokkal
	local treePos = Vector3.new(170, 0.3, 360)
	local tree = prop(f, "XmasTree", 40, treePos, 0, Vector3.new(12, 40, 12))
	if not tree then
		part(f, Vector3.new(26, 32, 26), CFrame.new(treePos + Vector3.new(0, 16, 0)), GREEN, true, Enum.Material.Grass, Enum.PartType.Ball)
	end
	local star = part(f, Vector3.new(3, 3, 3), CFrame.new(treePos + Vector3.new(0, 42, 0)) * CFrame.Angles(0, 0, math.rad(45)), GOLD, false, Enum.Material.Neon)
	star.Name = "TreeStar"
	local starLight = Instance.new("PointLight")
	starLight.Color = GOLD
	starLight.Range = 30
	starLight.Brightness = 2
	starLight.Parent = star
	for i = 1, 6 do
		local a = i * math.pi / 3
		prop(f, "Gift", 3 + (i % 3), treePos + Vector3.new(math.cos(a) * 10, 0, math.sin(a) * 9), i * 40)
	end
	for _, a in ipairs({ 2.4, 3.0, 3.6, 4.2 }) do
		-- kántálók a fa előtt, a főutca felé fordulva
		table.insert(Village.CarolSpots, CFrame.lookAt(treePos + Vector3.new(math.cos(a) * 17, 3, math.sin(a) * 15), treePos + Vector3.new(-60, 3, 0)))
	end

	-- jobb oldal elöl: körhinta – a kliens forgatja (SpinDps)
	local car = Vector3.new(170, 0.3, 270)
	part(f, Vector3.new(1.2, 30, 30), CFrame.new(car + Vector3.new(0, 0.6, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(250, 230, 200), true, Enum.Material.Wood, Enum.PartType.Cylinder)
	local spin = Instance.new("Model")
	spin.Name = "Spin"
	local pole = part(spin, Vector3.new(2, 16, 2), CFrame.new(car + Vector3.new(0, 9, 0)), GOLD, false, Enum.Material.Metal, Enum.PartType.Block)
	spin.PrimaryPart = pole
	local canopy = part(spin, Vector3.new(4, 32, 32), CFrame.new(car + Vector3.new(0, 18, 0)) * CFrame.Angles(0, 0, math.rad(90)), RED, false, Enum.Material.Fabric, Enum.PartType.Cylinder)
	part(spin, Vector3.new(4.2, 26, 26), canopy.CFrame * CFrame.new(0.2, 0, 0), WHITE, false, Enum.Material.Fabric, Enum.PartType.Cylinder)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local p = car + Vector3.new(math.cos(a) * 11, 0, math.sin(a) * 11)
		part(spin, Vector3.new(0.4, 14, 0.4), CFrame.new(p + Vector3.new(0, 9, 0)), GOLD, false, Enum.Material.Metal)
		local horse = part(spin, Vector3.new(1.4, 2.4, 4), CFrame.lookAt(p + Vector3.new(0, 4 + (i % 2), 0), p + Vector3.new(-math.sin(a), 4 + (i % 2), math.cos(a))), ({ WHITE, rgb(230, 190, 120), rgb(120, 80, 50) })[i % 3 + 1], false)
		horse.Name = "Horse"
		part(spin, Vector3.new(1, 1.6, 1.4), horse.CFrame * CFrame.new(0, 1.6, -2), horse.Color, false)
	end
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		part(spin, Vector3.new(0.7, 0.7, 0.7), CFrame.new(car + Vector3.new(math.cos(a) * 15.5, 16, math.sin(a) * 15.5)), (i % 2 == 0) and GOLD or WHITE, false, Enum.Material.Neon, Enum.PartType.Ball)
	end
	spin:SetAttribute("SpinDps", 30) -- a parent előtt, hogy a kliens scan-je már lássa
	spin.Parent = f
	warmLight(pole, 28, 1.5)

	-- bal oldal: korcsolyapálya + tűzrakóhely padokkal
	local rink = Vector3.new(-172, 0.3, 300)
	local ice = part(f, Vector3.new(0.3, 50, 50), CFrame.new(rink + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), rgb(190, 230, 255), true, Enum.Material.Ice, Enum.PartType.Cylinder)
	ice.Name = "SkatingRink"
	ice.Reflectance = 0.25
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local p = rink + Vector3.new(math.cos(a) * 26, 1, math.sin(a) * 26)
		if math.cos(a) < 0.92 then -- nyílás a főutca felé (+X)
			part(f, Vector3.new(7, 2, 1), CFrame.lookAt(p, rink + Vector3.new(0, 1, 0)), (i % 2 == 0) and RED or WHITE, true)
		end
	end
	brazier(f, Vector3.new(-172, 0.3, 365))
	for _, a in ipairs({ 0.3, 1.9, 3.5, 5.0 }) do
		local p = Vector3.new(-172 + math.cos(a) * 9, 0, 365 + math.sin(a) * 9)
		local cf = CFrame.lookAt(p, Vector3.new(-172, 0, 365))
		part(f, Vector3.new(6, 0.6, 2), cf * CFrame.new(0, 1.6, 0), WOOD, true)
		part(f, Vector3.new(6, 2, 0.4), cf * CFrame.new(0, 2.6, 1), WOOD2, true)
	end

	-- tűzkosarak a főutca mentén
	for _, x in ipairs({ -104, 104 }) do
		for _, z in ipairs({ 262, 355 }) do
			brazier(f, Vector3.new(x, 0.3, z))
		end
	end
	-- lámpák
	for _, x in ipairs({ -124, 124 }) do
		for z = Z1 + 15, Z2 - 10, 55 do
			prop(f, "StreetLamp", 16, Vector3.new(x, 0.3, z), x > 0 and 90 or -90, Vector3.new(1.4, 16, 1.4))
		end
	end
	-- fenyők a falak mentén
	for z = Z1 + 10, Z2 - 5, 36 do
		for _, x in ipairs({ -228, 228 }) do
			prop(f, "SnowyRedwood", 30, Vector3.new(x, 0.3, z), (z * 7) % 360, Vector3.new(3, 26, 3))
		end
	end

	-- séta-területek (Life.luau)
	Village.Areas = {
		{ X1 = -142, X2 = -98, Z1 = Z1 + 12, Z2 = Z2 - 12 },
		{ X1 = 98, X2 = 142, Z1 = Z1 + 12, Z2 = Z2 - 12 },
		{ X1 = -40, X2 = 40, Z1 = Z1 + 10, Z2 = Z2 - 10 },
		{ X1 = 120, X2 = 150, Z1 = 300, Z2 = 335 },
	}
	Village.Built = true
	return f
end

return Village
