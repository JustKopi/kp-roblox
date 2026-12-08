--!nonstrict
-- Steal The XMas v2 – a petek kinézete: a 10 AI-modell (ReplicatedStorage.Models.P31..P40).
-- A régi 30 pet (P01..P30) kódból, gömbökből/kockákból épült, ezért csúnya volt. Az azonosítók
-- (és így a mentések, tojás-poolok, jövedelmek) változatlanok maradnak, de minden pet a 10 AI-faj egyikét
-- kapja: biomonként 2 faj, mindkettő 3 fokozatban (alap → "Frosted" csillámos → "Radiant" izzó).
-- Data.luau alkalmazza betöltéskor, így a nevek a UI-ban és a szerveren is egységesek.
local PetLooks = {}

-- biom → { A faj, B faj }  (Model = AI-modell neve, Name = megjelenő név)
local SPECIES = {
	B1 = { { Model = "P31", Name = "Stocking Stoat" }, { Model = "P33", Name = "Cocoa Capybara" } },
	B2 = { { Model = "P36", Name = "Carol Mole" }, { Model = "P32", Name = "Bauble Beetle" } },
	B3 = { { Model = "P35", Name = "Snowglobe Axolotl" }, { Model = "P37", Name = "Ginger Gear Gecko" } },
	B4 = { { Model = "P39", Name = "Bellforge Salamander" }, { Model = "P34", Name = "Ribbon Ray" } },
	B5 = { { Model = "P38", Name = "Aurora Narwhal" }, { Model = "P40", Name = "Wishwrap Kitsune" } },
}
PetLooks.Species = SPECIES

local TIER_PREFIX = { "", "Frosted ", "Radiant " }
-- fokozat-effektek (a kliens/szerver a modellre teszi; a textúrát nem írjuk felül)
PetLooks.Tiers = {
	[1] = nil,
	[2] = { Sparkle = Color3.fromRGB(190, 235, 255), Light = Color3.fromRGB(160, 220, 255), Brightness = 0.8 },
	[3] = { Sparkle = Color3.fromRGB(255, 220, 120), Light = Color3.fromRGB(255, 200, 90), Brightness = 1.8, Halo = true },
}

-- A Config.Pets sorrendje biomonként 6 pet; párosítás: 1→A1, 2→B1, 3→A2, 4→B2, 5→A3, 6→B3.
function PetLooks.Apply(Config)
	local seen = {}
	for _, pet in ipairs(Config.Pets) do
		local sp = SPECIES[pet.Biome]
		if sp and not pet.Model then
			local i = (seen[pet.Biome] or 0) + 1
			seen[pet.Biome] = i
			local s = sp[(i - 1) % 2 + 1]
			local tier = math.clamp(math.ceil(i / 2), 1, 3)
			pet.OldName = pet.Name
			pet.Model = s.Model
			pet.Species = s.Name
			pet.Tier = tier
			pet.Name = TIER_PREFIX[tier] .. s.Name
		end
	end
end

-- fokozat-effektek felrakása egy kész pet-modellre (szerveroldalon, a modell gyökerére)
function PetLooks.Decorate(model: Model, pet)
	if pet and pet.TreeStyle then
		-- heist-fa pet: saját fényfüzér, csillag, szikrák (TreeLook)
		return require(script.Parent.TreeLook).Decorate(model, pet.TreeStyle)
	end
	local fx = pet and PetLooks.Tiers[pet.Tier or 1]
	local root = model.PrimaryPart
	if not fx or not root then
		return
	end
	local _, size = model:GetBoundingBox()
	local a = Instance.new("Attachment")
	a.Name = "TierFX"
	a.Position = Vector3.new(0, size.Y * 0.55, 0)
	a.Parent = root
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(fx.Sparkle)
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Rate = pet.Tier == 3 and 14 or 7
	e.Speed = NumberRange.new(0.5, 1.5)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = a
	local l = Instance.new("PointLight")
	l.Color = fx.Light
	l.Brightness = fx.Brightness
	l.Range = math.max(6, size.Magnitude * 1.2)
	l.Parent = root
	if fx.Halo then
		local h = Instance.new("Part")
		h.Name = "Halo"
		h.Shape = Enum.PartType.Cylinder
		h.Material = Enum.Material.Neon
		h.Color = fx.Sparkle
		h.Transparency = 0.25
		h.Anchored = true
		h.CanCollide = false
		h.CanQuery = false
		h.CanTouch = false
		h.CastShadow = false
		local d = math.max(size.X, size.Z) * 0.55
		h.Size = Vector3.new(0.15, d, d)
		h.CFrame = root.CFrame * CFrame.new(0, size.Y + 0.6, 0) * CFrame.Angles(0, 0, math.rad(90))
		h.Parent = model
	end
end

return PetLooks
