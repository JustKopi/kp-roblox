--!nonstrict
-- Steal The XMas v2 – "élő" környezet a pálya körül:
--   * erdő és sziklák a hegyeken (a Mountains-terrain lejtőin / platóin, lefelé sugárral keresve helyet)
--   * biome-onként életképek a futósáv két oldalán: faház füstölgő kéménnyel és meleg ablakfénnyel,
--     tábortűz padokkal, farakás, kerítés, bokrok, kőrakások, sátrak, léklyukas horgászkunyhó a jégen
--   * lámpások a futósáv mentén, ugrándozó nyulak
-- Minden csak kinézet: nincs játékmenet-hatása. A nagy díszek kapnak ütközőt, a hegyi erdő nem (oda úgysem lehet menni).
local Core = require(script.Parent.Core)
local Mountains = require(script.Parent.Mountains)
local Config, RB = Core.Config, Core.RB

local Scenery = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local WOOD, WOOD_DARK, ROOF = rgb(122, 84, 54), rgb(88, 58, 38), rgb(92, 52, 40)
local STONE, SNOW, WARM = rgb(120, 122, 128), rgb(236, 240, 246), rgb(255, 196, 120)
local VILLAGE_Z = { 200, 420 } -- vásári falu (Village.luau)
local HEIST_Z = 4860 -- innen a Great Tree Heist területe

local function part(parent, size: Vector3, cf: CFrame, color: Color3, mat: Enum.Material?, collide: boolean?, shape: Enum.PartType?)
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

local function snowCap(parent, size: Vector3, cf: CFrame)
	local s = part(parent, size, cf, SNOW, Enum.Material.Snow)
	s.MaterialVariant = "STX_WhiteSnow"
	return s
end

local function prop(parent, id: string, height: number, pos: Vector3, yaw: number)
	local m = RB.AIModel(id, height)
	if m then
		m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0))
		m.Parent = parent
	end
	return m
end

local function smoke(parent: BasePart, rate: number)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(rgb(200, 200, 205), rgb(150, 150, 160))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 6) })
	e.Lifetime = NumberRange.new(4, 7)
	e.Rate = rate
	e.Speed = NumberRange.new(3, 5)
	e.SpreadAngle = Vector2.new(12, 12)
	e.Acceleration = Vector3.new(1.5, 0.5, 0)
	e.Parent = parent
end

local function light(parent: BasePart, color: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false
	l.Parent = parent
end

-- Életképek ---------------------------------------------------------------------------------------------------------

-- rönkház: falak, nyeregtető hóval, kémény füsttel, meleg fényű ablakok, ajtó; cf = a ház közepe a talajon, előre néz (-Z)
local function cabin(parent, cf: CFrame, w: number?, d: number?)
	local m = Instance.new("Model")
	m.Name = "Cabin"
	w, d = w or 18, d or 14
	local h = 9
	-- falak (rönk hatás: vízszintes sávok)
	for i = 0, 5 do
		local y = 0.75 + i * 1.5
		local c = (i % 2 == 0) and WOOD or WOOD_DARK
		part(m, Vector3.new(w, 1.5, 1.2), cf * CFrame.new(0, y, -d / 2), c, Enum.Material.Wood)
		part(m, Vector3.new(w, 1.5, 1.2), cf * CFrame.new(0, y, d / 2), c, Enum.Material.Wood)
		part(m, Vector3.new(1.2, 1.5, d), cf * CFrame.new(-w / 2, y, 0), c, Enum.Material.Wood)
		part(m, Vector3.new(1.2, 1.5, d), cf * CFrame.new(w / 2, y, 0), c, Enum.Material.Wood)
	end
	part(m, Vector3.new(w, h, d), cf * CFrame.new(0, h / 2, 0), WOOD_DARK, Enum.Material.Wood, true).Transparency = 1 -- ütköző
	-- nyeregtető: két ferde lap + hó
	local slope = math.atan2(5, d / 2)
	local len = math.sqrt((d / 2) ^ 2 + 25) + 1.5
	for _, s in ipairs({ -1, 1 }) do
		local rcf = cf * CFrame.new(0, h + 2.5, s * d / 4) * CFrame.Angles(s * slope, 0, 0)
		part(m, Vector3.new(w + 3, 0.8, len), rcf, ROOF, Enum.Material.WoodPlanks)
		snowCap(m, Vector3.new(w + 3.2, 0.9, len - 0.6), rcf * CFrame.new(0, 0.7, 0))
	end
	-- oromfal (háromszög helyett két ék)
	for _, s in ipairs({ -1, 1 }) do
		local wedge = Instance.new("WedgePart")
		wedge.Anchored, wedge.CanCollide, wedge.CanQuery, wedge.CanTouch, wedge.CastShadow = true, false, false, false, false
		wedge.Material = Enum.Material.Wood
		wedge.Color = WOOD
		wedge.Size = Vector3.new(1, 5, d / 2)
		wedge.CFrame = cf * CFrame.new(s * (w / 2), h + 2.5, -d / 4) * CFrame.Angles(0, math.rad(180), 0)
		wedge.Parent = m
		local wedge2 = wedge:Clone()
		wedge2.CFrame = cf * CFrame.new(s * (w / 2), h + 2.5, d / 4)
		wedge2.Parent = m
	end
	-- kémény + füst
	local chim = part(m, Vector3.new(2.4, 7, 2.4), cf * CFrame.new(w / 2 - 3, h + 4, d / 4), STONE, Enum.Material.Cobblestone)
	snowCap(m, Vector3.new(2.8, 0.6, 2.8), chim.CFrame * CFrame.new(0, 3.8, 0))
	smoke(chim, 3)
	-- ajtó + ablakok meleg fénnyel
	part(m, Vector3.new(3.4, 6, 0.4), cf * CFrame.new(-w / 4, 3, -d / 2 - 0.7), WOOD_DARK, Enum.Material.WoodPlanks)
	for wi, x in ipairs({ w / 5, w / 2.6 }) do
		local win = part(m, Vector3.new(2.6, 2.4, 0.3), cf * CFrame.new(x, 4.6, -d / 2 - 0.7), WARM, Enum.Material.Neon)
		if wi == 1 then
			light(win, WARM, 16, 1.3) -- házanként egy fény a két ablakhoz (a Neon ablak mindkettőn izzik)
		end
		part(m, Vector3.new(3.2, 0.4, 0.6), win.CFrame * CFrame.new(0, -1.4, 0.1), WOOD_DARK, Enum.Material.Wood)
	end
	-- farakás a ház oldalánál
	for i = 0, 2 do
		for j = 0, 3 - i do
			-- henger tengelye X: 90°-kal elforgatva a fal mentén fekszik
			part(m, Vector3.new(4, 1.1, 1.1), cf * CFrame.new(w / 2 + 2, 0.55 + i * 1, -d / 4 + j * 1.15 + i * 0.55) * CFrame.Angles(0, math.rad(90), 0), WOOD, Enum.Material.Wood, false, Enum.PartType.Cylinder)
		end
	end
	m.Parent = parent
	return m
end

-- tábortűz kőkörrel, lánggal, fénnyel, füsttel és két rönkpaddal
local function campfire(parent, pos: Vector3, rng: Random)
	local m = Instance.new("Model")
	m.Name = "Campfire"
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		part(m, Vector3.new(1.3, 0.9, 1.3), CFrame.new(pos + Vector3.new(math.cos(a) * 2.6, 0.4, math.sin(a) * 2.6)) * CFrame.Angles(0, a, 0), STONE, Enum.Material.Slate)
	end
	for i = 0, 2 do
		part(m, Vector3.new(3.6, 0.7, 0.7), CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, i * math.pi / 3, math.rad(12)), WOOD_DARK, Enum.Material.Wood, false, Enum.PartType.Cylinder)
	end
	local core = part(m, Vector3.new(1, 1, 1), CFrame.new(pos + Vector3.new(0, 1, 0)), rgb(255, 140, 40), Enum.Material.Neon)
	core.Transparency = 1
	local fire = Instance.new("Fire")
	fire.Size = 4
	fire.Heat = 7
	fire.Parent = core
	light(core, rgb(255, 150, 70), 22, 2)
	smoke(core, 2)
	for _, s in ipairs({ -1, 1 }) do
		local a = rng:NextNumber(-0.4, 0.4)
		local bench = part(m, Vector3.new(7, 1.4, 1.4), CFrame.new(pos + Vector3.new(s * 5.5, 0.7, 0)) * CFrame.Angles(0, math.pi / 2 + a, 0), WOOD, Enum.Material.Wood, true, Enum.PartType.Cylinder)
		bench.Name = "LogBench"
	end
	m.Parent = parent
	return m
end

-- rönkkerítés (oszlopok + két léc + hó a tetején) két pont között
local function fence(parent, a: Vector3, b: Vector3)
	local m = Instance.new("Model")
	m.Name = "Fence"
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / 6))
	local dir = (b - a).Unit
	for i = 0, n do
		local p = a + dir * (len * i / n)
		part(m, Vector3.new(0.9, 4.2, 0.9), CFrame.new(p + Vector3.new(0, 2.1, 0)), WOOD_DARK, Enum.Material.Wood)
		snowCap(m, Vector3.new(1.1, 0.4, 1.1), CFrame.new(p + Vector3.new(0, 4.4, 0)))
	end
	local mid = (a + b) / 2
	local cf = CFrame.lookAt(mid, mid + dir)
	for _, y in ipairs({ 1.6, 3.2 }) do
		part(m, Vector3.new(0.4, 0.5, len), cf + Vector3.new(0, y, 0), WOOD, Enum.Material.Wood)
	end
	snowCap(m, Vector3.new(0.6, 0.25, len), cf + Vector3.new(0, 3.55, 0))
	m.Parent = parent
end

-- havas bokor-csoport
local function bushes(parent, pos: Vector3, rng: Random, color: Color3)
	for _ = 1, rng:NextInteger(2, 4) do
		local r = rng:NextNumber(2.2, 3.8)
		local c = pos + Vector3.new(rng:NextNumber(-4, 4), r * 0.55, rng:NextNumber(-4, 4))
		part(parent, Vector3.new(r * 2, r * 1.6, r * 2), CFrame.new(c), color, Enum.Material.Grass, false, Enum.PartType.Ball)
		snowCap(parent, Vector3.new(r * 1.5, r * 0.6, r * 1.5), CFrame.new(c + Vector3.new(0, r * 0.62, 0))).Shape = Enum.PartType.Ball
	end
end

-- kőrakás (cairn)
local function cairn(parent, pos: Vector3, rng: Random)
	local y = 0
	for i = 1, rng:NextInteger(4, 6) do
		local s = 3.2 - i * 0.4
		local st = part(parent, Vector3.new(s, s * 0.55, s * 0.9), CFrame.new(pos + Vector3.new(rng:NextNumber(-0.3, 0.3), y + s * 0.27, 0)) * CFrame.Angles(0, rng:NextNumber(0, 3), 0), STONE, Enum.Material.Slate)
		st.Shape = Enum.PartType.Ball
		y += s * 0.5
	end
end

-- sátor (két ferde ponyva) + lámpás
local function tent(parent, cf: CFrame, color: Color3)
	for _, s in ipairs({ -1, 1 }) do
		part(parent, Vector3.new(0.3, 6.4, 8), cf * CFrame.new(s * 2.2, 2.6, 0) * CFrame.Angles(0, 0, s * math.rad(-38)), color, Enum.Material.Fabric)
	end
	snowCap(parent, Vector3.new(1.2, 0.5, 8.2), cf * CFrame.new(0, 5.2, 0))
	local lamp = part(parent, Vector3.new(0.8, 1, 0.8), cf * CFrame.new(3.6, 0.5, -4.6), WARM, Enum.Material.Neon)
	light(lamp, WARM, 12, 1)
end

-- léklyukas horgászkunyhó a jégen
local function iceHut(parent, cf: CFrame, color: Color3)
	part(parent, Vector3.new(7, 6, 6), cf * CFrame.new(0, 3, 0), color, Enum.Material.WoodPlanks, true)
	snowCap(parent, Vector3.new(7.8, 0.8, 6.8), cf * CFrame.new(0, 6.4, 0))
	local win = part(parent, Vector3.new(1.6, 1.4, 0.2), cf * CFrame.new(1.6, 3.8, -3.05), WARM, Enum.Material.Neon)
	light(win, WARM, 10, 1)
	smoke(part(parent, Vector3.new(0.8, 2.6, 0.8), cf * CFrame.new(-2.4, 7.4, 1.6), STONE, Enum.Material.Metal), 1.5)
	local hole = part(parent, Vector3.new(0.12, 3, 3), cf * CFrame.new(0, 0.07, -6) * CFrame.Angles(0, 0, math.rad(90)), rgb(20, 40, 60), Enum.Material.Glass, false, Enum.PartType.Cylinder)
	hole.Transparency = 0.1
	-- horgászbot
	part(parent, Vector3.new(0.2, 0.2, 5), cf * CFrame.new(1.2, 1.4, -5) * CFrame.Angles(math.rad(-25), 0, 0), WOOD_DARK, Enum.Material.Wood)
end

-- lámpás-oszlop a futósáv mellé
-- teljesítmény: csak minden második oszlop hordoz valódi PointLightot; a Neon lámpa mindegyiken világít
local lanternCount = 0
local function lanternPost(parent, pos: Vector3, glow: Color3)
	lanternCount += 1
	part(parent, Vector3.new(0.7, 7, 0.7), CFrame.new(pos + Vector3.new(0, 3.5, 0)), WOOD_DARK, Enum.Material.Wood, true)
	part(parent, Vector3.new(2.2, 0.4, 0.4), CFrame.new(pos + Vector3.new(0.9, 6.8, 0)), WOOD_DARK, Enum.Material.Wood)
	local lamp = part(parent, Vector3.new(1, 1.4, 1), CFrame.new(pos + Vector3.new(1.7, 5.9, 0)), glow, Enum.Material.Neon)
	if lanternCount % 2 == 1 then
		light(lamp, glow, 18, 1.5) -- kicsit nagyobb hatótáv, hogy a ritkítás ne látsszon
	end
	snowCap(parent, Vector3.new(0.9, 0.3, 0.9), CFrame.new(pos + Vector3.new(0, 7.15, 0)))
end

-- nyúl: kis modell, ugrálva bóklászik a kiindulópontja körül
local rabbits = {}
local function rabbit(parent, pos: Vector3, rng: Random)
	local m = Instance.new("Model")
	m.Name = "Rabbit"
	local fur = rng:NextNumber() < 0.5 and rgb(236, 236, 240) or rgb(150, 120, 96)
	local body = part(m, Vector3.new(1.6, 1.4, 2), CFrame.new(pos + Vector3.new(0, 0.7, 0)), fur, Enum.Material.Fabric, false, Enum.PartType.Ball)
	part(m, Vector3.new(1.1, 1.1, 1.1), body.CFrame * CFrame.new(0, 0.5, -1), fur, Enum.Material.Fabric, false, Enum.PartType.Ball)
	for _, s in ipairs({ -1, 1 }) do
		part(m, Vector3.new(0.25, 1.1, 0.45), body.CFrame * CFrame.new(s * 0.25, 1.4, -1) * CFrame.Angles(0, 0, s * math.rad(12)), fur, Enum.Material.Fabric)
	end
	part(m, Vector3.new(0.6, 0.6, 0.6), body.CFrame * CFrame.new(0, 0.2, 1), SNOW, Enum.Material.Fabric, false, Enum.PartType.Ball)
	m.PrimaryPart = body
	m.Parent = parent
	table.insert(rabbits, { m = m, home = pos, pos = pos, rng = Random.new(rng:NextInteger(1, 1e6)) })
end

local function runRabbits()
	task.spawn(function()
		while true do
			for _, r in ipairs(rabbits) do
				if r.m.Parent and r.rng:NextNumber() < 0.5 then
					-- egy ugrás: 3 lépésben fel-le ív
					local target = r.home + Vector3.new(r.rng:NextNumber(-12, 12), 0, r.rng:NextNumber(-12, 12))
					local from = r.pos
					local look = CFrame.lookAt(from, Vector3.new(target.X, from.Y, target.Z))
					task.spawn(function()
						for i = 1, 6 do
							local t = i / 6
							local p = from:Lerp(target, t) + Vector3.new(0, math.sin(t * math.pi) * 1.6, 0)
							r.m:PivotTo(look.Rotation + p + Vector3.new(0, 0.7, 0))
							task.wait(0.05)
						end
					end)
					r.pos = target
				end
			end
			task.wait(1.6)
		end
	end)
end

-- Hegyi erdő ---------------------------------------------------------------------------------------------------------
local function mountainForest(parent)
	local f = Instance.new("Folder")
	f.Name = "MountainForest"
	f.Parent = parent
	local rng = Random.new(4711)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { workspace.Terrain }
	local n = 0
	for si, s in ipairs(Mountains.Segments()) do
		local a = Vector3.new(s[1], 0, s[2])
		local b = Vector3.new(s[3], 0, s[4])
		local out = Vector3.new(s[5], 0, s[6])
		local len = (b - a).Magnitude
		local dir = (b - a).Unit
		for d = 10, len - 10, 22 do
			for _, depth in ipairs({ 30, 62, 100, 140 }) do
				if rng:NextNumber() < 0.55 then
					local p = a + dir * (d + rng:NextNumber(-8, 8)) + out * (depth + rng:NextNumber(-10, 10))
					local hit = workspace:Raycast(Vector3.new(p.X, 400, p.Z), Vector3.new(0, -500, 0), params)
					if hit and hit.Position.Y > 10 and hit.Normal.Y > 0.6 and (hit.Material == Enum.Material.Snow or hit.Material == Enum.Material.Rock) then
						local roll = rng:NextNumber()
						local pos = hit.Position - Vector3.new(0, 1.2, 0)
						if roll < 0.78 then
							prop(f, "SnowyRedwood", rng:NextNumber(42, 82), pos, rng:NextNumber(0, 360))
						elseif roll < 0.92 then
							prop(f, "SnowyBoulder", rng:NextNumber(8, 16), pos, rng:NextNumber(0, 360))
						else
							local h, yaw = rng:NextNumber(7, 10), rng:NextNumber(0, 360) -- az rng sorrendje maradjon
							-- a petfarmok mögötti hegyoldalon belógott a képbe → ezt az egyet kihagyjuk
							if Vector2.new(pos.X + 282, pos.Z + 285).Magnitude > 25 then
								prop(f, "SnowyLog", h, pos, yaw)
							end
						end
						n += 1
					end
				end
			end
			if n % 25 == 0 then
				task.wait()
			end
		end
		if si % 3 == 0 then
			task.wait()
		end
	end
	return n
end

-- Biome-életképek ---------------------------------------------------------------------------------------------------
-- biome-onként: mely életképek, milyen színű sátor / lámpás, bokor-szín
local THEME = {
	B1 = { scenes = { "cabin", "campfire", "bushes", "rabbits", "fence" }, glow = WARM, bush = rgb(58, 110, 58), tent = rgb(170, 60, 50) },
	B2 = { scenes = { "campfire", "tent", "cairn", "bushes", "cabin" }, glow = WARM, bush = rgb(70, 96, 60), tent = rgb(60, 110, 170) },
	B3 = { scenes = { "iceHut", "iceHut", "campfire", "cairn" }, glow = rgb(170, 220, 255), bush = rgb(60, 100, 90), tent = rgb(200, 80, 60) },
	B4 = { scenes = { "cabin", "campfire", "rabbits", "bushes", "fence", "tent" }, glow = WARM, bush = rgb(66, 92, 50), tent = rgb(120, 140, 60) },
	B5 = { scenes = { "tent", "cairn", "campfire", "cairn", "iceHut" }, glow = rgb(190, 150, 255), bush = rgb(70, 80, 100), tent = rgb(110, 70, 150) },
	-- V4 biomok (a fény a biome-paletta kiemelő színe)
	B6 = { scenes = { "cabin", "campfire", "fence", "cabin", "bushes" }, glow = rgb(220, 159, 83), bush = rgb(45, 70, 60), tent = rgb(140, 90, 50) },
	B7 = { scenes = { "iceHut", "campfire", "fence", "cabin" }, glow = rgb(244, 208, 122), bush = rgb(40, 80, 90), tent = rgb(30, 78, 106) },
	B8 = { scenes = { "tent", "cabin", "campfire", "rabbits", "fence" }, glow = rgb(232, 183, 166), bush = rgb(88, 130, 110), tent = rgb(116, 35, 66) },
	B9 = { scenes = { "bushes", "cabin", "rabbits", "bushes", "fence" }, glow = rgb(244, 229, 171), bush = rgb(42, 116, 99), tent = rgb(170, 230, 205) },
	B10 = { scenes = { "cairn", "campfire", "tent", "cairn" }, glow = rgb(111, 226, 245), bush = rgb(60, 58, 90), tent = rgb(125, 104, 210) },
	B11 = { scenes = { "iceHut", "cairn", "tent", "iceHut" }, glow = rgb(238, 185, 225), bush = rgb(128, 174, 218), tent = rgb(235, 239, 255) },
	B12 = { scenes = { "cabin", "fence", "campfire", "tent", "cabin" }, glow = rgb(255, 190, 120), bush = rgb(69, 103, 90), tent = rgb(151, 43, 53) },
	B13 = { scenes = { "tent", "cairn", "campfire", "iceHut" }, glow = rgb(255, 215, 136), bush = rgb(50, 60, 100), tent = rgb(28, 35, 83) },
	B14 = { scenes = { "bushes", "rabbits", "fence", "cabin", "bushes" }, glow = rgb(231, 153, 183), bush = rgb(95, 120, 90), tent = rgb(95, 44, 99) },
	B15 = { scenes = { "iceHut", "campfire", "cairn", "tent", "cabin" }, glow = rgb(110, 228, 213), bush = rgb(40, 80, 90), tent = rgb(22, 57, 78) },
}

local function biomeScenes(parent)
	local f = Instance.new("Folder")
	f.Name = "BiomeLife"
	f.Parent = parent
	local rng = Random.new(8128)
	-- promptok / őrök / fészkek környéke szabadon marad
	local keep = {}
	for _, d in ipairs(parent:GetDescendants()) do
		if d:IsA("ProximityPrompt") and d.Parent and d.Parent:IsA("BasePart") then
			table.insert(keep, d.Parent.Position)
		elseif (d:IsA("Model") and d.Name:match("^G%d+$")) or (d:IsA("BasePart") and (d.Name == "Pond" or d.Name == "Crystal" or d.Name == "KeepClear")) then
			table.insert(keep, d:GetPivot().Position)
		end
	end
	local function free(x, z, r)
		for _, p in ipairs(keep) do
			if (p.X - x) ^ 2 + (p.Z - z) ^ 2 < (r + 20) ^ 2 then
				return false
			end
		end
		return true
	end
	local half = (Config.Map.TrackWidth or 96) / 2
	local laneHalf = (Config.Biomes[1].Size[1] or 480) / 2
	for _, b in ipairs(Config.Biomes) do
		local theme = THEME[b.Id]
		if theme then
			local z1 = math.max(b.ZMin + 40, VILLAGE_Z[2] + 20)
			local z2 = b.Id == "B5" and math.min(b.ZMax - 40, HEIST_Z - 30) or (b.ZMax - 40)
			local cut = require(script.Parent.Style).HeistCutZ(b)
			if cut then
				z2 = math.min(z2, cut) -- a heist-fák tisztása (pl. az Óriásfa a B15 végén) szabadon marad
			end
			-- lámpások a futósáv két oldalán
			for z = z1, z2, 90 do
				for _, side in ipairs({ -1, 1 }) do
					lanternPost(f, Vector3.new(side * (half + 7), 0, z + side * 20), theme.glow)
				end
			end
			-- életképek, felváltva a két oldalon
			local scenes = theme.scenes
			local count = math.max(4, math.floor((z2 - z1) / 110))
			for i = 1, count do
				local kind = scenes[(i - 1) % #scenes + 1]
				local side = (i % 2 == 0) and 1 or -1
				local z = z1 + (z2 - z1) * (i - 0.5) / count + rng:NextNumber(-20, 20)
				local x = side * rng:NextNumber(half + 40, laneHalf - 50) -- a fal előtti nagy fák (HubDecor) sávja szabadon marad
				if free(x, z, 14) then
					local yaw = side > 0 and math.rad(90) or math.rad(-90) -- a futósáv felé néz
					local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, yaw + rng:NextNumber(-0.3, 0.3), 0)
					if kind == "cabin" then
						cabin(f, cf)
						bushes(f, (cf * CFrame.new(-12, 0, 6)).Position, rng, theme.bush)
					elseif kind == "campfire" then
						campfire(f, Vector3.new(x, 0, z), rng)
					elseif kind == "tent" then
						tent(f, cf, theme.tent)
						campfire(f, (cf * CFrame.new(0, 0, -11)).Position, rng)
					elseif kind == "cairn" then
						cairn(f, Vector3.new(x, 0, z), rng)
						cairn(f, Vector3.new(x + rng:NextNumber(-9, 9), 0, z + rng:NextNumber(6, 12)), rng)
					elseif kind == "iceHut" then
						iceHut(f, cf, theme.tent)
					elseif kind == "bushes" then
						for _ = 1, 3 do
							bushes(f, Vector3.new(x + rng:NextNumber(-14, 14), 0, z + rng:NextNumber(-14, 14)), rng, theme.bush)
						end
					elseif kind == "fence" then
						local a = Vector3.new(x - side * 12, 0, z - 14)
						fence(f, a, Vector3.new(x - side * 12, 0, z + 14))
						fence(f, Vector3.new(x - side * 12, 0, z + 14), Vector3.new(x + side * 10, 0, z + 14))
						bushes(f, Vector3.new(x, 0, z), rng, theme.bush)
					elseif kind == "rabbits" then
						for _ = 1, 3 do
							rabbit(f, Vector3.new(x + rng:NextNumber(-10, 10), 0, z + rng:NextNumber(-10, 10)), rng)
						end
					end
					table.insert(keep, Vector3.new(x, 0, z))
				end
			end
			task.wait()
		end
	end
	runRabbits()
end

function Scenery.Build(root: Instance)
	task.spawn(biomeScenes, root)
	-- a hegyi erdő a terrain-hegyek után kell (Mountains.Ensure): megvárjuk, amíg a Terrain aláírása megvan
	task.spawn(function()
		for _ = 1, 1200 do
			if Mountains.Ready then
				break
			end
			task.wait(0.5)
		end
		mountainForest(root)
	end)
end

return Scenery
