--!nonstrict
-- Steal The XMas v2 – díszített íves kapuk (Codex-modellek: ServerStorage.STXModels).
-- Minden kapu és kapuszerű építmény ezt használja: biomkapuk, pályaívek, alagutak, edzőterület, Jingle Loop, aréna.
-- A modellek origója a két láb közötti felezőpont a talajon, az ív a helyi X tengely mentén ível át.
local ServerStorage = game:GetService("ServerStorage")

local Arches = {}

-- a lábak belső távolsága 1-es méretarányon
Arches.InnerWidth = {
	Gate_Training = 172,
	Gate_JingleLoop = 25,
}
local DEFAULT_INNER = 98 -- Gate_B01..B15

local SIGN_PARTS = { BiomeSign = true, Sign = true, SignBorder = true, SignHanger = true }

function Arches.Has(name: string): boolean
	local f = ServerStorage:FindFirstChild("STXModels")
	return f ~= nil and f:FindFirstChild(name) ~= nil
end

-- opts:
--   Width  : kívánt belső szélesség (a modell egyenletesen skálázódik); nil = eredeti méret
--   Texts  : { Title = "...", Subtitle = "..." }; nil = a tábla a függesztőkkel együtt lekerül
--   Lights : false = a PointLightok törlése (sok kapunál teljesítmény miatt); az égők Neonja és villogása marad
--   Lite   : true = könnyített változat (sok ismétlődő kapunál): a girland minden második ága és bogyója
--            elmarad, a megmaradó ágak nagyobbak, így messziről ugyanolyan dús
--   CFrame : a talaj közepe (a modell pivotja ide kerül)
--   Parent
function Arches.Make(name: string, opts): Model?
	opts = opts or {}
	local f = ServerStorage:FindFirstChild("STXModels")
	local t = f and f:FindFirstChild(name)
	if not t then
		return nil
	end
	local m = t:Clone()
	m.Name = opts.Name or name
	local root = m:FindFirstChild("Root", true)
	if root and root:IsA("BasePart") then
		m.PrimaryPart = root
	end
	if not m.PrimaryPart then
		local cf, size = m:GetBoundingBox()
		m.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
	end
	if not opts.Texts then
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and SIGN_PARTS[d.Name] and d.Parent then
				d:Destroy()
			end
		end
	end
	if opts.Lite then
		local seen = { FirSprig = 0, HollyBerry = 0 }
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("BasePart") and seen[d.Name] then
				seen[d.Name] += 1
				if seen[d.Name] % 2 == 0 then
					d:Destroy()
				elseif d.Name == "FirSprig" then
					d.Size *= 1.3
				end
			end
		end
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("PointLight") and opts.Lights == false then
			d:Destroy()
		elseif d:IsA("SurfaceGui") then
			-- a TextScaled 100 px-nél megáll: kisebb PixelsPerStud mellett tölti ki a felirat a táblát
			d.PixelsPerStud = 14
		elseif d:IsA("TextLabel") and opts.Texts and opts.Texts[d.Name] then
			d.Text = opts.Texts[d.Name]
		elseif d:IsA("BasePart") and d.Transparency < 1 then
			-- ütközés: a lábak, az ív és a tábla szilárd; az apró díszek (égők, girland-levelek) nem
			local big = math.max(d.Size.X, d.Size.Y, d.Size.Z) >= 2 and not d:GetAttribute("LightGroup")
			d.CanCollide = big
			d.CanQuery = big
			d.CanTouch = false
			d.CastShadow = big
		end
	end
	if opts.Width then
		local base = Arches.InnerWidth[name] or DEFAULT_INNER
		local s = opts.Width / base
		if math.abs(s - 1) > 0.01 then
			m:ScaleTo(s)
		end
	end
	if opts.CFrame then
		m:PivotTo(opts.CFrame)
	end
	if opts.Parent then
		m.Parent = opts.Parent
	end
	return m
end

-- egy változatos biomkapu-név (Gate_B01..B15)
function Arches.Variant(i: number): string
	return ("Gate_B%02d"):format((math.floor(i) - 1) % 15 + 1)
end

return Arches
