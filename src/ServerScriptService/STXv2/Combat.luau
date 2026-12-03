--!nonstrict
-- Steal The XMas v2 – snowball launchers, Krampus world boss (:15 / :45 UTC) and 4 mini-bosses.
-- Projectiles are simulated on the server without parts; clients draw them from "Shot" effects.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Eggs = require(script.Parent.Eggs)
local Npc = require(script.Parent.Npc)
local Config, Data, RB, Format = Core.Config, Core.Data, Core.RB, Core.Format
local CB, BOSS = Config.Combat, Config.Boss

local Combat = { Entities = {}, Boss = nil, Minis = {} }
local pub = Core.Public
local projectiles = {}
local hostile = {} -- boss-side projectiles

local ARENA_C = RB.V3(Config.Map.BossZone.Position)
local ARENA_S = RB.V3(Config.Map.BossZone.Size)

local function inArena(pos: Vector3)
	return Core.InBox(pos, ARENA_C, ARENA_S)
end

local function miniZoneAt(pos: Vector3)
	for _, z in ipairs(Config.Map.MiniBossZones) do
		local c = RB.V3(z.Position)
		if (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(c.X, 0, c.Z)).Magnitude <= CB.MiniBossCombatRadius then
			return z
		end
	end
	return nil
end
Combat.MiniZoneAt = miniZoneAt
Combat.InArena = inArena

-- Entities -------------------------------------------------------------------------------------
local function hpBar(root: BasePart, height: number, name: string)
	local bb = RB.Billboard(root, height + 3, 260, 56, 400)
	RB.Label(bb, name, Color3.fromRGB(255, 120, 120), 24, 0)
	local back = Instance.new("Frame")
	back.Size = UDim2.new(1, 0, 0, 18)
	back.Position = UDim2.fromOffset(0, 28)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 30)
	back.BorderSizePixel = 0
	back.Parent = bb
	Instance.new("UICorner", back).CornerRadius = UDim.new(0, 8)
	local fill = Instance.new("Frame")
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(225, 70, 90)
	fill.BorderSizePixel = 0
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 8)
	return fill
end

local function newEntity(kind: string, model: Model, cf: CFrame, hp: number, name: string, extra)
	model:SetAttribute("Hittable", true)
	local npc = Npc.new(model, cf, World.NPCFolder)
	local e = {
		Kind = kind,
		Npc = npc,
		HP = hp,
		MaxHP = hp,
		Name = name,
		Damage = {},
		LastHit = {},
		Radius = 0,
	}
	local _, size = model:GetBoundingBox()
	e.Radius = math.max(size.X, size.Z) / 2
	e.Height = size.Y
	e.Fill = hpBar(npc.Root, size.Y, name)
	for k, v in pairs(extra or {}) do
		e[k] = v
	end
	table.insert(Combat.Entities, e)
	return e
end

local function removeEntity(e)
	e.Dead = true
	local i = table.find(Combat.Entities, e)
	if i then
		table.remove(Combat.Entities, i)
	end
	if e.Npc then
		e.Npc:Destroy()
	end
end

local function damageEntity(e, player: Player, amount: number)
	if e.Dead then
		return
	end
	amount = math.min(amount, BOSS.DamageCapPerHit)
	e.HP = math.max(0, e.HP - amount)
	if e.Kind ~= "Minion" or not e.Parent then
		e.Damage[player] = (e.Damage[player] or 0) + amount
		e.LastHit[player] = os.clock()
	elseif e.Parent then
		e.Parent.LastHit[player] = os.clock()
	end
	e.Fill.Size = UDim2.fromScale(e.HP / e.MaxHP, 1)
	Core.Effect("Hit", { Pos = e.Npc:Position() + Vector3.new(0, e.Height * 0.6, 0), Amount = amount })
	if e.HP <= 0 and e.OnDeath then
		e.OnDeath(e)
	end
end

-- Player hits from hostile attacks ----------------------------------------------------------------
local function hurt(player: Player, amount: number, from: Vector3?, knock: number?)
	local s = Core.S[player]
	local hum = Core.Humanoid(player)
	if not s or not hum or (s.respawnImmuneUntil or 0) > os.clock() then
		return
	end
	hum:TakeDamage(amount)
	local root = Core.Root(player)
	if root and from and knock then
		local d = root.Position - from
		d = Vector3.new(d.X, 0, d.Z)
		if d.Magnitude > 0.1 then
			root.AssemblyLinearVelocity = d.Unit * knock * 4 + Vector3.new(0, 25, 0)
		end
	end
	Core.NotifyRemote:FireClient(player, "Hurt", { Amount = amount })
end

local function playersNear(center: Vector3, radius: number, filter)
	local out = {}
	for player in pairs(Core.S) do
		local r = Core.Root(player)
		if r and Core.Humanoid(player) then
			local d = Vector3.new(r.Position.X - center.X, 0, r.Position.Z - center.Z).Magnitude
			if d <= radius and (not filter or filter(r.Position)) then
				table.insert(out, player)
			end
		end
	end
	return out
end

-- Telegraphs ------------------------------------------------------------------------------------------
local function telegraphDisc(center: Vector3, radius: number, seconds: number)
	Core.Effect("TeleDisc", { Pos = center, Radius = radius, Time = seconds })
end
local function telegraphLine(from: Vector3, dir: Vector3, length: number, width: number, seconds: number)
	Core.Effect("TeleLine", { From = from, Dir = dir, Length = length, Width = width, Time = seconds })
end

local function slam(e, atk)
	local c = e.Npc:Position()
	e.Npc:SignalAttack("Slam", atk.TelegraphSeconds) -- kliens-animáció (attribútum)
	telegraphDisc(c, atk.Radius, atk.TelegraphSeconds)
	task.wait(atk.TelegraphSeconds)
	if e.Dead then
		return
	end
	Core.Effect("Slam", { Pos = c, Radius = atk.Radius })
	for _, p in ipairs(playersNear(c, atk.Radius)) do
		hurt(p, atk.Damage, c, atk.KnockbackStuds or 6)
	end
end

local function lineAttack(e, atk, target: Player?)
	local c = e.Npc:Position()
	local tr = target and Core.Root(target)
	if not tr then
		return
	end
	local dir = Vector3.new(tr.Position.X - c.X, 0, tr.Position.Z - c.Z)
	if dir.Magnitude < 0.1 then
		dir = Vector3.new(0, 0, 1)
	end
	dir = dir.Unit
	e.Npc:Face(c + dir)
	e.Npc:SignalAttack("Lunge", atk.TelegraphSeconds) -- kliens-animáció (attribútum)
	telegraphLine(c, dir, atk.Length, atk.Width, atk.TelegraphSeconds)
	task.wait(atk.TelegraphSeconds)
	if e.Dead then
		return
	end
	Core.Effect("LineWave", { From = c, Dir = dir, Length = atk.Length, Width = atk.Width, Time = atk.TravelSeconds })
	local hitSet = {}
	local steps = 10
	for i = 1, steps do
		task.wait(atk.TravelSeconds / steps)
		local front = c + dir * (atk.Length * i / steps)
		for player in pairs(Core.S) do
			local r = Core.Root(player)
			if r and not hitSet[player] then
				local rel = r.Position - c
				local along = rel:Dot(dir)
				local side = (Vector3.new(rel.X, 0, rel.Z) - dir * along).Magnitude
				if along >= 0 and along <= (front - c).Magnitude and side <= atk.Width / 2 + 1 then
					hitSet[player] = true
					hurt(player, atk.Damage, c, 4)
				end
			end
		end
	end
end

local function volley(e, atk)
	local c = e.Npc:Position() + Vector3.new(0, e.Height * 0.6, 0)
	local targets = playersNear(e.Npc:Position(), 130, inArena)
	Core.Effect("Roar", { Pos = c })
	e.Npc:SignalAttack("Roar", atk.TelegraphSeconds) -- kliens-animáció (attribútum)
	task.wait(atk.TelegraphSeconds)
	for shot = 1, atk.Shots do
		if e.Dead then
			return
		end
		for i, player in ipairs(targets) do
			if i > atk.TargetCount then
				break
			end
			local r = Core.Root(player)
			if r then
				local dir = (r.Position - c).Unit
				table.insert(hostile, { Pos = c, Dir = dir, Speed = atk.ProjectileSpeed, Left = 140, Radius = atk.ProjectileRadius, Damage = atk.Damage, Target = player })
				Core.Effect("Shot", { From = c, Dir = dir, Speed = atk.ProjectileSpeed, Range = 140, Hostile = true })
			end
		end
		task.wait(atk.ShotGapSeconds)
	end
end

-- Minions -----------------------------------------------------------------------------------------------
local function summon(e, atk)
	local c = e.Npc:Position()
	e.Npc:SignalAttack("Summon", atk.TelegraphSeconds) -- kliens-animáció (attribútum)
	telegraphDisc(c, atk.SpawnRadius, atk.TelegraphSeconds)
	task.wait(atk.TelegraphSeconds)
	local alive = 0
	for _, x in ipairs(Combat.Entities) do
		if x.Kind == "Minion" then
			alive += 1
		end
	end
	local mdef = BOSS.Minion
	for i = 1, atk.Count do
		if alive >= BOSS.ActiveAddCap or e.Dead then
			break
		end
		alive += 1
		local ang = (i / atk.Count) * math.pi * 2
		local pos = c + Vector3.new(math.cos(ang) * atk.SpawnRadius, 0, math.sin(ang) * atk.SpawnRadius)
		local model = RB.Build(mdef.Recipe, mdef.Id)
		local m = newEntity("Minion", model, CFrame.new(pos), mdef.HP, "Coalcap", { Parent = e, Expire = os.clock() + mdef.LifetimeSeconds, Speed = mdef.Speed, Touch = {} })
		m.OnDeath = function(x)
			Core.Effect("Poof", { Pos = x.Npc:Position() })
			removeEntity(x)
		end
	end
end

local function minionTick()
	local t = os.clock()
	for _, m in ipairs(table.clone(Combat.Entities)) do
		if m.Kind == "Minion" then
			if t > m.Expire or (m.Parent and m.Parent.Dead) then
				removeEntity(m)
			else
				local pos = m.Npc:Position()
				local best, bd = nil, math.huge
				for player in pairs(Core.S) do
					local r = Core.Root(player)
					if r and Core.Humanoid(player) and inArena(r.Position) then
						local d = (r.Position - pos).Magnitude
						if d < bd then
							best, bd = player, d
						end
					end
				end
				if best then
					local r = Core.Root(best)
					m.Npc:MoveTo(r.Position, m.Speed, 0)
					if bd < 5 and t - (m.Touch[best] or 0) > BOSS.Minion.ContactCooldownSeconds then
						m.Touch[best] = t
						m.Npc:SignalAttack("Pounce", 0.1) -- kliens-animáció (attribútum)
						hurt(best, BOSS.Minion.ContactDamage, pos, 3)
					end
				end
			end
		end
	end
end

-- Player projectiles -----------------------------------------------------------------------------------
local function segPointDist(a: Vector3, b: Vector3, p: Vector3)
	local ab = b - a
	local len2 = ab:Dot(ab)
	local tt = len2 > 0 and math.clamp((p - a):Dot(ab) / len2, 0, 1) or 0
	return (a + ab * tt - p).Magnitude
end

local function stepProjectiles(dt)
	for i = #projectiles, 1, -1 do
		local pr = projectiles[i]
		local step = math.min(pr.Left, pr.Speed * dt)
		local a = pr.Pos
		local b = a + pr.Dir * step
		local hit = nil
		for _, e in ipairs(Combat.Entities) do
			if not e.Dead then
				local base = e.Npc:Position()
				local center = base + Vector3.new(0, e.Height / 2, 0)
				local d = segPointDist(a, b, center)
				if d <= math.max(e.Radius, e.Height / 2) + CB.ProjectileRadius then
					hit = e
					break
				end
			end
		end
		pr.Pos = b
		pr.Left -= step
		if hit then
			damageEntity(hit, pr.Owner, pr.Damage)
			table.remove(projectiles, i)
		elseif pr.Left <= 0 then
			table.remove(projectiles, i)
		end
	end
	for i = #hostile, 1, -1 do
		local pr = hostile[i]
		local step = math.min(pr.Left, pr.Speed * dt)
		local a = pr.Pos
		local b = a + pr.Dir * step
		local done = false
		for player in pairs(Core.S) do
			local r = Core.Root(player)
			if r and segPointDist(a, b, r.Position) <= pr.Radius + 1.6 then
				hurt(player, pr.Damage, nil, nil)
				done = true
				break
			end
		end
		pr.Pos = b
		pr.Left -= step
		if done or pr.Left <= 0 then
			table.remove(hostile, i)
		end
	end
end

local function fire(player: Player, payload, s)
	local dir = payload.Dir
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.5 or dir.Magnitude > 1.5 then
		return
	end
	dir = dir.Unit
	local root = Core.Root(player)
	if not root or not Core.Humanoid(player) then
		return
	end
	if CB.FireRequiresArenaOrMiniBossZone and not inArena(root.Position) and not miniZoneAt(root.Position) then
		return
	end
	local l = Config.Launchers[s.profile.LauncherTier] or Config.Launchers[1]
	local t = os.clock()
	if (s.fireReady or 0) > t then
		return
	end
	s.fireReady = t + l.CooldownSeconds * 0.95
	local count = 0
	for _, pr in ipairs(projectiles) do
		if pr.Owner == player then
			count += 1
		end
	end
	if count >= CB.MaxProjectilesPerPlayer then
		return
	end
	local origin = root.Position + Vector3.new(0, 1.5, 0) + dir * 2
	table.insert(projectiles, { Owner = player, Pos = origin, Dir = dir, Speed = l.ProjectileSpeed, Left = l.Range, Damage = l.Damage })
	Core.Effect("Shot", { From = origin, Dir = dir, Speed = l.ProjectileSpeed, Range = l.Range, UserId = player.UserId, Tier = s.profile.LauncherTier })
end

-- Krampus ---------------------------------------------------------------------------------------------------
local studioFirst = nil
local function nextBossUnix(now)
	if RunService:IsStudio() then
		studioFirst = studioFirst or (now + 90)
		if now < studioFirst then
			return studioFirst
		end
	end
	return Config.NextKrampusUnix(now)
end

local function rewardBoss(e, victory: boolean)
	local goal = Config.ContributionGoal(e.MaxHP, BOSS.ContributionFraction, BOSS.ContributionMinDamage)
	local top, topDmg = nil, 0
	for player, dmg in pairs(e.Damage) do
		if dmg > topDmg then
			top, topDmg = player, dmg
		end
	end
	for player, dmg in pairs(e.Damage) do
		local s = Core.S[player]
		if s and player.Parent then
			if victory and dmg >= goal then
				local cash = Config.KrampusCash(dmg)
				Core.AddCash(player, cash)
				Core.AddXP(player, BOSS.RewardXP)
				s.profile.Titles[BOSS.ParticipationTitle] = true
				if player == top then
					s.profile.Titles[BOSS.TopDamageTitle] = true
				end
				s.profile.Stats.BossKills = (s.profile.Stats.BossKills or 0) + 1
				Eggs.GrantEgg(player, BOSS.RewardEgg)
				Core.Popup(player, { Kind = "BossReward", Cash = cash, XP = BOSS.RewardXP, Egg = BOSS.RewardEgg, Damage = math.floor(dmg) })
			elseif victory then
				Core.Toast(player, ("You dealt %d damage – reward goal was %d. Next time!"):format(dmg, goal), "Warn")
			end
		end
	end
end

local function bossFight()
	local alive = 0
	-- névsor: aki a kezdéskor az arénában van; harc közben más nem léphet be
	Combat.Roster = {}
	for player in pairs(Core.S) do
		local r = Core.Root(player)
		if r and inArena(r.Position) then
			alive += 1
			Combat.Roster[player] = true
		end
	end
	local hp = Config.KrampusHP(math.max(BOSS.MinPlayers, alive))
	local model = RB.Get("Krampus", BOSS.Recipe, 20)
	local center = RB.V3(BOSS.Position)
	local e = newEntity("Boss", model, CFrame.new(center) * CFrame.Angles(0, math.pi, 0), hp, "KRAMPUS", {})
	Combat.Boss = e
	local ends = Core.Unix() + BOSS.FightSeconds
	pub:SetAttribute("BossState", "Fight")
	pub:SetAttribute("BossEnds", ends)
	pub:SetAttribute("BossHP", hp)
	pub:SetAttribute("BossMaxHP", hp)
	Core.ToastAll("KRAMPUS has arrived! The arena gates are sealed!", "Boss")
	Core.Effect("BossSpawn", { Pos = center })
	local victory = false
	e.OnDeath = function()
		victory = true
	end
	local cooldowns = {}
	local rot = 1
	while not victory and Core.Unix() < ends do
		pub:SetAttribute("BossHP", e.HP)
		-- face nearest
		local targets = playersNear(center, 140, inArena)
		if #targets > 0 then
			local r = Core.Root(targets[1])
			if r then
				e.Npc:Face(r.Position)
			end
			local atkId = BOSS.Rotation[rot]
			rot = rot % #BOSS.Rotation + 1
			local atk
			for _, a in ipairs(BOSS.Attacks) do
				if a.Id == atkId then
					atk = a
				end
			end
			local mult = (e.HP / e.MaxHP <= BOSS.Phase2AtHPFraction) and BOSS.Phase2CooldownMultiplier or 1
			if atk and os.clock() >= (cooldowns[atkId] or 0) then
				cooldowns[atkId] = os.clock() + atk.CooldownSeconds * mult
				if atkId == "Slam" then
					slam(e, atk)
				elseif atkId == "Volley" then
					volley(e, atk)
				elseif atkId == "Summon" then
					summon(e, atk)
				end
				task.wait(BOSS.AttackGapSeconds * mult)
			else
				task.wait(0.5)
			end
		else
			task.wait(1)
		end
	end
	pub:SetAttribute("BossHP", e.HP)
	if victory then
		Core.ToastAll("Krampus defeated! Rewards sent to the heroes!", "Boss")
		Core.Effect("BossDefeat", { Pos = center })
	else
		Core.ToastAll("Krampus left. Try next time!", "Boss")
	end
	rewardBoss(e, victory)
	removeEntity(e)
	Combat.Boss = nil
	Combat.Roster = nil
	for _, x in ipairs(table.clone(Combat.Entities)) do
		if x.Kind == "Minion" then
			removeEntity(x)
		end
	end
end

-- admin: a következő Krampus `seconds` mp múlva (ha harc megy, hatástalan)
function Combat.ForceBossIn(seconds: number)
	if pub:GetAttribute("BossState") == "Fight" then
		return
	end
	Combat.ForceAt = Core.Unix() + math.max(3, seconds)
end

local function bossScheduler()
	while true do
		local now = Core.Unix()
		local nextAt = nextBossUnix(now)
		pub:SetAttribute("BossNext", nextAt)
		pub:SetAttribute("BossState", "Waiting")
		local announced = false
		while Core.Unix() < nextAt do
			-- admin: Krampus előrehozása
			if Combat.ForceAt and Combat.ForceAt < nextAt then
				nextAt = Combat.ForceAt
				pub:SetAttribute("BossNext", nextAt)
				announced = false
			end
			Combat.ForceAt = nil
			if not announced and nextAt - Core.Unix() <= BOSS.AnnouncementSeconds then
				announced = true
				pub:SetAttribute("BossState", "Soon")
				Core.ToastAll("Krampus arrives in 1 minute! Join before the gates close!", "Boss")
			end
			task.wait(1)
		end
		local ok, err = pcall(bossFight)
		if not ok then
			warn("[STXv2] boss", err)
			if Combat.Boss then
				removeEntity(Combat.Boss)
				Combat.Boss = nil
			end
		end
		task.wait(5)
	end
end

-- Mini-bosses -------------------------------------------------------------------------------------------------
local miniModelId = { Nutcracker = "Nutcracker", Golem = "Golem", Yeti = "Yeti", Brute = "Brute" }

local function rewardMini(e, def)
	local goal = Config.ContributionGoal(e.MaxHP, def.ContributionFraction, def.ContributionMinDamage)
	for player, dmg in pairs(e.Damage) do
		local s = Core.S[player]
		if s and player.Parent and dmg >= goal then
			s.miniCooldown = s.miniCooldown or {}
			if (s.miniCooldown[def.Id] or 0) <= os.clock() then
				s.miniCooldown[def.Id] = os.clock() + def.RewardCooldownSeconds
				Core.AddCash(player, def.RewardCash)
				Core.AddXP(player, def.RewardXP)
				Eggs.GrantEgg(player, def.RewardEgg, { PetId = def.GuaranteedPet })
				Core.Popup(player, { Kind = "BossReward", Cash = def.RewardCash, XP = def.RewardXP, Egg = def.RewardEgg, Damage = math.floor(dmg), Name = def.Name })
			else
				Core.Toast(player, def.Name .. " defeated! (reward on cooldown)", "Info")
			end
		end
	end
end

local function miniLoop(def)
	task.wait(RunService:IsStudio() and 20 or def.FirstSpawnAfterServerSeconds)
	local home = RB.V3(def.Position)
	while true do
		local model = RB.Get(miniModelId[def.Id], def.Recipe, 14)
		local e = newEntity("Mini", model, CFrame.new(home), def.HP, def.Name, {})
		Combat.Minis[def.Id] = e
		local biome = Data.BiomeAtZ(home.Z)
		Core.Effect("MiniSpawn", { Name = def.Name, Where = biome and biome.Name or "the wilds" })
		local dead = false
		e.OnDeath = function()
			dead = true
		end
		local emptySince = nil
		local cooldowns = {}
		local rot = 1
		while not dead do
			local near = playersNear(home, def.ArenaRadius)
			if #near == 0 then
				emptySince = emptySince or os.clock()
				e.Npc:MoveTo(home, def.MoveSpeed, home.Y)
				if os.clock() - emptySince > def.ResetAfterEmptySeconds and e.HP < e.MaxHP then
					e.HP = e.MaxHP
					e.Damage = {}
					e.Fill.Size = UDim2.fromScale(1, 1)
				end
				task.wait(0.5)
			else
				emptySince = nil
				local target = near[Core.Rng:NextInteger(1, #near)]
				local r = Core.Root(target)
				if r then
					local d = (Vector3.new(r.Position.X, 0, r.Position.Z) - Vector3.new(home.X, 0, home.Z))
					local goal = home + (d.Magnitude > 50 and d.Unit * 50 or d)
					e.Npc:MoveTo(goal, def.MoveSpeed, home.Y)
				end
				local atkId = def.Rotation[rot]
				rot = rot % #def.Rotation + 1
				local atk
				for _, a in ipairs(def.Attacks) do
					if a.Id == atkId then
						atk = a
					end
				end
				if atk and os.clock() >= (cooldowns[atkId] or 0) then
					cooldowns[atkId] = os.clock() + atk.CooldownSeconds
					if atkId == "Stomp" then
						slam(e, atk)
					else
						lineAttack(e, atk, target)
					end
				end
				task.wait(def.AttackGapSeconds)
			end
		end
		Core.Effect("BossDefeat", { Pos = e.Npc:Position() })
		rewardMini(e, def)
		removeEntity(e)
		Combat.Minis[def.Id] = nil
		task.wait(def.RespawnSeconds)
	end
end

-- Arena travel --------------------------------------------------------------------------------------------------
local function lockedOut(player: Player)
	return pub:GetAttribute("BossState") == "Fight" and not (Combat.Roster and Combat.Roster[player])
end

local function arenaEnter(player: Player, _, s)
	if lockedOut(player) then
		return Core.Toast(player, "The battle already started – wait for the next Krampus!", "Warn")
	end
	if s.carrying then
		return Core.Toast(player, "Place your ornament before joining the battle.", "Warn")
	end
	local root = Core.Root(player)
	if root then
		root.CFrame = CFrame.new(RB.V3(Config.Map.ArenaEntrance) + Vector3.new(0, 2, 0))
	end
end
local function arenaLeave(player: Player)
	local root = Core.Root(player)
	if root then
		root.CFrame = CFrame.new(RB.V3(Config.Map.ArenaReturn) + Vector3.new(0, 2, 0))
	end
end

function Combat.Start()
	pub:SetAttribute("BossState", "Waiting")
	Core.Handle("Fire", fire)
	Core.Handle("ArenaEnter", arenaEnter)
	Core.Handle("ArenaLeave", arenaLeave)
	local portalPrompt = World.ArenaPortal:FindFirstChildOfClass("ProximityPrompt")
	if portalPrompt then
		portalPrompt.Triggered:Connect(function(player)
			local s = Core.S[player]
			if s then
				arenaEnter(player, nil, s)
			end
		end)
	end
	RunService.Heartbeat:Connect(function(dt)
		stepProjectiles(dt)
	end)
	task.spawn(function()
		while true do
			task.wait(0.2)
			pcall(minionTick)
			for player, s in pairs(Core.S) do
				local r = Core.Root(player)
				local inside = r and inArena(r.Position) or false
				if inside and lockedOut(player) then
					-- késve érkezett: vissza a bejárat elé
					r.AssemblyLinearVelocity = Vector3.zero
					r.CFrame = CFrame.new(RB.V3(Config.Map.ArenaReturn) + Vector3.new(0, 3, 0))
					inside = false
					if os.clock() - (s.lastLockToast or 0) > 3 then
						s.lastLockToast = os.clock()
						Core.Toast(player, "The battle already started – wait for the next Krampus!", "Warn")
					end
				end
				if s.inArena ~= inside then
					s.inArena = inside
					player:SetAttribute("InArena", inside)
				end
				local mz = r and miniZoneAt(r.Position)
				local mzId = mz and mz.Id or nil
				if player:GetAttribute("MiniZone") ~= mzId then
					player:SetAttribute("MiniZone", mzId)
				end
			end
		end
	end)
	task.spawn(bossScheduler)
	for _, def in ipairs(Config.MiniBosses) do
		task.spawn(miniLoop, def)
	end
end

return Combat
