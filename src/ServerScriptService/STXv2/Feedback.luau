--!nonstrict
-- Steal The XMas v2 – játékos-vélemények. A HUD 💬 gombjáról jönnek, egy DataStore-kulcsban tároljuk
-- az utolsó MAX_KEEP darabot (legújabb elöl), az admin panel "Feedback" fülén olvashatók/törölhetők.
local DataStoreService = game:GetService("DataStoreService")
local TextService = game:GetService("TextService")

local Core = require(script.Parent.Core)

local Feedback = {}

local MIN_LEN, MAX_LEN = 3, 300
local COOLDOWN = 300 -- mp / játékos
local MAX_KEEP = 200
local KEY = "list"

local store = DataStoreService:GetDataStore("STXFeedback_v1")
local lastSent = {} -- [UserId] = os.clock()

-- Roblox-szabály: játékos-szöveget csak szűrve jelenítünk meg
local function filter(text: string, userId: number): string?
	local ok, res = pcall(function()
		return TextService:FilterStringAsync(text, userId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
	end)
	return ok and res or nil
end

local function submit(player: Player, payload)
	local text = type(payload.Text) == "string" and payload.Text:gsub("^%s+", ""):gsub("%s+$", "") or ""
	if utf8.len(text) == nil or #text < MIN_LEN then
		return Core.Toast(player, "Feedback is too short.", "Warn")
	end
	if utf8.len(text) > MAX_LEN then
		text = text:sub(1, utf8.offset(text, MAX_LEN + 1) - 1)
	end
	local t = lastSent[player.UserId]
	if t and os.clock() - t < COOLDOWN then
		return Core.Toast(player, "Please wait a few minutes before sending more feedback.", "Warn")
	end
	lastSent[player.UserId] = os.clock()
	local clean = filter(text, player.UserId)
	if not clean then
		lastSent[player.UserId] = nil
		return Core.Toast(player, "Feedback could not be sent, try again later.", "Warn")
	end
	local entry = { Id = Core.GUID(), U = player.UserId, N = player.Name, T = os.time(), M = clean }
	local ok, err = pcall(store.UpdateAsync, store, KEY, function(list)
		list = type(list) == "table" and list or {}
		table.insert(list, 1, entry)
		for i = #list, MAX_KEEP + 1, -1 do
			list[i] = nil
		end
		return list
	end)
	if not ok then
		warn("[STXv2] feedback save", err)
		lastSent[player.UserId] = nil
		return Core.Toast(player, "Feedback could not be sent, try again later.", "Warn")
	end
	Core.Toast(player, "Thanks for your feedback!", "Good")
end

-- Admin-oldal (az Admin.luau hívja, a jogosultságot ott ellenőrzi)
function Feedback.List(): { any }
	local ok, list = pcall(store.GetAsync, store, KEY)
	return ok and type(list) == "table" and list or {}
end

-- visszaadja a törlés utáni listát (külön olvasás nélkül)
function Feedback.Delete(id: string): { any }
	local ok, list = pcall(store.UpdateAsync, store, KEY, function(list)
		list = type(list) == "table" and list or {}
		for i = #list, 1, -1 do
			if list[i].Id == id then
				table.remove(list, i)
			end
		end
		return list
	end)
	return ok and type(list) == "table" and list or Feedback.List()
end

-- Adattörlési kérés: a játékos összes véleménye. true = sikerült.
function Feedback.EraseUser(userId: number): boolean
	return (pcall(store.UpdateAsync, store, KEY, function(list)
		list = type(list) == "table" and list or {}
		for i = #list, 1, -1 do
			if list[i].U == userId then
				table.remove(list, i)
			end
		end
		return list
	end))
end

function Feedback.Start()
	Core.Handle("Feedback", submit)
end

return Feedback
