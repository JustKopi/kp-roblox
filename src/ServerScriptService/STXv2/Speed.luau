--!nonstrict
-- Steal The XMas v2 – Speed stat: treadmill + running training, walk speed, biome gates.
local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local RunLoop = require(script.Parent.RunLoop)
local Config, Data = Core.Config, Core.Data
local SP = Config.Speed
local Trails = require(game:GetService("ReplicatedStorage"):WaitForChild("STXv2"):WaitForChild("TrailConfig"))
-- Economy V3: egyetlen munka-képlet (pad > Loop > futás), plafon biome-onként, csökkenő hozam (design/ECONOMY_V3.md 2.2)

local Speed = {}

-- Monetization state lives on the session: s.passMult, boost from profile.BoostSeconds.
-- V4: a most használható edzési licenc (index, munka/s)
function Speed.License(s): (number, number)
	local p = s.profile
	return Config.ActiveLicense(p.Licenses, p.Speed, p.Rebirths)
end

-- Munka/s egy tevékenységhez, plafonnal (a pass/boost/party is ezen belül)
function Speed.Work(s, activity: string?, crowd: number?): number
	local p = s.profile
	local _, rate = Speed.License(s)
	local active = Config.ActivityWork(rate, activity, crowd)
	return Config.TrainingWork(active, p.Speed, s.passMult or 1, (p.BoostSeconds or 0) > 0, Core.Flags.TrainParty, p.Rebirths, rate)
end

-- Tényleges Speed/s padon (HUD/shop kijelzéshez)
function Speed.Rate(s): number
	local p = s.profile
	return Config.EffectiveSpeedGain(p.Speed, Speed.Work(s, s.activity or "Pad", 1), p.Rebirths)
end

function Speed.ZoneAt(pos: Vector3)
	for _, z in ipairs(World.TrainingZones) do
		if Core.InBox(pos, z.Center, z.Size) then
			-- plot treadmills belong to their plot owner only
			local plotIdx = z.Id:match("^PlotTraining(%d+)$")
			return z, plotIdx and tonumber(plotIdx) or nil
		end
	end
	return nil
end

function Speed.InNoPvPZone(pos: Vector3): boolean
	if Speed.ZoneAt(pos) or RunLoop.InAnnex(pos) then
		return true
	end
	local bz = Config.Map.BossZone
	return Core.InBox(pos, bz.Position, bz.Size)
end

function Speed.ApplyWalk(player: Player, s)
	local hum = Core.Humanoid(player)
	if not hum then
		return
	end
	local t = os.clock()
	if (s.stunUntil or 0) > t then
		hum.WalkSpeed = 0
		return
	end
	local E = s.carrying
	local ws
	if s.inArena then
		ws = SP.ArenaWalkSpeed
	else
		ws = Config.WalkSpeed(s.profile.Speed, E ~= nil, E and E.SizeId or nil, false)
		if E and (E.Source == "Raid") then
			ws *= Config.PvP.CarrierSpeedFactor
		end
	end
	if (s.slowUntil or 0) > t then
		ws *= 0.5
	end
	-- Gift Delivery csomag a háton: hordási tempó
	if s.job and not E and not s.inArena then
		ws *= Config.Economy.DeliveryJob.CarryMultiplier
	end
	-- pálya boost-pad (TrackBuilder)
	if (s.boostUntil or 0) > t and not E then
		ws *= s.boostMult or 1
	end
	-- Great Tree Heist: cipelés közben lassabb, az Escape Arénában fix tempó (ügyesség, nem stat)
	if s.heistWalk then
		ws = s.heistWalk
	elseif s.heist == "Carry" then
		ws *= 0.9
	end
	-- trail futási bónusza (TrailConfig.SpeedBonus); az aréna / heist fix tempóját nem módosítja
	local trail = player:GetAttribute("Trail")
	local tdef = trail and Trails.ById[trail]
	if tdef and tdef.SpeedBonus and not s.inArena and not s.heistWalk then
		ws *= 1 + tdef.SpeedBonus
	end
	-- Speed Boost termék / reklám-jutalom
	if (s.runBoostUntil or 0) > t and not s.inArena and not s.heistWalk then
		ws *= s.runBoostMult or 1
	end
	if s.adminWalk then
		ws = s.adminWalk -- admin panel felülírás
	end
	hum.WalkSpeed = ws
	hum.UseJumpPower = false
	hum.JumpHeight = SP.JumpHeight + 2.2
end

local function tick(dt: number)
	local loopRunners = 0
	for player, s in pairs(Core.S) do
		local root = Core.Root(player)
		local hum = Core.Humanoid(player)
		if root and hum then
			local p = s.profile
			local pos = root.Position
			-- biztonsági háló: ha valahogy a talaj alá kerül, vissza a bázisához
			if pos.Y < -12 and s.plotId then
				root.AssemblyLinearVelocity = Vector3.zero
				s.allowTeleportUntil = os.clock() + 1
				root.CFrame = World.SpawnCF(World.Plots[s.plotId]) + Vector3.new(0, 3, 0)
				pos = root.Position
			end
			-- gates
			local b = Data.BiomeAtZ(pos.Z)
			-- a biom teljes szélességében (oldalsó boss-platformok is, |X| < 480); a Krampus-aréna (X > 540) kívül esik
			if b and not Config.OpenWorld and not Config.BiomeOpen(b, p.Speed, p.Rebirths) and math.abs(pos.X) < 480 and not s.adminNoGates then
				-- a futósávra dobjuk vissza (az oldalsó platformról is), a kapu elé
				local bx = math.abs(pos.X) > 230 and math.sign(pos.X) * 40 or pos.X
				local back = Vector3.new(bx, math.max(pos.Y, 0) + 1, b.ZMin + SP.GateEjectZOffset)
				s.allowTeleportUntil = os.clock() + 1
				root.CFrame = CFrame.new(back) * CFrame.Angles(0, math.pi, 0)
				root.AssemblyLinearVelocity = Vector3.zero
				if os.clock() - (s.lastGateToast or 0) > 3 then
					s.lastGateToast = os.clock()
					if (p.Rebirths or 0) < (b.RequiredRebirth or 0) then
						Core.Toast(player, ("%s needs Rebirth %d and %s Speed!"):format(b.Name, b.RequiredRebirth, Core.Format.Money(b.RequiredSpeed)), "Warn")
					else
						Core.Toast(player, ("%s needs %s Speed – train on a treadmill!"):format(b.Name, Core.Format.Money(b.RequiredSpeed)), "Warn")
					end
				end
			elseif b and not Config.OpenWorld and math.abs(pos.X) < 240 and not s.adminNoGates then
				-- biom-zóna (fészek-sor) kapuja: csak a biom fő területén (az oldalsó boss-platformok szabadok)
				local zone = Config.ZoneAtZ(pos.Z)
				if zone and not Config.ZoneOpen(zone, p.Speed, p.Rebirths) then
					local back = Vector3.new(pos.X, math.max(pos.Y, 0) + 1, zone.ZMin + SP.GateEjectZOffset)
					s.allowTeleportUntil = os.clock() + 1
					root.CFrame = CFrame.new(back) * CFrame.Angles(0, math.pi, 0)
					root.AssemblyLinearVelocity = Vector3.zero
					if os.clock() - (s.lastGateToast or 0) > 3 then
						s.lastGateToast = os.clock()
						Core.Toast(player, ("Zone %d needs %s Speed – train on a treadmill!"):format(zone.Index, Core.Format.Money(zone.RequiredSpeed)), "Warn")
					end
				end
			end
			-- training: egy tickben pontosan egy aktivitás (pad > Loop > egyéb futás)
			local zone, plotIdx = Speed.ZoneAt(pos)
			local training = false
			local busy = s.carrying ~= nil or s.job ~= nil -- tojás / ajándékcsomag a kézben
			if zone and not busy and (not plotIdx or plotIdx == s.plotId) then
				if zone.Paid and (s.passMult or 1) < (zone.Mult or 1.5) then
					if os.clock() - (s.lastPaidToast or 0) > 6 then
						s.lastPaidToast = os.clock()
						Core.Popup(player, { Kind = "Product", Id = zone.Product or "HollyMotorPass" })
					end
				else
					training = true
				end
			end
			-- valódi elmozdulás a talajon (hordás közben is számít futásnak)
			local last = s.lastPos
			-- jogosulatlan "ugrás" hordozott tárggyal: egy tick alatt túl nagy elmozdulás engedélyezett teleport nélkül
			if last and dt > 0 and (s.carrying or s.heist) and os.clock() > (s.allowTeleportUntil or 0) then
				local jump = Vector3.new(pos.X - last.X, 0, pos.Z - last.Z).Magnitude
				if jump > math.max(hum.WalkSpeed, 16) * dt * 3 + 40 then
					warn("[STXv2] suspicious move while carrying", player.UserId, math.floor(jump))
					if s.carrying then
						require(script.Parent.Eggs).Drop(player, "Teleport")
					end
				end
			end
			local moving = false
			if last and dt > 0 and not training then
				local flat = Vector3.new(pos.X - last.X, 0, pos.Z - last.Z).Magnitude / dt
				local maxLegal = math.max(hum.WalkSpeed, 16) * 1.6 + 10
				moving = flat >= SP.MinRunDisplacementPerSecond and flat <= maxLegal and hum.FloorMaterial ~= Enum.Material.Air
			end
			local activity = nil
			if training then
				activity = "Pad"
			elseif RunLoop.Track(player, s, pos, moving and not busy) then
				activity = "Loop"
				loopRunners += 1
			end
			-- sima futás és álldogálás nem edz: Speed csak futópadon (és a futókörön) nő
			if s.inArena or s.heist then
				activity = nil
			end
			s.activity = activity
			local crowd = RunLoop.CrowdMult()
			local work = activity and Speed.Work(s, activity, crowd) or 0
			p.Speed = Config.AddSpeedWork(p.Speed, work * dt, p.Rebirths)
			s.gain = Config.EffectiveSpeedGain(p.Speed, work, p.Rebirths)
			p.RunOnlineSeconds = (p.RunOnlineSeconds or 0) + dt
			if activity then
				-- boost csak akkor fogy, ha a plafon alatt ténylegesen többletet ad
				if (p.BoostSeconds or 0) > 0 then
					local withBoost = work
					local P0 = math.max(1, s.passMult or 1)
					local _, rate = Speed.License(s)
					local without = Config.TrainingWork(Config.ActivityWork(rate, activity, crowd), p.Speed, P0, false, Core.Flags.TrainParty, p.Rebirths, rate)
					local raw = Config.ActivityWork(rate, activity, crowd) * (math.max(P0, 2) - P0)
					local frac = raw > 0 and math.clamp((withBoost - without) / raw, 0, 1) or 0
					p.BoostSeconds = math.max(0, p.BoostSeconds - dt * frac)
				end
				s.trainSeconds = (s.trainSeconds or 0) + dt
				if s.trainSeconds >= SP.TrainingXPEverySeconds then
					s.trainSeconds -= SP.TrainingXPEverySeconds
					Core.AddXP(player, SP.TrainingXP)
				end
				Core.Fire("Trained", player, dt)
			end
			s.lastPos = pos
			local changed = false
			if player:GetAttribute("Training") ~= training then
				player:SetAttribute("Training", training)
				changed = true
			end
			local shown = math.floor(p.Speed)
			-- a kliens kapu-ütközéséhez a rebirth-szám is kell
			if player:GetAttribute("Rebirths") ~= (p.Rebirths or 0) then
				player:SetAttribute("Rebirths", p.Rebirths or 0)
			end
			if player:GetAttribute("Speed") ~= shown then
				player:SetAttribute("Speed", shown)
				local ls = player:FindFirstChild("leaderstats")
				if ls and ls:FindFirstChild("Speed") then
					ls.Speed.Value = shown
				end
				changed = true
			end
			Speed.ApplyWalk(player, s)
			-- optimalizálás: csak akkor küldünk új állapotot, ha a látható érték változott
			-- (korábban minden 0.25 mp-es tick teljes snapshotot kényszerített ki minden játékosnak)
			if changed or (training and (p.BoostSeconds or 0) > 0) or (activity ~= s.lastActivity) then
				s.lastActivity = activity
				s.dirty = true
			end
		end
	end
	RunLoop.SetRunners(loopRunners)
end

function Speed.Start()
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(0.25)
			local t = os.clock()
			local dt = math.min(SP.TrainingTickMaxElapsedSeconds, t - last)
			last = t
			local ok, err = pcall(tick, dt)
			if not ok then
				warn("[STXv2] speed tick", err)
			end
		end
	end)
end

return Speed
