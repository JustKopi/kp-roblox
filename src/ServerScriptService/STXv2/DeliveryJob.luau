--!nonstrict
-- Steal The XMas v2 – Gift Delivery (Economy V3, design/ECONOMY_V3.md 4.)
-- Második pénzforrás: a hub "Gift Delivery" tábláján felveszel egy megrendelést, a háton vitt
-- csomagot 3 vásári átadópontra viszed (adott sorrendben), majd visszamész a táblához.
-- Jutalom: min(30 mp referencia-jövedelem, max(20, 30 mp saját pet-alapjövedelem)), +8 XP.
-- 10 perces tartós (UTC) cooldown, egyszerre egy feladat; halál/kilépés/lejárat eldobja (pénzvesztés nincs).
local Players = game:GetService("Players")

local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local Config, Format = Core.Config, Core.Format
local DJ = Config.Economy.DeliveryJob

local Job = {}
Job.Stops = {} -- { {Index, Position, Part} }

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function part(parent, size, cf, color, material, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- kis ajándék-kupac (dobozok masnival)
local function giftPile(parent, base: CFrame)
	local cols = { rgb(220, 50, 60), rgb(40, 150, 90), rgb(60, 110, 210), rgb(240, 190, 60) }
	local spots = { { -1.6, 0, 0.4, 2.2 }, { 1.3, 0, -0.3, 1.8 }, { 0, 0, 1.6, 1.5 }, { -0.2, 2.0, 0.2, 1.4 } }
	for i, sp in ipairs(spots) do
		local s = sp[4]
		local box = part(parent, Vector3.new(s, s, s), base * CFrame.new(sp[1], sp[2] + s / 2, sp[3]) * CFrame.Angles(0, math.rad(i * 23), 0), cols[i])
		box.CanCollide = false
		part(parent, Vector3.new(s + 0.05, s + 0.05, s * 0.22), box.CFrame, rgb(255, 245, 220)).CanCollide = false
		part(parent, Vector3.new(s * 0.22, s + 0.05, s + 0.05), box.CFrame, rgb(255, 245, 220)).CanCollide = false
	end
end

-- átadópont: piros-fehér pult, felirat, ajándék-kupac
local function buildStop(parent, i: number, pos: Vector3)
	local m = Instance.new("Model")
	m.Name = "GiftStop" .. i
	m.Parent = parent
	-- az eleje (-Z) a vásár főútja (x = 0) felé néz
	local base = CFrame.new(pos) * CFrame.Angles(0, math.rad(pos.X < 0 and -90 or 90), 0)
	local counter = part(m, Vector3.new(7, 3.2, 3), base * CFrame.new(0, 1.6, 0), rgb(140, 90, 55), Enum.Material.WoodPlanks)
	counter.Name = "Counter"
	part(m, Vector3.new(7.4, 0.4, 3.4), base * CFrame.new(0, 3.4, 0), rgb(245, 245, 250))
	for _, x in ipairs({ -3.2, 3.2 }) do
		local post = part(m, Vector3.new(0.6, 6, 0.6), base * CFrame.new(x, 6.4, 1.2), rgb(245, 245, 250))
		post.CanCollide = false
		for k = 0, 2 do
			part(m, Vector3.new(0.65, 0.7, 0.65), base * CFrame.new(x, 4.4 + k * 2, 1.2), rgb(220, 40, 50)).CanCollide = false
		end
	end
	local roof = part(m, Vector3.new(8.4, 0.5, 4.6), base * CFrame.new(0, 9.6, 0.6) * CFrame.Angles(math.rad(-12), 0, 0), rgb(220, 40, 50))
	roof.CanCollide = false
	part(m, Vector3.new(8.6, 0.5, 1.2), roof.CFrame * CFrame.new(0, 0.35, 0), rgb(250, 250, 255), Enum.Material.Snow).CanCollide = false
	giftPile(m, base * CFrame.new(5.2, 0, 0.5))
	World.Sign(m, base * CFrame.new(0, 11.6, 0.6) * CFrame.Angles(0, math.pi, 0), "GIFT STOP " .. i, Vector2.new(9, 2), rgb(40, 150, 90))
	local light = Instance.new("PointLight")
	light.Color = rgb(255, 210, 150)
	light.Range = 14
	light.Brightness = 1.2
	light.Parent = roof
	local pp = World.Prompt(counter, "Deliver Gift", "Gift Stop " .. i, 2, DJ.Range)
	pp.Name = "DeliverPrompt"
	pp:SetAttribute("GiftStop", i)
	return m, counter, pp
end

function Job.Build()
	local root = World.Folder
	local f = Instance.new("Folder")
	f.Name = "GiftDelivery"
	f.Parent = root
	for i, p in ipairs(DJ.Stops) do
		local pos = Vector3.new(p[1], p[2], p[3])
		local _, counter, pp = buildStop(f, i, pos)
		table.insert(Job.Stops, { Index = i, Position = pos, Part = counter, Prompt = pp })
		pp.Triggered:Connect(function(player)
			Job.Deliver(player, i)
		end)
	end
	-- tábla-dekor a Gift Delivery bolt mellé
	local board = World.ShopCounters and World.ShopCounters.GiftDeliveryBoard
	if board then
		giftPile(f, CFrame.new(board.Position.X + 9, 0, board.Position.Z + 2))
	end
end

-- csomag a karakter hátán ---------------------------------------------------------------------------
local function attachPack(player: Player)
	local char = player.Character
	local torso = char and (char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso"))
	if not torso or char:FindFirstChild("STXGiftPack") then
		return
	end
	local p = Instance.new("Part")
	p.Name = "STXGiftPack"
	p.Size = Vector3.new(2.4, 2.4, 1.8)
	p.Color = rgb(220, 50, 60)
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.Massless = true
	p.CFrame = torso.CFrame * CFrame.new(0, 0.3, 1.5)
	for _, sz in ipairs({ Vector3.new(2.45, 2.45, 0.4), Vector3.new(0.4, 2.45, 1.85) }) do
		local r = Instance.new("Part")
		r.Size = sz
		r.Color = rgb(250, 210, 80)
		r.CanCollide = false
		r.CanQuery = false
		r.Massless = true
		r.CFrame = p.CFrame
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1 = p, r
		w.Parent = r
		r.Parent = p
	end
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = torso, p
	w.Parent = p
	p.Parent = char
end

local function detachPack(player: Player)
	local char = player.Character
	local p = char and char:FindFirstChild("STXGiftPack")
	if p then
		p:Destroy()
	end
end

local function near(player: Player, pos: Vector3, range: number): boolean
	local p = Core.Pos(player)
	return p ~= nil and (p - pos).Magnitude <= range
end

local function boardPos(): Vector3?
	local b = World.ShopCounters and World.ShopCounters.GiftDeliveryBoard
	return b and b.Position
end

local function cancel(player: Player, s, reason: string?)
	if not s or not s.job then
		return
	end
	s.job = nil
	detachPack(player)
	player:SetAttribute("GiftJob", nil)
	s.dirty = true
	if reason then
		Core.Toast(player, reason, "Warn")
	end
end

-- Kliensnek: állapot a panelhez és a vezető sugárhoz
function Job.State(s)
	local p = s.profile
	local t = os.time()
	local out = { CooldownIn = math.max(0, (p.NextJobAcceptAt or 0) - t), Reward = Job.Quote(s) }
	local j = s.job
	if j then
		out.Active = true
		out.Next = j.Next
		out.Total = #j.Order
		out.Elapsed = t - j.AcceptedAt
		out.MinRoute = DJ.MinRouteSeconds
		out.Timeout = DJ.TimeoutSeconds
		local stop = j.Order[j.Next]
		local pos = stop and DJ.Stops[stop] or nil
		if pos then
			out.Target = { pos[1], pos[2], pos[3] }
			out.StopNo = stop
		else
			local b = boardPos()
			out.Target = b and { b.X, 0, b.Z } or nil
			out.Return = true
		end
	end
	return out
end

-- várható jutalom (a panel előre mutatja)
function Job.Quote(s, i0: number?, b0: number?)
	local p = s.profile
	local b = math.min(b0 or 99, Config.HighestBiome(p.Speed, p.Rebirths))
	local I = math.min(i0 or math.huge, Config.BaseIncomeSum(p.Pets))
	local iref = Config.ReferenceIncome(b)
	return math.floor(math.min(DJ.RewardIncomeSeconds * iref, math.max(DJ.MinimumCash, DJ.RewardIncomeSeconds * I)))
end

function Job.Begin(player: Player, s)
	local p = s.profile
	if s.job then
		return Core.Toast(player, "You already have a delivery.", "Warn")
	end
	local b = boardPos()
	if not b or not near(player, b, 18) then
		return Core.Toast(player, "Use the Gift Delivery board in the hub.", "Warn")
	end
	if p.TutorialStep <= 5 then
		return Core.Toast(player, "Finish the tutorial first.", "Warn")
	end
	if s.carrying or s.heist or s.inArena then
		return Core.Toast(player, "Your hands are full right now.", "Warn")
	end
	local t = os.time()
	if t < (p.NextJobAcceptAt or 0) then
		return Core.Toast(player, "Next delivery in " .. Format.Time(p.NextJobAcceptAt - t), "Warn")
	end
	local order = {}
	for i = 1, #DJ.Stops do
		table.insert(order, i)
	end
	for i = #order, 2, -1 do
		local k = math.random(1, i)
		order[i], order[k] = order[k], order[i]
	end
	p.NextJobAcceptAt = t + DJ.CooldownSeconds -- tartós cooldown (kilépés/szerverváltás után is él)
	s.job = {
		Id = Core.GUID(),
		Order = order,
		Next = 1,
		AcceptedAt = t,
		I0 = Config.BaseIncomeSum(p.Pets),
		B0 = Config.HighestBiome(p.Speed, p.Rebirths),
	}
	attachPack(player)
	player:SetAttribute("GiftJob", true)
	Core.Toast(player, "Gifts wrapped! Follow the beam to Gift Stop " .. order[1] .. ".", "Good")
	s.dirty = true
end

function Job.Deliver(player: Player, stopIndex: number)
	local s = Core.S[player]
	local j = s and s.job
	if not j then
		return Core.Toast(player, "Pick up a delivery at the Gift Delivery board in the hub.", "Info")
	end
	local want = j.Order[j.Next]
	if want ~= stopIndex then
		return Core.Toast(player, want and ("Wrong stop – go to Gift Stop " .. want .. ".") or "All gifts delivered – return to the board!", "Warn")
	end
	local stop = Job.Stops[stopIndex]
	if not stop or not near(player, stop.Part.Position, DJ.Range + 2) then
		return
	end
	j.Next += 1
	Core.Effect("Collect", { UserId = player.UserId, Amount = 0 })
	if j.Order[j.Next] then
		Core.Toast(player, ("Gift delivered! (%d/%d) Next: Gift Stop %d"):format(j.Next - 1, #j.Order, j.Order[j.Next]), "Good")
	else
		detachPack(player)
		Core.Toast(player, "All gifts delivered! Return to the Gift Delivery board.", "Good")
	end
	s.dirty = true
end

function Job.Finish(player: Player, s)
	local j = s.job
	if not j then
		return
	end
	if j.Order[j.Next] then
		return Core.Toast(player, "Deliver all gifts first.", "Warn")
	end
	local b = boardPos()
	if not b or not near(player, b, 18) then
		return Core.Toast(player, "Return to the Gift Delivery board.", "Warn")
	end
	local t = os.time()
	if t - j.AcceptedAt < DJ.MinRouteSeconds then
		return Core.Toast(player, "Too fast! Wait " .. (DJ.MinRouteSeconds - (t - j.AcceptedAt)) .. "s.", "Warn")
	end
	local cash = Job.Quote(s, j.I0, j.B0)
	s.job = nil -- egyszeri lezárás
	player:SetAttribute("GiftJob", nil)
	Core.AddCash(player, cash, "Delivery")
	Core.AddXP(player, DJ.XP)
	Core.Effect("Purchase", { UserId = player.UserId })
	Core.Toast(player, ("Delivery complete! +$%s  +%d XP"):format(Format.Money(cash), DJ.XP), "Good")
	Core.Fire("GiftDelivered", player, cash)
	s.dirty = true
end

function Job.Start()
	Job.Build()
	Core.Handle("JobStart", function(player, _, s)
		Job.Begin(player, s)
	end)
	Core.Handle("JobFinish", function(player, _, s)
		Job.Finish(player, s)
	end)
	Core.Handle("JobCancel", function(player, _, s)
		cancel(player, s, "Delivery cancelled.")
	end)
	-- lejárat, halál, karakterváltás
	task.spawn(function()
		while true do
			task.wait(1)
			local t = os.time()
			for player, s in pairs(Core.S) do
				local j = s.job
				if j then
					local hum = Core.Humanoid(player)
					if not hum or hum.Health <= 0 then
						cancel(player, s, "You dropped the gifts – delivery failed.")
					elseif t - j.AcceptedAt > DJ.TimeoutSeconds then
						cancel(player, s, "Too slow – the delivery expired.")
					elseif s.carrying or s.inArena or s.heist then
						cancel(player, s, "Delivery cancelled.")
					elseif j.Order[j.Next] and not (player.Character and player.Character:FindFirstChild("STXGiftPack")) then
						attachPack(player) -- respawn után ne vesszen el a látvány
					end
				end
			end
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		local s = Core.S[player]
		if s then
			s.job = nil
		end
	end)
end

return Job
