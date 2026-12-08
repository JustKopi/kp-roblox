--!nonstrict
-- Steal The XMas v2 – a "tojások" karácsonyfa-gömbdíszként jelennek meg.
-- A GameConfig tojásreceptjeit (Shell + UpperShell + Cap + díszítés) futásidőben kerek gömbdísszé alakítja:
-- fényes gömb, arany kupak + akasztó, a díszítések (szalag, csíkok, ékkövek, korona) a gömb felületére igazítva.
-- Belső azonosítók (E01.., Data.Egg, EggGUID) változatlanok, így a mentések kompatibilisek maradnak.
local Ornament = {}

local CY = 2.9 -- gömb középpontja (talp = 0)
local R = 2.6 -- gömb sugara
local GOLD = { 255, 202, 91 }

local function copy(t)
	local n = {}
	for k, v in pairs(t) do
		n[k] = type(v) == "table" and copy(v) or v
	end
	return n
end

local function part(name, shape, size, rgb, material, offset, rotation)
	return {
		Name = name,
		Shape = shape,
		Size = size,
		RGB = rgb,
		Material = material,
		Offset = offset,
		Rotation = rotation or { 0, 0, 0 },
		Transparency = 0,
		CanCollide = false,
	}
end

-- gömbfelületi gyűrű átmérője y magasságban (kicsit kívül, hogy ne villogjon)
local function ringDia(y)
	local dy = y - CY
	return math.sqrt(math.max(0.2, R * R - dy * dy)) * 2 + 0.15
end

local cache = {}

function Ornament.Recipe(eggRecipe, key: string?)
	if key and cache[key] then
		return cache[key]
	end
	-- a heist-fák díszei maguk a fák (TreeLook): nem lesz belőlük gömb
	if eggRecipe[1] and eggRecipe[1].Name == "TreeTrunk" then
		return eggRecipe
	end
	local shell
	for _, r in ipairs(eggRecipe) do
		if r.Name == "Shell" then
			shell = r
		end
	end
	local col = shell and shell.RGB or { 211, 64, 82 }
	local out = {
		part("Shell", "Ball", { R * 2, R * 2, R * 2 }, col, "Glass", { 0, CY, 0 }),
		part("Cap", "Cylinder", { 0.9, 1.8, 1.8 }, GOLD, "Metal", { 0, CY + R + 0.25, 0 }, { 0, 0, 90 }),
		part("Hook", "Cylinder", { 0.3, 1.2, 1.2 }, GOLD, "Metal", { 0, CY + R + 1.15, 0 }, { 0, 90, 0 }),
	}
	local jewel = 0
	for _, r0 in ipairs(eggRecipe) do
		local n = r0.Name
		if n == "Shell" or n == "UpperShell" or n == "Cap" then
			continue
		end
		local r = copy(r0)
		local o = r.Offset or { 0, 0, 0 }
		if n == "Band" then
			-- egyenlítői szalag
			table.insert(out, part("Band", "Cylinder", { 0.45, ringDia(CY), ringDia(CY) }, r.RGB, r.Material, { 0, CY, 0 }, { 0, 0, 90 }))
		elseif n == "WrapX" then
			table.insert(out, part("Band", "Cylinder", { 0.5, ringDia(CY), ringDia(CY) }, r.RGB, r.Material, { 0, CY, 0 }, { 0, 0, 90 }))
		elseif n == "WrapZ" then
			-- függőleges szalag (a henger tengelye X → YZ síkú gyűrű)
			table.insert(out, part("WrapZ", "Cylinder", { 0.5, R * 2 + 0.2, R * 2 + 0.2 }, r.RGB, r.Material, { 0, CY, 0 }, { 0, 0, 0 }))
		elseif n == "BowL" or n == "BowR" then
			r.Offset = { o[1], CY + R + 0.35, o[3] }
			table.insert(out, r)
		elseif n:find("^CandyStripe") then
			local y = ({ CandyStripe1 = CY - 1.35, CandyStripe2 = CY, CandyStripe3 = CY + 1.35 })[n] or CY
			table.insert(out, part(n, "Cylinder", { 0.4, ringDia(y), ringDia(y) }, r.RGB, r.Material, { 0, y, 0 }, { 0, 0, 90 }))
		elseif n:find("^Crystal") then
			-- ékkövek körben az egyenlítőn
			local a = jewel * math.pi / 2 + math.pi / 4
			jewel += 1
			table.insert(out, part(n, "Ball", { 1.1, 1.1, 1.1 }, r.RGB, "Neon", { math.cos(a) * (R + 0.1), CY, math.sin(a) * (R + 0.1) }))
		elseif n == "CrownBand" then
			local y = CY + 1.95
			table.insert(out, part("CrownBand", "Cylinder", { 0.35, ringDia(y), ringDia(y) }, r.RGB, r.Material, { 0, y, 0 }, { 0, 0, 90 }))
		elseif n:find("^CrownPoint") then
			r.Offset = { o[1], CY + 2.45, o[3] }
			table.insert(out, r)
		else
			table.insert(out, r)
		end
	end
	if key then
		cache[key] = out
	end
	return out
end

return Ornament
