--!nonstrict
-- Steal The XMas v2 – upgrades (treadmills, slots, hatchers, house, launchers), rebirth, Robux products.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local PolicyService = game:GetService("PolicyService")
local AdService = game:GetService("AdService")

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
	-- a fejlesztések nincsenek biomhoz kötve: csak az ár számít
	out.Treadmill = nextTread and { Price = nextTread.Price, Name = nextTread.Name, Tier = p.TreadmillTier + 1 } or nil
	local slot = Config.BarnCapacity(p) < BASE.MaxSlots and findRow(BASE.SlotUpgrades, "Purchase", (p.PurchasedSlots or 0) + 1) or nil
	out.Slot = slot and { Price = slot.Price, Purchase = slot.Purchase, Slot = p.Slots + 1 } or nil
	local hatch = findRow(BASE.HatcherUpgrades, "Hatchers", p.Hatchers + 1)
	out.Hatcher = hatch and { Price = hatch.Price, Hatchers = hatch.Hatchers } or nil
	local house = findRow(BASE.HouseUpgrades, "Tier", p.HouseTier + 1)
	out.House = house and { Price = house.Price, Name = house.Name, Tier = house.Tier, Mult = house.IncomeMultiplier } or nil
	-- zár-bővítés: rebirthönként egy, ára az adott rebirth pénzköltsége
	local k = (p.LockBuys or 0) + 1
	local step = Config.Rebirth.Steps[k]
	out.Lock = step and { Price = step.RequiredCash, Buy = k, NeedRebirth = k > (p.Rebirths or 0) and k or nil } or nil
	return out
end

local function buy(player: Player, payload, s)
	local p = s.profile
	local cat = payload.Category
	local nxt = Shop.Next(p)[cat]
	if not nxt then
		return Core.Toast(player, "Already maxed!", "Warn")
	end
	if nxt.Biome and Config.HighestBiome(p.Speed, p.Rebirths) < nxt.Biome then
		local b = Config.Biomes[nxt.Biome]
		return Core.Toast(player, ("Unlock %s first (%s Speed)."):format(b.Name, Format.Money(b.RequiredSpeed)), "Warn")
	end
	if nxt.NeedRebirth then
		return Core.Toast(player, ("Reach Rebirth %d to buy this."):format(nxt.NeedRebirth), "Warn")
	end
	if p.Cash < nxt.Price then
		return Core.Toast(player, "Not enough Cash! Need $" .. Format.Money(nxt.Price), "Warn")
	end
	Core.Spend(player, nxt.Price)
	if cat == "Treadmill" then
		p.TreadmillTier = nxt.Tier
		Core.Toast(player, "New treadmill: " .. nxt.Name .. "!", "Good")
	elseif cat == "Slot" then
		p.PurchasedSlots = nxt.Purchase
		p.Slots = Config.BarnCapacity(p)
		Core.Toast(player, "New barn slot! You now have " .. p.Slots .. " slots.", "Good")
	elseif cat == "Hatcher" then
		p.Hatchers = nxt.Hatchers
		Core.Toast(player, "Now hatching " .. nxt.Hatchers .. " ornaments at once!", "Good")
	elseif cat == "House" then
		p.HouseTier = nxt.Tier
		Core.Toast(player, nxt.Name .. " built! Pet income x" .. nxt.Mult, "Good")
	elseif cat == "Lock" then
		p.LockBuys = nxt.Buy
		Core.Toast(player, ("Stronger lock! Your lodge now locks for %ds."):format(Config.LockSeconds(p)), "Good")
	end
	Core.Effect("Purchase", { UserId = player.UserId })
	Core.Fire("Upgraded", player, cat)
	Eggs.RenderPlot(player)
	s.dirty = true
end

-- A pajta előtti futópadok kinézete: a legjobb edzés-bérlet futópadja + tábla a futópad-szinttel
function Shop.RefreshPads(player: Player)
	local s = Core.S[player]
	if not s or not s.plotId then
		return
	end
	local best
	for _, e in ipairs(Config.Monetization.Entries) do
		if e.Type == "GamePass" and e.TrainingMultiplier and (s.passMult or 1) >= e.TrainingMultiplier then
			if not best or e.TrainingMultiplier > best.TrainingMultiplier then
				best = e
			end
		end
	end
	local level = Config.ActiveLicense(s.profile.Licenses, s.profile.Speed, s.profile.Rebirths)
	require(script.Parent.World).SkinPlotPads(s.plotId, best, level)
end

-- V4 edzési licenc vásárlása (biomonként egyszer; a régi futópad-költés jóváírásként levonódik)
local function buyLicense(player: Player, payload, s)
	local p = s.profile
	local i = math.floor(tonumber(payload and payload.Biome) or 0)
	local L = Config.TrainingLicenses[i]
	if not L or i <= 1 then
		return
	end
	p.Licenses = p.Licenses or {}
	if p.Licenses["B" .. i] then
		return Core.Toast(player, "You already own this license.", "Warn")
	end
	-- sorban vehetők meg (nincs biomhoz kötve)
	if i > 2 and not p.Licenses["B" .. (i - 1)] then
		return Core.Toast(player, ("Buy Treadmill Lv %d first."):format(i - 1), "Warn")
	end
	local credit = math.min(p.LicenseCredit or 0, L.Price)
	local cost = L.Price - credit
	if p.Cash < cost then
		return Core.Toast(player, "Not enough Cash! Need $" .. Format.Money(cost), "Warn")
	end
	if cost > 0 then
		Core.Spend(player, cost)
	end
	p.LicenseCredit = (p.LicenseCredit or 0) - credit
	p.Licenses["B" .. i] = true
	Core.Toast(player, ("Treadmill Lv %d! %s work/s"):format(i, Format.Money(L.WorkPerSecond)), "Good")
	Core.Effect("Purchase", { UserId = player.UserId })
	Core.Fire("Upgraded", player, "License")
	Shop.RefreshPads(player)
	s.dirty = true
end

-- Rebirth (2026-12-07): Cash + one pet of the step's rarity or rarer. The cheapest match (lowest rarity,
-- then lowest income) is offered; favorites are never taken.
function Shop.RebirthReq(p)
	local R = Config.Rebirth
	local n = p.Rebirths + 1
	local st = R.Steps[n]
	if n > R.Max or not st then
		return nil
	end
	local need = Data.RarityOrder[st.RequiredPetRarity] or 1
	local guid, bestRank, bestInc
	for g, pet in pairs(p.Pets) do
		local def = Data.Pet[pet.PetId]
		local rank = def and Data.RarityOrder[def.Rarity] or 0
		if rank >= need and not pet.Fav and not pet.Raided then
			local inc = def.IncomePerSecond
			if not guid or rank < bestRank or (rank == bestRank and inc < bestInc) then
				guid, bestRank, bestInc = g, rank, inc
			end
		end
	end
	local cash = p.Cash + math.floor(p.Uncollected or 0)
	local req = {
		Number = n,
		Cost = st.RequiredCash,
		PetRarity = st.RequiredPetRarity,
		PetGUID = guid,
		PetId = guid and p.Pets[guid].PetId or nil,
		-- mit ad (a UI "Gain" oszlopához)
		IncomeMult = st.IncomeMultiplier,
		TrainingMult = st.TrainingMultiplier,
		SlotBonus = st.SlotBonusTotal,
		Unlocks = st.Unlocks,
		Title = st.Title,
		Have = { Cash = cash },
	}
	req.Ok = cash >= req.Cost and guid ~= nil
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
	local req = Shop.RebirthReq(p)
	if not req or not req.Ok then
		return Core.Toast(player, "Rebirth requirements not met yet.", "Warn")
	end
	p.Pets[req.PetGUID] = nil -- the offered pet is consumed
	p.Rebirths += 1
	p.Slots = Config.BarnCapacity(p) -- +1 ingyenes pajtahely
	-- V4: a pénz (a begyűjtetlennel együtt) és a Speed nullázódik; XP / szint és minden tárgy megmarad
	p.Cash = R.ResetCashTo
	p.Uncollected = 0 -- különben a régi kassza azonnal visszagyűjthető
	p.Speed = R.ResetSpeedTo
	p.RunOnlineSeconds = 0
	p.RunHatches = 0
	p.RunNests = {}
	for _, pet in pairs(p.Pets) do
		pet.LegacyActive = nil
	end
	p.LoopCashTokens = 0
	p.LegacyRun = false
	if req.Title then
		p.Titles[req.Title] = true
	end
	local ls = player:FindFirstChild("leaderstats")
	if ls then
		ls.Cash.Value = p.Cash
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
	Shop.ApplyNameTag(player, s)
end

-- Név a fej fölött (szolid, kicsi), fölötte a rang: OWNER / ADMIN / TESTER, különben VIP (ha megvan a pass)
local ROLE_STYLE = {
	OWNER = { Color3.fromRGB(255, 80, 80), Color3.fromRGB(90, 0, 0) },
	ADMIN = { Color3.fromRGB(255, 170, 60), Color3.fromRGB(90, 40, 0) },
	TESTER = { Color3.fromRGB(90, 220, 255), Color3.fromRGB(0, 50, 90) },
	VIP = { Color3.fromRGB(255, 210, 60), Color3.fromRGB(90, 50, 0) },
}
function Shop.ApplyNameTag(player: Player, s)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not head then
		return
	end
	if hum then
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None -- a saját felirat váltja ki
	end
	local old = head:FindFirstChild("VIPTag")
	if old then
		old:Destroy()
	end
	local role = Testers.Role(player)
	if not role and s and s.passes ~= nil and s.passes.VIPPass == true then
		role = "VIP"
	end
	local tag = head:FindFirstChild("NameTag")
	if not tag then
		tag = Instance.new("BillboardGui")
		tag.Name = "NameTag"
		tag.Size = UDim2.fromOffset(160, 44)
		tag.StudsOffset = Vector3.new(0, 2.4, 0)
		tag.AlwaysOnTop = false
		tag.MaxDistance = 70
		tag.LightInfluence = 0
		local function lbl(name, y, h, font)
			local l = Instance.new("TextLabel")
			l.Name = name
			l.BackgroundTransparency = 1
			l.AnchorPoint = Vector2.new(0.5, 1)
			l.Position = UDim2.new(0.5, 0, 0, y)
			l.Size = UDim2.new(1, 0, 0, h)
			l.Font = font
			l.TextScaled = true
			l.TextStrokeTransparency = 0.35
			l.Parent = tag
			return l
		end
		local n = lbl("PlayerName", 44, 20, Enum.Font.GothamBold)
		n.TextColor3 = Color3.fromRGB(245, 248, 255)
		n.TextTransparency = 0.1
		n.TextStrokeColor3 = Color3.fromRGB(20, 25, 40)
		n:SetAttribute("NoTranslate", true)
		local r = lbl("Role", 24, 20, Enum.Font.FredokaOne)
		r:SetAttribute("NoTranslate", true)
		tag.Parent = head
	end
	tag.PlayerName.Text = player.DisplayName
	local st = role and ROLE_STYLE[role]
	tag.Role.Visible = st ~= nil
	if st then
		tag.Role.Text = role
		tag.Role.TextColor3 = st[1]
		tag.Role.TextStrokeColor3 = st[2]
		tag.Role.TextStrokeTransparency = 0
	end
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
	return { Rebirths = p.Rebirths, Stats = p.Stats, Styles = styles, Titles = p.Titles }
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
local RARITY_RANK = {}
for i, r in ipairs(Config.Rarities) do
	RARITY_RANK[r.Id] = i
end

-- csomag-dísz: a legmagasabb elért biom (ha ott nincs, lejjebb) legalább minRarity ritkaságú díszei közül
local function packEggList(p, minRarity: string): { string }
	local need = RARITY_RANK[minRarity] or 1
	for b = Config.HighestBiome(p.Speed, p.Rebirths), 1, -1 do
		local list = {}
		for _, egg in ipairs(Config.Eggs) do
			if egg.Biome == "B" .. b and egg.SpawnWeight > 0 and (RARITY_RANK[egg.Rarity] or 1) >= need then
				table.insert(list, egg.Id)
			end
		end
		if #list > 0 then
			return list
		end
	end
	return { Config.Eggs[1].Id }
end
local function packEggId(p, minRarity: string): string
	local list = packEggList(p, minRarity)
	return list[Core.Rng:NextInteger(1, #list)]
end

-- Fizetős véletlen tárgy esélyei (Roblox-szabály: vásárlás előtt mutatni kell).
-- A dísz egyenletesen a packEggList-ből, a kikelő pet az egg PetPool súlyaiból: a kettő szorzata petenként.
local function packOdds(p, minRarity: string)
	local list = packEggList(p, minRarity)
	local byPet, order = {}, {}
	for _, id in ipairs(list) do
		local pool = Data.Egg[id].PetPool
		local total = 0
		for _, r in ipairs(pool) do
			total += r.Weight
		end
		for _, r in ipairs(pool) do
			if not byPet[r.Pet] then
				byPet[r.Pet] = 0
				table.insert(order, r.Pet)
			end
			byPet[r.Pet] += r.Weight / total / #list
		end
	end
	local rows = {}
	for _, pet in ipairs(order) do
		table.insert(rows, { Pet = pet, Pct = byPet[pet] * 100 })
	end
	table.sort(rows, function(a, b)
		return a.Pct > b.Pct
	end)
	return rows
end
Shop._PackOdds = packOdds -- teszt

local function penEggCount(p): number
	local n = 0
	for _, e in pairs(p.Eggs) do
		if not e.Raided then
			n += 1
		end
	end
	return n
end

-- egyszer vehető csomag már megvan? (Studio-próbavásárlás csak az ülésre jegyzi)
local function oneTimeOwned(s, entry): boolean
	return entry.OneTime ~= nil and (s.profile[entry.OneTime] == true or (s.mockBought ~= nil and s.mockBought[entry.Id] == true))
end

-- Miért nem vehető most (nil = vehető). A kliens a gombokhoz ugyanezt az állapotot kapja a snapshotban.
function Shop.BlockReason(s, entry): string?
	local p = s.profile
	-- országonként tiltott fizetős véletlen tárgy (PolicyService): ott a fix változat jelenik meg helyette
	if entry.RandomItems and s.randomRestricted ~= false then
		return "Not available in your region."
	end
	if entry.FixedFor and s.randomRestricted == false then
		return "Not available in your region."
	end
	if entry.Type == "GamePass" then
		if (s.passes and s.passes[entry.Id]) or (entry.TrainingMultiplier and (s.passMult or 1) >= entry.TrainingMultiplier) then
			return "Already owned."
		end
		if entry.Cosmetic and (p.Styles[entry.Cosmetic] or (s.mockStyles and s.mockStyles[entry.Cosmetic])) then
			return "Already owned."
		end
	end
	if oneTimeOwned(s, entry) then
		return "Already owned."
	end
	if entry.Id == "PenSlot" and ((p.PaidSlots or 0) >= (entry.MaxBuys or 3) or Config.BarnCapacity(p) >= BASE.MaxSlots) then
		return "Max pen slots reached."
	end
	if (entry.Id == "InstantHatch" or entry.Id == "HatchAll") and penEggCount(p) == 0 then
		return "No ornaments in your pen to hatch."
	end
	if entry.Id == "SecondChance" and (p.SecondChances or 0) >= (entry.MaxStored or 10) then
		return "You already have the maximum."
	end
	if entry.ShieldSeconds and not entry.OneTime and (p.ShieldUntil or 0) - os.time() > MON.ShieldMaxSeconds - entry.ShieldSeconds then
		return "Your shield is already at maximum."
	end
	return nil
end

-- a szerveren számolt aktuális ajánlat-értékek (a kliens kártyái ezt mutatják)
function Shop.Quotes(s)
	local p = s.profile
	local buys = p.ProductBuys or {}
	local mockBuys = s.mockBuys or {}
	local biome = Config.HighestBiome(p.Speed, p.Rebirths)
	local inc = s.income or 0
	local out = {}
	for _, e in ipairs(MON.Entries) do
		local q = {}
		if e.SpeedPercent then
			q.Speed = Config.SpeedProductAmount(e.Id, p.Speed)
		end
		if e.IncomeMinutes then
			q.Cash = Config.CashProductAmount(e.Id, inc, biome)
		end
		local why = Shop.BlockReason(s, e)
		if why then
			q.Blocked = why
		end
		if why == "Not available in your region." then
			q.Hidden = true
		elseif e.RandomItems and not why then
			q.Odds = packOdds(p, e.Eggs[1].MinRarity or "Common")
		end
		local n = (buys[e.Id] or 0) + (mockBuys[e.Id] or 0)
		if n > 0 then
			q.Bought = n
		end
		out[e.Id] = q
	end
	return out
end

local function grant(player: Player, entry, mock: boolean, quiet: boolean?)
	local s = Core.S[player]
	if not s then
		return false
	end
	local p = s.profile
	local now = os.time()
	-- ismételhető termékek számlálója (Studio-/tesztelő-próbavásárlás csak az ülésre)
	if entry.Type == "DeveloperProduct" then
		local t = mock and s.mockBuys or p.ProductBuys
		if mock and not t then
			s.mockBuys = {}
			t = s.mockBuys
		end
		t[entry.Id] = (t[entry.Id] or 0) + 1
	end
	local function toast(msg)
		if not quiet then
			Core.Toast(player, msg, "Good")
		end
	end
	if entry.Type == "GamePass" then
		s.passes = s.passes or {}
		s.passes[entry.Id] = true
		player:SetAttribute("Pass_" .. entry.Id, true)
		if entry.TrainingMultiplier then
			s.passMult = math.max(s.passMult or 1, entry.TrainingMultiplier)
			toast(entry.Name .. " active: training x" .. entry.TrainingMultiplier .. "!")
			Shop.RefreshPads(player)
		elseif entry.HatchSpeed then
			toast("Fast Hatch active: ornaments hatch 2x faster!")
		elseif entry.ExtraHatchers then
			toast("Twin Hatchers active: +2 hatchers!")
			Eggs.RenderPlot(player)
		elseif entry.CashMultiplier then
			toast("Double Cash active: pet income x2!")
		elseif entry.CashBonus then
			toast("VIP active: +10% Cash!")
			Shop.ApplyStyles(player)
		end
	end
	if entry.Id == "CocoaTip" then
		toast("Thanks for the cocoa cheer!")
	end
	-- edzés-lendület (Carol Boost 5 / 30 perc): a Carol Boost bankolási plafonjáig
	if entry.DurationSeconds then
		local carol = Config.ProductEntry("CarolBoost10")
		local cap = carol and carol.MaxBankedSeconds or 14400
		p.BoostSeconds = math.min(math.max(cap, p.BoostSeconds or 0), (p.BoostSeconds or 0) + entry.DurationSeconds)
		toast(("Carol Boost: x2 training for %s!"):format(Format.Time(entry.DurationSeconds)))
	end
	if entry.BoostSeconds then
		p.BoostSeconds = (p.BoostSeconds or 0) + entry.BoostSeconds
	end
	-- futási sebesség-boost (csak erre a menetre, legfeljebb 15 perc halmozva)
	if entry.RunBoostSeconds then
		local t = os.clock()
		s.runBoostUntil = math.min(t + 900, math.max(t, s.runBoostUntil or 0) + entry.RunBoostSeconds)
		s.runBoostMult = entry.RunBoostMult or 1.25
		player:SetAttribute("RunBoostUntil", workspace:GetServerTimeNow() + (s.runBoostUntil - t))
		toast("Speed Boost: +25% run speed for 3 minutes!")
	end
	if entry.SpeedPercent then
		local before = p.Speed or 0
		p.Speed = math.min(Config.Speed.Cap, before + Config.SpeedProductAmount(entry.Id, before))
		local got = math.floor(p.Speed - before)
		player:SetAttribute("Speed", math.floor(p.Speed))
		if entry.Id == "SpeedRush" then
			toast(("Speed Rush: +%s Speed!"):format(Format.Money(got)))
		else
			toast(("+%s Speed!"):format(Format.Money(got)))
		end
	end
	if entry.IncomeMinutes then
		local amt = Config.CashProductAmount(entry.Id, Eggs.IncomePerSecond(s), Config.HighestBiome(p.Speed, p.Rebirths))
		Core.AddCash(player, amt)
		toast(("+$%s Cash!"):format(Format.Money(amt)))
	end
	if entry.ShieldSeconds then
		p.ShieldUntil = math.min(now + MON.ShieldMaxSeconds, math.max(now, p.ShieldUntil or 0) + entry.ShieldSeconds)
		player:SetAttribute("ShieldUntil", p.ShieldUntil)
		toast(("Snow Shield: your pen is safe for %s!"):format(Format.Time(p.ShieldUntil - now)))
	end
	if entry.Id == "SecondChance" then
		p.SecondChances = math.min(entry.MaxStored or 10, (p.SecondChances or 0) + 1)
		toast(("Second Chance ready! (%d stored)"):format(p.SecondChances))
	elseif entry.Id == "InstantHatch" then
		p.HatchTokens = (p.HatchTokens or 0) + 1
	elseif entry.Id == "HatchAll" then
		p.HatchAllTokens = (p.HatchAllTokens or 0) + 1
	elseif entry.Id == "PenSlot" then
		p.PaidSlots = math.min(entry.MaxBuys or 3, (p.PaidSlots or 0) + 1)
		p.Slots = Config.BarnCapacity(p)
		Eggs.RenderPlot(player)
		toast("+1 pen slot!")
	end
	if entry.ExtraSlots then
		p.LegacyExtraSlots = (p.LegacyExtraSlots or 0) + entry.ExtraSlots
		p.Slots = Config.BarnCapacity(p)
		Eggs.RenderPlot(player)
	end
	if entry.Title and not mock then
		p.Titles[entry.Title] = true
	end
	if entry.Cosmetic and entry.Cosmetic ~= "ThankYouMessage" then
		if mock then
			s.mockStyles = s.mockStyles or {}
			s.mockStyles[entry.Cosmetic] = true
		else
			p.Styles[entry.Cosmetic] = true
		end
		for _, t in ipairs(Trails.List) do
			if t.Unlock.Kind == "Style" and t.Unlock.Value == entry.Cosmetic then
				p.Trail = t.Id
				p.TrailPicked = true
			end
		end
		if entry.Type == "GamePass" then
			toast(entry.Name .. " unlocked!")
		end
		Shop.ApplyStyles(player)
	end
	if entry.Eggs then
		for _, row in ipairs(entry.Eggs) do
			for _ = 1, row.Count or 1 do
				Eggs.GrantEgg(player, packEggId(p, row.MinRarity or "Common"), { SizeId = row.Size })
			end
		end
	end
	if entry.OneTime then
		if mock then
			s.mockBought = s.mockBought or {}
			s.mockBought[entry.Id] = true
		else
			p[entry.OneTime] = true
		end
		toast("Pack unlocked! Enjoy your rewards!")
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
	local why = Shop.BlockReason(s, entry)
	if why then
		return Core.Toast(player, why, "Warn")
	end
	-- Studio and testers (Testers.luau list): free grant for this session only, no Robux prompt.
	local studio = RunService:IsStudio()
	if studio or Testers.Is(player) then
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
		local Profiles = require(script.Parent.Profiles)
		if s.lockLost then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		for _, id in ipairs(p.ProcessedReceipts) do
			if id == info.PurchaseId then
				-- már jóváírtuk ezen a szerveren, de lehet, hogy a mentés nem ment át:
				-- csak tartós mentés után igazoljuk vissza (dupla jutalom nincs, mert a lista véd)
				if Profiles.Save(player, s, false) then
					return Enum.ProductPurchaseDecision.PurchaseGranted
				end
				return Enum.ProductPurchaseDecision.NotProcessedYet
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

-- Belépéskor: szabad-e fizetős véletlen tárgyat eladni ennek a játékosnak (pl. BE/NL-ben nem).
-- Amíg nem tudjuk (nil) vagy hiba van, tiltottnak vesszük: inkább a fix csomag látszik.
function Shop.CheckPolicy(player: Player)
	local ok, info = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
	local s = Core.S[player]
	if s and ok and info then
		s.randomRestricted = info.ArePaidRandomItemsRestricted == true
		s.dirty = true
	end
end

-- Called when a session starts: real pass ownership.
function Shop.CheckPasses(player: Player)
	for _, e in ipairs(MON.Entries) do
		if e.Type == "GamePass" and e.MarketplaceId and e.MarketplaceId > 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, e.MarketplaceId)
			if ok and owns then
				grant(player, e, false, true)
			end
		end
	end
end

-- Jutalmazott reklám: a játékos önként megnéz egy videót, és megkapja ezt a (Robuxért is kapható) terméket.
-- A jutalom a szokásos ProcessReceipt-úton érkezik meg, mint egy vásárlás.
local AD_REWARD = "RunBoost3"
local adBusy = {}
local function watchAd(player: Player)
	local e = Data.Product[AD_REWARD]
	if adBusy[player] or not e or not e.MarketplaceId then
		return
	end
	adBusy[player] = true
	local ok, res = pcall(function()
		return AdService:ShowRewardedVideoAdAsync(player, AdService:CreateAdRewardFromDevProductId(e.MarketplaceId))
	end)
	adBusy[player] = nil
	if not ok then
		Core.Toast(player, "No ad available right now. Try again later.", "Warn")
	elseif res ~= Enum.ShowAdResult.ShowCompleted then
		Core.Toast(player, "The ad was closed early, so there is no reward.", "Warn")
	end
end
Shop.AdReward = AD_REWARD

function Shop.Start()
	Core.Handle("WatchAd", watchAd)
	Players.PlayerRemoving:Connect(function(player)
		adBusy[player] = nil
	end)
	Core.Handle("Buy", buy)
	Core.Handle("Rebirth", rebirth)
	Core.Handle("BuyLicense", buyLicense)
	Core.Handle("Product", product)
	Core.Handle("EquipTrail", equipTrail)
	setupMarketplace()
end

return Shop
