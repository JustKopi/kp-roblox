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

local moveFactor -- (lent definiálva: lassítás / fagyasztás)

-- Entities -------------------------------------------------------------------------------------
local function hpBar(root: BasePart, height: number, name: string, maxDist: number?)
	-- csak a harc közelében látszik (messziről nem zavar)
	local bb = RB.Billboard(root, height + 3, 260, 56, maxDist or 80)
	bb.AlwaysOnTop = (maxDist or 80) >= 200 -- a mini-bossok sávja ne látsszon át hegyen/falon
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
	e.Fill = hpBar(npc.Root, size.Y, name, kind == "Boss" and 220 or (kind == "Minion" and 60 or 80))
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
	-- V4: rebirth-kapus boss – jogosultság nélkül nem sebezhető
	local gate = e.GateId or (e.Parent and e.Parent.GateId)
	if gate then
		local ps = Core.S[player]
		if not (ps and Config.BossOpen(gate, ps.profile.Rebirths)) then
			if ps and os.clock() - (ps.lastGateToast or 0) > 4 then
				ps.lastGateToast = os.clock()
				Core.Toast(player, ("Reach Rebirth %d to fight %s!"):format(Config.BossGates[gate].Rebirth, e.Parent and e.Parent.Name or e.Name), "Warn")
			end
			return
		end
	end
	e.FirstHitAt = e.FirstHitAt or os.clock()
	e.FirstHit = e.FirstHit or {}
	e.FirstHit[player] = e.FirstHit[player] or os.clock()
	amount = math.max(1, math.floor(math.min(amount, BOSS.DamageCapPerHit) + 0.5))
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
					m.Npc:MoveTo(r.Position, m.Speed * moveFactor(m), 0)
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

-- Player projectiles (havas fegyverek, design/WEAPONS.md) ---------------------------------------------
local WCFG = Config.Weapons
local WR = WCFG.Rules
local GRAVITY_DOWN = Vector3.new(0, -1, 0)

local function segPointDist(a: Vector3, b: Vector3, p: Vector3)
	local ab = b - a
	local len2 = ab:Dot(ab)
	local tt = len2 > 0 and math.clamp((p - a):Dot(ab) / len2, 0, 1) or 0
	return (a + ab * tt - p).Magnitude
end

local function entityCenter(e)
	return e.Npc:Position() + Vector3.new(0, e.Height / 2, 0)
end

-- lassítás / fagyasztás: bossok legfeljebb 10% / 2 s, fagyasztásra immunisak; minion 40%, 0.6 s fagy + 4 s immunitás
local function applySlow(e, pct: number, seconds: number, freeze: number)
	local t = os.clock()
	if e.Kind == "Minion" then
		pct = math.min(pct, WR.MinionSlowCapPercent)
		if freeze > 0 and t >= (e.FreezeImmuneUntil or 0) then
			local f = math.min(freeze, WR.MinionFreezeMaxSeconds)
			e.FrozenUntil = t + f
			e.FreezeImmuneUntil = t + f + WR.MinionFreezeImmunitySeconds
		end
	else
		pct = math.min(pct, WR.BossSlowCapPercent)
		seconds = math.min(seconds, WR.BossSlowMaxSeconds)
	end
	if pct <= 0 or seconds <= 0 then
		return
	end
	-- nem adódnak össze: a legerősebb aktív hatás él
	if t >= (e.SlowUntil or 0) or pct >= (e.SlowPct or 0) then
		e.SlowPct = pct
		e.SlowUntil = t + seconds
	end
end

-- mozgási szorzó (0 = fagyott)
function moveFactor(e): number
	local t = os.clock()
	if (e.FrozenUntil or 0) > t then
		return 0
	end
	if (e.SlowUntil or 0) > t then
		return 1 - (e.SlowPct or 0) / 100
	end
	return 1
end
Combat.MoveFactor = moveFactor

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true
local function refreshRayFilter()
	local list = { World.NPCFolder }
	for _, p in ipairs(Players:GetPlayers()) do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	local life = workspace:FindFirstChild("STXv2World") and workspace.STXv2World:FindFirstChild("Life", true)
	if life then
		table.insert(list, life)
	end
	rayParams.FilterDescendantsInstances = list
end

local function explode(pr, at: Vector3, direct)
	Core.Effect("SnowBurst", { Pos = at, Radius = pr.Splash, Color = pr.Color })
	for _, e in ipairs(table.clone(Combat.Entities)) do
		if not e.Dead and e ~= direct and not pr.Hit[e] then
			local c = entityCenter(e)
			local d = math.max(0, (c - at).Magnitude - e.Radius)
			if d <= pr.Splash then
				local k = 1 - (1 - pr.SplashEdge) * (d / pr.Splash)
				pr.Hit[e] = true
				damageEntity(e, pr.Owner, pr.Damage * k)
				applySlow(e, pr.SlowPct, pr.SlowSec, pr.Freeze)
			end
		end
	end
end

local function stepProjectiles(dt)
	if #projectiles > 0 then
		refreshRayFilter()
	end
	for i = #projectiles, 1, -1 do
		local pr = projectiles[i]
		local remove = false
		-- célkövetés: korlátozott fordulás a kiválasztott cél felé
		if pr.Target and not pr.Target.Dead then
			local want = entityCenter(pr.Target) - pr.Pos
			if want.Magnitude > 0.5 then
				local cur = pr.Vel.Unit
				local ang = math.acos(math.clamp(cur:Dot(want.Unit), -1, 1))
				local maxT = math.rad(pr.Turn) * dt
				if ang > 1e-3 then
					local axis = cur:Cross(want.Unit)
					if axis.Magnitude > 1e-4 then
						pr.Vel = CFrame.fromAxisAngle(axis.Unit, math.min(ang, maxT)):VectorToWorldSpace(cur) * pr.Vel.Magnitude
					end
				end
			end
		end
		if pr.Gravity > 0 then
			pr.Vel += GRAVITY_DOWN * pr.Gravity * dt
		end
		local move = pr.Vel * dt
		local len = math.min(move.Magnitude, pr.Left)
		local a = pr.Pos
		local b = a + (move.Magnitude > 0 and move.Unit * len or Vector3.zero)
		-- NPC találat (a legközelebbi a szakaszon)
		local hit, hitT = nil, math.huge
		for _, e in ipairs(Combat.Entities) do
			if not e.Dead and not pr.Hit[e] then
				local c = entityCenter(e)
				if segPointDist(a, b, c) <= math.max(e.Radius, e.Height / 2) + WR.DirectHitRadius then
					local tt = (c - a):Dot(b - a)
					if tt < hitT then
						hit, hitT = e, tt
					end
				end
			end
		end
		-- fal / talaj (ívelt és robbanó lövedéknél fontos; a fal mögé nem lehet lőni)
		local wall = nil
		if len > 0 then
			wall = workspace:Raycast(a, b - a, rayParams)
		end
		if wall and (not hit or (wall.Position - a).Magnitude < (entityCenter(hit) - a).Magnitude - hit.Radius) then
			if pr.Splash > 0 then
				explode(pr, wall.Position, nil)
			end
			remove = true
		elseif hit then
			pr.Hit[hit] = true
			damageEntity(hit, pr.Owner, pr.Damage)
			applySlow(hit, pr.SlowPct, pr.SlowSec, pr.Freeze)
			if pr.Splash > 0 then
				explode(pr, entityCenter(hit), hit)
				remove = true
			elseif pr.Pierce > 0 then
				pr.Pierce -= 1
			else
				remove = true
			end
		end
		pr.Pos = b
		pr.Left -= len
		if pr.Left <= 0 or os.clock() > pr.Dies then
			remove = true
		end
		if remove then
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

local function ownedCount(player: Player)
	local n = 0
	for _, pr in ipairs(projectiles) do
		if pr.Owner == player then
			n += 1
		end
	end
	return n
end

-- célkövetés: induláskor a célzási iránytól legfeljebb Cone fokra, Range-en belül a legközelebbi cél
local function acquire(origin: Vector3, dir: Vector3, range: number, cone: number)
	local best, bd = nil, math.huge
	local cosMax = math.cos(math.rad(cone))
	for _, e in ipairs(Combat.Entities) do
		if not e.Dead then
			local v = entityCenter(e) - origin
			local d = v.Magnitude
			if d <= range and d > 0.1 and v.Unit:Dot(dir) >= cosMax and d < bd then
				best, bd = e, d
			end
		end
	end
	return best
end

local function launch(player: Player, def, dir: Vector3, damage: number, color, isSpecial: boolean?)
	local root = Core.Root(player)
	if not root then
		return
	end
	if ownedCount(player) >= WR.MaxProjectilesPerPlayer or #projectiles >= WR.MaxProjectilesPerServer then
		return
	end
	local origin = root.Position + Vector3.new(0, 1.5, 0) + dir * 2
	local pr = {
		Owner = player,
		Pos = origin,
		Vel = dir * def.Speed,
		Gravity = def.Gravity or 0,
		Left = def.Range,
		Dies = os.clock() + WR.ProjectileMaxLifetimeSeconds,
		Damage = math.min(damage, WR.MainDamageSanityCapPerProjectile),
		Splash = def.Splash or 0,
		SplashEdge = def.SplashEdge or 1,
		Pierce = def.Pierce or 0,
		SlowPct = def.SlowPercent or 0,
		SlowSec = def.SlowSeconds or 0,
		Freeze = def.Freeze or 0,
		Turn = def.HomingTurn or 0,
		Hit = {},
		Color = color,
	}
	if (def.HomingRange or 0) > 0 then
		pr.Target = acquire(origin, dir, def.HomingRange, def.HomingCone)
	end
	table.insert(projectiles, pr)
	Core.Effect("Shot", {
		From = origin,
		Dir = dir,
		Speed = def.Speed,
		Range = def.Range,
		Gravity = pr.Gravity,
		Color = color,
		Size = def.Size,
		Turn = pr.Turn,
		Target = pr.Target and pr.Target.Npc and pr.Target.Npc.Model or nil,
		Special = isSpecial,
		UserId = player.UserId,
	})
end

local function validDir(dir)
	if typeof(dir) ~= "Vector3" or dir.Magnitude < 0.5 or dir.Magnitude > 1.5 or dir.X ~= dir.X or dir.Y ~= dir.Y or dir.Z ~= dir.Z then
		return nil
	end
	return dir.Unit
end

local function combatReady(player: Player)
	local root = Core.Root(player)
	local hum = Core.Humanoid(player)
	if not root or not hum or hum.Health <= 0 then
		return nil
	end
	if CB.FireRequiresArenaOrMiniBossZone and not inArena(root.Position) and not miniZoneAt(root.Position) then
		return nil
	end
	return root
end

-- töltős fegyver: a szerver méri a töltést (ChargeStart -> Fire)
local function chargeStart(player: Player, _, s)
	local w = WCFG.ById[s.profile.Weapon]
	if w and w.Charge > 0 and combatReady(player) then
		s.chargeAt = os.clock()
	end
end

local function fire(player: Player, payload, s)
	local dir = validDir(payload and payload.Dir)
	if not dir or not combatReady(player) then
		return
	end
	local p = s.profile
	local w = WCFG.ById[p.Weapon] or WCFG.Weapons[1]
	local ammo = WCFG.ById[p.Snowball] or WCFG.Snowballs[1]
	local t = os.clock()
	if (s.fireReady or 0) > t or (s.attackLock or 0) > t then
		return
	end
	if w.Charge > 0 then
		-- teljes töltés kell (kis hálózati tűrés)
		if not s.chargeAt or t - s.chargeAt < w.Charge - 0.2 then
			return
		end
		s.chargeAt = nil
	end
	s.fireReady = t + w.Cooldown
	local damage = w.Damage * (ammo.Mult or 1)
	local color = (ammo.Id ~= "SnowFluff") and ammo.Color or w.Color
	launch(player, w, dir, damage, color)
	for i = 2, w.Projectiles do
		task.delay((i - 1) * math.max(0.05, w.BurstInterval), function()
			if combatReady(player) then
				launch(player, w, dir, damage, color)
			end
		end)
	end
end

local function throwSpecial(player: Player, payload, s)
	local dir = validDir(payload and payload.Dir)
	if not dir or not combatReady(player) then
		return
	end
	local p = s.profile
	local sp = p.Special ~= "" and WCFG.ById[p.Special]
	if not sp or not p.Specials[sp.Id] then
		return Core.Toast(player, "No special equipped", "Info")
	end
	local t = os.clock()
	if (s.specialReady or 0) > t or (s.attackLock or 0) > t then
		return
	end
	s.specialReady = t + sp.Cooldown
	s.attackLock = t + (sp.Lock or WR.SharedAttackLockSeconds)
	s.chargeAt = nil
	launch(player, sp, dir, sp.Damage, sp.Color, true)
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

-- V4: csak a jogosult (elég rebirth) játékosok
local function eligibleOnly(list, id: string)
	local out = {}
	for _, pl in ipairs(list) do
		local ps = Core.S[pl]
		if ps and Config.BossOpen(id, ps.profile.Rebirths) then
			table.insert(out, pl)
		end
	end
	return out
end
local function toastEligible(id: string, text: string)
	for pl, ps in pairs(Core.S) do
		if Config.BossOpen(id, ps.profile.Rebirths) then
			Core.Toast(pl, text, "Boss")
		end
	end
end

-- V4 kudarc / timeout: >=45 s aktív részvétel és max(30, HP×1%) sebzés után kis vigaszdíj (tojás nincs);
-- ugyanazt a tartós cooldownt fogyasztja, mint a siker, így nem farmolható
local function failReward(e, name: string, key: string, cooldown: number)
	local F = Config.BossFail
	local goal = math.max(F.MinDamage, e.MaxHP * F.DamageFraction)
	local now = os.clock()
	for player, dmg in pairs(e.Damage) do
		local ps = Core.S[player]
		local since = e.FirstHit and e.FirstHit[player]
		if ps and player.Parent and dmg >= goal and since and now - since >= F.ActiveSeconds then
			local cds = ps.profile.MiniCooldowns
			if (tonumber(cds[key]) or 0) <= os.time() then
				cds[key] = os.time() + cooldown
				local p = ps.profile
				local inc = math.min(Eggs.IncomePerSecond(ps), Config.ReferenceIncome(Config.HighestBiome(p.Speed, p.Rebirths)))
				local cash = math.max(1, math.floor(inc * F.IncomeSeconds))
				Core.AddCash(player, cash)
				Core.AddXP(player, F.XP)
				Core.Toast(player, ("%s got away! Consolation: $%s and %d XP"):format(name, Format.Money(cash), F.XP), "Info")
			end
		end
	end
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
	local e = newEntity("Boss", model, CFrame.new(center) * CFrame.Angles(0, math.pi, 0), hp, "KRAMPUS", { GateId = "Krampus" })
	Combat.Boss = e
	local ends = Core.Unix() + BOSS.FightSeconds
	pub:SetAttribute("BossState", "Fight")
	pub:SetAttribute("BossEnds", ends)
	pub:SetAttribute("BossHP", hp)
	pub:SetAttribute("BossMaxHP", hp)
	toastEligible("Krampus", "KRAMPUS has arrived! The arena gates are sealed!")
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
		toastEligible("Krampus", "Krampus defeated! Rewards sent to the heroes!")
		Core.Effect("BossDefeat", { Pos = center })
	else
		toastEligible("Krampus", "Krampus left. Try next time!")
		failReward(e, "Krampus", "Krampus", 1800)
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
				toastEligible("Krampus", "Krampus arrives in 1 minute! Join before the gates close!")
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
			-- tartós (UTC) cooldown a profilban: szerverváltással nem kerülhető meg
			local cds = s.profile.MiniCooldowns
			if (tonumber(cds[def.Id]) or 0) <= os.time() then
				cds[def.Id] = os.time() + def.RewardCooldownSeconds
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
		local e = newEntity("Mini", model, CFrame.new(home), def.HP, def.Name, { GateId = def.Id })
		Combat.Minis[def.Id] = e
		local biome = Data.BiomeAtZ(home.Z)
		Core.Effect("MiniSpawn", { Id = def.Id, Name = def.Name, Where = biome and biome.Name or "the wilds" })
		local dead = false
		e.OnDeath = function()
			dead = true
		end
		local emptySince = nil
		local cooldowns = {}
		local rot = 1
		local timedOut = false
		while not dead do
			-- V4: az első találattól számított időkorlát, utána a boss elmenekül (vigaszdíj)
			if e.FirstHitAt and os.clock() - e.FirstHitAt > (def.FightTimeoutSeconds or 180) then
				timedOut = true
				break
			end
			local near = eligibleOnly(playersNear(home, def.ArenaRadius), def.Id)
			if #near == 0 then
				emptySince = emptySince or os.clock()
				e.Npc:MoveTo(home, def.MoveSpeed, home.Y)
				if os.clock() - emptySince > def.ResetAfterEmptySeconds and e.HP < e.MaxHP then
					e.HP = e.MaxHP
					e.Damage = {}
					e.FirstHitAt = nil
					e.FirstHit = {}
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
					e.Npc:MoveTo(goal, def.MoveSpeed * moveFactor(e), home.Y)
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
		if timedOut then
			failReward(e, def.Name, def.Id, def.RewardCooldownSeconds)
		else
			Core.Effect("BossDefeat", { Pos = e.Npc:Position() })
			rewardMini(e, def)
		end
		removeEntity(e)
		Combat.Minis[def.Id] = nil
		task.wait(def.RespawnSeconds)
	end
end

-- Arena travel --------------------------------------------------------------------------------------------------
local function lockedOut(player: Player)
	return pub:GetAttribute("BossState") == "Fight" and not (Combat.Roster and Combat.Roster[player])
end

-- teleport-feltételek (szerver): hely, hordozott tárgy, farablás / kézbesítés állapota
local function busyCarrying(player: Player, s): string?
	if s.carrying then
		return "Place your ornament first."
	end
	if s.job then
		return "Finish your gift delivery first."
	end
	local Heist = require(script.Parent.Heist)
	if Heist.S and Heist.S.Player == player then
		return "You are carrying the Great Tree!"
	end
	if s.heist then
		return "You're in the Great Tree heist!"
	end
	return nil
end

local PORTAL_RANGE = 18
local function arenaEnter(player: Player, _, s)
	local root = Core.Root(player)
	if not root or not s then
		return
	end
	-- csak a portál mellől (a prompt távolsága + tűrés)
	local portal = World.ArenaPortal
	if not portal or (root.Position - portal.Position).Magnitude > PORTAL_RANGE then
		return
	end
	if not Config.BossOpen("Krampus", s.profile.Rebirths) then
		return Core.Toast(player, ("Krampus unlocks at Rebirth %d."):format(Config.BossGates.Krampus.Rebirth), "Warn")
	end
	if lockedOut(player) then
		return Core.Toast(player, "The battle already started – wait for the next Krampus!", "Warn")
	end
	local why = busyCarrying(player, s)
	if why then
		return Core.Toast(player, why, "Warn")
	end
	s.allowTeleportUntil = os.clock() + 2
	root.CFrame = CFrame.new(RB.V3(Config.Map.ArenaEntrance) + Vector3.new(0, 2, 0))
end
local function arenaLeave(player: Player, _, s)
	local root = Core.Root(player)
	if not root or not s then
		return
	end
	-- csak az arénából / a bejárata elől lehet "hazaugrani"; hordozott tárggyal soha
	local c = RB.V3(Config.Map.ArenaCenter)
	local near = math.abs(root.Position.X - c.X) < 130 and root.Position.Z > c.Z - 170 and root.Position.Z < c.Z + 130
	if not (inArena(root.Position) or near) then
		return
	end
	if busyCarrying(player, s) then
		return
	end
	s.allowTeleportUntil = os.clock() + 2
	root.CFrame = CFrame.new(RB.V3(Config.Map.ArenaReturn) + Vector3.new(0, 2, 0))
end

function Combat.Start()
	pub:SetAttribute("BossState", "Waiting")
	Core.Handle("Fire", fire)
	Core.Handle("ChargeStart", chargeStart)
	Core.Handle("ThrowSpecial", throwSpecial)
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
				if inside and (lockedOut(player) or not Config.BossOpen("Krampus", s.profile.Rebirths)) then
					-- késve érkezett: vissza a bejárat elé
					r.AssemblyLinearVelocity = Vector3.zero
					r.CFrame = CFrame.new(RB.V3(Config.Map.ArenaReturn) + Vector3.new(0, 3, 0))
					inside = false
					if os.clock() - (s.lastLockToast or 0) > 3 then
						s.lastLockToast = os.clock()
						if Config.BossOpen("Krampus", s.profile.Rebirths) then
							Core.Toast(player, "The battle already started – wait for the next Krampus!", "Warn")
						else
							Core.Toast(player, ("Krampus unlocks at Rebirth %d."):format(Config.BossGates.Krampus.Rebirth), "Warn")
						end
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
