--!nonstrict
-- Steal The XMas v2 – teljesítmény: a statikus díszek fizikai/lekérdezési terhének csökkentése.
-- A látványt nem változtatja: csak azt kapcsolja ki, amire a díszeknek nincs szükségük.
--   * CanTouch = false: a Touched eseményt csak a bázisok gyűjtőpadja használja (az nincs ezekben a mappákban)
--   * nem ütköző díszen CanQuery = false: a raycastok (kamera, talajkeresés) átmennek rajta
--   * apró elemek nem vetnek árnyékot (CastShadow)
local Perf = {}

-- csak tisztán díszítő mappák (Nests, Eggs, Plots, NPC, Training, Shops kimarad: ott vannak promptok, zónák)
Perf.DecorFolders = {
	"TrackDecor", "MountainForest", "StyleDeco", "HubDecor", "Decor", "BiomeLife", "BiomeScenery",
	"ChristmasMarket", "TreeGrove", "JingleLoop", "EscapeArena",
}

local function tune(p: BasePart)
	if not p.Anchored or p:FindFirstChildOfClass("ProximityPrompt") or p:GetAttribute("Boost") or p:GetAttribute("BounceUp") then
		return
	end
	p.CanTouch = false
	if not p.CanCollide then
		p.CanQuery = false
	end
	local s = p.Size
	if math.max(s.X, s.Y, s.Z) < 3 then
		p.CastShadow = false
	end
end

function Perf.Tune(root: Instance)
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("BasePart") then
			tune(d)
			n += 1
			if n % 4000 == 0 then
				task.wait()
			end
		end
	end
	return n
end

function Perf.TuneWorld()
	local w = workspace:FindFirstChild("STXv2World")
	if not w then
		return 0
	end
	local n = 0
	for _, name in ipairs(Perf.DecorFolders) do
		for _, f in ipairs(w:GetChildren()) do
			if f.Name == name then
				n += Perf.Tune(f)
			end
		end
	end
	return n
end

-- Streaming (Workspace.StreamingEnabled, default.project.json) ---------------------------------------------------
-- Gyors futásnál se maradjon le semmi, ami a mozgáshoz kell: a talaj, a falak, a pálya akadályai, az edzőterület,
-- a futókör és az aréna MINDIG betöltve (Persistent). A távoli díszek (hegyek, erdő, állatok, piac, házak,
-- díszkapuk) a játékos körül 512–1536 studon belül töltődnek be, egy modell mindig egyben (Atomic).
local PERSIST = {
	Terrain = true, StyleDeco = true, TrackDecor = true, Training = true, Gates = true,
	JingleLoop = true, EscapeArena = true, Nests = true,
}
-- ezekben a mappákban a laza (modellen kívüli) partokat egy Persistent modellbe gyűjtjük (talaj, falak, sáv);
-- név szerint senki nem keresi őket közvetlen gyerekként
local WRAP_LOOSE = { Terrain = true, StyleDeco = true, JingleLoop = true, EscapeArena = true }
-- díszmodellek, amelyek a persistent mappákon belül is nyugodtan streamelődhetnek (nagy partszám, csak látvány)
local function decorOnly(m: Model): boolean
	local n = m.Name
	return n == "WallArch" or n == "LoopDecor" or n:match("^CandyArch_") ~= nil or n:match("Tunnel_") ~= nil
end

local function setMode(m: Model, persist: boolean)
	pcall(function()
		m.ModelStreamingMode = (persist and not decorOnly(m)) and Enum.ModelStreamingMode.Persistent or Enum.ModelStreamingMode.Atomic
	end)
end

-- a mappa közvetlen (nem modellbe ágyazott) modelljei; almappákba is lenéz
local function eachTopModel(root: Instance, fn)
	for _, c in ipairs(root:GetChildren()) do
		if c:IsA("Model") then
			fn(c)
		elseif c:IsA("Folder") then
			eachTopModel(c, fn)
		end
	end
end

function Perf.SetupStreaming()
	if not workspace.StreamingEnabled then
		return 0
	end
	local w = workspace:FindFirstChild("STXv2World")
	if not w then
		return 0
	end
	local n = 0
	for _, f in ipairs(w:GetChildren()) do
		local persist = PERSIST[f.Name] == true
		if f:IsA("Model") then
			setMode(f, true) -- pl. a Krampus-portál íve a hubban
			n += 1
		elseif f:IsA("Folder") then
			eachTopModel(f, function(m)
				setMode(m, persist)
				n += 1
			end)
			if WRAP_LOOSE[f.Name] then
				local holder = Instance.new("Model")
				holder.Name = "_Persist"
				holder.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
				for _, c in ipairs(f:GetChildren()) do
					if c:IsA("BasePart") then
						c.Parent = holder
					end
				end
				holder.Parent = f
			end
			-- később érkező modellek (tojások, pajták, NPC-k): ugyanaz a szabály
			f.ChildAdded:Connect(function(c)
				if c:IsA("Model") then
					setMode(c, persist)
				end
			end)
		end
	end
	return n
end

return Perf
