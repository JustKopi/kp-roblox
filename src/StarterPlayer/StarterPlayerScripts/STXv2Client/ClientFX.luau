--!nonstrict
-- Steal The XMas v2 – client-side visual effects driven by server "Effect" notifications.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("STXv2")
local Data = require(Shared:WaitForChild("Data"))
local RB = require(Shared:WaitForChild("RecipeBuilder"))
local Format = require(Shared:WaitForChild("Format"))
local Config = Data.Config

local player = Players.LocalPlayer
local FX = {}
local folder = Instance.new("Folder")
folder.Name = "STXv2_LocalFX"
folder.Parent = workspace

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = props.Parent or folder
	return p
end

local function burst(pos: Vector3, color: Color3, count: number?, size: number?)
	local a = part({ Size = Vector3.new(1, 1, 1), Position = pos, Transparency = 1 })
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 0.8
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size or 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe.Lifetime = NumberRange.new(0.5, 1.1)
	pe.Speed = NumberRange.new(10, 22)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	pe.Rate = 0
	pe.Parent = a
	pe:Emit(count or 30)
	Debris:AddItem(a, 2)
end
FX.Burst = burst

local function floatText(pos: Vector3, text: string, color: Color3)
	local a = part({ Size = Vector3.new(0.2, 0.2, 0.2), Position = pos, Transparency = 1 })
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(140, 40)
	bb.AlwaysOnTop = true
	bb.Parent = a
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = 1
	l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	l.TextScaled = true
	l.Text = text
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.2
	l.Parent = bb
	TweenService:Create(a, TweenInfo.new(0.9), { Position = pos + Vector3.new(0, 5, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(a, 1)
end
FX.FloatText = floatText

-- Snowballs ----------------------------------------------------------------------------------------
-- d: From, Dir, Speed, Range, Gravity?, Color? {r,g,b}, Size?, Turn? (célkövetés fok/s), Target? (Model), Special?, Hostile?
local shots = {}
local function rgbOf(t, fallback: Color3): Color3
	if typeof(t) == "Color3" then
		return t
	elseif type(t) == "table" then
		return Color3.fromRGB(t[1] or 255, t[2] or 255, t[3] or 255)
	end
	return fallback
end
local function shot(d)
	local hostile = d.Hostile
	local col = hostile and Color3.fromRGB(70, 70, 90) or rgbOf(d.Color, Color3.fromRGB(240, 250, 255))
	local size = hostile and 2.4 or math.max(0.6, (d.Size or 0.8) * 1.4)
	local p = part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		Position = d.From,
		Color = col,
		Material = hostile and Enum.Material.Slate or (d.Special and Enum.Material.SmoothPlastic or Enum.Material.Snow),
	})
	if not hostile then
		local a0 = Instance.new("Attachment", p)
		a0.Position = Vector3.new(0, size / 3, 0)
		local a1 = Instance.new("Attachment", p)
		a1.Position = Vector3.new(0, -size / 3, 0)
		local tr = Instance.new("Trail")
		tr.Attachment0, tr.Attachment1 = a0, a1
		tr.Color = ColorSequence.new(col:Lerp(Color3.new(1, 1, 1), 0.35))
		tr.LightEmission = 0.4
		tr.Lifetime = 0.2
		tr.Transparency = NumberSequence.new(0.2, 1)
		tr.Parent = p
		if d.Special then
			-- dobható: kis masni / fény, hogy messziről is látsszon
			local l = Instance.new("PointLight")
			l.Color = col
			l.Range = 8
			l.Brightness = 1.5
			l.Parent = p
		end
	end
	table.insert(shots, { P = p, Pos = d.From, Vel = d.Dir * d.Speed, G = d.Gravity or 0, Left = d.Range, Turn = d.Turn or 0, Target = d.Target })
end

RunService.RenderStepped:Connect(function(dt)
	for i = #shots, 1, -1 do
		local s = shots[i]
		if s.Target and s.Turn > 0 and s.Target.Parent then
			local cf, sz = s.Target:GetBoundingBox()
			local want = (cf.Position - s.Pos)
			if want.Magnitude > 0.5 then
				local cur = s.Vel.Unit
				local ang = math.acos(math.clamp(cur:Dot(want.Unit), -1, 1))
				local axis = cur:Cross(want.Unit)
				if ang > 1e-3 and axis.Magnitude > 1e-4 then
					s.Vel = CFrame.fromAxisAngle(axis.Unit, math.min(ang, math.rad(s.Turn) * dt)):VectorToWorldSpace(cur) * s.Vel.Magnitude
				end
			end
			local _ = sz
		end
		if s.G > 0 then
			s.Vel += Vector3.new(0, -s.G * dt, 0)
		end
		local move = s.Vel * dt
		local step = math.min(s.Left, move.Magnitude)
		if move.Magnitude > 0 then
			s.Pos += move.Unit * step
		end
		s.Left -= step
		s.P.Position = s.Pos
		if s.Left <= 0 or s.Pos.Y < -20 then
			s.P:Destroy()
			table.remove(shots, i)
		end
	end
end)

-- robbanó hó (splash / dobható)
local function snowBurstFX(d)
	local col = rgbOf(d.Color, Color3.fromRGB(240, 250, 255))
	local r = math.max(2, d.Radius or 6)
	local ball = part({ Shape = Enum.PartType.Ball, Size = Vector3.new(2, 2, 2), Position = d.Pos, Color = col, Material = Enum.Material.Snow, Transparency = 0.15 })
	TweenService:Create(ball, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(r * 2, r * 2, r * 2), Transparency = 1 }):Play()
	Debris:AddItem(ball, 0.45)
	burst(d.Pos, col, 30, 1.2)
	burst(d.Pos, Color3.new(1, 1, 1), 20, 0.8)
end

-- Telegraphs -----------------------------------------------------------------------------------------
local function teleDisc(d)
	local disc = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, 2, 2),
		CFrame = CFrame.new(d.Pos.X, 0.25, d.Pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 60, 80),
		Transparency = 0.55,
	})
	TweenService:Create(disc, TweenInfo.new(d.Time, Enum.EasingStyle.Linear), { Size = Vector3.new(0.2, d.Radius * 2, d.Radius * 2), Transparency = 0.3 }):Play()
	Debris:AddItem(disc, d.Time + 0.1)
end

local function teleLine(d)
	local mid = d.From + d.Dir * (d.Length / 2)
	local line = part({
		Size = Vector3.new(d.Width, 0.2, d.Length),
		CFrame = CFrame.lookAt(Vector3.new(mid.X, 0.25, mid.Z), Vector3.new(mid.X, 0.25, mid.Z) + d.Dir),
		Color = Color3.fromRGB(255, 60, 80),
		Transparency = 0.6,
	})
	TweenService:Create(line, TweenInfo.new(d.Time), { Transparency = 0.25 }):Play()
	Debris:AddItem(line, d.Time + 0.1)
end

local function lineWave(d)
	local p = part({
		Size = Vector3.new(d.Width, 3, 3),
		CFrame = CFrame.lookAt(Vector3.new(d.From.X, 1.5, d.From.Z), Vector3.new(d.From.X, 1.5, d.From.Z) + d.Dir),
		Color = Color3.fromRGB(140, 220, 255),
		Material = Enum.Material.Ice,
		Transparency = 0.2,
	})
	local goal = p.CFrame + d.Dir * d.Length
	TweenService:Create(p, TweenInfo.new(d.Time, Enum.EasingStyle.Linear), { CFrame = goal }):Play()
	Debris:AddItem(p, d.Time + 0.1)
end

local function slamFX(d)
	local ring = part({
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 2, 2),
		CFrame = CFrame.new(d.Pos.X, 0.4, d.Pos.Z) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(230, 245, 255),
		Material = Enum.Material.Snow,
		Transparency = 0.1,
	})
	TweenService:Create(ring, TweenInfo.new(0.4), { Size = Vector3.new(0.4, d.Radius * 2.2, d.Radius * 2.2), Transparency = 1 }):Play()
	Debris:AddItem(ring, 0.5)
	burst(d.Pos + Vector3.new(0, 2, 0), Color3.new(1, 1, 1), 40, 1.5)
	local cam = workspace.CurrentCamera
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if cam and root and (root.Position - d.Pos).Magnitude < 80 then
		FX.Shake(0.35, 0.6)
	end
end

-- Stampede -------------------------------------------------------------------------------------------
local function stampede(d)
	local len = d.StartZ - d.EndZ
	local lane = part({
		Size = Vector3.new(d.Size[1], 0.2, len),
		Position = Vector3.new(d.X, 0.3, (d.StartZ + d.EndZ) / 2),
		Color = Color3.fromRGB(255, 200, 80),
		Transparency = 0.55,
	})
	Debris:AddItem(lane, d.Tele + len / d.Speed + 0.5)
	local model = RB.Build(Config.Models.StampedeDeer, "Deer")
	model:PivotTo(CFrame.new(d.X, 0, d.StartZ) * CFrame.Angles(0, 0, 0))
	model.Parent = folder
	local now = workspace:GetServerTimeNow()
	local wait = math.max(0, d.T0 - now)
	task.delay(wait, function()
		local t = len / d.Speed
		local cv = Instance.new("CFrameValue")
		cv.Value = model:GetPivot()
		cv.Changed:Connect(function(v)
			model:PivotTo(v)
		end)
		TweenService:Create(cv, TweenInfo.new(t, Enum.EasingStyle.Linear), { Value = CFrame.new(d.X, 0, d.EndZ) }):Play()
		task.delay(t + 0.1, function()
			model:Destroy()
			cv:Destroy()
		end)
	end)
end

local function goldDrop(d)
	local p = part({
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(3, 4, 3),
		Position = d.Pos + Vector3.new(0, 90, 0),
		Color = Color3.fromRGB(255, 205, 90),
		Material = Enum.Material.Neon,
	})
	TweenService:Create(p, TweenInfo.new(d.Time, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = d.Pos + Vector3.new(0, 2, 0) }):Play()
	task.delay(d.Time, function()
		burst(d.Pos + Vector3.new(0, 2, 0), Color3.fromRGB(255, 210, 100), 40)
		p:Destroy()
	end)
end

-- Bonk mitten swing on any character
local function bonkSwing(userId: number)
	local plr = Players:GetPlayerByUserId(userId)
	local char = plr and plr.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local m = RB.Build(Config.Models.BonkMitten, "Mitten", 1.4)
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CanCollide = false
			p.CanQuery = false
			p.Color = p.Name == "Cuff" and Color3.new(1, 1, 1) or Color3.fromRGB(211, 64, 82)
		end
	end
	m.Parent = folder
	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local a = math.clamp((os.clock() - t0) / 0.35, 0, 1)
		if not root.Parent or a >= 1 then
			conn:Disconnect()
			m:Destroy()
			return
		end
		local swing = math.rad(-80 + 160 * a)
		m:PivotTo(root.CFrame * CFrame.Angles(0, swing, 0) * CFrame.new(1.5, 0.5, -2.5) * CFrame.Angles(math.rad(-70), 0, 0))
	end)
end

-- Camera shake ------------------------------------------------------------------------------------------------
local shakeUntil, shakeAmp = 0, 0
function FX.Shake(t: number, amp: number)
	shakeUntil = os.clock() + t
	shakeAmp = amp
end
RunService:BindToRenderStep("STXShake", Enum.RenderPriority.Camera.Value + 1, function()
	if os.clock() < shakeUntil then
		local cam = workspace.CurrentCamera
		local a = shakeAmp
		cam.CFrame *= CFrame.new((math.random() - 0.5) * a, (math.random() - 0.5) * a, 0)
	end
end)

-- Ambient snow around the camera ---------------------------------------------------------------------------------
local snowPart = part({ Size = Vector3.new(160, 1, 160), Transparency = 1 })
local snow = Instance.new("ParticleEmitter")
-- hópehely-textúra: "Winter Pack Flakes" (ingyenes Creator Store, 101028065400291 – csak a ParticleEmitter, scriptek törölve)
local flakeTpl = game:GetService("ReplicatedStorage"):FindFirstChild("Assets") and game:GetService("ReplicatedStorage").Assets:FindFirstChild("SnowFlakes")
snow.Texture = flakeTpl and flakeTpl.Texture or "rbxasset://textures/particles/sparkles_main.dds"
snow.Color = ColorSequence.new(Color3.new(1, 1, 1))
snow.Size = NumberSequence.new(flakeTpl and 0.9 or 0.35)
snow.Rotation = NumberRange.new(0, 360)
snow.RotSpeed = NumberRange.new(-40, 40)
snow.Lifetime = NumberRange.new(6, 9)
snow.Speed = NumberRange.new(6, 9)
snow.Acceleration = Vector3.new(2, -1, 0)
snow.EmissionDirection = Enum.NormalId.Bottom
snow.Rate = 120
snow.LightEmission = 0.3
snow.Parent = snowPart
RunService.Heartbeat:Connect(function()
	local cam = workspace.CurrentCamera
	if cam then
		snowPart.Position = cam.CFrame.Position + Vector3.new(0, 45, 0)
	end
end)
function FX.SetStorm(on: boolean)
	snow.Rate = on and 650 or 120
	snow.Speed = on and NumberRange.new(12, 18) or NumberRange.new(6, 9)
	snow.Acceleration = on and Vector3.new(14, -3, 4) or Vector3.new(2, -1, 0)
end

-- Dispatcher -----------------------------------------------------------------------------------------------------
function FX.Handle(kind: string, d, UI)
	if kind == "Shot" then
		if d.UserId ~= player.UserId then
			shot(d)
		end
	elseif kind == "LocalShot" then
		shot(d)
	elseif kind == "SnowBurst" then
		snowBurstFX(d)
	elseif kind == "TeleDisc" then
		teleDisc(d)
	elseif kind == "TeleLine" then
		teleLine(d)
	elseif kind == "LineWave" then
		lineWave(d)
	elseif kind == "Slam" then
		slamFX(d)
	elseif kind == "Stampede" then
		stampede(d)
	elseif kind == "GoldDrop" then
		goldDrop(d)
	elseif kind == "Hit" then
		floatText(d.Pos + Vector3.new(math.random(-2, 2), 0, math.random(-2, 2)), "-" .. d.Amount, Color3.fromRGB(255, 220, 120))
		burst(d.Pos, Color3.new(1, 1, 1), 8, 0.6)
	elseif kind == "Hatch" then
		burst(d.Pos + Vector3.new(0, 3, 0), Data.RarityColor(d.Rarity), 60, 1.2)
	elseif kind == "Deposit" or kind == "Pickup" then
		if d.Pos then
			burst(d.Pos + Vector3.new(0, 3, 0), Color3.fromRGB(133, 235, 191), 20)
		end
	elseif kind == "Collect" then
		if d.UserId == player.UserId then
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if root then
				floatText(root.Position + Vector3.new(0, 4, 0), "+$" .. Format.Money(d.Amount), Color3.fromRGB(255, 210, 90))
				burst(root.Position, Color3.fromRGB(255, 210, 90), 25)
			end
			UI.PlaySound("Cash")
		end
	elseif kind == "Bonk" then
		bonkSwing(d.UserId)
	elseif kind == "BonkHit" or kind == "Caught" then
		if d.Pos then
			burst(d.Pos, Color3.fromRGB(255, 255, 255), 30, 1)
		end
		UI.PlaySound("Hit")
	elseif kind == "LevelUp" then
		local plr = Players:GetPlayerByUserId(d.UserId)
		local root = plr and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if root then
			burst(root.Position, Color3.fromRGB(180, 155, 242), 50, 1)
		end
	elseif kind == "TrackCoin" then
		-- felvett érme: nálunk eltűnik, amíg újra nem jár (a többi játékosnál látszik tovább)
		FX.HideCoin(d.Id, d.Respawn or 90)
		if (d.Amount or 0) > 0 then
			floatText(d.Pos + Vector3.new(0, 2, 0), "+$" .. Format.Money(d.Amount), Color3.fromRGB(255, 210, 90))
			UI.PlaySound("Cash")
		end
		burst(d.Pos, Color3.fromRGB(255, 120, 140), 12, 0.6)
	elseif kind == "Knock" then
		-- hógolyó-találat: kis lökés, sebzés nélkül
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root then
			local dir = d.Dir or Vector3.new(0, 0, -1)
			root.AssemblyLinearVelocity = Vector3.new(dir.X, 0, dir.Z).Unit * (d.Studs or 3) * 12 + Vector3.new(0, 22, 0)
			burst(root.Position, Color3.fromRGB(235, 245, 255), 30, 1)
		end
		FX.Shake(0.25, 0.4)
	elseif kind == "Boost" then
		-- a látószöget az Ambient (sebesség-érzet) kezeli: ez csak jelzi a boost végét (helyi attribútum)
		player:SetAttribute("BoostFOVUntil", os.clock() + (d.Seconds or 2))
		UI.PlaySound("Good")
	elseif kind == "BossSpawn" or kind == "BossDefeat" then
		burst(d.Pos + Vector3.new(0, 8, 0), Color3.fromRGB(255, 90, 110), 120, 2)
		UI.PlaySound("Boom")
	elseif kind == "Poof" then
		burst(d.Pos + Vector3.new(0, 2, 0), Color3.fromRGB(60, 60, 70), 20, 1)
	elseif kind == "Roar" then
		FX.Shake(0.4, 0.4)
	end
end

-- Trailek (TrailConfig) ---------------------------------------------------------------------------------------
-- Rétegek: rövid izzó szalag + fényes mag (+ Accent szalag) + talajcsík + kísérő fények + szikrák/parázs/füst + fény.
-- A szalagok hossza Ribbon.Lifetime / MaxLength szerint rövid (3–5,4 stud), a profil (TrailConfig) adja a formát.
-- Sebességgel nő a részecskeszám; álló helyzetben a szalagok kikapcsolnak.
local Trails = require(Shared:WaitForChild("TrailConfig"))
local trailOf = {} -- Player -> { Id, Char, Objs, Def, Ribbons, Emitters, Light }

local function nseq(a, b)
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b) })
end

local function curve(keys, mul)
	local k = {}
	for _, p in ipairs(keys) do
		table.insert(k, NumberSequenceKeypoint.new(p[1], math.clamp(p[2] * (mul or 1), 0, 1)))
	end
	return NumberSequence.new(k)
end

local function clearTrail(st)
	for _, o in ipairs(st.Objs) do
		o:Destroy()
	end
end

-- 3D kötél (TrailConfig.Skin.Rope): egymást követő henger-szegmensek a futás útvonalán.
-- A pontok egymástól Spacing távolságra vannak; álló helyzetben a kötél visszahúzódik a játékoshoz.
local ropeFolder
local function buildRope(st, spec, root)
	if not ropeFolder or not ropeFolder.Parent then
		ropeFolder = Instance.new("Folder")
		ropeFolder.Name = "STXTrailRopes"
		ropeFolder.Parent = workspace
	end
	local rope = { Spec = spec, Parts = {}, Pts = {}, Wave = 0 }
	for i = 1, spec.Segments do
		local c = spec.Colors[1 + (i - 1) % #spec.Colors]
		local seg = Instance.new("Part")
		seg.Name = "STXTrailRope"
		seg.Shape = Enum.PartType.Cylinder
		seg.Anchored, seg.CanCollide, seg.CanQuery, seg.CanTouch, seg.CastShadow = true, false, false, false, false
		seg.Material = Enum.Material[spec.Material] or Enum.Material.SmoothPlastic
		seg.Color = Color3.fromRGB(c[1], c[2], c[3])
		local k = 1 - (i - 1) / spec.Segments * (1 - spec.Taper)
		seg.Size = Vector3.new(spec.Spacing * 1.15, spec.Radius * 2 * k, spec.Radius * 2 * k)
		seg.Transparency = 1
		seg.Parent = ropeFolder
		table.insert(st.Objs, seg)
		rope.Parts[i] = seg
	end
	local head = root.CFrame:PointToWorldSpace(Vector3.new(0, -1.2, 0.9))
	for i = 1, spec.Segments + 1 do
		rope.Pts[i] = head
	end
	st.Rope = rope
end

local ropeMoves, ropeCFs = {}, {}
local function updateRope(st, dt, moving, show)
	local rope = st.Rope
	local spec = rope.Spec
	local n = spec.Segments
	if not show then
		for _, seg in ipairs(rope.Parts) do
			seg.Transparency = 1
		end
		return
	end
	local root = st.Root
	rope.Wave += dt * 7
	local head = root.CFrame:PointToWorldSpace(Vector3.new(math.sin(rope.Wave) * spec.Wave, -1.2 + math.cos(rope.Wave * 0.8) * spec.Wave * 0.6, 0.9))
	local pts = rope.Pts
	pts[1] = head
	-- minden pont a előzőtől legfeljebb Spacing távolságra (a kötél "húzódik" a játékos után)
	-- állva minden pont egyszerre, közvetlenül a fej felé húzódik (~0,3 s); a lánc menti húzás a végén túl lassú volt
	local pull = math.max(0, 1 - dt * 12)
	for i = 2, n + 1 do
		local d = pts[i] - pts[i - 1]
		local len = d.Magnitude
		if not moving then
			pts[i] = head + (pts[i] - head) * pull
		elseif len > spec.Spacing then
			pts[i] = pts[i - 1] + d.Unit * spec.Spacing
		end
	end
	for i = 1, n do
		local a, b = pts[i], pts[i + 1]
		local seg = rope.Parts[i]
		local d = b - a
		local len = d.Magnitude
		seg.Transparency = len < 0.05 and 1 or 0
		local mid = (a + b) / 2
		local cf
		if len > 1e-3 then
			cf = CFrame.lookAt(mid, b) * CFrame.Angles(0, math.rad(90), 0)
		else
			cf = CFrame.new(mid)
		end
		table.insert(ropeMoves, seg)
		table.insert(ropeCFs, cf)
	end
end

local function buildTrail(char: Model, def)
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local st = { Objs = {}, Ribbons = {}, Emitters = {}, Satellites = {}, Def = def, Phase = 0, Stride = 0, Side = 1 }
	st.Humanoid = char:FindFirstChildOfClass("Humanoid")
	local function att(pos)
		local a = Instance.new("Attachment")
		a.Name = "STXTrail"
		a.Position = pos
		a.Parent = root
		table.insert(st.Objs, a)
		return a
	end
	local spec = def.Ribbon
	local prof = spec.Profile
	-- a configbeli rövid értékek ennyiszeresét használjuk, hogy a harmadik személyű kamerából is látsszon
	local LIFE_K, LEN_K = 1.7, 2.2
	local life = spec.Lifetime * LIFE_K
	local function ribbon(p0, p1, colors, lifeK, tr0, w1, faceCam, lenK)
		local t = Instance.new("Trail")
		t.Name = "STXTrail"
		t.Enabled = false
		t.Attachment0, t.Attachment1 = att(p0), att(p1)
		t.Color = Trails.Seq(colors)
		t.LightEmission = 1
		t.LightInfluence = 0
		t.Lifetime = life * lifeK
		t.MinLength = 0.05
		t.MaxLength = spec.MaxLength * LEN_K * (lenK or 1)
		t.FaceCamera = faceCam or false
		if tr0 then
			t.Transparency = nseq(tr0, 1)
			t.WidthScale = nseq(1, w1)
		else
			t.Transparency = curve(prof.Transparency)
			t.WidthScale = curve(prof.WidthScale)
		end
		t.Parent = root
		table.insert(st.Objs, t)
		table.insert(st.Ribbons, t)
		return t
	end
	-- 1) lágy izzás a mag körül (a profil formáját követi, csak áttetszőbb)
	st.Glow = ribbon(Vector3.new(0, 1.3, 0.7), Vector3.new(0, -2.7, 0.7), def.Glow, 1, nil, nil, true)
	st.Glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.5, 0.6), NumberSequenceKeypoint.new(1, 1) })
	-- 2) fényes mag (a Codex-profil szerint elvékonyodó penge/szalag/láng)
	st.Core = ribbon(Vector3.new(0, -0.3, 0.7), Vector3.new(0, -1.7, 0.7), def.Core, 1, nil, nil, true)
	-- 2a) textúrás szalag (Blender-textúra, TrailConfig.Skin)
	local skin = def.Skin
	if skin then
		if skin.Texture then
			st.Core.Texture = skin.Texture
			st.Core.TextureMode = Enum.TextureMode[skin.Mode]
			st.Core.TextureLength = skin.Length
		end
		st.Core.Color = ColorSequence.new(Color3.new(1, 1, 1))
		st.Core.LightEmission = skin.Emission or 0.5
		st.Core.LightInfluence = 0.2
		st.Glow.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.75), NumberSequenceKeypoint.new(1, 1) })
		if skin.Rope then
			-- 3D kötél: a lapos szalagok helyett ez húzódik a játékos után
			buildRope(st, skin.Rope, root)
			st.FlatOff = { [st.Glow] = true, [st.Core] = true }
		end
	end
	-- 2b) második, ellentétesen lengő szalag (ritkább trailek)
	if def.Accent then
		st.Accent = ribbon(Vector3.zero, Vector3.zero, def.Glow, def.Accent.Lifetime / spec.Lifetime, nil, nil, true, 0.85)
	end
	-- 3) talajcsík (vízszintes)
	st.Floor = ribbon(Vector3.new(-1.3, -2.85, 0.4), Vector3.new(1.3, -2.85, 0.4), def.Glow, 1.2, 0.55, 0.1, false, 0.8)
	if st.FlatOff then
		st.FlatOff[st.Floor] = true
		local keep = {}
		for _, r in ipairs(st.Ribbons) do
			if not st.FlatOff[r] then
				table.insert(keep, r)
			end
		end
		st.Ribbons = keep
	end
	-- A kísérő fények rövid csíkot húznak, így a játékos körül fonat marad.
	for i = 1, def.Orbit.Count do
		local color = Trails.OrbitColor(def, i)
		local strand = ribbon(Vector3.zero, Vector3.zero, def.Glow, 0.9, 0.13, 0, true, 0.6)
		strand.Color = ColorSequence.new(color)
		local orb = part({
			Name = "STXTrailOrb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * def.Orbit.Size,
			Position = root.Position,
			Color = color,
			Transparency = 1,
		})
		table.insert(st.Objs, orb)
		table.insert(st.Satellites, { Orb = orb, Strand = strand })
	end
	-- 4) részecskék
	local fx = att(Vector3.new(0, -1.8, 0.9))
	local function emitter(tex, rgb, size, lifeS, accel, speed, spin, light)
		local e = Instance.new("ParticleEmitter")
		e.Name = "STXTrail"
		e.Texture = tex
		e.Color = ColorSequence.new(Color3.fromRGB(rgb[1], rgb[2], rgb[3]))
		e.LightEmission = light or 1
		e.LightInfluence = 0
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size), NumberSequenceKeypoint.new(0.3, size * 1.1), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = nseq(0.1, 1)
		e.Lifetime = NumberRange.new(lifeS * 0.6, lifeS)
		e.Speed = NumberRange.new(speed * 0.4, speed)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Acceleration = accel
		e.Drag = 2
		e.Rate = 0
		if spin then
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-180, 180)
		end
		e.Parent = fx
		table.insert(st.Objs, e)
		return e
	end
	local P = def.Particle
	local main = emitter(P.Tex, P.Color, P.Size, math.min(P.Life, 0.75), Vector3.new(0, P.Tex == Trails.Tex.Fire and 6 or 1.5, 0), 3, P.Spin)
	if skin and skin.Flipbook then
		main.Texture = skin.Flipbook
		main.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		main.FlipbookMode = Enum.ParticleFlipbookMode.Loop
		main.FlipbookFramerate = NumberRange.new(24)
		main.Color = ColorSequence.new(Color3.fromRGB(skin.FlipColor[1], skin.FlipColor[2], skin.FlipColor[3]))
		main.LightEmission = skin.FlipEmission
		main.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, skin.FlipSize), NumberSequenceKeypoint.new(0.7, skin.FlipSize), NumberSequenceKeypoint.new(1, 0) })
	end
	table.insert(st.Emitters, { E = main, Base = P.Rate })
	if def.Embers then
		table.insert(st.Emitters, { E = emitter(Trails.Tex.Spark, def.Embers, 0.35, 0.7, Vector3.new(0, -14, 0), 9, true), Base = P.Rate * 0.6 })
	end
	if def.Smoke then
		table.insert(st.Emitters, { E = emitter(Trails.Tex.Smoke, def.Smoke, 1.2, 0.8, Vector3.new(0, 3, 0), 1.5, true, 0), Base = 8 })
	end
	if def.Step.Count > 0 then
		st.Foot = att(Vector3.new(0, -2.5, 0.15))
		st.Burst = emitter(Trails.Tex[def.Step.Texture], def.Light, 0.65, 0.65, Vector3.new(0, def.Step.Lift, 0), 7, true)
		st.Burst.Parent = st.Foot
	end
	-- 5) fény
	local L = Instance.new("PointLight")
	L.Name = "STXTrail"
	L.Color = Color3.fromRGB(def.Light[1], def.Light[2], def.Light[3])
	L.Range = 12
	L.Brightness = 0
	L.Shadows = false
	L.Parent = root
	table.insert(st.Objs, L)
	st.Light = L
	st.Root = root
	return st
end

local function hueSeq(h, s, v)
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(h % 1, s, v)),
		ColorSequenceKeypoint.new(0.5, Color3.fromHSV((h + 0.18) % 1, s, v)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV((h + 0.36) % 1, s, v)),
	})
end

local function syncTrails()
	local seen = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		seen[plr] = true
		local id = plr:GetAttribute("Trail")
		local def = id and Trails.ById[id]
		local char = plr.Character
		local st = trailOf[plr]
		if st and (st.Id ~= id or st.Char ~= char or not (st.Root and st.Root.Parent)) then
			clearTrail(st)
			trailOf[plr] = nil
			st = nil
		end
		if not st and def and char then
			local built = buildTrail(char, def)
			if built then
				built.Id, built.Char = id, char
				trailOf[plr] = built
			end
		end
	end
	for plr, st in pairs(trailOf) do
		if not seen[plr] then
			clearTrail(st)
			trailOf[plr] = nil
		end
	end
end

task.spawn(function()
	while true do
		local ok, err = pcall(syncTrails)
		if not ok then
			warn("[STXv2] trails", err)
		end
		task.wait(0.5)
	end
end)

local elapsed, pending = 0, 0
RunService.RenderStepped:Connect(function(dt)
	pending += dt
	if pending < 1 / 30 then
		return
	end
	dt, pending = math.min(pending, 0.1), 0
	elapsed += dt
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	for plr, st in pairs(trailOf) do
		local root, def = st.Root, st.Def
		if not root.Parent then
			continue
		end
		local distance = (root.Position - camera.CFrame.Position).Magnitude
		local visible = distance <= 250
		if visible ~= st.Visible then
			st.Visible = visible
			st.Light.Enabled = visible
			for _, entry in ipairs(st.Emitters) do
				entry.E.Enabled = visible
				if not visible then entry.E:Clear() end
			end
			if not visible then
				for _, ribbon in ipairs(st.Ribbons) do
					ribbon.Enabled = false
					ribbon:Clear()
				end
				for _, item in ipairs(st.Satellites) do item.Orb.Transparency = 1 end
				if st.Rope then updateRope(st, dt, false, false) end
				if st.Burst then st.Burst:Clear() end
				st.Stride = 0
			end
		end
		if not visible then continue end

		local velocity = root.AssemblyLinearVelocity
		local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
		local moving = speed > 3
		local k = math.clamp(speed / 28, 0, 1.8)
		local density = plr ~= player and distance > 120 and 0.25 or 1
		st.Phase = (st.Phase + dt * def.Orbit.Speed * (0.65 + k)) % (2 * math.pi)
		local pulse = math.sin(elapsed * (def.Smoke and 16 or 4) + st.Phase)
		local spec = def.Ribbon
		local width = spec.Width * (1 + k * 0.45) + pulse * 0.05
		local center = Vector3.new(0, -1.5, 0.65)
		local spread = Vector3.yAxis * width
		st.Sway = ((st.Sway or 0) + dt * spec.Frequency) % (2 * math.pi)
		local wave = Vector3.new(math.cos(st.Sway), math.sin(st.Sway), 0) * spec.Sway
		local coreK = def.Skin and 0.9 or 0.5
		st.Core.Attachment0.Position = center + wave + spread * coreK
		st.Core.Attachment1.Position = center + wave - spread * coreK
		st.Glow.Attachment0.Position = center + wave + spread * 1.3
		st.Glow.Attachment1.Position = center + wave - spread * 1.3
		if st.Accent then
			local a = def.Accent
			local mid = center + Vector3.yAxis * a.Offset - wave
			local edge = Vector3.yAxis * a.Width * (1 + k * 0.45) * 0.5
			st.Accent.Attachment0.Position = mid + edge
			st.Accent.Attachment1.Position = mid - edge
		end
		for i, item in ipairs(st.Satellites) do
			local pos = center + Trails.OrbitOffset(def, i, st.Phase)
			local edge = spread * def.Orbit.Width * 0.5
			item.Strand.Attachment0.Position = pos + edge
			item.Strand.Attachment1.Position = pos - edge
			item.Orb.Position = root.CFrame:PointToWorldSpace(pos)
			item.Orb.Transparency = 0.08
		end
		for _, ribbon in ipairs(st.Ribbons) do ribbon.Enabled = moving end
		-- megállás után a maradék csík gyorsan tűnjön el (ne lógjon a végén sokáig)
		if moving then
			st.StopAt = nil
		elseif st.WasMoving then
			st.StopAt = elapsed
		elseif st.StopAt and elapsed - st.StopAt > 0.2 then
			st.StopAt = nil
			for _, ribbon in ipairs(st.Ribbons) do ribbon:Clear() end
		end
		st.WasMoving = moving
		if st.Rope then updateRope(st, dt, moving, true) end
		for _, entry in ipairs(st.Emitters) do
			entry.E.Rate = moving and entry.Base * (0.35 + k) * density or 0
		end
		st.Light.Brightness = moving and (0.55 + k * 0.65 + pulse * 0.15) or 0.22
		if st.Burst and moving and st.Humanoid and st.Humanoid.FloorMaterial ~= Enum.Material.Air then
			st.Stride += math.min(speed, 65) * dt
			if st.Stride >= 5 then
				st.Stride %= 5
				st.Side *= -1
				st.Foot.Position = Vector3.new(st.Side * 0.55, -2.5, 0.15)
				st.Burst:Emit(math.max(1, math.floor(def.Step.Count * density)))
			end
		else
			st.Stride = 0
		end
		if def.Hue and elapsed >= (st.NextHue or 0) then
			st.NextHue = elapsed + 0.1
			local h = def.Id == "Aurora" and (0.53 + 0.11 * math.sin(elapsed)) or elapsed * 0.13
			st.Glow.Color = hueSeq(h, 0.75, 1)
			st.Core.Color = hueSeq(h + 0.05, 0.35, 1)
			st.Floor.Color = st.Glow.Color
			if st.Accent then st.Accent.Color = hueSeq(h + 0.4, 0.8, 1) end
			st.Light.Color = Color3.fromHSV(h % 1, 0.6, 1)
		end
	end
	if #ropeMoves > 0 then
		workspace:BulkMoveTo(ropeMoves, ropeCFs, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(ropeMoves)
		table.clear(ropeCFs)
	end
end)


-- Kapu-égősorok (Codex-modellek, LightGroup = 1..3): a csoportok felváltva világítanak (futófény)
-- Streaming mellett az égők jönnek-mennek: halmazokban tartjuk őket (DescendantAdded / DescendantRemoving)
task.spawn(function()
	local world = workspace:WaitForChild("STXv2World", 60)
	if not world then
		return
	end
	local groups = { {}, {}, {} } -- part -> true
	local function add(d)
		local n = d:IsA("BasePart") and d:GetAttribute("LightGroup")
		if n and groups[n] then
			groups[n][d] = true
		end
	end
	for _, d in ipairs(world:GetDescendants()) do
		add(d)
	end
	world.DescendantAdded:Connect(add)
	world.DescendantRemoving:Connect(function(d)
		for _, g in ipairs(groups) do
			g[d] = nil
		end
	end)
	local step = 0
	while true do
		step = step % 3 + 1
		for i, g in ipairs(groups) do
			local on = i == step
			for b in pairs(g) do
				b.Transparency = on and 0 or 0.55
				local l = b:FindFirstChildOfClass("PointLight")
				if l then
					l.Enabled = on
				end
			end
		end
		task.wait(0.45)
	end
end)

-- Biom-érmék: a szerver a helyüket teszi közzé (Public "CoinSpots"), itt helyben készülnek és forognak.
local coinFolder = Instance.new("Folder")
coinFolder.Name = "STXv2_Coins"
coinFolder.Parent = workspace
local coinList = {} -- [id] = { Pos, Body, Face, Hidden }
local COIN_GOLD, COIN_FACE = Color3.fromRGB(255, 196, 45), Color3.fromRGB(255, 236, 140)

local function buildCoins(json: string?)
	coinFolder:ClearAllChildren()
	table.clear(coinList)
	local ok, list = pcall(game:GetService("HttpService").JSONDecode, game:GetService("HttpService"), json or "[]")
	if not ok then
		return
	end
	for i, t in ipairs(list) do
		local pos = Vector3.new(t[1], t[2], t[3])
		local body = part({ Name = "Coin", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.7, 3.6, 3.6), Color = COIN_GOLD, Material = Enum.Material.SmoothPlastic, CFrame = CFrame.new(pos), Parent = coinFolder })
		local face = part({ Name = "Face", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.85, 2.5, 2.5), Color = COIN_FACE, Material = Enum.Material.Neon, CFrame = CFrame.new(pos), Parent = coinFolder })
		coinList[i] = { Pos = pos, Body = body, Face = face }
	end
end

function FX.HideCoin(id, seconds: number)
	local c = coinList[id]
	if not c then
		return
	end
	c.Hidden = true
	c.Body.Parent, c.Face.Parent = nil, nil
	task.delay(seconds, function()
		if coinList[id] == c then
			c.Hidden = false
			c.Body.Parent, c.Face.Parent = coinFolder, coinFolder
		end
	end)
end

local Public = Shared:WaitForChild("Public")
buildCoins(Public:GetAttribute("CoinSpots"))
Public:GetAttributeChangedSignal("CoinSpots"):Connect(function()
	buildCoins(Public:GetAttribute("CoinSpots"))
end)

-- forgatás + lebegés, csak a kamera közelében (BulkMoveTo: egy hívás a látható érmékre)
RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam or next(coinList) == nil then
		return
	end
	local cp, t = cam.CFrame.Position, os.clock()
	local parts, cfs = {}, {}
	for i, c in pairs(coinList) do
		if not c.Hidden and math.abs(c.Pos.Z - cp.Z) < 350 then
			local cf = CFrame.new(c.Pos + Vector3.new(0, math.sin(t * 2 + i) * 0.4, 0)) * CFrame.Angles(0, t * 2.5 + i, 0)
			table.insert(parts, c.Body)
			table.insert(cfs, cf)
			table.insert(parts, c.Face)
			table.insert(cfs, cf)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)

return FX
