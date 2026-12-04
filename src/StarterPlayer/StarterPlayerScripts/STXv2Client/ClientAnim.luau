--!nonstrict
-- Steal The XMas v2 – kliensoldali, procedurális animációk (csak kinézet, nem replikálódik):
--   Anim = "Walk"  (őrök, minibossok, Krampus, minionok): futásidejű rig (Rig.luau), a tényleges
--                  elmozdulásból mért sebességgel hajtott járás/futás, légzés, támadás-pózok
--   Anim = "Pet"   (petek a karámban): ugyanaz a rig, kis séta a helyén, ugrás, farokcsóválás, pislogás
--   Anim = "Egg"   (tojások fészken / karámban): időnkénti ringatózás
--   BeltAnchor     (futópadok): mozgó szalagcsíkok, gyorsabban ha valaki fut rajta
--
-- Minden animált modellről helyi (nem replikált) másolat készül (makeVisual), az eredeti helyben láthatatlan.
-- Ok: a place szerver-autoritású (Workspace.AuthorityMode = Server), a szerver-oldali részek helyi
-- módosítását (Weld.C0, BulkMoveTo, PivotTo) a motor felülírja – így korábban semmi sem mozgott.
-- Walk modellek: a nyugalmi pózt a szerver AnimWeld-jeiből olvassuk (Root-tér), a másolat részeit
-- képkockánként BulkMoveTo-val rakjuk: világ = Root.CFrame * testpóz * ízület * forgatás * inverz.
-- Egyetlen mesh-ből álló modellek (Krampus, Yeti, Golem, Brute, Nutcracker, G2, G4, G5) nem csontozhatók
-- kódból: ezek egész-test mozgást kapnak (dobbantó lépés, billegés, előredőlés, sima fordulás,
-- légzés / nyúlás-összenyomás a Size skálázásával, támadás-felhúzás és kirohanás).
--
-- Szerver-attribútumok a modellen (Npc.luau állítja):
--   Attack      = workspace:GetServerTimeNow() a felhúzás kezdetén
--   AttackKind  = "Slam" | "Lunge" | "Pounce" | "Roar" | "Summon" | "Alert" ...
--   AttackWind  = felhúzás (telegraph) hossza másodpercben
--   State       = őröknél "Idle" | "Chase" | "Return"
--
-- Teljesítmény: 250 studon túl nincs animáció, 120 studon túl fél képkocka-ráta; képkockánként nincs
-- tábla- vagy closure-foglalás (közös, újrahasznált paramétertábla és kimeneti tömbök).
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Rig = require(script.Parent:WaitForChild("Rig"))

local Anim = {}
local player = Players.LocalPlayer

local walkers = {} -- model -> state
local statics = {} -- model -> state
local belts = {} -- anchor -> state
local pets = {} -- model -> state

local CULL = 250 -- ennél távolabb nem animálunk
local NEAR = 120 -- ennél távolabb fél rátával

local TAU = math.pi * 2
local rad, sin, cos, abs, max, min, sqrt, floor = math.rad, math.sin, math.cos, math.abs, math.max, math.min, math.sqrt, math.floor
local clamp, atan2 = math.clamp, math.atan2

local frameN = 0

-- Helyi látvány-másolatok ---------------------------------------------------------------------------------------
-- A place Workspace.AuthorityMode = Server: ilyenkor a szerver felülírja a kliens helyi módosításait a
-- szerver-oldali részeken (Weld.C0, BulkMoveTo, PivotTo) – ezért korábban semmi nem mozgott.
-- Megoldás: minden animált modellről helyi (nem replikált) másolat készül, az eredeti helyben láthatatlan
-- (LocalTransparencyModifier), és a másolatot mozgatjuk. Távolról (cull) visszaáll az eredeti.
local visFolder = Instance.new("Folder")
visFolder.Name = "STXv2_LocalAnim"
visFolder.Parent = workspace

local STRIP = { "JointInstance", "Constraint", "BillboardGui", "SurfaceGui", "ProximityPrompt", "BaseScript", "ParticleEmitter", "Sound", "Light" }
local function makeVisual(m: Model)
	local was = m.Archivable
	m.Archivable = true
	local ok, vis = pcall(m.Clone, m)
	m.Archivable = was
	if not ok or not vis then
		return nil
	end
	local orig, copy = m:GetDescendants(), vis:GetDescendants()
	if #orig ~= #copy then
		vis:Destroy()
		return nil
	end
	local map, back = {}, {}
	for i, d in ipairs(orig) do
		local c = copy[i]
		if c.ClassName ~= d.ClassName or c.Name ~= d.Name then
			vis:Destroy()
			return nil
		end
		if d:IsA("BasePart") then
			map[d], back[c] = c, d
			c.Anchored = true
			c.CanCollide = false
			c.CanQuery = false
			c.CanTouch = false
		end
	end
	for _, c in ipairs(copy) do
		for _, cls in ipairs(STRIP) do
			if c.Parent and c:IsA(cls) then
				c:Destroy()
				break
			end
		end
	end
	for k in pairs(vis:GetAttributes()) do
		vis:SetAttribute(k, nil) -- a scan ne vegye fel újra
	end
	vis.Name = m.Name .. "_Vis"
	return vis, map, back
end

-- látható-e a helyi másolat (true) vagy az eredeti (false)
local function showVisual(st, on: boolean)
	if st.Shown == on or not st.Vis then
		return
	end
	st.Shown = on
	st.Vis.Parent = on and visFolder or nil
	for o in pairs(st.Map) do
		if o.Parent then
			o.LocalTransparencyModifier = on and 1 or 0
		end
	end
end

local function dropVisual(st)
	if st.Vis then
		showVisual(st, false)
		st.Vis:Destroy()
		st.Vis = nil
	end
end

local function camPos()
	local cam = workspace.CurrentCamera
	return cam and cam.CFrame.Position or Vector3.zero
end

local function wrap(a: number): number
	return (a + math.pi) % TAU - math.pi
end

local function smooth01(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function lowerName(s: string): string
	return string.lower(s)
end

-- Rugó: összenyomás (+) / nyúlás (-) ------------------------------------------------------------------
local function kick(st, imp: number)
	st.SqV += imp * 16
end

local function spring(st, dt: number)
	dt = min(dt, 0.05)
	st.SqV += (-st.Sq * 180 - st.SqV * 14) * dt
	st.Sq = clamp(st.Sq + st.SqV * dt, -0.35, 0.45)
end

-- Pislogás (Eye* részek) ---------------------------------------------------------------------------------
local function blink(st, t: number)
	local eyes = st.Rig.Eyes
	if #eyes == 0 then
		return
	end
	if t >= st.BlinkAt then
		st.BlinkAt = t + 2.5 + math.random() * 4
		st.BlinkEnd = t + 0.12
		for _, e in ipairs(eyes) do
			e.P.Size = Vector3.new(e.Size.X, e.Size.Y * 0.15, e.Size.Z)
		end
	elseif st.BlinkEnd and t >= st.BlinkEnd then
		st.BlinkEnd = nil
		for _, e in ipairs(eyes) do
			e.P.Size = e.Size
		end
	end
end

-- Rig-pózolás -------------------------------------------------------------------------------------------
-- Kimenet: hegesztett modellnél Weld.C0, rögzített (Anchored) petnél BulkMoveTo tömbök.
local outParts, outCFs = {}, {}
local nOut = 0

local function emit(st, e, C: CFrame)
	if st.Anchored then
		nOut += 1
		outParts[nOut] = e.P
		outCFs[nOut] = st.World * C * e.Inv
	else
		local w = e.W
		if w then
			w.C0 = C
		end
	end
end

-- ky: függőleges összenyomás (az ízületek magasságát skálázza a talajhoz képest)
local function poseGroup(st, g, C: CFrame, ky: number)
	if ky ~= 1 then
		C = CFrame.new(0, C.Y * (ky - 1), 0) * C
	end
	local parts = g.Parts
	for i = 1, #parts do
		emit(st, parts[i], C)
	end
end

-- közös, újrahasznált paramétertábla (nincs foglalás képkockánként)
local PP = {
	Ky = 1,
	T = 0,
	Ph = 0,
	LegAmp = 0,
	Lift = 0,
	LegDrop = 0,
	LegComp = 0,
	ArmAmp = 0,
	HeadPitch = 0,
	HeadYaw = 0,
	HeadRoll = 0,
	EarWig = 0,
	WagHz = 4,
	WagAmp = 0,
	TailLift = 0,
	Flap = 0,
	WingPitch = 0,
}

-- body: a test póza a Root (pet: az alap) terében
local function poseRig(st, rig, body: CFrame)
	local P = PP
	local ky = P.Ky
	if rig.Body then
		poseGroup(st, rig.Body, body * rig.Body.JCF, ky)
	end
	local headPose = body
	local h = rig.Head
	if h then
		-- darabolt mesh-eknél (külön vágott fej) a nagy fejforgatás kinyitja a nyakat: Flex + Lim korlátoz
		local fx, lim = h.Flex or 1, h.Lim or 10
		local C = body * h.JCF * CFrame.fromEulerAnglesYXZ(math.clamp(P.HeadPitch * fx, -lim, lim), math.clamp(P.HeadYaw * fx, -lim, lim), math.clamp(P.HeadRoll * fx, -lim, lim))
		poseGroup(st, h, C, ky)
		headPose = C * h.NegJ
	end
	local t, s = P.T, st.Seed
	for _, g in ipairs(rig.Ears) do
		-- fülrezzenés: ritka, gyors csapás + járás közbeni lötyögés
		local tw = max(0, sin(t * 1.7 + s + g.Side * 1.3)) ^ 8 * rad(25) + P.EarWig * sin(P.Ph * 2 + g.Side)
		poseGroup(st, g, (g.OnHead and headPose or body) * g.JCF * CFrame.Angles(0, 0, -g.Side * tw), ky)
	end
	for _, g in ipairs(rig.Legs) do
		local lp = P.Ph + g.Phase
		local swing = sin(lp) * P.LegAmp + P.LegComp
		local lift = max(0, cos(lp)) * P.Lift -- előrelendülő láb felemelve
		poseGroup(st, g, body * CFrame.new(0, lift - P.LegDrop, 0) * g.JCF * CFrame.Angles(swing, 0, 0), ky)
	end
	for _, g in ipairs(rig.Arms) do
		poseGroup(st, g, body * g.JCF * CFrame.Angles(sin(P.Ph + g.Phase) * P.ArmAmp + P.LegComp, 0, 0), ky)
	end
	for i, g in ipairs(rig.Tails) do
		local wag = sin(t * P.WagHz + s + i) * P.WagAmp
		local R = g.Vertical and CFrame.Angles(P.TailLift * 0.3, 0, wag) or CFrame.Angles(P.TailLift, wag, 0)
		poseGroup(st, g, body * g.JCF * R, ky)
	end
	for _, g in ipairs(rig.Wings) do
		poseGroup(st, g, body * g.JCF * CFrame.Angles(P.WingPitch, 0, g.Side * P.Flap), ky)
	end
end

-- Támadás-pózok ------------------------------------------------------------------------------------------
-- W = felhúzás vége, S = csapás; { emelkedés (H), bólintás (rad, + = orr fel), kitörés (H, + = hátra), fej (rad) }
local ATK = {
	Slam = { W = { 0.12, rad(16), 0.04, rad(12) }, S = { -0.05, -rad(14), -0.10, -rad(10) }, Kick = 0.35 },
	Lunge = { W = { -0.06, -rad(4), 0.10, -rad(8) }, S = { 0.02, -rad(10), -0.35, -rad(4) }, Kick = 0.12 },
	Pounce = { W = { -0.08, -rad(6), 0.08, -rad(6) }, S = { 0.10, -rad(12), -0.45, rad(4) }, Kick = 0.15 },
	Roar = { W = { 0.05, rad(12), 0.05, rad(28) }, S = { 0.03, rad(8), 0, rad(30) }, Kick = 0.08, Shake = true, Hold = 0.5 },
}
ATK.Summon = ATK.Slam
ATK.Stomp = ATK.Slam
ATK.Alert = ATK.Roar
ATK.Volley = ATK.Roar
local STRIKE, RECOVER = 0.22, 0.7

local function attackPose(st, now: number)
	local at = st.AtkAt
	if type(at) ~= "number" then
		return 0, 0, 0, 0, 0
	end
	local def = ATK[st.AtkKind] or ATK.Slam
	local wind = max(0.12, tonumber(st.AtkWind) or 0)
	local hold = def.Hold or 0
	local a = now - at
	if a < -0.25 or a > wind + STRIKE + hold + RECOVER then
		return 0, 0, 0, 0, 0
	end
	local wW, wS, shake = 0, 0, 0
	if a < wind then
		local k = a / wind
		wW = smooth01(k)
		if k > 0.6 then
			shake = sin(a * 50) * rad(1.5) * k -- remegés a kirobbanás előtt
		end
	else
		if st.AtkDone ~= at then
			st.AtkDone = at
			kick(st, def.Kick)
		end
		local b = a - wind
		if b < STRIKE then
			local k = 1 - (1 - b / STRIKE) ^ 2
			wW, wS = 1 - k, k
		elseif b < STRIKE + hold then
			wS = 1
		else
			wS = 1 - smooth01((b - STRIKE - hold) / RECOVER)
		end
		if def.Shake then
			shake = sin(a * 38) * rad(5) * wS
		end
	end
	local W, S = def.W, def.S
	return W[1] * wW + S[1] * wS, W[2] * wW + S[2] * wS, W[3] * wW + S[3] * wS, W[4] * wW + S[4] * wS, shake
end

-- Egyetlen mesh-ből álló modellek profiljai -----------------------------------------------------------------
-- Gait: Stomp (nehéz dobbantás), March (merev menetelés), Hop (rugós ugrálás), Bird (suhanás + csipegetés)
-- Stride: lépéshossz a magasság arányában; Bob/Roll/Sway/Pitch: amplitúdók; StepSq: lépésenkénti összenyomás;
-- Breath/BreathHz: légzés-skála; Turn: fordulás-simítás (1/s, kisebb = nehezebb test)
-- GAIN: az eredeti amplitúdók túl visszafogottak voltak (játékban "nem animál" hatás) → erősebb, rajzfilmesebb mozgás
local GAIN = { Bob = 2.2, Roll = 2.0, Sway = 1.7, Pitch = 1.4, StepSq = 1.8, Breath = 2.2 }
local function prof(g, stride, minHz, maxHz, bob, bobPow, roll, sway, pitch, stepSq, breath, breathHz, turn)
	return {
		Gait = g,
		Stride = stride,
		MinHz = minHz,
		MaxHz = maxHz,
		Bob = bob * GAIN.Bob,
		BobPow = bobPow,
		Roll = rad(roll * GAIN.Roll),
		Sway = rad(sway * GAIN.Sway),
		Pitch = rad(pitch * GAIN.Pitch),
		StepSq = stepSq * GAIN.StepSq,
		Breath = breath * GAIN.Breath,
		BreathHz = breathHz,
		Turn = turn,
	}
end
local MONO = {
	krampus = prof("Stomp", 0.5, 0.5, 1.3, 0.05, 0.6, 6, 5, 8, 0.08, 0.025, 0.25, 3.5),
	yeti = prof("Stomp", 0.5, 0.6, 1.6, 0.06, 0.8, 6, 4, 9, 0.07, 0.03, 0.33, 5),
	golem = prof("Stomp", 0.45, 0.45, 1.0, 0.035, 0.5, 7, 2, 5, 0.09, 0.012, 0.18, 2.8),
	brute = prof("Stomp", 0.5, 0.55, 1.5, 0.05, 0.6, 6, 6, 10, 0.08, 0.028, 0.35, 4.5),
	nutcracker = prof("March", 0.35, 0.8, 2.2, 0.03, 1.5, 3.5, 3, 3, 0.03, 0.01, 0.4, 9),
	g4 = prof("March", 0.35, 0.8, 2.4, 0.035, 1.5, 4, 3, 4, 0.035, 0.012, 0.45, 8),
	g2 = prof("Hop", 0.8, 0.9, 2.0, 0.14, 1, 3, 6, 6, 0.16, 0.035, 0.5, 7),
	g5 = prof("Bird", 0.6, 1, 3, 0.02, 1, 4, 2, 10, 0.04, 0.02, 0.6, 6),
}
local MONO_DEFAULT = prof("Stomp", 0.5, 0.6, 1.6, 0.045, 0.7, 5, 4, 7, 0.06, 0.022, 0.3, 5)

-- Járók (Anim = "Walk") ----------------------------------------------------------------------------------------
local restOf = setmetatable({}, { __mode = "k" }) -- AnimWeld -> eredeti (szerveroldali) nyugalmi CFrame

local function collectWelds(m: Model, root: BasePart)
	local welds, n, parts = {}, 0, 0
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Weld") and d.Name == "AnimWeld" and d.Part0 == root and d.Part1 then
			welds[d.Part1] = d
			n += 1
			if not restOf[d] then
				restOf[d] = d.C0 * d.C1:Inverse()
			end
		elseif d:IsA("BasePart") and d ~= root then
			parts += 1
		end
	end
	return welds, n, parts
end

local function restoreSizes(st)
	local rig = st.Rig
	if rig then
		for _, e in ipairs(rig.All) do
			if e.P.Parent then
				e.P.Size = e.Size
			end
		end
	end
end

local function buildWalkerRig(st): boolean
	local m, root = st.Model, st.Root
	local welds, n = collectWelds(m, root)
	if n == 0 then
		return false
	end
	-- helyi másolat: ezt animáljuk (a szerver-oldali eredeti helyben láthatatlan)
	dropVisual(st)
	local vis, map, back = makeVisual(m)
	if not vis then
		return false
	end
	local rig = Rig.Build(vis, map[root] or vis.PrimaryPart, function(p)
		local o = back[p]
		local w = o and welds[o]
		return w and restOf[w] or nil
	end)
	if not rig then
		vis:Destroy()
		return false
	end
	st.Vis, st.Map, st.Shown = vis, map, nil
	st.Anchored = true -- a kimenet BulkMoveTo a másolat részeire (emit)
	st.World = root.CFrame
	showVisual(st, true)
	st.Rig = rig
	st.H = rig.H
	st.Prof = rig.Mono and (MONO[lowerName(m.Name)] or MONO_DEFAULT) or nil
	st.LKy, st.LKh = 1, 1
	return true
end

local function dropWalker(m, st)
	walkers[m] = nil
	dropVisual(st)
	for _, c in ipairs(st.Conns) do
		c:Disconnect()
	end
end

local function addWalker(m: Model, tries: number?)
	if walkers[m] or not m.Parent then
		return
	end
	local n0 = tries or 0
	local function retry()
		if n0 < 8 then
			task.delay(0.5, addWalker, m, n0 + 1)
		end
	end
	local root = m.PrimaryPart or m:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then
		return retry()
	end
	local _, n, parts = collectWelds(m, root)
	-- streaming: még nem érkezett meg minden rész / weld → később újra
	if n == 0 or (n < parts and n0 < 8) then
		return retry()
	end
	local st = {
		Model = m,
		Root = root,
		Anchored = false,
		Phase = math.random() * 6,
		Hz = 1,
		Blend = 0,
		Vel = Vector3.zero,
		LastPos = root.Position,
		VY = 0,
		VisYaw = nil,
		YawRate = 0,
		LookYaw = 0,
		LookPitch = 0,
		Sq = 0,
		SqV = 0,
		LKy = 1,
		LKh = 1,
		StepIdx = 0,
		Seed = math.random() * 10,
		Odd = math.random(0, 1),
		Acc = 0,
		BlinkAt = os.clock() + 1 + math.random() * 3,
		Conns = {},
		State = m:GetAttribute("State"),
	}
	if not buildWalkerRig(st) then
		return retry()
	end
	walkers[m] = st
	local function readAtk()
		st.AtkKind = m:GetAttribute("AttackKind") or "Slam"
		st.AtkWind = m:GetAttribute("AttackWind") or 0.5
		st.AtkAt = m:GetAttribute("Attack")
	end
	readAtk()
	table.insert(st.Conns, m:GetAttributeChangedSignal("Attack"):Connect(readAtk))
	table.insert(st.Conns, m:GetAttributeChangedSignal("State"):Connect(function()
		st.State = m:GetAttribute("State")
	end))
	-- később érkező részek (streaming): a rig újraépítése
	table.insert(st.Conns, m.DescendantAdded:Connect(function(d)
		if d:IsA("Weld") and d.Name == "AnimWeld" and not st.Rebuild then
			st.Rebuild = true
			task.delay(0.3, function()
				st.Rebuild = false
				if walkers[m] == st and m.Parent then
					restoreSizes(st)
					buildWalkerRig(st)
				end
			end)
		end
	end))
end

-- egyetlen mesh: egész-test mozgás
local function stepMono(st, dt, t, speed, fwd, B, off, bank, lean, br, rise, apitch, lunge, ahead, shake, near)
	local rig, pf, H = st.Rig, st.Prof, st.H
	local gait = pf.Gait
	local hz = clamp(speed / (2 * H * pf.Stride), pf.MinHz, pf.MaxHz)
	st.Hz += (hz - st.Hz) * min(1, dt * 4)
	if B > 0.02 then
		st.Phase += TAU * st.Hz * dt
	end
	local ph = st.Phase
	local s = abs(sin(ph))
	-- talp-leérkezés (fél ciklusonként): enyhe összenyomódás
	local idx = floor(ph / math.pi)
	if idx ~= st.StepIdx then
		st.StepIdx = idx
		if B > 0.35 then
			kick(st, pf.StepSq * B)
		end
	end
	local idle = 1 - B
	local bob, pitch, roll, sway, stretch = 0, 0, 0, 0, 0
	if gait == "Hop" then
		bob = s * H * pf.Bob * B
		stretch = s * 0.08 * B -- levegőben megnyúlik
		pitch = -pf.Pitch * B + cos(2 * ph) * rad(4) * B
		roll = sin(ph) * pf.Roll * B
		sway = sin(ph) * pf.Sway * B
	elseif gait == "Bird" then
		local flap = sin(t * TAU * 3.2)
		bob = (H * 0.1 + flap * H * 0.02) * B
		pitch = -pf.Pitch * B + flap * rad(2) * B
		roll = sin(t * 1.3 + st.Seed) * rad(3) * B
		stretch = flap * 0.02 * B
		-- állva: időnkénti csipegetés
		local cyc = (t + st.Seed) % 4.5
		if cyc < 0.6 then
			pitch -= sin(cyc / 0.6 * math.pi) * rad(16) * idle
		end
	else -- Stomp / March
		bob = s ^ pf.BobPow * H * pf.Bob * B -- gyors emelkedés, kemény leérkezés
		roll = sin(ph) * pf.Roll * B -- súlypont-áthelyezés oldalra
		sway = sin(ph) * pf.Sway * B -- vállak elfordulása
		pitch = -pf.Pitch * B * clamp(0.5 + fwd / (H * 2), 0.5, 1.2) + sin(2 * ph) * rad(1.2) * B
	end
	-- állva: lassú súlypont-áthelyezés, körbenézés
	roll += sin(t * 0.5 + st.Seed) * rad(1.2) * idle
	sway += sin(t * 0.3 + st.Seed * 1.7) * rad(5) * idle
	if gait == "March" then
		roll += ((floor(t * 1.5 + st.Seed) % 2) * 2 - 1) * rad(0.8) * idle -- óramű tik-tak
	end
	pitch += apitch + ahead * 0.35 + br * rad(0.8) * idle
	roll += bank * (gait == "Bird" and 2 or 1) + lean * B
	-- légzés / nyúlás / összenyomás: Size skálázás (csak közelről, küszöbbel)
	local breath = br * pf.Breath * (0.4 + 0.6 * idle)
	local sq = st.Sq
	local ky = clamp(1 + breath - sq + stretch, 0.6, 1.4)
	local kh = clamp(1 + breath * 0.45 + sq * 0.5 - stretch * 0.5, 0.75, 1.3)
	if near and (abs(ky - st.LKy) + abs(kh - st.LKh)) > 0.004 then
		st.LKy, st.LKh = ky, kh
		local kh2, ky2 = kh * kh, ky * ky
		for _, e in ipairs(rig.All) do
			local sz = e.Size
			e.P.Size = Vector3.new(
				sz.X * sqrt((1 - e.A1) * kh2 + e.A1 * ky2),
				sz.Y * sqrt((1 - e.A2) * kh2 + e.A2 * ky2),
				sz.Z * sqrt((1 - e.A3) * kh2 + e.A3 * ky2)
			)
		end
	end
	local sc = Vector3.new(st.LKh, st.LKy, st.LKh)
	local pose = rig.PivotCF * CFrame.new(0, bob + rise * H, lunge * H) * CFrame.fromEulerAnglesYXZ(pitch, off + sway + shake, roll)
	local pv = rig.Pivot
	local W = st.World
	for _, e in ipairs(rig.All) do
		nOut += 1
		outParts[nOut] = e.P
		outCFs[nOut] = W * pose * CFrame.new((e.RelPos - pv) * sc) * e.RelRot
	end
end

-- csontozott modell (lábak, fej, farok...): járás / futás
local function stepRigged(st, dt, t, rcf, myPos, speed, fwd, B, off, bank, lean, br, rise, apitch, lunge, ahead, shake)
	local rig, H = st.Rig, st.H
	local hz = clamp(speed / (H * 1.1), 0.8, 3.0) -- lépésfrekvencia a sebességgel nő
	st.Hz += (hz - st.Hz) * min(1, dt * 4)
	if B > 0.01 then
		st.Phase += TAU * st.Hz * dt
	end
	local ph = st.Phase
	local idle = 1 - B
	local amp = B * clamp(speed / (H * 1.2) + 0.45, 0.45, 1)
	local chase = st.State == "Chase"
	local bob = (cos(2 * ph) * 0.5 + 0.5) * H * 0.08 * amp + br * H * 0.016 * idle
	local pitch = -(rad(3) + rad(7) * clamp(fwd / (H * 4), 0, 1)) * B + sin(2 * ph) * rad(1.5) * amp + apitch + br * rad(0.6) * idle
	local roll = bank + lean * B + sin(ph) * rad(rig.Quad and 2 or 5) * amp
	local body = rig.PivotCF
		* CFrame.new(0, bob + (rise - st.Sq * 0.12) * H, lunge * H)
		* CFrame.fromEulerAnglesYXZ(pitch, off + shake, roll)
		* rig.NegPivotCF
	-- fej: körbenézés, a közeli játékos követése, bólintás a lépésekre
	local wantYaw = sin(t * 0.45 + st.Seed) * rad(22) * idle
	local wantPitch = 0
	local head = rig.Head
	if myPos and head then
		local lp = rcf:PointToObjectSpace(myPos) - head.Joint
		if lp.Magnitude < (chase and 140 or 45) then
			local ang = atan2(-lp.X, -lp.Z)
			if abs(ang) < rad(115) then
				wantYaw = clamp(wrap(ang - off), -rad(55), rad(55))
				wantPitch = clamp(atan2(lp.Y, sqrt(lp.X * lp.X + lp.Z * lp.Z)), -rad(25), rad(25))
			end
		end
	end
	local k = min(1, dt * 5)
	st.LookYaw += (wantYaw - st.LookYaw) * k
	st.LookPitch += (wantPitch - st.LookPitch) * k
	local P = PP
	P.Ky = 1 - st.Sq * 0.6
	P.T = t
	P.Ph = ph
	P.LegAmp = rad(34 + 12 * clamp((speed / H - 2) / 3, 0, 1)) * amp
	P.Lift = H * 0.05 * amp
	P.LegDrop = bob * 0.5 -- a talpak a földön maradnak a test rugózása közben
	P.LegComp = -pitch * 0.8 -- a lábak függőlegesek maradnak dőléskor
	P.ArmAmp = rad(42) * amp
	P.HeadYaw = st.LookYaw
	P.HeadPitch = st.LookPitch - cos(2 * ph) * rad(4) * amp + br * rad(2) * idle + ahead + (chase and -rad(8) * B or 0) - pitch * 0.5
	P.HeadRoll = sin(t * 0.5 + st.Seed * 2) * rad(5) * idle
	P.EarWig = rad(8) * amp
	P.WagHz = chase and 14 or (4 + 8 * B)
	P.WagAmp = rad(10) + rad(14) * amp
	P.TailLift = -rad(15) * B + sin(2 * ph - 0.8) * rad(6) * amp
	P.Flap = B > 0.2 and sin(t * TAU * 3) * rad(35) * B or sin(t * 1.5 + st.Seed) * rad(6)
	P.WingPitch = 0
	poseRig(st, rig, body)
	blink(st, t)
end

local function stepWalker(st, dt: number, t: number, now: number, myPos: Vector3?, near: boolean)
	local rcf = st.Root.CFrame
	st.World = rcf
	local pos = rcf.Position
	-- sebesség a képkockák közti elmozdulásból (simítva)
	local dp = pos - st.LastPos
	st.LastPos = pos
	if dp.Magnitude > 80 then
		dp = Vector3.zero -- teleport
	end
	st.Vel += (dp / max(dt, 1 / 240) - st.Vel) * min(1, dt * 10)
	local v = st.Vel
	local lv = rcf:VectorToObjectSpace(v)
	local fwd, side = -lv.Z, lv.X
	local speed = sqrt(lv.X * lv.X + lv.Z * lv.Z)
	-- leérkezés (gyors esés megállása): összenyomódás
	if st.VY < -12 and v.Y > -3 then
		kick(st, min(0.35, -st.VY / 80))
	end
	st.VY = v.Y
	local H = st.H
	local moving = speed > max(1.2, H * 0.08)
	st.Blend += ((moving and 1 or 0) - st.Blend) * min(1, dt * 6)
	local B = st.Blend
	-- fordulás: a látható test simán, kis késéssel fordul a mozgás / cél irányába
	local look = rcf.LookVector
	local yaw = atan2(-look.X, -look.Z)
	local turn = st.Prof and st.Prof.Turn or 8
	local prevVis = st.VisYaw or yaw
	local vis = prevVis + wrap(yaw - prevVis) * min(1, dt * turn)
	local off = clamp(wrap(vis - yaw), -1.1, 1.1)
	vis = yaw + off
	st.VisYaw = vis
	st.YawRate += (wrap(vis - prevVis) / max(dt, 1 / 240) - st.YawRate) * min(1, dt * 5)
	local bank = clamp(st.YawRate * 0.09, -rad(14), rad(14)) * B -- bedőlés a kanyarba
	local lean = -clamp(side / (H * 3), -1, 1) * rad(6) -- dőlés az oldalirányú mozgás felé
	spring(st, dt)
	local rise, apitch, lunge, ahead, shake = attackPose(st, now)
	local pf = st.Prof
	local br = sin(t * TAU * (pf and pf.BreathHz or 0.3) + st.Seed)
	if st.Rig.Mono then
		stepMono(st, dt, t, speed, fwd, B, off, bank, lean, br, rise, apitch, lunge, ahead, shake, near)
	else
		stepRigged(st, dt, t, rcf, myPos, speed, fwd, B, off, bank, lean, br, rise, apitch, lunge, ahead, shake)
	end
end

-- Tojások ----------------------------------------------------------------------------------------------------
local function addStatic(m: Model, kind: string, tries: number?)
	if statics[m] or not m.Parent then
		return
	end
	local root = m.PrimaryPart
	if not root then
		if (tries or 0) < 4 then
			task.delay(1, addStatic, m, kind, (tries or 0) + 1)
		end
		return
	end
	if not root.Anchored then
		return
	end
	local vis, map = makeVisual(m)
	if not vis then
		return
	end
	local st = { Kind = kind, Base = m:GetPivot(), Seed = math.random() * 10, Vis = vis, Map = map }
	statics[m] = st
	showVisual(st, true)
end

local function addBelt(a: BasePart)
	if belts[a] then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "BeltFX"
	local L, W = a.Size.Z, a.Size.X
	-- Codex-modell (Treadmill_*): saját Treads csíkjai vannak; ezeket helyi másolatként léptetjük, az eredetit elrejtjük
	local treads = a.Parent and a.Parent:FindFirstChild("Treads")
	if treads and #treads:GetChildren() > 0 then
		local slats = {}
		for _, t in ipairs(treads:GetChildren()) do
			if t:IsA("BasePart") then
				local s = t:Clone()
				s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch = true, false, false, false
				s.Parent = folder
				t.LocalTransparencyModifier = 1
				t.Transparency = 1
				table.insert(slats, s)
			end
		end
		local y = a.CFrame:PointToObjectSpace(slats[1].Position).Y
		folder.Parent = workspace.CurrentCamera
		belts[a] = { Anchor = a, Folder = folder, Slats = slats, Off = 0, Speed = 3, Y = y }
		return
	end
	local base = Instance.new("Part")
	base.Anchored, base.CanCollide, base.CanQuery, base.CanTouch, base.CastShadow = true, false, false, false, false
	base.Material = Enum.Material.SmoothPlastic
	base.Color = Color3.fromRGB(38, 40, 50)
	base.Size = Vector3.new(W, 0.1, L)
	base.CFrame = a.CFrame
	base.Parent = folder
	local slats = {}
	local N = 7
	for i = 1, N do
		local s = Instance.new("Part")
		s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
		s.Material = Enum.Material.SmoothPlastic
		s.Color = Color3.fromRGB(95, 100, 120)
		s.Size = Vector3.new(W * 0.94, 0.12, 0.22)
		s.Parent = folder
		slats[i] = s
	end
	folder.Parent = workspace.CurrentCamera -- csak helyi
	belts[a] = { Anchor = a, Folder = folder, Slats = slats, Off = 0, Speed = 3 }
end

-- Petek: rig + kis állapotgép ---------------------------------------------------------------------------------
-- Fajta: szárny → "Fly" (bagoly, sárkány), uszony → "Waddle" (pingvin), különben "Walk" (négylábú).
-- Állapotgép: Idle (lélegzés, fejforgatás / a közeli játékos követése, fülrezgés, pislogás)
-- → Walk (kis séta a helyén, átlós lábpárok) → Hop (örömugrás pörgéssel, összenyomás felugráskor és érkezéskor).
-- A Root nem mozog (a szerver azt helyezi át), a látható részeket a kliens rakja (BulkMoveTo).
local function addPet(m: Model, tries: number?)
	if pets[m] or not m.Parent then
		return
	end
	local n0 = tries or 0
	local root = m.PrimaryPart
	local function retry()
		if n0 < 6 then
			task.delay(0.5, addPet, m, n0 + 1)
		end
	end
	if not root then
		return retry()
	end
	if not root.Anchored then
		return
	end
	local base = root.CFrame
	local vis, map, back = makeVisual(m)
	if not vis then
		return retry()
	end
	local rig = Rig.Build(vis, map[root] or vis.PrimaryPart, function(p)
		local o = back[p]
		return o and base:ToObjectSpace(o.CFrame) or nil
	end)
	if not rig or (#rig.All < 2 and n0 < 6) then
		vis:Destroy()
		return retry()
	end
	local fly, flip = false, false
	for _, g in ipairs(rig.Wings) do
		if string.find(g.Name, "flipper", 1, true) then
			flip = true
		else
			fly = true
		end
	end
	pets[m] = {
		Root = root,
		Rig = rig,
		Vis = vis,
		Map = map,
		Anchored = true,
		World = base,
		H = rig.H,
		Kind = fly and "Fly" or (flip and "Waddle" or "Walk"),
		Seed = math.random() * 10,
		State = "Idle",
		Until = os.clock() + 1 + math.random() * 3,
		Pos = Vector3.zero,
		Goal = Vector3.zero,
		Yaw = 0,
		Phase = 0,
		Walk = 0, -- 0..1 járás-keverés
		Air = 0, -- repülők lebegési magassága
		HopT = 0,
		Sq = 0,
		SqV = 0,
		LookYaw = 0,
		LookPitch = 0,
		Odd = math.random(0, 1),
		Acc = 0,
		BlinkAt = os.clock() + 1 + math.random() * 4,
	}
	showVisual(pets[m], true)
end

local function petNextState(st, t)
	local r = math.random()
	if st.State == "Walk" or st.State == "Hop" or r < 0.45 then
		st.State = "Idle"
		st.Until = t + 1.5 + math.random() * 3
	elseif r < 0.85 then
		st.State = "Walk"
		local R = st.H * 0.45
		local a = math.random() * math.pi * 2
		-- ha messze van a helyétől, inkább visszafelé indul
		st.Goal = st.Pos.Magnitude > R * 0.6 and Vector3.zero or Vector3.new(math.cos(a) * R, 0, math.sin(a) * R)
		st.Until = t + 4
	else
		st.State = "Hop"
		st.HopT = 0
		st.Until = t + 0.7
		kick(st, 0.18) -- felugrás előtti guggolás
	end
end

local function stepPet(st, dt: number, t: number, myPos: Vector3?)
	local base = st.Root.CFrame
	st.World = base
	local rig, H = st.Rig, st.H
	if t >= st.Until then
		petNextState(st, t)
	end
	-- mozgás a cél felé
	local walking = false
	if st.State == "Walk" then
		local d = st.Goal - st.Pos
		local dist = d.Magnitude
		if dist < 0.05 then
			st.Until = t
		else
			local step = min(dist, H * 0.55 * dt)
			st.Pos += d.Unit * step
			local want = atan2(-d.X, -d.Z)
			st.Yaw += wrap(want - st.Yaw) * min(1, dt * 6)
			walking = true
		end
	end
	st.Walk += ((walking and 1 or 0) - st.Walk) * min(1, dt * 6)
	st.Phase += dt * (walking and 10 or 0)
	spring(st, dt)
	local w = st.Walk
	local ph = st.Phase
	local s = st.Seed
	local idle = 1 - w
	-- test
	local lift, pitch, roll, spin = 0, 0, 0, 0
	local breathe = sin(t * 2.2 + s) * H * 0.012
	local airK = 0
	if st.Kind == "Fly" then
		local wantAir = (walking or st.State == "Hop") and H * 0.35 or H * 0.08
		st.Air += (wantAir - st.Air) * min(1, dt * 3)
		lift = st.Air + sin(t * 3 + s) * H * 0.04
		pitch = -rad(10) * w
		airK = clamp(st.Air / (H * 0.2), 0, 1)
	elseif st.Kind == "Waddle" then
		lift = abs(sin(ph)) * H * 0.04 * w + breathe
		roll = sin(ph) * rad(12) * w
	else
		lift = (cos(2 * ph) * 0.5 + 0.5) * H * 0.05 * w + breathe
		pitch = sin(ph * 2) * rad(3) * w - rad(4) * w
		roll = sin(ph) * rad(2) * w
	end
	if st.State == "Hop" then
		local prev = st.HopT
		st.HopT += dt
		local k = clamp(st.HopT / 0.6, 0, 1)
		lift += sin(k * math.pi) * H * 0.35
		spin = k * TAU
		if prev < 0.6 and st.HopT >= 0.6 then
			kick(st, 0.3) -- érkezés
		end
	end
	local body = CFrame.new(st.Pos.X, lift, st.Pos.Z)
		* CFrame.Angles(0, st.Yaw + spin, 0)
		* rig.PivotCF
		* CFrame.Angles(pitch, 0, roll)
		* rig.NegPivotCF
	-- fej: körbenézés; ha a játékos közel van, felé fordul
	local wantYaw = idle * sin(t * 0.8 + s) * rad(25)
	local wantPitch = 0
	if myPos and rig.Head then
		local lp = base:PointToObjectSpace(myPos) - (st.Pos + rig.Head.Joint)
		if lp.Magnitude < 24 then
			local ang = wrap(atan2(-lp.X, -lp.Z) - st.Yaw - spin)
			if abs(ang) < rad(120) then
				wantYaw = clamp(ang, -rad(60), rad(60))
				wantPitch = clamp(atan2(lp.Y, sqrt(lp.X * lp.X + lp.Z * lp.Z)), -rad(20), rad(30))
			end
		end
	end
	local k = min(1, dt * 4)
	st.LookYaw += (wantYaw - st.LookYaw) * k
	st.LookPitch += (wantPitch - st.LookPitch) * k
	local happy = (st.State == "Hop" or walking) and 1 or 0.35
	local P = PP
	P.Ky = 1 - st.Sq * 0.8
	P.T = t
	if st.Kind == "Fly" then
		P.Ph = t * 2 -- lógó lábak lebegés közben
		P.LegAmp = rad(10) * airK
		P.Lift = 0
		P.Flap = sin(t * 16 + s) * rad(40) * clamp(airK, 0.25, 1)
	else
		P.Ph = ph
		P.LegAmp = rad(35) * w
		P.Lift = H * 0.05 * w
		P.Flap = st.Kind == "Waddle" and (rad(15) + sin(ph) * rad(25) * w + sin(t * 2 + s) * rad(4)) or 0
	end
	P.LegDrop = 0
	P.LegComp = -pitch * 0.8
	P.ArmAmp = rad(25) * w
	P.HeadYaw = st.LookYaw
	P.HeadPitch = st.LookPitch + w * sin(ph * 2) * rad(5) + idle * sin(t * 1.3 + s) * rad(4) - pitch * 0.5
	P.HeadRoll = idle * sin(t * 0.5 + s * 2) * rad(8)
	P.EarWig = rad(10) * w
	P.WagHz = 6 + 8 * happy
	P.WagAmp = rad(28) * happy
	P.TailLift = -rad(10) * happy
	P.WingPitch = 0
	poseRig(st, rig, body)
	blink(st, t)
end

local function stepPets(dt: number, t: number, cp: Vector3, myPos: Vector3?)
	for m, st in pairs(pets) do
		if not m.Parent or not st.Root.Parent then
			pets[m] = nil
			dropVisual(st)
			continue
		end
		local d = (st.Root.Position - cp).Magnitude
		if d > CULL then
			st.Acc = 0
			showVisual(st, false)
			continue
		end
		showVisual(st, true)
		if d > NEAR and (frameN + st.Odd) % 2 == 1 then
			st.Acc += dt
			continue
		end
		local edt = min(dt + st.Acc, 0.1)
		st.Acc = 0
		stepPet(st, edt, t, myPos)
	end
end

-- pálya: forgó érmék / díszek, ugrató padok (TrackBuilder attribútumai)
local spinners = {} -- model -> { Base, Dps }
local bouncers = {} -- part -> true
local bounceReady = 0

local function scan(inst: Instance)
	if inst:IsA("Model") and inst:GetAttribute("SpinDps") then
		task.defer(function()
			if inst.Parent and not spinners[inst] then
				local vis, map = makeVisual(inst)
				if vis then
					local st = { Base = inst:GetPivot(), Dps = inst:GetAttribute("SpinDps"), A = math.random() * 360, Vis = vis, Map = map }
					spinners[inst] = st
					showVisual(st, true)
				end
			end
		end)
		return
	end
	if inst:IsA("BasePart") and inst:GetAttribute("BounceUp") then
		bouncers[inst] = true
	end
	if inst:IsA("Model") then
		local k = inst:GetAttribute("Anim")
		if k == "Walk" then
			task.defer(addWalker, inst)
		elseif k == "Pet" then
			task.defer(addPet, inst)
		elseif k == "Egg" then
			task.defer(addStatic, inst, k)
		end
	elseif inst:IsA("BasePart") and inst.Name == "BeltAnchor" then
		addBelt(inst)
	end
end

local charsBuf = {} -- újrahasznált lista (futópadok)

local function step(dt: number)
	frameN += 1
	local cp = camPos()
	local t = os.clock()
	local now = workspace:GetServerTimeNow()
	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local myPos = myRoot and myRoot.Position or nil
	table.clear(outParts)
	table.clear(outCFs)
	nOut = 0
	-- járók (őrök, minibossok, Krampus, minionok)
	for m, st in pairs(walkers) do
		local root = st.Root
		if not m.Parent or not root.Parent then
			dropWalker(m, st)
		else
			local pos = root.Position
			local d = (pos - cp).Magnitude
			if d > CULL then
				st.LastPos = pos
				st.Acc = 0
				showVisual(st, false) -- messze: az eredeti (szerver) modell látszik
			else
				showVisual(st, true)
				if d > NEAR and (frameN + st.Odd) % 2 == 1 and st.Acc < 0.05 then
					st.Acc += dt
					-- köztes képkocka: a másolat kövesse a gyökeret a legutóbbi pózban
					local W = root.CFrame
					local prev = st.World
					if prev then
						local delta = W * prev:Inverse()
						for _, e in ipairs(st.Rig.All) do
							nOut += 1
							outParts[nOut] = e.P
							outCFs[nOut] = delta * e.P.CFrame
						end
					end
					st.World = W
				else
					local edt = min(dt + st.Acc, 0.1)
					st.Acc = 0
					stepWalker(st, edt, t, now, myPos, d <= NEAR)
				end
			end
		end
	end
	stepPets(dt, t, cp, myPos)
	if nOut > 0 then
		workspace:BulkMoveTo(outParts, outCFs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	-- forgó pálya-elemek
	for m, st in pairs(spinners) do
		if not m.Parent then
			spinners[m] = nil
			dropVisual(st)
		else
			st.Base = m:GetPivot()
			local inRange = (st.Base.Position - cp).Magnitude < CULL
			showVisual(st, inRange)
			if inRange then
				st.A = (st.A + st.Dps * dt) % 360
				st.Vis:PivotTo(st.Base * CFrame.Angles(0, math.rad(st.A), 0) + Vector3.new(0, math.sin(t * 2 + st.A * 0.01) * 0.4, 0))
			end
		end
	end
	-- ugrató padok (csak a saját karakter)
	if myRoot and t >= bounceReady then
		for p in pairs(bouncers) do
			if not p.Parent then
				bouncers[p] = nil
			else
				local l = p.CFrame:PointToObjectSpace(myRoot.Position)
				if math.abs(l.X) <= p.Size.X / 2 + 1 and math.abs(l.Z) <= p.Size.Z / 2 + 2 and l.Y > -1 and l.Y < 5 then
					bounceReady = t + (p:GetAttribute("BounceCooldown") or 3)
					local v = myRoot.AssemblyLinearVelocity
					myRoot.AssemblyLinearVelocity = Vector3.new(v.X * 1.2, p:GetAttribute("BounceUp") or 24, v.Z * 1.2) + myRoot.CFrame.LookVector * 10
					break
				end
			end
		end
	end
	-- tojások / gömbdíszek (rögzített modellek) – a helyi másolat ring, az eredeti helyben rejtve
	for m, st in pairs(statics) do
		if not m.Parent then
			statics[m] = nil
			dropVisual(st)
		else
			st.Base = m:GetPivot() -- az eredetit nem mozgatjuk, így mindig a szerver szerinti hely
			local inRange = (st.Base.Position - cp).Magnitude < CULL
			showVisual(st, inRange)
			if inRange then
				local cf
				if st.Kind == "Pet" then
					local bob = (math.sin(t * 2.4 + st.Seed) * 0.5 + 0.5) * 0.6
					local yaw = math.sin(t * 0.7 + st.Seed) * math.rad(18)
					local tilt = math.sin(t * 4.8 + st.Seed) * math.rad(3)
					cf = st.Base * CFrame.new(0, bob, 0) * CFrame.Angles(0, yaw, tilt)
				else
					-- tojás: 3 mp-enként rövid ringatózás
					local cyc = (t + st.Seed) % 3
					local wob = cyc < 0.8 and math.sin(cyc / 0.8 * math.pi * 4) * math.rad(9) * (1 - cyc / 0.8) or 0
					cf = st.Base * CFrame.Angles(0, 0, wob)
				end
				st.Vis:PivotTo(cf)
			end
		end
	end
	-- futópad szalagok
	table.clear(charsBuf)
	for _, p in ipairs(Players:GetPlayers()) do
		local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			table.insert(charsBuf, hrp.Position)
		end
	end
	for a, st in pairs(belts) do
		if not a.Parent then
			st.Folder:Destroy()
			belts[a] = nil
		elseif (a.Position - cp).Magnitude < CULL then
			local busy = false
			for _, pos in ipairs(charsBuf) do
				local lp = a.CFrame:PointToObjectSpace(pos)
				if math.abs(lp.X) < a.Size.X and math.abs(lp.Z) < a.Size.Z * 0.7 and lp.Y > 0 and lp.Y < 6 then
					busy = true
					break
				end
			end
			st.Speed += ((busy and 16 or 3) - st.Speed) * math.min(1, dt * 4)
			st.Off = (st.Off + st.Speed * dt) % a.Size.Z
			local L = a.Size.Z
			local n = #st.Slats
			for i, s in ipairs(st.Slats) do
				local z = ((i - 1) / n * L + st.Off) % L - L / 2
				s.CFrame = a.CFrame * CFrame.new(0, st.Y or 0.06, z)
			end
		end
	end
end

function Anim.Init()
	local world = workspace:WaitForChild("STXv2World", 30)
	if not world then
		return
	end
	for _, d in ipairs(world:GetDescendants()) do
		scan(d)
	end
	world.DescendantAdded:Connect(scan)
	local warnAt = 0
	RunService.RenderStepped:Connect(function(dt)
		local ok, err = pcall(step, dt)
		if not ok and os.clock() > warnAt then
			warnAt = os.clock() + 5
			warn("[STXv2] ClientAnim", err)
		end
	end)
end

return Anim
