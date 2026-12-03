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
	if not base then
		return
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
		elseif d:IsA("Model") and d.Name:match("^G%d$") then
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
	for z = 440, 4860, 70 do -- Z 215..400: vásári falu (Village.luau); 4880-tól a Great Tree Heist (Heist.luau)
		local b = Data.BiomeAtZ(z)
		local set = b and BIOME_SET[b.Id]
		if set then
			for _, side in ipairs({ -1, 1 }) do
				-- kicsi a futóút mellett, nagy a fal előtt
				for _, band in ipairs({ { set.Small, half + 18, 30, 4 }, { set.Big, 212, 15, 14 } }) do
					local x = side * (band[2] + rng:NextNumber(0, band[3]))
					local pz = z + rng:NextNumber(-25, 25)
					local hit = workspace:Raycast(Vector3.new(x, 300, pz), Vector3.new(0, -400, 0), params)
					if hit and (hit.Instance == workspace.Terrain or hit.Instance.Name:match("^B%dGround$")) and free(x, pz, band[4]) then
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

function HubDecor.Build(root: Instance)
	local f = Instance.new("Folder")
	f.Name = "HubDecor"
	f.Parent = root
	plaza(f, Vector3.new(0, 0, -60))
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
