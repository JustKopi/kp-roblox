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
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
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

-- egy bódé (pivot = talaj közepe, eleje -Z felé) – a közös, igényes Stall-modullal
local function stall(parent, cf: CFrame, name: string, goods: string, awning)
	local Stall = require(script.Parent.Stall)
	local g = GOODS[goods]
	local f, top, vendorCF = Stall.Build(parent, cf, {
		Name = name,
		Width = 16,
		Depth = 10,
		Awning = awning,
		SignColor = rgb(36, 96, 56),
		Seed = #name * 31 + #goods,
		Goods = g and function(m, topCF)
			g(m, topCF)
		end or nil,
	})
	table.insert(Village.VendorSpots, vendorCF)
	return f, top
end

-- faragott fa útjelző tábla (kapu helyett): két rönkoszlop, havas tető, felirat mindkét oldalon
local function woodSign(parent, cf: CFrame, front: string, back: string?)
	local Stall = require(script.Parent.Stall)
	local P = Stall.Part
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(9, 1, 1), cf * CFrame.new(s * 5.2, 4.5, 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD2, true, Enum.Material.Wood, Enum.PartType.Cylinder)
		P(parent, Vector3.new(1.8, 0.9, 1.8), cf * CFrame.new(s * 5.2, 0.45, 0), rgb(150, 150, 158), true, Enum.Material.Cobblestone)
	end
	local board = P(parent, Vector3.new(11, 3.2, 0.5), cf * CFrame.new(0, 6.4, 0), WOOD, false, Enum.Material.WoodPlanks)
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(11.6, 0.35, 0.7), cf * CFrame.new(0, 6.4 + s * 1.65, 0), WOOD2, false, Enum.Material.Wood)
	end
	local roof = P(parent, Vector3.new(12.4, 0.5, 2.2), cf * CFrame.new(0, 8.6, 0), WOOD2, false, Enum.Material.WoodPlanks)
	local snow = P(parent, Vector3.new(12.6, 0.5, 2.4), roof.CFrame * CFrame.new(0, 0.45, 0), SNOW, false, Enum.Material.Snow)
	snow.MaterialVariant = "STX_WhiteSnow"
	Stall.Lantern(parent, cf * CFrame.new(0, 9.7, 0), false)
	local t1 = Stall.SignText(board, front, GOLD)
	t1.Parent.Face = Enum.NormalId.Front -- a hub felől (−Z) érkező ezt látja
	if back then
		local t2 = Stall.SignText(board, back, GOLD)
		t2.Parent.Face = Enum.NormalId.Back
	end
	Stall.Wreath(parent, cf * CFrame.new(0, 4.4, -0.5), 0.7)
end
Village.WoodSign = woodSign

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

-- körhinta-állat (ló vagy rénszarvas), pivot = a nyereg alja, eleje -Z felé
local function rideAnimal(parent, cf: CFrame, reindeer: boolean, coat: Color3, saddle: Color3)
	local mane = reindeer and rgb(240, 232, 215) or (coat == WHITE and GOLD or rgb(70, 45, 30))
	local function p(size, off, color, shape, mat)
		return part(parent, size, cf * off, color, false, mat or Enum.Material.SmoothPlastic, shape)
	end
	local CYL = Enum.PartType.Cylinder
	-- törzs: hosszanti henger + kerek mell és far
	p(Vector3.new(3.4, 1.8, 1.8), CFrame.new(0, -0.6, 0) * CFrame.Angles(0, math.rad(90), 0), coat, CYL)
	p(Vector3.new(1.9, 1.9, 1.9), CFrame.new(0, -0.55, -1.6), coat, Enum.PartType.Ball)
	p(Vector3.new(1.9, 1.9, 1.9), CFrame.new(0, -0.6, 1.6), coat, Enum.PartType.Ball)
	-- nyak, fej, fül, sörény
	local neck = p(Vector3.new(0.95, 2.3, 1.1), CFrame.new(0, 0.6, -2.2) * CFrame.Angles(math.rad(-28), 0, 0), coat)
	local head = part(parent, Vector3.new(0.95, 0.95, 1.9), neck.CFrame * CFrame.new(0, 1.15, -0.55) * CFrame.Angles(math.rad(-30), 0, 0), coat, false)
	part(parent, Vector3.new(0.8, 0.7, 0.5), head.CFrame * CFrame.new(0, -0.15, -1.05), reindeer and rgb(80, 50, 35) or rgb(60, 50, 45), false)
	for _, s in ipairs({ -1, 1 }) do
		part(parent, Vector3.new(0.25, 0.6, 0.3), head.CFrame * CFrame.new(s * 0.32, 0.65, 0.55), coat, false)
		part(parent, Vector3.new(0.12, 0.2, 0.2), head.CFrame * CFrame.new(s * 0.49, 0.15, -0.2), rgb(20, 20, 25), false)
	end
	part(parent, Vector3.new(0.35, 2.4, 0.5), neck.CFrame * CFrame.new(0, 0.1, 0.6), mane, false)
	if reindeer then
		-- agancs + piros orr
		for _, s in ipairs({ -1, 1 }) do
			local a1 = part(parent, Vector3.new(0.22, 1.6, 0.22), head.CFrame * CFrame.new(s * 0.35, 1.1, 0.5) * CFrame.Angles(math.rad(-15), 0, math.rad(-s * 25)), rgb(150, 110, 70), false)
			part(parent, Vector3.new(0.2, 0.9, 0.2), a1.CFrame * CFrame.new(0, 0.3, -0.2) * CFrame.Angles(math.rad(-55), 0, 0), rgb(150, 110, 70), false)
			part(parent, Vector3.new(0.2, 0.8, 0.2), a1.CFrame * CFrame.new(s * 0.25, 0.7, 0) * CFrame.Angles(0, 0, math.rad(-s * 40)), rgb(150, 110, 70), false)
		end
		part(parent, Vector3.new(0.5, 0.5, 0.5), head.CFrame * CFrame.new(0, -0.1, -1.3), RED, false, Enum.Material.Neon, Enum.PartType.Ball)
	end
	-- lábak: vágtató póz (első pár előre hajlik, hátsó hátra)
	for _, l in ipairs({ { -0.5, -1.6, -35 }, { 0.5, -1.4, -20 }, { -0.5, 1.6, 30 }, { 0.5, 1.5, 15 } }) do
		local leg = p(Vector3.new(0.45, 2.3, 0.45), CFrame.new(l[1], -1.6, l[2]) * CFrame.Angles(math.rad(l[3]), 0, 0) * CFrame.new(0, -0.6, 0), coat)
		part(parent, Vector3.new(0.55, 0.45, 0.6), leg.CFrame * CFrame.new(0, -1.25, 0), GOLD, false, Enum.Material.Metal)
	end
	-- farok
	p(Vector3.new(0.4, 2, 0.45), CFrame.new(0, -0.6, 2.6) * CFrame.Angles(math.rad(40), 0, 0), mane)
	-- nyereg, takaró, kantár
	p(Vector3.new(2.0, 0.35, 1.5), CFrame.new(0, 0.32, 0.1), saddle, nil, Enum.Material.Fabric)
	p(Vector3.new(2.05, 1.2, 1.7), CFrame.new(0, -0.3, 0.1), saddle, nil, Enum.Material.Fabric)
	p(Vector3.new(2.1, 0.18, 1.75), CFrame.new(0, -0.95, 0.1), GOLD, nil, Enum.Material.Metal)
	part(parent, Vector3.new(1.0, 0.18, 0.18), head.CFrame * CFrame.new(0, -0.1, -0.6), GOLD, false, Enum.Material.Metal)
end

local function carousel(parent, car: Vector3)
	local CYL = Enum.PartType.Cylinder
	local up = CFrame.Angles(0, 0, math.rad(90))
	local CREAM = rgb(250, 236, 205)
	-- talapzat: lépcső + fapadló + aranyszegély (álló rész, ütközik)
	part(parent, Vector3.new(0.6, 35, 35), CFrame.new(car + Vector3.new(0, 0.3, 0)) * up, rgb(150, 150, 158), true, Enum.Material.Cobblestone, CYL)
	part(parent, Vector3.new(1.2, 31, 31), CFrame.new(car + Vector3.new(0, 0.9, 0)) * up, rgb(170, 112, 70), true, Enum.Material.WoodPlanks, CYL).Name = "CarouselDeck"
	part(parent, Vector3.new(1.0, 31.6, 31.6), CFrame.new(car + Vector3.new(0, 0.8, 0)) * up, GOLD, false, Enum.Material.Metal, CYL)

	local spin = Instance.new("Model")
	spin.Name = "Spin"
	local pole = part(spin, Vector3.new(1.2, 26, 1.2), CFrame.new(car + Vector3.new(0, 13, 0)), GOLD, false, Enum.Material.Metal)
	spin.PrimaryPart = pole
	-- középső oszlop: piros-fehér sávok, tükrös panelek
	for i = 0, 6 do
		part(spin, Vector3.new(2.2, 4.4, 4.4), CFrame.new(car + Vector3.new(0, 2.6 + i * 2.2, 0)) * up, (i % 2 == 0) and RED or CREAM, false, Enum.Material.SmoothPlastic, CYL)
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local cf = CFrame.lookAt(car + d * 2.25 + Vector3.new(0, 9, 0), car + Vector3.new(0, 9, 0))
		local m = part(spin, Vector3.new(1.4, 4, 0.2), cf, rgb(220, 235, 255), false, Enum.Material.Glass)
		m.Reflectance = 0.45
		part(spin, Vector3.new(1.7, 4.3, 0.15), cf * CFrame.new(0, 0, 0.08), GOLD, false, Enum.Material.Metal)
	end
	-- mennyezet + sátortető ékekből (piros/fehér cikkek) + aranyszalag a peremen
	local Y0, R, H, N = 17.5, 17, 7, 16
	part(spin, Vector3.new(0.6, R * 2, R * 2), CFrame.new(car + Vector3.new(0, Y0 - 0.3, 0)) * up, CREAM, false, Enum.Material.SmoothPlastic, CYL)
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local w = 2 * R * math.sin(math.pi / N) + 0.25
		local pos = car + d * (R / 2) + Vector3.new(0, Y0 + H / 2, 0)
		local wedge = Instance.new("WedgePart")
		wedge.Anchored = true
		wedge.CanCollide = false
		wedge.CanQuery = false
		wedge.CanTouch = false
		wedge.CastShadow = false
		wedge.Material = Enum.Material.Fabric
		wedge.Color = (i % 2 == 0) and RED or WHITE
		wedge.Size = Vector3.new(w, H, R)
		wedge.CFrame = CFrame.lookAt(pos, pos + d)
		wedge.Parent = spin
		-- csüngő fodor a perem alatt
		part(spin, Vector3.new(1.5, 1.5, 1.5), CFrame.new(car + d * (R - 0.2) + Vector3.new(0, Y0 - 1.0, 0)), (i % 2 == 0) and RED or WHITE, false, Enum.Material.Fabric, Enum.PartType.Ball)
	end
	part(spin, Vector3.new(1.4, R * 2 + 0.6, R * 2 + 0.6), CFrame.new(car + Vector3.new(0, Y0 + 0.2, 0)) * up, GOLD, false, Enum.Material.Metal, CYL)
	for i = 0, 31 do
		local a = i / 32 * math.pi * 2
		part(spin, Vector3.new(0.6, 0.6, 0.6), CFrame.new(car + Vector3.new(math.cos(a) * (R + 0.45), Y0 + 0.2, math.sin(a) * (R + 0.45))), (i % 2 == 0) and GOLD or WHITE, false, Enum.Material.Neon, Enum.PartType.Ball).Name = "Bulb"
	end
	-- csúcsdísz: aranygömb + csillag
	part(spin, Vector3.new(2, 2, 2), CFrame.new(car + Vector3.new(0, Y0 + H + 0.6, 0)), GOLD, false, Enum.Material.Metal, Enum.PartType.Ball)
	local star = part(spin, Vector3.new(1.8, 1.8, 0.6), CFrame.new(car + Vector3.new(0, Y0 + H + 2.6, 0)) * CFrame.Angles(0, 0, math.rad(45)), GOLD, false, Enum.Material.Neon)
	warmLight(star, 26, 1.4)
	-- állatok rudakon: ló és rénszarvas felváltva, eltérő magasságban
	local coats = { WHITE, rgb(150, 100, 60), rgb(235, 200, 140), rgb(130, 85, 50) }
	local saddles = { RED, rgb(40, 110, 200), GREEN, rgb(150, 60, 170) }
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local p = car + d * 11.5
		part(spin, Vector3.new(0.35, Y0 - 1.5, 0.35), CFrame.new(p + Vector3.new(0, 1.5 + (Y0 - 1.5) / 2, 0)), GOLD, false, Enum.Material.Metal)
		local reindeer = i % 2 == 1
		local y = 7.4 + ((i % 4 < 2) and 1 or 0)
		local tangent = Vector3.new(-d.Z, 0, d.X)
		local acf = CFrame.lookAt(p + Vector3.new(0, y, 0), p + Vector3.new(0, y, 0) - tangent)
		-- külön modellben épül, 1.5x-re nagyítjuk, aztán a részek a forgó modellbe kerülnek
		local tmp = Instance.new("Model")
		rideAnimal(tmp, acf, reindeer, reindeer and rgb(140, 92, 55) or coats[i % 4 + 1], saddles[i % 4 + 1])
		tmp.WorldPivot = acf
		tmp:ScaleTo(1.5)
		for _, c in ipairs(tmp:GetChildren()) do
			c.Parent = spin
		end
		tmp:Destroy()
	end
	-- két lóhoz egy-egy szán-pad a belső körön
	for _, a in ipairs({ math.pi / 8, math.pi * 9 / 8 }) do
		local d = Vector3.new(math.cos(a), 0, math.sin(a))
		local cf = CFrame.lookAt(car + d * 6.5 + Vector3.new(0, 1.5, 0), car + d * 6.5 + Vector3.new(0, 1.5, 0) + Vector3.new(-d.Z, 0, d.X))
		part(spin, Vector3.new(3.2, 1.4, 4.5), cf * CFrame.new(0, 0.7, 0), RED, false)
		part(spin, Vector3.new(3.2, 2.6, 0.6), cf * CFrame.new(0, 2, 2), RED, false)
		part(spin, Vector3.new(3.4, 0.3, 4.8), cf * CFrame.new(0, 1.5, 0), GOLD, false, Enum.Material.Metal)
		part(spin, Vector3.new(0.3, 0.3, 5.6), cf * CFrame.new(-1.6, 0.1, -0.3), GOLD, false, Enum.Material.Metal)
		part(spin, Vector3.new(0.3, 0.3, 5.6), cf * CFrame.new(1.6, 0.1, -0.3), GOLD, false, Enum.Material.Metal)
	end
	spin:SetAttribute("SpinDps", 24) -- a parent előtt, hogy a kliens scan-je már lássa
	spin.Parent = parent
	local glow = part(parent, Vector3.new(1, 1, 1), CFrame.new(car + Vector3.new(0, 14, 0)), WHITE, false)
	glow.Transparency = 1
	warmLight(glow, 32, 1.6)
	-- tábla + kerítés-lánc oszlopok a lépcső körül (bejárat a főutca felől, -X)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		if math.cos(a) > -0.8 then
			local pp = car + Vector3.new(math.cos(a) * 19.5, 0, math.sin(a) * 19.5)
			part(parent, Vector3.new(0.6, 3, 0.6), CFrame.new(pp + Vector3.new(0, 1.5, 0)), GOLD, true, Enum.Material.Metal)
			part(parent, Vector3.new(0.9, 0.9, 0.9), CFrame.new(pp + Vector3.new(0, 3.2, 0)), RED, false, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		end
	end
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

	-- kapuk helyett: egy-egy fa tábla az út szélén (a hub felől érkezve, és a vásár végén)
	woodSign(f, CFrame.new(-STREET - 10, 0.3, Z1 + 6) * CFrame.Angles(0, math.rad(-20), 0), "Jinglewild Market", "Back to the Hub")
	woodSign(f, CFrame.new(STREET + 10, 0.3, Z2 - 6) * CFrame.Angles(0, math.rad(20), 0), "Tinsel Meadow  >", "Jinglewild Market")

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

	-- jobb oldal elöl: körhinta – a kliens forgatja (SpinDps) a pole (PrimaryPart) tengelye körül
	local car = Vector3.new(170, 0.3, 270)
	carousel(f, car)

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
