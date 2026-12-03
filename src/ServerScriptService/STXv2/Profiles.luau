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
		Cash = st.Cash,
		Uncollected = 0,
		XP = 0,
		ClaimedLevel = 1,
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
		Titles = {},
		Styles = {},
		TutorialStep = st.TutorialStep,
		Deliveries = 0,
		BoostSeconds = 0,
		Daily = { SpinDay = -1, PlayDay = 0, PlaySeconds = 0, Claimed = {} },
		MusicOff = false,
		Trail = "Snow",
		TrailPicked = false,
		Quests = {},
		Seals = { LastDay = -1, Step = 0, Open = false, TitleDone = false },
		ProcessedReceipts = {},
		Stats = { Steals = 0, Hatches = 0, BossKills = 0 },
	}
end

local function reconcile(data)
	local def = Profiles.Default()
	if type(data) ~= "table" then
		return def
	end
	for k, v in pairs(def) do
		if data[k] == nil or type(data[k]) ~= type(v) then
			data[k] = v
		end
	end
	data.SchemaVersion = P.SchemaVersion
	-- régi profilok: aki még sosem választott trailt, megkapja az ingyenes alapot
	if data.Trail == "" and not data.TrailPicked then
		data.Trail = "Snow"
	end
	-- slot sanity: drop entries pointing outside the pen
	for guid, e in pairs(data.Eggs) do
		if type(e) ~= "table" or type(e.Slot) ~= "number" or e.Slot < 1 or e.Slot > data.Slots then
			data.Eggs[guid] = nil
		end
	end
	for guid, pet in pairs(data.Pets) do
		if type(pet) ~= "table" or type(pet.Slot) ~= "number" or pet.Slot < 1 or pet.Slot > data.Slots then
			data.Pets[guid] = nil
		end
	end
	return data
end

local function key(player: Player)
	return P.KeyPrefix .. player.UserId
end

-- Returns profile, errorKey
function Profiles.Load(player: Player)
	if not okStore or not store then
		if RunService:IsStudio() then
			return Profiles.Default(), nil, true
		end
		return nil, "LoadError"
	end
	local started = os.clock()
	while true do
		local busy = false
		local result
		local ok, err = pcall(function()
			result = store:UpdateAsync(key(player), function(old)
				if type(old) == "table" and type(old.SessionLock) == "table" then
					local lock = old.SessionLock
					local fresh = (os.time() - (lock.T or 0)) < P.SessionLeaseSeconds
					local timedOut = os.clock() - started > P.LoadTimeoutSeconds
					if lock.Job ~= game.JobId and fresh and not timedOut then
						busy = true
						return nil
					end
				end
				local data = reconcile(old)
				data.SessionLock = { Job = game.JobId, T = os.time() }
				return data
			end)
		end)
		if ok and result then
			return reconcile(result), nil, false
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

-- Saves; release=true clears the lease (on leave / shutdown).
function Profiles.Save(player: Player, s, release: boolean?): boolean
	if s.noSave or not store then
		return true
	end
	local profile = s.profile
	profile.SavedAt = os.time()
	for attempt = 1, P.MaxSaveRetries do
		local ok, err = pcall(function()
			store:UpdateAsync(key(player), function(old)
				if type(old) == "table" and type(old.SessionLock) == "table" and old.SessionLock.Job ~= game.JobId then
					local fresh = (os.time() - (old.SessionLock.T or 0)) < P.SessionLeaseSeconds
					if fresh then
						return nil -- another server owns it now
					end
				end
				profile.SessionLock = (not release) and { Job = game.JobId, T = os.time() } or nil
				return profile
			end)
		end)
		if ok then
			s.lastSave = os.clock()
			return true
		end
		warn("[STXv2] save failed", attempt, err)
		task.wait(P.RetrySeconds[attempt] or 4)
	end
	return false
end

return Profiles
