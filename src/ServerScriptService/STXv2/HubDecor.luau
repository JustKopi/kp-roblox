--!nonstrict
-- Steal The XMas v2 – karácsonyi spawn/hub díszítés:
--   központi karácsonyfa-tér ajándékokkal és fényfüzérrel, cukorbot-sugárút, utcai lámpák, hóemberek,
--   a bázisok "kiskertekké" alakítása (fehér léckerítés zöld oszlopokkal, piros felső léc, cukorbot-kapu, hóval fedett bokrok).
-- Modellek: ReplicatedStorage.Models (ingyenes Creator Store elemek, scriptek eltávolítva – lásd design/MODEL_REGISTRY.md).
local Core = require(script.Parent.Core)
local RB = Core.RB

local HubDecor = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local RED, GREEN, GOLD, WHITE = rgb(220, 40, 50), rgb(30, 140, 70), rgb(255, 200, 60), rgb(250, 252, 255)

local function part(parent, size: Vector3, cf: CFrame, color: Color3, collide: boolean?, shape: Enum.PartType?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanQuery = collide == true
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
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

-- láthatatlan ütköző egy díszhez
local function collider(parent, size: Vector3, cf: CFrame)
	local c = part(parent, size, cf, WHITE, true)
	c.Transparency = 1
	c.Name = "Collider"
	return c
end

-- Store-modell elhelyezése talajszintre (pivot = talp közepe), opcionális ütközővel
local function prop(parent, id: string, height: number, pos: Vector3, yaw: number?, colSize: Vector3?)
	local m = RB.AIModel(id, height)
	if not m then
		return nil
	end
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw or 0), 0))
	m.Parent = parent
	if colSize then
		collider(m, colSize, CFrame.new(pos + Vector3.new(0, colSize.Y / 2, 0)))
	end
	return m
end

-- Központi tér: fa, ajándékok, fényfüzér-gyűrű --------------------------------------------------------
local function plaza(parent, center: Vector3)
	local f = Instance.new("Folder")
	f.Name = "Plaza"
	f.Parent = parent
	local disc = part(f, Vector3.new(0.14, 58, 58), CFrame.new(center + Vector3.new(0, 0.07, 0)) * CFrame.Angles(0, 0, math.rad(90)), RED, false, Enum.PartType.Cylinder)
	disc.Name = "PlazaRing"
	local inner = part(f, Vector3.new(0.16, 52, 52), CFrame.new(center + Vector3.new(0, 0.09, 0)) * CFrame.Angles(0, 0, math.rad(90)), WHITE, false, Enum.PartType.Cylinder)
	inner.Material = Enum.Material.Snow
	prop(f, "XmasTree", 46, center, 0, Vector3.new(9, 14, 9))
	-- fényfüzér a tér szélén
	local cols = { RED, GREEN, GOLD }
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local p = center + Vector3.new(math.cos(a) * 27.5, 0.7, math.sin(a) * 27.5)
		local b = part(f, Vector3.new(1.2, 1.2, 1.2), CFrame.new(p), cols[i % 3 + 1], false, Enum.PartType.Ball)
		b.Material = Enum.Material.Neon
		b.Name = "Bulb"
	end
	-- ajándékok a fa körül
	local rng = Random.new(2412)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
		local r = rng:NextNumber(15, 20)
		local h = rng:NextNumber(2.4, 4.2)
		local p = center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
		local g = prop(f, "Gift", h, p, rng:NextNumber(0, 360))
		if g then
			local cf, sz = g:GetBoundingBox()
			collider(g, sz, cf)
		end
	end
	-- fényes csillag-fény a fa tetején
	local glow = part(f, Vector3.new(1, 1, 1), CFrame.new(center + Vector3.new(0, 44, 0)), GOLD, false)
	glow.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 40
	light.Brightness = 2
	light.Parent = glow
end

-- Bázisok: kiskert-kerítés -----------------------------------------------------------------------------
local FENCES = { FenceBack = true, FenceLeft = true, FenceRight = true, FenceFrontL = true, FenceFrontR = true }
local function garden(plotFolder: Instance)
	local base = plotFolder:FindFirstChild("Base")
	if not base or plotFolder:FindFirstChild("Barn") then
		return -- a pajta saját díszeket kap (Barn.luau)
	end
	local deco = Instance.new("Folder")
	deco.Name = "Garden"
	deco.Parent = plotFolder
	for _, p in ipairs(base:GetChildren()) do
		if p:IsA("BasePart") and FENCES[p.Name] then
			p.Color = WHITE
			p.Material = Enum.Material.WoodPlanks
			local long = p.Size.X >= p.Size.Z and "X" or "Z"
			local len = long == "X" and p.Size.X or p.Size.Z
			local axis = long == "X" and p.CFrame.RightVector or p.CFrame.LookVector
			local top = p.Position + Vector3.new(0, p.Size.Y / 2, 0)
			-- piros felső léc
			local railSize = long == "X" and Vector3.new(len, 0.6, p.Size.Z + 0.6) or Vector3.new(p.Size.X + 0.6, 0.6, len)
			part(deco, railSize, CFrame.new(top + Vector3.new(0, 0.3, 0)), RED, false)
			-- zöld oszlopok ~10 studonként, arany gömbbel
			local n = math.max(1, math.floor(len / 10))
			for i = 0, n do
				local pos = p.Position + axis * (-len / 2 + i * len / n)
				part(deco, Vector3.new(1.4, p.Size.Y + 1.2, 1.4), CFrame.new(pos + Vector3.new(0, 0.6, 0)), GREEN, false)
				local cap = part(deco, Vector3.new(1.3, 1.3, 1.3), CFrame.new(pos + Vector3.new(0, p.Size.Y / 2 + 1.8, 0)), GOLD, false, Enum.PartType.Ball)
				cap.Material = Enum.Material.Neon
			end
		end
	end
	-- kapu: cukorbot-oszlopok a bejárat két oldalán + bokrok a hátsó kerítésnél
	local floor = base:FindFirstChild("Floor")
	if floor then
		local o = floor.CFrame
		for _, sx in ipairs({ -1, 1 }) do
			prop(deco, "CandyCane", 10, (o * CFrame.new(sx * 11.5, 0.5, -46)).Position, sx > 0 and 180 or 0, Vector3.new(1.2, 10, 1.2))
		end
		for _, lx in ipairs({ -36, -12, 12, 36 }) do
			local c = (o * CFrame.new(lx, 0.5, 40)).Position
			local bush = part(deco, Vector3.new(6, 5, 6), CFrame.new(c + Vector3.new(0, 2.2, 0)), rgb(36, 120, 62), true, Enum.PartType.Ball)
			bush.Material = Enum.Material.Grass
			bush.Name = "Bush"
			local cap = part(deco, Vector3.new(4.6, 2.2, 4.6), CFrame.new(c + Vector3.new(0, 4.4, 0)), WHITE, false, Enum.PartType.Ball)
			cap.Material = Enum.Material.Snow
		end
	end
end

-- Biome-díszek a futópálya falain kívül ------------------------------------------------------------------------
-- Ingyenes Creator Store "Winter Forest Pack" (11672205988) havas darabjai, scriptek törölve (ReplicatedStorage.Models).
-- Csak tiszta talajra kerülnek (lefelé sugár: Terrain vagy biome-talaj "B?Ground"), így nem lógnak bele falba, folyosóba vagy boss-zsebbe.
local BIOME_SET = {
	B1 = { Small = { { "SnowPile", 4, 6 }, { "TreeStump", 5, 7 } }, Big = { { "SnowyRedwood", 60, 90 } } },
	B2 = { Small = { { "SnowyBoulder", 6, 9 }, { "SnowPile", 4, 6 } }, Big = { { "SnowyRedwood", 65, 95 }, { "SnowyLog", 8, 10 } } },
	B3 = { Small = { { "SnowyBoulder", 6, 9 }, { "Iceberg", 6, 9 } }, Big = { { "Iceberg", 16, 26 }, { "SnowyRedwood", 60, 85 } } },
	B4 = { Small = { { "TreeStump", 5, 8 }, { "SnowyBoulder", 6, 9 } }, Big = { { "SnowyRedwood", 70, 100 }, { "SnowyLog", 8, 11 } } },
	B5 = { Small = { { "Iceberg", 6, 9 }, { "SnowPile", 4, 6 } }, Big = { { "Iceberg", 18, 28 }, { "SnowyRedwood", 70, 100 } } },
	-- V4 biomok
	B6 = { Small = { { "TreeStump", 5, 8 }, { "SnowyLog", 6, 8 } }, Big = { { "SnowyRedwood", 75, 105 }, { "SnowyLog", 9, 12 } } }, -- fatelep
	B7 = { Small = { { "Iceberg", 5, 8 }, { "SnowPile", 4, 6 } }, Big = { { "Iceberg", 20, 30 }, { "SnowyBoulder", 12, 16 } } }, -- kikötő
	B8 = { Small = { { "SnowPile", 4, 6 }, { "TreeStump", 5, 7 } }, Big = { { "SnowyRedwood", 60, 85 } } }, -- játékgyár
	B9 = { Small = { { "SnowyBoulder", 5, 8 }, { "TreeStump", 4, 6 } }, Big = { { "SnowyRedwood", 65, 95 } } }, -- üvegház
	B10 = { Small = { { "SnowyBoulder", 7, 11 }, { "Iceberg", 6, 9 } }, Big = { { "SnowyBoulder", 18, 28 }, { "Iceberg", 18, 26 } } }, -- kristálybánya
	B11 = { Small = { { "SnowPile", 5, 8 }, { "Iceberg", 5, 8 } }, Big = { { "Iceberg", 22, 32 } } }, -- felhőút
	B12 = { Small = { { "SnowyBoulder", 6, 9 }, { "SnowPile", 4, 6 } }, Big = { { "SnowyRedwood", 70, 100 }, { "SnowyBoulder", 14, 20 } } }, -- postavár
	B13 = { Small = { { "SnowyBoulder", 6, 10 }, { "Iceberg", 5, 8 } }, Big = { { "SnowyBoulder", 16, 24 }, { "SnowyRedwood", 70, 95 } } }, -- csillagvizsgáló
	B14 = { Small = { { "SnowPile", 4, 6 }, { "TreeStump", 5, 7 } }, Big = { { "SnowyRedwood", 65, 95 }, { "SnowyLog", 8, 10 } } }, -- rózsakert
	B15 = { Small = { { "Iceberg", 6, 10 }, { "SnowyBoulder", 6, 9 } }, Big = { { "Iceberg", 24, 34 }, { "SnowyRedwood", 75, 105 } } }, -- határvidék
}
local function biomeDecor(parent)
	local f = Instance.new("Folder")
	f.Name = "BiomeDecor"
	f.Parent = parent
	local Data = Core.Data
	local half = (Core.Config.Map.TrackWidth or 96) / 2
	local rng = Random.new(1225)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { f }
	-- fészkek / őrök / promptok környékét szabadon hagyjuk
	task.wait(2)
	local keep = {}
	local world = parent.Parent
	for _, d in ipairs(world and world:GetDescendants() or {}) do
		if d:IsA("ProximityPrompt") and d.Parent and d.Parent:IsA("BasePart") then
			table.insert(keep, d.Parent.Position)
		elseif (d:IsA("Model") and d.Name:match("^G%d+$")) or (d:IsA("BasePart") and d.Name == "KeepClear") then
			table.insert(keep, d:GetPivot().Position)
		end
	end
	local function free(x, z, r)
		for _, p in ipairs(keep) do
			local dx, dz = p.X - x, p.Z - z
			if dx * dx + dz * dz < (r + 22) ^ 2 then
				return false
			end
		end
		return true
	end
	local n = 0
	local zEnd = Core.Config.Biomes[#Core.Config.Biomes].ZMax - 30
	for z = 440, zEnd, 70 do -- Z 215..400: vásári falu (Village.luau); a B5 vége (4880+) a Great Tree Heist ligete
		local b = Data.BiomeAtZ(z)
		local set = b and BIOME_SET[b.Id]
		if b and b.Id == "B5" and z > 4860 then
			set = nil
		end
		local cut = b and require(script.Parent.Style).HeistCutZ(b)
		if cut and z > cut then
			set = nil -- a heist-fák tisztása (pl. az Óriásfa a B15 végén) szabadon marad
		end
		if set then
			for _, side in ipairs({ -1, 1 }) do
				-- kicsi a futóút mellett, nagy a fal előtt
				for _, band in ipairs({ { set.Small, half + 18, 30, 4 }, { set.Big, 212, 15, 14 } }) do
					local x = side * (band[2] + rng:NextNumber(0, band[3]))
					local pz = z + rng:NextNumber(-25, 25)
					local hit = workspace:Raycast(Vector3.new(x, 300, pz), Vector3.new(0, -400, 0), params)
					if hit and (hit.Instance == workspace.Terrain or hit.Instance.Name:match("^B%d+Ground$")) and free(x, pz, band[4]) then
						local pick = band[1][rng:NextInteger(1, #band[1])]
						local h = rng:NextNumber(pick[2], pick[3])
						local m = prop(f, pick[1], h, Vector3.new(x, hit.Position.Y, pz), rng:NextNumber(0, 360))
						if m then
							n += 1
							for _, d in ipairs(m:GetDescendants()) do
								if d:IsA("BasePart") then
									d.CanCollide = true
									d.CastShadow = h < 40
								end
							end
						end
					end
				end
			end
			if n % 20 == 0 then
				task.wait()
			end
		end
	end
	return n
end

-- Fix életképek: a déli pihenők és a nyugati étkező kívül esnek az NPC-sávokon.
local function hubLife(parent)
	local f = Instance.new("Folder")
	f.Name = "HubLife"
	f.Parent = parent
	local WOOD, DARK, WARM = rgb(150, 98, 58), rgb(94, 58, 38), rgb(255, 195, 115)
	local METAL = rgb(48, 57, 65)
	local modelParts = 0
	local function make(group, size, cf, color, material, shape)
		local p = part(group, size, cf, color, false, shape)
		p.Material = material or Enum.Material.Wood
		return p
	end
	local function snow(group, size, cf)
		local p = make(group, size, cf, WHITE, Enum.Material.Snow)
		p.MaterialVariant = "STX_WhiteSnow"
		return p
	end
	-- Az importált modellek szélessége és összesített alkatrészkerete is korlátozott.
	local function decor(id, height, pos, yaw, width)
		-- Hiányzó vagy túl részletes modell esetén kis alkatrészszámú helyettesítő.
		local function fallback()
			local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw or 0), 0)
			if id == "XmasTree" or id == "SnowyRedwood" then
				make(f, Vector3.new(2, height * 0.4, 2), cf * CFrame.new(0, height * 0.2, 0), DARK)
				for i = 0, 2 do
					local w = width * (1 - i * 0.25)
					make(f, Vector3.new(w, height * 0.45, w), cf * CFrame.new(0, height * (0.32 + i * 0.22), 0), GREEN, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
				end
			elseif id == "Gift" then
				make(f, Vector3.new(2.4, height, 2.4), cf * CFrame.new(0, height / 2, 0), RED, Enum.Material.SmoothPlastic)
				make(f, Vector3.new(0.5, height + 0.1, 2.5), cf * CFrame.new(0, height / 2, 0), GOLD, Enum.Material.SmoothPlastic)
			elseif id == "Snowman" then
				for i = 0, 2 do
					local w = 4 - i
					make(f, Vector3.new(w, w, w), cf * CFrame.new(0, 2 + i * 1.8, 0), WHITE, Enum.Material.Snow, Enum.PartType.Ball)
				end
				make(f, Vector3.new(0.5, 0.5, 1.2), cf * CFrame.new(0, 5.7, -1.3), rgb(255, 145, 40), Enum.Material.SmoothPlastic)
			elseif id == "SnowPile" then
				local p = make(f, Vector3.new(width, height * 2, width), cf, WHITE, Enum.Material.Snow, Enum.PartType.Ball)
				p.MaterialVariant = "STX_WhiteSnow"
			elseif id == "CandyCane" then
				make(f, Vector3.new(1, height, 1), cf * CFrame.new(0, height / 2, 0), WHITE, Enum.Material.SmoothPlastic)
				for y = 1, height - 1, 2 do
					make(f, Vector3.new(1.05, 0.8, 1.05), cf * CFrame.new(0, y, 0), RED, Enum.Material.SmoothPlastic)
				end
				make(f, Vector3.new(3, 1, 1), cf * CFrame.new(1, height - 0.5, 0), RED, Enum.Material.SmoothPlastic)
				make(f, Vector3.new(1, 2, 1), cf * CFrame.new(2, height - 1, 0), WHITE, Enum.Material.SmoothPlastic)
			end
		end
		local m = prop(f, id, height, pos, yaw)
		if not m then
			fallback()
			return nil
		end
		local count = 0
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") then
				count += 1
				d.Anchored = true
				d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
			end
		end
		if modelParts + count > 350 then
			m:Destroy()
			fallback()
			return nil
		end
		local _, size = m:GetBoundingBox()
		local scale = math.min(1, width / math.max(size.X, size.Z))
		if scale < 1 then
			m:ScaleTo(m:GetScale() * scale)
			m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw or 0), 0))
		end
		modelParts += count
		return m
	end
	local function light(p, range)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = WARM, range, 1.1, false
		l.Parent = p
	end
	local function lantern(group, cf)
		make(group, Vector3.new(1.7, 0.3, 1.7), cf, METAL, Enum.Material.Metal)
		local glass = make(group, Vector3.new(1.1, 1.6, 1.1), cf * CFrame.new(0, 0.9, 0), WARM, Enum.Material.Neon)
		make(group, Vector3.new(1.8, 0.4, 1.8), cf * CFrame.new(0, 1.9, 0), DARK)
		light(glass, 12)
	end
	local function bench(group, cf, width)
		make(group, Vector3.new(width, 0.7, 2.2), cf * CFrame.new(0, 2, 0), WOOD)
		make(group, Vector3.new(width, 1.8, 0.5), cf * CFrame.new(0, 3.1, 0.9), GREEN)
		for _, x in ipairs({ -width / 3, width / 3 }) do
			make(group, Vector3.new(0.8, 1.7, 1.8), cf * CFrame.new(x, 0.85, 0), DARK)
		end
	end
	local function festoon(group, a, b)
		local previous
		for i = 0, 10 do
			local t = i / 10
			local pos = a:Lerp(b, t) - Vector3.new(0, 1.7 * 4 * t * (1 - t), 0)
			if previous then
				make(group, Vector3.new(0.12, 0.12, (pos - previous).Magnitude), CFrame.lookAt((pos + previous) / 2, pos), DARK)
			end
			make(group, Vector3.new(0.65, 0.85, 0.65), CFrame.new(pos - Vector3.new(0, 0.45, 0)), ({ RED, GOLD, GREEN, WHITE })[i % 4 + 1], Enum.Material.Neon, Enum.PartType.Ball)
			previous = pos
		end
	end
	local function brazier(group, cf)
		for _, x in ipairs({ -1, 1 }) do
			make(group, Vector3.new(0.5, 2, 0.5), cf * CFrame.new(x, 1, 0), METAL, Enum.Material.Metal)
		end
		local bowl = make(group, Vector3.new(1, 3.5, 3.5), cf * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.pi / 2), METAL, Enum.Material.Metal, Enum.PartType.Cylinder)
		local fire = Instance.new("Fire")
		fire.Color, fire.SecondaryColor = rgb(255, 175, 65), RED
		fire.Size, fire.Heat = 3.5, 4
		fire.Parent = bowl
		light(bowl, 18)
	end
	local function roof(group, cf, width, depth, y, color)
		local slope = math.rad(25)
		local length = (depth / 2 + 1.5) / math.cos(slope)
		for _, side in ipairs({ -1, 1 }) do
			local rcf = cf * CFrame.new(0, y, side * (depth / 4 + 0.75)) * CFrame.Angles(side * slope, 0, 0)
			make(group, Vector3.new(width + 3, 0.9, length), rcf, color, Enum.Material.WoodPlanks)
			snow(group, Vector3.new(width + 3.3, 0.65, length + 0.2), rcf * CFrame.new(0, 0.75, 0))
		end
	end
	local function cabin(name, x, z, color)
		local m = Instance.new("Model")
		m.Name, m.Parent = name, f
		local cf = CFrame.new(x, 0, z) * CFrame.Angles(0, math.pi, 0)
		for row = 0, 5 do
			local y = 0.8 + row * 1.6
			local col = row % 2 == 0 and WOOD or DARK
			for _, side in ipairs({ -1, 1 }) do
				make(m, Vector3.new(24, 1.8, 1.8), cf * CFrame.new(0, y, side * 8), col, Enum.Material.Wood, Enum.PartType.Cylinder)
				make(m, Vector3.new(18, 1.8, 1.8), cf * CFrame.new(side * 11, y, 0) * CFrame.Angles(0, math.pi / 2, 0), col, Enum.Material.Wood, Enum.PartType.Cylinder)
			end
		end
		-- Zárt díszház: egyetlen egyszerű, láthatatlan ütköző, nincs belső játéktér.
		collider(m, Vector3.new(23, 10, 17), cf * CFrame.new(0, 5, 0))
		roof(m, cf, 24, 18, 12, color)
		-- Lépcsőzött fa oromfal a két tetővég alatti rés lezárásához.
		for _, side in ipairs({ -1, 1 }) do
			for row = 0, 2 do
				make(m, Vector3.new(1, 1.4, 14 - row * 4), cf * CFrame.new(side * 12, 10.3 + row * 1.3, 0), WOOD)
			end
		end
		make(m, Vector3.new(4, 6.7, 0.5), cf * CFrame.new(0, 3.4, -9.05), color, Enum.Material.WoodPlanks)
		make(m, Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(1.3, 3.4, -9.4), GOLD, Enum.Material.Metal, Enum.PartType.Ball)
		for _, wx in ipairs({ -6.5, 6.5 }) do
			local win = make(m, Vector3.new(4, 3.4, 0.3), cf * CFrame.new(wx, 5.2, -9.05), WARM, Enum.Material.Neon)
			make(m, Vector3.new(4.8, 0.5, 0.8), win.CFrame * CFrame.new(0, -1.9, 0), color)
			make(m, Vector3.new(4, 0.3, 0.4), win.CFrame, WHITE)
			make(m, Vector3.new(0.3, 3.4, 0.4), win.CFrame, WHITE)
			light(win, 12)
		end
		local chimney = make(m, Vector3.new(2.6, 7, 2.6), cf * CFrame.new(7, 14, 3), rgb(123, 126, 139), Enum.Material.Brick)
		snow(m, Vector3.new(3.2, 0.6, 3.2), chimney.CFrame * CFrame.new(0, 3.7, 0))
		local outlet = Instance.new("Attachment")
		outlet.Position, outlet.Parent = Vector3.new(0, 4.1, 0), chimney
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(rgb(200, 202, 212))
		smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.65), NumberSequenceKeypoint.new(1, 1) })
		smoke.Size = NumberSequence.new(1, 5)
		smoke.Lifetime, smoke.Speed, smoke.Rate = NumberRange.new(3, 5), NumberRange.new(2, 3), 2
		smoke.SpreadAngle, smoke.Parent = Vector2.new(12, 12), outlet
		bench(m, cf * CFrame.new(-7, 0, -16), 8)
		brazier(m, cf * CFrame.new(5, 0, -17))
		lantern(m, cf * CFrame.new(10, 0.3, -12))
		festoon(m, (cf * CFrame.new(-11, 10, -9.2)).Position, (cf * CFrame.new(11, 10, -9.2)).Position)
	end
	cabin("HollyWarmingCabin", -110, -615, RED)
	cabin("FirWarmingCabin", 110, -615, GREEN)

	-- Nyitott étkező: nincs dobozütköző, mind a négy oldal átjárható.
	local hut = Instance.new("Model")
	hut.Name, hut.Parent = "CocoaDiningHut", f
	local hcf = CFrame.new(-154, 0, -360)
	for _, x in ipairs({ -15, 15 }) do
		for _, z in ipairs({ -10, 10 }) do
			make(hut, Vector3.new(1.6, 12, 1.6), hcf * CFrame.new(x, 6, z), DARK)
		end
	end
	roof(hut, hcf, 32, 22, 14, GREEN)
	for _, z in ipairs({ -5, 5 }) do
		local tableCF = hcf * CFrame.new(0, 0, z)
		make(hut, Vector3.new(23, 0.8, 3.2), tableCF * CFrame.new(0, 3.6, 0), WOOD, Enum.Material.WoodPlanks)
		make(hut, Vector3.new(22, 0.08, 1), tableCF * CFrame.new(0, 4.05, 0), RED, Enum.Material.Fabric)
		for _, x in ipairs({ -8, 8 }) do
			make(hut, Vector3.new(1, 3.2, 2.5), tableCF * CFrame.new(x, 1.6, 0), DARK)
		end
		for _, side in ipairs({ -1, 1 }) do
			bench(hut, tableCF * CFrame.new(0, 0, side * 3) * CFrame.Angles(0, side > 0 and 0 or math.pi, 0), 23)
		end
		for i, x in ipairs({ -8, -3, 3, 8 }) do
			local mugCF = tableCF * CFrame.new(x, 4.6, 0)
			make(hut, Vector3.new(1, 1.1, 1), mugCF, i % 2 == 0 and GREEN or RED)
			make(hut, Vector3.new(0.8, 0.1, 0.8), mugCF * CFrame.new(0, 0.56, 0), rgb(92, 48, 26), Enum.Material.SmoothPlastic)
			make(hut, Vector3.new(0.5, 0.65, 0.35), mugCF * CFrame.new(0.7, 0, 0), WHITE)
			make(hut, Vector3.new(1.2, 0.25, 0.9), mugCF * CFrame.new(1.5, -0.4, 0), rgb(195, 125, 62), Enum.Material.SmoothPlastic)
			make(hut, Vector3.new(1, 0.08, 0.18), mugCF * CFrame.new(1.5, -0.23, 0), WHITE)
		end
	end
	for _, z in ipairs({ -10, 10 }) do
		festoon(hut, (hcf * CFrame.new(-15, 11.5, z)).Position, (hcf * CFrame.new(15, 11.5, z)).Position)
	end
	lantern(hut, hcf * CFrame.new(-14, 1, 0))
	lantern(hut, hcf * CFrame.new(14, 1, 0))

	-- Kis ünnepi szigetek a pajták és a középső sétasáv között; a keresztutak üresek.
	for _, x in ipairs({ -85, 85 }) do
		for _, z in ipairs({ -220, -100, 20, 140 }) do
			decor("XmasTree", 18, Vector3.new(x, 0, z), 0, 12)
			for i = 0, 11 do
				local a = i * math.pi / 3
				local y = 3 + i * 0.95
				local r = 5 * (1 - y / 22)
				make(f, Vector3.new(0.7, 0.7, 0.7), CFrame.new(x + math.cos(a) * r, y, z + math.sin(a) * r), ({ RED, GOLD, WHITE })[i % 3 + 1], i % 2 == 0 and Enum.Material.Neon or Enum.Material.SmoothPlastic, Enum.PartType.Ball)
			end
			for i = 0, 2 do
				decor("Gift", 2.2 + i * 0.4, Vector3.new(x - 4 + i * 3, 0, z + 8), i * 40, 3)
			end
		end
	end
	for _, x in ipairs({ -210, 210 }) do
		for _, z in ipairs({ -600, -350 }) do
			decor("SnowyRedwood", 25, Vector3.new(x, 0, z), 20, 12)
			decor("SnowPile", 2.5, Vector3.new(x + 10, 0, z + 6), 0, 6)
		end
	end
	for _, x in ipairs({ -60, 60 }) do
		decor("Snowman", 7, Vector3.new(x, 0, -605), x < 0 and 120 or -120, 6)
		decor("CandyCane", 9, Vector3.new(x, 0, -630), 0, 4)
	end
	-- Külön oszloppár a déli pihenők mellett; nem húzunk vezetéket az utak fölé.
	for _, side in ipairs({ -1, 1 }) do
		local a, b = Vector3.new(side * 146, 10, -630), Vector3.new(side * 174, 10, -630)
		for _, pos in ipairs({ a, b }) do
			make(f, Vector3.new(1.2, 10, 1.2), CFrame.new(pos - Vector3.new(0, 5, 0)), DARK)
			lantern(f, CFrame.new(pos))
		end
		festoon(f, a, b)
	end
end

-- Edzőterület: a futópad-csoport két oldalán fenyőliget, kis díszített karácsonyfa ajándékokkal,
-- cukorbotok a kapu felé, lámpák; a futópadok mögött ajándékkupacok (ütközés nélkül, nem akadályoz).
local function trainingArea(parent)
	local f = Instance.new("Folder")
	f.Name = "TrainingDecor"
	f.Parent = parent
	local rng = Random.new(1225)
	for _, sx in ipairs({ -1, 1 }) do
		-- fenyők (a régi szétszórt futópadok helyén)
		for _, t in ipairs({ { 106, -468, 20 }, { 138, -462, 28 }, { 160, -432, 24 }, { 182, -466, 30 }, { 204, -436, 26 }, { 126, -486, 22 }, { 172, -494, 24 }, { 214, -488, 28 } }) do
			prop(f, "SnowyRedwood", t[3], Vector3.new(sx * t[1], 0, t[2]), rng:NextNumber(0, 360), Vector3.new(3, t[3], 3))
		end
		-- díszített karácsonyfa ajándékokkal
		local c = Vector3.new(sx * 122, 0, -438)
		prop(f, "XmasTree", 16, c, 0, Vector3.new(5, 10, 5))
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2 + rng:NextNumber(-0.3, 0.3)
			prop(f, "Gift", rng:NextNumber(1.6, 2.6), c + Vector3.new(math.cos(a) * 6.5, 0, math.sin(a) * 6.5), rng:NextNumber(0, 360))
		end
		-- cukorbotok a kapu előtt, lámpa a csoport szélén
		for _, z in ipairs({ -404, -390 }) do
			prop(f, "CandyCane", 9, Vector3.new(sx * 90, 0, z), sx > 0 and 180 or 0, Vector3.new(1.2, 9, 1.2))
		end
		prop(f, "StreetLamp", 16, Vector3.new(sx * 92, 0, -458), sx > 0 and 90 or -90, Vector3.new(1.6, 16, 1.6))
		-- hókupacok a fák tövében
		for _, t in ipairs({ { 150, -448 }, { 194, -452 }, { 112, -452 } }) do
			prop(f, "SnowPile", rng:NextNumber(3, 4.5), Vector3.new(sx * t[1], 0, t[2]), rng:NextNumber(0, 360))
		end
	end
	-- ajándékkupacok a futópadok mögött
	for _, x in ipairs({ -66, -33, 0, 33, 66 }) do
		for i = 1, 3 do
			prop(f, "Gift", rng:NextNumber(1.4, 2.4), Vector3.new(x + rng:NextNumber(-3, 3), 0, -458 + rng:NextNumber(-2, 2)), rng:NextNumber(0, 360))
		end
	end
end

function HubDecor.Build(root: Instance)
	local f = Instance.new("Folder")
	f.Name = "HubDecor"
	f.Parent = root
	hubLife(f)
	plaza(f, Vector3.new(0, 0, -60))
	task.wait()
	trainingArea(f)
	task.wait()
	-- cukorbot-sugárút
	for z = -300, 180, 60 do
		if math.abs(z + 60) > 30 then
			for _, x in ipairs({ -40, 40 }) do
				prop(f, "CandyCane", 12, Vector3.new(x, 0, z), x > 0 and 180 or 0, Vector3.new(1.4, 12, 1.4))
			end
		end
	end
	-- utcai lámpák
	for _, z in ipairs({ -270, -150, 30, 150 }) do
		for _, x in ipairs({ -54, 54 }) do
			prop(f, "StreetLamp", 18, Vector3.new(x, 0, z), x > 0 and 90 or -90, Vector3.new(1.6, 18, 1.6))
		end
	end
	task.wait()
	-- hóemberek
	for _, p in ipairs({ { -30, -365 }, { 30, -365 }, { -100, -395 }, { 100, -395 }, { -70, 182 }, { 70, 182 }, { -235, -625 }, { 235, -625 }, { -215, -395 }, { 215, -395 } }) do
		prop(f, "Snowman", 9, Vector3.new(p[1], 0, p[2]), p[1] > 0 and -150 or 150, Vector3.new(5, 9, 5))
	end
	-- havas erdő a biome-ok mentén
	task.spawn(biomeDecor, f)
	-- kiskertek
	local plots = root:FindFirstChild("Plots")
	if plots then
		for _, pf in ipairs(plots:GetChildren()) do
			garden(pf)
		end
	end
end

return HubDecor
