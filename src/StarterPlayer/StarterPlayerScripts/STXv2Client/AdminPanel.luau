--!nonstrict
-- Steal The XMas v2 – admin panel (kliens). Csak "IsAdmin" attribútumú játékosnak jelenik meg
-- (Studio-ban mindenkinek). Nyitás: a fent középen lévő ADMIN gomb vagy a P billentyű.
-- Minden parancsot a szerver (Admin.luau) ellenőriz és hajt végre; a repülés és a falon átmenés helyi.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("STXv2")
local Data = require(Shared:WaitForChild("Data"))
local Config = Data.Config
local Public = Shared:WaitForChild("Public")
local ActionRemote = Shared:WaitForChild("Remotes"):WaitForChild("Action")

local player = Players.LocalPlayer
local Panel = {}

local C = {
	Bg = Color3.fromRGB(22, 30, 58),
	Card = Color3.fromRGB(34, 46, 86),
	Btn = Color3.fromRGB(64, 92, 170),
	Good = Color3.fromRGB(60, 190, 90),
	Bad = Color3.fromRGB(215, 55, 70),
	Gold = Color3.fromRGB(255, 205, 70),
	Text = Color3.fromRGB(255, 255, 255),
	Muted = Color3.fromRGB(175, 190, 230),
	Outline = Color3.fromRGB(10, 14, 32),
}
local FONT = Enum.Font.GothamBold
local FONT2 = Enum.Font.Gotham
local HEAD = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.ExtraBold)

local target = nil -- Player; nil = saját magam
local gui, win, body, tabBar, targetLbl
local currentTab = "Player"
local toggles = {} -- helyi kapcsolók állapota (God, Gates, Fly, Noclip, DoubleCash, TrainParty)

local function send(cmd: string, args)
	args = args or {}
	args.Cmd = cmd
	args.Target = target and target.UserId or nil
	ActionRemote:FireServer("Admin", args)
end

local function new(class, props, children)
	local o = Instance.new(class)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	for _, c in ipairs(children or {}) do
		c.Parent = o
	end
	return o
end
local function corner(r)
	return new("UICorner", { CornerRadius = UDim.new(0, r or 8) })
end

local function outline(th)
	return new("UIStroke", { Color = C.Outline, Thickness = th or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
-- fényes "gömbölyű" színátmenet, mint a játék gombjain
local function gloss(top, bottom)
	return new("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, top or Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 235, 235)),
			ColorSequenceKeypoint.new(0.51, Color3.fromRGB(205, 205, 205)),
			ColorSequenceKeypoint.new(1, bottom or Color3.fromRGB(170, 170, 170)),
		}),
		Rotation = 90,
	})
end
local function textStroke(o)
	new("UIStroke", { Parent = o, Color = C.Outline, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
	return o
end

local function button(parent, text, color, onClick, w)
	local b = new("TextButton", {
		Parent = parent,
		Size = UDim2.new(w or 0.32, -6, 0, 32),
		BackgroundColor3 = color or C.Btn,
		Text = text,
		TextColor3 = C.Text,
		FontFace = HEAD,
		TextSize = 13,
		TextWrapped = true,
		AutoButtonColor = true,
	}, { corner(8), outline(2), gloss() })
	textStroke(b)
	local sc = new("UIScale", { Parent = b })
	b.MouseEnter:Connect(function()
		sc.Scale = 1.04
	end)
	b.MouseLeave:Connect(function()
		sc.Scale = 1
	end)
	b.MouseButton1Click:Connect(function()
		onClick(b)
	end)
	return b
end

local order = 0
local function section(title)
	order += 1
	-- kártya: fölül cím, alatta gombrács (a cím így nem foglal rácscellát)
	local card = new("Frame", {
		Parent = body,
		LayoutOrder = order,
		Size = UDim2.new(1, -10, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.Card,
	}, {
		corner(10),
		new("UIStroke", { Color = Color3.fromRGB(70, 95, 170), Thickness = 1.5, Transparency = 0.3 }),
		new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
		new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	textStroke(new("TextLabel", {
		Parent = card,
		LayoutOrder = 1,
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
		Text = title:upper(),
		TextColor3 = C.Gold,
		FontFace = HEAD,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
	}))
	local grid = new("Frame", {
		Parent = card,
		LayoutOrder = 2,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, {
		new("UIGridLayout", { CellSize = UDim2.new(0.333, -6, 0, 32), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	return grid
end

-- számmező + gombok egy sorban (a rácsban egy cella = mező)
local function numberRow(sec, label, default, actions)
	local box = new("TextBox", {
		Parent = sec,
		BackgroundColor3 = C.Bg,
		Text = tostring(default),
		PlaceholderText = label,
		TextColor3 = C.Text,
		Font = FONT2,
		TextSize = 14,
		ClearTextOnFocus = false,
	}, { corner(8), outline(2) })
	for _, a in ipairs(actions) do
		button(sec, a[1], a[3], function()
			send(a[2], { Value = tonumber(box.Text) })
		end)
	end
	return box
end

local function toggle(sec, key, label, onChange)
	local b
	b = button(sec, "", nil, function()
		toggles[key] = not toggles[key]
		b.Text = label .. (toggles[key] and ": ON" or ": OFF")
		b.BackgroundColor3 = toggles[key] and C.Good or C.Btn
		onChange(toggles[key])
	end)
	b.Text = label .. (toggles[key] and ": ON" or ": OFF")
	b.BackgroundColor3 = toggles[key] and C.Good or C.Btn
	return b
end

-- Helyi: repülés + falon át ---------------------------------------------------------------------------------
local flyConn, clipConn
local function setFly(on)
	if flyConn then
		flyConn:Disconnect()
		flyConn = nil
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = on
	end
	if not on then
		return
	end
	flyConn = RunService.RenderStepped:Connect(function()
		local c = player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local cam = workspace.CurrentCamera
		if not root or not h or not cam then
			return
		end
		h.PlatformStand = true
		local move = h.MoveDirection
		local look = cam.CFrame.LookVector
		local dir = Vector3.zero
		if move.Magnitude > 0.05 then
			-- a vízszintes mozgásirányt a kamera dőlésével emeljük/süllyesztjük
			local flat = Vector3.new(look.X, 0, look.Z)
			local pitch = flat.Magnitude > 0 and look.Y / flat.Magnitude or 0
			dir = move + Vector3.new(0, pitch * move:Dot(flat.Unit), 0)
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			dir += Vector3.new(0, 1, 0)
		elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
			dir -= Vector3.new(0, 1, 0)
		end
		local speed = math.max(60, h.WalkSpeed * 1.5)
		root.AssemblyLinearVelocity = dir.Magnitude > 0 and dir.Unit * speed or Vector3.zero
		root.CFrame = CFrame.new(root.Position, root.Position + Vector3.new(look.X, 0, look.Z))
	end)
end
local function setNoclip(on)
	if clipConn then
		clipConn:Disconnect()
		clipConn = nil
	end
	if not on then
		return
	end
	clipConn = RunService.Stepped:Connect(function()
		local c = player.Character
		if c then
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide then
					d.CanCollide = false
				end
			end
		end
	end)
end
player.CharacterAdded:Connect(function()
	task.wait(0.5)
	if toggles.Fly then
		setFly(true)
	end
end)

-- Fülek ---------------------------------------------------------------------------------------------------------
local TABS = { "Player", "Items", "World", "Teleport", "Players", "Feedback" }
local feedbackList = nil -- nil = még nem jött meg a szerverről
local render

local function renderPlayer()
	local s = section("Cash")
	numberRow(s, "amount", 1000000, { { "+ Add", "AddCash", C.Good }, { "= Set", "SetCash" } })
	s = section("Speed")
	numberRow(s, "amount", 2000, { { "+ Add", "AddSpeed", C.Good }, { "= Set", "SetSpeed" } })
	s = section("Rebirths / Boost")
	numberRow(s, "value", 1, { { "Set rebirths", "SetRebirths" }, { "+ Boost sec", "AddBoost", C.Good } })
	s = section("Walk speed override (0 = normal)")
	numberRow(s, "studs/s", 0, { { "Apply", "WalkSpeed", C.Good } })
	button(s, "Reset", nil, function()
		send("WalkSpeed", { Value = 0 })
	end)
	s = section("Cheats")
	toggle(s, "God", "God mode", function(on)
		send("God", { On = on })
	end)
	toggle(s, "Gates", "Ignore gates", function(on)
		send("BypassGates", { On = on })
	end)
	toggle(s, "Fly", "Fly (local)", setFly)
	toggle(s, "Noclip", "Noclip (local)", setNoclip)
	button(s, "Heal", C.Good, function()
		send("Heal")
	end)
	button(s, "Respawn", nil, function()
		send("Respawn")
	end)
	s = section("Profile")
	button(s, "Max upgrades", C.Good, function()
		send("MaxUpgrades")
	end)
	button(s, "Unlock all styles", C.Good, function()
		send("UnlockStyles")
	end)
	button(s, "Save now", nil, function()
		send("SaveNow")
	end)
	local armed = false
	button(s, "RESET PROFILE", C.Bad, function(b)
		if not armed then
			armed = true
			b.Text = "Click again to confirm"
			task.delay(3, function()
				armed = false
				if b.Parent then
					b.Text = "RESET PROFILE"
				end
			end)
			return
		end
		armed = false
		b.Text = "RESET PROFILE"
		send("ResetProfile")
	end)
end

local function renderItems()
	local s = section("Ornaments (eggs) – adds to the pen")
	local countBox = new("TextBox", { Parent = s, BackgroundColor3 = C.Bg, Text = "1", PlaceholderText = "count", TextColor3 = C.Text, Font = FONT2, TextSize = 14, ClearTextOnFocus = false }, { corner(8), outline(2) })
	for _, e in ipairs(Config.Eggs) do
		button(s, e.Name, nil, function()
			send("GiveEgg", { Id = e.Id, Count = tonumber(countBox.Text) or 1 })
		end)
	end
	s = section("Pen")
	button(s, "Hatch all now", C.Good, function()
		send("HatchAll")
	end)
	button(s, "Collect income", C.Good, function()
		send("CollectIncome")
	end)
	s = section("Robux products (test grant, this session)")
	for _, e in ipairs(Config.Monetization.Entries) do
		button(s, e.Name, nil, function()
			send("GrantProduct", { Id = e.Id })
		end)
	end
end

local function renderWorld()
	local s = section("Krampus")
	button(s, "Krampus in 60s", C.Bad, function()
		send("Krampus", { Value = 61 })
	end)
	button(s, "Krampus in 10s", C.Bad, function()
		send("Krampus", { Value = 10 })
	end)
	s = section("Secret Ornament")
	button(s, "Spawn Secret Ornament", nil, function()
		send("SecretOrnament", { On = false })
	end)
	button(s, "Spawn MEGA Secret", C.Bad, function()
		send("SecretOrnament", { On = true })
	end)
	s = section("Great Tree Heist")
	button(s, "Reset tree (regrow now)", C.Good, function()
		send("HeistReset")
	end)
	s = section("Start event")
	for _, e in ipairs(Config.Events) do
		if not e.Admin and not e.NoRunner then
			button(s, e.Name or e.Id, nil, function()
				send("Event", { Id = e.Id })
			end)
		end
	end
	s = section("Admin abuse events")
	for _, e in ipairs(Config.Events) do
		if e.Admin then
			button(s, e.Name or e.Id, C.Bad, function()
				send("Event", { Id = e.Id })
			end)
		end
	end
	s = section("Server flags")
	toggle(s, "DoubleCash", "Double Cash", function(on)
		send("Flag", { Id = "DoubleCash", On = on })
	end)
	toggle(s, "TrainParty", "Train Party", function(on)
		send("Flag", { Id = "TrainParty", On = on })
	end)
	s = section("Time of day")
	for _, t in ipairs({ { "Morning", 8 }, { "Noon", 13 }, { "Sunset", 17.6 }, { "Night", 21 }, { "Midnight", 0 } }) do
		button(s, t[1], nil, function()
			send("Time", { Value = t[2] })
		end)
	end
	s = section("Announcement to everyone")
	local box = new("TextBox", { Parent = s, BackgroundColor3 = C.Bg, Text = "", PlaceholderText = "message…", TextColor3 = C.Text, Font = FONT2, TextSize = 14, ClearTextOnFocus = false }, { corner(8), outline(2) })
	button(s, "Send", C.Good, function()
		send("Announce", { Text = box.Text })
		box.Text = ""
	end)
	s = section("Erase player data (Right to Erasure request)")
	local idBox = new("TextBox", { Parent = s, BackgroundColor3 = C.Bg, Text = "", PlaceholderText = "UserId", TextColor3 = C.Text, Font = FONT2, TextSize = 14, ClearTextOnFocus = false }, { corner(8), outline(2) })
	local armed = false
	local eraseBtn
	eraseBtn = button(s, "Erase", C.Bad, function()
		-- két kattintás: véletlen törlés ellen
		local lbl = eraseBtn and (eraseBtn:FindFirstChildWhichIsA("TextLabel") or eraseBtn)
		if not armed then
			armed = true
			if lbl then
				lbl.Text = "Sure? Click again"
			end
			task.delay(4, function()
				armed = false
				if lbl and lbl.Parent then
					lbl.Text = "Erase"
				end
			end)
			return
		end
		armed = false
		send("EraseUser", { Value = idBox.Text })
		idBox.Text = ""
	end)
end

local function renderTeleport()
	local s = section("Teleport (biomes/village also turn on 'Ignore gates')")
	local ok, list = pcall(HttpService.JSONDecode, HttpService, Public:GetAttribute("AdminTeleports") or "[]")
	button(s, "My lodge", C.Good, function()
		send("TeleportPlot")
	end)
	for _, d in ipairs(ok and list or {}) do
		button(s, d.Name, nil, function()
			if d.Id:find("^Biome_") or d.Id:find("^TrackEnd") or d.Id:find("^Mini_") then
				toggles.Gates = true
			end
			send("Teleport", { Id = d.Id })
		end)
	end
end

local function renderPlayers()
	local s = section("Choose the target of the Player / Items tabs")
	button(s, "Me", target == nil and C.Good or nil, function()
		target = nil
		render()
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player then
			button(s, p.DisplayName, target == p and C.Good or nil, function()
				target = p
				render()
			end)
		end
	end
	if target then
		s = section("Actions on " .. target.DisplayName)
		button(s, "Go to", nil, function()
			send("GotoPlayer")
		end)
		button(s, "Bring", nil, function()
			send("BringPlayer")
		end)
		button(s, "Kick", C.Bad, function()
			send("Kick")
			target = nil
			task.delay(0.5, render)
		end)
	end
end

local function renderFeedback()
	local s = section("Player feedback (newest first)")
	button(s, "Refresh", C.Good, function()
		feedbackList = nil
		render() -- a render() kéri le újra a listát
	end)
	if not feedbackList then
		return
	end
	if #feedbackList == 0 then
		textStroke(new("TextLabel", { Parent = s, BackgroundTransparency = 1, Text = "No feedback yet.", TextColor3 = C.Muted, FontFace = HEAD, TextSize = 14 }))
		return
	end
	for _, e in ipairs(feedbackList) do
		order += 1
		local card = new("Frame", { Parent = body, LayoutOrder = order, Size = UDim2.new(1, -10, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = C.Card }, {
			corner(10),
			new("UIStroke", { Color = Color3.fromRGB(70, 95, 170), Thickness = 1.5, Transparency = 0.3 }),
			new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
		})
		-- NoTranslate: a nyelvi modul ne cserélgessen szavakat a játékos szövegében / nevében
		local head = textStroke(new("TextLabel", { BackgroundTransparency = 1, Size = UDim2.new(1, -80, 0, 18), Text = ("%s  ·  %s"):format(tostring(e.N), os.date("%Y-%m-%d %H:%M", e.T or 0)), TextColor3 = C.Gold, FontFace = HEAD, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left }))
		local msg = new("TextLabel", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, -80, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Text = tostring(e.M), TextColor3 = C.Text, Font = FONT2, TextSize = 14, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
		-- az attribútum a szülőhöz csatolás ELŐTT kell, mert a Lang.Bind a DescendantAdded-nél dönt
		for _, l in ipairs({ head, msg }) do
			l:SetAttribute("NoTranslate", true)
			l.Parent = card
		end
		local del = button(card, "Delete", C.Bad, function()
			send("FeedbackDelete", { Id = e.Id })
		end)
		del.AnchorPoint = Vector2.new(1, 0)
		del.Position = UDim2.new(1, 0, 0, 0)
		del.Size = UDim2.fromOffset(70, 28)
	end
end

render = function()
	for _, c in ipairs(body:GetChildren()) do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	order = 0
	if target and not target.Parent then
		target = nil
	end
	targetLbl.Text = "Target: " .. (target and target.DisplayName or "me")
	for _, b in ipairs(tabBar:GetChildren()) do
		if b:IsA("TextButton") then
			b.BackgroundColor3 = b.Name == currentTab and C.Gold or C.Btn
			b.TextColor3 = b.Name == currentTab and C.Outline or C.Text
		end
	end
	if currentTab == "Player" then
		renderPlayer()
	elseif currentTab == "Items" then
		renderItems()
	elseif currentTab == "World" then
		renderWorld()
	elseif currentTab == "Teleport" then
		renderTeleport()
	elseif currentTab == "Feedback" then
		if not feedbackList then
			send("FeedbackList")
		end
		renderFeedback()
	else
		renderPlayers()
	end
end

local function build()
	-- IgnoreGuiInset: a gomb a Roblox felső sávjába kerül, a HUD fölé
	gui = new("ScreenGui", { Name = "STXAdmin", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	local open = new("TextButton", {
		Parent = gui,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6), -- fent középen, a felső sávban
		Size = UDim2.fromOffset(92, 28),
		BackgroundColor3 = C.Bad,
		Text = "ADMIN (P)",
		TextColor3 = C.Text,
		FontFace = HEAD,
		TextSize = 13,
	}, { corner(14), outline(2), gloss() })
	textStroke(open)
	win = new("Frame", {
		Parent = gui,
		Visible = false,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 560, 0.8, 0),
		BackgroundColor3 = Color3.new(1, 1, 1), -- a szín a UIGradientből jön
		Active = true,
	}, {
		corner(16),
		new("UIStroke", { Color = C.Outline, Thickness = 4 }),
		new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(40, 56, 108), Color3.fromRGB(16, 20, 42)), Rotation = 90 }),
	})
	new("UISizeConstraint", { Parent = win, MaxSize = Vector2.new(560, 640) })
	-- karácsonyi piros fejléc
	local header = new("Frame", { Parent = win, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, {
		corner(16),
		new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(235, 70, 80), Color3.fromRGB(150, 20, 40)), Rotation = 90 }),
	})
	-- az alsó sarkok szögletesek, hogy a fejléc a testbe olvadjon
	new("Frame", { Parent = header, Position = UDim2.new(0, 0, 1, -16), Size = UDim2.new(1, 0, 0, 16), BackgroundColor3 = Color3.fromRGB(150, 20, 40), BorderSizePixel = 0 })
	new("Frame", { Parent = header, Position = UDim2.new(0, 0, 1, 0), Size = UDim2.new(1, 0, 0, 3), BackgroundColor3 = C.Gold, BorderSizePixel = 0 })
	textStroke(new("TextLabel", { Parent = header, Position = UDim2.fromOffset(16, 6), Size = UDim2.new(0.5, 0, 0, 32), BackgroundTransparency = 1, Text = "★ ADMIN PANEL", TextColor3 = C.Gold, FontFace = HEAD, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2 }))
	targetLbl = textStroke(new("TextLabel", { Parent = header, Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.new(0.5, -54, 0, 32), BackgroundTransparency = 1, Text = "", TextColor3 = C.Text, FontFace = HEAD, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2 }))
	local close = new("TextButton", { Parent = header, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 7), Size = UDim2.fromOffset(32, 30), BackgroundColor3 = C.Bad, Text = "X", TextColor3 = C.Text, FontFace = HEAD, TextSize = 16, ZIndex = 2 }, { corner(8), outline(2), gloss() })
	textStroke(close)
	tabBar = new("Frame", { Parent = win, Position = UDim2.fromOffset(10, 56), Size = UDim2.new(1, -20, 0, 32), BackgroundTransparency = 1 }, {
		new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, t in ipairs(TABS) do
		local b = new("TextButton", { Parent = tabBar, Name = t, LayoutOrder = i, Size = UDim2.new(1 / #TABS, -6, 1, 0), BackgroundColor3 = C.Btn, Text = t, TextColor3 = C.Text, FontFace = HEAD, TextSize = 13 }, { corner(16), outline(2), gloss() })
		b.MouseButton1Click:Connect(function()
			currentTab = t
			render()
		end)
	end
	body = new("ScrollingFrame", {
		Parent = win,
		Position = UDim2.fromOffset(10, 98),
		Size = UDim2.new(1, -20, 1, -108),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Gold,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, {
		new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		new("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 4) }),
	})
	local function setOpen(v)
		win.Visible = v
		if v then
			render()
		end
	end
	open.MouseButton1Click:Connect(function()
		setOpen(not win.Visible)
	end)
	close.MouseButton1Click:Connect(function()
		setOpen(false)
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.P then
			setOpen(not win.Visible)
		end
	end)
	Players.PlayerAdded:Connect(function()
		if win.Visible and currentTab == "Players" then
			render()
		end
	end)
	Players.PlayerRemoving:Connect(function(p)
		if p == target then
			target = nil
		end
		if win.Visible then
			task.defer(render)
		end
	end)
	gui.Parent = player:WaitForChild("PlayerGui")
end

Shared:WaitForChild("Remotes"):WaitForChild("Notify").OnClientEvent:Connect(function(kind, list)
	if kind == "AdminFeedback" then
		feedbackList = type(list) == "table" and list or {}
		if win and win.Visible and currentTab == "Feedback" then
			render()
		end
	end
end)

function Panel.Init()
	local function check()
		if player:GetAttribute("IsAdmin") and not gui then
			build()
		end
	end
	player:GetAttributeChangedSignal("IsAdmin"):Connect(check)
	check()
end

return Panel
