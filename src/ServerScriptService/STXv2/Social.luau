--!nonstrict
-- Steal The XMas v2 – hirdetést segítő jutalmak: beváltható kódok, Roblox-csoport bónusz, barát-meghívás.
local Players = game:GetService("Players")

local Core = require(script.Parent.Core)
local Rewards = require(script.Parent.Rewards)

local Social = {}

-- Kódok (kis-/nagybetű mindegy). Ide vedd fel az újakat; Expires = UTC unix idő (nil = nem jár le).
-- A jutalom ugyanaz a formátum, mint a napi keréknél (RewardsConfig): Cash (Minutes perc jövedelem, min. Min) / Boost (Seconds).
local CODES = {
	XMAS2026 = { { Kind = "Cash", Minutes = 10, Min = 2000 }, { Kind = "Boost", Seconds = 900 } },
	KRAMPUS = { { Kind = "Cash", Minutes = 15, Min = 3000 } },
	RELEASE = { { Kind = "Boost", Seconds = 1200 } },
}

-- Roblox-csoport: tagoknak +10% pénz (Eggs.CashMultiplier). GROUP_ID = 0 → ha a játék egy csoporté, az a csoport; különben kikapcsolva.
local GROUP_ID = 0

-- Barát-meghívás: aki meghívón keresztül belép, és a meghívó ugyanitt van, a meghívó jutalmat kap (meghívottanként egyszer);
-- a meghívott új játékos egy kezdő boostot.
local INVITER_REWARD = { { Kind = "Cash", Minutes = 15, Min = 3000 }, { Kind = "Boost", Seconds = 600 } }
local INVITED_REWARD = { { Kind = "Boost", Seconds = 600 } }
local INVITES_MAX = 50 -- ennyi meghívottat tartunk számon profilonként

local tries = {} -- [UserId] = { count, windowStart } – kódpróbálgatás ellen

function Social.GroupId(): number
	if GROUP_ID > 0 then
		return GROUP_ID
	end
	return game.CreatorType == Enum.CreatorType.Group and game.CreatorId or 0
end

local function give(player: Player, s, list): string
	local parts = {}
	for _, r in ipairs(list) do
		table.insert(parts, Rewards.Grant(player, s, r))
	end
	s.dirty = true
	return table.concat(parts, " + ")
end

local function redeem(player: Player, payload, s)
	local code = type(payload) == "table" and type(payload.Code) == "string" and payload.Code:gsub("%s", ""):upper() or ""
	if #code == 0 or #code > 30 then
		return Core.Toast(player, "Enter a code.", "Warn")
	end
	local t = tries[player.UserId]
	if not t or os.clock() - t[2] > 60 then
		t = { 0, os.clock() }
		tries[player.UserId] = t
	end
	t[1] += 1
	if t[1] > 6 then
		return Core.Toast(player, "Too many tries. Wait a minute.", "Warn")
	end
	local def = CODES[code]
	if not def or (def.Expires and os.time() > def.Expires) then
		return Core.Toast(player, "This code is not valid.", "Warn")
	end
	local p = s.profile
	p.RedeemedCodes = p.RedeemedCodes or {}
	if p.RedeemedCodes[code] then
		return Core.Toast(player, "You already used this code.", "Warn")
	end
	p.RedeemedCodes[code] = true
	Core.Toast(player, "Code redeemed: " .. give(player, s, def), "Good")
end

function Social.OnJoin(player: Player)
	local s = Core.S[player]
	if not s then
		return
	end
	local gid = Social.GroupId()
	if gid > 0 then
		local ok, inGroup = pcall(player.IsInGroup, player, gid)
		s.inGroup = ok and inGroup or false
		s.dirty = true
	end
	local ok, jd = pcall(player.GetJoinData, player)
	local refId = ok and jd and tonumber(jd.ReferredByPlayerId) or 0
	if refId <= 0 or refId == player.UserId then
		return
	end
	-- új játékos (első belépés most): kezdő boost
	if os.time() - (s.profile.FirstJoin or 0) < 300 and not s.profile.InvitedBonus then
		s.profile.InvitedBonus = true
		Core.Toast(player, "Welcome! Invite bonus: " .. give(player, s, INVITED_REWARD), "Good")
	end
	local inviter = Players:GetPlayerByUserId(refId)
	local is = inviter and Core.S[inviter]
	if not is then
		return
	end
	local list = is.profile.Invited or {}
	is.profile.Invited = list
	if table.find(list, player.UserId) then
		return
	end
	table.insert(list, player.UserId)
	while #list > INVITES_MAX do
		table.remove(list, 1)
	end
	Core.Toast(inviter, player.DisplayName .. " joined from your invite! " .. give(inviter, is, INVITER_REWARD), "Good")
end

function Social.Start()
	Core.Handle("RedeemCode", redeem)
	Players.PlayerRemoving:Connect(function(player)
		tries[player.UserId] = nil
	end)
end

return Social
