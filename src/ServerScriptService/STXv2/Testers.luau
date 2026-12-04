--!nonstrict
-- Steal The XMas v2 – tesztelők: a Robux-os termékek (gamepassok, developer productok) nekik ingyen működnek.
-- A tesztelő vásárláskor nem kap Robux-ablakot, a szerver rögtön odaadja a terméket.
-- Ezek csak az adott menetre szólnak (mint a Studio teszt-vásárlás), kivéve a Carol Boost idejét, ami mentődik.
-- Ki tesztelő:
--   * aki szerepel a TESTER_IDS listában (UserId) vagy a TESTER_NAMES listában (Roblox felhasználónév),
--   * a játék tulajdonosa,
--   * ha a játék egy csoporté: akinek a rangja legalább GROUP_MIN_RANK (0 = kikapcsolva).
-- A UserId a profil URL-jében látszik: roblox.com/users/<UserId>/profile. Az ID a biztosabb, mert a név megváltozhat.
local Players = game:GetService("Players")

-- Ide írd a tesztelők UserId-jét, pl. { 12345678, 87654321 }
local TESTER_IDS = {
	463114831, -- FoxYYY88
}
-- vagy a felhasználónevüket (kis- és nagybetű mindegy), pl. { "KopiFriend1", "SantaTester" }
local TESTER_NAMES = { "FoxYYY88" }
-- Csoport-tulajdonú játéknál: ettől a ranktól felfelé mindenki tesztelő (pl. egy "Tester" rang száma). 0 = nincs.
local GROUP_MIN_RANK = 0

local Testers = {}
local cache = {}

local names = {}
for _, n in ipairs(TESTER_NAMES) do
	names[string.lower(n)] = true
end

function Testers.Is(player: Player): boolean
	if cache[player] ~= nil then
		return cache[player]
	end
	local ok = table.find(TESTER_IDS, player.UserId) ~= nil or names[string.lower(player.Name)] == true
	if not ok then
		if game.CreatorType == Enum.CreatorType.User then
			ok = player.UserId == game.CreatorId
		elseif game.CreatorType == Enum.CreatorType.Group and GROUP_MIN_RANK > 0 then
			local s, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
			ok = s and rank >= GROUP_MIN_RANK
		end
	end
	cache[player] = ok
	return ok
end

Players.PlayerRemoving:Connect(function(player)
	cache[player] = nil
end)

return Testers
