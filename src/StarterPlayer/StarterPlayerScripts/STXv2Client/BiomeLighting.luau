--!nonstrict
-- Biomonkénti fény (V4, B6–B15): ha a játékos olyan biomba ér, aminek van ["Lighting"] táblája,
-- a Lighting (és az Atmosphere) lassan átúszik annak a hangulatába; kilépéskor vissza az eredetire.
-- Csak biome-váltáskor indít tweent, így nem harcol más szkriptekkel.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("STXv2"):WaitForChild("GameConfig"))

local BiomeLighting = {}

local FADE = TweenInfo.new(2.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)

local function rgb(t)
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function biomeAt(z: number)
	for _, b in ipairs(Config.Biomes) do
		if z >= b.ZMin and z < b.ZMax then
			return b
		end
	end
	return nil
end

function BiomeLighting.Start()
	-- az eredeti (szerver által beállított) értékek
	local base = {
		ClockTime = Lighting.ClockTime,
		Brightness = Lighting.Brightness,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		FogColor = Lighting.FogColor,
		FogStart = Lighting.FogStart,
		FogEnd = Lighting.FogEnd,
	}
	local atmo = Lighting:FindFirstChildOfClass("Atmosphere")
	local atmoBase = atmo and { Color = atmo.Color, Decay = atmo.Decay } or nil
	local current = nil -- az aktív hangulat biome-azonosítója (nil = eredeti)
	local tweens = {}

	local function play(goalLighting, goalAtmo)
		for _, t in ipairs(tweens) do
			t:Cancel()
		end
		table.clear(tweens)
		local t = TweenService:Create(Lighting, FADE, goalLighting)
		t:Play()
		table.insert(tweens, t)
		if atmo and atmo.Parent and goalAtmo then
			local a = TweenService:Create(atmo, FADE, goalAtmo)
			a:Play()
			table.insert(tweens, a)
		end
	end

	local player = Players.LocalPlayer
	while true do
		task.wait(0.5)
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root then
			local b = biomeAt(root.Position.Z)
			local L = b and b.Lighting
			local want = L and b.Id or nil
			if want ~= current then
				current = want
				if L then
					local amb = L.Ambient and rgb(L.Ambient) or base.Ambient
					local fog = L.FogColor and rgb(L.FogColor) or base.FogColor
					play({
						ClockTime = L.ClockTime or base.ClockTime,
						Brightness = L.Brightness or base.Brightness,
						Ambient = amb,
						OutdoorAmbient = amb,
						FogColor = fog,
						FogStart = L.FogStart or base.FogStart,
						FogEnd = L.FogEnd or base.FogEnd,
					}, atmoBase and { Color = fog, Decay = fog:Lerp(Color3.new(0, 0, 0), 0.35) } or nil)
				else
					play(base, atmoBase)
				end
			end
		end
	end
end

return BiomeLighting
