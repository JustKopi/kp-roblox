--!nonstrict
-- Steal The XMas v2 – random server events + the hourly Double Cash window.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Eggs = require(script.Parent.Eggs)
local Config, Data, Format = Core.Config, Core.Data, Core.Format
local SCH = Config.EventScheduler

local Events = { Active = nil }
local pub = Core.Public
local history = {}

local function setBanner(def, ends)
	pub:SetAttribute("EventId", def and def.Id or nil)
	pub:SetAttribute("EventName", def and def.TitleText or nil)
	pub:SetAttribute("EventBody", def and def.BodyText or nil)
	pub:SetAttribute("EventEnds", ends)
end

-- esemény-jutalom: a játékos pet-bevételének `seconds` másodperce, legalább `min`
local function incomeCash(player: Player, seconds: number?, min: number): number
	local s = Core.S[player]
	if not s or not seconds then
		return min
	end
	return math.max(min, math.floor(Eggs.IncomePerSecond(s) * seconds))
end
Events.IncomeCash = incomeCash

local function count()
	local n = 0
	for _ in pairs(Core.S) do
		n += 1
	end
	return n
end

-- Rivalry -------------------------------------------------------------------------------------------
local function rivalryPairs()
	local occupied = {}
	for player, s in pairs(Core.S) do
		if s.plotId then
			table.insert(occupied, { player = player, plot = s.plotId })
		end
	end
	table.sort(occupied, function(a, b)
		return a.plot < b.plot
	end)
	local pairsOut = {}
	for i = 1, #occupied - 1, 2 do
		table.insert(pairsOut, { occupied[i].player, occupied[i + 1].player })
	end
	return pairsOut
end

local runners = {}

runners.Rivalry = function(def)
	local prs = rivalryPairs()
	if #prs == 0 then
		return false
	end
	local ends = Core.Unix() + def.DurationSeconds
	setBanner(def, ends)
	for _, pr in ipairs(prs) do
		local a, b = pr[1], pr[2]
		Core.S[a].rival = { Opp = b, Score = 0, OppName = b.DisplayName, Seen = {} }
		Core.S[b].rival = { Opp = a, Score = 0, OppName = a.DisplayName, Seen = {} }
		Core.Popup(a, { Kind = "Rivalry", Rival = b.DisplayName, Seconds = def.DurationSeconds })
		Core.Popup(b, { Kind = "Rivalry", Rival = a.DisplayName, Seconds = def.DurationSeconds })
	end
	Events.OnDelivered = function(player, E, source)
		local s = Core.S[player]
		local r = s and s.rival
		if r and not r.Seen[E.GUID] then
			r.Seen[E.GUID] = true
			r.Score += (source == "Raid") and def.ScorePvPDelivery or def.ScoreWildDelivery
			s.dirty = true
			local os_ = Core.S[r.Opp]
			if os_ then
				os_.dirty = true
			end
		end
	end
	task.wait(def.DurationSeconds)
	Events.OnDelivered = nil
	for _, pr in ipairs(prs) do
		local a, b = pr[1], pr[2]
		local sa, sb = Core.S[a], Core.S[b]
		local scoreA = sa and sa.rival and sa.rival.Score or 0
		local scoreB = sb and sb.rival and sb.rival.Score or 0
		local function win(w, l)
			if Core.S[w] then
				local cash = incomeCash(w, def.WinnerIncomeSeconds, def.WinnerCash)
				Core.AddCash(w, cash)
				Eggs.GrantEgg(w, def.WinnerEgg, { PetId = def.WinnerPet })
				Core.Popup(w, { Kind = "RivalryEnd", Result = "Win", Cash = cash })
			end
			if Core.S[l] then
				local ls = Core.S[l].rival
				local cash = (ls and ls.Score >= def.ParticipationMinScore) and incomeCash(l, def.ParticipationIncomeSeconds, def.ParticipationCash) or 0
				if cash > 0 then
					Core.AddCash(l, cash)
				end
				Core.Popup(l, { Kind = "RivalryEnd", Result = "Lose", Cash = cash })
			end
		end
		if scoreA > scoreB then
			win(a, b)
		elseif scoreB > scoreA then
			win(b, a)
		else
			for _, pl in ipairs({ a, b }) do
				if Core.S[pl] then
					local cash = (scoreA > 0) and incomeCash(pl, def.TieIncomeSeconds, def.TieCash) or 0
					if cash > 0 then
						Core.AddCash(pl, cash)
					end
					Core.Popup(pl, { Kind = "RivalryEnd", Result = "Tie", Cash = cash })
				end
			end
		end
		if sa then
			sa.rival = nil
			sa.dirty = true
		end
		if sb then
			sb.rival = nil
			sb.dirty = true
		end
	end
	return true
end

runners.Snowstorm = function(def)
	setBanner(def, Core.Unix() + def.DurationSeconds)
	Core.Flags.Snowstorm = true
	local done = {}
	Events.OnDelivered = function(player, E)
		if E.InStorm and not done[player] then
			done[player] = true
			local cash = incomeCash(player, def.CompletionIncomeSeconds, def.CompletionCash)
			Core.AddCash(player, cash)
			Core.Toast(player, "Snowstorm bonus! +$" .. Format.Money(cash), "Good")
		end
	end
	task.wait(def.DurationSeconds)
	Core.Flags.Snowstorm = false
	Events.OnDelivered = nil
	return true
end

runners.GoldRain = function(def)
	setBanner(def, Core.Unix() + def.DurationSeconds)
	local live = {}
	for _, at in ipairs(def.WaveTimesSeconds) do
		local start = os.clock()
		for i = #live, 1, -1 do
			if not Eggs.Live[live[i]] then
				table.remove(live, i)
			end
		end
		for _ = 1, def.DropsPerWave do
			if #live < def.MaxLiveDrops then
				local x = def.XChoices[Core.Rng:NextInteger(1, #def.XChoices)] + Core.Rng:NextNumber(-10, 10)
				local z = Core.Rng:NextNumber(def.ZMin, def.ZMax)
				local info = def.EggPool and Eggs.Roll(def.EggPool[Core.Rng:NextInteger(1, #def.EggPool)])
					or Eggs.Roll(def.Egg, { PetId = def.Pet, MutationId = def.Mutation, SizeId = def.Size })
				Core.Effect("GoldDrop", { Pos = Vector3.new(x, 0, z), Time = def.FallSeconds })
				task.delay(def.FallSeconds, function()
					Eggs.SpawnLoose(info, Vector3.new(x, 0, z), "Gold", def.DropTTLSeconds)
				end)
				table.insert(live, info.GUID)
			end
		end
		local gap = def.DropEverySeconds - (os.clock() - start)
		if gap > 0 then
			task.wait(gap)
		end
	end
	task.wait(math.max(0, def.DurationSeconds - def.DropEverySeconds * #def.WaveTimesSeconds))
	return true
end

runners.Stampede = function(def)
	local startedAt = Core.Unix()
	setBanner(def, startedAt + def.DurationSeconds)
	local herd = {}
	local rewarded = {}
	local armed = {}
	local running = true
	task.spawn(function()
		for _, at in ipairs(def.WaveTimesSeconds) do
			if not running then
				break
			end
			local lanes = table.clone(def.LaneX)
			for _ = 1, def.ReindeerPerWave do
				local lane = table.remove(lanes, Core.Rng:NextInteger(1, #lanes))
				local t0 = Core.Unix() + def.TelegraphSeconds
				table.insert(herd, { X = lane, T0 = t0 })
				Core.Effect("Stampede", { X = lane, StartZ = def.StartZ, EndZ = def.EndZ, Speed = def.Speed, T0 = t0, Tele = def.TelegraphSeconds, Size = def.LaneTelegraphSize })
			end
			task.wait(def.WaveEverySeconds)
		end
	end)
	local endAt = os.clock() + def.DurationSeconds
	while os.clock() < endAt do
		task.wait(0.1)
		local now = Core.Unix()
		for i = #herd, 1, -1 do
			local d = herd[i]
			local z = def.StartZ - (now - d.T0) * def.Speed
			if z < def.EndZ then
				table.remove(herd, i)
			elseif now >= d.T0 then
				for player, s in pairs(Core.S) do
					local r = Core.Root(player)
					if r and math.abs(r.Position.X - d.X) <= def.HitRadius and math.abs(r.Position.Z - z) <= def.HitRadius + 2 and (s.stampedeHit or 0) < os.clock() then
						s.stampedeHit = os.clock() + 1.5
						s.stunUntil = os.clock() + def.HitStunSeconds
						r.AssemblyLinearVelocity = Vector3.new((r.Position.X >= d.X) and 40 or -40, 30, -20)
						Core.Toast(player, "Jingle-bump! Watch the glowing lanes!", "Warn")
					end
				end
			end
		end
		for player, s in pairs(Core.S) do
			local r = Core.Root(player)
			if r and not rewarded[player] then
				if r.Position.Z >= def.SurvivalCrossingFromZ and math.abs(r.Position.X) < 60 then
					armed[player] = true
				elseif armed[player] and r.Position.Z <= def.SurvivalCrossingToZ then
					rewarded[player] = true
					local cash = incomeCash(player, def.RewardIncomeSeconds, def.RewardCash)
					Core.AddCash(player, cash)
					Core.Toast(player, "Dash complete! +$" .. Format.Money(cash), "Good")
				end
			end
		end
	end
	running = false
	return true
end

runners.TrainParty = function(def)
	setBanner(def, Core.Unix() + def.DurationSeconds)
	Core.Flags.TrainParty = true
	local trained = {}
	local rewarded = {}
	Events.OnTrained = function(player, dt)
		trained[player] = (trained[player] or 0) + dt
		if not rewarded[player] and trained[player] >= def.ParticipationTrainingSeconds then
			rewarded[player] = true
			local cash = math.max(50, math.floor(Eggs.IncomePerSecond(Core.S[player]) * def.RewardIncomeSeconds))
			Core.AddCash(player, cash)
			Core.Toast(player, "Party trainer! +$" .. Core.Format.Money(cash), "Good")
		end
	end
	task.wait(def.DurationSeconds)
	Core.Flags.TrainParty = false
	Events.OnTrained = nil
	return true
end

-- ==== Admin abuse események (csak az admin panelről) ====
-- időtartamra bekapcsol valamit, a végén mindig visszaállít (pcall-on kívül is: finally-szerűen)
local function timed(def, on, off)
	setBanner(def, Core.Unix() + def.DurationSeconds)
	local ok, err = pcall(on)
	if ok then
		task.wait(def.DurationSeconds)
	else
		warn("[STXv2] admin event", def.Id, err)
	end
	off()
	return ok
end

runners.MoonGravity = function(def)
	local g = workspace.Gravity
	return timed(def, function()
		workspace.Gravity = def.Gravity
	end, function()
		workspace.Gravity = g
	end)
end

runners.GiantMode = function(def)
	local scaled = {}
	local function grow(player)
		local ch = player.Character
		if ch and ch.Parent and not scaled[ch] then
			scaled[ch] = true
			ch:ScaleTo(def.Scale)
		end
	end
	local conn
	return timed(def, function()
		for _, pl in ipairs(Players:GetPlayers()) do
			grow(pl)
		end
		conn = Players.PlayerAdded:Connect(function(pl)
			pl.CharacterAdded:Wait()
			task.wait(1)
			if Events.Active == def then
				grow(pl)
			end
		end)
	end, function()
		if conn then
			conn:Disconnect()
		end
		for ch in pairs(scaled) do
			if ch.Parent then
				ch:ScaleTo(1)
			end
		end
	end)
end

runners.TurboFrenzy = function(def)
	return timed(def, function()
		local t = os.clock()
		for player, s in pairs(Core.S) do
			s.runBoostUntil = t + def.DurationSeconds
			s.runBoostMult = def.RunMultiplier
			player:SetAttribute("RunBoostUntil", workspace:GetServerTimeNow() + def.DurationSeconds)
		end
	end, function() end)
end

runners.SleepyGuards = function(def)
	return timed(def, function()
		Core.Flags.SleepyGuards = true
	end, function()
		Core.Flags.SleepyGuards = false
	end)
end

runners.HatchFrenzy = function(def)
	return timed(def, function()
		Core.Flags.HatchMult = def.HatchMultiplier
	end, function()
		Core.Flags.HatchMult = nil
	end)
end

runners.CashTsunami = function(def)
	local running = true
	return timed(def, function()
		Core.Flags.IncomeMult = def.IncomeMultiplier
		task.spawn(function()
			while running do
				for player in pairs(Core.S) do
					local cash = incomeCash(player, def.WaveIncomeSeconds, 100)
					Core.AddCash(player, cash)
					Core.Effect("Collect", { UserId = player.UserId, Amount = cash })
					Core.Toast(player, "Cash wave! +$" .. Format.Money(cash), "Good")
				end
				task.wait(def.WaveEverySeconds)
			end
		end)
	end, function()
		running = false
		Core.Flags.IncomeMult = nil
	end)
end

runners.OrnamentMeteor = runners.GoldRain

local function pick()
	local rows = {}
	local n = count()
	for _, e in ipairs(Config.Events) do
		if e.Weight > 0 and n >= e.MinPlayers and not table.find(history, e.Id) then
			table.insert(rows, { Id = e.Id, Weight = e.Weight })
		end
	end
	if #rows == 0 then
		return nil
	end
	local row = Config.WeightedPick(rows, Core.Rng:NextNumber())
	return row and Data.Event[row.Id]
end

local function bossBlocks()
	local st = pub:GetAttribute("BossState")
	if st == "Fight" or st == "Soon" then
		return true
	end
	local nextAt = pub:GetAttribute("BossNext") or math.huge
	return nextAt - Core.Unix() < SCH.BossExclusionBeforeSeconds + 130
end

function Events.Run(def)
	if Events.Active then
		return false
	end
	Events.Active = def
	Core.ToastAll("EVENT: " .. def.TitleText .. " – " .. def.BodyText, "Event")
	local ok, res = pcall(runners[def.Id], def)
	if not ok then
		warn("[STXv2] event", def.Id, res)
	end
	if ok and res ~= false then
		Core.ToastAll(def.EndText, "Event")
		table.insert(history, def.Id)
		while #history > SCH.NoRepeatCount do
			table.remove(history, 1)
		end
	end
	setBanner(nil, nil)
	Events.Active = nil
	return ok and res ~= false
end

function Events.Start()
	Core.On("Delivered", function(player, E, source)
		if Events.OnDelivered then
			Events.OnDelivered(player, E, source)
		end
	end)
	Core.On("Trained", function(player, dt)
		if Events.OnTrained then
			Events.OnTrained(player, dt)
		end
	end)
	-- hourly Double Cash (unix based)
	task.spawn(function()
		local dc = Data.Event.DoubleCash
		while true do
			local now = Core.Unix()
			local active = Core.ForceDoubleCash == true or Config.IsDoubleCashUnix(now)
			if active ~= Core.Flags.DoubleCash then
				Core.Flags.DoubleCash = active
				Core.ToastAll(active and (dc.TitleText .. "! " .. dc.BodyText) or dc.EndText, "Event")
			end
			pub:SetAttribute("DoubleCashEnds", active and (now - now % 3600 + dc.DurationSeconds) or nil)
			task.wait(1)
		end
	end)
	task.spawn(function()
		task.wait(RunService:IsStudio() and 45 or SCH.FirstRollSeconds)
		while true do
			if bossBlocks() then
				task.wait(SCH.DeferSeconds)
			else
				local def = pick()
				local ran = def and Events.Run(def)
				if not ran then
					task.wait(SCH.DeferSeconds)
				else
					task.wait(SCH.IntervalSeconds)
				end
			end
		end
	end)
	Events.Runners = runners
	-- dev helper (Studio only): Action "DevEvent" {Id=...}
	Core.Handle("DevEvent", function(player, payload)
		if RunService:IsStudio() and Data.Event[payload.Id or ""] and runners[payload.Id] then
			task.spawn(Events.Run, Data.Event[payload.Id])
		end
	end)
end

return Events
