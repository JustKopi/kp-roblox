--!nonstrict
-- Steal The XMas v2 – havas fegyverek: vásárlás a Snow Workshopnál, felszerelés (Inventory), kézben tartott modell.
-- A harc (lövés, dobás) a Combat.luau-ban van; itt csak a tulajdon és a megjelenés.
local Core = require(script.Parent.Core)
local World = require(script.Parent.World)
local RB = Core.RB
local Config, Format = Core.Config, Core.Format
local W = Config.Weapons

local Arsenal = {}

local function ownedTable(p, def)
	if def.Slot == "Weapon" then
		return p.Weapons
	elseif def.Slot == "Snowball" then
		return p.Snowballs
	end
	return p.Specials
end

-- Slot jelölése a config soraira (Weapon / Snowball / Special)
for _, w in ipairs(W.Weapons) do
	w.Slot = "Weapon"
end
for _, w in ipairs(W.Snowballs) do
	w.Slot = "Snowball"
end
for _, w in ipairs(W.Specials) do
	w.Slot = "Special"
end

local function nearWorkshop(player: Player): boolean
	local counter = World.ShopCounters and World.ShopCounters.LauncherShop
	local root = Core.Root(player)
	if not counter or not root then
		return false
	end
	return (root.Position - counter.Position).Magnitude <= W.Rules.ShopMaxDistance + 8
end

local function buy(player: Player, payload, s)
	local def = W.ById[payload and payload.Id]
	if not def then
		return
	end
	local p = s.profile
	local owned = ownedTable(p, def)
	if owned[def.Id] then
		return Core.Toast(player, "Owned", "Info")
	end
	if not nearWorkshop(player) then
		return Core.Toast(player, "Move closer to the Snow Workshop.", "Warn")
	end
	if Config.HighestBiome(p.Speed, p.Rebirths) < def.RequiredBiome then
		return Core.Toast(player, ("Reach %s to buy this."):format(Config.Biomes[def.RequiredBiome].Name), "Warn")
	end
	if Core.Level(player) < def.RequiredLevel then
		return Core.Toast(player, ("Reach Level %d to buy this."):format(def.RequiredLevel), "Warn")
	end
	if p.Cash < def.Price then
		return Core.Toast(player, "Not enough Cash. Need $" .. Format.Money(def.Price), "Warn")
	end
	if def.Price > 0 and not Core.Spend(player, def.Price) then
		return
	end
	owned[def.Id] = true
	-- vásárlás után rögtön fel is szereljük
	if def.Slot == "Weapon" then
		p.Weapon = def.Id
	elseif def.Slot == "Snowball" then
		p.Snowball = def.Id
	else
		p.Special = def.Id
	end
	Core.Toast(player, def.Name .. " unlocked!", "Good")
	Core.Effect("Purchase", { UserId = player.UserId })
	Core.Fire("Upgraded", player, "Weapon")
	s.dirty = true
	Arsenal.Refresh(player)
end

local function equip(player: Player, payload, s)
	local def = W.ById[payload and payload.Id]
	local p = s.profile
	if not def or not ownedTable(p, def)[def.Id] then
		return
	end
	if player:GetAttribute("InArena") or player:GetAttribute("MiniZone") then
		return Core.Toast(player, "You can't change gear during a fight.", "Warn")
	end
	if def.Slot == "Weapon" then
		p.Weapon = def.Id
	elseif def.Slot == "Snowball" then
		p.Snowball = def.Id
	else
		p.Special = (p.Special == def.Id) and "" or def.Id -- újra kattintva leveszi
	end
	s.dirty = true
	Arsenal.Refresh(player)
end

-- Kézben tartott hóvető: harci zónában (Krampus-aréna / mini-boss) a jobb kézben ---------------------------
local held = {} -- [player] = { Model, Id }
local function clearHeld(player: Player)
	local h = held[player]
	if h and h.Model then
		h.Model:Destroy()
	end
	held[player] = nil
end

local function showHeld(player: Player, id: string)
	local h = held[player]
	if h and h.Id == id and h.Model and h.Model.Parent then
		return
	end
	clearHeld(player)
	local char = player.Character
	local hand = char and (char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm"))
	local def = W.ById[id]
	if not hand or not def then
		return
	end
	-- Blender-modell (design/weapons_v3), ha be van importálva; különben a 0,7-es méretű recept
	local m = RB.AIModel(id)
	if m then
		m:ScaleTo(0.7)
		m.Name = "Blaster_" .. id
	else
		m = RB.Build(def.Parts, "Blaster_" .. id, 0.7)
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.Massless = true
			d.CastShadow = false
		end
	end
	RB.WeldAll(m, true)
	local root = m.PrimaryPart
	-- a markolat a tenyérben, a cső előre (a karakter -Z iránya)
	root.CFrame = hand.CFrame * CFrame.new(0, -0.35, -0.55)
	root.Anchored = false
	local w = Instance.new("WeldConstraint")
	w.Part0 = hand
	w.Part1 = root
	w.Parent = root
	m.Parent = char
	held[player] = { Model = m, Id = id }
end

function Arsenal.Refresh(player: Player)
	local s = Core.S[player]
	if not s then
		return
	end
	local fighting = player:GetAttribute("InArena") == true or player:GetAttribute("MiniZone") ~= nil
	if fighting then
		showHeld(player, s.profile.Weapon)
	else
		clearHeld(player)
	end
end

function Arsenal.Start()
	Core.Handle("BuyGear", buy)
	Core.Handle("EquipGear", equip)
	game:GetService("Players").PlayerRemoving:Connect(clearHeld)
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player in pairs(Core.S) do
				pcall(Arsenal.Refresh, player)
			end
		end
	end)
end

return Arsenal
