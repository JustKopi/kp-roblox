--!nonstrict
-- Steal The XMas v2 – lookup indexes over GameConfig (by Id) used by server and client.
local Config = require(script.Parent:WaitForChild("GameConfig"))

local Data = { Config = Config }

local function index(list, key)
	local t = {}
	for i, row in ipairs(list) do
		t[row[key or "Id"]] = row
		row._index = i
	end
	return t
end

-- petek: a 10 AI-modellre képezve (nevek is), lásd PetLooks.luau
require(script.Parent:WaitForChild("PetLooks")).Apply(Config)

Data.Egg = index(Config.Eggs)
Data.Pet = index(Config.Pets)
Data.Biome = index(Config.Biomes)
Data.Guardian = index(Config.Guardians)
Data.Rarity = index(Config.Rarities)
Data.Mutation = index(Config.Mutations)
Data.Size = index(Config.Sizes)
Data.Launcher = index(Config.Launchers)
Data.MiniBoss = index(Config.MiniBosses)
Data.Event = index(Config.Events)
Data.Treadmill = index(Config.Treadmills)
Data.Product = index(Config.Monetization.Entries)

Data.RarityOrder = {}
for i, r in ipairs(Config.Rarities) do
	Data.RarityOrder[r.Id] = i
end

function Data.RarityColor(id: string): Color3
	local r = Data.Rarity[id]
	local c = r and r.RGB or { 255, 255, 255 }
	return Color3.fromRGB(c[1], c[2], c[3])
end

function Data.Level(xp: number): number
	return Config.LevelForXP(xp)
end

function Data.LevelRow(level: number)
	return Config.Levels[math.clamp(level, 1, #Config.Levels)]
end

-- Biome whose Z range contains z (nil = hub / south of the first gate).
function Data.BiomeAtZ(z: number)
	for _, b in ipairs(Config.Biomes) do
		if z >= b.ZMin and z < b.ZMax then
			return b
		end
	end
	return nil
end

-- Pet the egg will hatch into: chance table for UI.
function Data.EggOdds(eggId: string)
	local egg = Data.Egg[eggId]
	local total = 0
	for _, row in ipairs(egg.PetPool) do
		total += row.Weight
	end
	local out = {}
	for _, row in ipairs(egg.PetPool) do
		table.insert(out, { Pet = row.Pet, Chance = row.Weight / total })
	end
	return out
end

return Data
