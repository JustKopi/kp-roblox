--!nonstrict
-- Steal The XMas v2 – pajta a játékosok területén (a régi kerítés helyett).
-- Zárt, piros fa pajta: elöl nagy nyitott kapu (a hub közepe felé néz), oldalt és hátul üvegablakok
-- (ütköznek, ki-be nem lehet rajtuk menni), nyeregtető hóval, bent gerendák, lógó lámpások,
-- szénabálák, szalma, itató, ládák, tejeskannák, vasvilla. A tetőt a kliens átlátszóvá teszi,
-- amíg a játékos bent van (BarnRoof attribútum).
-- A terület helyi koordinátái: X ±50, Z ±44, a kapu a -Z oldalon.
local Barn = {}

local W, D = 100, 88 -- alapterület (X, Z)
local H = 20 -- falmagasság
local RISE = 18 -- tető magassága a fal fölött
local T = 2 -- falvastagság
local DOOR_W, DOOR_H = 26, 15
local WIN_W, WIN_H, SILL = 8, 6, 7

local RED = Color3.fromRGB(150, 44, 38)
local TRIM = Color3.fromRGB(242, 236, 224)
local ROOF = Color3.fromRGB(70, 52, 46)
local BEAM = Color3.fromRGB(104, 70, 44)
local HAY = Color3.fromRGB(222, 186, 98)
local STRAW = Color3.fromRGB(206, 170, 92)
local SNOW = Color3.fromRGB(226, 232, 242)
local WARM = Color3.fromRGB(255, 196, 120)

local function part(parent, name, size, cf, color, mat, shape)
	local p = Instance.new(shape == "Wedge" and "WedgePart" or "Part")
	if shape and shape ~= "Wedge" then
		p.Shape = shape
	end
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function deco(p)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

-- fal egy egyenes mentén ablak-kivágásokkal. a, b: a fal két vége (helyi XZ), windows: távolságok a-tól.
-- door: { from, to } távolság a-tól (opcionális), amit DOOR_H magasságig üresen hagy.
local function wall(f, L, a: Vector3, b: Vector3, windows, door)
	local dir = (b - a).Unit
	local len = (b - a).Magnitude
	local rot = CFrame.lookAt(Vector3.zero, Vector3.new(dir.Z, 0, -dir.X)) -- helyi X = a fal iránya
	local function piece(t0, t1, y0, y1, name)
		if t1 - t0 < 0.05 or y1 - y0 < 0.05 then
			return
		end
		local mid = a + dir * ((t0 + t1) / 2)
		local p = part(f, name or "Wall", Vector3.new(t1 - t0, y1 - y0, T), L(CFrame.new(mid.X, (y0 + y1) / 2, mid.Z) * rot), RED, Enum.Material.WoodPlanks)
		return p
	end
	-- lyukak (ablakok + ajtó) a fal mentén
	local holes = {}
	for _, w in ipairs(windows) do
		table.insert(holes, { w - WIN_W / 2, w + WIN_W / 2, SILL, SILL + WIN_H, "Window" })
	end
	if door then
		table.insert(holes, { door[1], door[2], 0, DOOR_H, "Door" })
	end
	table.sort(holes, function(x, y)
		return x[1] < y[1]
	end)
	local t = 0
	for _, h in ipairs(holes) do
		piece(t, h[1], 0, H) -- teljes magasságú szakasz a lyuk előtt
		piece(h[1], h[2], h[4], H) -- a lyuk fölött
		piece(h[1], h[2], 0, h[3]) -- a lyuk alatt (ablakpárkány)
		local mid = a + dir * ((h[1] + h[2]) / 2)
		local hw, hh = h[2] - h[1], h[4] - h[3]
		local center = L(CFrame.new(mid.X, (h[3] + h[4]) / 2, mid.Z) * rot)
		if h[5] == "Window" then
			-- üveg (ütközik), fehér keret és keresztléc, meleg fény belülről
			local glass = part(f, "WindowGlass", Vector3.new(hw, hh, 0.3), center, Color3.fromRGB(255, 214, 150), Enum.Material.Glass)
			glass.Transparency = 0.35
			for _, s in ipairs({ -1, 1 }) do
				deco(part(f, "WindowFrame", Vector3.new(0.6, hh + 1, T + 0.4), center * CFrame.new(s * (hw / 2 + 0.3), 0, 0), TRIM, Enum.Material.WoodPlanks))
				deco(part(f, "WindowFrame", Vector3.new(hw + 1.2, 0.6, T + 0.4), center * CFrame.new(0, s * (hh / 2 + 0.3), 0), TRIM, Enum.Material.WoodPlanks))
			end
			deco(part(f, "WindowCross", Vector3.new(0.4, hh, T + 0.2), center, TRIM, Enum.Material.WoodPlanks))
			deco(part(f, "WindowCross", Vector3.new(hw, 0.4, T + 0.2), center, TRIM, Enum.Material.WoodPlanks))
			-- havas ablakpárkány kívül
			deco(part(f, "Sill", Vector3.new(hw + 1.6, 0.5, 1.4), center * CFrame.new(0, -hh / 2 - 0.25, 0), SNOW, Enum.Material.Snow))
		else
			-- kapukeret: fehér szegély, 0.05-tel a nyílásba tolva, hogy a belső lapja ne essen egy síkba a falvéggel
			for _, s in ipairs({ -1, 1 }) do
				deco(part(f, "DoorFrame", Vector3.new(1.2, hh + 1.2, T + 0.6), center * CFrame.new(s * (hw / 2 + 0.55), 0.6, 0), TRIM, Enum.Material.WoodPlanks))
			end
			deco(part(f, "DoorFrame", Vector3.new(hw + 3.6, 1.2, T + 0.6), center * CFrame.new(0, hh / 2 + 0.55, 0), TRIM, Enum.Material.WoodPlanks))
		end
		t = h[2]
	end
	piece(t, len, 0, H)
	-- sarok-szegély és felső párkány
	deco(part(f, "Trim", Vector3.new(len + 0.4, 0.8, T + 0.4), L(CFrame.new((a + b).X / 2, H - 0.4, (a + b).Z / 2) * rot), TRIM, Enum.Material.WoodPlanks))
	deco(part(f, "Trim", Vector3.new(len + 0.4, 1, T + 0.4), L(CFrame.new((a + b).X / 2, 0.5, (a + b).Z / 2) * rot), TRIM, Enum.Material.WoodPlanks))
end

-- félig nyitott tolóajtó (fehér X-merevítéssel), a kapu mellett a falon kívül
local function slidingDoor(f, cf: CFrame)
	local w, h = DOOR_W / 2, DOOR_H
	-- a lap kicsit kisebb a keretnél, hogy a lécek oldallapjai ne essenek egy síkba vele (villódzás)
	local door = part(f, "SlidingDoor", Vector3.new(w - 0.2, h - 0.2, 0.8), cf, RED, Enum.Material.WoodPlanks)
	-- a lécek külön síkokban (különben a fedő felületek villódznak): keret elöl, átlók mögötte, egymástól is eltolva
	local FZ, D1, D2 = -0.4, -0.25, -0.1
	deco(part(f, "DoorTrim", Vector3.new(w, 0.8, 1), cf * CFrame.new(0, h / 2 - 0.4, FZ), TRIM, Enum.Material.WoodPlanks))
	deco(part(f, "DoorTrim", Vector3.new(w, 0.8, 1), cf * CFrame.new(0, -h / 2 + 0.4, FZ), TRIM, Enum.Material.WoodPlanks))
	for _, s in ipairs({ -1, 1 }) do
		deco(part(f, "DoorTrim", Vector3.new(0.8, h, 1), cf * CFrame.new(s * (w / 2 - 0.4), 0, FZ), TRIM, Enum.Material.WoodPlanks))
	end
	local diag = math.sqrt(w * w + h * h) - 1
	local ang = math.atan2(h, w)
	deco(part(f, "DoorTrim", Vector3.new(diag, 0.7, 1), cf * CFrame.new(0, 0, D1) * CFrame.Angles(0, 0, ang), TRIM, Enum.Material.WoodPlanks))
	deco(part(f, "DoorTrim", Vector3.new(diag, 0.7, 1), cf * CFrame.new(0, 0, D2) * CFrame.Angles(0, 0, -ang), TRIM, Enum.Material.WoodPlanks))
	-- sín fölötte
	deco(part(f, "DoorRail", Vector3.new(w * 2 + 2, 0.6, 0.6), cf * CFrame.new(w / 2, h / 2 + 0.8, -0.4), Color3.fromRGB(60, 60, 66), Enum.Material.Metal))
	return door
end

local function lantern(f, cf: CFrame, hang: number)
	deco(part(f, "LanternChain", Vector3.new(0.2, hang, 0.2), cf * CFrame.new(0, hang / 2, 0), Color3.fromRGB(50, 50, 56), Enum.Material.Metal))
	deco(part(f, "LanternTop", Vector3.new(1.4, 0.4, 1.4), cf * CFrame.new(0, 0.9, 0), Color3.fromRGB(40, 40, 46), Enum.Material.Metal))
	local glow = deco(part(f, "LanternGlow", Vector3.new(1, 1.4, 1), cf, WARM, Enum.Material.Neon))
	deco(part(f, "LanternBase", Vector3.new(1.4, 0.3, 1.4), cf * CFrame.new(0, -0.85, 0), Color3.fromRGB(40, 40, 46), Enum.Material.Metal))
	local l = Instance.new("PointLight")
	l.Color = WARM
	l.Range = 28
	l.Brightness = 1.3
	l.Shadows = false
	l.Parent = glow
end

local function bale(f, cf: CFrame)
	local b = part(f, "HayBale", Vector3.new(6, 3, 4), cf, HAY, Enum.Material.Fabric)
	for _, s in ipairs({ -1.6, 1.6 }) do
		deco(part(f, "Twine", Vector3.new(0.25, 3.05, 4.05), cf * CFrame.new(s, 0, 0), Color3.fromRGB(150, 110, 60), Enum.Material.Fabric))
	end
	return b
end

local function straw(f, cf: CFrame, sx: number, sz: number)
	return deco(part(f, "Straw", Vector3.new(sx, 0.12, sz), cf, STRAW, Enum.Material.Sand))
end

function Barn.Build(parent: Instance, origin: CFrame)
	local f = Instance.new("Model")
	f.Name = "Barn"
	local function L(cf: CFrame)
		return origin * cf
	end
	local hx, hz = W / 2, D / 2
	-- falak (a fal középvonala a terület szélén)
	wall(f, L, Vector3.new(-hx, 0, -hz), Vector3.new(hx, 0, -hz), { 10, 90 }, { hx - DOOR_W / 2, hx + DOOR_W / 2 }) -- eleje (kapu)
	wall(f, L, Vector3.new(hx, 0, hz), Vector3.new(-hx, 0, hz), { 25, 75 }) -- hátulja
	wall(f, L, Vector3.new(-hx, 0, hz), Vector3.new(-hx, 0, -hz), { 20, 44, 68 }) -- bal oldal
	wall(f, L, Vector3.new(hx, 0, -hz), Vector3.new(hx, 0, hz), { 20, 44, 68 }) -- jobb oldal
	-- sarokoszlopok
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			deco(part(f, "Corner", Vector3.new(T + 0.8, H, T + 0.8), L(CFrame.new(sx * hx, H / 2, sz * hz)), TRIM, Enum.Material.WoodPlanks))
		end
	end
	-- oromzat (háromszög) elöl és hátul
	for _, z in ipairs({ -hz, hz }) do
		for _, s in ipairs({ -1, 1 }) do
			local c = Vector3.new(s * hx / 2, H + RISE / 2, z)
			local g = part(f, "Gable", Vector3.new(T, RISE, hx), L(CFrame.lookAt(c, c + Vector3.new(s, 0, 0))), RED, Enum.Material.WoodPlanks, "Wedge")
			g:SetAttribute("BarnRoof", true)
		end
		-- kör alakú szellőzőablak az oromzaton
		local vent = part(f, "LoftWindow", Vector3.new(0.4, 5, 5), L(CFrame.new(0, H + RISE * 0.42, z + (z < 0 and -1.1 or 1.1)) * CFrame.Angles(0, math.rad(90), 0)), WARM, Enum.Material.Neon, Enum.PartType.Cylinder)
		deco(vent)
		vent:SetAttribute("BarnRoof", true)
	end
	-- tető: két lejtő túlnyúlással + hó a tetején
	local over = 3
	local run, rise = hx + over, RISE + over * RISE / hx
	local len = math.sqrt(run * run + rise * rise)
	local ang = math.atan2(rise, run)
	for _, s in ipairs({ -1, 1 }) do
		local mid = Vector3.new(s * run / 2, H + RISE - rise / 2 + 0.75, 0)
		local cf = L(CFrame.new(mid) * CFrame.Angles(0, 0, -s * ang))
		local r = part(f, "Roof", Vector3.new(len, 1.5, D + 2 * over), cf, ROOF, Enum.Material.WoodPlanks)
		r:SetAttribute("BarnRoof", true)
		local sn = deco(part(f, "RoofSnow", Vector3.new(len - 1, 0.8, D + 2 * over - 1), cf * CFrame.new(0, 1.1, 0), SNOW, Enum.Material.Snow))
		sn.MaterialVariant = "STX_WhiteSnow"
		sn:SetAttribute("BarnRoof", true)
		-- jégcsapok az eresz mentén
		for i = -6, 6 do
			local p = cf * CFrame.new(s * (len / 2 - 0.5), -1, i * 7)
			local ic = deco(part(f, "Icicle", Vector3.new(0.5, 1.6 + (i % 3) * 0.6, 0.5), CFrame.new(p.Position - Vector3.new(0, 0.8, 0)), Color3.fromRGB(200, 230, 255), Enum.Material.Ice))
			ic.Transparency = 0.2
			ic:SetAttribute("BarnRoof", true)
		end
	end
	local ridge = deco(part(f, "RidgeBeam", Vector3.new(1.6, 1.6, D + 2 * over), L(CFrame.new(0, H + RISE + 1, 0)), TRIM, Enum.Material.WoodPlanks))
	ridge:SetAttribute("BarnRoof", true)
	-- belső gerendák, rajtuk lámpások
	for _, z in ipairs({ -33, -11, 11, 33 }) do
		deco(part(f, "TieBeam", Vector3.new(W - 1, 1.4, 1.4), L(CFrame.new(0, H - 1.2, z)), BEAM, Enum.Material.Wood))
		for _, x in ipairs({ -22, 22 }) do
			lantern(f, L(CFrame.new(x, H - 7, z)), 5.4)
		end
	end
	for _, x in ipairs({ -25, 25 }) do
		deco(part(f, "Post", Vector3.new(1.4, H - 2, 1.4), L(CFrame.new(x, (H - 2) / 2, hz - 1.6)), BEAM, Enum.Material.Wood))
	end
	-- kapu: két félig nyitott tolóajtó kívül + lámpás és cukorbot a két oldalán
	for _, s in ipairs({ -1, 1 }) do
		slidingDoor(f, L(CFrame.new(s * (DOOR_W / 2 + DOOR_W / 4 + 0.5), DOOR_H / 2, -hz - T / 2 - 0.6)))
		lantern(f, L(CFrame.new(s * (DOOR_W / 2 + 3), DOOR_H + 1.5, -hz - 2.2)), 0.8)
	end
	-- szalmás padlófoltok a fal mentén (a karám-helyek és a keltetők szabadon maradnak)
	for _, s in ipairs({ -1, 1 }) do
		straw(f, L(CFrame.new(s * 44.5, 0.2, 0)), 9, 82)
		straw(f, L(CFrame.new(s * 30, 0.21, -39)), 18, 8)
	end
	-- szénabálák a sarkokban és az oldalfalak mentén
	local function stack(x, z, yaw, n)
		local base = L(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw), 0))
		bale(f, base * CFrame.new(0, 1.7, 0))
		if n >= 2 then
			bale(f, base * CFrame.new(0, 1.7, 4.2))
		end
		if n >= 3 then
			bale(f, base * CFrame.new(0, 4.7, 2.1))
		end
	end
	stack(-44.5, -35, 0, 3)
	stack(44.5, -35, 0, 2)
	stack(-44.5, 30, 0, 3)
	stack(44.5, 34, 0, 1)
	stack(-46, 14, 90, 1)
	-- itató vályú
	for _, s in ipairs({ -1, 1 }) do
		local tc = L(CFrame.new(s * 46.3, 0, -8))
		deco(part(f, "Trough", Vector3.new(3.2, 2.2, 9), tc * CFrame.new(0, 1.1, 0), BEAM, Enum.Material.Wood))
		local water = deco(part(f, "TroughWater", Vector3.new(2.4, 0.2, 8.2), tc * CFrame.new(0, 2.05, 0), Color3.fromRGB(110, 170, 210), Enum.Material.Glass))
		water.Transparency = 0.3
	end
	-- ládák, tejeskannák, vasvilla
	local crate = part(f, "Crate", Vector3.new(4, 4, 4), L(CFrame.new(46, 2, 16) * CFrame.Angles(0, math.rad(4), 0)), Color3.fromRGB(150, 110, 70), Enum.Material.WoodPlanks)
	part(f, "Crate", Vector3.new(3, 3, 3), crate.CFrame * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, math.rad(25), 0), Color3.fromRGB(140, 100, 62), Enum.Material.WoodPlanks)
	for i, z in ipairs({ 22, 24.5 }) do
		local can = L(CFrame.new(46.3, 0, z + 0.3 * i))
		deco(part(f, "MilkCan", Vector3.new(2.6, 1.8, 1.8), can * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(190, 196, 204), Enum.Material.Metal, Enum.PartType.Cylinder))
		deco(part(f, "MilkCanTop", Vector3.new(0.6, 1.1, 1.1), can * CFrame.new(0, 2.9, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(170, 176, 184), Enum.Material.Metal, Enum.PartType.Cylinder))
	end
	local fork = L(CFrame.new(-47.6, 0, 6) * CFrame.Angles(math.rad(-12), 0, 0))
	deco(part(f, "ForkHandle", Vector3.new(0.35, 9, 0.35), fork * CFrame.new(0, 4.5, 0), BEAM, Enum.Material.Wood))
	for _, x in ipairs({ -0.6, 0, 0.6 }) do
		deco(part(f, "ForkTine", Vector3.new(0.15, 1.6, 0.15), fork * CFrame.new(x, 9.6, 0), Color3.fromRGB(80, 80, 86), Enum.Material.Metal))
	end
	-- kívül: hókupacok a falak tövében és egy koszorú a kapu fölött
	for _, s in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -30, 0, 30 }) do
			local sn = deco(part(f, "SnowDrift", Vector3.new(4, 3, 10), L(CFrame.new(s * (hx + 2.2), 0.6, z)), SNOW, Enum.Material.Snow, Enum.PartType.Ball))
			sn.MaterialVariant = "STX_WhiteSnow"
		end
	end
	local wreath = deco(part(f, "Wreath", Vector3.new(0.8, 5, 5), L(CFrame.new(0, DOOR_H + 3.4, -hz - 1.6) * CFrame.Angles(0, math.rad(90), 0)), Color3.fromRGB(36, 110, 58), Enum.Material.Grass, Enum.PartType.Cylinder))
	deco(part(f, "WreathBow", Vector3.new(1.6, 1, 0.6), wreath.CFrame * CFrame.new(0, -2.2, 0) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(200, 30, 40), Enum.Material.SmoothPlastic))
	-- a pajta belső doboza (a kliens ebből tudja, mikor kell a tetőt elhalványítani)
	f:SetAttribute("BarnSize", Vector3.new(W, H + RISE, D))
	f:SetAttribute("BarnCenter", origin.Position + Vector3.new(0, (H + RISE) / 2, 0))
	f.Parent = parent
	return f
end

return Barn
