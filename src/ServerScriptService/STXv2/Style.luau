--!nonstrict
-- Steal The XMas v2 – vizuális stílus-réteg (élénk Roblox-szimulátor kinézet):
-- tiszta, ködmentes égbolt, sakktáblás + stud-os talaj, magas mézeskalács falak a futófolyosó két oldalán,
-- jeges tavak / kristályok díszítésnek, és BeltAnchor a futópadokra (a mozgó szalagot a kliens rajzolja).
-- Csak kinézet: a játékmenet (zónák, kapuk, ütközők) nem itt dől el.
local Lighting = game:GetService("Lighting")

local Core = require(script.Parent.Core)
local Mountains = require(script.Parent.Mountains)
local Config = Core.Config

local Style = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- talajszínek (A = alap, B = sakktábla második szín)
local GROUND = {
	-- jeges kék, nem tiszta fehér: a világos hó nagy felületen vakít
	-- 3. elem (opcionális): beépített anyag a sima műanyag helyett; 4. elem (opcionális): MaterialVariant neve
	-- (a MaterialService-ben, a place-be mentve; az AI-generált, valósághű hó: STX_WhiteSnow)
	HubGround = { rgb(222, 230, 242), rgb(198, 212, 232), Enum.Material.Snow, "STX_WhiteSnow" },
	-- biome-talajok: természetes, enyhén havas AI-anyagok (MaterialService), sakktábla nélkül (B = nil)
	B1Ground = { rgb(236, 242, 232), nil, Enum.Material.Grass, "STX_FrostMeadow1" }, -- deres rét
	B2Ground = { rgb(226, 222, 218), nil, Enum.Material.Pebble, "STX_SnowyGravel1" }, -- havas kavicsos hágó
	B3Ground = { rgb(232, 242, 246), nil, Enum.Material.Glacier, "STX_FrozenLake" }, -- befagyott tó
	B4Ground = { rgb(240, 234, 226), nil, Enum.Material.Ground, "STX_ForestFloor" }, -- fenyves avar hóval
	B5Ground = { rgb(226, 226, 232), nil, Enum.Material.Slate, "STX_TundraStone1" }, -- tundra kőlapok zuzmóval
	KrampusArena = { rgb(150, 70, 84), rgb(122, 52, 66) },
	Platform = { rgb(226, 234, 244), rgb(204, 216, 234), Enum.Material.Snow, "STX_WhiteSnow" },
}
-- V4 biomok (B6–B15): a palettájuk első színe + a megadott talaj-anyag
for _, b in ipairs(Config.Biomes) do
	local key = b.Id .. "Ground"
	if not GROUND[key] then
		local c = (b.Palette and b.Palette[1]) or b.AmbientRGB or { 220, 230, 240 }
		local ok, mat = pcall(function()
			return Enum.Material[b.GroundMaterial or "Snow"]
		end)
		GROUND[key] = { rgb(c[1], c[2], c[3]), nil, ok and mat or Enum.Material.Snow }
	end
end
-- közös hó-kinézet a hub melletti padlókhoz (Jingle Loop, Escape Arena, Krampus-út), hogy ne legyen anyagváltás
Style.SNOW_COLOR = rgb(222, 230, 242)
Style.SNOW_VARIANT = "STX_WhiteSnow"
function Style.Snowify(p: BasePart)
	p.Material = Enum.Material.Snow
	p.MaterialVariant = Style.SNOW_VARIANT
	p.Color = Style.SNOW_COLOR
	p.TopSurface = Enum.SurfaceType.Smooth
end
local WOOD_POST, WOOD_PLANK = rgb(104, 68, 42), rgb(132, 92, 58)
local WALL_A, WALL_B = rgb(156, 98, 62), rgb(132, 80, 50)
local ICING = rgb(255, 255, 255)
local TILE = 40
local VILLAGE_Z1 = 4880 -- a pálya vége: Great Tree Heist (Heist.luau) területe
local WALL_H = 44

function Style.Lighting()
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("Atmosphere") or c:IsA("BloomEffect") or c:IsA("ColorCorrectionEffect") or c:IsA("Sky") or c:IsA("SunRaysEffect") then
			c:Destroy()
		end
	end
	-- téli égbolt: "Winter Skybox" (ingyenes Creator Store, 9515174277)
	local skyTpl = game:GetService("ReplicatedStorage"):FindFirstChild("Assets") and game:GetService("ReplicatedStorage").Assets:FindFirstChild("WinterSky")
	if skyTpl then
		skyTpl:Clone().Parent = Lighting
	end
	Lighting.ClockTime = 14
	Lighting.GeographicLatitude = 30
	-- visszafogottabb fény: a havas talaj korábban kiégett (Brightness 3 túl sok volt)
	Lighting.Brightness = 2
	Lighting.ExposureCompensation = -0.25
	Lighting.Ambient = rgb(120, 124, 140)
	Lighting.OutdoorAmbient = rgb(140, 148, 170)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000
	local atm = Instance.new("Atmosphere")
	atm.Density = 0.06
	atm.Offset = 0
	atm.Color = rgb(199, 225, 255)
	atm.Decay = rgb(120, 160, 220)
	atm.Glare = 0
	atm.Haze = 0
	atm.Parent = Lighting
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Saturation = 0.15
	cc.Contrast = 0.1
	cc.Brightness = -0.02
	cc.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.3
	bloom.Size = 24
	bloom.Threshold = 2
	bloom.Parent = Lighting
end

local function part(parent, size: Vector3, cf: CFrame, color: Color3, collide: boolean?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanQuery = collide == true
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Studs
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

-- sakktábla: az eredeti talaj marad ütközőnek (A szín, stud-os teteje), a B mezők vékony, nem ütköző lapok rajta
local function checker(parent, ground: BasePart, a: Color3, b: Color3?, mat: Enum.Material?, variant: string?)
	ground.Material = mat or Enum.Material.SmoothPlastic
	ground.MaterialVariant = variant or ""
	ground.Color = a
	ground.TopSurface = if mat then Enum.SurfaceType.Smooth else Enum.SurfaceType.Studs
	if not b then
		return 0 -- egyszínű, természetes talaj: nincs sakktábla
	end
	local top = ground.Position.Y + ground.Size.Y / 2
	local sx, sz = ground.Size.X, ground.Size.Z
	local nx, nz = math.max(1, math.floor(sx / TILE)), math.max(1, math.floor(sz / TILE))
	local tx, tz = sx / nx, sz / nz
	local x0, z0 = ground.Position.X - sx / 2, ground.Position.Z - sz / 2
	local count = 0
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			if (i + j) % 2 == 1 then
				local tile = part(parent, Vector3.new(tx, 0.1, tz), CFrame.new(x0 + (i + 0.5) * tx, top - 0.01, z0 + (j + 0.5) * tz), b)
				if mat then
					tile.Material = mat
					tile.MaterialVariant = variant or ""
					tile.TopSurface = Enum.SurfaceType.Smooth
				end
				count += 1
			end
		end
		if i % 4 == 3 then
			task.wait()
		end
	end
	return count
end

local COLLIDER_H = 160
local function invisibleWall(parent, size: Vector3, cf: CFrame)
	local w = part(parent, size, cf, WALL_A, true)
	w.Transparency = 1
	w.CastShadow = false
	w.Name = "Wall"
	return w
end

-- egy fal-szakasz a Z tengely mentén (x = belső oldal X-e, side = merre néz a folyosó felé: +1 / -1)
local function wallZ(parent, x: number, side: number, z1: number, z2: number)
	local len = z2 - z1
	if len < 1 then
		return
	end
	if len > 1000 then -- Part.Size max 2048: hosszú falat felezünk
		local mid = math.floor((z1 + z2) / 2)
		wallZ(parent, x, side, z1, mid)
		wallZ(parent, x, side, mid, z2)
		return
	end
	-- a fal helyén hegy van (Mountains.luau); maga a fal láthatatlan, magas ütköző, hogy ne lehessen felmászni
	local cx = x - side * 3
	invisibleWall(parent, Vector3.new(6, COLLIDER_H, len), CFrame.new(cx, COLLIDER_H / 2, (z1 + z2) / 2))
	Mountains.AddZ(x, side, z1, z2)
end

local function wallX(parent, z: number, side: number, x1: number, x2: number)
	local len = x2 - x1
	if len < 1 then
		return
	end
	if len > 1000 then
		local mid = math.floor((x1 + x2) / 2)
		wallX(parent, z, side, x1, mid)
		wallX(parent, z, side, mid, x2)
		return
	end
	local cz = z - side * 3
	invisibleWall(parent, Vector3.new(len, COLLIDER_H, 6), CFrame.new((x1 + x2) / 2, COLLIDER_H / 2, cz))
	Mountains.AddX(z, side, x1, x2)
end

-- Z-fal nyílásokkal (openings = { {z1, z2}, ... })
local function wallZOpen(parent, x, side, z1, z2, openings)
	table.sort(openings, function(a, b)
		return a[1] < b[1]
	end)
	local cur = z1
	for _, o in ipairs(openings) do
		wallZ(parent, x, side, cur, o[1])
		cur = o[2]
	end
	wallZ(parent, x, side, cur, z2)
end

-- fakapu egy Z-irányú fal nyílásába (x = a fal belső oldala, side mint wallZ-nél, z1..z2 = nyílás):
-- két gerendaoszlop, felső gerenda hósapkával, alul fa küszöb, ami eltakarja a két padló illesztését
local gateCount = 0
local function gateZ(parent, x: number, side: number, z1: number, z2: number)
	-- díszített íves kapu (Arches, felirat nélkül): legalább a falnál magasabb, a lábai a falba simulnak
	local Arches = require(script.Parent.Arches)
	gateCount += 1
	local cx0, width0 = x - side * 3, z2 - z1
	local sc = math.max(width0 / 98, (WALL_H + 4) / 44)
	local arch = Arches.Make(Arches.Variant(gateCount * 4), {
		Name = "WallArch",
		Width = 98 * sc,
		Lights = false,
		Lite = true,
		CFrame = CFrame.new(cx0, 0, (z1 + z2) / 2) * CFrame.Angles(0, math.rad(90), 0),
	})
	if arch then
		local plank = part(arch, Vector3.new(18, 0.3, width0 + 2), CFrame.new(cx0, 0.15, (z1 + z2) / 2), WOOD_PLANK, true)
		plank.Material = Enum.Material.WoodPlanks
		plank.TopSurface = Enum.SurfaceType.Smooth
		plank.Name = "Threshold"
		arch.Parent = parent
		return arch
	end
	local g = Instance.new("Model")
	g.Name = "WoodGate"
	local cx = x - side * 3
	local width = z2 - z1
	local postH = WALL_H + 4
	local function wood(size, cf, color, mat, collide)
		local p = part(g, size, cf, color, collide)
		p.Material = mat
		p.TopSurface = Enum.SurfaceType.Smooth
		return p
	end
	-- az oszlopok minden irányban túllógnak a falon (X: 2 stud mindkét oldalon, Z: 1.5 stud a nyílásba),
	-- így egyik lapjuk sem esik egy síkba a fal lapjaival (különben villog: z-fighting)
	for _, s in ipairs({ -1, 1 }) do
		local edge = s < 0 and z1 or z2
		local z = edge - s * 0.75 -- 6.5 vastag: 5 a falban, 1.5 a nyílásban
		wood(Vector3.new(10, postH, 6.5), CFrame.new(cx, postH / 2, z), WOOD_POST, Enum.Material.Wood, true)
		-- hósapka az oszlop tetején
		local cap = wood(Vector3.new(11, 1.4, 7.5), CFrame.new(cx, postH + 0.7, z), ICING, Enum.Material.Snow, false)
		cap.MaterialVariant = Style.SNOW_VARIANT
	end
	-- felső gerenda + hó rajta (szélesebb a falnál és a fal tetején lévő cukormáznál)
	wood(Vector3.new(10, 4, width + 8), CFrame.new(cx, postH - 3, (z1 + z2) / 2), WOOD_POST, Enum.Material.Wood, false)
	local snowTop = wood(Vector3.new(10.6, 1.2, width + 9), CFrame.new(cx, postH - 0.4, (z1 + z2) / 2), ICING, Enum.Material.Snow, false)
	snowTop.MaterialVariant = Style.SNOW_VARIANT
	-- ferde merevítők a sarkokban
	for _, s in ipairs({ -1, 1 }) do
		local zc = (z1 + z2) / 2 + s * (width / 2 - 3)
		wood(Vector3.new(3, 1.6, 9), CFrame.new(cx, postH - 7, zc) * CFrame.Angles(s * math.rad(40), 0, 0), WOOD_POST, Enum.Material.Wood, false)
	end
	-- fa küszöb (palló) a fal teljes vastagságán túl is, mindkét padló fölé benyúlva
	wood(Vector3.new(18, 0.3, width + 2), CFrame.new(cx, 0.15, (z1 + z2) / 2), WOOD_PLANK, Enum.Material.WoodPlanks, true).Name = "Threshold"
	g.Parent = parent
	return g
end

local function walls(parent)
	local laneHalf = (Config.Biomes[1].Size[1] or 480) / 2
	local zStart = Config.Biomes[1].ZMin
	local last = Config.Biomes[#Config.Biomes]
	local zEnd = last.ZMax
	local west, east = {}, {}
	for _, mz in ipairs(Config.Map.MiniBossZones) do
		local o = { mz.Position[3] - 16, mz.Position[3] + 16 }
		if mz.Position[1] < 0 then
			table.insert(west, o)
		else
			table.insert(east, o)
		end
	end
	wallZOpen(parent, -laneHalf, 1, zStart, zEnd, west)
	task.wait()
	wallZOpen(parent, laneHalf, -1, zStart, zEnd, east)
	task.wait()
	for _, o in ipairs(west) do
		gateZ(parent, -laneHalf, 1, o[1], o[2])
	end
	for _, o in ipairs(east) do
		gateZ(parent, laneHalf, -1, o[1], o[2])
	end
	wallX(parent, zEnd, -1, -laneHalf - 6, laneHalf + 6)
	-- hub (bázisok + futópadok) körül
	local hub = Config.Map.Parts[1]
	local hubHalf = hub.Size[1] / 2
	local hubZ1 = hub.Offset[3] - hub.Size[3] / 2
	local loopO = require(script.Parent.RunLoop).Opening
	local heistO = require(script.Parent.Heist).Opening
	wallZOpen(parent, -hubHalf, 1, hubZ1, zStart, { table.clone(loopO) }) -- nyílás a Jingle Loop felé
	wallZOpen(parent, hubHalf, -1, hubZ1, zStart, { { -322, -278 }, table.clone(heistO) }) -- Krampus-aréna út + Escape Arena
	gateZ(parent, -hubHalf, 1, loopO[1], loopO[2])
	gateZ(parent, hubHalf, -1, -322, -278)
	gateZ(parent, hubHalf, -1, heistO[1], heistO[2])
	wallX(parent, hubZ1, 1, -hubHalf - 6, hubHalf + 6)
	-- összekötő a hub és a keskenyebb folyosó között
	wallX(parent, zStart, -1, -hubHalf - 6, -laneHalf)
	wallX(parent, zStart, -1, laneHalf, hubHalf + 6)
end

-- zárt "zsebek": miniboss-platformok és a Krampus-aréna + sétány saját falakkal, réskitöltő padlóval,
-- így sehol nem lehet leesni / kilátni a semmibe
local function floorPatch(parent, x1, x2, z1, z2, color)
	local p = part(parent, Vector3.new(math.abs(x2 - x1), 1, math.abs(z2 - z1)), CFrame.new((x1 + x2) / 2, -0.5, (z1 + z2) / 2), color, true)
	p.Name = "FloorPatch"
	return p
end

local function pockets(parent)
	local laneHalf = (Config.Biomes[1].Size[1] or 480) / 2
	for _, mz in ipairs(Config.Map.MiniBossZones) do
		local px, pz = mz.Position[1], mz.Position[3]
		local s = px < 0 and -1 or 1
		local r = 80
		local xi, xo = px - s * r, px + s * r -- sáv felőli / külső él
		local laneOuter = s * (laneHalf + 6)
		-- összekötő folyosó padlója (a fal-nyílás teljes szélességében)
		-- fa palló-híd (a korábbi krémszínű lap helyett)
		local bridge = floorPatch(parent, math.min(xi, s * laneHalf), math.max(xi, s * laneHalf), pz - 16, pz + 16, WOOD_PLANK)
		bridge.Material = Enum.Material.WoodPlanks
		bridge.TopSurface = Enum.SurfaceType.Smooth
		-- platform falai
		wallZ(parent, xo, -s, pz - r - 6, pz + r + 6)
		wallZOpen(parent, xi, s, pz - r - 6, pz + r + 6, { { pz - 16, pz + 16 } })
		gateZ(parent, xi, s, pz - 16, pz + 16)
		wallX(parent, pz - r, 1, math.min(xi, xo) - 6, math.max(xi, xo) + 6)
		wallX(parent, pz + r, -1, math.min(xi, xo) - 6, math.max(xi, xo) + 6)
		-- folyosó falai
		local cx1, cx2 = math.min(xi, laneOuter), math.max(xi, laneOuter)
		wallX(parent, pz - 16, 1, cx1, cx2)
		wallX(parent, pz + 16, -1, cx1, cx2)
		task.wait()
	end
	-- Krampus-aréna: sétány X (z -318..-282), sétány Z (x 632..668), aréna 540..760 × 290..510
	local hubHalf = Config.Map.Parts[1].Size[1] / 2
	local snow = rgb(238, 247, 255)
	Style.Snowify(floorPatch(parent, 650, 668, -318, -300, snow)) -- sarok
	Style.Snowify(floorPatch(parent, 632, 668, 255, 292, snow)) -- híd az arénáig
	Style.Snowify(floorPatch(parent, hubHalf, hubHalf + 8, -322, -278, snow)) -- hub-fal nyílása
	wallX(parent, -318, 1, hubHalf, 674)
	wallX(parent, -282, -1, hubHalf, 632)
	wallZ(parent, 632, 1, -282, 290)
	wallZ(parent, 668, -1, -324, 290)
	wallX(parent, 290, 1, 534, 632)
	wallX(parent, 290, 1, 668, 766)
	wallX(parent, 510, -1, 534, 766)
	wallZ(parent, 540, 1, 284, 516)
	wallZ(parent, 760, -1, 284, 516)
end

-- hó-terep az egész világ alatt (csak egyszer töltjük ki; Edit-ben elmentve a place-be)
local SNOW_VERSION = 3 -- 3: V4, a pálya Z15200-ig tart
local function snowBase()
	local T = workspace.Terrain
	if T:GetAttribute("STXSnow") == SNOW_VERSION then
		return
	end
	local zEnd = Config.Biomes[#Config.Biomes].ZMax
	local x1, x2, z1, z2 = -1024, 1120, -1088, zEnd + 464
	local step = 512
	for x = x1, x2 - 1, step do
		for z = z1, z2 - 1, step do
			local sx, sz = math.min(step, x2 - x), math.min(step, z2 - z)
			-- a voxel-rácshoz igazítva (4 stud): a felszín y = -4-en, a talaj-partok alatt rejtve
			T:FillBlock(CFrame.new(x + sx / 2, 0, z + sz / 2), Vector3.new(sx, 8, sz), Enum.Material.Air)
			T:FillBlock(CFrame.new(x + sx / 2, -8, z + sz / 2), Vector3.new(sx, 8, sz), Enum.Material.Snow)
		end
		task.wait()
	end
	-- hóhegyek a falakon túl (kilátszanak a falak fölött)
	local rng = Random.new(2512)
	local function hill(x, z)
		local rad = rng:NextNumber(50, 110)
		T:FillBall(Vector3.new(x, -rad * 0.35, z), rad, Enum.Material.Snow)
	end
	for z = -1000, zEnd + 400, 140 do
		hill(rng:NextNumber(-980, -860), z)
		hill(rng:NextNumber(980, 1080), z)
	end
	for x = -900, 1000, 160 do
		hill(x, rng:NextNumber(-1040, -940))
		hill(x, rng:NextNumber(zEnd + 340, zEnd + 420))
	end
	T:SetAttribute("STXSnow", SNOW_VERSION)
end
Style.SnowBase = snowBase

-- ha a biomban heist-fa áll, ettől a Z-től a biom végéig nem kerül dísz (a fa tisztása + 30 stud), különben nil
function Style.HeistCutZ(b): number?
	for _, t in ipairs(require(script.Parent.Heist).Trees) do
		if t.Pos.Z >= b.ZMin and t.Pos.Z < b.ZMax then
			return t.Pos.Z - t.FloorR - 30
		end
	end
	return nil
end

-- díszek: jeges tavak és jégkristályok biomonként (determinisztikus elrendezés)
local function decor(parent)
	local rng = Random.new(1225)
	for bi, b in ipairs(Config.Biomes) do
		local z1, z2 = b.ZMin + 60, b.ZMax - 60
		if b.Id == "B5" then
			z2 = math.min(z2, VILLAGE_Z1 - 20) -- a B5 vége (Great Tree Heist liget) szabadon marad
		end
		local cut = Style.HeistCutZ(b)
		if cut then
			z2 = math.min(z2, cut) -- a heist-fák tisztása (pl. az Óriásfa a B15 végén) szabadon marad
		end
		if z1 < 430 then
			z1 = 430 -- a pálya eleje: vásári falu (Village.luau, Z 215..400)
		end
		-- 2 tó
		for k = 1, 2 do
			local side = (k % 2 == 0) and 1 or -1
			local x = side * rng:NextNumber(70, 92)
			local z = rng:NextNumber(z1, z2)
			local r = rng:NextNumber(14, 22)
			local pond = part(parent, Vector3.new(0.12, r * 2, r * 2), CFrame.new(x, 0.08, z) * CFrame.Angles(0, 0, math.rad(90)), rgb(90, 185, 255))
			pond.Shape = Enum.PartType.Cylinder
			pond.Material = Enum.Material.Glass
			pond.Transparency = 0.15
			pond.Name = "Pond"
			for _ = 1, 3 do
				local a = rng:NextNumber(0, math.pi * 2)
				local d = rng:NextNumber(0, r * 0.6)
				local fr = rng:NextNumber(2, 4)
				local floe = part(parent, Vector3.new(0.2, fr * 2, fr * 2), CFrame.new(x + math.cos(a) * d, 0.16, z + math.sin(a) * d) * CFrame.Angles(0, 0, math.rad(90)), rgb(235, 248, 255))
				floe.Shape = Enum.PartType.Cylinder
			end
		end
		-- 4 kristálycsoport a falak mentén
		for k = 1, 4 do
			local side = (k % 2 == 0) and 1 or -1
			local x = side * rng:NextNumber(205, 228)
			local z = rng:NextNumber(z1, z2)
			for c = 1, 3 do
				local h = rng:NextNumber(6, 14)
				local cr = part(parent, Vector3.new(2.2, h, 2.2), CFrame.new(x + rng:NextNumber(-3, 3), h / 2 - 0.5, z + rng:NextNumber(-3, 3)) * CFrame.Angles(math.rad(rng:NextNumber(-14, 14)), math.rad(rng:NextNumber(0, 90)), math.rad(rng:NextNumber(-14, 14))), rgb(150, 225, 255))
				cr.Material = Enum.Material.Glass
				cr.Transparency = 0.2
				cr.Name = "Crystal"
			end
		end
		if bi % 2 == 0 then
			task.wait()
		end
	end
end

-- futópad szalag-horgonyok (a ClientAnim rajzol rájuk mozgó szalagot)
local BELT = {
	Treadmill = { Y = 1.52, Z = 1.2, Len = 4.6, Width = 2.5 },
	PaidTreadmill = { Y = 1.34, Z = 0, Len = 6, Width = 2.5 },
}
function Style.Belts(root: Instance)
	for _, m in ipairs(root:GetDescendants()) do
		if m:IsA("Model") and m:GetAttribute("AI") and BELT[m.Name] and not m:FindFirstChild("BeltAnchor") then
			local b = BELT[m.Name]
			local a = Instance.new("Part")
			a.Name = "BeltAnchor"
			a.Anchored = true
			a.CanCollide = false
			a.CanQuery = false
			a.CanTouch = false
			a.Transparency = 1
			a.Size = Vector3.new(b.Width, 0.1, b.Len)
			a.CFrame = m:GetPivot() * CFrame.new(0, b.Y, b.Z)
			a.Parent = m
		end
	end
end

-- Ütközők: az AI-modellek (MeshPart) ütközés nélkül jönnek, ezért láthatatlan dobozokat kapnak.
-- Méretek a modell saját terében (pivot = talaj közepe, eleje -Z felé), mérve sugárvetéssel.
local COLLIDERS = {
	-- talapzat a szalag magasságáig (ezen áll a játékos) + elülső konzol
	Treadmill = {
		{ Size = { 4.6, 1.52, 7.6 }, Pos = { 0, 0.76, 0 } },
		{ Size = { 4.6, 5.4, 1.4 }, Pos = { 0, 1.52 + 2.7, -2 } },
	},
	PaidTreadmill = {
		{ Size = { 4.3, 1.34, 7.6 }, Pos = { 0, 0.67, 0 } },
	},
}
local function collider(m: Model, size, pos)
	local c = Instance.new("Part")
	c.Name = "Collider"
	c.Anchored = true
	c.CanCollide = true
	c.CanQuery = true
	c.CanTouch = false
	c.Transparency = 1
	c.Size = Vector3.new(size[1], size[2], size[3])
	c.CFrame = m:GetPivot() * CFrame.new(pos[1], pos[2], pos[3])
	c.Parent = m
end

-- doboz (cf,size) befoglaló tartománya a modell pivot-terében
local function localAABB(pivot: CFrame, cf: CFrame, size: Vector3)
	local mn, mx = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
	for _, sx in ipairs({ -0.5, 0.5 }) do
		for _, sy in ipairs({ -0.5, 0.5 }) do
			for _, sz in ipairs({ -0.5, 0.5 }) do
				local p = pivot:PointToObjectSpace(cf * Vector3.new(size.X * sx, size.Y * sy, size.Z * sz))
				mn, mx = mn:Min(p), mx:Max(p)
			end
		end
	end
	return mn, mx
end

-- Futópad-korlátok: konzol (a modell "console" részéből mérve) + két oldalkorlát; hátul nyitott a feljutáshoz.
-- Enélkül futás közben át lehetett menni a pad elején (főleg a szorzós/fizetős padokon).
local function treadmillGuards(m: Model, beltY: number)
	local pivot = m:GetPivot()
	local cf, size = m:GetBoundingBox()
	local mn, mx = localAABB(pivot, cf, size)
	local cMin, cMax
	for _, d in ipairs(m:GetDescendants()) do
		if (d:IsA("Model") or d:IsA("BasePart")) and d.Name:lower():find("console") then
			local ccf, csize
			if d:IsA("Model") then
				ccf, csize = d:GetBoundingBox()
			else
				ccf, csize = d.CFrame, d.Size
			end
			local a, b = localAABB(pivot, ccf, csize)
			cMin, cMax = cMin and cMin:Min(a) or a, cMax and cMax:Max(b) or b
		end
	end
	-- olyan magas, hogy ugrással se lehessen átjutni (JumpHeight ~7 + lábhossz)
	local top = math.max(beltY + 13, mx.Y + 5)
	if cMin and (cMax.Z - cMin.Z) > (mx.Z - mn.Z) * 0.5 then
		cMin = nil -- a "console" rész túl nagy (pl. a vázzal egyben): biztonságos alapeset
	end
	if cMin then
		-- a konzol oldalán (eleje): teljes szélességű fal a szalagtól a konzol tetejéig
		local zc = (cMin.Z + cMax.Z) / 2
		local front = zc < 0 and cMin.Z or cMax.Z
		local depth = math.max(1.2, cMax.Z - cMin.Z)
		local zMid = zc < 0 and (front + depth / 2) or (front - depth / 2)
		collider(m, { mx.X - mn.X, top - beltY, depth }, { (mn.X + mx.X) / 2, (beltY + top) / 2, zMid })
	else
		-- nincs elnevezett konzol: az elülső (-Z) végre teszünk falat
		collider(m, { mx.X - mn.X, top - beltY, 1.4 }, { (mn.X + mx.X) / 2, (beltY + top) / 2, mn.Z + 0.7 })
	end
	-- oldalkorlátok
	local railH = 3.6
	for _, x in ipairs({ mn.X - 0.3, mx.X + 0.3 }) do
		collider(m, { 0.6, railH, mx.Z - mn.Z }, { x, beltY + railH / 2, (mn.Z + mx.Z) / 2 })
	end
end
Style.TreadmillGuards = treadmillGuards

function Style.Colliders(root: Instance)
	for _, m in ipairs(root:GetDescendants()) do
		if m:IsA("Model") and m:GetAttribute("AI") and not m:GetAttribute("Anim") and not m:FindFirstChild("Collider") then
			local list = COLLIDERS[m.Name]
			if list then
				for _, c in ipairs(list) do
					collider(m, c.Size, c.Pos)
				end
				if m.Name == "PaidTreadmill" then
					treadmillGuards(m, list[1].Size[2])
				end
			elseif m.Name == "GiantEgg" then
				local _, size = m:GetBoundingBox()
				collider(m, { size.X * 0.7, size.Y * 0.9, size.Z * 0.7 }, { 0, size.Y * 0.45, 0 })
			end
		end
	end
	-- recept-alapú dísztárgyak és boltok: a látható, tömör részek legyenek szilárdak
	for _, folderName in ipairs({ "Decor" }) do -- a boltok (Stall.luau) maguk állítják az ütközést
		local f = root:FindFirstChild(folderName)
		for _, d in ipairs(f and f:GetDescendants() or {}) do
			if d:IsA("BasePart") and d.Name ~= "Root" and d.Transparency < 0.5 and d.Material ~= Enum.Material.Neon and not d:FindFirstAncestor("GiantEgg") then
				d.CanCollide = true
			end
		end
	end
end

function Style.Apply(root: Instance, terrain: Instance)
	Style.Lighting()
	local deco = Instance.new("Folder")
	deco.Name = "StyleDeco"
	deco.Parent = root
	for _, p in ipairs(terrain:GetChildren()) do
		if p:IsA("BasePart") then
			local pal = GROUND[p.Name] or (p.Name:find("Platform") and GROUND.Platform)
			if pal then
				checker(deco, p, pal[1], pal[2], pal[3], pal[4])
			elseif p.Material == Enum.Material.Glass and p.Transparency >= 0.5 then
				p.Transparency = 1 -- távoli üveg határfalak: láthatatlanok
			elseif p.Name:find("^Base") and p.Name:find("Path") then
				-- a hub lodge-ösvényei: a havas talajon feleslegesek, csak egy krémszínű lap volt
				p.Transparency = 1
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
			elseif p.Name:find("Path") then
				-- miniboss-átjárók: fa palló, a kapukhoz és a fa hídhoz illően
				p.Material = Enum.Material.WoodPlanks
				p.Color = WOOD_PLANK
				p.TopSurface = Enum.SurfaceType.Smooth
			elseif p.Name:find("ArenaWalk") then
				Style.Snowify(p)
			elseif p.Name == "RunTrack" then
				-- letaposott hó-ösvény: ugyanaz a semleges hó, mint a hubban, kicsit szürkébben
				-- (a nyomos AI-hóanyagok mind erősen kékre sikerültek, ezért nem azokat használjuk)
				p.Material = Enum.Material.Snow
				p.MaterialVariant = Style.SNOW_VARIANT
				p.Color = rgb(206, 210, 218)
				p.TopSurface = Enum.SurfaceType.Smooth
				-- félig besüllyedt hóbucka a két szélén: lágy átmenet a biome talajába (nem ütközik)
				local top = p.Position.Y + p.Size.Y / 2
				for _, s in ipairs({ -1, 1 }) do
					local bank = part(deco, Vector3.new(p.Size.Z, 3.2, 3.2), CFrame.new(p.Position.X + s * p.Size.X / 2, top - 0.9, p.Position.Z) * CFrame.Angles(0, math.rad(90), 0), Style.SNOW_COLOR)
					bank.Shape = Enum.PartType.Cylinder
					bank.Material = Enum.Material.Snow
					bank.MaterialVariant = Style.SNOW_VARIANT
					bank.TopSurface = Enum.SurfaceType.Smooth
					bank.Name = "TrackSnowBank"
				end
			end
		end
	end
	walls(deco)
	pockets(deco)
	decor(deco)
	local snowDone = false
	task.spawn(function()
		snowBase()
		snowDone = true
	end)
	Style.Belts(root)
	Style.Colliders(root)
	require(script.Parent.RunLoop).Build(root)
	require(script.Parent.Heist).Build(root) -- Tree Heist: Nagy Fa (pálya közepe) + Óriásfa (pálya vége) + Escape Arena keleten
	require(script.Parent.BiomeScenery).Build(root) -- V4: B6–B15 landmarkok + díszek (a HubDecor/Scenery előtt, hogy kikerüljék)
	require(script.Parent.HubDecor).Build(root)
	require(script.Parent.Scenery).Build(root) -- élő környezet: hegyi erdő, életképek, lámpások, nyulak
	-- hegyek a falak helyén: a hó-alap után, amikor már minden fal és padló megvan
	-- a falu padlói is beleszámítanak a hegy-aláírásba: a hegyek megvárják a falut (különben a sorrend véletlenszerű)
	local villageDone = false
	task.spawn(function()
		while not (snowDone and villageDone) do
			task.wait()
		end
		Mountains.Ensure(root)
	end)
	task.spawn(function()
		require(script.Parent.Village).Build(root)
		villageDone = true
		require(script.Parent.Life).Start(root)
	end)
end

return Style
