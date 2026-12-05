--!nonstrict
-- Steal The XMas v2 – Bonk (knock the egg out of a carrier's hands) and Lodge Lock.
local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Eggs = require(script.Parent.Eggs)
local Speed = require(script.Parent.Speed)
local Config, Format = Core.Config, Core.Format
local PV, BASE = Config.PvP, Config.Base

local PvP = {}

local function losClear(a: Vector3, b: Vector3, ignore)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(a, b - a, params)
	return hit == nil
end

local function bonk(player: Player, s)
	local t = os.clock()
	if (s.bonkReady or 0) > t then
		return
	end
	local root = Core.Root(player)
	if not root or not Core.Humanoid(player) then
		return
	end
	if s.carrying then
		return Core.Toast(player, "You can't bonk while carrying an ornament.", "Warn")
	end
	if (s.stunUntil or 0) > t or Eggs.IsProtected(player) then
		if Eggs.IsProtected(player) then
			Core.Toast(player, "Bonking unlocks after your first delivered ornament.", "Warn")
		end
		return
	end
	if Speed.InNoPvPZone(root.Position) then
		return
	end
	s.bonkReady = t + PV.BonkCooldownSeconds
	Core.Effect("Bonk", { UserId = player.UserId })
	task.wait(PV.WindupSeconds)
	root = Core.Root(player)
	if not root then
		return
	end
	local best, bestDist = nil, math.huge
	local look = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z).Unit
	for other, os_ in pairs(Core.S) do
		if other ~= player then
			local r2 = Core.Root(other)
			if r2 and Core.Humanoid(other) then
				local d = r2.Position - root.Position
				local flat = Vector3.new(d.X, 0, d.Z)
				local dist = flat.Magnitude
				if dist <= PV.BonkRange + 1.5 and math.abs(d.Y) < 6 then
					local ang = dist > 0.1 and math.deg(math.acos(math.clamp(look:Dot(flat.Unit), -1, 1))) or 0
					if ang <= PV.BonkArcDegrees / 2 + 10 and dist < bestDist then
						if (os_.bonkImmuneUntil or 0) <= t and not Eggs.IsProtected(other) and not Speed.InNoPvPZone(r2.Position) then
							if losClear(root.Position, r2.Position, { player.Character, other.Character }) then
								best, bestDist = other, dist
							end
						end
					end
				end
			end
		end
	end
	if not best then
		return
	end
	local vs = Core.S[best]
	local vroot = Core.Root(best)
	vs.bonkImmuneUntil = t + PV.VictimImmunitySeconds
	vs.stunUntil = os.clock() + PV.StunSeconds
	local hadEgg = vs.carrying ~= nil
	if hadEgg then
		Eggs.Drop(best, "Bonked")
		Core.Toast(best, "Bonk! You dropped the ornament – grab it back!", "Bad")
		Core.Toast(player, "Bonk! The ornament dropped – grab it!", "Good")
	else
		Core.Toast(best, player.DisplayName .. " bonked you!", "Warn")
	end
	if vroot then
		local dir = (vroot.Position - root.Position)
		dir = Vector3.new(dir.X, 0, dir.Z)
		dir = dir.Magnitude > 0.1 and dir.Unit or look
		vroot.AssemblyLinearVelocity = dir * 40 + Vector3.new(0, 22, 0)
		Core.Effect("BonkHit", { Pos = vroot.Position })
	end
end

local function lock(player: Player, s)
	local t = os.clock()
	local plot = World.Plots[s.plotId]
	local pos = Core.Pos(player)
	if not plot or not pos then
		return
	end
	if BASE.LockActivationRequiresInside and not World.InPlot(plot, pos, 4) then
		return Core.Toast(player, "Stand inside your lodge to lock it.", "Warn")
	end
	if (s.lockUntil or 0) > t then
		return
	end
	if (s.lockReadyAt or 0) > t then
		return Core.Toast(player, "Lock ready in " .. Format.Time(s.lockReadyAt - t), "Warn")
	end
	s.lockUntil = t + BASE.LockDurationSeconds
	s.lockReadyAt = s.lockUntil + BASE.LockCooldownAfterEndSeconds
	Core.Toast(player, "Lodge locked for " .. BASE.LockDurationSeconds .. "s!", "Good")
	Core.Effect("Lock", { Plot = plot.Id })
	s.dirty = true
end

local function tick()
	local t = os.clock()
	for player, s in pairs(Core.S) do
		local plot = s.plotId and World.Plots[s.plotId]
		if plot then
			local locked = (s.lockUntil or 0) > t
			plot.LockField.Transparency = locked and 0.55 or 1
			if plot.LockBars and plot.LockBarsShown ~= locked then
				plot.LockBarsShown = locked
				for _, p in ipairs(plot.LockBars) do
					p.Transparency = locked and 0 or 1
				end
			end
			if locked then
				plot.LockLabel.Text = "Locked: " .. Format.Time(s.lockUntil - t)
				plot.LockLabel.TextColor3 = World.Palette.Mint
				-- push intruders out of the front door
				for other in pairs(Core.S) do
					if other ~= player then
						local r = Core.Root(other)
						if r and World.InPlot(plot, r.Position, 1) then
							local out = plot.Origin * CFrame.new(r.CFrame.Position.X - plot.Origin.Position.X, 3, -54)
							r.CFrame = CFrame.new(out.Position) * CFrame.Angles(0, math.pi, 0)
							Core.Toast(other, "This lodge is locked!", "Warn")
						end
					end
				end
			elseif (s.lockReadyAt or 0) > t then
				plot.LockLabel.Text = "Lock ready in " .. Format.Time(s.lockReadyAt - t)
				plot.LockLabel.TextColor3 = Color3.fromRGB(200, 210, 230)
			else
				plot.LockLabel.Text = "Lock Base"
				plot.LockLabel.TextColor3 = World.Palette.Snow
			end
		end
	end
end

function PvP.Start()
	Core.Handle("Bonk", function(player, _, s)
		bonk(player, s)
	end)
	Core.Handle("Lock", function(player, _, s)
		lock(player, s)
	end)
	for _, plot in pairs(World.Plots) do
		plot.LockPrompt.Enabled = true
		plot.LockPrompt:SetAttribute("PlotId", plot.Id)
		plot.LockPrompt.Triggered:Connect(function(player)
			local s = Core.S[player]
			if s and s.plotId == plot.Id then
				lock(player, s)
			end
		end)
	end
	task.spawn(function()
		while true do
			task.wait(0.25)
			local ok, err = pcall(tick)
			if not ok then
				warn("[STXv2] pvp tick", err)
			end
		end
	end)
end

return PvP
