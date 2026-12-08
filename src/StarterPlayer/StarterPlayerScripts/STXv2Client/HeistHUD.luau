--!nonstrict
-- Steal The XMas v2 – Great Tree Heist kijelző (kliens).
--   * tolvaj: nagy sáv felül (feladat + visszaszámlálás), cipelés közben célpont-jelölő az Escape Arénán
--   * többiek: kisebb sáv, ki lopta el a fát / ki küzd az arénában
-- Adat: Public attribútumok (HeistState, HeistBy, HeistEnds, HeistTree, HeistReq, HeistWhere) + a játékos "Heist" attribútuma.
-- 2026-12-08: két fa (Great Tree a pálya közepén, Colossal Tree a végén): a szövegek a HeistTree nevét írják.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Public = ReplicatedStorage:WaitForChild("STXv2"):WaitForChild("Public")
local player = Players.LocalPlayer
local HUD = {}

local ARENA_GATE = Vector3.new(262, 10, -480)

local gui, bar, title, sub, marker, markerLbl

local function build()
	gui = Instance.new("ScreenGui")
	gui.Name = "STXHeist"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 20
	gui.Parent = player:WaitForChild("PlayerGui")
	bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 40)
	bar.Size = UDim2.fromOffset(520, 64)
	bar.BackgroundColor3 = Color3.fromRGB(120, 20, 30)
	bar.BackgroundTransparency = 0.1
	bar.Visible = false
	bar.Parent = gui
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 12)
	c.Parent = bar
	local st = Instance.new("UIStroke")
	st.Color = Color3.fromRGB(255, 200, 70)
	st.Thickness = 2
	st.Parent = bar
	title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -20, 0, 34)
	title.Position = UDim2.fromOffset(10, 4)
	title.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	title.TextScaled = true
	title.TextColor3 = Color3.fromRGB(255, 225, 120)
	title.TextStrokeTransparency = 0.4
	title.Parent = bar
	sub = Instance.new("TextLabel")
	sub.BackgroundTransparency = 1
	sub.Size = UDim2.new(1, -20, 0, 22)
	sub.Position = UDim2.fromOffset(10, 38)
	sub.Font = Enum.Font.GothamBold
	sub.TextScaled = true
	sub.TextColor3 = Color3.new(1, 1, 1)
	sub.Parent = bar
	-- célpont-jelölő (helyi rész az aréna kapujánál)
	marker = Instance.new("Part")
	marker.Name = "STXHeistMarker"
	marker.Anchored = true
	marker.CanCollide = false
	marker.CanQuery = false
	marker.CanTouch = false
	marker.Transparency = 1
	marker.Size = Vector3.new(1, 1, 1)
	marker.Position = ARENA_GATE
	local bb = Instance.new("BillboardGui")
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(220, 70)
	bb.LightInfluence = 0
	bb.Parent = marker
	markerLbl = Instance.new("TextLabel")
	markerLbl.BackgroundTransparency = 1
	markerLbl.Size = UDim2.fromScale(1, 1)
	markerLbl.FontFace = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)
	markerLbl.TextScaled = true
	markerLbl.TextColor3 = Color3.fromRGB(255, 220, 90)
	markerLbl.TextStrokeTransparency = 0.2
	markerLbl.Parent = bb
end

local function fmt(sec: number): string
	sec = math.max(0, math.floor(sec))
	return string.format("%d:%02d", sec // 60, sec % 60)
end

local function step()
	local state = Public:GetAttribute("HeistState")
	local mine = player:GetAttribute("Heist")
	local left = (Public:GetAttribute("HeistEnds") or 0) - workspace:GetServerTimeNow()
	local by = Public:GetAttribute("HeistBy") or "Someone"
	local tree = Public:GetAttribute("HeistTree") or "Great Tree"
	local where = Public:GetAttribute("HeistWhere") or "Aurora Crown"
	-- V4 lobby: csak a jogosultak (a fa rebirth-feltétele) látják a toborzást, a csapattagok mindig
	local lobby = state == "Lobby" and (mine == "Lobby" or (player:GetAttribute("Rebirths") or 0) >= (Public:GetAttribute("HeistReq") or 4))
	local show = state == "Carry" or state == "Gauntlet" or lobby
	bar.Visible = show
	marker.Parent = (mine == "Carry") and workspace or nil
	if not show then
		return
	end
	if state == "Lobby" then
		bar.Size = UDim2.fromOffset(500, 60)
		local n = Public:GetAttribute("HeistCount") or 1
		title.Text = ("🎄 %s heist party %d/4  •  starts in %s"):format(tree, n, fmt(left))
		sub.Text = mine == "Lobby" and "Stay near the tree! Party members escort, lure hunters and can take the tree." or ("Join " .. by .. " at the " .. tree .. " – " .. where .. "!")
		return
	end
	if mine == "Escort" then
		bar.Size = UDim2.fromOffset(560, 70)
		title.Text = "🛡 ESCORT " .. by:upper() .. "!  " .. fmt(left)
		sub.Text = state == "Gauntlet" and "Survive together – draw the creatures away from the carrier!" or "Lure hunters away. Hold E on the carrier to take the tree."
		return
	end
	if mine == "Carry" then
		bar.Size = UDim2.fromOffset(560, 70)
		title.Text = "🎄 YOU STOLE THE " .. tree:upper() .. "!  " .. fmt(left)
		sub.Text = "Every creature is hunting you – run to the ESCAPE ARENA (east of the plaza)!"
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local d = root and (root.Position - ARENA_GATE).Magnitude or 0
		markerLbl.Text = ("▼ ESCAPE ARENA ▼\n%d studs"):format(math.floor(d))
	elseif mine == "Gauntlet" then
		bar.Size = UDim2.fromOffset(560, 70)
		title.Text = "SURVIVE!  " .. fmt(left)
		sub.Text = "Don't let the creatures touch you – keep moving around the pillars!"
	else
		bar.Size = UDim2.fromOffset(460, 56)
		if state == "Carry" then
			title.Text = "🎄 " .. by .. " stole the " .. tree .. "!"
			sub.Text = "Every creature on the map is hunting them"
		else
			title.Text = "🎄 " .. by .. " is in the Escape Arena  " .. fmt(left)
			sub.Text = "Can they survive the creatures?"
		end
	end
end

function HUD.Init()
	build()
	RunService.Heartbeat:Connect(function()
		local ok, err = pcall(step)
		if not ok then
			warn("[STXv2] heist hud", err)
		end
	end)
end

return HUD
