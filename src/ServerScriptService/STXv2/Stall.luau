--!nonstrict
-- Steal The XMas v2 – közös, igényes fabódé (hub boltok + Jinglewild vásár).
-- Gerendaváz, deszkafalak, nyeregtető havas cseréppel és jégcsapokkal, csíkos ponyva fodrokkal,
-- fényfüzér, faragott cégtábla, polcok áruval, koszorú, lámpások, ládák/hordó a bódé mellett.
-- Pivot: a talaj közepe, a bódé eleje -Z felé néz.
local Stall = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local WALL, WALL2, BEAM, DECK = rgb(158, 104, 66), rgb(140, 90, 56), rgb(86, 56, 36), rgb(98, 66, 44)
local TOPW, SHINGLE, SNOW, ICE = rgb(204, 160, 112), rgb(150, 50, 46), rgb(246, 250, 255), rgb(200, 235, 255)
local GOLD, WHITE = rgb(255, 200, 80), rgb(250, 250, 252)
local BULBS = { rgb(255, 80, 80), rgb(255, 210, 90), rgb(90, 220, 120), rgb(90, 160, 255), rgb(255, 255, 255) }

local function part(parent, size: Vector3, cf: CFrame, color: Color3, collide: boolean?, mat: Enum.Material?, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanQuery = collide == true
	p.CanTouch = false
	p.CastShadow = collide == true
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
Stall.Part = part

local function wedge(parent, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?)
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.CanCollide = true
	w.CanTouch = false
	w.Material = mat or Enum.Material.WoodPlanks
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Parent = parent
	return w
end

local function snowy(p: BasePart)
	p.Material = Enum.Material.Snow
	p.MaterialVariant = "STX_WhiteSnow"
	return p
end

local function signText(p: BasePart, text: string, color: Color3?, font: Enum.Font?)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 32
	g.LightInfluence = 0.2
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.Name = "Text"
	l.Size = UDim2.new(1, -16, 1, -10)
	l.Position = UDim2.fromOffset(8, 5)
	l.BackgroundTransparency = 1
	l.FontFace = font and Font.fromEnum(font) or Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	l.TextScaled = true
	l.TextColor3 = color or GOLD
	l.TextStrokeColor3 = rgb(40, 24, 12)
	l.TextStrokeTransparency = 0.2
	l.Text = text
	l.Parent = g
	return l
end
Stall.SignText = signText

-- kis koszorú (zöld gömbökből, piros masnival)
function Stall.Wreath(parent, cf: CFrame, r: number)
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		part(parent, Vector3.new(r * 0.55, r * 0.55, r * 0.55), cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, 0), (i % 4 == 0) and rgb(30, 110, 50) or rgb(36, 130, 60), false, Enum.Material.Grass, Enum.PartType.Ball)
	end
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.4
		part(parent, Vector3.new(r * 0.22, r * 0.22, r * 0.22), cf * CFrame.new(math.cos(a) * r, math.sin(a) * r, -r * 0.2), rgb(220, 40, 50), false, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	end
	for _, s in ipairs({ -1, 1 }) do
		part(parent, Vector3.new(r * 0.5, r * 0.32, r * 0.2), cf * CFrame.new(s * r * 0.25, -r, -r * 0.25) * CFrame.Angles(0, 0, math.rad(s * 25)), rgb(220, 40, 50), false, Enum.Material.Fabric)
	end
end

-- lámpás (fekete keret, meleg fény), opcionálisan valódi fénnyel
function Stall.Lantern(parent, cf: CFrame, withLight: boolean?)
	part(parent, Vector3.new(0.9, 0.15, 0.9), cf * CFrame.new(0, 0.7, 0), rgb(30, 30, 34), false, Enum.Material.Metal)
	part(parent, Vector3.new(0.9, 0.15, 0.9), cf * CFrame.new(0, -0.7, 0), rgb(30, 30, 34), false, Enum.Material.Metal)
	local glow = part(parent, Vector3.new(0.7, 1.2, 0.7), cf, rgb(255, 200, 120), false, Enum.Material.Neon)
	glow.Transparency = 0.15
	part(parent, Vector3.new(0.3, 0.4, 0.3), cf * CFrame.new(0, 1, 0), rgb(30, 30, 34), false, Enum.Material.Metal)
	if withLight then
		local l = Instance.new("PointLight")
		l.Color = rgb(255, 190, 120)
		l.Range = 16
		l.Brightness = 1.3
		l.Shadows = false
		l.Parent = glow
	end
	return glow
end

-- fényfüzér két pont között (enyhe belógással)
function Stall.Lights(parent, a: Vector3, b: Vector3, sag: number, step: number, size: number?)
	local n = math.max(2, math.floor((b - a).Magnitude / step))
	for i = 0, n do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0)
		local s = size or 0.55
		part(parent, Vector3.new(s, s, s), CFrame.new(p), BULBS[i % #BULBS + 1], false, Enum.Material.Neon, Enum.PartType.Ball).Name = "Bulb"
	end
end

-- áru a polcokon: üvegek, dobozok, gömbök (determinisztikus "véletlen")
local function shelfGoods(parent, cf: CFrame, width: number, seed: number)
	local rnd = Random.new(seed)
	local x = -width / 2 + 0.7
	while x < width / 2 - 0.6 do
		local kind = rnd:NextInteger(1, 3)
		local col = BULBS[rnd:NextInteger(1, #BULBS)]
		if kind == 1 then
			local h = rnd:NextNumber(0.8, 1.3)
			part(parent, Vector3.new(h, 0.6, 0.6), cf * CFrame.new(x, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), col, false, Enum.Material.Glass, Enum.PartType.Cylinder).Transparency = 0.2
			part(parent, Vector3.new(0.2, 0.62, 0.62), cf * CFrame.new(x, h + 0.08, 0) * CFrame.Angles(0, 0, math.rad(90)), BEAM, false, Enum.Material.Wood, Enum.PartType.Cylinder)
			x += 0.9
		elseif kind == 2 then
			local s = rnd:NextNumber(0.7, 1.1)
			part(parent, Vector3.new(s, s, s * 0.8), cf * CFrame.new(x, s / 2, 0), col, false)
			part(parent, Vector3.new(s + 0.04, s + 0.04, 0.18), cf * CFrame.new(x, s / 2, 0), WHITE, false)
			x += s + 0.35
		else
			local s = rnd:NextNumber(0.6, 0.9)
			local b = part(parent, Vector3.new(s, s, s), cf * CFrame.new(x, s / 2, 0), col, false, Enum.Material.Glass, Enum.PartType.Ball)
			b.Reflectance = 0.15
			x += s + 0.3
		end
	end
end

-- opts: Name, Width (16), Depth (10), Awning {c1, c2}, SignColor, Goods(fn(model, counterTopCF)), Seed, Light (true)
-- visszaad: model, counter (pult-tető rész, Name="Counter"), vendorCF (HRP-magasságban, előre néz)
function Stall.Build(parent: Instance, cf: CFrame, opts)
	opts = opts or {}
	local W, D = opts.Width or 16, opts.Depth or 10
	local H = 9.5
	local aw = opts.Awning or { rgb(205, 40, 52), WHITE }
	local m = Instance.new("Model")
	m.Name = opts.ModelName or ("Stall_" .. tostring(opts.Name or "Stall"):gsub("[^%w]", ""))
	local seed = opts.Seed or #tostring(opts.Name or "") * 97

	-- padló (két szint: kő alap + deszka)
	part(m, Vector3.new(W + 1.6, 0.5, D + 1.6), cf * CFrame.new(0, 0.25, 0), rgb(150, 150, 158), true, Enum.Material.Cobblestone)
	local deck = part(m, Vector3.new(W + 0.6, 0.5, D + 0.6), cf * CFrame.new(0, 0.75, 0), DECK, true, Enum.Material.WoodPlanks)
	deck.Name = "Deck"
	local y0 = 1
	-- falak
	part(m, Vector3.new(W, H, 0.8), cf * CFrame.new(0, y0 + H / 2, D / 2 - 0.4), WALL, true, Enum.Material.WoodPlanks)
	for _, s in ipairs({ -1, 1 }) do
		part(m, Vector3.new(0.8, H, D), cf * CFrame.new(s * (W / 2 - 0.4), y0 + H / 2, 0), WALL2, true, Enum.Material.WoodPlanks)
	end
	-- gerendaváz: sarokoszlopok, felső koszorúgerenda, középső oszlopok a hátfalon
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			part(m, Vector3.new(H + 0.4, 1.1, 1.1), cf * CFrame.new(sx * (W / 2), y0 + H / 2, sz * (D / 2)) * CFrame.Angles(0, 0, math.rad(90)), BEAM, true, Enum.Material.Wood, Enum.PartType.Cylinder)
		end
	end
	part(m, Vector3.new(W + 1.2, 0.9, 0.9), cf * CFrame.new(0, y0 + H, -D / 2), BEAM, true, Enum.Material.Wood)
	part(m, Vector3.new(W + 1.2, 0.9, 0.9), cf * CFrame.new(0, y0 + H, D / 2), BEAM, true, Enum.Material.Wood)
	for _, x in ipairs({ -W / 4, W / 4 }) do
		part(m, Vector3.new(0.7, H, 0.3), cf * CFrame.new(x, y0 + H / 2, D / 2 - 0.9), BEAM, false, Enum.Material.Wood)
	end

	-- pult: festett csíkos előlap + vastag tölgy lap
	local cz = -D / 2 + 1.1
	part(m, Vector3.new(W - 1.6, 3.4, 1.2), cf * CFrame.new(0, y0 + 1.7, cz), WALL2, true, Enum.Material.WoodPlanks)
	local n = math.floor((W - 1.6) / 1.6)
	for i = 0, n - 1 do
		local x = -(W - 1.6) / 2 + 0.8 + i * ((W - 1.6) / n)
		part(m, Vector3.new((W - 1.6) / n - 0.15, 2.6, 0.2), cf * CFrame.new(x, y0 + 1.7, cz - 0.68), (i % 2 == 0) and aw[1] or aw[2], false, Enum.Material.WoodPlanks)
	end
	local counter = part(m, Vector3.new(W - 1, 0.5, 2.4), cf * CFrame.new(0, y0 + 3.65, cz - 0.1), TOPW, true, Enum.Material.Wood)
	counter.Name = "Counter"
	-- polcok a hátfalon áruval
	for k, y in ipairs({ 4.2, 6.6 }) do
		local sh = part(m, Vector3.new(W - 2.4, 0.3, 1.3), cf * CFrame.new(0, y0 + y, D / 2 - 1.45), BEAM, false, Enum.Material.Wood)
		shelfGoods(m, sh.CFrame * CFrame.new(0, 0.15, 0), W - 3, seed + k)
	end
	Stall.Wreath(m, cf * CFrame.new(0, y0 + 8.4, D / 2 - 0.9) * CFrame.Angles(0, math.pi, 0), 0.9)

	-- nyeregtető (gerinc az X tengely mentén), cserép + vastag hó + jégcsapok
	local A = math.rad(26)
	local L = D / 2 + 1.8 -- vízszintes kinyúlás a gerinctől
	local slope = L / math.cos(A)
	local yTop = y0 + H + 0.4
	for _, s in ipairs({ -1, 1 }) do
		local c = cf * CFrame.new(0, yTop + (L / 2) * math.tan(A), s * L / 2) * CFrame.Angles(s * A, 0, 0)
		part(m, Vector3.new(W + 3, 0.5, slope), c, SHINGLE, true, Enum.Material.WoodPlanks)
		snowy(part(m, Vector3.new(W + 3.3, 0.6, slope - 0.4), c * CFrame.new(0, 0.5, 0.15 * s), SNOW, false))
		-- hó-perem az eresznél
		snowy(part(m, Vector3.new(W + 3.3, 0.9, 0.9), c * CFrame.new(0, 0.45, s * slope / 2) * CFrame.Angles(0, 0, 0), SNOW, false, nil, Enum.PartType.Cylinder)).CFrame = c * CFrame.new(0, 0.45, s * slope / 2)
		-- jégcsapok
		local rnd = Random.new(seed + 7 * s)
		for x = -W / 2 - 1, W / 2 + 1, 1.4 do
			local h = rnd:NextNumber(0.5, 1.6)
			local ic = part(m, Vector3.new(0.3, h, 0.3), c * CFrame.new(x, -h / 2 - 0.2, s * (slope / 2 - 0.1)), ICE, false, Enum.Material.Ice)
			ic.Transparency = 0.25
		end
	end
	-- gerincgerenda
	part(m, Vector3.new(W + 3.2, 0.8, 0.8), cf * CFrame.new(0, yTop + L * math.tan(A) + 0.1, 0), BEAM, false, Enum.Material.Wood)
	-- oromfalak (két ék mindkét végén)
	local gh = (D / 2 + 0.4) * math.tan(A)
	for _, sx in ipairs({ -1, 1 }) do
		local x = sx * (W / 2 - 0.4)
		wedge(m, Vector3.new(0.8, gh, D / 2 + 0.4), cf * CFrame.new(x, yTop + gh / 2 - 0.2, -(D / 2 + 0.4) / 2), WALL, Enum.Material.WoodPlanks)
		wedge(m, Vector3.new(0.8, gh, D / 2 + 0.4), cf * CFrame.new(x, yTop + gh / 2 - 0.2, (D / 2 + 0.4) / 2) * CFrame.Angles(0, math.pi, 0), WALL, Enum.Material.WoodPlanks)
	end

	-- csíkos ponyva az eresz alatt, fodros alsó széllel
	local strips = math.floor(W / 2)
	local sw = W / strips
	for i = 0, strips - 1 do
		local x = -W / 2 + sw / 2 + i * sw
		local col = (i % 2 == 0) and aw[1] or aw[2]
		local p = part(m, Vector3.new(sw, 0.2, 3), cf * CFrame.new(x, y0 + H - 0.9, -D / 2 - 1.35) * CFrame.Angles(math.rad(22), 0, 0), col, false, Enum.Material.Fabric)
		-- fodor: lapos félkör a ponyva szélén (a bódé tengelyére merőleges hengerlap)
		local edge = (p.CFrame * CFrame.new(0, 0, -1.5)).Position
		part(m, Vector3.new(0.2, sw * 0.95, sw * 0.95), CFrame.new(edge) * (cf - cf.Position) * CFrame.Angles(0, math.rad(90), 0), col, false, Enum.Material.Fabric, Enum.PartType.Cylinder)
	end
	-- fényfüzér az eresz alatt
	local fl = (cf * CFrame.new(-W / 2 - 1, y0 + H - 2.5, -D / 2 - 2.7)).Position
	local fr = (cf * CFrame.new(W / 2 + 1, y0 + H - 2.5, -D / 2 - 2.7)).Position
	Stall.Lights(m, fl, fr, 0.8, 1.5)

	-- cégtábla a homlokzaton (faragott keret + felirat)
	local signW = math.min(W * 0.78, 14)
	local sy = yTop + 2.2
	local board = part(m, Vector3.new(signW, 2.8, 0.4), cf * CFrame.new(0, sy, -D / 2 - 1.1), opts.SignColor or rgb(36, 96, 56), false, Enum.Material.WoodPlanks)
	board.Name = "SignBoard"
	for _, s in ipairs({ -1, 1 }) do
		part(m, Vector3.new(signW + 0.6, 0.35, 0.55), cf * CFrame.new(0, sy + s * 1.45, -D / 2 - 1.1), GOLD, false, Enum.Material.Wood)
		part(m, Vector3.new(0.35, 3.2, 0.55), cf * CFrame.new(s * (signW / 2 + 0.15), sy, -D / 2 - 1.1), GOLD, false, Enum.Material.Wood)
		-- tartó
		part(m, Vector3.new(0.3, 1.6, 0.3), cf * CFrame.new(s * signW * 0.35, sy - 2, -D / 2 - 1.0), BEAM, false, Enum.Material.Wood)
	end
	signText(board, opts.Name or "", opts.SignTextColor or GOLD) -- Front lap = −Z = a bódé eleje
	snowy(part(m, Vector3.new(signW + 0.6, 0.35, 0.7), cf * CFrame.new(0, sy + 1.75, -D / 2 - 1.1), SNOW, false))

	-- lámpások az elülső oszlopokon (egy valódi fényforrás bódéként)
	for k, sx in ipairs({ -1, 1 }) do
		Stall.Lantern(m, cf * CFrame.new(sx * (W / 2 + 0.9), y0 + 6.5, -D / 2 - 0.2), k == 1 and opts.Light ~= false)
		part(m, Vector3.new(1.1, 0.25, 0.25), cf * CFrame.new(sx * (W / 2 + 0.45), y0 + 7.4, -D / 2 - 0.2), rgb(30, 30, 34), false, Enum.Material.Metal)
	end
	local inner = part(m, Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(0, y0 + H - 1, 0), rgb(255, 210, 150), false, Enum.Material.Neon)
	local il = Instance.new("PointLight")
	il.Color = rgb(255, 196, 130)
	il.Range = 14
	il.Brightness = 1
	il.Parent = inner

	-- ládák, hordó, hókupacok a bódé mellett
	local rnd = Random.new(seed + 31)
	local side = (seed % 2 == 0) and 1 or -1
	local base = cf * CFrame.new(side * (W / 2 + 2.2), 0, -D / 2 + 2)
	part(m, Vector3.new(2.2, 2.2, 2.2), base * CFrame.new(0, 1.1, 0) * CFrame.Angles(0, math.rad(rnd:NextNumber(-20, 20)), 0), rgb(150, 105, 62), true, Enum.Material.WoodPlanks)
	part(m, Vector3.new(1.6, 1.6, 1.6), base * CFrame.new(0.2, 3, 0.1) * CFrame.Angles(0, math.rad(rnd:NextNumber(-30, 30)), 0), rgb(170, 120, 72), true, Enum.Material.WoodPlanks)
	snowy(part(m, Vector3.new(1.7, 0.3, 1.7), base * CFrame.new(0.2, 3.9, 0.1), SNOW, false))
	local barrel = part(m, Vector3.new(2.8, 2, 2), cf * CFrame.new(-side * (W / 2 + 1.8), 1.4, D / 2 - 2) * CFrame.Angles(0, 0, math.rad(90)), rgb(120, 76, 44), true, Enum.Material.Wood, Enum.PartType.Cylinder)
	for _, dy in ipairs({ -0.9, 0.9 }) do
		part(m, Vector3.new(0.25, 2.1, 2.1), barrel.CFrame * CFrame.new(dy, 0, 0), rgb(60, 60, 66), false, Enum.Material.Metal, Enum.PartType.Cylinder)
	end
	for _, sx in ipairs({ -1, 1 }) do
		snowy(part(m, Vector3.new(4, 1.4, 3), cf * CFrame.new(sx * (W / 2 + 0.8), 0.3, D / 2 + 0.6), SNOW, false, nil, Enum.PartType.Ball))
	end

	if opts.Goods then
		opts.Goods(m, counter.CFrame * CFrame.new(0, 0.25, 0))
	end
	m.PrimaryPart = deck
	m.Parent = parent
	-- árus: a pult mögött, előre néz (HRP-magasság a padló fölött)
	local vendorCF = cf * CFrame.new(0, y0 + 2.9, cz + 2.2)
	return m, counter, vendorCF
end

return Stall
