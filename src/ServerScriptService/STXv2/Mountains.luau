--!nonstrict
-- Steal The XMas v2 – havas hegyek a pálya falai helyén (Terrain).
--   * A falak (Style / RunLoop) láthatatlan, magas ütközők maradnak: a hegyekre senki nem tud felmenni.
--   * Minden fal-szakasz regisztrálja magát (AddZ / AddX); a falon kívül hegygerinc épül:
--     alacsony sziklafal elöl, havas lejtő, mögötte plató, a tetején dombok, kiálló sziklák, néha csúcs.
--   * A végén a pálya minden járható padlója fölött kivágjuk a terraint, így a hegy sehol nem lóg be.
--   * Egyszer épül fel: a Terrain "STXMountains" attribútuma tárolja az aláírást. Ha Edit-ben
--     megépítjük és elmentjük a place-t (BuildFromData), játék közben nem kell újraépíteni.
-- Szándékosan nincs require ebben a modulban, hogy Edit módban is futtatható legyen.
local Mountains = {}

local VERSION = 6
local CHUNK = 28 -- egy gerinc-darab hossza a fal mentén (rövid, hogy a magasság-váltás finom legyen)
local SNOW_COLOR = Color3.fromRGB(226, 232, 242)
local ROCK_COLOR = Color3.fromRGB(112, 116, 126)

local segs = {} -- { x1, z1, x2, z2, ox, oz }: a fal belső éle (x1,z1)→(x2,z2), kifelé mutató irány (ox, oz)

-- Z-irányú fal: belső éle x-en, a fal -side felé vastagodik (mint Style.wallZ)
function Mountains.AddZ(x: number, side: number, z1: number, z2: number)
	if z2 - z1 >= 1 then
		table.insert(segs, { x, z1, x, z2, -side, 0 })
	end
end

-- X-irányú fal: belső éle z-n (mint Style.wallX)
function Mountains.AddX(z: number, side: number, x1: number, x2: number)
	if x2 - x1 >= 1 then
		table.insert(segs, { x1, z, x2, z, 0, -side })
	end
end

-- a pálya járható padlói (ezek fölött nem lehet terrain)
local function collectFloors(root: Instance)
	local floors = {}
	for _, p in ipairs(root:GetDescendants()) do
		-- a vékony (≤0.12) díszlapok (pl. a sakktábla mezői) egy nagyobb padlón fekszenek: azok nem kellenek
		if p:IsA("BasePart") and p.Anchored and p.Name ~= "Wall" and p.Size.Y > 0.12 and p.Size.Y <= 4 and p.Size.X * p.Size.Z >= 600 then
			local top = p.Position.Y + p.Size.Y / 2
			if math.abs(top) <= 0.6 then
				local _, ry = p.CFrame:ToOrientation()
				table.insert(floors, { p.Position.X, p.Position.Z, p.Size.X, p.Size.Z, ry })
			end
		end
	end
	return floors
end

local function signature(data): string
	local a, b = 0, 0
	for _, s in ipairs(data.segs) do
		a += s[1] * 3 + s[2] * 5 + s[3] * 7 + s[4] * 11 + s[5] * 13 + s[6] * 17
	end
	for _, f in ipairs(data.floors) do
		b += f[1] * 3 + f[2] * 5 + f[3] * 7 + f[4] * 11
	end
	return string.format("v%d:%d:%d:%d:%d", VERSION, #data.segs, #data.floors, math.floor(a), math.floor(b))
end

function Mountains.Data(root: Instance)
	return { segs = segs, floors = collectFloors(root) }
end

-- egy gerinc-darab: P = a fal belső éle a darab közepén (kicsit kifelé), dir = fal iránya, out = kifelé
local function ridge(T: Terrain, rng: Random, P: Vector3, dir: Vector3, out: Vector3, L: number, roomA: number, roomB: number)
	local up = Vector3.yAxis
	local vX = up:Cross(out) -- így a Z tengely = out (a wedge magas oldala kifelé, lejtője befelé néz)
	local function frame(pos: Vector3)
		return CFrame.fromMatrix(pos, vX, up)
	end
	-- folyamatos magasság (noise a világ-pozícióból), így a szomszéd darabok között nincs nagy lépcső;
	-- a szakasz végei felé (nyílás / kapu) lejtősen alacsonyodik, mint egy hágó
	local endDist = math.min(-roomA, roomB)
	local taper = 0.4 + 0.6 * math.clamp(endDist / 70, 0, 1)
	local h = (78 + 26 * math.noise(P.X / 140, P.Z / 140, 0.37)) * taper
	local depth = h * 0.85
	local cliff = math.min(10 + 4 * math.noise(P.X / 60, P.Z / 60, 0.71), h * 0.4)
	local len = L + 6 -- kis átfedés a szomszéd darabokkal
	-- sziklás lábazat (elöl látszik sziklafalként)
	T:FillBlock(frame(P + out * (depth / 2) + up * ((cliff - 4) / 2)), Vector3.new(len, cliff + 4, depth), Enum.Material.Rock)
	-- havas lejtő
	T:FillWedge(frame(P + out * (depth / 2) + up * (cliff + (h - cliff) / 2)), Vector3.new(len, h - cliff, depth), Enum.Material.Snow)
	-- plató a lejtő mögött
	T:FillBlock(frame(P + out * (depth + 30) + up * ((h - 4) / 2)), Vector3.new(len, h + 4, 60), Enum.Material.Snow)
	-- a fal menti helyzet korlátai: egy gömb se lógjon túl a szakasz végén (nyílás / kapu felé)
	local function ball(along: number, r: number, pos: Vector3, mat)
		r = math.min(r, along - roomA, roomB - along)
		if r >= 4 then
			T:FillBall(pos, r, mat)
		end
	end
	-- lekerekített gerinc-él (a lejtő és a plató találkozása) + dombok a tetején
	ball(0, L * 0.75, P + out * (depth * 0.95) + up * (h - L * 0.35), Enum.Material.Snow)
	for _ = 1, 3 do
		local a = rng:NextNumber(-L / 2, L / 2)
		local r = rng:NextNumber(14, 26)
		ball(a, r, P + dir * a + out * (depth * rng:NextNumber(0.75, 1.4)) + up * (h * 0.85), Enum.Material.Snow)
	end
	-- kiálló sziklák a lejtőn
	for _ = 1, 2 do
		local a = rng:NextNumber(-L / 2, L / 2)
		local t = rng:NextNumber(0.25, 0.8)
		local r = rng:NextNumber(5, 10)
		ball(a, r, P + dir * a + out * (depth * t) + up * (cliff + (h - cliff) * t), Enum.Material.Rock)
	end
	-- néha egy magasabb csúcs
	if rng:NextNumber() < 0.35 then
		local a = rng:NextNumber(-L / 4, L / 4)
		ball(a, rng:NextNumber(28, 40), P + dir * a + out * (depth + rng:NextNumber(10, 30)) + up * h, Enum.Material.Snow)
	end
end

function Mountains.BuildFromData(data, yield: boolean?)
	local T = workspace.Terrain
	T:SetMaterialColor(Enum.Material.Snow, SNOW_COLOR)
	T:SetMaterialColor(Enum.Material.Rock, ROCK_COLOR)
	local rng = Random.new(1912)
	local up = Vector3.yAxis
	-- előző hegy-verzió törlése a falak menti sávban (0 fölött), hogy újraépítéskor ne rétegződjön
	for _, s in ipairs(data.segs) do
		local a, b = Vector3.new(s[1], 0, s[2]), Vector3.new(s[3], 0, s[4])
		local out = Vector3.new(s[5], 0, s[6])
		local mid = (a + b) / 2 + out * 100
		local len = (b - a).Magnitude + 80
		local size = if s[5] ~= 0 then Vector3.new(200, 304, len) else Vector3.new(len, 304, 200)
		T:FillBlock(CFrame.new(mid.X, 148, mid.Z), size, Enum.Material.Air)
	end
	-- egy pont valamelyik járható padlón van-e (a fal túloldala is pálya → oda nem fér hegy)
	local function onFloor(p: Vector3): boolean
		for _, f in ipairs(data.floors) do
			local lp = (CFrame.new(f[1], 0, f[2]) * CFrame.Angles(0, f[5], 0)):PointToObjectSpace(Vector3.new(p.X, 0, p.Z))
			if math.abs(lp.X) <= f[3] / 2 and math.abs(lp.Z) <= f[4] / 2 then
				return true
			end
		end
		return false
	end
	local dividers = {} -- { középpont (a fal közepe), irány, hossz }
	for i, s in ipairs(data.segs) do
		local a = Vector3.new(s[1], 0, s[2])
		local b = Vector3.new(s[3], 0, s[4])
		local out = Vector3.new(s[5], 0, s[6])
		local total = (b - a).Magnitude
		local dir = (b - a).Unit
		local n = math.max(1, math.ceil(total / CHUNK))
		for k = 0, n - 1 do
			local c0, c1 = total * k / n, total * (k + 1) / n
			local mid = (c0 + c1) / 2
			local P = a + dir * mid
			-- ha a gerinc mélységén belül bárhol pálya-padló van, a kivágás lyukat ütne a hegybe:
			-- ilyenkor is keskeny sziklagerinc kell
			-- a darab két végén is nézzük (különben a padló szélén átlógó darab gerinc lesz, amit a kivágás kilyukaszt)
			local blocked = false
			local half = (c1 - c0) / 2 - 1
			for _, along in ipairs({ 0, -half, half }) do
				for _, dist in ipairs({ 12, 30, 50, 75, 100 }) do
					if onFloor(P + dir * along + out * dist) then
						blocked = true
						break
					end
				end
				if blocked then
					break
				end
			end
			if blocked then
				-- két pálya-rész közti fal: keskeny sziklagerinc lesz (a kivágás után épül)
				table.insert(dividers, { P + out * 3, dir, c1 - c0 })
			else
				-- roomA/roomB: a darab közepéhez képest meddig nyúlhat egy gömb a szakaszon belül
				ridge(T, rng, P + out * 2, dir, out, c1 - c0, -mid, total - mid)
			end
		end
		if yield and i % 2 == 0 then
			task.wait()
		end
	end
	-- járható padlók fölött kivágás (0-tól felfelé), hogy a hegy sehol ne lógjon be a pályára
	for i, f in ipairs(data.floors) do
		local cf = CFrame.new(f[1], 148, f[2]) * CFrame.Angles(0, f[5], 0) -- -4..300: a hegy lábazata is (a hó-alap felszíne -4)
		T:FillBlock(cf, Vector3.new(f[3], 304, f[4]), Enum.Material.Air)
		if yield and i % 20 == 0 then
			task.wait()
		end
	end
	-- elválasztó gerincek: a fal vastagságán belül sziklafal, tetején hó-párkány, alján pár szikla
	for i, d in ipairs(dividers) do
		local C, dir, L = d[1], d[2], d[3]
		local h = 30 + 8 * math.noise(C.X / 50, C.Z / 50, 0.19)
		local frame = CFrame.fromMatrix(C, dir, up)
		T:FillBlock(frame + up * ((h - 4) / 2), Vector3.new(L + 2, h + 4, 6), Enum.Material.Rock)
		for _ = 1, 2 do
			local a = rng:NextNumber(-L / 2, L / 2)
			T:FillBall(C + dir * a + up * (h + rng:NextNumber(-1, 3)), rng:NextNumber(6, 9), Enum.Material.Snow)
		end
		local a = rng:NextNumber(-L / 2, L / 2)
		T:FillBall(C + dir * a + up * rng:NextNumber(8, h - 6), rng:NextNumber(3.5, 4.5), Enum.Material.Rock)
		if yield and i % 10 == 0 then
			task.wait()
		end
	end
	T:SetAttribute("STXMountains", signature(data))
end

-- játék közben: csak akkor épít, ha a mentett terrain nem ehhez a pályához készült
function Mountains.Ensure(root: Instance)
	local data = Mountains.Data(root)
	-- az adat kiírása (csak a futó szerveren, nem mentődik): ebből lehet Edit-ben beégetni a terraint
	local ok, json = pcall(function()
		return game:GetService("HttpService"):JSONEncode(data)
	end)
	if ok then
		local sv = Instance.new("StringValue")
		sv.Name = "STXMountainsData"
		sv.Value = json
		sv.Parent = game:GetService("ServerStorage")
	end
	if workspace.Terrain:GetAttribute("STXMountains") == signature(data) then
		Mountains.Ready = true
		return false
	end
	Mountains.BuildFromData(data, true)
	Mountains.Ready = true
	return true
end

Mountains.Signature = signature

-- a regisztrált fal-szakaszok (a hegyek helye) – a Scenery ide ültet erdőt
function Mountains.Segments()
	return segs
end

return Mountains
