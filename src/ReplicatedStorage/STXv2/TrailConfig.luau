--!nonstrict
-- Steal The XMas v2 – húzható trailek. Minden trail futási szorzót ad (SpeedBonus: +x a WalkSpeedhez, Speed.ApplyWalk).
-- Alapból nincs trail (a régi ingyenes "Snow" trail megszűnt).
-- A kliens (ClientFX) rajzolja minden játékosra a "Trail" attribútum alapján: többrétegű izzó szalag,
-- részecskék, fény; sebességgel nő a szélesség és a részecskeszám. Unlock: Level / Rebirth / BossKills / Robux (Style).
-- Textúrák: csak beépített rbxasset részecskék (nem kell feltöltés).
local T = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
T.Tex = {
	Spark = SPARK, Fire = FIRE, Smoke = SMOKE,
	Glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
	Cinder = "rbxasset://textures/particles/fire_sparks_main.dds",
}

-- Orbit: a kísérő fények száma, vízszintes sugara, függőleges kitérése,
-- szögsebessége, átmérője és a mögöttük húzott szalag szélessége (studban).
-- A nulla szögsebességű jégpengék kétoldalt rögzítve maradnak.
-- Step: talajon megtett lépésenkénti részecskeszám; Texture a textúra kulcsa,
-- Lift a függőleges gyorsulás. Ugyanezeket a pályákat követi a menü előnézete.

-- Colors: ColorSequence kulcspontok { idő, {r,g,b} }; Hue = true → folyamatosan szivárványosan forog
T.List = {
	{
		Id = "Frost",
		SpeedBonus = 0.03,
		Name = "Frost Streak",
		Desc = "Twin ice runners cut through a spray of blue crystals.",
		Orbit = { Count = 2, Radius = 1.05, Lift = 0.08, Speed = 0, Size = 0.13, Width = 0.48 },
		Step = { Count = 3, Texture = "Spark", Lift = -8 },
		Unlock = { Kind = "Level", Value = 3 },
		Core = { { 0, { 255, 255, 255 } }, { 1, { 120, 210, 255 } } },
		Glow = { { 0, { 140, 220, 255 } }, { 1, { 40, 90, 255 } } },
		Particle = { Tex = SPARK, Color = { 200, 240, 255 }, Rate = 18, Size = 0.6, Life = 0.9 },
		Light = { 140, 210, 255 },
	},
	{
		Id = "Candy",
		SpeedBonus = 0.05,
		Name = "Candy Cane Dash",
		Desc = "Two peppermint beads braid a red and white candy rope.",
		Orbit = { Count = 2, Radius = 0.76, Lift = 0.72, Speed = 4.5, Size = 0.28, Width = 0.34 },
		Step = { Count = 4, Texture = "Spark", Lift = -5 },
		Unlock = { Kind = "Level", Value = 10 },
		Core = { { 0, { 255, 255, 255 } }, { 0.12, { 255, 255, 255 } }, { 0.13, { 230, 30, 50 } }, { 0.25, { 230, 30, 50 } }, { 0.26, { 255, 255, 255 } }, { 0.38, { 255, 255, 255 } }, { 0.39, { 230, 30, 50 } }, { 0.51, { 230, 30, 50 } }, { 0.52, { 255, 255, 255 } }, { 0.64, { 255, 255, 255 } }, { 0.65, { 230, 30, 50 } }, { 0.77, { 230, 30, 50 } }, { 0.78, { 255, 255, 255 } }, { 1, { 255, 255, 255 } } },
		Glow = { { 0, { 255, 120, 140 } }, { 1, { 255, 60, 80 } } },
		Particle = { Tex = SPARK, Color = { 255, 90, 110 }, Rate = 14, Size = 0.5, Life = 0.8 },
		Light = { 255, 110, 130 },
	},
	{
		Id = "Aurora",
		SpeedBonus = 0.08,
		Name = "Northern Aurora",
		Desc = "Polar lanterns weave long curtains of shifting light.",
		Orbit = { Count = 3, Radius = 1.1, Lift = 0.95, Speed = 1.8, Size = 0.22, Width = 0.85 },
		Step = { Count = 3, Texture = "Glow", Lift = 3 },
		Unlock = { Kind = "Level", Value = 25 },
		Hue = true,
		Core = { { 0, { 120, 255, 200 } }, { 1, { 170, 120, 255 } } },
		Glow = { { 0, { 60, 255, 170 } }, { 0.5, { 80, 160, 255 } }, { 1, { 200, 80, 255 } } },
		Particle = { Tex = SPARK, Color = { 180, 255, 230 }, Rate = 24, Size = 0.7, Life = 1.2 },
		Light = { 120, 255, 200 },
		Long = true,
	},
	{
		Id = "Starlight",
		SpeedBonus = 0.1,
		Name = "Starlight Sleigh",
		Desc = "Three shooting stars scatter golden constellations with every stride.",
		Orbit = { Count = 3, Radius = 1.45, Lift = 0.42, Speed = 3.8, Size = 0.23, Width = 0.19 },
		Step = { Count = 7, Texture = "Spark", Lift = 1 },
		Unlock = { Kind = "Rebirth", Value = 1 },
		Core = { { 0, { 255, 255, 230 } }, { 1, { 255, 215, 120 } } },
		Glow = { { 0, { 255, 230, 140 } }, { 1, { 255, 160, 60 } } },
		Particle = { Tex = SPARK, Color = { 255, 230, 150 }, Rate = 34, Size = 0.8, Life = 1.4, Spin = true },
		Light = { 255, 220, 140 },
		Long = true,
	},
	{
		Id = "Inferno",
		SpeedBonus = 0.1,
		Name = "Krampus Inferno",
		Desc = "Rising firebrands twist through soot and showers of hot cinders.",
		Orbit = { Count = 2, Radius = 0.83, Lift = 0.94, Speed = 5.8, Size = 0.27, Width = 0.54 },
		Step = { Count = 6, Texture = "Cinder", Lift = 9 },
		Unlock = { Kind = "BossKills", Value = 1 },
		Core = { { 0, { 255, 240, 160 } }, { 0.4, { 255, 120, 30 } }, { 1, { 160, 20, 20 } } },
		Glow = { { 0, { 255, 80, 30 } }, { 1, { 60, 0, 0 } } },
		Particle = { Tex = FIRE, Color = { 255, 120, 40 }, Rate = 30, Size = 1.1, Life = 0.7 },
		Smoke = { 70, 40, 40 },
		Light = { 255, 100, 40 },
	},
	{
		Id = "Gold",
		SpeedBonus = 0.1,
		Name = "Gilded Runner",
		Desc = "Four gilded satellites spin rings of molten gold and bright sparks.",
		Orbit = { Count = 4, Radius = 1.32, Lift = 0.27, Speed = 4.5, Size = 0.3, Width = 0.28 },
		Step = { Count = 6, Texture = "Glow", Lift = 2 },
		Unlock = { Kind = "Style", Value = "GoldTrail", Product = "GoldRunnerStyle" },
		Core = { { 0, { 255, 255, 220 } }, { 1, { 255, 200, 70 } } },
		Glow = { { 0, { 255, 210, 90 } }, { 1, { 255, 130, 30 } } },
		Particle = { Tex = SPARK, Color = { 255, 215, 100 }, Rate = 40, Size = 0.9, Life = 1.2, Spin = true },
		Embers = { 255, 170, 60 },
		Light = { 255, 200, 90 },
		Long = true,
	},
	{
		Id = "Starter",
		SpeedBonus = 0.06,
		Name = "Elf Sprinter",
		Desc = "Three candy-green sparks twirl a ribbon of fresh snow and tiny gifts.",
		Orbit = { Count = 3, Radius = 1.2, Lift = 0.3, Speed = 4, Size = 0.28, Width = 0.26 },
		Step = { Count = 5, Texture = "Glow", Lift = 2 },
		Unlock = { Kind = "Style", Value = "StarterTrail", Product = "StarterPack" },
		Core = { { 0, { 240, 255, 240 } }, { 1, { 90, 220, 120 } } },
		Glow = { { 0, { 120, 240, 140 } }, { 1, { 230, 60, 70 } } },
		Particle = { Tex = SPARK, Color = { 160, 255, 170 }, Rate = 32, Size = 0.8, Life = 1.1, Spin = true },
		Embers = { 240, 80, 90 },
		Light = { 150, 255, 160 },
		Long = true,
	},
	{
		Id = "NorthPole",
		SpeedBonus = 0.15,
		Name = "North Pole Tycoon",
		Desc = "Six royal crystals orbit in an icy crown of gold and aurora light.",
		Orbit = { Count = 6, Radius = 1.5, Lift = 0.6, Speed = 3.6, Size = 0.33, Width = 0.34 },
		Step = { Count = 8, Texture = "Spark", Lift = 4 },
		Unlock = { Kind = "Style", Value = "MegaTrail", Product = "MegaPack" },
		Hue = true,
		Core = { { 0, { 255, 255, 255 } }, { 0.5, { 140, 220, 255 } }, { 1, { 255, 215, 90 } } },
		Glow = { { 0, { 120, 200, 255 } }, { 0.5, { 170, 120, 255 } }, { 1, { 255, 210, 80 } } },
		Particle = { Tex = SPARK, Color = { 210, 240, 255 }, Rate = 45, Size = 1, Life = 1.5, Spin = true },
		Embers = { 255, 210, 90 },
		Light = { 190, 230, 255 },
		Long = true,
	},
	{
		Id = "Legend",
		SpeedBonus = 0.08,
		Name = "Holiday Legend",
		Desc = "Five festive lanterns spin a garland through a rainbow of holiday stars.",
		Orbit = { Count = 5, Radius = 1.45, Lift = 0.72, Speed = 3.3, Size = 0.32, Width = 0.32 },
		Step = { Count = 8, Texture = "Spark", Lift = 4 },
		Unlock = { Kind = "Title", Value = "Holiday Legend" },
		Hue = true,
		Core = { { 0, { 255, 255, 255 } }, { 1, { 255, 220, 120 } } },
		Glow = { { 0, { 255, 60, 80 } }, { 0.5, { 80, 220, 110 } }, { 1, { 255, 210, 80 } } },
		Particle = { Tex = SPARK, Color = { 255, 255, 255 }, Rate = 40, Size = 0.9, Life = 1.5, Spin = true },
		Embers = { 255, 90, 110 },
		Light = { 255, 240, 200 },
		Long = true,
	},
	-- A füstös csúcsdíszeknél a fő részecske adja a parazsat, így marad hely a lépésszikráknak.
	{
		Id = "PeppermintComet",
		SpeedBonus = 0.1,
		Name = "Peppermint Comet",
		Desc = "Two mint-green sparks chase a cherry comet through a tail of crushed candy.",
		Orbit = { Count = 2, Radius = 1.35, Lift = 0.4, Speed = 4.7, Size = 0.26, Width = 0.34 },
		Step = { Count = 5, Texture = "Spark", Lift = -4 },
		Unlock = { Kind = "Level", Value = 40 },
		Core = {
			{ 0, { 255, 249, 234 } },
			{ 0.5, { 255, 54, 91 } },
			{ 1, { 101, 10, 57 } },
		},
		Glow = {
			{ 0, { 125, 255, 207 } },
			{ 1, { 255, 49, 87 } },
		},
		Particle = { Tex = SPARK, Color = { 172, 255, 231 }, Rate = 23, Size = 0.65, Life = 0.95, Spin = true },
		Light = { 255, 144, 164 },
		Long = true,
	},
	{
		Id = "GingerbreadRocket",
		SpeedBonus = 0.12,
		Name = "Gingerbread Rocket",
		Desc = "A vanilla flame burns through cinnamon smoke and kicks up crumbs of hot sugar.",
		Orbit = { Count = 3, Radius = 1.18, Lift = 0.64, Speed = 5.1, Size = 0.29, Width = 0.36 },
		Step = { Count = 6, Texture = "Cinder", Lift = 6 },
		Unlock = { Kind = "Level", Value = 50 },
		Core = {
			{ 0, { 255, 244, 190 } },
			{ 0.5, { 255, 173, 61 } },
			{ 1, { 146, 61, 25 } },
		},
		Glow = {
			{ 0, { 255, 233, 163 } },
			{ 0.5, { 226, 118, 38 } },
			{ 1, { 194, 74, 31 } },
		},
		Particle = { Tex = FIRE, Color = { 255, 205, 121 }, Rate = 26, Size = 0.8, Life = 0.78, Spin = true },
		Smoke = { 134, 94, 73 },
		Light = { 255, 198, 116 },
		Long = true,
	},
	{
		Id = "BlizzardVortex",
		SpeedBonus = 0.12,
		Name = "Blizzard Vortex",
		Desc = "Three blades of sleet sweep a tall spiral around a column of blue mist.",
		Orbit = { Count = 3, Radius = 1.45, Lift = 1.26, Speed = 5.6, Size = 0.31, Width = 0.52 },
		Step = { Count = 7, Texture = "Spark", Lift = -10 },
		Unlock = { Kind = "Rebirth", Value = 3 },
		Core = {
			{ 0, { 255, 255, 255 } },
			{ 0.5, { 180, 238, 255 } },
			{ 1, { 80, 125, 255 } },
		},
		Glow = {
			{ 0, { 225, 250, 255 } },
			{ 0.5, { 87, 190, 255 } },
			{ 1, { 89, 109, 232 } },
		},
		Particle = { Tex = SPARK, Color = { 221, 248, 255 }, Rate = 29, Size = 0.78, Life = 1.05, Spin = true },
		Smoke = { 166, 190, 218 },
		Light = { 209, 246, 255 },
		Long = true,
	},
	{
		Id = "MistletoeMagic",
		SpeedBonus = 0.14,
		Name = "Mistletoe Magic",
		Desc = "Four holly berries thread a green garland as golden pollen rises from each step.",
		Orbit = { Count = 4, Radius = 1.6, Lift = 0.66, Speed = 6, Size = 0.34, Width = 0.45 },
		Step = { Count = 8, Texture = "Glow", Lift = 7 },
		Unlock = { Kind = "Rebirth", Value = 6 },
		Core = {
			{ 0, { 255, 244, 170 } },
			{ 0.5, { 113, 237, 118 } },
			{ 1, { 20, 95, 68 } },
		},
		Glow = {
			{ 0, { 237, 49, 92 } },
			{ 0.33, { 57, 216, 130 } },
			{ 0.67, { 238, 66, 100 } },
			{ 1, { 62, 175, 104 } },
		},
		Particle = { Tex = T.Tex.Glow, Color = { 167, 255, 144 }, Rate = 30, Size = 0.86, Life = 1.08, Spin = true },
		Embers = { 255, 214, 104 },
		Light = { 255, 223, 136 },
		Long = true,
	},
	{
		Id = "IceDragon",
		SpeedBonus = 0.16,
		Name = "Ice Dragon",
		Desc = "Five turquoise scales coil through glacial breath and shed shards of violet ice.",
		Orbit = { Count = 5, Radius = 1.72, Lift = 1.18, Speed = 6.45, Size = 0.37, Width = 0.55 },
		Step = { Count = 10, Texture = "Spark", Lift = -7 },
		Unlock = { Kind = "Rebirth", Value = 10 },
		Core = {
			{ 0, { 237, 255, 255 } },
			{ 0.5, { 35, 230, 223 } },
			{ 1, { 71, 42, 153 } },
		},
		Glow = {
			{ 0, { 80, 255, 241 } },
			{ 0.5, { 84, 169, 255 } },
			{ 1, { 162, 129, 255 } },
		},
		Particle = { Tex = T.Tex.Cinder, Color = { 164, 255, 255 }, Rate = 33, Size = 0.94, Life = 1.16, Spin = true },
		Smoke = { 115, 155, 173 },
		Light = { 181, 166, 255 },
		Long = true,
	},
	{
		Id = "ToyFactorySparks",
		SpeedBonus = 0.14,
		Name = "Toy Factory Sparks",
		Desc = "Copper flywheels spin through cobalt exhaust while brass filings fly from your heels.",
		Orbit = { Count = 5, Radius = 1.78, Lift = 0.44, Speed = 6.8, Size = 0.38, Width = 0.53 },
		Step = { Count = 10, Texture = "Cinder", Lift = 10 },
		Unlock = { Kind = "BossKills", Value = 5 },
		Core = {
			{ 0, { 255, 243, 173 } },
			{ 0.5, { 255, 147, 56 } },
			{ 1, { 174, 65, 39 } },
		},
		Glow = {
			{ 0, { 255, 158, 67 } },
			{ 0.5, { 67, 138, 255 } },
			{ 1, { 255, 198, 98 } },
		},
		Particle = { Tex = T.Tex.Cinder, Color = { 255, 227, 162 }, Rate = 35, Size = 0.97, Life = 1.05, Spin = true },
		Smoke = { 101, 126, 168 },
		Light = { 255, 182, 92 },
		Long = true,
	},
	{
		Id = "CosmicReindeer",
		SpeedBonus = 0.18,
		Name = "Cosmic Reindeer",
		Desc = "Six stars gallop in a violet halo, scattering rose-gold stardust with each hoofbeat.",
		Orbit = { Count = 6, Radius = 1.88, Lift = 1.12, Speed = 7.15, Size = 0.41, Width = 0.62 },
		Step = { Count = 12, Texture = "Spark", Lift = 5 },
		Unlock = { Kind = "Rebirth", Value = 15 },
		Core = {
			{ 0, { 255, 240, 238 } },
			{ 0.5, { 237, 140, 211 } },
			{ 1, { 72, 54, 137 } },
		},
		Glow = {
			{ 0, { 219, 151, 255 } },
			{ 0.5, { 255, 182, 158 } },
			{ 1, { 128, 130, 255 } },
		},
		Particle = { Tex = SPARK, Color = { 255, 232, 249 }, Rate = 37, Size = 1.04, Life = 1.25, Spin = true },
		Embers = { 255, 147, 196 },
		Light = { 255, 195, 181 },
		Long = true,
	},
	{
		Id = "EternalChristmas",
		SpeedBonus = 0.2,
		Name = "Eternal Christmas",
		Desc = "Eight lanterns spin a rainbow wreath through silver smoke. Each footfall sends gold sparks skyward.",
		Orbit = { Count = 8, Radius = 2.06, Lift = 1.38, Speed = 7.85, Size = 0.46, Width = 0.74 },
		Step = { Count = 15, Texture = "Cinder", Lift = 11 },
		Unlock = { Kind = "Rebirth", Value = 20 },
		Hue = true,
		Core = {
			{ 0, { 255, 248, 220 } },
			{ 0.5, { 255, 241, 181 } },
			{ 1, { 255, 226, 237 } },
		},
		Glow = {
			{ 0, { 255, 64, 92 } },
			{ 0.33, { 67, 235, 152 } },
			{ 0.67, { 255, 206, 88 } },
			{ 1, { 239, 250, 255 } },
		},
		Particle = { Tex = T.Tex.Cinder, Color = { 255, 222, 134 }, Rate = 40, Size = 1.16, Life = 1.35, Spin = true },
		Smoke = { 180, 190, 211 },
		Light = { 255, 235, 188 },
		Long = true,
	},
}

T.ById = {}
for i, t in ipairs(T.List) do
	t.Order = i
	T.ById[t.Id] = t
end

-- profil alapján birtokolja-e (szerver és kliens is használja; kliens a state-snapshotból)
function T.Owned(t, p): boolean
	local u = t.Unlock
	if u.Kind == "Level" then
		-- a rebirth a szintet nullázza: a régi (≤25) szint-trailek megmaradnak, a magasabbakat újra el kell érni
		return (p.Level or 1) >= u.Value or ((p.Rebirths or 0) > 0 and u.Value <= 25)
	elseif u.Kind == "Rebirth" then
		return (p.Rebirths or 0) >= u.Value
	elseif u.Kind == "BossKills" then
		return ((p.Stats and p.Stats.BossKills) or p.BossKills or 0) >= u.Value
	elseif u.Kind == "Style" then
		return p.Styles ~= nil and p.Styles[u.Value] == true
	elseif u.Kind == "Title" then
		return p.Titles ~= nil and p.Titles[u.Value] == true
	end
	return false
end

-- futási bónusz szövege a menükhöz (pl. "+10% run speed")
function T.BonusText(t): string
	return t.SpeedBonus and ("+%d%% run speed"):format(math.floor(t.SpeedBonus * 100 + 0.5)) or ""
end

function T.UnlockText(t): string
	local u = t.Unlock
	if u.Kind == "Level" then
		return "Reach Level " .. u.Value
	elseif u.Kind == "Rebirth" then
		return "Rebirth " .. u.Value .. " time" .. (u.Value > 1 and "s" or "")
	elseif u.Kind == "BossKills" then
		return u.Value == 1 and "Defeat Krampus" or "Defeat Krampus " .. u.Value .. " times"
	elseif u.Kind == "Style" then
		return "Robux style"
	elseif u.Kind == "Title" then
		return "5h playtime gift"
	end
	return ""
end

function T.Seq(keys)
	local k = {}
	for _, p in ipairs(keys) do
		table.insert(k, ColorSequenceKeypoint.new(p[1], Color3.fromRGB(p[2][1], p[2][2], p[2][3])))
	end
	return ColorSequence.new(k)
end

-- Az előnézet és a világ ugyanazt a fázist és színkiosztást használja.
function T.OrbitOffset(def, index, phase)
	local o = def.Orbit
	local angle = phase + (index - 1) * 2 * math.pi / o.Count
	return Vector3.new(math.cos(angle) * o.Radius, math.sin(angle) * o.Lift, math.sin(angle) * o.Radius * 0.6)
end

function T.OrbitColor(def, index)
	if def.Id == "Candy" then
		return index == 1 and Color3.fromRGB(255, 40, 65) or Color3.new(1, 1, 1)
	end
	local keys = def.Glow
	local key = keys[1 + (index - 1) % #keys][2]
	return Color3.fromRGB(key[1], key[2], key[3])
end

return T
