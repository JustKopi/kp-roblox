--!nonstrict
-- Steal The XMas v2 – admin panel (szerver).
-- Jogosultság: Studio-ban mindenki; élesben a játék tulajdonosa (vagy csoportnál a 254+ rang) és az ADMIN_IDS lista.
-- A kliens (AdminPanel.luau) csak akkor kapja meg a panelt, ha a játékoson ott az "IsAdmin" attribútum,
-- de minden parancsot itt a szerver ellenőriz újra – kliensről nem lehet megkerülni.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")

local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Eggs = require(script.Parent.Eggs)
local Shop = require(script.Parent.Shop)
local Combat = require(script.Parent.Combat)
local Events = require(script.Parent.Events)
local Profiles = require(script.Parent.Profiles)
local Config, Data, RB = Core.Config, Core.Data, Core.RB

-- A további adminok UserId-jét a Testers.luau ADMIN_IDS listájába írd (a fej fölötti ADMIN felirat is onnan jön).
local ADMIN_IDS = require(script.Parent.Testers).AdminIds

local Admin = {}
local adminOf = {}

local function isAdmin(player: Player): boolean
	if adminOf[player] ~= nil then
		return adminOf[player]
	end
	local ok = RunService:IsStudio() or table.find(ADMIN_IDS, player.UserId) ~= nil
	if not ok then
		if game.CreatorType == Enum.CreatorType.User then
			ok = player.UserId == game.CreatorId
		elseif game.CreatorType == Enum.CreatorType.Group then
			local s, rank = pcall(player.GetRankInGroup, player, game.CreatorId)
			ok = s and rank >= 254
		end
	end
	adminOf[player] = ok
	return ok
end
Admin.IsAdmin = isAdmin

-- Teleport-célpontok (a kliens is ezt a listát kapja nevekkel)
local function teleports()
	local list = {
		{ Id = "Plaza", Name = "Plaza / lodges", Pos = Vector3.new(0, 4, -200) },
		{ Id = "Treadmills", Name = "Treadmills", Pos = Vector3.new(0, 4, -420) },
		{ Id = "PaidTreadmills", Name = "x3 treadmills", Pos = Vector3.new(74, 4, -428) },
		{ Id = "JingleLoop", Name = "Jingle Loop", Pos = Vector3.new(-423, 4, -480) },
		{ Id = "Arena", Name = "Krampus Arena", Pos = RB.V3(Config.Map.ArenaEntrance) + Vector3.new(0, 2, 0) },
	}
	for _, b in ipairs(Config.Biomes) do
		table.insert(list, { Id = "Biome_" .. b.Id, Name = b.Name .. " (" .. Core.Format.Money(b.RequiredSpeed) .. " Speed)", Pos = Vector3.new(0, 5, b.ZMin + 25) })
	end
	table.insert(list, 2, { Id = "Village", Name = "Christmas Market village", Pos = Vector3.new(0, 5, 225) })
	table.insert(list, { Id = "TrackEnd", Name = "Great Tree (end of track)", Pos = Vector3.new(0, 5, 5040) })
	table.insert(list, { Id = "EscapeArena", Name = "Escape Arena", Pos = Vector3.new(250, 5, -480) })
	for _, m in ipairs(Config.MiniBosses) do
		table.insert(list, { Id = "Mini_" .. m.Id, Name = "Mini-boss: " .. m.Name, Pos = RB.V3(m.Position) + Vector3.new(0, 4, 30) })
	end
	return list
end
local TP = nil

local function leaderstats(player: Player, p)
	local ls = player:FindFirstChild("leaderstats")
	if not ls then
		return
	end
	if ls:FindFirstChild("Cash") then
		ls.Cash.Value = math.floor(p.Cash)
	end
	if ls:FindFirstChild("Speed") then
		ls.Speed.Value = math.floor(p.Speed)
	end
	if ls:FindFirstChild("Level") then
		ls.Level.Value = Data.Level(p.XP)
	end
end

local function num(v, default)
	v = tonumber(v)
	if not v or v ~= v or v == math.huge or v == -math.huge then
		return default
	end
	return v
end

local function targetOf(admin: Player, payload)
	local id = tonumber(payload.Target)
	if id then
		local plr = Players:GetPlayerByUserId(id)
		if plr and Core.S[plr] then
			return plr, Core.S[plr]
		end
	end
	return admin, Core.S[admin]
end

local function teleport(player: Player, pos: Vector3)
	local root = Core.Root(player)
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(pos)
	end
end

-- Parancsok ---------------------------------------------------------------------------------------------------
local CMD = {}

-- Statok
CMD.AddCash = function(_, t, s, a)
	Core.AddCash(t, num(a.Value, 0))
end
CMD.SetCash = function(_, t, s, a)
	s.profile.Cash = math.clamp(num(a.Value, 0), 0, Config.Server.MaxCash)
end
CMD.AddSpeed = function(_, t, s, a)
	s.profile.Speed = math.clamp(s.profile.Speed + num(a.Value, 0), 0, Config.Speed.Cap)
end
CMD.SetSpeed = function(_, t, s, a)
	s.profile.Speed = math.clamp(num(a.Value, 0), 0, Config.Speed.Cap)
end
CMD.AddXP = function(_, t, s, a)
	Core.AddXP(t, num(a.Value, 0))
end
CMD.SetLevel = function(_, t, s, a)
	local lv = math.clamp(math.floor(num(a.Value, 1)), 1, #Config.Levels)
	local row = Config.Levels[lv]
	local cur = Data.Level(s.profile.XP)
	if lv > cur then
		Core.AddXP(t, row.TotalXP - s.profile.XP) -- szintlépés-jutalmakkal együtt
	else
		s.profile.XP = row.TotalXP
		s.profile.ClaimedLevel = lv
	end
end
CMD.SetRebirths = function(_, t, s, a)
	s.profile.Rebirths = math.clamp(math.floor(num(a.Value, 0)), 0, Config.Rebirth.Max)
	s.profile.Slots = Config.BarnCapacity(s.profile)
	Eggs.RenderPlot(t)
end
CMD.AddBoost = function(_, t, s, a)
	s.profile.BoostSeconds = (s.profile.BoostSeconds or 0) + num(a.Value, 600)
end
CMD.MaxUpgrades = function(_, t, s)
	local p, B = s.profile, Config.Base
	p.TreadmillTier = #Config.Treadmills
	p.LauncherTier = #Config.Launchers
	for _, list in ipairs({ Config.Weapons.Weapons, Config.Weapons.Snowballs }) do
		for _, w in ipairs(list) do
			(list == Config.Weapons.Weapons and p.Weapons or p.Snowballs)[w.Id] = true
		end
	end
	for _, w in ipairs(Config.Weapons.Specials) do
		p.Specials[w.Id] = true
	end
	p.PurchasedSlots = B.PurchasableSlots
	p.Slots = Config.BarnCapacity(p)
	for _, r in ipairs(B.HatcherUpgrades) do
		p.Hatchers = math.max(p.Hatchers, r.Hatchers)
	end
	for _, r in ipairs(B.HouseUpgrades) do
		p.HouseTier = math.max(p.HouseTier, r.Tier)
	end
	Eggs.RenderPlot(t)
end
CMD.UnlockStyles = function(_, t, s)
	local p = s.profile
	for _, e in ipairs(Config.Monetization.Entries) do
		if e.Cosmetic and e.Cosmetic ~= "ThankYouMessage" then
			p.Styles[e.Cosmetic] = true
		end
	end
	p.Titles["Holiday Legend"] = true
	p.Stats.BossKills = math.max(p.Stats.BossKills or 0, 1)
	Shop.ApplyStyles(t)
end
CMD.GrantProduct = function(_, t, s, a)
	local e = Data.Product[a.Id or ""]
	if e and Shop.Grant then
		Shop.Grant(t, e, true)
	end
end

-- Tojások / háziállatok
CMD.GiveEgg = function(_, t, s, a)
	if Data.Egg[a.Id or ""] then
		for _ = 1, math.clamp(math.floor(num(a.Count, 1)), 1, 12) do
			if not Eggs.GrantEgg(t, a.Id) then
				break
			end
		end
	end
end
CMD.SetTutorial = function(_, t, s, a)
	s.profile.TutorialStep = math.clamp(math.floor(num(a.Value, 6)), 1, 6)
end
CMD.JobReset = function(_, _, s)
	s.profile.NextJobAcceptAt = 0 -- Gift Delivery cooldown nullázása
end
CMD.HatchAll = function(_, t, s)
	for _, e in pairs(s.profile.Eggs) do
		e.HatchRemaining = 0
	end
	Eggs.RenderPlot(t)
end
CMD.CollectIncome = function(_, t)
	Eggs.Collect(t)
end

-- Játékos-állapot
CMD.God = function(_, t, s, a)
	s.adminGod = a.On == true
	Core.Toast(t, "God mode " .. (s.adminGod and "ON" or "OFF"), "Info")
end
CMD.BypassGates = function(_, t, s, a)
	s.adminNoGates = a.On == true
	Core.Toast(t, "Biome gates " .. (s.adminNoGates and "ignored" or "active"), "Info")
end
CMD.WalkSpeed = function(_, t, s, a)
	local v = num(a.Value, 0)
	s.adminWalk = v > 0 and math.clamp(v, 4, 600) or nil
end
CMD.Heal = function(_, t)
	local h = Core.Humanoid(t)
	if h then
		h.Health = h.MaxHealth
	end
end
CMD.Respawn = function(_, t)
	t:LoadCharacter()
end
CMD.Teleport = function(_, t, s, a)
	for _, d in ipairs(TP) do
		if d.Id == a.Id then
			if d.Id:find("^Biome_") or d.Id:find("^TrackEnd") or d.Id:find("^Mini_") then
				s.adminNoGates = true -- különben a biom-kapu azonnal visszadobna
			end
			return teleport(t, d.Pos)
		end
	end
end
CMD.TeleportPlot = function(_, t, s)
	teleport(t, World.SpawnCF(World.Plots[s.plotId]).Position + Vector3.new(0, 3, 0))
end
CMD.GotoPlayer = function(admin, t)
	local r = Core.Root(t)
	if r and t ~= admin then
		teleport(admin, r.Position + Vector3.new(3, 2, 0))
	end
end
CMD.BringPlayer = function(admin, t)
	local r = Core.Root(admin)
	if r and t ~= admin then
		teleport(t, r.Position + Vector3.new(3, 2, 0))
	end
end
CMD.SaveNow = function(_, t, s)
	task.spawn(Profiles.Save, t, s, false)
	Core.Toast(t, "Profile saved.", "Info")
end
CMD.ResetProfile = function(admin, t, s)
	local fresh = Profiles.Default()
	fresh.SavedAt = s.profile.SavedAt
	for k in pairs(s.profile) do
		if k ~= "SessionLock" and k ~= "ProcessedReceipts" then
			s.profile[k] = nil
		end
	end
	for k, v in pairs(fresh) do
		if s.profile[k] == nil then
			s.profile[k] = v
		end
	end
	Eggs.RenderPlot(t)
	Shop.ApplyStyles(t)
	Core.Toast(t, "Your progress was reset by an admin.", "Warn")
end
CMD.Kick = function(admin, t)
	if t ~= admin then
		t:Kick("Kicked by an admin.")
	end
end

-- Világ / szerver (nem célpont-függő)
CMD.Krampus = function(_, _, _, a)
	Combat.ForceBossIn(num(a.Value, 60))
end
CMD.Event = function(admin, _, _, a)
	local def = Data.Event[a.Id or ""]
	if not def then
		return
	end
	if Events.Active then
		return Core.Toast(admin, "Another event is running: " .. Events.Active.Id, "Warn")
	end
	task.spawn(Events.Run, def)
end
CMD.Flag = function(_, _, _, a)
	if a.Id == "DoubleCash" then
		Core.ForceDoubleCash = a.On == true or nil
	elseif a.Id == "TrainParty" or a.Id == "Snowstorm" then
		Core.Flags[a.Id] = a.On == true
	end
end
CMD.Announce = function(admin, _, _, a)
	local text = tostring(a.Text or ""):sub(1, 140)
	if #text == 0 then
		return
	end
	-- Roblox-szabály: futás közben beírt szöveget (adminét is) szűrve mutatunk mindenkinek
	local ok, clean = pcall(function()
		return game:GetService("TextService"):FilterStringAsync(text, admin.UserId, Enum.TextFilterContext.PublicChat):GetNonChatStringForBroadcastAsync()
	end)
	if not ok then
		return Core.Toast(admin, "Announcement could not be filtered, try again.", "Warn")
	end
	Core.ToastAll("📢 " .. clean, "Event")
end
CMD.Time = function(_, _, _, a)
	Lighting.ClockTime = math.clamp(num(a.Value, 14), 0, 24)
end
CMD.HeistReset = function()
	require(script.Parent.Heist).Reset()
end
CMD.FeedbackList = function(admin)
	Core.NotifyRemote:FireClient(admin, "AdminFeedback", require(script.Parent.Feedback).List())
end
CMD.FeedbackDelete = function(admin, _, _, a)
	Core.NotifyRemote:FireClient(admin, "AdminFeedback", require(script.Parent.Feedback).Delete(tostring(a.Id or "")))
end

-- Right to Erasure: a Roblox e-mailben/webhookon küldi a UserId-t, ezzel töröljük minden adatát
CMD.EraseUser = function(admin, _, _, a)
	local id = math.floor(tonumber(a.Value) or 0)
	if id <= 0 then
		return Core.Toast(admin, "Enter a valid UserId.", "Warn")
	end
	if Players:GetPlayerByUserId(id) then
		-- online: kilépéskor újra mentené a profilt, ezért előbb ki kell rúgni
		return Core.Toast(admin, "That player is online here. Kick them first, then erase.", "Warn")
	end
	local okP = Profiles.Erase(id)
	local okF = require(script.Parent.Feedback).EraseUser(id)
	Core.Toast(admin, (okP and okF) and ("Data of UserId " .. id .. " erased.") or "Erase failed, try again.", (okP and okF) and "Good" or "Warn")
end

local GLOBAL = { Krampus = true, Event = true, Flag = true, Announce = true, Time = true, HeistReset = true, FeedbackList = true, FeedbackDelete = true, EraseUser = true }

local function handle(player: Player, payload, s)
	if not isAdmin(player) then
		return
	end
	local fn = CMD[payload.Cmd or ""]
	if not fn then
		return
	end
	local t, ts = player, s
	if not GLOBAL[payload.Cmd] then
		t, ts = targetOf(player, payload)
		if not ts then
			return
		end
	end
	fn(player, t, ts, payload)
	if ts then
		leaderstats(t, ts.profile)
		ts.dirty = true
	end
	s.dirty = true
end

function Admin.Start()
	TP = teleports()
	-- a kliens-panel számára (név + id), replikált attribútumként JSON-ben
	local HttpService = game:GetService("HttpService")
	local tpList = {}
	for _, d in ipairs(TP) do
		table.insert(tpList, { Id = d.Id, Name = d.Name })
	end
	Core.Public:SetAttribute("AdminTeleports", HttpService:JSONEncode(tpList))
	Core.Handle("Admin", handle)
	local function mark(player: Player)
		task.spawn(function()
			player:SetAttribute("IsAdmin", isAdmin(player))
		end)
	end
	Players.PlayerAdded:Connect(mark)
	for _, p in ipairs(Players:GetPlayers()) do
		mark(p)
	end
	Players.PlayerRemoving:Connect(function(p)
		adminOf[p] = nil
	end)
	-- god mode: folyamatos sérthetetlenség + gyógyítás
	task.spawn(function()
		while true do
			task.wait(0.3)
			for player, s in pairs(Core.S) do
				if s.adminGod then
					s.respawnImmuneUntil = os.clock() + 1
					s.bonkImmuneUntil = os.clock() + 1
					local h = Core.Humanoid(player)
					if h and h.Health < h.MaxHealth then
						h.Health = h.MaxHealth
					end
				end
			end
		end
	end)
end

return Admin
