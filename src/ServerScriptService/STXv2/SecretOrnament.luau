--!nonstrict
-- Steal The XMas v2 – Secret Ornament (2026-12-07): every 10 minutes a Secret Ornament lands next to a random
-- nest, at xx:30 a MEGA one. Later biomes are picked less often but drop their rarest ornament.
local RunService = game:GetService("RunService")

local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Eggs = require(script.Parent.Eggs)
local Config, Data = Core.Config, Core.Data
local SO = Config.SecretOrnament

local Secret = {}

local function try(mega: boolean)
	local ok, err = pcall(Secret.Spawn, mega)
	if not ok then
		warn("[STXv2] secret ornament", err)
	end
end

-- a biom legritkább díszfajtája
function Secret.RarestEgg(bi: number)
	local best, br
	for _, e in ipairs(Config.Eggs) do
		if e.Biome == "B" .. bi and e.SpawnWeight > 0 then -- a heist-fák díszei (SpawnWeight 0) kimaradnak
			local r = Data.RarityOrder[e.Rarity] or 0
			if not best or r >= br then
				best, br = e, r
			end
		end
	end
	return best
end

local function pickBiome(): number
	local rows = {}
	for i, b in ipairs(Config.Biomes) do
		if b.Nests and #b.Nests > 0 and Secret.RarestEgg(i) then
			table.insert(rows, { Id = i, Weight = SO.BiomeDecay ^ (i - 1) })
		end
	end
	return Config.WeightedPick(rows, Core.Rng:NextNumber()).Id
end

function Secret.Spawn(mega: boolean?)
	local bi = pickBiome()
	local biome = Config.Biomes[bi]
	local nests = {}
	for _, n in ipairs(World.Nests) do
		if n.Biome == biome then
			table.insert(nests, n)
		end
	end
	local nest = nests[Core.Rng:NextInteger(1, #nests)]
	local a = Core.Rng:NextNumber(0, 2 * math.pi)
	local d = Core.Rng:NextNumber(SO.OffsetStuds[1], SO.OffsetStuds[2])
	local pos = nest.Position + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d)
	local egg = Secret.RarestEgg(bi)
	local opts = mega and { MutationId = SO.MegaMutation, SizeId = SO.MegaSize } or { MutationWeights = SO.MutationWeights, SizeId = SO.Size }
	local info = Eggs.Roll(egg.Id, opts)
	info.Secret = mega and "Mega" or "Secret"
	Eggs.SpawnLoose(info, pos, "Secret", mega and SO.MegaTTLSeconds or SO.TTLSeconds)
	Core.ToastAll((mega and "A MEGA Secret Ornament appeared in" or "A Secret Ornament appeared in") .. " " .. biome.Name .. "!", "Event")
	return info, biome
end

function Secret.Start()
	task.spawn(function()
		local t = Core.Unix()
		local nextAt = t + (RunService:IsStudio() and 60 or SO.FirstSeconds)
		local megaHour = t // 3600 -- induláskor az aktuális óra már "megvolt"
		while true do
			task.wait(1)
			t = Core.Unix()
			if next(Core.S) then
				if t % 3600 >= SO.MegaMinuteOfHour * 60 and t // 3600 ~= megaHour then
					megaHour = t // 3600
					try(true)
				elseif t >= nextAt then
					nextAt = t + SO.EverySeconds
					try(false)
				end
			end
		end
	end)
end

return Secret
