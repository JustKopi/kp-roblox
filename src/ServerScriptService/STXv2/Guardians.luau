--!nonstrict
-- Steal The XMas v2 – nest guardians: chase whoever carries their nest's egg; a catch drops the egg.
local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Eggs = require(script.Parent.Eggs)
local Npc = require(script.Parent.Npc)
local Config, Data, RB = Core.Config, Core.Data, Core.RB
local AI = Config.GuardianAI

local Guardians = { List = {} }

local function build(nest)
	local def = Data.Guardian[nest.Biome.Guardian]
	local model = RB.Get(def.Id, def.Recipe, 10)
	model.Name = def.Id
	local home = nest.Position + RB.V3(Config.Map.NestGuardianOffset)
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
	}
end

local function catch(g, player: Player)
	local s = Core.S[player]
	if not s or (s.guardImmuneUntil or 0) > os.clock() then
		return
	end
	local root = Core.Root(player)
	local hum = Core.Humanoid(player)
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
				local sp = math.max(def.Speed, Guardians.HuntSpeed and Guardians.HuntSpeed() or def.Speed)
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
			if not s or not root or E ~= g.Egg or root.Position.Z < AI.AbandonAtZ or t - g.ChaseStart > def.MaxChaseSeconds then
				g.State = "Return"
				g.Target = nil
			elseif t >= g.PursueAt then
				local tp = root.Position
				g.Npc:MoveTo(tp, def.Speed, 0)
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
	for _, g in ipairs(Guardians.List) do
		if g.Nest == nest and g.State ~= "Hunt" then
			g.State = "Chase"
			g.Target = player
			g.Egg = E
			g.ChaseStart = os.clock()
			g.PursueAt = os.clock() + g.Def.PursuitDelaySeconds
			g.Npc:SignalAttack("Alert", math.min(g.Def.PursuitDelaySeconds or 1, 1.2)) -- kliens: felágaskodás / üvöltés
			g.Npc:SetAnimState("Chase")
			Core.Toast(player, g.Def.Name .. " spotted your ornament! RUN!", "Bad")
			Core.NotifyRemote:FireClient(player, "Chase", { Name = g.Def.Name })
		end
	end
end

function Guardians.Start()
	for _, nest in ipairs(World.Nests) do
		table.insert(Guardians.List, build(nest))
	end
	Core.On("EggPicked", onPicked)
	task.spawn(function()
		while true do
			local dt = task.wait(AI.TickSeconds)
			local ok, err = pcall(tick, dt)
			if not ok then
				warn("[STXv2] guardian tick", err)
			end
		end
	end)
end

return Guardians
