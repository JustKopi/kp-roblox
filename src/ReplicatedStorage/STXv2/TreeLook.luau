--!nonstrict
-- Steal The XMas v2 – a heist-fák (Nagy Fa, Óriásfa) saját díszei és petjei.
-- A lopás jutalma maga a fa: egy fa alakú dísz, amiből a fa kel ki petként. Ez a modul adja
--   * a dísz receptjét (kis díszített fenyő; az első része "TreeTrunk", ezért az Ornament.Recipe nem alakítja gömbbé),
--   * a pet tartalék receptjét (ha a ReplicatedStorage.Models.XmasTree hiányzik),
--   * a pet effektjeit (villogó, színes fényfüzér, csillag a csúcson, szikrák; az Óriásfán aurora-glória).
local TreeLook = {}

-- Great: arany-zöld klasszikus fenyő. Colossal: ezüst-jeges "Everlight" fenyő aurora-díszekkel.
TreeLook.Styles = {
	Great = {
		Foliage = { 34, 120, 62 },
		FoliageTip = { 52, 150, 80 },
		Trunk = { 110, 72, 44 },
		Star = { 255, 205, 70 },
		Baubles = { { 225, 45, 55 }, { 255, 200, 60 }, { 70, 140, 255 }, { 250, 250, 255 } },
		Light = { 255, 210, 110 },
		Sparkle = { 255, 225, 130 },
		Twinkle = { { 255, 70, 70 }, { 255, 210, 80 }, { 90, 200, 255 }, { 120, 255, 140 } },
	},
	Colossal = {
		Foliage = { 196, 226, 240 },
		FoliageTip = { 236, 248, 255 },
		Trunk = { 120, 110, 130 },
		Star = { 140, 240, 255 },
		Baubles = { { 160, 120, 255 }, { 90, 230, 255 }, { 255, 140, 230 }, { 255, 255, 255 } },
		Light = { 150, 220, 255 },
		Sparkle = { 190, 240, 255 },
		Twinkle = { { 160, 120, 255 }, { 90, 230, 255 }, { 255, 140, 230 }, { 140, 255, 200 } },
		Halo = true,
	},
}

local function part(name, shape, size, rgb, material, offset, rotation)
	return {
		Name = name,
		Shape = shape,
		Size = size,
		RGB = rgb,
		Material = material,
		Offset = offset,
		Rotation = rotation or { 0, 0, 0 },
		Transparency = 0,
		CanCollide = false,
	}
end

-- Egy kis díszített fenyő (talp = 0, kb. 6.6 stud magas): törzs, cserép, 3 lomb-szint, gömbök, csillag.
function TreeLook.Recipe(styleId: string)
	local st = TreeLook.Styles[styleId] or TreeLook.Styles.Great
	local out = {
		part("TreeTrunk", "Cylinder", { 1.2, 0.8, 0.8 }, st.Trunk, "Wood", { 0, 1.0, 0 }, { 0, 0, 90 }),
		part("Pot", "Cylinder", { 0.8, 2.2, 2.2 }, { 200, 40, 50 }, "SmoothPlastic", { 0, 0.4, 0 }, { 0, 0, 90 }),
		part("PotBand", "Cylinder", { 0.25, 2.35, 2.35 }, st.Star, "Metal", { 0, 0.7, 0 }, { 0, 0, 90 }),
	}
	-- lomb: lapított gömbök egymáson, felfelé szűkülve
	local tiers = { { 4.2, 1.9, 2.2 }, { 3.3, 1.7, 3.5 }, { 2.3, 1.5, 4.7 } }
	for i, t in ipairs(tiers) do
		table.insert(out, part("Foliage" .. i, "Ball", { t[1], t[2], t[1] }, i == 3 and st.FoliageTip or st.Foliage, "Grass", { 0, t[3], 0 }))
	end
	table.insert(out, part("FoliageTop", "Ball", { 1.2, 1.4, 1.2 }, st.FoliageTip, "Grass", { 0, 5.6, 0 }))
	-- gömbdíszek a lomb szélén
	local ring = { { 1.95, 2.1, 6 }, { 1.5, 3.4, 5 }, { 1.05, 4.6, 4 } }
	local k = 0
	for ri, r in ipairs(ring) do
		for j = 0, r[3] - 1 do
			k += 1
			local a = (j / r[3]) * math.pi * 2 + ri * 0.6
			local col = st.Baubles[(k - 1) % #st.Baubles + 1]
			table.insert(out, part("Bauble" .. k, "Ball", { 0.5, 0.5, 0.5 }, col, "Neon", { math.cos(a) * r[1], r[2], math.sin(a) * r[1] }))
		end
	end
	-- csillag: két elforgatott kocka
	table.insert(out, part("Star", "Block", { 0.9, 0.9, 0.3 }, st.Star, "Neon", { 0, 6.5, 0 }, { 0, 0, 45 }))
	table.insert(out, part("Star2", "Block", { 0.9, 0.9, 0.3 }, st.Star, "Neon", { 0, 6.5, 0 }, { 0, 0, 0 }))
	return out
end

local function c3(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end

-- Pet-effektek a kész modellre (szerveroldalon): csillag + fény a csúcson, villogó fényfüzér-izzók
-- (a színük véletlen, így minden fa-pet kicsit más), szikrák; az Óriásfán aurora-glória.
function TreeLook.Decorate(model: Model, styleId: string)
	local st = TreeLook.Styles[styleId] or TreeLook.Styles.Great
	local root = model.PrimaryPart
	if not root then
		return
	end
	local cf, size = model:GetBoundingBox()
	local base = root.CFrame
	local top = cf.Position.Y + size.Y / 2 - base.Position.Y
	local rng = Random.new()
	local function fxPart(name, shape, sz, color, at)
		local p = Instance.new("Part")
		p.Name = name
		p.Shape = shape
		p.Size = sz
		p.Color = color
		p.Material = Enum.Material.Neon
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.CFrame = at
		p.Parent = model
		return p
	end
	-- csillag a csúcson
	local starSize = math.max(0.5, size.Y * 0.12)
	local star = fxPart("TreeStar", Enum.PartType.Block, Vector3.new(starSize, starSize, starSize * 0.35), c3(st.Star), base * CFrame.new(0, top + starSize * 0.4, 0) * CFrame.Angles(0, 0, math.rad(45)))
	local l = Instance.new("PointLight")
	l.Color = c3(st.Light)
	l.Brightness = 1.6
	l.Range = math.max(8, size.Y * 2.2)
	l.Parent = star
	-- fényfüzér-izzók spirálban a lomb körül (véletlen színpaletta-eltolás)
	local shift = rng:NextInteger(0, #st.Twinkle - 1)
	local n = 10
	local radius = math.max(size.X, size.Z) * 0.42
	for i = 1, n do
		local h = i / (n + 1)
		local a = h * math.pi * 5 + rng:NextNumber(-0.2, 0.2)
		local r = radius * (1 - h * 0.8)
		local col = st.Twinkle[(i + shift) % #st.Twinkle + 1]
		fxPart("TwinkleBulb", Enum.PartType.Ball, Vector3.new(1, 1, 1) * math.max(0.25, size.Y * 0.05), c3(col), base * CFrame.new(math.cos(a) * r, top * (0.2 + h * 0.7), math.sin(a) * r))
	end
	-- szikrák
	local att = Instance.new("Attachment")
	att.Name = "TreeFX"
	att.Position = Vector3.new(0, top * 0.55, 0)
	att.Parent = root
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(c3(st.Sparkle))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.8, 1.6)
	e.Rate = 10
	e.Speed = NumberRange.new(0.4, 1.4)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = att
	if st.Halo then
		local d = math.max(size.X, size.Z) * 0.7
		local h = fxPart("Halo", Enum.PartType.Cylinder, Vector3.new(0.15, d, d), c3(st.Twinkle[1]), base * CFrame.new(0, top + starSize + 0.4, 0) * CFrame.Angles(0, 0, math.rad(90)))
		h.Transparency = 0.3
	end
end

return TreeLook
