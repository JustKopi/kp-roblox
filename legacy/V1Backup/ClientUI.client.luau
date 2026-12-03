-- Steal The XMas — client UI, prompts, tutorial, effects
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.GameConfig)
local Format = require(Shared.Format)
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Action = Remotes:WaitForChild("Action")
local StateRemote = Remotes:WaitForChild("State")
local NotifyRemote = Remotes:WaitForChild("Notify")
local FXRemote = Remotes:WaitForChild("FX")
local S = Config.UI.Strings

local C = {
	bg = Color3.fromHex("122031"),
	panel = Color3.fromHex("1C3042"),
	primary = Color3.fromHex("308567"),
	accent = Color3.fromHex("FFC957"),
	text = Color3.fromHex("F5FAFF"),
	muted = Color3.fromHex("C0D0DC"),
	danger = Color3.fromHex("C9394C"),
	ice = Color3.fromHex("60C0E8"),
	purple = Color3.fromHex("9A72E1"),
}

local state = nil
local function now()
	return workspace:GetServerTimeNow()
end

---------------------------------------------------------------- UI helpers
local gui = Instance.new("ScreenGui")
gui.Name = "StealXmasGui"
gui.ResetOnSpawn = false
gui.DisplayOrder = 10
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(p, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 12)
	c.Parent = p
	return c
end
local function stroke(p, color, th)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(255, 255, 255)
	s.Transparency = 0.6
	s.Thickness = th or 2
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = p
	return s
end
local function pad(p, px)
	local u = Instance.new("UIPadding")
	u.PaddingLeft = UDim.new(0, px)
	u.PaddingRight = UDim.new(0, px)
	u.PaddingTop = UDim.new(0, px)
	u.PaddingBottom = UDim.new(0, px)
	u.Parent = p
end
local function frame(parent, props)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = C.panel
	f.BorderSizePixel = 0
	for k, v in pairs(props or {}) do
		f[k] = v
	end
	f.Parent = parent
	return f
end
local function label(parent, text, props)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = C.text
	t.TextScaled = true
	t.Text = text
	t.Size = UDim2.fromScale(1, 1)
	for k, v in pairs(props or {}) do
		if k ~= "MaxText" then
			t[k] = v
		end
	end
	local cons = Instance.new("UITextSizeConstraint")
	cons.MaxTextSize = props and props.MaxText or 28
	cons.MinTextSize = 10
	cons.Parent = t
	t.Parent = parent
	return t
end
local function button(parent, text, color, onClick, props)
	local b = Instance.new("TextButton")
	b.AutoButtonColor = true
	b.BackgroundColor3 = color or C.primary
	b.BorderSizePixel = 0
	b.Font = Enum.Font.GothamBold
	b.TextColor3 = C.text
	b.TextScaled = true
	b.Text = text
	for k, v in pairs(props or {}) do
		b[k] = v
	end
	corner(b, 10)
	stroke(b, Color3.new(1, 1, 1), 2)
	local cons = Instance.new("UITextSizeConstraint")
	cons.MaxTextSize = 24
	cons.MinTextSize = 10
	cons.Parent = b
	local p = Instance.new("UIPadding")
	p.PaddingLeft = UDim.new(0, 6)
	p.PaddingRight = UDim.new(0, 6)
	p.PaddingTop = UDim.new(0, 4)
	p.PaddingBottom = UDim.new(0, 4)
	p.Parent = b
	b.Parent = parent
	if onClick then
		b.Activated:Connect(onClick)
	end
	return b
end

---------------------------------------------------------------- Top HUD
local top = frame(gui, { Name = "TopHUD", Position = UDim2.new(0, 12, 0, 8), Size = UDim2.new(0, 380, 0, 92), BackgroundTransparency = 0.15, BackgroundColor3 = C.bg })
corner(top)
stroke(top, C.accent, 2)
local cashLabel = label(top, "💰 $0", { Position = UDim2.new(0, 12, 0, 6), Size = UDim2.new(0.62, -12, 0, 38), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.accent, MaxText = 34 })
local incomeLabel = label(top, "+$0/s", { Position = UDim2.new(0.62, 0, 0, 10), Size = UDim2.new(0.38, -12, 0, 26), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = Color3.fromRGB(140, 230, 170), MaxText = 22 })
local lvlBadge = frame(top, { Position = UDim2.new(0, 12, 0, 50), Size = UDim2.new(0, 64, 0, 30), BackgroundColor3 = C.primary })
corner(lvlBadge, 8)
local lvlLabel = label(lvlBadge, "Lv 1", { MaxText = 20 })
local xpBack = frame(top, { Position = UDim2.new(0, 84, 0, 54), Size = UDim2.new(1, -150, 0, 22), BackgroundColor3 = Color3.fromRGB(10, 18, 28) })
corner(xpBack, 8)
local xpFill = frame(xpBack, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = C.ice })
corner(xpFill, 8)
local xpText = label(xpBack, "0 / 60 XP", { MaxText = 15, ZIndex = 3 })
local rebirthLabel = label(top, "✨ 0", { Position = UDim2.new(1, -60, 0, 50), Size = UDim2.new(0, 50, 0, 30), TextColor3 = C.purple, MaxText = 20 })

---------------------------------------------------------------- Event HUD
local eventHud = frame(gui, { Name = "EventHUD", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8), Size = UDim2.new(0, 260, 0, 92), BackgroundTransparency = 0.15, BackgroundColor3 = C.bg })
corner(eventHud)
stroke(eventHud, C.ice, 2)
pad(eventHud, 8)
local eventList = Instance.new("UIListLayout")
eventList.Padding = UDim.new(0, 2)
eventList.Parent = eventHud
local evRestock = label(eventHud, "", { Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 17 })
local evSnow = label(eventHud, "", { Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 17 })
local evSleigh = label(eventHud, "", { Size = UDim2.new(1, 0, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 17 })

---------------------------------------------------------------- Lock status
local lockStatus = frame(gui, { Name = "LockStatus", Position = UDim2.new(0, 12, 0, 106), Size = UDim2.new(0, 300, 0, 34), BackgroundTransparency = 0.2, BackgroundColor3 = C.bg })
corner(lockStatus, 10)
local lockText = label(lockStatus, "", { MaxText = 17, Size = UDim2.new(1, -16, 1, 0), Position = UDim2.new(0, 8, 0, 0), TextXAlignment = Enum.TextXAlignment.Left })

---------------------------------------------------------------- Menu buttons (left)
local menu = frame(gui, { Name = "MenuButtons", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.new(0, 130, 0, 300), BackgroundTransparency = 1 })
local ml = Instance.new("UIListLayout")
ml.Padding = UDim.new(0, 8)
ml.Parent = menu
local openModal -- forward
local menuDefs = {
	{ S.Shop, C.primary, "Shop" },
	{ S.Upgrades, Color3.fromRGB(52, 120, 180), "Upgrades" },
	{ "💰 Sell", Color3.fromRGB(190, 140, 40), "Sell" },
	{ S.Rebirth, C.purple, "Rebirth" },
	{ S.Help, Color3.fromRGB(80, 96, 112), "Help" },
}
for _, d in ipairs(menuDefs) do
	button(menu, d[1], d[2], function()
		openModal(d[3])
	end, { Size = UDim2.new(1, 0, 0, 52) })
end

---------------------------------------------------------------- Action buttons (right)
local actions = frame(gui, { Name = "ActionButtons", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -150), Size = UDim2.new(0, 150, 0, 236), BackgroundTransparency = 1 })
local al = Instance.new("UIListLayout")
al.Padding = UDim.new(0, 8)
al.VerticalAlignment = Enum.VerticalAlignment.Bottom
al.Parent = actions
local lockBtn = button(actions, "🔒 Lock (L)", C.danger, function()
	Action:FireServer("Lock")
end, { Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 1 })
local bonkBtn = button(actions, "🍬 Bonk (F)", Color3.fromRGB(220, 80, 110), function()
	Action:FireServer("Bonk")
end, { Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 2 })
local sprintBtn = button(actions, "❄ Sprint (Q)", C.ice, function()
	Action:FireServer("Sprint")
end, { Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 3 })
local dropBtn = button(actions, "✋ Drop (G)", Color3.fromRGB(110, 110, 120), function()
	Action:FireServer("Drop")
end, { Size = UDim2.new(1, 0, 0, 52), LayoutOrder = 4 })

---------------------------------------------------------------- Carry banner
local carry = frame(gui, { Name = "CarryBanner", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -110), Size = UDim2.new(0, 460, 0, 54), BackgroundColor3 = C.bg, BackgroundTransparency = 0.1, Visible = false })
corner(carry)
stroke(carry, C.accent, 3)
local carryText = label(carry, "", { Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 10, 0, 0), MaxText = 22, TextColor3 = C.accent })

---------------------------------------------------------------- Tutorial
local tut = frame(gui, { Name = "Tutorial", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 108), Size = UDim2.new(0, 440, 0, 56), BackgroundColor3 = C.primary, BackgroundTransparency = 0.05, Visible = false })
corner(tut)
stroke(tut, C.accent, 3)
local tutText = label(tut, "", { Size = UDim2.new(1, -110, 1, -12), Position = UDim2.new(0, 12, 0, 6), TextXAlignment = Enum.TextXAlignment.Left, MaxText = 22 })
button(tut, S.Skip, Color3.fromRGB(40, 70, 90), function()
	Action:FireServer("SkipTutorial")
end, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), Size = UDim2.new(0, 84, 0, 40) })

---------------------------------------------------------------- Toasts
local toasts = frame(gui, { Name = "ToastStack", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 172), Size = UDim2.new(0, 460, 0, 200), BackgroundTransparency = 1 })
local tl = Instance.new("UIListLayout")
tl.Padding = UDim.new(0, 6)
tl.HorizontalAlignment = Enum.HorizontalAlignment.Center
tl.Parent = toasts
local toastColors = {
	info = C.panel,
	good = C.primary,
	bad = C.danger,
	alert = Color3.fromRGB(220, 60, 60),
	cash = Color3.fromRGB(170, 130, 30),
	level = C.purple,
	event = Color3.fromRGB(40, 110, 170),
}
local toastOrder = 0
local function toast(text, kind)
	toastOrder += 1
	local items = {}
	for _, c in ipairs(toasts:GetChildren()) do
		if c:IsA("Frame") then
			table.insert(items, c)
		end
	end
	if #items >= 3 then
		table.sort(items, function(a, b)
			return a.LayoutOrder < b.LayoutOrder
		end)
		items[1]:Destroy()
	end
	local f = frame(toasts, { Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = toastColors[kind] or C.panel, BackgroundTransparency = 0.05, LayoutOrder = toastOrder })
	corner(f, 10)
	local fs = stroke(f, Color3.new(1, 1, 1), 2)
	local t = label(f, text, { Size = UDim2.new(1, -16, 1, -8), Position = UDim2.new(0, 8, 0, 4), MaxText = 20 })
	f.Size = UDim2.new(0.6, 0, 0, 44)
	TweenService:Create(f, TweenInfo.new(0.18, Enum.EasingStyle.Back), { Size = UDim2.new(1, 0, 0, 44) }):Play()
	task.delay(kind == "alert" and 4 or 3, function()
		if f.Parent then
			TweenService:Create(f, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(t, TweenInfo.new(0.25), { TextTransparency = 1 }):Play()
			TweenService:Create(fs, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			task.wait(0.27)
			f:Destroy()
		end
	end)
end

---------------------------------------------------------------- Modal
local overlay = frame(gui, { Name = "ModalOverlay", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Visible = false, ZIndex = 20 })
local modal = frame(overlay, { Name = "Modal", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.6, 0, 0.66, 0), BackgroundColor3 = C.bg, ZIndex = 21 })
local msc = Instance.new("UISizeConstraint")
msc.MaxSize = Vector2.new(640, 520)
msc.MinSize = Vector2.new(320, 260)
msc.Parent = modal
corner(modal, 16)
stroke(modal, C.accent, 3)
local modalTitle = label(modal, "", { Position = UDim2.new(0, 16, 0, 10), Size = UDim2.new(1, -90, 0, 40), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.accent, MaxText = 30, ZIndex = 22 })
button(modal, "✕", C.danger, function()
	overlay.Visible = false
end, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 10), Size = UDim2.new(0, 48, 0, 48), ZIndex = 22 })
local body = Instance.new("ScrollingFrame")
body.Name = "Body"
body.BackgroundTransparency = 1
body.BorderSizePixel = 0
body.Position = UDim2.new(0, 16, 0, 66)
body.Size = UDim2.new(1, -32, 1, -80)
body.CanvasSize = UDim2.new()
body.AutomaticCanvasSize = Enum.AutomaticSize.Y
body.ScrollBarThickness = 8
body.ZIndex = 22
body.Parent = modal
local bl = Instance.new("UIListLayout")
bl.Padding = UDim.new(0, 8)
bl.SortOrder = Enum.SortOrder.LayoutOrder
bl.Parent = body

local currentModal = nil
local function clearBody()
	for _, c in ipairs(body:GetChildren()) do
		if not c:IsA("UIListLayout") then
			c:Destroy()
		end
	end
end
local function row(h, order)
	local f = frame(body, { Size = UDim2.new(1, -10, 0, h), BackgroundColor3 = C.panel, LayoutOrder = order or 0, ZIndex = 22 })
	corner(f, 10)
	return f
end
local function rowText(f, text, color, size)
	return label(f, text, { Position = UDim2.new(0, 12, 0, 4), Size = size or UDim2.new(0.62, -12, 1, -8), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color or C.text, MaxText = 20, ZIndex = 23, TextWrapped = true })
end
local function rowButton(f, text, color, cb)
	return button(f, text, color, cb, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.34, 0, 0, 48), ZIndex = 23 })
end
local function rarityColor(r)
	local c = Config.Rarities[r] and Config.Rarities[r].Color or { 255, 255, 255 }
	return Color3.fromRGB(c[1], c[2], c[3])
end

local renderers = {}
renderers.Shop = function()
	modalTitle.Text = "🛒 " .. S.ShopTitle
	local B = Config.Tools.snowstep_boots
	local f = row(80, 1)
	rowText(f, "❄ Snowstep Boots\nDash fast for 3s (Lv " .. B.RequiredLevel .. ")")
	if state.boots then
		rowButton(f, "✔ Owned", Color3.fromRGB(80, 96, 112))
	elseif state.level < B.RequiredLevel then
		rowButton(f, "🔒 Lv " .. B.RequiredLevel, Color3.fromRGB(80, 96, 112))
	else
		rowButton(f, "Buy $" .. Format.Money(B.Price), state.cash >= B.Price and C.primary or Color3.fromRGB(80, 96, 112), function()
			Action:FireServer("BuyTool", "snowstep_boots")
		end)
	end
	local f2 = row(80, 2)
	rowText(f2, "🍬 Candy Cane Bonk\nHit thieves to get gifts back")
	rowButton(f2, "✔ Free", Color3.fromRGB(80, 96, 112))
	local f3 = row(70, 3)
	rowText(f3, "🎁 Gifts are bought at the conveyor & shelves in the center!", C.muted, UDim2.new(1, -24, 1, -8))
end
renderers.Upgrades = function()
	modalTitle.Text = "⬆ " .. S.UpgradeTitle
	local su = Config.Upgrades.Slots[state.slotTier + 1]
	local f = row(84, 1)
	rowText(f, "🎁 Gift slots: " .. state.slots .. "\n" .. (su and ("Next: +" .. su.AddedSlots .. " slots") or "MAX") .. "  (Lv10 & Lv20 give +1)")
	if su then
		rowButton(f, "Buy $" .. Format.Money(su.Cost), state.cash >= su.Cost and C.primary or Color3.fromRGB(80, 96, 112), function()
			Action:FireServer("BuyUpgrade", "slots")
		end)
	else
		rowButton(f, S.Maxed, Color3.fromRGB(80, 96, 112))
	end
	local lu = Config.Upgrades.Lock[state.lockTier + 1]
	local f2 = row(84, 2)
	rowText(f2, "🔒 Lock time: " .. Config.LockDuration(state.lockTier) .. "s\n" .. (lu and ("Next: +" .. lu.AddedSeconds .. "s") or "MAX"))
	if lu then
		rowButton(f2, "Buy $" .. Format.Money(lu.Cost), state.cash >= lu.Cost and C.primary or Color3.fromRGB(80, 96, 112), function()
			Action:FireServer("BuyUpgrade", "lock")
		end)
	else
		rowButton(f2, S.Maxed, Color3.fromRGB(80, 96, 112))
	end
end
renderers.Rebirth = function()
	modalTitle.Text = "✨ Rebirth"
	local R = Config.Rebirth
	if state.rebirths >= R.MaxCount then
		local f = row(60, 1)
		rowText(f, S.RebirthMax, C.accent, UDim2.new(1, -24, 1, -8))
		return
	end
	local cost = Config.RebirthCost(state.rebirths)
	local nextMult = Config.IncomeMultiplier(1, state.rebirths + 1)
	local f = row(90, 1)
	rowText(f, "Need: Lv " .. R.RequiredLevel .. " (you: " .. state.level .. ")\nNeed: $" .. Format.Full(cost) .. " (you: $" .. Format.Money(state.cash) .. ")", C.text, UDim2.new(1, -24, 1, -8))
	local f2 = row(90, 2)
	rowText(f2, "You lose: cash, gifts, level, upgrades.\nYou keep: tools + ✨ " .. nextMult .. "x income forever!", C.muted, UDim2.new(1, -24, 1, -8))
	local ok = state.level >= R.RequiredLevel and state.cash >= cost
	local f3 = row(64, 3)
	f3.BackgroundTransparency = 1
	button(f3, ok and "✨ REBIRTH NOW" or "🔒 Not ready yet", ok and C.purple or Color3.fromRGB(80, 96, 112), function()
		if ok then
			Action:FireServer("Rebirth")
			overlay.Visible = false
		end
	end, { Size = UDim2.new(1, 0, 0, 56), ZIndex = 23 })
end
renderers.Help = function()
	modalTitle.Text = "❔ " .. S.HelpTitle
	local lines = {
		"1. 🛡 Get your Starter Gift at the center (left shelf).",
		"2. 🎁 Hold E on gifts on the conveyor to buy them.",
		"3. 🏠 Carry gifts into your cabin — they appear on a slot.",
		"4. 💰 Gifts make money! Step on the gold pad to collect.",
		"5. 🔒 Press your red lock button to keep thieves out.",
		"6. 🦹 From Lv 2: sneak into open cabins and hold E to steal!",
		"7. 🍬 Someone took your gift? Click with the Candy Cane to bonk them!",
		"8. ⬆ Level up for more slots, buy upgrades, then ✨ Rebirth for x income.",
		"⌨ Keys: E interact • F bonk • Q sprint • G drop • L lock",
		S.NoOffline,
	}
	for i, l in ipairs(lines) do
		local f = row(48, i)
		rowText(f, l, C.text, UDim2.new(1, -24, 1, -8))
	end
end
renderers.Sell = function()
	modalTitle.Text = "💰 " .. S.SellStation
	local any = false
	for i = 1, 12 do
		local g = state.gifts[i] or state.gifts[tostring(i)]
		if g and not g.starter and not g.busy then
			any = true
			local f = row(70, i)
			local t = rowText(f, g.name .. "\n" .. g.rarity .. " • $" .. Format.Money(g.income) .. "/s")
			t.TextColor3 = rarityColor(g.rarity)
			rowButton(f, "Sell $" .. Format.Money(g.sell), Color3.fromRGB(190, 140, 40), function()
				Action:FireServer("Sell", i)
			end)
		end
	end
	if not any then
		local f = row(60, 1)
		rowText(f, "No gifts to sell yet. (Your starter gift can't be sold.)", C.muted, UDim2.new(1, -24, 1, -8))
	end
	local f = row(50, 99)
	rowText(f, "Sell price = half the buy price. Stand at the 💰 Sell Desk.", C.muted, UDim2.new(1, -24, 1, -8))
end

local lastSig = ""
local function modalSignature()
	local parts = { currentModal, math.floor(state.cash), state.level, state.slots, state.slotTier, state.lockTier, tostring(state.boots), state.rebirths }
	for i = 1, 12 do
		local g = state.gifts[i]
		table.insert(parts, g and (g.id .. (g.mut or "") .. tostring(g.busy)) or "-")
	end
	return table.concat(parts, "|")
end

openModal = function(name)
	if not state then
		return
	end
	currentModal = name
	clearBody()
	renderers[name]()
	overlay.Visible = true
	lastSig = modalSignature()
end
local function rerenderModal()
	if overlay.Visible and currentModal and state then
		local sig = modalSignature()
		if sig == lastSig then
			return
		end
		lastSig = sig
		local pos = body.CanvasPosition
		clearBody()
		renderers[currentModal]()
		body.CanvasPosition = pos
	end
end

---------------------------------------------------------------- tutorial beam
local beamTarget = Instance.new("Part")
beamTarget.Name = "STX_TutorialTarget"
beamTarget.Anchored = true
beamTarget.CanCollide = false
beamTarget.CanQuery = false
beamTarget.CanTouch = false
beamTarget.Transparency = 1
beamTarget.Size = Vector3.one
beamTarget.Parent = workspace
local a1 = Instance.new("Attachment")
a1.Parent = beamTarget
local arrow = Instance.new("BillboardGui")
arrow.Size = UDim2.fromOffset(80, 80)
arrow.StudsOffset = Vector3.new(0, 5, 0)
arrow.AlwaysOnTop = true
arrow.Parent = beamTarget
local arrowLabel = label(arrow, "⬇", { TextColor3 = C.accent, MaxText = 70 })
local beam = Instance.new("Beam")
beam.Attachment1 = a1
beam.Width0 = 0.6
beam.Width1 = 0.6
beam.FaceCamera = true
beam.Color = ColorSequence.new(C.accent)
beam.LightEmission = 1
beam.Transparency = NumberSequence.new(0.2)
beam.Segments = 1
beam.Parent = beamTarget

local function myPlot()
	if not state then
		return nil
	end
	local plots = workspace:FindFirstChild("STX_Map") and workspace.STX_Map:FindFirstChild("Plots")
	return plots and plots:FindFirstChild("Plot" .. tostring(state.plotIndex))
end

local function tutorialTarget(step)
	local map = workspace:FindFirstChild("STX_Map")
	if not map then
		return nil
	end
	local plot = myPlot()
	local function find(parent, name)
		local p = parent and parent:FindFirstChild(name)
		return p and p:IsA("BasePart") and p.Position or nil
	end
	if step == 1 then
		local s = map.Depot:FindFirstChild("StarterShelf")
		local b = s and s:FindFirstChild("Base")
		return b and b.Position + Vector3.new(0, 3, 0)
	elseif step == 2 then
		return find(plot, "ClaimPad")
	elseif step == 3 then
		return find(plot, "CollectPad")
	elseif step == 4 then
		return find(plot, "LockButton")
	end
end

---------------------------------------------------------------- render state
local function updateHUD()
	if not state then
		return
	end
	cashLabel.Text = "💰 $" .. Format.Money(state.cash)
	incomeLabel.Text = "+$" .. Format.Money(state.income) .. "/s"
	lvlLabel.Text = "Lv " .. state.level
	if state.levelNeed > 0 then
		xpFill.Size = UDim2.fromScale(math.clamp(state.levelXP / state.levelNeed, 0, 1), 1)
		xpText.Text = math.floor(state.levelXP) .. " / " .. state.levelNeed .. " XP"
	else
		xpFill.Size = UDim2.fromScale(1, 1)
		xpText.Text = S.MaxLevel
	end
	rebirthLabel.Text = "✨ " .. state.rebirths

	-- lock status
	local t = now()
	local L = state.lock
	local txt, col
	if L.lockedUntil > t then
		txt, col = "🔒 Cabin locked " .. math.ceil(L.lockedUntil - t) .. "s", C.primary
	elseif L.welcomeUntil > t then
		txt, col = "🛡 Welcome shield " .. Format.Time(L.welcomeUntil - t), C.primary
	elseif L.recoveryUntil > t then
		txt, col = "🛡 Recovery shield " .. math.ceil(L.recoveryUntil - t) .. "s", C.primary
	elseif L.cooldownUntil > t then
		txt, col = "🔓 Lock ready in " .. math.ceil(L.cooldownUntil - t) .. "s", C.danger
	else
		txt, col = "🔓 Cabin open — lock ready!", Color3.fromRGB(170, 110, 30)
	end
	lockText.Text = txt
	lockStatus.BackgroundColor3 = col

	-- action buttons
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local plot = myPlot()
	local inHome = false
	if hrp and plot and plot:FindFirstChild("Floor") then
		local l = plot.Floor.CFrame:PointToObjectSpace(hrp.Position)
		inHome = math.abs(l.X) < 27 and math.abs(l.Z) < 23
	end
	lockBtn.Visible = inHome
	if L.lockedUntil > t then
		lockBtn.Text = "🔒 " .. math.ceil(L.lockedUntil - t) .. "s"
	elseif L.cooldownUntil > t then
		lockBtn.Text = "⏳ " .. math.ceil(L.cooldownUntil - t) .. "s"
	else
		lockBtn.Text = "🔒 Lock (L)"
	end
	dropBtn.Visible = state.carry ~= nil
	bonkBtn.Visible = state.carry == nil
	sprintBtn.Visible = state.boots and state.carry == nil
	if state.sprintCooldownUntil > t then
		sprintBtn.Text = "❄ " .. math.ceil(state.sprintCooldownUntil - t) .. "s"
		sprintBtn.BackgroundColor3 = Color3.fromRGB(80, 96, 112)
	else
		sprintBtn.Text = "❄ Sprint (Q)"
		sprintBtn.BackgroundColor3 = C.ice
	end

	-- carry banner
	if state.carry then
		carry.Visible = true
		local left = math.max(0, math.ceil(state.carry.endsAt - t))
		if state.carry.kind == "stolen" then
			carryText.Text = "🎁 " .. state.carry.name .. " — RUN HOME! " .. left .. "s"
			carry.BackgroundColor3 = Color3.fromRGB(120, 30, 40)
		else
			carryText.Text = "🎁 " .. state.carry.name .. " — carry it home! " .. left .. "s"
			carry.BackgroundColor3 = C.bg
		end
	else
		carry.Visible = false
	end

	-- tutorial
	local step = state.tutorial
	if step and step <= 4 then
		tut.Visible = true
		tutText.Text = S["Tutorial" .. step]
		local pos = tutorialTarget(step)
		if pos and hrp then
			beamTarget.Position = pos
			local a0 = hrp:FindFirstChild("STX_BeamA") or Instance.new("Attachment")
			a0.Name = "STX_BeamA"
			a0.Parent = hrp
			beam.Attachment0 = a0
			beam.Enabled = true
			arrow.Enabled = true
		end
	else
		tut.Visible = false
		beam.Enabled = false
		arrow.Enabled = false
	end
end

local function updateEvents()
	local t = now()
	local restockAt = ReplicatedStorage:GetAttribute("RestockAt") or 0
	evRestock.Text = "💎 Shelves restock: " .. Format.Time(restockAt - t)
	local snowEnd = ReplicatedStorage:GetAttribute("SnowEnd") or 0
	if ReplicatedStorage:GetAttribute("SnowActive") then
		evSnow.Text = "❄ SNOWSTORM! " .. Format.Time(snowEnd - t)
		evSnow.TextColor3 = C.ice
	else
		evSnow.Text = "❄ Snowstorm in " .. Format.Time((ReplicatedStorage:GetAttribute("SnowAt") or 0) - t)
		evSnow.TextColor3 = C.text
	end
	if ReplicatedStorage:GetAttribute("SleighActive") then
		evSleigh.Text = "✨ GOLDEN SLEIGH is here!"
		evSleigh.TextColor3 = C.accent
	else
		evSleigh.Text = "✨ Dawn Sleigh in " .. Format.Time((ReplicatedStorage:GetAttribute("SleighAt") or 0) - t)
		evSleigh.TextColor3 = C.text
	end
end

---------------------------------------------------------------- prompts per player
local function updatePrompts()
	if not state then
		return
	end
	local map = workspace:FindFirstChild("STX_Map")
	if not map then
		return
	end
	for _, plot in ipairs(map.Plots:GetChildren()) do
		local mine = plot:GetAttribute("OwnerUserId") == player.UserId
		local lb = plot:FindFirstChild("LockButton")
		local lp = lb and lb:FindFirstChild("LockPrompt")
		if lp then
			lp.Enabled = mine
		end
		local us = plot:FindFirstChild("UpgradeSign")
		local up = us and us:FindFirstChild("UpgradePrompt")
		if up then
			up.Enabled = mine
		end
		local slots = plot:FindFirstChild("Slots")
		for _, ped in ipairs(slots and slots:GetChildren() or {}) do
			local g = ped:FindFirstChild("Gift")
			local pr = g and g.PrimaryPart and g.PrimaryPart:FindFirstChild("StealPrompt")
			if pr and mine then
				pr.Enabled = false
			end
		end
	end
	local offers = map:FindFirstChild("Offers")
	if offers then
		for _, o in ipairs(offers:GetChildren()) do
			local pr = o.PrimaryPart and o.PrimaryPart:FindFirstChild("BuyPrompt")
			if pr and o.Name ~= "" then
				local isStarter = pr.ActionText:find("starter") ~= nil
				if isStarter then
					pr.Enabled = not state.starterPurchased
				end
			end
		end
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if prompt.Name == "SellPrompt" then
		openModal("Sell")
	elseif prompt.Name == "ShopPrompt" then
		openModal("Shop")
	elseif prompt.Name == "UpgradePrompt" then
		openModal("Upgrades")
	end
end)

---------------------------------------------------------------- remotes
local lastLevel = nil
StateRemote.OnClientEvent:Connect(function(s)
	-- gifts table keys arrive as numbers or strings
	local gifts = {}
	for k, v in pairs(s.gifts or {}) do
		gifts[tonumber(k)] = v
	end
	s.gifts = gifts
	state = s
	updateHUD()
	rerenderModal()
	lastLevel = s.level
end)

NotifyRemote.OnClientEvent:Connect(function(text, kind)
	toast(text, kind)
end)

local function floatText(text, color)
	local l = label(gui, text, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.new(0, 300, 0, 50), TextColor3 = color, MaxText = 40, ZIndex = 30 })
	local st = Instance.new("UIStroke")
	st.Thickness = 3
	st.Color = C.bg
	st.Parent = l
	TweenService:Create(l, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(0.5, 0.32), TextTransparency = 1 }):Play()
	TweenService:Create(st, TweenInfo.new(0.9), { Transparency = 1 }):Play()
	game:GetService("Debris"):AddItem(l, 1)
end

local function burst(pos, color, count)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.Transparency = 1
	p.Size = Vector3.one
	p.Position = pos
	p.Parent = workspace
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color)
	pe.Speed = NumberRange.new(8, 14)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Size = NumberSequence.new(0.5, 0)
	pe.LightEmission = 1
	pe.Rate = 0
	pe.Parent = p
	pe:Emit(count or 16)
	game:GetService("Debris"):AddItem(p, 1.5)
end

local flash = frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BackgroundColor3 = C.danger, ZIndex = 1 })
flash.Active = false
local flashStroke = Instance.new("UIStroke")
flashStroke.Thickness = 14
flashStroke.Color = C.danger
flashStroke.Transparency = 1
flashStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
flashStroke.Parent = flash

FXRemote.OnClientEvent:Connect(function(kind, arg)
	if kind == "cash" then
		floatText("+$" .. Format.Money(arg), C.accent)
		TweenService:Create(cashLabel, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), { TextColor3 = Color3.new(1, 1, 1) }):Play()
	elseif kind == "xp" then
		floatText("+" .. arg .. " XP", C.ice)
	elseif kind == "levelup" then
		local big = label(gui, "⬆ LEVEL " .. arg .. "!", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.new(0, 500, 0, 80), TextColor3 = C.accent, MaxText = 60, ZIndex = 30 })
		local st = Instance.new("UIStroke")
		st.Thickness = 4
		st.Color = C.purple
		st.Parent = big
		big.Size = UDim2.new(0, 200, 0, 30)
		TweenService:Create(big, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.new(0, 500, 0, 80) }):Play()
		task.delay(1.6, function()
			TweenService:Create(big, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
			TweenService:Create(st, TweenInfo.new(0.4), { Transparency = 1 }):Play()
		end)
		game:GetService("Debris"):AddItem(big, 2.2)
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			burst(hrp.Position, C.accent, 30)
		end
	elseif kind == "alert" then
		flashStroke.Transparency = 0.1
		TweenService:Create(flashStroke, TweenInfo.new(1.2), { Transparency = 1 }):Play()
	elseif kind == "bonk" then
		burst(arg, Color3.fromRGB(255, 120, 150), 24)
	elseif kind == "claim" then
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			burst(hrp.Position + Vector3.new(0, 3, 0), C.primary, 20)
		end
	elseif kind == "sleigh" then
		burst(arg, C.accent, 50)
	elseif kind == "swing" then
		local plr = Players:GetPlayerByUserId(arg)
		local char = plr and plr.Character
		local tool = char and char:FindFirstChildOfClass("Tool")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if tool and hum and plr == player then
			-- simple swing via grip tween
			local g0 = tool.Grip
			tool.Grip = g0 * CFrame.Angles(math.rad(-70), 0, 0)
			task.delay(0.15, function()
				if tool.Parent then
					tool.Grip = g0
				end
			end)
		end
	end
end)

---------------------------------------------------------------- input
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local k = input.KeyCode
	if k == Enum.KeyCode.Q or k == Enum.KeyCode.LeftShift then
		Action:FireServer("Sprint")
	elseif k == Enum.KeyCode.F then
		Action:FireServer("Bonk")
	elseif k == Enum.KeyCode.G then
		Action:FireServer("Drop")
	elseif k == Enum.KeyCode.L then
		Action:FireServer("Lock")
	elseif k == Enum.KeyCode.Escape and overlay.Visible then
		overlay.Visible = false
	end
end)

-- Responsive: shrink for small screens
local function layout()
	local cam = workspace.CurrentCamera
	local vs = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local small = vs.X < 900 or vs.Y < 500
	local scale = small and 0.75 or 1
	local uis = gui:FindFirstChild("Scale") or Instance.new("UIScale")
	uis.Name = "Scale"
	uis.Scale = scale
	uis.Parent = top
	for _, f in ipairs({ eventHud, lockStatus, menu, actions, tut, carry, toasts }) do
		local s = f:FindFirstChild("Scale") or Instance.new("UIScale")
		s.Name = "Scale"
		s.Scale = scale
		s.Parent = f
	end
	-- avoid overlap: lock status below top hud
	lockStatus.Position = UDim2.new(0, 12, 0, small and 80 or 106)
end
layout()
if workspace.CurrentCamera then
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(layout)
end

task.spawn(function()
	while true do
		updateEvents()
		updatePrompts()
		updateHUD()
		task.wait(0.25)
	end
end)

Action:FireServer("Ready")
