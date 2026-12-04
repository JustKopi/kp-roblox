--!nonstrict
-- Steal The XMas v2 – "Jingle Loop": közös futókör a hub nyugati melléktérén.
--   * ovális (stadion) futósáv; aki rajta fut, a saját edzési rátája 60%-ával edz (futópad nélkül is)
--   * tömeg-bónusz: minden további futó +10% (max +50%) → érdemes együtt futni
--   * körszámláló: minden teljes kör Cash + XP jutalmat ad (szinttel nő)
local Core = require(script.Parent.Core)
local Config, Data, RB = Core.Config, Core.Data, Core.RB
local Mountains = require(script.Parent.Mountains)

local RunLoop = {}

-- geometria (világkoordináták) ----------------------------------------------------------------------------
local CX, CZ = -423, -480 -- a stadion középpontja
local R = 95 -- a sáv középvonalának íve
local HALF_L = 60 -- egyenes szakasz fél-hossza (Z mentén)
local W = 18 -- sávszélesség
local ANNEX = { X1 = -580, X2 = -260, Z1 = -660, Z2 = -300 } -- melléktér belső élei
RunLoop.Opening = { -480, -420 } -- nyílás a hub nyugati falán (Z tartomány)
RunLoop.TrainFactor = Config.Speed.LoopTrainingFactor
RunLoop.CrowdStep = 0.02
RunLoop.CrowdMax = 5
RunLoop.MinLapSeconds = 8

local WALL_H = 44
local WALL_A, ICING = Color3.fromRGB(156, 98, 62), Color3.fromRGB(255, 255, 255)
local LANE = Color3.fromRGB(205, 58, 70)
local RED, WHITE, GOLD, GREEN = Color3.fromRGB(220, 40, 50), Color3.fromRGB(250, 252, 255), Color3.fromRGB(255, 200, 60), Color3.fromRGB(30, 140, 70)

local signLabel: TextLabel? = nil
local decorate -- lent
local runners = 0

local function part(parent, size: Vector3, cf: CFrame, color: Color3, collide: boolean?, mat: Enum.Material?)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = collide == true
	p.CanQuery = collide == true
	p.CanTouch = false
	p.CastShadow = false
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

-- középvonal pontjai (zárt görbe, jobb egyenes → felső ív → bal egyenes → alsó ív)
local function centerline(step: number)
	local pts = {}
	local function arc(cz, a0, a1, rad)
		local n = math.max(2, math.ceil(math.abs(a1 - a0) * rad / step))
		for i = 0, n - 1 do
			local a = a0 + (a1 - a0) * i / n
			table.insert(pts, Vector3.new(CX + math.cos(a) * rad, 0, cz + math.sin(a) * rad))
		end
	end
	local function line(x, z0, z1)
		local n = math.max(1, math.ceil(math.abs(z1 - z0) / step))
		for i = 0, n - 1 do
			table.insert(pts, Vector3.new(x, 0, z0 + (z1 - z0) * i / n))
		end
	end
	return function(rad)
		pts = {}
		line(CX + rad, CZ - HALF_L, CZ + HALF_L)
		arc(CZ + HALF_L, 0, math.pi, rad)
		line(CX - rad, CZ + HALF_L, CZ - HALF_L)
		arc(CZ - HALF_L, math.pi, 2 * math.pi, rad)
		return pts
	end
end

-- sávon belüli előjeles távolság a középvonaltól
local function laneOffset(pos: Vector3): number
	local dx = pos.X - CX
	local dz = pos.Z - CZ
	local cz = math.clamp(dz, -HALF_L, HALF_L)
	return math.sqrt(dx * dx + (dz - cz) ^ 2) - R
end

function RunLoop.InLane(pos: Vector3): boolean
	return math.abs(laneOffset(pos)) <= W / 2 + 1 and pos.Y > -3 and pos.Y < 14
end

function RunLoop.InAnnex(pos: Vector3): boolean
	return pos.X >= ANNEX.X1 and pos.X <= ANNEX.X2 and pos.Z >= ANNEX.Z1 and pos.Z <= ANNEX.Z2
end

-- a falak helyén hegyek vannak (Mountains.luau); a fal maga láthatatlan, magas ütköző
local COLLIDER_H = 160
local function wallZ(parent, x, side, z1, z2)
	local cx = x - side * 3
	local w = part(parent, Vector3.new(6, COLLIDER_H, z2 - z1), CFrame.new(cx, COLLIDER_H / 2, (z1 + z2) / 2), WALL_A, true)
	w.Name = "Wall"
	w.Transparency = 1
	Mountains.AddZ(x, side, z1, z2)
end
local function wallX(parent, z, side, x1, x2)
	local cz = z - side * 3
	local w = part(parent, Vector3.new(x2 - x1, COLLIDER_H, 6), CFrame.new((x1 + x2) / 2, COLLIDER_H / 2, cz), WALL_A, true)
	w.Name = "Wall"
	w.Transparency = 1
	Mountains.AddX(z, side, x1, x2)
end

local function billboardSign(parent, cf: CFrame, size: Vector2, text: string, color: Color3)
	local p = part(parent, Vector3.new(size.X, size.Y, 0.6), cf, color, true)
	p.Name = "Sign"
	local label
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		g.LightInfluence = 0
		g.Parent = p
		local l = Instance.new("TextLabel")
		l.Name = "Text"
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
		l.TextScaled = true
		l.TextColor3 = WHITE
		l.TextStrokeTransparency = 0.3
		l.Text = text
		l.Parent = g
		label = label or l
	end
	return p
end

-- Codex-díszcsomag (ServerStorage.STXModels.JingleLoop_Decor): kör alakú (r = 95) futókörre készült.
-- A mi sávunk stadion: a két íves vég középpontja (CX, CZ ± HALF_L). A kerület díszeit (lámpák, füzérek,
-- táblák) a saját félkörükhöz toljuk Z mentén, a belső mező díszei a helyükön maradnak.
-- Az egyeneseken (|z| < 33, a lámpák közti szakasz) a füzér kimarad, ott a kerítésoszlopok állnak.
decorate = function(f: Instance)
	local t = game:GetService("ServerStorage"):FindFirstChild("STXModels")
	t = t and t:FindFirstChild("JingleLoop_Decor")
	if not t then
		return
	end
	local m = t:Clone()
	local origin = CFrame.new(CX, 0, CZ)
	for _, grp in ipairs(m:GetChildren()) do
		if grp:IsA("BasePart") then
			grp:Destroy() -- Root
			continue
		end
		local ring = grp.Name ~= "Infield"
		for _, p in ipairs(grp:GetDescendants()) do
			if p:IsA("BasePart") then
				local lz = p.Position.Z
				if ring and grp.Name == "Festoon" and math.abs(lz) < 33 then
					p:Destroy()
					continue
				end
				local shift = ring and (lz >= 0 and HALF_L or -HALF_L) or 0
				p.CFrame = origin * CFrame.new(0, 0, shift) * p.CFrame
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
			end
		end
	end
	m.Name = "LoopDecor"
	m.Parent = f
end

function RunLoop.Build(root: Instance)
	local f = Instance.new("Folder")
	f.Name = "JingleLoop"
	f.Parent = root
	-- padló + falak
	local floor = part(f, Vector3.new(ANNEX.X2 - ANNEX.X1 + 6, 2, ANNEX.Z2 - ANNEX.Z1), CFrame.new((ANNEX.X1 + ANNEX.X2) / 2 - 3, -1, (ANNEX.Z1 + ANNEX.Z2) / 2), Color3.fromRGB(232, 242, 255), true)
	floor.Name = "LoopGround"
	floor.Material = Enum.Material.Snow
	floor.MaterialVariant = "STX_WhiteSnow" -- ugyanaz a hó, mint a hubban (Style.SNOW_*)
	floor.Color = Color3.fromRGB(222, 230, 242)
	wallZ(f, ANNEX.X1, 1, ANNEX.Z1 - 6, ANNEX.Z2 + 6)
	wallX(f, ANNEX.Z1, 1, ANNEX.X1 - 6, ANNEX.X2 - 6)
	wallX(f, ANNEX.Z2, -1, ANNEX.X1 - 6, ANNEX.X2 - 6)
	-- a hubból egyenesen a havon át lehet bejönni; a fal-nyílásban fakapu van (Style.gateZ), külön út-lap nem kell
	local o1, o2 = RunLoop.Opening[1], RunLoop.Opening[2]

	-- futósáv
	local gen = centerline(10)
	local mid = gen(R)
	local n = #mid
	for i = 1, n do
		local a, b = mid[i], mid[i % n + 1]
		local len = (b - a).Magnitude
		local cf = CFrame.lookAt((a + b) / 2, (a + b) / 2 + (b - a))
		part(f, Vector3.new(W, 0.24, len + 0.8), cf + Vector3.new(0, 0.12, 0), LANE).Name = "Lane"
		if i % 2 == 0 then
			part(f, Vector3.new(0.5, 0.26, len * 0.55), cf + Vector3.new(0, 0.14, 0), WHITE)
		end
		-- cukorbot-szegély kívül és belül
		-- a szomszéd darabok átfedik egymást: a piros és fehér darab mérete kicsit eltér, így egyik lapjuk
		-- sem esik egy síkba (különben a kanyarok belső oldalán villog: z-fighting)
		local red = i % 2 == 0
		local ch, cw = red and 0.78 or 0.7, red and 1.28 or 1.2
		for _, s in ipairs({ -1, 1 }) do
			local edge = cf * CFrame.new(s * (W / 2 + 0.6), ch / 2, 0)
			local c = part(f, Vector3.new(cw, ch, len + 0.8), edge, red and RED or WHITE, false, Enum.Material.Neon)
			c.Name = "Curb"
		end
	end
	-- külső kerítés-oszlopok fényekkel
	local outer = gen(R + W / 2 + 4)
	for i = 1, #outer, 2 do
		local pnt = outer[i]
		-- a bejárat környékén nincs oszlop
		-- az íves végeken a Codex-díszcsomag lámpái és füzérei állnak (lent), itt csak az egyeneseken
		if not (pnt.X > CX + R and pnt.Z > o1 - 4 and pnt.Z < o2 + 4) and math.abs(pnt.Z - CZ) < HALF_L then
			part(f, Vector3.new(1, 4, 1), CFrame.new(pnt + Vector3.new(0, 2, 0)), WHITE, true)
			local bulb = part(f, Vector3.new(1.3, 1.3, 1.3), CFrame.new(pnt + Vector3.new(0, 4.6, 0)), (i % 4 == 1) and RED or GOLD, false, Enum.Material.Neon)
			bulb.Shape = Enum.PartType.Ball
		end
	end
	-- start/cél kapu a jobb egyenesen (a sáv fölött): díszített íves kapu (Arches), ha nincs, a régi oszlopos
	local gx, gz = CX + R, CZ
	local Arches = require(script.Parent.Arches)
	local gate = Arches.Make("Gate_JingleLoop", {
		Name = "LoopGate",
		Texts = { Title = "JINGLE LOOP", Subtitle = "START / FINISH" },
		CFrame = CFrame.new(gx, 0, gz),
		Parent = f,
	})
	decorate(f)
	for _, s in ipairs(gate and {} or { -1, 1 }) do
		local pillar = part(f, Vector3.new(2.2, 18, 2.2), CFrame.new(gx + s * (W / 2 + 2.5), 9, gz), RED, true)
		pillar.Name = "ArchPillar"
		part(f, Vector3.new(2.4, 1, 2.4), CFrame.new(gx + s * (W / 2 + 2.5), 18.5, gz), GOLD, false, Enum.Material.Neon)
	end
	-- a tábla X irányban fog át a sávon, eleje/hátulja a futók felé (±Z) néz
	if not gate then
		local banner = billboardSign(f, CFrame.new(gx, 16, gz), Vector2.new(W + 7, 4), "JINGLE LOOP  •  START / FINISH", GREEN)
		banner.CanCollide = false
	end
	-- élő tábla a belső mezőn
	local board = billboardSign(f, CFrame.new(CX + 40, 9, CZ) * CFrame.Angles(0, math.rad(90), 0), Vector2.new(34, 8), "RUN LAPS TOGETHER!", Color3.fromRGB(40, 60, 120))
	for _, g in ipairs(board:GetChildren()) do
		if g:IsA("SurfaceGui") then
			signLabel = signLabel or g:FindFirstChild("Text")
		end
	end
	RunLoop.Board = board
	part(f, Vector3.new(1, 9, 1), CFrame.new(CX + 40, 4.5, CZ - 12), WHITE, true)
	part(f, Vector3.new(1, 9, 1), CFrame.new(CX + 40, 4.5, CZ + 12), WHITE, true)
	-- belső mező díszei
	local function prop(id, h, x, z, yaw)
		local m = RB.AIModel(id, h)
		if m then
			m:PivotTo(CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(yaw or 0), 0))
			m.Parent = f
		end
		return m
	end
	prop("XmasTree", 34, CX - 20, CZ, 0)
	prop("Snowman", 9, CX - 30, CZ - 50, 30)
	prop("Snowman", 9, CX - 30, CZ + 50, 150)
	prop("Gift", 4, CX - 8, CZ + 10, 20)
	prop("Gift", 3.5, CX - 10, CZ - 12, -15)
	prop("StreetLamp", 18, CX + 60, CZ - 80, 0)
	prop("StreetLamp", 18, CX + 60, CZ + 80, 180)
	-- tribün-padok kívül, a nyugati egyenes mentén
	for z = CZ - 50, CZ + 50, 25 do
		local x = CX - R - W / 2 - 14
		part(f, Vector3.new(4, 1, 14), CFrame.new(x, 1.5, z), Color3.fromRGB(150, 95, 60), true)
		part(f, Vector3.new(4, 1, 14), CFrame.new(x - 4, 3, z), Color3.fromRGB(150, 95, 60), true)
		part(f, Vector3.new(8, 1.5, 14), CFrame.new(x - 2, 0.75, z), Color3.fromRGB(120, 75, 45), true)
	end
	return f
end

-- útvonalpontok a kocogó NPC-knek (Life.luau), a sáv belső felén
function RunLoop.Waypoints(): { Vector3 }
	return centerline(14)(R - 4)
end

-- a futók számára (Speed tick hívja) -------------------------------------------------------------------------
function RunLoop.CrowdMult(): number
	return 1 + RunLoop.CrowdStep * math.min(RunLoop.CrowdMax, math.max(0, runners - 1))
end

function RunLoop.SetRunners(n: number)
	if n == runners then
		return
	end
	runners = n
	if signLabel then
		local txt = n > 0 and ("RUNNERS: %d  •  CROWD BONUS x%.2f"):format(n, RunLoop.CrowdMult()) or "RUN LAPS TOGETHER!"
		for _, g in ipairs(RunLoop.Board:GetChildren()) do
			local l = g:FindFirstChild("Text")
			if l then
				l.Text = txt
			end
		end
	end
end

local function angleOf(pos: Vector3): number
	return math.atan2(pos.X - CX, (pos.Z - CZ) * R / (R + HALF_L))
end

-- körkövetés; visszaadja: true ha a játékos most a sávon fut
function RunLoop.Track(player: Player, s, pos: Vector3, moving: boolean): boolean
	if not (moving and RunLoop.InLane(pos)) then
		if not RunLoop.InLane(pos) then
			s.loopAcc, s.loopAng = 0, nil
		end
		return false
	end
	local a = angleOf(pos)
	if s.loopAng then
		local d = a - s.loopAng
		if d > math.pi then
			d -= 2 * math.pi
		elseif d < -math.pi then
			d += 2 * math.pi
		end
		s.loopAcc = (s.loopAcc or 0) + d
	else
		s.loopAcc = 0
		s.loopStart = os.clock()
	end
	s.loopAng = a
	if math.abs(s.loopAcc) >= 2 * math.pi then
		s.loopAcc -= (s.loopAcc > 0 and 1 or -1) * 2 * math.pi
		local t = os.clock()
		if t - (s.loopStart or 0) >= RunLoop.MinLapSeconds then
			-- V3: körpénz = 2 mp referencia-jövedelem, token-kerettel (max ~20% ref. jövedelem folyamatos futásnál)
			local p = s.profile
			local iref = Config.ReferenceIncome(Config.HighestBiome(p.Speed, p.Rebirths))
			local nowU = os.time()
			local cap = 12 * iref
			p.LoopCashTokens = math.min(cap, (p.LoopCashTokens or 0) + math.max(0, nowU - (s.loopTokenAt or (nowU - 60))) * 0.2 * iref)
			s.loopTokenAt = nowU
			local want = math.max(2, math.floor(2 * math.min(Config.BaseIncomeSum(p.Pets), iref)))
			local cash = math.floor(math.min(want, p.LoopCashTokens))
			p.LoopCashTokens -= cash
			s.loopLaps = (s.loopLaps or 0) + 1
			if cash > 0 then
				Core.AddCash(player, cash, "Lap")
			end
			Core.AddXP(player, 4)
			Core.Toast(player, ("Lap %d!  +$%s  +4 XP"):format(s.loopLaps, Core.Format.Money(cash)), "Good")
			Core.Fire("Lap", player, s.loopLaps)
		end
		s.loopStart = t
	end
	return true
end

return RunLoop
