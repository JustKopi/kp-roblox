--!nonstrict
-- Steal The XMas v2 – upgrades (treadmills, slots, hatchers, house, launchers), rebirth, Robux products.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Core = require(script.Parent.Core)
local Eggs = require(script.Parent.Eggs)
local Testers = require(script.Parent.Testers)
local Trails = require(game:GetService("ReplicatedStorage"):WaitForChild("STXv2"):WaitForChild("TrailConfig"))
local Config, Data, Format = Core.Config, Core.Data, Core.Format
local BASE, MON = Config.Base, Config.Monetization

local Shop = {}

local function findRow(list, field, value)
	for _, r in ipairs(list) do
		if r[field] == value then
			return r
		end
	end
	return nil
end

-- What the next purchase in a category costs (nil = maxed). Used by the client snapshot too.
function Shop.Next(p)
	local out = {}
	local nextTread = Config.Treadmills[p.TreadmillTier + 1]
	out.Treadmill = nextTread and { Price = nextTread.Price, Level = nextTread.RequiredLevel, Biome = nextTread.RequiredBiome, Name = nextTread.Name, Tier = p.TreadmillTier + 1 } or nil
	local slot = findRow(BASE.SlotUpgrades, "Slot", p.Slots + 1)
	out.Slot = slot and { Price = slot.Price, Biome = slot.RequiredBiome, Slot = slot.Slot } or nil
	local hatch = findRow(BASE.HatcherUpgrades, "Hatchers", p.Hatchers + 1)
	out.Hatcher = hatch and { Price = hatch.Price, Biome = hatch.RequiredBiome, Hatchers = hatch.Hatchers } or nil
	local house = findRow(BASE.HouseUpgrades, "Tier", p.HouseTier + 1)
	out.House = house and { Price = house.Price, Biome = house.RequiredBiome, Name = house.Name, Tier = house.Tier, Mult = house.IncomeMultiplier } or nil
	return out
end

local function buy(player: Player, payload, s)
	local p = s.profile
	local cat = payload.Category
	local nxt = Shop.Next(p)[cat]
	if not nxt then
		return Core.Toast(player, "Already maxed!", "Warn")
	end
	local level = Core.Level(player)
	if nxt.Level and level < nxt.Level then
		return Core.Toast(player, "Requires Level " .. nxt.Level, "Warn")
	end
	if nxt.Biome and Config.HighestBiome(p.Speed) < nxt.Biome then
		local b = Config.Biomes[nxt.Biome]
		return Core.Toast(player, ("Unlock %s first (%s Speed)."):format(b.Name, Format.Money(b.RequiredSpeed)), "Warn")
	end
	if p.Cash < nxt.Price then
		return Core.Toast(player, "Not enough Cash! Need $" .. Format.Money(nxt.Price), "Warn")
	end
	Core.Spend(player, nxt.Price)
	if cat == "Treadmill" then
		p.TreadmillTier = nxt.Tier
		Core.Toast(player, "New treadmill: " .. nxt.Name .. "!", "Good")
	elseif cat == "Slot" then
		p.Slots = nxt.Slot
		Core.Toast(player, "Pen slot " .. nxt.Slot .. " unlocked!", "Good")
	elseif cat == "Hatcher" then
		p.Hatchers = nxt.Hatchers
		Core.Toast(player, "Now hatching " .. nxt.Hatchers .. " ornaments at once!", "Good")
	elseif cat == "House" then
		p.HouseTier = nxt.Tier
		Core.Toast(player, nxt.Name .. " built! Pet income x" .. nxt.Mult, "Good")
	end
	Core.Effect("Purchase", { UserId = player.UserId })
	Core.Fire("Upgraded", player, cat)
	Eggs.RenderPlot(player)
	s.dirty = true
end

-- Rebirth követelmények (V3): szint, pénz, 14000 Speed, e körös online idő és kikelések
function Shop.RebirthReq(p, level: number)
	local R = Config.Rebirth
	local n = p.Rebirths + 1
	if n > R.Max then
		return nil
	end
	local legacy = p.LegacyRun == true
	local req = {
		Level = R.RequiredLevels[n] or R.RequiredLevel,
		Cost = R.Costs[n],
		Speed = R.RequiredSpeed,
		Online = legacy and 0 or R.RequiredRunOnlineSeconds[n],
		Hatches = legacy and 0 or R.RequiredRunHatches[n],
	}
	local cash = p.Cash + math.floor(p.Uncollected or 0)
	req.Have = { Level = level, Cash = cash, Speed = p.Speed, Online = p.RunOnlineSeconds or 0, Hatches = p.RunHatches or 0 }
	req.Ok = level >= req.Level and cash >= req.Cost and p.Speed >= req.Speed and req.Have.Online >= req.Online and req.Have.Hatches >= req.Hatches
	return req
end

local function rebirth(player: Player, _, s)
	local p = s.profile
	local R = Config.Rebirth
	if p.Rebirths >= R.Max then
		return Core.Toast(player, "Max rebirths reached!", "Warn")
	end
	if s.carrying or s.job or s.heist or s.inArena then
		return Core.Toast(player, "Finish what you're doing first.", "Warn")
	end
	local req = Shop.RebirthReq(p, Core.Level(player))
	if not req or not req.Ok then
		return Core.Toast(player, "Rebirth requirements not met yet.", "Warn")
	end
	p.Rebirths += 1
	p.Cash = R.ResetCashTo
	p.Uncollected = 0 -- különben a régi kassza azonnal visszagyűjthető
	p.Speed = R.ResetSpeedTo
	p.XP = R.ResetXPTo
	p.ClaimedLevel = 1
	p.RunOnlineSeconds = 0
	p.RunHatches = 0
	p.LoopCashTokens = 0
	p.LegacyRun = false -- innentől a teljes V3 kör él
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = p.Cash
		ls.Level.Value = 1
		ls.Speed.Value = 0
	end
	Core.ToastAll(player.DisplayName .. " reached Rebirth " .. p.Rebirths .. "!", "Good")
	Core.Popup(player, { Kind = "Rebirth", Count = p.Rebirths })
	Eggs.RenderPlot(player)
	s.dirty = true
end

-- Cosmetics -----------------------------------------------------------------------------------
function Shop.ApplyStyles(player: Player)
	local s = Core.S[player]
	local char = player.Character
	if not s or not char then
		return
	end
	-- a trailt a kliensek rajzolják (ClientFX) a "Trail" attribútum alapján
	local id = s.profile.Trail
	local t = id and Trails.ById[id]
	local ok = t and Trails.Owned(t, Shop.TrailCtx(s))
	player:SetAttribute("Trail", ok and id or nil)
end

-- a trail-feloldásokhoz szükséges profil-nézet (szint számolva)
function Shop.TrailCtx(s)
	local p = s.profile
	local styles = p.Styles
	if s.mockStyles then
		styles = table.clone(p.Styles)
		for k, v in pairs(s.mockStyles) do
			styles[k] = v
		end
	end
	return { Level = Core.Data.Level(p.XP), Rebirths = p.Rebirths, Stats = p.Stats, Styles = styles, Titles = p.Titles }
end

function Shop.TrailsOwned(s)
	local ctx, out = Shop.TrailCtx(s), {}
	for _, t in ipairs(Trails.List) do
		if Trails.Owned(t, ctx) then
			out[t.Id] = true
		end
	end
	return out
end

local function equipTrail(player: Player, payload, s)
	local id = type(payload) == "table" and payload.Id or nil
	s.profile.TrailPicked = true
	if id == nil or id == "" or id == "None" then
		s.profile.Trail = ""
	else
		local t = Trails.ById[id]
		if not t or not Trails.Owned(t, Shop.TrailCtx(s)) then
			return Core.Toast(player, "That trail is still locked.", "Warn")
		end
		s.profile.Trail = id
		Core.Toast(player, t.Name .. " equipped!", "Good")
	end
	Shop.ApplyStyles(player)
	s.dirty = true
end
Shop.EquipTrail = equipTrail

-- Products ---------------------------------------------------------------------------------------
local function grant(player: Player, entry, mock: boolean)
	local s = Core.S[player]
	if not s then
		return false
	end
	local p = s.profile
	if entry.Type == "GamePass" and entry.TrainingMultiplier then
		s.passMult = math.max(s.passMult or 1, entry.TrainingMultiplier)
		s.passes = s.passes or {}
		s.passes[entry.Id] = true
		Core.Toast(player, entry.Name .. " active: training x" .. entry.TrainingMultiplier .. "!", "Good")
	elseif entry.Id == "CarolBoost10" then
		p.BoostSeconds = math.min(entry.MaxBankedSeconds, (p.BoostSeconds or 0) + entry.DurationSeconds)
		Core.Toast(player, "Carol Boost: x2 training for 10 training minutes! (biome limits apply)", "Good")
	elseif entry.Cosmetic == "ThankYouMessage" then
		Core.Toast(player, "Thanks for the cocoa cheer!", "Good")
	elseif entry.Cosmetic then
		if mock then
			s.mockStyles = s.mockStyles or {}
			s.mockStyles[entry.Cosmetic] = true
		else
			p.Styles[entry.Cosmetic] = true
		end
		Core.Toast(player, entry.Name .. " unlocked!", "Good")
		if entry.Cosmetic == "GoldTrail" then
			p.Trail = "Gold"
		end
		Shop.ApplyStyles(player)
	end
	s.dirty = true
	return true
end
Shop.Grant = grant -- admin panel

local function product(player: Player, payload, s)
	local entry = Data.Product[payload.Id or ""]
	if not entry then
		return
	end
	-- Studio and testers (Testers.luau list): free grant for this session only, no Robux prompt.
	local studio = RunService:IsStudio()
	if studio or Testers.Is(player) then
		if entry.Type == "GamePass" and entry.TrainingMultiplier and (s.passMult or 1) >= entry.TrainingMultiplier then
			return Core.Toast(player, "Already owned.", "Warn")
		end
		Core.Toast(player, (studio and "[Studio test purchase] " or "[Tester - free] ") .. entry.Name, "Info")
		grant(player, entry, true)
		return
	end
	if MON.LivePurchasesEnabled and entry.MarketplaceId and entry.MarketplaceId > 0 then
		if entry.Type == "GamePass" then
			MarketplaceService:PromptGamePassPurchase(player, entry.MarketplaceId)
		else
			MarketplaceService:PromptProductPurchase(player, entry.MarketplaceId)
		end
		return
	end
	Core.Toast(player, "Purchases are not available in this beta.", "Warn")
end

local function setupMarketplace()
	MarketplaceService.ProcessReceipt = function(info)
		local player = Players:GetPlayerByUserId(info.PlayerId)
		local s = player and Core.S[player]
		if not s then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local p = s.profile
		for _, id in ipairs(p.ProcessedReceipts) do
			if id == info.PurchaseId then
				return Enum.ProductPurchaseDecision.PurchaseGranted
			end
		end
		local entry
		for _, e in ipairs(MON.Entries) do
			if e.Type == "DeveloperProduct" and e.MarketplaceId == info.ProductId and e.MarketplaceId > 0 then
				entry = e
			end
		end
		if not entry then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		grant(player, entry, false)
		table.insert(p.ProcessedReceipts, info.PurchaseId)
		while #p.ProcessedReceipts > Config.Persistence.ReceiptIdsMax do
			table.remove(p.ProcessedReceipts, 1)
		end
		local Profiles = require(script.Parent.Profiles)
		if not Profiles.Save(player, s, false) then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, bought)
		if not bought then
			return
		end
		for _, e in ipairs(MON.Entries) do
			if e.Type == "GamePass" and e.MarketplaceId == passId and passId > 0 then
				grant(player, e, false)
			end
		end
	end)
end

-- Called when a session starts: real pass ownership.
function Shop.CheckPasses(player: Player)
	for _, e in ipairs(MON.Entries) do
		if e.Type == "GamePass" and e.MarketplaceId and e.MarketplaceId > 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, e.MarketplaceId)
			if ok and owns then
				grant(player, e, false)
			end
		end
	end
end

function Shop.Start()
	Core.Handle("Buy", buy)
	Core.Handle("Rebirth", rebirth)
	Core.Handle("Product", product)
	Core.Handle("EquipTrail", equipTrail)
	setupMarketplace()
end

return Shop
