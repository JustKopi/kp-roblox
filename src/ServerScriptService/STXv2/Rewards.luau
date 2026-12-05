--!nonstrict
-- Steal The XMas v2 – napi szerencsekerék + játékidő-naptár (szerver oldal).
-- Profil: p.Daily = { SpinDay, PlayDay, PlaySeconds, Claimed = { [index] = true } }  (UTC nap szerint nullázódik)
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Core = require(script.Parent.Core)
local Eggs = require(script.Parent.Eggs)
local Data = Core.Data
local RC = require(ReplicatedStorage:WaitForChild("STXv2"):WaitForChild("RewardsConfig"))

local Rewards = {}
local rng = Random.new()

-- "Holiday Legend" (5 órás naptárjutalom) viselői karácsonyi aurát kapnak
-- Aura: "Christmas Aura" accessory (ingyenes Creator Store, 15646418510) – ReplicatedStorage.Assets.ChristmasAura
local AURA_TITLE = "Holiday Legend"
local AURA_ENABLED = false -- 2026-12-04: a karakter körül lebegő figurák zavaróak, kikapcsolva (a cím megmarad)
local function ensureAura(player: Player, s)
	if not AURA_ENABLED then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or char:FindFirstChild("ChristmasAura") or not (s.profile.Titles and s.profile.Titles[AURA_TITLE]) then
		return
	end
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local tpl = assets and assets:FindFirstChild("ChristmasAura")
	if tpl then
		local a = tpl:Clone()
		a.Name = "ChristmasAura"
		hum:AddAccessory(a)
	end
end

local function today(): number
	return RC.Day(os.time())
end

local function daily(p)
	local d = p.Daily
	if type(d) ~= "table" then
		d = { SpinDay = -1, PlayDay = today(), PlaySeconds = 0, Claimed = {} }
		p.Daily = d
	end
	if d.PlayDay ~= today() then
		d.PlayDay = today()
		d.PlaySeconds = 0
		d.Claimed = {}
	end
	d.Claimed = d.Claimed or {}
	return d
end
Rewards.Daily = daily

local function grant(player: Player, s, r)
	if r.Kind == "Cash" then
		local amt = math.max(r.Min or 0, math.floor((s.income or 0) * 60 * (r.Minutes or 1)))
		Core.AddCash(player, amt, "Reward")
		return "$" .. Core.Format.Money(amt)
	elseif r.Kind == "Boost" then
		local p = s.profile
		local carol = Data.Product and Data.Product.CarolBoost10
		local cap = carol and carol.MaxBankedSeconds or 14400
		local cur = p.BoostSeconds or 0
		-- ugyanaz a szabály, mint a boltban: a plafon fölött már meglévő (megvett) Boostot nem vágjuk le
		p.BoostSeconds = math.min(math.max(cap, cur), cur + r.Seconds)
		return ("x2 Boost +%d min"):format(r.Seconds // 60)
	elseif r.Kind == "Egg" then
		Eggs.GrantEgg(player, r.EggId)
		local e = Data.Egg[r.EggId]
		return e and e.Name or r.EggId
	elseif r.Kind == "Title" then
		s.profile.Titles[r.Id] = true
		return 'Title "' .. r.Id .. '"'
	end
	return ""
end

Rewards.Grant = grant -- Social (kódok, meghívás)

local function spin(player: Player, _payload, s)
	local d = daily(s.profile)
	if d.SpinDay == today() then
		return Core.Toast(player, "Already spun today – come back tomorrow!", "Warn")
	end
	d.SpinDay = today()
	local roll = rng:NextNumber() * RC.WheelTotal()
	local idx = #RC.Wheel
	for i, w in ipairs(RC.Wheel) do
		roll -= w.Weight
		if roll <= 0 then
			idx = i
			break
		end
	end
	local text = grant(player, s, RC.Wheel[idx].Reward)
	s.dirty = true
	Core.NotifyRemote:FireClient(player, "Spin", { Index = idx, Text = text })
end

local function claimPlay(player: Player, payload, s)
	local i = type(payload) == "table" and tonumber(payload.Index)
	local row = i and RC.Playtime[i]
	if not row then
		return
	end
	local d = daily(s.profile)
	if d.Claimed[tostring(i)] then
		return
	end
	if d.PlaySeconds < row.Minutes * 60 then
		return Core.Toast(player, "Keep playing to unlock this gift!", "Warn")
	end
	d.Claimed[tostring(i)] = true
	local got = {}
	for _, r in ipairs(row.Rewards) do
		table.insert(got, grant(player, s, r))
	end
	Core.Toast(player, "Gift claimed: " .. table.concat(got, " + "), "Good")
	s.dirty = true
end

-- Napi küldetések ------------------------------------------------------------------------------------------------
local function quests(p)
	local q = p.Quests
	if type(q) ~= "table" then
		q = {}
		p.Quests = q
	end
	if q.Day ~= today() then
		q.Day = today()
		q.Prog = {}
		q.Claimed = {}
	end
	q.Prog = q.Prog or {}
	q.Claimed = q.Claimed or {}
	return q
end

local function questProgress(player: Player, signal: string, amount: number)
	local s = Core.S[player]
	if not s then
		return
	end
	local q = quests(s.profile)
	for _, def in ipairs(RC.QuestsFor(today())) do
		if def.Signal == signal and not q.Claimed[def.Id] then
			local before = q.Prog[def.Id] or 0
			if before < def.Target then
				local now = math.min(def.Target, before + amount)
				q.Prog[def.Id] = now
				if now >= def.Target then
					Core.Toast(player, "Quest complete: " .. def.Text:format(def.Target // (def.Unit or 1)) .. "! Claim it in Gifts.", "Good")
					s.dirty = true
				elseif math.floor(before) ~= math.floor(now) and not def.Unit then
					s.dirty = true
				end
			end
		end
	end
end

local function claimQuest(player: Player, payload, s)
	local id = type(payload) == "table" and payload.Id
	local q = quests(s.profile)
	for _, def in ipairs(RC.QuestsFor(today())) do
		if def.Id == id then
			if q.Claimed[id] then
				return
			end
			if (q.Prog[id] or 0) < def.Target then
				return Core.Toast(player, "Not finished yet!", "Warn")
			end
			q.Claimed[id] = true
			Core.Toast(player, "Quest reward: " .. grant(player, s, def.Reward), "Good")
			s.dirty = true
			return
		end
	end
end

-- 7 pecsétes naptár ----------------------------------------------------------------------------------------------
local function seals(p)
	local z = p.Seals
	if type(z) ~= "table" then
		z = { LastDay = -1, Step = 0, Open = false, TitleDone = false }
		p.Seals = z
	end
	if z.LastDay ~= today() then
		-- új nap: a következő pecsét nyílik (kihagyott nap nem nulláz)
		if not z.Open or z.Step == 0 then
			z.Step = (z.Step or 0) % #RC.Seals + 1
		end
		z.LastDay = today()
		z.Open = true
	end
	return z
end

local function claimSeal(player: Player, _payload, s)
	local z = seals(s.profile)
	if not z.Open then
		return Core.Toast(player, "Come back tomorrow for the next seal!", "Warn")
	end
	z.Open = false
	local r = RC.Seals[z.Step]
	local got = {}
	if r.Kind == "Title" and (z.TitleDone or s.profile.Titles[r.Id]) then
		-- a cím csak egyszer jár; helyette pénz
		table.insert(got, grant(player, s, { Kind = "Cash", Minutes = 15, Min = 1500 }))
	else
		table.insert(got, grant(player, s, r))
		if r.Kind == "Title" then
			z.TitleDone = true
		end
	end
	if r.Extra then
		table.insert(got, grant(player, s, r.Extra))
	end
	Core.Toast(player, ("Day %d seal: %s"):format(z.Step, table.concat(got, " + ")), "Good")
	s.dirty = true
end

-- Barát-bónusz: +5% petjövedelem jelen lévő barátonként, max +10% ---------------------------------------------------
local friendCache = {} -- "a:b" -> bool
local function areFriends(a: Player, b: Player): boolean
	local k = math.min(a.UserId, b.UserId) .. ":" .. math.max(a.UserId, b.UserId)
	if friendCache[k] == nil then
		local ok, res = pcall(a.IsFriendsWith, a, b.UserId)
		if not ok then
			return false
		end
		friendCache[k] = res
	end
	return friendCache[k]
end

local function recomputeFriends()
	local list = game:GetService("Players"):GetPlayers()
	for _, a in ipairs(list) do
		local s = Core.S[a]
		if s then
			local n = 0
			for _, b in ipairs(list) do
				if b ~= a and b.UserId > 0 and a.UserId > 0 and areFriends(a, b) then
					n += 1
				end
			end
			local mult = 1 + math.min(2, n) * 0.05
			if s.friendMult ~= mult then
				s.friendMult = mult
				s.friends = n
				if n > 0 then
					Core.Toast(a, ("Friend bonus: +%d%% pet income!"):format(math.floor((mult - 1) * 100 + 0.5)), "Good")
				end
				s.dirty = true
			end
		end
	end
end

-- állapot a kliensnek
function Rewards.State(s)
	local d = daily(s.profile)
	local claimed, ready = {}, 0
	local by = { Gifts = 0, Quests = 0, Seals = 0 }
	for i, row in ipairs(RC.Playtime) do
		local c = d.Claimed[tostring(i)] == true
		claimed[i] = c
		if not c and d.PlaySeconds >= row.Minutes * 60 then
			ready += 1
			by.Gifts += 1
		end
	end
	local q = quests(s.profile)
	local qs = {}
	for _, def in ipairs(RC.QuestsFor(today())) do
		local prog = q.Prog[def.Id] or 0
		local done = prog >= def.Target
		local cl = q.Claimed[def.Id] == true
		if done and not cl then
			ready += 1
			by.Quests += 1
		end
		table.insert(qs, { Id = def.Id, Text = def.Text:format(def.Target // (def.Unit or 1)), Prog = math.floor(prog / (def.Unit or 1)), Target = def.Target // (def.Unit or 1), Claimed = cl, Reward = def.Reward })
	end
	local z = seals(s.profile)
	if z.Open then
		ready += 1
		by.Seals += 1
	end
	return {
		Quests = qs,
		SealStep = z.Step,
		SealOpen = z.Open,
		FriendMult = s.friendMult or 1,
		CanSpin = d.SpinDay ~= today(),
		NextReset = (today() + 1) * RC.DaySeconds - os.time(),
		PlaySeconds = math.floor(d.PlaySeconds),
		Claimed = claimed,
		Ready = ready,
		ReadyBy = by,
	}
end

function Rewards.Start()
	Core.Handle("Spin", spin)
	Core.Handle("ClaimPlay", claimPlay)
	Core.Handle("ClaimQuest", claimQuest)
	Core.Handle("ClaimSeal", claimSeal)
	Core.On("Delivered", function(player)
		questProgress(player, "Delivered", 1)
	end)
	Core.On("Hatched", function(player)
		questProgress(player, "Hatched", 1)
	end)
	Core.On("Trained", function(player, dt)
		questProgress(player, "Trained", dt or 0)
	end)
	Core.On("TrackCoin", function(player)
		questProgress(player, "TrackCoin", 1)
	end)
	Core.On("EggPicked", function(player)
		questProgress(player, "EggPicked", 1)
	end)
	Core.On("Collected", function(player)
		questProgress(player, "Collected", 1)
	end)
	local Players = game:GetService("Players")
	Players.PlayerAdded:Connect(function()
		task.delay(6, recomputeFriends)
	end)
	Players.PlayerRemoving:Connect(function()
		task.delay(1, recomputeFriends)
	end)
	task.delay(6, recomputeFriends)
	-- játékos-beállítás: háttérzene némítása (profilba mentve)
	Core.Handle("SetMusic", function(_player, payload, s)
		s.profile.MusicOff = type(payload) == "table" and payload.Off == true
		s.dirty = true
	end)
	-- beállítások menü: zene / effekt hangerő (0..1) és nyelv
	local LANGS = { en = true, hu = true, sk = true, de = true, ru = true }
	Core.Handle("SetSettings", function(_player, payload, s)
		if type(payload) ~= "table" then
			return
		end
		local st = s.profile.Settings or {}
		if type(payload.Music) == "number" and payload.Music == payload.Music then
			st.Music = math.clamp(payload.Music, 0, 1)
		end
		if type(payload.Sfx) == "number" and payload.Sfx == payload.Sfx then
			st.Sfx = math.clamp(payload.Sfx, 0, 1)
		end
		if type(payload.Lang) == "string" and LANGS[payload.Lang] then
			st.Lang = payload.Lang
		end
		-- útmutató (felirat + jelzőcsík) be/ki
		if type(payload.Guide) == "boolean" then
			st.Guide = payload.Guide
		end
		-- tutorial újra (jutalom nélkül, ha már egyszer végigment rajta)
		if payload.RestartGuide == true then
			st.Guide = true
			if (s.profile.TutorialStep or 1) > 5 then
				s.guideStep = 1
			end
		end
		s.profile.Settings = st
		s.profile.MusicOff = (st.Music or 0.6) <= 0.001
		s.dirty = true
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local dt = math.min(5, os.clock() - last)
			last = os.clock()
			for plr, s in pairs(Core.S) do
				if s.profile then
					ensureAura(plr, s)
					-- új trail feloldva → értesítés (az első automatikusan fel is kerül)
					local Shop = require(script.Parent.Shop)
					local owned = Shop.TrailsOwned(s)
					if s.trailKnown then
						for id in pairs(owned) do
							if not s.trailKnown[id] then
								local T = require(ReplicatedStorage.STXv2.TrailConfig)
								Core.Toast(plr, "New trail unlocked: " .. T.ById[id].Name .. "! Equip it in Styles.", "Good")
								local cur = s.profile.Trail or ""
								if cur == "" and not s.profile.TrailPicked then
									s.profile.Trail = id
									Shop.ApplyStyles(plr)
								end
								s.dirty = true
							end
						end
					end
					s.trailKnown = owned
					local d = daily(s.profile)
					local before = d.PlaySeconds
					d.PlaySeconds += dt
					-- újra rajzolás 15 mp-enként és amikor új ajándék nyílik
					local crossed = false
					for _, row in ipairs(RC.Playtime) do
						local t = row.Minutes * 60
						if before < t and d.PlaySeconds >= t then
							crossed = true
						end
					end
					if crossed or math.floor(before / 15) ~= math.floor(d.PlaySeconds / 15) then
						s.dirty = true
					end
				end
			end
		end
	end)
end

return Rewards
