--!nonstrict
-- Steal The XMas v2 – húzható trailek (csak kinézet, nincs stat-bónusz).
-- A kliens (ClientFX) rajzolja minden játékosra a "Trail" attribútum alapján: többrétegű izzó szalag,
-- részecskék, fény; sebességgel nő a szélesség és a részecskeszám. Unlock: Level / Rebirth / BossKills / Robux (Style).
-- Textúrák: csak beépített rbxasset részecskék (nem kell feltöltés).
local T = {}

local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
T.Tex = { Spark = SPARK, Fire = FIRE, Smoke = SMOKE }

-- Colors: ColorSequence kulcspontok { idő, {r,g,b} }; Hue = true → folyamatosan szivárványosan forog
T.List = {
	{
		-- ingyenes alap-trail: minden új (és még nem választott) profil ezzel indul
		Id = "Snow",
		Name = "Snowdrift Dash",
		Desc = "Soft white snow streak – everyone's first trail.",
		Unlock = { Kind = "Level", Value = 1 },
		Core = { { 0, { 255, 255, 255 } }, { 1, { 210, 235, 255 } } },
		Glow = { { 0, { 230, 245, 255 } }, { 1, { 150, 200, 255 } } },
		Particle = { Tex = SPARK, Color = { 240, 250, 255 }, Rate = 16, Size = 0.55, Life = 0.9 },
		Light = { 200, 230, 255 },
	},
	{
		Id = "Frost",
		Name = "Frost Streak",
		Desc = "Icy ribbon with drifting snow sparkles.",
		Unlock = { Kind = "Level", Value = 3 },
		Core = { { 0, { 255, 255, 255 } }, { 1, { 120, 210, 255 } } },
		Glow = { { 0, { 140, 220, 255 } }, { 1, { 40, 90, 255 } } },
		Particle = { Tex = SPARK, Color = { 200, 240, 255 }, Rate = 18, Size = 0.6, Life = 0.9 },
		Light = { 140, 210, 255 },
	},
	{
		Id = "Candy",
		Name = "Candy Cane Dash",
		Desc = "Red & white peppermint stripes that swirl behind you.",
		Unlock = { Kind = "Level", Value = 10 },
		Core = { { 0, { 255, 255, 255 } }, { 0.12, { 255, 255, 255 } }, { 0.13, { 230, 30, 50 } }, { 0.25, { 230, 30, 50 } }, { 0.26, { 255, 255, 255 } }, { 0.38, { 255, 255, 255 } }, { 0.39, { 230, 30, 50 } }, { 0.51, { 230, 30, 50 } }, { 0.52, { 255, 255, 255 } }, { 0.64, { 255, 255, 255 } }, { 0.65, { 230, 30, 50 } }, { 0.77, { 230, 30, 50 } }, { 0.78, { 255, 255, 255 } }, { 1, { 255, 255, 255 } } },
		Glow = { { 0, { 255, 120, 140 } }, { 1, { 255, 60, 80 } } },
		Particle = { Tex = SPARK, Color = { 255, 90, 110 }, Rate = 14, Size = 0.5, Life = 0.8 },
		Light = { 255, 110, 130 },
	},
	{
		Id = "Aurora",
		Name = "Northern Aurora",
		Desc = "A living rainbow of polar lights.",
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
		Name = "Starlight Sleigh",
		Desc = "Golden stardust like Santa's sleigh. Rebirth reward.",
		Unlock = { Kind = "Rebirth", Value = 1 },
		Core = { { 0, { 255, 255, 230 } }, { 1, { 255, 215, 120 } } },
		Glow = { { 0, { 255, 230, 140 } }, { 1, { 255, 160, 60 } } },
		Particle = { Tex = SPARK, Color = { 255, 230, 150 }, Rate = 34, Size = 0.8, Life = 1.4, Spin = true },
		Light = { 255, 220, 140 },
		Long = true,
	},
	{
		Id = "Inferno",
		Name = "Krampus Inferno",
		Desc = "Smouldering red flames. Defeat Krampus once.",
		Unlock = { Kind = "BossKills", Value = 1 },
		Core = { { 0, { 255, 240, 160 } }, { 0.4, { 255, 120, 30 } }, { 1, { 160, 20, 20 } } },
		Glow = { { 0, { 255, 80, 30 } }, { 1, { 60, 0, 0 } } },
		Particle = { Tex = FIRE, Color = { 255, 120, 40 }, Rate = 30, Size = 1.1, Life = 0.7 },
		Smoke = { 70, 40, 40 },
		Light = { 255, 100, 40 },
	},
	{
		Id = "Gold",
		Name = "Gilded Runner",
		Desc = "Triple-layer molten gold with sparkling embers. (Robux style)",
		Unlock = { Kind = "Style", Value = "GoldTrail", Product = "GoldRunnerStyle" },
		Core = { { 0, { 255, 255, 220 } }, { 1, { 255, 200, 70 } } },
		Glow = { { 0, { 255, 210, 90 } }, { 1, { 255, 130, 30 } } },
		Particle = { Tex = SPARK, Color = { 255, 215, 100 }, Rate = 40, Size = 0.9, Life = 1.2, Spin = true },
		Embers = { 255, 170, 60 },
		Light = { 255, 200, 90 },
		Long = true,
	},
	{
		Id = "Legend",
		Name = "Holiday Legend",
		Desc = "Shimmering festive rainbow with gift sparkles. 5h playtime reward.",
		Unlock = { Kind = "Title", Value = "Holiday Legend" },
		Hue = true,
		Core = { { 0, { 255, 255, 255 } }, { 1, { 255, 220, 120 } } },
		Glow = { { 0, { 255, 60, 80 } }, { 0.5, { 80, 220, 110 } }, { 1, { 255, 210, 80 } } },
		Particle = { Tex = SPARK, Color = { 255, 255, 255 }, Rate = 40, Size = 0.9, Life = 1.5, Spin = true },
		Embers = { 255, 90, 110 },
		Light = { 255, 240, 200 },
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
		return (p.Level or 1) >= u.Value or (p.Rebirths or 0) > 0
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

function T.UnlockText(t): string
	local u = t.Unlock
	if u.Kind == "Level" then
		return "Reach Level " .. u.Value
	elseif u.Kind == "Rebirth" then
		return "Rebirth " .. u.Value .. " time" .. (u.Value > 1 and "s" or "")
	elseif u.Kind == "BossKills" then
		return "Defeat Krampus"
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

return T
