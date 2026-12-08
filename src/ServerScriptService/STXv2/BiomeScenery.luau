--!nonstrict
-- V4 biomok (B6–B15) látványa: biomonként egy nagy, jellegzetes landmark (a b.Landmark név szerint),
-- név-tábla, palettaszínű fények és témába illő kisebb díszek a futósáv két oldalán.
--   * A landmark helyét a fészkektől legtávolabbi oldalsó pontra tesszük (|X| ≈ 196), sosem a futósávra.
--   * A lábnyomát láthatatlan "KeepClear" jelölők fedik: a HubDecor és a Scenery ezeket kikerüli.
--   * Nincs nagy, lapos, Y≈0 tetejű padló-alkatrész (a hegy-sütő azt járható padlónak venné).
local Core = require(script.Parent.Core)
local Config = Core.Config

local BiomeScenery = {}

local function c3(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- közös alkatrész-építő egy modellen belül, a B (landmark-alap) koordinátarendszerében
local function maker(model: Model, B: CFrame)
	local n = 0
	local function P(size: Vector3, off: CFrame, color: Color3, mat: Enum.Material?, shape: Enum.PartType?, collide: boolean?)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = B * off
		p.Color = color
		p.Material = mat or Enum.Material.SmoothPlastic
		if shape then
			p.Shape = shape
		end
		p.CanCollide = collide == true
		p.CanQuery = collide == true
		p.CanTouch = false
		p.CastShadow = size.Magnitude > 12
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Parent = model
		n += 1
		return p
	end
	local function W(size: Vector3, off: CFrame, color: Color3, mat: Enum.Material?)
		local w = Instance.new("WedgePart")
		w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch = true, true, true, false
		w.Size, w.CFrame, w.Color, w.Material = size, B * off, color, mat or Enum.Material.SmoothPlastic
		w.Parent = model
		n += 1
		return w
	end
	local function Lt(p: BasePart, color: Color3, range: number, bright: number)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
		l.Parent = p
		return l
	end
	return P, W, Lt, function()
		return n
	end
end

local CF, ANG, RAD = CFrame.new, CFrame.Angles, math.rad
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local M = Enum.Material

-- Landmarkok (a modell eleje -Z: a futósáv felé néz) ------------------------------------------------------------
local LANDMARK = {}

-- B6: fűrésztelep holdsarlóval
LANDMARK["Crescent Sawmill"] = function(P, W, Lt, pal)
	local wood, dark, accent = Color3.fromRGB(150, 100, 60), Color3.fromRGB(96, 62, 38), c3(pal[3])
	P(Vector3.new(44, 1.4, 30), CF(0, 0.7, 0), dark, M.WoodPlanks, nil, true)
	P(Vector3.new(30, 16, 20), CF(0, 9.4, 6), wood, M.WoodPlanks, nil, true) -- csarnok
	W(Vector3.new(20, 8, 16), CF(-8, 21.4, 6) * ANG(0, RAD(90), 0), c3(pal[1]), M.Slate)
	W(Vector3.new(20, 8, 16), CF(8, 21.4, 6) * ANG(0, RAD(-90), 0), c3(pal[1]), M.Slate)
	P(Vector3.new(1.4, 26, 26), CF(0, 14, -6) * ANG(0, RAD(90), 0), Color3.fromRGB(200, 205, 215), M.Metal, CYL) -- körfűrész
	P(Vector3.new(2, 6, 6), CF(0, 14, -6) * ANG(0, RAD(90), 0), dark, M.Metal, CYL)
	for i = 0, 11 do -- fűrészfogak
		local a = i / 12 * math.pi * 2
		P(Vector3.new(1.2, 2, 2), CF(math.cos(a) * 13.5, 14 + math.sin(a) * 13.5, -6) * ANG(0, 0, a + RAD(45)), Color3.fromRGB(230, 232, 240), M.Metal)
	end
	for row = 0, 2 do -- rönkrakás
		for k = 0, 3 - row do
			P(Vector3.new(16, 3, 3), CF(-14 + k * 3.2 + row * 1.6, 2.9 + row * 2.8, -12) * ANG(0, RAD(90), 0) * ANG(0, 0, RAD(90)), wood, M.Wood, CYL, true)
		end
	end
	-- holdsarló a csarnok fölött
	for i = 0, 8 do
		local a = RAD(-70 + i * 17.5)
		local m = P(Vector3.new(2.4, 2.4, 2.4), CF(math.sin(a) * 9, 40 + math.cos(a) * 9, 6), Color3.fromRGB(255, 244, 200), M.Neon, BALL)
		if i == 4 then
			Lt(m, accent, 40, 2)
		end
	end
	P(Vector3.new(0.8, 14, 0.8), CF(0, 32, 6), dark, M.Wood)
end

-- B7: harangos világítótorony
LANDMARK["Bell Lighthouse"] = function(P, W, Lt, pal)
	local white, red, gold = Color3.fromRGB(240, 244, 250), c3(pal[1]), c3(pal[3])
	P(Vector3.new(4, 26, 26), CF(0, 2, 0) * ANG(0, 0, RAD(90)), Color3.fromRGB(120, 130, 140), M.Rock, CYL, true)
	for i = 0, 5 do
		local r = 9 - i * 0.6
		P(Vector3.new(8, r * 2, r * 2), CF(0, 8 + i * 8, 0) * ANG(0, 0, RAD(90)), i % 2 == 0 and white or red, M.SmoothPlastic, CYL, true)
	end
	P(Vector3.new(1, 14, 14), CF(0, 56.5, 0) * ANG(0, 0, RAD(90)), Color3.fromRGB(60, 66, 80), M.Metal, CYL)
	local lamp = P(Vector3.new(7, 7, 7), CF(0, 61, 0), Color3.fromRGB(255, 240, 180), M.Neon, BALL)
	Lt(lamp, gold, 60, 3)
	for k = 0, 3 do
		local a = k * math.pi / 2
		P(Vector3.new(0.6, 9, 0.6), CF(math.cos(a) * 5, 61.5, math.sin(a) * 5), Color3.fromRGB(60, 66, 80), M.Metal)
	end
	P(Vector3.new(14, 1.2, 14), CF(0, 66.5, 0), red, M.SmoothPlastic)
	W(Vector3.new(14, 6, 7), CF(0, 70.1, -3.5), red)
	W(Vector3.new(14, 6, 7), CF(0, 70.1, 3.5) * ANG(0, math.pi, 0), red)
	-- arany harang a torony oldalán
	P(Vector3.new(6, 6, 6), CF(0, 30, -10), gold, M.Metal, BALL)
	P(Vector3.new(1, 8, 8), CF(0, 27.5, -10) * ANG(0, 0, RAD(90)), gold, M.Metal, CYL)
	P(Vector3.new(1.4, 1.4, 1.4), CF(0, 24.5, -10), Color3.fromRGB(90, 70, 30), M.Metal, BALL)
	-- befagyott csónak a lábánál
	P(Vector3.new(16, 3, 6), CF(-14, 1.5, -10) * ANG(0, RAD(20), RAD(8)), Color3.fromRGB(110, 70, 40), M.WoodPlanks, nil, true)
	P(Vector3.new(0.6, 10, 0.6), CF(-14, 7, -10), Color3.fromRGB(90, 60, 35), M.Wood)
	P(Vector3.new(0.3, 7, 5), CF(-14, 7.5, -12.5), white, M.Fabric)
end

-- B8: felhúzós körhinta
LANDMARK["Windup Carousel"] = function(P, W, Lt, pal)
	local velvet, cream, mint = c3(pal[1]), c3(pal[2]), c3(pal[3])
	P(Vector3.new(2, 36, 36), CF(0, 1, 0) * ANG(0, 0, RAD(90)), cream, M.Marble, CYL, true)
	P(Vector3.new(30, 3, 3), CF(0, 16, 0) * ANG(0, 0, RAD(90)), Color3.fromRGB(230, 190, 90), M.Metal, CYL, true)
	P(Vector3.new(2, 38, 38), CF(0, 31, 0) * ANG(0, 0, RAD(90)), velvet, M.Fabric, CYL)
	for i = 0, 11 do -- csíkos kúp-tető cikkek
		local a = i / 12 * math.pi * 2
		local w = W(Vector3.new(1, 9, 17), CF(math.cos(a) * 8.5, 36.5, math.sin(a) * 8.5) * ANG(0, -a + math.pi / 2, 0), i % 2 == 0 and velvet or cream, M.Fabric)
		w.CanCollide = false
	end
	local top = P(Vector3.new(3.5, 3.5, 3.5), CF(0, 42.5, 0), Color3.fromRGB(255, 215, 90), M.Neon, BALL)
	Lt(top, Color3.fromRGB(255, 210, 120), 46, 2.2)
	for i = 0, 7 do -- lovacskák rúdon
		local a = i / 8 * math.pi * 2
		local x, z = math.cos(a) * 13, math.sin(a) * 13
		P(Vector3.new(0.5, 28, 0.5), CF(x, 16, z), Color3.fromRGB(240, 210, 120), M.Metal)
		local bcf = CF(x, 9 + (i % 2) * 2, z) * ANG(0, -a, 0)
		local body = P(Vector3.new(2, 3, 5), bcf, i % 2 == 0 and cream or mint, M.SmoothPlastic, nil, true)
		P(Vector3.new(1.6, 3, 1.6), bcf * CF(0, 2, -2.4) * ANG(RAD(-25), 0, 0), body.Color, M.SmoothPlastic)
		P(Vector3.new(0.4, 0.3, 3), bcf * CF(0, 1.6, 0), velvet, M.Fabric)
	end
	-- felhúzókulcs a tetőn
	P(Vector3.new(0.8, 6, 0.8), CF(0, 47, 0), Color3.fromRGB(200, 170, 80), M.Metal)
	for _, s in ipairs({ -1, 1 }) do
		P(Vector3.new(1, 6, 6), CF(s * 3.2, 51, 0) * ANG(0, 0, RAD(90)) * ANG(RAD(90), 0, 0), Color3.fromRGB(200, 170, 80), M.Metal, CYL)
	end
end

-- B9: üvegsípos orgona üvegházban
LANDMARK["Glasspipe Organ"] = function(P, W, Lt, pal)
	local green, mint, warm = c3(pal[1]), c3(pal[2]), c3(pal[3])
	P(Vector3.new(36, 2, 18), CF(0, 1, 4), Color3.fromRGB(80, 60, 50), M.WoodPlanks, nil, true)
	P(Vector3.new(30, 8, 8), CF(0, 6, 8), Color3.fromRGB(110, 70, 45), M.Wood, nil, true) -- orgona-szekrény
	P(Vector3.new(24, 1, 4), CF(0, 9.5, 3.5) * ANG(RAD(-20), 0, 0), Color3.fromRGB(245, 245, 240), M.SmoothPlastic) -- billentyűk
	for i = -6, 6 do
		local h = 14 + (6 - math.abs(i)) * 4
		local pipe = P(Vector3.new(h, 2.6, 2.6), CF(i * 2.3, 10 + h / 2, 10) * ANG(0, 0, RAD(90)), mint, M.Glass, CYL)
		pipe.Transparency = 0.25
		P(Vector3.new(0.6, 2.8, 2.8), CF(i * 2.3, 10 + h, 10) * ANG(0, 0, RAD(90)), warm, M.Neon, CYL)
	end
	-- üvegkupola-váz körülötte
	for i = 0, 5 do -- fehér bordák (félkör-ívek a kupolán)
		local yaw = i / 6 * math.pi
		for k = 1, 8 do
			local a = k / 9 * math.pi
			P(Vector3.new(1, 1, 8.5), CF(0, 0, 4) * ANG(0, yaw, 0) * CF(math.cos(a) * 23, math.sin(a) * 23, 0) * ANG(0, 0, a) * ANG(0, RAD(90), 0), Color3.fromRGB(240, 240, 230), M.Metal)
		end
	end
	local glass = P(Vector3.new(46, 46, 46), CF(0, 0, 4), mint, M.Glass, BALL)
	glass.Transparency = 0.82
	for i = 0, 5 do -- dézsás növények
		local x = -15 + i * 6
		P(Vector3.new(2.4, 3, 3), CF(x, 3.5, -6) * ANG(0, 0, RAD(90)), Color3.fromRGB(170, 100, 70), M.Brick, CYL)
		P(Vector3.new(4, 4, 4), CF(x, 6.5, -6), green, M.Grass, BALL)
	end
	Lt(P(Vector3.new(2, 2, 2), CF(0, 30, 10), warm, M.Neon, BALL), warm, 50, 2)
end

-- B10: prizma-fúrótorony kristályokkal
LANDMARK["Prism Drill"] = function(P, W, Lt, pal)
	local coal, violet, cyan = c3(pal[1]), c3(pal[2]), c3(pal[3])
	for _, s in ipairs({ { -8, -8 }, { 8, -8 }, { -8, 8 }, { 8, 8 } }) do -- rácsos torony lábai
		P(Vector3.new(1.6, 50, 1.6), CF(s[1] * 0.55, 25, s[2] * 0.55) * ANG(RAD(s[2] > 0 and 6 or -6), 0, RAD(s[1] > 0 and -6 or 6)), Color3.fromRGB(70, 72, 84), M.DiamondPlate, nil, true)
	end
	for y = 8, 44, 9 do
		P(Vector3.new(14 - y * 0.12, 1, 1), CF(0, y, -6 + y * 0.06), Color3.fromRGB(80, 84, 96), M.Metal)
		P(Vector3.new(14 - y * 0.12, 1, 1), CF(0, y, 6 - y * 0.06), Color3.fromRGB(80, 84, 96), M.Metal)
	end
	P(Vector3.new(6, 4, 6), CF(0, 51, 0), Color3.fromRGB(90, 90, 100), M.Metal)
	local bit = P(Vector3.new(3, 30, 3), CF(0, 20, 0), violet, M.Glass)
	bit.Transparency = 0.2
	-- kristálycsokor a fúró alatt
	local rng = Random.new(1010)
	for i = 1, 14 do
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(4, 16)
		local h = rng:NextNumber(6, 20)
		local col = (i % 3 == 0) and cyan or violet
		local cr = P(Vector3.new(2.6, h, 2.6), CF(math.cos(a) * d, h / 2 - 1, math.sin(a) * d) * ANG(RAD(rng:NextNumber(-25, 25)), a, RAD(rng:NextNumber(-25, 25))), col, M.Neon, nil, h > 12)
		if i % 4 == 0 then
			Lt(cr, col, 26, 1.6)
		end
	end
	P(Vector3.new(30, 3, 22), CF(0, 0.5, 0), coal, M.Slate, nil, true)
	-- csilléssín és csille
	P(Vector3.new(4, 0.5, 26), CF(-16, 2.2, 0), Color3.fromRGB(90, 70, 50), M.WoodPlanks)
	P(Vector3.new(5, 3.5, 6), CF(-16, 4.2, -4), Color3.fromRGB(110, 110, 120), M.Metal, nil, true)
	P(Vector3.new(4, 1.5, 5), CF(-16, 6.5, -4), cyan, M.Neon)
end

-- B11: felhő-szánkikötő
LANDMARK["Cloudsleigh Dock"] = function(P, W, Lt, pal)
	local sky, white, pink = c3(pal[1]), c3(pal[2]), c3(pal[3])
	local rng = Random.new(1111)
	for i = 1, 16 do -- felhőpamacsok egy oszlopon
		local a = rng:NextNumber(0, math.pi * 2)
		local d = rng:NextNumber(0, 12)
		local r = rng:NextNumber(8, 14)
		P(Vector3.new(r, r * 0.8, r), CF(math.cos(a) * d, 26 + rng:NextNumber(-3, 4), math.sin(a) * d), white, M.Snow, BALL, i <= 6)
	end
	P(Vector3.new(4, 26, 4), CF(0, 13, 0), Color3.fromRGB(230, 220, 240), M.Marble, nil, true)
	-- móló a felhő tetején
	P(Vector3.new(10, 1, 24), CF(0, 32, -6), Color3.fromRGB(170, 120, 90), M.WoodPlanks, nil, true)
	-- szán
	local sled = Color3.fromRGB(210, 50, 70)
	P(Vector3.new(7, 3, 10), CF(0, 34.5, -10), sled, M.SmoothPlastic, nil, true)
	W(Vector3.new(7, 3, 3), CF(0, 34.5, -16.5) * ANG(0, math.pi, 0), sled)
	for _, s in ipairs({ -1, 1 }) do
		P(Vector3.new(0.5, 0.5, 13), CF(s * 3.2, 32.8, -10), Color3.fromRGB(255, 215, 90), M.Metal)
	end
	-- léggömbök a szánon
	for i = 1, 5 do
		local b = P(Vector3.new(3, 3.6, 3), CF(-4 + i * 1.6, 44 + (i % 2) * 2, -10 + (i % 3)), i % 2 == 0 and pink or sky, M.Neon, BALL)
		P(Vector3.new(0.15, 8, 0.15), CF(-4 + i * 1.6, 39.5 + (i % 2), -10 + (i % 3)), white, M.SmoothPlastic)
		if i == 3 then
			Lt(b, pink, 40, 2)
		end
	end
	-- lépcsős ív a felhőhöz
	for k = 0, 9 do
		P(Vector3.new(6, 1, 3), CF(-10 + k * 0.2, 1 + k * 3.1, -4 - k * 1.2), Color3.fromRGB(235, 235, 250), M.Marble, nil, true)
	end
end

-- B12: kívánságlevél-válogató torony (postavár)
LANDMARK["Wish Sorting Tower"] = function(P, W, Lt, pal)
	local red, cream, blue = c3(pal[1]), c3(pal[2]), c3(pal[3])
	P(Vector3.new(22, 30, 22), CF(0, 15, 0), red, M.Brick, nil, true)
	P(Vector3.new(16, 18, 16), CF(0, 39, 0), red, M.Brick, nil, true)
	for _, s in ipairs({ { -11, -11 }, { 11, -11 }, { -11, 11 }, { 11, 11 } }) do -- saroktornyok
		P(Vector3.new(36, 8, 8), CF(s[1], 18, s[2]) * ANG(0, 0, RAD(90)), cream, M.Brick, CYL, true)
		local cone = W(Vector3.new(8, 8, 4), CF(s[1], 40, s[2] - 2), blue, M.Slate)
		cone.CanCollide = false
		W(Vector3.new(8, 8, 4), CF(s[1], 40, s[2] + 2) * ANG(0, math.pi, 0), blue, M.Slate).CanCollide = false
	end
	W(Vector3.new(16, 10, 8), CF(0, 53, -4), blue, M.Slate)
	W(Vector3.new(16, 10, 8), CF(0, 53, 4) * ANG(0, math.pi, 0), blue, M.Slate)
	-- óriás levélnyílás + boríték
	P(Vector3.new(10, 2, 1), CF(0, 12, -11.2), Color3.fromRGB(40, 30, 30), M.Metal)
	local envCF = CF(0, 24, -11.5)
	P(Vector3.new(8, 5, 0.6), envCF, cream, M.Fabric)
	W(Vector3.new(0.6, 2.5, 4), envCF * CF(0, 1.2, -0.1) * ANG(0, RAD(90), 0), cream, M.Fabric)
	P(Vector3.new(1.5, 1.5, 0.4), CF(0, 23, -11.9), Color3.fromRGB(200, 30, 40), M.SmoothPlastic, BALL)
	-- csúszda a levelekkel
	for k = 0, 5 do
		P(Vector3.new(4, 0.6, 5), CF(14 + k * 2, 26 - k * 4.2, -6) * ANG(0, 0, RAD(-60)), Color3.fromRGB(190, 190, 200), M.Metal)
	end
	local flag = P(Vector3.new(0.4, 4, 6), CF(0, 61, 3), Color3.fromRGB(255, 215, 100), M.Fabric)
	P(Vector3.new(0.5, 9, 0.5), CF(0, 61, 0), Color3.fromRGB(70, 60, 50), M.Metal)
	Lt(P(Vector3.new(2, 2, 2), CF(0, 33, -12), Color3.fromRGB(255, 200, 120), M.Neon, BALL), Color3.fromRGB(255, 200, 120), 40, 2)
	local _ = flag
end

-- B13: napforduló-planetárium (orrery)
LANDMARK["Solstice Orrery"] = function(P, W, Lt, pal)
	local night, lav, gold = c3(pal[1]), c3(pal[2]), c3(pal[3])
	P(Vector3.new(3, 30, 30), CF(0, 1.5, 0) * ANG(0, 0, RAD(90)), night, M.Slate, CYL, true)
	P(Vector3.new(24, 3, 3), CF(0, 15, 0) * ANG(0, 0, RAD(90)), gold, M.Metal, CYL, true)
	local sun = P(Vector3.new(9, 9, 9), CF(0, 30, 0), Color3.fromRGB(255, 210, 110), M.Neon, BALL)
	Lt(sun, gold, 60, 3)
	local rings = { { 10, 2.2, lav }, { 15, 3, Color3.fromRGB(120, 180, 255) }, { 20, 2.6, Color3.fromRGB(255, 140, 120) }, { 25, 4, lav } }
	for i, r in ipairs(rings) do
		local tilt = RAD(8 * i)
		for k = 0, 23 do -- gyűrű kis szegmensekből
			local a = k / 24 * math.pi * 2
			P(Vector3.new(0.5, 0.5, r[1] * 0.27), CF(0, 30, 0) * ANG(tilt, 0, 0) * ANG(0, a, 0) * CF(r[1], 0, 0), gold, M.Metal)
		end
		local a = i * 1.7
		P(Vector3.new(r[2], r[2], r[2]), CF(0, 30, 0) * ANG(tilt, 0, 0) * ANG(0, a, 0) * CF(r[1], 0, 0), r[3], M.Neon, BALL)
	end
	-- távcső a talapzaton
	P(Vector3.new(2, 2, 14), CF(10, 6, -8) * ANG(RAD(35), RAD(30), 0), Color3.fromRGB(90, 80, 120), M.Metal)
	P(Vector3.new(1, 6, 1), CF(10, 4, -6), night, M.Metal)
	for i = 1, 6 do
		local a = i / 6 * math.pi * 2
		P(Vector3.new(1.2, 1.2, 1.2), CF(math.cos(a) * 13, 2.6, math.sin(a) * 13), gold, M.Neon, BALL)
	end
end

-- B14: rózsaüveg-pavilon
LANDMARK["Roseglass Pavilion"] = function(P, W, Lt, pal)
	local plum, rose, mint = c3(pal[1]), c3(pal[2]), c3(pal[3])
	P(Vector3.new(2, 32, 32), CF(0, 1, 0) * ANG(0, 0, RAD(90)), Color3.fromRGB(235, 230, 235), M.Marble, CYL, true)
	for i = 0, 7 do -- oszlopok
		local a = i / 8 * math.pi * 2
		P(Vector3.new(18, 2.4, 2.4), CF(math.cos(a) * 12, 11, math.sin(a) * 12) * ANG(0, 0, RAD(90)), Color3.fromRGB(240, 236, 240), M.Marble, CYL, true)
		-- futórózsa az oszlopon
		for k = 0, 3 do
			P(Vector3.new(1.6, 1.6, 1.6), CF(math.cos(a) * 13.2, 4 + k * 4, math.sin(a) * 13.2), k % 2 == 0 and rose or plum, M.SmoothPlastic, BALL)
		end
	end
	local dome = P(Vector3.new(30, 30, 30), CF(0, 20, 0), rose, M.Glass, BALL)
	dome.Transparency = 0.55
	P(Vector3.new(2, 28, 28), CF(0, 20, 0) * ANG(0, 0, RAD(90)), Color3.fromRGB(240, 236, 240), M.Marble, CYL)
	-- óriásrózsa a közepén
	P(Vector3.new(0.8, 8, 0.8), CF(0, 6, 0), mint, M.Grass)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		P(Vector3.new(3, 2, 2.2), CF(math.cos(a) * 1.4, 10.5, math.sin(a) * 1.4) * ANG(0, -a, RAD(40)), rose, M.SmoothPlastic, BALL)
	end
	local core = P(Vector3.new(2.4, 2.4, 2.4), CF(0, 11, 0), plum, M.Neon, BALL)
	Lt(core, rose, 40, 2)
	local top = P(Vector3.new(2, 2, 2), CF(0, 36, 0), Color3.fromRGB(255, 230, 240), M.Neon, BALL)
	Lt(top, rose, 30, 1.5)
end

-- B15: örökfény-jelzőtorony
LANDMARK["Everlight Beacon"] = function(P, W, Lt, pal)
	local deep, teal, gold = c3(pal[1]), c3(pal[2]), c3(pal[3])
	P(Vector3.new(4, 30, 30), CF(0, 2, 0) * ANG(0, 0, RAD(90)), deep, M.Marble, CYL, true)
	P(Vector3.new(4, 22, 22), CF(0, 6, 0) * ANG(0, 0, RAD(90)), Color3.fromRGB(230, 240, 245), M.Marble, CYL, true)
	-- négy ívelt pillér
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + math.pi / 4
		for k = 0, 7 do
			local r = 8 - k * 0.8
			P(Vector3.new(2, 7, 2), CF(math.cos(a) * r, 11 + k * 6.4, math.sin(a) * r) * ANG(0, -a, RAD(7)), Color3.fromRGB(230, 240, 245), M.Marble, nil, true)
		end
	end
	-- lebegő fénygyűrűk
	for i = 1, 4 do
		local r = 6 + i * 3
		for k = 0, 15 do
			local a = k / 16 * math.pi * 2
			P(Vector3.new(0.8, 0.8, r * 0.42), CF(0, 14 + i * 11, 0) * ANG(0, a, 0) * CF(r, 0, 0), i % 2 == 0 and teal or gold, M.Neon)
		end
	end
	local core = P(Vector3.new(8, 8, 8), CF(0, 64, 0), Color3.fromRGB(255, 250, 220), M.Neon, BALL)
	Lt(core, gold, 80, 3)
	local beam = P(Vector3.new(3, 60, 3), CF(0, 98, 0), Color3.fromRGB(255, 245, 200), M.Neon)
	beam.Transparency = 0.6
	for i = 0, 5 do -- kristálytüskék a talapzaton
		local a = i / 6 * math.pi * 2
		P(Vector3.new(2, 8, 2), CF(math.cos(a) * 13, 6, math.sin(a) * 13) * ANG(RAD(15), a, 0), teal, M.Glass)
	end
end

-- általános tartalék (ismeretlen landmark-név): palettaszínű obeliszk
local function fallback(P, W, Lt, pal)
	P(Vector3.new(8, 40, 8), CF(0, 20, 0), c3(pal[1]), M.Marble, nil, true)
	Lt(P(Vector3.new(5, 5, 5), CF(0, 43, 0), c3(pal[3] or pal[1]), M.Neon, BALL), c3(pal[3] or pal[1]), 40, 2)
end

-- Kisebb, témába illő díszek -----------------------------------------------------------------------------------
local function smallProp(P, Lt, pal, rng, kind: number)
	local a, b, c = c3(pal[1]), c3(pal[2]), c3(pal[3] or pal[2])
	if kind == 1 then -- ajándékdoboz-kupac
		for i = 0, 2 do
			local s = 3.5 - i * 0.8
			local bcf = CF(rng:NextNumber(-1, 1), s / 2 + i * 2.6, rng:NextNumber(-1, 1)) * ANG(0, rng:NextNumber(0, 3), 0)
			P(Vector3.new(s, s, s), bcf, i % 2 == 0 and a or c, M.SmoothPlastic, nil, i == 0)
			P(Vector3.new(s + 0.1, s + 0.1, 0.5), bcf, b, M.Fabric)
		end
	elseif kind == 2 then -- lámpaoszlop gömbbel
		P(Vector3.new(0.6, 9, 0.6), CF(0, 4.5, 0), Color3.fromRGB(50, 50, 60), M.Metal)
		Lt(P(Vector3.new(2, 2, 2), CF(0, 9.6, 0), c, M.Neon, BALL), c, 18, 1.2)
	elseif kind == 3 then -- kristály/jégtüske csoport
		for i = 1, 3 do
			local h = rng:NextNumber(4, 9)
			P(Vector3.new(1.4, h, 1.4), CF(rng:NextNumber(-2, 2), h / 2 - 0.4, rng:NextNumber(-2, 2)) * ANG(RAD(rng:NextNumber(-15, 15)), 0, RAD(rng:NextNumber(-15, 15))), i == 2 and c or b, M.Glass)
		end
	else -- díszgömb talapzaton
		P(Vector3.new(2.4, 1.2, 2.4), CF(0, 0.6, 0), Color3.fromRGB(220, 220, 228), M.Marble)
		P(Vector3.new(4, 4, 4), CF(0, 3.2, 0), a, M.Neon, BALL)
		P(Vector3.new(1, 1, 1), CF(0, 5.6, 0), c, M.Metal)
	end
end

-- Elhelyezés ----------------------------------------------------------------------------------------------------
local function nestsOf(b)
	local out = {}
	for _, p in ipairs(b.Nests or {}) do
		table.insert(out, Vector3.new(p[1], 0, p[3]))
	end
	return out
end

local function minDist(list, x, z)
	local best = math.huge
	for _, p in ipairs(list) do
		best = math.min(best, math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2))
	end
	return best
end

local function keepClear(model: Model, center: Vector3, radius: number)
	-- láthatatlan jelölők a lábnyomon (HubDecor/Scenery "keep" listája)
	for gx = -radius, radius, 16 do
		for gz = -radius, radius, 16 do
			if gx * gx + gz * gz <= radius * radius then
				local k = Instance.new("Part")
				k.Name = "KeepClear"
				k.Anchored, k.CanCollide, k.CanQuery, k.CanTouch = true, false, false, false
				k.Transparency = 1
				k.Size = Vector3.new(1, 1, 1)
				k.Position = center + Vector3.new(gx, 0.5, gz)
				k.Parent = model
			end
		end
	end
end

local function sign(model: Model, cf: CFrame, text: string, color: Color3)
	local post = Instance.new("Part")
	post.Anchored, post.CanCollide = true, false
	post.Size, post.CFrame, post.Color, post.Material = Vector3.new(1, 7, 1), cf * CF(0, 3.5, 0), Color3.fromRGB(110, 70, 44), M.Wood
	post.Parent = model
	local board = Instance.new("Part")
	board.Anchored, board.CanCollide = true, false
	board.Size, board.CFrame, board.Color, board.Material = Vector3.new(14, 3.4, 0.5), cf * CF(0, 7.6, 0), Color3.fromRGB(140, 92, 58), M.WoodPlanks
	board.Parent = model
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence = face, Enum.SurfaceGuiSizingMode.PixelsPerStud, 32, 0
		g.Parent = board
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size, l.Position = UDim2.fromScale(0.94, 0.8), UDim2.fromScale(0.03, 0.1)
		l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
		l.Text, l.TextScaled, l.TextColor3, l.TextStrokeTransparency = text, true, color, 0.4
		l.Parent = g
	end
end

function BiomeScenery.Build(root: Instance)
	local folder = Instance.new("Folder")
	folder.Name = "BiomeScenery"
	folder.Parent = root
	local half = (Config.Map.TrackWidth or 96) / 2
	for bi, b in ipairs(Config.Biomes) do
		if bi >= 6 then
			local pal = b.Palette or { b.AmbientRGB or { 200, 210, 230 }, { 235, 240, 250 }, { 255, 215, 120 } }
			local rng = Random.new(6000 + bi * 37)
			local nests = nestsOf(b)
			-- landmark helye: a fészkektől legtávolabbi oldalsó pont
			local best, bx, bz = -1, 196, (b.ZMin + b.ZMax) / 2
			for _, side in ipairs({ -1, 1 }) do
				for z = b.ZMin + 120, b.ZMax - 120, 20 do
					local d = minDist(nests, side * 196, z)
					if d > best then
						best, bx, bz = d, side * 196, z
					end
				end
			end
			local model = Instance.new("Model")
			model.Name = "Landmark_" .. b.Id
			local base = CFrame.lookAt(Vector3.new(bx, 0, bz), Vector3.new(0, 0, bz))
			local P, W, Lt = maker(model, base)
			local build = LANDMARK[b.Landmark or ""] or fallback
			local ok, err = pcall(build, P, W, Lt, pal)
			if not ok then
				warn("[STXv2] landmark " .. tostring(b.Landmark) .. ": " .. tostring(err))
			end
			keepClear(model, Vector3.new(bx, 0, bz), 30)
			-- név-tábla a landmark előtt, a futósáv felé fordítva
			local sx = bx - math.sign(bx) * 40
			sign(model, CFrame.lookAt(Vector3.new(sx, 0, bz - 26), Vector3.new(0, 0, bz - 26)), b.Landmark or b.Name, c3(pal[3] or pal[2]))
			model.Parent = folder
			-- kisebb díszek a sáv két oldalán (fészkek, kapu és landmark körül szabadon)
			local props = Instance.new("Model")
			props.Name = "Props_" .. b.Id
			local avoid = table.clone(nests)
			table.insert(avoid, Vector3.new(bx, 0, bz))
			local placed = 0
			for _ = 1, 60 do
				if placed >= 16 then
					break
				end
				local side = rng:NextNumber() < 0.5 and -1 or 1
				local x = side * rng:NextNumber(half + 16, 170)
				local z = rng:NextNumber(b.ZMin + 40, b.ZMax - 40)
				local landmarkClear = math.sqrt((x - bx) ^ 2 + (z - bz) ^ 2) > 44
				if landmarkClear and not require(script.Parent.Heist).InClearing(x, z, 20) and minDist(nests, x, z) > 22 and math.abs(z - b.ZMin) > 18 and minDist(avoid, x, z) > 18 then
					local pp, _, plt = maker(props, CFrame.new(x, 0, z) * ANG(0, rng:NextNumber(0, math.pi * 2), 0))
					smallProp(pp, plt, pal, rng, (placed % 4) + 1)
					table.insert(avoid, Vector3.new(x, 0, z))
					placed += 1
				end
			end
			props.Parent = folder
			task.wait()
		end
	end
	return folder
end

return BiomeScenery
