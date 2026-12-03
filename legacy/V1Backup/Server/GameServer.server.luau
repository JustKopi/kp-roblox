-- Steal The XMas — authoritative game server (beta)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.GameConfig)
local GiftFactory = require(Shared.GiftFactory)
local Format = require(Shared.Format)
local MapBuilder = require(script.Parent.MapBuilder)

local S = Config.UI.Strings
local M = Config.Map

---------------------------------------------------------------- setup
local map = workspace:FindFirstChild("STX_Map") or MapBuilder.Build()
local plotsFolder = map:WaitForChild("Plots")
local offersFolder = map:FindFirstChild("Offers") or Instance.new("Folder")
offersFolder.Name = "Offers"
offersFolder.Parent = map
local depot = map:WaitForChild("Depot")
local preview = workspace:FindFirstChild("GiftPreview")
if preview then
	preview:Destroy()
end

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage
local function remote(name)
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
local ActionRemote = remote("Action")
local StateRemote = remote("State")
local NotifyRemote = remote("Notify")
local FXRemote = remote("FX")

pcall(function()
	PhysicsService:RegisterCollisionGroup("Players")
	PhysicsService:CollisionGroupSetCollidable("Players", "Players", false)
end)

local function now()
	return workspace:GetServerTimeNow()
end
local serverStart = now()
ReplicatedStorage:SetAttribute("ServerStart", serverStart)

---------------------------------------------------------------- data
local store
do
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore(Config.Persistence.ProfileStore)
	end)
	if ok then
		store = res
	else
		warn("[STX] DataStore unavailable, progress will not save: " .. tostring(res))
	end
end

local function defaultData()
	return {
		v = 1,
		cash = Config.Starting.Cash,
		xp = 0,
		rebirths = 0,
		uncollected = 0,
		slotTier = 0,
		lockTier = 0,
		boots = false,
		starterPurchased = false,
		tutorial = 1,
		welcomeUsed = false,
		gifts = {}, -- [tostring(slot)] = {id=, mut=, starter=bool}
	}
end

local Sessions = {} -- [player] = session

local function getGift(sess, slot)
	return sess.data.gifts[tostring(slot)]
end
local function setGift(sess, slot, g)
	sess.data.gifts[tostring(slot)] = g
end

local function levelOf(sess)
	return Config.LevelFromXP(sess.data.xp)
end
local function slotCount(sess)
	return Config.SlotCount(levelOf(sess), sess.data.slotTier)
end

---------------------------------------------------------------- helpers
local function notify(player, key, args, kind)
	local text = S[key] and Format.Sub(S[key], args) or key
	NotifyRemote:FireClient(player, text, kind or "info")
end
local function notifyText(player, text, kind)
	NotifyRemote:FireClient(player, text, kind or "info")
end

local function hrpOf(player)
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end

local function plotCF(index)
	local c = M.PlotCenters[index]
	return CFrame.new(c[1], c[2], c[3]) * CFrame.Angles(0, math.rad(M.PlotYaw[index]), 0)
end

local function insidePlot(index, pos, margin)
	margin = margin or 0
	local l = plotCF(index):PointToObjectSpace(pos)
	return math.abs(l.X) <= M.PlotSize[1] / 2 + margin and math.abs(l.Z) <= M.PlotSize[3] / 2 + margin and l.Y < 18
end

local function playerIncome(sess)
	local total = 0
	for k, g in pairs(sess.data.gifts) do
		if not g.carrying and not g.stolenBy then
			local st = GiftFactory.Stats(g.id, g.mut)
			total += st.Income
		end
	end
	return total * Config.IncomeMultiplier(levelOf(sess), sess.data.rebirths)
end

local function updateLeaderstats(player)
	local sess = Sessions[player]
	local ls = player:FindFirstChild("leaderstats")
	if not (sess and ls) then
		return
	end
	ls.Cash.Value = math.floor(sess.data.cash)
	ls.Level.Value = levelOf(sess)
	ls.Rebirths.Value = sess.data.rebirths
end

local pushState -- forward

local function addXP(player, amount, reason)
	local sess = Sessions[player]
	if not sess or amount <= 0 then
		return
	end
	local before = levelOf(sess)
	local maxXP = Config.TotalXPForLevel(Config.Progression.MaxLevel)
	sess.data.xp = math.min(sess.data.xp + amount, maxXP)
	local after = levelOf(sess)
	FXRemote:FireClient(player, "xp", amount)
	if after > before then
		notify(player, "LevelUp", { level = after }, "level")
		FXRemote:FireClient(player, "levelup", after)
		if Config.Progression.LevelSlotRewards[tostring(after)] then
			notify(player, "SlotsReward", nil, "good")
		end
		if after == Config.Progression.UnlockLevels.Steal then
			notifyText(player, "🎁 You can now take gifts from open cabins!", "good")
		elseif after == Config.Progression.UnlockLevels.Sprint then
			notifyText(player, "❄ Snowstep Boots unlocked in the Gear Shop!", "good")
		elseif after == Config.Rebirth.RequiredLevel then
			notifyText(player, "✨ Rebirth unlocked!", "good")
		end
		sess.plot:SetAttribute("OwnerLevel", after)
	end
	updateLeaderstats(player)
end

local function addCash(player, amount)
	local sess = Sessions[player]
	if not sess then
		return
	end
	sess.data.cash = math.clamp(sess.data.cash + amount, 0, Config.Server.MaxCash)
	updateLeaderstats(player)
end

local function freeSlot(sess, excludeStarter)
	local count = slotCount(sess)
	for i = excludeStarter and 2 or 1, count do
		if not getGift(sess, i) and not sess.reserved[i] then
			return i
		end
	end
	return nil
end

local function advanceTutorial(player, step)
	local sess = Sessions[player]
	if sess and sess.data.tutorial == step then
		sess.data.tutorial = step + 1
		if sess.data.tutorial == 5 then
			notify(player, "TutorialDone", nil, "good")
		end
		pushState(player)
	end
end

---------------------------------------------------------------- plot visuals
local function rarityColor(r)
	local c = Config.Rarities[r].Color
	return Color3.fromRGB(c[1], c[2], c[3])
end

local refreshPlot -- forward
local beginStealPrompt -- forward

local function slotPart(plot, i)
	return plot.Slots:FindFirstChild("Slot" .. i)
end

local function clearSlotModel(plot, i)
	local ped = slotPart(plot, i)
	local m = ped and ped:FindFirstChild("Gift")
	if m then
		m:Destroy()
	end
end

local function placeSlotModel(player, sess, i, g)
	local plot = sess.plot
	local ped = slotPart(plot, i)
	clearSlotModel(plot, i)
	local m = GiftFactory.Build(g.id, g.mut)
	m.Name = "Gift"
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	local face = plotCF(plot:GetAttribute("PlotIndex")).Rotation
	m:PivotTo(CFrame.new(ped.Position + Vector3.new(0, ped.Size.Y / 2, 0)) * face * CFrame.Angles(0, math.pi, 0))
	m:SetAttribute("Slot", i)
	m:SetAttribute("OwnerUserId", player.UserId)
	m:SetAttribute("Starter", g.starter == true)
	if not g.starter then
		local pr = Instance.new("ProximityPrompt")
		pr.Name = "StealPrompt"
		pr.ActionText = "Steal"
		pr.ObjectText = GiftFactory.DisplayName(g.id, g.mut)
		pr.HoldDuration = Config.Carry.StealHoldSeconds
		pr.MaxActivationDistance = 9
		pr.RequiresLineOfSight = false
		pr.KeyboardKeyCode = Enum.KeyCode.E
		pr.Parent = m.PrimaryPart
		beginStealPrompt(pr, player, i)
	end
	m.Parent = ped
end

local function slotLabel(sess, i)
	local plot = sess.plot
	local ped = slotPart(plot, i)
	local label = ped.SlotLabel.Text
	local count = slotCount(sess)
	local g = getGift(sess, i)
	if i > count then
		label.Text = "🔒 Locked slot"
		label.TextColor3 = Color3.fromRGB(160, 170, 185)
	elseif g and g.stolenBy then
		label.Text = "🚨 Being stolen!"
		label.TextColor3 = Color3.fromRGB(255, 110, 120)
	elseif g and g.carrying then
		label.Text = "🎁 On the way…"
		label.TextColor3 = Color3.fromRGB(255, 239, 201)
	elseif g then
		local st = GiftFactory.Stats(g.id, g.mut)
		label.Text = (g.starter and "🛡 " or "") .. st.Name .. "\n" .. st.Rarity .. " • $" .. Format.Money(st.Income) .. "/s"
		label.TextColor3 = rarityColor(st.Rarity)
	elseif sess.reserved[i] then
		label.Text = "Reserved"
		label.TextColor3 = Color3.fromRGB(255, 239, 201)
	else
		label.Text = i == 1 and "🛡 Safe slot" or "Empty"
		label.TextColor3 = Color3.fromRGB(255, 239, 201)
	end
	ped.Transparency = i > count and 0.6 or 0
end

refreshPlot = function(player)
	local sess = Sessions[player]
	if not sess then
		return
	end
	for i = 1, M.MaxSlots do
		local g = getGift(sess, i)
		local ped = slotPart(sess.plot, i)
		local existing = ped:FindFirstChild("Gift")
		local shouldShow = g and not g.carrying and not g.stolenBy
		if shouldShow then
			local key = g.id .. "|" .. (g.mut or "None")
			if not existing or existing:GetAttribute("Key") ~= key then
				placeSlotModel(player, sess, i, g)
				ped.Gift:SetAttribute("Key", key)
			end
		elseif existing then
			existing:Destroy()
		end
		slotLabel(sess, i)
	end
end

---------------------------------------------------------------- carry
local function setMovement(player)
	local sess = Sessions[player]
	local _, hum = hrpOf(player)
	if not (sess and hum) then
		return
	end
	local t = now()
	if sess.stunUntil and t < sess.stunUntil then
		hum.WalkSpeed = 0
		hum.JumpHeight = 0
		hum.JumpPower = 0
	elseif sess.carry then
		hum.WalkSpeed = Config.Movement.CarrySpeed
		hum.JumpHeight = 0
		hum.JumpPower = 0
	elseif sess.sprintUntil and t < sess.sprintUntil then
		hum.WalkSpeed = Config.Tools.snowstep_boots.Speed
		hum.JumpHeight = Config.Movement.JumpHeight
		hum.JumpPower = 50
	else
		hum.WalkSpeed = Config.Movement.WalkSpeed
		hum.JumpHeight = Config.Movement.JumpHeight
		hum.JumpPower = 50
	end
end

local function attachCarryModel(player, giftId, mut, stolen)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return nil
	end
	local m = GiftFactory.Build(giftId, mut)
	m.Name = "CarriedGift"
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = false
			p.Massless = true
			p.CanCollide = false
		end
	end
	m:PivotTo(head.CFrame * CFrame.new(0, 1.2, 0))
	local w = Instance.new("WeldConstraint")
	w.Part0 = head
	w.Part1 = m.PrimaryPart
	w.Parent = m.PrimaryPart
	if stolen then
		local h = Instance.new("Highlight")
		h.FillTransparency = 1
		h.OutlineColor = Color3.fromRGB(255, 201, 87)
		h.OutlineTransparency = 0.1
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.Parent = m
		MapBuilder.Billboard(m.PrimaryPart, "🚨 THIEF", Color3.fromRGB(255, 110, 120), 3, UDim2.fromOffset(140, 34))
	end
	m.Parent = char
	-- unequip tools while carrying
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum:UnequipTools()
	end
	return m
end

local function endCarry(player)
	local sess = Sessions[player]
	if not sess or not sess.carry then
		return nil
	end
	local c = sess.carry
	sess.carry = nil
	if c.model then
		c.model:Destroy()
	end
	if c.toSlot then
		sess.reserved[c.toSlot] = nil
	end
	setMovement(player)
	return c
end

-- Return a stolen gift to its original owner (bonk / drop / timeout / death / lock).
local function returnStolen(thief, reasonKey)
	local sess = Sessions[thief]
	local c = sess and sess.carry
	if not c or c.kind ~= "stolen" then
		return
	end
	endCarry(thief)
	local owner = Players:GetPlayerByUserId(c.fromUserId)
	local os_ = owner and Sessions[owner]
	if os_ then
		local g = getGift(os_, c.fromSlot)
		if g then
			g.stolenBy = nil
			os_.giftProtect[c.fromSlot] = now() + Config.Carry.GiftReturnLockSeconds
		end
		refreshPlot(owner)
		notify(owner, "Returned", { gift = GiftFactory.DisplayName(c.giftId, c.mut) }, "good")
		pushState(owner)
	end
	if sess then
		refreshPlot(thief)
	end
	if reasonKey then
		notify(thief, reasonKey, nil, "bad")
	end
	pushState(thief)
end

-- Bought gift that never reached the claim area: put it home anyway.
local function finishBoughtCarry(player)
	local sess = Sessions[player]
	local c = sess and sess.carry
	if not c or c.kind ~= "bought" then
		return
	end
	endCarry(player)
	local g = getGift(sess, c.toSlot)
	if g then
		g.carrying = nil
	end
	refreshPlot(player)
	pushState(player)
end

local function dropCarry(player, reason)
	local sess = Sessions[player]
	if not sess or not sess.carry then
		return
	end
	if sess.carry.kind == "stolen" then
		returnStolen(player, reason)
	else
		finishBoughtCarry(player)
	end
end

local function claimCarry(player)
	local sess = Sessions[player]
	local c = sess and sess.carry
	if not c then
		return
	end
	if c.kind == "bought" then
		endCarry(player)
		local g = getGift(sess, c.toSlot)
		if g then
			g.carrying = nil
		end
		notify(player, "NewGift", { gift = GiftFactory.DisplayName(c.giftId, c.mut) }, "good")
		FXRemote:FireClient(player, "claim", c.toSlot)
		if g and g.starter then
			advanceTutorial(player, 2)
		else
			advanceTutorial(player, 2)
		end
	else
		-- stolen: transfer ownership
		local owner = Players:GetPlayerByUserId(c.fromUserId)
		local os_ = owner and Sessions[owner]
		local toSlot = c.toSlot
		endCarry(player)
		local valid = false
		if os_ and not os_.closing then
			local g = getGift(os_, c.fromSlot)
			if g and g.stolenBy == player.UserId then
				valid = true
				setGift(os_, c.fromSlot, nil)
				os_.recoveryUntil = now() + Config.Carry.OwnerRecoverySeconds
				refreshPlot(owner)
				notify(owner, "Lost", { gift = GiftFactory.DisplayName(c.giftId, c.mut) }, "bad")
				notifyText(owner, "🛡 Recovery shield 20s — your cabin is safe for a moment.", "info")
				pushState(owner)
				os_.dirty = true
			end
		end
		if not valid then
			notifyText(player, "The gift went back to its owner.", "bad")
			refreshPlot(player)
			pushState(player)
			return
		end
		setGift(sess, toSlot, { id = c.giftId, mut = c.mut, guid = c.guid })
		sess.giftProtect[toSlot] = now() + Config.Carry.ClaimProtectionSeconds
		sess.active = true
		local xpKey = c.guid or (c.giftId .. c.fromUserId)
		local last = sess.stealXP[xpKey] or 0
		if now() - last > Config.Progression.StealXPGiftCooldownSeconds then
			sess.stealXP[xpKey] = now()
			addXP(player, Config.Progression.XP.Steal)
		end
		notify(player, "NewGift", { gift = GiftFactory.DisplayName(c.giftId, c.mut) }, "good")
		FXRemote:FireClient(player, "claim", toSlot)
	end
	sess.dirty = true
	refreshPlot(player)
	pushState(player)
end

---------------------------------------------------------------- state push
local function lockInfo(sess)
	local t = now()
	return {
		lockedUntil = sess.lockUntil or 0,
		cooldownUntil = sess.lockCooldownUntil or 0,
		welcomeUntil = sess.welcomeUntil or 0,
		recoveryUntil = sess.recoveryUntil or 0,
		now = t,
	}
end

pushState = function(player)
	local sess = Sessions[player]
	if not sess then
		return
	end
	local d = sess.data
	local lvl = levelOf(sess)
	local gifts = {}
	for i = 1, M.MaxSlots do
		local g = getGift(sess, i)
		if g then
			local st = GiftFactory.Stats(g.id, g.mut)
			gifts[tostring(i)] = {
				id = g.id,
				mut = g.mut,
				name = st.Name,
				rarity = st.Rarity,
				income = st.Income,
				sell = st.Sell,
				starter = g.starter == true,
				busy = (g.carrying or g.stolenBy) and true or false,
			}
		end
	end
	local carry = nil
	if sess.carry then
		carry = {
			name = GiftFactory.DisplayName(sess.carry.giftId, sess.carry.mut),
			kind = sess.carry.kind,
			endsAt = sess.carry.started + Config.Carry.TimeoutSeconds,
		}
	end
	StateRemote:FireClient(player, {
		cash = d.cash,
		uncollected = d.uncollected,
		xp = d.xp,
		level = lvl,
		levelXP = d.xp - Config.TotalXPForLevel(lvl),
		levelNeed = Config.XPToNextLevel(lvl),
		rebirths = d.rebirths,
		income = playerIncome(sess),
		slots = slotCount(sess),
		slotTier = d.slotTier,
		lockTier = d.lockTier,
		boots = d.boots,
		starterPurchased = d.starterPurchased,
		tutorial = d.tutorial,
		gifts = gifts,
		carry = carry,
		lock = lockInfo(sess),
		sprintUntil = sess.sprintUntil or 0,
		sprintCooldownUntil = sess.sprintCooldownUntil or 0,
		plotIndex = sess.plot:GetAttribute("PlotIndex"),
		saving = store ~= nil,
	})
end

---------------------------------------------------------------- offers (conveyor / shelves / sleigh)
local Offers = {} -- [offerId] = offer
local offerCounter = 0

local function rollMutation()
	local chances = {}
	local storm = ReplicatedStorage:GetAttribute("SnowActive")
	for name, mu in pairs(Config.Mutations) do
		chances[name] = storm and Config.Events.Snowstorm.MutationChances[name] or mu.Chance
	end
	local r = math.random()
	local acc = 0
	for _, name in ipairs({ "Candy", "Golden", "Frozen", "None" }) do
		acc += chances[name] or 0
		if r <= acc then
			return name
		end
	end
	return "None"
end

local function rollGift(filterRarity)
	local total = 0
	local pool = {}
	for _, g in ipairs(Config.Gifts) do
		if not filterRarity or g.Rarity == filterRarity then
			table.insert(pool, g)
			total += g.SpawnWeight
		end
	end
	local r = math.random() * total
	for _, g in ipairs(pool) do
		r -= g.SpawnWeight
		if r <= 0 then
			return g.Id
		end
	end
	return pool[#pool].Id
end

local tryBuyOffer -- forward

local function createOffer(kind, giftId, mut, cf, priceOverride, lifetime)
	offerCounter += 1
	local id = "o" .. offerCounter
	local st = GiftFactory.Stats(giftId, mut)
	local price = priceOverride or st.Buy
	local m = GiftFactory.Build(giftId, mut)
	m.Name = id
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.Anchored = true
		end
	end
	m:PivotTo(cf)
	local pr = Instance.new("ProximityPrompt")
	pr.Name = "BuyPrompt"
	pr.ActionText = "Buy $" .. Format.Money(price)
	pr.ObjectText = st.Name .. " (" .. st.Rarity .. ")"
	pr.HoldDuration = Config.Carry.BuyHoldSeconds
	pr.MaxActivationDistance = 10
	pr.RequiresLineOfSight = false
	pr.Parent = m.PrimaryPart
	local bb = MapBuilder.Billboard(m.PrimaryPart, st.Name .. "\n" .. st.Rarity .. " • $" .. Format.Money(price) .. "\n+$" .. Format.Money(st.Income) .. "/s", rarityColor(st.Rarity), 3.2, UDim2.fromOffset(200, 66))
	bb.MaxDistance = 60
	m.Parent = offersFolder
	local offer = {
		id = id,
		kind = kind,
		giftId = giftId,
		mut = mut,
		price = price,
		model = m,
		spawned = now(),
		lifetime = lifetime,
		baseCF = cf,
	}
	Offers[id] = offer
	pr.Triggered:Connect(function(player)
		tryBuyOffer(player, offer)
	end)
	return offer
end

local function removeOffer(offer)
	Offers[offer.id] = nil
	if offer.model then
		offer.model:Destroy()
	end
end

local function countConveyor()
	local n = 0
	for _, o in pairs(Offers) do
		if o.kind == "conveyor" then
			n += 1
		end
	end
	return n
end

local convY = M.ConveyorPosition[2] + M.ConveyorSize[2] / 2
local function spawnConveyorOffer(giftId, mut)
	if countConveyor() >= Config.Spawns.MaxOffers then
		return
	end
	giftId = giftId or rollGift()
	mut = mut or rollMutation()
	createOffer("conveyor", giftId, mut, CFrame.new(M.ConveyorStart[1], convY, 0) * CFrame.Angles(0, math.pi, 0), nil, Config.Spawns.OfferLifetimeSeconds)
end

local plazaTop = M.CenterPosition[2] + M.CenterSize[2] / 2
local starterOffer
local function ensureStarterOffer()
	if starterOffer and starterOffer.model and starterOffer.model.Parent then
		return
	end
	local p = M.StarterShelf
	starterOffer = createOffer("starter", Config.Starting.StarterGiftId, "None", CFrame.new(p[1], plazaTop + 3.3, p[3]) * CFrame.Angles(0, math.pi, 0), Config.Starting.StarterPrice, nil)
	starterOffer.model.PrimaryPart.BuyPrompt.ActionText = "Get starter $" .. Config.Starting.StarterPrice
end

local shelfOffers = {}
local function restockShelves()
	for i = 1, Config.Spawns.ShelfCount do
		if shelfOffers[i] then
			removeOffer(shelfOffers[i])
			shelfOffers[i] = nil
		end
		local p = M.RestockShelves[i]
		local giftId = rollGift(Config.Spawns.ShelfRarities[i])
		shelfOffers[i] = createOffer("shelf", giftId, rollMutation(), CFrame.new(p[1], plazaTop + 3.3, p[3]) * CFrame.Angles(0, math.pi, 0), nil, nil)
		shelfOffers[i].shelf = i
	end
end

local sleighOffer
local function spawnSleigh()
	local E = Config.Events.DawnSleigh
	if sleighOffer then
		removeOffer(sleighOffer)
	end
	local p = M.EventPad
	sleighOffer = createOffer("sleigh", E.GiftId, E.Mutation, CFrame.new(p[1], plazaTop + 0.4, p[3]), E.Price, E.DurationSeconds)
	FXRemote:FireAllClients("sleigh", Vector3.new(p[1], plazaTop + 1, p[3]))
end

tryBuyOffer = function(player, offer)
	local sess = Sessions[player]
	if not sess or not Offers[offer.id] then
		return notify(player, "Claimed", nil, "bad")
	end
	local hrp, hum = hrpOf(player)
	if not hrp or not hum or hum.Health <= 0 then
		return
	end
	if (hrp.Position - offer.model:GetPivot().Position).Magnitude > 14 then
		return notify(player, "TooFar", nil, "bad")
	end
	if sess.carry then
		return notify(player, "Busy", nil, "bad")
	end
	local isStarter = offer.kind == "starter"
	if isStarter then
		if sess.data.starterPurchased then
			return notify(player, "StarterOnly", nil, "bad")
		end
	elseif not sess.data.starterPurchased then
		return notifyText(player, "🛡 Get your free-ish starter gift first (Starter shelf)!", "bad")
	end
	local price = offer.price
	if sess.data.cash < price then
		return notify(player, "NoCash", { cash = Format.Money(price - sess.data.cash) }, "bad")
	end
	local slot
	if isStarter then
		slot = 1
		if getGift(sess, 1) then
			return notify(player, "Full", nil, "bad")
		end
	else
		slot = freeSlot(sess, true)
		if not slot then
			return notify(player, "Full", nil, "bad")
		end
	end
	-- commit
	addCash(player, -price)
	if isStarter then
		sess.data.starterPurchased = true
	else
		removeOffer(offer)
		if offer.kind == "shelf" then
			shelfOffers[offer.shelf] = nil
		elseif offer.kind == "sleigh" then
			sleighOffer = nil
			notifyText(player, "✨ You got the Golden Solstice Harp!", "good")
		end
	end
	setGift(sess, slot, { id = offer.giftId, mut = offer.mut, starter = isStarter or nil, carrying = true, guid = HttpService:GenerateGUID(false) })
	sess.active = true
	sess.reserved[slot] = true
	sess.carry = {
		kind = "bought",
		giftId = offer.giftId,
		mut = offer.mut,
		toSlot = slot,
		started = now(),
	}
	sess.carry.model = attachCarryModel(player, offer.giftId, offer.mut, false)
	setMovement(player)
	if now() - (sess.lastBuyXP or 0) >= Config.Progression.BuyXPCooldownSeconds then
		sess.lastBuyXP = now()
		addXP(player, Config.Progression.XP.Buy)
	end
	notify(player, "Bought", { item = GiftFactory.DisplayName(offer.giftId, offer.mut) }, "good")
	notifyText(player, "🏠 Carry it home to your cabin!", "info")
	if isStarter then
		advanceTutorial(player, 1)
	end
	sess.dirty = true
	refreshPlot(player)
	pushState(player)
end

---------------------------------------------------------------- stealing
local holdStarts = {} -- [prompt][player] = time

beginStealPrompt = function(prompt, owner, slot)
	holdStarts[prompt] = {}
	prompt.PromptButtonHoldBegan:Connect(function(p)
		holdStarts[prompt][p] = now()
	end)
	prompt.PromptButtonHoldEnded:Connect(function(p)
		holdStarts[prompt][p] = nil
	end)
	prompt.Destroying:Connect(function()
		holdStarts[prompt] = nil
	end)
	prompt.Triggered:Connect(function(thief)
		local started = holdStarts[prompt] and holdStarts[prompt][thief]
		if holdStarts[prompt] then
			holdStarts[prompt][thief] = nil
		end
		if not started or now() - started < Config.Carry.StealHoldSeconds - 0.1 then
			return
		end
		local ts = Sessions[thief]
		local os_ = Sessions[owner]
		if not ts or not os_ or thief == owner or ts.closing or os_.closing then
			return
		end
		local t = now()
		local hrp, hum = hrpOf(thief)
		if not hrp or not hum or hum.Health <= 0 then
			return
		end
		if (ts.stunUntil or 0) > t then
			return
		end
		-- line of sight: no walls between thief and gift
		local giftModel = prompt.Parent and prompt.Parent.Parent
		if giftModel then
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { thief.Character, os_.plot.Slots }
			local target = prompt.Parent.Position
			local hit = workspace:Raycast(hrp.Position, target - hrp.Position, params)
			if hit and hit.Instance.CanCollide then
				return notify(thief, "TooFar", nil, "bad")
			end
		end
		if levelOf(ts) < Config.Progression.UnlockLevels.Steal then
			return notifyText(thief, "Reach Lv 2 to take gifts (buy & collect to earn XP)", "bad")
		end
		if ts.carry then
			return notify(thief, "AlreadyStealing", nil, "bad")
		end
		if (os_.lockUntil or 0) > t then
			return notify(thief, "ShieldBlocked", nil, "bad")
		end
		if (os_.welcomeUntil or 0) > t then
			return notifyText(thief, "🛡 New player shield — try another cabin", "bad")
		end
		if (os_.recoveryUntil or 0) > t then
			return notifyText(thief, "🛡 This cabin has a recovery shield", "bad")
		end
		if (os_.giftProtect[slot] or 0) > t then
			return notify(thief, "Protected", nil, "bad")
		end
		if (ts.pairCooldown[owner.UserId] or 0) > t then
			return notify(thief, "StealCooldown", nil, "bad")
		end
		local g = getGift(os_, slot)
		if not g or g.starter or g.carrying or g.stolenBy then
			return notify(thief, "Claimed", nil, "bad")
		end
		for _, other in pairs(Sessions) do
			if other.carry and other.carry.kind == "stolen" and other.carry.fromUserId == owner.UserId then
				return notifyText(thief, "Someone is already taking a gift here", "bad")
			end
		end
		local ped = slotPart(os_.plot, slot)
		if (hrp.Position - ped.Position).Magnitude > 10 then
			return notify(thief, "TooFar", nil, "bad")
		end
		local toSlot = freeSlot(ts, true)
		if not toSlot then
			return notify(thief, "Full", nil, "bad")
		end
		-- start carry
		ts.welcomeUntil = 0 -- attacking ends your own welcome shield
		ts.recoveryUntil = 0
		ts.pairCooldown[owner.UserId] = t + Config.Carry.PairCooldownSeconds
		g.stolenBy = thief.UserId
		ts.reserved[toSlot] = true
		ts.carry = {
			kind = "stolen",
			giftId = g.id,
			mut = g.mut,
			guid = g.guid,
			fromUserId = owner.UserId,
			fromSlot = slot,
			toSlot = toSlot,
			started = t,
		}
		ts.carry.model = attachCarryModel(thief, g.id, g.mut, true)
		setMovement(thief)
		refreshPlot(owner)
		refreshPlot(thief)
		notify(owner, "Stolen", { player = thief.DisplayName, gift = GiftFactory.DisplayName(g.id, g.mut) }, "alert")
		notifyText(owner, "🍬 Chase them and click to BONK with your Candy Cane!", "alert")
		notify(thief, "Carrying", { gift = GiftFactory.DisplayName(g.id, g.mut) }, "good")
		FXRemote:FireClient(owner, "alert")
		pushState(owner)
		pushState(thief)
	end)
end

---------------------------------------------------------------- bonk tool
local function makeBonkTool()
	local tool = Instance.new("Tool")
	tool.Name = "Candy Cane"
	tool.ToolTip = "Bonk thieves to get your gift back"
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool.GripPos = Vector3.new(0, -1.2, 0)
	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Size = Vector3.new(0.4, 4, 0.4)
	handle.Color = Color3.fromRGB(245, 250, 255)
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.Parent = tool
	for k = -3, 3 do
		local s = Instance.new("Part")
		s.Name = "Stripe"
		s.Size = Vector3.new(0.45, 0.25, 0.45)
		s.Color = Color3.fromRGB(201, 57, 76)
		s.CanCollide = false
		s.Massless = true
		s.CFrame = handle.CFrame * CFrame.new(0, k * 0.55, 0) * CFrame.Angles(0, 0, math.rad(20))
		local w = Instance.new("WeldConstraint")
		w.Part0 = handle
		w.Part1 = s
		w.Parent = s
		s.Parent = tool
	end
	local hook = Instance.new("Part")
	hook.Name = "Hook"
	hook.Shape = Enum.PartType.Ball
	hook.Size = Vector3.new(1, 1, 1)
	hook.Color = Color3.fromRGB(201, 57, 76)
	hook.CanCollide = false
	hook.Massless = true
	hook.CFrame = handle.CFrame * CFrame.new(0.35, 2.1, 0)
	local w = Instance.new("WeldConstraint")
	w.Part0 = handle
	w.Part1 = hook
	w.Parent = hook
	hook.Parent = tool
	return tool
end

local function doBonk(player)
	local sess = Sessions[player]
	if not sess or sess.carry then
		return
	end
	local t = now()
	local B = Config.Tools.candy_cane_bonk
	if (sess.bonkReady or 0) > t then
		return
	end
	sess.bonkReady = t + B.CooldownSeconds
	local hrp, hum = hrpOf(player)
	if not hrp or not hum or hum.Health <= 0 or (sess.stunUntil or 0) > t then
		return
	end
	FXRemote:FireAllClients("swing", player.UserId)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- find the nearest thief carrying MY gift
	local best, bestD
	for other, os_ in pairs(Sessions) do
		if other ~= player and os_.carry and os_.carry.kind == "stolen" and os_.carry.fromUserId == player.UserId then
			local ohrp = hrpOf(other)
			if ohrp then
				local delta = ohrp.Position - hrp.Position
				local d = delta.Magnitude
				local flat = Vector3.new(delta.X, 0, delta.Z)
				local facing = flat.Magnitude < 0.1 or hrp.CFrame.LookVector:Dot(flat.Unit) >= math.cos(math.rad(B.ConeDegrees / 2 + 15))
				params.FilterDescendantsInstances = { player.Character, other.Character }
				local hit = workspace:Raycast(hrp.Position, delta, params)
				local clear = not hit or not hit.Instance.CanCollide
				if d <= B.Range + 2 and facing and clear and (not bestD or d < bestD) then
					best, bestD = other, d
				end
			end
		end
	end
	if not best then
		return
	end
	local bs = Sessions[best]
	if (bs.stunImmuneUntil or 0) > t then
		return
	end
	local ohrp = hrpOf(best)
	returnStolen(best, "Bonked")
	bs.stunUntil = t + B.StunSeconds
	bs.stunImmuneUntil = t + B.TargetImmunitySeconds
	setMovement(best)
	task.delay(B.StunSeconds + 0.05, function()
		if best.Parent then
			setMovement(best)
		end
	end)
	FXRemote:FireAllClients("bonk", ohrp and ohrp.Position or hrp.Position)
	notifyText(player, "🍬 BONK! Gift saved!", "good")
end

---------------------------------------------------------------- lock
local function setBarrier(sess, on)
	local b = sess.plot:FindFirstChild("Barrier")
	if b then
		b.Transparency = on and 0.35 or 1
	end
	for i = 1, M.MaxSlots do
		local ped = slotPart(sess.plot, i)
		local g = ped:FindFirstChild("Gift")
		local pr = g and g.PrimaryPart and g.PrimaryPart:FindFirstChild("StealPrompt")
		if pr then
			pr.Enabled = not on
		end
	end
end

local function lockPlot(player)
	local sess = Sessions[player]
	if not sess then
		return
	end
	local t = now()
	if (sess.lockUntil or 0) > t then
		return notify(player, "Locked", { seconds = math.ceil(sess.lockUntil - t) }, "info")
	end
	if (sess.lockCooldownUntil or 0) > t then
		return notify(player, "LockCooldown", { seconds = math.ceil(sess.lockCooldownUntil - t) }, "bad")
	end
	local dur = Config.LockDuration(sess.data.lockTier)
	sess.lockUntil = t + dur
	sess.lockCooldownUntil = sess.lockUntil + Config.Lock.CooldownAfterEndSeconds
	setBarrier(sess, true)
	notifyText(player, "🔒 Cabin locked for " .. dur .. "s", "good")
	advanceTutorial(player, 4)
	-- eject intruders / return gifts they hold
	for other, os_ in pairs(Sessions) do
		if other ~= player then
			if os_.carry and os_.carry.kind == "stolen" and os_.carry.fromUserId == player.UserId then
				local ohrp = hrpOf(other)
				if ohrp and insidePlot(sess.plot:GetAttribute("PlotIndex"), ohrp.Position, 2) then
					returnStolen(other, "ShieldBlocked")
				end
			end
		end
	end
	pushState(player)
end

---------------------------------------------------------------- upgrades / shop / rebirth / sell
local function buyUpgrade(player, kind)
	local sess = Sessions[player]
	if not sess then
		return
	end
	local list = kind == "slots" and Config.Upgrades.Slots or Config.Upgrades.Lock
	local tierKey = kind == "slots" and "slotTier" or "lockTier"
	local nextTier = sess.data[tierKey] + 1
	local up = list[nextTier]
	if not up then
		return notify(player, "Maxed", nil, "bad")
	end
	if sess.data.cash < up.Cost then
		return notify(player, "NoCash", { cash = Format.Money(up.Cost - sess.data.cash) }, "bad")
	end
	addCash(player, -up.Cost)
	sess.data[tierKey] = nextTier
	notifyText(player, kind == "slots" and "⬆ +2 gift slots!" or "⬆ Lock lasts longer!", "good")
	sess.dirty = true
	refreshPlot(player)
	pushState(player)
end

local function buyTool(player, toolId)
	local sess = Sessions[player]
	if not sess or toolId ~= "snowstep_boots" then
		return
	end
	local T = Config.Tools.snowstep_boots
	if sess.data.boots then
		return notify(player, "Owned", nil, "info")
	end
	if levelOf(sess) < T.RequiredLevel then
		return notifyText(player, "Need Lv " .. T.RequiredLevel, "bad")
	end
	if sess.data.cash < T.Price then
		return notify(player, "NoCash", { cash = Format.Money(T.Price - sess.data.cash) }, "bad")
	end
	addCash(player, -T.Price)
	sess.data.boots = true
	notifyText(player, "❄ Snowstep Boots! Press Sprint (Shift / Q) to dash.", "good")
	sess.dirty = true
	pushState(player)
end

local function sprint(player)
	local sess = Sessions[player]
	if not sess or not sess.data.boots then
		return
	end
	local T = Config.Tools.snowstep_boots
	local t = now()
	if sess.carry then
		return notify(player, "Busy", nil, "bad")
	end
	if levelOf(sess) < T.RequiredLevel then
		return
	end
	if (sess.sprintCooldownUntil or 0) > t then
		return
	end
	sess.sprintUntil = t + T.ActiveSeconds
	sess.sprintCooldownUntil = t + T.ActiveSeconds + T.CooldownSeconds
	setMovement(player)
	task.delay(T.ActiveSeconds + 0.05, function()
		if player.Parent then
			setMovement(player)
		end
	end)
	pushState(player)
end

local function sellGift(player, slot)
	local sess = Sessions[player]
	if not sess or type(slot) ~= "number" then
		return
	end
	slot = math.floor(slot)
	local g = getGift(sess, slot)
	if not g or g.starter or g.carrying or g.stolenBy then
		return notify(player, "Invalid", nil, "bad")
	end
	local hrp = hrpOf(player)
	local desk = depot:FindFirstChild("SellDesk")
	if not hrp or not desk or (hrp.Position - desk.PrimaryPart.Position).Magnitude > 16 then
		return notifyText(player, "Go to the 💰 Sell Desk to sell", "bad")
	end
	local st = GiftFactory.Stats(g.id, g.mut)
	setGift(sess, slot, nil)
	addCash(player, st.Sell)
	addXP(player, Config.Progression.XP.Sell)
	notify(player, "Sold", { cash = Format.Money(st.Sell) }, "good")
	FXRemote:FireClient(player, "cash", st.Sell)
	sess.dirty = true
	refreshPlot(player)
	pushState(player)
end

local function rebirth(player)
	local sess = Sessions[player]
	if not sess then
		return
	end
	local d = sess.data
	if d.rebirths >= Config.Rebirth.MaxCount then
		return notify(player, "RebirthMax", nil, "bad")
	end
	if sess.carry then
		return notify(player, "Busy", nil, "bad")
	end
	local cost = Config.RebirthCost(d.rebirths)
	if levelOf(sess) < Config.Rebirth.RequiredLevel or d.cash < cost then
		return notify(player, "RebirthRequirement", { level = Config.Rebirth.RequiredLevel, cash = Format.Money(cost) }, "bad")
	end
	for _, os_ in pairs(Sessions) do
		if os_.carry and os_.carry.kind == "stolen" and os_.carry.fromUserId == player.UserId then
			return notifyText(player, "Wait — someone is carrying your gift!", "bad")
		end
	end
	d.rebirths += 1
	d.cash = Config.Rebirth.StarterCash
	d.xp = 0
	d.uncollected = 0
	d.slotTier = 0
	d.lockTier = 0
	d.gifts = {}
	d.starterPurchased = false
	sess.reserved = {}
	sess.lockUntil = 0
	sess.lockCooldownUntil = 0
	setBarrier(sess, false)
	notify(player, "RebirthSuccess", nil, "level")
	notifyText(player, "✨ Income x" .. Config.IncomeMultiplier(1, d.rebirths) .. " forever! Grab a new starter gift.", "good")
	FXRemote:FireClient(player, "levelup", 1)
	sess.dirty = true
	sess.plot:SetAttribute("OwnerLevel", 1)
	updateLeaderstats(player)
	refreshPlot(player)
	pushState(player)
end

---------------------------------------------------------------- actions
local rate = {}
ActionRemote.OnServerEvent:Connect(function(player, action, arg)
	if type(action) ~= "string" or #action > 32 then
		return
	end
	local t = os.clock()
	local r = rate[player] or { t = t, n = 0 }
	if t - r.t > 1 then
		r.t, r.n = t, 0
	end
	r.n += 1
	rate[player] = r
	if r.n > 12 then
		return
	end
	if action == "BuyUpgrade" and (arg == "slots" or arg == "lock") then
		buyUpgrade(player, arg)
	elseif action == "BuyTool" then
		buyTool(player, arg)
	elseif action == "Sprint" then
		sprint(player)
	elseif action == "Drop" then
		dropCarry(player, nil)
	elseif action == "Rebirth" then
		rebirth(player)
	elseif action == "Sell" then
		sellGift(player, arg)
	elseif action == "Bonk" then
		doBonk(player)
	elseif action == "Lock" then
		local sess = Sessions[player]
		local hrp = hrpOf(player)
		if sess and hrp and insidePlot(sess.plot:GetAttribute("PlotIndex"), hrp.Position, 1) then
			lockPlot(player)
		else
			notifyText(player, "Go home to press your 🔒 lock button", "bad")
		end
	elseif action == "SkipTutorial" then
		local sess = Sessions[player]
		if sess then
			sess.data.tutorial = 5
			pushState(player)
		end
	elseif action == "Ready" then
		pushState(player)
	end
end)

---------------------------------------------------------------- players
local function assignPlot(player)
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		if not plot:GetAttribute("OwnerUserId") then
			plot:SetAttribute("OwnerUserId", player.UserId)
			plot.OwnerSign.SignGui.Text.Text = player.DisplayName .. "'s Cozy Cabin"
			return plot
		end
	end
	return nil
end

local function spawnAtPlot(player)
	local sess = Sessions[player]
	local char = player.Character
	if not sess or not char then
		return
	end
	local idx = sess.plot:GetAttribute("PlotIndex")
	local cf = plotCF(idx) * CFrame.new(M.BaseSpawn[1], 4, M.BaseSpawn[3]) * CFrame.Angles(0, math.pi, 0)
	char:PivotTo(cf)
end

local function onCharacter(player, char)
	local sess = Sessions[player]
	if not sess then
		return
	end
	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Players"
		end
	end
	char.DescendantAdded:Connect(function(p)
		if p:IsA("BasePart") and p.Parent and p.Parent:IsA("Accessory") == false and p:FindFirstAncestorOfClass("Model") == char then
			p.CollisionGroup = "Players"
		end
	end)
	local hum = char:WaitForChild("Humanoid")
	hum.UseJumpPower = false
	task.defer(function()
		task.wait(0.1)
		spawnAtPlot(player)
		setMovement(player)
	end)
	local backpack = player:WaitForChild("Backpack")
	if not backpack:FindFirstChild("Candy Cane") and not char:FindFirstChild("Candy Cane") then
		local tool = makeBonkTool()
		tool.Activated:Connect(function()
			doBonk(player)
		end)
		tool.Parent = backpack
	end
	hum.Died:Connect(function()
		dropCarry(player, nil)
	end)
end

local function loadData(player)
	if not store then
		return defaultData(), true
	end
	for attempt = 1, 3 do
		local ok, res = pcall(function()
			return store:GetAsync("p:" .. player.UserId)
		end)
		if ok then
			local d = defaultData()
			if type(res) == "table" then
				for k, v in pairs(res) do
					d[k] = v
				end
			end
			-- sanitize transient flags
			for k, g in pairs(d.gifts) do
				g.carrying = nil
				g.stolenBy = nil
			end
			return d, true
		end
		warn("[STX] load failed", res)
		local msg = tostring(res)
		if msg:find("StudioAccessToApisNotAllowed") or msg:find("403") or msg:find("not allowed") then
			-- Studio without API access: play with a fresh, unsaved profile
			store = nil
			return defaultData(), true
		end
		task.wait(attempt)
	end
	return defaultData(), false
end

local function saveData(player, sess)
	if not store or not sess.canSave then
		return
	end
	local d = table.clone(sess.data)
	local gifts = {}
	for k, g in pairs(sess.data.gifts) do
		gifts[k] = { id = g.id, mut = g.mut, starter = g.starter }
	end
	d.gifts = gifts
	local ok, err = pcall(function()
		store:SetAsync("p:" .. player.UserId, d)
	end)
	if not ok then
		warn("[STX] save failed", err)
	else
		sess.dirty = false
	end
end

local function onPlayerAdded(player)
	local plot = assignPlot(player)
	if not plot then
		player:Kick("Server full")
		return
	end
	local data, ok = loadData(player)
	if player.Parent ~= Players then
		-- left while loading: free the cabin
		plot:SetAttribute("OwnerUserId", nil)
		plot.OwnerSign.SignGui.Text.Text = "Empty Cabin"
		return
	end
	if not ok then
		plot:SetAttribute("OwnerUserId", nil)
		plot.OwnerSign.SignGui.Text.Text = "Empty Cabin"
		player:Kick(S.LoadFailed)
		return
	end
	local sess = {
		data = data,
		canSave = ok,
		plot = plot,
		reserved = {},
		giftProtect = {},
		pairCooldown = {},
		stealXP = {},
		lastPos = nil,
		dirty = false,
	}
	Sessions[player] = sess
	plot:SetAttribute("OwnerLevel", levelOf(sess))
	if not data.welcomeUsed then
		data.welcomeUsed = true
		sess.welcomeUntil = now() + Config.Starting.WelcomeShieldSeconds
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, n in ipairs({ "Cash", "Level", "Rebirths" }) do
		local v = Instance.new("IntValue")
		v.Name = n
		v.Parent = ls
	end
	ls.Parent = player
	updateLeaderstats(player)
	refreshPlot(player)
	player.CharacterAdded:Connect(function(c)
		onCharacter(player, c)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
	pushState(player)
	if not ok then
		notify(player, "LoadFailed", nil, "bad")
	end
end

local function onPlayerRemoving(player)
	local sess = Sessions[player]
	if not sess then
		return
	end
	sess.closing = true
	-- resolve carries
	dropCarry(player, nil)
	for other, os_ in pairs(Sessions) do
		if other ~= player and os_.carry and os_.carry.kind == "stolen" and os_.carry.fromUserId == player.UserId then
			-- owner left: gift goes back into owner's data (saved) and thief loses it
			local c = endCarry(other)
			if c then
				local g = getGift(sess, c.fromSlot)
				if g then
					g.stolenBy = nil
				end
				notifyText(other, "The owner left — gift returned.", "bad")
				pushState(other)
			end
		end
	end
	saveData(player, sess)
	-- clean plot
	local plot = sess.plot
	for i = 1, M.MaxSlots do
		clearSlotModel(plot, i)
		local ped = slotPart(plot, i)
		ped.SlotLabel.Text.Text = i == 1 and "🛡 Safe slot" or "Empty"
		ped.Transparency = 0
	end
	plot:SetAttribute("OwnerUserId", nil)
	plot:SetAttribute("OwnerLevel", nil)
	plot.OwnerSign.SignGui.Text.Text = "Empty Cabin"
	plot.CollectPad.CashLabel.Text.Text = "💰 $0"
	setBarrier(sess, false)
	Sessions[player] = nil
	rate[player] = nil
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, p in ipairs(Players:GetPlayers()) do
	task.spawn(onPlayerAdded, p)
end

game:BindToClose(function()
	local threads = {}
	for player, sess in pairs(Sessions) do
		table.insert(threads, task.spawn(saveData, player, sess))
	end
	task.wait(RunService:IsStudio() and 1 or 5)
end)

-- lock / upgrade prompts
for _, plot in ipairs(plotsFolder:GetChildren()) do
	plot.LockButton.LockPrompt.Triggered:Connect(function(player)
		if plot:GetAttribute("OwnerUserId") == player.UserId then
			lockPlot(player)
		else
			notifyText(player, "That's not your lock!", "bad")
		end
	end)
end

---------------------------------------------------------------- loops
-- income + collect pads (1s)
task.spawn(function()
	while true do
		task.wait(1)
		for player, sess in pairs(Sessions) do
			local inc = playerIncome(sess)
			sess.data.uncollected = math.min(sess.data.uncollected + inc, Config.Server.MaxUncollected)
			sess.plot.CollectPad.CashLabel.Text.Text = "💰 $" .. Format.Money(sess.data.uncollected) .. "\n+" .. Format.Money(inc) .. "/s"
		end
	end
end)

-- fast loop: pads, carry claim, lock ejection, timers (0.15s)
task.spawn(function()
	while true do
		task.wait(0.15)
		local t = now()
		for player, sess in pairs(Sessions) do
			local hrp, hum = hrpOf(player)
			local idx = sess.plot:GetAttribute("PlotIndex")
			-- lock expiry
			if sess.lockUntil and sess.lockUntil > 0 and t >= sess.lockUntil then
				sess.lockUntil = 0
				setBarrier(sess, false)
				notifyText(player, "🔓 Your cabin lock ended", "info")
				pushState(player)
			end
			if hrp and hum and hum.Health > 0 then
				local cf = plotCF(idx)
				-- collect pad
				local pad = sess.plot.CollectPad
				local flat = Vector3.new(hrp.Position.X - pad.Position.X, 0, hrp.Position.Z - pad.Position.Z)
				if flat.Magnitude < 3.6 and math.abs(hrp.Position.Y - pad.Position.Y) < 6 then
					local amt = math.floor(sess.data.uncollected)
					if amt >= 1 and t - (sess.lastCollect or 0) >= Config.Economy.CollectCooldownSeconds then
						sess.lastCollect = t
						sess.data.uncollected -= amt
						addCash(player, amt)
						FXRemote:FireClient(player, "cash", amt)
						if amt >= 25 and t - (sess.lastCollectToast or 0) > 5 then
							sess.lastCollectToast = t
							notify(player, "Collected", { cash = Format.Money(amt) }, "cash")
						end
						if amt >= Config.Economy.CollectXPMinCash and t - (sess.lastCollectXP or 0) >= Config.Economy.CollectXPIntervalSeconds then
							sess.lastCollectXP = t
							addXP(player, Config.Progression.XP.Collect)
						end
						advanceTutorial(player, 3)
						sess.dirty = true
						pushState(player)
					end
				end
				-- carrying: reached own cabin?
				if sess.carry and insidePlot(idx, hrp.Position, 0) then
					claimCarry(player)
				elseif sess.carry and t - sess.carry.started > Config.Carry.TimeoutSeconds then
					dropCarry(player, "GiftTimeout")
				end
				-- locked cabins eject strangers
				for other, os_ in pairs(Sessions) do
					if other ~= player and (os_.lockUntil or 0) > t then
						local oidx = os_.plot:GetAttribute("PlotIndex")
						if insidePlot(oidx, hrp.Position, 0) then
							if sess.carry and sess.carry.kind == "stolen" and sess.carry.fromUserId == other.UserId then
								returnStolen(player, "ShieldBlocked")
							end
							local out = plotCF(oidx) * CFrame.new(Config.Lock.InvaderEjectOffset[1], 4, Config.Lock.InvaderEjectOffset[3])
							player.Character:PivotTo(out)
							notify(player, "ShieldBlocked", nil, "bad")
						end
					end
				end
				-- fall safety
				if hrp.Position.Y < Config.Movement.KillY then
					spawnAtPlot(player)
				end
			end
		end
	end
end)

-- state push + playtime XP + autosave
task.spawn(function()
	local tick = 0
	while true do
		task.wait(0.5)
		tick += 1
		for player, sess in pairs(Sessions) do
			pushState(player)
			local hrp = hrpOf(player)
			if hrp then
				if sess.lastPos then
					sess.moved = (sess.moved or 0) + math.min((hrp.Position - sess.lastPos).Magnitude, 20)
				end
				sess.lastPos = hrp.Position
			end
			sess.windowStart = sess.windowStart or now()
			if now() - sess.windowStart >= Config.Progression.PlaytimeWindowSeconds then
				if (sess.moved or 0) >= Config.Progression.PlaytimeMovementStuds or sess.active then
					addXP(player, Config.Progression.XP.ActiveMinute)
				end
				sess.windowStart = now()
				sess.moved = 0
				sess.active = false
			end
		end
		if tick % 120 == 0 then
			for player, sess in pairs(Sessions) do
				task.spawn(saveData, player, sess)
			end
		end
	end
end)

-- offers: conveyor movement, spawns, restock, events
task.spawn(function()
	spawnConveyorOffer(Config.Spawns.FirstGiftId, Config.Spawns.FirstMutation)
	ensureStarterOffer()
	restockShelves()
	local lastSpawn = now()
	local lastRestock = now()
	local board = depot.EventBoard
	local snowEmitter = map.SnowCloud.Snow
	local lastBoard = 0
	local sleighSpawnedFor = -1
	RunService.Heartbeat:Connect(function()
		local t = now()
		for id, o in pairs(Offers) do
			if o.kind == "conveyor" then
				local age = t - o.spawned
				if age >= o.lifetime then
					removeOffer(o)
				else
					local x = M.ConveyorStart[1] + age * (M.ConveyorEnd[1] - M.ConveyorStart[1]) / o.lifetime
					o.model:PivotTo(CFrame.new(x, convY, 0) * CFrame.Angles(0, math.pi + age * 0.4, 0))
				end
			elseif o.kind == "sleigh" and o.lifetime and t - o.spawned >= o.lifetime then
				removeOffer(o)
				sleighOffer = nil
			elseif o.kind == "starter" or o.kind == "shelf" or o.kind == "sleigh" then
				local base = o.baseCF
				o.model:PivotTo(base * CFrame.Angles(0, (t - o.spawned) * 0.6, 0))
			end
		end
	end)
	while true do
		task.wait(0.25)
		local t = now()
		if t - lastSpawn >= Config.Spawns.IntervalSeconds then
			lastSpawn = t
			spawnConveyorOffer()
		end
		if t - lastRestock >= Config.Spawns.ShelfRestockSeconds then
			lastRestock = t
			restockShelves()
			for _, p in ipairs(Players:GetPlayers()) do
				notifyText(p, "💎 Shelves restocked! Rare & Epic gifts in the center.", "info")
			end
		end
		ReplicatedStorage:SetAttribute("RestockAt", lastRestock + Config.Spawns.ShelfRestockSeconds)
		-- events
		local el = t - serverStart
		local SN = Config.Events.Snowstorm
		local snowPhase = el - SN.OffsetSeconds
		local snowActive = snowPhase >= 0 and (snowPhase % SN.PeriodSeconds) < SN.DurationSeconds
		local nextSnow
		if snowPhase < 0 then
			nextSnow = serverStart + SN.OffsetSeconds
		else
			nextSnow = serverStart + SN.OffsetSeconds + (math.floor(snowPhase / SN.PeriodSeconds) + 1) * SN.PeriodSeconds
		end
		local snowEnd = snowActive and (serverStart + SN.OffsetSeconds + math.floor(snowPhase / SN.PeriodSeconds) * SN.PeriodSeconds + SN.DurationSeconds) or 0
		if snowActive ~= (ReplicatedStorage:GetAttribute("SnowActive") == true) then
			ReplicatedStorage:SetAttribute("SnowActive", snowActive)
			snowEmitter.Enabled = snowActive
			for _, p in ipairs(Players:GetPlayers()) do
				notifyText(p, snowActive and "❄ SNOWSTORM! Frozen & Golden gifts are way more common!" or "❄ The snowstorm is over", snowActive and "event" or "info")
			end
		end
		ReplicatedStorage:SetAttribute("SnowAt", nextSnow)
		ReplicatedStorage:SetAttribute("SnowEnd", snowEnd)

		local SL = Config.Events.DawnSleigh
		local slPhase = el - SL.OffsetSeconds
		local slActive = slPhase >= 0 and (slPhase % SL.PeriodSeconds) < SL.DurationSeconds
		local cycle = slPhase >= 0 and math.floor(slPhase / SL.PeriodSeconds) or -1
		local nextSleigh = slPhase < 0 and (serverStart + SL.OffsetSeconds) or (serverStart + SL.OffsetSeconds + (cycle + 1) * SL.PeriodSeconds)
		if slActive and sleighSpawnedFor ~= cycle then
			sleighSpawnedFor = cycle
			spawnSleigh()
			for _, p in ipairs(Players:GetPlayers()) do
				notifyText(p, "✨ DAWN SLEIGH landed in the center! A Golden Solstice Harp is for sale!", "event")
			end
		end
		ReplicatedStorage:SetAttribute("SleighAt", nextSleigh)
		ReplicatedStorage:SetAttribute("SleighActive", slActive)

		if t - lastBoard > 1 then
			lastBoard = t
			local txt = "❄ " .. (snowActive and ("Snowstorm! " .. Format.Time(snowEnd - t)) or ("Snowstorm in " .. Format.Time(nextSnow - t)))
				.. "\n✨ Dawn Sleigh in " .. Format.Time(nextSleigh - t)
				.. "\n💎 Shelves restock " .. Format.Time(lastRestock + Config.Spawns.ShelfRestockSeconds - t)
			board.BoardGuiFront.Text.Text = txt
			board.BoardGuiBack.Text.Text = txt
		end
		if not starterOffer or not starterOffer.model.Parent then
			ensureStarterOffer()
		end
	end
end)

print("[STX] Steal The XMas server ready")
