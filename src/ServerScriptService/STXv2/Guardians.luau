--!nonstrict
-- Steal The XMas v2 – nest guardians: chase whoever carries their nest's egg; a catch drops the egg.
local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Eggs = require(script.Parent.Eggs)
local Npc = require(script.Parent.Npc)
local Config, Data, RB = Core.Config, Core.Data, Core.RB
local AI = Config.GuardianAI

local Guardians = { List = {} }

-- V4 menekülési képlet (EscapeRules): a biome-küszöbből számolt hordási sebesség, nem a játékosé
local function carrySpeed(biome): number
	return Config.WardCarrySpeed(biome)
end

local function buildOne(nest, spec, leadHome)
	local def = Data.Guardian[spec and spec.Type or nest.Biome.Guardian] or Data.Guardian[nest.Biome.Guardian]
	local model = RB.Get(def.Id, def.Recipe, 10)
	model.Name = def.Id
	local home
	if spec and spec.Role == "Flanker" and leadHome then
		local o = spec.Offset or { 0, 0 }
		home = leadHome + Vector3.new(o[1], 0, o[2])
	else
		home = leadHome
	end
	local npc = Npc.new(model, CFrame.lookAt(home, nest.Position), World.NPCFolder)
	local bb = RB.Billboard(npc.Root, npc.Height + 2, 180, 40, 90)
	RB.Label(bb, def.Name, Data.RarityColor("Legendary"), 22)
	local status = RB.Label(bb, "", Color3.fromRGB(255, 120, 120), 18, 22)
	return {
		Def = def,
		Nest = nest,
		Home = home,
		Npc = npc,
		State = "Idle",
		Status = status,
		Role = spec and spec.Role or "Pursuer",
		Speed = def.Speed + (spec and spec.SpeedAdjust or 0),
		SpeedAdjust = spec and spec.SpeedAdjust or 0,
		Delay = spec and spec.Delay or 0,
	}
end

-- egy fészek összes őre (régi fészek: egy vezető a régi helyén)
local function build(nest)
	local list = {}
	local base = nest.Position + RB.V3(Config.Map.NestGuardianOffset)
	local guards = nest.Def and nest.Def.Guards
	if not guards or #guards == 0 then
		table.insert(list, buildOne(nest, nil, base))
	else
		-- a vezető a tojás mögött d = 6.5 + 8 + .3v távolságra (legalább a régi 16 stud)
		local d = math.max(16, 6.5 + 8 + 0.3 * carrySpeed(nest.Biome))
		local leadHome = nest.Position + Vector3.new(0, 0, d)
		for _, spec in ipairs(guards) do
			table.insert(list, buildOne(nest, spec, leadHome))
		end
	end
	return list
end

-- Elkapás után Speed Rush ajánlat ------------------------------------------------------------------------
local OFFER = Config.Monetization.CaughtOffer

local function caughtOffer(player: Player, g, sizeId: string?)
	local s = Core.S[player]
	if not OFFER or not OFFER.Enabled or not s then
		return
	end
	s.catches = (s.catches or 0) + 1
	local t = os.clock()
	if s.catches < OFFER.MinCatches or t - (s.joinedAt or t) < OFFER.GraceSeconds or t - (s.lastCaughtOffer or -1e9) < OFFER.CooldownSeconds then
		return
	end
	s.lastCaughtOffer = t
	local cur = s.profile.Speed or 0
	-- ennyi Speeddel lehetett volna biztonságosan elvinni ezt a méretet (Config.NestRecSpeed); nil: csak ügyességgel
	local need = Config.NestRecSpeed(g.Nest.Biome, sizeId or "Regular", g.Nest.Position)
	local gap = need and math.max(0, math.ceil((need - cur) / 10) * 10) or 0
	local e = Data.Product[OFFER.Product]
	-- második ajánlat: nagy díszhez Second Chance, egyébként az olcsó Speed Snack
	local alt = (sizeId == "Large" or sizeId == "Giant") and "SecondChance" or "MiniSpeed"
	local ae = Data.Product[alt]
	task.delay(AI.CaughtRagdollSeconds + 0.5, function()
		if player.Parent then
			Core.Popup(player, {
				Kind = "CaughtOffer",
				Id = OFFER.Product,
				Gap = gap,
				Gain = Config.SpeedRushAmount(cur),
				Robux = e and e.SuggestedRobux or 0,
				AltId = ae and alt or nil,
				AltGain = alt == "MiniSpeed" and Config.SpeedProductAmount(alt, cur) or nil,
				AltRobux = ae and ae.SuggestedRobux or nil,
			})
		end
	end)
end

local function catch(g, player: Player)
	local s = Core.S[player]
	if not s or (s.guardImmuneUntil or 0) > os.clock() then
		return
	end
	-- egyszeri catch-zár tojásonként: ha egy másik őr már elkapta (a tojás visszament), ez nem kap el újra
	if g.Egg and s.carrying ~= g.Egg then
		g.State = "Return"
		g.Target = nil
		return
	end
	local root = Core.Root(player)
	local hum = Core.Humanoid(player)
	local sizeId = s.carrying and s.carrying.SizeId
	-- Second Chance (Robux): a tárolt töltet elhasználódik, a dísz a játékosnál marad, az őr visszafordul
	if s.carrying and (s.profile.SecondChances or 0) > 0 then
		s.profile.SecondChances -= 1
		s.dirty = true
		s.guardImmuneUntil = os.clock() + AI.CaughtInvulnerabilitySeconds
		Core.Toast(player, ("Second Chance! You keep the ornament – run! (%d left)"):format(s.profile.SecondChances), "Good")
		Core.Effect("Caught", { Pos = root and root.Position })
		g.Npc:SignalAttack("Roar", 0.6)
		g.State = "Return"
		g.Target = nil
		return
	end
	-- a tojás visszamegy a fészekre (ha ledobott tojásért ment, a saját fészkére)
	Eggs.ReturnToNest(player, g.Nest)
	s.guardImmuneUntil = os.clock() + AI.CaughtInvulnerabilitySeconds
	s.stunUntil = os.clock() + AI.CaughtRagdollSeconds
	if hum and root then
		local away = (root.Position - g.Npc:Position())
		away = Vector3.new(away.X, 0, away.Z)
		away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, -1)
		hum.PlatformStand = true
		root.AssemblyLinearVelocity = away * 45 + Vector3.new(0, 35, 0)
		task.delay(AI.CaughtRagdollSeconds, function()
			if hum.Parent then
				hum.PlatformStand = false
			end
		end)
	end
	World.SendHome(player, AI.CaughtRagdollSeconds) -- vissza a pajtába
	Core.Toast(player, g.Def.Name .. " caught you – back to your barn!", "Bad")
	Core.Effect("Caught", { Pos = root and root.Position })
	g.Npc:SignalAttack("Pounce", 0.12) -- kliens: elkapó ugrás
	g.State = "Return"
	g.Target = nil
	caughtOffer(player, g, sizeId)
end

-- Great Tree Heist: minden őr a tolvajra vadászik (Heist.luau hívja) ----------------------------------------
-- speedFn(): aktuális üldözési sebesség; onCatch(player): elkapás
function Guardians.Hunt(player: Player, speedFn, onCatch)
	Guardians.HuntTarget, Guardians.HuntSpeed, Guardians.OnHuntCatch = player, speedFn, onCatch
	for _, g in ipairs(Guardians.List) do
		g.State = "Hunt"
		g.Target = player
		g.PursueAt = os.clock() + 0.6
		g.Npc:SignalAttack("Roar", 0.6)
		g.Npc:SetAnimState("Chase")
	end
end

function Guardians.StopHunt()
	Guardians.HuntTarget, Guardians.HuntSpeed, Guardians.OnHuntCatch = nil, nil, nil
	for _, g in ipairs(Guardians.List) do
		if g.State == "Hunt" then
			g.State = "Return"
			g.Target = nil
		end
	end
end

local function tick(dt)
	local t = os.clock()
	for _, g in ipairs(Guardians.List) do
		local def = g.Def
		local here = g.Npc:Position()
		if g.State == "Hunt" then
			local player = Guardians.HuntTarget
			local root = player and Core.Root(player)
			if not root then
				g.State = "Return"
			elseif t >= (g.PursueAt or 0) then
				local tp = root.Position
				local sp = math.max(g.Speed, Guardians.HuntSpeed and Guardians.HuntSpeed() or g.Speed)
				g.Npc:MoveTo(tp, sp, 0)
				local flat = Vector3.new(tp.X - here.X, 0, tp.Z - here.Z).Magnitude
				if flat <= def.CatchRadius + 2.5 and math.abs(tp.Y - (here.Y + 3)) <= AI.CatchVerticalTolerance + 4 then
					g.Npc:SignalAttack("Pounce", 0.12)
					local cb = Guardians.OnHuntCatch
					if cb then
						task.spawn(cb, player, g.Npc:Position())
					end
				end
			end
		elseif g.State == "Chase" then
			local player = g.Target
			local s = player and Core.S[player]
			local E = s and s.carrying
			local root = player and Core.Root(player)
			-- a betonplaccig (AbandonAtZ) üldöz; biztonsági időkorlát: AI.MaxChaseSeconds
			local safe = root ~= nil and root.Position.Z < AI.AbandonAtZ
			if not s or not root or E ~= g.Egg or safe or t - g.ChaseStart > (AI.MaxChaseSeconds or 300) then
				if safe and g.Role ~= "Flanker" and player then
					Core.Toast(player, "You reached the plaza – " .. def.Name .. " gives up. Run home!", "Good")
				end
				g.State = "Return"
				g.Target = nil
			elseif t >= g.PursueAt then
				local tp = root.Position
				-- induláskor a riadó-animáció miatti késést behozza: annyival közelebb kerül, amennyit azonnali
				-- indulással (a játékos reakcióideje után) megtett volna, de legalább CatchUpMinGap stud marad
				local NG = Config.NestGuard
				if NG.CatchUpTeleport and not g.CaughtUp then
					g.CaughtUp = true
					local lag = g.PursueAt - g.ChaseStart - (NG.ReactionSeconds or 0)
					local d = Vector3.new(tp.X - here.X, 0, tp.Z - here.Z)
					local gap = d.Magnitude - math.max(NG.CatchUpMinGap or 10, def.CatchRadius + 4)
					local step = math.min(g.Speed * math.max(0, lag), gap)
					if step > 1 then
						-- a modell pivotját toljuk (az a talajon van), nem a gyökér-alkatrészt
						local dir = d.Unit
						local np = g.Npc.Model:GetPivot().Position + dir * step
						g.Npc:Teleport(CFrame.lookAt(np, np + dir))
						here = here + dir * step
					end
				end
				-- időnként 1 mp-es sprint (AI.BurstEvery / BurstSeconds; szorzó: NestGuardBurstMult), előtte rövid jelzés
				local every = AI.BurstEvery or { 4, 8 }
				if not g.NextBurst or g.NextBurst < g.ChaseStart then
					g.NextBurst = t + every[1] + math.random() * (every[2] - every[1])
				end
				if t >= g.NextBurst then
					g.BurstUntil = t + (AI.BurstSeconds or 1)
					g.NextBurst = t + every[1] + math.random() * (every[2] - every[1])
					g.Npc:SignalAttack("Alert", 0.3)
				end
				local sp = (g.BurstUntil and t < g.BurstUntil) and g.Speed * (g.BurstMult or AI.BurstMult or 1.6) or g.Speed
				g.Npc:MoveTo(tp, sp, 0)
				local flat = Vector3.new(tp.X - here.X, 0, tp.Z - here.Z).Magnitude
				if flat <= def.CatchRadius + 2.5 and math.abs(tp.Y - (here.Y + 3)) <= AI.CatchVerticalTolerance + 4 then
					catch(g, player)
				end
			else
				g.Npc:Face(root.Position)
			end
		elseif g.State == "Return" then
			g.Npc:MoveTo(g.Home, def.ReturnSpeed, 0)
			if (Vector3.new(here.X, 0, here.Z) - Vector3.new(g.Home.X, 0, g.Home.Z)).Magnitude < 3 then
				g.State = "Idle"
				g.Npc:Face(g.Nest.Position)
			end
		end
		g.Npc:SetAnimState(g.State == "Hunt" and "Chase" or g.State) -- csak változáskor ír attribútumot
		local txt = (g.State == "Chase" or g.State == "Hunt") and "!! CHASING !!" or ""
		if g.Status.Text ~= txt then
			g.Status.Text = txt
		end
	end
end

-- A wild egg was taken from a nest -> its guardian chases the carrier.
local function onPicked(player: Player, E, nest)
	if not nest then
		-- dropped egg picked up again: the guardian that was chasing it keeps going
		for _, g in ipairs(Guardians.List) do
			if g.Egg == E and g.State ~= "Idle" and g.State ~= "Hunt" then
				g.State = "Chase"
				g.Target = player
				g.ChaseStart = os.clock()
				g.PursueAt = os.clock() + 0.5
			end
		end
		return
	end
	-- a biom fészek-őr tempója és késése (Config.NestGuardParams); a nagyobb dísz a játékost lassítja.
	-- NestGuard.VariableFromBiome-tól nagyobb a sprint, és CatchChance eséllyel feldühödik (egy sorsolás a fészek összes őrének)
	local gs, gd = Config.NestGuardParams(nest.Biome, nest.Position)
	local enraged = false
	if Config.NestGuardVariable(nest.Biome) then
		gs, enraged = Config.NestGuardRolledSpeed(nest.Biome, nest.Position, math.random())
	end
	local burst = Config.NestGuardBurstMult(nest.Biome)
	for _, g in ipairs(Guardians.List) do
		if g.Nest == nest and g.State ~= "Hunt" then
			g.Speed = math.max(1, gs + (g.SpeedAdjust or 0))
			g.NestDelay = gd
			g.BurstMult = burst
			g.Enraged = enraged
			g.CaughtUp = false
			g.State = "Chase"
			g.Target = player
			g.Egg = E
			g.ChaseStart = os.clock()
			g.PursueAt = os.clock() + (g.NestDelay or g.Def.PursuitDelaySeconds or 0) + (g.Delay or 0)
			g.Npc:SignalAttack("Alert", math.min(math.max(g.Def.PursuitDelaySeconds or 1, 0.4), 1.2)) -- kliens: felágaskodás / üvöltés
			g.Npc:SetAnimState("Chase")
			if g.Role ~= "Flanker" then
				if enraged then
					Core.Toast(player, g.Def.Name .. " is ENRAGED! It's faster than ever – RUN!", "Bad")
				else
					Core.Toast(player, g.Def.Name .. " spotted your ornament! RUN!", "Bad")
				end
				Core.NotifyRemote:FireClient(player, "Chase", { Name = g.Def.Name })
			end
		end
	end
end

function Guardians.Start()
	for _, nest in ipairs(World.Nests) do
		for _, g in ipairs(build(nest)) do
			table.insert(Guardians.List, g)
		end
	end
	Core.On("EggPicked", onPicked)
	task.spawn(function()
		while true do
			local dt = task.wait(AI.TickSeconds)
			-- Sleepy Guards (admin event): az őrök egy helyben alszanak
			local ok, err = true, nil
			if not Core.Flags.SleepyGuards then
				ok, err = pcall(tick, dt)
			end
			if not ok then
				warn("[STXv2] guardian tick", err)
			end
		end
	end)
end

return Guardians
