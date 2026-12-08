--!nonstrict
-- Steal The XMas v2 – a futópálya változatos szakaszai (shared/TrackConfig.luau adataiból, terv: design/TRACK_VARIETY.md).
-- Statikus díszek + viselkedések:
--   Boost  (szerver): rövid sebesség-szorzó a padon (Speed.ApplyWalk olvassa: s.boostUntil / s.boostMult)
--   Coin   (szerver): a biomokban szétszórt érmék (scatterCoins). A szerver csak a helyüket teszi közzé
--          (Public "CoinSpots"), a kliens rajzolja/forgatja/rejti őket; a felvételt a szerver ellenőrzi.
--   Hazard (szerver mozgatja a hógolyót): találatkor a kliens kap egy kis lökést (nincs sebzés, nem ejt tojást)
--   Bounce / Spin (kliens, ClientAnim): attribútumok a modelleken
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Core = require(script.Parent.Core)
local Arches = require(script.Parent.Arches)

local TC = require(ReplicatedStorage:WaitForChild("STXv2"):WaitForChild("TrackConfig"))
local Track = {}

local SHAPE = { Block = Enum.PartType.Block, Ball = Enum.PartType.Ball, Cylinder = Enum.PartType.Cylinder }

local boosts = {} -- { Part, Def }
local coins = {} -- { Id, Pos, Taken = {player -> unix} }
local COIN = {
	PerBiome = 14, -- ennyi érme biomonként
	Radius = 5, -- felvételi sugár (stud)
	RespawnSeconds = 90, -- játékosonként ennyi idő múlva jön vissza
	IncomeSeconds = 20, -- érték: ennyi másodpercnyi jövedelem…
	MinCash = 25, -- …de legalább ennyi
	MaxPerMinute = 20, -- farmolás ellen
}
local hazards = {} -- { Model, Def, Parts, Base }

local function v3(t)
	return Vector3.new(t[1], t[2], t[3])
end

local function makePart(pd, cf: CFrame)
	local p
	if pd.Shape == "Wedge" then
		p = Instance.new("WedgePart")
	else
		p = Instance.new("Part")
		p.Shape = SHAPE[pd.Shape] or Enum.PartType.Block
	end
	p.Name = pd.Name or "Part"
	p.Size = v3(pd.Size or { 4, 4, 4 })
	p.CFrame = cf
	p.Anchored = true
	p.CanCollide = pd.CanCollide == true
	p.CanQuery = pd.CanCollide == true
	p.CanTouch = false
	p.CastShadow = false
	local rgb = pd.RGB or { 133, 235, 191 }
	p.Color = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
	local mat = pd.Material or (pd.RGB and "SmoothPlastic" or "Neon")
	local ok, m = pcall(function()
		return Enum.Material[mat]
	end)
	p.Material = ok and m or Enum.Material.SmoothPlastic
	p.Transparency = pd.Transparency or 0
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end

local function groundY(z: number, params): number
	local hit = workspace:Raycast(Vector3.new(0, 300, z), Vector3.new(0, -600, 0), params)
	return hit and hit.Position.Y or 0
end

local function buildPiece(piece, parent: Instance, params)
	if piece.Behaviour and piece.Behaviour.Coin then
		return -- a régi középső érmesorok helyett szétszórt érmék vannak (scatterCoins)
	end
	local zs = {}
	local spacing = piece.Spacing or 0
	if spacing <= 0 then
		zs = { piece.ZMin }
	else
		local z = piece.ZMin
		while z <= piece.ZMax do
			table.insert(zs, z)
			z += spacing
		end
	end
	-- a biom-bejárati szalagokat ("Checkpoint_*") az új díszített íves kapuk váltják (World: BiomeArch_*)
	if tostring(piece.Id):match("^Checkpoint_") then
		return
	end
	-- a pályaívek (CandyArch) és a lámpás alagutak helyére a díszített íves kapuk kerülnek, biomonként más-más változat
	local id = tostring(piece.Id)
	local isArch = id:match("^CandyArch_")
	local isTunnel = id:match("Tunnel_")
	if (isArch or isTunnel) and Arches.Has("Gate_B01") then
		local bi = tonumber(id:match("_B(%d+)$")) or 1
		for i, z in ipairs(zs) do
			-- alagútban minden második helyre (sok part); a hossz így is lefedve
			if isTunnel and i % 2 == 0 and i ~= #zs then
				continue
			end
			local y0 = groundY(z, params) - (TC.Coordinates.TrackSurfaceY or 0.2) + 0.2
			Arches.Make(Arches.Variant((bi - 1) * 3 + i), {
				Name = id .. "_" .. i,
				Width = 106,
				Lights = false,
				Lite = true,
				CFrame = CFrame.new(0, y0, z),
				Parent = parent,
			})
		end
		return
	end
	for i, z in ipairs(zs) do
		local y0 = groundY(z, params) - (TC.Coordinates.TrackSurfaceY or 0.2) + 0.2
		local origin = CFrame.new(0, y0, z)
		local m = Instance.new("Model")
		m.Name = piece.Id .. "_" .. i
		local byName = {}
		for _, pd in ipairs(piece.Parts or {}) do
			local o = pd.Offset or { 0, 0, 0 }
			local r = pd.Rotation or { 0, 0, 0 }
			local cf = origin * CFrame.new(o[1], o[2], o[3]) * CFrame.fromOrientation(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
			local p = makePart(pd, cf)
			p.Parent = m
			byName[p.Name] = p
		end
		if piece.BannerText and byName.Banner then
			-- checkpoint-felirat mindkét oldalon
			for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
				local sg = Instance.new("SurfaceGui")
				sg.Face = face
				sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				sg.PixelsPerStud = 20
				sg.LightInfluence = 0
				local l = Instance.new("TextLabel")
				l.Size = UDim2.fromScale(1, 1)
				l.BackgroundTransparency = 1
				l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
				l.TextScaled = true
				l.Text = piece.BannerText:upper()
				l.TextColor3 = Color3.new(1, 1, 1)
				l.TextStrokeTransparency = 0
				l.Parent = sg
				sg.Parent = byName.Banner
			end
		end
		local B = piece.Behaviour or {}
		if B.Spin then
			-- kliens forgatja a megnevezett részeket
			local fold = Instance.new("Model")
			fold.Name = "Spin"
			for _, n in ipairs(B.Spin.Parts or {}) do
				if byName[n] then
					byName[n].Parent = fold
				end
			end
			fold.Parent = m
			fold:SetAttribute("SpinDps", B.Spin.DegreesPerSecond or 45)
		end
		if B.Boost and byName[B.Boost.Part] then
			local p = byName[B.Boost.Part]
			p.Material = Enum.Material.Neon
			p:SetAttribute("Boost", B.Boost.Multiplier)
			table.insert(boosts, { Part = p, Def = B.Boost })
		end
		if B.Bounce and byName[B.Bounce.Part] then
			local p = byName[B.Bounce.Part]
			p:SetAttribute("BounceUp", math.min(B.Bounce.MaxUpVelocity or 28, B.Bounce.UpVelocity or 24))
			p:SetAttribute("BounceCooldown", B.Bounce.CooldownSeconds or 3)
		end
		if B.Hazard and byName[B.Hazard.ProjectilePart] then
			local ball = byName[B.Hazard.ProjectilePart]
			local tele = byName[B.Hazard.TelegraphPart]
			ball.Transparency = 1
			if tele then
				tele.Transparency = 1
			end
			table.insert(hazards, { Ball = ball, Tele = tele, Def = B.Hazard, Origin = origin, Next = os.clock() + math.random() * B.Hazard.IntervalSeconds })
		end
		m.Parent = parent
	end
end

-- viselkedések ------------------------------------------------------------------------------------------------
local function inPad(pos: Vector3, p: BasePart): boolean
	local l = p.CFrame:PointToObjectSpace(pos)
	return math.abs(l.X) <= p.Size.X / 2 + 1 and math.abs(l.Z) <= p.Size.Z / 2 + 1 and l.Y > -1 and l.Y < 6
end

local function coinTick(player: Player, s, pos: Vector3, now: number)
	for _, c in ipairs(coins) do
		if math.abs(c.Pos.Z - pos.Z) <= COIN.Radius and (c.Pos - pos).Magnitude <= COIN.Radius then
			local last = c.Taken[player]
			if not last or now - last >= COIN.RespawnSeconds then
				c.Taken[player] = now
				local minute = math.floor(now / 60)
				if s.coinMinute ~= minute then
					s.coinMinute, s.coinCount = minute, 0
				end
				local amt = 0
				if (s.coinCount or 0) < COIN.MaxPerMinute then
					s.coinCount = (s.coinCount or 0) + 1
					amt = math.max(COIN.MinCash, math.floor((s.income or 0) * COIN.IncomeSeconds))
					Core.AddCash(player, amt, "TrackCoin")
					Core.Fire("TrackCoin", player)
				end
				Core.NotifyRemote:FireClient(player, "Effect", { Kind = "TrackCoin", Data = { Id = c.Id, Amount = amt, Respawn = COIN.RespawnSeconds, Pos = c.Pos } })
			end
		end
	end
end

-- Érmék a biomokban: rögzített seed (minden szerveren ugyanott), sík talajon, akadálytól távol.
local function scatterCoins(world: Instance)
	local rng = Random.new(20261205)
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { world:FindFirstChild("Plots"), world:FindFirstChild("Eggs"), world:FindFirstChild("Nests") }
	local over = OverlapParams.new()
	over.FilterType = Enum.RaycastFilterType.Exclude
	over.FilterDescendantsInstances = { workspace.Terrain }
	local spots = {}
	for _, b in ipairs(Core.Config.Biomes) do
		local halfX = math.min(200, (b.Size and b.Size[1] or 400) / 2 - 30)
		local placed, tries = 0, 0
		while placed < COIN.PerBiome and tries < COIN.PerBiome * 6 do
			tries += 1
			local x = rng:NextNumber(-halfX, halfX)
			local z = rng:NextNumber(b.ZMin + 25, b.ZMax - 25)
			local hit = workspace:Raycast(Vector3.new(x, 250, z), Vector3.new(0, -500, 0), ray)
			if hit and hit.Normal.Y > 0.85 and hit.Position.Y < 40 then
				local p = hit.Position + Vector3.new(0, 3, 0)
				local ok = #workspace:GetPartBoundsInBox(CFrame.new(p), Vector3.new(5, 4, 5), over) == 0
				for _, q in ipairs(spots) do
					if ok and (q - p).Magnitude < 25 then
						ok = false
					end
				end
				if ok then
					table.insert(spots, p)
					table.insert(coins, { Id = #coins + 1, Pos = p, Taken = {} })
					placed += 1
				end
			end
		end
	end
	local enc = {}
	for _, p in ipairs(spots) do
		table.insert(enc, { math.floor(p.X * 10) / 10, math.floor(p.Y * 10) / 10, math.floor(p.Z * 10) / 10 })
	end
	Core.Public:SetAttribute("CoinSpots", game:GetService("HttpService"):JSONEncode(enc))
	return #spots
end
Track._ScatterCoins = scatterCoins -- teszt

local function hazardTick(h, now: number)
	local d = h.Def
	if h.Flying then
		local k = math.clamp((now - h.FlyStart) / h.FlyTime, 0, 1)
		local p = h.From:Lerp(h.To, k)
		h.Ball.CFrame = CFrame.new(p)
		for player, s in pairs(Core.S) do
			local r = Core.Root(player)
			if r and (r.Position - p).Magnitude <= (d.HitRadius or 2.5) + 2 and not (d.DisableWhileCarrying and s.carrying) and now >= (s.hazardImmune or 0) then
				s.hazardImmune = now + (d.HitImmunitySeconds or 4)
				local dir = (h.To - h.From).Unit
				Core.NotifyRemote:FireClient(player, "Effect", { Kind = "Knock", Data = { Dir = dir, Studs = d.KnockbackStuds or 3 } })
			end
		end
		if k >= 1 then
			h.Flying = false
			h.Ball.Transparency = 1
			h.Next = now + d.IntervalSeconds
		end
	elseif h.Warn then
		if now >= h.Warn then
			h.Warn = nil
			if h.Tele then
				h.Tele.Transparency = 1
			end
			h.From = (h.Origin * CFrame.new(v3(d.StartOffset))).Position
			h.To = (h.Origin * CFrame.new(v3(d.EndOffset))).Position
			h.FlyTime = (h.To - h.From).Magnitude / (d.ProjectileSpeed or 22)
			h.FlyStart = now
			h.Flying = true
			h.Ball.Transparency = 0
		else
			-- villogó figyelmeztetés
			if h.Tele then
				h.Tele.Transparency = (math.floor(now * 6) % 2 == 0) and 0.35 or 0.75
			end
		end
	elseif now >= h.Next then
		-- csak ha van a közelben játékos
		local any = false
		for player in pairs(Core.S) do
			local r = Core.Root(player)
			if r and (r.Position - h.Origin.Position).Magnitude < 160 then
				any = true
				break
			end
		end
		if any then
			h.Warn = now + (d.TelegraphSeconds or 2)
		else
			h.Next = now + 2
		end
	end
end

function Track.Build()
	local world = workspace:WaitForChild("STXv2World", 30)
	if not world then
		return 0
	end
	local f = Instance.new("Folder")
	f.Name = "TrackDecor"
	f.Parent = world
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- a heist-fák ligetei a sáv közepén állnak: a talajkereső sugár ne a fa ütközőjén álljon meg
	local exclude = { f }
	for _, c in ipairs(world:GetChildren()) do
		if c.Name == "TreeGrove" then
			table.insert(exclude, c)
		end
	end
	params.FilterDescendantsInstances = exclude
	local n = 0
	for _, piece in ipairs(TC.Pieces or {}) do
		local ok, err = pcall(buildPiece, piece, f, params)
		if not ok then
			warn("[STXv2] track piece", piece.Id, err)
		end
		n += 1
		if n % 4 == 0 then
			task.wait()
		end
	end
	return n
end

function Track.Start()
	task.spawn(function()
		task.wait(1)
		Track.Build()
		-- a világ ekkorra kész: a díszek fizikai/lekérdezési terhének csökkentése (Perf)
		task.delay(2, function()
			print("[STXv2] coins:", scatterCoins(workspace.STXv2World)) -- a biom-díszek után, hogy kikerülje őket
			local Perf = require(script.Parent.Perf)
			local n = Perf.TuneWorld()
			local m = Perf.SetupStreaming()
			print("[STXv2] perf: tuned", n, "decor parts; streaming modes on", m, "models")
		end)
		local acc = 0
		RunService.Heartbeat:Connect(function(dt)
			acc += dt
			local now = os.clock()
			for _, h in ipairs(hazards) do
				hazardTick(h, now)
			end
			if acc < 0.1 then
				return
			end
			acc = 0
			for player, s in pairs(Core.S) do
				local r = Core.Root(player)
				if r then
					local pos = r.Position
					for _, b in ipairs(boosts) do
						if not s.carrying and inPad(pos, b.Part) and now >= (s.boostReady or 0) then
							s.boostReady = now + (b.Def.CooldownSeconds or 6)
							s.boostUntil = now + (b.Def.DurationSeconds or 2)
							s.boostMult = math.max(s.boostMult or 1, b.Def.Multiplier or 1.2)
							Core.NotifyRemote:FireClient(player, "Effect", { Kind = "Boost", Data = { Seconds = b.Def.DurationSeconds or 2 } })
						end
					end
					if (s.boostUntil or 0) < now then
						s.boostMult = 1
					end
					coinTick(player, s, pos, os.time())
				end
			end
		end)
	end)
end

return Track
