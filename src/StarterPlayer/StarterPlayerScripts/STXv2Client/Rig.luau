--!nonstrict
-- Steal The XMas v2 – futásidejű "csontozás" (runtime rig) a kliensoldali procedurális animációhoz.
--
-- A modell részeit a saját nevük, illetve a szülő al-modellek neve alapján (kis/nagybetű nem számít)
-- testrész-csoportokba sorolja, és minden csoporthoz anatómiai ízületet számol a befoglaló dobozokból:
--   Leg  → csípő / váll a láb tetején (rövid "Foot" részeknél a lábfej fölött, a test alján)
--   Head → nyak a fej test felőli oldalán
--   Tail → farok-tő a test felőli végén
--   Wing → szárny-tő a test felőli élen
--   Ear  → fül-tő a fej felőli élen
--   Arm  → váll a kar tetején
--   Body → a test közepe (vagy egyetlen mesh-nél a talpponton, hogy "a lábán billegjen")
--
-- Minden részhez: Rest = nyugalmi CFrame a Root terében, Inv = CFrame.new(-joint) * Rest.
-- A rész helye: pose * CFrame.new(joint) * R * Inv  (R az ízület forgatása).
-- Hegesztett (AnimWeld) modellnél a kliens a Weld.C1-et Inv:Inverse()-re állítja, így a weld
-- forgáspontja maga az ízület, és elég a C0 = pose * CFrame.new(joint) * R értéket írni.
local Rig = {}

local function has(n: string, w: string): boolean
	return string.find(n, w, 1, true) ~= nil
end

-- szó eleji egyezés ("ear" igen, "rear" nem)
local function word(n: string, w: string): boolean
	if string.sub(n, 1, #w) == w then
		return true
	end
	return string.find(n, "[^%a]" .. w) ~= nil
end

local HEADWORDS = { "head", "muzzle", "nose", "snout", "eye", "antler", "beak", "horn", "jaw", "mouth" }

-- Egy (kisbetűs) névből testrész-fajta, vagy nil ha nem dönthető el.
local function classify(n: string): string?
	if n == "root" or n == "humanoidrootpart" then
		return "Skip"
	end
	if has(n, "scarf") or has(n, "badge") then
		return "Body"
	end
	if has(n, "leg") or has(n, "foot") or has(n, "feet") or has(n, "paw") or has(n, "hoof") then
		return "Leg"
	end
	if has(n, "tail") then
		return "Tail"
	end
	if has(n, "wing") or has(n, "flipper") then
		return "Wing"
	end
	if word(n, "ear") then
		return "Ear"
	end
	if word(n, "arm") then
		return "Arm"
	end
	for _, w in ipairs(HEADWORDS) do
		if has(n, w) then
			return "Head"
		end
	end
	if has(n, "body") or has(n, "torso") or has(n, "chest") or has(n, "belly") then
		return "Body"
	end
	return nil
end
Rig.Classify = classify

-- Modellenkénti javítások a mesh-darabolás hibáira (a kulcs a modell neve, a Kinds kulcsa a rész kisbetűs neve).
--   Kinds: a rész fajtájának felülírása (pl. a kapibara "fülei" valójában bögrék és egy fül -> Body = nem mozognak külön)
--   HeadFlex / HeadLim: a fejforgatás szorzója és határa (radián)
local OVERRIDES = {
	P31 = { HeadFlex = 0.3, HeadLim = math.rad(9) }, -- Stocking Stoat: hosszú nyak, a vágás kilátszik
	P33 = { Kinds = { head = "Body", earl = "Body", earr = "Body" } }, -- Cocoa Capybara: egy darabban billeg
}
Rig.Overrides = OVERRIDES

-- Befoglaló doboz (Root-tér, tengelyhez igazított): { minX, minY, minZ, maxX, maxY, maxZ }
local function newBox()
	return { math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge }
end

local function boxAdd(b, cf: CFrame, s: Vector3)
	local hx, hy, hz = s.X * 0.5, s.Y * 0.5, s.Z * 0.5
	local r, u, l = cf.XVector, cf.YVector, cf.ZVector
	local ex = math.abs(r.X) * hx + math.abs(u.X) * hy + math.abs(l.X) * hz
	local ey = math.abs(r.Y) * hx + math.abs(u.Y) * hy + math.abs(l.Y) * hz
	local ez = math.abs(r.Z) * hx + math.abs(u.Z) * hy + math.abs(l.Z) * hz
	local p = cf.Position
	b[1] = math.min(b[1], p.X - ex)
	b[2] = math.min(b[2], p.Y - ey)
	b[3] = math.min(b[3], p.Z - ez)
	b[4] = math.max(b[4], p.X + ex)
	b[5] = math.max(b[5], p.Y + ey)
	b[6] = math.max(b[6], p.Z + ez)
end

local function boxCenter(b): Vector3
	return Vector3.new((b[1] + b[4]) * 0.5, (b[2] + b[5]) * 0.5, (b[3] + b[6]) * 0.5)
end

local function boxSize(b): Vector3
	return Vector3.new(b[4] - b[1], b[5] - b[2], b[6] - b[3])
end

-- a doboz félkiterjedése az u irány mentén
local function extent(size: Vector3, u: Vector3): number
	return math.abs(u.X) * size.X * 0.5 + math.abs(u.Y) * size.Y * 0.5 + math.abs(u.Z) * size.Z * 0.5
end

-- a doboz felszínének pontja a target felé (k = 1: pont a felszínen, k < 1: kicsit beljebb)
local function edgeToward(center: Vector3, size: Vector3, target: Vector3, k: number): Vector3
	local d = target - center
	if d.Magnitude < 1e-3 then
		return center
	end
	local u = d.Unit
	return center + u * extent(size, u) * k
end

local function sideOf(name: string, x: number, refX: number): number
	if has(name, "left") then
		return -1
	elseif has(name, "right") then
		return 1
	end
	return (x - refX) < 0 and -1 or 1
end

local function frontOf(name: string): boolean?
	if has(name, "front") or has(name, "fore") then
		return true
	elseif has(name, "rear") or has(name, "back") or has(name, "hind") then
		return false
	end
	return nil
end

-- Felépíti a rig-et.
--   model   : a teljes modell (Root + al-modellek / részek)
--   root    : a Root (PrimaryPart) – a rig tere ehhez képest értendő
--   getRest : function(part) -> CFrame?  a rész nyugalmi CFrame-je Root-térben (nil = kihagyja)
--   welds   : opcionális { [BasePart]: Weld } – a rész AnimWeld-je
-- Visszaad: rig tábla, vagy nil ha nincs animálható rész.
function Rig.Build(model: Model, root: BasePart, getRest, welds)
	local entries = {}
	local ov = OVERRIDES[model.Name] or OVERRIDES[model:GetAttribute("Model") or ""] or {}
	local kinds = ov.Kinds or {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and d ~= root then
			local rest = getRest(d)
			if rest then
				-- a legkülső, végtagként (nem Body) felismert ős nyer (pl. "front left leg" al-modell minden
				-- része egy csoport); ha nincs ilyen, a legközelebbi felismert név; különben Body
				local kind, key = nil, nil
				local inst: Instance? = d
				while inst and inst ~= model do
					local ln = string.lower(inst.Name)
					local k = kinds[ln] or classify(ln)
					if k == "Skip" then
						kind, key = k, inst
						break
					elseif k and k ~= "Body" then
						kind, key = k, inst
					elseif k == "Body" and not kind then
						kind, key = k, inst
					end
					inst = inst.Parent
				end
				if kind ~= "Skip" then
					local pn = string.lower(d.Name)
					table.insert(entries, {
						P = d,
						W = welds and welds[d] or nil,
						Rest = rest,
						Kind = kind or "Body",
						Key = key,
						Size = d.Size,
						Eye = string.sub(pn, 1, 3) == "eye" and not has(pn, "patch") and not has(pn, "brow"),
					})
				end
			end
		end
	end
	if #entries == 0 then
		return nil
	end

	-- csoportok: Body és Head egy-egy közös csoport, a végtagok kulcsonként (al-modell vagy rész) külön
	local all = newBox()
	local groups, order = {}, {}
	for _, e in ipairs(entries) do
		local gk = (e.Kind == "Body" or e.Kind == "Head") and e.Kind or e.Key
		local g = groups[gk]
		if not g then
			g = { Kind = e.Kind, Name = string.lower(e.Key and e.Key.Name or e.Kind), Parts = {}, Box = newBox() }
			groups[gk] = g
			table.insert(order, g)
		end
		table.insert(g.Parts, e)
		boxAdd(g.Box, e.Rest, e.Size)
		boxAdd(all, e.Rest, e.Size)
	end
	for _, g in ipairs(order) do
		g.C = boxCenter(g.Box)
		g.S = boxSize(g.Box)
	end
	local allC, allS = boxCenter(all), boxSize(all)
	local groundY = all[2]

	local rig = {
		All = entries,
		Body = groups.Body,
		Head = groups.Head,
		Legs = {},
		Arms = {},
		Tails = {},
		Wings = {},
		Ears = {},
		Eyes = {},
		H = math.max(1, allS.Y),
		Size = allS,
		Center = allC,
		GroundY = groundY,
	}
	for _, e in ipairs(entries) do
		if e.Eye then
			table.insert(rig.Eyes, e)
		end
	end
	for _, g in ipairs(order) do
		if g.Kind == "Leg" then
			table.insert(rig.Legs, g)
		elseif g.Kind == "Arm" then
			table.insert(rig.Arms, g)
		elseif g.Kind == "Tail" then
			table.insert(rig.Tails, g)
		elseif g.Kind == "Wing" then
			table.insert(rig.Wings, g)
		elseif g.Kind == "Ear" then
			table.insert(rig.Ears, g)
		end
	end
	rig.Mono = #rig.Legs == 0 and #rig.Arms == 0 and #rig.Tails == 0 and #rig.Wings == 0 and rig.Head == nil
	-- egyetlen mesh: minden "Body", a pivot a talpponton
	if rig.Mono and not rig.Body then
		rig.Body = order[1]
	end
	local body = rig.Body
	local bodyC = body and body.C or allC
	local bodyS = body and body.S or allS
	local H = rig.H

	-- ízületek ---------------------------------------------------------------------------------
	if body then
		body.Joint = rig.Mono and Vector3.new(bodyC.X, groundY, bodyC.Z) or bodyC
	end
	rig.Pivot = body and body.Joint or allC

	local head = rig.Head
	if head then
		local neck
		if (head.C - bodyC).Magnitude < math.max(head.S.Y, 0.5) * 0.3 then
			neck = head.C - Vector3.new(0, head.S.Y * 0.35, 0)
		else
			neck = edgeToward(head.C, head.S, bodyC, 0.75)
		end
		head.Joint = neck
		-- darabolt mesh (a fej és a test külön MeshPart): kisebb fejmozgás, különben kilátszik a vágás
		local cut = body ~= nil
		for _, e in ipairs(head.Parts) do
			if not e.P:IsA("MeshPart") then
				cut = false
			end
		end
		if cut then
			for _, e in ipairs(body.Parts) do
				if not e.P:IsA("MeshPart") then
					cut = false
				end
			end
		end
		head.Flex = ov.HeadFlex or (cut and 0.45 or 1)
		head.Lim = ov.HeadLim or (cut and math.rad(14) or 10)
	end

	-- lábak: csípő/váll, oldal, elöl/hátul, fázis
	local sumZ, minZ, maxZ = 0, math.huge, -math.huge
	local named = false
	for _, g in ipairs(rig.Legs) do
		local top = g.C.Y + g.S.Y * 0.5
		local short = g.S.Y < H * 0.22
		g.Joint = Vector3.new(g.C.X, short and (top + g.S.Y * 0.6) or (top - g.S.Y * 0.12), g.C.Z)
		g.Side = sideOf(g.Name, g.C.X, bodyC.X)
		g.Front = frontOf(g.Name)
		if g.Front ~= nil then
			named = true
		end
		sumZ += g.C.Z
		minZ = math.min(minZ, g.C.Z)
		maxZ = math.max(maxZ, g.C.Z)
		g.Reach = math.max(0.5, g.Joint.Y - (g.C.Y - g.S.Y * 0.5)) -- csípő–talp távolság
	end
	local nLegs = #rig.Legs
	if nLegs > 0 then
		local meanZ = sumZ / nLegs
		rig.Quad = named or (nLegs >= 3 and (maxZ - minZ) > bodyS.Z * 0.2)
		for _, g in ipairs(rig.Legs) do
			if g.Front == nil then
				g.Front = g.C.Z < meanZ -- -Z az előre
			end
			if rig.Quad then
				-- átlós lábpárok (ügetés): bal-első + jobb-hátsó együtt
				g.Phase = (g.Front == (g.Side < 0)) and 0 or math.pi
			else
				g.Phase = g.Side < 0 and 0 or math.pi
			end
		end
	end
	for _, g in ipairs(rig.Arms) do
		g.Joint = Vector3.new(g.C.X, g.C.Y + g.S.Y * 0.4, g.C.Z)
		g.Side = sideOf(g.Name, g.C.X, bodyC.X)
		g.Phase = g.Side < 0 and math.pi or 0 -- az azonos oldali lábbal ellentétesen leng
	end
	for _, g in ipairs(rig.Tails) do
		g.Joint = edgeToward(g.C, g.S, bodyC, 0.85)
		g.Vertical = g.S.Y > math.max(g.S.X, g.S.Z) * 1.2
	end
	for _, g in ipairs(rig.Wings) do
		g.Side = sideOf(g.Name, g.C.X, bodyC.X)
		g.Joint = edgeToward(g.C, g.S, Vector3.new(bodyC.X, g.C.Y, g.C.Z), 0.9)
		if g.S.Y > g.S.X then
			g.Joint += Vector3.new(0, g.S.Y * 0.35, 0) -- álló szárny / uszony: a tetején fordul
		end
	end
	local headC = head and head.C or bodyC
	for _, g in ipairs(rig.Ears) do
		g.Side = sideOf(g.Name, g.C.X, headC.X)
		g.Joint = edgeToward(g.C, g.S, headC, 0.85)
		g.OnHead = head ~= nil
	end

	-- ízület-CFrame-ek, rész-inverzek (C1)
	for _, g in ipairs(order) do
		local j = g.Joint or g.C
		g.Joint = j
		g.JCF = CFrame.new(j)
		g.NegJ = CFrame.new(-j)
		for _, e in ipairs(g.Parts) do
			e.Inv = g.NegJ * e.Rest
			e.C1 = e.Inv:Inverse()
			-- egyetlen mesh nyújtásához (Size skálázás) előre számolt értékek
			e.RelPos = e.Rest.Position
			e.RelRot = e.Rest - e.Rest.Position
			e.A1 = e.Rest.XVector.Y ^ 2
			e.A2 = e.Rest.YVector.Y ^ 2
			e.A3 = e.Rest.ZVector.Y ^ 2
		end
	end
	rig.PivotCF = CFrame.new(rig.Pivot)
	rig.NegPivotCF = CFrame.new(-rig.Pivot)
	return rig
end

return Rig
