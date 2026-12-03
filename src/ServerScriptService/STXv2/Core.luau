--!nonstrict
-- Steal The XMas v2 – shared server state: sessions, remotes, router, cash/XP, notifications.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("STXv2")
local Data = require(Shared:WaitForChild("Data"))
local Config = Data.Config
local RB = require(Shared:WaitForChild("RecipeBuilder"))
local Format = require(Shared:WaitForChild("Format"))

local Core = {
	Config = Config,
	Data = Data,
	RB = RB,
	Format = Format,
	S = {} :: { [Player]: any }, -- live sessions (only after profile loaded)
	Handlers = {},
	Flags = { DoubleCash = false, TrainParty = false, Snowstorm = false },
	Public = nil :: Folder?, -- attribute bag replicated to everyone
	Rng = Random.new(),
}

-- Remotes -------------------------------------------------------------------
local remotes = Shared:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = Shared
local function remote(name)
	local r = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = remotes
	return r
end
Core.ActionRemote = remote("Action") -- client -> server (action, payload)
Core.StateRemote = remote("State") -- server -> client (private snapshot)
Core.NotifyRemote = remote("Notify") -- server -> client (kind, data)

local pub = Shared:FindFirstChild("Public") or Instance.new("Folder")
pub.Name = "Public"
pub.Parent = Shared
Core.Public = pub

-- Signals -------------------------------------------------------------------
local listeners = {}
function Core.On(name: string, fn)
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], fn)
end
function Core.Fire(name: string, ...)
	for _, fn in ipairs(listeners[name] or {}) do
		local ok, err = pcall(fn, ...)
		if not ok then
			warn("[STXv2] signal", name, err)
		end
	end
end

function Core.GUID(): string
	return HttpService:GenerateGUID(false)
end

function Core.Unix(): number
	return workspace:GetServerTimeNow()
end

-- Notifications ---------------------------------------------------------------
function Core.Toast(player: Player, text: string, kind: string?)
	Core.NotifyRemote:FireClient(player, "Toast", { Text = text, Kind = kind or "Info" })
end
function Core.ToastAll(text: string, kind: string?)
	Core.NotifyRemote:FireAllClients("Toast", { Text = text, Kind = kind or "Info", All = true })
end
function Core.Effect(kind: string, data)
	Core.NotifyRemote:FireAllClients("Effect", { Kind = kind, Data = data })
end
function Core.Popup(player: Player, data)
	Core.NotifyRemote:FireClient(player, "Popup", data)
end

function Core.Dirty(player: Player)
	local s = Core.S[player]
	if s then
		s.dirty = true
	end
end

-- Character helpers -------------------------------------------------------------
function Core.Root(player: Player): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
function Core.Humanoid(player: Player): Humanoid?
	local c = player.Character
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 then
		return h
	end
	return nil
end
function Core.Pos(player: Player): Vector3?
	local r = Core.Root(player)
	return r and r.Position
end

function Core.InBox(pos: Vector3, center, size): boolean
	local c = typeof(center) == "Vector3" and center or RB.V3(center)
	local s = typeof(size) == "Vector3" and size or RB.V3(size)
	local d = pos - c
	return math.abs(d.X) <= s.X / 2 and math.abs(d.Y) <= s.Y / 2 and math.abs(d.Z) <= s.Z / 2
end

-- Economy ----------------------------------------------------------------------
function Core.AddCash(player: Player, amount: number, _reason: string?)
	local s = Core.S[player]
	if not s or amount == 0 then
		return
	end
	local p = s.profile
	p.Cash = math.clamp(p.Cash + amount, 0, Config.Server.MaxCash)
	local ls = player:FindFirstChild("leaderstats")
	if ls and ls:FindFirstChild("Cash") then
		ls.Cash.Value = math.floor(p.Cash)
	end
	s.dirty = true
end

function Core.Spend(player: Player, amount: number): boolean
	local s = Core.S[player]
	if not s or s.profile.Cash < amount then
		return false
	end
	Core.AddCash(player, -amount)
	return true
end

function Core.Level(player: Player): number
	local s = Core.S[player]
	return s and Data.Level(s.profile.XP) or 1
end

function Core.AddXP(player: Player, amount: number)
	local s = Core.S[player]
	if not s or amount <= 0 then
		return
	end
	local p = s.profile
	local before = Data.Level(p.XP)
	p.XP = math.min(p.XP + amount, Config.Server.MaxXP)
	local after = Data.Level(p.XP)
	if after > before then
		local cash = 0
		for lv = math.max(before + 1, (p.ClaimedLevel or 1) + 1), after do
			cash += Data.LevelRow(lv).CashReward
		end
		p.ClaimedLevel = math.max(p.ClaimedLevel or 1, after)
		if cash > 0 then
			Core.AddCash(player, cash)
		end
		Core.Popup(player, { Kind = "LevelUp", Level = after, Cash = cash })
		Core.Effect("LevelUp", { UserId = player.UserId })
		local ls = player:FindFirstChild("leaderstats")
		if ls and ls:FindFirstChild("Level") then
			ls.Level.Value = after
		end
	end
	s.dirty = true
end

-- Free pen slot (eggs + pets + reserved), lowest index first.
function Core.FreeSlot(s, ignoreReserve: boolean?): number?
	local used = {}
	for _, e in pairs(s.profile.Eggs) do
		used[e.Slot] = true
	end
	for _, pet in pairs(s.profile.Pets) do
		used[pet.Slot] = true
	end
	if s.reservedSlot and not ignoreReserve then
		used[s.reservedSlot] = true
	end
	for i = 1, s.profile.Slots do
		if not used[i] then
			return i
		end
	end
	return nil
end

-- Action router with per-player token bucket ----------------------------------------
function Core.Handle(action: string, fn)
	Core.Handlers[action] = fn
end

local buckets = {}
Core.ActionRemote.OnServerEvent:Connect(function(player, action, payload)
	if type(action) ~= "string" or #action > 32 then
		return
	end
	local fn = Core.Handlers[action]
	local s = Core.S[player]
	if not fn or not s then
		return
	end
	local now = os.clock()
	local b = buckets[player]
	if not b then
		b = { tokens = Config.Server.RemoteBurst, t = now }
		buckets[player] = b
	end
	b.tokens = math.min(Config.Server.RemoteBurst, b.tokens + (now - b.t) * Config.Server.RemoteRefillPerSecond)
	b.t = now
	if b.tokens < 1 then
		return
	end
	b.tokens -= 1
	if payload ~= nil and type(payload) ~= "table" then
		payload = { Value = payload }
	end
	local ok, err = pcall(fn, player, payload or {}, s)
	if not ok then
		warn("[STXv2] action", action, err)
	end
end)
Players.PlayerRemoving:Connect(function(p)
	buckets[p] = nil
end)

return Core
