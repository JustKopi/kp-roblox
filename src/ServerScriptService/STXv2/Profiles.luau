--!nonstrict
-- Steal The XMas v2 – DataStore profiles with a simple session lease.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Core = require(script.Parent.Core)
local Config = Core.Config
local P = Config.Persistence

local Profiles = {}

local store
local okStore = pcall(function()
	store = DataStoreService:GetDataStore(P.StoreName)
end)

function Profiles.Default()
	local st = Config.Starting
	return {
		SchemaVersion = P.SchemaVersion,
		WipeVersion = 1, -- keep equal to WIPE_VERSION below
		Cash = st.Cash,
		Uncollected = 0,
		Speed = 0,
		Rebirths = 0,
		TreadmillTier = st.TreadmillTier,
		Slots = st.Slots,
		Hatchers = st.Hatchers,
		HouseTier = st.HouseTier,
		LauncherTier = st.LauncherTier,
		Pets = {},
		Eggs = {},
		Collection = {},
		IndexClaims = {}, -- ["<biom>"] = true: begyűjtött Index biom-jutalom
		Titles = {},
		Styles = {},
		TutorialStep = st.TutorialStep,
		Deliveries = 0,
		BoostSeconds = 0,
		Daily = { SpinDay = -1, PlayDay = 0, PlaySeconds = 0, Claimed = {} },
		MusicOff = false,
		Settings = { Music = 0.6, Sfx = 1, Lang = "en" }, -- beállítások menü (hangerők 0..1, nyelv)
		Trail = "",
		TrailPicked = false,
		Quests = {},
		Seals = { LastDay = -1, Step = 0, Open = false, TitleDone = false },
		ProcessedReceipts = {},
		Stats = { Steals = 0, Hatches = 0, BossKills = 0 },
		-- Economy V3 (design/ECONOMY_V3.md 6.)
		EconomyVersion = 3,
		LegacyRun = false, -- régi (V2) mentés: az első V3 rebirthig nincs tier-korlát és online/hatch feltétel
		RunOnlineSeconds = 0, -- e körben (rebirth óta) online töltött idő
		RunHatches = 0, -- e körben kikelt petek
		NextJobAcceptAt = 0, -- Gift Delivery cooldown (UTC)
		LoopCashTokens = 0, -- Jingle Loop körpénz-keret
		-- Fegyverek (design/WEAPONS.md): tartós tulajdon, rebirth után is megmarad
		WeaponDataVersion = 1,
		Weapons = { W01 = true }, -- megvett hóvetők
		Weapon = "W01", -- felszerelt hóvető
		Snowballs = { SnowFluff = true }, -- megvett hógolyó-receptek
		Snowball = "SnowFluff", -- aktív recept
		Specials = {}, -- megvett dobható eszközök
		Special = "", -- felszerelt dobható ("" = nincs)
		Mailbox = {}, -- tele karámnál ide kerülnek a jutalom-díszek (később automatikusan átvehetők)
		MiniCooldowns = {}, -- mini-boss jutalom cooldown (UTC), szerverváltással sem kerülhető meg
		-- Progression V4 (design/PROGRESSION_V4.md)
		ProgressionVersion = 4,
		RunNests = {}, -- e körben (rebirth óta) hazavitt tojások fészek-azonosítói (rebirth-követelmény)
		IncomeGrandfather = 1, -- régi profil: a migráláskori rebirth-jövedelemszorzó (ha nagyobb az újnál)
		Licenses = { B1 = true }, -- V4 edzési licencek (biomonként végleges)
		LicenseCredit = 0, -- régi futópad-költés: a licencek árából levonható (Cash-visszatérítés nincs)
		-- V4 pajta: Slots = kapacitás (Config.BarnCapacity), ebből számolva
		BarnVersion = 1,
		PurchasedSlots = 0, -- megvett extra helyek száma (0..14)
		LockBuys = 0, -- megvett +5 mp zár-bővítések (legfeljebb a rebirthök száma)
		LegacyExtraSlots = 0, -- régi fizetős/egyedi extra helyek
		Overflow = {}, -- GUID -> { Kind = "Pet"|"Egg", Rec = ... }: hely nélkül maradt tárgyak, sosem törlődnek
		-- Robux-katalógus
		PaidSlots = 0, -- Extra Pen Slot termékkel vett helyek (0..PaidSlotsMax)
		ProductBuys = {}, -- fejlesztői termékek: hányszor vette meg (a bolt "megvéve N×" jelzéséhez)
		SecondChances = 0, -- tárolt Second Chance töltetek (elkapásnál automatikusan)
		ShieldUntil = 0, -- Snow Shield vége (UTC): addig nem lehet a karámból lopni
		HatchTokens = 0, -- Instant Hatch: a következő keltetés-tickben egy dísz azonnal kikel
		HatchAllTokens = 0, -- Hatch Everything: minden dísz azonnal kikel
		StarterPackBought = false,
		MegaPackBought = false,
		RedeemedCodes = {}, -- beváltott kódok (Social.luau)
		Invited = {}, -- akik a meghívásával jöttek (meghívottanként egyszer jár jutalom)
		InvitedBonus = false, -- meghívóval érkezett új játékos kezdő boostja
		FirstJoin = os.time(), -- kezdőcsomag-ajánlat ablaka (régi profil: az első ilyen betöltés ideje)
	}
end

-- 2026-12-07 economy wipe: progress resets, Robux purchases and settings stay, veterans get a gift.
local WIPE_VERSION = 1
local WIPE_KEEP = {
	"Settings", "MusicOff", "TutorialStep", "ProcessedReceipts", "ProductBuys", "PaidSlots", "LegacyExtraSlots",
	"SecondChances", "ShieldUntil", "HatchTokens", "HatchAllTokens", "StarterPackBought", "MegaPackBought",
	"RedeemedCodes", "Invited", "InvitedBonus", "FirstJoin", "Titles", "Styles", "Trail", "TrailPicked", "BoostSeconds",
}
-- tier by old wealth: 1 = reached B3 or paid for something, 2 = B5 or a rebirth, 3 = 3+ rebirths
local WIPE_GIFTS = {
	{ Cash = 5000, BoostSeconds = 1800, Eggs = { "E05" } },
	-- cash stays under Rebirth 1 ($40K) so the gift is a head start, not a free rebirth
	{ Cash = 15000, BoostSeconds = 3600, Eggs = { "E07", "E09" }, Title = "Pioneer" },
	{ Cash = 25000, BoostSeconds = 7200, Eggs = { "E09", "E14" }, Title = "Pioneer" },
}

Profiles.WipeGifts = WIPE_GIFTS

local function wipeTier(old): number
	local r = tonumber(old.Rebirths) or 0
	local sp = tonumber(old.Speed) or 0
	if r >= 3 then
		return 3
	elseif r >= 1 or sp >= 14000 then
		return 2
	elseif sp >= 2000 or (type(old.ProductBuys) == "table" and next(old.ProductBuys) ~= nil) then
		return 1
	end
	return 0
end

local function wipe(old)
	local data = Profiles.Default()
	for _, k in ipairs(WIPE_KEEP) do
		if old[k] ~= nil and type(old[k]) == type(data[k]) then
			data[k] = old[k]
		end
	end
	local hadProgress = (tonumber(old.Speed) or 0) > 0 or (tonumber(old.Rebirths) or 0) > 0
		or (type(old.Pets) == "table" and next(old.Pets) ~= nil)
	local tier = wipeTier(old)
	local gift = WIPE_GIFTS[tier]
	if gift then
		data.Cash += gift.Cash
		data.BoostSeconds += gift.BoostSeconds
		for _, id in ipairs(gift.Eggs) do
			table.insert(data.Mailbox, { EggId = id, At = os.time() })
		end
		if gift.Title then
			data.Titles[gift.Title] = true
		end
	end
	if hadProgress or gift then
		data.WipeNotice = tier
	end
	return data
end

local function reconcile(data)
	local def = Profiles.Default()
	if type(data) ~= "table" then
		return def
	end
	if data.WipeVersion ~= WIPE_VERSION then
		data = wipe(data)
	end
	-- V2 -> V3 migráció: a meglévő haladás megmarad, csak a legacy jelzőt kapja meg
	if data.EconomyVersion == nil then
		local hasProgress = (tonumber(data.Speed) or 0) > 0 or (tonumber(data.Rebirths) or 0) > 0 or (type(data.Pets) == "table" and next(data.Pets) ~= nil)
		data.EconomyVersion = 3
		data.LegacyRun = hasProgress
	end
	-- V3 -> V4 migráció: rebirth-szám, Speed, pénz, XP marad; a régi 1+.15·r jövedelemszorzó nem csökken,
	-- és minden meglévő pet a következő önkéntes rebirth-ig aktív (nem lesz szunnyadó)
	if data.ProgressionVersion == nil then
		local oldR = math.clamp(math.floor(tonumber(data.Rebirths) or 0), 0, 5)
		data.IncomeGrandfather = oldR > 0 and (1 + 0.15 * oldR) or 1
		if type(data.Pets) == "table" then
			for _, pet in pairs(data.Pets) do
				if type(pet) == "table" then
					pet.LegacyActive = true
				end
			end
		end
		data.RunNests = {}
		data.ProgressionVersion = 4
	end
	-- V4 pajta: régi 3+s hely -> s megvett hely; a kapacitás 6+s+rebirth lesz, a keltető legalább 2
	if data.BarnVersion == nil then
		local oldSlots = math.clamp(math.floor(tonumber(data.Slots) or 3), 3, 12)
		data.PurchasedSlots = oldSlots - 3
		data.LegacyExtraSlots = 0
		data.Hatchers = math.max(2, math.floor(tonumber(data.Hatchers) or 1))
		data.BarnVersion = 1
	end
	-- V4 licencek: a megvett régi futópadok ára licenc-jóváírás lesz (külön jelző, a korábban migrált profiloknak is)
	if type(data.Licenses) ~= "table" then
		local credit = 0
		local tier = math.clamp(math.floor(tonumber(data.TreadmillTier) or 1), 1, #Config.Treadmills)
		for i = 2, tier do
			credit += Config.Treadmills[i].Price or 0
		end
		data.LicenseCredit = credit
		data.Licenses = { B1 = true }
	end
	-- régi launcher -> új fegyverek: a régi tierig minden fő fegyver jár (L3: W01+W03+W05), a legjobb felszerelve
	if data.WeaponDataVersion == nil then
		local map = Config.Weapons.Migration.LauncherTierToWeapon
		local tier = math.clamp(math.floor(tonumber(data.LauncherTier) or 1), 1, #map)
		data.Weapons = type(data.Weapons) == "table" and data.Weapons or {}
		for i = 1, tier do
			data.Weapons[map[i]] = true
		end
		data.Weapon = map[tier]
		data.WeaponDataVersion = 1
	end
	for k, v in pairs(def) do
		if data[k] == nil or type(data[k]) ~= type(v) then
			data[k] = v
		end
	end
	data.SchemaVersion = P.SchemaVersion
	-- a régi ingyenes "Snow" trail megszűnt: aki azt viselte, trail nélkül folytatja
	if data.Trail == "Snow" then
		data.Trail = ""
	end
	-- fegyver sanity: ismeretlen / nem birtokolt felszerelés -> alap
	local WB = Config.Weapons.ById
	data.Weapons.W01 = true
	data.Snowballs.SnowFluff = true
	if not (WB[data.Weapon] and data.Weapons[data.Weapon]) then
		data.Weapon = "W01"
	end
	if not (WB[data.Snowball] and data.Snowballs[data.Snowball]) then
		data.Snowball = "SnowFluff"
	end
	if data.Special ~= "" and not (WB[data.Special] and data.Specials[data.Special]) then
		data.Special = ""
	end
	-- V4 pajta: kapacitás újraszámolása, keltetők 2..6
	data.Slots = Config.BarnCapacity(data)
	data.Hatchers = math.clamp(math.floor(tonumber(data.Hatchers) or 2), Config.Base.StartingHatchers, Config.Base.MaxHatchers)
	-- slot sanity: SOHA nem törlünk. Hibás / ütköző / kapacitáson kívüli helyű tárgy a legkisebb szabad helyre
	-- kerül; ha nincs hely, a tartós Overflow-ba, ahonnan a következő betöltéskor (szabad helyre) visszakerül.
	local used, misplaced = {}, {}
	local function check(kind, list)
		for guid, rec in pairs(list) do
			if type(rec) ~= "table" then
				list[guid] = nil -- nem rekord (sérült adat): nincs mit megőrizni
			elseif type(rec.Slot) ~= "number" or rec.Slot < 1 or rec.Slot > data.Slots or rec.Slot % 1 ~= 0 or used[rec.Slot] then
				table.insert(misplaced, { Kind = kind, GUID = guid, Rec = rec })
				list[guid] = nil
			else
				used[rec.Slot] = true
			end
		end
	end
	check("Pet", data.Pets)
	check("Egg", data.Eggs)
	for guid, o in pairs(data.Overflow) do
		if type(o) == "table" and type(o.Rec) == "table" then
			table.insert(misplaced, { Kind = o.Kind, GUID = guid, Rec = o.Rec })
		end
		data.Overflow[guid] = nil
	end
	local nextFree = 1
	for _, m in ipairs(misplaced) do
		while nextFree <= data.Slots and used[nextFree] do
			nextFree += 1
		end
		if nextFree <= data.Slots then
			m.Rec.Slot = nextFree
			used[nextFree] = true;
			(m.Kind == "Egg" and data.Eggs or data.Pets)[m.GUID] = m.Rec
		else
			data.Overflow[m.GUID] = { Kind = m.Kind, Rec = m.Rec }
		end
	end
	return data
end

Profiles._Reconcile = reconcile -- csak a ProfilesTest használja

local function key(player: Player)
	return P.KeyPrefix .. player.UserId
end

-- Lopott díszek "sírköve": a tulajdonos profiljából a következő betöltéskor törlendő GUID-ok.
-- A tolvaj új GUID-dal kapja meg a díszt, így részleges mentésnél sem lehet duplikáció.
local function xferKey(userId: number)
	return "xfer:" .. userId
end
local XFER_MAX = 200

-- Tartós bejegyzés: ennek a GUID-nak a díszét a tulajdonos elvesztette. true = sikerült.
function Profiles.RecordTransfer(ownerUserId: number, guid: string): boolean
	if not okStore or not store then
		return RunService:IsStudio()
	end
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			store:UpdateAsync(xferKey(ownerUserId), function(old)
				local list = type(old) == "table" and old or {}
				if not table.find(list, guid) then
					table.insert(list, guid)
				end
				while #list > XFER_MAX do
					table.remove(list, 1)
				end
				return list
			end)
		end)
		if ok then
			return true
		end
		warn("[STXv2] transfer record failed", attempt, err)
		task.wait(attempt)
	end
	return false
end

-- Adattörlési kérés (Right to Erasure): a játékos mentése és lopás-naplója. true = sikerült.
function Profiles.Erase(userId: number): boolean
	if not okStore or not store then
		return false
	end
	local ok1 = pcall(store.RemoveAsync, store, P.KeyPrefix .. userId)
	local ok2 = pcall(store.RemoveAsync, store, xferKey(userId))
	return ok1 and ok2
end

-- betöltéskor: a sírkövezett díszek törlése (idempotens; a GUID soha nem kerül vissza ugyanígy)
local function applyTransfers(player: Player, data)
	local ok, list = pcall(function()
		return store:GetAsync(xferKey(player.UserId))
	end)
	if ok and type(list) == "table" then
		for _, guid in ipairs(list) do
			data.Eggs[guid] = nil
			data.Pets[guid] = nil -- 2026-12-07: a petek is lophatók
		end
	end
end

-- Egy játékos mentései sorban futnak; a folyamatban lévő kiengedés alatt nem lehet újra betölteni.
local releasing = {} -- [userId] = true

-- Returns profile, errorKey, noSave
-- Zár: { Job, Session, T }. Másik szerver friss (lease-en belüli) zárját NEM vesszük el várakozással:
-- csak elévült zárat (a másik szerver leállt / nem tudott menteni) vagy saját, már kiengedett munkamenetét.
function Profiles.Load(player: Player)
	if not okStore or not store then
		if RunService:IsStudio() then
			return Profiles.Default(), nil, true
		end
		return nil, "LoadError"
	end
	local started = os.clock()
	while releasing[player.UserId] and os.clock() - started < P.BindToCloseBudgetSeconds do
		task.wait(0.5)
	end
	local session = game:GetService("HttpService"):GenerateGUID(false)
	while true do
		local busy = false
		local result
		local ok, err = pcall(function()
			result = store:UpdateAsync(key(player), function(old)
				busy = false
				if type(old) == "table" and type(old.SessionLock) == "table" then
					local lock = old.SessionLock
					local stale = (os.time() - (tonumber(lock.T) or 0)) >= P.SessionLeaseSeconds
					local sameServerOld = lock.Job == game.JobId and not releasing[player.UserId]
					if not stale and not sameServerOld then
						busy = true
						return nil
					end
				end
				local data = reconcile(old)
				data.SessionLock = { Job = game.JobId, Session = session, T = os.time() }
				return data
			end)
		end)
		if ok and result then
			local data = reconcile(result)
			applyTransfers(player, data)
			return data, nil, false, session
		end
		if not ok then
			warn("[STXv2] load failed", err)
			if RunService:IsStudio() and tostring(err):find("API") then
				return Profiles.Default(), nil, true
			end
		end
		if os.clock() - started > P.LoadTimeoutSeconds + 10 then
			return nil, busy and "ProfileBusy" or "LoadError"
		end
		if not player.Parent then
			return nil, "Left"
		end
		task.wait(busy and 4 or 2)
	end
end

-- A zár elvesztése (másik szerver vette át): a játékos nem módosíthat tovább, kirúgjuk mentés nélkül.
local function lockLost(player: Player, s)
	if s.lockLost then
		return
	end
	s.lockLost = true
	s.noSave = true
	warn("[STXv2] session lock lost for", player.UserId)
	if player.Parent then
		player:Kick("Your save was opened on another server. Please rejoin.")
	end
end
Profiles.LockLost = lockLost

-- Saves; release=true clears the lease (on leave / shutdown). Csak ténylegesen megírt adat számít sikernek.
function Profiles.Save(player: Player, s, release: boolean?): boolean
	if s.noSave or not store then
		return not s.lockLost
	end
	-- egyszerre egy mentés játékosonként; a várakozó a legfrissebb állapotot írja
	while s.saving do
		task.wait(0.1)
	end
	if s.noSave then
		return not s.lockLost
	end
	s.saving = true
	if release then
		releasing[player.UserId] = true
	end
	local profile = s.profile
	profile.SavedAt = os.time()
	local success, lost = false, false
	for attempt = 1, P.MaxSaveRetries do
		local wrote = false
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function(old)
				wrote, lost = false, false
				local lock = type(old) == "table" and old.SessionLock or nil
				-- csak a saját munkamenetünk írhat; ha más vette át (vagy már kiengedte), nem írunk felül
				if type(lock) ~= "table" or lock.Job ~= game.JobId or (s.session and lock.Session ~= s.session) then
					if type(old) == "table" then
						lost = true
						return nil
					end
				end
				profile.SessionLock = (not release) and { Job = game.JobId, Session = s.session, T = os.time() } or nil
				wrote = true
				return profile
			end)
		end)
		if ok and wrote then
			success = true
			break
		end
		if ok and lost then
			break
		end
		warn("[STXv2] save failed", attempt, err)
		task.wait(P.RetrySeconds[attempt] or 4)
	end
	if success then
		s.lastSave = os.clock()
		s.dirty = false
	end
	s.saving = false
	if release then
		releasing[player.UserId] = nil
	end
	if lost then
		lockLost(player, s)
	end
	return success
end

-- Ha sokáig nem sikerül menteni, a lease lejárhat és egy másik szerver jogosan átveheti a profilt:
-- ilyenkor ezen a szerveren már nem szabad gazdaságilag módosítani.
function Profiles.CheckLease(player: Player, s)
	if s.noSave or s.lockLost then
		return
	end
	if os.clock() - (s.lastSave or 0) > P.SessionLeaseSeconds - 20 then
		lockLost(player, s)
	end
end

return Profiles
