--!nonstrict
-- Steal The XMas v2 – server bootstrap: sessions, plots, saving, state snapshots, tutorial.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Core = require(script.Parent.Core)
local Profiles = require(script.Parent.Profiles)
local World = require(script.Parent.World)
local Eggs = require(script.Parent.Eggs)
local Speed = require(script.Parent.Speed)
local Guardians = require(script.Parent.Guardians)
local PvP = require(script.Parent.PvP)
local Shop = require(script.Parent.Shop)
local Combat = require(script.Parent.Combat)
local Events = require(script.Parent.Events)
local Rewards = require(script.Parent.Rewards)
local TrackBuilder = require(script.Parent.TrackBuilder)
local Config, Data = Core.Config, Core.Data

Players.CharacterAutoLoads = true

World.Build()
Eggs.Start()
Speed.Start()
Guardians.Start()
PvP.Start()
Shop.Start()
Combat.Start()
Events.Start()
Rewards.Start()
TrackBuilder.Start()
require(script.Parent.Heist).Start()
local DeliveryJob = require(script.Parent.DeliveryJob)
DeliveryJob.Start()
require(script.Parent.Arsenal).Start()
require(script.Parent.SecretOrnament).Start()
require(script.Parent.Admin).Start()
require(script.Parent.Feedback).Start()
local Social = require(script.Parent.Social)
Social.Start()

-- Tutorial ------------------------------------------------------------------------------------------
local TUT = Config.Tutorial

-- Kezdőcsomag-ajánlat: rebirth nélkül, az első belépés utáni néhány napban, ülésenként egyszer
local function starterOffer(player: Player)
	local SO = Config.Monetization.StarterOffer
	local s = Core.S[player]
	if not SO or not SO.Enabled or not s or s.starterOffered or not player.Parent then
		return
	end
	local p = s.profile
	local e = Data.Product[SO.Product]
	if e and s.randomRestricted ~= false and e.FixedAlt then
		e = Data.Product[e.FixedAlt] -- véletlen tárgy itt nem adható el: a fix kezdőcsomagot ajánljuk
	end
	if not e or p.StarterPackBought or (s.mockBought and s.mockBought[SO.Product]) or (p.Rebirths or 0) > 0 then
		return
	end
	if os.time() - (p.FirstJoin or os.time()) > SO.Days * 86400 then
		return
	end
	s.starterOffered = true
	Core.Popup(player, { Kind = "StarterOffer", Id = e.Id, Robux = e.SuggestedRobux })
end
local function tutAdvance(player: Player, fromStep: number)
	local s = Core.S[player]
	if not s then
		return
	end
	-- újra megnézett tutorial (Beállítások): ugyanazok a lépések, de jutalom nélkül, csak erre az ülésre
	if s.guideStep == fromStep then
		s.guideStep = fromStep + 1
		if s.guideStep > 5 then
			s.guideStep = nil
			Core.Toast(player, "Tutorial complete!", "Good")
		end
		s.dirty = true
	end
	if s.profile.TutorialStep ~= fromStep then
		return
	end
	s.profile.TutorialStep = fromStep + 1
	if fromStep == 4 then
		Core.AddCash(player, TUT.CashRewardStep4)
		Core.Toast(player, "Tutorial reward: +$" .. TUT.CashRewardStep4, "Good")
	elseif fromStep == 5 then
		Core.AddCash(player, TUT.CashRewardStep5)
		Core.Popup(player, { Kind = "TutorialDone", Cash = TUT.CashRewardStep5 })
		task.delay(6, starterOffer, player)
	end
	s.dirty = true
end
Core.On("EggPicked", function(player)
	tutAdvance(player, 2)
	tutAdvance(player, 3)
end)
Core.On("Delivered", function(player)
	tutAdvance(player, 4)
end)
Core.On("Upgraded", function(player, cat)
	if cat == "Slot" then
		tutAdvance(player, 5)
	end
end)
task.spawn(function()
	while true do
		task.wait(0.5)
		for player, s in pairs(Core.S) do
			local st = s.guideStep or s.profile.TutorialStep
			if st == 1 and s.profile.Speed >= TUT.Steps[1].Target then
				tutAdvance(player, 1)
			elseif st == 2 then
				local pos = Core.Pos(player)
				if pos and pos.Z > 300 then
					tutAdvance(player, 2)
				end
			end
		end
	end
end)

-- Snapshot -------------------------------------------------------------------------------------------
local function snapshot(player: Player, s)
	local p = s.profile
	local t = os.clock()
	local pets = {}
	for _, pet in pairs(p.Pets) do
		table.insert(pets, {
			GUID = pet.GUID,
			PetId = pet.PetId,
			MutationId = pet.MutationId,
			SizeId = pet.SizeId,
			Slot = pet.Slot,
			Income = Config.PetIncomeFor(pet, p),
			Reduced = not Config.PetActive(pet, p), -- csökkentett jövedelem, amíg az eredet-biom nincs meg
			Sell = Config.PetSellValueFor(pet, p),
			Fav = pet.Fav == true,
			Raided = pet.Raided,
			ShieldLeft = math.max(0, (pet.ShieldUntil or 0) - os.time()),
			ShieldPrice = Eggs.PetShieldPrice(p, pet),
		})
	end
	local eggs = {}
	for _, e in pairs(p.Eggs) do
		table.insert(eggs, { GUID = e.GUID, EggId = e.EggId, MutationId = e.MutationId, Slot = e.Slot, HatchRemaining = e.HatchRemaining, Raided = e.Raided })
	end
	local collection = {}
	for id in pairs(p.Collection) do
		table.insert(collection, id)
	end
	local titles = {}
	for id in pairs(p.Titles) do
		table.insert(titles, id)
	end
	local rival = nil
	if s.rival then
		local os_ = Core.S[s.rival.Opp]
		rival = { OppName = s.rival.OppName, Score = s.rival.Score, OppScore = os_ and os_.rival and os_.rival.Score or 0 }
	end
	local E = s.carrying
	return {
		Cash = p.Cash,
		Uncollected = p.Uncollected,
		Income = s.income or 0,
		IncomeMult = 1,
		Speed = p.Speed,
		TrainRate = s.gain or Speed.Rate(s),
		Activity = s.activity,
		License = (Speed.License(s)),
		Licenses = p.Licenses,
		LicenseCredit = p.LicenseCredit or 0,
		Biome = Config.HighestBiome(p.Speed, p.Rebirths),
		Legacy = p.LegacyRun == true,
		RebirthReq = Shop.RebirthReq(p),
		SellQuote = s.sellQuote and { GUID = s.sellQuote.GUID, Token = s.sellQuote.Token, Price = s.sellQuote.Price, ReadyIn = math.max(0, s.sellQuote.NotBefore - t), ExpiresIn = math.max(0, s.sellQuote.Expires - t) } or nil,
		Job = DeliveryJob.State(s),
		Rebirths = p.Rebirths,
		RebirthCost = Config.RebirthCost(p.Rebirths),
		TreadmillTier = p.TreadmillTier,
		Slots = p.Slots,
		Hatchers = p.Hatchers,
		HouseTier = p.HouseTier,
		LauncherTier = p.LauncherTier,
		Gear = {
			Weapons = p.Weapons,
			Weapon = p.Weapon,
			Snowballs = p.Snowballs,
			Snowball = p.Snowball,
			Specials = p.Specials,
			Special = p.Special,
			SpecialIn = math.max(0, (s.specialReady or 0) - t),
		},
		Pets = pets,
		Eggs = eggs,
		Carrying = E and { EggId = E.EggId, PetId = E.Kind == "Pet" and E.PetId or nil, MutationId = E.MutationId, Source = E.Source } or nil,
		PetShieldMax = Eggs.PetShieldMax(p),
		LockIn = math.max(0, (s.lockUntil or 0) - t),
		LockSeconds = Config.LockSeconds(p),
		BonkIn = math.max(0, (s.bonkReady or 0) - t),
		Next = Shop.Next(p),
		Tutorial = s.guideStep or p.TutorialStep,
		Protected = Eggs.IsProtected(player),
		Rival = rival,
		Pass = (s.passMult or 1) > 1,
		PassMult = s.passMult or 1,
		BoostSeconds = p.BoostSeconds or 0,
		-- Robux-katalógus
		Passes = s.passes or {},
		Quotes = Shop.Quotes(s),
		HatchersTotal = Eggs.HatcherCount(s),
		SecondChances = p.SecondChances or 0,
		ShieldIn = math.max(0, (p.ShieldUntil or 0) - os.time()),
		PaidSlots = p.PaidSlots or 0,
		Collection = collection,
		IndexClaims = (function()
			local out = {}
			for k in pairs(p.IndexClaims) do
				table.insert(out, tonumber(k))
			end
			return out
		end)(),
		Titles = titles,
		PlotId = s.plotId,
		Styles = p.Styles,
		Deliveries = p.Deliveries,
		Daily = Rewards.State(s),
		Group = { Id = Social.GroupId(), In = s.inGroup == true },
		MusicOff = p.MusicOff == true,
		Settings = {
			Music = (p.Settings and p.Settings.Music) or (p.MusicOff and 0 or 0.6),
			Sfx = (p.Settings and p.Settings.Sfx) or 1,
			Lang = (p.Settings and p.Settings.Lang) or "en",
			Guide = not (p.Settings and p.Settings.Guide == false),
		},
		Trail = p.Trail,
		TrailsOwned = Shop.TrailsOwned(s),
	}
end

task.spawn(function()
	while true do
		task.wait(Config.Server.StateTickSeconds)
		for player, s in pairs(Core.S) do
			if s.dirty then
				s.dirty = false
				local ok, snap = pcall(snapshot, player, s)
				if ok then
					Core.StateRemote:FireClient(player, snap)
				else
					warn("[STXv2] snapshot", snap)
				end
			end
		end
	end
end)

-- Sessions ---------------------------------------------------------------------------------------------
local loading = {}

local function freePlot(): number?
	local taken = {}
	for _, s in pairs(Core.S) do
		taken[s.plotId] = true
	end
	for _, l in pairs(loading) do
		if l.plotId then
			taken[l.plotId] = true
		end
	end
	for _, def in ipairs(Config.Map.BasePositions) do
		if not taken[def.Id] then
			return def.Id
		end
	end
	return nil
end

local function placeCharacter(player: Player, s)
	local char = player.Character
	local root = char and char:WaitForChild("HumanoidRootPart", 10)
	if not root or not s.plotId then
		return
	end
	task.wait()
	root.CFrame = World.SpawnCF(World.Plots[s.plotId]) + Vector3.new(0, 2, 0)
	s.respawnImmuneUntil = os.clock() + Config.Combat.RespawnInvulnerabilitySeconds
	s.bonkImmuneUntil = os.clock() + Config.PvP.SpawnImmunitySeconds
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.BreakJointsOnDeath = false
		Speed.ApplyWalk(player, s)
		hum.Died:Connect(function()
			Eggs.Drop(player, "Died")
		end)
	end
	Shop.ApplyStyles(player)
end

local function onPlayerAdded(player: Player)
	local slot = { plotId = freePlot() }
	loading[player] = slot
	local profile, err, noSave, session = Profiles.Load(player)
	loading[player] = nil
	if not player.Parent then
		-- betöltés közben kilépett: a zárat fel kell oldani, különben 3 percig "foglalt" a profilja máshol
		if profile and not noSave then
			Profiles.Save(player, { profile = profile, session = session }, true)
		end
		return
	end
	if not profile then
		if err ~= "Left" then
			player:Kick(err == "ProfileBusy" and "Your profile is open on another server. Please rejoin shortly." or "Your save could not load. Please rejoin.")
		end
		return
	end
	local plotId = slot.plotId or freePlot()
	if not plotId then
		player:Kick("This server is full.")
		return
	end
	for _, e in pairs(profile.Eggs) do
		e.Raided = nil
		e.HatchRemaining = math.min(tonumber(e.HatchRemaining) or 0, Config.MaxHatchSeconds) -- régi, hosszabb kelések
	end
	for _, pet in pairs(profile.Pets) do
		pet.Raided = nil
	end
	local s = {
		profile = profile,
		plotId = plotId,
		joinedAt = os.clock(),
		passMult = 1,
		dirty = true,
		noSave = noSave,
		session = session,
		lastSave = os.clock(),
	}
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local cash = Instance.new("IntValue")
	cash.Name = "Cash"
	cash.Value = math.floor(profile.Cash)
	cash.Parent = ls
	local spd = Instance.new("IntValue")
	spd.Name = "Speed"
	spd.Value = math.floor(profile.Speed)
	spd.Parent = ls
	ls.Parent = player
	player:SetAttribute("PlotId", plotId)
	World.Plots[plotId].Owner = player
	Core.S[player] = s
	Eggs.RenderPlot(player)
	Shop.RefreshPads(player) -- a pajta előtti futópadok a megvett szinttel (a bérletek a CheckPasses után frissítik)
	task.spawn(Shop.CheckPasses, player)
	task.spawn(Shop.CheckPolicy, player)
	task.spawn(Social.OnJoin, player)
	player.CharacterAdded:Connect(function()
		placeCharacter(player, s)
	end)
	if player.Character then
		task.spawn(placeCharacter, player, s)
	end
	if profile.TutorialStep <= 5 then
		Core.Popup(player, { Kind = "Welcome" })
	else
		task.delay(Config.Monetization.StarterOffer.DelaySeconds, starterOffer, player)
	end
	-- 2026-12-07 wipe: one-time notice (+ gift summary) for players who had progress
	if profile.WipeNotice then
		local g = Profiles.WipeGifts[profile.WipeNotice]
		profile.WipeNotice = nil
		task.delay(3, function()
			if player.Parent then
				Core.Popup(player, { Kind = "Wipe", Cash = g and g.Cash or 0, Eggs = g and #g.Eggs or 0, Minutes = g and g.BoostSeconds // 60 or 0 })
			end
		end)
	end
	-- offline jövedelem: a távollét alatt is termelnek a háziállatok (csökkentett rátával, plafonnal)
	local B = Config.Base
	if B.OfflineIncomeEnabled and type(profile.SavedAt) == "number" then
		local away = math.clamp(os.time() - profile.SavedAt, 0, (B.OfflineIncomeMaxHours or 8) * 3600)
		local earned = math.floor(Eggs.IncomePerSecond(s) * away * (B.OfflineIncomeRate or 0.3))
		if away >= 60 and earned > 0 then
			profile.Uncollected = math.min(profile.Uncollected + earned, Config.Server.MaxUncollected)
			task.delay(4, function()
				if player.Parent then
					Core.Toast(player, ("While you were away your pets earned $%s – collect it at your lodge!"):format(Core.Format.Money(earned)), "Good")
				end
			end)
		end
	end
end

-- folyamatban lévő kilépési mentések: a BindToClose ezeket is megvárja
-- (ha a Roblox előbb lépteti ki a játékosokat, a Core.S már üres, mire a BindToClose lefut)
local pendingSaves = 0

local function onPlayerRemoving(player: Player)
	local s = Core.S[player]
	if not s then
		return
	end
	Eggs.Abandon(player)
	Core.S[player] = nil
	local plot = World.Plots[s.plotId]
	if plot then
		plot.Owner = nil
		Eggs.ClearPlot(s.plotId)
		World.SkinPlotPads(s.plotId, nil, nil) -- alap futópad, üres tábla
	end
	pendingSaves += 1
	Profiles.Save(player, s, true)
	pendingSaves -= 1
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

task.spawn(function()
	while true do
		task.wait(Config.Persistence.AutosaveSeconds)
		for player, s in pairs(Core.S) do
			task.spawn(function()
				Profiles.Save(player, s, false)
				Profiles.CheckLease(player, s)
			end)
		end
	end
end)

game:BindToClose(function()
	for player, s in pairs(Core.S) do
		pendingSaves += 1
		task.spawn(function()
			Profiles.Save(player, s, true)
			pendingSaves -= 1
		end)
	end
	local start = os.clock()
	while pendingSaves > 0 and os.clock() - start < Config.Persistence.BindToCloseBudgetSeconds do
		task.wait(0.2)
	end
end)

-- Studio "Server" nézet: a szerver kamerája Scriptable-ként beragadhat (pl. képernyőfotó-eszköz után),
-- ilyenkor a Studióban nem lehet forgatni a nézetet -> vissza az alapértelmezett Fixed típusra
if RunService:IsStudio() and workspace.CurrentCamera and workspace.CurrentCamera.CameraType == Enum.CameraType.Scriptable then
	workspace.CurrentCamera.CameraType = Enum.CameraType.Fixed
end

print("[STXv2] server ready", RunService:IsStudio() and "(Studio)" or "")
