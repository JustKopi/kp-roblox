--!nonstrict
-- Steal The XMas v2 – nests, wild eggs, carrying, dropping, deposit, raids, hatching, pets, income.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Config, Data, RB, Format = Core.Config, Core.Data, Core.RB, Core.Format
local ER = Config.EggRules
local Ornament = require(game:GetService("ReplicatedStorage"):WaitForChild("STXv2"):WaitForChild("Ornament"))
local PetLooks = require(game:GetService("ReplicatedStorage"):WaitForChild("STXv2"):WaitForChild("PetLooks"))

local Eggs = {
	Live = {} :: { [string]: any }, -- GUID -> world egg (nest / carried / dropped)
}

local function now()
	return os.clock()
end

-- Rolling ----------------------------------------------------------------------------
function Eggs.Roll(eggId: string, opts)
	local egg = Data.Egg[eggId]
	local rng = Core.Rng
	local petRow = Config.WeightedPick(
		(function()
			local rows = {}
			for _, r in ipairs(egg.PetPool) do
				table.insert(rows, { Id = r.Pet, Weight = r.Weight })
			end
			return rows
		end)(),
		rng:NextNumber()
	)
	local mutRows = Config.Mutations
	if opts and opts.MutationWeights then
		mutRows = {}
		for i, m in ipairs(Config.Mutations) do
			table.insert(mutRows, { Id = m.Id, Weight = opts.MutationWeights[i] or m.Weight })
		end
	end
	local mut = Config.WeightedPick(mutRows, rng:NextNumber())
	local size = Config.WeightedPick(Config.Sizes, rng:NextNumber())
	return {
		GUID = Core.GUID(),
		EggId = eggId,
		PetId = (opts and opts.PetId) or petRow.Id,
		MutationId = (opts and opts.MutationId) or mut.Id,
		SizeId = (opts and opts.SizeId) or size.Id,
	}
end

-- Visuals ------------------------------------------------------------------------------
local function mutationStyle(model: Model, mutationId: string)
	local m = Data.Mutation[mutationId]
	if not m or mutationId == "Plain" then
		return
	end
	local color = RB.RGB(m.RGB)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "Band" or d.Name == "Cap") then
			d.Color = color
			d.Material = Enum.Material[m.Material] or d.Material
		end
	end
	local root = model.PrimaryPart
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "MutationAura"
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 0.7
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.8, 1.4)
	pe.Rate = 8
	pe.Speed = NumberRange.new(1, 2.5)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Parent = root
end

local function rarityText(rarity: string)
	return rarity:upper()
end

-- méret-felirat a díszen: "Giant x2.2" (a bevétel-szorzóval, hogy látszódjon, miért éri meg a nagyobb)
function Eggs.SizeText(info): string
	local id = info.SizeId or "Regular"
	local size = Data.Size[id]
	return size and size.IncomeMultiplier ~= 1 and ("%s x%s"):format(id, tostring(size.IncomeMultiplier)) or id
end

-- a dísz mérete a világban (Tiny kisebb, Giant nagyobb); a kézben ennek a 0.6-a
function Eggs.SizeScale(info): number
	local size = Data.Size[info.SizeId or "Regular"]
	return size and (size.OrnamentScale or size.ModelScale) or 1
end

-- Titkos dísz: sötét lila "árnyék", füst, és (a pályán) messziről látható fényoszlop + felirat
function Eggs.SecretStyle(m: Model, mega: boolean, loose: boolean)
	local root = m.PrimaryPart
	local hl = Instance.new("Highlight")
	hl.FillColor = Color3.fromRGB(35, 0, 60)
	hl.FillTransparency = 0.25
	hl.OutlineColor = mega and Color3.fromRGB(255, 80, 220) or Color3.fromRGB(170, 70, 255)
	hl.DepthMode = loose and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
	hl.Parent = m
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(150, 60, 255)
	light.Range = mega and 24 or 16
	light.Brightness = 3
	light.Parent = root
	local pe = Instance.new("ParticleEmitter")
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Color = ColorSequence.new(Color3.fromRGB(25, 0, 40), Color3.fromRGB(120, 40, 200))
	pe.Size = NumberSequence.new(2, 5)
	pe.Transparency = NumberSequence.new(0.4, 1)
	pe.Lifetime = NumberRange.new(1.2, 2)
	pe.Rate = mega and 18 or 10
	pe.Speed = NumberRange.new(1, 3)
	pe.Parent = root
	if not loose then
		return
	end
	m:SetAttribute("Secret", mega and "Mega" or "Secret") -- a kliens ettől sötétíti a képet a közelében
	local pillar = Instance.new("Part")
	pillar.Name = "SecretPillar"
	pillar.Shape = Enum.PartType.Cylinder
	pillar.Size = Vector3.new(160, mega and 5 or 3, mega and 5 or 3)
	pillar.CFrame = root.CFrame * CFrame.new(0, 80, 0) * CFrame.Angles(0, 0, math.pi / 2)
	pillar.Material = Enum.Material.Neon
	pillar.Color = mega and Color3.fromRGB(200, 60, 255) or Color3.fromRGB(110, 40, 200)
	pillar.Transparency = 0.55
	pillar.CanCollide, pillar.CanQuery, pillar.CanTouch, pillar.Massless = false, false, false, true
	pillar.CastShadow = false
	pillar.Anchored = true
	pillar.Parent = m
	local bb = RB.Billboard(root, 12, 260, 40, 2000)
	bb.Name = "SecretTag"
	bb.AlwaysOnTop = true
	RB.Label(bb, mega and "MEGA SECRET" or "SECRET ORNAMENT", mega and Color3.fromRGB(255, 110, 230) or Color3.fromRGB(190, 120, 255), 28, 0)
end

function Eggs.MakeEggModel(info, scale: number?, withTag: boolean?)
	local egg = Data.Egg[info.EggId]
	local s = scale or 1
	-- tojás helyett karácsonyfa-gömbdísz (lásd shared/Ornament.luau)
	local m = RB.Build(Ornament.Recipe(egg.Recipe, egg.Id), egg.Id, s)
	m.Name = "Egg"
	m:SetAttribute("Anim", "Egg")
	mutationStyle(m, info.MutationId)
	if info.Secret then
		Eggs.SecretStyle(m, info.Secret == "Mega", withTag ~= false)
	end
	if withTag ~= false then
		-- a kikelő lény titok marad a kikelésig (nincs előre elárulva)
		local bb = RB.Billboard(m.PrimaryPart, 7.5 * s + 1, 200, 44, 70)
		RB.Label(bb, egg.Name, Data.RarityColor(egg.Rarity), 22, 0)
		RB.Label(bb, rarityText(egg.Rarity) .. " • " .. Format.Time(egg.HatchSeconds), Color3.new(1, 1, 1), 16, 22, false)
		-- méret + ajánlott Speed (a kliens színezi: zöld, ha megvan, piros, ha nincs)
		if info.RecSpeed then
			bb.Size = UDim2.fromOffset(200, 66)
			local sz = RB.Label(bb, ("%s • %s Speed"):format(Eggs.SizeText(info), Format.Money(info.RecSpeed)), Color3.fromRGB(255, 230, 120), 20, 40, false)
			sz.Name = "RecSpeed"
			m:SetAttribute("RecSpeed", info.RecSpeed)
		end
		m:SetAttribute("SizeId", info.SizeId)
	end
	return m
end

function Eggs.MakePetModel(pet, sizeId: string, mutationId: string, displayScale: number?)
	local size = Data.Size[sizeId] or Data.Size.Regular
	local s = (displayScale or 1) * size.ModelScale
	-- AI-modell (P31..P40) a PetLooks szerint; ha hiányzik, a régi recept
	local m = RB.Get(pet.Model or pet.Id, pet.Recipe, 5, s)
	m.Name = "Pet"
	m:SetAttribute("Anim", "Pet")
	mutationStyle(m, mutationId)
	PetLooks.Decorate(m, pet)
	return m
end

-- Élő tárgy: dísz, vagy lopott pet (E.Kind == "Pet") ---------------------------------------
local function liveName(E): string
	return E.Kind == "Pet" and Data.Pet[E.PetId].Name or Data.Egg[E.EggId].Name
end

local function liveModel(E, sc: number)
	if E.Kind == "Pet" then
		return Eggs.MakePetModel(Data.Pet[E.PetId], E.SizeId, E.MutationId, Config.Base.PetDisplayScale)
	end
	return Eggs.MakeEggModel(E, sc)
end

-- a gazda listája, amiben a lopott tárgy rekordja van
local function ownerList(profile, E)
	return E.Kind == "Pet" and profile.Pets or profile.Eggs
end

-- Egg prompt -----------------------------------------------------------------------------
local function attachPrompt(E, text: string, hold: number)
	local root = E.Model.PrimaryPart
	local pp = Instance.new("ProximityPrompt")
	pp.ActionText = E.Kind == "Pet" and "Take Pet" or text
	pp.ObjectText = liveName(E)
	pp.HoldDuration = hold
	pp.MaxActivationDistance = 11
	pp.RequiresLineOfSight = false
	pp.KeyboardKeyCode = Enum.KeyCode.E
	pp:SetAttribute("EggGUID", E.GUID)
	pp.Parent = root
	E.Prompt = pp
	pp.Triggered:Connect(function(player)
		Eggs.TryPickup(player, E)
	end)
	return pp
end

local function clearPrompt(E)
	if E.Prompt then
		E.Prompt:Destroy()
		E.Prompt = nil
	end
end

-- Nests --------------------------------------------------------------------------------
function Eggs.SpawnAtNest(nest)
	local rows = Config.EggsForBiome(nest.Biome.Id)
	local pick = Config.WeightedPick(rows, Core.Rng:NextNumber())
	local opts = nil
	if Core.Flags.Snowstorm then
		opts = { MutationWeights = Data.Event.Snowstorm.NewEggMutationWeights }
	end
	opts = opts or {}
	opts.SizeId = Config.NestSize(nest.Biome, nest.Position, Core.Rng:NextNumber())
	local info = Eggs.Roll(pick.Id, opts)
	info.RecSpeed = Config.NestRecSpeed(nest.Biome, info.SizeId, nest.Position)
	local E = info
	E.State = "Nest"
	E.Nest = nest
	E.NestId = nest.Id -- V4 rebirth-követelmény: e körben hány különböző fészekből hozott haza tojást
	E.Source = "Wild"
	E.Biome = nest.Biome.Id
	E.SpawnedAt = now()
	E.InStorm = Core.Flags.Snowstorm
	local sc = Eggs.SizeScale(info)
	E.Model = Eggs.MakeEggModel(info, sc)
	E.Model:PivotTo(CFrame.new(nest.Position + Vector3.new(0, (ER.NestEggYOffset or 1.2) * sc, 0)))
	E.Model.Parent = World.EggsFolder
	attachPrompt(E, "Take Ornament", ER.PickupChannelSeconds)
	nest.Egg = E
	Eggs.Live[E.GUID] = E
	return E
end

function Eggs.SpawnLoose(info, pos: Vector3, source: string, ttl: number?)
	local E = info
	E.State = "Dropped"
	E.Source = source
	E.Biome = (Data.BiomeAtZ(pos.Z) or {}).Id
	E.SpawnedAt = now()
	E.DropExpire = now() + (ttl or ER.DropLifetimeSeconds)
	local sc = Eggs.SizeScale(info)
	E.Model = Eggs.MakeEggModel(info, sc)
	E.Model:PivotTo(CFrame.new(pos.X, pos.Y + 1.2 * sc, pos.Z))
	E.Model.Parent = World.EggsFolder
	attachPrompt(E, "Take Ornament", 0.3)
	Eggs.Live[E.GUID] = E
	return E
end

local function destroyLive(E)
	Eggs.Live[E.GUID] = nil
	clearPrompt(E)
	if E.Model then
		E.Model:Destroy()
		E.Model = nil
	end
end

-- Carrying ------------------------------------------------------------------------------------
function Eggs.Carrying(player: Player)
	local s = Core.S[player]
	return s and s.carrying
end

local function canEnterAt(s, pos: Vector3): boolean
	if Config.OpenWorld then
		return true
	end
	local b = Data.BiomeAtZ(pos.Z)
	if b and not Config.BiomeOpen(b, s.profile.Speed, s.profile.Rebirths) then
		return false
	end
	-- biom-zóna (fészek-sor) saját Speed-kapuja
	local zone = Config.ZoneAtZ(pos.Z)
	return (not zone) or Config.ZoneOpen(zone, s.profile.Speed, s.profile.Rebirths)
end

function Eggs.TryPickup(player: Player, E)
	local s = Core.S[player]
	if not s or Eggs.Live[E.GUID] ~= E then
		return
	end
	if s.heist then
		local hs = require(script.Parent.Heist).S
		return Core.Toast(player, ("Your hands are full – you're carrying the %s!"):format(hs.Tree and hs.Tree.Name or "Great Tree"), "Warn")
	end
	if E.State ~= "Nest" and E.State ~= "Dropped" then
		return
	end
	local hum = Core.Humanoid(player)
	local pos = Core.Pos(player)
	if not hum or not pos or not E.Model then
		return
	end
	if (pos - E.Model:GetPivot().Position).Magnitude > 14 then
		return
	end
	if s.carrying then
		return Core.Toast(player, "You are already carrying an ornament!", "Warn")
	end
	if s.job then
		return Core.Toast(player, "Deliver your gifts first!", "Warn")
	end
	if (s.stunUntil or 0) > now() then
		return
	end
	if E.State == "Dropped" and E.PriorityUser and E.PriorityUser ~= player.UserId and now() < (E.PriorityUntil or 0) then
		return
	end
	if E.Source ~= "Reward" and not canEnterAt(s, E.Model:GetPivot().Position) then
		return Core.Toast(player, "You need more Speed for this biome!", "Warn")
	end
	local returning = E.Source == "Raid" and E.OriginalOwner == player.UserId
	local slot = nil
	if not returning then
		slot = Core.FreeSlot(s)
		if not slot then
			Core.Popup(player, { Kind = "PenFull" })
			return Core.Toast(player, "Pen full! Buy a slot or sell a pet.", "Warn")
		end
	end
	-- take it
	local nest = E.Nest
	if E.State == "Nest" and nest then
		nest.Egg = nil
		nest.RespawnAt = now() + nest.Biome.NestRespawnSeconds
	end
	E.Nest = nil
	E.State = "Carried"
	E.Carrier = player
	E.TakenFrom = nest
	s.carrying = E
	s.reservedSlot = slot
	clearPrompt(E)
	local root = Core.Root(player)
	local m = E.Model
	if m then
		m:ScaleTo(0.6)
		local tag = m.PrimaryPart:FindFirstChild("Tag")
		if tag then
			tag.Enabled = false
		end
		m:PivotTo(root.CFrame * CFrame.new(0, 1.6, -2.8))
		RB.WeldAll(m, true)
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = m.PrimaryPart
		w.Parent = m.PrimaryPart
		m.Parent = player.Character
		m.Name = "CarriedEgg"
	end
	player:SetAttribute("Carrying", E.EggId or E.PetId)
	Core.Fire("EggPicked", player, E, nest)
	Core.Effect("Pickup", { Pos = pos })
	s.dirty = true
end

-- Drop the carried egg on the ground (caught / bonked / manual).
function Eggs.Drop(player: Player, reason: string?)
	local s = Core.S[player]
	local E = s and s.carrying
	if not E or s.depositing then
		return -- átadás (tartós írás) közben nem lehet elejteni
	end
	s.carrying = nil
	s.reservedSlot = nil
	player:SetAttribute("Carrying", nil)
	local pos = Core.Pos(player) or (E.Model and E.Model:GetPivot().Position) or Vector3.new(0, 0, 0)
	if E.Model then
		E.Model:Destroy()
	end
	E.Model = nil
	E.Carrier = nil
	-- rebuild a fresh anchored model on the ground
	local sc = Eggs.SizeScale(E)
	local ground = Vector3.new(pos.X + Core.Rng:NextNumber(-2, 2), 1.2 * sc, pos.Z + Core.Rng:NextNumber(-2, 2))
	E.State = "Dropped"
	E.DropExpire = now() + ER.DropLifetimeSeconds
	E.PriorityUser = player.UserId
	E.PriorityUntil = now() + ER.DropFormerOwnerPrioritySeconds
	E.Model = liveModel(E, sc)
	E.Model:PivotTo(CFrame.new(ground))
	E.Model.Parent = World.EggsFolder
	attachPrompt(E, "Take Ornament", 0.3)
	Core.Fire("EggDropped", player, E, reason)
	s.dirty = true
end

function Eggs.ReturnToNest(player: Player, nest)
	local s = Core.S[player]
	local E = s and s.carrying
	if not E then
		return
	end
	s.carrying = nil
	s.reservedSlot = nil
	player:SetAttribute("Carrying", nil)
	if E.Model then
		E.Model:Destroy()
		E.Model = nil
	end
	E.Carrier = nil
	if E.Source == "Raid" then
		-- ellopott tojás: vissza a gazdájához
		Eggs.ReturnRaided(E)
		destroyLive(E)
	elseif nest and nest.Egg == nil then
		E.State = "Nest"
		E.Nest = nest
		E.SpawnedAt = now()
		E.DropExpire = nil
		E.PriorityUser = nil
		local sc = Eggs.SizeScale(E)
		E.Model = Eggs.MakeEggModel(E, sc)
		E.Model:PivotTo(CFrame.new(nest.Position + Vector3.new(0, (ER.NestEggYOffset or 1.2) * sc, 0)))
		E.Model.Parent = World.EggsFolder
		attachPrompt(E, "Take Ornament", ER.PickupChannelSeconds)
		nest.Egg = E
	else
		destroyLive(E)
	end
	Core.Fire("EggReturned", player, E)
	s.dirty = true
end

-- Remove carried egg completely (player left / died during transfer).
local function abandonCarried(player: Player)
	local s = Core.S[player]
	local E = s and s.carrying
	if not E then
		return
	end
	s.carrying = nil
	s.reservedSlot = nil
	player:SetAttribute("Carrying", nil)
	if E.Source == "Raid" then
		Eggs.ReturnRaided(E)
	end
	destroyLive(E)
end
Eggs.Abandon = abandonCarried

-- Raided egg goes back to its original owner (if they are still here).
function Eggs.ReturnRaided(E)
	local owner = Players:GetPlayerByUserId(E.OriginalOwner or 0)
	local os_ = owner and Core.S[owner]
	local rec = os_ and ownerList(os_.profile, E)[E.GUID]
	if rec then
		rec.Raided = nil
		if E.Kind == "Pet" then
			Core.Toast(owner, "Your pet came back home!", "Good")
		else
			rec.PlacedAt = os.time()
			Core.Toast(owner, "Your ornament came back home!", "Good")
		end
		os_.dirty = true
		Eggs.RenderPlot(owner)
	end
end

-- Deposit ---------------------------------------------------------------------------------
function Eggs.Deposit(player: Player)
	local s = Core.S[player]
	local E = s and s.carrying
	if not E then
		return
	end
	local p = s.profile
	local owner = E.Source == "Raid" and Players:GetPlayerByUserId(E.OriginalOwner or 0) or nil
	if E.Source == "Raid" and E.OriginalOwner == player.UserId then
		-- recovered own egg
		s.carrying = nil
		s.reservedSlot = nil
		player:SetAttribute("Carrying", nil)
		destroyLive(E)
		local own = ownerList(p, E)[E.GUID]
		if own then
			own.Raided = nil
		end
		Core.Toast(player, E.Kind == "Pet" and "Pet recovered!" or "Ornament recovered!", "Good")
		Eggs.RenderPlot(player)
		return
	end
	local slot = s.reservedSlot or Core.FreeSlot(s, true)
	if not slot then
		return Core.Toast(player, "Pen full! Buy a slot or sell a pet.", "Warn")
	end
	local hatch = E.Kind ~= "Pet" and Data.Egg[E.EggId].HatchSeconds or 0
	if E.Source == "Raid" then
		local os_ = owner and Core.S[owner]
		local rec = os_ and ownerList(os_.profile, E)[E.GUID]
		if not rec then
			-- owner gone: transfer cancelled
			s.carrying = nil
			s.reservedSlot = nil
			player:SetAttribute("Carrying", nil)
			destroyLive(E)
			return Core.Toast(player, "The ornament vanished back to its owner.", "Warn")
		end
		-- tartós átadás: előbb a tulajdonos "sírkövét" írjuk (a régi GUID törlendő nála),
		-- a tolvaj új GUID-dal kapja a díszt -> részleges mentésnél sincs duplikáció
		if s.depositing then
			return
		end
		s.depositing = true
		hatch = rec.HatchRemaining
		local Profiles = require(script.Parent.Profiles)
		local recorded = Profiles.RecordTransfer(E.OriginalOwner, E.GUID)
		s.depositing = nil
		if s.carrying ~= E or not player.Parent then
			return -- közben elejtette / kilépett: a megszokott visszaadás intézi
		end
		if not recorded then
			s.carrying = nil
			s.reservedSlot = nil
			player:SetAttribute("Carrying", nil)
			Eggs.ReturnRaided(E)
			destroyLive(E)
			return Core.Toast(player, "The save service is busy – the ornament went back to its owner.", "Warn")
		end
		slot = s.reservedSlot or Core.FreeSlot(s, true) or slot
		local ownerS = owner and Core.S[owner]
		if ownerS and ownerList(ownerS.profile, E)[E.GUID] then
			ownerList(ownerS.profile, E)[E.GUID] = nil
			ownerS.dirty = true
			Eggs.RenderPlot(owner)
			Core.Toast(owner, player.DisplayName .. " stole your " .. liveName(E) .. "!", "Bad")
			task.spawn(Profiles.Save, owner, ownerS, false)
		end
		p.Stats.Steals = (p.Stats.Steals or 0) + 1
	end
	local newGuid = E.Source == "Raid" and Core.GUID() or E.GUID
	if E.Kind == "Pet" then
		-- lopott pet: azonnal a tolvaj karámjában termel (pajzs és kedvenc-jelölés nem jön vele)
		p.Pets[newGuid] = { GUID = newGuid, PetId = E.PetId, MutationId = E.MutationId, SizeId = E.SizeId, Slot = slot }
		p.Collection[E.PetId] = true
	else
	p.Eggs[newGuid] = {
		GUID = newGuid,
		EggId = E.EggId,
		PetId = E.PetId,
		MutationId = E.MutationId,
		SizeId = E.SizeId,
		HatchRemaining = hatch,
		Slot = slot,
		PlacedAt = os.time(),
		ProtectedUntil = os.time() + ER.PlacedEggProtectedSeconds,
		Secret = E.Secret,
	}
	end
	s.dirty = true
	if E.Source == "Raid" then
		task.spawn(require(script.Parent.Profiles).Save, player, s, false)
	end
	s.carrying = nil
	s.reservedSlot = nil
	player:SetAttribute("Carrying", nil)
	local source = E.Source
	destroyLive(E)
	p.Deliveries = (p.Deliveries or 0) + 1
	if source == "Wild" and E.NestId then
		p.RunNests = p.RunNests or {}
		p.RunNests[E.NestId] = true
	end
	Core.Toast(player, E.Kind == "Pet" and "Pet stolen!" or "Ornament placed!", "Good")
	Core.Effect("Deposit", { Pos = World.Plots[s.plotId].Origin.Position })
	Core.Fire("Delivered", player, E, source)
	Eggs.RenderPlot(player)
end

-- díszt tesz egy szabad slotba (jutalom vagy postaláda)
local function placeReward(player: Player, s, slot: number, eggId: string, opts)
	local info = Eggs.Roll(eggId, opts)
	s.profile.Eggs[info.GUID] = {
		GUID = info.GUID,
		EggId = eggId,
		PetId = info.PetId,
		MutationId = info.MutationId,
		SizeId = info.SizeId,
		HatchRemaining = Data.Egg[eggId].HatchSeconds,
		Slot = slot,
		PlacedAt = os.time(),
		ProtectedUntil = os.time() + ER.PlacedEggProtectedSeconds,
	}
	Eggs.RenderPlot(player)
	s.dirty = true
end

local MAILBOX_MAX = 40

-- Give an egg straight into the pen (rewards). Returns true if placed.
-- Tele karámnál a jutalom a tartós postaládába kerül, és automatikusan megérkezik, ha felszabadul egy hely.
function Eggs.GrantEgg(player: Player, eggId: string, opts): boolean
	local s = Core.S[player]
	if not s or not Data.Egg[eggId] then
		return false
	end
	local slot = Core.FreeSlot(s)
	local name = Data.Egg[eggId].Name
	if not slot then
		local mb = s.profile.Mailbox
		if #mb < MAILBOX_MAX then
			table.insert(mb, { EggId = eggId, PetId = opts and opts.PetId or nil, At = os.time() })
			s.dirty = true
			Core.Toast(player, ("Pen full – %s waits in your mailbox (%d). It arrives when a slot frees up."):format(name, #mb), "Warn")
		else
			Core.AddCash(player, Config.Economy.RewardOverflowCash)
			Core.Toast(player, "Mailbox full – ornament reward turned into $" .. Config.Economy.RewardOverflowCash, "Warn")
		end
		return false
	end
	placeReward(player, s, slot, eggId, opts)
	Core.Toast(player, "Reward ornament: " .. name .. " placed in your pen!", "Good")
	return true
end

-- postaláda: ha van szabad hely, egy díszt kiveszünk és lerakunk
local function deliverMail(player: Player, s)
	local mb = s.profile.Mailbox
	if #mb == 0 or s.carrying then
		return
	end
	local slot = Core.FreeSlot(s)
	if not slot then
		return
	end
	local m = table.remove(mb, 1)
	if type(m) == "table" and Data.Egg[m.EggId] then
		placeReward(player, s, slot, m.EggId, m.PetId and { PetId = m.PetId } or nil)
		Core.Toast(player, ("Mailbox: %s placed in your pen!%s"):format(Data.Egg[m.EggId].Name, #mb > 0 and (" (" .. #mb .. " left)") or ""), "Good")
	end
	s.dirty = true
end

-- Raid (steal an unhatched egg from another lodge) -----------------------------------------------
local function tryRaid(thief: Player, owner: Player, guid: string, kind: string?)
	local ts, os_ = Core.S[thief], Core.S[owner]
	if not ts or not os_ or thief == owner then
		return
	end
	local isPet = kind == "Pet"
	local rec = (isPet and os_.profile.Pets or os_.profile.Eggs)[guid]
	if not rec or rec.Raided then
		return
	end
	local plot = World.Plots[os_.plotId]
	local pos = Core.Pos(thief)
	if not pos or not Core.Humanoid(thief) then
		return
	end
	if (pos - plot.SlotCF[rec.Slot].Position).Magnitude > 14 then
		return
	end
	if ts.carrying then
		return Core.Toast(thief, "Your hands are full!", "Warn")
	end
	if (os_.lockUntil or 0) > os.clock() then
		return Core.Toast(thief, "This lodge is locked!", "Warn")
	end
	if (os_.profile.ShieldUntil or 0) > os.time() then
		return Core.Toast(thief, "This pen has a Snow Shield!", "Warn")
	end
	if isPet and (rec.ShieldUntil or 0) > os.time() then
		return Core.Toast(thief, "This pet has a Pet Shield!", "Warn")
	end
	if table.find(Config.Base.ProtectedSlots, rec.Slot) then
		return Core.Toast(thief, isPet and "This pet is protected." or "This ornament is protected.", "Warn")
	end
	if (rec.ProtectedUntil or 0) > os.time() then
		return Core.Toast(thief, "This ornament was just placed – wait a moment.", "Warn")
	end
	if Eggs.IsProtected(thief) then
		return Core.Toast(thief, "Finish the tutorial before stealing.", "Warn")
	end
	local slot = Core.FreeSlot(ts)
	if not slot then
		return Core.Toast(thief, "Pen full! Buy a slot or sell a pet.", "Warn")
	end
	rec.Raided = true
	os_.dirty = true
	Eggs.RenderPlot(owner)
	Core.Toast(owner, isPet and "Someone is taking your pet! Bonk them!" or "Someone is taking your ornament! Bonk them!", "Bad")
	-- pajzs-ajánlat legfeljebb RaidOffer.CooldownSeconds-onként
	local RO = Config.Monetization.RaidOffer
	local offer = RO and RO.Enabled and os.clock() - (os_.lastRaidOffer or -1e9) >= RO.CooldownSeconds
	if offer then
		os_.lastRaidOffer = os.clock()
	end
	Core.Popup(owner, { Kind = "RaidAlert", Offer = offer or nil })
	local E = {
		GUID = rec.GUID,
		EggId = rec.EggId,
		PetId = rec.PetId,
		MutationId = rec.MutationId,
		SizeId = rec.SizeId,
		Secret = rec.Secret,
		Source = "Raid",
		Kind = kind,
		OriginalOwner = owner.UserId,
		Biome = isPet and (Config.PetOriginBiome(rec.PetId) or 1) or Data.Egg[rec.EggId].Biome,
		State = "Dropped", -- transient, TryPickup carries it
	}
	E.Model = liveModel(E, Eggs.SizeScale(E))
	E.Model:PivotTo(plot.SlotCF[rec.Slot] * CFrame.new(0, 1.2, 0))
	E.Model.Parent = World.EggsFolder
	Eggs.Live[E.GUID] = E
	Eggs.TryPickup(thief, E)
	if E.State ~= "Carried" then
		rec.Raided = nil
		destroyLive(E)
		Eggs.RenderPlot(owner)
	end
end

-- Pet Shield (2026-12-07) ------------------------------------------------------------------------
local PSH = Config.PvP.PetShield

-- egyszerre ennyi pet lehet védett: a karám mérete mínusz néhány hely (legalább 1)
function Eggs.PetShieldMax(p): number
	return math.max(1, (p.Slots or 0) - PSH.UnshieldedSlots)
end

function Eggs.PetShieldCount(p): number
	local n, t = 0, os.time()
	for _, pet in pairs(p.Pets) do
		if (pet.ShieldUntil or 0) > t then
			n += 1
		end
	end
	return n
end

-- cash-ár: a pet saját bevételének CashIncomeSeconds másodperce
function Eggs.PetShieldPrice(p, pet): number
	local inc = Config.PetIncome(pet.PetId, pet.MutationId, pet.SizeId, p.HouseTier, p.Rebirths, false, p.IncomeGrandfather)
	return math.max(PSH.MinCash, math.floor(inc * PSH.CashIncomeSeconds))
end

-- nil = rendben, különben az ok szövege
function Eggs.PetShieldBlock(p, pet): string?
	if not pet then
		return "That pet is no longer in your pen."
	end
	if table.find(Config.Base.ProtectedSlots, pet.Slot) then
		return "This pet is always safe in its slot."
	end
	local t = os.time()
	if (pet.ShieldUntil or 0) - t > PSH.MaxSeconds - PSH.CashSeconds then
		return "This pet's shield is already at maximum."
	end
	if (pet.ShieldUntil or 0) <= t and Eggs.PetShieldCount(p) >= Eggs.PetShieldMax(p) then
		return "Shield limit reached – buy more pen slots to shield more pets."
	end
	return nil
end

function Eggs.ShieldPet(player: Player, pet, seconds: number)
	local s = Core.S[player]
	local t = os.time()
	pet.ShieldUntil = math.min(t + PSH.MaxSeconds, math.max(t, pet.ShieldUntil or 0) + seconds)
	s.dirty = true
	Eggs.RenderPlot(player)
	Core.Toast(player, ("Pet Shield active for %s!"):format(Format.Time(pet.ShieldUntil - t)), "Good")
end

function Eggs.IsProtected(player: Player): boolean
	local s = Core.S[player]
	if not s then
		return true
	end
	if (s.profile.Deliveries or 0) > 0 then
		return false
	end
	return os.clock() - s.joinedAt < Config.PvP.TutorialProtectionSeconds
end

-- Plot rendering -------------------------------------------------------------------------------
local function hatchQueue(p)
	local list = {}
	for _, e in pairs(p.Eggs) do
		if not e.Raided then
			table.insert(list, e)
		end
	end
	table.sort(list, function(a, b)
		if a.PlacedAt == b.PlacedAt then
			return a.GUID < b.GUID
		end
		return a.PlacedAt < b.PlacedAt
	end)
	return list
end

function Eggs.RenderPlot(player: Player)
	local s = Core.S[player]
	if not s or not s.plotId then
		return
	end
	local plot = World.Plots[s.plotId]
	local p = s.profile
	plot.Content:ClearAllChildren()
	s.eggLabels = {}
	s.petLabels = {}
	for i, pad in ipairs(plot.SlotPads) do
		local owned = i <= p.Slots
		for _, part in ipairs(pad:GetDescendants()) do
			if part:IsA("BasePart") and part.Name ~= "Root" then
				part.Transparency = owned and 0 or 0.75
			end
		end
		local marker = pad:FindFirstChild("Marker")
		if marker then
			marker.Color = owned and World.Palette.Mint or World.Palette.Ice
			marker.Material = owned and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end
	for i, h in ipairs(plot.HatcherModels) do
		local on = i <= Eggs.HatcherCount(s)
		for _, part in ipairs(h:GetDescendants()) do
			if part:IsA("BasePart") and part.Name ~= "Root" then
				if part.Name == "Dome" then
					part.Transparency = on and 0.55 or 0.92
				else
					part.Transparency = on and 0 or 0.8
				end
				if part.Name == "HeatLamp" then
					part.Material = on and Enum.Material.Neon or Enum.Material.SmoothPlastic
					part.Color = on and World.Palette.Gold or World.Palette.Cream
				end
			end
		end
	end
	World.SetSignText(plot.Sign, player.DisplayName .. "'s Lodge")
	-- eggs
	for _, e in pairs(p.Eggs) do
		if not e.Raided then
			local sc = math.min(1.5, 0.8 * Eggs.SizeScale(e)) -- a karám-helyen (8×8) a Giant is elfér
			local m = Eggs.MakeEggModel(e, sc, false)
			m:PivotTo(plot.SlotCF[e.Slot] * CFrame.new(0, 1.1 * sc / 0.8, 0))
			m.Parent = plot.Content
			local bb = RB.Billboard(m.PrimaryPart, 6 + 2 * sc, 190, 58, 70)
			RB.Label(bb, Data.Egg[e.EggId].Name, Data.RarityColor(Data.Egg[e.EggId].Rarity), 20, 0)
			RB.Label(bb, Eggs.SizeText(e), Color3.fromRGB(255, 230, 120), 16, 20, false)
			local timer = RB.Label(bb, "Waiting…", Color3.new(1, 1, 1), 18, 38, false)
			s.eggLabels[e.GUID] = timer
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = "Steal Ornament"
			pp.ObjectText = Data.Egg[e.EggId].Name
			pp.HoldDuration = Config.PvP.RaidHoldSeconds
			pp.MaxActivationDistance = 9
			pp.RequiresLineOfSight = false
			pp:SetAttribute("OwnerId", player.UserId)
			pp.Parent = m.PrimaryPart
			local guid = e.GUID
			pp.Triggered:Connect(function(thief)
				tryRaid(thief, player, guid)
			end)
		end
	end
	-- pets
	local house = p.HouseTier
	local t = os.time()
	s.shieldRenderAt = nil
	for _, pet in pairs(p.Pets) do
		if pet.Raided then
			continue
		end
		local def = Data.Pet[pet.PetId]
		local m = Eggs.MakePetModel(def, pet.SizeId, pet.MutationId, Config.Base.PetDisplayScale)
		-- V4: 8x5 rács, a kirakat-modell legfeljebb 6x6 alapterületű (a Giant bónusza és címkéje marad)
		local _, ext = m:GetBoundingBox()
		local foot = math.max(ext.X, ext.Z)
		if foot > 6 then
			m:ScaleTo(m:GetScale() * 6 / foot)
		end
		m:PivotTo(plot.SlotCF[pet.Slot] * CFrame.new(0, 1.1, 0) * CFrame.Angles(0, math.pi, 0))
		m.Parent = plot.Content
		-- címke a szimulátor-stílusban: ritkaság / név / bevétel
		-- csökkentett jövedelmű pet (az eredet-biomja még nincs meg): egy sorral magasabb címke
		local scale = Config.PetIncomeScale(pet, p)
		local bb = RB.Billboard(m.PrimaryPart, 6.5, 220, scale < 1 and 96 or 78, 70)
		local mut = pet.MutationId ~= "Plain" and (pet.MutationId .. " ") or ""
		local sz = pet.SizeId ~= "Regular" and (pet.SizeId .. " ") or ""
		RB.Label(bb, def.Rarity, Data.RarityColor(def.Rarity), 24, 0)
		RB.Label(bb, sz .. mut .. def.Name, Color3.new(1, 1, 1), 22, 25)
		local inc = Config.PetIncome(pet.PetId, pet.MutationId, pet.SizeId, house, p.Rebirths, false, p.IncomeGrandfather) * scale
		if scale < 1 then
			local ob = Config.Biomes[Config.PetOriginBiome(pet.PetId) or 1]
			RB.Label(bb, "$" .. Format.Rate(inc) .. "/s", Color3.fromRGB(255, 190, 80), 24, 50)
			RB.Label(bb, "Full income in " .. (ob and ob.Name or "its biome"), Color3.fromRGB(170, 180, 210), 16, 76)
		else
			RB.Label(bb, "$" .. Format.Rate(inc) .. "/s", Color3.fromRGB(90, 230, 80), 24, 50)
		end
		local shielded = (pet.ShieldUntil or 0) > t
		if shielded then
			-- látható pajzsbuborék; lejáratkor újrarajzoljuk (secondTick)
			s.shieldRenderAt = math.min(s.shieldRenderAt or math.huge, pet.ShieldUntil)
			local cf, ext = m:GetBoundingBox()
			local bubble = Instance.new("Part")
			bubble.Name = "PetShield"
			bubble.Shape = Enum.PartType.Ball
			bubble.Size = Vector3.one * (math.max(ext.X, ext.Y, ext.Z) + 1.5)
			bubble.CFrame = CFrame.new(cf.Position)
			bubble.Material = Enum.Material.ForceField
			bubble.Color = Color3.fromRGB(110, 200, 255)
			bubble.Anchored, bubble.CanCollide, bubble.CanQuery, bubble.CanTouch = true, false, false, false
			bubble.Parent = m
			bb.Size = UDim2.fromOffset(220, 100)
			RB.Label(bb, "Shielded", Color3.fromRGB(110, 200, 255), 20, 76)
		elseif Config.PvP.PetStealingEnabled and not table.find(Config.Base.ProtectedSlots, pet.Slot) then
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = "Steal Pet"
			pp.ObjectText = def.Name
			pp.HoldDuration = Config.PvP.RaidHoldSeconds
			pp.MaxActivationDistance = 9
			pp.RequiresLineOfSight = false
			pp:SetAttribute("OwnerId", player.UserId)
			pp.Parent = m.PrimaryPart
			local guid = pet.GUID
			pp.Triggered:Connect(function(thief)
				tryRaid(thief, player, guid, "Pet")
			end)
		end
	end
	s.dirty = true
end

function Eggs.ClearPlot(plotId: number)
	local plot = World.Plots[plotId]
	plot.Content:ClearAllChildren()
	World.SetSignText(plot.Sign, "Empty Lodge")
	plot.CollectLabel.Text = ""
	plot.LockField.Transparency = 1
end

-- Income -----------------------------------------------------------------------------------------
-- pénz-szorzó: Double Cash esemény +1, Double Cash bérlet +1 (együtt x3), VIP +10%
function Eggs.CashMultiplier(s): number
	local passes = s.passes or {}
	local m = (1 + (Core.Flags.DoubleCash and 1 or 0) + (passes.DoubleCashPass and 1 or 0)) * (Core.Flags.IncomeMult or 1) * Eggs.IndexBonus(s.profile)
	-- Roblox-csoport tagság: +10% (Social.luau)
	return m * (passes.VIPPass and 1.1 or 1) * (s.inGroup and 1.1 or 1)
end

-- Index biom-jutalom: minden teljes biom-gyűjtemény +5% pet-bevétel, örökre
function Eggs.IndexBonus(p): number
	local n = 0
	for _ in pairs(p.IndexClaims or {}) do
		n += 1
	end
	return 1 + n * Config.IndexReward.IncomeBonus
end

-- egy biom petjei (eredet-biom szerint)
function Eggs.BiomePets(bi: number)
	local out = {}
	for _, pet in ipairs(Config.Pets) do
		if Config.PetOriginBiome(pet.Id) == bi and not pet.NoIndex then -- a heist-fa petek nem kellenek a gyűjteményhez
			table.insert(out, pet.Id)
		end
	end
	return out
end

-- keltetők száma (Twin Hatchers bérlet: +2)
function Eggs.HatcherCount(s): number
	return s.profile.Hatchers + ((s.passes and s.passes.ExtraHatchersPass) and 2 or 0)
end

function Eggs.IncomePerSecond(s): number
	local p = s.profile
	local total = 0
	local mult = Eggs.CashMultiplier(s)
	for _, pet in pairs(p.Pets) do
		if not pet.Raided then
			total += Config.PetIncomeFor(pet, p, mult)
		end
	end
	-- barát-bónusz (Rewards: s.friendMult, max 1.10) × saját fejlődés (szint + Speed)
	return total * (s.friendMult or 1)
end

function Eggs.Collect(player: Player)
	local s = Core.S[player]
	if not s then
		return
	end
	local p = s.profile
	local amount = math.floor(p.Uncollected)
	if amount <= 0 then
		return
	end
	p.Uncollected -= amount
	Core.AddCash(player, amount)
	Core.Effect("Collect", { UserId = player.UserId, Amount = amount })
	Core.Fire("Collected", player, amount)
	local plot = World.Plots[s.plotId]
	plot.CollectLabel.Text = "Collect $0"
end

-- Sell a pet (V3): csak a Pet Sell Standnál, szerveres ajánlat + 2 mp-es megerősítés ---------------------------
local PS = Config.Economy.PetSell

local function nearStand(player: Player): boolean
	local counter = World.ShopCounters and World.ShopCounters.PetSellStand
	local pos = Core.Pos(player)
	return counter ~= nil and pos ~= nil and (pos - counter.Position).Magnitude <= PS.StandRange
end

local function sellBlocked(player: Player, s, guid: string): string?
	local p = s.profile
	if not nearStand(player) then
		return "Visit the Pet Sell Stand in the hub to sell pets."
	end
	if s.carrying or s.job or s.heist or s.inArena then
		return "Your hands are full right now."
	end
	if p.TutorialStep <= 5 then
		return "Finish the tutorial before selling pets."
	end
	local pet = p.Pets[guid]
	if not pet then
		return "That pet is no longer in your pen."
	end
	if pet.Raided then
		return "Someone is stealing this pet right now!"
	end
	local n = 0
	for _ in pairs(p.Pets) do
		n += 1
	end
	if n < 2 then
		return "You can't sell your last pet."
	end
	if pet.Fav then
		return "This pet is a favorite – unstar it first."
	end
	if Config.PetSellValueFor(pet, s.profile) <= 0 then
		return "This pet can't be sold."
	end
	return nil
end

function Eggs.SellQuote(player: Player, guid: string)
	local s = Core.S[player]
	if not s then
		return
	end
	local err = sellBlocked(player, s, guid)
	if err then
		s.sellQuote = nil
		s.dirty = true
		return Core.Toast(player, err, "Warn")
	end
	local pet = s.profile.Pets[guid]
	local t = os.clock()
	s.sellQuote = {
		GUID = guid,
		Token = Core.GUID(),
		Price = Config.PetSellValueFor(pet, s.profile),
		NotBefore = t + PS.ConfirmDelaySeconds,
		Expires = t + PS.QuoteSeconds,
	}
	s.dirty = true
end

function Eggs.SellConfirm(player: Player, guid: string, token: string)
	local s = Core.S[player]
	local q = s and s.sellQuote
	if not q or q.GUID ~= guid or q.Token ~= token then
		return
	end
	local t = os.clock()
	if t < q.NotBefore then
		return
	end
	s.sellQuote = nil -- egyszer használatos
	s.dirty = true
	if t > q.Expires then
		return Core.Toast(player, "The offer expired – try again.", "Warn")
	end
	local err = sellBlocked(player, s, guid)
	if err then
		return Core.Toast(player, err, "Warn")
	end
	local pet = s.profile.Pets[guid]
	local value = Config.PetSellValueFor(pet, s.profile)
	s.profile.Pets[guid] = nil -- törlés és jóváírás egy lépésben (nincs yield köztük)
	Core.AddCash(player, value)
	Core.Toast(player, "Sold " .. Data.Pet[pet.PetId].Name .. " for $" .. Format.Money(value), "Good")
	Core.Effect("Purchase", { UserId = player.UserId })
	Eggs.RenderPlot(player)
end

-- Loops --------------------------------------------------------------------------------------------
local function secondTick()
	local t = now()
	for player, s in pairs(Core.S) do
		if #s.profile.Mailbox > 0 then
			deliverMail(player, s)
		end
	end
	-- nests
	for _, nest in ipairs(World.Nests) do
		if nest.Egg == nil then
			if t >= nest.RespawnAt then
				Eggs.SpawnAtNest(nest)
			end
		elseif nest.Egg.State == "Nest" and t - nest.Egg.SpawnedAt > ER.UnclaimedNestRerollSeconds then
			destroyLive(nest.Egg)
			nest.Egg = nil
			Eggs.SpawnAtNest(nest)
		end
	end
	-- dropped eggs expire
	for _, E in pairs(Eggs.Live) do
		if E.State == "Dropped" and E.DropExpire and t >= E.DropExpire then
			if E.Source == "Raid" then
				Eggs.ReturnRaided(E)
			end
			destroyLive(E)
		end
	end
	-- hatching + income per player
	for player, s in pairs(Core.S) do
		if s.shieldRenderAt and os.time() >= s.shieldRenderAt then
			Eggs.RenderPlot(player)
		end
		local p = s.profile
		local queue = hatchQueue(p)
		local hatched = false
		local hatchers = Eggs.HatcherCount(s)
		local step = ((s.passes and s.passes.FastHatchPass) and 2 or 1) * (Core.Flags.HatchMult or 1)
		-- Robux: Hatch Everything / Instant Hatch (a leghosszabb hátralévő idejű dísz)
		if #queue > 0 and (p.HatchAllTokens or 0) > 0 then
			p.HatchAllTokens -= 1
			for _, e in ipairs(queue) do
				e.Instant = true
			end
			Core.Toast(player, "Hatch Everything: all ornaments are hatching!", "Good")
		end
		if #queue > 0 and (p.HatchTokens or 0) > 0 then
			local best
			for _, e in ipairs(queue) do
				if not e.Instant and (not best or (e.HatchRemaining or 0) > (best.HatchRemaining or 0)) then
					best = e
				end
			end
			if best then
				p.HatchTokens -= 1
				best.Instant = true
				Core.Toast(player, "Instant Hatch: an ornament is hatching!", "Good")
			end
		end
		for i, e in ipairs(queue) do
			local label = s.eggLabels and s.eggLabels[e.GUID]
			if i <= hatchers or e.Instant then
				e.HatchRemaining = e.Instant and 0 or math.max(0, (e.HatchRemaining or 0) - step)
				if label then
					label.Text = "Hatching: " .. Format.Time(e.HatchRemaining)
					label.TextColor3 = World.Palette.Mint
				end
				if e.HatchRemaining <= 0 then
					p.Eggs[e.GUID] = nil
					p.Pets[e.GUID] = { GUID = e.GUID, PetId = e.PetId, MutationId = e.MutationId, SizeId = e.SizeId, Slot = e.Slot }
					local def = Data.Pet[e.PetId]
					local first = not p.Collection[e.PetId]
					p.Collection[e.PetId] = true
					p.Stats.Hatches = (p.Stats.Hatches or 0) + 1
					p.RunHatches = (p.RunHatches or 0) + 1
					Core.Popup(player, { Kind = "Hatched", PetId = e.PetId, MutationId = e.MutationId, SizeId = e.SizeId, New = first })
					Core.Effect("Hatch", { Pos = World.Plots[s.plotId].SlotCF[e.Slot].Position, Rarity = def.Rarity })
					Core.Fire("Hatched", player, e)
					hatched = true
				end
			elseif label then
				label.Text = "Waiting for hatcher…"
				label.TextColor3 = Color3.fromRGB(200, 210, 230)
			end
		end
		if hatched then
			Eggs.RenderPlot(player)
		end
		local inc = Eggs.IncomePerSecond(s)
		s.income = inc
		if inc > 0 then
			p.Uncollected = math.min(p.Uncollected + inc, Config.Server.MaxUncollected)
		end
		local plot = s.plotId and World.Plots[s.plotId]
		if plot then
			plot.CollectLabel.Text = "Collect $" .. Format.Money(p.Uncollected)
		end
		s.dirty = true
	end
end

local function fastTick()
	for player, s in pairs(Core.S) do
		local E = s.carrying
		if E then
			local pos = Core.Pos(player)
			local hum = Core.Humanoid(player)
			if not pos or not hum or not E.Model or not E.Model.Parent then
				abandonCarried(player)
			elseif s.plotId and World.InPlot(World.Plots[s.plotId], pos) then
				Eggs.Deposit(player)
			end
		end
	end
end

function Eggs.Start()
	for _, nest in ipairs(World.Nests) do
		Eggs.SpawnAtNest(nest)
	end
	for _, plot in pairs(World.Plots) do
		plot.CollectPad.Touched:Connect(function(hit)
			local char = hit.Parent
			local player = char and Players:GetPlayerFromCharacter(char)
			local s = player and Core.S[player]
			if s and s.plotId == plot.Id then
				Eggs.Collect(player)
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(1)
			local ok, err = pcall(secondTick)
			if not ok then
				warn("[STXv2] ornaments tick", err)
			end
		end
	end)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc >= 0.1 then
			acc = 0
			local ok, err = pcall(fastTick)
			if not ok then
				warn("[STXv2] carry tick", err)
			end
		end
	end)
	Core.Handle("Drop", function(player)
		Eggs.Drop(player, "Manual")
	end)
	Core.Handle("Collect", function(player)
		Eggs.Collect(player)
	end)
	Core.Handle("SellQuote", function(player, payload)
		if type(payload.GUID) == "string" and #payload.GUID <= 64 then
			Eggs.SellQuote(player, payload.GUID)
		end
	end)
	Core.Handle("SellConfirm", function(player, payload)
		if type(payload.GUID) == "string" and type(payload.Token) == "string" then
			Eggs.SellConfirm(player, payload.GUID, payload.Token)
		end
	end)
	-- kedvenc jelölés (eladásvédelem)
	Core.Handle("FavPet", function(player, payload, s)
		local pet = type(payload.GUID) == "string" and s.profile.Pets[payload.GUID]
		if not pet then
			return
		end
		pet.Fav = not pet.Fav or nil
		if s.sellQuote and s.sellQuote.GUID == payload.GUID then
			s.sellQuote = nil
		end
		s.dirty = true
	end)
	Core.Handle("ClaimIndex", function(player, payload, s)
		local p = s.profile
		local bi = math.floor(tonumber(payload.Biome) or 0)
		local list = Eggs.BiomePets(bi)
		if #list == 0 or p.IndexClaims[tostring(bi)] then
			return
		end
		for _, id in ipairs(list) do
			if not p.Collection[id] then
				return Core.Toast(player, "Collect every pet of this biome first!", "Warn")
			end
		end
		p.IndexClaims[tostring(bi)] = true
		s.dirty = true
		local egg = require(script.Parent.SecretOrnament).RarestEgg(bi)
		if egg then
			Eggs.GrantEgg(player, egg.Id, { SizeId = Config.IndexReward.EggSize, MutationId = Config.IndexReward.EggMutation })
		end
		Core.Popup(player, { Kind = "IndexReward", Biome = bi, Bonus = math.floor((Eggs.IndexBonus(p) - 1) * 100 + 0.5) })
		Core.Effect("Purchase", { UserId = player.UserId })
	end)
	Core.Handle("PetShield", function(player, payload, s)
		local p = s.profile
		local pet = type(payload.GUID) == "string" and p.Pets[payload.GUID]
		local why = Eggs.PetShieldBlock(p, pet)
		if why then
			return Core.Toast(player, why, "Warn")
		end
		local price = Eggs.PetShieldPrice(p, pet)
		if not Core.Spend(player, price) then
			return Core.Toast(player, "Not enough Cash! Need $" .. Format.Money(price), "Warn")
		end
		Eggs.ShieldPet(player, pet, PSH.CashSeconds)
	end)
	Core.Handle("SellCancel", function(player, _, s)
		s.sellQuote = nil
		s.dirty = true
	end)
	-- an owner leaving cancels raids on their eggs (no duplication / no loss)
	Players.PlayerRemoving:Connect(function(player)
		for _, E in pairs(Eggs.Live) do
			if E.Source == "Raid" and E.OriginalOwner == player.UserId then
				if E.Carrier then
					local cs = Core.S[E.Carrier]
					if cs then
						cs.carrying = nil
						cs.reservedSlot = nil
						E.Carrier:SetAttribute("Carrying", nil)
						Core.Toast(E.Carrier, "The ornament's owner left – it vanished.", "Warn")
					end
				end
				destroyLive(E)
			end
		end
	end)
end

return Eggs
