--!strict
-- Steal The XMas v2 – napi szerencsekerék és játékidő-naptár (megosztott: a szerver oszt, a kliens mutat).
-- Jutalomfajták:
--   { Kind = "Cash", Minutes = n, Min = $ }  -> n perc jelenlegi bevétel, de legalább Min
--   { Kind = "Boost", Seconds = n }          -> Carol Boost (x2 edzés) ennyi másodpercre
--   { Kind = "Egg", EggId = "E05" }          -> tojás a karámba (tele karám esetén pénz)
--   { Kind = "Title", Id = "..." }           -> cím (profil Titles)
local RC = {}

RC.DaySeconds = 86400 -- UTC napváltáskor nullázódik a pörgetés és a naptár

-- Napi kerék: 1 ingyenes pörgetés naponta. Weight = esély-súly (a kliens %-ban mutatja).
RC.Wheel = {
	{ Name = "Cash Sack", Reward = { Kind = "Cash", Minutes = 5, Min = 250 }, Weight = 30, Color = { 90, 210, 90 } },
	{ Name = "Speed Boost", Reward = { Kind = "Boost", Seconds = 300 }, Weight = 18, Color = { 80, 170, 255 } },
	{ Name = "Holly Ornament", Reward = { Kind = "Egg", EggId = "E03" }, Weight = 14, Color = { 240, 90, 90 } },
	{ Name = "Big Cash", Reward = { Kind = "Cash", Minutes = 15, Min = 750 }, Weight = 20, Color = { 60, 180, 70 } },
	{ Name = "Tinsel Ornament", Reward = { Kind = "Egg", EggId = "E05" }, Weight = 9, Color = { 170, 100, 255 } },
	{ Name = "Mega Boost", Reward = { Kind = "Boost", Seconds = 900 }, Weight = 5, Color = { 40, 120, 255 } },
	{ Name = "Lantern Ornament", Reward = { Kind = "Egg", EggId = "E09" }, Weight = 3, Color = { 255, 120, 220 } },
	{ Name = "JACKPOT", Reward = { Kind = "Egg", EggId = "E10" }, Weight = 1, Color = { 255, 200, 40 } },
}

-- Játékidő-naptár: a mai online idő alapján nyílnak, egyre jobb jutalmak.
RC.Playtime = {
	{ Minutes = 2, Rewards = { { Kind = "Cash", Minutes = 2, Min = 100 } } },
	{ Minutes = 5, Rewards = { { Kind = "Boost", Seconds = 180 } } },
	{ Minutes = 10, Rewards = { { Kind = "Egg", EggId = "E02" } } },
	{ Minutes = 15, Rewards = { { Kind = "Cash", Minutes = 10, Min = 500 } } },
	{ Minutes = 25, Rewards = { { Kind = "Egg", EggId = "E06" } } },
	{ Minutes = 30, Rewards = { { Kind = "Boost", Seconds = 600 } } },
	{ Minutes = 45, Rewards = { { Kind = "Egg", EggId = "E07" } } },
	{ Minutes = 60, Rewards = { { Kind = "Cash", Minutes = 30, Min = 2500 }, { Kind = "Boost", Seconds = 600 } } },
	{ Minutes = 120, Rewards = { { Kind = "Egg", EggId = "E12" } } },
	{ Minutes = 180, Rewards = { { Kind = "Egg", EggId = "E14" }, { Kind = "Cash", Minutes = 60, Min = 10000 } } },
	{ Minutes = 300, Rewards = { { Kind = "Egg", EggId = "E15" }, { Kind = "Title", Id = "Holiday Legend" } } },
}

-- Napi küldetések: minden UTC nap 3 feladat a készletből (napi seed alapján, mindenkinek ugyanaz).
-- Signal = szerveres Core.Fire jel; Amount: "count" = darab, "dt" = másodperc
RC.QuestsPerDay = 3
RC.Quests = {
	{ Id = "Deliver", Text = "Bring %d ornaments home", Signal = "Delivered", Target = 2, Reward = { Kind = "Cash", Minutes = 5, Min = 300 } },
	{ Id = "Hatch", Text = "Hatch %d pet", Signal = "Hatched", Target = 1, Reward = { Kind = "Boost", Seconds = 300 } },
	{ Id = "Train", Text = "Train on a treadmill for %d min", Signal = "Trained", Target = 180, Unit = 60, Reward = { Kind = "Cash", Minutes = 3, Min = 200 } },
	{ Id = "Coins", Text = "Grab %d candy coins on the track", Signal = "TrackCoin", Target = 10, Reward = { Kind = "Boost", Seconds = 180 } },
	{ Id = "Pick", Text = "Pick up %d ornaments from nests", Signal = "EggPicked", Target = 3, Reward = { Kind = "Egg", EggId = "E02" } },
	{ Id = "Collect", Text = "Collect cash from your pen %d times", Signal = "Collected", Target = 3, Reward = { Kind = "Cash", Minutes = 4, Min = 250 } },
}

-- 7 pecsétes visszatérési naptár: minden új napon, amikor belépsz, nyílik a következő pecsét.
-- Kihagyott nap nem nulláz; a 7. után újrakezdődik (a cím csak egyszer jár).
RC.Seals = {
	{ Kind = "Cash", Minutes = 3, Min = 200 },
	{ Kind = "Boost", Seconds = 300 },
	{ Kind = "Egg", EggId = "E03" },
	{ Kind = "Cash", Minutes = 10, Min = 800 },
	{ Kind = "Boost", Seconds = 900 },
	{ Kind = "Egg", EggId = "E06" },
	{ Kind = "Title", Id = "Jolly Regular", Extra = { Kind = "Egg", EggId = "E09" } },
}

function RC.QuestsFor(day: number)
	local r = Random.new(day * 7919 + 13)
	local pool = table.clone(RC.Quests)
	local out = {}
	for _ = 1, math.min(RC.QuestsPerDay, #pool) do
		table.insert(out, table.remove(pool, r:NextInteger(1, #pool)))
	end
	return out
end

function RC.Day(unix: number): number
	return unix // RC.DaySeconds
end

function RC.WheelTotal(): number
	local t = 0
	for _, w in ipairs(RC.Wheel) do
		t += w.Weight
	end
	return t
end

-- rövid, kiírható szöveg egy jutalomhoz (eggName: EggId -> név, rarity)
function RC.Describe(r, eggName: ((string) -> (string, string?))?): string
	if r.Kind == "Cash" then
		return ("Cash x%d min"):format(r.Minutes)
	elseif r.Kind == "Boost" then
		return ("x2 Boost %d min"):format(r.Seconds // 60)
	elseif r.Kind == "Egg" then
		if eggName then
			local n, rar = eggName(r.EggId)
			return n .. (rar and (" (" .. rar .. ")") or "")
		end
		return "Ornament " .. r.EggId
	elseif r.Kind == "Title" then
		return 'Title "' .. r.Id .. '"'
	end
	return "?"
end

function RC.DescribeAll(list, eggName): string
	local parts = {}
	for _, r in ipairs(list) do
		table.insert(parts, RC.Describe(r, eggName))
	end
	return table.concat(parts, " + ")
end

return RC
