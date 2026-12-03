--!nonstrict
-- Steal The XMas v2 – vizuális stílus-réteg (élénk Roblox-szimulátor kinézet):
-- tiszta, ködmentes égbolt, sakktáblás + stud-os talaj, magas mézeskalács falak a futófolyosó két oldalán,
-- jeges tavak / kristályok díszítésnek, és BeltAnchor a futópadokra (a mozgó szalagot a kliens rajzolja).
-- Csak kinézet: a játékmenet (zónák, kapuk, ütközők) nem itt dől el.
local Lighting = game:GetService("Lighting")

local Core = require(script.Parent.Core)
local Config = Core.Config

local Style = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

-- talajszínek (A = alap, B = sakktábla második szín)
local GROUND = {
	HubGround = { rgb(232, 242, 255), rgb(196, 220, 248) },
	B1Ground = { rgb(104, 196, 78), rgb(86, 176, 64) },
	B2Ground = { rgb(255, 238, 238), rgb(240, 104, 116) },
	B3Ground = { rgb(172, 226, 255), rgb(142, 206, 250) },
	B4Ground = { rgb(224, 172, 112), rgb(202, 148, 92) },
	B5Ground = { rgb(198, 174, 255), rgb(172, 148, 242) },
	KrampusArena = { rgb(150, 70, 84), rgb(122, 52, 66) },
	Platform = { rgb(240, 248, 255), rgb(218, 234, 252) },
}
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
	Lighting.Brightness = 3
	Lighting.Ambient = rgb(140, 140, 150)
	Lighting.OutdoorAmbient = rgb(175, 175, 185)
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
	cc.Saturation = 0.1
	cc.Contrast = 0.08
	cc.Brightness = 0.02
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
local function checker(parent, ground: BasePart, a: Color3, b: Color3)
	ground.Material = Enum.Material.SmoothPlastic
	ground.Color = a
	ground.TopSurface = Enum.SurfaceType.Studs
	local top = ground.Position.Y + ground.Size.Y / 2
	local sx, sz = ground.Size.X, ground.Size.Z
	local nx, nz = math.max(1, math.floor(sx / TILE)), math.max(1, math.floor(sz / TILE))
	local tx, tz = sx / nx, sz / nz
	local x0, z0 = ground.Position.X - sx / 2, ground.Position.Z - sz / 2
	local count = 0
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			if (i + j) % 2 == 1 then
				part(parent, Vector3.new(tx, 0.1, tz), CFrame.new(x0 + (i + 0.5) * tx, top - 0.01, z0 + (j + 0.5) * tz), b)
				count += 1
			end
		end
		if i % 4 == 3 then
			task.wait()
		end
	end
	return count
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
	local cx = x - side * 3
	local w = part(parent, Vector3.new(6, WALL_H, len), CFrame.new(cx, WALL_H / 2, (z1 + z2) / 2), WALL_A, true)
	w.LeftSurface = Enum.SurfaceType.Studs
	w.RightSurface = Enum.SurfaceType.Studs
	w.Name = "Wall"
	-- sakktábla panelek a belső oldalon
	local cols = math.max(1, math.floor(len / (WALL_H / 2)))
	local pw = len / cols
	local ph = WALL_H / 2
	for i = 0, cols - 1 do
		for r = 0, 1 do
			if (i + r) % 2 == 1 then
				local p = part(parent, Vector3.new(0.2, ph, pw), CFrame.new(x + side * 0.05, (r + 0.5) * ph, z1 + (i + 0.5) * pw), WALL_B)
				p.LeftSurface = Enum.SurfaceType.Studs
				p.RightSurface = Enum.SurfaceType.Studs
			end
		end
	end
	-- fehér "cukormáz" a fal tetején
	part(parent, Vector3.new(8, 2.4, len), CFrame.new(cx, WALL_H + 1.2, (z1 + z2) / 2), ICING)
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
	local w = part(parent, Vector3.new(len, WALL_H, 6), CFrame.new((x1 + x2) / 2, WALL_H / 2, cz), WALL_A, true)
	w.FrontSurface = Enum.SurfaceType.Studs
	w.BackSurface = Enum.SurfaceType.Studs
	w.Name = "Wall"
	local cols = math.max(1, math.floor(len / (WALL_H / 2)))
	local pw = len / cols
	local ph = WALL_H / 2
	for i = 0, cols - 1 do
		for r = 0, 1 do
			if (i + r) % 2 == 1 then
				part(parent, Vector3.new(pw, ph, 0.2), CFrame.new(x1 + (i + 0.5) * pw, (r + 0.5) * ph, z + side * 0.05), WALL_B)
			end
		end
	end
	part(parent, Vector3.new(len, 2.4, 8), CFrame.new((x1 + x2) / 2, WALL_H + 1.2, cz), ICING)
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
	wallX(parent, zEnd, -1, -laneHalf - 6, laneHalf + 6)
	-- hub (bázisok + futópadok) körül
	local hub = Config.Map.Parts[1]
	local hubHalf = hub.Size[1] / 2
	local hubZ1 = hub.Offset[3] - hub.Size[3] / 2
	wallZOpen(parent, -hubHalf, 1, hubZ1, zStart, { table.clone(require(script.Parent.RunLoop).Opening) }) -- nyílás a Jingle Loop felé
	wallZOpen(parent, hubHalf, -1, hubZ1, zStart, { { -322, -278 }, table.clone(require(script.Parent.Heist).Opening) }) -- Krampus-aréna út + Escape Arena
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
		floorPatch(parent, math.min(xi, s * laneHalf), math.max(xi, s * laneHalf), pz - 16, pz + 16, rgb(255, 235, 201))
		-- platform falai
		wallZ(parent, xo, -s, pz - r - 6, pz + r + 6)
		wallZOpen(parent, xi, s, pz - r - 6, pz + r + 6, { { pz - 16, pz + 16 } })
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
	floorPatch(parent, 650, 668, -318, -300, snow) -- sarok
	floorPatch(parent, 632, 668, 255, 292, snow) -- híd az arénáig
	floorPatch(parent, hubHalf, hubHalf + 8, -322, -278, snow) -- hub-fal nyílása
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
local SNOW_VERSION = 2
local function snowBase()
	local T = workspace.Terrain
	if T:GetAttribute("STXSnow") == SNOW_VERSION then
		return
	end
	local x1, x2, z1, z2 = -1024, 1120, -1088, 5664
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
	for z = -1000, 5600, 140 do
		hill(rng:NextNumber(-980, -860), z)
		hill(rng:NextNumber(980, 1080), z)
	end
	for x = -900, 1000, 160 do
		hill(x, rng:NextNumber(-1040, -940))
		hill(x, rng:NextNumber(5540, 5620))
	end
	T:SetAttribute("STXSnow", SNOW_VERSION)
end
Style.SnowBase = snowBase

-- díszek: jeges tavak és jégkristályok biomonként (determinisztikus elrendezés)
local function decor(parent)
	local rng = Random.new(1225)
	for bi, b in ipairs(Config.Biomes) do
		local z1, z2 = b.ZMin + 60, math.min(b.ZMax - 60, VILLAGE_Z1 - 20) -- a pálya vége (Great Tree Heist) szabadon marad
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
	for _, folderName in ipairs({ "Decor", "Shops" }) do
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
				checker(deco, p, pal[1], pal[2])
			elseif p.Material == Enum.Material.Glass and p.Transparency >= 0.5 then
				p.Transparency = 1 -- távoli üveg határfalak: láthatatlanok
			elseif p.Name:find("Path") or p.Name == "RunTrack" or p.Name:find("ArenaWalk") then
				p.TopSurface = Enum.SurfaceType.Studs
				p.Material = Enum.Material.SmoothPlastic
			end
		end
	end
	walls(deco)
	pockets(deco)
	decor(deco)
	task.spawn(snowBase)
	Style.Belts(root)
	Style.Colliders(root)
	require(script.Parent.RunLoop).Build(root)
	require(script.Parent.Heist).Build(root) -- Great Tree Heist: liget a pálya végén + Escape Arena keleten
	require(script.Parent.HubDecor).Build(root)
	task.spawn(function()
		require(script.Parent.Village).Build(root)
		require(script.Parent.Life).Start(root)
	end)
end

return Style
